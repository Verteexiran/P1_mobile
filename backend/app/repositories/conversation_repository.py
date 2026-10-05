"""Conversation and chat-message persistence (Task A9).

Same layering as every other repository: plain SQLAlchemy, no FastAPI, no
business rules. The service decides what a turn is; this module only finds and
stores rows.

Every query is scoped by ``user_id`` (ADR-0002): a conversation id from another
account must be indistinguishable from one that does not exist.
"""

from datetime import datetime

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.derived import ChatMessage, Conversation


class ConversationRepository:
    """Lookup/creation helpers for conversation threads and their messages."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def create(self, user_id: int, title: str | None = None) -> Conversation:
        """Create and flush a thread (committed by the service)."""
        conversation = Conversation(user_id=user_id, title=title)
        self.db.add(conversation)
        self.db.flush()
        return conversation

    def get_for_user(self, conversation_id: int, user_id: int) -> Conversation | None:
        """Return the thread only when the caller owns it, else ``None``.

        Scoping by user is what makes a foreign conversation id a ``404`` rather
        than a data leak.
        """
        return self.db.scalar(
            select(Conversation).where(
                Conversation.id == conversation_id,
                Conversation.user_id == user_id,
            )
        )

    def add_message(self, conversation_id: int, role: str, content: str) -> ChatMessage:
        """Append one stored message to a thread."""
        message = ChatMessage(conversation_id=conversation_id, role=role, content=content)
        self.db.add(message)
        self.db.flush()
        return message

    def count_messages(self, conversation_id: int) -> int:
        """Messages currently stored in the thread (bounded by contract limit)."""
        return (
            self.db.scalar(
                select(func.count())
                .select_from(ChatMessage)
                .where(ChatMessage.conversation_id == conversation_id)
            )
            or 0
        )

    def count_messages_since(self, user_id: int, since: datetime) -> int:
        """Assistant replies the user stored since ``since`` (the daily AI quota).

        Only the assistant side counts: the quota is about how much AI output the
        account consumes, so the user's own messages never exhaust it. It spans
        all of the user's threads because the limit is per account.
        """
        return (
            self.db.scalar(
                select(func.count())
                .select_from(ChatMessage)
                .join(Conversation, Conversation.id == ChatMessage.conversation_id)
                .where(
                    Conversation.user_id == user_id,
                    ChatMessage.created_at >= since,
                    ChatMessage.role == "assistant",
                )
            )
            or 0
        )
