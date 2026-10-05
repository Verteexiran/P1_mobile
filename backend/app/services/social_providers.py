"""Social identity providers: server-side validation boundary for Google/Apple.

The mobile client only ever passes an ``id_token`` string. The **server**
validates signature, issuer, audience, and expiry before any identity claim
is believed (never trust the client: ADR-0008).

- ``DevHmacSocialProvider`` — concrete development verifier for a
  compact ``payload.signature`` token signed with HMAC-SHA256; lets the full
  flow run offline while still exercising real cryptographic verification.
- ``JwkSocialProvider`` — production interface: issuer/audience/JWKS URI are
  constructor configuration (no vendor hard-coded), and signature
  verification against the provider JWKS is the seam an deployment fills in
  (RS256 needs the ``cryptography`` package, unavailable offline).
"""

from __future__ import annotations

import base64
import binascii
import hashlib
import hmac
import json
import time
from dataclasses import dataclass
from typing import Protocol, runtime_checkable


class SocialTokenError(Exception):
    """Token rejected by the verification boundary (reason for logs/tests)."""


@dataclass(frozen=True)
class VerifiedSocialIdentity:
    """Claims the server is willing to believe after verification."""

    provider: str
    provider_user_id: str
    email: str | None
    email_verified: bool
    display_name: str | None


@runtime_checkable
class SocialIdentityProvider(Protocol):
    """Verify a provider-issued id token on the server."""

    name: str

    def verify_token(self, id_token: str) -> VerifiedSocialIdentity:
        """Return verified claims or raise SocialTokenError."""


def _b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).decode().rstrip("=")


def _b64url_decode(text: str) -> bytes:
    return base64.urlsafe_b64decode(text + "=" * (-len(text) % 4))


def sign_dev_social_token(claims: dict, secret: str) -> str:
    """Mint a development social token (test/dev helper; HS-style, compact).

    Production tokens come from the real provider and are verified against
    its JWKS — this helper only feeds ``DevHmacSocialProvider``.
    """
    payload = _b64url(json.dumps(claims, separators=(",", ":")).encode("utf-8"))
    signature = hmac.new(secret.encode("utf-8"), payload.encode(), hashlib.sha256).digest()
    return f"{payload}.{_b64url(signature)}"


class DevHmacSocialProvider:
    """Development verifier: full claim checking with HMAC instead of JWKS."""

    def __init__(self, name: str, secret: str, issuer: str, audience: str) -> None:
        self.name = name
        self._secret = secret
        self._issuer = issuer
        self._audience = audience

    def verify_token(self, id_token: str) -> VerifiedSocialIdentity:
        try:
            payload_b64, signature_b64 = id_token.split(".")
        except ValueError as exc:
            raise SocialTokenError("malformed token") from exc
        expected = hmac.new(
            self._secret.encode("utf-8"), payload_b64.encode(), hashlib.sha256
        ).digest()
        try:
            given = _b64url_decode(signature_b64)
        except (ValueError, binascii.Error) as exc:
            raise SocialTokenError("malformed signature") from exc
        if not hmac.compare_digest(given, expected):
            raise SocialTokenError("invalid signature")
        try:
            claims = json.loads(_b64url_decode(payload_b64))
        except (ValueError, json.JSONDecodeError) as exc:
            raise SocialTokenError("malformed payload") from exc

        if claims.get("iss") != self._issuer:
            raise SocialTokenError("wrong issuer")
        if claims.get("aud") != self._audience:
            raise SocialTokenError("wrong audience")
        subject = claims.get("sub")
        if not isinstance(subject, str) or not subject:
            raise SocialTokenError("missing subject")
        exp = claims.get("exp")
        if not isinstance(exp, int) or exp < int(time.time()):
            raise SocialTokenError("expired token")

        email = claims.get("email")
        if email is not None and not isinstance(email, str):
            raise SocialTokenError("bad email claim")
        display_name = claims.get("name")
        return VerifiedSocialIdentity(
            provider=self.name,
            provider_user_id=subject,
            email=email.lower() if isinstance(email, str) else None,
            email_verified=bool(claims.get("email_verified", False)),
            display_name=display_name if isinstance(display_name, str) else None,
        )


class JwkSocialProvider(Protocol):
    """Production interface: issuer + audience + JWKS endpoint as config."""

    name: str
    issuer: str
    audience: str
    jwks_uri: str

    def verify_token(self, id_token: str) -> VerifiedSocialIdentity:
        """Validate RS256 signature against the JWKS, then all claims.

        Implementations must: fetch/cache JWKS, verify signature (RS256),
        check ``iss``/``aud``/``exp``/``nonce`` — never accept unverified
        claims from the mobile client.
        """
        ...


def get_social_provider(name: str) -> SocialIdentityProvider:
    """Return the verifier for ``google``/``apple``.

    Offline environment ships the dev HMAC verifiers; a production
    deployment swaps in its configured ``JwkSocialProvider`` here — issuer,
    audience, and JWKS URI always come from configuration, never literals.
    """
    from app.core.config import settings  # local import: settings stay lazy

    if name == "google":
        return DevHmacSocialProvider(
            name="google",
            secret=settings.google_dev_token_secret,
            issuer=settings.google_issuer,
            audience=settings.google_client_id,
        )
    if name == "apple":
        return DevHmacSocialProvider(
            name="apple",
            secret=settings.apple_dev_token_secret,
            issuer=settings.apple_issuer,
            audience=settings.apple_client_id,
        )
    raise SocialTokenError(f"unknown provider: {name!r}")
