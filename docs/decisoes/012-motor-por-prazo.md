# 012. Motor ordenado por prazo, com bloco garantido

- Situação: Aceita
- Data: 29/12/2026
- Substitui: 009

## Contexto

A decisão 009 separava as atividades em dois grupos, com corte em 7 dias, e ordenava cada grupo pela pontuação.

## Problema

Uma prova no 8º dia perdia para um projeto sem prazo. Uma prova na sexta tomava o lugar de um relatório de terça, mesmo havendo tempo para os dois. Em semestre cheio, atividades sem prazo nunca aconteciam.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Manter a decisão 009 | Falhou nos dois casos simulados. |
| Calcular pelas duas ordens e escolher a melhor | O ganho extra na simulação foi pequeno. Fica como primeira evolução. |
| OR-Tools | Os casos encontrados se resolvem mudando a ordem. |

## Decisão

O primeiro grupo reúne o que vence em até 14 dias ou está atrasado, ordenado pelo prazo. O segundo é ordenado pela pontuação. Antes deles, uma atividade ligada a objetivo e parada há 14 dias recebe um bloco de até 1 hora.

## Justificativa

Em 2.000 semanas sorteadas, as que tinham algo faltando antes do prazo caíram de 1.164 para 763. O algoritmo continua determinístico e fácil de explicar.

## Consequências

**Ganhos**
- Menos prazos perdidos na simulação.
- Objetivos sem prazo avançam mesmo em semana cheia.

**Custos**
- Os pesos influenciam menos o que tem prazo.
- Se nem tudo couber, perde quem vence depois, mesmo que seja mais importante.
- O bloco garantido pode tirar 1 hora de uma prova.

## Quando rever

Se propostas reais forem recusadas com frequência por causa da ordem.
