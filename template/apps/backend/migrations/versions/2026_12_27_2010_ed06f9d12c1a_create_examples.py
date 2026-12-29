"""create examples

Revision ID: ed06f9d12c1a
Revises: None
Create Date: 2026-12-27 20:10:30.338898
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "ed06f9d12c1a"
down_revision: str | Sequence[str] | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    """Upgrade schema."""
    op.create_table(
        "examples",
        sa.Column("id", sa.BigInteger(), sa.Identity(always=False), nullable=False),
        sa.Column("value", sa.Text(), nullable=False),
        sa.CheckConstraint("char_length(value) BETWEEN 1 AND 120", name=op.f("ck_examples_examples_value_length")),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_examples")),
    )


def downgrade() -> None:
    """Downgrade schema."""
    op.drop_table("examples")
