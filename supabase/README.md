# Banco de dados do SIGO

Estes arquivos criam a estrutura do banco e a proteção dos dados. Foram aplicados ao projeto de desenvolvimento em 29/12/2026.

## Conteúdo

| Caminho | O que faz |
|---|---|
| `migrations/..._base.sql` | Esquema `pos` e atualização automática de `updated_at` |
| `migrations/..._profile_goals.sql` | `profiles`, `goals` |
| `migrations/..._academic.sql` | `terms`, `subjects`, `assessments`, `absences` |
| `migrations/..._tasks.sql` | `tasks`, `task_dependencies` |
| `migrations/..._blocks_events.sql` | `planned_blocks`, `events`, `event_exceptions` |
| `migrations/..._proposals.sql` | `proposals`, `proposal_items` |
| `migrations/..._roles_policies.sql` | Papéis, privilégios e políticas RLS |
| `migrations/..._protect_history.sql` | Proteção do histórico e limites de tempo da API |
| `seed.sql` | Dados fictícios |
| `copia.py` | Cópia de segurança cifrada, ensaio e restauração |
| `checks/api_automatica.py` | Confere, com login, que a API automática do Supabase não alcança os dados |
| `checks/verificar_papel.sql` | Consulta que a API fará ao iniciar |
| `configurar_api.py` | Cria o `api/.env` com a senha da API e a chave, e testa a segurança no projeto de desenvolvimento |
| `prod-ca-2021.crt` | Certificado público do Supabase, usado para confirmar o servidor |
| `config.jsonc` | Registro da configuração do projeto. Vale o que está no painel; não usar `supabase config push` |
| `tests/executar.sh` | Executa todos os testes em um banco temporário |

## Regras

1. Depois de aplicada em produção, uma migração não é editada. Uma mudança é uma nova migração.
2. Toda tabela nova precisa de RLS, política, privilégios e dados em `tests/isolamento.sql`. Sem isso, os testes falham.
3. Toda ligação entre tabelas de `pos` inclui o `user_id`.
4. A senha do `pos_api` e a chave de assinatura nunca entram no repositório.

O processo completo está em `docs/migracoes.md`.

## Testes

| Arquivo | Confere |
|---|---|
| `estrutura.sql` | Restrições, ligações e exclusões |
| `isolamento.sql` | Acesso entre usuários em todas as tabelas |
| `historico.sql` | Tentativas de reescrever propostas decididas e blocos realizados |
| `falsificacao.sql` | Tentativas de se passar por outro usuário com SQL livre |
| `conexao.py` | Conexões reais, pedidos simultâneos e checagem ao iniciar |
| `massa.sql` | Isolamento com 20 pessoas e cerca de 21 mil linhas |
| `dados_ficticios.sql` | Coerência dos dados de `seed.sql` |
| `copia.py` | Cifra, cópia, ensaio de restauração e cópias adulteradas |

Para executar, é preciso um PostgreSQL local, versão 16 ou mais nova, e o pacote `psycopg` no Python:

```bash
pip install "psycopg[binary]"
PGHOST=localhost PGUSER=postgres PGPASSWORD=sua_senha bash supabase/tests/executar.sh
```

O script cria um banco temporário e o apaga no final. Ele se recusa a usar um servidor que não seja local, mas cria os papéis `pos_api` e `pos_user` nesse servidor e troca a senha do `pos_api`.

No Windows, estes testes rodam pelo GitHub Actions, a partir da tarefa 3.5. `apoio_local.sql` imita partes do Supabase e nunca deve ser executado nele.
