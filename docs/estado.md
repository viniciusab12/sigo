# Estado do projeto SIGO

Última atualização: 30/12/2026

Este arquivo permite continuar o projeto em outra conversa. Atualize ao fim de cada sessão.

## Resumo

**Nome:** SIGO, desde 29/12/2026. Antes, Personal Operating System (POS). O esquema `pos` e os papéis `pos_api` e `pos_user` do banco mantêm o nome interno.

Aplicativo mobile de gestão pessoal que reúne agenda, tarefas e estudos e propõe horários, sempre com aprovação do usuário. O MVP tem Agenda, Tarefas, Universidade, motor de planejamento e tela Hoje.

**Etapa atual:** 3 concluída e revisada; a 4 aguarda aprovação do autor. O banco está aplicado e testado no Supabase. A API tem a base e a rota de perfil. O app tem login e a tela Hoje com o perfil.

**Repositório:** https://github.com/viniciusab12/sigo

**App:** https://sigo-viniciusab12.expo.app

**API:** https://sigo-api-f4vg.onrender.com

## Fase 1

| Tarefa | Documento | Situação |
|---|---|---|
| 1.1 Escopo | `escopo.md` | Validado |
| 1.2 Requisitos | `requisitos.md` | Validado |
| 1.3 Casos de uso | `casos-de-uso.md` | Validado |
| 1.4 Arquitetura | `arquitetura.md` | Validado |
| 1.5 Comunicação | `comunicacao.md` | Validado |
| 1.6 Motor | `motor.md` | Validado |
| 1.7 Decisões | `decisoes/` | Validado |
| 1.8 Repositório | `repositorio.md` | Validado |
| 1.9 Riscos e estado | `riscos.md` e este arquivo | Validado |

## Etapas do projeto

| Etapa | Entrega | Situação |
|---|---|---|
| 1 | Arquitetura e decisões | Concluída, versão 1.1; relatório em `etapas/etapa-1.pdf` |
| 2 | Banco do MVP e RLS | Concluída, versão 1.2; relatório em `etapas/etapa-2.pdf` |
| 3 | Ambiente, login, uma rota, uma tela, CI e deploy | Concluída e revisada, versão 1.2; relatório em `etapas/etapa-3.pdf` |
| 4 | Agenda, Tarefas e tela Hoje | Planejada |
| 5 | Universidade | Planejada |
| 6 | Motor e propostas | Planejada |
| - | Fim do MVP: duas semanas de uso real | Planejada |
| 7 | Assistente de consulta | Planejada |
| 8 | Projetos e Carreira | Planejada |
| 9 | Finanças e Treinamento | Planejada |
| 10 | Assistente com propostas | Planejada |
| 11 | Publicação e portfólio | Planejada |

## Etapa 2

| Tarefa | Arquivo | Situação |
|---|---|---|
| 2.1 Modelo conceitual | `modelo-conceitual.md` | Validado |
| 2.2 Modelo lógico | `modelo-logico.md` | Validado |
| 2.3 Scripts das tabelas | `../supabase/migrations/` | Validado; testado fora do Supabase |
| 2.4 Papéis, políticas RLS e isolamento | `seguranca-banco.md` | Validado; testado fora do Supabase |
| 2.5 Migração e dados fictícios | `migracoes.md` e `../supabase/seed.sql` | Validado |

Relatório: `etapas/etapa-2.pdf`.

## Etapa 3

| Tarefa | Situação |
|---|---|
| 3.1 Ferramentas e repositório | Concluída |
| 3.2 Banco no Supabase | Concluída |
| 3.3 Base da API | Concluída |
| 3.4 Base do app | Concluída; validada no navegador e no iPhone |
| 3.5 Verificações automáticas | Concluída |
| 3.6 Publicação | Concluída |
| 3.7 Cópia de segurança | Concluída; primeira cópia real restaurada em ensaio |
| 3.8 Relatório | Versão 1.2 entregue; aguarda validação |
| Revisão técnica | Seis blocos e um complemento de registros concluídos; `revisao-etapa-3.md` |

Projeto no Supabase, usado também para os dados reais (decisão 023): organização `sigo-dev`, código `cmevccppeyufpaegojzs`, região Ohio, PostgreSQL 17.12, plano gratuito. Oito migrações aplicadas; a última foi `20261229230000_protect_history.sql`, em 29/12/2026. A organização `termo` pertence a outro trabalho e não deve ser alterada.

## Próximo passo

Validar o relatório da etapa 3, versão 1.2. Depois, com aprovação do autor, começar a etapa 4 nesta ordem:

| Tarefa | Entrega |
|---|---|
| 4.1 | Recuperação de senha (CON-2) |
| 4.2 | Tarefas |
| 4.3 | Agenda, com repetição e fuso |
| 4.4 | Tela Hoje com conteúdo |
| 4.5 | Consulta sem internet (GER-2) |
| 4.6 | Relatório |

O plano está em `etapa-4.md`. O que a etapa precisa respeitar está em `revisao-etapa-3.md`, no final.

## Pendências

| Pendência | Necessária em |
|---|---|
| Horas disponíveis por semana | Começo da etapa 4, para decidir sobre TAR-4, UNI-5 e aprovação item por item |
| Recuperação de senha (CON-2) | Tarefa 4.1, antes do uso diário |
| Roteiro manual de acessibilidade, partes 2 a 5 | Durante a etapa 4 |
| Base de cálculo dos 75% de frequência | Etapa 5, com a coordenação do curso |
| Repetir a busca por falhas conhecidas nas bibliotecas | Começo de cada etapa |
| Licença do código | Antes da divulgação |

## Regras de trabalho

- Uma tarefa por vez, com validação do autor antes de seguir.
- Cada mudança entra por pull request, com as verificações aprovadas (`verificacoes.md`).
- Explicar o conceito e o motivo das decisões importantes.
- Entregar arquivos completos, com caminho, comandos e forma de testar.
- Diferenciar planejado, em desenvolvimento, implementado, testado e validado.
- Mudança de escopo ou decisão deve ser registrada.
- Tudo precisa ser gratuito. Se algo exigir pagamento ou cartão, avisar antes e propor outra opção.
- Senhas e chaves nunca são pedidas nem enviadas na conversa.
- Ao fim de cada etapa, gerar um relatório em PDF que explique cada parte, em `docs/etapas/`.
- Nos relatórios em PDF: uma só fonte no texto, sem fonte de código, sem citações numeradas e sem marcas de texto de IA.

## Como retomar em outra conversa

Envie a pasta `docs` e escreva:

> Continue o projeto SIGO. Leia primeiro `docs/estado.md` e depois os documentos citados nele. Siga as regras de trabalho e comece pelo próximo passo.
