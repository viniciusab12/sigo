from datetime import datetime, time
from uuid import UUID

from sqlalchemy import FetchedValue, SmallInteger
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


def from_db(*args):
    """Coluna cujo valor inicial é definido pelo banco."""
    return mapped_column(*args, server_default=FetchedValue())


class Profile(Base):
    __tablename__ = "profiles"
    __table_args__ = {"schema": "pos"}

    user_id: Mapped[UUID] = mapped_column(primary_key=True)
    timezone: Mapped[str] = from_db()
    sleep_start: Mapped[time] = from_db()
    sleep_end: Mapped[time] = from_db()
    daily_limit_minutes: Mapped[int] = from_db(SmallInteger)
    gap_minutes: Mapped[int] = from_db(SmallInteger)
    block_min_minutes: Mapped[int] = from_db(SmallInteger)
    block_max_minutes: Mapped[int] = from_db(SmallInteger)
    guaranteed_block: Mapped[bool] = from_db()
    weight_urgency: Mapped[int] = from_db(SmallInteger)
    weight_importance: Mapped[int] = from_db(SmallInteger)
    weight_goal: Mapped[int] = from_db(SmallInteger)
    weight_effort: Mapped[int] = from_db(SmallInteger)
    weight_delay: Mapped[int] = from_db(SmallInteger)
    created_at: Mapped[datetime] = from_db()
    updated_at: Mapped[datetime] = from_db()
