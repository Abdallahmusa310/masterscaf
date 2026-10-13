-- PHASE 3 of 3: attendance + leave functions and permissions
-- ---------- Attendance functions ----------
create or replace function check_in(p_lat numeric, p_lng numeric) returns attendance
language plpgsql security definer set search_path = public as $$
declare
  v_uid   uuid := auth.uid();
  s       settings%rowtype;
  v_local time := (now() at time zone 'Africa/Cairo')::time;
  v_row   attendance;
begin
  if v_uid is null or not is_active_user() then raise exception 'ACCOUNT_NOT_ACTIVE'; end if;
  if p_lat is null or p_lng is null
     or p_lat not between -90 and 90 or p_lng not between -180 and 180 then
    raise exception 'LOCATION_REQUIRED';
  end if;

  select * into s from settings where id = 1;

  insert into attendance (employee_id, work_date, check_in, check_in_lat, check_in_lng, status, deduction_flag)
  values (
    v_uid, cairo_today(), now(), p_lat, p_lng,
    (case when v_local > s.work_start + make_interval(mins => s.grace_minutes)
          then 'late' else 'present' end)::attendance_status,
    v_local > s.deduction_after
  )
  returning * into v_row;

  return v_row;
exception when unique_violation then
  raise exception 'ALREADY_CHECKED_IN';
end $$;

create or replace function check_out(p_lat numeric, p_lng numeric) returns attendance
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_row attendance;
begin
  if v_uid is null or not is_active_user() then raise exception 'ACCOUNT_NOT_ACTIVE'; end if;
  if p_lat is null or p_lng is null
     or p_lat not between -90 and 90 or p_lng not between -180 and 180 then
    raise exception 'LOCATION_REQUIRED';
  end if;

  select * into v_row from attendance
   where employee_id = v_uid and work_date = cairo_today()
   for update;
  if not found then raise exception 'NO_CHECK_IN'; end if;
  if v_row.check_out is not null then raise exception 'ALREADY_CHECKED_OUT'; end if;

  update attendance
     set check_out = now(), check_out_lat = p_lat, check_out_lng = p_lng, updated_at = now()
   where id = v_row.id
   returning * into v_row;

  return v_row;
end $$;

-- HR edits a record (reason required, logged in audit_log with before/after).
create or replace function hr_edit_attendance(
  p_id uuid, p_check_in timestamptz, p_check_out timestamptz, p_reason text
) returns attendance
language plpgsql security definer set search_path = public as $$
declare
  s       settings%rowtype;
  v_old   attendance;
  v_local time;
  v_row   attendance;
begin
  if not is_hr() then raise exception 'FORBIDDEN'; end if;
  if nullif(btrim(coalesce(p_reason, '')), '') is null then raise exception 'REASON_REQUIRED'; end if;
  if p_check_in is null then raise exception 'CHECK_IN_REQUIRED'; end if;

  select * into v_old from attendance where id = p_id for update;
  if not found then raise exception 'NOT_FOUND'; end if;
  if (p_check_in at time zone 'Africa/Cairo')::date <> v_old.work_date then
    raise exception 'DATE_MISMATCH';
  end if;

  perform set_config('app.audit_reason', p_reason, true);
  select * into s from settings where id = 1;
  v_local := (p_check_in at time zone 'Africa/Cairo')::time;

  update attendance
     set check_in = p_check_in,
         check_out = p_check_out,
         status = (case when v_local > s.work_start + make_interval(mins => s.grace_minutes)
                        then 'late' else 'present' end)::attendance_status,
         deduction_flag = v_local > s.deduction_after,
         edited_by = auth.uid(),
         updated_at = now()
   where id = p_id
   returning * into v_row;

  return v_row;
end $$;

