# Cópia de segurança e recuperação do SIGO

- Versão: 1.3
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/backup.md`

Tudo neste documento está **planejado**. O plano gratuito do Supabase não inclui backup, então a cópia é responsabilidade do projeto.

## 1. Objetivo

| Medida | Valor | Significado |
|---|---|---|
| Perda máxima aceita | 7 dias | O que foi registrado desde a última cópia pode se perder |
| Tempo para voltar | 1 dia | Prazo para restaurar e voltar a usar |

São metas para um único usuário. Com outras pessoas usando o app, devem ser revistas.

## 2. O que copiar

- Os dados do esquema `pos`. A estrutura já está nas migrações.
- As contas do Supabase Auth, que incluem as tabelas de contas e de formas de login. Sem elas, os registros restaurados em outro projeto ficariam sem dono.

As contas incluem o hash das senhas. Por isso, a cópia é sempre cifrada. A chave de assinatura (`pos_private`) não entra na cópia, porque é mais seguro criar outra.

## 3. Como

1. Um script no computador do autor gera a cópia com `pg_dump`, usando o papel administrativo.
2. O arquivo é cifrado antes de sair da pasta temporária.
3. Vai para um armazenamento pessoal em nuvem, fora do GitHub.
4. O script confere se o arquivo existe e tem tamanho plausível, e apaga o temporário.

- **Quando:** uma vez por semana e antes de cada migração em produção.
- **Quanto guardar:** as 4 últimas semanais e a primeira de cada um dos 6 últimos meses.
- **Senha da cifra:** em um gerenciador de senhas. Sem ela, a cópia não pode ser aberta.

**Por que não usar o GitHub Actions:** o repositório é público, e os arquivos gerados ali poderiam ser baixados por outras pessoas.

## 4. Teste de restauração

Uma cópia que nunca foi restaurada não é confiável. O teste é feito antes do uso com dados reais e a cada 3 meses:

1. Em um banco vazio, aplicar as migrações, restaurar as contas e, por último, só os dados do esquema `pos`. As migrações criam a estrutura, os papéis e as proteções. Depois, definir a senha do `pos_api` e uma chave de assinatura nova. Durante a carga dos dados, os gatilhos precisam estar desligados, com `set session_replication_role = replica`, como indica a documentação do Supabase. Sem isso, a restauração falha, porque o banco recusa blocos de tarefas excluídas.
2. Comparar a quantidade de linhas de cada tabela.
3. Conferir as ligações entre as tabelas, que não são verificadas com os gatilhos desligados, e executar os testes de isolamento.
4. Entrar com a conta e abrir a agenda.
5. Registrar data, tempo gasto e problemas.

### Ensaio já feito

Com os dados fictícios, em PostgreSQL 16.16, uma cópia com tarefa e disciplina excluídas foi restaurada em outro banco. A restauração simples falhou, e a com gatilhos desligados funcionou. As 13 tabelas ficaram com a mesma quantidade de linhas, todas as ligações foram conferidas de novo e os testes de isolamento passaram. O ensaio não incluiu a cifra, o armazenamento nem as contas reais do Supabase.

## 5. Quando fazer

| Etapa | Atividade |
|---|---|
| 2 | Manter a estrutura em migrações |
| 3 | Criar o script e testar a restauração com dados fictícios |
| 4 | Começar as cópias semanais, junto com os dados reais |

## 6. Pendência

- Escolher o armazenamento e a ferramenta de cifra, na etapa 3.
