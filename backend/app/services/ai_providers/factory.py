"""Factory for selecting an AI provider from deployment configuration (ADR-0010).

Vendor names and HTTP clients stay inside this package; callers pass plain
configuration values and receive an ``AiProvider`` (or ``None`` in local mode).
"""

from __future__ import annotations

from app.services.ai_providers.base import AiProvider, AiProviderNotConfigured
from app.services.ai_providers.fake import FakeAiProvider


def build_provider(
    *,
    kind: str = "",
    model: str | None = None,
    base_url: str | None = None,
    api_key: str | None = None,
    timeout_seconds: float = 30.0,
) -> AiProvider | None:
    """Return the configured provider, or ``None`` for local mode.

    Raises ``AiProviderNotConfigured`` when a server mode is requested but the
    required fields are missing.
    """
    normalized = (kind or "").strip().lower()
    if normalized in ("", "local", "none"):
        return None
    if normalized == "fake":
        return FakeAiProvider()
    if normalized in ("openai", "openai_compatible", "openai-compatible"):
        if not (api_key and base_url and model):
            raise AiProviderNotConfigured(
                "OpenAI-compatible provider needs api_key, base_url and model."
            )
        from app.services.ai_providers.openai_compatible import OpenAiCompatibleProvider

        return OpenAiCompatibleProvider(
            api_key=api_key, base_url=base_url, model=model, timeout_seconds=timeout_seconds
        )
    if normalized in ("anthropic",):
        if not (api_key and model):
            raise AiProviderNotConfigured("Anthropic provider needs api_key and model.")
        from app.services.ai_providers.anthropic import AnthropicProvider

        return AnthropicProvider(
            api_key=api_key, base_url=base_url or "", model=model, timeout_seconds=timeout_seconds
        )
    raise AiProviderNotConfigured(f"Unknown AI_PROVIDER: {kind!r}.")
