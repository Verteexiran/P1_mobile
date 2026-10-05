"""a6 health source seed data

Revision ID: c73afa41d209
Revises: b52d0e4f6a78
Create Date: 2026-10-03 20:00:00.000000
"""

revision = 'c73afa41d209'
down_revision = 'b52d0e4f6a78'
branch_labels = None
depends_on = None

import sqlalchemy as sa
from alembic import op
from sqlalchemy.sql import column, table

# Task A6: canonical data origins. Keys are stable strings the mobile apps may
# hard-code — they are the vocabulary Health Connect (google_fit),
# HealthKit (apple_health), and manual entry speak in, but the backend never
# branches on a vendor: every row is just a source-agnostic key.
_KNOWN_SOURCES = (
    ("manual", "Manual entry"),
    ("apple_health", "Apple Health"),
    ("google_fit", "Google Fit"),
)


def upgrade() -> None:
    sources = table(
        "health_sources",
        column("key", sa.String(64)),
        column("display_name", sa.String(120)),
    )
    connection = op.get_bind()
    existing = {row[0] for row in connection.execute(sa.text("SELECT key FROM health_sources"))}
    op.bulk_insert(
        sources,
        [
            {"key": key, "display_name": name}
            for key, name in _KNOWN_SOURCES
            if key not in existing
        ],
    )


def downgrade() -> None:
    connection = op.get_bind()
    connection.execute(
        sa.text("DELETE FROM health_sources WHERE key IN ('manual', 'apple_health', 'google_fit')")
    )
