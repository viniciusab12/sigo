# 019. O usuário informado ao banco é assinado pela API

- Situação: Aceita
- Data: 29/12/2026
- Ajusta: 004 e 017

## Contexto

O RLS precisa saber quem é o usuário. A API informava o identificador em uma configuração da transação, `pos.user_id`.

## Problema

O próprio papel `pos_user` pode mudar essa configuração. Com uma única consulta mal escrita na API, um teste leu a tarefa de outro usuário, apesar do RLS.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Manter e confiar nos parâmetros | O RLS deixaria de proteger justamente quando há um erro. |
| Conferir o token do Supabase no banco | O pgcrypto não confere assinaturas de chave assimétrica. |
| Acesso só por funções | Uma função por operação, com regras repetidas. |
| Definir o contexto uma vez por transação | Exige gravar em tabela a cada pedido. |

## Decisão

A API envia usuário, validade de 60 segundos e um HMAC-SHA256. O banco confere a assinatura com uma chave que os papéis da API não conseguem ler.

## Justificativa

Impede a falsificação mesmo com SQL livre, usa recursos disponíveis no Supabase e exige pouco código.

## Consequências

**Ganhos**
- Uma injeção de SQL não alcança dados de outros usuários.
- Um contexto falso gera erro visível.

**Custos**
- Mais um segredo para guardar e trocar.
- Cerca de 0,15 ms a mais por consulta no teste.
- Relógios da API e do banco precisam estar próximos.

## Quando rever

Se o PostgreSQL do Supabase passar a conferir diretamente o token de login.
