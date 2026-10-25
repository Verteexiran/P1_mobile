"""Task A9: the model-independent AI contract.

The suite follows the rules the contract promises, in four layers:

1. **Contract rules** (pure, no HTTP) — version compatibility, capability
   gating, range/metric bounds, and the numerical-truth validator, including the
   malformed-output rejections.
2. **Schemas** — the frozen A3 shapes are preserved by the A9 extensions, the
   context is bounded, and no schema enumerates a specific model.
3. **Endpoints** — authentication, controlled context, analysis storage, chat
   persistence, per-user isolation, quotas, and explicit missing-data behavior.
4. **Model independence** — structural: no vendor/model name may appear anywhere
   in the backend, and an unknown future model is a valid request.
"""

from datetime import date, datetime, timedelta
from pathlib import Path
from unittest.mock import patch

import pytest
from sqlalchemy import select

import app
from app.core.errors import ApiException
from app.core.security import create_access_token
from app.models.derived import ChatMessage, Conversation, Insight
from app.models.health import HealthRecord
from app.models.user import User
from app.schemas.ai import (
    AIChatRequest,
    AIChatResponse,
    AIContextRange,
    AIGeneratedContent,
    AiMessageRequest,
    AiMessageResponse,
    AIModelCapabilities,
    AIModelMetadata,
    AINumber,
    AiStatusResponse,
    HealthContext,
)
from app.services import ai_contract as contract
from app.services.analytics_service import utc_today

STATUS_URL = "/api/v1/ai/status"
CONTEXT_URL = "/api/v1/ai/context"
ANALYSIS_URL = "/api/v1/ai/analysis"
MESSAGES_URL = "/api/v1/ai/messages"

# Model ids that do not exist yet, on purpose: the contract must accept any of
# them, because the client is the only party that knows what it runs.
FUTURE_MODELS = [
    "local-small-1b",
    "local-large-70b",
    "phone-npu-tiny",
    "something-shipped-next-year",
]


def _register(client, email):
    """Signup + verify a fresh account; return its auth headers."""
    from app.services.otp_providers import get_otp_provider

    assert client.post("/api/v1/auth/signup", json={"email": email, "password": "correct-horse"})
    code = get_otp_provider("email").last_code(email)
    response = client.post("/api/v1/auth/verify", json={"email": email, "code": code})
    assert response.status_code == 200, response.text
    tokens = response.json()
    return {"Authorization": f"Bearer {tokens['tokens']['access_token']}"}


def _user_id(db, email) -> int:
    return db.scalar(select(User.id).where(User.email == email))


def _model(model_id: str = "local-chat-3b", **overrides) -> dict:
    """A valid model description for an unknown, client-side model."""
    payload = {
        "model_id": model_id,
        "version": "2026.10",
        "runtime": "on_device",
        "capabilities": {
            "chat": True,
            "streaming": False,
            "structured_output": True,
            "max_context_messages": 8,
            "max_message_chars": 4000,
        },
    }
    payload.update(overrides)
    return payload


def _content(text: str, numbers_used: list[str] | None = None) -> dict:
    return {"text": text, "numbers_used": numbers_used or []}


def _dataset(today: date | None = None) -> list[dict]:
    """Weight readings on the last three days — enough for real aggregates."""
    anchor = today or utc_today()
    return [
        {
            "metric_type": "weight",
            "value_num": value,
            "unit": "kg",
            "measured_at": datetime(
                (anchor - timedelta(days=offset)).year,
                (anchor - timedelta(days=offset)).month,
                (anchor - timedelta(days=offset)).day,
                7,
            ),
        }
        for offset, value in ((2, 68.0), (1, 69.0), (0, 70.0))
    ]


def _store(db, email, rows) -> None:
    """Insert fixed records for ``email`` directly (no HTTP sync noise)."""
    user_id = _user_id(db, email)
    for row in rows:
        db.add(HealthRecord(user_id=user_id, source_id=None, **row))
    db.commit()


# --- Contract versioning ------------------------------------------------------


def test_contract_version_is_semantic_and_self_consistent():
    major, minor = contract.parse_version(contract.CONTRACT_VERSION)
    assert major == contract.CONTRACT_MAJOR
    assert minor >= 0


@pytest.mark.parametrize(
    ("version", "expected"),
    [
        (None, True),  # an A3 client sends no version at all
        ("1.0", True),  # this build
        ("1.7", True),  # a later minor of the same major (additive-only)
        ("2.0", False),  # a new major means a different contract
        ("0.9", False),  # the pre-freeze shape
    ],
)
def test_version_compatibility_is_major_based(version, expected):
    assert contract.is_compatible(version) is expected


@pytest.mark.parametrize("version", ["1", "v1.0", "one.zero", "1.0.0", "", "  "])
def test_unparsable_versions_are_rejected_not_defaulted(version):
    with pytest.raises(ApiException) as excinfo:
        contract.require_compatible(version)
    assert excinfo.value.status_code == 422
    assert excinfo.value.details[0].type == "unsupported_contract_version"


