"""OTP delivery providers: one interface, dev implementations, prod seams.

``OTPDeliveryProvider`` is the only way verification codes leave the server.
Development implementations keep the code in memory so local tests and the
Swagger UI can read it; production email/SMS providers are *interfaces* —
they are implemented per deployment with the vendor of choice injected via
configuration (no vendor is hard-coded anywhere: ADR-0007).
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Protocol, runtime_checkable

from app.core.config import settings

EMAIL_CHANNEL = "email"
SMS_CHANNEL = "sms"


@runtime_checkable
class OTPDeliveryProvider(Protocol):
    """Send one verification code to one target (email address or phone)."""

    name: str

    def send(self, target: str, code: str) -> None:
        """Deliver ``code`` to ``target``; must never log the code."""


@dataclass
class SentOTP:
    """One captured delivery (development/test record)."""

    channel: str
    target: str
    code: str


@dataclass
class InMemoryOTPProvider:
    """Development provider: stores sent codes so tests can read them back."""

    name: str = "in-memory"
    sent: list[SentOTP] = field(default_factory=list)

    def send(self, target: str, code: str) -> None:
        self.sent.append(SentOTP(channel="", target=target, code=code))

    def last_code(self, target: str) -> str | None:
        """Most recent code sent to ``target`` (development helper)."""
        for message in reversed(self.sent):
            if message.target == target:
                return message.code
        return None

    def clear(self) -> None:
        self.sent.clear()


class EmailOTPProvider(Protocol):
    """Production interface: send a code by email (vendor injected)."""

    name: str

    def send(self, target: str, code: str) -> None: ...


class SMSOTPProvider(Protocol):
    """Production interface: send a code by SMS (vendor injected)."""

    name: str

    def send(self, target: str, code: str) -> None: ...


_email_dev = InMemoryOTPProvider(name="in-memory-email")
_sms_dev = InMemoryOTPProvider(name="in-memory-sms")

_DEV_PROVIDERS: dict[str, InMemoryOTPProvider] = {
    EMAIL_CHANNEL: _email_dev,
    SMS_CHANNEL: _sms_dev,
}


def get_otp_provider(channel: str) -> OTPDeliveryProvider:
    """Return the provider for ``email``/``sms``.

    Only the ``memory`` backend exists in this offline environment; a
    production deployment registers its configured Email/SMS provider here.
    """
    if settings.otp_delivery_backend != "memory":
        raise RuntimeError(f"unknown OTP delivery backend: {settings.otp_delivery_backend!r}")
    provider = _DEV_PROVIDERS.get(channel)
    if provider is None:
        raise RuntimeError(f"unknown OTP channel: {channel!r}")
    return provider


def clear_dev_providers() -> None:
    """Empty the in-memory capture buffers (test fixture)."""
    for provider in _DEV_PROVIDERS.values():
        provider.clear()
