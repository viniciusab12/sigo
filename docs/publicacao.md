# Publicação do SIGO

- Data: 30/12/2026
- Estado: em uso desde 29/12/2026
- Caminho no repositório: `docs/publicacao.md`

| Parte | Serviço | Plano | Endereço |
|---|---|---|---|
| API | Render, na região Ohio | Gratuito, sem cartão | https://sigo-api-f4vg.onrender.com |
| App | Expo Hosting | Gratuito | https://sigo-viniciusab12.expo.app |
| Banco e login | Supabase, na região Ohio | Gratuito | |

## API

O arquivo `render.yaml` descreve o serviço. O Render publica sozinho cada mudança da `main` que passou nas verificações do GitHub.

Três valores são digitados no painel e nunca entram no repositório: `DB_PASSWORD`, `CONTEXT_KEY` e `ALLOWED_ORIGINS`. Os dois primeiros são os mesmos de `api/.env`.

**Limites do plano gratuito**
- O Render suspende a API depois de 15 minutos sem pedidos, e a retomada leva cerca de um minuto. O app avisa.
- São 750 horas por mês, o bastante para um serviço ligado o mês inteiro.
- Se um limite for passado, o serviço é suspenso até o mês seguinte. Sem cartão cadastrado, não há cobrança.

## App

Na pasta `mobile`:

```powershell
npm.cmd run publish:web
```

O comando confere se o código é o da `main` do GitHub, monta a versão web, acrescenta a política de segurança e envia. Se houver mudança na pasta `mobile` que não passou pelo GitHub, ele para sem publicar. O endereço da API fica em `mobile/.env.production`.

### Quando a versão nova chega ao celular

A hospedagem deixa o navegador reaproveitar a página por até uma hora. Por isso, ao abrir, o app pede a página de novo e se recarrega uma vez se o código mudou (`src/lib/latest-version.ts`). Sem internet, ele continua com a versão que abriu.

### Política de segurança da página

`scripts/finish-web.mjs` grava na página uma lista do que ela pode fazer: carregar código só do próprio endereço e conversar só com a API e o Supabase. Em teste no navegador, foram bloqueados o envio do token para outro endereço, um script injetado e uma imagem externa.

A montagem também para se a página tiver código que a política bloquearia. Sem isso, uma atualização do Expo poderia publicar uma tela em branco. O GitHub executa a mesma montagem em cada pull request.

**Limitação:** a política fica dentro da página, e não em um cabeçalho do servidor. Por isso, ela não impede que outro site exiba o SIGO dentro de uma moldura.

## Na tela de início do iPhone

1. Abrir o endereço no Safari.
2. Tocar em compartilhar e em **Adicionar à Tela de Início**.

## Se algo der errado

| Situação | O que fazer |
|---|---|
| A API não inicia | Ler o log no painel do Render. A checagem do banco diz qual proteção falhou |
| Versão nova com defeito | No Render, voltar para a publicação anterior; no app, `eas deploy:alias` aponta para a anterior |
| Suspeita de vazamento | Seguir `seguranca-banco.md`, seção 8 |
