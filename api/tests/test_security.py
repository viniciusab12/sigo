"""Só um token emitido pelo Supabase deste projeto, para este uso e ainda válido, é aceito."""

import base64
import hmac
import json
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from uuid import uuid4

import jwt
import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import ec

from app.core.errors import AppError
from app.core.security import TokenVerifier

USER = uuid4()


@pytest.fixture
def verifier(issuer):
    return TokenVerifier(f"{issuer.url}/auth/v1")


def test_valid_token(verifier, issuer):
    assert verifier.user_id(issuer.token(USER)) == USER


def tampered(issuer):
    head, body, signature = issuer.token(USER).split(".")
    claims = json.loads(base64.urlsafe_b64decode(body + "=="))
    claims["sub"] = str(uuid4())
    return ".".join(
        [head, base64.urlsafe_b64encode(json.dumps(claims).encode()).decode().rstrip("="), signature]
    )


def signed_with_public_key(issuer):
    """Ataque clássico: usa a chave pública, que todos conhecem, como se fosse uma senha."""
    pem = issuer.key.public_key().public_bytes(
        serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo
    )

    def b64(value):
        return base64.urlsafe_b64encode(value).decode().rstrip("=")

    claims = jwt.decode(issuer.token(USER), options={"verify_signature": False})
    text = f"{b64(json.dumps({'alg': 'HS256', 'kid': 'k1'}).encode())}.{b64(json.dumps(claims).encode())}"
    return f"{text}.{b64(hmac.digest(pem, text.encode(), 'sha256'))}"


REFUSED = {
    "texto qualquer": lambda i: "abc",
    "vazio": lambda i: "",
    "adulterado": tampered,
    "vencido": lambda i: i.token(USER, exp=int(time.time()) - 60),
    "sem validade": lambda i: i.token(USER, exp=None),
    "outro emissor": lambda i: i.token(USER, iss="https://outro.supabase.co/auth/v1"),
    "outro público": lambda i: i.token(USER, aud="outro"),
    "sem público": lambda i: i.token(USER, aud=None),
    "sem usuário": lambda i: i.token(USER, sub=None),
    "usuário inválido": lambda i: i.token("não-é-uuid"),
    "papel anônimo": lambda i: i.token(USER, role="anon"),
    "papel administrativo": lambda i: i.token(USER, role="service_role"),
    "outra chave": lambda i: i.token(USER, key=ec.generate_private_key(ec.SECP256R1())),
    "chave desconhecida": lambda i: i.token(USER, kid="k9"),
    "sem assinatura": lambda i: i.token(USER, key=None, algorithm="none"),
    "chave pública como senha": signed_with_public_key,
}


@pytest.mark.parametrize("name", REFUSED)
def test_refused_token(name, verifier, issuer):
    with pytest.raises(AppError) as error:
        verifier.user_id(REFUSED[name](issuer))
    assert error.value.status == 401


def test_login_service_down_is_not_a_logout(issuer):
    verifier = TokenVerifier("http://127.0.0.1:1/auth/v1")
    with pytest.raises(AppError) as error:
        verifier.user_id(issuer.token(USER))
    assert error.value.status == 503


HTML = b"<html>Em manuten\xc3\xa7\xc3\xa3o</html>"
BROKEN_ANSWERS = {
    "página no lugar das chaves": (200, HTML, None),
    "lista": (200, b"[]", None),
    "sem chaves": (200, b'{"keys": []}', None),
    "texto ilegível": (200, b"\xff\xfe\xfa", None),
    "resposta cortada": (200, b'{"keys": [', 500),
    "erro do servidor": (500, HTML, None),
}


@pytest.fixture
def broken_issuer(request):
    """Um serviço de login que responde, mas não entrega as chaves."""
    status, body, promised_length = BROKEN_ANSWERS[request.param]

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            self.send_response(status)
            self.send_header("Content-Length", str(promised_length or len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *_):
            pass

    server = HTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    yield f"http://127.0.0.1:{server.server_port}/auth/v1"
    server.shutdown()
    server.server_close()


@pytest.mark.parametrize("broken_issuer", BROKEN_ANSWERS, indirect=True)
def test_broken_answer_from_login_service_is_not_a_logout(broken_issuer, issuer):
    with pytest.raises(AppError) as error:
        TokenVerifier(broken_issuer).user_id(issuer.token(USER))
    assert (error.value.status, error.value.code) == (503, "auth_unavailable")


def test_unreadable_token_is_refused_even_with_login_service_down():
    with pytest.raises(AppError) as error:
        TokenVerifier("http://127.0.0.1:1/auth/v1").user_id("abc")
    assert error.value.status == 401
