"""a5 profile data columns

Revision ID: b52d0e4f6a78
Revises: a41c9f3d5e67
Create Date: 2026-10-03 18:00:00.000000
"""

revision = 'b52d0e4f6a78'
down_revision = 'a41c9f3d5e67'
branch_labels = None
depends_on = None

import sqlalchemy as sa
from alembic import op

# Task A5: demographics on user_profiles (value+unit pairs kept together so a
# unit can never be reinterpreted silently). All columns nullable — a profile
# is filled in gradually and older rows stay valid.
_COLUMNS = (
    sa.Column('age', sa.Integer(), nullable=True),
    sa.Column('gender', sa.String(length=16), nullable=True),
    sa.Column('height_value', sa.Float(), nullable=True),
    sa.Column('height_unit', sa.String(length=8), nullable=True),
    sa.Column('weight_value', sa.Float(), nullable=True),
    sa.Column('weight_unit', sa.String(length=8), nullable=True),
)


def upgrade() -> None:
    with op.batch_alter_table('user_profiles', schema=None) as batch_op:
        for column in _COLUMNS:
            batch_op.add_column(column)


def downgrade() -> None:
    with op.batch_alter_table('user_profiles', schema=None) as batch_op:
        for column in reversed(_COLUMNS):
            batch_op.drop_column(column.name)
