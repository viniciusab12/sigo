# 016. Cópia semanal cifrada, feita fora do GitHub

- Situação: Aceita
- Data: 29/12/2026
- Complementa: 011

## Contexto

O plano gratuito do Supabase não inclui backup.

## Problema

A decisão 011 citava uma exportação semanal, sem dizer o que copiar, onde guardar nem como restaurar.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| GitHub Actions | O repositório é público, e os arquivos poderiam ser baixados por outras pessoas. |
| Plano pago do Supabase | Resolve, mas gera custo antes de o app provar utilidade. |
| Copiar só o esquema `pos` | Sem as contas, os dados restaurados em outro projeto ficariam sem dono. |

## Decisão

Gerar a cópia no computador do autor, com o esquema `pos` e as contas, cifrar e guardar em nuvem pessoal. Fazer isso toda semana e antes de cada migração. Testar a restauração antes de usar dados reais.

## Justificativa

Protege contra perda sem custo mensal e sem expor dados.

## Consequências

**Ganhos**
- Os dados podem ser recuperados em outro projeto.

**Custos**
- Até 7 dias de registros podem se perder.
- Depende de o computador estar ligado e do hábito do autor.

## Quando rever

Se outra pessoa passar a usar o app ou se duas cópias semanais falharem.