-- Daily view for dashboards. SECURITY INVOKER: RLS limits it to own / department / all.
-- day_status: present | late | on_leave | off_day | absent
create or replace function get_daily_attendance(p_date date)
returns table (
  employee_id uuid, name text, department_id uuid, day_status text,
  check_in timestamptz, check_out timestamptz, deduction_flag boolean, missing_check_out boolean
)
language sql stable set search_path = public as $$
  select
    p.id, p.name, p.department_id,
    case
      when a.id is not null then a.status::text
      when exists (select 1 from leave_requests l
                   where l.employee_id = p.id and l.status = 'approved'
                     and p_date between l.start_date and l.end_date) then 'on_leave'
      when (select weekend_days from settings where id = 1) @> array[extract(isodow from p_date)::int]
           or exists (select 1 from holidays h where h.holiday_date = p_date) then 'off_day'
      else 'absent'
    end,
    a.check_in, a.check_out,
    coalesce(a.deduction_flag, false),
    (a.id is not null and a.check_out is null and a.work_date < cairo_today())
  from profiles p
  left join attendance a on a.employee_id = p.id and a.work_date = p_date
  where p.status = 'active'
$$;

-- ---------- Leave functions ----------
-- Working days only: weekends and holidays are not counted (assumption, confirm with management).
create or replace function count_leave_days(p_start date, p_end date) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int
  from generate_series(p_start::timestamp, p_end::timestamp, interval '1 day') d
  where not ((select weekend_days from settings where id = 1) @> array[extract(isodow from d)::int])
    and not exists (select 1 from holidays h where h.holiday_date = d::date)
$$;

create or replace function submit_leave(p_start date, p_end date, p_comment text) returns leave_requests
language plpgsql security definer set search_path = public as $$
declare
  v_uid   uuid := auth.uid();
  v_days  int;
  v_total int;
  v_taken int;
  v_mgr   uuid;
  v_row   leave_requests;
begin
  if v_uid is null or not is_active_user() then raise exception 'ACCOUNT_NOT_ACTIVE'; end if;
  if p_start is null or p_end is null or p_end < p_start then raise exception 'INVALID_DATES'; end if;
  if extract(year from p_start) <> extract(year from p_end) then raise exception 'SPANS_TWO_YEARS'; end if;
  if nullif(btrim(coalesce(p_comment, '')), '') is null then raise exception 'COMMENT_REQUIRED'; end if;

  perform pg_advisory_xact_lock(hashtext(v_uid::text));

  v_days := count_leave_days(p_start, p_end);
  if v_days = 0 then raise exception 'NO_WORKING_DAYS'; end if;

  select yearly_leave_days into v_total from settings where id = 1;
  select coalesce(sum(days), 0) into v_taken
    from leave_requests
   where employee_id = v_uid
     and extract(year from start_date) = extract(year from p_start)
     and status in ('pending_hr', 'pending_manager', 'approved');
  if v_taken + v_days > v_total then raise exception 'INSUFFICIENT_BALANCE'; end if;

  -- Manager step only if the department has an active manager who is not the requester.
  select m.id into v_mgr
    from profiles p
    join departments d on d.id = p.department_id
    join profiles m on m.id = d.manager_id and m.status = 'active'
   where p.id = v_uid;

  insert into leave_requests (employee_id, start_date, end_date, days, comment, needs_manager)
  values (v_uid, p_start, p_end, v_days, btrim(p_comment), v_mgr is not null and v_mgr <> v_uid)
  returning * into v_row;

  return v_row;
exception when exclusion_violation then
  raise exception 'OVERLAPPING_REQUEST';
end $$;

-- Order: HR first, then department manager (if needs_manager). A rejection ends the request.
create or replace function decide_leave(p_request_id uuid, p_decision text, p_note text) returns leave_requests
language plpgsql security definer set search_path = public as $$
declare
  v_uid   uuid := auth.uid();
  r       leave_requests;
  v_step  text;
  v_total int;
  v_taken int;
