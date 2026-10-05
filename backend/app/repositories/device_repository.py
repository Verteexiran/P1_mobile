"""Device repository: CRUD plus ownership-scoped lookups."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.health import Device


class DeviceRepository:
    """CRUD + lookup helpers for devices."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def create(self, **fields) -> Device:
        """Create and flush a device row."""
        device = Device(**fields)
        self.db.add(device)
        self.db.flush()
        return device

    def list_for_user(self, user_id: int) -> list[Device]:
        """Return all devices owned by a user ordered by id."""
        stmt = select(Device).where(Device.user_id == user_id).order_by(Device.id)
        return list(self.db.scalars(stmt).all())

    def get_for_user(self, device_id: int, user_id: int) -> Device | None:
        """Return a device only when the caller owns it, else None."""
        return self.db.scalar(
            select(Device).where(Device.id == device_id, Device.user_id == user_id)
        )

    def get(self, device_id: int) -> Device | None:
        """Return a device by primary key or None."""
        return self.db.get(Device, device_id)
