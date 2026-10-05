"""Liveness and readiness endpoints."""

import logging

from fastapi import APIRouter
from sqlalchemy import text

from app.core.config import settings
from app.db.session import engine
from app.schemas.health import HealthResponse, ReadyResponse

logger = logging.getLogger(__name__)
router = APIRouter(tags=["health"])


@router.get("/health", response_model=HealthResponse)
def health() -> HealthResponse:
    """Return application liveness information."""
    logger.info("health check requested")
    return HealthResponse(status="ok", app=settings.app_name, environment=settings.app_env)


@router.get("/ready", response_model=ReadyResponse)
def ready() -> ReadyResponse:
    """Return readiness information including a lightweight SQLite check."""
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))
        database = "ok"
    except Exception:  # pragma: no cover - defensive, surfaced in response
        logger.exception("readiness database check failed")
        database = "error"
    return ReadyResponse(status="ok" if database == "ok" else "degraded", database=database)
