"""Canonical example payloads for every A3 contract schema.

Each example contains EXACTLY the schema's fields (including explicit
nulls). ``test_contracts_a3`` asserts strict key-set equality, so adding a
field to a schema without updating its example fails the suite; the docs
under ``docs/api/`` use these same examples, so they cannot drift silently.

These payloads are also the frozen contract handed to the Android/iOS
developers (see docs/api/mobile-contract.md).
"""

from __future__ import annotations

from typing import Any

from pydantic import BaseModel

from app.core.errors import ApiError, ApiErrorBody, ErrorDetail
from app.schemas.ai import (
    AIAnalysisRequest,
    AIAnalysisResult,
    AIAnalyticsContext,
    AIBaselineFact,
    AIChatRequest,
    AIChatResponse,
    AiContext,
    AIContextRange,
    AIContextRequest,
    AIContextResponse,
    AICoverageFact,
    AIGeneratedContent,
    AiLimits,
    AiMessage,
    AiMessageRequest,
    AiMessageResponse,
    AIModelCapabilities,
    AIModelMetadata,
    AINumber,
    AIProfileContext,
    AIReadinessComponentFact,
    AIReadinessFact,
    AiStatusResponse,
    AITrendFact,
    HealthContext,
)
from app.schemas.analytics import (
    AlgorithmRef,
    BaselineRead,
    DataCoverage,
    InsightRead,
    PeriodBounds,
    ReadinessComponentRead,
    ReadinessConfidenceRead,
    ReadinessResultRead,
    ReadinessScoreRead,
    SummaryMetric,
    SummaryPeriod,
    SummaryResponse,
    TrendPoint,
    TrendSeries,
    TrendsResponse,
    TrendSummary,
)
from app.schemas.auth import (
    LoginRequest,
    PasswordChangeRequest,
    RefreshRequest,
    ResendCodeRequest,
    SessionResponse,
    SignupRequest,
    SignupResponse,
    SocialLoginRequest,
    TokenResponse,
    UserPublic,
    VerificationChallenge,
    VerifyRequest,
)
from app.schemas.common import OkResponse, PageMeta
from app.schemas.device import (
    DeviceListResponse,
    DeviceRead,
    DeviceRegisterRequest,
    DeviceStatusResponse,
    HealthSourceListResponse,
    HealthSourceRef,
)
from app.schemas.health import HealthResponse, ReadyResponse
from app.schemas.health_record import (
    HealthRecordCreate,
    HealthRecordCreateRequest,
    HealthRecordListResponse,
    HealthRecordRead,
)
from app.schemas.profile import ProfileRead, ProfileUpdate
from app.schemas.report import (
    ReportListResponse,
    ReportMetadata,
    ReportParams,
    ReportRead,
    ReportRequest,
)
from app.schemas.sync import (
    MAX_SYNC_BATCH,
    SyncChangeItem,
    SyncChangesResponse,
    SyncFailedItem,
    SyncRecordInput,
    SyncRejectedItem,
    SyncSourceStatus,
    SyncStatusResponse,
    SyncUploadRequest,
    SyncUploadResponse,
)

STAMP = "2026-10-03T10:30:00Z"
DAY = "2026-10-03"

# --- Task A8 analytics fragments -------------------------------------------
# Reused by the A8 examples below so the nested objects stay identical across
# the examples, exactly like RECORD is reused for the record examples.
TREND_ALGORITHM = {"name": "trend.ols_slope", "version": "1.0.0"}
BASELINE_ALGORITHM = {"name": "baseline.prior_window", "version": "1.0.0"}
READINESS_ALGORITHM = {"name": "readiness.weighted_components", "version": "1.0.0"}
INSIGHT_ALGORITHM = {"name": "insight.rule_set", "version": "1.0.0"}

COVERAGE: dict[str, Any] = {
    "basis": "buckets_with_data",
    "expected": 7,
    "observed": 5,
    "ratio": 0.714286,
}

TREND: dict[str, Any] = {
    "direction": "increasing",
    "method": "ols_slope",
    "change": 4.2,
    "percent_change": 6.1,
    "points_used": 5,
    "algorithm": TREND_ALGORITHM,
}

BASELINE: dict[str, Any] = {
    "metric_type": "heart_rate",
    "unit": "bpm",
    "window_days": 30,
    "sample_count": 20,
    "mean": 68.1,
    "stddev": 3.4,
    "minimum": 60.0,
    "maximum": 79.0,
    "sufficient": True,
    "reason": None,
    "algorithm": BASELINE_ALGORITHM,
}

