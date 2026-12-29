# 017. Papel próprio `pos_user` no lugar de `authenticated`

- Situação: Aceita
- Data: 29/12/2026
- Ajusta: 004 e 014

## Contexto

As decisões 004 e 014 previam que cada transação assumisse o papel `authenticated`, do Supabase.

## Problema

- A documentação do Supabase consultada não garante que o papel administrativo do projeto possa conceder `authenticated` a outro papel.
- Quem usa a API automática do Supabase com login também é `authenticated`. Se o esquema `pos` fosse exposto por engano, um usuário poderia gravar os próprios dados sem passar pelas regras do FastAPI.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Manter `authenticated` | Depende de uma permissão não confirmada e deixa a porta lateral a uma configuração de distância. |
| Dar os privilégios direto ao `pos_api` | Uma consulta fora do procedimento voltaria vazia em vez de dar erro. |

## Decisão

Criar o papel `pos_user`, sem login, e concedê-lo ao `pos_api`. Só ele tem acesso às tabelas. O usuário da transação é informado em `pos.user_id` e lido pela função `pos.current_user_id()`.

## Justificativa

O projeto controla os dois papéis do início ao fim. Os papéis do Supabase ficam sem acesso, mesmo com o esquema exposto. O banco também pode ser testado em um PostgreSQL comum.

## Consequências

**Ganhos**
- Duas barreiras contra o acesso pela API automática: esquema não exposto e papel sem privilégio.
- Nenhuma dependência das funções de login do Supabase.

**Custos**
- O app nunca poderá ler as tabelas direto pelo Supabase sem uma nova decisão.
- Recursos do Supabase que usam `authenticated`, como atualização em tempo real, não funcionam com `pos`.

## Quando rever

Se o projeto precisar de atualização em tempo real pelo Supabase.
