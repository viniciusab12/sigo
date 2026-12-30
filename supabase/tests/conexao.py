"""Testes com conexões reais do papel pos_api: reaproveitamento, simultaneidade e checagem ao iniciar.

Uso: POS_ADMIN_URL e POS_API_URL apontam para o banco de teste local.
Os dados criados aqui são apagados no final.
"""
import hashlib
import hmac
import os
import pathlib
import secrets
import threading
import time
from contextlib import contextmanager

import psycopg

ADMIN = os.environ["POS_ADMIN_URL"]
API = os.environ["POS_API_URL"]
A = "00000000-0000-0000-0000-0000000000a1"
B = "00000000-0000-0000-0000-0000000000b1"
CHAVE = secrets.token_bytes(32)
CHECAGEM = (pathlib.Path(__file__).parent.parent / "checks" / "verificar_papel.sql").read_text(encoding="utf-8")

for url in (ADMIN, API):
    host = psycopg.conninfo.conninfo_to_dict(url).get("host", "")
    if host not in ("localhost", "127.0.0.1", "::1") and not str(host).startswith("/"):
        raise SystemExit("Recusado: estes testes só rodam em um banco local.")


def contexto(usuario, chave=CHAVE, segundos=60):
    """Assina o usuário. A API fará isso depois de verificar o token de login."""
    base = f"{usuario}.{int(time.time()) + segundos}"
    return f"{base}.{hmac.new(chave, base.encode(), hashlib.sha256).hexdigest()}"


@contextmanager
def transacao(conexao, usuario):
    """O mesmo procedimento que a API vai usar em cada requisição."""
    with conexao.transaction():
        conexao.execute("select set_config('pos.context', %s, true)", [contexto(usuario)])
        conexao.execute("set local role pos_user")
        yield conexao


def confere(teste, ok):
    if not ok:
        raise AssertionError(f"FALHOU: {teste}")
    print(f"ok  {teste}")


def recusa(teste, erro, funcao):
    try:
        funcao()
    except erro:
        print(f"ok  {teste}")
        return
    raise AssertionError(f"FALHOU: {teste}")


def em_paralelo(funcao, argumentos):
    resultados = [None] * len(argumentos)
    largada = threading.Barrier(len(argumentos))

    def executa(i, arg):
        with psycopg.connect(API, autocommit=True) as c:
            largada.wait()
            try:
                resultados[i] = funcao(c, arg)
            except Exception as e:  # o erro aparece na conferência
                resultados[i] = e

    fios = [threading.Thread(target=executa, args=(i, a)) for i, a in enumerate(argumentos)]
    [f.start() for f in fios]
    [f.join() for f in fios]
    return resultados


def titulos(c, usuario):
    with transacao(c, usuario):
        return [r[0] for r in c.execute("select title from pos.tasks").fetchall()]


def limpo(c):
    return c.execute("select current_user, coalesce(current_setting('pos.context', true), '')").fetchone() == ("pos_api", "")


