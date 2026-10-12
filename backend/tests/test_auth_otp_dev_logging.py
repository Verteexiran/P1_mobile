"""Hotfix guard: OTP console logging happens in development only.

Production (any APP_ENV other than "development") must never emit a log
record containing a plaintext verification code.
"""

import logging

from app.core.config import settings
from app.services.otp_providers import get_otp_provider

EMAIL = "otplog@example.com"
PROD_EMAIL = "otplog-prod@example.com"
PASSWORD = "correct-horse"


def _signup(client, email):
    return client.post("/api/v1/auth/signup", json={"email": email, "password": PASSWORD})


def test_development_logs_the_code(client, caplog, monkeypatch):
    monkeypatch.setattr(settings, "app_env", "development")
    with caplog.at_level(logging.INFO, logger="app.services.auth_service"):
        assert _signup(client, EMAIL).status_code == 201
    code = get_otp_provider("email").last_code(EMAIL)
    otp_records = [r for r in caplog.records if "OTP for" in r.getMessage()]
    assert otp_records, "development signup must log the OTP to the console"
    message = otp_records[0].getMessage()
    assert EMAIL in message and code in message
    assert "expires in 5 minutes" in message  # otp_ttl_seconds = 300


def test_production_never_logs_the_code(client, caplog, monkeypatch):
    monkeypatch.setattr(settings, "app_env", "production")
    with caplog.at_level(logging.DEBUG):
        assert _signup(client, PROD_EMAIL).status_code == 201
    code = get_otp_provider("email").last_code(PROD_EMAIL)
    assert code is not None  # the code WAS created and delivered in memory
    joined = "\n".join(r.getMessage() for r in caplog.records)
    assert "OTP for" not in joined
    assert code not in joined