def test_incompatible_major_is_rejected_with_an_actionable_message():
    with pytest.raises(ApiException) as excinfo:
        contract.require_compatible("2.0")
    assert excinfo.value.status_code == 422
    assert "2.0" in excinfo.value.message
    assert contract.CONTRACT_VERSION in excinfo.value.message


# --- Capability gating (never model identity) ---------------------------------


def test_capabilities_are_required_only_when_a_model_is_declared():
    model = AIModelMetadata.model_validate(_model())
    contract.require_capabilities(model, contract.REQUIRED_CAPABILITIES["analysis"])
    contract.require_capabilities(None, contract.REQUIRED_CAPABILITIES["analysis"])


def test_a_model_without_structured_output_cannot_run_an_analysis():
    model = AIModelMetadata.model_validate(
        _model(
            capabilities={**AIModelCapabilities(chat=True).model_dump(), "structured_output": False}
        )
    )
    with pytest.raises(ApiException) as excinfo:
        contract.require_capabilities(model, contract.REQUIRED_CAPABILITIES["analysis"])
    assert excinfo.value.status_code == 422
    assert excinfo.value.details[0].type == "missing_capability"
    assert "structured_output" in excinfo.value.message


def test_a_model_that_cannot_chat_cannot_answer_a_question():
    model = AIModelMetadata.model_validate(
        _model(
            capabilities={**AIModelCapabilities(chat=False).model_dump(), "structured_output": True}
        )
    )
    with pytest.raises(ApiException):
        contract.require_capabilities(model, contract.REQUIRED_CAPABILITIES["chat"])


# --- Ranges and metric budgets ------------------------------------------------


def test_default_ranges_are_chosen_by_the_server_per_operation():
    today = date(2026, 10, 10)
    assert contract.default_range("health_summary", today) == AIContextRange(
        start=date(2026, 10, 4), end=today
    )
    assert contract.default_range("weekly_recap", today) == AIContextRange(
        start=date(2026, 10, 4), end=today
    )
    assert contract.default_range("monthly_recap", today) == AIContextRange(
        start=date(2026, 9, 11), end=today
    )
    assert contract.default_range("insight_explanation", today) == AIContextRange(
        start=date(2026, 9, 27), end=today
    )


@pytest.mark.parametrize(
    "value",
    [
        {"start": date(2026, 10, 3), "end": date(2026, 10, 1)},  # reversed
        {"start": date(2026, 10, 1), "end": date(2026, 1, 1)},  # reversed, far apart
    ],
)
def test_reversed_ranges_are_rejected_by_the_schema(value):
    with pytest.raises(ValueError):
        AIContextRange.model_validate(value)


def test_overlong_and_reversed_ranges_are_rejected_by_the_service_too():
    """Defense in depth: the validator still refuses a range it should never see."""
    too_long = AIContextRange.model_construct(start=date(2024, 1, 1), end=date(2026, 1, 1))
    with pytest.raises(ApiException) as excinfo:
        contract.validate_range(too_long)
    assert excinfo.value.status_code == 422
    assert excinfo.value.details[0].type == "range_too_long"

    reversed_range = AIContextRange.model_construct(start=date(2026, 10, 3), end=date(2026, 10, 1))
    with pytest.raises(ApiException) as reversed_exc:
        contract.validate_range(reversed_range)
    assert reversed_exc.value.details[0].type == "reversed_range"


def test_metric_selection_defaults_dedupes_and_reports_drops():
    included, dropped = contract.select_metrics([])
    assert included == list(contract.DEFAULT_CONTEXT_METRICS)
    assert dropped == []

    included, dropped = contract.select_metrics(["weight", " weight ", "", "sleep"])
    assert included == ["weight", "sleep"]  # order kept, duplicates and blanks removed

    too_many = [f"metric_{index}" for index in range(contract.MAX_CONTEXT_METRICS + 3)]
    included, dropped = contract.select_metrics(too_many)
    assert len(included) == contract.MAX_CONTEXT_METRICS
    assert dropped == too_many[contract.MAX_CONTEXT_METRICS :]  # reported, never silent


# --- Numerical truth: the core rule ------------------------------------------


def _numbers() -> list[AINumber]:
    return [
        AINumber(
            key="summary.weight.avg",
            label="weight average",
            metric_type="weight",
            value=68.4286,
            unit="kg",
            window_start=date(2026, 10, 1),
            window_end=date(2026, 10, 3),
            origin="summary",
        ),
        AINumber(
            key="summary.coverage.ratio",
            label="Share of days with data",
            value=0.4286,
            unit="ratio",
            window_start=date(2026, 10, 1),
            window_end=date(2026, 10, 3),
            origin="coverage",
        ),
        AINumber(
            key="profile.age",
            label="Age",
            value=29.0,
            unit="years",
            window_start=date(2026, 10, 3),
            window_end=date(2026, 10, 3),
            origin="profile",
        ),
    ]


def test_number_extraction_masks_dates_versions_ordinals_and_groups_thousands():
    text = (
        "Between 2026-10-01 and 2026-10-03 you averaged 68.4 hours (v1.0), "
        "in your 1st week, walking 8,000 steps on 2 days."
    )
    assert contract.extract_numbers(text) == [68.4, 8000.0, 2.0]


