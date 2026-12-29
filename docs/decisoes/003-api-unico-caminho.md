# 003. A API é o único caminho para os dados

- Situação: Aceita
- Data: 29/12/2026

## Contexto

O Supabase permite que o app leia e grave direto nas tabelas. O SIGO tem regras que não cabem no banco, como revalidar propostas.

## Decisão

O app usa o Supabase apenas para o login. Toda leitura e gravação passa pelo FastAPI. As tabelas ficam no esquema `pos`, que não é exposto pela API automática do Supabase.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| App direto no Supabase | Menos código, mas espalha regras entre app e banco e dificulta incluir o motor e a IA. |
| Caminho misto | Leituras diretas e gravações pela API. Mais rápido, porém com duas formas de acesso para proteger e testar. |

## Consequências

**Ganhos**
- Regras em um só lugar.
- O app não depende do formato das tabelas.

**Custos**
- Mais código para operações simples.
- Se a API cair, nada é gravado.

## Quando rever

Se a API virar gargalo em consultas simples.
