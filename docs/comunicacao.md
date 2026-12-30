# Comunicação entre app, API e banco do SIGO

- Versão: 1.3
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/comunicacao.md`
- Depende de: `docs/arquitetura.md` 0.1 e `docs/casos-de-uso.md` 0.1

Implementados na etapa 3: a verificação do token, a leitura do perfil e o formato de erro. O restante está **planejado**.

## 1. Login e sessão

**Requisitos:** CON-1, CON-3, RNF-1.

```mermaid
sequenceDiagram
    actor U as Usuário
    participant A as App
    participant S as Supabase Auth
    participant F as API FastAPI
    participant B as PostgreSQL

    U->>A: E-mail e senha
    A->>S: Pedido de login
    alt Dados incorretos
        S-->>A: Recusado
        A-->>U: E-mail ou senha inválidos
    else Dados corretos
        S-->>A: Token de acesso e token de renovação
        A->>A: Guarda a sessão no aparelho
        A->>F: GET /v1/profile com o token
        F->>S: Busca a chave pública, se não estiver em memória
        S-->>F: Chave pública
        F->>F: Verifica assinatura, emissor, público e validade
        F->>B: Lê o perfil ou cria no primeiro acesso
        B-->>F: Perfil
        F-->>A: 200 e o perfil
        A-->>U: Tela Hoje
    end
```

**O que observar**
- A senha vai direto ao Supabase. A API do SIGO nunca a recebe.
- O token de acesso tem vida curta. O app usa o token de renovação para obter outro sem pedir a senha.
- Se a renovação falhar, o app volta ao login.
- **Limitação:** depois do logout, um token de acesso já copiado ainda funciona até vencer. Por isso, a validade deve ser curta.

## 2. Consulta de dados

**Exemplo:** abrir a tela "Hoje". **Requisitos:** HOJ-1 a HOJ-4, GER-2 a GER-4.

```mermaid
sequenceDiagram
    actor U as Usuário
    participant A as App
    participant F as API FastAPI
    participant B as PostgreSQL

    U->>A: Abre a tela Hoje
    A-->>U: Dados do cache e hora da última atualização
    A->>F: GET /v1/dashboard/today com o token
    F->>F: Verifica o token
    alt Token inválido ou vencido
        F-->>A: 401
        A->>A: Renova o token e repete uma vez
    else Token válido
        F->>B: Abre a transação e informa o usuário
        F->>B: Consulta eventos, tarefas, avaliações e propostas
        Note over B: O RLS devolve só as linhas do usuário
        B-->>F: Dados
        F->>B: Encerra a transação
        F-->>A: 200 e o resumo do dia
        A-->>U: Tela atualizada
    end
```

**O que observar**
- O usuário vê o cache antes da resposta. Isso reduz o efeito da espera quando o servidor gratuito está em repouso.
- "Hoje" é calculado com o fuso do perfil, e não com o do servidor.
- Se a consulta falhar, o cache continua na tela, com aviso e opção de repetir.

## 3. Aprovação de uma proposta

**Caso de uso:** CU-4. **Requisitos:** PRO-1 a PRO-3, RNF-8.

```mermaid
sequenceDiagram
    actor U as Usuário
    participant A as App
    participant F as API FastAPI
    participant B as PostgreSQL

    U->>A: Aprova a proposta
    A->>F: Identificadores dos itens aceitos
    F->>F: Verifica o token
    F->>B: Abre a transação e informa o usuário
    F->>B: Lê a proposta e seus itens e trava
    alt Já executada com os mesmos itens
        F-->>A: 200 com o mesmo resultado
    else Já executada com outros itens, recusada, substituída ou expirada
        F-->>A: 409 e a situação atual
    else Pendente
        F->>B: Lê a agenda e as atividades atuais
        alt Horário ocupado ou atividade mudou
            F->>B: Desfaz a transação
            F-->>A: 409 e os itens afetados
            A-->>U: Aplicar os demais ou gerar outra proposta
        else Tudo continua válido
            F->>B: Cria os eventos
            F->>B: Muda a situação para executada
            F->>B: Grava o histórico e confirma
            F-->>A: 200 e os eventos criados
            A->>A: Atualiza a agenda
            A-->>U: Plano aplicado
        end
    end
