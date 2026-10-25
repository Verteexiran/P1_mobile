"""Persistence tests part 1: tables, migration, user CRUD, constraints."""

import pytest
from sqlalchemy import inspect, text
from sqlalchemy.exc import IntegrityError

import app.models  # noqa: F401
from app.db.session import Base
from app.models.user import User
from app.repositories.user_repository import UserRepository


def test_metadata_has_all_tables():
    assert sorted(Base.metadata.tables.keys()) == [
        "chat_messages",
        "conversations",
        "devices",
        "health_provenance",
        "health_records",
        "health_sources",
        "identities",
        "insights",
        "readiness_results",
        "reports",
        "sessions",
        "sync_batches",
        "sync_states",
        "user_profiles",
        "users",
        "verification_codes",
    ]


def test_clean_sqlite_created_through_alembic_migration():
    import sqlite3

    connection = sqlite3.connect("testp1.db")
    try:
        rows = connection.execute("SELECT name FROM sqlite_master WHERE type='table'")
        tables = sorted(row[0] for row in rows)
        version = connection.execute("SELECT version_num FROM alembic_version").fetchone()[0]
        device_columns = {
            row[1] for row in connection.execute("PRAGMA table_info(devices)").fetchall()
        }
    finally:
        connection.close()
    assert "users" in tables
    assert "health_records" in tables
    assert version == "b1c2d3e4f5a6"  # Latest migration: device metadata fields
    assert {"kind", "brand", "platform", "data_platform", "last_import_at"} <= device_columns


def test_user_insert_update_delete(db):
    users = UserRepository(db)
    user = users.create(email="a2@example.com", display_name="A2")
    db.commit()
    assert user.id is not None
    assert user.created_at is not None
    assert user.updated_at is not None

    fetched = users.get_by_email("a2@example.com")
    assert fetched is not None and fetched.id == user.id

    fetched.display_name = "A2 Renamed"
    db.commit()
    assert users.get(user.id).display_name == "A2 Renamed"

    users.delete(fetched)
    db.commit()
    assert users.get(user.id) is None


def test_user_email_uniqueness(db):
    users = UserRepository(db)
    users.create(email="dup@example.com")
    db.flush()
    with pytest.raises(IntegrityError):
        users.create(email="dup@example.com")


def test_foreign_key_enforced(db):
    with pytest.raises(IntegrityError):
        db.execute(
            text(
                "INSERT INTO conversations (user_id, created_at, updated_at) "
                "VALUES (999999, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)"
            )
        )


def test_user_profile_one_to_one_uniqueness(db):
    from app.models.user import UserProfile

    users = UserRepository(db)
    user = users.create(email="profile@example.com")
    db.add(UserProfile(user_id=user.id, locale="en"))
    db.flush()
    db.add(UserProfile(user_id=user.id, locale="en"))
    with pytest.raises(IntegrityError):
        db.flush()


def test_identity_provider_uniqueness(db):
    from app.models.user import Identity

    users = UserRepository(db)
    user = users.create(email="identity@example.com")
    db.add(Identity(user_id=user.id, provider="google", provider_user_id="uid-1"))
    db.flush()
    db.add(Identity(user_id=user.id, provider="google", provider_user_id="uid-1"))
    with pytest.raises(IntegrityError):
        db.flush()


def test_timestamps_present(db):
    user = User(email="ts@example.com")
    db.add(user)
    db.flush()
    assert user.created_at is not None and user.updated_at is not None


def test_health_record_indexes_and_uniques(db):
    inspector = inspect(db.bind)
    indexes = {index["name"] for index in inspector.get_indexes("health_records")}
    assert {
        "ix_health_records_user_measured",
        "ix_health_records_user_metric_measured",
        "ix_health_records_device_id",
        "ix_health_records_source_id",
    } <= indexes
    uniques = {c["name"] for c in inspector.get_unique_constraints("health_records")}
    assert "uq_health_records_dedup" in uniques
