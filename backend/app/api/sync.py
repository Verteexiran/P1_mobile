"""Sync endpoints: status, explicit upload, incremental download.

Task A7 implements all three operations. Identity comes only from the access
token (ADR-0002); the handlers are thin adapters that pass ``user_id`` to
``SyncService``. No payload field selects an owner, and no log line carries
record values.
"""

from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session as DbSession

from app.api.deps import require_user
from app.core.errors import ApiError
from app.db.session import get_db
from app.schemas.sync import (
    MAX_SYNC_BATCH,
    SyncChangesResponse,
    SyncStatusResponse,
    SyncUploadRequest,
    SyncUploadResponse,
)
from app.services.sync_service import SyncService

router = APIRouter(prefix="/sync", tags=["sync"])

DbDep = Annotated[DbSession, Depends(get_db)]
UserDep = Annotated[int, Depends(require_user)]

# This router is complete: no 501 remains, only auth/validation failures.
SYNC_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}


@router.get(
    "/status",
    response_model=SyncStatusResponse,
    summary="Get sync status",
    description=(
        "Server time, per-source cursors, and upload limits. Call this "
        "before deciding what to upload or download."
    ),
)
def sync_status(current_user: UserDep, db: DbDep) -> SyncStatusResponse:
    return SyncService(db).status(user_id=current_user)


@router.post(
    "/upload",
    response_model=SyncUploadResponse,
    summary="Upload a batch of records",
    description=(
        "Explicit upload of the records the app chose to send (local-first: "
        "the full raw history stays on the device). Idempotent per client_id "
        "(a retried batch replays its stored result) and per client_record_id "
        "(stored at most once per user); each record counts as accepted, "
        "duplicated, rejected, or failed — never silently dropped. Batches "
        f"hold at most {MAX_SYNC_BATCH} records."
    ),
)
def sync_upload(
    current_user: UserDep,
    payload: SyncUploadRequest,
    db: DbDep,
) -> SyncUploadResponse:
    return SyncService(db).upload(user_id=current_user, payload=payload)


@router.get(
    "/changes",
    response_model=SyncChangesResponse,
    summary="Download changes since a cursor",
    description=(
        "Incremental download: pass the last stored cursor as `since` "
        "(empty on first run), then follow next_cursor while has_more is "
        "true. Only /sync/changes cursor values are accepted here — the "
        "upload next_cursor is a different watermark and yields 422."
    ),
)
def sync_changes(
    current_user: UserDep,
    db: DbDep,
    since: Annotated[
        str | None,
        Query(
            max_length=255,
            description="Last stored cursor; omit or empty for the initial pull.",
        ),
    ] = None,
    limit: Annotated[int, Query(ge=1, le=500)] = 200,
) -> SyncChangesResponse:
    return SyncService(db).changes(user_id=current_user, since=since, limit=limit)


__all__ = ["SYNC_RESPONSES", "router"]
