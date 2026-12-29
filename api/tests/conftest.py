"""Base dos testes: um banco temporário com as migrações reais e um emissor de tokens de mentira.

Os testes de banco precisam de um PostgreSQL local com superusuário, informado em PGHOST, PGPORT,
PGUSER e PGPASSWORD. Sem PGHOST, eles são pulados no computador e falham no GitHub Actions.
"""

import json
import os
import secrets
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from types import SimpleNamespace
from uuid import uuid4

import jwt
import psycopg
import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi.testclient import TestClient
from psycopg import sql

from app.core.config import REPO_DIR, Settings
from app.main import create_app

SUPABASE = REPO_DIR / "supabase"


@pytest.fixture(autouse=True)
def isolated_environment(monkeypatch):
    """Nenhum teste lê o .env verdadeiro."""
    monkeypatch.setitem(Settings.model_config, "env_file", None)


@pytest.fixture(scope="session")
def issuer():
    """Imita o Supabase Auth: assina tokens e publica a chave pública."""
    key = ec.generate_private_key(ec.SECP256R1())
    public = json.loads(jwt.algorithms.ECAlgorithm.to_jwk(key.public_key()))
    jwks = json.dumps({"keys": [{**public, "kid": "k1", "alg": "ES256", "use": "sig"}]}).encode()

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            self.send_response(200)
            self.end_headers()
            self.wfile.write(jwks)

        def log_message(self, *_):
            pass

    server = HTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}"

    def token(user_id, key=key, algorithm="ES256", kid="k1", **changes):
        claims = {
            "iss": f"{url}/auth/v1",
            "aud": "authenticated",
            "role": "authenticated",
            "sub": str(user_id),
            "exp": int(time.time()) + 600,
        }
        claims = {k: v for k, v in {**claims, **changes}.items() if v is not None}
        return jwt.encode(claims, key, algorithm=algorithm, headers={"kid": kid})

    yield SimpleNamespace(url=url, key=key, token=token)
    server.shutdown()


@pytest.fixture(scope="session")
def database():
    host = os.environ.get("PGHOST")
    if not host:
        if os.environ.get("CI"):
            pytest.fail("PGHOST não foi informado: os testes de banco são obrigatórios aqui")
        pytest.skip("sem PostgreSQL local: teste de banco executado só no GitHub Actions")
    if host not in ("localhost", "127.0.0.1"):
        pytest.fail("Recusado: os testes só rodam em um banco local")

    server = {
        "host": host,
        "port": int(os.environ.get("PGPORT", 5432)),
        "user": os.environ.get("PGUSER", "postgres"),
        "password": os.environ.get("PGPASSWORD", ""),
    }
    name, password, key = (
        f"sigo_teste_{secrets.token_hex(4)}",
        secrets.token_urlsafe(16),
        secrets.token_bytes(32),
    )
    with psycopg.connect(**server, dbname="postgres", autocommit=True) as root:
        root.execute(sql.SQL("create database {}").format(sql.Identifier(name)))
    admin = psycopg.connect(**server, dbname=name, autocommit=True)
    try:
        for file in [
            SUPABASE / "tests" / "apoio_local.sql",
            *sorted((SUPABASE / "migrations").glob("*.sql")),
        ]:
            admin.execute(file.read_text(encoding="utf-8"))
        admin.execute(sql.SQL("alter role pos_api password {}").format(sql.Literal(password)))
        admin.execute("insert into pos_private.context_keys (secret) values (%s)", [key])
        yield SimpleNamespace(admin=admin, server=server, name=name, password=password, key=key)
    finally:
        admin.close()
        with psycopg.connect(**server, dbname="postgres", autocommit=True) as root:
            root.execute(sql.SQL("drop database {} with (force)").format(sql.Identifier(name)))


@pytest.fixture
def make_settings(database, issuer):
    def make(**changes):
        values = {
            "db_host": database.server["host"],
            "db_port": database.server["port"],
            "db_name": database.name,
            "db_user": "pos_api",
            "db_password": database.password,
            "context_key": database.key.hex(),
            "supabase_url": issuer.url,
            "allowed_origins": "https://sigo.exemplo",
        }
        return Settings(**{**values, **changes})

    return make


@pytest.fixture
def app(make_settings):
    return create_app(make_settings())


@pytest.fixture
def client(app):
    with TestClient(app, raise_server_exceptions=False) as c:
        yield c


@pytest.fixture
def new_user(database, issuer):
    """Cria uma conta e devolve o identificador e o cabeçalho com o token."""
    created = []

    def create():
        user_id = uuid4()
        database.admin.execute("insert into auth.users (id) values (%s)", [user_id])
        created.append(user_id)
        return SimpleNamespace(id=user_id, headers={"Authorization": f"Bearer {issuer.token(user_id)}"})

    yield create
    database.admin.execute("delete from auth.users where id = any(%s)", [created])