@pytest.mark.parametrize(
    ("candidate", "allowed"),
    [
        (68.4286, 68.4286),  # exact published value
        (68.43, 68.4286),  # quoted with fewer decimals
        (68.4, 68.4286),  # quoted even coarser, as a model naturally would
        (42.86, 0.4286),  # percentage rendering of a ratio
        (43.0, 0.4286),  # rounded percentage
        (29.0, 29.0),  # a whole number
    ],
)
def test_legitimate_renderings_of_a_published_number_are_accepted(candidate, allowed):
    assert contract.matches_published(candidate, allowed) is True


@pytest.mark.parametrize(
    ("candidate", "allowed"),
    [
        (70.1, 68.4286),  # a different value
        (68.42861, 68.4286),  # more precision than the server published
        (6842.86, 68.4286),  # a unit mistake
        (1.0, 0.4286),  # neither the ratio nor its percentage
    ],
)
def test_invented_numbers_are_not_matched(candidate, allowed):
    assert contract.matches_published(candidate, allowed) is False


def test_valid_reply_is_accepted_and_normalized():
    content = AIGeneratedContent.model_validate(
        _content(
            "  Your weight averaged 68.43 kg, about 43% of days covered.  ", ["summary.weight.avg"]
        )
    )
    validated = contract.validate_content(content, _numbers())
    assert validated.text.startswith("Your weight")  # trimmed, wording untouched
    assert validated.numbers_used == ["summary.weight.avg"]


def test_reply_with_an_invented_number_is_rejected():
    content = AIGeneratedContent.model_validate(_content("Your weight averaged 71.2 kg."))
    with pytest.raises(ApiException) as excinfo:
        contract.validate_content(content, _numbers())
    assert excinfo.value.status_code == 422
    assert excinfo.value.details[0].type == "unbacked_number"
    assert "71.2" in excinfo.value.message


def test_reply_without_any_published_numbers_may_not_quote_any():
    """A reply built with no shared context has an empty allow-list."""
    content = AIGeneratedContent.model_validate(_content("You averaged 68.4 hours."))
    with pytest.raises(ApiException) as excinfo:
        contract.validate_content(content, [])
    assert excinfo.value.details[0].type == "unbacked_number"

    prose = AIGeneratedContent.model_validate(
        _content("I do not have enough recorded data to answer that yet.")
    )
    assert contract.validate_content(prose, []).text.startswith("I do not")


def test_blank_reply_is_rejected():
    with pytest.raises(ApiException) as blank:
        contract.validate_content(AIGeneratedContent.model_validate(_content("   ")), _numbers())
    assert blank.value.details[0].type == "empty_reply"


def test_overlong_reply_is_rejected_by_the_schema_and_the_validator():
    """Both layers bound the text: the shape refuses it, the service refuses it too."""
    with pytest.raises(ValueError):
        AIGeneratedContent.model_validate(_content("x" * (contract.MAX_REPLY_CHARS + 1)))

    smuggled = AIGeneratedContent.model_construct(
        text="x" * (contract.MAX_REPLY_CHARS + 1), numbers_used=[]
    )
    with pytest.raises(ApiException) as too_long:
        contract.validate_content(smuggled, _numbers())
    assert too_long.value.details[0].type == "reply_too_long"


def test_unknown_number_keys_are_rejected():
    content = AIGeneratedContent.model_validate(
        _content("Your weight averaged 68.43 kg.", ["summary.weight.made_up"])
    )
    with pytest.raises(ApiException) as excinfo:
        contract.validate_content(content, _numbers())
    assert excinfo.value.details[0].type == "unknown_number_key"


def test_reply_title_is_the_first_line_and_bounded():
    assert contract.reply_title("First line\nsecond line") == "First line"
    assert len(contract.reply_title("x" * 500)) == 200


# --- Schemas: additive, strict, model-agnostic -------------------------------


def test_chat_schemas_preserve_the_frozen_a3_field_set():
    """ADR-0004: A9 extends the frozen shapes, it never replaces their fields."""
    request_fields = set(AIChatRequest.model_fields)
    assert set(AiMessageRequest.model_fields) <= request_fields
    response_fields = set(AIChatResponse.model_fields)
    assert set(AiMessageResponse.model_fields) <= response_fields

    # An A3 body (no A9 fields at all) still validates.
    frozen = AIChatRequest.model_validate(
        {"conversation_id": None, "message": "hi", "context": {"include": ["readiness"], "days": 7}}
    )
    assert frozen.intent == "chat"
    assert frozen.reply is None


def test_status_schema_adds_only_optional_fields():
    a3 = set(AiStatusResponse.model_fields)
    frozen_only = {
        "available",
        "provider",
        "model",
        "capabilities",
        "limits",
    }
    assert frozen_only <= a3
    added = a3 - frozen_only
    assert {"contract_version", "supported_operations", "server_generates_content"} <= added
    # every added field is optional: the A3 example payload still validates
    assert (
        AiStatusResponse.model_validate(
            {
                "available": True,
                "provider": None,
                "model": None,
                "capabilities": ["chat", "insight"],
                "limits": {
                    "max_message_chars": 4000,
                    "max_messages_per_day": 100,
                    "max_conversation_messages": 200,
                },
            }
        ).contract_version
        == ""
    )


