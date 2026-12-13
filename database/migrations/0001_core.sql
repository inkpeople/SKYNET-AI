-- SKYNET AI core schema (Supabase PostgreSQL)
-- Apply only to a dedicated SKYNET AI database after reviewing the target project.
-- Authentication identities are managed by Supabase Auth; this migration stores app tenancy.

create extension if not exists pgcrypto;

create type public.tenant_member_role as enum ('owner', 'admin', 'operator', 'viewer');
create type public.record_status as enum ('active', 'suspended', 'archived');
create type public.agent_task_status as enum ('queued', 'running', 'waiting_approval', 'succeeded', 'failed', 'cancelled');
create type public.approval_status as enum ('pending', 'approved', 'rejected', 'expired');

create table public.user_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  locale text not null default 'ru',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.tenants (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 120),
  status public.record_status not null default 'active',
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.tenant_memberships (
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.tenant_member_role not null default 'viewer',
  status public.record_status not null default 'active',
  invited_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  primary key (tenant_id, user_id)
);

create index tenant_memberships_user_idx on public.tenant_memberships(user_id);

create table public.agent_tasks (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  requested_by uuid not null references auth.users(id),
  department_id text not null,
  agent_id text,
  input jsonb not null default '{}'::jsonb,
  result jsonb,
  status public.agent_task_status not null default 'queued',
  idempotency_key text,
  error_code text,
  created_at timestamptz not null default now(),
  started_at timestamptz,
  completed_at timestamptz,
  unique (tenant_id, idempotency_key)
);

create index agent_tasks_tenant_created_idx on public.agent_tasks(tenant_id, created_at desc);
create index agent_tasks_status_idx on public.agent_tasks(status, created_at);

create table public.action_approvals (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  task_id uuid references public.agent_tasks(id) on delete set null,
  requested_by uuid not null references auth.users(id),
  action_type text not null,
  action_payload jsonb not null,
  status public.approval_status not null default 'pending',
  decided_by uuid references auth.users(id),
  decision_note text,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  decided_at timestamptz
);

create index action_approvals_tenant_status_idx on public.action_approvals(tenant_id, status, created_at desc);

