"""Cryptography for authentication: passwords, OTPs, and tokens.

Stdlib only (offline wheel environment) — scrypt for passwords, HMAC-SHA256
for one-time codes and access tokens. Nothing here ever stores or returns a
plaintext password/code (ADR-0006, docs/security/authentication.md).
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import secrets
import time
from dataclasses import dataclass

from app.core.config import settings

# --- Password hashing (scrypt: memory-hard KDF, no external dependency) -----

_SCRYPT_N = 16384  # CPU/memory cost
_SCRYPT_R = 8  # block size
_SCRYPT_P = 1  # parallelism
_SCRYPT_DKLEN = 32
_SALT_BYTES = 16
_PASSWORD_ALGORITHM = "scrypt"


def hash_password(password: str) -> str:
    """Hash a password with scrypt; returns ``scrypt$n$r$p$salt$hash`` (b64)."""
    salt = secrets.token_bytes(_SALT_BYTES)
    derived = hashlib.scrypt(
        password.encode("utf-8"),
        salt=salt,
        n=_SCRYPT_N,
        r=_SCRYPT_R,
        p=_SCRYPT_P,
        dklen=_SCRYPT_DKLEN,
    )
    return "$".join(
        (
            _PASSWORD_ALGORITHM,
            str(_SCRYPT_N),
            str(_SCRYPT_R),
            str(_SCRYPT_P),
            base64.b64encode(salt).decode(),
            base64.b64encode(derived).decode(),
        )
    )


def verify_password(password: str, stored: str) -> bool:
    """Constant-time password check against a stored scrypt hash."""
    try:
        algorithm, n_s, r_s, p_s, salt_b64, hash_b64 = stored.split("$")
        if algorithm != _PASSWORD_ALGORITHM:
            return False
        salt = base64.b64decode(salt_b64)
        expected = base64.b64decode(hash_b64)
        derived = hashlib.scrypt(
            password.encode("utf-8"),
            salt=salt,
            n=int(n_s),
            r=int(r_s),
            p=int(p_s),
            dklen=len(expected),
        )
    except (ValueError, TypeError):
        return False
    return hmac.compare_digest(derived, expected)


def is_password_hashed(stored: str) -> bool:
    """True when a stored value is a scrypt hash (never plaintext)."""
    return stored.startswith(f"{_PASSWORD_ALGORITHM}$")


# --- OTP codes (6 digits, hashed with the server secret) ---------------------


def generate_otp() -> str:
    """Return a cryptographically random 6-digit code (zero-padded)."""
    return f"{secrets.randbelow(1_000_000):06d}"


def hash_otp(target: str, purpose: str, code: str) -> str:
    """HMAC-SHA256(secret, target|purpose|code) — plaintexts never stored."""
    message = f"{target}|{purpose}|{code}".encode()
    return hmac.new(settings.secret_key.encode("utf-8"), message, hashlib.sha256).hexdigest()


def verify_otp_hash(code: str, target: str, purpose: str, stored_hash: str) -> bool:
    """Constant-time OTP check against the stored hash."""
    return hmac.compare_digest(hash_otp(target, purpose, code), stored_hash)


# --- Refresh tokens (opaque, stored only as SHA-256) -------------------------


def generate_refresh_token() -> str:
    """Return a 384-bit opaque refresh token."""
    return secrets.token_urlsafe(48)


def hash_refresh_token(token: str) -> str:
    """SHA-256 hex of a refresh token (what the sessions table stores)."""
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


# --- Access tokens (stateless HMAC-signed, 15-minute default) ----------------


def _b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).decode().rstrip("=")


def _b64url_decode(text: str) -> bytes:
    padding = "=" * (-len(text) % 4)
    return base64.urlsafe_b64decode(text + padding)


def _sign_access_message(message: bytes) -> str:
    signature = hmac.new(settings.secret_key.encode("utf-8"), message, hashlib.sha256).digest()
    return _b64url(signature)


@dataclass(frozen=True)
class AccessPayload:
    """Decoded access-token claims (validated signature + expiry)."""

    user_id: int
    session_id: int
    expires_at: int  # unix seconds


def create_access_token(user_id: int, session_id: int, ttl: int | None = None) -> str:
    """Sign ``user_id.session_id.exp.signature`` (url-safe base64 signature)."""
    expires_at = int(time.time()) + (settings.access_token_ttl if ttl is None else ttl)
    message = f"{user_id}.{session_id}.{expires_at}".encode()
    return f"{user_id}.{session_id}.{expires_at}.{_sign_access_message(message)}"


def parse_access_token(token: str) -> AccessPayload:
    """Validate an access token; raise ValueError when invalid or expired."""
    parts = token.split(".")
    if len(parts) != 4:
        raise ValueError("malformed access token")
    user_id_s, session_id_s, exp_s, signature = parts
    try:
        user_id = int(user_id_s)
        session_id = int(session_id_s)
        expires_at = int(exp_s)
    except ValueError as exc:
        raise ValueError("malformed access token") from exc
    message = f"{user_id}.{session_id}.{expires_at}".encode()
    expected = _sign_access_message(message)
    if not hmac.compare_digest(signature, expected):
        raise ValueError("invalid signature")
    if expires_at < int(time.time()):
        raise ValueError("expired token")
    return AccessPayload(user_id=user_id, session_id=session_id, expires_at=expires_at)