def test_no_schema_enumerates_a_specific_model():
    """`model_id` is opaque; `runtime` says where, never what."""
    for model_id in FUTURE_MODELS:
        model = AIModelMetadata.model_validate(_model(model_id))
        assert model.model_id == model_id
        assert model.runtime == "on_device"

    with pytest.raises(ValueError):
        AIModelMetadata.model_validate({**_model(), "runtime": "some-vendor-runtime"})
    with pytest.raises(ValueError):
        AIModelMetadata.model_validate({**_model(), "model_id": ""})


def test_capabilities_bound_the_client_model():
    with pytest.raises(ValueError):
        AIModelCapabilities(chat=True, max_context_messages=0)
    with pytest.raises(ValueError):
        AIModelCapabilities(chat=True, max_message_chars=999_999)


def test_context_range_and_numbers_validate_their_own_bounds():
    with pytest.raises(ValueError):  # a reversed range is caught by the shape itself
        AIContextRange(start=date(2026, 10, 3), end=date(2026, 10, 1))
    number = AINumber(
        key="k",
        label="l",
        value=1.0,
        window_start=date(2026, 10, 1),
        window_end=date(2026, 10, 2),
        origin="summary",
    )
    assert number.origin == "summary"
    with pytest.raises(ValueError):
        AINumber.model_validate({**number.model_dump(mode="json"), "origin": "made-up"})


def test_health_context_carries_no_raw_records_field():
    """The privacy surface is explicit: analytics facts, profile, numbers."""
    fields = set(HealthContext.model_fields)
    assert fields == {
        "range",
        "analytics",
        "profile",
        "numbers",
        "contract_version",
        "generated_at",
        "notes",
    }


# --- Authentication boundary --------------------------------------------------

AI_CALLS = [
    ("get", STATUS_URL, None),
    ("post", CONTEXT_URL, {"days": 7}),
    (
        "post",
        ANALYSIS_URL,
        {"operation": "health_summary", "reply": {"text": "hi", "numbers_used": []}},
    ),
    ("post", MESSAGES_URL, {"message": "hi", "reply": {"text": "hi"}}),
]


@pytest.mark.parametrize(("method", "url", "body"), AI_CALLS)
def test_ai_endpoints_require_a_token(client, method, url, body):
    response = getattr(client, method)(url, **({"json": body} if body else {}))
    assert response.status_code == 401


@pytest.mark.parametrize(("method", "url", "body"), AI_CALLS)
def test_forged_token_is_rejected(client, method, url, body):
    headers = {"Authorization": "Bearer not.a.token"}
    response = getattr(client, method)(url, headers=headers, **({"json": body} if body else {}))
    assert response.status_code == 401


@pytest.mark.parametrize(("method", "url", "body"), AI_CALLS)
def test_token_for_a_deleted_account_is_unauthorized(client, method, url, body):
    headers = {"Authorization": f"Bearer {create_access_token(999_999, 1)}"}
    response = getattr(client, method)(url, headers=headers, **({"json": body} if body else {}))
    assert response.status_code == 401


# --- GET /ai/status -----------------------------------------------------------


def test_status_advertises_the_contract_without_naming_a_model(client):
    headers = _register(client, "ai-status@example.com")
    response = client.get(STATUS_URL, headers=headers)
    assert response.status_code == 200, response.text
    payload = response.json()

    assert payload["available"] is True
    assert payload["provider"] is None  # the server runs no model
    assert payload["model"] is None
    assert payload["server_generates_content"] is False
    assert payload["contract_version"] == contract.CONTRACT_VERSION
    assert payload["supported_operations"] == list(contract.ANALYSIS_OPERATIONS)
    assert payload["supported_intents"] == list(contract.CHAT_INTENTS)
    assert payload["required_model_capabilities"]["chat"] is True
    assert payload["limits"] == {
        "max_message_chars": contract.MAX_MESSAGE_CHARS,
        "max_messages_per_day": contract.MAX_MESSAGES_PER_DAY,
        "max_conversation_messages": contract.MAX_CONVERSATION_MESSAGES,
    }
    assert payload["max_context_metrics"] == contract.MAX_CONTEXT_METRICS
    assert payload["max_context_days"] == contract.MAX_CONTEXT_DAYS


def test_status_does_not_leak_any_data(client):
    """The probe is a static capability document, not a data endpoint."""
    headers = _register(client, "ai-status-nodata@example.com")
    first = client.get(STATUS_URL, headers=headers).json()
    other = _register(client, "ai-status-other@example.com")
    second = client.get(STATUS_URL, headers=other).json()
    assert first == second


# --- POST /ai/context ---------------------------------------------------------


