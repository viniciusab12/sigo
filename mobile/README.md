# App do SIGO

Um só código para o navegador e para o iPhone. O login fala com o Supabase. Os dados vêm sempre da API.

**Situação:** cadastro, login, saída e tela Hoje com o perfil. Agenda e tarefas ainda não existem.

## Conteúdo

| Caminho | O que tem |
|---|---|
| `src/app/` | Rotas: `index` (Hoje) e `sign-in` |
| `src/features/auth/` | Tela de entrada, regras de login e acompanhamento da sessão |
| `src/features/dashboard/` | Tela Hoje |
| `src/components/ui.tsx` | Botão, campo, texto e estrutura das telas |
| `src/lib/` | Configuração, cliente da API, sessão protegida e datas |
| `src/lib/api-types.ts` | Tipos gerados a partir da API; não editar à mão |
| `src/lib/latest-version.ts` | Na web, abre a versão publicada mais nova |
| `src/theme/` | Cores, espaços e tamanhos de texto, claro e escuro |

## Uso, dentro da pasta `mobile`

```powershell
npm.cmd install
npx.cmd expo start
```

Com o servidor ligado, `w` abre o navegador.

No iPhone, com o celular no mesmo Wi-Fi:

1. Entre com a mesma conta da Expo no computador (`npx.cmd expo login`) e no Expo Go. A conta é gratuita.
2. Ligue a API com `--host 0.0.0.0`, para o celular chegar até ela. Use só em uma rede de confiança.
3. Leia o código QR com a câmera.

O arquivo `.env` segue o modelo de `.env.example`. Tudo nele fica visível para quem abre o app: só entram valores públicos.

## Verificações

```powershell
npm.cmd test
npm.cmd run lint
npm.cmd run typecheck
```

Quando uma rota mudar, gere os tipos de novo: na pasta `api`, `python -m scripts.export_openapi`; aqui, `npm.cmd run types`.
