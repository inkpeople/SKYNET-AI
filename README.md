# SKYNET AI

Universal AI-agent platform for business and personal workflows.

**Product surfaces**
- Telegram Mini App — primary command center.
- Web application — onboarding, workspace, integrations, billing and administration.

Both surfaces use the same API, identity, tenant boundaries and agent orchestration layer.

## Repository layout

- `apps/api` — FastAPI backend and orchestration API.
- `apps/web` — Next.js web app and Telegram Mini App shell.
- `packages/agents` — versioned agent/department registry.
- `database/migrations` — PostgreSQL schema and migrations.
- `docs` — architecture, agent catalogue, security and roadmap.

## Current status

The project is in an early foundation stage. The API now validates Supabase access tokens, exposes the agent registry, lists/creates tenant workspaces, and stores tenant-scoped agent tasks through PostgREST with RLS. Task execution workers, model orchestration, external integrations, billing and production deployment are **not yet implemented**.

The SQL migration is committed but has **not** been applied to a live database. The API has not yet been deployed or verified against a configured Supabase project.

## Core principles

1. One Director coordinates specialized role-based agents.
2. Tenant isolation is mandatory: one customer's data must never be visible to another.
3. Agents receive only the tools and permissions required for their role.
4. Spending money, publishing, booking paid services, changing ad budgets and placing orders require explicit approval by default.
5. Every consequential action must be auditable.
6. Integrations are enabled only after API capability and platform-policy review.

## Local development

Backend:
```bash
cd apps/api
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

Frontend:
```bash
cd apps/web
npm install
npm run dev
```

Copy `.env.example` to `.env` and configure credentials locally. Never commit secrets.

See [Architecture](docs/architecture.md), [Agent catalogue](docs/agents.md), [Security](docs/security.md), and [Roadmap](docs/roadmap.md).
