# Modelo lógico do banco do SIGO

- Versão: 2.1
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/modelo-logico.md`
- Depende de: `docs/modelo-conceitual.md` 0.2, `docs/requisitos.md` 0.3 e `docs/motor.md` 0.1

O modelo está **implementado em SQL e testado fora do Supabase**. Os scripts estão em `supabase/migrations` e foram testados em PostgreSQL temporário, conforme a seção 8.

## 1. Regras para todas as tabelas

- Ficam no esquema `pos`, fora do alcance da API automática do Supabase.
- `id` é um `uuid` criado pelo app, para que repetir um envio não duplique o registro. Se a API não o receber, o banco gera um.
- `user_id` é obrigatório e aponta para a conta no Supabase Auth. Excluir a conta apaga tudo.
- `created_at` e `updated_at` são `timestamptz` obrigatórios, preenchidos pelo banco.
- Textos obrigatórios não aceitam conteúdo vazio ou só com espaços.

Para não repetir, essas colunas não aparecem nas tabelas abaixo.

### Tipos escolhidos

| Dado | Tipo | Motivo |
|---|---|---|
| Instante | `timestamptz` | Guarda o momento exato, sem depender do fuso do servidor |
| Dia sem hora | `date` | Início do semestre não tem hora nem fuso |
| Hora local | `time` | "Durmo às 23h" vale em qualquer fuso |
| Duração | `integer` ou `smallint`, em minutos | Evita frações de hora |
| Nota | `numeric(5,2)` | Valor decimal exato |
| Lista de opções | `text` com restrição | Mais fácil de alterar que um tipo `enum` |

Valores financeiros usarão `numeric`, nunca ponto flutuante, quando o módulo Finanças entrar.

## 2. Diagrama

```mermaid
erDiagram
    terms ||--o{ subjects : contem
    subjects ||--o{ assessments : tem
    subjects ||--o{ absences : registra
    subjects |o--o{ events : aulas
    subjects |o--o{ tasks : agrupa
    goals |o--o{ tasks : orienta
    tasks ||--o{ task_dependencies : possui
    tasks |o--o{ planned_blocks : ocupa
    assessments |o--o{ planned_blocks : ocupa
    planned_blocks |o--o| events : horario
    events ||--o{ event_exceptions : tem
    proposals ||--o{ proposal_items : contem
    planned_blocks |o--o{ proposal_items : sugerido
```

A tabela `profiles` tem uma linha por usuário e não se liga às demais.

## 3. Tabelas

"Sim" na coluna Obrigatório significa que o banco recusa valor nulo.

### profiles

A chave primária é o próprio `user_id`.

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| timezone | text | Sim | America/Sao_Paulo; identificador IANA válido |
| sleep_start, sleep_end | time | Sim | 23:00 e 07:00 |
| daily_limit_minutes | smallint | Sim | 180; de 0 a 1440 |
| gap_minutes | smallint | Sim | 15; de 0 a 240 |
| block_min_minutes | smallint | Sim | 30; maior que 0 |
| block_max_minutes | smallint | Sim | 120; maior ou igual ao mínimo |
| weight_urgency, weight_importance, weight_goal, weight_effort, weight_delay | smallint | Sim | 30, 25, 20, 15 e 10; não negativos e com soma 100 |
| guaranteed_block | boolean | Sim | Verdadeiro; liga o bloco garantido |

### goals

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| title | text | Sim | |
| weight | smallint | Sim | 3; de 1 a 5 |
| closed_at | timestamptz | Não | Vazio significa ativo |
| deleted_at | timestamptz | Não | Preenchido quando o usuário exclui |

### terms

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| name | text | Sim | Exemplo: 2027/1 |
| starts_on, ends_on | date | Sim | Final igual ou posterior ao início |

### subjects

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| term_id | uuid | Sim | Semestre |
| name | text | Sim | |
| teacher | text | Não | |
| total_class_hours | smallint | Não | Maior que 0; sem ele, não há controle de faltas |
| target_points | smallint | Sim | 60; de 0 a 100 |
| min_attendance_percent | smallint | Sim | 75; de 0 a 100 |
| max_assessment_points | smallint | Sim | 50; de 1 a 100; usado só para aviso |
| deleted_at | timestamptz | Não | Preenchido quando o usuário exclui |

### assessments

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| subject_id | uuid | Sim | Disciplina |
| title | text | Sim | |
| kind | text | Sim | exam, assignment, report ou other |
| due_at | timestamptz | Sim | Data e hora |
| max_points | smallint | Sim | De 1 a 100 |
| score | numeric(5,2) | Não | De 0 até o valor da avaliação |
| study_minutes | integer | Não | Maior que 0; sem ele, a avaliação não entra no motor |
| deleted_at | timestamptz | Não | Preenchido quando o usuário exclui |

### absences

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| subject_id | uuid | Sim | Disciplina |
| occurred_on | date | Sim | |
| class_hours | smallint | Sim | Maior que 0 |
| note | text | Não | |

### tasks

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| title | text | Sim | Único campo exigido do usuário |
| notes | text | Não | |
| subject_id, goal_id | uuid | Não | |
| duration_minutes | integer | Não | Maior que 0; sem ela, a tarefa está incompleta |
| due_at | timestamptz | Não | |
| importance, difficulty | smallint | Sim | 3; de 1 a 5 |
| completed_at | timestamptz | Não | Vazio significa pendente |
| deleted_at | timestamptz | Não | Preenchido quando o usuário exclui |

### task_dependencies

A chave primária é o par `task_id` e `depends_on_id`. Uma tarefa não pode depender de si mesma.

### planned_blocks

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| task_id, assessment_id | uuid | Exatamente um dos dois | Atividade do bloco |
| pinned | boolean | Sim | Falso; verdadeiro impede o motor de mover |
| missed_at | timestamptz | Não | Preenchido quando o usuário marca como perdido |

### events

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| title | text | Sim | |
| location | text | Não | Sala ou endereço |
| starts_at, ends_at | timestamptz | Sim | Fim depois do início |
| timezone | text | Sim | Identificador IANA válido; usado para repetir na mesma hora local |
| recurrence | text | Sim | none, daily ou weekly; padrão none |
| recurrence_days | smallint[] | Só na semanal | De 1 (segunda) a 7 (domingo) |
| recurrence_until | date | Só com repetição | Último dia, inclusive |
| reminder_minutes | smallint | Não | Minutos antes do início; sem uso no MVP, reservado para lembretes |
| subject_id | uuid | Não | Preenchido quando é aula |
| block_id | uuid | Não | Preenchido quando é bloco do motor; único |

Um evento não pode ser aula e bloco ao mesmo tempo. Blocos não se repetem. Eventos repetidos duram até 24 horas. A origem do evento é lida de `subject_id` e `block_id`, sem coluna própria.

### event_exceptions

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| event_id | uuid | Sim | Evento repetido |
| occurrence_date | date | Sim | Dia original da ocorrência; único por evento |
| cancelled | boolean | Sim | Falso |
| starts_at, ends_at | timestamptz | Só se não cancelada | Novo horário |

### proposals

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| status | text | Sim | pending, executed, rejected, replaced ou expired |
| window_start, window_end | timestamptz | Sim | Período planejado |
| resolved_at | timestamptz | Só se não pendente | Quando deixou de estar pendente |

O banco aceita no máximo uma proposta pendente por usuário.

### proposal_items

| Coluna | Tipo | Obrigatório | Padrão e regra |
|---|---|---|---|
| proposal_id | uuid | Sim | Proposta |
| title | text | Sim | Cópia do título da atividade |
| task_id, assessment_id | uuid | Não | Ficam vazios se a atividade for excluída |
| block_id | uuid | Não | Bloco criado ou movido por este item |
| starts_at, ends_at | timestamptz | Se coube | Horário sugerido |
| previous_starts_at | timestamptz | Não | Horário anterior, quando move um bloco |
| unplaced_minutes | integer | Não | Minutos que não couberam |
| unplaced_reason | text | Se não coube | no_time_before_due, no_free_slot, dependency_pending ou missing_duration |
| accepted | boolean | Não | Vazio enquanto pendente; indica se o usuário aceitou o item |
| score | numeric(5,2) | Não | Pontuação no momento da proposta |
| factors | jsonb | Não | Os cinco fatores, em número, com soma igual à pontuação |

Um item tem horário sugerido ou motivo de não caber, nunca os dois. Depois de criado, só `accepted` e `block_id` podem mudar; o banco não concede alteração nas outras colunas.

## 4. Chaves estrangeiras com o usuário

O RLS não protege as chaves estrangeiras. O PostgreSQL confere se o registro citado existe sem aplicar as políticas. Com uma chave simples, um usuário poderia ligar sua tarefa à disciplina de outra pessoa se soubesse o identificador.

Por isso, cada chave estrangeira usa o par `user_id` e identificador. O banco só aceita a ligação quando os dois registros são do mesmo usuário. Para isso, as tabelas citadas têm uma restrição de unicidade sobre esse par.

Quando uma ligação é esvaziada, como a da tarefa com um objetivo excluído, só o identificador do objetivo sai. O `user_id` permanece. Esse recurso exige PostgreSQL 15 ou mais novo.

## 5. Efeito das exclusões

### Exclusão lógica, feita pelo usuário

O papel da API não tem permissão para apagar tarefas, avaliações, disciplinas nem objetivos. Ele preenche `deleted_at`, e gatilhos do banco fazem a limpeza na mesma transação:

| Gatilho em | O que faz |
|---|---|
| tasks | Remove blocos que ainda não começaram, seus eventos e as dependências nos dois sentidos |
| assessments | Remove blocos que ainda não começaram e seus eventos |
| subjects | Marca as avaliações, remove aulas que não começaram e encerra as aulas repetidas no último dia já ocorrido |

A regra está no banco porque precisa valer sempre, seja qual for a parte da API que exclua.

### Exclusão física, feita pelo banco

| Ligação | Ao apagar o registro principal |
|---|---|
| Conta e todas as tabelas | Apaga |
| Semestre e disciplina; disciplina e avaliação, falta ou aula | Apaga |
| Tarefa ou avaliação e bloco | **Recusa**, se houver blocos |
| Bloco e evento; evento e exceção; tarefa e dependência; proposta e item | Apaga |
| Disciplina ou objetivo e tarefa | Esvazia a ligação |
| Atividade ou bloco e item da proposta | Esvazia a ligação |

A recusa protege o histórico mesmo contra um erro do administrador.

### Histórico que não muda

- Um bloco que já começou, ou o evento dele, não pode ser apagado pelo usuário. Ele pode ser marcado como perdido.
- Uma proposta decidida não reabre, e o aceite de um item é dado uma única vez.
- Não é possível planejar uma atividade excluída nem criar dependência com ela. Se a exclusão e o planejamento ocorrerem ao mesmo tempo, um espera o outro.

## 6. Índices

Um índice acelera uma consulta e torna a gravação um pouco mais lenta. Todos começam por `user_id`, porque toda consulta é de um só usuário.

| Tabela | Demais colunas | Consulta |
|---|---|---|
| events | starts_at, só sem repetição | Agenda do período |
| events | nenhuma, só com repetição | Regras a calcular |
| events | subject_id | Aulas da disciplina |
| event_exceptions | event_id | Exceções do evento |
| tasks | due_at, só pendentes e não excluídas | Tela Hoje e motor |
| tasks | subject_id; goal_id | Exclusão e filtros |
| assessments | due_at; subject_id | Próximas avaliações e pontos da disciplina |
| subjects | term_id | Disciplinas do semestre |
| absences | subject_id | Total de faltas |
| planned_blocks | task_id; assessment_id | Horas restantes |
| task_dependencies | depends_on_id | Tarefas bloqueadas |
| proposals | created_at | Histórico |
| proposal_items | proposal_id; task_id; assessment_id; block_id | Itens da proposta e exclusões |

As chaves primárias e as restrições de unicidade já criam os próprios índices.

## 7. Regras que ficam na API

O banco garante o que envolve uma linha ou uma ligação direta. Estas regras dependem de várias linhas ou de cálculo:

| Regra | Requisito |
|---|---|
| Não existe dependência circular, conforme `docs/dependencias.md` | TAR-4 |
| Toda consulta de tela ignora registros com `deleted_at` | TAR-1 |
| Mudar o horário de uma aula encerra a repetição antiga e cria outra | UNI-2 |
| Todo bloco tem um evento, criado na mesma transação | MOT-3 |
| Só blocos não fixados e futuros podem ser movidos | MOT-6 |

A soma de 100 pontos é conferida por um gatilho, que trava a disciplina. Assim, dois cadastros simultâneos não passam juntos do limite.

### Fuso horário

A API valida com a biblioteca `zoneinfo`, do Python, para dar uma mensagem clara no formulário. O banco confere de novo com sua própria lista, por gatilho. Uma restrição comum não serve, porque a lista de fusos pode mudar com atualizações.

Só o nome exato é aceito. O PostgreSQL aceitaria textos como BRT e até Foo/Bar5, que não são identificadores IANA e podem ter outro significado. A consulta à lista leva cerca de 13 ms, então um evento com o mesmo fuso do perfil não a repete.

## 8. O que foi testado

As migrações e os testes foram executados em PostgreSQL 16.16, 17.12 e 19.0 temporários. Tudo passou. Os testes com conexões reais rodaram no 16.16 e no 17.12.

| Grupo | O que confere |
|---|---|
| Valores inválidos e mudanças proibidas | 45 tentativas recusadas, cada uma pela restrição esperada |
| Ligações entre usuários | 11 tentativas de usar registros de outro usuário recusadas |
| Estrutura | 13 tabelas, RLS e atualização de `updated_at` em todas, `user_id` em toda ligação |
| Exclusões | O resultado da seção 5, incluindo o exemplo de cinco blocos com três realizados e a soma de minutos por disciplina depois da exclusão |
| Falsificação do usuário | 19 tentativas, detalhadas em `seguranca-banco.md` |
| Dependências | Ciclo direto e indireto recusados, inclusive com pedidos simultâneos |
| Simultaneidade | 8 aprovações ao mesmo tempo criam 1 evento; dois cadastros de 60 pontos não passam juntos de 100 |

As colunas e a obrigatoriedade descritas aqui foram comparadas com o banco criado, sem diferença.

**Consultas com volume:** com 175 mil eventos de 20 usuários, a agenda de uma semana usou o índice previsto e levou 0,4 ms, já com a conferência da assinatura. A medida é de um computador de teste, sem rede e sem API. Ela mostra que os índices servem, e não o tempo que o usuário vai esperar.

**Ainda não testado:** execução no Supabase.
