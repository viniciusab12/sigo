# 014. A API confere os próprios privilégios ao iniciar

- Situação: Aceita
- Data: 29/12/2026
- Complementa: 004

## Contexto

A proteção por RLS depende da configuração correta de papéis, donos e políticas.

## Problema

Um erro de configuração, como usar a senha administrativa na API, desligaria o RLS sem nenhum sinal.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Confiar só na configuração | O erro passaria despercebido. |
| Só testes automáticos | Eles não examinam a configuração do servidor em produção. |

## Decisão

O papel `pos_api` usa `NOINHERIT` e `NOBYPASSRLS`. Ao iniciar, a API verifica seu papel e as tabelas, e não sobe se encontrar um problema. Todas as tabelas passam pelos testes de isolamento.

## Justificativa

Uma falha de configuração pode comprometer todos os dados. Parar o serviço é um dano menor.

## Consequências

**Ganhos**
- O erro aparece na publicação, antes de afetar dados.
- Consultas fora do procedimento dão erro visível.

**Custos**
- Uma tabela criada sem RLS derruba a API inteira.
- Mais uma consulta a cada início.

## Quando rever

Se a API passar a usar mais de um papel.
