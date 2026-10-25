"""OpenAPI completeness tests: the generated document IS the contract."""

import json
import re

from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)

# All 27 frozen paths with their methods (see docs/api/mobile-contract.md).
CONTRACT_PATHS: dict[str, set[str]] = {
    "/api/v1/health": {"get"},
    "/api/v1/ready": {"get"},
    "/api/v1/auth/signup": {"post"},
    "/api/v1/auth/verify": {"post"},
    "/api/v1/auth/verify/resend": {"post"},
    "/api/v1/auth/login": {"post"},
    "/api/v1/auth/social": {"post"},
    "/api/v1/auth/refresh": {"post"},
    "/api/v1/auth/logout": {"post"},
    "/api/v1/auth/password/change": {"post"},
    "/api/v1/profile": {"get", "patch", "put"},
    "/api/v1/health/records": {"get", "post"},
    "/api/v1/health/records/{record_id}": {"get"},
    "/api/v1/devices": {"get", "post"},
    "/api/v1/devices/sources": {"get"},
    "/api/v1/devices/{device_id}": {"get"},
    "/api/v1/devices/{device_id}/status": {"get"},
    "/api/v1/sync/status": {"get"},
    "/api/v1/sync/upload": {"post"},
    "/api/v1/sync/changes": {"get"},
    "/api/v1/analytics/readiness/latest": {"get"},
    "/api/v1/analytics/trends": {"get"},
    "/api/v1/analytics/summary": {"get"},
    "/api/v1/ai/status": {"get"},
    "/api/v1/ai/context": {"post"},
    "/api/v1/ai/analysis": {"post"},
    "/api/v1/ai/messages": {"post"},
    "/api/v1/reports": {"get", "post"},
    "/api/v1/reports/{report_id}": {"get"},
}

# Operations callable without a token (everything else requires auth).
PUBLIC_OPERATIONS = {
    ("/api/v1/health", "get"),
    ("/api/v1/ready", "get"),
    ("/api/v1/auth/signup", "post"),
    ("/api/v1/auth/verify", "post"),
    ("/api/v1/auth/verify/resend", "post"),
    ("/api/v1/auth/login", "post"),
    ("/api/v1/auth/social", "post"),
    ("/api/v1/auth/refresh", "post"),
}

SYSTEM_OPERATIONS = {("/api/v1/health", "get"), ("/api/v1/ready", "get")}

# Task A4 implemented the auth operations, Task A5 the profile operations,
# Task A6 the health-record operations, Task A7 the sync operations, Task A8
# the analytics operations, Task A9 the AI operations, and Task A10 the
# device/report operations: none emit 501 and all document
# credential/validation failures (records, readiness, foreign ids add 404).
AUTH_OPERATIONS = {
    (path, method)
    for path, methods in CONTRACT_PATHS.items()
    if path.startswith("/api/v1/auth/")
    for method in methods
}
PROFILE_OPERATIONS = {
    ("/api/v1/profile", "get"),
    ("/api/v1/profile", "patch"),
    ("/api/v1/profile", "put"),
}
RECORD_OPERATIONS = {
    ("/api/v1/health/records", "get"),
    ("/api/v1/health/records", "post"),
    ("/api/v1/health/records/{record_id}", "get"),
}
DEVICE_OPERATIONS = {
    ("/api/v1/devices", "get"),
    ("/api/v1/devices", "post"),
    ("/api/v1/devices", "patch"),
    ("/api/v1/devices/sources", "get"),
    ("/api/v1/devices/{device_id}", "get"),
    ("/api/v1/devices/{device_id}/status", "get"),
    ("/api/v1/devices/{device_id}", "patch"),
}
SYNC_OPERATIONS = {
    ("/api/v1/sync/status", "get"),
    ("/api/v1/sync/upload", "post"),
    ("/api/v1/sync/changes", "get"),
}
ANALYTICS_OPERATIONS = {
    ("/api/v1/analytics/readiness/latest", "get"),
    ("/api/v1/analytics/trends", "get"),
    ("/api/v1/analytics/summary", "get"),
}
AI_OPERATIONS = {
    ("/api/v1/ai/status", "get"),
    ("/api/v1/ai/context", "post"),
    ("/api/v1/ai/analysis", "post"),
    ("/api/v1/ai/messages", "post"),
}
REPORT_OPERATIONS = {
    ("/api/v1/reports", "get"),
    ("/api/v1/reports", "post"),
    ("/api/v1/reports/{report_id}", "get"),
}
IMPLEMENTED_OPERATIONS = (
    AUTH_OPERATIONS
    | PROFILE_OPERATIONS
    | RECORD_OPERATIONS
    | DEVICE_OPERATIONS
    | SYNC_OPERATIONS
    | ANALYTICS_OPERATIONS
    | AI_OPERATIONS
    | REPORT_OPERATIONS
)

