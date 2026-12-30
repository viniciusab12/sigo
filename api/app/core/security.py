"""Confere o token de login emitido pelo Supabase Auth.

A API busca só a chave pública. Ela consegue conferir um token, mas não criar um.
"""

from typing import Annotated
from uuid import UUID

import jwt
from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.errors import AppError, Unauthorized

# Lista fechada: aceitar o algoritmo que o token pede permitiria forjar a assinatura.
ALGORITHMS = ["ES256", "RS256"]


class PublicKeys(jwt.PyJWKClient):
    """Busca as chaves públicas. Qualquer falha nessa busca é do serviço de login, nunca do token.

    Não dá para saber se o token é válido. Um 401 tiraria a pessoa da conta sem motivo.
    """

    def fetch_data(self):
        try:
            return super().fetch_data()
        except (jwt.PyJWTError, ValueError, OSError) as error:
            raise AppError(503, "auth_unavailable", "O login está indisponível. Tente novamente.") from error


class TokenVerifier:
    def __init__(self, issuer: str):
        self.issuer = issuer
        self.keys = PublicKeys(f"{issuer}/.well-known/jwks.json", timeout=10)

    def user_id(self, token: str) -> UUID:
        try:
            key = self.keys.get_signing_key_from_jwt(token)
            claims = jwt.decode(
                token,
                key,
                algorithms=ALGORITHMS,
                issuer=self.issuer,
                audience="authenticated",
                leeway=10,
                options={"require": ["exp", "sub", "iss", "aud"]},
            )
            if claims.get("role") != "authenticated":
                raise Unauthorized()
            return UUID(claims["sub"])
        except (jwt.PyJWTError, ValueError) as error:
            raise Unauthorized() from error


bearer = HTTPBearer(auto_error=False)


def current_user(
    request: Request, credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)]
) -> UUID:
    if credentials is None:
        raise Unauthorized()
    return request.app.state.tokens.user_id(credentials.credentials)


CurrentUser = Annotated[UUID, Depends(current_user)]
