"""Persistence tests part 2: repositories, records, service, cascades."""

from datetime import UTC, datetime

import pytest
from sqlalchemy.exc import IntegrityError

from app.models.derived import Conversation
from app.models.health import HealthRecord
from app.repositories.device_repository import DeviceRepository
from app.repositories.health_record_repository import HealthRecordRepository
from app.repositories.health_source_repository import HealthSourceRepository
from app.repositories.sync_state_repository import SyncStateRepository
from app.repositories.user_repository import UserRepository
from app.services.health_record_service import HealthRecordService


def _now() -> datetime:
    return datetime.now(UTC)


def test_repository_queries_without_fastapi(db):
    users = UserRepository(db)
    users.create(email="q1@example.com")
    users.create(email="q2@example.com")
    db.commit()
    assert [u.email for u in users.list(limit=10)] == ["q1@example.com", "q2@example.com"]

    sources = HealthSourceRepository(db)
    manual = sources.get_or_create("manual", "Manual entry")
    assert sources.get_or_create("manual", "Manual entry").id == manual.id

    devices = DeviceRepository(db)
    user = users.get_by_email("q1@example.com")
    assert user is not None
    devices.create(user_id=user.id, source_id=manual.id, name="Phone", external_id="dev-1")
    assert len(devices.list_for_user(user.id)) == 1

    sync = SyncStateRepository(db)
    state = sync.upsert(user.id, manual.id, "cursor-1")
    assert sync.get(user.id, manual.id).cursor == "cursor-1"
    assert sync.upsert(user.id, manual.id, "cursor-2").id == state.id
    assert sync.get(user.id, manual.id).cursor == "cursor-2"


def test_health_record_persistence_and_queries(db):
    users = UserRepository(db)
    user = users.create(email="records@example.com")
    sources = HealthSourceRepository(db)
    manual = sources.get_or_create("manual", "Manual entry")
    devices = DeviceRepository(db)
    device = devices.create(user_id=user.id, source_id=manual.id, name="Watch")
    service = HealthRecordService(db)

    heart = service.log_measurement(
        user_id=user.id,
        metric_type="heart_rate",
        measured_at=_now(),
        value_num=72.0,
        unit="bpm",
        source_id=manual.id,
        device_id=device.id,
        source_record_id="hr-1",
    )
    pressure = service.log_measurement(
        user_id=user.id,
        metric_type="blood_pressure",
        measured_at=_now(),
        value_num=120.0,
        value_num_secondary=80.0,
        unit="mmHg",
        source_id=manual.id,
    )
    service.log_measurement(
        user_id=user.id,
        metric_type="weight",
        measured_at=_now(),
        value_num=70.5,
        unit="kg",
        extra={"scale": "home"},
    )
    db.commit()

    assert heart.id is not None and heart.created_at <= heart.updated_at
    assert pressure.value_num_secondary == 80.0

    history = service.history(user_id=user.id)
    assert [r.metric_type for r in history] == ["heart_rate", "blood_pressure", "weight"]
    assert service.history(user_id=user.id, metric_type="heart_rate")[0].unit == "bpm"

    records = HealthRecordRepository(db)
    stored = records.get(heart.id)
    assert stored is not None
    stored.value_num = 75.0
    db.commit()
    assert records.get(heart.id).value_num == 75.0
    records.delete(pressure)
    db.commit()
    assert records.get(pressure.id) is None


def test_health_record_dedup_uniqueness(db):
    users = UserRepository(db)
    user = users.create(email="dedup@example.com")
    sources = HealthSourceRepository(db)
    manual = sources.get_or_create("manual", "Manual entry")
    service = HealthRecordService(db)
    measured = _now()
    service.log_measurement(
        user_id=user.id,
        metric_type="glucose",
        measured_at=measured,
        value_num=5.5,
        source_id=manual.id,
        source_record_id="g-1",
    )
    db.flush()
    with pytest.raises(IntegrityError):
        service.log_measurement(
            user_id=user.id,
            metric_type="glucose",
            measured_at=measured,
            value_num=5.5,
            source_id=manual.id,
            source_record_id="g-1",
        )


def test_manual_metrics_need_no_schema_change():
    from app.schemas.health_record import MANUAL_METRICS

    assert set(MANUAL_METRICS) == {
        "heart_rate",
        "blood_pressure",
        "glucose",
        "weight",
        "spo2",
        "temperature",
        "steps",
        "sleep",
    }
    column = HealthRecord.__table__.c.metric_type
    assert str(column.type) == "VARCHAR(64)"


def test_cascade_delete_user_removes_records(db):
    users = UserRepository(db)
    user = users.create(email="cascade@example.com")
    service = HealthRecordService(db)
    service.log_measurement(user_id=user.id, metric_type="spo2", measured_at=_now(), value_num=98.0)
    db.add(Conversation(user_id=user.id, title="chat"))
    db.commit()
    assert db.query(HealthRecord).filter_by(user_id=user.id).count() == 1
    users.delete(user)
    db.commit()
    assert db.query(HealthRecord).filter_by(user_id=user.id).count() == 0
