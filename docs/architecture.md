# SKYNET AI — Architecture

## Product topology

Telegram Mini App and the standalone website are two clients of one platform. They must not maintain separate business logic or data stores.

```
Telegram Mini App ─┐
                   ├── Web/API Gateway ── Auth + Tenant Context
Next.js Website ──┘                         │
                                            ├── Agent Director
                                            │    ├── Role registry
                                            │    ├── Policy/approval engine
                                            │    ├── Tool adapters
                                            │    └── Job queue + workers
                                            │
                                            ├── PostgreSQL / Supabase
                                            ├── Object storage
                                            └── Integration adapters
                                                 ├── Telegram
                                                 ├── VK
                                                 ├── Instagram
                                                 └── Threads
```

## Initial technology direction

- Web and Mini App: Next.js + TypeScript.
- API: Python + FastAPI.
- Data: PostgreSQL (Supabase-compatible), with row-level security.
- Hosting direction: Vercel for web; persistent API/workers on Render or another suitable runtime.
- AI: model provider behind an internal adapter; provider credentials are server-side only.
- Async work: durable queue with retries, idempotency keys and dead-letter handling.

This is a proposed scaffold, not a deployed system. Final hosting, provider and queue choices must be validated before production.

## Agent execution

The Director receives a user request, resolves tenant and actor identity, classifies intent, checks policy, selects an agent from the registry, and dispatches a bounded task. Agents return structured results and proposed actions. The policy layer blocks unauthorized actions and routes approval-required actions back to the user.

A department/agent entry is a role configuration, not necessarily a separate model process. Shared runtime with scoped instructions and tools keeps cost and operational complexity manageable.

## Multi-tenancy

Every business object is scoped by `tenant_id`. User identity, tenant membership and role are resolved server-side; never trust tenant IDs supplied by a client without membership validation. Database policies must enforce isolation independently of application checks.

## Approval model

Default approval required for:
- publishing or deleting content;
- sending messages to external customers;
- spending money or changing advertising budgets;
- paid bookings, purchases and subscriptions;
- changing account permissions, credentials or connected accounts;
- irreversible or high-impact operations.

Read-only research and draft preparation may run without approval where permissions allow.

## Reliability

All external actions should use idempotency keys where supported, bounded retries with backoff, rate-limit handling, audit events, timeouts and explicit failure states. Never report success based only on a request being queued.

## Security

See [Security](security.md). Secrets must be stored in a server-side secret manager/environment, never in source control or browser storage.


## Implemented API foundation (0.2)

The FastAPI scaffold now includes these Supabase-backed routes:

- `GET /v1/auth/me` — validates the caller's Supabase access token against Supabase Auth.
- `GET /v1/agents/registry` — returns the versioned role catalogue to an authenticated user.
- `GET /v1/tenants` — lists only organizations visible under the caller's database RLS policies.
- `POST /v1/tenants` — calls the transactional `create_tenant` database function; the creator becomes the first owner.
- `POST /v1/tasks` — validates the requested department/agent against the registry and inserts a tenant-scoped queued task.

The API forwards the user's access token to Supabase PostgREST. It does not use a service-role key, so row-level security remains active. A task is only queued in the database; no worker or model execution is connected yet.

Required backend environment:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY` (public anon/publishable key; never service_role)
- `CORS_ORIGINS` (comma-separated exact origins)

Apply the SQL migration to a dedicated SKYNET AI Supabase project before enabling these routes. The migration has not been applied or exercised against a live database yet.
