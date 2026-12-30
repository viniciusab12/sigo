"""Cópia de segurança do SIGO. O desenho está em docs/backup.md.

    criar                copia as contas e o esquema pos, cifra e confere o arquivo
    ensaiar ARQUIVO      restaura em um banco temporário deste computador e compara tudo
    restaurar ARQUIVO    restaura no projeto ligado, vazio e com as migrações do dia da cópia

Uso, na pasta principal: api\\.venv\\Scripts\\python.exe supabase\\copia.py criar

Os dados só são gravados cifrados. A exceção é o ensaio, que usa uma pasta temporária e a apaga no final.
"""
import argparse
import base64
import contextlib
import getpass
import hashlib
import io
import json
import os
import pathlib
import secrets
import socket
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
import zlib
from datetime import datetime, UTC

import psycopg
from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.scrypt import Scrypt
from psycopg import sql

AQUI = pathlib.Path(__file__).resolve().parent
PASTA = AQUI.parent / "backups"  # ignorada pelo Git
MIGRACOES = AQUI / "migrations"
MARCA = b"SIGO-COPIA-1\n"
MINIMO = 16

# PostgreSQL portátil, usado só no ensaio. A soma garante que o arquivo é o esperado.
PG_URL = "https://registry.npmjs.org/@embedded-postgres/windows-x64/-/windows-x64-17.12.0-beta.19.tgz"
PG_SHA512 = "BAbR0nRsyJZs/4wO7b5fyF3HsrhTevEo74zUr5nmFS+zX1s7MbrIOVSos0fGQoLNmpP1Ljj+Jik0B3JDz6xx9w=="


class Falha(Exception):
    """Problema explicado para a pessoa, sem detalhes técnicos."""


# ---------------------------------------------------------------- cifra


def chave(senha, sal):
    """Scrypt torna lenta cada tentativa de adivinhar a senha."""
    return Scrypt(salt=sal, length=32, n=2**17, r=8, p=1).derive(senha.encode())


def cifra(conteudo, senha):
    sal, vez = secrets.token_bytes(16), secrets.token_bytes(12)
    cabecalho = MARCA + sal + vez
    return cabecalho + AESGCM(chave(senha, sal)).encrypt(vez, zlib.compress(conteudo, 9), cabecalho)


def decifra(arquivo, senha):
    n = len(MARCA)
    if arquivo[:n] != MARCA:
        raise Falha("Este arquivo não é uma cópia do SIGO.")
    sal, vez = arquivo[n : n + 16], arquivo[n + 16 : n + 28]
    try:
        return zlib.decompress(AESGCM(chave(senha, sal)).decrypt(vez, arquivo[n + 28 :], arquivo[: n + 28]))
    except InvalidTag:
        raise Falha("Senha da cópia errada ou arquivo danificado.") from None


# ---------------------------------------------------------------- leitura


def formato_fixo(c):
    """Os mesmos valores geram sempre o mesmo texto, qualquer que seja o servidor."""
    c.execute("set local timezone = 'UTC'; set local datestyle = 'ISO, YMD'; set local intervalstyle = 'postgres'")
    c.execute("set local extra_float_digits = 1; set local bytea_output = 'hex'; set local statement_timeout = 0")


def colunas(c, esquema, tabela):
    """Colunas na ordem da tabela. As geradas ficam de fora, porque o banco as calcula."""
    return c.execute(
        "select a.attname, format_type(a.atttypid, a.atttypmod), t.typtype = 'e' "
        "from pg_attribute a join pg_type t on t.oid = a.atttypid "
        "where a.attrelid = to_regclass(format('%%I.%%I', %s::text, %s::text)) "
        "and a.attnum > 0 and not a.attisdropped and a.attgenerated = '' order by a.attnum",
        [esquema, tabela],
    ).fetchall()


