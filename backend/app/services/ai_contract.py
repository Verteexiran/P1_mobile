"""Model-independent AI contract rules (Task A9) — pure functions, no I/O.

Everything the AI feature promises is decided here, without a database, a
clock, an HTTP call, or a model:

- **Contract versioning.** `CONTRACT_VERSION` is what every response advertises.
  A client may send its own version; a different *major* version is rejected
  loudly instead of being silently misread, while another *minor* version of the
  same major is accepted (additive-only v1, ADR-0004).
- **Capability gating, not model gating.** Operations require
  `AIModelCapabilities` booleans (`chat`, `structured_output`). No product name,
  parameter count, or vendor appears anywhere in this module — a bigger local
  model, a smaller one, and a future unknown model are all equally valid inputs
  as long as they declare what they can do.
- **Numerical truth.** `validate_content` is the enforcement point for "AI may
  explain numbers, never invent them": every numeric token in a submitted reply
  must match a value the server published in `HealthContext.numbers` (exactly,
  rounded to fewer decimals, or as its percentage rendering). Anything else is a
  ``422`` naming the offending values.
- **Bounds.** Context size, range length, question length, and reply length are
  capped here, so a small local model is never handed a wall of text and a large
  one cannot smuggle an unbounded payload.

No LLM, no fine-tuning, no training, no runtime dependency: this module is the
whole "AI" the backend owns, and it is arithmetic and validation.
"""

from __future__ import annotations

import re
from datetime import date, timedelta

from app.core.errors import ApiException, ErrorDetail
from app.schemas.ai import (
    AIContextRange,
    AIGeneratedContent,
    AIModelCapabilities,
    AIModelMetadata,
)
from app.services import analytics_config as cfg

# --- Contract version --------------------------------------------------------

CONTRACT_VERSION: str = "1.0"
"""Version this build implements and advertises (semantic, ``major.minor``)."""

CONTRACT_MAJOR: int = 1
"""Only a different major means "I do not understand this contract"."""


# --- Operations and intents ---------------------------------------------------

ANALYSIS_OPERATIONS: tuple[str, ...] = (
    "health_summary",
    "insight_explanation",
    "weekly_recap",
    "monthly_recap",
)
CHAT_INTENTS: tuple[str, ...] = ("chat", "health_question")

OPERATION_DEFAULT_DAYS: dict[str, int] = {
    "health_summary": 7,
    "insight_explanation": 14,
    "weekly_recap": 7,
    "monthly_recap": 30,
}
"""Default look-back per operation — the server picks it, never the model."""

REQUIRED_CAPABILITIES: dict[str, tuple[str, ...]] = {
    "chat": ("chat",),
    "analysis": ("chat", "structured_output"),
}
"""Minimum capability set per surface, checked against client metadata."""

MINIMUM_MODEL_CAPABILITIES = AIModelCapabilities(
    chat=True,
    streaming=False,
    structured_output=True,
    max_context_messages=8,
    max_message_chars=4000,
)
# --- Bounds (one place, so status, docs, and tests agree) ---------------------


def _positive(value: int) -> int:
    assert value > 0  # configuration sanity, not user input
    return value


MAX_CONTEXT_DAYS: int = _positive(90)  # matches the frozen AiContext.days ceiling
MAX_CONTEXT_METRICS: int = _positive(12)
MAX_MESSAGE_CHARS: int = _positive(4000)  # matches the frozen AiMessageRequest
MAX_REPLY_CHARS: int = _positive(4000)
MAX_QUESTION_CHARS: int = _positive(1000)
MAX_MESSAGES_PER_DAY: int = _positive(100)
MAX_CONVERSATION_MESSAGES: int = _positive(200)
MAX_REPORTED_NUMBERS: int = _positive(12)

DEFAULT_CONTEXT_METRICS: tuple[str, ...] = (
    cfg.METRIC_SLEEP,
    cfg.METRIC_RESTING_HEART_RATE,
    cfg.METRIC_STEPS,
    cfg.METRIC_HRV,
    cfg.METRIC_RECOVERY,
)
"""Metrics a request gets when it names none (the readiness set)."""


def _fail(message: str, *, field: str | None = None, error_type: str = "invalid") -> ApiException:
    """The one 422 shape this module raises, always with a field-level detail."""
    details = [ErrorDetail(field=field, message=message, type=error_type)]
    return ApiException(422, "validation_error", message, details)


# --- Versioning ---------------------------------------------------------------


