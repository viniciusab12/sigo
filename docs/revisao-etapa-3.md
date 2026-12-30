# Revisão técnica da Etapa 3

- Data: 29/12/2026
- Estado: em andamento, bloco 1 de 6 implementado e testado localmente
- Base: commit `4656154`
- Caminho no repositório: `docs/revisao-etapa-3.md`

A revisão partiu de um pedido externo e de experimentos em cópias descartáveis. Não foi encontrada falha crítica nem forma de um usuário ler dados de outro.

| Nº | Problema | Gravidade | Bloco | Situação |
|---|---|---|---|---|
| 1 | O histórico de propostas e blocos podia ser reescrito | Alto | 1 | Implementado, testado localmente |
| 2 | Uma falha passageira tira a pessoa da conta | Médio | 2 | Pendente |
| 3 | A checagem ao iniciar não via política aberta nem acesso dado a outro papel | Médio | 1 | Implementado, testado localmente |
| 4 | Consultas sem limite de tempo | Médio | 1 | Implementado, testado localmente |
| 5 | A política da página não é testada no GitHub, e o app pode ser publicado de código não aprovado | Médio | 3 | Pendente |
| 6 | `config.jsonc` difere da configuração real do Supabase | Médio | 3 | Pendente |
| 7 | Bibliotecas indiretas da API e `eas-cli` sem versão fixa | Médio | 3 | Pendente |
| 8 | Uma cópia antiga não restaura depois de uma migração que cria tabela | Médio | 4 | Pendente |
| 9 | Na web, o texto não acompanha a fonte do aparelho, e a borda dos campos tem pouco contraste | Médio | 5 | Pendente |
| 10 | Banco indisponível gera erro 500 genérico | Baixo | 2 | Pendente |
| 11 | `configurar_api.py` apaga `ALLOWED_ORIGINS` | Baixo | 3 | Pendente |
| 12 | Documentos com situação desatualizada | Baixo | 6 | Pendente |

## Bloco 1: histórico, limites e checagem

**Arquivos:** `supabase/migrations/20261229230000_protect_history.sql`, `supabase/checks/verificar_papel.sql`, `supabase/tests/historico.sql` (novo), `estrutura.sql`, `conexao.py`, `executar.sh` e a decisão 025.

**Testes, em 29/12/2026:**
- o teste novo falhou antes da migração e passou depois;
- a suíte do banco passou em PostgreSQL 17.12, com o ensaio da cópia em 17.12 e em 16.16, e os 50 testes da API passaram;
- sem cada um dos quatro gatilhos, um por vez, o teste acusou a falta;
- sete formas de abrir uma tabela foram acusadas pela checagem;
- a migração entrou em um banco em uso, com administrador sem superpoderes, e os dados ficaram idênticos;
- a checagem nova aprova o banco com e sem a migração, e a antiga também. A ordem entre banco e API não derruba o serviço.

**Mudança em teste antigo:** dois testes de `estrutura.sql` alteravam a atividade de um bloco para exercitar uma restrição. A regra nova recusa antes. Eles passaram a usar inclusão, e um teste novo cobre a alteração.

**Limitações:**
- não aplicado no Supabase;
- a checagem compara o texto exato das políticas. Se uma versão futura do PostgreSQL escrever esse texto de outra forma, a API não inicia. É preferível a iniciar sem proteção.
