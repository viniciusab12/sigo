from scripts.export_openapi import TARGET, describe


def test_openapi_file_is_up_to_date():
    """Se falhar: python -m scripts.export_openapi e, na pasta mobile, npm run types."""
    assert TARGET.read_text(encoding="utf-8") == describe()
