"""Uma linha de log por pedido, sem dados pessoais, e resposta padrão para falhas inesperadas."""

import logging
import time
import uuid

from starlette.types import ASGIApp, Message, Receive, Scope, Send

from app.core.errors import error_response, log_exception, unexpected_error

log = logging.getLogger("sigo")


class RequestLog:
    def __init__(self, app: ASGIApp):
        self.app = app

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            return await self.app(scope, receive, send)

        # O identificador é sempre criado aqui: um valor vindo de fora poderia forjar linhas no log.
        request_id = uuid.uuid4().hex[:12]
        scope.setdefault("state", {})["request_id"] = request_id
        status = 0
        start = time.perf_counter()

        async def send_with_id(message: Message) -> None:
            nonlocal status
            if message["type"] == "http.response.start":
                status = message["status"]
                message["headers"] = [*message.get("headers", []), (b"x-request-id", request_id.encode())]
            await send(message)

        try:
            await self.app(scope, receive, send_with_id)
        except Exception as error:
            log_exception(request_id, error)
            if status:  # a resposta já começou; não dá para trocá-la
                raise
            await error_response(request_id, unexpected_error(error))(scope, receive, send_with_id)
        finally:
            # Registra o modelo da rota (/v1/tasks/{id}), e não o endereço com valores.
            route = getattr(scope.get("route"), "path", "-")
            log.info(
                "request_id=%s method=%s route=%s status=%s ms=%.0f",
                request_id,
                scope["method"],
                route,
                status,
                (time.perf_counter() - start) * 1000,
            )
