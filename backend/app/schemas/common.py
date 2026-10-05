"""Shared response envelope building blocks for /api/v1."""

from typing import Literal

from pydantic import BaseModel, Field


class PageMeta(BaseModel):
    """Offset pagination metadata returned by every list endpoint."""

    limit: int = Field(ge=1, description="Page size used for this response.")
    offset: int = Field(ge=0, description="Rows skipped before this page.")
    has_more: bool = Field(description="True when at least one more page exists.")
    total: int | None = Field(
        default=None,
        description="Total matching rows when cheap to compute.",
    )


class OkResponse(BaseModel):
    """Minimal acknowledgement for actions without a resource payload."""

    status: Literal["ok"] = "ok"
    message: str | None = None
