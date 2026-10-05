"""Auth endpoints: signup, verification, login, logout, refresh, password.

Behavior implemented in Task A4 (``app.services.auth_service``); shapes were
frozen in Task A3. Every handler is a thin adapter: parse → service → map.
"""

from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session as DbSession

from app.api.deps import AuthContext, require_context
from app.core.errors import ApiError
from app.db.session import get_db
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
    VerificationChallenge,
    VerifyRequest,
)
from app.schemas.common import OkResponse
from app.services import auth_service

CONFLICT = {409: {"model": ApiError, "description": "Identity already registered."}}
CREDENTIALS = {401: {"model": ApiError, "description": "Invalid credentials or code."}}
TOO_MANY = {429: {"model": ApiError, "description": "Rate limited; retry later."}}

router = APIRouter(prefix="/auth", tags=["auth"])
router_protected = APIRouter(prefix="/auth", tags=["auth"])

DbDep = Annotated[DbSession, Depends(get_db)]


@router.post(
    "/signup",
    response_model=SignupResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Create an account",
    description=(
        "Creates an unverified account (email or phone) and dispatches a "
        "6-digit code. The code is never returned in the response."
    ),
    responses={**CONFLICT, **TOO_MANY},
)
def signup(payload: SignupRequest, db: DbDep) -> SignupResponse:
    return auth_service.signup(db, payload)


@router.post(
    "/verify",
    response_model=SessionResponse,
    summary="Verify the signup code and start a session",
    description=("Consumes the 6-digit code (one-time use); returns identity plus tokens."),
    responses={**CREDENTIALS, **TOO_MANY},
)
def verify(payload: VerifyRequest, db: DbDep) -> SessionResponse:
    return auth_service.verify_code(db, payload)


@router.post(
    "/verify/resend",
    response_model=VerificationChallenge,
    summary="Resend the signup code",
    description=(
        "Issues a fresh 6-digit code for a pending account; the previous code "
        "is invalidated immediately. Subject to cooldown and hourly caps."
    ),
    responses={
        **CONFLICT,
        **TOO_MANY,
        404: {"model": ApiError, "description": "No pending account."},
    },
)
def resend(payload: ResendCodeRequest, db: DbDep) -> VerificationChallenge:
    return auth_service.resend_code(db, payload)


@router.post(
    "/login",
    response_model=SessionResponse,
    summary="Exchange credentials for tokens",
    description="Email/phone + password login; returns identity plus a fresh token pair.",
    responses={**CREDENTIALS, **TOO_MANY},
)
def login(payload: LoginRequest, db: DbDep) -> SessionResponse:
    return auth_service.login(db, payload)


@router.post(
    "/social",
    response_model=SessionResponse,
    summary="Sign in with a Google/Apple id token",
    description=(
        "The id token is validated on the server (signature, issuer, "
        "audience, expiry). Unknown identities with a verified email that "
        "matches an existing account are rejected (no unsafe linking)."
    ),
    responses={**CREDENTIALS, **CONFLICT, **TOO_MANY},
)
def social_login(payload: SocialLoginRequest, db: DbDep) -> SessionResponse:
    return auth_service.social_login(db, payload)


@router.post(
    "/refresh",
    response_model=TokenResponse,
    summary="Exchange a refresh token for a fresh token pair",
    description="Public endpoint; the refresh token in the body is rotated (replays are rejected).",
    responses=CREDENTIALS,
)
def refresh(payload: RefreshRequest, db: DbDep) -> TokenResponse:
    return auth_service.refresh_session(db, payload.refresh_token)


@router_protected.post(
    "/logout",
    response_model=OkResponse,
    summary="Revoke the current session",
    description="Invalidates the session behind the presented access token; idempotent.",
)
def logout(
    context: Annotated[AuthContext, Depends(require_context)],
    db: DbDep,
) -> OkResponse:
    auth_service.logout(db, context.user_id, context.session_id)
    return OkResponse(status="ok", message="Session revoked.")


@router_protected.post(
    "/password/change",
    response_model=OkResponse,
    summary="Change the password",
    description="Requires the current password; revokes all other sessions on success.",
    responses=CREDENTIALS,
)
def change_password(
    context: Annotated[AuthContext, Depends(require_context)],
    payload: PasswordChangeRequest,
    db: DbDep,
) -> OkResponse:
    auth_service.change_password(db, context.user_id, context.session_id, payload)
    return OkResponse(status="ok", message="Password updated.")
