"""One error contract for every /api/v1 failure.

Envelope used by all failing responses::

    {"error": {"code": "...", "message": "...", "request_id": "...",
               "details": [{"field": "...", "message": "...", "type": "..."}]}}

``code`` is machine-readable (snake_case), ``message`` is human-readable
English safe to show in logs/UI, ``request_id`` matches the
``X-Request-ID`` response header (see ADR-0001).
"""

from __future__ import annotations

import logging
from typing import Literal

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from starlette.exceptions import HTTPException as StarletteHTTPException

logger = logging.getLogger(__name__)

ApiErrorCode = Literal[
    "validation_error",
    "unauthorized",
    "forbidden",
    "not_found",
    "method_not_allowed",
    "conflict",
    "rate_limited",
    "internal_error",
    "not_implemented",
]

API_ERROR_CODES: tuple[str, ...] = (
    "validation_error",
    "unauthorized",
    "forbidden",
    "not_found",
    "method_not_allowed",
    "conflict",
    "rate_limited",
    "internal_error",
    "not_implemented",
)


class ErrorDetail(BaseModel):
    """One field-level problem inside a failed request."""

    field: str | None = Field(
        default=None,
        description="Dotted field path, e.g. email or records.0.unit.",
    )
    message: str
    type: str | None = None


class ApiErrorBody(BaseModel):
    """Machine-readable failure payload."""

    code: ApiErrorCode
    message: str = Field(description="Human-readable message; safe to log and display.")
    request_id: str | None = Field(
        default=None,
        description="Matches the X-Request-ID response header.",
    )
    details: list[ErrorDetail] | None = Field(
        default=None,
        description="Field-level problems, if any.",
    )


class ApiError(BaseModel):
    """The single error envelope used by every failing /api/v1 response."""

    error: ApiErrorBody


class ApiException(Exception):
    """Raise from dependencies or handlers to emit the standard envelope."""

    def __init__(
        self,
        status_code: int,
        code: ApiErrorCode,
        message: str,
        details: list[ErrorDetail] | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message
        self.details = details


_HTTP_STATUS_TO_CODE: dict[int, ApiErrorCode] = {
    401: "unauthorized",
    403: "forbidden",
    404: "not_found",
    405: "method_not_allowed",
    409: "conflict",
    429: "rate_limited",
}


def _request_id(request: Request) -> str | None:
    """Read the id set by RequestIdMiddleware (None outside the middleware)."""
    return getattr(request.state, "request_id", None)


def _envelope(
    request: Request,
    status_code: int,
    code: ApiErrorCode,
    message: str,
    details: list[ErrorDetail] | None = None,
) -> JSONResponse:
    """Build the JSON error response with the current request id."""
    envelope = ApiError(
        error=ApiErrorBody(
            code=code,
            message=message,
            request_id=_request_id(request),
            details=details,
        )
    )
    return JSONResponse(status_code=status_code, content=envelope.model_dump(exclude_none=True))


def _validation_details(exc: RequestValidationError) -> list[ErrorDetail]:
    """Convert Pydantic/FastAPI validation errors into contract details."""
    details: list[ErrorDetail] = []
    for err in exc.errors():
        loc = [str(part) for part in err.get("loc", ())][1:]  # drop body/query/path prefix
        details.append(
            ErrorDetail(
                field=".".join(loc) or None,
                message=err.get("msg", "invalid value"),
                type=err.get("type"),
            )
        )
    return details


def register_exception_handlers(app: FastAPI) -> None:
    """Install the shared error handlers on the application."""

    @app.exception_handler(ApiException)
    async def _api_exception(request: Request, exc: ApiException) -> JSONResponse:
        return _envelope(request, exc.status_code, exc.code, exc.message, exc.details)

    @app.exception_handler(RequestValidationError)
    async def _validation_error(request: Request, exc: RequestValidationError) -> JSONResponse:
        details = _validation_details(exc)
        return _envelope(request, 422, "validation_error", "Request validation failed.", details)

    @app.exception_handler(StarletteHTTPException)
    async def _http_exception(request: Request, exc: StarletteHTTPException) -> JSONResponse:
        code = _HTTP_STATUS_TO_CODE.get(exc.status_code)
        if code is None:
            code = "internal_error" if exc.status_code >= 500 else "not_found"
        message = exc.detail if isinstance(exc.detail, str) else "Request failed."
        return _envelope(request, exc.status_code, code, message)

    @app.exception_handler(Exception)
    async def _unhandled(request: Request, exc: Exception) -> JSONResponse:  # noqa: ARG001
        logger.exception("unhandled error request_id=%s", _request_id(request))
        return _envelope(request, 500, "internal_error", "Unexpected server error.", None)