def le_tabela(c, esquema, tabela, nomes):
    """Todas as linhas, em ordem fixa, no formato de texto do COPY."""
    lista = sql.SQL(", ").join(map(sql.Identifier, nomes))
    consulta = sql.SQL('copy (select {0} from {1} order by row({0})::text collate "C") to stdout').format(
        lista, sql.Identifier(esquema, tabela)
    )
    with c.cursor().copy(consulta) as copia:
        return b"".join(bytes(parte) for parte in copia).decode()


def tabelas_de_pos(c):
    return [r[0] for r in c.execute("select tablename from pg_tables where schemaname = 'pos' order by 1").fetchall()]


def migracoes_aplicadas(c):
    """Versões registradas pela ferramenta do Supabase. Um banco de teste não tem esse registro."""
    if not c.execute("select to_regclass('supabase_migrations.schema_migrations')").fetchone()[0]:
        return []
    return [r[0] for r in c.execute("select version from supabase_migrations.schema_migrations order by 1").fetchall()]


def le_banco(c):
    """Fotografia única: nada que mude durante a cópia deixa as tabelas em desacordo."""
    with c.transaction():
        c.execute("set transaction isolation level repeatable read, read only")
        formato_fixo(c)
        # Se uma regra de acesso fosse esconder linhas, o banco dá erro em vez de copiar pela metade.
        c.execute("set local row_security = off")
        tabelas = []
        for esquema, nome in [("auth", "users"), ("auth", "identities")] + [("pos", t) for t in tabelas_de_pos(c)]:
            cols = colunas(c, esquema, nome)
            if not cols:
                raise Falha(f"A tabela {esquema}.{nome} não existe.")
            dados = le_tabela(c, esquema, nome, [n for n, _, _ in cols])
            total = c.execute(sql.SQL("select count(*) from {}").format(sql.Identifier(esquema, nome))).fetchone()[0]
            if dados.count("\n") != total:
                raise Falha(f"Leitura incompleta de {esquema}.{nome}.")
            tabelas.append({
                "esquema": esquema, "nome": nome, "linhas": total, "dados": dados,
                "colunas": [[n, "text" if enum else tipo] for n, tipo, enum in cols],
            })
        migracoes = migracoes_aplicadas(c)
    return {"criada_em": datetime.now(UTC).isoformat(timespec="seconds"), "migracoes": migracoes, "tabelas": tabelas}


def mostra(copia):
    print(f"Cópia de {copia['criada_em']}, com {len(copia['migracoes'])} migrações")
    for t in copia["tabelas"]:
        print(f"  {t['esquema'] + '.' + t['nome']:<24}{t['linhas']:>7} linha(s)")


# ---------------------------------------------------------------- gravação no banco


def grava_banco(c, copia):
    """Tudo ou nada. Os gatilhos ficam desligados: eles recusariam o histórico de itens excluídos."""
    existentes = set(tabelas_de_pos(c))
    da_copia = {t["nome"] for t in copia["tabelas"] if t["esquema"] == "pos"}
    if existentes != da_copia:
        raise Falha("As tabelas do banco e da cópia são diferentes: " + ", ".join(sorted(existentes ^ da_copia)))
    for t in copia["tabelas"]:
        nome = sql.Identifier(t["esquema"], t["nome"])
        if c.execute(sql.SQL("select exists (select 1 from {})").format(nome)).fetchone()[0]:
            raise Falha(f"Recusado: a tabela {t['esquema']}.{t['nome']} já tem dados. O destino precisa estar vazio.")
        faltam = {n for n, _ in t["colunas"]} - {n for n, _, _ in colunas(c, t["esquema"], t["nome"])}
        if faltam:
            raise Falha(f"Faltam colunas em {t['esquema']}.{t['nome']}: {', '.join(sorted(faltam))}")

    with c.transaction():
        formato_fixo(c)
        c.execute("set local session_replication_role = replica")
        for t in copia["tabelas"]:
            lista = sql.SQL(", ").join(sql.Identifier(n) for n, _ in t["colunas"])
            comando = sql.SQL("copy {} ({}) from stdin").format(sql.Identifier(t["esquema"], t["nome"]), lista)
            with c.cursor().copy(comando) as entrada:
                entrada.write(t["dados"].encode())
        confere_ligacoes(c)
        # Relê tudo e compara com a cópia, valor por valor.
        for t in copia["tabelas"]:
            if le_tabela(c, t["esquema"], t["nome"], [n for n, _ in t["colunas"]]) != t["dados"]:
                raise Falha(f"{t['esquema']}.{t['nome']} ficou diferente da cópia.")