COMPONENT: dict[str, Any] = {
    "key": "sleep",
    "weight": 0.3,
    "score": 85.0,
    "contribution": 25.5,
    "available": True,
    "reason": None,
    "evidence": {"days_with_sleep": 7, "avg_sleep_hours": 7.4},
}

CONFIDENCE: dict[str, Any] = {
    "level": "medium",
    "score": 0.62,
    "days_covered": 7,
    "sample_count": 42,
    "basis": "days_and_components",
}

READINESS: dict[str, Any] = {
    "score": 85.0,
    "components": [COMPONENT],
    "confidence": CONFIDENCE,
    "missing_components": ["hrv"],
    "coverage": COVERAGE,
    "weights": {
        "sleep": 0.3,
        "resting_heart_rate": 0.25,
        "activity_balance": 0.2,
        "hrv": 0.1,
        "recovery": 0.1,
        "completeness": 0.05,
    },
    "insufficient_data": False,
    "algorithm": READINESS_ALGORITHM,
}

INSIGHT: dict[str, Any] = {
    "kind": "below_baseline",
    "title": "Resting heart rate is above your baseline",
    "body": "Your 7-day average is 5.8 bpm above the baseline mean of 61.0 bpm.",
    "severity": "attention",
    "metric_type": "resting_heart_rate",
    "evidence": {"current_mean": 66.8, "baseline_mean": 61.0, "delta": 5.8},
    "algorithm": INSIGHT_ALGORITHM,
}

# --- Task A9 AI fragments ----------------------------------------------------
# The model is deliberately opaque: `model_id` is whatever the client runs, and
# the capabilities describe what it can do — never which product it is.
MODEL_CAPABILITIES: dict[str, Any] = {
    "chat": True,
    "streaming": False,
    "structured_output": True,
    "max_context_messages": 8,
    "max_message_chars": 4000,
}

MODEL: dict[str, Any] = {
    "model_id": "local-chat-3b",
    "version": "2026.10",
    "runtime": "on_device",
    "capabilities": MODEL_CAPABILITIES,
}

AI_RANGE: dict[str, Any] = {"start": "2026-10-01", "end": "2026-10-03"}

AI_NUMBER: dict[str, Any] = {
    "key": "summary.weight.avg",
    "label": "weight average",
    "metric_type": "weight",
    "value": 68.4,
    "unit": "kg",
    "window_start": "2026-10-01",
    "window_end": "2026-10-03",
    "origin": "summary",
}

AI_TREND: dict[str, Any] = {
    "metric_type": "weight",
    "direction": "increasing",
    "change": 0.8,
    "percent_change": 1.2,
    "points_used": 3,
    "unit": "kg",
}

AI_BASELINE: dict[str, Any] = {
    "metric_type": "weight",
    "mean": 68.1,
    "stddev": 0.6,
    "sample_count": 9,
    "sufficient": True,
    "unit": "kg",
}

AI_READINESS_COMPONENT: dict[str, Any] = {
    "key": "sleep",
    "score": 75.0,
    "available": True,
    "reason": None,
}

AI_READINESS: dict[str, Any] = {
    "as_of": "2026-10-03",
    "score": 78.9,
    "confidence_level": "medium",
    "confidence_score": 0.64,
    "insufficient_data": False,
    "missing_components": ["hrv"],
    "components": [AI_READINESS_COMPONENT],
}

AI_COVERAGE: dict[str, Any] = {
    "basis": "calendar_days_with_records",
    "expected": 7,
    "observed": 5,
    "ratio": 0.7143,
}

AI_PROFILE: dict[str, Any] = {
    "name": "Sara",
    "age": 29,
    "gender": "female",
    "height_cm": 165.0,
    "weight_kg": 61.5,
    "locale": "en-US",
    "timezone": "Asia/Tehran",
}

AI_ANALYTICS: dict[str, Any] = {
    "record_count": 140,
    "metrics": ["weight"],
    "summary": [AI_NUMBER],
    "trends": [AI_TREND],
    "baselines": [AI_BASELINE],
    "readiness": AI_READINESS,
    "coverage": AI_COVERAGE,
    "truncated": False,
    "dropped_metrics": [],
}

