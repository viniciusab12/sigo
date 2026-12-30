# Arquitetura do SIGO, Sistema Inteligente de Gestão e Organização pessoal

- Versão: 1.2
- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/arquitetura.md`
- Depende de: `docs/escopo.md` 0.3, `docs/requisitos.md` 0.2 e `docs/casos-de-uso.md` 0.1

**Situação em 30/12/2026:** app, API, banco e login estão implementados e publicados, com o módulo de perfil. Os demais módulos, o cache no aparelho e o motor estão planejados.

## 1. Visão geral

O SIGO é um aplicativo mobile que conversa com uma única API. A API é um monólito modular: um só programa, dividido em módulos com fronteiras claras. Os dados ficam em um banco PostgreSQL no Supabase.

```mermaid
flowchart TB
    subgraph celular["Celular, no navegador ou no Expo Go"]
        telas["Telas e navegação"]
        cache["Cache de leitura"]
        telas --- cache
    end

    subgraph supabase["Supabase"]
        auth["Supabase Auth"]
        banco[("PostgreSQL com RLS")]
        auth ~~~ banco
    end

    subgraph servidor["Servidor da API"]
        rotas["Rotas FastAPI"]
        regras["Regras de negócio"]
        motor["Motor de planejamento"]
        acesso["Acesso a dados"]
        rotas --> regras
        regras --> motor
        regras --> acesso
    end

    telas -->|"login"| auth
    telas -->|"HTTPS e token"| rotas
    rotas -.->|"chave pública"| auth
    acesso -->|"transação em nome do usuário"| banco
```

## 2. Responsabilidade de cada parte

| Parte | Faz | Não faz |
|---|---|---|
| Telas | Mostram dados, coletam entradas e validam o formato | Calcular prioridade ou decidir permissões |
| Cache de leitura | Guarda as últimas respostas para consulta sem internet | Guardar edições para enviar depois |
| Supabase Auth | Cadastro, login, recuperação de senha e emissão do token | Guardar dados do SIGO |
| Rotas | Conferem o token, validam a entrada e devolvem a resposta | Conter regra de negócio |
| Regras de negócio | Aplicam os requisitos e coordenam os módulos | Escrever SQL |
| Motor | Calcula prioridades e distribui horários | Acessar banco, rede ou relógio |
| Acesso a dados | Lê e grava no banco | Decidir regras |
| PostgreSQL | Guarda os dados, garante restrições e isola usuários | Calcular propostas |

## 3. Módulos do MVP

| Módulo | Responsável por | Requisitos |
|---|---|---|
| `profile` | Perfil e preferências | CON-3 |
| `agenda` | Eventos, repetições, exceções e conflitos | AGE-1 a AGE-6 |
| `goals` | Objetivos | OBJ-1 |
| `academic` | Semestres, disciplinas, aulas, avaliações e faltas | UNI-1 a UNI-6 |
| `tasks` | Tarefas e dependências | TAR-1 a TAR-5 |
| `planning` | Motor, propostas e histórico | MOT-1 a MOT-6, PRO-1 a PRO-3 |
| `dashboard` | Resumo da tela "Hoje" | HOJ-1 a HOJ-4 |

Cadastro e login (CON-1 e CON-2) ficam com o Supabase Auth.

### Quem pode chamar quem

```mermaid
flowchart TD
    dashboard --> planning
    dashboard --> tasks
    dashboard --> academic
    dashboard --> agenda
    planning --> tasks
    planning --> academic
    planning --> goals
    planning --> agenda
    planning --> profile
    tasks --> academic
    tasks --> goals
    academic --> agenda
