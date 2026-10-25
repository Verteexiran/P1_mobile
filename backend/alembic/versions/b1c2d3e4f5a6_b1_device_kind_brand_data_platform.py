"""b1 device kind, brand, data platform, status and last import

Revision ID: b1c2d3e4f5a6
Revises: a8b7c6d5e4f3
Create Date: 2026-10-25 12:00:00.000000
"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = 'b1c2d3e4f5a6'
down_revision = 'a8b7c6d5e4f3'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Task B1: extend the `devices` table with device kind, brand, platform,
    # data platform, model, status, connected_at and last_import_at.
    #
    # All new columns are nullable: existing rows keep NULL and the service
    # layer never assumes kind "phone" or status "active" for old rows.
    # Closed-set validation lives in the service/schema layer, not the DB.
    with op.batch_alter_table('devices', schema=None) as batch_op:
        batch_op.add_column(sa.Column('kind', sa.String(length=16), nullable=True))
        batch_op.add_column(sa.Column('brand', sa.String(length=16), nullable=True))
        batch_op.add_column(sa.Column('platform', sa.String(length=16), nullable=True))
        batch_op.add_column(sa.Column('data_platform', sa.String(length=32), nullable=True))
        batch_op.add_column(sa.Column('model', sa.String(length=120), nullable=True))
        batch_op.add_column(sa.Column('status', sa.String(length=16), nullable=True))
        batch_op.add_column(sa.Column('connected_at', sa.DateTime(timezone=True), nullable=True))
        batch_op.add_column(sa.Column('last_import_at', sa.DateTime(timezone=True), nullable=True))
        batch_op.create_index('ix_devices_kind_brand_data_platform', ['kind', 'brand', 'data_platform'])


def downgrade() -> None:
    with op.batch_alter_table('devices', schema=None) as batch_op:
        batch_op.drop_index('ix_devices_kind_brand_data_platform')
        batch_op.drop_column('last_import_at')
        batch_op.drop_column('connected_at')
        batch_op.drop_column('status')
        batch_op.drop_column('model')
        batch_op.drop_column('data_platform')
        batch_op.drop_column('platform')
        batch_op.drop_column('brand')
        batch_op.drop_column('kind')