# Operations that can fail with 401 (wrong credentials/code/token).
CREDENTIAL_OPERATIONS = {
    ("/api/v1/auth/verify", "post"),
    ("/api/v1/auth/login", "post"),
    ("/api/v1/auth/social", "post"),
    ("/api/v1/auth/refresh", "post"),
    ("/api/v1/profile", "get"),
    ("/api/v1/profile", "patch"),
    ("/api/v1/profile", "put"),
    ("/api/v1/health/records", "get"),
    ("/api/v1/health/records", "post"),
    ("/api/v1/health/records/{record_id}", "get"),
    ("/api/v1/sync/status", "get"),
    ("/api/v1/sync/upload", "post"),
    ("/api/v1/sync/changes", "get"),
    ("/api/v1/analytics/readiness/latest", "get"),
    ("/api/v1/analytics/trends", "get"),
    ("/api/v1/analytics/summary", "get"),
    ("/api/v1/ai/status", "get"),
    ("/api/v1/ai/context", "post"),
    ("/api/v1/ai/analysis", "post"),
    ("/api/v1/ai/messages", "post"),
    ("/api/v1/devices", "get"),
    ("/api/v1/devices", "post"),
    ("/api/v1/devices", "patch"),
    ("/api/v1/devices/sources", "get"),
    ("/api/v1/devices/{device_id}", "get"),
    ("/api/v1/devices/{device_id}/status", "get"),
    ("/api/v1/devices/{device_id}", "patch"),
    ("/api/v1/reports", "get"),
    ("/api/v1/reports", "post"),
    ("/api/v1/reports/{report_id}", "get"),
}

# Operations that can answer 404: an unknown/foreign record id, a readiness
# snapshot that does not exist yet, an unknown conversation or insight, a
# foreign device or report id (never leaks existence).
RECORD_404_OPERATIONS = {
    ("/api/v1/health/records/{record_id}", "get"),
    ("/api/v1/analytics/readiness/latest", "get"),
    ("/api/v1/ai/analysis", "post"),
    ("/api/v1/ai/messages", "post"),
    ("/api/v1/devices/{device_id}", "get"),
    ("/api/v1/devices/{device_id}/status", "get"),
    ("/api/v1/devices/{device_id}", "patch"),
    ("/api/v1/reports/{report_id}", "get"),
}

# Task A10: re-registering the same external_id for the same user replays
# the stored device (idempotent 200); a different user's external_id is a
# conflict (409) so ownership can never be silently transferred.
DEVICE_409_OPERATIONS = {("/api/v1/devices", "post")}

# Task A9: the AI message quota is enforced per account (429).
QUOTA_LIMITED_OPERATIONS = {("/api/v1/ai/messages", "post")}

# Operations behind the Task A4 sliding-window limiter.
RATE_LIMITED_OPERATIONS = {
    ("/api/v1/auth/signup", "post"),
    ("/api/v1/auth/verify", "post"),
    ("/api/v1/auth/verify/resend", "post"),
    ("/api/v1/auth/login", "post"),
    ("/api/v1/auth/social", "post"),
}

# Auth operations that document 409 conflicts.
AUTH_409_OPERATIONS = {
    ("/api/v1/auth/signup", "post"),
    ("/api/v1/auth/verify/resend", "post"),
    ("/api/v1/auth/social", "post"),
}

CORE_SCHEMAS = [
    "ApiError",
    "ApiErrorBody",
    "ErrorDetail",
    "SignupRequest",
    "SignupResponse",
    "SessionResponse",
    "TokenResponse",
    "ResendCodeRequest",
    "SocialLoginRequest",
    "ProfileRead",
    "ProfileUpdate",
    "HealthRecordCreateRequest",
    "HealthRecordRead",
    "HealthRecordListResponse",
    "DeviceRegisterRequest",
    "DeviceStatusResponse",
    "HealthSourceRef",
    "SyncStatusResponse",
    "SyncUploadRequest",
    "SyncUploadResponse",
    "SyncFailedItem",
    "SyncChangesResponse",
    "ReadinessResultRead",
    "TrendsResponse",
    "SummaryResponse",
    "AiStatusResponse",
    # Task A9: `AIChatRequest`/`AIChatResponse` extend the frozen A3
    # `AiMessageRequest`/`AiMessageResponse` (still exercised by
    # contract_examples.py), so the operation references the A9 names.
    "AIChatRequest",
    "AIChatResponse",
    # Task A9: the model-independent AI contract.
    "AIModelMetadata",
    "AIModelCapabilities",
    "HealthContext",
    "AINumber",
    "AIGeneratedContent",
    "AIContextRequest",
    "AIContextResponse",
    "AIAnalysisRequest",
    "AIAnalysisResult",
    "AIChatRequest",
    "AIChatResponse",
    "ReportRequest",
    "ReportMetadata",
    "ReportRead",
]


