from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(
    title="SKYNET AI API",
    version="0.1.0",
    description="Shared API for the SKYNET AI web app and Telegram Mini App.",
)

# Restrict this list to deployed client origins before production.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000"],
    allow_credentials=True,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)


@app.get("/health", tags=["system"])
async def health() -> dict[str, str]:
    return {"status": "ok", "service": "skynet-ai-api"}


@app.get("/v1/platform", tags=["platform"])
async def platform_info() -> dict[str, str]:
    return {
        "name": "SKYNET AI",
        "status": "scaffold",
        "message": "Agent execution and integrations are not enabled yet.",
    }