create table public.audit_events (
  id bigint generated always as identity primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  actor_user_id uuid references auth.users(id),
  actor_type text not null default 'user' check (actor_type in ('user', 'agent', 'system')),
  event_type text not null,
  resource_type text,
  resource_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index audit_events_tenant_created_idx on public.audit_events(tenant_id, created_at desc);

-- Keep narrowly scoped SECURITY DEFINER helpers outside exposed public schema.
-- Their fixed empty search_path and fully qualified references prevent search_path injection.
create schema if not exists app_private;
revoke all on schema app_private from public, anon, authenticated;
grant usage on schema app_private to authenticated;

create or replace function app_private.is_active_tenant_member(target_tenant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1
    from public.tenant_memberships m
    where m.tenant_id = target_tenant
      and m.user_id = auth.uid()
      and m.status = 'active'
  );
$$;

create or replace function app_private.is_tenant_creator(target_tenant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1 from public.tenants t
    where t.id = target_tenant and t.created_by = auth.uid()
  );
$$;

create or replace function app_private.is_tenant_owner(target_tenant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1
    from public.tenant_memberships m
    where m.tenant_id = target_tenant
      and m.user_id = auth.uid()
      and m.role = 'owner'
      and m.status = 'active'
  );
$$;

create or replace function app_private.is_tenant_admin(target_tenant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1
    from public.tenant_memberships m
    where m.tenant_id = target_tenant
      and m.user_id = auth.uid()
      and m.role in ('owner', 'admin')
      and m.status = 'active'
  );
$$;

revoke all on function app_private.is_active_tenant_member(uuid) from public, anon;
revoke all on function app_private.is_tenant_creator(uuid) from public, anon;
revoke all on function app_private.is_tenant_owner(uuid) from public, anon;
revoke all on function app_private.is_tenant_admin(uuid) from public, anon;
grant execute on function app_private.is_active_tenant_member(uuid) to authenticated;
grant execute on function app_private.is_tenant_creator(uuid) to authenticated;
grant execute on function app_private.is_tenant_owner(uuid) to authenticated;
grant execute on function app_private.is_tenant_admin(uuid) to authenticated;

alter table public.user_profiles enable row level security;
alter table public.tenants enable row level security;
alter table public.tenant_memberships enable row level security;
alter table public.agent_tasks enable row level security;
alter table public.action_approvals enable row level security;
alter table public.audit_events enable row level security;

create policy "users read own profile" on public.user_profiles
  for select to authenticated using (user_id = auth.uid());
create policy "users insert own profile" on public.user_profiles
  for insert to authenticated with check (user_id = auth.uid());
create policy "users update own profile" on public.user_profiles
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "members read tenant" on public.tenants
  for select to authenticated using (app_private.is_active_tenant_member(id));
create policy "authenticated create tenant" on public.tenants
  for insert to authenticated with check (created_by = auth.uid());
create policy "tenant admins update tenant" on public.tenants
  for update to authenticated using (app_private.is_tenant_admin(id))
  with check (app_private.is_active_tenant_member(id));

create policy "members read memberships" on public.tenant_memberships
  for select to authenticated using (app_private.is_active_tenant_member(tenant_id));
create policy "tenant creator bootstraps owner membership" on public.tenant_memberships
  for insert to authenticated with check (
    user_id = auth.uid()
    and role = 'owner'
    and app_private.is_tenant_creator(tenant_id)
  );
create policy "owners manage memberships" on public.tenant_memberships
  for all to authenticated using (app_private.is_tenant_owner(tenant_id))
  with check (app_private.is_tenant_owner(tenant_id));

create policy "members read agent tasks" on public.agent_tasks
  for select to authenticated using (app_private.is_active_tenant_member(tenant_id));
create policy "members create own agent tasks" on public.agent_tasks
  for insert to authenticated with check (
    requested_by = auth.uid() and app_private.is_active_tenant_member(tenant_id)
  );

create policy "members read approvals" on public.action_approvals
  for select to authenticated using (app_private.is_active_tenant_member(tenant_id));
create policy "members request approvals" on public.action_approvals
  for insert to authenticated with check (
    requested_by = auth.uid() and app_private.is_active_tenant_member(tenant_id)
  );
create policy "admins decide approvals" on public.action_approvals
  for update to authenticated using (app_private.is_tenant_admin(tenant_id))
  with check (app_private.is_tenant_admin(tenant_id));

create policy "members read audit events" on public.audit_events
  for select to authenticated using (app_private.is_active_tenant_member(tenant_id));
create policy "members append audit events" on public.audit_events
  for insert to authenticated with check (app_private.is_active_tenant_member(tenant_id));


-- Explicit privileges for PostgREST's authenticated role; RLS remains the row-level gate.
grant usage on schema public to authenticated;
grant usage on type public.tenant_member_role to authenticated;
grant usage on type public.record_status to authenticated;
grant usage on type public.agent_task_status to authenticated;
grant usage on type public.approval_status to authenticated;

grant select, insert, update on public.user_profiles to authenticated;
grant select, insert, update on public.tenants to authenticated;
grant select, insert, update, delete on public.tenant_memberships to authenticated;
grant select, insert on public.agent_tasks to authenticated;
grant select, insert, update on public.action_approvals to authenticated;
grant select, insert on public.audit_events to authenticated;

-- No UPDATE or DELETE policy is intentionally defined for audit_events.


-- Atomic tenant bootstrap: the authenticated caller becomes the first owner.
create or replace function public.create_tenant(tenant_name text)
returns table (id uuid, name text, status public.record_status, created_at timestamptz)
language plpgsql
security invoker
set search_path = public
as $$
declare
  new_tenant_id uuid;
begin
  if auth.uid() is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;
  if tenant_name is null or length(trim(tenant_name)) < 1 or length(trim(tenant_name)) > 120 then
    raise exception 'invalid_tenant_name' using errcode = '22023';
  end if;

  insert into public.tenants (name, created_by)
  values (trim(tenant_name), auth.uid())
  returning tenants.id into new_tenant_id;

  insert into public.tenant_memberships (tenant_id, user_id, role)
  values (new_tenant_id, auth.uid(), 'owner');

  return query
    select t.id, t.name, t.status, t.created_at
    from public.tenants t
    where t.id = new_tenant_id;
end;
$$;

revoke all on function public.create_tenant(text) from public;
grant execute on function public.create_tenant(text) to authenticated;
