# 007. Edição somente com internet no MVP

- Situação: Aceita
- Data: 29/12/2026

## Contexto

Editar sem internet exige guardar mudanças e resolver conflitos entre aparelho e servidor.

## Decisão

Sem internet, o app mostra os últimos dados carregados e bloqueia a edição, com explicação.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Edição offline completa | Mudaria o app e a API e atrasaria todo o MVP. |
| Sem nenhum recurso offline | Mais simples, mas a agenda sumiria sem sinal. |

## Consequências

**Ganhos**
- Uma única versão verdadeira dos dados.
- Muito menos casos de erro.

**Custos**
- Não é possível registrar tarefas sem sinal.

## Quando rever

Se a falta de sinal impedir registros com frequência durante o uso real.
