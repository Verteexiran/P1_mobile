"""a8 readiness snapshot metadata

Revision ID: a8b7c6d5e4f3
Revises: 72ffbe210b19
Create Date: 2026-10-04 12:00:00.000000
"""

revision = 'a8b7c6d5e4f3'
down_revision = '72ffbe210b19'
branch_labels = None
depends_on = None

import sqlalchemy as sa
from alembic import op


def upgrade() -> None:
    # Task A8: readiness snapshots become reproducible and idempotent.
    # `algorithm_version` records which calculation produced the row;
    # `fingerprint` is a content hash of the deterministic result, unique per
    # user, so recomputing identical data reuses the stored snapshot instead of
    # writing another one (SQLite treats NULLs as distinct, so rows written
    # before A8 remain valid).
    with op.batch_alter_table('readiness_results', schema=None) as batch_op:
        batch_op.add_column(sa.Column('algorithm_version', sa.String(length=32), nullable=True))
        batch_op.add_column(sa.Column('fingerprint', sa.String(length=64), nullable=True))
        batch_op.create_unique_constraint(
            'uq_readiness_results_user_fingerprint', ['user_id', 'fingerprint']
        )


def downgrade() -> None:
    with op.batch_alter_table('readiness_results', schema=None) as batch_op:
        batch_op.drop_constraint('uq_readiness_results_user_fingerprint', type_='unique')
        batch_op.drop_column('fingerprint')
        batch_op.drop_column('algorithm_version')