```

As setas seguem sempre para baixo. Se dois módulos precisarem um do outro, a divisão está errada e deve ser revista.

### Diferenças em relação ao plano original

- `scheduler` e `prioritization` viraram partes de `planning`. Um não tem uso sem o outro.
- `users` virou `profile`, porque a conta pertence ao Supabase Auth.
- `notifications`, `analytics` e `integrations` não serão criados até existir uso real.
- `assistant`, `projects`, `career`, `finance` e `fitness` entram depois do MVP, com a mesma estrutura.

## 4. Camadas dentro de um módulo

| Arquivo | Conteúdo |
|---|---|
| `routes.py` | Endereços da API e códigos de resposta |
| `schemas.py` | Formato dos dados que entram e saem |
| `service.py` | Regras de negócio; é a única porta de entrada para outros módulos |
| `repository.py` | Consultas ao banco |
| `models.py` | Representação das tabelas |

Regras:
1. Um módulo só importa o `service.py` de outro.
2. A rota chama o serviço, e o serviço chama o repositório. Nenhuma camada é pulada.
3. O serviço recebe a transação já aberta. Assim, uma ação que passa por vários módulos grava tudo ou nada (RNF-8).

## 5. Segurança

O acesso é verificado em três pontos independentes:

| Ponto | Verificação | Se falhar |
|---|---|---|
| Rota | Assinatura, emissor, público e validade do token | Resposta 401 |
| Serviço | O registro existe para este usuário | Resposta 404, sem revelar que ele existe |
| Banco | RLS: `user_id` igual ao do token | Nenhuma linha é lida ou alterada |

### Como o RLS funciona com o FastAPI

A API usa um papel de banco próprio, `pos_api`. Ele não é dono das tabelas nem tem permissão para ignorar o RLS. Cada requisição segue estes passos:

1. A API abre uma transação.
2. Informa ao banco o usuário do token já verificado, com a assinatura da API.
3. Troca para o papel `pos_user`, só dentro da transação.
4. Executa as consultas. As políticas comparam o `user_id` com o usuário informado.
5. Confirma ou desfaz a transação. A identidade é descartada junto.

O passo 5 impede que a identidade de um usuário vaze para outro quando a conexão é reaproveitada.

Os privilégios, a checagem ao iniciar e os testes estão em `docs/seguranca-banco.md`.

### Fechar a porta lateral

O Supabase também oferece uma API automática para as tabelas. Se ela ficasse aberta, um usuário autenticado poderia gravar direto no banco, sem passar pelas regras do FastAPI. Por isso, as tabelas ficam em um esquema próprio, `pos`, que não é exposto por essa API e ao qual os papéis do Supabase não têm acesso.

### Segredos

| Dado | Onde fica | É secreto? |
|---|---|---|
| Endereço do Supabase e chave publicável | App | Não, por definição |
| Token da sessão, na web | Armazenamento do navegador | Sim |
| Token da sessão, no app nativo | Armazenamento protegido do aparelho | Sim |
| Senha do papel `pos_api` | Variável de ambiente do servidor | Sim |
| Chave que assina o usuário | Variável de ambiente do servidor e tabela protegida no banco | Sim |
| Senha administrativa do banco | Só para migrações, fora da API | Sim |

Ao sair da conta, o app apaga o token e o cache.

### Cuidados da versão web

O navegador não oferece um lugar tão protegido quanto o app nativo. Um código malicioso que rodasse dentro da página poderia ler o token. Por isso:

- o app não carrega scripts de terceiros, como anúncios ou estatísticas;
- textos digitados pelo usuário nunca são tratados como HTML;
- uma política de conteúdo (CSP) limita de onde a página pode carregar código e com quais endereços pode conversar;
- o token de acesso tem validade curta;
- a API aceita pedidos de navegador só do endereço do app (CORS). Isso não substitui a verificação do token.

## 6. Dados

- **Datas:** instantes em UTC. Repetições guardam hora local e fuso, para a aula das 8h continuar às 8h.
- **Repetições:** o banco guarda a regra e as exceções. O backend calcula as ocorrências do período pedido.
- **Origem do evento:** cada evento registra se foi criado pelo usuário, por uma aula ou pelo motor. Só os do motor podem ser movidos (AGE-4).
- **Exclusão:** lógica para tarefas, avaliações, disciplinas e objetivos, que têm histórico; física para o restante.
- **Migrações:** arquivos SQL versionados, com tabelas, restrições e políticas RLS juntas.

## 7. Ambientes

| Ambiente | Finalidade | Dados |
|---|---|---|
| Desenvolvimento | API e app no Windows, banco em um projeto gratuito do Supabase | Fictícios |
| Testes | GitHub Actions, com banco criado e descartado a cada execução | Fictícios |
| Produção | Uso diário | Reais |

O Supabase local depende do Docker Desktop, que pesaria demais em um computador com 8 GB de memória. O desenvolvimento usa o mesmo projeto gratuito do Supabase que guarda os dados reais, com uma conta de teste separada (decisão 023), e os testes automáticos usam um PostgreSQL temporário no GitHub (decisão 022).

A API conecta ao banco pelo pooler do Supabase em modo de sessão, que funciona em redes IPv4 e aceita papel próprio.

## 8. Como a arquitetura atende aos requisitos

| Requisito | Solução |
|---|---|
| GER-2, consulta sem internet | Cache de leitura no app |
| GER-4, isolamento | Três verificações e testes por tabela |
| PRO-2, não duplicar | A proposta é travada na transação e só muda de situação uma vez |
| RNF-1 e RNF-3 | Verificação do token na entrada e registro sem conteúdo pessoal |
| RNF-4 e RNF-5 | Consultas por período e motor em memória |
| RNF-8, tudo ou nada | Uma transação por requisição |

## 9. Onde a arquitetura pode falhar

| Ponto | Consequência | Como verificar cedo |
|---|---|---|
| Papel e RLS mal configurados | Dados expostos ou consultas vazias | Primeiro teste da etapa 3, antes de qualquer módulo |
| Servidor gratuito em repouso | Primeira abertura do dia lenta | Medir na etapa 3; o cache mostra dados enquanto isso |
| Projeto gratuito do Supabase pausado | API sem banco | Uso diário evita; retirar do plano gratuito se ocorrer |
| Repetições e fusos | Evento no dia ou na hora errada | Testes próprios antes da tela da agenda |

## 10. O que esta arquitetura deixa de fora

- **Microsserviços e filas:** não há volume nem equipe que justifiquem.
- **Cache no servidor:** o banco atende um usuário com folga.
- **Edição sem internet:** exigiria resolver conflitos entre aparelho e servidor.
- **Processos agendados:** o MVP não precisa de tarefa rodando sozinha no servidor.

Cada item pode ser acrescentado depois sem refazer os módulos, exceto a edição sem internet, que mudaria o app e a API.
