"""a4 auth behavior columns

Revision ID: a41c9f3d5e67
Revises: d67dc254f790
Create Date: 2026-10-03 16:00:00.000000
"""

revision = 'a41c9f3d5e67'
down_revision = 'd67dc254f790'
branch_labels = None
depends_on = None

import sqlalchemy as sa
from alembic import op


def upgrade() -> None:
    # users: password hash + verification timestamp (Task A4).
    with op.batch_alter_table('users', schema=None) as batch_op:
        batch_op.add_column(sa.Column('verified_at', sa.DateTime(timezone=True), nullable=True))
        batch_op.add_column(sa.Column('password_hash', sa.String(length=256), nullable=True))

    # verification_codes: purpose + wrong-attempt counter (Task A4).
    with op.batch_alter_table('verification_codes', schema=None) as batch_op:
        batch_op.add_column(
            sa.Column('purpose', sa.String(length=32), nullable=False, server_default='signup')
        )
        batch_op.add_column(
            sa.Column('attempts', sa.Integer(), nullable=False, server_default='0')
        )
        batch_op.create_index(
            'ix_verification_codes_target_purpose', ['target', 'purpose'], unique=False
        )


def downgrade() -> None:
    with op.batch_alter_table('verification_codes', schema=None) as batch_op:
        batch_op.drop_index('ix_verification_codes_target_purpose')
        batch_op.drop_column('attempts')
        batch_op.drop_column('purpose')

    with op.batch_alter_table('users', schema=None) as batch_op:
        batch_op.drop_column('password_hash')
        batch_op.drop_column('verified_at')
