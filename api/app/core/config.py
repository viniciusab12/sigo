"""Configuração da API, lida das variáveis de ambiente ou de api/.env.

Se faltar um valor ou ele for inválido, a API não inicia.
"""

from functools import lru_cache
from pathlib import Path
from urllib.parse import urlsplit

from pydantic import SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

API_DIR = Path(__file__).resolve().parents[2]
REPO_DIR = API_DIR.parent
LOCAL_HOSTS = {"localhost", "127.0.0.1"}


class Settings(BaseSettings):
    # hide_input_in_errors: um erro de configuração não pode imprimir a senha.
    model_config = SettingsConfigDict(
        env_file=API_DIR / ".env", env_file_encoding="utf-8", extra="ignore", hide_input_in_errors=True
    )

    db_host: str
    db_port: int = 5432
    db_name: str = "postgres"
    db_user: str
    db_password: SecretStr
    db_ssl_root_cert: Path = REPO_DIR / "supabase" / "prod-ca-2021.crt"
    context_key: SecretStr
    supabase_url: str
    allowed_origins: str = ""

    @field_validator("db_host", "db_user", "db_password")
    @classmethod
    def not_empty(cls, value):
        text = value.get_secret_value() if isinstance(value, SecretStr) else value
        if not text.strip():
            raise ValueError("não pode ficar vazio")
        return value

    @field_validator("context_key")
    @classmethod
    def valid_key(cls, value: SecretStr) -> SecretStr:
        try:
            key = bytes.fromhex(value.get_secret_value())
        except ValueError:
            raise ValueError("precisa estar em hexadecimal") from None
        if len(key) < 32:
            raise ValueError("precisa ter pelo menos 32 bytes")
        return value

    @field_validator("supabase_url")
    @classmethod
    def valid_url(cls, value: str) -> str:
        parts = urlsplit(value)
        secure = parts.scheme == "https" or (parts.scheme == "http" and parts.hostname in LOCAL_HOSTS)
        if not secure or not parts.hostname or parts.path not in ("", "/"):
            raise ValueError("precisa ter o formato https://codigo-do-projeto.supabase.co")
        return value.rstrip("/")

    @model_validator(mode="after")
    def valid_origins(self):
        if "*" in self.allowed_origins:
            raise ValueError("ALLOWED_ORIGINS precisa listar os endereços; * não é aceito")
        return self

    @property
    def origins(self) -> list[str]:
        return [o.strip().rstrip("/") for o in self.allowed_origins.split(",") if o.strip()]

    @property
    def db_is_local(self) -> bool:
        return self.db_host in LOCAL_HOSTS

    @property
    def token_issuer(self) -> str:
        return f"{self.supabase_url}/auth/v1"


@lru_cache
def get_settings() -> Settings:
    return Settings()