admin = psycopg.connect(ADMIN, autocommit=True)
api = psycopg.connect(API, autocommit=True)
chave_id = admin.execute("insert into pos_private.context_keys (secret) values (%s) returning id", [CHAVE]).fetchone()[0]
try:
    admin.execute("insert into auth.users (id) values (%s), (%s)", [A, B])
    for u, t in ((A, "de A"), (B, "de B")):
        with transacao(api, u):
            api.execute("insert into pos.tasks (user_id, title) values (%s, %s)", [u, t])

    # Sem o procedimento, nada funciona
    recusa("pos_api não lê sem assumir pos_user", psycopg.errors.InsufficientPrivilege, lambda: api.execute("select 1 from pos.tasks"))
    recusa("pos_api não lê as contas", psycopg.errors.InsufficientPrivilege, lambda: api.execute("select 1 from auth.users"))
    recusa("pos_api não cria tabela em pos", psycopg.errors.InsufficientPrivilege, lambda: api.execute("create table pos.x (id int)"))

    # A mesma conexão atende A e B em sequência
    confere("conexão reaproveitada separa A e B", titulos(api, A) == ["de A"] and titulos(api, B) == ["de B"] and limpo(api))

    def com_erro():
        with transacao(api, A):
            api.execute("select 1/0")

    recusa("erro no meio da transação", psycopg.errors.DivisionByZero, com_erro)
    confere("depois do erro, a conexão está limpa", limpo(api) and titulos(api, B) == ["de B"])

    # Injeção de SQL: uma rota mal escrita, que monta a consulta com texto do usuário
    def busca_insegura(texto):
        with transacao(api, A):
            return api.execute("select title from pos.tasks where title like '" + texto + "'").fetchall()

    def busca_segura(texto):
        with transacao(api, A):
            return api.execute("select title from pos.tasks where title like %s", [texto]).fetchall()

    ataque = "x' union all select title from pos.tasks where (select set_config('{}', '{}', true)) is not null --"
    confere("injeção com o mecanismo antigo não troca o usuário", busca_insegura(ataque.format("pos.user_id", B)) == [("de A",)])
    recusa("injeção com contexto falso é bloqueada", psycopg.errors.InsufficientPrivilege,
           lambda: busca_insegura(ataque.format("pos.context", f"{B}.99999999999.{'0' * 64}")))
    confere("a mesma entrada como parâmetro é só texto", busca_segura(ataque.format("pos.context", B)) == [])

    def sai_do_papel():
        with transacao(api, A):
            api.execute("select set_config('role', 'none', true)")
            api.execute("select title from pos.tasks").fetchall()

    recusa("sair de pos_user tira o acesso às tabelas", psycopg.errors.InsufficientPrivilege, sai_do_papel)
    recusa("pos_api não lê a chave", psycopg.errors.InsufficientPrivilege, lambda: api.execute("select secret from pos_private.context_keys"))

    # Outra conexão da API não enxerga a assinatura na lista de atividades
    with psycopg.connect(API, autocommit=True) as outra, transacao(outra, B):
        outra.execute("select set_config('pos.context', %s, true)", [contexto(B)])
        visto = api.execute("select string_agg(query, ' ') from pg_stat_activity where pid = %s", [outra.info.backend_pid]).fetchone()[0]
    confere("a assinatura não aparece em pg_stat_activity", "set_config" in visto and B not in visto)

    # Troca de chave sem parar a API: as duas valem durante a troca
    nova = secrets.token_bytes(32)
    with api.transaction():
        nova_id = admin.execute("insert into pos_private.context_keys (secret) values (%s) returning id", [nova]).fetchone()[0]
        for k in (CHAVE, nova):
            api.execute("select set_config('pos.context', %s, true)", [contexto(A, k)])
            api.execute("set local role pos_user")
            confere("chave aceita durante a troca", len(api.execute("select 1 from pos.tasks").fetchall()) == 1)
    admin.execute("delete from pos_private.context_keys where id = %s", [nova_id])

    def chave_antiga():
        with api.transaction():
            api.execute("select set_config('pos.context', %s, true)", [contexto(A, nova)])
            api.execute("set local role pos_user")
            api.execute("select 1 from pos.tasks")

    recusa("chave removida deixa de valer", psycopg.errors.InsufficientPrivilege, chave_antiga)

    # Pedidos simultâneos
    esperado = [["de A"], ["de B"]] * 10
    confere("20 conexões simultâneas de A e B", em_paralelo(titulos, [A, B] * 10) == esperado)

    # Aprovação repetida: a trava faz o segundo pedido encontrar a proposta já executada
    with transacao(api, A):
        tarefa = api.execute("select id from pos.tasks").fetchone()[0]
        proposta = api.execute(
            "insert into pos.proposals (user_id, window_start, window_end) values (%s, now(), now() + interval '7 days') returning id", [A]
        ).fetchone()[0]
        api.execute(
            "insert into pos.proposal_items (user_id, proposal_id, title, task_id, starts_at, ends_at) "
            "values (%s, %s, 'de A', %s, now() + interval '1 day', now() + interval '1 day 1 hour')", [A, proposta, tarefa])

    def aprova(c, _):
        with transacao(c, A):
            situacao = c.execute("select status from pos.proposals where id = %s for update", [proposta]).fetchone()[0]
            if situacao != "pending":
                return "repetida"
            item, inicio, fim = c.execute("select id, starts_at, ends_at from pos.proposal_items where proposal_id = %s", [proposta]).fetchone()
            bloco = c.execute("insert into pos.planned_blocks (user_id, task_id) values (%s, %s) returning id", [A, tarefa]).fetchone()[0]
            c.execute("insert into pos.events (user_id, title, starts_at, ends_at, block_id) values (%s, 'de A', %s, %s, %s)", [A, inicio, fim, bloco])
            c.execute("update pos.proposal_items set accepted = true, block_id = %s where id = %s", [bloco, item])
            c.execute("update pos.proposals set status = 'executed', resolved_at = now() where id = %s", [proposta])
            return "executada"

    r = em_paralelo(aprova, range(8))
    n = admin.execute("select count(*) from pos.events where user_id = %s", [A]).fetchone()[0]
    confere("8 aprovações simultâneas criam 1 evento", sorted(map(str, r)) == ["executada"] + ["repetida"] * 7 and n == 1)

    # Incluir um item enquanto a proposta é executada, nas duas ordens: nunca sobra item em proposta decidida
    for primeiro in ("decide", "inclui"):
        with transacao(api, A):
            p2 = api.execute(
                "insert into pos.proposals (user_id, window_start, window_end) values (%s, now(), now() + interval '7 days') returning id", [A]
            ).fetchone()[0]

        def corrida(c, acao, p2=p2, primeiro=primeiro):
            time.sleep(0 if acao == primeiro else 0.15)
            try:
                with transacao(c, A):
                    if acao == "decide":
                        c.execute("select 1 from pos.proposals where id = %s for update", [p2])
                        vistos = c.execute("select count(*) from pos.proposal_items where proposal_id = %s", [p2]).fetchone()[0]
                        c.execute("update pos.proposals set status = 'executed', resolved_at = now() where id = %s", [p2])
                    else:
                        c.execute("insert into pos.proposal_items (user_id, proposal_id, title, starts_at, ends_at) "
                                  "values (%s, %s, 'x', now(), now() + interval '1 hour')", [A, p2])
                        vistos = "incluiu"
                    time.sleep(0.4)
                return vistos
            except psycopg.errors.CheckViolation:
                return "recusado"

        r = em_paralelo(corrida, ["decide", "inclui"])
        confere(f"decidir e incluir item ao mesmo tempo ({primeiro} primeiro)", r == ([0, "recusado"] if primeiro == "decide" else [1, "incluiu"]))

    # Falha no meio: nada fica gravado
    def aprova_com_falha():
        with transacao(api, B):
            t = api.execute("select id from pos.tasks").fetchone()[0]
            api.execute("insert into pos.planned_blocks (user_id, task_id) values (%s, %s)", [B, t])
            api.execute("select 1/0")

    recusa("falha provocada durante a gravação", psycopg.errors.DivisionByZero, aprova_com_falha)
    confere("nada ficou gravado", admin.execute("select count(*) from pos.planned_blocks where user_id = %s", [B]).fetchone()[0] == 0)

    # Soma de pontos: a trava na disciplina impede que dois cadastros passem juntos de 100
    with transacao(api, A):
        sem = api.execute("insert into pos.terms (user_id, name, starts_on, ends_on) values (%s, 's', '2027-03-01', '2027-07-01') returning id", [A]).fetchone()[0]
        disc = api.execute("insert into pos.subjects (user_id, term_id, name) values (%s, %s, 'd') returning id", [A, sem]).fetchone()[0]

    def cadastra(c, _):
        try:
            with transacao(c, A):
                c.execute("insert into pos.assessments (user_id, subject_id, title, due_at, max_points) values (%s, %s, 'p', now(), 60)", [A, disc])
                time.sleep(0.2)
            return "gravada"
        except psycopg.errors.CheckViolation:
            return "recusada"

    confere("dois cadastros de 60 pontos: só um entra", sorted(map(str, em_paralelo(cadastra, range(2)))) == ["gravada", "recusada"])

    # Excluir uma tarefa enquanto outro pedido planeja um bloco para ela, nas duas ordens
    for primeiro in ("exclui", "planeja"):
        with transacao(api, A):
            alvo = api.execute("insert into pos.tasks (user_id, title) values (%s, 'alvo') returning id", [A]).fetchone()[0]

        def disputa(c, acao):
            time.sleep(0 if acao == primeiro else 0.15)
            try:
                with transacao(c, A):
                    if acao == "exclui":
                        c.execute("update pos.tasks set deleted_at = now() where id = %s", [alvo])
                    else:
                        b = c.execute("insert into pos.planned_blocks (user_id, task_id) values (%s, %s) returning id", [A, alvo]).fetchone()[0]
                        c.execute("insert into pos.events (user_id, title, starts_at, ends_at, block_id) values (%s, 'b', now() + interval '1 day', now() + interval '25 hours', %s)", [A, b])
                    time.sleep(0.4)
                return "ok"
            except psycopg.errors.CheckViolation:
                return "recusado"

        r = em_paralelo(disputa, ["exclui", "planeja"])
        sobrou = admin.execute("select count(*) from pos.planned_blocks where task_id = %s", [alvo]).fetchone()[0]
        confere(f"excluir e planejar ao mesmo tempo ({primeiro} primeiro): não sobra bloco", sobrou == 0 and r == ["ok", "recusado" if primeiro == "exclui" else "ok"])

    # Dependências: o procedimento de docs/dependencias.md
    with transacao(api, A):
        t = [api.execute("insert into pos.tasks (user_id, title) values (%s, %s) returning id", [A, n]).fetchone()[0] for n in "ABC"]

    def cria_dependencia(c, par, trava=True):
        tarefa_id, depende_de = par
        with transacao(c, A):
            if trava:
                c.execute("select 1 from pos.profiles where user_id = %s for update", [A])
            grafo = {}
            for de, para in c.execute("select task_id, depends_on_id from pos.task_dependencies").fetchall():
                grafo.setdefault(de, []).append(para)
            fila, vistos = [[depende_de]], set()
            while fila:
                caminho = fila.pop(0)
                if caminho[-1] == tarefa_id:
                    nomes = dict(c.execute("select id, title from pos.tasks").fetchall())
                    return "ciclo: " + " > ".join(nomes[x] for x in [tarefa_id, *caminho])
                if caminho[-1] not in vistos:
                    vistos.add(caminho[-1])
                    fila += [[*caminho, p] for p in grafo.get(caminho[-1], [])]
            c.execute("insert into pos.task_dependencies (user_id, task_id, depends_on_id) values (%s, %s, %s)", [A, tarefa_id, depende_de])
            time.sleep(0.2)
            return "criada"

    admin.execute("insert into pos.profiles (user_id) values (%s)", [A])
    confere("A depende de B e B depende de C", [cria_dependencia(api, p) for p in ((t[0], t[1]), (t[1], t[2]))] == ["criada"] * 2)
    confere("C depender de A é recusado, com o caminho", cria_dependencia(api, (t[2], t[0])) == "ciclo: C > A > B > C")
    confere("a mesma ligação em outro sentido válido é aceita", cria_dependencia(api, (t[0], t[2])) == "criada")
    admin.execute("delete from pos.task_dependencies where user_id = %s", [A])
    r = em_paralelo(cria_dependencia, [(t[0], t[1]), (t[1], t[0])])
    confere("pedidos simultâneos opostos: só um entra", sorted(str(x)[:5] for x in r) == ["ciclo", "criad"])
    admin.execute("delete from pos.task_dependencies where user_id = %s", [A])
    r = em_paralelo(lambda c, p: cria_dependencia(c, p, trava=False), [(t[0], t[1]), (t[1], t[0])])
    confere("sem a trava, os dois entrariam e fechariam um ciclo", r == ["criada", "criada"])

    # Checagem ao iniciar
    confere("checagem aprova pos_api", api.execute(CHECAGEM).fetchall() == [])
    confere("checagem recusa o papel administrativo", len(admin.execute(CHECAGEM).fetchall()) > 0)
    admin.execute("create table pos.sem_protecao (id int)")
    problemas = api.execute(CHECAGEM).fetchall()
    admin.execute("drop table pos.sem_protecao")
    confere("checagem acusa tabela sem RLS", ("a tabela sem_protecao está sem RLS",) in problemas)

    certa = "(user_id = (select pos.current_user_id()))"
    for nome, estraga, conserta, trecho in (
        ("política permissiva a mais", "create policy x on pos.goals for select to pos_user using (true)", "drop policy x on pos.goals", "tem 2 políticas"),
        ("política com 'ou'", "alter policy owner_only on pos.goals using (user_id = (select pos.current_user_id()) or true)", f"alter policy owner_only on pos.goals using {certa}", "não limita"),
        ("gravação sem limite", "alter policy owner_only on pos.goals with check (true)", f"alter policy owner_only on pos.goals with check {certa}", "não limita"),
        ("política para todos os papéis", "alter policy owner_only on pos.goals to public", "alter policy owner_only on pos.goals to pos_user", "não limita"),
        ("acesso dado ao papel do Supabase", "grant select on pos.tasks to authenticated", "revoke all on pos.tasks from authenticated", "authenticated"),
        ("esquema aberto ao papel do Supabase", "grant usage on schema pos to authenticated", "revoke all on schema pos from authenticated", "authenticated"),
        ("acesso dado a todos", "grant select on pos.tasks to public", "revoke all on pos.tasks from public", "público"),
    ):
        admin.execute(estraga)
        problemas = [p[0] for p in api.execute(CHECAGEM).fetchall()]
        admin.execute(conserta)
        confere(f"checagem acusa {nome}", any(trecho in p for p in problemas))
    confere("depois das sabotagens, a checagem volta a aprovar", api.execute(CHECAGEM).fetchall() == [])

    # Limites de tempo da conexão da API
    limites = [api.execute(f"show {n}").fetchone()[0] for n in ("statement_timeout", "lock_timeout", "idle_in_transaction_session_timeout")]
    confere("a conexão da API tem limites de tempo", limites == ["10s", "5s", "30s"])
    with psycopg.connect(API, autocommit=True, options="-c statement_timeout=200") as curta:
        recusa("consulta longa é interrompida", psycopg.errors.QueryCanceled, lambda: curta.execute("select pg_sleep(2)"))
    print("Todos os testes de conexão passaram")
finally:
    admin.execute("delete from auth.users where id in (%s, %s)", [A, B])
    admin.execute("delete from pos_private.context_keys where id = %s", [chave_id])
