-- RLS attack test v2. Everything is rolled back at the end (it ends with an error on purpose).
-- It checks RELATIONSHIPS (who can see what), not fixed row counts, so it keeps
-- working when the project holds more test data.
do $$
declare
  v_emp uuid := (select id from profiles where email = 'employee@test.com');
  v_mgr uuid := (select id from profiles where email = 'manager@test.com');
  v_hr  uuid := (select id from profiles where email = 'hr@test.com');
  v_att uuid;
  v_total_profiles int;
  v_req uuid;
  v_days int;
  v_before int;
  v_after int;
  v_start date;
  v_year int := extract(year from current_date)::int;
  v_status text;
  tries int := 0;
  n int;
  r text := '';
begin
  select id into v_att from attendance where employee_id = v_emp limit 1;
  select count(*) into v_total_profiles from profiles;  -- as the owner: sees all rows
  set local role authenticated;

  -- ===== EMPLOYEE =====
  perform set_config('request.jwt.claims', json_build_object('sub', v_emp, 'role', 'authenticated')::text, true);
  select count(*) into n from attendance where employee_id <> v_emp;
  r := r || format('1. employee sees OTHER people''s attendance (want 0): %s %s', n, case when n = 0 then 'OK' else '<<< PROBLEM' end) || E'\n';
  select count(*) into n from profiles where id <> v_emp;
  r := r || format('2. employee sees OTHER profiles (want 0): %s %s', n, case when n = 0 then 'OK' else '<<< PROBLEM' end) || E'\n';
  update profiles set role = 'hr' where id = v_emp;
  get diagnostics n = row_count;
  r := r || format('3. employee promotes self to HR, rows changed (want 0): %s %s', n, case when n = 0 then 'OK' else '<<< PROBLEM' end) || E'\n';
  update attendance set check_out = null where employee_id = v_emp;
  get diagnostics n = row_count;
  r := r || format('4. employee edits own attendance directly, rows changed (want 0): %s %s', n, case when n = 0 then 'OK' else '<<< PROBLEM' end) || E'\n';
  begin
    insert into attendance (employee_id, work_date, check_in_lat, check_in_lng, status)
    values (v_emp, current_date + 1, 1, 1, 'present');
    r := r || E'5. employee direct insert into attendance (want BLOCKED): NOT BLOCKED <<< PROBLEM\n';
  exception when others then
    r := r || '5. employee direct insert into attendance (want BLOCKED): blocked OK' || E'\n';
  end;
  select count(*) into n from audit_log;
  r := r || format('6. employee sees audit_log rows (want 0): %s %s', n, case when n = 0 then 'OK' else '<<< PROBLEM' end) || E'\n';
  begin
    perform hr_edit_attendance(v_att, now(), null, 'hack');
    r := r || E'7. employee calls hr_edit_attendance (want FORBIDDEN): NOT BLOCKED <<< PROBLEM\n';
  exception when others then
    r := r || format('7. employee calls hr_edit_attendance (want FORBIDDEN): %s %s', sqlerrm, case when sqlerrm = 'FORBIDDEN' then 'OK' else '<<< PROBLEM' end) || E'\n';
  end;

  -- ===== LEAVE CYCLE (picks free dates in December of this year) =====
  select remaining_days into v_before from my_leave_balance();
  v_start := make_date(v_year, 12, 1);
  loop
    begin
      select id, days into v_req, v_days from submit_leave(v_start, v_start + 1, 'rls test leave');
      exit;
    exception when others then
      tries := tries + 1;
      v_start := v_start + 3;
      if tries > 8 then raise; end if;
    end;
  end loop;
  select status::text into v_status from leave_requests where id = v_req;
  r := r || format('8. employee submits leave, status (want pending_hr): %s %s', v_status, case when v_status = 'pending_hr' then 'OK' else '<<< PROBLEM' end) || E'\n';
  select remaining_days into v_after from my_leave_balance();
  r := r || format('9. balance drops by the request days (want %s): %s %s', v_days, v_before - v_after, case when v_before - v_after = v_days then 'OK' else '<<< PROBLEM' end) || E'\n';
  begin
    perform submit_leave(make_date(v_year, 1, 1), make_date(v_year, 12, 31), 'too long');
    r := r || E'10. leave over balance (want INSUFFICIENT_BALANCE): NOT BLOCKED <<< PROBLEM\n';
  exception when others then
    r := r || format('10. leave over balance (want INSUFFICIENT_BALANCE): %s %s', sqlerrm, case when sqlerrm = 'INSUFFICIENT_BALANCE' then 'OK' else '<<< PROBLEM' end) || E'\n';
  end;

  -- ===== MANAGER =====
  perform set_config('request.jwt.claims', json_build_object('sub', v_mgr, 'role', 'authenticated')::text, true);
  select count(*) into n from attendance a
   where a.employee_id <> v_mgr
     and not exists (select 1 from departments d join profiles p on p.department_id = d.id
                     where d.manager_id = v_mgr and p.id = a.employee_id);
  r := r || format('11. manager sees attendance OUTSIDE own department (want 0): %s %s', n, case when n = 0 then 'OK' else '<<< PROBLEM' end) || E'\n';
  select count(*) into n from profiles p
   where p.id <> v_mgr
     and not exists (select 1 from departments d where d.manager_id = v_mgr and d.id = p.department_id);
  r := r || format('12. manager sees profiles OUTSIDE own department (want 0): %s %s', n, case when n = 0 then 'OK' else '<<< PROBLEM' end) || E'\n';
  begin
    perform decide_leave(v_req, 'approved', null);
    r := r || E'13. manager approves before HR (want FORBIDDEN): NOT BLOCKED <<< PROBLEM\n';
  exception when others then
    r := r || format('13. manager approves before HR (want FORBIDDEN): %s %s', sqlerrm, case when sqlerrm = 'FORBIDDEN' then 'OK' else '<<< PROBLEM' end) || E'\n';
  end;

  -- ===== HR =====
  perform set_config('request.jwt.claims', json_build_object('sub', v_hr, 'role', 'authenticated')::text, true);
  select count(*) into n from profiles;
  r := r || format('14. HR sees ALL profiles (want %s): %s %s', v_total_profiles, n, case when n = v_total_profiles then 'OK' else '<<< PROBLEM' end) || E'\n';
  begin
    perform decide_leave(v_req, 'rejected', '');
    r := r || E'15. HR rejects without note (want NOTE_REQUIRED): NOT BLOCKED <<< PROBLEM\n';
  exception when others then
    r := r || format('15. HR rejects without note (want NOTE_REQUIRED): %s %s', sqlerrm, case when sqlerrm = 'NOTE_REQUIRED' then 'OK' else '<<< PROBLEM' end) || E'\n';
  end;
  select status::text into v_status from decide_leave(v_req, 'approved', null);
  r := r || format('16. HR approves, status (want pending_manager, or approved if the department has no active manager): %s %s', v_status, case when v_status in ('pending_manager', 'approved') then 'OK' else '<<< PROBLEM' end) || E'\n';

  -- ===== MANAGER (second step) =====
  if v_status = 'pending_manager' then
    perform set_config('request.jwt.claims', json_build_object('sub', v_mgr, 'role', 'authenticated')::text, true);
    select status::text into v_status from decide_leave(v_req, 'approved', null);
    r := r || format('17. manager approves, status (want approved): %s %s', v_status, case when v_status = 'approved' then 'OK' else '<<< PROBLEM' end) || E'\n';
  end if;

  -- ===== EMPLOYEE (balance after approval) =====
  perform set_config('request.jwt.claims', json_build_object('sub', v_emp, 'role', 'authenticated')::text, true);
  select remaining_days into v_after from my_leave_balance();
  r := r || format('18. balance after approval (want %s): %s %s', v_before - v_days, v_after, case when v_after = v_before - v_days then 'OK' else '<<< PROBLEM' end) || E'\n';

  raise exception E'RLS TEST REPORT v2 (everything was rolled back, no data changed)\n\n%\nAll lines must end with OK.', r;
end $$;