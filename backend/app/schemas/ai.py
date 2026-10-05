"""AI contract: capability/status, message request/response, and the
model-independent AI context (Task A9).

Two rules shape this module:

- **The backend never runs a model.** No fine-tuning, no training, no local
  runtime, no cloud provider, and no vendor name anywhere in the code. A model
  runs on the mobile side; the backend's job is to hand it a *controlled*
  context, to validate what comes back, and to store the result.
  `AIModelMetadata` therefore describes whatever model the client happens to run —
  a large local model, a small one, or something that does not exist yet — through
  an opaque `model_id` plus a capability report, never through an enum of
  products.
- **Analytics stays the source of truth for numbers.** `HealthContext.numbers`
  is the complete allow-list of numbers AI may quote; `AIGeneratedContent`
  submissions are validated against it (see `app/services/ai_contract.py`).

Everything added in Task A9 is additive and optional, so the A3 contract and any
A3 client keep working unchanged (v1 is additive-only, ADR-0004).
"""

from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, Field, model_validator

from app.schemas.analytics import ConfidenceLevel, TrendDirection

AiCapability = Literal["chat", "insight"]

# Where a model executes. Deliberately generic: the contract must not encode
# *which* product runs, only *where* it runs.
AIModelRuntime = Literal["on_device", "remote", "unknown"]

# Which A8 analytics object produced a number. Lets a client (and the validator)
# tell an official calculated value from a derived or profile fact.
AINumberOrigin = Literal["summary", "trend", "baseline", "readiness", "coverage", "profile"]

# The four server-defined analysis operations.
AIAnalysisOperation = Literal[
    "health_summary",
    "insight_explanation",
    "weekly_recap",
    "monthly_recap",
]

# The two conversation intents: open chat and a direct health question.
AIChatIntent = Literal["chat", "health_question"]


class AiLimits(BaseModel):
    """Hard limits the mobile app must enforce before sending a request."""

    max_message_chars: int
    max_messages_per_day: int
    max_conversation_messages: int


class AIModelCapabilities(BaseModel):
    """What the client's model can do — capability-based, not product-based.

    The backend gates operations on these booleans instead of on a model name, so
    a bigger, smaller, or entirely different model needs no contract change.
    """

    chat: bool = Field(description="The model can answer a conversational turn.")
    streaming: bool = Field(
        default=False, description="Token streaming is supported by the client runtime."
    )
    structured_output: bool = Field(
        default=False, description="The model can emit the strict reply structure."
    )
    max_context_messages: int = Field(
        default=8, ge=1, le=200, description="Turns of history the model can hold."
    )
    max_message_chars: int = Field(
        default=4000, ge=1, le=32_000, description="Longest input message the model accepts."
    )


class AIModelMetadata(BaseModel):
    """Opaque description of whatever model the client runs.

    ``model_id`` is a free string supplied by the client: the backend never
    validates it against a product list, never requires it to be known, and
    never stores it as the authority for anything. Changing models changes this
    string and nothing else in the contract.
    """

    model_id: str = Field(min_length=1, max_length=64, description="Client-supplied opaque id.")
    version: str = Field(
        default="unknown",
        max_length=32,
        description="Client-supplied model/build version; 'unknown' when not applicable.",
    )
    runtime: AIModelRuntime = Field(default="unknown", description="Where the model executes.")
    capabilities: AIModelCapabilities


class AiStatusResponse(BaseModel):
    """Capability probe: the app only shows AI features when available."""

    available: bool
    provider: str | None = None
    model: str | None = None
    capabilities: list[AiCapability]
    limits: AiLimits
    # --- Task A9 (additive) ---
    contract_version: str = Field(
        default="", description="Version of this AI contract the server implements."
    )
    server_generates_content: bool = Field(
        default=False,
        description="False: the backend never runs a model and never writes AI text itself.",
    )
    supported_operations: list[AIAnalysisOperation] = Field(
        default_factory=list, description="Analysis operations this contract defines."
    )
    supported_intents: list[AIChatIntent] = Field(
        default_factory=list, description="Conversation intents this contract defines."
    )
    required_model_capabilities: AIModelCapabilities = Field(
        default_factory=lambda: AIModelCapabilities(chat=True, structured_output=True),
        description="Minimum the client's model must support.",
    )
    max_context_metrics: int = Field(
        default=0, ge=0, description="Metric keys a single context may carry."
    )
    max_context_days: int = Field(default=0, ge=0, description="Longest context range in days.")


