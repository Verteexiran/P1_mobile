"""AI provider seam: one interface, typed errors, no vendor code here.

ADR-0010 relaxes the old "backend never calls a cloud provider" rule exactly
once: this package is the only place that may name an external AI vendor,
its URLs, or import an HTTP client. Everything outside the package (service,
contract, API, schemas) stays vendor-free, enforced by the freeze-guard tests.

Selection is by configuration (``AI_PROVIDER``), never by the end user: the
owner deploys ONE mode - ``server`` (the backend generates via a configured
provider) or ``local`` (the phone generates and submits ``reply`` as before).
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Protocol, runtime_checkable


@dataclass(frozen=True)
class AiProviderMessage:
    """One turn of the prompt: ``user``/``assistant`` plus text."""

    role: str
    content: str


@dataclass(frozen=True)
class AiGenerationRequest:
    """Everything a provider needs to produce one reply, nothing more.

    The fixed system prompt, one context block (the validated context pack
    plus, for Anthropic-style APIs, merged into ``system``), the bounded
    conversation history, and the user message - never credentials, tokens,
    or raw health rows the contract did not publish.
    """

    system_prompt: str
    context_block: str = ""
    messages: tuple[AiProviderMessage, ...] = field(default_factory=tuple)
    max_output_tokens: int = 512


class AiProviderError(Exception):
    """Base for every typed provider failure; never carries keys or bodies."""


class AiProviderNotConfigured(AiProviderError):
    """No provider (or an incomplete one) is configured for this deployment."""


class AiProviderTimeout(AiProviderError):
    """The provider did not answer within the configured timeout."""


class AiProviderUpstreamError(AiProviderError):
    """The provider answered with a failure (auth, 5xx, transport)."""


class AiProviderRateLimited(AiProviderError):
    """The provider refused the call with a rate-limit status."""


class AiProviderBadResponse(AiProviderError):
    """The provider answered 200 but the body was unusable (not text)."""


@runtime_checkable
class AiProvider(Protocol):
    """Generate one reply from a request. Implementations live beside this file."""

    kind: str

    def generate(self, request: AiGenerationRequest) -> str:
        """Return the assistant text; raise a typed error, never return None."""
