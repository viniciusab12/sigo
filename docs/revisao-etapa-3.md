# Revisão técnica da Etapa 3

- Data: 29 e 30/12/2026
- Estado: concluída em 30/12/2026, com um complemento de registros no mesmo dia
- Base: commit `4656154`
- Caminho no repositório: `docs/revisao-etapa-3.md`

A revisão partiu de um pedido externo e de experimentos em cópias descartáveis. Não foi encontrada falha crítica nem forma de um usuário ler dados de outro.

| Nº | Problema | Gravidade | Bloco | Situação |
|---|---|---|---|---|
| 1 | O histórico de propostas e blocos podia ser reescrito | Alto | 1 | Aplicado no Supabase e publicado |
| 2 | Uma falha passageira tira a pessoa da conta | Médio | 2 | Publicado |
| 3 | A checagem ao iniciar não via política aberta nem acesso dado a outro papel | Médio | 1 | Aplicado no Supabase e publicado |
| 4 | Consultas sem limite de tempo | Médio | 1 | Aplicado no Supabase e publicado |
| 5 | A política da página não é testada no GitHub, e o app pode ser publicado de código não aprovado | Médio | 3 | Publicado |
| 6 | `config.jsonc` difere da configuração real do Supabase | Médio | 3 | Publicado |
| 7 | Bibliotecas indiretas da API e `eas-cli` sem versão fixa | Médio | 3 | Publicado |
| 8 | Uma cópia antiga não restaura depois de uma migração que cria tabela | Médio | 4 | Validado com a cópia real |
| 9 | Na web, o texto não acompanha a fonte do aparelho, e a borda dos campos tem pouco contraste | Médio | 5 | Validado no iPhone |
| 10 | Banco indisponível gera erro 500 genérico | Baixo | 2 | Publicado |
| 11 | `configurar_api.py` apaga `ALLOWED_ORIGINS` | Baixo | 3 | Publicado |
| 12 | Documentos com situação desatualizada | Baixo | 6 | Corrigido |
| 13 | Depois de publicar, o navegador podia mostrar a versão antiga por até uma hora | Médio | 6 | Implementado, testado localmente |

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
- as falhas foram simuladas em testes. No ambiente publicado, foi conferido que o código novo está no ar e que a sessão continuou depois da atualização e de uma recarga (30/12/2026, commit `f3de94d`).

## Bloco 3: publicação e configuração

| Problema | O que mudou |
|---|---|
| O app podia ser publicado com código que não passou pelo GitHub | `publish:web` começa por `mobile/scripts/check-publish.mjs`, que exige o mesmo commit da `main` e nenhuma mudança na pasta `mobile` |
| O GitHub não montava a página com a política de segurança | A verificação passa a usar `npm run build:web`, e a montagem para se houver código que a política bloquearia |
| `config.jsonc` descrevia um login mais aberto que o desejado | Cadastro desligado, e-mail confirmado, senha de 8 caracteres e endereços reais. Um aviso no topo diz que o arquivo não é aplicado sozinho |
| Bibliotecas indiretas da API sem versão fixa | Os `.txt` são gerados dos `.in` e fixam todas. `eas-cli` ficou na versão 28.5.0 |
| Trocar os segredos apagava `ALLOWED_ORIGINS` | `configurar_api.py` mantém as linhas que não foi ele que gerou |

**Evidência do problema das versões:** no mesmo dia, o ambiente de teste da revisão tinha `anyio` 4.16.0, e uma instalação nova já trazia 4.17.0.

**Testes, em 30/12/2026:**
- a trava aceitou a `main` limpa e recusou arquivo novo, branch, commit local, cópia atrasada e falta de rede;
- a montagem recusou quatro formas de código que a política bloquearia;
- os 62 testes da API passaram em um ambiente novo, só com as versões fixadas;
- a troca de segredos, em banco temporário, apagava `ALLOWED_ORIGINS` antes e passou a manter.

