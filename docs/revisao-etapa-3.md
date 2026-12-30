# Revisão técnica da Etapa 3

- Data: 29/12/2026
- Estado: em andamento. Bloco 1 validado; bloco 2 implementado e testado localmente
- Base: commit `4656154`
- Caminho no repositório: `docs/revisao-etapa-3.md`

A revisão partiu de um pedido externo e de experimentos em cópias descartáveis. Não foi encontrada falha crítica nem forma de um usuário ler dados de outro.

| Nº | Problema | Gravidade | Bloco | Situação |
|---|---|---|---|---|
| 1 | O histórico de propostas e blocos podia ser reescrito | Alto | 1 | Aplicado no Supabase e publicado |
| 2 | Uma falha passageira tira a pessoa da conta | Médio | 2 | Implementado, testado localmente |
| 3 | A checagem ao iniciar não via política aberta nem acesso dado a outro papel | Médio | 1 | Aplicado no Supabase e publicado |
| 4 | Consultas sem limite de tempo | Médio | 1 | Aplicado no Supabase e publicado |
| 5 | A política da página não é testada no GitHub, e o app pode ser publicado de código não aprovado | Médio | 3 | Pendente |
| 6 | `config.jsonc` difere da configuração real do Supabase | Médio | 3 | Pendente |
| 7 | Bibliotecas indiretas da API e `eas-cli` sem versão fixa | Médio | 3 | Pendente |
| 8 | Uma cópia antiga não restaura depois de uma migração que cria tabela | Médio | 4 | Pendente |
| 9 | Na web, o texto não acompanha a fonte do aparelho, e a borda dos campos tem pouco contraste | Médio | 5 | Pendente |
| 10 | Banco indisponível gera erro 500 genérico | Baixo | 2 | Implementado, testado localmente |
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

**Conferido no ambiente real, em 29/12/2026 (commit `0ba1b35`):**
- as três verificações do GitHub passaram no PR 5;
- a checagem nova aprovou o banco do Supabase antes e depois da migração;
- uma consulta mostrou os quatro gatilhos ligados e os três limites de tempo;
- o Render publicou a API sozinho depois do merge, e a tela Hoje carregou no iPhone.

**Limitações:**
- as tentativas de reescrever o histórico só foram feitas em bancos temporários. No Supabase, foi conferido que as regras existem e estão ligadas;
- a checagem compara o texto exato das políticas. Se uma versão futura do PostgreSQL escrever esse texto de outra forma, a API não inicia. É preferível a iniciar sem proteção.

**Correção do diagnóstico:** a revisão dizia que a publicação automática no Render nunca tinha sido exercitada. O histórico do Render mostra que o PR 4 já havia sido publicado assim.

## Bloco 2: falhas passageiras

**Problema:** o app apagava a sessão sempre que a renovação do token falhava, mesmo sem internet. Na API, uma resposta ilegível do serviço de login virava 401, que o app lê como "sessão inválida". E um banco fora do ar aparecia como 500, igual a um defeito no código.

**Arquivos:** `api/app/core/security.py`, `errors.py` e `request_log.py`; `mobile/src/lib/api.ts`; os testes `test_security.py`, `test_requests.py` e `api.test.ts`; `docs/comunicacao.md`.

**O que mudou:**
- na API, toda falha ao buscar as chaves públicas responde 503 `auth_unavailable`. O 401 fica só para o token recusado;
- falhas de funcionamento do banco respondem 503 `service_unavailable`. Dado recusado por uma regra continua sendo 500;
- a causa de cada 503 passou a ser registrada no log, sem dados pessoais;
- o app só volta ao login quando o Supabase recusa a renovação (400, 401 ou 403) ou a API recusa o token já renovado.

**Testes, em 29/12/2026:** 8 testes novos da API e 4 do app falharam antes da correção. Depois, passaram os 62 da API, em PostgreSQL 17.12, e os 30 do app. A biblioteca real do Supabase foi exercitada com falhas simuladas: sem internet e com 503, a sessão continuou guardada.

**Limitações:**
- se o token já venceu e o Supabase responde 429 (muitos pedidos), a própria biblioteca apaga a sessão, antes do código do app. É raro com um usuário e não foi contornado;
- sem internet, a biblioteca insiste por cerca de 25 segundos antes de desistir da renovação;
- se a conexão cair no instante da confirmação de uma gravação, a API responde 503 sem saber se o dado foi gravado. Na etapa 4, o identificador criado pelo app é o que impede a duplicação ao repetir;
- nada disso foi testado ainda no ambiente publicado.
