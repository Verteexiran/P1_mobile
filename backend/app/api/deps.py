"""Request-scoped dependencies: the single authentication boundary.

Identity for every user-scoped endpoint comes ONLY from the
``Authorization: Bearer`` header (authentication context) — never from
a request body or query parameter (ADR-0002).

Task A4: the access token is validated cryptographically (HMAC signature +
expiry) in ``app.core.security.parse_access_token``; a missing, malformed,
forged, or expired token yields the final 401 contract.
"""

from typing import Annotated, NamedTuple

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.errors import ApiException
from app.core.security import parse_access_token

_bearer = HTTPBearer(
    auto_error=False,
    scheme_name="BearerToken",
    description="Access token obtained from signup/login/refresh.",
)


class AuthContext(NamedTuple):
    """Decoded identity of the caller (from a valid access token only)."""

    user_id: int
    session_id: int


def require_context(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
) -> AuthContext:
    """Return the authenticated user/session or raise the 401 contract."""
    if credentials is None or not credentials.credentials:
        raise ApiException(
            401,
            "unauthorized",
            "Authorization header with a bearer token is required.",
        )
    try:
        payload = parse_access_token(credentials.credentials)
    except ValueError as exc:
        raise ApiException(
            401,
            "unauthorized",
            "Invalid or expired access token.",
        ) from exc
    return AuthContext(user_id=payload.user_id, session_id=payload.session_id)


def require_user(
    context: Annotated[AuthContext, Depends(require_context)],
) -> int:
    """Return the authenticated user id (the standard protected-endpoint dep)."""
    return context.user_id
