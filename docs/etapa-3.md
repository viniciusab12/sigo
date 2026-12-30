# Etapa 3: ambiente e primeiro caminho completo

- Data: 29/12/2026, com nota de 30/12/2026
- Estado: concluída e revisada; relatório 1.1 aguarda validação
- Caminho no repositório: `docs/etapa-3.md`

**Nota de 30/12/2026:** este documento registra o que foi feito em 29/12/2026, com os números daquele dia. A revisão técnica mudou parte disso. Os números atuais estão em `revisao-etapa-3.md` e no relatório, versão 1.1.

**Objetivo:** abrir o SIGO no iPhone, entrar com uma conta e ver um dado que veio do banco, passando pela API, com tudo publicado de graça. Ainda sem agenda nem tarefas.

Fazer esse caminho antes dos módulos mostra cedo se as partes conversam entre si.

| Tarefa | Entrega | Pronta quando |
|---|---|---|
| 3.1 Ferramentas e repositório | Programas instalados e projeto no GitHub | Os comandos de versão respondem e o repositório está publicado |
| 3.2 Banco no Supabase | Projeto criado e migrações aplicadas | A checagem com `pos_api` volta vazia e a API automática não acessa `pos` |
| 3.3 Base da API | Configuração, transação com usuário assinado, token, checagem ao iniciar e perfil | Os testes de token e de isolamento passam pela API |
| 3.4 Base do app | Login e tela Hoje com o perfil | Funciona no Safari e no Expo Go |
| 3.5 Verificações automáticas | GitHub Actions com testes e busca por credenciais | Um erro proposital é barrado no pull request |
| 3.6 Publicação | API e versão web no ar | O iPhone abre o app com o computador desligado |
| 3.7 Cópia de segurança | Script e teste de restauração | Uma cópia é restaurada com sucesso |
| 3.8 Fechamento | Relatório em PDF | Validação do autor |

## Fora desta etapa

Agenda, tarefas, universidade, motor e qualquer dado pessoal real. Os dados reais só entram depois da tarefa 3.7.

## Pendências que bloqueiam

| Pendência | Bloqueia |
|---|---|
| Nenhuma no momento | |

## Andamento

### 3.1 Ferramentas e repositório: concluída

Git 2.56.1, Node 26.13.1, Python 3.15.2 e VS Code 1.151.1 no Windows. Repositório publicado no GitHub.

### 3.2 Banco no Supabase: concluída

Feito em 29/12/2026, no projeto de desenvolvimento:

- sete migrações aplicadas, com 13 tabelas e RLS nas 13;
- senha do `pos_api` e chave de assinatura geradas por `supabase/configurar_api.py`, sem aparecer na tela;
- entrada como `pos_api` pelo pooler, com o certificado do servidor conferido;
- checagem do papel sem problemas, assinatura verdadeira aceita e assinatura falsa recusada;
- testes de isolamento e de falsificação aprovados, sem deixar dados;
- leitura de `pos` pela API automática, sem login, recusada com o erro PGRST106: só `public` e `graphql_public` estão expostos.

A mesma tentativa com login fica para a 3.6.

Não executados no Supabase: `estrutura.sql` e `conexao.py`, que rodam só em bancos temporários.

### 3.3 Base da API: concluída

- configuração lida do ambiente, com recusa de valores ausentes ou inválidos;
- token conferido com a chave pública do Supabase: assinatura, algoritmo, emissor, público, validade e papel;
- transação em nome do usuário assinado, confirmada antes de a resposta sair;
- checagem do banco e da chave ao iniciar;
- formato único de erro e log sem dados pessoais;
- rota `GET /v1/profile`, que cria o perfil no primeiro acesso;
- teste que compara as classes em Python com as tabelas reais.

São 49 testes, executados em Python 3.15 beta e PostgreSQL 17.12. Para conferir os testes, 22 erros foram colocados no código de propósito. Os testes acusaram 21. O outro, aceitar um algoritmo a mais, não abriu brecha: a biblioteca de tokens também amarra o algoritmo à chave.

