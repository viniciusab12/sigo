import pytest
from pydantic import ValidationError

from app.core.config import Settings

VALID = {
    "db_host": "banco.exemplo",
    "db_user": "pos_api.ref",
    "db_password": "senha-muito-secreta",
    "context_key": "ab" * 32,
    "supabase_url": "https://ref.supabase.co/",
}


def test_valid_settings():
    settings = Settings(**VALID, allowed_origins="https://a.exemplo/, http://localhost:8081")
    assert settings.token_issuer == "https://ref.supabase.co/auth/v1"
    assert settings.origins == ["https://a.exemplo", "http://localhost:8081"]
    assert "senha-muito-secreta" not in repr(settings) and "abab" not in repr(settings)


@pytest.mark.parametrize("field", VALID)
def test_missing_value_stops_the_api(field, monkeypatch):
    monkeypatch.delenv(field.upper(), raising=False)
    with pytest.raises(ValidationError, match=field):
        Settings(**{k: v for k, v in VALID.items() if k != field})


@pytest.mark.parametrize(
    "change",
    [
        {"context_key": "ab" * 31},
        {"context_key": "não é hexadecimal"},
        {"db_password": " "},
        {"supabase_url": "http://ref.supabase.co"},
        {"supabase_url": "https://ref.supabase.co/auth/v1"},
        {"allowed_origins": "*"},
    ],
)
def test_invalid_value_is_refused_without_showing_secrets(change):
    with pytest.raises(ValidationError) as error:
        Settings(**{**VALID, **change})
    assert "senha-muito-secreta" not in str(error.value) and "abab" not in str(error.value)
