"""Authentication business logic (Task A4): signup, OTP, login, sessions.

Rules enforced here (see docs/security/authentication.md):
- passwords stored as scrypt hashes; OTPs stored as HMAC hashes — never
  plaintext, never returned in a response; in development only
  (APP_ENV=development) the signup code is printed to the backend console
  so testers can complete signup — production never logs it (see
  docs/security/authentication.md §3);
- 6-digit codes, 5-minute expiry, one-time use, previous code invalidated on
  resend, 5 attempts per code, resend cooldown + hourly caps;
- duplicate email/phone -> 409; unverified accounts cannot log in;
- refresh tokens rotate on use and a replayed (revoked) token is rejected;
- social identities are validated server-side and never auto-linked to an
  existing password account (no account takeover through unsafe linking).
"""

from __future__ import annotations

import logging
from datetime import UTC, datetime, timedelta

from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session as DbSession

from app.core.config import settings
from app.core.errors import ApiException
from app.core.rate_limit import rate_limiter
from app.core.security import (
    create_access_token,
    generate_otp,
    generate_refresh_token,
    hash_otp,
    hash_password,
    hash_refresh_token,
    verify_otp_hash,
    verify_password,
)
from app.models.user import Identity, User, VerificationCode
from app.models.user import Session as UserSession
from app.schemas.auth import (
    LoginRequest,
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
from app.services.otp_providers import EMAIL_CHANNEL, SMS_CHANNEL, get_otp_provider
from app.services.social_providers import SocialTokenError, get_social_provider

logger = logging.getLogger(__name__)

PURPOSE_SIGNUP = "signup"
OTP_FAILURE_MESSAGE = "Invalid or expired verification code."
BAD_CREDENTIALS_MESSAGE = "Invalid email/phone or password."

# Lazily built once so unknown-user logins cost the same as real ones.
_DUMMY_PASSWORD_HASH: str | None = None


def _dummy_hash() -> str:
    global _DUMMY_PASSWORD_HASH
    if _DUMMY_PASSWORD_HASH is None:
        _DUMMY_PASSWORD_HASH = hash_password("timing-equalizer-not-a-real-password")
    return _DUMMY_PASSWORD_HASH


def _now() -> datetime:
    return datetime.now(UTC)


def _aware(value: datetime | None) -> datetime | None:
    """SQLite may hand back naive datetimes; treat them as UTC."""
    if value is not None and value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value


def identifier_of(payload) -> tuple[str, str]:
    """Return (channel, normalized target) for a schema carrying email|phone."""
    if payload.email is not None:
        return EMAIL_CHANNEL, payload.email.strip().lower()
    return SMS_CHANNEL, payload.phone.strip()


def _user_public(user: User) -> UserPublic:
    return UserPublic(
        id=user.id,
        email=user.email,
        phone=user.phone,
        display_name=user.display_name,
    )


def find_user_by_identifier(db: DbSession, channel: str, target: str) -> User | None:
    """Look up a user by email (lowercased) or phone."""
    column = User.email if channel == EMAIL_CHANNEL else User.phone
    return db.scalar(select(User).where(column == target))


def _issue_session(db: DbSession, user: User) -> TokenResponse:
    """Create a session row and mint the matching token pair."""
    refresh_token = generate_refresh_token()
    session_row = UserSession(
        user_id=user.id,
        token_hash=hash_refresh_token(refresh_token),
        expires_at=_now() + timedelta(seconds=settings.refresh_token_ttl),
        revoked_at=None,
    )
    db.add(session_row)
    db.flush()
    return TokenResponse(
        access_token=create_access_token(user.id, session_row.id),
        refresh_token=refresh_token,
        token_type="bearer",
        expires_in=settings.access_token_ttl,
        refresh_expires_in=settings.refresh_token_ttl,
    )


def _session_response(db: DbSession, user: User) -> SessionResponse:
    return SessionResponse(user=_user_public(user), tokens=_issue_session(db, user))


# --- OTP lifecycle -----------------------------------------------------------


def issue_otp(db: DbSession, user: User, channel: str, target: str) -> VerificationChallenge:
    """Create and deliver a fresh 6-digit signup code.

    Enforces the resend cooldown and invalidates any earlier active code for
    the same target (previous OTP invalidation). The stored row holds only an
    HMAC hash of the code.
    """
    previous = db.scalar(
        select(VerificationCode)
        .where(
            VerificationCode.target == target,
            VerificationCode.purpose == PURPOSE_SIGNUP,
        )
        .order_by(VerificationCode.id.desc())
        .limit(1)
    )
    if previous is not None:
        created = _aware(previous.created_at)
        elapsed = (_now() - created).total_seconds() if created else 0.0
        remaining = settings.otp_resend_cooldown_seconds - elapsed
        if remaining > 0:
            raise ApiException(
                429,
                "rate_limited",
                f"Resend cooldown active. Wait {int(remaining) + 1} seconds.",
            )

    # One active code per (target, purpose): supersede everything outstanding.
    db.execute(
        update(VerificationCode)
        .where(
            VerificationCode.target == target,
            VerificationCode.purpose == PURPOSE_SIGNUP,
            VerificationCode.consumed_at.is_(None),
        )
        .values(consumed_at=_now())
    )

    code = generate_otp()
    db.add(
        VerificationCode(
            user_id=user.id,
            channel=channel,
            target=target,
            code_hash=hash_otp(target, PURPOSE_SIGNUP, code),
            expires_at=_now() + timedelta(seconds=settings.otp_ttl_seconds),
            consumed_at=None,
            purpose=PURPOSE_SIGNUP,
            attempts=0,
        )
    )
    db.flush()
    get_otp_provider(channel).send(target, code)
    if settings.app_env == "development":
        # Hotfix: development-only console aid — testers cannot receive
        # real email/SMS in this offline environment. This is the single
        # sanctioned exception to "never log codes" (docs/security/
        # authentication.md §3); any other APP_ENV (e.g. production)
        # logs nothing. INFO, not DEBUG: the default LOG_LEVEL is INFO.
        logger.info(
            "OTP for %s: %s (expires in %d minutes)",
            target,
            code,
            settings.otp_ttl_seconds // 60,
        )
    return VerificationChallenge(
        channel=channel,  # type: ignore[arg-type]
        target=target,
        expires_in_seconds=settings.otp_ttl_seconds,
    )


# --- Signup / verify / resend ------------------------------------------------


def signup(db: DbSession, payload: SignupRequest) -> SignupResponse:
    """Create a pending account and dispatch its verification code."""
    channel, target = identifier_of(payload)
    rate_limiter.check(
        f"signup:{target}",
        settings.signup_max_per_hour,
        3600,
        "Too many signup attempts.",
    )
    duplicate_message = (
        "Email already registered." if channel == EMAIL_CHANNEL else "Phone already registered."
    )
    if find_user_by_identifier(db, channel, target) is not None:
        raise ApiException(409, "conflict", duplicate_message)

    user = User(
        email=target if channel == EMAIL_CHANNEL else None,
        phone=target if channel == SMS_CHANNEL else None,
        display_name=payload.display_name,
        password_hash=hash_password(payload.password),
        verified_at=None,
    )
    db.add(user)
    try:
        db.flush()
    except IntegrityError as exc:  # race: concurrent signup for same identity
        db.rollback()
        raise ApiException(409, "conflict", "Account already registered.") from exc

    challenge = issue_otp(db, user, channel, target)
    db.commit()
    return SignupResponse(
        status="pending_verification",
        user=_user_public(user),
        verification=challenge,
    )


def resend_code(db: DbSession, payload: ResendCodeRequest) -> VerificationChallenge:
    """Send a fresh signup code (invalidates the previous one)."""
    channel, target = identifier_of(payload)
    rate_limiter.check(
        f"resend:{target}",
        settings.otp_resend_max_per_hour,
        3600,
        "Too many resend requests.",
    )
    user = find_user_by_identifier(db, channel, target)
    if user is None:
        raise ApiException(404, "not_found", "No pending verification for this target.")
    if user.verified_at is not None:
        raise ApiException(409, "conflict", "Account is already verified.")
    challenge = issue_otp(db, user, channel, target)
    db.commit()
    return challenge


# --- Verify / login ----------------------------------------------------------


def verify_code(db: DbSession, payload: VerifyRequest) -> SessionResponse:
    """Consume the signup code and start the first session."""
    channel, target = identifier_of(payload)
    rate_limiter.check(
        f"verify:{target}",
        settings.otp_verify_max_per_hour,
        3600,
        "Too many verification attempts.",
    )
    user = find_user_by_identifier(db, channel, target)
    code_row = db.scalar(
        select(VerificationCode)
        .where(
            VerificationCode.target == target,
            VerificationCode.purpose == PURPOSE_SIGNUP,
            VerificationCode.consumed_at.is_(None),
        )
        .order_by(VerificationCode.id.desc())
        .limit(1)
    )
    if user is None or code_row is None:
        raise ApiException(401, "unauthorized", OTP_FAILURE_MESSAGE)
    if code_row.attempts >= settings.otp_max_attempts:
        raise ApiException(
            429,
            "rate_limited",
            "Too many attempts for this code. Request a new code.",
        )
    expires_at = _aware(code_row.expires_at)
    if expires_at is None or expires_at <= _now():
        code_row.consumed_at = _now()
        db.commit()
        raise ApiException(401, "unauthorized", OTP_FAILURE_MESSAGE)
    if not verify_otp_hash(payload.code, target, PURPOSE_SIGNUP, code_row.code_hash):
        code_row.attempts += 1
        db.commit()
        raise ApiException(401, "unauthorized", OTP_FAILURE_MESSAGE)

    # Success: one-time use — consume the code and mark the account verified.
    code_row.consumed_at = _now()
    user.verified_at = _now()
    response = _session_response(db, user)
    db.commit()
    return response


def login(db: DbSession, payload: LoginRequest) -> SessionResponse:
    """Exchange email/phone + password for a session (verified accounts only)."""
    channel, target = identifier_of(payload)
    rate_limiter.check(
        f"login:{target}",
        settings.login_max_attempts,
        settings.login_window_seconds,
        "Too many login attempts.",
    )
    user = find_user_by_identifier(db, channel, target)
    stored = user.password_hash if user is not None else None
    if stored is None:
        verify_password(payload.password, _dummy_hash())  # constant-time path
    if user is None or stored is None or not verify_password(payload.password, stored):
        raise ApiException(401, "unauthorized", BAD_CREDENTIALS_MESSAGE)
    if user.verified_at is None:
        raise ApiException(
            401,
            "unauthorized",
            "Account not verified. Check your messages for the code.",
        )
    rate_limiter.reset(f"login:{target}")
    response = _session_response(db, user)
    db.commit()
    return response


# --- Sessions: refresh, logout, password change ------------------------------


def refresh_session(db: DbSession, refresh_token: str) -> TokenResponse:
    """Rotate a valid refresh token; replayed/expired tokens are rejected."""
    token_hash = hash_refresh_token(refresh_token)
    session_row = db.scalar(select(UserSession).where(UserSession.token_hash == token_hash))
    if session_row is None or session_row.revoked_at is not None:
        raise ApiException(401, "unauthorized", "Invalid refresh token.")
    expires_at = _aware(session_row.expires_at)
    if expires_at is None or expires_at <= _now():
        raise ApiException(401, "unauthorized", "Refresh token expired.")
    user = db.get(User, session_row.user_id)
    if user is None:
        raise ApiException(401, "unauthorized", "Invalid refresh token.")

    session_row.revoked_at = _now()  # rotation: the old token dies now
    response = _issue_session(db, user)
    db.commit()
    return response


def logout(db: DbSession, user_id: int, session_id: int) -> None:
    """Revoke the session behind the presented access token (idempotent)."""
    session_row = db.get(UserSession, session_id)
    if (
        session_row is not None
        and session_row.user_id == user_id
        and session_row.revoked_at is None
    ):
        session_row.revoked_at = _now()
        db.commit()


def change_password(
    db: DbSession,
    user_id: int,
    session_id: int,
    payload,
) -> None:
    """Verify the current password, set the new one, revoke other sessions."""
    user = db.get(User, user_id)
    if user is None or user.password_hash is None:
        raise ApiException(401, "unauthorized", BAD_CREDENTIALS_MESSAGE)
    if not verify_password(payload.current_password, user.password_hash):
        raise ApiException(401, "unauthorized", "Current password is incorrect.")
    user.password_hash = hash_password(payload.new_password)
    db.execute(
        update(UserSession)
        .where(
            UserSession.user_id == user_id,
            UserSession.id != session_id,
            UserSession.revoked_at.is_(None),
        )
        .values(revoked_at=_now())
    )
    db.commit()


# --- Social login (server-side validation boundary) --------------------------


def social_login(db: DbSession, payload: SocialLoginRequest) -> SessionResponse:
    """Verify the provider token on the server, then link or create safely.

    - unknown identity + verified email matching an existing account:
      409 (never auto-link — that would be account takeover);
    - known identity: logs into the SAME user every time (no duplicates);
    - new identity: creates a verified account (the provider vouched for it).
    """
    rate_limiter.check(
        f"login:social:{payload.provider}",
        settings.login_max_attempts,
        settings.login_window_seconds,
        "Too many social login attempts.",
    )
    provider = get_social_provider(payload.provider)
    try:
        claims = provider.verify_token(payload.id_token)
    except SocialTokenError as exc:
        raise ApiException(401, "unauthorized", "Social token validation failed.") from exc

    identity = db.scalar(
        select(Identity).where(
            Identity.provider == claims.provider,
            Identity.provider_user_id == claims.provider_user_id,
        )
    )
    if identity is not None:
        user = db.get(User, identity.user_id)
        if user is None:
            raise ApiException(401, "unauthorized", "Social identity has no account.")
        response = _session_response(db, user)
        db.commit()
        return response

    if claims.email is not None and claims.email_verified:
        existing = find_user_by_identifier(db, EMAIL_CHANNEL, claims.email)
        if existing is not None:
            raise ApiException(
                409,
                "conflict",
                "An account with this email already exists; sign in with your " "password instead.",
            )

    email = claims.email if (claims.email and claims.email_verified) else None
    user = User(
        email=email,
        phone=None,
        display_name=claims.display_name,
        password_hash=None,  # social-only account: no password to steal
        verified_at=_now(),
    )
    db.add(user)
    try:
        db.flush()
        db.add(
            Identity(
                user_id=user.id,
                provider=claims.provider,
                provider_user_id=claims.provider_user_id,
            )
        )
        db.flush()
    except IntegrityError as exc:  # race: same email/identity linked concurrently
        db.rollback()
        raise ApiException(409, "conflict", "Account or identity already registered.") from exc

    response = _session_response(db, user)
    db.commit()
    return response
