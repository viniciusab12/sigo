"""A API não inicia com uma proteção desligada, e a conexão nunca mistura usuários."""

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import String, inspect, text
from sqlalchemy.exc import ProgrammingError

from app.core.database import Base, Database, UnsafeDatabase
from app.main import create_app


def start(settings):
    with TestClient(create_app(settings)):
        pass


def test_starts_with_safe_database(make_settings):
    start(make_settings())


def test_refuses_admin_role(make_settings, database):
    admin = {"db_user": database.server["user"], "db_password": database.server["password"] or "x"}
    with pytest.raises(UnsafeDatabase, match="superusuário"):
        start(make_settings(**admin))


def test_refuses_wrong_key(make_settings):
    with pytest.raises(UnsafeDatabase, match="CONTEXT_KEY"):
        start(make_settings(context_key="ab" * 32))


def test_refuses_table_without_rls(make_settings, database):
    database.admin.execute("create table pos.sem_protecao (id int)")
    try:
        with pytest.raises(UnsafeDatabase, match="sem_protecao"):
            start(make_settings())
    finally:
        database.admin.execute("drop table pos.sem_protecao")


def test_same_connection_never_keeps_the_user(make_settings, new_user):
    db = Database(make_settings())
    a, b = new_user(), new_user()

    def seen(user):
        with db.session_for(user.id) as session:
            session.execute(text("insert into pos.tasks (user_id, title) values (:u, 't')"), {"u": user.id})
            return set(session.scalars(text("select user_id from pos.tasks")))

    try:
        assert seen(a) == {a.id}
        with pytest.raises(ZeroDivisionError), db.session_for(a.id):
            raise ZeroDivisionError
        assert seen(b) == {b.id}
        assert db.engine.pool.checkedin() == 1  # tudo passou pela mesma conexão
        with db.engine.connect() as raw:
            assert not raw.scalar(text("select current_setting('pos.context', true)"))
        with db.engine.connect() as raw, pytest.raises(ProgrammingError, match="permission denied"):
            raw.execute(text("select 1 from pos.tasks"))
    finally:
        db.engine.dispose()


def generic(column_type):
    """Tipo sem os detalhes do PostgreSQL. Texto com e sem limite conta como o mesmo tipo."""
    kind = column_type.as_generic()
    name = "String" if isinstance(kind, String) else type(kind).__name__
    return name, getattr(kind, "timezone", None)


def test_models_match_the_real_tables(database, make_settings):
    """As classes em Python e as migrações descrevem as mesmas colunas."""
    admin = make_settings(db_user=database.server["user"], db_password=database.server["password"] or "x")
    engine = Database(admin).engine
    try:
        for table in Base.metadata.tables.values():
            real = {c["name"]: c for c in inspect(engine).get_columns(table.name, schema=table.schema)}
            assert set(real) == set(table.columns.keys()), table.name
            for column in table.columns:
                expected, found = generic(column.type), generic(real[column.name]["type"])
                assert expected == found, f"{table.name}.{column.name}"
                assert column.nullable == real[column.name]["nullable"], f"{table.name}.{column.name}"
    finally:
        engine.dispose()
