#!/usr/bin/env bash
# Cria um banco temporário, aplica as migrações, executa todos os testes e apaga o banco.
# Precisa de um PostgreSQL LOCAL, com um papel superusuário, e do pacote psycopg no Python.
# Uso: PGHOST=localhost PGUSER=postgres PGPASSWORD=... bash supabase/tests/executar.sh
set -euo pipefail
cd "$(dirname "$0")/.."

export PGHOST="${PGHOST:-localhost}" PGPORT="${PGPORT:-5432}" PGUSER="${PGUSER:-postgres}"
case "$PGHOST" in localhost | 127.0.0.1 | ::1 | /*) ;; *) echo "Recusado: use só um banco local." >&2; exit 1 ;; esac

BANCO="pos_teste_$$"
SENHA="teste_$$_$RANDOM"
sql() { psql -X -q -t -A -v ON_ERROR_STOP=1 -d "$BANCO" "$@"; }
trap 'dropdb --if-exists --force "$BANCO"' EXIT

createdb "$BANCO"
sql -f tests/apoio_local.sql
for arquivo in migrations/*.sql; do sql -f "$arquivo"; done
echo "Migrações aplicadas: $(ls migrations/*.sql | wc -l)"

sql -f tests/estrutura.sql | grep -v '^$'
sql -f tests/isolamento.sql | grep -v '^$'
sql -f tests/historico.sql | grep Todos
sql -f tests/falsificacao.sql | grep Todos
sql -c "alter role pos_api password '$SENHA'"
POS_ADMIN_URL="host=$PGHOST port=$PGPORT dbname=$BANCO user=$PGUSER password=${PGPASSWORD:-}" \
POS_API_URL="host=$PGHOST port=$PGPORT dbname=$BANCO user=pos_api password=$SENHA" \
  "${PYTHON:-python3}" tests/conexao.py
sql -f seed.sql
sql -f tests/dados_ficticios.sql
sql -f tests/massa.sql

# O ensaio de restauração liga outro PostgreSQL, com os programas instalados neste computador.
if [ -z "${SIGO_PG_DIR:-}" ]; then
  SIGO_PG_DIR="$(ls -d /usr/lib/postgresql/*/ 2>/dev/null | sort -V | tail -1 || true)"
fi
SIGO_PG_DIR="${SIGO_PG_DIR%/}" \
POS_ADMIN_URL="host=$PGHOST port=$PGPORT dbname=$BANCO user=$PGUSER password=${PGPASSWORD:-}" \
  "${PYTHON:-python3}" tests/copia.py
echo "Tudo certo."
