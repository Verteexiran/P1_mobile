"""Shared httpx plumbing for the real AI adapters (ADR-0010).

One bounded retry on network errors only; timeouts are never retried.
Clients are built with ``trust_env=True`` (the httpx default, stated
explicitly) so ``HTTPS_PROXY``/``HTTP_PROXY`` are honored for developers
behind a VPN. Tests inject ``httpx.MockTransport`` instead of the network.

Nothing here logs, raises, or returns secrets, keys, URLs, or bodies.
"""

from __future__ import annotations

import logging
from collections.abc import Callable

import httpx

from app.services.ai_providers.base import (
    AiProviderBadResponse,
    AiProviderRateLimited,
    AiProviderTimeout,
    AiProviderUpstreamError,
)

logger = logging.getLogger(__name__)

ProviderCall = Callable[[httpx.Client], httpx.Response]


def build_client(
    *, timeout_seconds: float, transport: httpx.BaseTransport | None = None
) -> httpx.Client:
    """One httpx client honoring proxy env vars; tests pass a mock transport."""
    return httpx.Client(timeout=timeout_seconds, trust_env=True, transport=transport)


def post_json(
    client: httpx.Client,
    url: str,
    *,
    headers: dict[str, str],
    payload: dict[str, object],
) -> httpx.Response:
    """POST once, retrying at most once on a network error (never on timeout).

    ``url`` is never logged or echoed in errors; only the status code and
    the attempt count leave this function.
    """
    last_error: Exception | None = None
    for attempt in (1, 2):
        try:
            return client.post(url, headers=headers, json=payload)
        except httpx.TimeoutException as exc:
            raise AiProviderTimeout("The AI provider did not answer in time.") from exc
        except httpx.ConnectError as exc:
            last_error = exc
            logger.warning("ai provider network error (attempt %d of 2)", attempt)
            continue
        except httpx.TransportError as exc:
            raise AiProviderUpstreamError("The AI provider request failed.") from exc
    raise AiProviderUpstreamError("The AI provider request failed.") from last_error


def raise_for_status(response: httpx.Response) -> None:
    """Map HTTP failures to typed errors without leaking the response body."""
    status = response.status_code
    if status == 429:
        raise AiProviderRateLimited("The AI provider is rate limited.")
    if 400 <= status < 600:
        raise AiProviderUpstreamError(f"The AI provider failed with status {status}.")


def decode_json(response: httpx.Response) -> object:
    """Parse a 200 body as JSON; garbage becomes a typed bad-response error."""
    try:
        return response.json()
    except ValueError as exc:
        raise AiProviderBadResponse("The AI provider returned invalid JSON.") from exc
