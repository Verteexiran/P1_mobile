"""AI application service (Task A9): context, validation, persistence.

The backend owns the *contract*, not the model. This service is the whole server
side of the AI feature:

1. build a **controlled** `HealthContext` from A8 analytics for an explicitly
   requested range and metric set (no raw records, no queries a model can run,
   ADR-0003);
2. publish the **numerical truth** — every value the model may quote, with keys,
   units, and windows;
3. **validate** the model's submitted output against that truth and the strict
   schemas, rejecting anything malformed or unbacked;
4. store what passed (a conversation turn, or an insight row that always records
   which model produced the text).

There is no model here, no vendor branch, no fine-tuning path, and no outbound
call: a bigger local model, a smaller one, and a future unknown model are all
served identically, because the only thing that varies is `AIModelMetadata`.

Identity always comes from the access token (ADR-0002); every read and write is
scoped to the caller's ``user_id``.
"""

from __future__ import annotations

import logging
from datetime import UTC, date, datetime, time, timedelta

from sqlalchemy.orm import Session

from app.core.errors import ApiException, ErrorDetail
from app.models.user import User, UserProfile
from app.repositories.conversation_repository import ConversationRepository
from app.repositories.insight_repository import InsightRepository
from app.schemas.ai import (
    AIAnalysisRequest,
    AIAnalysisResult,
    AIAnalyticsContext,
    AIBaselineFact,
    AIChatRequest,
    AIChatResponse,
    AIContextRange,
    AIContextResponse,
    AICoverageFact,
    AIGeneratedContent,
    AiLimits,
    AiMessage,
    AINumber,
    AIProfileContext,
    AIReadinessComponentFact,
    AIReadinessFact,
    AiStatusResponse,
    AITrendFact,
    HealthContext,
)
from app.services import ai_contract as contract
from app.services.analytics_service import AnalyticsService, utc_today
from app.services.profile_service import canonical_measurements

logger = logging.getLogger(__name__)

INSIGHT_KIND_PREFIX = "ai_"
"""Stored insight kinds are prefixed so an AI answer can never be read as a
deterministic A8 observation."""


def _utcnow() -> datetime:
    return datetime.now(UTC)


def _fail(message: str, *, field: str | None = None, error_type: str = "invalid") -> ApiException:
    details = [ErrorDetail(field=field, message=message, type=error_type)]
    return ApiException(422, "validation_error", message, details)


def _limits() -> AiLimits:
    """The hard limits a client must enforce before sending a request."""
    return AiLimits(
        max_message_chars=contract.MAX_MESSAGE_CHARS,
        max_messages_per_day=contract.MAX_MESSAGES_PER_DAY,
        max_conversation_messages=contract.MAX_CONVERSATION_MESSAGES,
    )


def _number(
    *,
    key: str,
    label: str,
    value: float,
    unit: str | None,
    window: AIContextRange,
    origin: str,
    metric_type: str | None = None,
) -> AINumber:
    """Build one published number (the numerical truth, always with its window)."""
    return AINumber(
        key=key,
        label=label,
        metric_type=metric_type,
        value=value,
        unit=unit,
        window_start=window.start,
        window_end=window.end,
        origin=origin,  # type: ignore[arg-type]
    )


def _days_range(today: date, days: int, operation: str = "chat") -> AIContextRange:
    """The look-back window for a request that did not name one."""
    if operation in contract.OPERATION_DEFAULT_DAYS:
        return contract.default_range(operation, today)
    bounded = max(1, min(days, contract.MAX_CONTEXT_DAYS))
    return AIContextRange(start=today - timedelta(days=bounded - 1), end=today)


def _require_reply(reply: AIGeneratedContent | None) -> AIGeneratedContent:
    """A reply is mandatory on the generative endpoints.

    The backend never writes AI text itself: either the client's model produced an
    answer that must be validated and stored, or there is nothing to store. A
    missing reply is a contract error, not an empty success.
    """
    if reply is None:
        raise _fail(
            "reply is required: the model runs on the client, so the server validates and "
            "stores what the model produced. Call POST /ai/context first if you still need "
            "the health context.",
            field="reply",
            error_type="missing_reply",
        )
    return reply


