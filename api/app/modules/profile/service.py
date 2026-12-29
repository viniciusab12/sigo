from uuid import UUID

from psycopg.errors import ForeignKeyViolation
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.errors import Unauthorized
from app.modules.profile import repository
from app.modules.profile.models import Profile


def get_or_create(session: Session, user_id: UUID) -> Profile:
    """Devolve o perfil. No primeiro acesso, cria com os valores iniciais do banco."""
    profile = repository.find(session, user_id)
    if profile is None:
        try:
            repository.create_if_missing(session, user_id)
        except IntegrityError as error:
            # O token ainda vale, mas a conta foi apagada.
            if isinstance(error.orig, ForeignKeyViolation):
                raise Unauthorized() from error
            raise
        profile = repository.find(session, user_id)
    return profile
