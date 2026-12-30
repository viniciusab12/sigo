# Modelo conceitual do banco do SIGO

- Versão: 1.1
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/modelo-conceitual.md`
- Depende de: `docs/requisitos.md` 0.3, `docs/casos-de-uso.md` 0.1 e `docs/motor.md` 0.1

**Situação em 30/12/2026:** implementado nas migrações e aplicado no Supabase. As telas que usam estes dados estão planejadas, exceto a do perfil.

O modelo conceitual mostra quais informações existem e como se relacionam. Colunas, tipos e SQL ficam para as tarefas 2.2 e 2.3.

## 1. Entidades

São 13 no MVP. Todas pertencem a um único usuário.

| Entidade | O que representa | Requisitos |
|---|---|---|
| Perfil | Fuso e preferências do usuário | CON-3 |
| Evento | Algo com início e fim na agenda, com ou sem repetição; inclui as aulas | AGE-1, AGE-2, AGE-4, UNI-2 |
| Exceção | Uma ocorrência alterada ou cancelada de um evento repetido | AGE-3 |
| Bloco | Trabalho planejado pelo motor, ligado a um evento | MOT-3, MOT-6 |
| Objetivo | Meta pessoal com peso | OBJ-1 |
| Semestre | Período letivo | UNI-1 |
| Disciplina | Matéria cursada em um semestre | UNI-1, UNI-4 |
| Avaliação | Prova ou trabalho com valor em pontos e nota | UNI-3, UNI-6 |
| Falta | Horas-aula perdidas em uma data | UNI-5 |
| Tarefa | Algo a fazer | TAR-1 a TAR-5 |
| Dependência | Uma tarefa que precisa terminar antes de outra | TAR-4 |
| Proposta | Plano gerado pelo motor e sua situação | PRO-1 a PRO-3 |
| Item da proposta | Um horário sugerido ou uma atividade que não coube | MOT-4, MOT-5 |

## 2. Relações

```mermaid
erDiagram
    SEMESTRE ||--o{ DISCIPLINA : contem
    DISCIPLINA ||--o{ AVALIACAO : tem
    DISCIPLINA ||--o{ FALTA : registra
    DISCIPLINA |o--o{ EVENTO : aulas
    EVENTO ||--o{ EXCECAO : tem
    BLOCO |o--o| EVENTO : horario
    DISCIPLINA |o--o{ TAREFA : agrupa
    OBJETIVO |o--o{ TAREFA : orienta
    TAREFA ||--o{ DEPENDENCIA : possui
    TAREFA |o--o{ BLOCO : ocupa
    AVALIACAO |o--o{ BLOCO : ocupa
    PROPOSTA ||--o{ ITEM_DA_PROPOSTA : contem
    BLOCO |o--o{ ITEM_DA_PROPOSTA : sugerido
```

**Como ler:** `||` é exatamente um, `|o` é zero ou um, e `o{` é zero ou vários. Exemplo: um semestre contém zero ou várias disciplinas, e cada disciplina pertence a exatamente um semestre.

O Perfil não aparece no diagrama porque se relaciona com todas as entidades.

## 3. Escolhas do modelo

1. **Tudo que ocupa tempo é um evento.** Aulas, compromissos e blocos ficam na mesma agenda. Assim, encontrar horários livres exige olhar um só lugar.
2. **O bloco complementa o evento.** O evento guarda o horário. O bloco guarda a atividade, se foi fixado e se foi perdido.
3. **Cada bloco pertence a uma tarefa ou a uma avaliação.** Nunca às duas, e nunca a nenhuma.
4. **A nota faz parte da avaliação.** Uma tabela `grades` separada teria uma linha para cada avaliação, sem informação nova.
5. **O histórico está nas propostas e nos blocos.** As propostas guardam o que foi sugerido e decidido; os blocos, o que foi feito. A tabela `audit_logs` não é necessária no MVP.
6. **O item da proposta copia o título da atividade.** O histórico continua legível mesmo se a tarefa for excluída.
7. **A aula é um evento repetido ligado à disciplina.** Quando o horário muda, a repetição antiga termina na véspera e outra começa. As aulas passadas são preservadas.

## 4. O que acontece ao excluir

Tarefas, avaliações, disciplinas e objetivos têm **exclusão lógica**: a data de exclusão é preenchida, o app deixa de mostrar e o registro continua no banco. O que já foi feito fica no histórico, e o que ainda não aconteceu é removido.

| Ao excluir | É removido | Permanece |
|---|---|---|
| Tarefa | Blocos que ainda não começaram, com seus eventos, e as dependências | A tarefa marcada e os blocos realizados, perdidos ou em andamento |
| Avaliação | Blocos que ainda não começaram, com seus eventos | A avaliação marcada, a nota e os blocos anteriores |
| Disciplina | O mesmo, para todas as avaliações; aulas futuras | Disciplina marcada, aulas passadas, faltas e tarefas |
| Objetivo | Nada | O objetivo marcado e a ligação com as tarefas |
| Semestre | O semestre e as disciplinas dele, de verdade, só se não houver blocos | Tarefas, sem a disciplina |
| Evento comum | O evento e suas exceções, de verdade | - |
| Bloco que já começou | Não pode ser excluído, só marcado como perdido | O bloco e seu evento |
| Conta | Tudo, de verdade | - |

**Exemplo:** uma tarefa de três horas tinha cinco blocos, três deles realizados. Ao excluí-la, os dois blocos futuros saem da agenda. Os três realizados continuam contando nas horas de estudo.

- Se outra tarefa dependia da excluída, ela fica liberada. O app avisa antes de confirmar.
- Um objetivo excluído ou encerrado deixa de influenciar a prioridade.
- A soma de 100 pontos ignora avaliações excluídas.
- As propostas antigas não mudam.

## 5. O que é calculado e não guardado

| Informação | Calculada a partir de |
|---|---|
| Ocorrências de um evento repetido | Regra de repetição e exceções |
| Conflitos de horário | Eventos do período |
| Pontos obtidos, possíveis e necessários | Avaliações e meta |
| Limite e total de faltas | Horas-aula da disciplina e faltas |
| Tarefa atrasada ou incompleta | Prazo, duração e hora atual |
| Horas restantes de uma atividade | Estimativa e blocos |

Guardar esses valores criaria duas versões da mesma informação. A pontuação do motor é a exceção: ela fica no item da proposta, porque registra o motivo daquela sugestão naquele momento.

## 6. O que mudou em relação à lista original

| Original | No MVP |
|---|---|
| `users` e `user_preferences` | Perfil |
| `assessments` e `grades` | Avaliação |
| `tasks` e `project_tasks` | Tarefa; a ligação com projeto entra com o módulo Projetos |
| `schedule_proposals` | Proposta e Item da proposta |
| `audit_logs` | Coberta pelas propostas |
| `ai_recommendations` | Entra com o assistente |
| `workouts`, `exercises`, `workout_sets`, `job_applications`, `companies`, `transactions`, `budgets`, `projects` | Entram com seus módulos |

Entidades novas: Exceção, Bloco, Objetivo, Semestre, Falta e Dependência.

## 7. Conferência com os casos de uso

| Caso | Entidades usadas |
|---|---|
| CU-1, registrar tarefa | Tarefa |
| CU-2, montar semestre | Semestre, Disciplina, Evento, Exceção |
| CU-3, prova e proposta | Avaliação, Tarefa, Objetivo, Evento, Perfil, Proposta, Item da proposta |
| CU-4, aprovar | Proposta, Item da proposta, Evento, Bloco |
| CU-5, replanejar | Bloco, Evento, Proposta, Item da proposta |

Falta e Dependência não aparecem nos casos. Elas atendem a UNI-5 e TAR-4, os dois requisitos inteiros marcados como adiáveis. Se forem adiados, essas entidades saem sem afetar as outras.
