# Escopo do SIGO, Sistema Inteligente de Gestão e Organização pessoal

- Versão: 1.2
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/escopo.md`

**Situação em 30/12/2026:** login, leitura do perfil e publicação estão prontos. Os módulos do MVP estão planejados. O andamento está em `estado.md`.

## 1. Problema

Provas, aulas, tarefas e compromissos ficam em lugares separados. Decidir o que fazer e quando fazer exige juntar tudo de cabeça, e um imprevisto obriga a refazer o plano.

## 2. Objetivo do MVP

Cadastrar compromissos, tarefas e avaliações em um só app e receber uma proposta de horários justificada, que só entra na agenda depois de aprovada.

## 3. Usuário

- No início, um único usuário: o autor do projeto.
- O banco e a API já isolam os dados por usuário, para permitir outras contas depois.

## 4. Dentro do MVP

### Conta

| ID | Item |
|---|---|
| CON-1 | Cadastro, login e logout com e-mail e senha |
| CON-2 | Recuperação de senha |
| CON-3 | Preferências: fuso, horário de sono, limite diário, tamanho dos blocos e intervalo entre atividades |

### Agenda

| ID | Item |
|---|---|
| AGE-1 | Criar, editar e excluir eventos |
| AGE-2 | Eventos com repetição diária ou semanal, com data final |
| AGE-3 | Alterar ou cancelar uma única ocorrência de um evento repetido |
| AGE-4 | Eventos do usuário são sempre fixos; blocos criados pelo motor podem ser fixados |
| AGE-5 | Avisar sobre conflito de horário, sem impedir o cadastro |
| AGE-6 | Visualização por dia e por semana |

### Tarefas

| ID | Item |
|---|---|
| TAR-1 | Criar, editar, concluir e excluir tarefas |
| TAR-2 | Registro rápido, em que só o título é obrigatório |
| TAR-3 | Prazo, duração estimada, importância e dificuldade |
| TAR-4 | Dependência: uma tarefa só pode começar depois de outra |
| TAR-5 | Ligar a tarefa a uma disciplina ou a um objetivo |

### Objetivos

| ID | Item |
|---|---|
| OBJ-1 | Cadastro simples: título, peso e situação (ativo ou encerrado) |

### Universidade

| ID | Item |
|---|---|
| UNI-1 | Semestres e disciplinas |
| UNI-2 | Horários de aula, que aparecem na agenda como eventos fixos |
| UNI-3 | Avaliações: tipo, data, valor em pontos e nota |
| UNI-4 | Pontos obtidos e pontos necessários para atingir a meta |
| UNI-5 | Registro de faltas e aviso ao se aproximar do limite |
| UNI-6 | Estimativa de horas de estudo por avaliação, informada pelo usuário |

### Motor de planejamento

| ID | Item |
|---|---|
| MOT-1 | Encontrar horários livres, respeitando eventos fixos, sono e intervalos |
| MOT-2 | Calcular a prioridade com pesos configuráveis |
| MOT-3 | Distribuir tarefas e estudos nos próximos 7 dias |
| MOT-4 | Justificar cada horário proposto |
| MOT-5 | Informar o que não coube e por quê |
| MOT-6 | Replanejar, a pedido, uma atividade perdida |

### Propostas

| ID | Item |
|---|---|
| PRO-1 | Aprovar ou recusar a proposta inteira ou item por item |
| PRO-2 | Revalidar a proposta se a agenda mudou antes da aprovação |
| PRO-3 | Histórico do que foi proposto, aprovado, recusado e executado |

### Tela "Hoje"

| ID | Item |
|---|---|
| HOJ-1 | Compromissos do dia e próximo evento |
| HOJ-2 | Tarefas de maior prioridade e atrasadas |
| HOJ-3 | Próximas avaliações |
| HOJ-4 | Propostas aguardando aprovação |

### Requisitos gerais

| ID | Item |
|---|---|
| GER-1 | Tema claro e escuro |
| GER-2 | Dados já carregados continuam visíveis sem internet, somente para leitura |
| GER-3 | Mensagens claras de carregamento, erro e lista vazia |
| GER-4 | Isolamento dos dados entre usuários, verificado por testes |
| GER-5 | Versão web gratuita, que pode ser colocada na tela de início do iPhone |

## 5. Depois do MVP

A ordem abaixo é a ordem prevista de desenvolvimento.

| Ordem | Módulo | Conteúdo |
|---|---|---|
| 1 | Assistente de consulta | Perguntas em linguagem natural sobre os módulos existentes, sem alterar dados |
| 2 | Projetos | Projetos, subtarefas, progresso e horas dedicadas |
| 3 | Carreira | Empresas, vagas, candidaturas, etapas seletivas e entrevistas na agenda |
| 4 | Finanças | Receitas, despesas, categorias, orçamentos e despesas recorrentes, com lançamento manual |
| 5 | Treinamento | Treinos, exercícios, séries, cargas, frequência e evolução |
| 6 | Assistente com propostas | Pedidos de reorganização, usando o mesmo fluxo de aprovação do motor |
| 7 | Publicação | Exportação de dados, exclusão de conta e conta de demonstração para o portfólio |

Sem posição definida, a avaliar conforme o uso:

- Edição sem internet.
- Notificações enviadas pelo servidor.
- Repetição mensal ou personalizada.
- Importação de extrato bancário por arquivo.
- Otimização com OR-Tools.
- Lembretes.
- App instalado pelas lojas, para iPhone e Android. O código deve permanecer compatível.

## 6. Fora do escopo

| Item | Motivo |
|---|---|
| Alterações automáticas sem aprovação | Contraria o princípio central do produto |
| Conexão direta com bancos | Custo, burocracia e risco de segurança |
| Recomendações de investimento | Não é a finalidade do app |
| Diagnóstico, dieta ou prescrição de treino | Exige profissional habilitado; o app só registra |
| Compartilhamento e recursos sociais | O produto é individual |
| Microsserviços | Complexidade sem benefício neste tamanho |

## 7. O MVP estará concluído quando

1. Todos os itens da seção 4 estiverem implementados e testados.
2. O fluxo completo funcionar no celular: cadastrar uma prova, receber a proposta, aprovar e ver os estudos na agenda.
3. Os testes comprovarem que um usuário não lê nem altera dados de outro.
4. O app tiver sido usado por duas semanas seguidas em rotina real.
5. Registrar uma tarefa simples levar até 10 segundos.

## 8. Regra para mudar o escopo

Um item novo só entra no MVP se outro de tamanho parecido sair. Toda mudança é registrada neste documento, com data e motivo.

| Data | Mudança | Motivo |
|---|---|---|
| 29/12/2026 | Versão inicial | - |
| 29/12/2026 | UNI-3 e UNI-4 usam soma de pontos, não média ponderada | Resolução CONGRAD nº 46/2022 da UFU, art. 126 |
| 29/12/2026 | AGE-4: o motor só move blocos que ele criou | Regra descoberta nos casos de uso |
| 29/12/2026 | CON-3: limite diário vale para tudo que o motor planeja; inclui tamanho dos blocos | Definição das regras do motor |
| 29/12/2026 | Versão web entra e lembretes saem do MVP | Uso gratuito no iPhone, decisão 018 |

## 9. Pendências

- Horas disponíveis por semana.
- Base de cálculo da frequência (carga horária total ou aulas dadas), a confirmar com a coordenação.