**Limitações:**
- a configuração real do login só aparece no painel e é conferida à mão. Em 30/12/2026, o cadastro foi desligado e a senha mínima passou de 6 para 8;
- o bloqueio da política no navegador foi testado na etapa 3 e não é repetido no GitHub. O que se repete é a montagem;
- os arquivos `.txt` fixam a versão, sem conferir a soma de cada pacote;
- `mobile/.env` e `mobile/.env.production` não ficam no repositório. São valores públicos, mas precisam ser refeitos em um computador novo. Entra no plano de recuperação do bloco 4.

**Conferido no ambiente real, em 30/12/2026 (commit `f98b4dc`):** as verificações passaram no PR 7 e na `main`; a trava recusou publicar a partir de uma branch, no Windows; o Render publicou a API com as versões fixas.

## Bloco 4: recuperação, migrações e medição

**Problema:** a cópia guardava a lista de migrações, mas ninguém a usava. Depois de uma migração que criasse uma tabela, nenhuma cópia anterior voltaria: o script exigia tabelas idênticas. E, mesmo que voltasse, uma migração que transforma dados já teria rodado no banco vazio e não alcançaria os dados da cópia.

**O que mudou:**
- `copia.py ensaiar` monta o banco do dia da cópia, põe os dados e depois aplica as migrações mais novas;
- `copia.py restaurar` só grava se o destino tiver exatamente as migrações da cópia, e diz quais sobram ou faltam;
- `tests/massa.sql` cria 20 pessoas e cerca de 21 mil linhas e confere, em cada tabela, que cada uma vê exatamente as próprias linhas. A cópia é testada com esse volume;
- `recuperacao.md` traz o plano para perda do computador, do banco, das credenciais, do arquivo de cópia e para migração incorreta;
- `migracoes.md` ganhou um roteiro para copiar em cada migração e as condições para separar os ambientes;
- `api/scripts/measure_latency.py` mede a API publicada com 50 pedidos por rota, espaçados.

**Testes, em 30/12/2026:** o teste da cópia antiga falhou antes e passou depois. A suíte do banco passou em PostgreSQL 17.12, com o ensaio da cópia em 17.12 e em 16.16. Uma cópia feita com sete migrações, como a primeira cópia real, voltou em um projeto com oito. O script de medição foi testado com um servidor de mentira, com falha de conexão, erro 503 e senha errada.

**Limitações:**
- a restauração em um projeto novo do Supabase continua sem teste, por falta de vaga gratuita;
- não há caminho testado para recuperar a senha da conta do SIGO. É a primeira tarefa da etapa 4;
- as medições foram duas, com um usuário, de uma rede doméstica e com o banco quase vazio. Elas não dizem como a API se comporta com muitos dados ou com vários pedidos ao mesmo tempo.

**Conferido com dados e serviços reais, em 30/12/2026:** a primeira cópia real, feita com sete migrações, voltou no Windows, com a oitava aplicada sobre os dados.

**Velocidade da API publicada**, do computador do autor até Ohio, às 00h31, com a API acordada:

| Rota | Metade dos pedidos até | 95% até | Pior | Falhas |
|---|---|---|---|---|
| `/health`, sem login nem banco | 166 ms | 261 ms | 605 ms | 0 de 50 |
| `/v1/profile`, com login e banco | 184 ms | 342 ms | 744 ms | 0 de 50 |

O requisito RNF-4 pede 95% das respostas em até 1 segundo. Ele foi atendido nas duas rotas que existem.

A diferença entre as medianas é de 18 ms. Quase todo o tempo é a distância e a rede, e não o login nem o banco. Por isso, a etapa 4 deve preferir uma resposta que já traga a tela inteira a vários pedidos em sequência.

## Bloco 5: acessibilidade

**Problema:** na versão web, que é a usada no dia a dia, os tamanhos de texto eram fixos. Quem aumentasse a fonte do iPhone continuaria vendo o SIGO do mesmo tamanho, contra o requisito RNF-11. O contorno dos campos tinha contraste de 1,4 e 1,5 para 1, e a recomendação é de 3 para 1.

**O que mudou:**
- os tamanhos de texto passaram a ser relativos, e no iPhone a base é o tamanho escolhido em Ajustes;
- os campos têm uma cor de contorno própria, mais forte. As linhas que só separam continuam discretas;
- um teste automático confere o contraste nos dois temas;
- com o cadastro fechado no Supabase, o app explica o motivo. Antes, ele pediria para conferir os dados;
- `acessibilidade.md` traz o roteiro de testes manuais.