def confere_ligacoes(c):
    """Com os gatilhos desligados, o banco não confere as chaves estrangeiras. Aqui, cada uma é conferida."""
    ligacoes = c.execute(
        "select conname, conrelid::regclass::text, confrelid::regclass::text, "
        "array(select attname::text from unnest(conkey) with ordinality k(n, i) "
        "  join pg_attribute on attrelid = conrelid and attnum = n order by i), "
        "array(select attname::text from unnest(confkey) with ordinality k(n, i) "
        "  join pg_attribute on attrelid = confrelid and attnum = n order by i) "
        "from pg_constraint where contype = 'f' and connamespace = 'pos'::regnamespace"
    ).fetchall()
    if not ligacoes:
        raise Falha("Nenhuma ligação encontrada em pos.")
    for nome, filha, mae, de, para in ligacoes:
        pares = list(zip(de, para, strict=True))
        preenchidas = sql.SQL(" and ").join(sql.SQL("f.{} is not null").format(sql.Identifier(a)) for a, _ in pares)
        iguais = sql.SQL(" and ").join(
            sql.SQL("m.{} = f.{}").format(sql.Identifier(b), sql.Identifier(a)) for a, b in pares
        )
        # Os nomes das tabelas vêm do catálogo, já com as aspas necessárias.
        soltas = c.execute(sql.SQL("select count(*) from {} f where {} and not exists (select 1 from {} m where {})").format(
            sql.SQL(filha), preenchidas, sql.SQL(mae), iguais)).fetchone()[0]
        if soltas:
            raise Falha(f"{soltas} registro(s) sem par em {filha} ({nome}).")


# ---------------------------------------------------------------- ensaio


def baixa_postgres(pasta):
    pronto = os.environ.get("SIGO_PG_DIR")  # usado nos testes automáticos
    if pronto:
        return pathlib.Path(pronto)
    if sys.platform != "win32":
        raise Falha("O ensaio baixa o PostgreSQL só no Windows. Em outro sistema, informe SIGO_PG_DIR.")
    print("Baixando o PostgreSQL temporário (38 MB)...")
    with urllib.request.urlopen(PG_URL, timeout=300) as r:
        pacote = r.read()
    if base64.b64encode(hashlib.sha512(pacote).digest()).decode() != PG_SHA512:
        raise Falha("O PostgreSQL baixado não é o esperado. Nada foi executado.")
    with tarfile.open(fileobj=io.BytesIO(pacote)) as tar:
        tar.extractall(pasta / "pg", filter="data")
    return pasta / "pg" / "package" / "native"


