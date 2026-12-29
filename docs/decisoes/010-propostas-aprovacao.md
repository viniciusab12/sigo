# 010. Toda mudança automática passa por proposta aprovada

- Situação: Aceita
- Data: 29/12/2026

## Contexto

O sistema deve ajudar sem tirar do usuário o controle da agenda. No futuro, a IA também vai sugerir mudanças.

## Decisão

Motor e IA só criam propostas. A execução exige aprovação, confere a agenda outra vez e grava todos os itens confirmados ou nenhum. Mudanças feitas à mão não passam por esse fluxo.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Aplicar direto e permitir desfazer | Mais ágil, mas a agenda mudaria sem aviso. |
| Um fluxo para o motor e outro para a IA | Duplicaria regras de segurança. |

## Consequências

**Ganhos**
- A IA nunca altera dados sozinha.
- Histórico completo das decisões.

**Custos**
- Um passo a mais para o usuário.

## Quando rever

Se o usuário aprovar quase tudo sem ler, avaliar aprovação mais rápida, sem remover a etapa.