def _spec() -> dict:
    response = client.get("/openapi.json")
    assert response.status_code == 200
    return response.json()


def _business_operations() -> list[tuple[str, str]]:
    """All operations except the two system probes."""
    ops = [(path, method) for path, methods in CONTRACT_PATHS.items() for method in methods]
    return [op for op in ops if op not in SYSTEM_OPERATIONS]


def test_openapi_info_is_complete():
    spec = _spec()
    assert spec["info"]["title"] == "Test-P1"
    assert spec["info"]["version"] == "0.1.0"
    assert "error" in spec["info"]["description"].lower()
    tag_names = {tag["name"] for tag in spec["tags"]}
    assert {
        "auth",
        "profile",
        "health",
        "devices",
        "sync",
        "analytics",
        "ai",
        "reports",
    } <= tag_names


def test_all_frozen_paths_and_methods_are_documented():
    spec = _spec()
    for path, methods in CONTRACT_PATHS.items():
        assert path in spec["paths"], f"missing path {path}"
        for method in methods:
            assert method in spec["paths"][path], f"missing {method.upper()} {path}"


def test_no_undocumented_v1_paths_appear():
    """New public paths must be added to CONTRACT_PATHS (contract review)."""
    spec = _spec()
    v1_paths = {p for p in spec["paths"] if p.startswith("/api/v1")}
    undeclared = v1_paths - set(CONTRACT_PATHS)
    assert not undeclared, f"paths missing from the frozen contract: {sorted(undeclared)}"


def test_protected_operations_declare_bearer_security():
    spec = _spec()
    for path, methods in CONTRACT_PATHS.items():
        for method in methods:
            operation = spec["paths"][path][method]
            if (path, method) in PUBLIC_OPERATIONS:
                assert not operation.get("security"), f"{method} {path} should be public"
            else:
                security = operation.get("security")
                assert security, f"{method} {path} must declare bearer security"
                assert "BearerToken" in security[0]


def test_bearer_security_scheme_is_defined():
    spec = _spec()
    scheme = spec["components"]["securitySchemes"]["BearerToken"]
    assert scheme["type"] == "http"
    assert scheme["scheme"] == "bearer"


def test_business_operations_document_shared_error_responses():
    spec = _spec()
    for path, method in _business_operations():
        responses = spec["paths"][path][method]["responses"]
        assert "422" in responses, f"{method} {path} missing 422"
        op = (path, method)
        if op in IMPLEMENTED_OPERATIONS:
            # Task A4/A5/A6: implemented — no 501; declared failures only.
            assert "501" not in responses, f"{method} {path} still declares 501"
            if op in RATE_LIMITED_OPERATIONS:
                assert "429" in responses, f"{method} {path} missing 429"
            if op in CREDENTIAL_OPERATIONS:
                assert "401" in responses, f"{method} {path} missing 401"
            if op in AUTH_409_OPERATIONS or op in DEVICE_409_OPERATIONS:
                assert "409" in responses, f"{method} {path} missing 409"
            if op in RECORD_404_OPERATIONS:
                assert "404" in responses, f"{method} {path} missing 404"
            if op in QUOTA_LIMITED_OPERATIONS:
                assert "429" in responses, f"{method} {path} missing 429"
            continue
        assert "501" in responses, f"{method} {path} missing 501"
        if (path, method) not in PUBLIC_OPERATIONS:
            assert "401" in responses, f"{method} {path} missing 401"


def test_business_operations_have_summary_description_and_operation_id():
    spec = _spec()
    for path, method in _business_operations():
        operation = spec["paths"][path][method]
        assert operation.get("summary"), f"{method} {path} missing summary"
        assert operation.get("description"), f"{method} {path} missing description"
        assert operation.get("operationId"), f"{method} {path} missing operationId"
        assert "tags" in operation, f"{method} {path} missing tags"


def test_core_contract_schemas_are_registered():
    spec = _spec()
    schemas = spec["components"]["schemas"]
    missing = [name for name in CORE_SCHEMAS if name not in schemas]
    assert not missing, f"missing schemas: {missing}"


def test_every_internal_ref_resolves():
    spec = _spec()
    text = json.dumps(spec)
    refs = set(re.findall(r"#/components/schemas/([A-Za-z0-9_]+)", text))
    missing = refs - set(spec["components"]["schemas"])
    assert not missing, f"dangling refs: {missing}"
