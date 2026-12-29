# Etapa 3: ambiente e primeiro caminho completo

- Data: 29/12/2026
- Estado: em andamento
- Caminho no repositório: `docs/etapa-3.md`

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
| Onde ficam os dados reais, já que os dois projetos gratuitos estão em uso | Publicação, na 3.6 |
| Versão do SDK mostrada pelo Expo Go no iPhone | Criação do app, na 3.4 |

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

A mesma tentativa com login fica para a 3.4, quando existir uma conta.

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

Ainda não testado: um token emitido pelo Supabase. Depende de uma conta e fica para a 3.4.