AI_NOTES: list[str] = ["Data coverage is missing for 2 of the 7 days in this range."]

AI_CONTEXT: dict[str, Any] = {
    "range": AI_RANGE,
    "analytics": AI_ANALYTICS,
    "profile": AI_PROFILE,
    "numbers": [AI_NUMBER],
    "contract_version": "1.0",
    "generated_at": STAMP,
    "notes": AI_NOTES,
}

AI_CONTENT: dict[str, Any] = {
    "text": "Your weight averaged 68.4 kg this week, about 0.8 kg above Monday.",
    "numbers_used": ["summary.weight.avg", "trend.weight.change"],
}

AI_MESSAGE_BODY: dict[str, Any] = {
    "id": 42,
    "role": "assistant",
    "content": "Your weight averaged 68.4 kg this week.",
    "created_at": STAMP,
}

SOURCE = {"id": 1, "key": "manual", "display_name": "Manual entry"}

RECORD: dict[str, Any] = {
    "id": 10,
    "user_id": 7,
    "metric_type": "blood_pressure",
    "value_num": 120.0,
    "value_num_secondary": 80.0,
    "value_text": None,
    "unit": "mmHg",
    "measured_at": STAMP,
    "source_id": 1,
    "device_id": 3,
    "source_record_id": None,
    "extra": None,
    "created_at": STAMP,
    "updated_at": STAMP,
}

PAGE = {"limit": 100, "offset": 0, "has_more": True, "total": 250}

# EXAMPLES: name -> (schema class, canonical example payload)
EXAMPLES: dict[str, tuple[type[BaseModel], dict[str, Any]]] = {}

EXAMPLES.update(
    {
        "PageMeta": (PageMeta, PAGE),
        "OkResponse": (
            OkResponse,
            {"status": "ok", "message": "Session revoked."},
        ),
        "ErrorDetail": (
            ErrorDetail,
            {"field": "email", "message": "Invalid email.", "type": "string_pattern_mismatch"},
        ),
        "ApiErrorBody": (
            ApiErrorBody,
            {
                "code": "validation_error",
                "message": "Request validation failed.",
                "request_id": "4f7b1c9a0d2e4f56",
                "details": [
                    {
                        "field": "email",
                        "message": "Invalid email.",
                        "type": "string_pattern_mismatch",
                    }
                ],
            },
        ),
        "ApiError": (
            ApiError,
            {
                "error": {
                    "code": "not_found",
                    "message": "Record not found.",
                    "request_id": "4f7b1c9a0d2e4f56",
                    "details": None,
                }
            },
        ),
        "SignupRequest": (
            SignupRequest,
            {
                "email": "sara@example.com",
                "phone": None,
                "password": "correct-horse",
                "display_name": "Sara",
            },
        ),
        "VerifyRequest": (
            VerifyRequest,
            {"email": "sara@example.com", "phone": None, "code": "482913"},
        ),
        "ResendCodeRequest": (
            ResendCodeRequest,
            {"email": "sara@example.com", "phone": None},
        ),
        "SocialLoginRequest": (
            SocialLoginRequest,
            {"provider": "google", "id_token": "eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIifQ.sig"},
        ),
        "LoginRequest": (
            LoginRequest,
            {"email": "sara@example.com", "phone": None, "password": "correct-horse"},
        ),
        "RefreshRequest": (
            RefreshRequest,
            {"refresh_token": "rt_01HXYZABCDE123456"},
        ),
        "PasswordChangeRequest": (
            PasswordChangeRequest,
            {"current_password": "correct-horse", "new_password": "even-better-password"},
        ),
        "TokenResponse": (
            TokenResponse,
            {
                "access_token": "at_01HXYZABCDE123456",
                "refresh_token": "rt_01HXYZABCDE123456",
                "token_type": "bearer",
                "expires_in": 900,
                "refresh_expires_in": 2592000,
            },
        ),
        "UserPublic": (
            UserPublic,
            {"id": 7, "email": "sara@example.com", "phone": None, "display_name": "Sara"},
        ),
        "SessionResponse": (
            SessionResponse,
            {
                "user": {
                    "id": 7,
                    "email": "sara@example.com",
                    "phone": None,
                    "display_name": "Sara",
                },
                "tokens": {
                    "access_token": "at_01HXYZABCDE123456",
                    "refresh_token": "rt_01HXYZABCDE123456",
                    "token_type": "bearer",
                    "expires_in": 900,
                    "refresh_expires_in": 2592000,
                },
            },
        ),
        "VerificationChallenge": (
            VerificationChallenge,
            {"channel": "email", "target": "sara@example.com", "expires_in_seconds": 300},
        ),
        "SignupResponse": (
            SignupResponse,
            {
                "status": "pending_verification",
                "user": {
                    "id": 7,
                    "email": "sara@example.com",
                    "phone": None,
                    "display_name": "Sara",
                },
                "verification": {
                    "channel": "email",
                    "target": "sara@example.com",
                    "expires_in_seconds": 300,
                },
            },
        ),
        "ProfileRead": (
            ProfileRead,
            {
                "user_id": 7,
                "email": "sara@example.com",
                "phone": None,
                "name": "Sara",
                "display_name": "Sara",
                "age": 34,
                "gender": "female",
                "height": 168.0,
                "height_unit": "cm",
                "weight": 62.5,
                "weight_unit": "kg",
                "locale": "fa-IR",
                "timezone": "Asia/Tehran",
                "created_at": STAMP,
                "updated_at": STAMP,
            },
        ),
        "ProfileUpdate": (
            ProfileUpdate,
            {
                "name": "Sara",
                "display_name": "Sara",
                "age": 34,
                "gender": "female",
                "height": 168.0,
                "height_unit": "cm",
                "weight": 62.5,
                "weight_unit": "kg",
                "locale": "fa-IR",
                "timezone": "Asia/Tehran",
            },
        ),
        "HealthRecordCreate": (
            HealthRecordCreate,
            {
                "user_id": 7,
                "metric_type": "heart_rate",
                "measured_at": STAMP,
                "value_num": 72.0,
                "value_num_secondary": None,
                "value_text": None,
                "unit": "bpm",
                "source_id": 1,
                "device_id": None,
                "source_record_id": None,
                "extra": None,
            },
        ),
        "HealthRecordCreateRequest": (
            HealthRecordCreateRequest,
            {
                "metric_type": "heart_rate",
                "measured_at": STAMP,
                "value_num": 72.0,
                "value_num_secondary": None,
                "value_text": None,
                "unit": "bpm",
                "source_key": "manual",
                "device_id": None,
                "source_record_id": None,
                "extra": None,
            },
        ),
        "HealthRecordRead": (HealthRecordRead, RECORD),
        "HealthRecordListResponse": (
            HealthRecordListResponse,
            {"items": [RECORD], "page": PAGE},
        ),
    }
)

