# Casos de uso do MVP do SIGO, Sistema Inteligente de Gestão e Organização pessoal

- Versão: 1.2
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/casos-de-uso.md`
- Depende de: `docs/escopo.md` 0.3 e `docs/requisitos.md` 0.2

**Situação em 30/12/2026:** nenhum destes casos está completo no app. Existem o login e a leitura do perfil. O restante está planejado.

## Regras válidas para todos os casos

- O usuário está autenticado e só acessa os próprios dados.
- Sem internet, nada é gravado. O app explica o motivo e mantém na tela o que foi digitado.
- Se a gravação falhar, o app mostra o erro e oferece repetir. Repetir não duplica o registro.

## CU-1: Registrar uma tarefa rapidamente

**Objetivo:** guardar uma tarefa antes de esquecer.
**Requisitos:** TAR-1, TAR-2, TAR-3, TAR-5, HOJ-2, RNF-6.

**Fluxo principal**
1. Na tela "Hoje", o usuário toca em adicionar tarefa.
2. Digita o título e salva.
3. O app grava a tarefa e a marca como incompleta.
4. Mais tarde, o usuário abre a tarefa e informa duração, prazo e importância.
5. O app retira a marca. A tarefa passa a valer para o motor.

**Caminhos alternativos**
- **2a. Título vazio:** o app não salva e indica o campo.
- **4a. Duração zero ou negativa:** o app recusa e explica.
- **4b. Prazo no passado:** o app avisa e permite salvar. A tarefa aparece como atrasada.
- **4c. O usuário nunca completa:** a tarefa continua na lista e aparece nas propostas como "não coube: dado incompleto".

**Resultado:** a tarefa está gravada, com ou sem os detalhes.

## CU-2: Montar o semestre

**Objetivo:** colocar as aulas na agenda uma única vez.
**Requisitos:** UNI-1, UNI-2, AGE-2, AGE-3, AGE-4, AGE-5.

**Fluxo principal**
1. O usuário cria o semestre com data inicial e final.
2. Cria uma disciplina com o total de horas-aula.
3. Informa os dias e horários de aula.
4. O app mostra quantas aulas serão criadas e o período.
5. O usuário confirma.
6. As aulas aparecem na agenda como eventos fixos.

**Caminhos alternativos**
- **1a. Data final anterior à inicial:** o app recusa.
- **4a. Aula em conflito com outro evento:** o app lista os conflitos. O usuário salva assim mesmo ou volta.
- **6a. Uma aula é cancelada:** o usuário cancela só aquela ocorrência. As outras permanecem.
- **6b. O horário muda no meio do semestre:** o app altera as aulas futuras e preserva as passadas.

**Resultado:** o motor passa a tratar os horários de aula como ocupados.

## CU-3: Cadastrar uma prova e receber uma proposta de estudo

**Objetivo:** transformar uma prova em horários de estudo possíveis.
**Requisitos:** UNI-3, UNI-6, MOT-1 a MOT-5, PRO-1, PRO-3, HOJ-3, HOJ-4.

**Fluxo principal**
1. O usuário cadastra a prova: disciplina, data, valor em pontos e horas de estudo.
2. O app salva a prova e oferece gerar uma proposta.
3. O usuário aceita.
4. O motor lê a agenda, as tarefas, os objetivos e as preferências dos próximos 7 dias.
5. O motor descarta os horários ocupados, calcula as prioridades e distribui os blocos.
6. O app mostra os horários, a justificativa de cada um e o que não coube.
7. O usuário aprova. A execução segue o CU-4.

**Caminhos alternativos**
- **1a. A soma das avaliações passa de 100 pontos:** o app recusa e mostra quantos pontos restam.
- **1b. Avaliação acima de 50 pontos:** o app avisa e permite salvar.
- **1c. Horas de estudo não informadas:** a prova é salva, sem gerar proposta.
- **3a. O usuário não quer a proposta agora:** a prova fica salva. A proposta pode ser pedida depois.
- **4a. Prova depois dos 7 dias:** as horas de estudo já concorrem pelos horários livres. O que não couber volta na próxima proposta.
- **5a. Nenhum horário livre:** o app informa que nada coube e o motivo. Nenhuma proposta fica pendente.
- **5b. Só parte das horas coube:** o app propõe o que coube e lista o restante.
- **7a. O usuário recusa:** nada muda na agenda. A recusa entra no histórico.

**Exemplo**

Segunda-feira, 8h. Prova de CD2 na sexta às 8h, com 4 horas de estudo. Limite de 2 horas por dia.

| Dia | Livre | Proposta |
|---|---|---|
| Segunda | 19h às 21h | 19h às 21h |
| Terça | 19h às 22h | 19h às 21h |
| Quarta | Nenhum horário | - |
| Quinta | 19h às 20h | - |

Com 6 horas de estudo, quinta também seria usada. O total chegaria a 5 horas, e 1 hora apareceria como "não coube: falta de tempo antes do prazo".

**Resultado:** existe uma proposta pendente, ou uma explicação de por que não existe.

## CU-4: Aprovar uma proposta

**Objetivo:** aplicar o plano sem perder o controle da agenda.
**Requisitos:** PRO-1, PRO-2, PRO-3, RNF-8.

**Fluxo principal**
1. O usuário abre a proposta pendente.
2. Confere os horários e aprova.
3. O backend lê a proposta guardada e a compara com a agenda e as atividades atuais.
4. Todos os horários continuam livres e nenhuma atividade mudou.
5. O backend cria todos os eventos em uma única operação.
6. O app mostra os eventos na agenda. O resultado fica no histórico.

**Caminhos alternativos**
- **2a. O usuário recusa:** nada muda na agenda.
- **4a. Um horário foi ocupado ou já passou, ou a atividade foi concluída, excluída ou teve o prazo alterado:** nada é gravado ainda. O app mostra os itens afetados e oferece aplicar os demais ou gerar outra proposta.
- **5a. Falha no meio da gravação:** nenhum evento é criado. A proposta continua pendente.
- **5b. A resposta se perde e o usuário aprova de novo:** o backend reconhece que a proposta já foi executada e devolve o mesmo resultado, sem duplicar eventos.

**Resultado:** todos os itens confirmados estão na agenda, ou nenhum está.

## CU-5: Replanejar uma atividade perdida

**Objetivo:** recuperar um estudo ou tarefa que não aconteceu.
**Requisitos:** MOT-5, MOT-6, PRO-1, HOJ-2.

**Fluxo principal**
1. O usuário marca um bloco de estudo como perdido.
2. O app devolve essas horas ao que ainda falta fazer e oferece um novo plano.
3. O usuário aceita.
4. O motor propõe outro horário e indica se algum bloco ainda não realizado precisa mudar.
5. O app mostra o antes e o depois.
6. O usuário aprova. A execução segue o CU-4.

**Caminhos alternativos**
- **1a. Marcou por engano:** o usuário desfaz. As horas deixam de ser contadas como pendentes.
- **3a. Não quer replanejar agora:** as horas continuam pendentes e entram na próxima proposta.
- **4a. Não cabe antes do prazo:** o app informa quantas horas faltam. Ele não reduz o sono nem mexe em eventos fixos para fazer caber.
- **6a. O usuário recusa:** o plano anterior continua valendo.

**Resultado:** a atividade tem um novo horário, ou o usuário sabe que ela está pendente.

## Situações de uma proposta

| Situação | Quando ocorre | Próximas situações possíveis |
|---|---|---|
| Pendente | Acabou de ser criada | Executada, recusada, substituída ou expirada |
| Executada | Os itens confirmados foram gravados | Nenhuma |
| Recusada | O usuário recusou | Nenhuma |
| Substituída | Uma proposta mais nova foi gerada | Nenhuma |
| Expirada | O horário de todos os itens já passou | Nenhuma |

## Regras descobertas ao escrever os casos

1. Existe no máximo uma proposta pendente. Gerar outra substitui a anterior.
2. O app oferece a proposta, mas só a gera quando o usuário pede.
3. O motor só pode mover blocos que ele mesmo criou e que ainda não aconteceram. Eventos criados pelo usuário nunca são movidos.
4. Se a data de uma prova mudar, os blocos de estudo aprovados permanecem. O app avisa e oferece um novo plano.
5. "Tudo ou nada" vale para os itens que o usuário confirmou, e não para a proposta original.
