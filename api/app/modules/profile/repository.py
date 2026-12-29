from uuid import UUID

from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session

from app.modules.profile.models import Profile


def find(session: Session, user_id: UUID) -> Profile | None:
    return session.get(Profile, user_id)


def create_if_missing(session: Session, user_id: UUID) -> None:
    """Dois primeiros acessos ao mesmo tempo criam um perfil só."""
    session.execute(insert(Profile).values(user_id=user_id).on_conflict_do_nothing())