def test_context_is_controlled_bounded_and_publishes_the_numbers(client, db):
    email = "ai-context@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())

    response = client.post(
        CONTEXT_URL,
        json={"days": 7, "metrics": ["weight"], "contract_version": "1.0"},
        headers=headers,
    )
    assert response.status_code == 200, response.text
    payload = response.json()
    context = payload["context"]

    assert payload["contract_version"] == contract.CONTRACT_VERSION
    assert context["range"]["end"] == utc_today().isoformat()
    assert context["analytics"]["record_count"] == 3
    assert context["analytics"]["metrics"] == ["weight"]
    assert context["analytics"]["coverage"]["observed"] == 3
    # Every published number is keyed, windowed, and traceable to an A8 object.
    assert context["numbers"], "the context must publish the numbers AI may quote"
    for number in context["numbers"]:
        assert set(number) == {
            "key",
            "label",
            "metric_type",
            "value",
            "unit",
            "window_start",
            "window_end",
            "origin",
        }
        assert number["origin"] in {
            "summary",
            "trend",
            "baseline",
            "readiness",
            "coverage",
            "profile",
        }
        assert number["window_start"] <= number["window_end"]
    keys = {number["key"] for number in context["numbers"]}
    assert "summary.weight.avg" in keys
    assert "summary.record_count" in keys


def test_context_never_exposes_unrequested_metrics(client, db):
    email = "ai-context-scope@example.com"
    headers = _register(client, email)
    _store(
        db,
        email,
        _dataset()
        + [
            {
                "metric_type": "glucose",
                "value_num": 95.0,
                "unit": "mg/dL",
                "measured_at": datetime(utc_today().year, utc_today().month, utc_today().day, 9)
                - timedelta(days=1),
            }
        ],
    )

    payload = client.post(
        CONTEXT_URL, json={"days": 7, "metrics": ["weight"]}, headers=headers
    ).json()

    keys = {number["key"] for number in payload["context"]["numbers"]}
    assert not any("glucose" in key for key in keys)
    assert any("not requested" in note for note in payload["context"]["notes"])


def test_context_reports_missing_data_instead_of_inventing_it(client):
    headers = _register(client, "ai-context-empty@example.com")
    payload = client.post(CONTEXT_URL, json={"days": 7}, headers=headers).json()

    context = payload["context"]
    assert payload["numbers"] == []
    assert context["analytics"]["record_count"] == 0
    assert context["analytics"]["readiness"] is None
    assert any("No health records" in note for note in context["notes"])


def test_context_without_profile_omits_it(client, db):
    email = "ai-context-noprofile@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())
    payload = client.post(
        CONTEXT_URL, json={"days": 7, "include_profile": False}, headers=headers
    ).json()
    assert payload["context"]["profile"] is None
    assert not any(number["key"].startswith("profile.") for number in payload["numbers"])


def test_context_drops_metrics_beyond_the_budget_instead_of_truncating(client):
    headers = _register(client, "ai-context-budget@example.com")
    metrics = [f"metric_{index}" for index in range(contract.MAX_CONTEXT_METRICS + 2)]
    payload = client.post(CONTEXT_URL, json={"metrics": metrics}, headers=headers).json()

    analytics = payload["context"]["analytics"]
    assert analytics["truncated"] is True
    assert len(analytics["metrics"]) <= contract.MAX_CONTEXT_METRICS
    assert analytics["dropped_metrics"] == metrics[contract.MAX_CONTEXT_METRICS :]
    assert any("exceeded the context budget" in note for note in payload["context"]["notes"])


@pytest.mark.parametrize(
    "body",
    [
        {"days": 7, "range": {"start": "2026-10-03", "end": "2026-10-01"}},  # reversed
        {"days": 7, "range": {"start": "2024-01-01", "end": "2026-01-01"}},  # too long
        {"days": 0},  # below the documented bound
        {"days": 91},  # above the documented bound
        {"metrics": ["a"] * 33},  # more keys than the schema allows
        {"contract_version": "2.0"},  # incompatible major
        {"contract_version": "v1.0"},  # unparsable
    ],
)
def test_context_rejects_invalid_requests_with_422(client, body):
    headers = _register(client, "ai-context-422@example.com")
    assert client.post(CONTEXT_URL, json=body, headers=headers).status_code == 422


# --- POST /ai/analysis --------------------------------------------------------


def test_analysis_validates_stores_and_echoes_the_context(client, db):
    email = "ai-analysis@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())
    user_id = _user_id(db, email)

    response = client.post(
        ANALYSIS_URL,
        json={
            "operation": "health_summary",
            "metrics": ["weight"],
            "model": _model(),
            "reply": _content("Your weight averaged 69 kg across 3 readings."),
            "contract_version": "1.0",
        },
        headers=headers,
    )
    assert response.status_code == 200, response.text
    payload = response.json()

    assert payload["operation"] == "health_summary"
    assert payload["contract_version"] == contract.CONTRACT_VERSION
    assert payload["content"]["text"] == "Your weight averaged 69 kg across 3 readings."
    assert payload["model"]["model_id"] == "local-chat-3b"
    assert payload["context"]["numbers"] == payload["numbers"]
    assert payload["empty_reason"] is None
    assert payload["insight_id"] is not None

    # The stored insight records which model wrote it — an AI answer can never be
    # mistaken for a deterministic A8 observation.
    insight = db.get(Insight, payload["insight_id"])
    assert insight.user_id == user_id
    assert insight.kind == "ai_health_summary"
    assert insight.body == payload["content"]["text"]
    assert insight.payload["model"]["model_id"] == "local-chat-3b"
    assert insight.payload["contract_version"] == contract.CONTRACT_VERSION


