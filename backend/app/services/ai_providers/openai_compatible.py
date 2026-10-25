"""OpenAI-compatible chat-completions adapter (ADR-0010).

Talks to ANY ``/chat/completions`` endpoint (the vendor of choice is a
deployment detail configured via ``AI_PROVIDER_BASE_URL``); no vendor SDK
is used, only httpx. Vendor names and URLs appear only in this package.
"""

from __future__ import annotations

import httpx

from app.services.ai_providers import http_provider
from app.services.ai_providers.base import (
    AiGenerationRequest,
    AiProvider,
    AiProviderBadResponse,
    AiProviderMessage,
)

COMPLETIONS_PATH = "/chat/completions"


class OpenAiCompatibleProvider:
    """Chat-completions adapter; key travels only in the auth header."""

    kind = "openai_compatible"

    def __init__(
        self,
        *,
        api_key: str,
        base_url: str,
        model: str,
        timeout_seconds: float = 30.0,
        transport: httpx.BaseTransport | None = None,
    ) -> None:
        self._api_key = api_key
        self._url = base_url.rstrip("/") + COMPLETIONS_PATH
        self._model = model
        self._timeout_seconds = timeout_seconds
        self._transport = transport

    def generate(self, request: AiGenerationRequest) -> str:
        """POST one chat-completions call; return the assistant text."""
        messages: list[dict[str, str]] = [
            {"role": "system", "content": request.system_prompt},
        ]
        if request.context_block:
            messages.append({"role": "system", "content": request.context_block})
        for turn in request.messages:
            role = turn.role if turn.role in ("user", "assistant") else "user"
            messages.append({"role": role, "content": turn.content})
        payload: dict[str, object] = {
            "model": self._model,
            "messages": messages,
            "max_tokens": request.max_output_tokens,
        }
        headers = {"Authorization": "Bearer " + self._api_key}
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
    """Pull ``choices[0].message.content``; anything else is a bad response."""
    if not isinstance(body, dict):
        raise AiProviderBadResponse("The AI provider returned an unexpected body.")
    choices = body.get("choices")
    if not isinstance(choices, list) or not choices:
        raise AiProviderBadResponse("The AI provider returned no choices.")
    first = choices[0]
    if not isinstance(first, dict):
        raise AiProviderBadResponse("The AI provider returned an unexpected choice.")
    message = first.get("message")
    if not isinstance(message, dict):
        raise AiProviderBadResponse("The AI provider returned no message.")
    content = message.get("content")
    if not isinstance(content, str) or not content.strip():
        raise AiProviderBadResponse("The AI provider returned no text.")
    return content


assert isinstance(
    OpenAiCompatibleProvider(api_key="k", base_url="https://example.invalid", model="m"), AiProvider
)
_ = AiProviderMessage
