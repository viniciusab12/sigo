# 015. Prazo de validade para dados no aparelho

- Situação: Aceita
- Data: 29/12/2026
- Complementa: 007

## Contexto

A decisão 007 mostra os últimos dados sem internet e bloqueia a edição.

## Problema

Sem prazo nem aviso, uma agenda antiga poderia ser lida como atual.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Sincronização offline | Continua desnecessária no MVP. |
| Não guardar dados | A agenda sumiria sem sinal. |
| Banco local no aparelho | Só se justifica com edição offline. |

## Decisão

Usar o cache do TanStack Query com cópia no aparelho. Atualizar após 5 minutos, avisar após 24 horas e apagar após 7 dias. Mostrar sempre a hora da última atualização quando os dados não forem do momento.

## Justificativa

Usa uma biblioteca que já está na stack e não cria outro banco para manter.

## Consequências

**Ganhos**
- O usuário sabe a idade do que está vendo.
- Pouco código próprio.

**Custos**
- Depois de 7 dias sem conexão, o app não mostra nada.
- Os prazos são estimativas e podem precisar de ajuste.

## Quando rever

Durante as duas semanas de uso real.
