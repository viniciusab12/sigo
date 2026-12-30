"""Prepara o acesso da API ao banco de DESENVOLVIMENTO e testa a segurança nele.

O que faz:
1. gera a senha do papel pos_api e a chave que assina o usuário;
2. grava as duas no banco e em api/.env, que o Git ignora;
3. entra como pos_api e confere o papel, a assinatura e a ausência de acesso sem ela;
4. executa os testes de isolamento e de falsificação, que são desfeitos no final.

Nenhum segredo é mostrado na tela. Só a senha do banco é pedida, e ela não é guardada.

Se o banco já tiver contas, o script se recusa a rodar. Com --com-contas ele troca a senha e a chave
e pula os testes do item 4. Serve depois de restaurar uma cópia ou se um segredo vazar.
Antes de executar: supabase link, supabase db push e o certificado em supabase/prod-ca-2021.crt.
"""
import getpass
import hashlib
import hmac
import os
import pathlib
import secrets
import sys
import time
import uuid

import psycopg
from psycopg.conninfo import conninfo_to_dict

AQUI = pathlib.Path(__file__).resolve().parent
ENV = AQUI.parent / "api" / ".env"
CERTIFICADO = AQUI / "prod-ca-2021.crt"
POOLER = AQUI / ".temp" / "pooler-url"


def le(caminho):
    return caminho.read_text(encoding="utf-8")


def destino():
    """Endereço do pooler em modo de sessão, gravado pelo comando supabase link."""
    if not POOLER.exists():
        sys.exit("Falta ligar a pasta ao projeto: execute supabase link.")
    url = conninfo_to_dict(le(POOLER).strip())
    dados = {"host": url["host"], "port": 5432, "dbname": url.get("dbname", "postgres"), "connect_timeout": 15}
    if os.environ.get("SIGO_TESTE_LOCAL") == "1" and url["host"] == "127.0.0.1":
        return {**dados, "port": url["port"]}, ""  # só para testar este script
    if not CERTIFICADO.exists():
        sys.exit(f"Falta o certificado do Supabase em {CERTIFICADO}")
    return {**dados, "sslmode": "verify-full", "sslrootcert": str(CERTIFICADO)}, "." + url["user"].split(".", 1)[1]


def linhas_mantidas():
    """O que não é gerado aqui, como ALLOWED_ORIGINS, continua no arquivo quando os segredos são trocados."""
    if not ENV.exists():
        return []
    geradas = ("DB_HOST", "DB_PORT", "DB_NAME", "DB_USER", "DB_PASSWORD", "CONTEXT_KEY", "SUPABASE_URL")
    linhas = [linha.strip() for linha in le(ENV).splitlines()]
    return [x for x in linhas if "=" in x and not x.startswith("#") and x.split("=")[0].strip() not in geradas]


def grava_segredos(admin, base, sufixo):
    """A senha vai ao banco já cifrada. O arquivo só fica pronto se o banco aceitar tudo."""
    senha, chave = secrets.token_urlsafe(36), secrets.token_bytes(32)
    cifrada = admin.pgconn.encrypt_password(senha.encode(), b"pos_api", b"scram-sha-256").decode()
    ENV.parent.mkdir(exist_ok=True)
    provisorio = ENV.with_name(".env.novo")
    provisorio.write_text(
        "# Segredos da API no ambiente de desenvolvimento. Não versionar nem compartilhar.\n"
        f"DB_HOST={base['host']}\nDB_PORT={base['port']}\nDB_NAME={base['dbname']}\n"
        f"DB_USER=pos_api{sufixo}\nDB_PASSWORD={senha}\nCONTEXT_KEY={chave.hex()}\n"
        f"SUPABASE_URL=https://{sufixo.lstrip('.') or 'local'}.supabase.co\n"
        + "".join(f"{linha}\n" for linha in linhas_mantidas()),
        encoding="utf-8",
    )
    try:
        with admin.transaction():
            admin.execute(psycopg.sql.SQL("alter role pos_api password {}").format(psycopg.sql.Literal(cifrada)))
            admin.execute("delete from pos_private.context_keys")
            admin.execute("insert into pos_private.context_keys (secret) values (%s)", [chave])
    except BaseException:
        provisorio.unlink()
        raise
    provisorio.replace(ENV)
    return senha, chave


