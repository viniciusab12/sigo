# Segurança do acesso ao banco do SIGO

- Versão: 2.2
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/seguranca-banco.md`
- Usado nas etapas 2 (papéis e políticas) e 3 (conexão da API)

Papéis, privilégios e políticas estão **aplicados e testados no projeto de desenvolvimento do Supabase**. O código da API, seções 4 e 5, está **implementado e testado** em banco temporário.

## 1. Papéis

| Papel | Quem usa | Pode | Não pode |
|---|---|---|---|
| Administrativo | Só as migrações, fora da API | Criar e alterar tabelas; é dono delas | Ser usado pela API |
| `pos_api` | A conexão da API | Entrar no banco e assumir `pos_user` | Ler tabelas por conta própria, criar objetos, ignorar o RLS |
| `pos_user` | Cada transação de um usuário | Operar nas tabelas, só nas linhas permitidas pelo RLS | Entrar no banco diretamente |

O `pos_api` é criado com `LOGIN` e `NOINHERIT`. Ele não é superusuário, não ignora o RLS e não cria bancos nem papéis, que são os padrões do PostgreSQL. Os testes conferem todos esses atributos.

**Por que um papel próprio:** o desenho inicial usava `authenticated`, do Supabase. Com `pos_user`, os papéis do Supabase não têm nenhum acesso a `pos`. Mesmo que alguém exponha o esquema por engano na API automática, ela não consegue ler nada. O motivo completo está na decisão 017.

**Senha:** a migração cria o `pos_api` sem senha. Ela é definida à mão em cada ambiente e nunca entra no repositório.

**Por que `NOINHERIT`:** sem ele, o `pos_api` já teria os privilégios de `pos_user` antes de informar o usuário. Com ele, uma consulta feita fora do procedimento correto dá erro de permissão. Um erro visível é melhor que uma lista vazia sem explicação.

**Por que o dono importa:** por padrão, o dono de uma tabela não passa pelo RLS dela. Um superusuário ou um papel com `BYPASSRLS` nunca passa.

## 2. Privilégios de `pos_user`

| Tabela | Ler | Criar | Alterar | Excluir |
|---|---|---|---|---|
| `proposals` | Sim | Sim | Só situação e hora da decisão | Não |
| `proposal_items` | Sim | Sim | Só `accepted` e `block_id` | Não |
| `tasks`, `assessments`, `subjects`, `goals` | Sim | Sim | Sim; excluir é preencher `deleted_at` | Não |
| `planned_blocks` e eventos de bloco | Sim | Sim | Sim | Só se ainda não começaram |
| Demais tabelas do MVP | Sim | Sim | Sim | Sim |

Os papéis `anon` e `authenticated`, do Supabase, não recebem nada. O esquema `pos` não é exposto na API automática do Supabase.

## 3. Políticas

- O RLS é ligado em toda tabela do esquema `pos`, na mesma migração que a cria.
- Leitura e exclusão: a linha precisa ter o `user_id` do usuário informado.
- Criação e alteração: a linha **resultante** também. Isso impede criar registros em nome de outro ou transferi-los.
- As políticas usam a função `pos.current_user_id()`, que só devolve o usuário depois de conferir a assinatura da API.
- Se nenhum usuário for informado, a comparação não é verdadeira para nenhuma linha.
- As chaves estrangeiras incluem o `user_id`, porque o RLS não as protege.

## 4. O caminho de cada requisição

1. A API verifica o token: assinatura, algoritmo permitido, emissor, público e validade.
2. Pega uma conexão do pool e abre uma transação.
3. Assina o identificador do usuário e uma validade de 60 segundos, e informa o resultado com `set_config('pos.context', ..., true)`.
4. Assume o papel com `SET LOCAL ROLE pos_user`.
5. Executa as consultas.
6. Confirma ou desfaz a transação. Usuário e papel são descartados.
7. Devolve a conexão ao pool.

O valor `true` no passo 3 e a palavra `LOCAL` no passo 4 limitam o efeito à transação. Sem eles, a identidade ficaria na conexão e poderia passar para o próximo usuário.

### Regras no código da API
- Só uma função abre transações. Rotas e serviços recebem a sessão pronta.
- Nenhum serviço confirma a transação no meio. Depois disso, a identidade já teria sido descartada.
- Todo valor vai como parâmetro da consulta, nunca montado dentro do texto SQL. Esta é a principal defesa contra injeção.
- A chave de assinatura fica só em uma variável de ambiente do servidor e nunca aparece em logs.
- A chave administrativa do Supabase não é configurada na API.

### Como a assinatura funciona

O contexto tem três partes: usuário, validade e assinatura. A assinatura é um HMAC-SHA256, calculado com uma chave que existe em dois lugares: no servidor da API e na tabela `pos_private.context_keys`.

O papel `pos_user` pode mudar o texto do contexto, mas não consegue ler a chave. Sem ela, não produz uma assinatura válida para outro usuário, e o banco recusa a consulta com erro. O banco também recusa validade maior que 5 minutos, para limitar o estrago de um erro na API.

Só a função `pos.current_user_id()` lê a chave. Ela roda com o privilégio do dono (`security definer`), tem caminho de busca fixo e devolve apenas o identificador já conferido.

**Para trocar a chave:** inserir a nova na tabela, atualizar a variável da API e apagar a antiga. As duas valem durante a troca.

## 5. Checagem ao iniciar

Antes de aceitar requisições, a API consulta o próprio papel e **se recusa a iniciar** se:

- ele for superusuário ou tiver `BYPASSRLS`;
- ele for dono de alguma tabela de `pos` ou membro do papel que é dono;
- existir tabela em `pos` sem RLS ligado;
- alguma tabela não tiver exatamente uma política permissiva, ou se ela não for a comparação com o usuário assinado;
- algum papel além do dono e de `pos_user` tiver acesso ao esquema ou às tabelas;
- o papel herdar privilégios ou o esquema `pos` estiver vazio;
- `pos_api` ou `pos_user` tiver acesso ao esquema das chaves.

A API também assina um contexto de teste. Se a chave dela for diferente da que está no banco, não inicia.

A consulta está em `supabase/checks/verificar_papel.sql`. Ela devolve uma linha para cada problema.

Uma configuração errada derruba a API em vez de expor dados.

## 6. Testes obrigatórios

Os testes percorrem **todas** as tabelas de `pos`. Uma tabela nova sem teste faz a verificação falhar.

| Nº | Teste | Resultado esperado |
|---|---|---|
| 1 | A lê registros de B | Nenhuma linha |
| 2 | A altera ou exclui registro de B | Nenhuma linha afetada |
| 3 | A cria registro em nome de B | Recusado |
| 4 | A transfere um registro para B | Recusado |
| 5 | A liga um registro seu a um registro de B | Recusado |
| 6 | Consulta sem usuário informado | Nenhuma linha |
| 7 | Consulta com `pos_api` sem assumir o papel | Erro de permissão |
| 8 | A e B usam a mesma conexão em sequência, com confirmação e com erro no meio | Nenhum vê dados do outro |
| 9 | Pedidos simultâneos de A e B pela API | Cada um recebe só os seus |
| 10 | Alterar o horário de um item de proposta | Erro de permissão |
| 11 | Iniciar a API com papel administrativo | A API não inicia |
| 12 | Acessar `pos` pela API automática do Supabase | Recusado |
| 13 | Falsificar o usuário com SQL livre no papel `pos_user` | Recusado, em todas as tentativas |
| 14 | Injeção de SQL em uma consulta mal escrita | Não alcança dados de outro usuário |

## 7. Auditoria: o usuário pode ser falsificado?

### O que estava errado

Na versão anterior, a API gravava o identificador em `pos.user_id` e o RLS confiava nele. Qualquer SQL executado como `pos_user` podia trocar esse valor.

**O risco não existia em uso normal.** Um cliente nunca escolhe o usuário: ele vem do token verificado, e a consulta usa parâmetros. O risco aparecia se uma rota montasse uma consulta juntando texto do usuário. Nesse caso, foi possível ler uma tarefa de outra pessoa em um banco de teste. A mesma entrada, enviada como parâmetro, não vazou nada.

Ou seja, um único descuido na API anulava o RLS, que existe justamente para proteger contra descuidos.

### Respostas da auditoria

| Pergunta | Antes | Agora |
|---|---|---|
| Quem identifica o usuário? | A API, pelo token | Igual |
| `pos_user` altera o contexto? | Sim, e o banco aceitava | Pode alterar o texto, e o banco recusa |
| O identificador pode ser falsificado? | Sim, com SQL livre | Não, sem a chave |
| O que uma injeção de SQL alcança? | Dados de todos | Só os dados do próprio usuário |
| O pool pode misturar usuários? | Não; o contexto acaba com a transação | Igual |
| Autenticação e autorização estão separadas? | Sim, mas o banco confiava sem conferir | Sim: a API autentica e assina; o banco confere e autoriza |

### Alternativas comparadas

| Alternativa | Segurança | Custo |
|---|---|---|
| Contexto simples | Depende de não haver nenhuma injeção | Nenhum |
| Conferir o token do Supabase no banco | Boa | O token usa chave assimétrica, e o pgcrypto não confere esse tipo de assinatura. Exigiria uma extensão que o projeto não controla |
| Acessar dados só por funções | Boa | Uma função para cada operação; duplica as regras da API |
| Permitir definir o contexto uma só vez por transação | Boa | Exige gravar em uma tabela a cada pedido |
| **Contexto assinado pela API** | Boa | Uma chave para guardar e cerca de 0,15 ms por consulta no teste |

### O que a assinatura não resolve

- Quem controla o servidor da API tem a chave e pode agir como qualquer usuário.
- Uma injeção ainda pode ler e estragar os dados do próprio usuário da sessão. Por isso, os parâmetros continuam obrigatórios.
- Um contexto válido copiado serve até vencer, em até 60 segundos. Enviado como parâmetro, ele não aparece na lista de atividades do banco, o que foi testado.
- Se a API verificar mal o token e assinar o usuário errado, o banco vai aceitar.

### Situação dos testes

| Testes | Onde foram executados | Situação |
|---|---|---|
| 1 a 6, 10 e 13 | PostgreSQL 16.16, 17.12 e 19.0 | Passaram |
| 7, 8 e 14, com conexões reais | PostgreSQL 16.16 e 17.12 | Passaram |
| 9, pela API e direto no banco | PostgreSQL 17.12; no banco, também 16.16 | Passou |
| 11, com a API recusando o início | PostgreSQL 17.12 | Passou |
| 1 a 7, 10 e 13 | Supabase, PostgreSQL 17.12 | Passaram |
| 12, sem e com login | Supabase | Passou |

O teste 13 faz 19 tentativas, como contexto sem assinatura, assinatura de outro usuário, contexto vencido, leitura da chave e troca da função.

Para conferir os próprios testes, proteções foram removidas de propósito, entre elas a conferência da assinatura e a da validade. Os testes acusaram cada uma. Os testes que gravam dados com conexões simultâneas não rodam no Supabase.

## 8. Se houver vazamento

1. Tirar a API do ar.
2. Trocar a senha do `pos_api` e a chave de assinatura, e encerrar as sessões ativas.
3. Descobrir a causa e criar um teste que a reproduza.
4. Corrigir, executar todos os testes e só então voltar.
5. Avisar as pessoas afetadas, se houver outros usuários.
