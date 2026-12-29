# Repositório e padrões do SIGO

- Versão: 1.1
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/repositorio.md`

Repositório: https://github.com/viniciusab12/sigo. Pastas de módulos que ainda não existem aparecem aqui como plano.

## 1. Estrutura

```text
sigo/
├── README.md
├── docs/                     documentação e decisões
├── mobile/                   aplicativo, com a versão web gerada do mesmo código
│   └── src/
│       ├── app/              telas e rotas do Expo Router
│       ├── features/         uma pasta por módulo
│       ├── components/       componentes usados em mais de um módulo
│       ├── lib/              cliente da API, sessão e datas
│       └── theme/            cores, espaços e fontes
├── api/                      backend
│   ├── app/
│   │   ├── main.py
│   │   ├── core/             configuração, banco, segurança, erros e logs
│   │   └── modules/
│   │       ├── profile/
│   │       ├── agenda/
│   │       ├── goals/
│   │       ├── academic/
│   │       ├── tasks/
│   │       ├── planning/     propostas; o cálculo fica em engine/
│   │       └── dashboard/
│   └── tests/                mesma divisão dos módulos
├── supabase/
│   ├── migrations/           estrutura do banco e políticas RLS
│   └── seed.sql              dados fictícios
└── .github/workflows/        verificações automáticas
```

**Regras**
- Uma pasta só é criada quando tiver o primeiro arquivo útil.
- `core/` e `lib/` não conhecem nenhum módulo.
- Os tipos usados pelo app são gerados a partir da documentação da API. Assim, uma mudança incompatível aparece como erro antes de chegar ao celular.

**Por que um só repositório:** uma mudança que envolve banco, API e tela fica em um único histórico e pode ser revista junta.

## 2. Idioma

| Onde | Idioma |
|---|---|
| Código, tabelas, colunas e endereços da API | Inglês |
| Telas e mensagens ao usuário | Português |
| Documentação e commits | Português |

## 3. Nomes

| Item | Padrão | Exemplo |
|---|---|---|
| Arquivos, funções e variáveis em Python | `snake_case` | `find_free_slots` |
| Classes em Python e componentes React | `PascalCase` | `TaskCard` |
| Funções e variáveis em TypeScript | `camelCase` | `formatDate` |
| Tabelas | `snake_case`, plural | `class_schedules` |
| Chaves estrangeiras | singular com `_id` | `subject_id` |
| Instantes | final `_at` | `starts_at` |
| Durações | unidade no nome | `duration_minutes` |

## 4. Branches

- `main` sempre funciona. Ninguém grava direto nela.
- Cada tarefa usa uma branch curta: `tipo/descricao-curta`. Exemplo: `feat/cadastro-de-eventos`.
- A branch volta para `main` por pull request, com as verificações aprovadas.
- Os commits da branch são reunidos em um só na integração.

**Por que usar pull request sozinho:** ele obriga uma releitura antes de integrar e registra o que mudou e como foi testado.

## 5. Commits

Formato: `tipo(área): descrição no presente`.

| Tipo | Uso |
|---|---|
| `feat` | Funcionalidade nova |
| `fix` | Correção |
| `test` | Testes |
| `docs` | Documentação |
| `refactor` | Reorganização sem mudar o comportamento |
| `chore` | Configuração e dependências |

Exemplo: `feat(agenda): avisa sobre conflito de horário (AGE-5)`

O código do requisito liga o commit ao documento.

## 6. Situação de uma funcionalidade

| Situação | Condição |
|---|---|
| Planejada | Está nos requisitos |
| Em desenvolvimento | Existe uma branch aberta |
| Implementada | O código está completo e funciona localmente |
| Testada | Os testes automáticos cobrem os critérios de aceite e passam |
| Validada | O autor usou no celular e aprovou |

Uma funcionalidade só está **pronta** quando está validada, integrada à `main` e registrada em `docs/estado.md`.

## 7. Verificações automáticas

Executadas a cada pull request, como descrito em `docs/verificacoes.md`:

1. Formatação e erros comuns: Ruff no Python; ESLint e TypeScript no app.
2. Testes da API com banco criado para a execução.
3. Testes do app.
4. Busca por credenciais.

## 8. Segredos e dados pessoais

- Senhas e chaves ficam em arquivos `.env`, ignorados pelo Git. O `.env.example` traz só os nomes das variáveis.
- Uma credencial que chegou ao GitHub deve ser trocada na hora. Apagar o commit não basta.
- Cópias do banco nunca entram no repositório nem nos arquivos do GitHub Actions.
- Testes, imagens e demonstrações usam dados fictícios.

## 9. Pendência

- Licença do código. Sem uma licença, outras pessoas podem ver o repositório, mas não têm permissão para reutilizar o código. Decidir antes da publicação.