class AiContext(BaseModel):
    """Optional server-side context attached to an AI request."""

    include: list[Literal["readiness", "recent_records"]] = Field(
        default_factory=list,
        max_length=4,
        description="Server-side data explicitly shared with the model.",
    )
    days: int = Field(default=7, ge=1, le=90)


class AIContextRange(BaseModel):
    """Inclusive calendar range the context was built for.

    Ordering is enforced here as well as in the service: a reversed range is a
    client mistake, and the strict shape should catch it before any query runs.
    """

    start: date
    end: date

    @model_validator(mode="after")
    def _check_order(self) -> "AIContextRange":
        if self.end < self.start:
            raise ValueError("'end' must not be before 'start'.")
        return self


class AINumber(BaseModel):
    """One number AI is allowed to quote — the numerical truth, once.

    Every number that reaches a model appears here first, with its own key,
    unit, origin, and window. That is what makes "AI may explain numbers" a
    checkable rule instead of a promise: `app/services/ai_contract.py` rejects
    any reply containing a numeric value that is not in this list.
    """

    key: str = Field(
        min_length=1, max_length=64, description="Stable machine key, e.g. summary.weight.avg."
    )
    label: str = Field(min_length=1, max_length=64, description="Human label for prompting.")
    metric_type: str | None = None
    value: float
    unit: str | None = None
    window_start: date
    window_end: date
    origin: AINumberOrigin = Field(description="Which A8 analytics object produced this value.")


class AITrendFact(BaseModel):
    """Detected direction for one metric (explained, never re-computed by AI)."""

    metric_type: str
    direction: TrendDirection
    change: float | None = None
    percent_change: float | None = None
    points_used: int = Field(ge=0)
    unit: str | None = None


class AIBaselineFact(BaseModel):
    """Personal baseline for one metric; `sufficient` says whether to trust it."""

    metric_type: str
    mean: float | None = None
    stddev: float | None = None
    sample_count: int = Field(ge=0)
    sufficient: bool
    unit: str | None = None


class AIReadinessComponentFact(BaseModel):
    """One readiness component: its score, or why it has none."""

    key: str
    score: float | None = None
    available: bool
    reason: str | None = None


class AIReadinessFact(BaseModel):
    """Compact readiness result; `score` is null when it was withheld."""

    as_of: date
    score: float | None = None
    confidence_level: ConfidenceLevel
    confidence_score: float = Field(ge=0.0, le=1.0)
    insufficient_data: bool
    missing_components: list[str] = Field(default_factory=list)
    components: list[AIReadinessComponentFact] = Field(default_factory=list)


class AICoverageFact(BaseModel):
    """How much of the requested window actually carried data."""

    basis: str
    expected: int = Field(ge=0)
    observed: int = Field(ge=0)
    ratio: float = Field(ge=0.0, le=1.0)


class AIProfileContext(BaseModel):
    """The sliver of profile a model may use to phrase an answer.

    Credentials, email, phone, sessions, and identities are never included — a
    model has no reason to see them.
    """

    name: str | None = None
    age: int | None = Field(default=None, ge=0, le=130)
    gender: str | None = None
    height_cm: float | None = None
    weight_kg: float | None = None
    locale: str | None = None
    timezone: str | None = None


class AIAnalyticsContext(BaseModel):
    """Bounded slice of A8 analytics output, small enough for a local model."""

    record_count: int = Field(default=0, ge=0)
    metrics: list[str] = Field(default_factory=list, description="Metric keys included.")
    summary: list[AINumber] = Field(default_factory=list)
    trends: list[AITrendFact] = Field(default_factory=list)
    baselines: list[AIBaselineFact] = Field(default_factory=list)
    readiness: AIReadinessFact | None = None
    coverage: AICoverageFact | None = None
    truncated: bool = Field(
        default=False, description="True when requested metrics exceeded the context budget."
    )
    dropped_metrics: list[str] = Field(default_factory=list)


class HealthContext(BaseModel):
    """Everything AI is allowed to see — and nothing else.

    This is the whole privacy surface of the AI feature: a bounded date range,
    the requested metric keys, the analytics facts for them, an optional profile
    sliver, and the numeric allow-list. There is no field for raw records, no
    query, and no way for a model to ask the server for more (ADR-0003).
    """

    range: AIContextRange
    analytics: AIAnalyticsContext
    profile: AIProfileContext | None = None
    numbers: list[AINumber] = Field(
        default_factory=list, description="Numerical truth: every number AI may quote."
    )
    contract_version: str
    generated_at: datetime
    notes: list[str] = Field(
        default_factory=list, description="Explicit statements about missing or excluded data."
    )


