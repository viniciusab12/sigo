# Estratégia de migração e dados fictícios do SIGO

- Versão: 1.2
- Data: 29/12/2026
- Estado: atualizado na etapa 3; primeira aplicação feita no projeto de desenvolvimento
- Caminho no repositório: `docs/migracoes.md`

As migrações foram aplicadas no projeto de desenvolvimento em 29/12/2026. Os dados fictícios ainda não foram carregados nele. No Windows, os comandos começam com `npx.cmd`.

## 1. Princípios

1. O banco só muda por arquivos em `supabase/migrations`. Nada é alterado pelo painel.
2. Uma migração aplicada em produção não é editada nem apagada.
3. Para corrigir um erro, cria-se outra migração. O projeto não mantém arquivos para desfazer, porque desfazer uma exclusão não traz os dados de volta. Quem faz isso é a cópia de segurança.
4. Cada arquivo trata de um assunto.
5. Uma tabela nova traz, no mesmo arquivo: RLS, política, privilégios, índices e gatilho de `updated_at`. No conjunto inicial, os privilégios e políticas ficaram no sétimo arquivo, porque nenhum dado existia entre um e outro.

## 2. Caminho de uma mudança

| Passo | Onde | O que acontece |
|---|---|---|
| 1 | Computador | Criar o arquivo com `npx.cmd supabase migration new nome_da_mudanca` |
| 2 | Computador | Ver o que será aplicado no desenvolvimento: `npx.cmd supabase db push --remote --dry-run` |
| 3 | Desenvolvimento | Aplicar com `npx.cmd supabase db push --remote` e conferir |
| 4 | GitHub | Pull request; os testes rodam em um banco novo |
| 5 | Computador | Fazer a cópia de segurança da produção |
| 6 | Produção | Ligar a pasta ao projeto de produção com `supabase link` e ver o que será aplicado: `npx.cmd supabase db push --remote --dry-run` |
| 7 | Produção | Aplicar: `npx.cmd supabase db push --remote`; depois, ligar a pasta de volta ao desenvolvimento |
| 8 | Produção | Publicar a API; ela faz a checagem ao iniciar |

O banco é atualizado antes da API. Por isso, a mudança precisa funcionar também com a versão anterior da API, por alguns minutos.

## 3. Mudanças que podem quebrar o que está no ar

Renomear ou remover uma coluna em uma só etapa quebra a API ou o app antigo. A mudança é dividida em três entregas:

1. **Acrescentar:** criar a coluna nova, opcional, e copiar os dados.
2. **Trocar:** publicar a API e o app que usam a nova.
3. **Remover:** apagar a antiga em outra migração, depois que nenhuma versão em uso precisar dela.

Tornar uma coluna obrigatória segue a mesma ideia: primeiro preencher os valores vazios, depois exigir.

## 4. Se uma migração falhar

- Cada arquivo deve ser aplicado por inteiro ou não ser aplicado. Por isso, comandos que não funcionam dentro de uma transação, como `create index concurrently`, ficam sozinhos em um arquivo.
- Se falhar antes de gravar, corrigir o arquivo, testar e repetir.
- Se aplicou e o resultado está errado, criar uma migração de correção.
- Se houve perda de dados, parar a API e seguir `docs/backup.md`.

## 5. Primeira aplicação no Supabase

Feita no desenvolvimento em 29/12/2026, e completada com o item 8, que `supabase/checks/api_automatica.py` repete quando for preciso. Os itens 4 a 7 são executados por `supabase/configurar_api.py`, que só aceita um banco sem contas. Para isso, o certificado público do Supabase fica em `supabase/prod-ca-2021.crt`.

A opção `--remote` é obrigatória: sem ela, a ferramenta procura um banco local. Antes de confirmar, confira o código do projeto que aparece na tela.

1. Criar o projeto e anotar a versão do PostgreSQL. A mínima é a 15.
2. Conferir que `pos` não está entre os esquemas expostos pela API.
3. Aplicar as sete migrações.
4. Definir uma senha longa e aleatória para `pos_api` e guardá-la no gerenciador de senhas e no servidor da API.
5. Gerar uma chave aleatória de 32 bytes, inseri-la em `pos_private.context_keys` e guardá-la na variável de ambiente da API.
6. Conectar como `pos_api` pelo pooler em modo de sessão e executar `checks/verificar_papel.sql`. O resultado deve ser vazio.
7. Executar os testes de isolamento e de falsificação em um projeto de desenvolvimento, nunca no de produção.
8. Tentar ler `pos.tasks` pela API automática, com e sem login. As duas tentativas devem ser recusadas.

## 6. SQL e SQLAlchemy

As tabelas são descritas em SQL e representadas em Python. Para que não se separem, um teste da etapa 3 vai comparar nome, tipo e obrigatoriedade de cada coluna nos dois lados.

## 7. Dados fictícios

`supabase/seed.sql` cria a conta de demonstração com a semana de exemplo de `docs/motor.md`:

- um semestre, duas disciplinas, aulas com uma ocorrência cancelada, quatro avaliações e uma falta;
- um objetivo, quatro tarefas e uma dependência;
- um bloco realizado, um perdido e uma proposta pendente com seis horários e 15 minutos que não couberam.

As datas são calculadas a partir da próxima segunda-feira, para que o exemplo nunca fique velho.

**Proteção:** o arquivo se recusa a rodar se já existir qualquer conta no banco.

**Limitação:** a conta de demonstração não tem senha, então ainda não permite login. Para testar o login, use uma conta criada pelo app.
