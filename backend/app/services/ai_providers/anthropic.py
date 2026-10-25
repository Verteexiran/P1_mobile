"""Anthropic Messages-API adapter (ADR-0010).

Uses only httpx (no vendor SDK); the key travels in the ``x-api-key``
header. Vendor names and URLs appear only in this package.
"""

from __future__ import annotations

import httpx

from app.services.ai_providers import http_provider
from app.services.ai_providers.base import AiGenerationRequest, AiProvider, AiProviderBadResponse

DEFAULT_BASE_URL = "https://api.anthropic.com"
MESSAGES_PATH = "/v1/messages"
ANTHROPIC_VERSION = "2023-06-01"


class AnthropicProvider:
    """Messages-API adapter; system prompt goes in the ``system`` field."""

    kind = "anthropic"

    def __init__(
        self,
        *,
        api_key: str,
        base_url: str = "",
        model: str,
        timeout_seconds: float = 30.0,
        transport: httpx.BaseTransport | None = None,
    ) -> None:
        root = (base_url or DEFAULT_BASE_URL).rstrip("/")
        self._api_key = api_key
        self._url = root + MESSAGES_PATH
        self._model = model
        self._timeout_seconds = timeout_seconds
        self._transport = transport

    def generate(self, request: AiGenerationRequest) -> str:
        """POST one Messages call; return the first text block."""
        system = request.system_prompt
        if request.context_block:
            system = system + "\n\n" + request.context_block
        turns: list[dict[str, str]] = []
        for turn in request.messages:
            role = turn.role if turn.role in ("user", "assistant") else "user"
            if turns and turns[-1]["role"] == role:
                turns[-1]["content"] = turns[-1]["content"] + "\n" + turn.content
            else:
                turns.append({"role": role, "content": turn.content})
        payload: dict[str, object] = {
            "model": self._model,
            "max_tokens": request.max_output_tokens,
            "system": system,
            "messages": turns,
        }
        headers = {"x-api-key": self._api_key, "anthropic-version": ANTHROPIC_VERSION}
        client = http_provider.build_client(
            timeout_seconds=self._timeout_seconds, transport=self._transport
        )
        try:
            response = http_provider.post_json(client, self._url, headers=headers, payload=payload)
        finally:
            client.close()
        http_provider.raise_for_status(response)
        return _extract_text(http_provider.decode_json(response))


def _extract_text(body: object) -> str:
    """Pull the first ``content`` text block; anything else is a bad response."""
    if not isinstance(body, dict):
        raise AiProviderBadResponse("The AI provider returned an unexpected body.")
    blocks = body.get("content")
    if not isinstance(blocks, list) or not blocks:
        raise AiProviderBadResponse("The AI provider returned no content.")
    for block in blocks:
        if isinstance(block, dict) and block.get("type") == "text":
            text = block.get("text")
            if isinstance(text, str) and text.strip():
                return text
    raise AiProviderBadResponse("The AI provider returned no text.")


assert isinstance(AnthropicProvider(api_key="k", model="m"), AiProvider)
