-- Clinic Diary database (Supabase / Postgres)
-- Run once in the Supabase SQL editor. Safe to re-run.
--
-- Who can do what:
--   * Doctors (emails listed in public.staff), once signed in: read and write everything.
--   * Anyone on the public booking page: can ADD a booking request, nothing else.
--     They cannot read requests, patients, appointments or visits.

create extension if not exists pgcrypto;

-- ---------- staff allowlist ----------
create table if not exists public.staff (
  email text primary key
);

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.staff
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;
grant execute on function public.is_staff() to anon, authenticated;

-- ---------- clinic records (each row holds one record as JSON) ----------
create table if not exists public.patients     (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.appointments (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.visits       (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.settings     (id int primary key default 1 check (id = 1), data jsonb not null, updated_at timestamptz not null default now());

-- ---------- booking requests from the public page ----------
create table if not exists public.booking_requests (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  patient_name text not null check (char_length(patient_name) between 1 and 80),
  phone text not null check (char_length(phone) between 6 and 20),
  booked_by text check (char_length(booked_by) <= 80),
  relation text check (char_length(relation) <= 40),
  first_visit boolean not null default false,
  doctor smallint check (doctor in (0, 1)),
  preferred_date date not null,
  slot text not null check (slot in ('morning', 'evening')),
  lang text check (lang in ('en', 'mr')),
  status text not null default 'new' check (status in ('new', 'confirmed', 'declined')),
  appointment_id text
);

-- ---------- row level security ----------
alter table public.staff            enable row level security;
alter table public.patients         enable row level security;
alter table public.appointments     enable row level security;
alter table public.visits           enable row level security;
alter table public.settings         enable row level security;
alter table public.booking_requests enable row level security;

drop policy if exists staff_read on public.staff;
create policy staff_read on public.staff for select to authenticated using (public.is_staff());

drop policy if exists staff_all on public.patients;
create policy staff_all on public.patients for all to authenticated using (public.is_staff()) with check (public.is_staff());
drop policy if exists staff_all on public.appointments;
create policy staff_all on public.appointments for all to authenticated using (public.is_staff()) with check (public.is_staff());
drop policy if exists staff_all on public.visits;
create policy staff_all on public.visits for all to authenticated using (public.is_staff()) with check (public.is_staff());
drop policy if exists staff_all on public.settings;
create policy staff_all on public.settings for all to authenticated using (public.is_staff()) with check (public.is_staff());

drop policy if exists staff_manage on public.booking_requests;
create policy staff_manage on public.booking_requests for all to authenticated using (public.is_staff()) with check (public.is_staff());

-- The public may only add a fresh request. No select policy for anon, so nothing can be read back.
drop policy if exists public_request on public.booking_requests;
create policy public_request on public.booking_requests for insert to anon, authenticated
  with check (status = 'new' and appointment_id is null);

-- ---------- basic checks and flood protection on new requests ----------
create or replace function public.check_request() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.preferred_date < current_date or new.preferred_date > current_date + 90 then
    raise exception 'Please choose a date in the next 90 days';
  end if;
  if (select count(*) from public.booking_requests
      where phone = new.phone and created_at > now() - interval '10 minutes') >= 2 then
    raise exception 'Too many requests from this number. Please try again later.';
  end if;
  if (select count(*) from public.booking_requests where created_at > now() - interval '1 hour') >= 60 then
    raise exception 'Too many requests right now. Please try again later.';
  end if;
  return new;
end $$;

drop trigger if exists check_request on public.booking_requests;
create trigger check_request before insert on public.booking_requests
  for each row execute function public.check_request();

-- ---------- live updates between the two doctors' phones ----------
do $$
declare t text;
begin
  foreach t in array array['patients', 'appointments', 'visits', 'settings', 'booking_requests'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- ---------- who may sign in (replace with the doctors' emails) ----------
-- insert into public.staff (email) values ('doctor.one@example.com'), ('doctor.two@example.com')
--   on conflict do nothing;
