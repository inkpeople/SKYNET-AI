# Roadmap

## Phase 0 — Foundation (current)
- [x] Create standalone repository and initial structure.
- [x] Document product surfaces, agent catalogue, architecture and security principles.
- [ ] Confirm repository visibility and project ownership settings.
- [ ] Choose production environments and secret manager.

## Phase 1 — Platform core
- [ ] Authentication and tenant/workspace model.
- [ ] PostgreSQL schema and row-level security.
- [ ] Agent registry and Director request router.
- [ ] Approval workflow and immutable audit trail.
- [ ] Background job queue, retries and idempotency.
- [ ] Basic web workspace and Telegram Mini App shell.

## Phase 2 — First working vertical
- [ ] Connect one messaging channel in read-only mode.
- [ ] Build lead inbox and draft-reply workflow.
- [ ] Add human approval and send action.
- [ ] Add integration health and usage reporting.
- [ ] Automated tests and end-to-end acceptance checks.

## Phase 3 — Departments
- [ ] Social Media and Creative Studio.
- [ ] Sales & Customer Communication.
- [ ] Ads & Growth.
- [ ] Personal Secretary and Schedule & Bookings.
- [ ] Shopping & Orders.
- [ ] Business Analytics and Agent Management.

## Phase 4 — SaaS readiness
- [ ] Billing and plans.
- [ ] Tenant-level usage budgets and quotas.
- [ ] Onboarding and integration connection flows.
- [ ] Data export/deletion and retention controls.
- [ ] Monitoring, backups, incident response and production hardening.

## Release discipline

A role shown in the UI is not a completed feature. Each capability must pass integration tests, permission checks, failure-path tests and user acceptance before being marked live.
