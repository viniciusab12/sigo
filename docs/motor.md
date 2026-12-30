# Regras do motor de planejamento do SIGO

- Versão: 1.2
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/motor.md`
- Depende de: `docs/requisitos.md` 0.3 e `docs/casos-de-uso.md` 0.1

Tudo neste documento está **planejado**. O motor começa na etapa 6. O exemplo da seção 7 foi conferido com um rascunho de simulação, que não faz parte do produto.

## 1. O que o motor faz

Recebe a hora atual, as atividades, a agenda e as preferências. Devolve uma proposta para os próximos 7 dias e a lista do que não coube. Com as mesmas entradas, o resultado é sempre o mesmo.

O trabalho tem três passos:
1. Encontrar os horários livres.
2. Ordenar as atividades.
3. Encaixar cada atividade no primeiro horário válido.

## 2. Horários livres (restrições)

Uma restrição nunca é trocada por pontos. Um horário só é livre se:

- estiver entre agora e 7 dias depois, com início arredondado para os próximos 15 minutos;
- estiver fora do horário de sono;
- não se sobrepuser a nenhum evento;
- respeitar o intervalo mínimo antes e depois de outras atividades;
- couber no limite diário.

O limite diário soma tudo o que o motor planeja no dia, incluindo blocos já aprovados.

| Preferência | Valor inicial |
|---|---|
| Intervalo entre atividades | 15 minutos |
| Bloco mínimo | 30 minutos |
| Bloco máximo | 2 horas |
| Limite diário | 3 horas |

Um bloco só pode ser menor que o mínimo se terminar a atividade.

Refeições, academia e lazer só são respeitados se estiverem na agenda como eventos.

## 3. Atividades que entram no cálculo

- **Tarefas** pendentes, com duração informada.
- **Avaliações** futuras, com horas de estudo informadas.

**Horas restantes** = horas estimadas − horas realizadas − horas em blocos futuros já aprovados.

Um bloco passado conta como realizado, a menos que o usuário o marque como perdido.

## 4. Pontuação

Cada fator vai de 0 a 1. A pontuação vai de 0 a 100:

**P = 100 × (0,30·U + 0,25·I + 0,20·G + 0,15·D + 0,10·A)**

| Fator | Tarefa | Avaliação |
|---|---|---|
| **U**, urgência | 1 − dias até o prazo ÷ 14, nunca abaixo de 0. Sem prazo: 0. Atrasada: 1 | Igual |
| **I**, importância | (importância − 1) ÷ 4 | Valor em pontos ÷ 50, no máximo 1 |
| **G**, impacto nos objetivos | Peso do objetivo ÷ 5. Sem objetivo, ou com ele encerrado ou excluído: 0 | Pontos que faltam para a meta ÷ pontos ainda possíveis, entre 0 e 1 |
| **D**, dedicação | Média entre horas restantes ÷ 8 (no máximo 1) e (dificuldade − 1) ÷ 4 | Igual, com dificuldade 3 |
| **A**, atraso acumulado | Horas em blocos perdidos ÷ horas estimadas, no máximo 1 | Igual |

**Por que U e A não contam a mesma coisa duas vezes:** U olha só para o prazo. A olha só para blocos perdidos. Uma tarefa vencida que nunca teve bloco perdido tem A = 0.

**Casos especiais de G em avaliações:** meta já atingida vale 0. Meta que não pode mais ser atingida nas avaliações regulares vale 1.

## 5. Ordem de encaixe

As atividades são separadas em dois grupos:

1. **Com prazo nos próximos 14 dias, ou atrasadas.** Ordenadas pelo prazo, do mais próximo ao mais distante.
2. **Todas as outras.** Ordenadas pela maior pontuação.

O grupo 1 é encaixado primeiro. No grupo 1, a pontuação desempata prazos iguais. No grupo 2, o prazo mais próximo desempata pontuações iguais. Se ainda houver empate, vem antes a atividade criada primeiro.

**Atrasadas:** para a ordem, uma tarefa vencida conta como se vencesse em 3 dias. Ela não passa à frente do que vence antes disso, mas também não é esquecida.

**Dependências:** a tarefa que bloqueia outra herda o prazo e a pontuação da bloqueada, quando forem mais urgentes. A tarefa dependente só pode começar depois do fim da anterior.

### Bloco garantido

Uma atividade pode ficar para sempre no fim da fila em um semestre cheio. Para evitar isso, antes do grupo 1 o motor reserva um bloco para, no máximo, uma atividade por proposta. Ela precisa cumprir todas as condições:

- está no grupo 2;
- está ligada a um objetivo ativo;
- está há 14 dias ou mais sem bloco realizado ou aprovado, contados do último bloco ou, se nunca teve, da criação.

Se houver mais de uma, vale a maior pontuação. O bloco tem 1 hora, ou menos se faltar menos. Ele ocupa o **último** horário livre do período em que couber, para atrapalhar pouco o que vence antes.

## 6. Encaixe

Para cada atividade, na ordem:

1. Procura o primeiro horário livre antes do prazo.
2. Cria um bloco do maior tamanho possível, sem passar das horas restantes, do bloco máximo, do horário livre nem do limite diário.
3. Reserva o intervalo depois do bloco.
4. Repete até acabar as horas ou os horários.
5. Se sobrarem horas, registra a quantidade e o motivo.

**Atrasadas:** uma tarefa vencida pode usar qualquer horário livre, na sua ordem, e aparece identificada como atrasada. Uma avaliação que já ocorreu sai do cálculo.

### Motivos de "não coube"

| Motivo | Quando |
|---|---|
| Falta de tempo antes do prazo | O prazo está nos próximos 7 dias e os horários livres acabaram antes dele |
| Sem horário nos próximos 7 dias | O prazo é posterior, ou não existe, e o período está cheio |
| Dependência pendente | A tarefa anterior não pôde ser concluída no plano |
| Dado incompleto | Falta a duração |

O app mostra o motivo, a quantidade que faltou e uma ação possível: aumentar o limite diário, reduzir as horas estimadas, mudar o prazo ou completar o cadastro. Exemplo: "Faltaram 15 minutos da Prova de CD2 antes de sexta, 8h. Você pode aumentar o limite de terça."

### Blocos já aprovados

1. Primeiro, o motor mantém os blocos aprovados e encaixa só o que falta.
2. Se algo com prazo não couber, ele tenta refazer os próprios blocos futuros que não foram fixados pelo usuário.
3. Se isso ajudar, o app mostra o antes e o depois. Nada muda sem aprovação.

## 7. Exemplo calculado à mão

**Situação:** segunda-feira, 8h. Preferências iniciais.

| Atividade | Prazo | Horas | Dados |
|---|---|---|---|
| Prova de CD2 | Sexta, 8h | 4 | Vale 30 pontos; faltam 18 dos 40 ainda possíveis |
| Relatório | Quinta, 20h | 2 | Importância 4, dificuldade 2, 1 hora perdida, sem objetivo |
| Portfólio | Sem prazo | 3 | Importância 5, dificuldade 4, objetivo de peso 5 |

### Passo 1: fatores

| Atividade | U | I | G | D | A |
|---|---|---|---|---|---|
| Prova | 1 − 4/14 = 0,714 | 30/50 = 0,60 | 18/40 = 0,45 | (4/8 + 2/4)/2 = 0,50 | 0 |
| Relatório | 1 − 3,5/14 = 0,75 | 3/4 = 0,75 | 0 | (2/8 + 1/4)/2 = 0,25 | 1/2 = 0,50 |
| Portfólio | 0 | 4/4 = 1 | 5/5 = 1 | (3/8 + 3/4)/2 = 0,5625 | 0 |

### Passo 2: pontuação

| Atividade | Conta | P |
|---|---|---|
| Prova | 21,43 + 15,00 + 9,00 + 7,50 + 0 | **52,93** |
| Relatório | 22,50 + 18,75 + 0 + 3,75 + 5,00 | **50,00** |
| Portfólio | 0 + 25,00 + 20,00 + 8,44 + 0 | **53,44** |

### Passo 3: ordem

Grupo 1, por prazo: Relatório (quinta) e Prova (sexta). Grupo 2: Portfólio. Nenhuma atividade está parada há 14 dias, então não há bloco garantido.

### Passo 4: encaixe

| Dia | Livre | Proposta |
|---|---|---|
| Segunda | 19h às 21h | Relatório, 19h às 21h |
| Terça | 19h às 22h | Prova, 19h às 21h e 21h15 às 22h |
| Quarta | Nenhum horário | - |
| Quinta | 19h às 20h | Prova, 19h às 20h |
| Sexta | 14h às 18h | Portfólio, 14h às 16h e 16h15 às 17h15 |
| Sábado | 9h às 12h | Livre |

**Não coube:** 15 minutos da Prova, por falta de tempo antes do prazo.

**Justificativa da Prova:** "Vence na sexta, às 8h. Pontuação 52,9; pesaram mais a urgência (21,4) e a importância (15,0)."

### Por que a ordem mudou

A versão 1.0 usava 7 dias no grupo 1 e ordenava pela pontuação. Ela falhava nestes casos:

| Caso | Versão 1.0 | Versão 1.1 |
|---|---|---|
| Prova em 8 dias (8h) e portfólio sem prazo (8h) | Faltam 3h15 da prova | Faltam 3h15 do portfólio |
| Relatório na terça (2h) e prova na sexta (4h) | O relatório fica sem horário | Os dois cabem |

Ordenar por prazo é uma regra clássica, chamada EDF (Earliest Deadline First). Em uma situação ideal, sem limite diário nem intervalos, ela encontra um plano sem atrasos sempre que existe um. Com as nossas restrições, essa garantia não vale por completo, mas o resultado melhora.

Comparação em 2.000 semanas sorteadas, com o grupo 1 de 14 dias nas duas colunas:

| | Ordem por pontuação | Ordem por prazo |
|---|---|---|
| Semanas com algo faltando antes do prazo | 1.164 | 763 |
| Semanas em que foi a pior das duas | 779 | 127 |

São dados fictícios de um rascunho. Eles comparam as regras e não preveem o resultado no uso real.

### Exemplo do bloco garantido

Semana com 13 horas livres, 14 horas de estudo para uma prova no 8º dia e um portfólio de 3 horas.

| | Sem bloco garantido | Portfólio parado há 14 dias |
|---|---|---|
| Prova, faltam | 1h15 | 2h15 |
| Portfólio, faltam | 3h | 2h |

A hora do portfólio sai da prova, que ainda tem mais um dia. Esse é o custo da regra.

## 8. Limitações conhecidas

- **Não garante o melhor plano.** O motor escolhe um encaixe por vez e não volta atrás. Pode existir uma combinação melhor que ele não encontre.
- **Os pesos influenciam menos o que tem prazo.** Se nem tudo couber, perde quem vence depois, mesmo que seja mais importante. Uma melhoria simples é montar o plano pelas duas ordens e escolher o que perde menos; na simulação, o ganho extra foi pequeno.
- **O bloco garantido pode tirar tempo de estudo.** Ele pode ser desligado nas preferências.
- **Não distingue horários bons e ruins.** Estudar às 21h vale o mesmo que às 9h.
- **Depende das estimativas do usuário.** Horas erradas geram um plano errado.
- **Pesos e divisores são um ponto de partida.** Os valores 14 dias, 3 dias, 1 hora garantida, 8 horas e 50 pontos foram escolhidos por julgamento e serão revistos com o uso.

O OR-Tools só será avaliado se propostas reais forem recusadas com frequência por causa da ordem.

## 9. Testes que saem deste documento

1. O exemplo da seção 7 produz exatamente esses fatores, pontuações e horários.
2. Os dois casos da tabela "Por que a ordem mudou" produzem o resultado da versão 1.1.
3. Nenhum bloco se sobrepõe a evento, sono ou intervalo, nem passa do limite diário.
4. Fora as tarefas já atrasadas, nenhum bloco termina depois do prazo.
5. Horas encaixadas mais horas que não couberam é igual às horas restantes.
6. A mesma entrada, em qualquer ordem, produz a mesma proposta.
7. Pesos que não somam 100% são recusados.
8. Uma dependência circular é recusada antes do cálculo.
9. Uma atividade parada há 13 dias não recebe bloco garantido; com 14 dias, recebe só um.
10. Uma tarefa atrasada fica depois do que vence em até 3 dias.
