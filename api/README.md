# API do SIGO

Fica entre o app e o banco. Confere quem está pedindo e faz cada consulta em nome dessa pessoa.

**Situação:** base pronta, com uma rota de perfil. Agenda, tarefas e universidade ainda não existem.

## Conteúdo

| Caminho | O que faz |
|---|---|
| `app/main.py` | Monta a API e faz a checagem do banco antes de atender |
| `app/core/config.py` | Lê e valida a configuração |
| `app/core/security.py` | Confere o token de login |
| `app/core/database.py` | Abre a transação, informa o usuário assinado e assume `pos_user` |
| `app/core/errors.py` | Formato único de erro |
| `app/core/request_log.py` | Uma linha de log por pedido, sem dados pessoais |
| `app/modules/profile/` | Rota `GET /v1/profile` |
| `scripts/measure_latency.py` | Mede a velocidade da API publicada, com poucos pedidos |
| `tests/` | Testes, com a mesma divisão |

## Uso no Windows, dentro da pasta `api`

```powershell
.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.venv\Scripts\python.exe -m pytest
.venv\Scripts\python.exe -m uvicorn app.main:create_app --factory --no-access-log
```

Com a API ligada, a documentação das rotas abre em http://127.0.0.1:8000/docs.

O arquivo `.env` guarda os segredos e é ignorado pelo Git. O modelo é `.env.example`.

## Versões das bibliotecas

`requirements.in` e `requirements-dev.in` listam o que o projeto escolheu. Os arquivos `.txt` são gerados a partir deles e fixam também as bibliotecas indiretas. Assim, o computador, o GitHub e o Render instalam o mesmo conjunto.

Para mudar uma versão, edite o `.in` e gere os dois arquivos:

```powershell
.venv\Scripts\python.exe -m pip install uv
.venv\Scripts\python.exe -m uv pip compile requirements.in --universal --python-version 3.15 --annotation-style line -o requirements.txt
.venv\Scripts\python.exe -m uv pip compile requirements-dev.in -c requirements.txt --universal --python-version 3.15 --annotation-style line -o requirements-dev.txt
```

Sem `--upgrade`, as versões que já estavam no arquivo são mantidas.

## Testes

Os testes de banco criam um PostgreSQL temporário com as migrações reais. Sem um servidor local, informado em `PGHOST`, eles são pulados no computador. No GitHub Actions eles são obrigatórios.