def parse_version(version: str) -> tuple[int, int]:
    """Parse ``"major.minor"``; anything else is a contract error, not a default."""
    match = re.fullmatch(r"(\d+)\.(\d+)", version.strip())
    if match is None:
        raise _fail(
            f"Unsupported contract version '{version}'; this server implements {CONTRACT_VERSION}.",
            field="contract_version",
            error_type="unsupported_contract_version",
        )
    return int(match.group(1)), int(match.group(2))


def is_compatible(version: str | None) -> bool:
    """Whether a client running ``version`` can be served by this build.

    ``None`` (client did not say) is compatible — A3 clients send no version.
    """
    if version is None:
        return True
    major, _minor = parse_version(version)
    return major == CONTRACT_MAJOR


def require_compatible(version: str | None, *, field: str = "contract_version") -> None:
    """Reject an incompatible major version instead of misreading the payload."""
    if not is_compatible(version):
        major, minor = parse_version(version)  # type: ignore[arg-type]
        raise _fail(
            f"Contract version {major}.{minor} is not compatible with this server "
            f"({CONTRACT_VERSION}); update the app or pin major {CONTRACT_MAJOR}.",
            field=field,
            error_type="unsupported_contract_version",
        )


# --- Capabilities -------------------------------------------------------------


def require_capabilities(
    model: AIModelMetadata | None,
    required: tuple[str, ...],
    *,
    field: str = "model",
) -> None:
    """Check declared capabilities, never model identity.

    A missing ``model`` is allowed (a client may decline to identify its model);
    an identified model that lacks a required capability is refused, because the
    alternative would be accepting output this contract cannot validate.
    """
    if model is None:
        return
    missing = [name for name in required if not getattr(model.capabilities, name, False)]
    if missing:
        raise _fail(
            "The declared model capabilities do not cover this operation "
            f"(missing: {', '.join(missing)}).",
            field=f"{field}.capabilities",
            error_type="missing_capability",
        )


# --- Ranges and metric selection ---------------------------------------------


def default_range(operation: str, today: date) -> AIContextRange:
    """The server-chosen window for an operation (never model-chosen)."""
    days = OPERATION_DEFAULT_DAYS.get(operation, OPERATION_DEFAULT_DAYS["health_summary"])
    return AIContextRange(start=today - timedelta(days=days - 1), end=today)


def validate_range(value: AIContextRange, *, field: str = "range") -> AIContextRange:
    """Reject reversed and over-long ranges: both are client mistakes, not data."""
    if value.end < value.start:
        raise _fail(
            "range.end must not be before range.start.",
            field=f"{field}.end",
            error_type="reversed_range",
        )
    span = (value.end - value.start).days + 1
    if span > MAX_CONTEXT_DAYS:
        raise _fail(
            f"Range too long: at most {MAX_CONTEXT_DAYS} days are supported (got {span}).",
            field=f"{field}.start",
            error_type="range_too_long",
        )
    return value


def select_metrics(requested: list[str]) -> tuple[list[str], list[str]]:
    """Normalize requested metric keys and apply the context budget.

    Returns ``(included, dropped)``: an empty request falls back to
    `DEFAULT_CONTEXT_METRICS`, duplicates and blanks are removed, order is kept
    (so the context is deterministic), and anything beyond `MAX_CONTEXT_METRICS`
    is *reported* as dropped rather than silently truncated.
    """
    wanted = [item.strip() for item in requested if item and item.strip()]
    if not wanted:
        wanted = list(DEFAULT_CONTEXT_METRICS)
    unique: list[str] = []
    for metric in wanted:
        if metric not in unique:
            unique.append(metric)
    return unique[:MAX_CONTEXT_METRICS], unique[MAX_CONTEXT_METRICS:]


# --- Numerical truth ----------------------------------------------------------

# Tokens that are *not* claims about the user's health are masked before
# validation, so a reply may mention the date range or a version without
# tripping the numerical-truth rule.
_MASKED = (
    re.compile(r"\d{4}-\d{2}-\d{2}(?:[T ]\d{1,2}:\d{2}(?::\d{2})?Z?)?"),  # ISO date/time
    re.compile(r"\bv\d+(?:\.\d+)+\b"),  # explicit version strings (v1.0)
    re.compile(r"\b\d+(?:st|nd|rd|th)\b", re.IGNORECASE),  # ordinals ("1st")
)
_THOUSANDS = re.compile(r"(?<=\d),(?=\d{3}(?!\d))")
_NUMBER = re.compile(r"[-+]?\d+(?:\.\d+)?")