@pytest.mark.parametrize("operation", ["health_summary", "weekly_recap", "monthly_recap"])
def test_every_analysis_operation_uses_its_own_server_chosen_window(client, db, operation):
    email = f"ai-op-{operation}@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())

    payload = client.post(
        ANALYSIS_URL,
        json={
            "operation": operation,
            "metrics": ["weight"],
            "model": _model(),
            "reply": _content("Nothing numeric to add."),
        },
        headers=headers,
    ).json()

    end = date.fromisoformat(payload["context"]["range"]["end"])
    start = date.fromisoformat(payload["context"]["range"]["start"])
    assert end == utc_today()
    assert (end - start).days + 1 == contract.OPERATION_DEFAULT_DAYS[operation]
    assert payload["operation"] == operation


def test_insight_explanation_requires_a_question(client, db):
    email = "ai-analysis-question@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())
    base = {"operation": "insight_explanation", "model": _model(), "reply": _content("Because.")}

    assert client.post(ANALYSIS_URL, json=base, headers=headers).status_code == 422

    payload = client.post(
        ANALYSIS_URL, json={**base, "question": "Why did my sleep drop?"}, headers=headers
    ).json()
    assert payload["operation"] == "insight_explanation"


def test_analysis_of_a_foreign_insight_is_404(client, db):
    owner = _register(client, "ai-insight-owner@example.com")
    _store(db, "ai-insight-owner@example.com", _dataset())
    stored = client.post(
        ANALYSIS_URL,
        json={
            "operation": "health_summary",
            "model": _model(),
            "reply": _content("Summary text."),
        },
        headers=owner,
    ).json()

    other = _register(client, "ai-insight-other@example.com")
    response = client.post(
        ANALYSIS_URL,
        json={
            "operation": "insight_explanation",
            "question": "Explain this.",
            "insight_id": stored["insight_id"],
            "model": _model(),
            "reply": _content("Explained."),
        },
        headers=other,
    )
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "not_found"


def test_analysis_without_a_reply_is_rejected(client, db):
    """The server never writes AI text, so there is nothing to store."""
    email = "ai-analysis-noreply@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())

    response = client.post(
        ANALYSIS_URL, json={"operation": "health_summary", "model": _model()}, headers=headers
    )
    assert response.status_code == 422
    assert response.json()["error"]["details"][0]["type"] == "missing_reply"


def test_analysis_rejects_invented_numbers(client, db):
    email = "ai-analysis-badnumber@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())

    response = client.post(
        ANALYSIS_URL,
        json={
            "operation": "health_summary",
            "metrics": ["weight"],
            "model": _model(),
            "reply": _content("Your weight was 84.5 kg, way up."),
        },
        headers=headers,
    )
    assert response.status_code == 422
    body = response.json()
    assert body["error"]["details"][0]["type"] == "unbacked_number"
    assert "84.5" in body["error"]["details"][0]["message"]
    # Nothing was stored: a rejected answer leaves no trace.
    assert db.query(Insight).filter(Insight.user_id == _user_id(db, email)).count() == 0


def test_analysis_rejects_a_model_without_structured_output(client, db):
    email = "ai-analysis-capability@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())
    weak = _model()
    weak["capabilities"]["structured_output"] = False

    response = client.post(
        ANALYSIS_URL,
        json={
            "operation": "health_summary",
            "model": weak,
            "reply": _content("Here is your week."),
        },
        headers=headers,
    )
    assert response.status_code == 422
    assert response.json()["error"]["details"][0]["type"] == "missing_capability"


@pytest.mark.parametrize("version", ["2.0", "0.9", "banana"])
def test_analysis_rejects_incompatible_contract_versions(client, db, version):
    email = f"ai-analysis-version-{version}@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())
    response = client.post(
        ANALYSIS_URL,
        json={
            "operation": "health_summary",
            "model": _model(),
            "reply": _content("Fine."),
            "contract_version": version,
        },
        headers=headers,
    )
    assert response.status_code == 422
    assert response.json()["error"]["details"][0]["type"] == "unsupported_contract_version"


def test_analysis_on_an_empty_account_is_explicit(client):
    headers = _register(client, "ai-analysis-empty@example.com")
    payload = client.post(
        ANALYSIS_URL,
        json={
            "operation": "weekly_recap",
            "model": _model(),
            "reply": _content("No readings are stored yet, so there is nothing to recap."),
        },
        headers=headers,
    ).json()

    assert payload["content"]["text"].startswith("No readings")
    assert payload["numbers"] == []
    assert "No health records" in payload["empty_reason"]


def test_analysis_with_an_unknown_operation_is_422(client):
    headers = _register(client, "ai-analysis-badop@example.com")
    response = client.post(
        ANALYSIS_URL,
        json={
            "operation": "medical_diagnosis",
            "model": _model(),
            "reply": _content("Sure."),
        },
        headers=headers,
    )
    assert response.status_code == 422


