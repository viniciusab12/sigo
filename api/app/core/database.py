"""Única porta para o banco: toda consulta roda em nome de um usuário assinado pela API.

O procedimento está em docs/seguranca-banco.md, seções 4 e 5.
"""

import hashlib
import hmac
import time
from collections.abc import Iterator
from contextlib import contextmanager
from datetime import datetime
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import Depends, Request
from sqlalchemy import URL, DateTime, create_engine, text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.orm import DeclarativeBase, Session

from app.core.config import REPO_DIR, Settings
from app.core.security import CurrentUser

ROLE_CHECK = REPO_DIR / "supabase" / "checks" / "verificar_papel.sql"
CONTEXT_SECONDS = 60


class Base(DeclarativeBase):
    """Base das classes que representam as tabelas do esquema pos."""

    type_annotation_map = {datetime: DateTime(timezone=True)}


class UnsafeDatabase(RuntimeError):
    """O banco ou o papel da API não está protegido como deveria. A API não inicia."""


class Database:
    def __init__(self, settings: Settings):
        self._key = bytes.fromhex(settings.context_key.get_secret_value())
        tls = (
            {}
            if settings.db_is_local
            else {"sslmode": "verify-full", "sslrootcert": str(settings.db_ssl_root_cert)}
        )
        self.engine = create_engine(
            URL.create(
                "postgresql+psycopg",
                username=settings.db_user,
                password=settings.db_password.get_secret_value(),
                host=settings.db_host,
                port=settings.db_port,
                database=settings.db_name,
            ),
            pool_size=5,
            max_overflow=0,
            pool_timeout=15,
            pool_pre_ping=True,  # troca uma conexão que caiu enquanto estava parada
            pool_recycle=1800,
            hide_parameters=True,  # os valores das consultas não aparecem em erros
            connect_args={"connect_timeout": 15, **tls},
        )

    def _signed(self, user_id: UUID) -> str:
        base = f"{user_id}.{int(time.time()) + CONTEXT_SECONDS}"
        return f"{base}.{hmac.new(self._key, base.encode(), hashlib.sha256).hexdigest()}"

    @contextmanager
    def session_for(self, user_id: UUID) -> Iterator[Session]:
        """Abre a transação, informa o usuário e assume pos_user. Confirma no fim ou desfaz em caso de erro.

        O terceiro argumento de set_config, true, limita o efeito a esta transação.
        """
        with Session(self.engine) as session, session.begin():
            session.execute(
                text(
                    "select set_config('pos.context', :context, true), set_config('role', 'pos_user', true)"
                ),
                {"context": self._signed(user_id)},
            )
            yield session

    def check(self) -> None:
        """Impede o início se uma proteção estiver desligada ou se a chave for outra."""
        with self.engine.connect() as connection:
            problems = connection.exec_driver_sql(ROLE_CHECK.read_text(encoding="utf-8")).scalars().all()
        if problems:
            raise UnsafeDatabase("; ".join(problems))
        probe = uuid4()
        try:
            with self.session_for(probe) as session:
                recognized = session.scalar(text("select pos.current_user_id()"))
        except DBAPIError as error:
            if getattr(error.orig, "sqlstate", None) != "42501":
                raise
            recognized = None
        if recognized != probe:
            raise UnsafeDatabase("o banco recusou a assinatura: confira CONTEXT_KEY e o relógio do servidor")


def user_session(request: Request, user_id: CurrentUser) -> Iterator[Session]:
    with request.app.state.database.session_for(user_id) as session:
        yield session


# scope="function": a transação é confirmada antes de a resposta sair.
# Assim, a API nunca responde sucesso para algo que não foi gravado.
UserSession = Annotated[Session, Depends(user_session, scope="function")]
