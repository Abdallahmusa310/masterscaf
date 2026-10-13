-- PHASE 2 of 3: helper functions, sign-up trigger, audit, RLS policies
-- Safe to re-run: drops triggers/policies first, then recreates them.
-- ---------- Helper functions ----------
create or replace function cairo_today() returns date
language sql stable as $$ select (now() at time zone 'Africa/Cairo')::date $$;

create or replace function is_active_user() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'active')
$$;

create or replace function is_hr() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'hr' and status = 'active')
$$;

create or replace function is_manager_of(p_employee uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1
    from profiles e
    join departments d on d.id = e.department_id
    join profiles m on m.id = d.manager_id and m.status = 'active'
    where e.id = p_employee and d.manager_id = auth.uid()
  )
$$;

-- For the Flutter app navigation: 'hr' | 'manager' | 'employee' | 'none'
create or replace function my_app_role() returns text
language sql stable security definer set search_path = public as $$
  select case
    when exists (select 1 from profiles where id = auth.uid() and role = 'hr' and status = 'active') then 'hr'
    when exists (select 1 from departments d join profiles m on m.id = d.manager_id
                 where d.manager_id = auth.uid() and m.status = 'active') then 'manager'
    when exists (select 1 from profiles where id = auth.uid() and status = 'active') then 'employee'
    else 'none'
  end
$$;

-- ---------- Sign-up: profile is created as pending; role never comes from the client ----------
create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_dept uuid;
begin
  begin
    v_dept := nullif(new.raw_user_meta_data->>'department_id', '')::uuid;
  exception when others then
    v_dept := null;
  end;
  if v_dept is not null and not exists (select 1 from departments where id = v_dept) then
    v_dept := null;
  end if;

  insert into profiles (id, name, email, department_id)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data->>'name'), ''), split_part(new.email, '@', 1)),
    new.email,
    v_dept
  );
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

-- ---------- Audit (logs changes made by HR; reason comes from app.audit_reason) ----------
create or replace function audit_row_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if is_hr() then
    insert into audit_log (actor_id, action, entity, entity_id, before, after, reason)
    values (
      auth.uid(), tg_op, tg_table_name,
      case when tg_op = 'DELETE' then old.id::text else new.id::text end,
      case when tg_op in ('UPDATE', 'DELETE') then to_jsonb(old) end,
      case when tg_op in ('INSERT', 'UPDATE') then to_jsonb(new) end,
      nullif(current_setting('app.audit_reason', true), '')
    );
  end if;
  return null;
end $$;

drop trigger if exists audit_attendance on attendance;
create trigger audit_attendance  after update or delete on attendance  for each row execute function audit_row_change();
drop trigger if exists audit_settings on settings;
create trigger audit_settings    after update           on settings    for each row execute function audit_row_change();
drop trigger if exists audit_profiles on profiles;
create trigger audit_profiles    after update or delete on profiles    for each row execute function audit_row_change();
drop trigger if exists audit_departments on departments;
create trigger audit_departments after insert or update or delete on departments for each row execute function audit_row_change();
drop trigger if exists audit_holidays on holidays;
create trigger audit_holidays    after insert or update or delete on holidays     for each row execute function audit_row_change();

create or replace function settings_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  new.updated_by := auth.uid();
  return new;
end $$;
drop trigger if exists settings_touch_trg on settings;
create trigger settings_touch_trg before update on settings for each row execute function settings_touch();

-- ---------- Row Level Security ----------
alter table departments     enable row level security;
alter table profiles        enable row level security;
alter table settings        enable row level security;
alter table holidays        enable row level security;
alter table attendance      enable row level security;
alter table leave_requests  enable row level security;
alter table leave_approvals enable row level security;
alter table audit_log       enable row level security;

-- departments: names are readable before login (sign-up picks a department)
drop policy if exists departments_read on departments;
create policy departments_read     on departments for select to anon, authenticated using (true);
drop policy if exists departments_hr_write on departments;
create policy departments_hr_write on departments for all    to authenticated using (is_hr()) with check (is_hr());

-- profiles: own row (even if pending), HR all, manager = own department. Only HR updates.
drop policy if exists profiles_read_own on profiles;
create policy profiles_read_own     on profiles for select to authenticated using (id = auth.uid());
drop policy if exists profiles_read_hr on profiles;
create policy profiles_read_hr      on profiles for select to authenticated using (is_hr());
drop policy if exists profiles_read_manager on profiles;
create policy profiles_read_manager on profiles for select to authenticated using (is_manager_of(id));
drop policy if exists profiles_hr_update on profiles;
create policy profiles_hr_update    on profiles for update to authenticated using (is_hr()) with check (is_hr());

-- settings / holidays: active users read, HR writes
drop policy if exists settings_read on settings;
create policy settings_read      on settings for select to authenticated using (is_active_user());
drop policy if exists settings_hr_update on settings;
create policy settings_hr_update on settings for update to authenticated using (is_hr()) with check (is_hr());
drop policy if exists holidays_read on holidays;
create policy holidays_read      on holidays for select to authenticated using (is_active_user());
drop policy if exists holidays_hr_write on holidays;
create policy holidays_hr_write  on holidays for all    to authenticated using (is_hr()) with check (is_hr());

-- attendance: read only (own / HR / department manager). HR may delete. Writes via functions.
drop policy if exists attendance_read_own on attendance;
create policy attendance_read_own     on attendance for select to authenticated
  using (employee_id = auth.uid() and is_active_user());
drop policy if exists attendance_read_hr on attendance;
create policy attendance_read_hr      on attendance for select to authenticated using (is_hr());
drop policy if exists attendance_read_manager on attendance;
create policy attendance_read_manager on attendance for select to authenticated using (is_manager_of(employee_id));
drop policy if exists attendance_hr_delete on attendance;
create policy attendance_hr_delete    on attendance for delete to authenticated using (is_hr());

-- leave: read only. Writes via functions.
drop policy if exists leave_read_own on leave_requests;
create policy leave_read_own     on leave_requests for select to authenticated
  using (employee_id = auth.uid() and is_active_user());
drop policy if exists leave_read_hr on leave_requests;
create policy leave_read_hr      on leave_requests for select to authenticated using (is_hr());
drop policy if exists leave_read_manager on leave_requests;
create policy leave_read_manager on leave_requests for select to authenticated using (is_manager_of(employee_id));

drop policy if exists approvals_read on leave_approvals;
create policy approvals_read on leave_approvals for select to authenticated
  using (exists (
    select 1 from leave_requests r
    where r.id = request_id and (r.employee_id = auth.uid() or is_hr() or is_manager_of(r.employee_id))
  ));

-- audit log: HR reads only
drop policy if exists audit_read_hr on audit_log;
create policy audit_read_hr on audit_log for select to authenticated using (is_hr());