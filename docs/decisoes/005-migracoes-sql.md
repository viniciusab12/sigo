# 005. Migrações em SQL versionado

- Situação: Aceita
- Data: 29/12/2026

## Contexto

O banco precisa evoluir sem perder dados, e as políticas RLS fazem parte da estrutura.

## Decisão

Escrever as migrações em arquivos SQL numerados, aplicados pela ferramenta de linha de comando do Supabase. O SQLAlchemy apenas representa as tabelas existentes.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Alembic | Gera migrações a partir do Python, mas não detecta políticas RLS, que teriam de ser escritas à mão. |
| Alterar pelo painel do Supabase | Rápido, mas sem histórico nem repetição em outro ambiente. |

## Consequências

**Ganhos**
- Uma só fonte para tabelas, restrições e políticas.
- Aprendizado direto de SQL.

**Custos**
- As tabelas são descritas duas vezes, em SQL e em Python.
- É preciso um teste que compare as duas.

## Quando rever

Se as diferenças entre SQL e Python causarem erros repetidos.
