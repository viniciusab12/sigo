# 020. Exclusão lógica para tarefas, avaliações e disciplinas

- Situação: Aceita
- Data: 29/12/2026
- Complementada por: 021, que inclui os objetivos
- Substitui: a escolha por exclusão física, feita na revisão da etapa 1

## Contexto

Excluir uma tarefa ou disciplina apagava também os blocos já realizados.

## Problema

O usuário perderia as horas que de fato estudou, e métricas futuras ficariam erradas. O histórico de propostas não resolve, porque guarda o que foi sugerido, e não o que foi feito.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Exclusão física | Perde o histórico. |
| Tabela separada de histórico | Copiaria tarefa, disciplina e horários, e teria de ser mantida em dia. |
| Exclusão lógica também nos blocos | Blocos futuros cancelados não têm valor histórico e poluiriam a agenda. |

## Decisão

Usar `deleted_at` em tarefas, avaliações e disciplinas, que dão nome e contexto ao que foi feito. Blocos que ainda não começaram e dependências são apagados de verdade, por gatilho. O banco recusa apagar uma atividade que tenha blocos.

## Justificativa

O bloco realizado continua ligado à tarefa e à disciplina, o que permite somar horas por disciplina. Não há tabela nova.

## Consequências

**Ganhos**
- As horas realizadas sobrevivem à exclusão.
- É possível desfazer uma exclusão, menos os blocos futuros e as dependências.

**Custos**
- Toda consulta de tela precisa ignorar os excluídos. A regra ficará em um único lugar do acesso a dados.
- Uma exclusão não apaga o dado do banco. Só a exclusão da conta faz isso, e a tela deve explicar.

## Quando rever

Se houver outros usuários, avaliar um prazo para apagar de vez os registros excluídos.