**Efeito visível:** no tamanho padrão do iPhone, o texto fica cerca de 6% maior, porque a base dele é 17 px, e não 16.

**Testes, em 30/12/2026:** 33 testes do app; no Chrome, cinco tamanhos de base em duas larguras de tela, sem corte nem rolagem para o lado.

**Limitações:**
- o ajuste do iPhone só pode ser conferido no próprio iPhone;
- depois de mudar o tamanho em Ajustes, pode ser preciso recarregar o app;
- leitor de tela, teclado do iPhone e zoom seguem no roteiro manual, ainda não executado.

**Conferido no ambiente real, em 30/12/2026 (commit `5ae8808`):** com a fonte do iPhone no maior tamanho comum, a tela de login cresceu sem corte, e o contorno novo apareceu. O primeiro teste mostrou a versão antiga, o que revelou o problema 13.

## Bloco 6: atualização do app, documentos e parecer

**Problema 13, encontrado no uso:** depois da publicação, o iPhone continuou com a versão anterior. A hospedagem da Expo deixa o navegador reaproveitar os arquivos por 3.600 segundos. Uma correção de segurança poderia levar uma hora para chegar.

**O que mudou:** ao abrir, o app pede a página de novo e se recarrega uma vez se o código mudou. O cabeçalho oficial do Expo Router foi testado e não gera nada no modo de página única que o SIGO usa.

**Testes, em 30/12/2026, no Chrome, com um servidor que imita a hospedagem:** sem a mudança, a versão antiga continuou aparecendo sem nenhum pedido ao servidor; com ela, a nova apareceu na primeira abertura. Com o servidor fora do ar, o app abriu normalmente. Quando a página nunca bate com o código, ele recarrega uma vez e para.

**Limitações:** a mudança só vale a partir da versão que a contém, então a próxima atualização ainda pode demorar. O comportamento no Safari precisa ser visto na publicação seguinte. Não há teste automático no GitHub para isso.

**Documentos:** decisões 026 e 027, situação atualizada em seis documentos, riscos R15 e R16, e relatório da etapa 3 na versão 1.1, com a 1.0 mantida.

## Complemento: o que faltava registrar

Uma segunda leitura do pedido de revisão, em 30/12/2026, encontrou análises feitas e não escritas. A única mudança em código foi no script de medição, que passou a mostrar também a média e o percentil 99. A API e o app não mudaram.

### Autenticação

A avaliação está em `seguranca-autenticacao.md`: tentativas de senha, cadastros, enumeração, limites, cancelamento de sessão e CORS. Nenhuma situação pede mudança enquanto houver um usuário e o cadastro estiver desligado.

### Tempo de resposta sem a rede

Medido em 30/12/2026, com a API e um PostgreSQL 17.12 na mesma máquina de teste, em milissegundos:

| Medida | Média | p50 | p95 | p99 | Falhas |
|---|---|---|---|---|---|
| `/health`, 50 pedidos espaçados | 2 | 2 | 3 | 5 | 0 |
| `/v1/profile`, 50 pedidos espaçados | 7 | 7 | 8 | 9 | 0 |
| `/v1/profile`, 400 pedidos, 1 por vez | 3 | 3 | 4 | 5 | 0 |
| `/v1/profile`, 400 pedidos, 5 ao mesmo tempo | 15 | 15 | 21 | 27 | 0 |
| `/v1/profile`, 400 pedidos, 20 ao mesmo tempo | 58 | 57 | 98 | 136 | 0 |

O percentil 99 é o tempo que 99 de cada 100 pedidos não ultrapassam. Com 50 pedidos, ele quase coincide com o pior.

As duas primeiras linhas usam o mesmo roteiro da API publicada. A repetição anterior a elas teve um pedido de 170 ms em `/v1/profile`, nos primeiros usos da API recém-ligada. Na API publicada, a mediana dessa rota foi de 184 ms nas duas medições, contra 7 ms aqui. A diferença vem da distância, da rede e do servidor gratuito, que é mais lento que a máquina de teste.

O teste com pedidos simultâneos foi feito só em ambiente local, para não forçar os serviços gratuitos.