# --- POST /ai/messages --------------------------------------------------------


def _turn(client, headers, *, message, reply, conversation_id=None, **extra):
    """One chat turn as a scenario reads it in the docs."""
    body = {
        "conversation_id": conversation_id,
        "message": message,
        "reply": reply,
        **extra,
    }
    return client.post(MESSAGES_URL, json=body, headers=headers)


def test_chat_turn_is_stored_and_echoes_the_frozen_envelope(client, db):
    email = "ai-chat@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())
    user_id = _user_id(db, email)

    response = _turn(
        client,
        headers,
        message="How did I sleep this week?",
        reply=_content("Sleep records are not part of this window, so I cannot say."),
        intent="health_question",
        context={"include": ["readiness", "recent_records"], "days": 7},
        metrics=["sleep"],
        model=_model(),
    )
    assert response.status_code == 200, response.text
    payload = response.json()

    # Frozen A3 envelope, unchanged.
    assert payload["conversation_id"]
    assert payload["message"]["role"] == "assistant"
    assert (
        payload["message"]["content"]
        == "Sleep records are not part of this window, so I cannot say."
    )
    assert payload["finish_reason"] == "stop"
    # A9 additions.
    assert payload["intent"] == "health_question"
    assert payload["contract_version"] == contract.CONTRACT_VERSION
    assert payload["model"]["model_id"] == "local-chat-3b"

    messages = db.query(ChatMessage).order_by(ChatMessage.id).all()
    assert [message.role for message in messages] == ["user", "assistant"]
    assert messages[0].content == "How did I sleep this week?"
    conversation = db.get(Conversation, payload["conversation_id"])
    assert conversation.user_id == user_id
    assert conversation.title.startswith("How did I sleep")


def test_chat_continues_an_existing_conversation(client, db):
    headers = _register(client, "ai-chat-thread@example.com")
    first = _turn(client, headers, message="Hello", reply=_content("Hi!")).json()
    second = _turn(
        client,
        headers,
        message="And my steps?",
        reply=_content("Steps are not in the shared context for this turn."),
        conversation_id=first["conversation_id"],
    ).json()

    assert second["conversation_id"] == first["conversation_id"]
    assert db.query(Conversation).count() == 1
    assert db.query(ChatMessage).count() == 4


def test_chat_without_context_shares_nothing_and_forbids_numbers(client, db):
    email = "ai-chat-nocontext@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())

    prose = _turn(
        client,
        headers,
        message="What can you do?",
        reply=_content("I can explain readings you share with me."),
    ).json()
    assert prose["context"] is None
    assert prose["numbers"] == []

    numbered = _turn(
        client,
        headers,
        message="And my weight?",
        reply=_content("Your weight averaged 69 kg."),
    )
    assert numbered.status_code == 422  # nothing was shared, so nothing may be quoted


def test_chat_honours_the_context_allow_list(client, db):
    email = "ai-chat-allowlist@example.com"
    headers = _register(client, email)
    _store(db, email, _dataset())

    readiness_only = _turn(
        client,
        headers,
        message="How am I doing?",
        reply=_content("Readiness context is shared for this turn."),
        context={"include": ["readiness"], "days": 7},
    ).json()
    assert readiness_only["context"] is not None
    keys = {number["key"] for number in readiness_only["numbers"]}
    assert not any(key.startswith("summary.") for key in keys)


def test_chat_rejects_an_unknown_or_foreign_conversation(client):
    headers = _register(client, "ai-chat-foreign@example.com")
    response = _turn(client, headers, message="Hello?", reply=_content("Hi."), conversation_id=4242)
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "not_found"


def test_chat_enforces_the_daily_quota(client, db):
    headers = _register(client, "ai-chat-quota@example.com")
    with patch.object(contract, "MAX_MESSAGES_PER_DAY", 2):
        assert _turn(client, headers, message="one", reply=_content("ok")).status_code == 200
        assert _turn(client, headers, message="two", reply=_content("ok")).status_code == 200
        blocked = _turn(client, headers, message="three", reply=_content("ok"))

    assert blocked.status_code == 429
    assert blocked.json()["error"]["code"] == "rate_limited"


@pytest.mark.parametrize(
    "body",
    [
        {"message": "", "reply": {"text": "hi"}},  # empty message
        {"message": "x" * 4001, "reply": {"text": "hi"}},  # over the frozen limit
        {"message": "hi"},  # no reply to validate
        {"message": "hi", "reply": {"text": "  "}},  # blank reply
        {"message": "hi", "reply": {"text": "ok", "numbers_used": ["made.up.key"]}},
        {"message": "hi", "intent": "voice_call"},  # unknown intent
        {"message": "hi", "reply": {"text": "ok"}, "contract_version": "3.1"},
    ],
)
def test_chat_rejects_invalid_requests_with_422(client, body):
    headers = _register(client, "ai-chat-422@example.com")
    assert client.post(MESSAGES_URL, json=body, headers=headers).status_code == 422


