"""In-process sliding-window rate limiter (login, signup, OTP verify/resend).

Single-process only — documented in docs/security/authentication.md §Rate
limiting as the development implementation; the class interface is the seam
where a shared store (e.g. Redis) is swapped in for multi-instance
production deployments.
"""

from __future__ import annotations

import math
import threading
import time
from collections import deque

from app.core.errors import ApiException


class RateLimiter:
    """Fixed-size sliding window of attempt timestamps per key."""

    def __init__(self, clock=time.monotonic) -> None:
        self._events: dict[str, deque[float]] = {}
        self._lock = threading.Lock()
        self.clock = clock  # injectable for tests

    def check(self, key: str, limit: int, window_seconds: float, message: str) -> None:
        """Record one attempt; raise 429 ``rate_limited`` when the key is over."""
        now = self.clock()
        with self._lock:
            events = self._events.setdefault(key, deque())
            cutoff = now - window_seconds
            while events and events[0] <= cutoff:
                events.popleft()
            if len(events) >= limit:
                retry_after = math.ceil(events[0] + window_seconds - now)
                raise ApiException(
                    429,
                    "rate_limited",
                    f"{message} Try again in {retry_after} seconds.",
                )
            events.append(now)

    def reset(self, key: str) -> None:
        """Forget one key (e.g. after a successful login)."""
        with self._lock:
            self._events.pop(key, None)

    def clear(self) -> None:
        """Drop all state (tests reset between cases)."""
        with self._lock:
            self._events.clear()


rate_limiter = RateLimiter()
