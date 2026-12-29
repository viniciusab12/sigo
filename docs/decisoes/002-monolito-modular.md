# 002. Monólito modular no backend

- Situação: Aceita
- Data: 29/12/2026

## Contexto

O sistema terá vários módulos que compartilham dados, um único desenvolvedor e poucos usuários.

## Decisão

Manter um só programa, dividido em módulos. Um módulo só acessa outro pelo `service.py`, e as dependências seguem um único sentido.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Microsserviços | Exigem rede, publicação e monitoramento separados, sem benefício neste tamanho. |
| Monólito sem divisão | Mais rápido no início, mas os módulos se misturam e ficam difíceis de testar. |

## Consequências

**Ganhos**
- Uma publicação e um banco.
- Uma transação pode envolver vários módulos.

**Custos**
- As fronteiras dependem de disciplina e revisão.
- Uma falha grave derruba tudo.

## Quando rever

Se um módulo precisar de recursos ou publicação muito diferentes dos demais.
