"""Application configuration using environment variables."""

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Central configuration object for the backend foundation."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    app_name: str = "Test-P1"
    # Only the exact value "development" enables dev conveniences such as
    # printing signup OTP codes to the console (auth_service.issue_otp).
    app_env: str = "development"
    app_version: str = "0.1.0"
    api_v1_prefix: str = "/api/v1"
    database_url: str = "sqlite:///./testp1.db"
    log_level: str = "INFO"

    # --- Authentication (Task A4) -------------------------------------------
    # HMAC key for access tokens and OTP hashes; MUST be overridden via env
    # (SECRET_KEY) in production — see docs/security/authentication.md.
    secret_key: str = "dev-only-secret-key-change-in-production"
    access_token_ttl: int = 900  # 15 minutes
    refresh_token_ttl: int = 2592000  # 30 days

    # OTP lifecycle (6-digit codes).
    otp_delivery_backend: str = "memory"  # dev; prod deployments register vendors here
    otp_ttl_seconds: int = 300  # 5 minutes
    otp_max_attempts: int = 5  # wrong guesses before a code locks
    otp_resend_cooldown_seconds: int = 60  # minimum gap between sends
    otp_resend_max_per_hour: int = 5
    otp_verify_max_per_hour: int = 20  # per target, defense in depth

    # Login/signup rate limits (per identifier, sliding window).
    login_max_attempts: int = 10
    login_window_seconds: int = 900  # 15 minutes
    signup_max_per_hour: int = 5

    # --- AI provider (ADR-0010) ----------------------------------------------
    # Empty / "local" => local mode (phone generates). Any other value selects a
    # server-side provider from app/services/ai_providers/.
    ai_provider: str = ""
    ai_provider_model: str | None = None
    ai_provider_base_url: str | None = None
    ai_provider_api_key: str | None = None
    ai_provider_timeout_seconds: int = 30

    # Social identity verification (dev HMAC verifiers; production interfaces
    # are configured the same way — issuer/audience from environment).
    google_client_id: str = "dev-google-client-id"
    google_issuer: str = "https://accounts.google.com"
    google_dev_token_secret: str = "dev-google-token-secret"
    apple_client_id: str = "dev-apple-client-id"
    apple_issuer: str = "https://appleid.apple.com"
    apple_dev_token_secret: str = "dev-apple-token-secret"


@lru_cache
def get_settings() -> Settings:
    """Return a cached settings instance."""
    return Settings()


settings = get_settings()