def _empty_reason(context: HealthContext) -> str | None:
    """Why a context carried no data — explicit rather than an empty object."""
    if context.numbers:
        return None
    if context.analytics.record_count == 0 and context.analytics.readiness is None:
        return (
            f"No health records in {context.range.start.isoformat()}.."
            f"{context.range.end.isoformat()}."
        )


class AiService:
    """Model-independent AI contract operations."""

    def __init__(self, db: Session) -> None:
        self.db = db
        self.analytics = AnalyticsService(db)
        self.conversations = ConversationRepository(db)
        self.insights = InsightRepository(db)

    # --- Authentication ------------------------------------------------------

    def _require_user(self, user_id: int) -> None:
        """A token for a deleted account is unauthorized, not an empty context."""
        if self.db.get(User, user_id) is None:
            raise ApiException(
                401, "unauthorized", "Account for this access token no longer exists."
            )

    # --- GET /ai/status ------------------------------------------------------

    def status(self, *, user_id: int) -> AiStatusResponse:
        """Capability probe: what this contract offers, never which model to use.

        ``provider``/``model`` stay ``None`` on purpose — the server does not run
        a model, so it has none to name, and a client must not be led to expect
        one.
        """
        self._require_user(user_id)
        from app.core.config import get_settings

        settings = get_settings()
        from app.services.ai_providers.factory import build_provider

        provider = None
        try:
            provider = build_provider(
                kind=settings.ai_provider,
                model=settings.ai_provider_model,
                base_url=settings.ai_provider_base_url,
                api_key=settings.ai_provider_api_key,
                timeout_seconds=float(settings.ai_provider_timeout_seconds),
            )
        except Exception:  # pragma: no cover - defensive; misconfig reported as local
            provider = None
        server_mode = provider is not None
        return AiStatusResponse(
            available=True,
            provider=provider.kind if provider is not None else None,
            model=settings.ai_provider_model if server_mode else None,
            capabilities=["chat", "insight"],
            limits=_limits(),
            contract_version=contract.CONTRACT_VERSION,
            server_generates_content=server_mode,
            supported_operations=list(contract.ANALYSIS_OPERATIONS),
            supported_intents=list(contract.CHAT_INTENTS),
            required_model_capabilities=contract.MINIMUM_MODEL_CAPABILITIES,
            max_context_metrics=contract.MAX_CONTEXT_METRICS,
            max_context_days=contract.MAX_CONTEXT_DAYS,
        )

    # --- Context (shared by every AI surface) -------------------------------

    def prepare_context(
        self,
        *,
        user_id: int,
        window: AIContextRange | None = None,
        metrics: list[str] | None = None,
        days: int = contract.OPERATION_DEFAULT_DAYS["health_summary"],
        include_profile: bool = True,
        include: tuple[str, ...] | None = None,
        operation: str = "health_summary",
        today: date | None = None,
        contract_version: str | None = None,
    ) -> AIContextResponse:
        """Build the controlled context and its numerical truth for one call.

        ``include`` mirrors the frozen A3 allow-list (`readiness`,
        `recent_records`). An empty tuple means "share nothing": the context comes
        back with no health data and an empty number list, so a reply cannot state
        a number the server never published (ADR-0003).
        """
        self._require_user(user_id)
        contract.require_compatible(contract_version)
        anchor = today or utc_today()
        resolved = window or _days_range(anchor, days, operation)
        contract.validate_range(resolved)
        wanted, dropped = contract.select_metrics(metrics or [])
        allowed = ("readiness", "recent_records") if include is None else tuple(include)

        numbers: list[AINumber] = []
        notes: list[str] = []
        analytics_context = AIAnalyticsContext(metrics=wanted, dropped_metrics=dropped)
        if "recent_records" in allowed:
            analytics_context, numbers, notes = _records_context(
                self, user_id, resolved, wanted, dropped, numbers, notes, today=anchor
            )
        if "readiness" in allowed:
            readiness, readiness_numbers, readiness_notes = _readiness_context(
                self, user_id, anchor, today=anchor
            )
            analytics_context.readiness = readiness
            numbers.extend(readiness_numbers)
            notes.extend(readiness_notes)

        profile_context: AIProfileContext | None = None
        if include_profile:
            profile_context, profile_numbers = _profile_context(self, user_id)
            numbers.extend(profile_numbers)

        context = HealthContext(
            range=resolved,
            analytics=analytics_context,
            profile=profile_context,
            numbers=numbers,
            contract_version=contract.CONTRACT_VERSION,
            generated_at=_utcnow(),
            notes=notes,
        )
        return AIContextResponse(
            context=context,
            numbers=numbers,
            contract_version=contract.CONTRACT_VERSION,
            generated_at=context.generated_at,
        )

    # --- POST /ai/analysis ---------------------------------------------------

    def analysis(
        self,
        *,
        user_id: int,
        payload: AIAnalysisRequest,
        today: date | None = None,
    ) -> AIAnalysisResult:
        """Validate and store the model's answer for one analysis operation.

        The four supported operations (health summary, insight explanation,
        weekly recap, monthly recap) differ only in the server-chosen default
        range; the contract around them is identical, so another operation is a
        config entry rather than an API change.
        """
        self._require_user(user_id)
        contract.require_compatible(payload.contract_version)
        contract.require_capabilities(payload.model, contract.REQUIRED_CAPABILITIES["analysis"])
        reply = _require_reply(payload.reply)
        question = (payload.question or "").strip()
        if payload.operation == "insight_explanation" and not question:
            raise _fail(
                "insight_explanation needs a question to explain.",
                field="question",
                error_type="missing_question",
            )
        if payload.insight_id is not None:
            if self.insights.get_for_user(payload.insight_id, user_id) is None:
                raise ApiException(404, "not_found", "Insight not found.")

        prepared = self.prepare_context(
            user_id=user_id,
            window=payload.range,
            metrics=payload.metrics,
            operation=payload.operation,
            today=today,
        )
        content = contract.validate_content(reply, prepared.context.numbers)

        insight = self.insights.create(
            user_id=user_id,
            kind=f"{INSIGHT_KIND_PREFIX}{payload.operation}",
            title=contract.reply_title(content.text),
            body=content.text,
            payload={
                "operation": payload.operation,
                "question": question or None,
                "source_insight_id": payload.insight_id,
                "numbers_used": content.numbers_used,
                "contract_version": contract.CONTRACT_VERSION,
                "model": payload.model.model_dump(mode="json") if payload.model else None,
                "range": {
                    "start": prepared.context.range.start.isoformat(),
                    "end": prepared.context.range.end.isoformat(),
                },
            },
        )
        self.db.commit()
        self.db.refresh(insight)

        return AIAnalysisResult(
            operation=payload.operation,
            contract_version=contract.CONTRACT_VERSION,
            context=prepared.context,
            numbers=prepared.context.numbers,
            content=content,
            insight_id=insight.id,
            model=payload.model,
            empty_reason=_empty_reason(prepared.context),
            generated_at=prepared.generated_at,
        )

    # --- POST /ai/messages ----------------------------------------------------

    def chat(
        self,
        *,
        user_id: int,
        payload: AIChatRequest,
        today: date | None = None,
    ) -> AIChatResponse:
        """Store one chat turn: the user's message plus the validated reply.

        The frozen A3 ``context.include`` allow-list still decides what is shared:
        no ``context`` means no health data at all, which also means the reply may
        not contain numbers. The daily quota and the thread-length ceiling from
        `AiLimits` are enforced here rather than trusted to the client.
        """
        self._require_user(user_id)
        contract.require_compatible(payload.contract_version)
        contract.require_capabilities(payload.model, contract.REQUIRED_CAPABILITIES["chat"])
        reply = _require_reply(payload.reply)

        used_today = self.conversations.count_messages_since(
            user_id, datetime.combine(utc_today(), time.min)
        )
        if used_today >= contract.MAX_MESSAGES_PER_DAY:
            raise ApiException(
                429,
                "rate_limited",
                f"Daily AI message limit reached ({contract.MAX_MESSAGES_PER_DAY}); "
                "try again later.",
            )

        conversation = self._conversation_for(user_id, payload.conversation_id, payload.message)
        prepared = self._chat_context(user_id, payload, today=today)
        numbers = prepared.context.numbers if prepared else []
        content = contract.validate_content(reply, numbers)

        self.conversations.add_message(conversation.id, "user", payload.message)
        assistant = self.conversations.add_message(conversation.id, "assistant", content.text)
        self.db.commit()
        self.db.refresh(assistant)

        return AIChatResponse(
            conversation_id=conversation.id,
            message=AiMessage(
                id=assistant.id,
                role="assistant",
                content=content.text,
                created_at=assistant.created_at,
            ),
            finish_reason="stop",
            intent=payload.intent,
            context=prepared.context if prepared else None,
            numbers=numbers,
            model=payload.model,
            contract_version=contract.CONTRACT_VERSION,
        )

    def _chat_context(self, user_id: int, payload: AIChatRequest, *, today: date | None):
        """Build the chat context, or return ``None`` when nothing may be shared.

        ``None`` is the honest answer for a request without ``context``: ADR-0003
        says nothing is shared beyond the message text, and the reply is then
        validated against an empty number list.
        """
        include = tuple(payload.context.include) if payload.context else ()
        requested = bool(include or payload.range is not None or payload.metrics)
        if not requested:
            return None
        days = payload.context.days if payload.context else contract.OPERATION_DEFAULT_DAYS["chat"]
        return self.prepare_context(
            user_id=user_id,
            window=payload.range,
            metrics=payload.metrics,
            days=days,
            include=include,
            operation="chat",
            today=today,
        )

    def _conversation_for(self, user_id: int, conversation_id: int | None, first_message: str):
        """Resolve or create the thread and enforce the documented length cap.

        A new thread is titled from the user's own first line; a foreign or unknown
        id is a ``404``, never a leak (ADR-0002).
        """
        if conversation_id is None:
            return self.conversations.create(
                user_id=user_id, title=contract.reply_title(first_message, limit=120)
            )
        conversation = self.conversations.get_for_user(conversation_id, user_id)
        if conversation is None:
            raise ApiException(404, "not_found", "Conversation not found.")
        stored = self.conversations.count_messages(conversation.id)
        if stored + 2 > contract.MAX_CONVERSATION_MESSAGES:
            raise _fail(
                "This conversation is at its message limit; start a new one.",
                field="conversation_id",
                error_type="conversation_full",
            )
        return conversation