@contextlib.contextmanager
def banco_temporario():
    """Liga um PostgreSQL só para este computador e apaga tudo no final."""
    with tempfile.TemporaryDirectory(prefix="sigo-ensaio-", ignore_cleanup_errors=True) as nome:
        pasta = pathlib.Path(nome)
        raiz = baixa_postgres(pasta)
        fim = ".exe" if sys.platform == "win32" else ""
        ambiente = {**os.environ, "LD_LIBRARY_PATH": str(raiz / "lib")} if not fim else None
        dados, senha = pasta / "dados", secrets.token_urlsafe(24)
        (pasta / "senha").write_text(senha, encoding="ascii")
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            porta = s.getsockname()[1]

        def roda(programa, *args):
            with open(pasta / "saida.txt", "ab") as saida:
                r = subprocess.run([str(raiz / "bin" / (programa + fim)), *args], stdin=subprocess.DEVNULL,
                                   stdout=saida, stderr=saida, env=ambiente)
            if r.returncode:
                texto = (pasta / "saida.txt").read_text(encoding="utf-8", errors="replace")
                raise Falha(f"O banco temporário não iniciou ({programa}).\n{texto[-1500:]}")

        roda("initdb", "-D", str(dados), "-U", "postgres", "-A", "scram-sha-256", "--pwfile", str(pasta / "senha"),
             "-E", "UTF8", "--locale=C")
        with open(dados / "postgresql.conf", "a", encoding="utf-8") as conf:
            conf.write(f"\nport = {porta}\nlisten_addresses = '127.0.0.1'\nunix_socket_directories = ''\nfsync = off\n")
        roda("pg_ctl", "-D", str(dados), "-l", str(pasta / "log.txt"), "-w", "-t", "60", "start")
        try:
            acesso = {"host": "127.0.0.1", "port": porta, "user": "postgres", "password": senha, "dbname": "postgres"}
            yield {"acesso": acesso, "pasta": pasta}
        finally:
            roda("pg_ctl", "-D", str(dados), "-m", "immediate", "-w", "stop")


def separa_migracoes(copia):
    """Arquivos que o banco já tinha quando a cópia foi feita e arquivos criados depois."""
    arquivos = sorted(MIGRACOES.glob("*.sql"))
    if not copia["migracoes"]:  # banco de teste
        return arquivos, []
    versao = {a: a.name.split("_")[0] for a in arquivos}
    faltam = sorted(set(copia["migracoes"]) - set(versao.values()))
    if faltam:
        raise Falha(f"A cópia é mais nova que esta pasta. Execute git pull. Faltam: {', '.join(faltam)}")
    da_epoca = [a for a in arquivos if versao[a] in copia["migracoes"]]
    return da_epoca, [a for a in arquivos if a not in da_epoca]


def aplica(c, arquivos):
    for arquivo in arquivos:
        c.execute(arquivo.read_text(encoding="utf-8"))


def restaura_no_tempo(c, copia):
    """Monta o banco como era no dia da cópia, põe os dados e só então aplica as mudanças seguintes.

    Assim, uma migração que transforma dados alcança também os que vieram da cópia.
    """
    da_epoca, seguintes = separa_migracoes(copia)
    prepara_ensaio(c, copia, da_epoca)
    print(f"ok  banco vazio criado com {len(da_epoca)} migrações")
    grava_banco(c, copia)
    print("ok  dados restaurados e iguais aos da cópia, valor por valor")
    print("ok  ligações entre as tabelas conferidas")
    if seguintes:
        aplica(c, seguintes)
        print(f"ok  {len(seguintes)} migração(ões) mais nova(s) que a cópia aplicada(s) sobre os dados")


def prepara_ensaio(c, copia, arquivos):
    """Cria o que o Supabase já traz pronto e aplica as migrações informadas."""
    c.execute((AQUI / "tests" / "apoio_local.sql").read_text(encoding="utf-8"))
    c.execute("drop table auth.users")
    for t in copia["tabelas"]:
        if t["esquema"] == "auth":
            campos = sql.SQL(", ").join(sql.SQL("{} {}").format(sql.Identifier(n), sql.SQL(tipo)) for n, tipo in t["colunas"])
            c.execute(sql.SQL("create table {} ({}, primary key (id))").format(sql.Identifier("auth", t["nome"]), campos))
    aplica(c, arquivos)


def ensaia(copia):
    with banco_temporario() as local, psycopg.connect(**local["acesso"], autocommit=True) as c:
        restaura_no_tempo(c, copia)
        for nome in ("isolamento", "falsificacao"):
            c.execute((AQUI / "tests" / f"{nome}.sql").read_text(encoding="utf-8"))
        print("ok  proteção entre usuários funcionando no banco restaurado")
    if local["pasta"].exists():
        raise Falha(f"O ensaio passou, mas a pasta temporária não foi apagada. Apague à mão: {local['pasta']}")
    print("ok  banco temporário apagado")


# ---------------------------------------------------------------- comandos


