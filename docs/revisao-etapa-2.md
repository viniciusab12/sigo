# Revisão técnica da Etapa 2

- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/revisao-etapa-2.md`

O pedido de revisão recebido termina no meio do item 3.4. Os quatro itens legíveis foram tratados. Se houver outros, eles ainda não foram avaliados.

| Nº | Problema | Prioridade | Conclusão | Correção |
|---|---|---|---|---|
| 1 | O usuário informado ao RLS podia ser trocado por SQL | Crítico | Confirmado, com uma condição: exige uma falha de injeção na API | Contexto assinado (decisão 019) |
| 2 | Excluir uma tarefa apagava o que já foi feito | Alto | Confirmado; valia também para avaliações e disciplinas | Exclusão lógica e limpeza do futuro (decisão 020) |
| 3 | Dependências circulares sem procedimento | Alto | Confirmado; pedidos simultâneos também criavam ciclo | Busca em grafo com trava, em `dependencias.md` |
| 4 | Fuso sem validação | Médio | Confirmado; o PostgreSQL aceita até nomes inventados, como Foo/Bar5 | Conferência na API e por gatilho no banco |

## Falhas encontradas depois, sem pedido na revisão

| Nº | Falha | Correção |
|---|---|---|
| 5 | Um bloco já realizado podia ser apagado pela API | O banco só permite apagar o que não começou |
| 6 | Uma proposta decidida podia ser reaberta | Gatilho que impede |
| 7 | Dava para planejar uma tarefa excluída, inclusive com pedidos simultâneos | Conferência com trava |
| 8 | A soma de 100 pontos dependia só da API | Gatilho com trava na disciplina |
| 9 | A justificativa da pontuação aceitava qualquer conteúdo | Formato e soma conferidos |
| 10 | Excluir um objetivo apagava a ligação com as tarefas | Exclusão lógica |
| 11 | A API podia assinar um contexto com validade muito longa | Limite de 5 minutos |
| 12 | A restauração do backup falharia com registros excluídos | Procedimento corrigido e ensaiado |
| 13 | Os blocos fictícios "realizados" podiam cair no futuro | Datas corrigidas e teste novo |

As falhas 5 a 11 foram tratadas na decisão 021. A 12 foi causada pela própria correção da 7 e percebida no ensaio.

## O que mudou no banco

- Quatro colunas `deleted_at`, em `tasks`, `assessments`, `subjects` e `goals`. Continuam 13 tabelas em `pos`.
- Um esquema novo, `pos_private`, com a tabela das chaves de assinatura.
- Gatilhos de limpeza ao excluir e de conferência de fuso, soma, atividade excluída e decisão de propostas.
- O papel da API perdeu a permissão de apagar tarefas, avaliações, disciplinas, objetivos e blocos já iniciados.

As migrações foram alteradas nos próprios arquivos, porque ainda não foram aplicadas em nenhum ambiente real.

## O que foi mantido

Tabelas, chaves com `user_id`, papéis, propostas, motor e processo de migração.

## O que não foi testado

Execução no Supabase, uso pela API e o comportamento com o pooler real.
