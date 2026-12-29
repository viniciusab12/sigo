"""Formato de erro, log sem dados pessoais e acesso pelo navegador."""

import logging

import pytest
from pydantic import BaseModel
from sqlalchemy import text

from app.core.database import UserSession
from app.core.security import CurrentUser


def test_health_needs_no_login(client):
    assert client.get("/health").json() == {"status": "ok"}


def test_error_format(client):
    response = client.get("/v1/profile")
    body = response.json()
    assert response.status_code == 401
    assert set(body) == {"code", "message", "details", "request_id"}
    assert body["code"] == "invalid_token"
    assert body["request_id"] == response.headers["x-request-id"]


def test_unknown_address_and_method(client):
    assert client.get("/v1/nada").json()["code"] == "not_found"
    assert client.delete("/v1/profile").json()["code"] == "method_not_allowed"


def test_client_cannot_choose_the_request_id(client):
    response = client.get("/health", headers={"X-Request-ID": "forjado"})
    assert response.headers["x-request-id"] != "forjado"


class Body(BaseModel):
    minutes: int


def test_invalid_data_is_not_echoed(app, client):
    @app.post("/teste/dados")
    def route(body: Body):
        return body

    response = client.post("/teste/dados", json={"minutes": "consulta médica"})
    assert response.status_code == 422
    assert response.json()["details"] == [{"field": "minutes", "reason": "int_parsing"}]
    assert "médica" not in response.text


def database_failure(session, user_id):
    query = "insert into pos.tasks (user_id, title, duration_minutes) values (:u, 'consulta médica', -5)"
    session.execute(text(query), {"u": user_id})


def code_failure(session, user_id):
    raise ValueError(f"consulta médica de {user_id}")


@pytest.mark.parametrize("failure", [database_failure, code_failure])
def test_unexpected_failure_hides_details(failure, app, client, new_user, caplog):
    @app.get("/teste/falha/{title}")
    def route(title: str, session: UserSession, user_id: CurrentUser):
        failure(session, user_id)

    user = new_user()
    headers = {**user.headers, "Origin": "https://sigo.exemplo"}
    with caplog.at_level(logging.DEBUG):
        response = client.get("/teste/falha/particular?busca=segredo", headers=headers)
    assert response.status_code == 500
    assert response.json()["code"] == "internal_error"
    assert response.headers["access-control-allow-origin"] == "https://sigo.exemplo"

    # A biblioteca de teste registra o endereço por conta própria; aqui interessa só o log da API.
    log = "\n".join(r.getMessage() for r in caplog.records if r.name == "sigo")
    assert response.json()["request_id"] in log and "error=" in log
    assert "/teste/falha/{title}" in log
    for private in ("médica", "particular", "segredo", str(user.id), user.headers["Authorization"][7:]):
        assert private not in log and private not in response.text


def test_success_is_only_sent_after_saving(app, client, new_user, database):
    """Se a confirmação da transação falha, a resposta não pode ser de sucesso."""
    database.admin.execute(
        "create function pos.falha() returns trigger language plpgsql as "
        "$$ begin raise exception 'falha na confirmação'; end $$;"
        "create constraint trigger falha after insert on pos.tasks "
        "deferrable initially deferred for each row execute function pos.falha()"
    )

    @app.get("/teste/gravacao")
    def route(session: UserSession, user_id: CurrentUser):
        session.execute(text("insert into pos.tasks (user_id, title) values (:u, 't')"), {"u": user_id})
        return {"gravado": True}

    try:
        assert client.get("/teste/gravacao", headers=new_user().headers).status_code == 500
    finally:
        database.admin.execute("drop function pos.falha() cascade")


def test_only_the_app_address_is_allowed_in_the_browser(client):
    def preflight(origin):
        return client.options(
            "/v1/profile",
            headers={
                "Origin": origin,
                "Access-Control-Request-Method": "GET",
                "Access-Control-Request-Headers": "authorization",
            },
        )

    assert preflight("https://sigo.exemplo").headers["access-control-allow-origin"] == "https://sigo.exemplo"
    assert "access-control-allow-origin" not in preflight("https://outro.exemplo").headers
