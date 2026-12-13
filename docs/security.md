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

## Human approval

Require explicit user approval before purchases, payments, paid bookings, external publishing, customer outreach at scale, ad budget changes, account/permission changes and destructive operations.

## Telegram Mini App

Validate Telegram WebApp init data on the backend using the official verification procedure and a freshness window. Never trust user ID, role, tenant or subscription claims sent from the browser without server-side verification.

## Release gate

Before production: threat model, authorization tests, cross-tenant isolation tests, secret scan, dependency scan, backup/restore test and documented incident response.
