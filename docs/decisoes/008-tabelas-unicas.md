# 008. Uma tabela para tarefas e uma para perfil

- Situação: Aceita
- Data: 29/12/2026

## Contexto

O plano original separava `tasks` de `project_tasks` e previa uma tabela `users` ao lado da conta do Supabase.

## Decisão

Usar só `tasks`, com `project_id` e `parent_task_id` opcionais. Usar `profiles` ligada à conta do Supabase Auth, sem copiar senha ou e-mail.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Tabelas separadas | O motor teria de juntar duas fontes, e cada regra seria escrita duas vezes. |
| Tabela `users` própria | Duplicaria dados que o Supabase já controla. |

## Consequências

**Ganhos**
- O motor trata qualquer tarefa do mesmo modo.
- Não há dados de conta divergentes.

**Custos**
- Algumas colunas ficam vazias em parte das tarefas.

## Quando rever

Se tarefas de projeto passarem a ter muitas regras próprias.
