"""Testes da cópia de segurança. Chamado por executar.sh, com o banco já preenchido por seed.sql."""
import copy
import json
import os
import pathlib
import shutil
import sys
import tempfile

import psycopg

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import copia as m  # noqa: E402

ADMIN = os.environ["POS_ADMIN_URL"]
SENHA = "senha de teste da cópia"
DIFICIL = "tab\t barra\\ linha\nnova \\. 🙂 \\N ''"

if psycopg.conninfo.conninfo_to_dict(ADMIN)["host"] not in ("localhost", "127.0.0.1", "::1"):
    raise SystemExit("Recusado: estes testes só rodam em um banco local.")


def confere(teste, ok):
    if not ok:
        raise AssertionError(f"FALHOU: {teste}")
    print(f"ok  {teste}")


def recusa(teste, trecho, funcao):
    try:
        funcao()
    except m.Falha as erro:
        confere(teste, trecho in str(erro))
        return
    raise AssertionError(f"FALHOU: {teste}")


def tabela(foto, nome):
    return next(t for t in foto["tabelas"] if t["nome"] == nome)


with psycopg.connect(ADMIN, autocommit=True) as c:
    # Contas parecidas com as do Supabase: enumeração, JSON, datas e coluna calculada.
    c.execute("create type auth.nivel as enum ('aal1', 'aal2')")
    c.execute("alter table auth.users add column nivel auth.nivel default 'aal2', add column dados jsonb default '{\"a\": [1]}', "
              "add column confirmada timestamptz default now(), add column vazio text default '', "
              "add column calculada timestamptz generated always as (confirmada) stored")
    c.execute("create table auth.identities (id uuid primary key, user_id uuid references auth.users, dados jsonb, "
              "email text generated always as (lower(dados ->> 'email')) stored)")
    c.execute("insert into auth.identities (id, user_id, dados) select gen_random_uuid(), id, '{\"email\": \"A@B.C\"}' from auth.users")
    c.execute("create table if not exists public.fora_da_copia (id int)")
    # Histórico que uma restauração comum recusaria: tarefa excluída com bloco e textos difíceis.
    c.execute("update pos.tasks set notes = %s", [DIFICIL]) if any(
        n == "notes" for n, _, _ in m.colunas(c, "pos", "tasks")) else c.execute("update pos.tasks set title = %s", [DIFICIL])
    c.execute("update pos.tasks set deleted_at = now() where id in (select task_id from pos.planned_blocks where task_id is not null)")
    foto = m.le_banco(c)
    linhas = sum(t["linhas"] for t in foto["tabelas"])
    confere(f"cópia com {len(foto['tabelas'])} tabelas e {linhas} linhas", len(foto["tabelas"]) == 15 and linhas > 20)
    confere("há bloco de tarefa excluída na cópia", c.execute(
        "select count(*) from pos.planned_blocks b join pos.tasks t on t.id = b.task_id where t.deleted_at is not null").fetchone()[0] > 0)
    texto = json.dumps(foto)
    confere("a chave de assinatura fica fora da cópia", "context_keys" not in texto and "pos_private" not in texto)
    recusa("restaurar sobre um banco com dados", "já tem dados", lambda: m.grava_banco(c, foto))

fechado = m.cifra(texto.encode(), SENHA)
confere("nada legível no arquivo", b"auth" not in fechado and b"tasks" not in fechado)
confere("abre com a senha certa", m.decifra(fechado, SENHA).decode() == texto)
confere("a mesma cópia nunca gera o mesmo arquivo", m.cifra(texto.encode(), SENHA) != fechado)
recusa("senha errada", "errada", lambda: m.decifra(fechado, SENHA + "x"))
for posicao, nome in ((-1, "fim"), (len(fechado) // 2, "meio"), (len(m.MARCA) + 2, "cabeçalho")):
    alterado = bytearray(fechado)
    alterado[posicao] ^= 1
    recusa(f"arquivo alterado no {nome}", "danificado", lambda a=bytes(alterado): m.decifra(a, SENHA))
recusa("arquivo cortado", "danificado", lambda: m.decifra(fechado[:-20], SENHA))
recusa("arquivo de outro tipo", "não é uma cópia", lambda: m.decifra(b"PK\x03\x04" + fechado, SENHA))

if not os.environ.get("SIGO_PG_DIR"):
    if os.environ.get("CI"):
        raise SystemExit("FALHOU: o ensaio de restauração é obrigatório aqui, e nenhum PostgreSQL foi encontrado")
    print("Ensaio pulado: nenhum PostgreSQL instalado foi encontrado.")
else:
    m.ensaia(foto)

    def ensaio_com(mudanca):
        ruim = copy.deepcopy(foto)
        mudanca(ruim)
        return lambda: m.ensaia(ruim)

    def sem_tarefas(f):
        tabela(f, "tasks").update(dados="", linhas=0)

    def sem_tabela(f):
        f["tabelas"].remove(tabela(f, "events"))

    def coluna_a_mais(f):
        tabela(f, "goals")["colunas"].append(["inventada", "text"])

    recusa("registros sem par são acusados", "sem par", ensaio_com(sem_tarefas))
    recusa("tabela que falta é acusada", "events", ensaio_com(sem_tabela))
    recusa("coluna desconhecida é acusada", "inventada", ensaio_com(coluna_a_mais))

    # Uma cópia feita hoje precisa voltar depois que o banco mudar. A mudança abaixo é a mais difícil:
    # tabela nova, e coluna obrigatória calculada a partir dos dados que já existiam.
    originais = sorted((m.AQUI / "migrations").glob("*.sql"))
    antiga = {**foto, "migracoes": [a.name.split("_")[0] for a in originais]}
    with tempfile.TemporaryDirectory() as nome:
        pasta = pathlib.Path(nome)
        for arquivo in originais:
            shutil.copy(arquivo, pasta)
        (pasta / "99990101000000_futura.sql").write_text(
            "create table pos.novidade (id int);"
            "alter table pos.tasks add column title_size int;"
            "update pos.tasks set title_size = length(title);"
            "alter table pos.tasks alter column title_size set not null;", encoding="utf-8")
        m.MIGRACOES = pasta
        with m.banco_temporario() as local, psycopg.connect(**local["acesso"], autocommit=True) as c:
            m.restaura_no_tempo(c, antiga)
            certas = c.execute("select count(*) from pos.tasks where title_size = length(title)").fetchone()[0]
            confere("cópia antiga volta, e a mudança seguinte alcança os dados dela",
                    certas == tabela(foto, "tasks")["linhas"] > 0 and "novidade" in m.tabelas_de_pos(c))
            recusa("restaurar em banco com outras migrações", "99990101000000", lambda: m.mesmas_migracoes(
                antiga["migracoes"] + ["99990101000000"], antiga["migracoes"]))
        m.MIGRACOES = m.AQUI / "migrations"
    futura = {**foto, "migracoes": [*antiga["migracoes"], "99990101000000"]}
    recusa("cópia mais nova que os arquivos da pasta", "git pull", lambda: m.ensaia(futura))
print("Todos os testes da cópia passaram")