def entra_como_api(base, sufixo, senha):
    """O pooler pode levar alguns segundos para reconhecer a senha nova."""
    for tentativa in range(6):
        try:
            return psycopg.connect(**base, user="pos_api" + sufixo, password=senha, autocommit=True)
        except psycopg.OperationalError:
            if tentativa == 5:
                raise
            time.sleep(5)


def confere_api(api, chave):
    problemas = api.execute(le(AQUI / "checks" / "verificar_papel.sql")).fetchall()
    if problemas:
        sys.exit("FALHOU a verificação do papel: " + "; ".join(p[0] for p in problemas))
    print("ok  o papel pos_api não ignora as regras de acesso")

    try:
        api.execute("select 1 from pos.tasks")
        sys.exit("FALHOU: pos_api leu as tarefas sem assumir pos_user")
    except psycopg.errors.InsufficientPrivilege:
        print("ok  pos_api não lê nada diretamente")

    def usuario_reconhecido(chave_usada):
        base = f"{usuario}.{int(time.time()) + 60}"
        assinatura = hmac.new(chave_usada, base.encode(), hashlib.sha256).hexdigest()
        with api.transaction():
            api.execute("select set_config('pos.context', %s, true)", [f"{base}.{assinatura}"])
            api.execute("set local role pos_user")
            return api.execute("select pos.current_user_id()").fetchone()[0]

    usuario = uuid.uuid4()
    if usuario_reconhecido(chave) != usuario:
        sys.exit("FALHOU: o banco não reconheceu a assinatura")
    print("ok  o banco reconhece a assinatura da API")
    try:
        usuario_reconhecido(secrets.token_bytes(32))
        sys.exit("FALHOU: o banco aceitou uma assinatura falsa")
    except psycopg.errors.InsufficientPrivilege:
        print("ok  o banco recusa uma assinatura falsa")


def executa_testes(admin):
    """Cada arquivo abre uma transação e a desfaz. A permissão extra some junto."""
    for nome in ("isolamento", "falsificacao"):
        texto = le(AQUI / "tests" / f"{nome}.sql")
        inicio, fim = texto.index("begin;"), texto.rindex("rollback;")
        try:
            admin.execute("begin")
            admin.execute("grant pos_user to current_user with set true")
            admin.execute(texto[inicio + len("begin;"):fim])
        finally:
            admin.execute("rollback")
        print(f"ok  testes de {nome}")
    sobras = admin.execute(
        "select count(*) from auth.users where id in "
        "('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b')"
    ).fetchone()[0]
    if sobras:
        sys.exit("FALHOU: sobraram dados dos testes")
    print("ok  os testes não deixaram dados no banco")


def main():
    base, sufixo = destino()
    print(f"Banco: {base['host']} {sufixo.lstrip('.')}")
    if ENV.exists() and input("api/.env já existe. Digite TROCAR para gerar novos segredos: ").strip() != "TROCAR":
        sys.exit("Nada foi alterado.")
    senha_admin = getpass.getpass("Senha do banco (não aparece ao digitar): ")
    try:
        admin = psycopg.connect(**base, user="postgres" + sufixo, password=senha_admin, autocommit=True)
    except psycopg.OperationalError as erro:
        sys.exit(f"Não foi possível entrar no banco. Nada foi alterado.\n{erro}")
    with admin:
        contas = admin.execute("select count(*) from auth.users").fetchone()[0]
        if contas and "--com-contas" not in sys.argv:
            sys.exit(f"Recusado: o banco já tem {contas} conta(s). Para trocar os segredos assim mesmo, use --com-contas.")
        senha, chave = grava_segredos(admin, base, sufixo)
        print("ok  senha e chave gravadas no banco e em api/.env")
        with entra_como_api(base, sufixo, senha) as api:
            confere_api(api, chave)
        if contas:
            print("Testes de isolamento pulados: o banco já tem contas.")
            print("Atualize DB_PASSWORD e CONTEXT_KEY no servidor da API, com os valores novos de api/.env.")
        else:
            executa_testes(admin)
    print("Tudo certo.")


if __name__ == "__main__":
    main()
