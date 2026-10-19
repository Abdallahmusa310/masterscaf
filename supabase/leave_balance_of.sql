-- Leave balance of ONE employee (current year). Allowed for the employee
-- themselves, HR, and the manager of that employee's department.
-- Returns no rows when the caller is not allowed.
create or replace function leave_balance_of(p_employee uuid)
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
    on r.employee_id = p_employee
   and extract(year from r.start_date) = extract(year from cairo_today())
  where s.id = 1
    and is_active_user()
    and (p_employee = auth.uid() or is_hr() or is_manager_of(p_employee))
  group by s.yearly_leave_days
$$;

revoke execute on function leave_balance_of(uuid) from public, anon;
grant execute on function leave_balance_of(uuid) to authenticated;
