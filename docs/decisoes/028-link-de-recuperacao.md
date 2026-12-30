# 028. O link de recuperação de senha funciona em qualquer navegador

- Situação: Aceita
- Data: 30/12/2026
- Completa: 027

## Contexto

O login do SIGO usa o fluxo PKCE: o link do e-mail traz um código que só serve ao navegador que fez o pedido.

## Problema

No iPhone, o SIGO aberto pelo ícone, o Safari e o navegador do Gmail podem guardar dados separados. Quem pedisse o link em um deles e o abrisse em outro não conseguiria trocar a senha.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Manter o PKCE também aqui | Falha justamente no uso mais comum, pelo ícone |
| Código digitado no app | O Supabase não deixa mudar o texto do e-mail em projetos gratuitos criados desde 03/06/2026 |
| Serviço próprio de envio de e-mail | Permite o código, mas exige mais uma conta e mais uma senha para proteger |

## Decisão

Só a recuperação de senha usa o fluxo implícito, em um cliente separado do login. O link traz um acesso temporário no próprio endereço, depois do sinal `#`, parte que o navegador não envia ao servidor da página.

Cuidados:
- o acesso é lido e tirado do endereço antes de o Expo Router carregar. Ele memoriza o endereço e o escreveria de volta;
- fica guardado só na aba, até a senha ser trocada ou a pessoa cancelar. O iPhone pode recarregar a página enquanto ela busca a senha em outro app;
- o cliente da recuperação não guarda sessão. Abrir um link não muda quem está conectado;
- ao trocar a senha, as sessões de todos os aparelhos são encerradas.

## Justificativa

Quem pode ler o e-mail já pode trocar a senha, com qualquer um dos fluxos. O que se perde é a proteção contra alguém que obtenha só o link, antes de ele ser usado. Ele vence e só funciona uma vez.

## Consequências

**Ganhos**
- A recuperação funciona a partir do ícone, do Safari e do Gmail.
- Sem serviço novo, sem custo e sem mudança no painel.

**Custos**
- Um segundo cliente do Supabase no app.
- A entrada do app passa a ser `mobile/index.js`, e a ordem das linhas dele importa.
- Um programa de e-mail que abra links sozinho pode gastar o link antes da pessoa.

## Quando rever

Se o SIGO passar a ter envio próprio de e-mail, ou se o cadastro for aberto a outras pessoas.
