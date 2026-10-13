-- PHASE 1 of 3: types, tables, indexes
-- =====================================================================
-- MasterScaff Attendance — Supabase schema v1
-- Run once, in order, on a fresh project (SQL Editor).
-- All writes go through the functions below; employees cannot write
-- to attendance / leave tables directly (no INSERT/UPDATE policies).
-- All times are computed on the server, Cairo timezone.
-- =====================================================================

create extension if not exists btree_gist;

-- ---------- Types ----------
create type app_role          as enum ('employee', 'hr');
create type account_status    as enum ('pending', 'active', 'rejected', 'disabled');
create type attendance_status as enum ('present', 'late');
create type leave_status      as enum ('pending_hr', 'pending_manager', 'approved', 'rejected', 'cancelled');

-- ---------- Tables ----------
-- A "department manager" is whoever is departments.manager_id (single source of truth).
create table departments (
  id         uuid primary key default gen_random_uuid(),
  name       text not null unique,
  manager_id uuid,
  created_at timestamptz not null default now()
);

create table profiles (
  id            uuid primary key references auth.users(id) on delete restrict,
  employee_code text unique,
  name          text not null,
  email         text not null,
  role          app_role not null default 'employee',
  status        account_status not null default 'pending',
  department_id uuid references departments(id) on delete set null,
  created_at    timestamptz not null default now()
);

alter table departments
  add constraint departments_manager_fk
  foreign key (manager_id) references profiles(id) on delete set null;

-- Single-row settings, edited by HR only.
-- Late = check-in after (work_start + grace_minutes).
-- Seed values below are PLACEHOLDERS: HR must set the real ones.
create table settings (
  id                int primary key default 1 check (id = 1),
  work_start        time not null default '08:00',
  grace_minutes     int  not null default 15 check (grace_minutes >= 0),
  deduction_after   time not null default '09:00',
  yearly_leave_days int  not null default 21 check (yearly_leave_days >= 0),
  weekend_days      int[] not null default '{5,6}',   -- ISO: Mon=1 ... Sun=7
  updated_by        uuid references profiles(id),
  updated_at        timestamptz not null default now()
);
insert into settings default values;

create table holidays (
  id           uuid primary key default gen_random_uuid(),
  holiday_date date not null unique,
  name         text not null
);

create table attendance (
  id             uuid primary key default gen_random_uuid(),
  employee_id    uuid not null references profiles(id) on delete restrict,
  work_date      date not null,
  check_in       timestamptz not null default now(),
  check_out      timestamptz,
  check_in_lat   numeric(9,6) not null check (check_in_lat between -90 and 90),
  check_in_lng   numeric(9,6) not null check (check_in_lng between -180 and 180),
  check_out_lat  numeric(9,6) check (check_out_lat between -90 and 90),
  check_out_lng  numeric(9,6) check (check_out_lng between -180 and 180),
  source         text not null default 'mobile' check (source = 'mobile'),
  status         attendance_status not null,
  deduction_flag boolean not null default false,   -- flag only, no amount
  edited_by      uuid references profiles(id),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  constraint attendance_one_per_day  unique (employee_id, work_date),
  constraint attendance_out_after_in check (check_out is null or check_out > check_in)
);
create index attendance_work_date_idx on attendance (work_date);

create table leave_requests (
  id            uuid primary key default gen_random_uuid(),
  employee_id   uuid not null references profiles(id) on delete restrict,
  start_date    date not null,
  end_date      date not null,
  days          int  not null check (days > 0),
  comment       text not null check (length(btrim(comment)) > 0),
  needs_manager boolean not null,
  status        leave_status not null default 'pending_hr',
  created_at    timestamptz not null default now(),
  constraint leave_dates_ok check (
    end_date >= start_date and extract(year from start_date) = extract(year from end_date)
  ),
  constraint leave_no_overlap exclude using gist (
    employee_id with =,
    daterange(start_date, end_date, '[]') with &&
  ) where (status in ('pending_hr', 'pending_manager', 'approved'))
);
create index leave_requests_emp_idx on leave_requests (employee_id, status);

create table leave_approvals (
  id         uuid primary key default gen_random_uuid(),
  request_id uuid not null references leave_requests(id) on delete cascade,
  step       text not null check (step in ('hr', 'manager')),
  decision   text not null check (decision in ('approved', 'rejected')),
  decided_by uuid not null references profiles(id),
  note       text,
  decided_at timestamptz not null default now(),
  unique (request_id, step)
);

create table audit_log (
  id        bigint generated always as identity primary key,
  actor_id  uuid,
  action    text not null,
  entity    text not null,
  entity_id text,
  before    jsonb,
  after     jsonb,
  reason    text,
  created_at timestamptz not null default now()
);

create index profiles_department_idx on profiles (department_id);