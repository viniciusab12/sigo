# Registro de decisões

Cada arquivo guarda uma decisão, o motivo e o que ela custa.

| Nº | Decisão | Situação |
|---|---|---|
| [001](001-stack-principal.md) | React Native com Expo, FastAPI e PostgreSQL no Supabase | Aceita |
| [002](002-monolito-modular.md) | Monólito modular no backend | Aceita |
| [003](003-api-unico-caminho.md) | A API é o único caminho para os dados | Aceita |
| [004](004-rls-papel-proprio.md) | RLS com papel próprio de banco | Aceita |
| [005](005-migracoes-sql.md) | Migrações em SQL versionado | Aceita |
| [006](006-mvp-por-modulo.md) | MVP reduzido e entrega por módulo completo | Aceita |
| [007](007-edicao-online.md) | Edição somente com internet no MVP | Aceita |
| [008](008-tabelas-unicas.md) | Uma tabela para tarefas e uma para perfil | Aceita |
| [009](009-motor-guloso.md) | Motor determinístico com dois grupos | Substituída por 012 |
| [010](010-propostas-aprovacao.md) | Toda mudança automática passa por proposta aprovada | Aceita |
| [011](011-hospedagem-inicial.md) | Planos gratuitos até o fim do MVP | Aceita |
| [012](012-motor-por-prazo.md) | Motor ordenado por prazo, com bloco garantido | Aceita |
| [013](013-proposta-imutavel.md) | Proposta imutável, conferida no servidor | Aceita |
| [014](014-checagem-de-privilegios.md) | A API confere os próprios privilégios ao iniciar | Aceita |
| [015](015-validade-do-cache.md) | Prazo de validade para dados no aparelho | Aceita |
| [016](016-backup-cifrado.md) | Cópia semanal cifrada, feita fora do GitHub | Aceita |
| [017](017-papel-proprio-pos-user.md) | Papel próprio `pos_user` no lugar de `authenticated` | Aceita |
| [018](018-versao-web-gratuita.md) | Uso diário pela versão web gratuita | Aceita |
| [019](019-contexto-assinado.md) | O usuário informado ao banco é assinado pela API | Aceita |
| [020](020-exclusao-logica.md) | Exclusão lógica para tarefas, avaliações e disciplinas | Aceita |
| [021](021-regras-garantidas-no-banco.md) | O banco garante as regras de histórico e de soma | Aceita |
| [022](022-desenvolvimento-sem-docker.md) | Desenvolvimento em um projeto gratuito, sem Docker | Aceita |
| [023](023-dados-reais-no-mesmo-projeto.md) | Os dados reais ficam no projeto que já existe | Aceita |
| [024](024-copia-em-python.md) | Cópia de segurança feita por um script próprio | Aceita |
| [025](025-historico-sem-atalhos.md) | O banco protege o histórico em todos os caminhos | Aceita |
| [026](026-publicacao-manual-do-app.md) | O app é publicado por um comando, só a partir da `main` | Aceita |
| [027](027-sessao-no-navegador.md) | Na web, a sessão fica no armazenamento do navegador | Aceita |
| [028](028-link-de-recuperacao.md) | O link de recuperação de senha funciona em qualquer navegador | Aceita |

## Como usar

1. Registre uma decisão quando ela for difícil de desfazer, afetar mais de um módulo ou envolver segurança.
2. Copie o formato da decisão 012, que tem os campos Problema e Justificativa, e use o próximo número.
3. Não reescreva uma decisão aceita. Crie outra e marque a antiga como "Substituída por" e o número.
4. Correções de texto que não mudam a decisão podem ser feitas direto.

## Situações

- **Proposta:** ainda em discussão.
- **Aceita:** vale para o projeto.
- **Aceita em parte:** o arquivo indica o que falta confirmar.
- **Substituída:** outra decisão tomou o lugar.
