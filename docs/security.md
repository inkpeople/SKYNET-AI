# Security and privacy baseline

## Non-negotiable controls

- Tenant isolation enforced in database policies and API authorization.
- Authentication and tenant membership validated server-side on every request.
- OAuth tokens and API keys stored only in server-side secret storage.
- No secrets, access tokens, personal data dumps or production database exports in Git.
- Least-privilege scopes for every integration.
- Audit log for agent decisions, tool calls, approvals and external side effects.
- Rate limits, request validation, abuse controls and safe error messages.
- Data retention and deletion procedures documented before public launch.

## Supabase API key policy

- Use `sb_publishable_...` for public/client identification and for this API's user-scoped Supabase Auth/PostgREST requests.
- Forward the signed-in user's Supabase Auth JWT separately in the `Authorization: Bearer` header. The JWT identifies the user; the publishable key does not.
- Do not use `sb_secret_...` for user-scoped requests: secret keys bypass Row Level Security.
- If privileged server-side operations are introduced, isolate them behind explicit authorization checks and store a dedicated secret key only in server-side secret storage. Never commit it or expose it to the browser.
- Do not disable legacy `anon` or `service_role` keys until every client, Edge Function, worker, webhook, cron job and deployed app version has been migrated and verified.
- Edge Functions need a deliberate migration: the new key environment variables are JSON dictionaries, and new keys are not JWTs. Do not assume replacing the string alone is sufficient.

## Human approval

Require explicit user approval before purchases, payments, paid bookings, external publishing, customer outreach at scale, ad budget changes, account/permission changes and destructive operations.

## Telegram Mini App

Validate Telegram WebApp init data on the backend using the official verification procedure and a freshness window. Never trust user ID, role, tenant or subscription claims sent from the browser without server-side verification.

## Release gate

Before production: threat model, authorization tests, cross-tenant isolation tests, secret scan, dependency scan, backup/restore test and documented incident response.
