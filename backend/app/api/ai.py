"""AI endpoints: capability status, controlled context, analysis, chat.

Task A9 implements the model-independent AI contract. The handlers stay thin:
identity comes only from the access token (ADR-0002), bodies are validated by the
strict schemas, and every rule (versions, capabilities, numerical truth, quotas)
lives in ``app/services/ai_contract.py`` + ``app/services/ai_service.py``.

**The backend never runs a model.** No vendor, no cloud call, no fine-tuning
path: the client's own model produces the text and the server validates, bounds,
and stores it — so swapping a small local model for a large one (or a future
one) changes nothing in this API.

Surfaces:

- ``GET  /ai/status``    — what the contract offers (never which model to use).
- ``POST /ai/context``   — the controlled `HealthContext` + numerical truth.
- ``POST /ai/analysis``  — validate/store one analysis operation's answer.
- ``POST /ai/messages``  — validate/store one chat turn (frozen A3 operation).
"""

from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session as DbSession

from app.api.deps import require_user
from app.core.errors import ApiError
from app.db.session import get_db
from app.schemas.ai import (
    AIAnalysisRequest,
    AIAnalysisResult,
    AIChatRequest,
    AIChatResponse,
    AIContextRequest,
    AIContextResponse,
    AiStatusResponse,
)
from app.services.ai_service import AiService

router = APIRouter(prefix="/ai", tags=["ai"])

DbDep = Annotated[DbSession, Depends(get_db)]
UserDep = Annotated[int, Depends(require_user)]

# Task A9: every AI operation is implemented, so none of them declares 501 any
# more; the model-independent contract only adds auth/validation/not-found.
AI_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}

QUOTA_RESPONSES: dict[int, dict[str, object]] = {
    **AI_RESPONSES,
    429: {"model": ApiError, "description": "Daily AI message quota exceeded."},
}

CHAT_RESPONSES: dict[int, dict[str, object]] = {
    **QUOTA_RESPONSES,
    404: {"model": ApiError, "description": "Unknown or foreign conversation."},
}


@router.get(
    "/status",
    response_model=AiStatusResponse,
    summary="Get AI capability status",
    description=(
        "Probe before offering AI features: availability, hard limits, the "
        "contract version, the supported operations/intents, and the minimum "
        "capabilities a client model must declare. `provider`/`model` stay null — "
        "the server runs no model and never names one."
    ),
    responses=AI_RESPONSES,
)
def ai_status(current_user: UserDep, db: DbDep) -> AiStatusResponse:
    return AiService(db).status(user_id=current_user)


@router.post(
    "/context",
    response_model=AIContextResponse,
    summary="Get the controlled AI context",
    description=(
        "The health data a model may see: an explicit date range, the requested "
        "metric keys, analytics facts (summary/trend/baseline/readiness/coverage), "
        "an optional profile sliver, and `numbers` — the complete allow-list of "
        "values a reply may quote. No raw records and no way to ask for more."
    ),
    responses=AI_RESPONSES,
)
def ai_context(
    current_user: UserDep,
    db: DbDep,
    payload: AIContextRequest,
) -> AIContextResponse:
    return AiService(db).prepare_context(
        user_id=current_user,
        window=payload.range,
        metrics=payload.metrics,
        days=payload.days,
        include_profile=payload.include_profile,
        contract_version=payload.contract_version,
    )


@router.post(
    "/analysis",
    response_model=AIAnalysisResult,
    summary="Validate and store an analysis answer",
    description=(
        "Run one server-defined operation (health summary, insight explanation, "
        "weekly recap, monthly recap): the server builds the context, validates "
        "the client's model output against the published numbers, and stores the "
        "answer as an insight that records which model produced it. `reply` is "
        "required — the backend never writes AI text itself."
    ),
    responses=CHAT_RESPONSES,
)
def ai_analysis(
    current_user: UserDep,
    db: DbDep,
    payload: AIAnalysisRequest,
) -> AIAnalysisResult:
    return AiService(db).analysis(user_id=current_user, payload=payload)


@router.post(
    "/messages",
    response_model=AIChatResponse,
    summary="Send a message to the AI assistant",
    description=(
        "One user message in; one validated, stored assistant reply out. "
        "conversation_id null starts a new conversation. `context.include` is the "
        "explicit allow-list of server-side data shared with the model, and "
        "`reply` carries the model's output for validation and storage."
    ),
    responses=CHAT_RESPONSES,
)
def send_message(
    current_user: UserDep,
    db: DbDep,
    payload: AIChatRequest,
) -> AIChatResponse:
    return AiService(db).chat(user_id=current_user, payload=payload)


__all__ = ["AI_RESPONSES", "router"]
