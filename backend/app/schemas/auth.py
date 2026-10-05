"""Auth contract schemas: signup, verification, login, session, password.

Task A4 amendments (additive): ``phone`` identifiers (XOR ``email``) and the
``social``/``verify resend`` requests. Existing field shapes are unchanged.
"""

from typing import Literal

from pydantic import BaseModel, Field, model_validator

# email-validator is deliberately not installed (offline wheel environment),
# so addresses use a conservative pattern instead of pydantic.EmailStr.
EMAIL_PATTERN = r"^[^@\s]+@[^@\s]+\.[^@\s]+$"
PHONE_PATTERN = r"^\+?[1-9]\d{6,14}$"  # E.164-style, 7–15 digits
PASSWORD_MIN = 8
PASSWORD_MAX = 128


def _require_one_identifier(model):
    """Exactly one of email/phone must be provided (never both, never none)."""
    email = getattr(model, "email", None)
    phone = getattr(model, "phone", None)
    if (email is None) == (phone is None):
        raise ValueError("exactly one of 'email' or 'phone' is required")
    return model


class SignupRequest(BaseModel):
    """Create an account; a verification code goes to the chosen identifier."""

    email: str | None = Field(default=None, pattern=EMAIL_PATTERN, max_length=320)
    phone: str | None = Field(default=None, pattern=PHONE_PATTERN, max_length=32)
    password: str = Field(min_length=PASSWORD_MIN, max_length=PASSWORD_MAX)
    display_name: str | None = Field(default=None, max_length=120)

    _one_identifier = model_validator(mode="after")(_require_one_identifier)


class VerifyRequest(BaseModel):
    """Confirm the signup code; on success the session starts."""

    email: str | None = Field(default=None, pattern=EMAIL_PATTERN, max_length=320)
    phone: str | None = Field(default=None, pattern=PHONE_PATTERN, max_length=32)
    code: str = Field(pattern=r"^\d{6}$", description="6-digit code from the verification.")

    _one_identifier = model_validator(mode="after")(_require_one_identifier)


class ResendCodeRequest(BaseModel):
    """Ask for a fresh signup code (previous code is invalidated)."""

    email: str | None = Field(default=None, pattern=EMAIL_PATTERN, max_length=320)
    phone: str | None = Field(default=None, pattern=PHONE_PATTERN, max_length=32)

    _one_identifier = model_validator(mode="after")(_require_one_identifier)


class LoginRequest(BaseModel):
    """Exchange credentials for a token pair."""

    email: str | None = Field(default=None, pattern=EMAIL_PATTERN, max_length=320)
    phone: str | None = Field(default=None, pattern=PHONE_PATTERN, max_length=32)
    password: str = Field(min_length=1, max_length=PASSWORD_MAX)

    _one_identifier = model_validator(mode="after")(_require_one_identifier)


class SocialLoginRequest(BaseModel):
    """Sign in with a Google/Apple id token, validated on the server."""

    provider: Literal["google", "apple"]
    id_token: str = Field(min_length=1, max_length=8192)


class RefreshRequest(BaseModel):
    """Exchange a refresh token for a fresh token pair."""

    refresh_token: str = Field(min_length=1, max_length=512)


class PasswordChangeRequest(BaseModel):
    """Change the password of the authenticated user (revokes other sessions)."""

    current_password: str = Field(min_length=1, max_length=PASSWORD_MAX)
    new_password: str = Field(min_length=PASSWORD_MIN, max_length=PASSWORD_MAX)


class TokenResponse(BaseModel):
    """Token pair returned by login, verify, and refresh."""

    access_token: str
    refresh_token: str
    token_type: Literal["bearer"] = "bearer"
    expires_in: int = Field(description="Access token lifetime in seconds.")
    refresh_expires_in: int = Field(description="Refresh token lifetime in seconds.")


class UserPublic(BaseModel):
    """Authenticated user as seen by the app (server ids only, no secrets)."""

    id: int
    email: str | None = None
    phone: str | None = None
    display_name: str | None = None


class SessionResponse(BaseModel):
    """Returned by verify and login: identity plus a fresh token pair."""

    user: UserPublic
    tokens: TokenResponse


class VerificationChallenge(BaseModel):
    """Describes the code that signup dispatched (no code in the response)."""

    channel: Literal["email", "sms"] = "email"
    target: str = Field(description="Address/number the code was sent to.")
    expires_in_seconds: int = Field(ge=0)


class SignupResponse(BaseModel):
    """Account created but not verified yet."""

    status: Literal["pending_verification"] = "pending_verification"
    user: UserPublic
    verification: VerificationChallenge
