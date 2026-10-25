"""Fake AI provider: deterministic, offline, for tests and local smoke runs.

Always returns the same fixed reply regardless of the request, so endpoint
tests stay deterministic and never touch the network. The canned text is
deliberately free of digits so it always passes the numerical-truth
validator (no published number is quoted, none is invented).
"""

from __future__ import annotations

from app.services.ai_providers.base import AiGenerationRequest, AiProvider

FAKE_REPLY = (
    "\u067e\u0627\u0633\u062e \u0622\u0632\u0645\u0627\u06cc\u0634\u06cc: "
    "\u0627\u06cc\u0646 \u0645\u062a\u0646 \u0627\u0632 "
    "\u0633\u0631\u0648\u0631 \u0622\u0645\u062f\u0647 \u0627\u0633\u062a "
    "\u0648 \u0627\u0637\u0644\u0627\u0639\u0627\u062a \u0639\u0645\u0648\u0645\u06cc "
    "\u0627\u0633\u062a. \u0628\u0631\u0627\u06cc "
    "\u0646\u06af\u0631\u0627\u0646\u06cc\u200c\u0647\u0627\u06cc "
    "\u0633\u0644\u0627\u0645\u062a\u06cc "
    "\u0628\u0627 \u067e\u0632\u0634\u06a9 \u0645\u0634\u0648\u0631\u062a "
    "\u06a9\u0646\u06cc\u062f."
)


class FakeAiProvider:
    """Deterministic provider: the request is ignored, the reply is fixed."""

    kind = "fake"

    def generate(self, request: AiGenerationRequest) -> str:  # noqa: ARG002
        """Return the canned reply with no I/O and no randomness."""
        return FAKE_REPLY


assert isinstance(FakeAiProvider(), AiProvider)