EXAMPLES.update(
    {
        "HealthResponse": (
            HealthResponse,
            {"status": "ok", "app": "Test-P1", "environment": "development"},
        ),
        "ReadyResponse": (
            ReadyResponse,
            {"status": "ok", "database": "ok"},
        ),
        "HealthSourceRef": (HealthSourceRef, SOURCE),
        "HealthSourceListResponse": (
            HealthSourceListResponse,
            {"items": [SOURCE]},
        ),
        "DeviceRegisterRequest": (
            DeviceRegisterRequest,
            {
                "name": "Pixel 9",
                "external_id": "android-abc123",
                "source_key": "manual",
                "kind": None,
                "brand": None,
                "platform": None,
                "data_platform": None,
                "model": None,
                "status": None,
            },
        ),
        "DeviceRead": (
            DeviceRead,
            {
                "id": 3,
                "name": "Pixel 9",
                "external_id": "android-abc123",
                "kind": None,
                "brand": None,
                "platform": None,
                "data_platform": None,
                "model": None,
                "status": None,
                "connected_at": None,
                "last_import_at": None,
                "source": SOURCE,
                "created_at": STAMP,
                "updated_at": STAMP,
            },
        ),
        "DeviceStatusResponse": (
            DeviceStatusResponse,
            {
                "device_id": 3,
                "status": "synced",
                "last_sync_at": STAMP,
                "source_key": "manual",
                "message": None,
            },
        ),
        "DeviceListResponse": (
            DeviceListResponse,
            {
                "items": [
                    {
                        "id": 3,
                        "name": "Pixel 9",
                        "external_id": "android-abc123",
                        "kind": None,
                        "brand": None,
                        "platform": None,
                        "data_platform": None,
                        "model": None,
                        "status": None,
                        "connected_at": None,
                        "last_import_at": None,
                        "source": SOURCE,
                        "created_at": STAMP,
                        "updated_at": STAMP,
                    }
                ],
                "page": PAGE,
            },
        ),
        "SyncSourceStatus": (
            SyncSourceStatus,
            {"source_key": "manual", "cursor": "2026-10-03T10:30:00Z", "last_sync_at": STAMP},
        ),
        "SyncStatusResponse": (
            SyncStatusResponse,
            {
                "server_time": STAMP,
                "max_batch_size": MAX_SYNC_BATCH,
                "sources": [
                    {
                        "source_key": "manual",
                        "cursor": "2026-10-03T10:30:00Z",
                        "last_sync_at": STAMP,
                    }
                ],
            },
        ),
        "SyncRecordInput": (
            SyncRecordInput,
            {
                "client_record_id": "f1e2d3c4-b5a6-4978-9012-3456789abcde",
                "metric_type": "glucose",
                "measured_at": STAMP,
                "value_num": 95.0,
                "value_num_secondary": None,
                "value_text": None,
                "unit": "mg/dL",
                "source_record_id": "vendor-991",
                "extra": None,
            },
        ),
        "SyncUploadRequest": (
            SyncUploadRequest,
            {
                "source_key": "manual",
                "client_id": "batch-2026-10-03-001",
                "device_id": 3,
                "sent_at": STAMP,
                "records": [
                    {
                        "client_record_id": "f1e2d3c4-b5a6-4978-9012-3456789abcde",
                        "metric_type": "glucose",
                        "measured_at": STAMP,
                        "value_num": 95.0,
                        "value_num_secondary": None,
                        "value_text": None,
                        "unit": "mg/dL",
                        "source_record_id": "vendor-991",
                        "extra": None,
                    }
                ],
            },
        ),
        "SyncRejectedItem": (
            SyncRejectedItem,
            {
                "client_record_id": "f1e2d3c4-b5a6-4978-9012-3456789abcde",
                "code": "invalid_value",
                "message": "value_num must be positive.",
            },
        ),
        "SyncFailedItem": (
            SyncFailedItem,
            {
                "client_record_id": "a1b2c3d4-e5f6-4978-9012-3456789abcde",
                "code": "storage_error",
                "message": "The record could not be stored; resending it unchanged may succeed.",
                "retryable": True,
            },
        ),
        "SyncUploadResponse": (
            SyncUploadResponse,
            {
                "client_id": "batch-2026-10-03-001",
                "accepted": 12,
                "duplicates": 3,
                "rejected": [
                    {
                        "client_record_id": "f1e2d3c4-b5a6-4978-9012-3456789abcde",
                        "code": "invalid_value",
                        "message": "value_num must be positive.",
                    }
                ],
                "failed": [
                    {
                        "client_record_id": "a1b2c3d4-e5f6-4978-9012-3456789abcde",
                        "code": "storage_error",
                        "message": (
                            "The record could not be stored; resending it unchanged may succeed."
                        ),
                        "retryable": True,
                    }
                ],
                "next_cursor": "2026-10-03T10:30:00Z",
                "server_time": STAMP,
            },
        ),
        "SyncChangeItem": (
            SyncChangeItem,
            {"op": "upsert", "record_id": 10, "changed_at": STAMP, "record": RECORD},
        ),
        "SyncChangesResponse": (
            SyncChangesResponse,
            {
                "changes": [
                    {"op": "upsert", "record_id": 10, "changed_at": STAMP, "record": RECORD}
                ],
                "next_cursor": None,
                "has_more": False,
                "server_time": STAMP,
            },
        ),
    }
)

