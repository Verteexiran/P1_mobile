"""Schema and serialization tests for the frozen A3 API contracts.

Every public request/response schema must have a canonical example in
``tests/contract_examples.py``; validation is strict (exact key sets) so
contract drift breaks the suite.
"""

import inspect
import re

import pytest
from pydantic import BaseModel, ValidationError

import app.schemas.ai
import app.schemas.analytics
import app.schemas.auth
import app.schemas.common
import app.schemas.device
import app.schemas.health
import app.schemas.health_record
import app.schemas.profile
import app.schemas.report
import app.schemas.sync
from app.core import errors as core_errors
from app.schemas.auth import SignupRequest, TokenResponse, VerifyRequest
from app.schemas.health_record import HealthRecordCreate, HealthRecordCreateRequest
from app.schemas.profile import ProfileUpdate
from app.schemas.sync import MAX_SYNC_BATCH, SyncUploadRequest
from tests.contract_examples import EXAMPLES

SCHEMA_MODULES = (
    app.schemas.common,
    app.schemas.auth,
    app.schemas.profile,
    app.schemas.health,
    app.schemas.health_record,
    app.schemas.device,
    app.schemas.sync,
    app.schemas.analytics,
    app.schemas.ai,
    app.schemas.report,
    core_errors,
)


def _all_schema_classes() -> set[type[BaseModel]]:
    """Collect every concrete BaseModel defined in the contract modules."""
    classes: set[type[BaseModel]] = set()
    for module in SCHEMA_MODULES:
        for _name, obj in inspect.getmembers(module, inspect.isclass):
            if issubclass(obj, BaseModel) and obj.__module__ == module.__name__:
                classes.add(obj)
    return classes


def _assert_keys_match(dumped, example, path="$") -> None:
    """Recursively assert dumped JSON carries exactly the example's keys."""
    if isinstance(example, dict):
        assert isinstance(dumped, dict), f"{path} should be an object"
        assert set(dumped) == set(example), (
            f"{path} key mismatch: extra={set(dumped) - set(example)} "
            f"missing={set(example) - set(dumped)}"
        )
        for key in example:
            _assert_keys_match(dumped[key], example[key], f"{path}.{key}")
    elif isinstance(example, list):
        assert isinstance(dumped, list), f"{path} should be an array"
        assert len(dumped) == len(example), f"{path} length mismatch"
        for index, (got, want) in enumerate(zip(dumped, example)):
            _assert_keys_match(got, want, f"{path}[{index}]")


def test_every_contract_schema_has_an_example():
    """A new schema without a documented example must fail review."""
    missing = {cls.__name__ for cls in _all_schema_classes()} - set(EXAMPLES)
    assert not missing, f"schemas missing canonical examples: {sorted(missing)}"


def test_example_count_covers_the_frozen_contract():
    assert len(EXAMPLES) >= 45


@pytest.mark.parametrize("name", sorted(EXAMPLES))
def test_example_validates_and_serializes_strictly(name):
    """Example -> model -> JSON must keep exactly the same key structure."""
    schema, example = EXAMPLES[name]
    model = schema.model_validate(example)
    dumped = model.model_dump(mode="json")
    _assert_keys_match(dumped, example)


@pytest.mark.parametrize("name", sorted(EXAMPLES))
def test_every_schema_produces_json_schema(name):
    """All contract schemas must be representable in OpenAPI."""
    schema, _example = EXAMPLES[name]
    json_schema = schema.model_json_schema()
    assert json_schema.get("title") or json_schema.get("properties")


def test_api_create_body_never_carries_user_identity():
    """Identity comes from the auth context only (ADR-0002)."""
    assert "user_id" not in HealthRecordCreateRequest.model_fields
    assert "user_id" in HealthRecordCreate.model_fields  # service-layer only


def test_profile_update_requires_at_least_one_field():
    with pytest.raises(ValidationError):
        ProfileUpdate.model_validate({})
    assert ProfileUpdate.model_validate({"display_name": "Sara"})
    # explicit null is a provided field (clears it)
    assert ProfileUpdate.model_validate({"timezone": None})


def test_signup_rejects_malformed_email():
    with pytest.raises(ValidationError):
        SignupRequest.model_validate({"email": "nope", "password": "12345678"})


def test_verify_requires_six_digit_code():
    with pytest.raises(ValidationError):
        VerifyRequest.model_validate({"email": "sara@example.com", "code": "12345"})


def test_sync_upload_rejects_batches_over_the_limit():
    record = {
        "client_record_id": "c-1",
        "metric_type": "heart_rate",
        "measured_at": "2026-10-03T10:30:00Z",
    }
    payload = {
        "source_key": "manual",
        "client_id": "batch-1",
        "records": [record] * (MAX_SYNC_BATCH + 1),
    }
    with pytest.raises(ValidationError):
        SyncUploadRequest.model_validate(payload)


def test_token_type_defaults_to_bearer():
    tokens = TokenResponse.model_validate(
        {
            "access_token": "at",
            "refresh_token": "rt",
            "expires_in": 900,
            "refresh_expires_in": 2592000,
        }
    )
    assert tokens.model_dump(mode="json")["token_type"] == "bearer"


def test_error_codes_are_snake_case_and_stable():
    """Machine-readable codes must be lowercase snake_case (documented set)."""
    assert len(core_errors.API_ERROR_CODES) == 9
    for code in core_errors.API_ERROR_CODES:
        assert re.fullmatch(r"[a-z][a-z0-9]*(_[a-z0-9]+)*", code), code
