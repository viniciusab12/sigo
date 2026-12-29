# 013. Proposta imutável, conferida no servidor

- Situação: Aceita
- Data: 29/12/2026
- Complementa: 010

## Contexto

A decisão 010 exige aprovação antes de qualquer mudança automática.

## Problema

O texto original permitia entender que o app enviava os horários. Um app alterado poderia gravar dados que o motor não propôs. Também faltava conferir se a atividade tinha mudado.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Aceitar os itens enviados pelo app | Exigiria validar tudo de novo e abriria espaço para alteração indevida. |
| Proposta editável com número de versão | Criaria mais um estado para controlar sem necessidade. |
| Chave de idempotência separada | A situação da proposta, lida com trava, já evita a duplicação. |

## Decisão

O app envia só os identificadores dos itens aceitos. A API lê o resto do banco, trava a proposta e confere horários e atividades antes de gravar. Uma proposta criada nunca é editada; outro plano é outra proposta.

## Justificativa

O identificador passa a indicar exatamente o que o usuário viu. O banco reforça a regra ao não permitir alterar os horários dos itens.

## Consequências

**Ganhos**
- O app não consegue mudar o que foi proposto.
- Repetir a aprovação não duplica eventos.

**Custos**
- Qualquer ajuste exige gerar outra proposta.
- A conferência acrescenta consultas à aprovação.

## Quando rever

Se o usuário quiser ajustar horários dentro da própria proposta.