```

### O que o app pode enviar

O pedido é `POST /v1/proposals/{id}/approve`, com um único campo:

```json
{ "item_ids": ["b1f0", "c2a7"] }
```

O app diz **quais** itens foram aceitos. Horários, atividades e durações são lidos do banco. Se um identificador não pertence à proposta, a API responde 422 e nada é gravado. Se a lista vier vazia, também.

### Versão da proposta

Uma proposta nunca é editada depois de criada. Um plano diferente é outra proposta, com outro identificador, e a anterior passa a substituída. Por isso, o próprio identificador indica a versão que o usuário viu, sem um número separado.

### Conferência antes de executar

Dentro da mesma transação, a API confirma, para cada item aceito:

1. O horário ainda não começou.
2. O horário não se sobrepõe a outro evento e respeita o intervalo mínimo.
3. A atividade existe e não foi concluída.
4. O bloco termina antes do prazo atual da atividade, salvo tarefa atrasada.
5. As horas dos itens não passam das horas que ainda faltam.

Se algum item falhar, nada é gravado. A resposta lista cada item e o motivo.

### Situações e respostas

| Situação da proposta | Aprovar | Recusar |
|---|---|---|
| Pendente | Executa ou devolve 409 com os itens afetados | Passa a recusada |
| Executada, mesmos itens | 200, mesmo resultado | 409 |
| Executada, itens diferentes | 409 | 409 |
| Recusada | 409 | 200, sem mudança |
| Substituída ou expirada | 409 | 409 |

Uma proposta pendente é tratada como expirada quando todos os seus horários já passaram. Essa conferência ocorre na leitura, sem processo agendado.

**Histórico:** cada item registra se foi aceito. A proposta registra a situação e a hora da decisão. Nada disso é apagado.

**O que observar**
- **A trava** faz um segundo pedido esperar o primeiro terminar. Ele então encontra a proposta já executada e não duplica nada.
- **Se o usuário escolher aplicar os demais**, o app envia um novo pedido só com esses itens. A agenda é conferida outra vez.
- **Se a API falhar antes da confirmação**, o banco desfaz tudo e a proposta continua pendente.
- **Proposta de outro usuário** devolve 404, como se não existisse.
- **Limitação aceita:** se um evento for criado em outro aparelho no exato momento da aprovação, os dois podem se sobrepor. A agenda já permite sobreposição e mostra o conflito (AGE-5).

## 4. Regras comuns da API

### Endereços
- Todos começam com `/v1`. Uma mudança incompatível criaria `/v2`, sem quebrar o app instalado.
- Nomes em inglês, no plural e com letras minúsculas: `/v1/events`, `/v1/tasks`.
- O usuário nunca é informado no endereço nem no corpo. Ele vem sempre do token.

### Datas
- Instantes seguem o padrão ISO 8601, com indicação de UTC: `2026-12-29T18:00:00Z`.
- Datas sem hora usam `2026-12-29`.

### Códigos de resposta

| Código | Significado | O que o app faz |
|---|---|---|
| 200 / 201 | Sucesso / registro criado | Atualiza a tela |
| 204 | Excluído, sem conteúdo | Remove da lista |
| 401 | Token ausente, inválido ou vencido | Renova e repete uma vez. Volta ao login só se a renovação ou o token novo for recusado; se a renovação falhar por outro motivo, mantém a sessão |
| 404 | Não existe para este usuário | Avisa e atualiza a lista |
| 409 | Conflito com o estado atual | Mostra as opções |
| 422 | Dados inválidos | Indica o campo |
| 500 | Falha interna | Mostra mensagem genérica e opção de repetir |
| 503 `auth_unavailable` | Não foi possível buscar a chave que confere o login | Mantém a sessão e oferece repetir |
| 503 `service_unavailable` | Banco fora do ar, conexão perdida, conexões ocupadas ou tempo esgotado | Mantém a sessão e oferece repetir |

### Formato de erro

```json
{
  "code": "proposal_conflict",
  "message": "Dois horários foram ocupados depois da criação da proposta.",
  "details": [{ "item_id": "b1f0", "reason": "time_taken" }],
  "request_id": "7c9e"
}
```

- O app decide o que fazer pelo `code`, nunca pelo texto da mensagem.
- O `request_id` aparece também no log. Ele permite achar a falha sem registrar dados pessoais.
- Um erro 500 nunca mostra detalhes internos.

### Repetição sem duplicar
- O app cria o identificador (UUID) de cada registro novo antes de enviar.
- Se a resposta se perder, o app repete o pedido com o mesmo identificador. A API devolve o registro que já existe.
- Na aprovação, quem evita a duplicação é a situação da proposta, conferida com ela travada.
- Consultas podem ser repetidas automaticamente. Gravações só se repetem quando o usuário toca em repetir.

### Espera
- Após 5 segundos sem resposta, o app informa que o servidor está iniciando.
- Após 90 segundos, o app encerra a espera e oferece repetir.

### Limites
- A agenda exige início e fim, com no máximo 62 dias. Assim, as repetições calculadas nunca crescem sem controle.
- As outras listas devolvem 50 itens por página, no máximo 100, e um marcador para pedir a próxima. O marcador aponta para o último item recebido, então um registro novo não desloca as páginas.

## 5. Dados guardados no aparelho

O TanStack Query guarda as respostas da API em memória e grava uma cópia no aparelho: no armazenamento do navegador, na versão web, ou na área privada, no app nativo. A proteção do token está em `arquitetura.md`.

| Idade dos dados | O que o app faz |
|---|---|
| Até 5 minutos | Usa sem consultar de novo ao trocar de tela |
| De 5 minutos a 24 horas | Mostra e atualiza em seguida |
| De 24 horas a 7 dias | Mostra com o aviso "dados de ontem" ou da data, e atualiza |
| Mais de 7 dias | Apaga e pede conexão |

Os prazos são valores iniciais, escolhidos por julgamento.

| Situação | O que aparece |
|---|---|
| Primeira abertura, sem cache | Indicador de carregamento |
| Há cache e a atualização está em andamento | Os dados, com um sinal discreto |
| A atualização falhou | Os dados, a hora da última atualização e a opção de repetir |
| Sem internet | Os dados, um aviso fixo e a edição bloqueada |

Regras:
- A hora da última atualização aparece sempre que os dados não vieram do servidor naquele momento.
- A tela só muda depois que a API confirma a gravação. Em seguida, o app pede de novo os dados afetados. Exemplo: aprovar uma proposta atualiza a agenda, as propostas e a tela Hoje.
- A tela Hoje de outro dia nunca é mostrada como se fosse a de hoje.
- Uma versão nova do app que mude o formato dos dados descarta a cópia antiga.
- Ao sair da conta, tudo é apagado.

## 6. Testes que saem deste documento

1. Token ausente, vencido, adulterado ou de outro emissor recebe 401.
2. O usuário B recebe 404 ao pedir ou aprovar uma proposta do usuário A.
3. Duas aprovações simultâneas criam os eventos uma única vez.
4. Uma falha provocada durante a criação não deixa nenhum evento gravado.
5. Um horário ocupado depois da proposta gera 409 e não altera a agenda.
6. O mesmo registro enviado duas vezes existe uma única vez.
7. Um item de outra proposta no pedido gera 422 e não grava nada.
8. Aprovar de novo com itens diferentes gera 409.
9. Uma tarefa concluída depois da proposta gera 409.
10. Um período de 63 dias na agenda é recusado.
11. Dados com mais de 24 horas mostram o aviso; com mais de 7 dias, não aparecem.

### Fluxos entre módulos

| Fluxo | Módulos | A partir da etapa |
|---|---|---|
| Criar disciplina com aula e ver a aula na agenda | Universidade e Agenda | 5 |
| Cadastrar prova, gerar proposta, aprovar e ver o bloco na agenda | Universidade, Planejamento e Agenda | 6 |
| Marcar bloco como perdido e gerar outro plano | Planejamento e Agenda | 6 |
| Excluir disciplina e manter as tarefas | Universidade, Agenda e Tarefas | 5 |