def test_chat_survives_any_future_model(client, db):
    """The success condition: swapping models changes nothing in the contract."""
    headers = _register(client, "ai-chat-future@example.com")
    _store(db, "ai-chat-future@example.com", _dataset())

    for index, model_id in enumerate(FUTURE_MODELS):
        response = _turn(
            client,
            headers,
            message=f"question {index}",
            reply=_content("Recorded readings are limited, so I will stay factual."),
            model=_model(model_id),
            context={"include": ["recent_records"], "days": 7},
            metrics=["weight"],
        )
        assert response.status_code == 200, response.text
        assert response.json()["model"]["model_id"] == model_id

    stored = db.query(ChatMessage).filter(ChatMessage.role == "assistant").count()
    assert stored == len(FUTURE_MODELS)


# --- Isolation and the no-LLM / no-vendor boundary ---------------------------


def test_analysis_and_chat_are_scoped_to_the_calling_user(client, db):
    owner = _register(client, "ai-iso-owner@example.com")
    other = _register(client, "ai-iso-other@example.com")
    _store(db, "ai-iso-owner@example.com", _dataset())

    owner_analysis = client.post(
        ANALYSIS_URL,
        json={
            "operation": "health_summary",
            "model": _model(),
            "reply": _content("Owner summary without numbers."),
        },
        headers=owner,
    ).json()
    other_analysis = client.post(
        ANALYSIS_URL,
        json={
            "operation": "health_summary",
            "model": _model(),
            "reply": _content("Nothing is stored yet."),
        },
        headers=other,
    ).json()

    assert owner_analysis["numbers"]  # the owner sees their own aggregates
    assert other_analysis["numbers"] == []  # the other account sees nothing
    assert db.get(Insight, owner_analysis["insight_id"]).user_id == _user_id(
        db, "ai-iso-owner@example.com"
    )

    other_chat = _turn(
        client, other, message="Hello?", reply=_content("Hi!"), conversation_id=None
    ).json()
    assert db.get(Conversation, other_chat["conversation_id"]).user_id == _user_id(
        db, "ai-iso-other@example.com"
    )


def test_a_foreign_conversation_id_is_indistinguishable_from_a_missing_one(client):
    owner = _register(client, "ai-iso-conv-owner@example.com")
    other = _register(client, "ai-iso-conv-other@example.com")
    conversation_id = _turn(client, owner, message="Hello", reply=_content("Hi!")).json()[
        "conversation_id"
    ]

    foreign = _turn(
        client,
        other,
        message="Hello?",
        reply=_content("Hi!"),
        conversation_id=conversation_id,
    )
    missing = _turn(client, other, message="Hello?", reply=_content("Hi!"), conversation_id=999_999)
    assert foreign.status_code == missing.status_code == 404
    assert foreign.json()["error"]["code"] == missing.json()["error"]["code"] == "not_found"


def test_the_backend_never_names_a_specific_model_or_runtime():
    """Model independence, enforced on the source rather than in review.

    A future mobile implementation may ship any model it likes; the backend must
    not grow a branch, a default, or a dependency for one of them.
    """
    forbidden = (
        "qwen",
        "gemma",
        "ollama",
        "llama",
        "mistral",
        "phi-",
        "gpt",
        "openai",
        "anthropic",
        "claude",
        "gemini",
        "litellm",
        "huggingface",
        "onnx",
        "llamacpp",
    )
    app_root = Path(app.__file__).resolve().parent
    providers_root = app_root / "services" / "ai_providers"
    offenders: list[str] = []
    for path in sorted(app_root.rglob("*.py")):
        # ADR-0010 carve-out: this package is the ONE place vendors may be named.
        if providers_root in path.parents or path == providers_root:
            continue
        text = path.read_text(encoding="utf-8").lower()
        for name in forbidden:
            if name in text:
                offenders.append(f"{path.relative_to(app_root)}:{name}")
    assert not offenders, f"model-specific references found: {offenders}"


def test_the_ai_modules_import_no_model_or_http_client():
    import ast
    import inspect

    from app.api import ai as ai_api
    from app.services import ai_contract, ai_service

    forbidden = {
        "openai",
        "anthropic",
        "httpx",
        "requests",
        "aiohttp",
        "urllib3",
        "litellm",
        "torch",
        "transformers",
    }
    for module in (ai_contract, ai_service, ai_api):
        imported: set[str] = set()
        for node in ast.walk(ast.parse(inspect.getsource(module))):
            if isinstance(node, ast.Import):
                imported.update(alias.name.split(".")[0] for alias in node.names)
            elif isinstance(node, ast.ImportFrom) and node.module:
                imported.add(node.module.split(".")[0])
        assert not imported & forbidden, f"{module.__name__} imports {imported & forbidden}"


def test_no_ai_dependency_was_added_to_the_project():
    """No fine-tuning, training, or runtime model dependency — by construction."""
    requirements = Path("requirements.txt")
    if not requirements.exists():  # pragma: no cover - the file ships with the project
        return
    text = requirements.read_text(encoding="utf-8").lower()
    for name in ("torch", "transformers", "onnxruntime", "llama-cpp", "openai", "anthropic"):
        assert name not in text, f"{name} must not be a backend dependency"
    assert contract.reply_title("") == "AI analysis"