def _profile_context(self, user_id: int) -> tuple[AIProfileContext | None, list[AINumber]]:
    """Profile sliver plus its numbers; credentials are never included.

    Reads the existing profile row without provisioning one — an AI call is
    not a reason to create rows.
    """
    profile = self.db.get(UserProfile, user_id)
    if profile is None:
        return None, []
    measurements = canonical_measurements(profile)
    context = AIProfileContext(
        name=profile.name,
        age=profile.age,
        gender=profile.gender,
        height_cm=measurements["height_cm"],
        weight_kg=measurements["weight_kg"],
        locale=profile.locale,
        timezone=profile.timezone,
    )
    # Profile facts are stable, so their window is "as of today" rather than
    # the analytics range they happen to sit next to.
    window = AIContextRange(start=utc_today(), end=utc_today())
    numbers: list[AINumber] = []
    for key, label, value, unit in (
        ("profile.age", "Age", context.age, "years"),
        ("profile.height_cm", "Height", context.height_cm, "cm"),
        ("profile.weight_kg", "Weight", context.weight_kg, "kg"),
    ):
        if value is None:
            continue
        numbers.append(
            _number(
                key=key,
                label=label,
                value=float(value),
                unit=unit,
                window=window,
                origin="profile",
            )
        )
    return context, numbers


