"""a7 sync batches and client record id

Revision ID: 72ffbe210b19
Revises: c73afa41d209
Create Date: 2026-10-03 17:17:05.921734
"""

revision = '72ffbe210b19'
down_revision = 'c73afa41d209'
branch_labels = None
depends_on = None

import sqlalchemy as sa
from alembic import op


def upgrade() -> None:
    # Task A7: batch-level idempotency + stored per-batch sync results.
    op.create_table(
        'sync_batches',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('user_id', sa.Integer(), nullable=False),
        sa.Column('source_id', sa.Integer(), nullable=True),
        sa.Column('client_id', sa.String(length=64), nullable=False),
        sa.Column('record_count', sa.Integer(), nullable=False),
        sa.Column('accepted', sa.Integer(), nullable=False),
        sa.Column('duplicates', sa.Integer(), nullable=False),
        sa.Column('rejected', sa.JSON(), nullable=False),
        sa.Column('failed', sa.JSON(), nullable=False),
        sa.Column('next_cursor', sa.String(length=255), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('(CURRENT_TIMESTAMP)'), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('(CURRENT_TIMESTAMP)'), nullable=False),
        sa.ForeignKeyConstraint(['source_id'], ['health_sources.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('user_id', 'client_id', name='uq_sync_batches_user_client'),
    )
    op.create_index('ix_sync_batches_user_id', 'sync_batches', ['user_id'], unique=False)
    # Task A7: a client_record_id is stored at most once per user (SQLite
    # treats NULLs as distinct, so single-record endpoint rows are unaffected).
    with op.batch_alter_table('health_records', schema=None) as batch_op:
        batch_op.add_column(sa.Column('client_record_id', sa.String(length=255), nullable=True))
    op.create_index(
        'uq_health_records_client_record_id',
        'health_records',
        ['user_id', 'client_record_id'],
        unique=True,
    )


def downgrade() -> None:
    op.drop_index('uq_health_records_client_record_id', table_name='health_records')
    with op.batch_alter_table('health_records', schema=None) as batch_op:
        batch_op.drop_column('client_record_id')
    op.drop_index('ix_sync_batches_user_id', table_name='sync_batches')
    op.drop_table('sync_batches')
