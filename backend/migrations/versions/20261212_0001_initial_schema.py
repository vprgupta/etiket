"""Initial RideSeat PostgreSQL + PostGIS schema

Revision ID: 20261212_0001
Revises:
Create Date: 2026-12-12 00:00:00
"""
from alembic import op
from app.core.database import Base
from app.models import entities  # noqa: F401

revision = "20261212_0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    bind = op.get_bind()
    if bind.dialect.name == "postgresql":
        op.execute("CREATE EXTENSION IF NOT EXISTS postgis;")
    Base.metadata.create_all(bind=bind)


def downgrade() -> None:
    bind = op.get_bind()
    Base.metadata.drop_all(bind=bind)
