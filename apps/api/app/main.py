import json
import os
from pathlib import Path
from typing import Any

import httpx
from fastapi import Depends, FastAPI, Header, HTTPException, Request, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

SUPABASE_URL = os.getenv("SUPABASE_URL", "").rstrip("/")
# Supabase's modern publishable key is public/low-privilege. User access is
# still authorized by the separate Supabase Auth JWT forwarded per request.
SUPABASE_PUBLISHABLE_KEY = os.getenv("SUPABASE_PUBLISHABLE_KEY", "")
SUPABASE_TIMEOUT = float(os.getenv("SUPABASE_TIMEOUT_SECONDS", "12"))
REGISTRY_PATH = Path(__file__).resolve().parents[3] / "packages" / "agents" / "registry.json"

app = FastAPI(
    title="SKYNET AI API",
    version="0.3.0",
    description="Shared API for the SKYNET AI web app and Telegram Mini App.",
)

origins = [
    item.strip()
    for item in os.getenv("CORS_ORIGINS", "http://localhost:3000").split(",")
    if item.strip()
]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Idempotency-Key"],
)


class TenantCreate(BaseModel):
    name: str = Field(min_length=1, max_length=120)


class TaskCreate(BaseModel):
    tenant_id: str
    department_id: str = Field(min_length=1, max_length=80)
    agent_id: str | None = Field(default=None, max_length=100)
    input: dict[str, Any] = Field(default_factory=dict)


def require_supabase_config() -> None:
    if not SUPABASE_URL or not SUPABASE_PUBLISHABLE_KEY:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Authentication service is not configured.",
        )


async def current_user(authorization: str | None = Header(default=None)) -> dict[str, Any]:
    require_supabase_config()
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(status_code=401, detail="Bearer access token is required.")

    token = authorization.split(" ", 1)[1].strip()
    if not token:
        raise HTTPException(status_code=401, detail="Bearer access token is required.")

    headers = {"apikey": SUPABASE_PUBLISHABLE_KEY, "Authorization": f"Bearer {token}"}
    try:
        async with httpx.AsyncClient(timeout=SUPABASE_TIMEOUT) as client:
            response = await client.get(f"{SUPABASE_URL}/auth/v1/user", headers=headers)
    except httpx.HTTPError as exc:
        raise HTTPException(status_code=503, detail="Authentication provider unavailable.") from exc

    if response.status_code != 200:
        raise HTTPException(status_code=401, detail="Invalid or expired access token.")
    user = response.json()
    if not user.get("id"):
        raise HTTPException(status_code=401, detail="Authentication provider returned no user.")
    return {"id": user["id"], "email": user.get("email"), "user_metadata": user.get("user_metadata", {})}


async def supabase_request(
    method: str,
    path: str,
    token: str,
    *,
    payload: dict[str, Any] | None = None,
    params: dict[str, str] | None = None,
    prefer: str | None = None,
) -> Any:
    # Forward the user's JWT so Postgres evaluates the authenticated role and RLS.
    # Do not use a secret key here: it would bypass RLS.
    headers = {
        "apikey": SUPABASE_PUBLISHABLE_KEY,
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
    }
    if prefer:
        headers["Prefer"] = prefer
    try:
        async with httpx.AsyncClient(timeout=SUPABASE_TIMEOUT) as client:
            response = await client.request(
                method,
                f"{SUPABASE_URL}/rest/v1/{path}",
                headers=headers,
                json=payload,
                params=params,
            )
    except httpx.HTTPError as exc:
        raise HTTPException(status_code=503, detail="Database service unavailable.") from exc

    if response.status_code >= 400:
        # Keep database internals and SQL details out of public API responses.
        if response.status_code in (401, 403):
            raise HTTPException(status_code=403, detail="You do not have permission for this operation.")
        if response.status_code == 409:
            raise HTTPException(status_code=409, detail="A conflicting record already exists.")
        if response.status_code == 400:
            raise HTTPException(status_code=400, detail="The submitted data was rejected.")
        raise HTTPException(status_code=502, detail="Database operation failed.")
    if not response.content:
        return None
    return response.json()


def load_registry() -> dict[str, Any]:
    try:
        return json.loads(REGISTRY_PATH.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise HTTPException(status_code=503, detail="Agent registry is unavailable.") from exc


def validate_agent_target(department_id: str, agent_id: str | None) -> None:
    registry = load_registry()
    departments = {item["id"]: item for item in registry.get("departments", [])}
    department = departments.get(department_id)
    if not department:
        raise HTTPException(status_code=422, detail="Unknown department.")
    if agent_id and agent_id not in department.get("agents", []):
        raise HTTPException(status_code=422, detail="Agent does not belong to this department.")


def bearer_token(authorization: str | None) -> str:
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(status_code=401, detail="Bearer access token is required.")
    token = authorization.split(" ", 1)[1].strip()
    if not token:
        raise HTTPException(status_code=401, detail="Bearer access token is required.")
    return token


@app.get("/health", tags=["system"])
async def health() -> dict[str, str]:
    return {"status": "ok", "service": "skynet-ai-api"}


@app.get("/v1/platform", tags=["platform"])
async def platform_info() -> dict[str, str]:
    return {
        "name": "SKYNET AI",
        "status": "core_api",
        "message": "Authentication and tenant-scoped API routes are available when Supabase is configured.",
    }


@app.get("/v1/auth/me", tags=["authentication"])
async def who_am_i(user: dict[str, Any] = Depends(current_user)) -> dict[str, Any]:
    return {"user": user}


@app.get("/v1/agents/registry", tags=["agents"])
async def agent_registry(_: dict[str, Any] = Depends(current_user)) -> dict[str, Any]:
    return load_registry()


@app.get("/v1/tenants", tags=["tenants"])
async def list_tenants(
    request: Request,
    user: dict[str, Any] = Depends(current_user),
) -> Any:
    token = bearer_token(request.headers.get("authorization"))
    return await supabase_request(
        "GET",
        "tenants",
        token,
        params={"select": "id,name,status,created_at", "order": "created_at.desc"},
    )


@app.post("/v1/tenants", tags=["tenants"], status_code=201)
async def create_tenant(
    body: TenantCreate,
    request: Request,
    user: dict[str, Any] = Depends(current_user),
) -> Any:
    token = bearer_token(request.headers.get("authorization"))
    rows = await supabase_request(
        "POST",
        "rpc/create_tenant",
        token,
        payload={"tenant_name": body.name.strip()},
    )
    return {"tenant": rows[0] if isinstance(rows, list) and rows else rows, "created_by": user["id"]}


@app.post("/v1/tasks", tags=["director"], status_code=202)
async def create_agent_task(
    body: TaskCreate,
    request: Request,
    user: dict[str, Any] = Depends(current_user),
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
) -> Any:
    validate_agent_target(body.department_id, body.agent_id)
    token = bearer_token(request.headers.get("authorization"))
    task = {
        "tenant_id": body.tenant_id,
        "requested_by": user["id"],
        "department_id": body.department_id,
        "agent_id": body.agent_id,
        "input": body.input,
        "idempotency_key": idempotency_key,
    }
    rows = await supabase_request(
        "POST",
        "agent_tasks",
        token,
        payload=task,
        params={"select": "id,tenant_id,department_id,agent_id,status,created_at"},
        prefer="return=representation",
    )
    return {"task": rows[0] if isinstance(rows, list) and rows else rows, "execution": "not_started"}
