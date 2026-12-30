# 027. Na web, a sessão fica no armazenamento do navegador

- Situação: Aceita
- Data: 30/12/2026
- Completa: 018

## Contexto

O login do Supabase entrega ao app um token de acesso, válido por cerca de uma hora, e um de renovação. No app nativo, os dois ficam na área protegida do aparelho. Na web, essa área não existe. A decisão 018 citava o custo, mas não comparava alternativas.

## Problema

Onde guardar a sessão na versão web.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Cookie que o código da página não lê (HttpOnly) | Protege melhor contra código malicioso. Exige que a API passe a fazer o login e a renovação, e que app e API fiquem no mesmo domínio, o que os endereços gratuitos não permitem. |
| Só na memória | O usuário precisaria entrar de novo a cada abertura. |

## Decisão

Usar o armazenamento do navegador, que é o padrão da biblioteca do Supabase, e reduzir a chance de um código malicioso rodar na página: sem scripts de terceiros, política de conteúdo restrita e montagem que para se houver código fora dela.

## Justificativa

Há um usuário, e o app não mostra conteúdo escrito por outras pessoas, que é o caminho comum desse ataque.

## Consequências

**Ganhos**
- O mesmo login atende a web e o app nativo.
- A API não guarda sessões.

**Custos**
- Um código malicioso dentro da página conseguiria ler os tokens.
- Depois de sair da conta, um token de acesso já copiado vale até vencer.

## Quando rever

Se o app tiver outros usuários, mostrar conteúdo de terceiros ou passar a usar um domínio próprio.
