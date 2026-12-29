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
| O computador roda o Docker Desktop? | Escolha do ambiente de desenvolvimento do banco, na 3.2 |
| Versão do SDK mostrada pelo Expo Go no iPhone | Criação do app, na 3.4 |
