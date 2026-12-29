# 021. O banco garante as regras de histórico e de soma

- Situação: Aceita, no pedido do autor para corrigir as falhas restantes
- Data: 29/12/2026
- Ajusta: 020

## Contexto

Depois da revisão da etapa 2, algumas regras ainda dependiam só de a API não errar.

## Problema

Um erro na API poderia apagar um bloco realizado, reabrir uma proposta decidida, planejar uma tarefa excluída, passar de 100 pontos em uma disciplina ou gravar uma justificativa sem sentido.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Deixar tudo na API | Uma rota nova poderia esquecer a regra. |
| Levar todas as regras ao banco | Conflitos, repetições e o motor ficariam difíceis de testar e explicar. |

## Decisão

Vai para o banco a regra que protege o histórico ou que envolve pedidos simultâneos: soma de 100 pontos, blocos já iniciados, decisão de propostas, atividade excluída e formato dos fatores. Objetivos também passam a ter exclusão lógica.

A conferência de dependências circulares continua na API, como definido em `docs/dependencias.md`. Ela percorre um grafo, precisa explicar o caminho ao usuário, e um ciclo não destrói dados.

## Justificativa

Perder histórico não tem conserto. Um plano ruim ou um ciclo podem ser corrigidos depois.

## Consequências

**Ganhos**
- O histórico resiste a um erro da API.
- Dois pedidos simultâneos não furam as regras.

**Custos**
- Mais gatilhos para conhecer e testar.
- A API precisa traduzir os erros do banco em mensagens claras.
- A restauração de cópias precisa desligar os gatilhos.

## Quando rever

Se um gatilho atrapalhar uma função legítima do app.
