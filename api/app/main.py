"""Ponto de partida da API do SIGO.

Para ligar no computador, dentro da pasta api:
    .venv\\Scripts\\python.exe -m uvicorn app.main:create_app --factory --no-access-log
"""

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import Settings, get_settings
from app.core.database import Database
from app.core.errors import install_error_handlers
from app.core.request_log import RequestLog
from app.core.security import TokenVerifier
from app.modules.profile.routes import router as profile_router


def configure_log() -> None:
    log = logging.getLogger("sigo")
    log.setLevel(logging.INFO)
    if not log.handlers:
        handler = logging.StreamHandler()
        handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(message)s"))
        log.addHandler(handler)


def create_app(settings: Settings | None = None) -> FastAPI:
    settings = settings or get_settings()
    configure_log()

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        app.state.tokens = TokenVerifier(settings.token_issuer)
        app.state.database = Database(settings)
        try:
            app.state.database.check()
            logging.getLogger("sigo").info("banco verificado: a API pode atender")
            yield
        finally:
            app.state.database.engine.dispose()

    app = FastAPI(title="SIGO", version="0.1.0", lifespan=lifespan)
    app.add_middleware(RequestLog)
    # Acrescentado por último para envolver os demais: até um erro 500 chega legível ao navegador.
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.origins,
        allow_methods=["GET", "POST", "PATCH", "DELETE"],
        allow_headers=["Authorization", "Content-Type"],
        expose_headers=["X-Request-ID"],
    )
    install_error_handlers(app)

    @app.get("/health", tags=["health"])
    def health() -> dict[str, str]:
        """Diz só que a API está no ar. Não consulta o banco."""
        return {"status": "ok"}

    app.include_router(profile_router)
    return app
