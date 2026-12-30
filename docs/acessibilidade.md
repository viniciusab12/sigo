# Acessibilidade do SIGO: roteiro de testes manuais

- Versão: 1.0
- Data: 30/12/2026
- Estado: em uso; teste 1.3 executado no iPhone
- Caminho no repositório: `docs/acessibilidade.md`

O requisito RNF-11 pede que o texto acompanhe a fonte do aparelho e que nenhum estado dependa só de cor. Parte disso só uma pessoa consegue conferir. Repita este roteiro ao fim de cada etapa que mudar telas.

**Como registrar:** em cada linha, escreva **passou**, **falhou** ou **não testado**, com a data e o aparelho.

## Como o app funciona

- **App nativo:** o sistema aumenta o texto sozinho.
- **Versão web:** os tamanhos são relativos (`rem`). No iPhone e no iPad, a base é o tamanho de texto escolhido em Ajustes. Em outros aparelhos, é o tamanho definido no navegador.
- **Campos:** o texto nunca fica menor que 16 px, porque abaixo disso o Safari amplia a página ao tocar.
- **Cores:** um teste automático exige contraste de 4,5 para 1 nos textos e de 3 para 1 no contorno dos campos, nos dois temas.

## 1. Tamanho do texto, no iPhone

Ajustes, Tela e Brilho, Tamanho do Texto. Para tamanhos maiores: Ajustes, Acessibilidade, Tela e Tamanho do Texto, Texto Maior. Recarregue o SIGO depois de mudar.

| Nº | Teste | Esperado | Resultado |
|---|---|---|---|
| 1.1 | Menor tamanho | O texto diminui, e tocar em um campo não amplia a página | |
| 1.2 | Tamanho padrão | Tela normal | |
| 1.3 | Maior tamanho comum | O texto cresce, sem corte e sem rolagem para o lado | Passou no login, em 30/12/2026, no iPhone do autor |
| 1.4 | Maior tamanho de acessibilidade | Tudo continua legível, com rolagem para baixo | |

## 2. Leitor de tela, no iPhone (VoiceOver)

Ajustes, Acessibilidade, VoiceOver. Um toque lê o item, dois toques acionam, e deslizar para o lado passa ao próximo.

| Nº | Teste | Esperado | Resultado |
|---|---|---|---|
| 2.1 | Percorrer o login | Lê título, "E-mail, campo de texto", "Senha, campo de texto seguro" e os botões, nesta ordem | |
| 2.2 | Entrar com a senha errada | A mensagem de erro é lida sem precisar procurá-la | |
| 2.3 | Percorrer a tela Hoje | Lê os títulos como cabeçalhos e cada preferência com o valor | |
| 2.4 | Abrir com a API parada | Anuncia o carregamento e o aviso de que o servidor está iniciando | |

## 3. Teclado, no computador

| Nº | Teste | Esperado | Resultado |
|---|---|---|---|
| 3.1 | Tab pela tela de login | Passa por e-mail, senha e botões, na ordem, com contorno visível | |
| 3.2 | Enter no campo de senha | Entra na conta | |
| 3.3 | Espaço ou Enter em um botão | Aciona o botão | |

## 4. Telas e ampliação

| Nº | Teste | Esperado | Resultado |
|---|---|---|---|
| 4.1 | iPhone deitado | Dá para rolar até o último botão | |
| 4.2 | Navegador do computador com zoom de 200% e de 400% | Sem corte e sem rolagem para o lado | |
| 4.3 | Teclado do iPhone aberto | O campo em uso continua visível | |

## 5. Temas e cores

| Nº | Teste | Esperado | Resultado |
|---|---|---|---|
| 5.1 | Trocar entre claro e escuro com o app aberto | As cores mudam, e tudo continua legível | |
| 5.2 | Ajustes, Acessibilidade, Filtros de Cor, Tons de Cinza | Erros e botões continuam compreensíveis | |

## 6. O que já foi testado de forma automática

Em 30/12/2026, no Chrome, com a API e o login imitados:

- base de texto de 14, 16, 17, 28 e 53 px, em telas de 320 e 390 px: nenhuma rolagem para o lado, no login e na tela Hoje;
- contraste das cores nos dois temas, repetido no GitHub a cada mudança.

O Chrome não imita o ajuste de texto do iPhone. A parte 1 é a única prova disso.
