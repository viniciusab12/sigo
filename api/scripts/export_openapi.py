"""Grava em openapi.json a descrição das rotas. O app gera os tipos dele a partir desse arquivo.

Uso, dentro da pasta api: .venv\\Scripts\\python.exe -m scripts.export_openapi
"""

import json
from pathlib import Path

from app.core.config import Settings
from app.main import create_app

TARGET = Path(__file__).resolve().parents[1] / "openapi.json"


def describe() -> str:
    # Valores de mentira: descrever as rotas não acessa banco nem Supabase.
    settings = Settings(
        _env_file=None,
        db_host="localhost",
        db_user="x",
        db_password="x",  # noqa: S106
        context_key="00" * 32,
        supabase_url="https://exemplo.supabase.co",
    )
    return json.dumps(create_app(settings).openapi(), ensure_ascii=False, indent=2) + "\n"


if __name__ == "__main__":
    TARGET.write_text(describe(), encoding="utf-8", newline="\n")