### Segunda medição da API publicada

Feita do computador do autor, em 30/12/2026, às 15h17, no commit `2050d5f`, em milissegundos:

| Rota | Média | p50 | p95 | p99 | Pior | Falhas |
|---|---|---|---|---|---|---|
| `/health` | 191 | 167 | 259 | 601 | 604 | 0 de 50 |
| `/v1/profile` | 205 | 184 | 208 | 676 | 719 | 0 de 50 |

As medianas repetem as da primeira medição, com diferença de até 1 ms, e o RNF-4 continua atendido.

**Retomada depois da suspensão:** o primeiro pedido, depois de cerca de 20 minutos sem uso, levou 27,3 segundos. É uma medição só. O Render informa cerca de um minuto, e o app continua esperando até 90 segundos.

### Bibliotecas e permissões do GitHub

Busca por falhas conhecidas, em 30/12/2026:

| Parte | Resultado |
|---|---|
| API | Nenhuma |
| App, bibliotecas de uso | 3 avisos moderados, todos na mesma cadeia: `expo`, `@expo/fingerprint` e `minimatch` |
| App, contando as de teste | 15 avisos: 11 moderados e 4 altos |

- Os 3 avisos moderados estão em uma ferramenta usada para montar o app, e não na página que o usuário abre.
- Os 4 altos vêm de `parse5`, usado pelo simulador de navegador dos testes. Ele só lê páginas do próprio projeto.
- A correção automática foi testada em uma cópia e não eliminou nenhum aviso. Forçá-la trocaria versões do Expo e dos testes. A decisão é esperar a atualização do Expo e repetir a busca no começo de cada etapa.
- As verificações do GitHub têm só permissão de leitura do repositório, não usam nenhum segredo real e fixam as ações pelo código do commit.

### Pendências trazidas da etapa 2

| Item | Classificação | Situação |
|---|---|---|
| Exclusão lógica | Resolvido | Decisão 020 |
| Validação do fuso | Resolvido | O banco recusa fuso inexistente |
| Isolamento com pedidos simultâneos | Resolvido | Testado com conexões reais |
| Histórico e itens de propostas | Resolvido | Bloco 1 desta revisão |
| Conteúdo em JSON das propostas | Parcial | O formato é validado, mas não tem número de versão. Rever na etapa 6 |
| Ciclos em dependências simultâneas | Etapa 4 ou depois | Procedimento em `dependencias.md`; só é necessário com TAR-4 |
| Conversão entre hora local e UTC | Etapa 4 | Tarefa 4.3 |
| Base dos 75% de frequência | Depende da coordenação do curso | Etapa 5 |

### Preparação da etapa 4

Rotas, partes reaproveitadas, testes e pontos a decidir estão em `etapa-4.md`.

## O que a etapa 4 precisa respeitar

1. Ao aprovar uma proposta, a API registra a resposta de cada item antes de mudar a situação da proposta (decisão 025).
2. O app cria o identificador de cada registro novo. É o que impede duplicação quando uma gravação responde 503.
3. Uma tela, uma resposta: a rede custa cerca de 170 ms por pedido, e o banco, menos de 20 ms.
4. A API muda antes do app. Cada mudança de rota precisa funcionar com o app anterior.
5. Tabela nova entra em `tests/isolamento.sql` e em `tests/massa.sql`.
6. Ciclos indiretos entre tarefas e conversão entre hora local e UTC são conferidos na API, porque o banco não os impede.

## Parecer

**A etapa 3 está pronta, e a etapa 4 pode começar quando o autor aprovar.** Nenhum problema crítico foi encontrado, e os 13 encontrados foram corrigidos. O isolamento entre usuários foi testado por tabela, com volume e no Supabase.

Dois cuidados:
- a recuperação de senha deve ser a primeira tarefa. Até ela ficar pronta, o SIGO não é adequado para o uso diário;
- dados reais podem entrar, com cópia semanal e antes de cada migração.

**Riscos que continuam:** um só banco para desenvolvimento e uso real; restauração nunca feita em um projeto novo do Supabase; roteiro de acessibilidade quase todo por executar; tokens legíveis por código malicioso na web; e um app que pode ser exibido dentro de outro site.
