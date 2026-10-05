"""User persistence helpers (testable without FastAPI)."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.user import User


class UserRepository:
    """CRUD + lookup helpers for the User aggregate root."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def create(self, **fields) -> User:
        """Create and flush a user row."""
        user = User(**fields)
        self.db.add(user)
        self.db.flush()
        return user

    def get(self, user_id: int) -> User | None:
        """Return a user by primary key or None."""
        return self.db.get(User, user_id)

    def get_by_email(self, email: str) -> User | None:
        """Return a user by unique email or None."""
        return self.db.scalar(select(User).where(User.email == email))

    def list(self, limit: int = 100) -> list[User]:
        """Return up to `limit` users ordered by id."""
        return list(self.db.scalars(select(User).order_by(User.id).limit(limit)).all())

    def delete(self, user: User) -> None:
        """Delete a user (cascades to profile/identities/sessions/devices)."""
        self.db.delete(user)
        self.db.flush()
