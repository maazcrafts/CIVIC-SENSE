"""Create complaint reporting records and private evidence metadata.

Revision ID: 20261207_0002
Revises: 20261204_0001
Create Date: 2026-12-07
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "20261207_0002"
down_revision = "20261204_0001"
branch_labels = None
depends_on = None

complaint_status = sa.Enum(
    "submitted", "under_review", "assigned", "in_progress",
    "resolved", "rejected", "reopened", name="complaintstatus",
)


def upgrade() -> None:
    complaint_status.create(op.get_bind(), checkfirst=True)
    op.create_table(
        "complaints",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True, nullable=False),
        sa.Column("tracking_code", sa.String(length=32), nullable=False),
        sa.Column("reporter_id", sa.String(length=128), nullable=False),
        sa.Column("title", sa.String(length=160), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("category", sa.String(length=64), nullable=False),
        sa.Column("priority", sa.String(length=16), server_default="medium", nullable=False),
        sa.Column("status", complaint_status, server_default="submitted", nullable=False),
        sa.Column("address", sa.String(length=500), nullable=False),
        sa.Column("landmark", sa.String(length=240), nullable=True),
        sa.Column("latitude", sa.Float(), nullable=False),
        sa.Column("longitude", sa.Float(), nullable=False),
        sa.Column("department", sa.String(length=160), nullable=False),
        sa.Column("photo_key", sa.String(length=80), nullable=True),
        sa.Column("photo_name", sa.String(length=180), nullable=True),
        sa.Column("photo_content_type", sa.String(length=64), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.UniqueConstraint("tracking_code", name="uq_complaints_tracking_code"),
    )
    op.create_index("ix_complaints_tracking_code", "complaints", ["tracking_code"], unique=True)
    op.create_index("ix_complaints_reporter_id", "complaints", ["reporter_id"])
    op.create_index("ix_complaints_category", "complaints", ["category"])
    op.create_index("ix_complaints_status", "complaints", ["status"])
    op.create_index("ix_complaints_reporter_created", "complaints", ["reporter_id", "created_at"])
    op.create_index("ix_complaints_category_status", "complaints", ["category", "status"])


def downgrade() -> None:
    op.drop_index("ix_complaints_category_status", table_name="complaints")
    op.drop_index("ix_complaints_reporter_created", table_name="complaints")
    op.drop_index("ix_complaints_status", table_name="complaints")
    op.drop_index("ix_complaints_category", table_name="complaints")
    op.drop_index("ix_complaints_reporter_id", table_name="complaints")
    op.drop_index("ix_complaints_tracking_code", table_name="complaints")
    op.drop_table("complaints")
    complaint_status.drop(op.get_bind(), checkfirst=True)
