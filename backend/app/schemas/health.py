"""Health response schemas."""

from pydantic import BaseModel


class HealthResponse(BaseModel):
    """Response model for the liveness endpoint."""

    status: str
    app: str
    environment: str


class ReadyResponse(BaseModel):
    """Response model for the system health endpoint."""

    status: str
    database: str