No computador do autor, em 29/12/2026, com Windows e Python 3.15.2:

- 30 testes passaram e 19, que precisam de um PostgreSQL local, foram pulados;
- a API iniciou com o banco do Supabase, depois de conferir o papel e a chave;
- `/health` respondeu e `/v1/profile`, sem login, devolveu `invalid_token`;
- o projeto publica uma chave ES256, o formato que a API espera.

O token emitido pelo Supabase foi conferido na 3.4.

### 3.4 Base do app: concluída

App em Expo SDK 58, a versão aceita pelo Expo Go do autor.

- cadastro, login e saída, com mensagens que não revelam se um e-mail tem conta;
- tela Hoje com o dia no fuso do perfil e as preferências vindas da API;
- espera, falha com opção de repetir e aviso de servidor iniciando depois de 5 segundos;
- renovação do token e uma repetição quando a API responde 401;
- sessão guardada na área protegida do iPhone ou no armazenamento do navegador, e apagada ao sair;
- tema claro ou escuro conforme o aparelho;
- tipos do app gerados a partir da descrição da API.

São 25 testes do app. O caminho completo também foi percorrido em um navegador, com a API verdadeira, um banco temporário e um serviço de login imitado. Esse percurso encontrou um erro que os testes não viam: no navegador, o app não descobria o endereço da API. Foi corrigido.

Validado pelo autor em 29/12/2026, no navegador do computador e no Expo Go do iPhone: conta criada no Supabase, e-mail confirmado, login e tela Hoje com o perfil vindo do banco. Com isso, o token emitido pelo Supabase também foi aceito pela API.

Observações:
- O Expo Go no iPhone exige a mesma conta gratuita da Expo no computador e no celular.
- O link de confirmação aberto no celular confirma a conta, mas não abre o app, porque aponta para o computador. Isso muda com a publicação.

Ainda não testado: ler `pos` pela API automática com login. Fica para a 3.6.

Fora desta tarefa: recuperação de senha e cópia dos dados para consulta sem internet.

### 3.5 Verificações automáticas: concluída

O desenho está em `docs/verificacoes.md`. Todos os passos foram executados em uma cópia limpa do repositório, fora do GitHub, e passaram: testes do banco, 50 testes da API e 25 do app. A busca por segredos encontrou cinco segredos falsos plantados, mesmo depois de apagados.

No GitHub, em 29/12/2026:

- as três verificações passaram na primeira execução, inclusive os testes de banco que o computador do autor pula;
- a `main` foi protegida: só recebe mudanças por pull request com as três aprovadas;
- um erro proposital, que faria a API aceitar logins vencidos, foi acusado, e o botão de integrar ficou bloqueado.

### 3.6 Publicação: concluída

O desenho está em `docs/publicacao.md`. A versão web publicada foi montada e usada em um navegador, com login imitado, API verdadeira e banco temporário. A política de segurança bloqueou três tentativas de ataque.

Em 29/12/2026:

- API publicada no Render e app publicado na Expo, os dois sem cartão;
- app aberto no Safari do iPhone, com login e perfil vindos dos serviços publicados;
- `supabase/checks/api_automatica.py` executado pelo autor, com a própria conta: a API automática do Supabase não lê nem grava em `pos`, mesmo com login.

### 3.7 Cópia de segurança: concluída

`supabase/copia.py` cria a cópia cifrada, ensaia a restauração em um banco temporário e restaura. O desenho e os testes estão em `docs/backup.md`.

Em 29/12/2026, o autor fez a primeira cópia real e a restaurou em ensaio, no Windows: dados iguais, ligações conferidas e proteção entre usuários funcionando.

### 3.8 Relatório: entregue

`docs/etapas/etapa-3.pdf`, versão 1.1. A versão 1.0 foi mantida em `docs/etapas/etapa-3-v1.pdf`.