# --- Analytics helpers (module level; they take the service explicitly) -----


def _records_context(
    self,
    user_id: int,
    window: AIContextRange,
    wanted: list[str],
    dropped: list[str],
    numbers: list[AINumber],
    notes: list[str],
    *,
    today: date,
) -> tuple[AIAnalyticsContext, list[AINumber], list[str]]:
    """Window summary plus per-metric trend and baseline, as bounded facts.

    Only the requested metrics are published. Anything else present in the
    window is *noted* rather than shared, so a model cannot infer the
    existence of unrequested data from the payload.
    """
    summary = self.analytics.summary(
        user_id=user_id,
        start=datetime.combine(window.start, time.min),
        end=datetime.combine(window.end + timedelta(days=1), time.min),
    )
    included = [metric.metric_type for metric in summary.metrics if metric.metric_type in wanted]
    facts = AIAnalyticsContext(
        record_count=summary.record_count,
        metrics=included,
        dropped_metrics=list(dropped),
    )
    if dropped:
        facts.truncated = True
        notes.append(
            f"{len(dropped)} requested metric(s) exceeded the context budget and were left "
            f"out: {', '.join(dropped[:contract.MAX_REPORTED_NUMBERS])}."
        )
    unrequested = [
        metric.metric_type for metric in summary.metrics if metric.metric_type not in wanted
    ]
    if unrequested:
        notes.append(
            "Records exist for metrics that were not requested, so they are not shared: "
            f"{', '.join(unrequested[:contract.MAX_REPORTED_NUMBERS])}."
        )

    if summary.record_count:
        numbers.append(
            _number(
                key="summary.record_count",
                label="Records in range",
                value=float(summary.record_count),
                unit="records",
                window=window,
                origin="summary",
            )
        )
    if summary.coverage is not None and summary.record_count:
        # With no records there is nothing to cover, so no ratio is published:
        # an empty range must not hand a model a "0.0 coverage" value to quote.
        # The note further down states what is missing instead.
        facts.coverage = AICoverageFact(
            basis=summary.coverage.basis,
            expected=summary.coverage.expected,
            observed=summary.coverage.observed,
            ratio=summary.coverage.ratio,
        )
        numbers.append(
            _number(
                key="summary.coverage.ratio",
                label="Share of days with data",
                value=summary.coverage.ratio,
                unit="ratio",
                window=window,
                origin="coverage",
            )
        )
    else:  # pragma: no cover - A8 always publishes coverage on a summary
        notes.append("Coverage for this range could not be computed.")

    for metric in summary.metrics:
        if metric.metric_type not in wanted:
            continue
        for suffix, value, label in (
            ("avg", metric.avg, "average"),
            ("min", metric.min, "minimum"),
            ("max", metric.max, "maximum"),
        ):
            if value is None:
                continue
            numbers.append(
                _number(
                    key=f"summary.{metric.metric_type}.{suffix}",
                    label=f"{metric.metric_type} {label}",
                    metric_type=metric.metric_type,
                    value=value,
                    unit=None,  # A8's summary metric carries no unit; trends do
                    window=window,
                    origin="summary",
                )
            )
        trend, baseline, trend_numbers = _metric_facts(
            self, user_id, metric.metric_type, window, today=today
        )
        facts.trends.append(trend)
        facts.baselines.append(baseline)
        numbers.extend(trend_numbers)

    if summary.record_count == 0:
        notes.append(f"No health records in {window.start.isoformat()}..{window.end.isoformat()}.")
    return facts, numbers, notes