begin
  if v_uid is null or not is_active_user() then raise exception 'ACCOUNT_NOT_ACTIVE'; end if;
  if p_decision not in ('approved', 'rejected') then raise exception 'INVALID_DECISION'; end if;
  if p_decision = 'rejected' and nullif(btrim(coalesce(p_note, '')), '') is null then
    raise exception 'NOTE_REQUIRED';
  end if;

  select * into r from leave_requests where id = p_request_id for update;
  if not found then raise exception 'NOT_FOUND'; end if;
  perform pg_advisory_xact_lock(hashtext(r.employee_id::text));

  if r.employee_id = v_uid then raise exception 'CANNOT_DECIDE_OWN_REQUEST'; end if;

  if r.status = 'pending_hr' then
    if not is_hr() then raise exception 'FORBIDDEN'; end if;
    v_step := 'hr';
  elsif r.status = 'pending_manager' then
    if not is_manager_of(r.employee_id) then raise exception 'FORBIDDEN'; end if;
    v_step := 'manager';
  else
    raise exception 'NOT_PENDING';
  end if;

  insert into leave_approvals (request_id, step, decision, decided_by, note)
  values (r.id, v_step, p_decision, v_uid, nullif(btrim(coalesce(p_note, '')), ''));

  if p_decision = 'rejected' then
    update leave_requests set status = 'rejected' where id = r.id;
  elsif v_step = 'hr' and r.needs_manager then
    update leave_requests set status = 'pending_manager' where id = r.id;
  else
    -- final approval: re-check balance (no negative balance)
    select yearly_leave_days into v_total from settings where id = 1;
    select coalesce(sum(days), 0) into v_taken
      from leave_requests
     where employee_id = r.employee_id and status = 'approved'
       and extract(year from start_date) = extract(year from r.start_date);
    if v_taken + r.days > v_total then raise exception 'INSUFFICIENT_BALANCE'; end if;
    update leave_requests set status = 'approved' where id = r.id;
  end if;

  select * into r from leave_requests where id = p_request_id;
  return r;
end $$;

-- Employee can cancel only while the request is still pending.
create or replace function cancel_leave(p_request_id uuid) returns leave_requests
language plpgsql security definer set search_path = public as $$
declare v_row leave_requests;
begin
  update leave_requests
     set status = 'cancelled'
   where id = p_request_id and employee_id = auth.uid()
     and status in ('pending_hr', 'pending_manager')
   returning * into v_row;
  if not found then raise exception 'CANNOT_CANCEL'; end if;
  return v_row;
end $$;

-- Balance for the current year (pending days are reserved).
create or replace function my_leave_balance()
returns table (total_days int, approved_days int, pending_days int, remaining_days int)
language sql stable security definer set search_path = public as $$
  select
    s.yearly_leave_days,
    coalesce(sum(r.days) filter (where r.status = 'approved'), 0)::int,
    coalesce(sum(r.days) filter (where r.status in ('pending_hr', 'pending_manager')), 0)::int,
    (s.yearly_leave_days
      - coalesce(sum(r.days) filter (where r.status in ('pending_hr', 'pending_manager', 'approved')), 0))::int
  from settings s
  left join leave_requests r
    on r.employee_id = auth.uid()
   and extract(year from r.start_date) = extract(year from cairo_today())
  where s.id = 1 and is_active_user()
  group by s.yearly_leave_days
$$;

-- ---------- Function permissions ----------
revoke execute on all functions in schema public from public, anon;

grant execute on function
  cairo_today(), is_active_user(), is_hr(), is_manager_of(uuid), my_app_role(),
  check_in(numeric, numeric), check_out(numeric, numeric),
  hr_edit_attendance(uuid, timestamptz, timestamptz, text),
  get_daily_attendance(date), count_leave_days(date, date),
  submit_leave(date, date, text), decide_leave(uuid, text, text),
  cancel_leave(uuid), my_leave_balance()
to authenticated;

-- ---------- First HR account (manual) ----------
-- 1) Sign up normally from the app (or Supabase Auth dashboard).
-- 2) Then run, with the real email:
--    update profiles set role = 'hr', status = 'active' where email = 'hr@example.com';