def conecta():
    from configurar_api import destino

    base, sufixo = destino()
    print(f"Banco: {base['host']} {sufixo.lstrip('.')}")
    senha = getpass.getpass("Senha do banco (não aparece ao digitar): ")
    try:
        return psycopg.connect(**base, user="postgres" + sufixo, password=senha, autocommit=True)
    except psycopg.OperationalError as erro:
        raise Falha(f"Não foi possível entrar no banco. Nada foi alterado.\n{erro}") from None


def cria():
    senha = getpass.getpass(f"Senha da cópia, com {MINIMO} caracteres ou mais: ")
    if len(senha) < MINIMO:
        raise Falha(f"A senha da cópia precisa ter {MINIMO} caracteres ou mais.")
    if getpass.getpass("Repita a senha da cópia: ") != senha:
        raise Falha("As senhas são diferentes. Nada foi feito.")
    with conecta() as c:
        copia = le_banco(c)
    if not copia["tabelas"][0]["linhas"]:
        raise Falha("O banco não tem nenhuma conta. Confira se é o projeto certo.")

    PASTA.mkdir(exist_ok=True)
    destino = PASTA / f"sigo-{datetime.now():%Y-%m-%d-%H%M%S}.sigo"
    provisorio = destino.with_suffix(".parcial")
    provisorio.write_bytes(cifra(json.dumps(copia, ensure_ascii=False).encode(), senha))
    # Só vale depois de aberta de novo a partir do disco.
    if json.loads(decifra(provisorio.read_bytes(), senha)) != copia:
        provisorio.unlink()
        raise Falha("O arquivo gravado não confere com o banco.")
    provisorio.replace(destino)
    mostra(copia)
    print(f"ok  cópia cifrada e conferida: {destino}")


def abre(caminho):
    if not caminho.is_file():
        raise Falha(f"Arquivo não encontrado: {caminho}")
    return json.loads(decifra(caminho.read_bytes(), getpass.getpass("Senha da cópia: ")))


def mesmas_migracoes(no_banco, na_copia):
    """O destino precisa estar como o banco estava no dia da cópia. As mudanças seguintes entram depois."""
    a_mais, a_menos = sorted(set(no_banco) - set(na_copia)), sorted(set(na_copia) - set(no_banco))
    if a_mais:
        raise Falha(f"O banco tem migrações mais novas que a cópia: {', '.join(a_mais)}. Veja docs/recuperacao.md, seção 4.")
    if a_menos:
        raise Falha(f"Faltam migrações no banco: {', '.join(a_menos)}. Execute supabase db push antes.")


def restaura(caminho):
    copia = abre(caminho)
    mostra(copia)
    with conecta() as c:
        mesmas_migracoes(migracoes_aplicadas(c), copia["migracoes"])
        if input("Digite RESTAURAR para gravar estes dados neste banco: ").strip() != "RESTAURAR":
            raise Falha("Nada foi alterado.")
        grava_banco(c, copia)
    print("ok  dados restaurados e conferidos. Agora execute configurar_api.py --com-contas.")


def main():
    sys.path.insert(0, str(AQUI))
    p = argparse.ArgumentParser(description="Cópia de segurança do SIGO")
    p.add_argument("comando", choices=["criar", "ensaiar", "restaurar"])
    p.add_argument("arquivo", nargs="?", type=pathlib.Path)
    a = p.parse_args()
    if (a.comando == "criar") == bool(a.arquivo):
        p.error("criar não recebe arquivo; ensaiar e restaurar precisam de um")
    try:
        if a.comando == "criar":
            cria()
        elif a.comando == "restaurar":
            restaura(a.arquivo)
        else:
            copia = abre(a.arquivo)
            mostra(copia)
            ensaia(copia)
        print("Tudo certo.")
    except Falha as erro:
        sys.exit(f"FALHOU: {erro}")
    except psycopg.Error as erro:
        sys.exit(f"FALHOU no banco: {erro.diag.message_primary or erro}")


if __name__ == "__main__":
    main()
