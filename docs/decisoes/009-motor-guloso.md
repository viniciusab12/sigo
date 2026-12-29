# 009. Motor determinístico com dois grupos

- Situação: Substituída por 012
- Data: 29/12/2026

## Contexto

O plano precisa ser explicável e repetível. Na simulação, a pontuação sozinha colocou um projeto sem prazo na frente de uma prova da mesma semana.

## Decisão

Usar um algoritmo guloso em Python, sem acesso a banco, rede ou relógio. Primeiro entram atividades com prazo em 7 dias ou atrasadas; depois, as demais. A pontuação ordena cada grupo.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Só a pontuação | Deixou 1h15 da prova sem horário no exemplo de `docs/motor.md`. |
| OR-Tools | Encontra planos melhores, mas é mais difícil de explicar e depurar. |
| Planejamento feito pela IA | Resultado variável e sem garantia de respeitar restrições. |

## Consequências

**Ganhos**
- Cada escolha tem justificativa.
- Testes simples e repetíveis.

**Custos**
- Não garante o melhor plano.
- Em semana cheia, projetos sem prazo ficam para trás.

## Quando rever

Se o uso real mostrar planos claramente ruins com frequência.
