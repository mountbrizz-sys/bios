-- Bios keep-alive: a real database write the daily GitHub Action can make.
--
-- Free-tier projects pause after a week of "too little user database
-- activity". An anon read that RLS blocks (the old ping) wasn't enough —
-- the project paused on 2026-12-04 despite daily HTTP 200s. This gives the
-- workflow a tiny UPDATE to run instead.
--
-- Run once in Supabase Dashboard → SQL Editor. Safe to re-run.
--
-- Safety: the table has RLS on and no policies, so nobody can read or
-- write it through the API directly. The only thing the public anon key
-- can do is call keepalive_ping(), which bumps one timestamp and counter.

create table if not exists public.keepalive (
  id        int primary key default 1 check (id = 1),
  pinged_at timestamptz not null default now(),
  pings     bigint not null default 0
);

insert into public.keepalive (id) values (1) on conflict (id) do nothing;

alter table public.keepalive enable row level security;

create or replace function public.keepalive_ping()
returns timestamptz
language sql
security definer
set search_path = public
as $$
  update public.keepalive
     set pinged_at = now(), pings = pings + 1
   where id = 1
  returning pinged_at;
$$;

revoke all on function public.keepalive_ping() from public;
grant execute on function public.keepalive_ping() to anon;
