# Requisitos do MVP do SIGO, Sistema Inteligente de Gestão e Organização pessoal

- Versão: 1.3
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/requisitos.md`
- Depende de: `docs/escopo.md`, versão 0.4

**Situação em 30/12/2026:** a etapa 3 implementou CON-1 e a base de segurança, e parte de CON-3, GER-1, GER-3 e GER-5. A situação de cada item, com a evidência, está em `etapas/etapa-3.pdf`, seção 10. O restante está planejado.

## 1. Como ler

- Cada código (AGE-1, MOT-3) é o mesmo do documento de escopo.
- O critério de aceite descreve um resultado que um teste consegue confirmar.
- **Adiável** marca os itens que saem primeiro se o tempo for curto.

## 2. Requisitos funcionais

### Conta

| ID | Critérios de aceite |
|---|---|
| CON-1 | Com e-mail válido e senha de 8 caracteres ou mais, a conta é criada. Senha errada mostra mensagem que não revela se o e-mail existe. Após o logout, nenhuma tela com dados pessoais abre. |
| CON-2 | O pedido de recuperação mostra a mesma mensagem para e-mail cadastrado ou não. O link recebido permite criar uma nova senha. |
| CON-3 | O usuário altera fuso, horário de sono, limite diário, tamanho mínimo e máximo dos blocos e intervalo entre atividades, e liga ou desliga o bloco garantido. A próxima proposta já usa os novos valores. |

### Agenda

| ID | Critérios de aceite |
|---|---|
| AGE-1 | Título, início e fim são obrigatórios. Fim igual ou anterior ao início é recusado. Um evento pode atravessar a meia-noite. |
| AGE-2 | Um evento semanal às segundas e quartas aparece só nesses dias, até a data final, inclusive. O horário local não muda entre as ocorrências. |
| AGE-3 | Cancelar ou alterar uma ocorrência não modifica as demais. |
| AGE-4 | Um evento marcado como fixo nunca aparece em uma proposta de mudança. Eventos criados pelo usuário são sempre fixos. Só os blocos criados pelo motor podem ser movidos, e o usuário pode fixá-los. |
| AGE-5 | Ao salvar um evento que se sobrepõe a outro, o app mostra qual é o conflito e permite salvar ou voltar. Um evento que termina às 10h não conflita com outro que começa às 10h. |
| AGE-6 | As visões de dia e de semana mostram os mesmos eventos para o mesmo período. |

### Tarefas

| ID | Critérios de aceite |
|---|---|
| TAR-1 | Uma tarefa concluída sai das pendentes, guarda a data de conclusão e pode ser reaberta. A exclusão pede confirmação, remove os blocos futuros e preserva os já realizados. |
| TAR-2 | Uma tarefa é salva só com o título. Ela fica marcada como incompleta e fora do motor até receber uma duração. |
| TAR-3 | Duração em minutos, maior que zero. Importância e dificuldade de 1 a 5, com valor inicial 3. Prazo opcional. |
| TAR-4 (adiável) | Uma tarefa nunca é proposta antes do fim daquela de que depende. O app recusa dependência circular, direta ou indireta, e mostra o caminho. |
| TAR-5 | A tarefa pode ser ligada a uma disciplina e a um objetivo. Excluir a disciplina ou o objetivo não exclui a tarefa. |

### Objetivos

| ID | Critérios de aceite |
|---|---|
| OBJ-1 | Título obrigatório e peso de 1 a 5. Um objetivo encerrado deixa de influenciar a prioridade. |

### Universidade

| ID | Critérios de aceite |
|---|---|
| UNI-1 | Uma disciplina pertence a um semestre com data inicial e final. O final não pode ser anterior ao início. |
| UNI-2 | O horário de aula gera eventos fixos na agenda durante o semestre. Mudar o horário atualiza as aulas futuras e preserva as passadas. |
| UNI-3 | Cada avaliação tem tipo, data e valor inteiro em pontos. A soma dos valores não passa de 100. Avaliação acima de 50 pontos gera aviso. A nota fica entre zero e o valor da avaliação. |
| UNI-4 | O app mostra os pontos obtidos, os que ainda podem ser obtidos e os que faltam para a meta (inicialmente 60). Se a meta não puder mais ser atingida nas avaliações regulares, o app informa isso. |
| UNI-5 (adiável) | O usuário registra faltas em horas-aula. O limite usa a carga horária total da disciplina e aparece como estimativa. O app avisa ao atingir 80% do limite e, com outra mensagem, ao ultrapassá-lo. |
| UNI-6 | O usuário informa as horas de estudo de cada avaliação. Elas entram no motor com prazo na data da avaliação. |

**Exemplo de UNI-4:** 22 pontos em 30 e 20 pontos em 30. Obtidos: 42. Ainda possíveis: 40. Faltam para 60: 18, ou 45% dos pontos restantes.

**Exemplo de UNI-5:** disciplina de 60 horas-aula com frequência mínima de 75%. Limite: 15 faltas. Aviso com 12 faltas; limite ultrapassado com 16.

### Motor de planejamento

| ID | Critérios de aceite |
|---|---|
| MOT-1 | Nenhum horário proposto se sobrepõe a evento, sono ou intervalo mínimo, nem ultrapassa o limite diário. O limite soma todos os blocos do motor no dia, e não só os de estudo. |
| MOT-2 | Os pesos podem ser alterados e precisam somar 100%. Com os mesmos dados, a pontuação é sempre a mesma. |
| MOT-3 | A proposta cobre 7 dias a partir do momento do pedido. Nenhum item termina depois do seu prazo, exceto tarefas já atrasadas, que recebem o primeiro horário possível. Atividades longas podem ser divididas em blocos. Uma atividade ligada a objetivo e parada há 14 dias recebe um bloco garantido. |
| MOT-4 | Cada item mostra a pontuação e os dois fatores que mais pesaram. |
| MOT-5 | Toda atividade que não coube aparece em uma lista com o motivo: falta de tempo antes do prazo, dependência pendente ou dado incompleto. |
| MOT-6 | O usuário marca uma atividade como perdida e pede um novo plano. O que já foi concluído não muda. Só blocos criados pelo motor e ainda não realizados podem mudar de horário. |

A fórmula, os fatores e a ordem de encaixe estão em `docs/motor.md`.

### Propostas

| ID | Critérios de aceite |
|---|---|
| PRO-1 | Nada muda na agenda antes da aprovação. Aprovar tudo cria todos os itens; recusar não altera nada. O app envia só os identificadores dos itens aceitos; horários e atividades são lidos do banco. **Adiável:** aprovação item por item. |
| PRO-2 | Se um horário foi ocupado ou já passou, nada é gravado até o usuário escolher entre aplicar os demais itens ou gerar outra proposta. Existe no máximo uma proposta pendente; gerar outra substitui a anterior. O mesmo vale para uma atividade concluída, excluída ou com prazo alterado. Aprovar duas vezes não duplica eventos. |
| PRO-3 | O histórico guarda data, itens, situação (executada, recusada, substituída ou expirada) e resultado, e não pode ser editado pelo app. |

### Tela "Hoje"

| ID | Critérios de aceite |
|---|---|
| HOJ-1 | Mostra os eventos do dia em ordem de horário e destaca o próximo. |
| HOJ-2 | Mostra até 5 tarefas por prioridade e separa as atrasadas. |
| HOJ-3 | Mostra as avaliações dos próximos 14 dias. |
| HOJ-4 | Mostra as propostas pendentes e abre a proposta com um toque. |

### Gerais

| ID | Critérios de aceite |
|---|---|
| GER-1 | O tema segue o do aparelho e pode ser trocado nas configurações. |
| GER-2 | Sem internet, as telas já carregadas mostram os dados e a hora da última atualização. As ações de edição ficam bloqueadas, com explicação. Dados com mais de 24 horas recebem aviso, e com mais de 7 dias são apagados do aparelho. |
| GER-3 | Toda tela com dados trata quatro situações: carregando, erro com opção de repetir, vazia e com conteúdo. |
| GER-4 | Para cada tabela com dados pessoais, um teste comprova que o usuário A não lê, altera nem exclui registros do usuário B. |
| GER-5 | O app abre no Safari, pode ser colocado na tela de início e abre em tela cheia. O login e as telas funcionam também no Expo Go. |

## 3. Requisitos não funcionais

| ID | Requisito | Como verificar |
|---|---|---|
| RNF-1 Segurança | Toda rota com dados pessoais exige token válido | Teste sem token, com token vencido e com token adulterado |
| RNF-2 Segurança | Nenhuma credencial no repositório | Verificação automática no GitHub Actions |
| RNF-3 Privacidade | Os logs não guardam senha, token nem conteúdo de tarefas e eventos | Revisão dos logs gerados pelos testes |
| RNF-4 Desempenho | 95% das respostas da API em até 1 segundo, sem contar a inicialização do servidor gratuito | Medição com dados de teste |
| RNF-5 Desempenho | Proposta para 100 tarefas em até 2 segundos | Teste automatizado do motor |
| RNF-6 Usabilidade | Registrar uma tarefa simples em até 10 segundos | Cronometrar 5 registros no celular |
| RNF-7 Datas | Instantes em UTC e exibição no fuso do usuário | Testes perto da meia-noite e com troca de fuso |
| RNF-8 Consistência | Executar uma proposta grava todos os itens confirmados ou nenhum | Teste com falha provocada no meio |
| RNF-9 Recuperação | Cópia semanal cifrada do banco, fora do repositório, conforme `docs/backup.md` | Restaurar uma cópia em banco vazio antes do uso com dados reais |
| RNF-10 Qualidade | Testes e verificação de código passam antes de cada integração | Regra de proteção da branch principal |
| RNF-11 Acessibilidade | Texto acompanha o tamanho de fonte do aparelho, e nenhum estado depende só de cor | Verificação manual em cada tela |
| RNF-12 Limites | A agenda é pedida por período de até 62 dias. As outras listas devolvem 50 itens por página, no máximo 100 | Teste com período maior e com mais de 100 registros |

Os limites de RNF-4 a RNF-6 são metas iniciais. Serão revistos com medições reais.

## 4. Regras da UFU usadas

Fonte: Resolução CONGRAD nº 46/2022, em versão alterada publicada pela Faculdade de Computação.

| Regra | Artigo | Efeito no app |
|---|---|---|
| 100 pontos por componente, em números inteiros | 126 | UNI-3 |
| Até 50 pontos por avaliação em cursos semestrais | 126, § 1º | UNI-3 |
| Aprovação com 60 pontos e 75% de frequência | 127 | UNI-4 e UNI-5 |
| Recuperação para quem tem 75% de frequência e menos de 60 pontos | 141 | Fora do cálculo no MVP |

### Frequência: o que é da norma e o que é decisão nossa

**Na norma**
- O art. 127 exige 75% de frequência nas atividades acadêmicas e não diz se a base é a carga horária total ou as aulas dadas.
- Os arts. 78 e 165 usam a carga horária total, mas tratam de ingressantes e desistência de vaga.
- O art. 143 não permite abonar faltas, salvo exceção prevista em lei.

**No app**
- O limite é calculado sobre a carga horária total, informada pelo usuário.
- O app apresenta o limite como estimativa e não afirma que o aluno está aprovado ou reprovado.
- O cálculo fica em uma única função do módulo Universidade. Se a coordenação confirmar outra base, só ela muda.

Meta, valor máximo por avaliação e frequência mínima são configuráveis em cada disciplina, porque a norma pode mudar.

## 5. Pendências

- Base de cálculo da frequência, a confirmar com a coordenação do curso.
- Horas disponíveis por semana, para decidir sobre os itens adiáveis.
