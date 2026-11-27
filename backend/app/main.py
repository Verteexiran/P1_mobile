"""FastAPI application factory and entrypoint."""

import logging

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1 import TAGS_METADATA, api_router
from app.core.config import settings
from app.core.errors import register_exception_handlers
from app.core.middleware import RequestIdMiddleware

logging.basicConfig(level=settings.log_level.upper())

OPENAPI_DESCRIPTION = """\
Test-P1 backend API (v1). All endpoints return JSON.

**Versioning** — everything lives under `/api/v1`; v1 changes are additive only.

**Authentication** — `Authorization: Bearer <access_token>` from
signup/login/refresh. Identity never appears in request bodies.

**Errors** — every failure uses one envelope:
`{"error": {"code", "message", "request_id", "details"}}`.
`request_id` matches the `X-Request-ID` response header.

**Status** — Task A3 froze the contracts; every operation is now implemented
(auth A4, profile A5, records A6, sync A7, analytics A8, AI A9).
`501 not_implemented` is retired — no endpoint declares or returns it. See
`docs/api/mobile-contract.md` for the full mobile contract.
"""


def create_app() -> FastAPI:
    """Create and configure the FastAPI application."""
    app = FastAPI(
        title=settings.app_name,
        version=settings.app_version,
        description=OPENAPI_DESCRIPTION,
        openapi_tags=TAGS_METADATA,
    )
    app.add_middleware(
        CORSMiddleware,
        allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.add_middleware(RequestIdMiddleware)
    register_exception_handlers(app)
    app.include_router(api_router)
    return app


app = create_app()


@app.get("/", include_in_schema=False)
def root() -> dict:
    """Return a minimal root payload pointing to the health endpoint."""
    return {"app": settings.app_name, "health": f"{settings.api_v1_prefix}/health"}
