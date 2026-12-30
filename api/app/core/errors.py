"""Formato único de erro, descrito em docs/comunicacao.md, seção 4."""

import logging
import traceback

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import OperationalError
from sqlalchemy.exc import TimeoutError as NoFreeConnection
from starlette.exceptions import HTTPException

log = logging.getLogger("sigo")


class AppError(Exception):
    """Erro esperado. O app decide o que fazer pelo code; message é o texto para a pessoa."""

    def __init__(self, status: int, code: str, message: str, details: list[dict] | None = None):
        super().__init__(code)
        self.status, self.code, self.message, self.details = status, code, message, details or []


class Unauthorized(AppError):
    def __init__(self):
        super().__init__(401, "invalid_token", "Sua sessão não é válida. Entre novamente.")


def error_response(request_id: str, error: AppError) -> JSONResponse:
    body = {"code": error.code, "message": error.message, "details": error.details, "request_id": request_id}
    headers = {"WWW-Authenticate": "Bearer"} if error.status == 401 else None
    return JSONResponse(body, status_code=error.status, headers=headers)


def unexpected_error(error: Exception) -> AppError:
    """Separa o que pode passar sozinho (503) de um defeito (500).

    OperationalError reúne as falhas de funcionamento do banco: fora do ar, conexão perdida, tempo esgotado
    e disputa entre transações. Dado recusado por uma regra é de outra classe e continua sendo 500.
    """
    if isinstance(error, OperationalError | NoFreeConnection):
        return AppError(
            503, "service_unavailable", "O servidor está indisponível no momento. Tente novamente."
        )
    return AppError(500, "internal_error", "Algo deu errado. Tente novamente.")


def log_exception(request_id: str, error: BaseException) -> None:
    """Registra o tipo e o caminho no código. A mensagem fica de fora: ela pode conter dados pessoais."""
    cause = getattr(error, "orig", None) or error
    frames = traceback.extract_tb(error.__traceback__)[-6:]
    where = " | ".join(f"{f.filename}:{f.lineno} {f.name}" for f in frames)
    log.error(
        "request_id=%s error=%s sqlstate=%s at=%s",
        request_id,
        type(cause).__name__,
        getattr(cause, "sqlstate", None),
        where,
    )


HTTP_ERRORS = {
    404: AppError(404, "not_found", "Não encontrado."),
    405: AppError(405, "method_not_allowed", "Operação não permitida neste endereço."),
}


def install_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(AppError)
    async def expected(request: Request, error: AppError):
        if error.status >= 500:
            log_exception(request.state.request_id, error.__cause__ or error)
        return error_response(request.state.request_id, error)

    @app.exception_handler(HTTPException)
    async def http(request: Request, error: HTTPException):
        known = HTTP_ERRORS.get(error.status_code)
        return error_response(
            request.state.request_id,
            known or AppError(error.status_code, "http_error", "Não foi possível atender ao pedido."),
        )

    @app.exception_handler(RequestValidationError)
    async def invalid(request: Request, error: RequestValidationError):
        # Devolve o campo e o motivo, nunca o valor enviado.
        details = [
            {"field": ".".join(str(p) for p in e["loc"][1:]), "reason": e["type"]} for e in error.errors()
        ]
        return error_response(
            request.state.request_id, AppError(422, "invalid_data", "Há dados inválidos no pedido.", details)
        )