EXAMPLES.update(
    {
        # --- Task A8 analytics primitives ------------------------------------
        "AlgorithmRef": (AlgorithmRef, TREND_ALGORITHM),
        "DataCoverage": (DataCoverage, COVERAGE),
        "TrendSummary": (TrendSummary, TREND),
        "BaselineRead": (BaselineRead, BASELINE),
        "ReadinessComponentRead": (ReadinessComponentRead, COMPONENT),
        "ReadinessConfidenceRead": (ReadinessConfidenceRead, CONFIDENCE),
        "ReadinessScoreRead": (ReadinessScoreRead, READINESS),
        "InsightRead": (InsightRead, INSIGHT),
        # --- A3 analytics responses, now carrying the additive A8 fields -----
        "ReadinessResultRead": (
            ReadinessResultRead,
            {
                "id": 5,
                "score": 82.5,
                "summary": "Well rested.",
                "payload": {"sleep_hours": 7.5},
                "created_at": STAMP,
                "readiness": READINESS,
                "observations": [INSIGHT],
            },
        ),
        "PeriodBounds": (PeriodBounds, {"start": DAY, "end": DAY}),
        "TrendPoint": (
            TrendPoint,
            {"date": DAY, "avg": 71.2, "min": 58.0, "max": 120.0, "count": 96},
        ),
        "TrendSeries": (
            TrendSeries,
            {
                "metric_type": "heart_rate",
                "unit": "bpm",
                "period": {"start": DAY, "end": DAY},
                "points": [{"date": DAY, "avg": 71.2, "min": 58.0, "max": 120.0, "count": 96}],
                "granularity": "day",
                "coverage": COVERAGE,
                "trend": TREND,
                "baseline": BASELINE,
            },
        ),
        "TrendsResponse": (
            TrendsResponse,
            {
                "series": [
                    {
                        "metric_type": "heart_rate",
                        "unit": "bpm",
                        "period": {"start": DAY, "end": DAY},
                        "points": [
                            {"date": DAY, "avg": 71.2, "min": 58.0, "max": 120.0, "count": 96}
                        ],
                        "granularity": "day",
                        "coverage": COVERAGE,
                        "trend": TREND,
                        "baseline": BASELINE,
                    }
                ],
                "generated_at": STAMP,
                "algorithm_version": "1.0.0",
            },
        ),
        "SummaryMetric": (
            SummaryMetric,
            {
                "metric_type": "weight",
                "count": 14,
                "first": STAMP,
                "last": STAMP,
                "avg": 68.4,
                "min": 67.9,
                "max": 69.1,
                "coverage": COVERAGE,
                "trend": TREND,
                "baseline": BASELINE,
            },
        ),
        "SummaryPeriod": (SummaryPeriod, {"start": STAMP, "end": STAMP}),
        "SummaryResponse": (
            SummaryResponse,
            {
                "period": {"start": STAMP, "end": STAMP},
                "record_count": 140,
                "metrics": [
                    {
                        "metric_type": "weight",
                        "count": 14,
                        "first": STAMP,
                        "last": STAMP,
                        "avg": 68.4,
                        "min": 67.9,
                        "max": 69.1,
                        "coverage": COVERAGE,
                        "trend": TREND,
                        "baseline": BASELINE,
                    }
                ],
                "generated_at": STAMP,
                "algorithm_version": "1.0.0",
                "coverage": COVERAGE,
            },
        ),
        "AiLimits": (
            AiLimits,
            {
                "max_message_chars": 4000,
                "max_messages_per_day": 100,
                "max_conversation_messages": 200,
            },
        ),
        "AiStatusResponse": (
            AiStatusResponse,
            {
                # Model-independent: the server runs no model and names none.
                "available": True,
                "provider": None,
                "model": None,
                "capabilities": ["chat", "insight"],
                "limits": {
                    "max_message_chars": 4000,
                    "max_messages_per_day": 100,
                    "max_conversation_messages": 200,
                },
                "contract_version": "1.0",
                "server_generates_content": False,
                "supported_operations": [
                    "health_summary",
                    "insight_explanation",
                    "weekly_recap",
                    "monthly_recap",
                ],
                "supported_intents": ["chat", "health_question"],
                "required_model_capabilities": MODEL_CAPABILITIES,
                "max_context_metrics": 12,
                "max_context_days": 90,
            },
        ),
        "AiContext": (
            AiContext,
            {"include": ["readiness", "recent_records"], "days": 7},
        ),
        "AiMessageRequest": (
            AiMessageRequest,
            {
                "conversation_id": None,
                "message": "How did I sleep this week?",
                "context": {"include": ["readiness"], "days": 7},
            },
        ),
        "AiMessage": (
            AiMessage,
            {
                "id": 42,
                "role": "assistant",
                "content": "You averaged 7.4 hours of sleep over the last 7 days.",
                "created_at": STAMP,
            },
        ),
        "AiMessageResponse": (
            AiMessageResponse,
            {
                "conversation_id": 9,
                "message": {
                    "id": 42,
                    "role": "assistant",
                    "content": "You averaged 7.4 hours of sleep over the last 7 days.",
                    "created_at": STAMP,
                },
                "finish_reason": "stop",
            },
        ),
        "ReportParams": (ReportParams, {"start": DAY, "end": DAY}),
        "ReportRequest": (
            ReportRequest,
            {
                "key": "weekly_summary",
                "title": "Week 40 summary",
                "params": {"start": DAY, "end": DAY},
            },
        ),
        "ReportMetadata": (
            ReportMetadata,
            {
                "id": 11,
                "key": "weekly_summary",
                "title": "Week 40 summary",
                "status": "ready",
                "created_at": STAMP,
                "updated_at": STAMP,
            },
        ),
        "ReportRead": (
            ReportRead,
            {
                "id": 11,
                "key": "weekly_summary",
                "title": "Week 40 summary",
                "status": "ready",
                "created_at": STAMP,
                "updated_at": STAMP,
                "body": "# Week 40 summary\n\nReadiness averaged 81.",
                "payload": {"days": 7},
            },
        ),
        "ReportListResponse": (
            ReportListResponse,
            {
                "items": [
                    {
                        "id": 11,
                        "key": "weekly_summary",
                        "title": "Week 40 summary",
                        "status": "ready",
                        "created_at": STAMP,
                        "updated_at": STAMP,
                    }
                ],
                "page": PAGE,
            },
        ),
    }
)

