# 011. Planos gratuitos até o fim do MVP

- Situação: Aceita em parte
- Data: 29/12/2026

## Contexto

Não há receita nem outros usuários. O plano gratuito do Supabase pausa sem uso e não inclui backup. O do Render entra em repouso após 15 minutos.

## Decisão

Usar planos gratuitos até o fim do MVP, com exportação semanal do banco. O provedor da API ainda é uma proposta: o Render, a confirmar na etapa 3.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Plano pago desde o início | Resolve espera e backup, mas gera custo antes de o app provar utilidade. |
| Servidor próprio em casa | Sem mensalidade, mas exige manutenção, segurança e energia constantes. |

## Consequências

**Ganhos**
- Custo zero durante o desenvolvimento.

**Custos**
- Primeira abertura lenta.
- O backup depende de um processo próprio.

## Quando rever

Se a espera atrapalhar o uso diário ou se outra pessoa passar a usar o app.
