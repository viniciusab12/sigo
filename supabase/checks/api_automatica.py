"""Confere, com uma conta de verdade, que a API automática do Supabase não alcança os dados do SIGO.

Só tenta ler e gravar pelo caminho que deve estar fechado. Se tudo estiver certo, nada muda no banco.
O e-mail e a senha são digitados na hora. Nem eles nem o token são mostrados ou guardados.

Uso, na pasta principal: api\\.venv\\Scripts\\python.exe supabase\\checks\\api_automatica.py
"""
import getpass
import json
import pathlib
import sys
import urllib.error
import urllib.request

RAIZ = pathlib.Path(__file__).resolve().parents[2]


def valores(caminho):
    linhas = caminho.read_text(encoding="utf-8").splitlines() if caminho.exists() else []
    return dict(linha.split("=", 1) for linha in linhas if "=" in linha and not linha.startswith("#"))


def pede(url, corpo=None, metodo=None, **cabecalhos):
    dados = None if corpo is None else json.dumps(corpo).encode()
    pedido = urllib.request.Request(url, dados, {"Content-Type": "application/json", **cabecalhos}, method=metodo)
    try:
        with urllib.request.urlopen(pedido, timeout=90) as r:
            status, texto = r.status, r.read()
    except urllib.error.HTTPError as erro:
        status, texto = erro.code, erro.read()
    try:
        return status, json.loads(texto or b"null")
    except ValueError:
        return status, None


def main():
    app = {**valores(RAIZ / "mobile" / ".env"), **valores(RAIZ / "mobile" / ".env.production")}
    supabase = app["EXPO_PUBLIC_SUPABASE_URL"].strip()
    chave = app["EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY"].strip()
    api = app["EXPO_PUBLIC_API_URL"].strip()

    email = input("E-mail da conta do SIGO: ").strip()
    senha = getpass.getpass("Senha da conta do SIGO (não aparece ao digitar): ")
    status, sessao = pede(f"{supabase}/auth/v1/token?grant_type=password", {"email": email, "password": senha}, apikey=chave)
    if status != 200:
        sys.exit(f"Não foi possível entrar (código {status}). Confira o e-mail e a senha.")
    acesso = {"Authorization": f"Bearer {sessao['access_token']}"}
    usuario = sessao["user"]["id"]

    try:
        falhas = 0

        def confere(teste, ok, visto):
            nonlocal falhas
            falhas += not ok
            print(("ok  " if ok else "FALHOU  ") + teste + ("" if ok else f" (recebido: {visto})"))

        status, corpo = pede(f"{api}/v1/profile", **acesso)
        confere("com login, a API do SIGO entrega o perfil", status == 200, status)
        status, corpo = pede(f"{api}/v1/profile")
        confere("sem login, a API do SIGO recusa", status == 401, status)

        rest = f"{supabase}/rest/v1"
        for tabela in ("profiles", "tasks", "events"):
            status, corpo = pede(f"{rest}/{tabela}?select=*", apikey=chave, **acesso, **{"Accept-Profile": "pos"})
            codigo = corpo.get("code") if isinstance(corpo, dict) else None
            confere(f"API automática não lê pos.{tabela}", status >= 400 and codigo == "PGRST106", (status, codigo))
        status, corpo = pede(f"{rest}/tasks", {"user_id": usuario, "title": "não deve existir"}, apikey=chave, **acesso,
                             **{"Content-Profile": "pos"})
        codigo = corpo.get("code") if isinstance(corpo, dict) else None
        confere("API automática não grava em pos.tasks", status >= 400 and codigo == "PGRST106", (status, codigo))
        status, corpo = pede(f"{rest}/context_keys", apikey=chave, **acesso, **{"Accept-Profile": "pos_private"})
        codigo = corpo.get("code") if isinstance(corpo, dict) else None
        confere("API automática não lê a chave de assinatura", status >= 400 and codigo == "PGRST106", (status, codigo))
    finally:
        pede(f"{supabase}/auth/v1/logout?scope=local", metodo="POST", corpo={}, apikey=chave, **acesso)

    if falhas:
        sys.exit(f"{falhas} teste(s) falharam. Não cadastre dados reais.")
    print("Tudo certo.")


if __name__ == "__main__":
    main()