# --- Task A9: the model-independent AI contract --------------------------
# Separate update call so the A3 set above keeps its original shape.
EXAMPLES.update(
    {
        "AIModelCapabilities": (AIModelCapabilities, MODEL_CAPABILITIES),
        "AIModelMetadata": (AIModelMetadata, MODEL),
        "AIContextRange": (AIContextRange, AI_RANGE),
        "AINumber": (AINumber, AI_NUMBER),
        "AITrendFact": (AITrendFact, AI_TREND),
        "AIBaselineFact": (AIBaselineFact, AI_BASELINE),
        "AIReadinessComponentFact": (AIReadinessComponentFact, AI_READINESS_COMPONENT),
        "AIReadinessFact": (AIReadinessFact, AI_READINESS),
        "AICoverageFact": (AICoverageFact, AI_COVERAGE),
        "AIProfileContext": (AIProfileContext, AI_PROFILE),
        "AIAnalyticsContext": (AIAnalyticsContext, AI_ANALYTICS),
        "HealthContext": (HealthContext, AI_CONTEXT),
        "AIGeneratedContent": (AIGeneratedContent, AI_CONTENT),
        "AIContextRequest": (
            AIContextRequest,
            {
                "range": AI_RANGE,
                "metrics": ["weight"],
                "days": 7,
                "include_profile": True,
                "contract_version": "1.0",
            },
        ),
        "AIContextResponse": (
            AIContextResponse,
            {
                "context": AI_CONTEXT,
                "numbers": [AI_NUMBER],
                "contract_version": "1.0",
                "generated_at": STAMP,
            },
        ),
        "AIAnalysisRequest": (
            AIAnalysisRequest,
            {
                "operation": "health_summary",
                "range": AI_RANGE,
                "metrics": ["weight"],
                "question": None,
                "insight_id": None,
                "model": MODEL,
                "reply": AI_CONTENT,
                "contract_version": "1.0",
            },
        ),
        "AIAnalysisResult": (
            AIAnalysisResult,
            {
                "operation": "health_summary",
                "contract_version": "1.0",
                "context": AI_CONTEXT,
                "numbers": [AI_NUMBER],
                "content": AI_CONTENT,
                "insight_id": 11,
                "model": MODEL,
                "empty_reason": None,
                "generated_at": STAMP,
            },
        ),
        "AIChatRequest": (
            AIChatRequest,
            {
                "conversation_id": None,
                "message": "How did I sleep this week?",
                "context": {"include": ["readiness", "recent_records"], "days": 7},
                "intent": "health_question",
                "range": AI_RANGE,
                "metrics": ["sleep"],
                "model": MODEL,
                "reply": AI_CONTENT,
                "contract_version": "1.0",
            },
        ),
        "AIChatResponse": (
            AIChatResponse,
            {
                "conversation_id": 9,
                "message": AI_MESSAGE_BODY,
                "finish_reason": "stop",
                "intent": "health_question",
                "context": AI_CONTEXT,
                "numbers": [AI_NUMBER],
                "model": MODEL,
                "contract_version": "1.0",
            },
        ),
    }
)
