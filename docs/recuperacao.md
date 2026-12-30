# Plano de recuperação de desastres do SIGO

- Versão: 1.0
- Data: 30/12/2026
- Estado: escrito na revisão da etapa 3. A seção 7 separa o que já foi testado
- Caminho no repositório: `docs/recuperacao.md`

Leia só a seção do problema que aconteceu. A regra que vale para todas: **não apague nada antes de ter os dados de volta**.

## 1. Onde está cada coisa

| O que | Onde está | Se sumir |
|---|---|---|
| Código e documentos | GitHub e computador | Baixar do GitHub |
| Dados e contas | Supabase | Última cópia `.sigo` |
| Cópias `.sigo` | Pasta `backups` e Google Drive | Fazer outra |
| Senha da cópia | Gerenciador de senhas | **Ninguém recupera.** Fazer outra cópia com senha nova |
| Senha do banco | Gerenciador de senhas | Trocar no painel do Supabase |
| `DB_PASSWORD` e `CONTEXT_KEY` | `api/.env` e Render | Gerar outras com `configurar_api.py` |
| `mobile/.env` e `mobile/.env.production` | Computador | Refazer a partir de `mobile/.env.example`. São valores públicos |
| `ALLOWED_ORIGINS` | Render | O endereço do app, que está em `publicacao.md` |

Perda máxima aceita: 7 dias, com uma cópia por semana. Prazo para voltar: 1 dia.

## 2. Perda do computador

Os dados não se perdem, porque estão no Supabase. O app publicado continua funcionando.

1. De outro aparelho, encerrar as sessões do computador perdido no GitHub, no Supabase, no Render, na Expo e no Google. Se ele puder ter sido acessado por outra pessoa, siga também a seção 6.
2. No computador novo, instalar Git, Python 3.15 e Node, e baixar o projeto: `git clone https://github.com/viniciusab12/sigo.git`.
3. Seguir `api/README.md` e `mobile/README.md`.
4. Refazer `mobile/.env`, com o endereço e a chave publicável do painel do Supabase, e `mobile/.env.production`, com o endereço da API.
5. Executar `supabase link` e `supabase\configurar_api.py --com-contas`. O script troca a senha da API e a chave.
6. Atualizar `DB_PASSWORD` e `CONTEXT_KEY` no Render. Entre o passo 5 e este, a API publicada fica fora do ar.
7. Baixar a última cópia do Drive e ensaiá-la.

## 3. Perda do banco

Projeto apagado, inacessível ou com dados destruídos.

1. Conferir primeiro se o projeto está só pausado. Nesse caso, basta reativá-lo no painel.
2. Se o banco ainda abre, fazer uma cópia do jeito que está. Ela pode ter dados mais novos que a última.
3. Seguir a seção 4.

## 4. Restaurar em outro ambiente

Antes, ensaie a cópia: `api\.venv\Scripts\python.exe supabase\copia.py ensaiar backups\ARQUIVO.sigo`. O ensaio mostra a data e o número de migrações dela.

1. **Projeto novo.** Criar no Supabase, na região Ohio. O plano gratuito aceita dois projetos ativos. Se não houver vaga, pausar o projeto danificado do SIGO, sem apagá-lo. O projeto da organização `termo` não é do SIGO e não deve ser tocado.
2. **Ligar a pasta:** `npx.cmd supabase link --project-ref CODIGO_NOVO`.
3. **Deixar o banco como no dia da cópia.** Se houver migrações mais novas que ela, tire esses arquivos da pasta por enquanto:

   ```powershell
   mkdir ..\migracoes-novas
   move supabase\migrations\ARQUIVO_NOVO.sql ..\migracoes-novas
   ```

4. **Aplicar as migrações:** `npx.cmd supabase db push --remote`.
5. **Restaurar:** `api\.venv\Scripts\python.exe supabase\copia.py restaurar backups\ARQUIVO.sigo`. Se as migrações não forem as da cópia, o script diz quais sobram ou faltam e não grava nada.
6. **Aplicar o que ficou de fora,** agora sobre os dados: devolver os arquivos e repetir o passo 4.

   ```powershell
   move ..\migracoes-novas\*.sql supabase\migrations
   ```

