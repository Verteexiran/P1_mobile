"""Report contract: request, metadata/status, and full retrieval.

Task A10 implements the handlers behind these shapes. The frozen A3
request/response envelope is unchanged (additive-only v1): the new
structured payload blocks below are open dicts the mobile app parses
leniently, and every number inside them comes from the A8 analytics
engine (AI narrative may quote them, never invent them).
"""

from datetime import date, datetime
from typing import Any, Literal

from pydantic import BaseModel, Field

from app.schemas.common import PageMeta

ReportStatus = Literal["pending", "running", "ready", "failed"]


class ReportParams(BaseModel):
    """Optional window parameters for report generation."""

    start: date | None = None
    end: date | None = None


class ReportRequest(BaseModel):
    """Ask the backend to generate a report; poll GET /reports/{id} after."""

    key: str = Field(pattern=r"^[a-z0-9_]{1,128}$", description="Report type, e.g. weekly_summary.")
    title: str | None = Field(default=None, max_length=200)
    params: ReportParams | None = None


class ReportMetadata(BaseModel):
    """Report identity plus generation status (no body)."""

    model_config = {"from_attributes": True}

    id: int
    key: str
    title: str
    status: ReportStatus = "pending"
    created_at: datetime
    updated_at: datetime


class ReportRead(ReportMetadata):
    """Full report for retrieval once status is ready."""

    body: str | None = None
    payload: dict[str, Any] | None = None


class ReportListResponse(BaseModel):
    """Page of report metadata for the authenticated user."""

    items: list[ReportMetadata]
    page: PageMeta