def extract_numbers(text: str) -> list[float]:
    """Every numeric value the text asserts, in order of appearance.

    Dates, version strings, and ordinals are masked out first (they are not
    health claims), and thousands separators are removed so "8,000" is read as
    the single value 8000 rather than two numbers.
    """
    masked = text
    for pattern in _MASKED:
        masked = pattern.sub(" ", masked)
    masked = _THOUSANDS.sub("", masked)
    return [float(match.group(0)) for match in _NUMBER.finditer(masked)]


def _close(candidate: float, allowed: float) -> bool:
    """Whether two values are the same number for contract purposes.

    Deliberately strict (1e-9 relative): quoting *less* precision is allowed and
    handled by `matches_published`, while inventing *extra* digits is not.
    """
    return abs(candidate - allowed) <= 1e-9 * max(1.0, abs(allowed))


def _decimals(value: float) -> int:
    """How many decimals the text used — quoting fewer is allowed, more is not."""
    text = repr(value)
    return len(text.split(".")[1].rstrip("0")) if "." in text else 0


def matches_published(candidate: float, allowed: float) -> bool:
    """Whether ``candidate`` is a legitimate rendering of ``allowed``.

    Three documented forms count, because all three state the same fact: the
    published value, the same value rounded to fewer decimals ("68.43" for
    68.4286), and — for a normalized value between 0 and 1, i.e. a ratio — its
    percentage rendering ("43%" for 0.4286). Anything else is an invented
    number: a different value, extra precision the server never published, or a
    rescaled value that the unit does not justify.
    """
    if _close(candidate, allowed):
        return True
    if round(allowed, _decimals(candidate)) == candidate:
        return True
    if 0.0 <= allowed <= 1.0:
        percent = allowed * 100.0
        if _close(candidate, percent):
            return True
        if round(percent, _decimals(candidate)) == candidate:
            return True
    return False


def unbacked_numbers(text: str, published: list[float]) -> list[float]:
    """Numeric values in ``text`` that no published number supports."""
    offending: list[float] = []
    for candidate in extract_numbers(text):
        if any(matches_published(candidate, allowed) for allowed in published):
            continue
        if candidate not in offending:  # first occurrence only, order preserved
            offending.append(candidate)
    return offending


def validate_content(
    content: AIGeneratedContent,
    numbers: list,
    *,
    field: str = "reply",
) -> AIGeneratedContent:
    """Reject malformed or unbacked AI output — the strict-output gate.

    Three distinct failures, all ``422 validation_error`` so the client can show
    one honest message: blank or over-long text, a `numbers_used` key the server
    never published, and any numeric value in the text that no published number
    supports. The returned value is the normalized content that is safe to store
    and display — the backend never rewrites the wording, it only refuses text
    that claims numbers it did not supply.
    """
    text = content.text.strip()
    if not text:
        raise _fail("AI output must not be blank.", field=f"{field}.text", error_type="empty_reply")
    if len(text) > MAX_REPLY_CHARS:
        raise _fail(
            f"AI output too long: at most {MAX_REPLY_CHARS} characters.",
            field=f"{field}.text",
            error_type="reply_too_long",
        )

    published_keys = {number.key for number in numbers}
    unknown_keys = [key for key in content.numbers_used if key not in published_keys]
    if unknown_keys:
        raise _fail(
            "numbers_used references numbers the server did not publish: "
            f"{', '.join(sorted(unknown_keys)[:MAX_REPORTED_NUMBERS])}.",
            field=f"{field}.numbers_used",
            error_type="unknown_number_key",
        )

    offending = unbacked_numbers(text, [number.value for number in numbers])
    if offending:
        rendered = ", ".join(f"{value:g}" for value in offending[:MAX_REPORTED_NUMBERS])
        raise _fail(
            "AI output states numbers that are not in the supplied context; analytics "
            f"values must be quoted from it ({rendered}).",
            field=f"{field}.text",
            error_type="unbacked_number",
        )

    return AIGeneratedContent(text=text, numbers_used=list(content.numbers_used))


def reply_title(text: str, *, limit: int = 200) -> str:
    """First line of a reply, bounded — stored as the insight title."""
    first_line = text.strip().splitlines()[0] if text.strip() else "AI analysis"
    return first_line[:limit]


"""What `GET /ai/status` advertises as the smallest usable client model."""