def _metric_facts(
    self,
    user_id: int,
    metric_type: str,
    window: AIContextRange,
    *,
    today: date,
) -> tuple[AITrendFact, AIBaselineFact, list[AINumber]]:
    """One metric's trend and baseline, plus the numbers both may quote."""
    span = (window.end - window.start).days + 1
    series = self.analytics.trends(
        user_id=user_id,
        metric_type=metric_type,
        days=min(span, contract.MAX_CONTEXT_DAYS),
        granularity="day",
        today=today,
    ).series[0]
    trend = series.trend
    baseline = series.baseline
    trend_fact = AITrendFact(
        metric_type=metric_type,
        direction=trend.direction if trend else "insufficient_data",
        change=trend.change if trend else None,
        percent_change=trend.percent_change if trend else None,
        points_used=trend.points_used if trend else 0,
        unit=series.unit,
    )
    baseline_fact = AIBaselineFact(
        metric_type=metric_type,
        mean=baseline.mean if baseline else None,
        stddev=baseline.stddev if baseline else None,
        sample_count=baseline.sample_count if baseline else 0,
        sufficient=bool(baseline and baseline.sufficient),
        unit=series.unit,
    )
    numbers: list[AINumber] = []
    for value, suffix, unit in (
        (trend_fact.change, "change", series.unit),
        (trend_fact.percent_change, "percent_change", "percent"),
    ):
        if value is None:
            continue
        numbers.append(
            _number(
                key=f"trend.{metric_type}.{suffix}",
                label=f"{metric_type} {suffix.replace('_', ' ')}",
                metric_type=metric_type,
                value=value,
                unit=unit,
                window=window,
                origin="trend",
            )
        )
    for value, suffix in ((baseline_fact.mean, "mean"), (baseline_fact.stddev, "stddev")):
        if value is None:
            continue
        numbers.append(
            _number(
                key=f"baseline.{metric_type}.{suffix}",
                label=f"{metric_type} baseline {suffix}",
                metric_type=metric_type,
                value=value,
                unit=series.unit,
                window=window,
                origin="baseline",
            )
        )
    return trend_fact, baseline_fact, numbers


