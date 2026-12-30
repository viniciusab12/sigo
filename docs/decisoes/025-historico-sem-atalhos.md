# 025. O banco protege o histórico em todos os caminhos

- Situação: Aceita
- Data: 29/12/2026
- Completa: 013 e 021

## Contexto

As decisões 013 e 021 diziam que o banco impede reescrever propostas decididas e blocos realizados. O relatório da etapa 3 repetiu isso.

## Problema

A revisão da etapa 3 mostrou que não era verdade. Com o papel `pos_user`, cinco ações funcionavam:

1. incluir um item em uma proposta já executada;
2. aceitar um item depois da decisão;
3. ligar um bloco a uma tarefa excluída ou diferente;
4. mover um bloco realizado para o futuro;
5. apagar esse bloco em seguida.

Nenhuma alcança dados de outra pessoa, e a API atual não tem rota que as permita. O risco começaria na etapa 4. Elas contrariam os requisitos MOT-6 e PRO-3.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Conferir só na API | Uma rota nova poderia esquecer a regra, o mesmo motivo da decisão 021. |
| Tirar do `pos_user` a permissão de alterar eventos | O usuário precisa editar os próprios compromissos e mover blocos futuros. |
| Tabela separada para o histórico | Duplicaria os dados e exigiria mudar o modelo. |

## Decisão

Quatro gatilhos, em uma migração nova que não altera tabelas nem dados:

- itens só mudam enquanto a proposta está pendente;
- a atividade de um bloco não muda;
- o evento e o bloco não se separam;
- o horário de um bloco não muda depois que ele começa.

A mesma migração limita cada conexão da API a 10 segundos por consulta, 5 de espera por trava e 30 de transação parada.

## Consequências

**Ganhos**
- A regra vale para qualquer rota futura.
- Uma consulta presa não ocupa o banco indefinidamente.

**Custos**
- Ao aprovar, a API precisa responder os itens antes de mudar a situação da proposta.
- Corrigir o horário de um bloco já iniciado não é possível. Quem errou marca o bloco como perdido.
- Mais regras para traduzir em mensagens claras.

## O que continua permitido

Editar o local de um bloco realizado, marcá-lo como perdido, mover ou fixar o que não começou, editar os próprios compromissos de qualquer data e reativar uma tarefa excluída.

## Quando rever

Se o uso real mostrar necessidade de corrigir o horário do que foi feito.