class AIGeneratedContent(BaseModel):
    """AI output as submitted by the client for validation and storage.

    Strict on purpose: bounded length and no blanks from the shape, plus — enforced
    by the service, not by the shape alone — every quoted number must exist in
    ``HealthContext.numbers``, and every ``numbers_used`` key must be one of them.
    """

    text: str = Field(min_length=1, max_length=4000)
    numbers_used: list[str] = Field(
        default_factory=list,
        max_length=32,
        description="Keys from `HealthContext.numbers` that the text quotes.",
    )


class AIContextRequest(BaseModel):
    """Ask for a controlled context (no generation, no persistence)."""

    range: AIContextRange | None = None
    metrics: list[str] = Field(
        default_factory=list,
        max_length=32,
        description="Metric keys to include; empty means the default readiness metrics.",
    )
    days: int = Field(default=7, ge=1, le=90, description="Used when `range` is omitted.")
    include_profile: bool = Field(default=True, description="Attach the profile sliver.")
    contract_version: str | None = Field(
        default=None, description="Client's contract version; rejected when incompatible."
    )


class AIContextResponse(BaseModel):
    """The prepared context handed to whatever model the client runs."""

    context: HealthContext
    numbers: list[AINumber] = Field(default_factory=list)
    contract_version: str
    generated_at: datetime


class AIAnalysisRequest(BaseModel):
    """Validate and store the model's answer for one analysis operation."""

    operation: AIAnalysisOperation
    range: AIContextRange | None = None
    metrics: list[str] = Field(default_factory=list, max_length=32)
    question: str | None = Field(
        default=None, max_length=1000, description="Required for `insight_explanation`."
    )
    insight_id: int | None = Field(
        default=None, description="Stored A8 insight being explained, when applicable."
    )
    model: AIModelMetadata | None = Field(
        default=None, description="Opaque client model description; required when `reply` is sent."
    )
    reply: AIGeneratedContent | None = Field(
        default=None, description="The model's output; required on this endpoint."
    )
    contract_version: str | None = None


class AIAnalysisResult(BaseModel):
    """Validated analysis answer plus the context it was allowed to use."""

    operation: AIAnalysisOperation
    contract_version: str
    context: HealthContext
    numbers: list[AINumber] = Field(default_factory=list)
    content: AIGeneratedContent | None = None
    insight_id: int | None = Field(
        default=None, description="Stored insight row created for this answer."
    )
    model: AIModelMetadata | None = None
    empty_reason: str | None = Field(
        default=None, description="Why the context carried no data, when it did not."
    )
    generated_at: datetime


class AiMessageRequest(BaseModel):
    """Send one user message; conversation_id null starts a new thread."""

    conversation_id: int | None = None
    message: str = Field(min_length=1, max_length=4000)
    context: AiContext | None = None


class AiMessage(BaseModel):
    """One stored assistant message returned by the AI endpoint."""

    id: int
    role: Literal["assistant"] = "assistant"
    content: str
    created_at: datetime


class AiMessageResponse(BaseModel):
    """AI reply contract: new message plus the conversation to keep sending."""

    conversation_id: int
    message: AiMessage
    finish_reason: Literal["stop", "length", "error"] = "stop"


class AIChatRequest(AiMessageRequest):
    """One chat turn: the user's message plus the model's validated reply.

    Extends the frozen A3 `AiMessageRequest` additively — `conversation_id`,
    `message`, and `context` keep their frozen meaning — with the A9 selection
    and validation fields. `intent` separates an open conversation from a direct
    health question; both are answered by the client's own model.
    """

    intent: AIChatIntent = Field(default="chat")
    range: AIContextRange | None = None
    metrics: list[str] = Field(default_factory=list, max_length=32)
    model: AIModelMetadata | None = None
    reply: AIGeneratedContent | None = Field(
        default=None, description="The model's output; required on this endpoint."
    )
    contract_version: str | None = None


class AIChatResponse(AiMessageResponse):
    """Frozen A3 envelope plus the context and truth the reply was checked against."""

    intent: AIChatIntent = "chat"
    context: HealthContext | None = None
    numbers: list[AINumber] = Field(default_factory=list)
    model: AIModelMetadata | None = None
    contract_version: str = ""
