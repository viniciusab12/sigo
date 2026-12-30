# Etapa 4: tarefas, agenda e tela Hoje

- Data: 30/12/2026
- Estado: em andamento; a tarefa 4.1 está implementada e aguarda teste no iPhone
- Caminho no repositório: `docs/etapa-4.md`

**Objetivo:** registrar tarefas e compromissos e ver o dia na tela Hoje. É a primeira etapa com uso diário.

O que ainda não foi feito é proposta. Rotas e telas podem mudar durante cada tarefa.

| Tarefa | Requisitos | Pronta quando |
|---|---|---|
| 4.1 Recuperação de senha | CON-2 | O autor troca a senha pelo iPhone, e a mensagem é igual para e-mail com e sem conta |
| 4.2 Tarefas | TAR-1 a TAR-3 | Criar, editar, concluir, reabrir e excluir funcionam no iPhone |
| 4.3 Agenda | AGE-1 a AGE-3, AGE-5 e AGE-6 | Um evento semanal aparece nos dias certos, com uma ocorrência cancelada |
| 4.4 Tela Hoje | HOJ-1 e HOJ-2 | Eventos e tarefas do dia chegam em um só pedido |
| 4.5 Consulta sem internet | GER-2 | Com o iPhone em modo avião, a tela mostra os dados e a hora deles |
| 4.6 Relatório | | Validação do autor |

Fora desta etapa: motor de planejamento, propostas (HOJ-4) e avaliações (HOJ-3). A ligação de tarefa com disciplina (TAR-5) entra na etapa 5. A dependência entre tarefas (TAR-4) é adiável, e a sugestão é deixá-la para depois.

## Rotas da API

| Rota | Função |
|---|---|
| `GET /v1/tasks` | Lista paginada: pendentes ou concluídas |
| `POST /v1/tasks` | Cria, com o identificador gerado pelo app |
| `PATCH /v1/tasks/{id}` | Altera os campos enviados |
| `POST /v1/tasks/{id}/complete` e `/reopen` | Conclui e reabre |
| `DELETE /v1/tasks/{id}` | Marca como excluída e remove os blocos futuros |
| `GET /v1/events?from=&to=` | Ocorrências do período, até 62 dias |
| `POST`, `PATCH` e `DELETE` em `/v1/events` | Cria, altera e exclui o evento |
| `PUT /v1/events/{id}/occurrences/{date}` | Cancela ou move uma ocorrência |
| `GET /v1/today` | O que a tela Hoje mostra, em uma resposta |

A recuperação de senha não tem rota: o app fala direto com o Supabase.

## Banco

As tabelas `tasks`, `events` e `event_exceptions` já existem, com RLS e índices. Nenhuma migração está prevista. Se uma for necessária, vale o roteiro de `migracoes.md`, com cópia de segurança antes.

## O que será reaproveitado

| Parte | Já existe |
|---|---|
| API | Transação com usuário assinado, conferência do token, formato de erro, registro de pedidos e a divisão de módulo usada em `profile` |
| App | `Screen`, `Txt`, `Field`, `Button` e `Loading`; o cliente da API, com renovação do token; datas no fuso do perfil |
| Testes | Banco temporário, usuários fictícios e volume de `massa.sql` |

Faltam no app: lista, seletor de data e hora, navegação entre telas e caixa de confirmação.

## Testes por tarefa

| Tarefa | Casos que não podem faltar |
|---|---|
| 4.1 | Mesma resposta para e-mail com e sem conta; link ou código vencido e usado duas vezes; as outras sessões são encerradas |
| 4.2 | Usuário B recebe 404 em cada rota; o mesmo registro enviado duas vezes existe uma vez; excluir preserva blocos realizados |
| 4.3 | Evento que cruza a meia-noite; fim às 10h não conflita com início às 10h; período de 63 dias recusado; horário local igual quando o fuso muda de horário de verão |
| 4.4 | O dia segue o fuso do perfil às 23h30 e à 0h30; dia vazio |
| 4.5 | Avisos de 24 horas e de 7 dias; nada fica guardado depois de sair da conta |

Cada rota nova entra no teste de isolamento e é medida com `measure_latency.py`.

## Pontos a decidir ou conferir antes de programar

1. **Link ou código na recuperação de senha.** Decidido: link que funciona em qualquer navegador (decisão 028).
2. **Ordem das tarefas na tela Hoje.** A pontuação completa é do motor, na etapa 6. A sugestão é ordenar por prazo e, em caso de empate, por importância.
3. **Edição das preferências (CON-3).** Só o fuso afeta esta etapa. A sugestão é deixar a edição para a etapa 6.

As regras que valem para todas as tarefas estão no fim de `revisao-etapa-3.md`.

## Andamento

### 4.1 Recuperação de senha: implementada, aguarda teste no iPhone

**O que mudou no app:** botão "Esqueci minha senha", tela para pedir o link e tela para criar a senha nova. A API, o banco e o painel do Supabase não mudaram.

**Arquivos novos:** `mobile/index.js`, `src/lib/recovery-link.ts`, `src/app/recover-password.tsx`, e `recover-password-screen.tsx` e `new-password-screen.tsx` em `src/features/auth`.

**Testes, em 30/12/2026:**
- 23 testes novos, escritos antes do código. No total, 56 testes do app passaram;
- 18 conferências no Chrome, com o app montado e o serviço de login oficial do Supabase, versão 2.201.0, rodando em ambiente de teste com um correio falso. Entre elas: link aberto em outro navegador, página recarregada, falta de internet, link usado duas vezes, senha igual à atual e sessão do outro aparelho encerrada.

**Problema encontrado nesse teste:** o Expo Router recolocava no endereço o acesso temporário que o app já tinha tirado. O link passou a ser lido antes de o roteador carregar.

**Limitações:**
- o Supabase envia no máximo 2 e-mails por hora. O app mostra a mesma mensagem quando o limite é atingido, para não revelar se a conta existe;
- o e-mail chega em inglês, porque o plano gratuito não permite mudar o texto;
- o teste no navegador foi feito com um roteiro à parte e não roda no GitHub.