def _readiness_context(
    self,
    user_id: int,
    as_of: date,
    *,
    today: date,
) -> tuple[AIReadinessFact | None, list[AINumber], list[str]]:
    """A8 readiness as compact facts, plus the numbers it may be quoted with.

    A withheld score (``insufficient_data``) is passed through as ``None``
    together with the missing components: the context must not hide that the
    number is unavailable, and must never fill it in.
    """
    window = AIContextRange(start=as_of, end=as_of)
    try:
        result = self.analytics.latest_readiness(user_id=user_id, today=today)
    except ApiException as exc:
        if exc.status_code == 404:
            return None, [], ["No readiness snapshot: this account has no health records."]
        raise
    readiness = result.readiness
    if readiness is None:  # pragma: no cover - A8 always fills this now
        return None, [], ["Readiness could not be computed for this range."]
    fact = AIReadinessFact(
        as_of=as_of,
        score=readiness.score,
        confidence_level=readiness.confidence.level,
        confidence_score=readiness.confidence.score,
        insufficient_data=readiness.insufficient_data,
        missing_components=list(readiness.missing_components),
        components=[
            AIReadinessComponentFact(
                key=component.key,
                score=component.score,
                available=component.available,
                reason=component.reason,
            )
            for component in readiness.components
        ],
    )
    numbers: list[AINumber] = []
    if readiness.score is not None:
        numbers.append(
            _number(
                key="readiness.score",
                label="Readiness score",
                value=readiness.score,
                unit="points",
                window=window,
                origin="readiness",
            )
        )
    for key, label, value in (
        ("readiness.confidence", "Readiness confidence", readiness.confidence.score),
        ("readiness.coverage.ratio", "Share of days with data", readiness.coverage.ratio),
    ):
        numbers.append(
            _number(
                key=key,
                label=label,
                value=value,
                unit="ratio",
                window=window,
                origin="coverage",
            )
        )
    for component in readiness.components:
        if component.score is None:
            continue
        numbers.append(
            _number(
                key=f"readiness.component.{component.key}",
                label=f"{component.key} component score",
                metric_type=component.key,
                value=component.score,
                unit="points",
                window=window,
                origin="readiness",
            )
        )
    notes: list[str] = []
    if readiness.insufficient_data:
        missing = ", ".join(readiness.missing_components) or "all components"
        notes.append(
            "Readiness has no score yet: the available component weight is too low "
            f"(missing: {missing})."
        )
    return fact, numbers, notes
