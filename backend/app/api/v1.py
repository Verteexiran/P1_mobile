"""API v1 router aggregation, tags, and shared error responses."""

from fastapi import APIRouter

from app.api import ai, analytics, auth, devices, profile, records, reports, sync
from app.api.health import router as health_router
from app.core.errors import ApiError

# Every business endpoint can fail with these; attached to all operations
# so the generated OpenAPI document is complete (see docs/api/openapi-notes.md).
# Task A10 implements the last two routers (devices, reports): no operation
# in the frozen contract emits 501 anymore.
ERROR_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}

# Public auth endpoints never require credentials (no 401 at the router level;
# individual auth operations add their own 401/409/429 declarations — Task A4).
PUBLIC_RESPONSES: dict[int, dict[str, object]] = {
    422: {"model": ApiError, "description": "Request validation failed."},
}

# Profile is implemented (Task A5): no 501, credential/validation codes only.
PROFILE_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}

# Auth is implemented (Task A4): no 501, credential/rate-limit codes declared.
AUTH_RESPONSES: dict[int, dict[str, object]] = {
    422: {"model": ApiError, "description": "Request validation failed."},
}
AUTH_PROTECTED_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}

TAGS_METADATA = [
    {"name": "system", "description": "Liveness and readiness probes."},
    {"name": "auth", "description": "Signup, verification, login, logout, refresh, password."},
    {"name": "profile", "description": "Read and update the authenticated user's profile."},
    {"name": "health", "description": "Canonical health record retrieval, creation, filtering."},
    {"name": "devices", "description": "Device registration, status, and health sources."},
    {"name": "sync", "description": "Sync status, explicit upload, incremental download."},
    {"name": "analytics", "description": "Readiness results, trends, and summary data."},
    {"name": "ai", "description": "AI capability status and message contracts."},
    {"name": "reports", "description": "Report requests, metadata, status, retrieval."},
]

api_router = APIRouter(prefix="/api/v1")
api_router.include_router(health_router)

api_router.include_router(auth.router, responses=AUTH_RESPONSES)
api_router.include_router(auth.router_protected, responses=AUTH_PROTECTED_RESPONSES)
api_router.include_router(profile.router, responses=profile.PROFILE_RESPONSES)
api_router.include_router(records.router, responses=records.HEALTH_RESPONSES)
api_router.include_router(devices.router, responses=devices.DEVICE_RESPONSES)
api_router.include_router(sync.router, responses=sync.SYNC_RESPONSES)
api_router.include_router(analytics.router, responses=analytics.ANALYTICS_RESPONSES)
api_router.include_router(ai.router, responses=ai.AI_RESPONSES)
api_router.include_router(reports.router, responses=reports.REPORT_RESPONSES)