7. **Segredos novos:** `api\.venv\Scripts\python.exe supabase\configurar_api.py --com-contas`.
8. **Login:** repetir no painel os valores de `supabase/config.jsonc`: cadastro desligado, e-mail confirmado, senha mínima e endereços.
9. **API:** trocar `DB_HOST`, `DB_USER` e `SUPABASE_URL` em `render.yaml`, por pull request, e `DB_PASSWORD` e `CONTEXT_KEY` no painel do Render.
10. **App:** trocar o endereço e a chave publicável em `mobile/.env` e executar `npm.cmd run publish:web`.
11. **Conferir:** executar `supabase\checks\api_automatica.py`, entrar com a conta e comparar a tela Hoje. A senha de login é a mesma, mas é preciso entrar de novo.
12. Atualizar `estado.md` com o código do projeto novo. Só depois de alguns dias de uso, decidir o que fazer com o antigo.

**Por que tirar as migrações novas:** uma migração pode transformar dados. Se ela rodar no banco vazio, os dados da cópia entram depois e nunca passam pela transformação. O ensaio segue essa mesma ordem.

## 5. Migração incorreta

| Situação | O que fazer |
|---|---|
| Deu erro e não aplicou | Nada mudou. Corrigir o arquivo, testar e repetir |
| Aplicou, mas a regra está errada | Criar outra migração que corrige. Nunca editar a que já foi aplicada |
| Aplicou e a API parou | No Render, voltar para a publicação anterior e criar a migração de correção |
| Apagou ou alterou dados | Parar de usar o app, copiar o banco como está e seguir a seção 4 com a cópia feita antes da migração |

No último caso, o que foi registrado depois daquela cópia não volta sozinho. Ele está na cópia do banco danificado, e pode ser redigitado.

## 6. Perda ou vazamento de credenciais

| Credencial | O que fazer |
|---|---|
| Senha da conta do SIGO | **Ainda não há caminho testado.** É a tarefa 4.1, a primeira da etapa 4. Até lá, guardar essa senha no gerenciador. Os dados não se perdem |
| Senha do banco | Trocar no painel, em Database, Settings. A API não usa essa senha e continua no ar |
| `DB_PASSWORD` ou `CONTEXT_KEY` | `configurar_api.py --com-contas` e atualizar o Render |
| Senha da cópia, esquecida | As cópias antigas não abrem mais. Fazer outra hoje, com senha nova no gerenciador |
| Senha da cópia, vazada | Fazer outra cópia com senha nova e apagar as antigas, também do Drive |
| Acesso ao GitHub, Supabase, Render, Expo ou Google | Usar a recuperação de cada serviço |

Se houve vazamento, siga também `seguranca-banco.md`, seção 8.

**Prevenção:** ligar a verificação em duas etapas nessas cinco contas e guardar os códigos de recuperação fora do computador.

## 7. Arquivo de cópia danificado

O script recusa um arquivo alterado, cortado ou aberto com a senha errada, e não grava nada. A mensagem é a mesma nos três casos, porque a cifra não permite distingui-los.

1. Conferir a senha no gerenciador.
2. Baixar o mesmo arquivo do Drive.
3. Se ele também falhar, usar a cópia anterior.
4. Se o banco ainda existir, fazer uma cópia nova agora.

Por isso, guarde pelo menos as **quatro últimas** cópias, no computador e no Drive.

## 8. O que foi testado

| Item | Situação |
|---|---|
| Cópia real criada e ensaiada no Windows | Validado em 29/12/2026 |
| Primeira cópia real, de sete migrações, com a oitava aplicada depois | Validado no Windows em 30/12/2026 |
| Cópia antiga com migração que transforma dados | Testado em banco temporário; repetido no GitHub a cada mudança |
| Restauração com 21 pessoas e cerca de 21 mil linhas | Testado em banco temporário; repetido no GitHub a cada mudança |
| Arquivo alterado, cortado ou com senha errada | Testado |
| Troca de segredos com contas no banco | Testado em banco temporário |
| Restaurar em um projeto novo do Supabase | **Não testado:** falta vaga gratuita |
| Montar tudo em um computador novo | **Não testado** |
