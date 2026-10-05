"""Canonical SQLAlchemy domain models (Task A2).

Importing this package registers every model with ``Base.metadata`` so
Alembic autogenerate and ``Base.metadata.create_all`` see all tables.
"""

from app.models.derived import (  # noqa: F401
    ChatMessage,
    Conversation,
    Insight,
    ReadinessResult,
    Report,
)
from app.models.health import (  # noqa: F401
    Device,
    HealthProvenance,
    HealthRecord,
    HealthSource,
    SyncBatch,
    SyncState,
)
from app.models.user import (  # noqa: F401
    Identity,
    Session,
    User,
    UserProfile,
    VerificationCode,
)

__all__ = [
    "User",
    "UserProfile",
    "Identity",
    "Session",
    "VerificationCode",
    "HealthSource",
    "Device",
    "HealthRecord",
    "HealthProvenance",
    "SyncState",
    "SyncBatch",
    "Insight",
    "ReadinessResult",
    "Conversation",
    "ChatMessage",
    "Report",
]
