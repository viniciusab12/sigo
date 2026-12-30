# 026. O app é publicado por um comando, só a partir da main

- Situação: Aceita
- Data: 30/12/2026
- Completa: 018

## Contexto

A API é publicada sozinha pelo Render quando a `main` muda. O app web é publicado por um comando no computador do autor. Até a revisão da etapa 3, o comando aceitava qualquer código da pasta, aprovado ou não.

## Problema

Garantir que o app publicado seja sempre o código aprovado, sem guardar uma credencial da Expo no GitHub.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Publicar pelo GitHub Actions | Exige guardar um token da Expo com poder de publicar. Hoje as verificações não usam nenhum segredo. |
| Continuar publicando qualquer código | O app no ar poderia ter algo que falhou nas verificações. |

## Decisão

- `publish:web` começa por uma conferência: o commit precisa ser o mesmo da `main` do GitHub, sem mudança na pasta `mobile`.
- Ao abrir, o app pede a página de novo à hospedagem e se recarrega uma vez se houver versão mais nova.

## Justificativa

O autor publica poucas vezes, e um comando basta. A segunda parte existe porque a hospedagem deixa o navegador reaproveitar a página por até uma hora, o que atrasaria uma correção.

## Consequências

**Ganhos**
- O que está no ar passou pelas verificações.
- Nenhum segredo no GitHub.
- Uma correção chega na abertura seguinte.

**Custos**
- API e app são publicados em momentos diferentes. Uma mudança de rota precisa funcionar com a versão anterior do app.
- É preciso lembrar de publicar.
- Um pedido a mais em cada abertura, e uma recarga na primeira abertura depois de publicar.

## Quando rever

Se o app for publicado toda semana, se outra pessoa passar a publicar ou se o autor esquecer de publicar mais de uma vez.
