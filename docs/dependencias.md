# Dependências entre tarefas

- Versão: 1.0
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/dependencias.md`

Este documento define o que a API vai fazer na etapa 4. O procedimento foi ensaiado nos testes do banco, mas a API não existe.

## 1. O problema

Se A depende de B, B depende de C e C passa a depender de A, nenhuma das três pode começar. O motor deixaria todas de fora para sempre.

## 2. Procedimento ao criar "T depende de D"

Tudo acontece em uma transação:

1. Se T e D são a mesma tarefa, recusar.
2. Conferir que as duas existem, são do usuário e não foram excluídas.
3. Travar a linha do perfil do usuário.
4. Ler as dependências do usuário e montar um grafo: cada tarefa aponta para aquelas de que depende.
5. Partir de D e seguir as ligações, em largura, guardando as tarefas já visitadas.
6. Se T for encontrada, a nova ligação fecharia um ciclo. Recusar e mostrar o caminho.
7. Se não, gravar.

**Por que partir de D:** se, seguindo o que D exige, chega-se a T, então D já depende de T. Fazer T depender de D fecharia o círculo.

**Por que travar o perfil:** sem a trava, dois pedidos simultâneos, "A depende de B" e "B depende de A", não veriam um ao outro, e os dois entrariam. O ensaio reproduziu isso. Com a trava, o segundo espera, vê o primeiro e é recusado.

O custo cresce com o número de tarefas e ligações do usuário, que é pequeno. Não é preciso biblioteca.

## 3. Resposta de erro

Código 409, com o caminho em ordem:

```json
{
  "code": "dependency_cycle",
  "message": "Esta ligação criaria um círculo: C depende de A, que depende de B, que depende de C.",
  "details": [{ "task_id": "...", "title": "C" }, { "task_id": "...", "title": "A" }, { "task_id": "...", "title": "B" }]
}
```

## 4. O que o banco garante

| Regra | Onde |
|---|---|
| Uma tarefa não depende de si mesma | Restrição da tabela |
| A mesma ligação não se repete | Chave primária |
| As duas tarefas são do mesmo usuário | Chaves estrangeiras com `user_id` |
| Não há ciclos | API, com a trava |

Um gatilho no banco também poderia recusar ciclos. Ele repetiria a regra em outra linguagem e ainda precisaria da mesma trava. Como a API é o único caminho para os dados, a regra fica em um só lugar.

**Segunda barreira:** o motor não pode travar se encontrar um ciclo. Ele deve informar "dependência pendente" para as tarefas envolvidas.

## 5. Testes que a API precisará ter

1. Ciclo de duas, de três e de muitas tarefas.
2. Duas tarefas que dependem da mesma terceira, o que é válido.
3. Pedidos simultâneos em sentidos opostos.
4. Ligação com tarefa excluída ou de outro usuário, que recebe 404.
5. O motor termina mesmo com um ciclo inserido direto no banco de teste.
