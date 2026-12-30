# Estratégia de migração e dados fictícios do SIGO

- Versão: 1.3
- Data: 30/12/2026
- Estado: em uso; oito migrações aplicadas
- Caminho no repositório: `docs/migracoes.md`

As migrações foram aplicadas no projeto de desenvolvimento em 29/12/2026. Os dados fictícios ainda não foram carregados nele. No Windows, os comandos começam com `npx.cmd`.

## 1. Princípios

1. O banco só muda por arquivos em `supabase/migrations`. Nada é alterado pelo painel.
2. Uma migração aplicada em produção não é editada nem apagada.
3. Para corrigir um erro, cria-se outra migração. O projeto não mantém arquivos para desfazer, porque desfazer uma exclusão não traz os dados de volta. Quem faz isso é a cópia de segurança.
4. Cada arquivo trata de um assunto.
5. Uma tabela nova traz, no mesmo arquivo: RLS, política, privilégios, índices e gatilho de `updated_at`. No conjunto inicial, os privilégios e políticas ficaram no sétimo arquivo, porque nenhum dado existia entre um e outro.

## 2. Roteiro de uma migração

Copie esta lista para a descrição do pull request e marque cada item. A ordem importa: há um só banco, e ele tem os dados reais (decisão 023).

**Escrever**
- [ ] Criar o arquivo: `npx.cmd supabase migration new nome_da_mudanca`
- [ ] Ler o SQL procurando `drop`, `delete`, `truncate`, `update` sem filtro e mudança de tipo. Cada um precisa de justificativa
- [ ] Tabela nova: RLS, política, privilégios, índices, gatilho de `updated_at` e dados em `tests/isolamento.sql` e `tests/massa.sql`
- [ ] Escrever um teste que falha sem a migração

**Testar em banco temporário**
- [ ] Abrir o pull request e esperar as três verificações. O GitHub aplica tudo em um PostgreSQL novo, testa o isolamento e ensaia a restauração
- [ ] Confirmar que a versão atual da API funciona com o banco novo, porque ele muda primeiro

**Aplicar**
- [ ] Copiar: `api\.venv\Scripts\python.exe supabase\copia.py criar`, e enviar o arquivo ao Drive
- [ ] Simular: `npx.cmd supabase db push --remote --dry-run`. Conferir o código do projeto e a lista, que deve ter só o arquivo novo
- [ ] Aplicar: `npx.cmd supabase db push --remote`. Se der erro, não repetir antes de entender

**Conferir**
- [ ] Ligar a API no computador e esperar `banco verificado: a API pode atender`
- [ ] Conferir no SQL Editor, só com leitura, que a mudança existe
- [ ] Contar as linhas das tabelas alteradas e comparar com o que a cópia mostrou
- [ ] Se mudou permissão ou política: `supabase\checks\api_automatica.py`

**Encerrar**
- [ ] Integrar o pull request, ver a publicação no Render e abrir o app
- [ ] Registrar em `estado.md` a data e o arquivo
- [ ] Se mudou tabela: fazer outra cópia e ensaiá-la

Se algo der errado, siga `recuperacao.md`, seção 5. Este roteiro foi usado pela primeira vez na migração `protect_history`, em 29/12/2026.

### Quando separar os ambientes

Hoje um só projeto atende desenvolvimento e uso real. A separação passa a ser necessária quando **qualquer** condição abaixo for verdadeira:

- outra pessoa usar o app;
- uma migração precisar alterar ou apagar dados que já existem;
- a perda de 7 dias deixar de ser aceitável;
- surgir uma vaga gratuita, porque o custo da separação deixaria de existir.

A segunda condição pode ocorrer já na etapa 4 ou 5. Se não houver vaga, a migração é ensaiada com a cópia real: o comando `ensaiar` aplica as migrações mais novas sobre os dados da cópia.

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
- Se houve perda de dados, seguir `docs/recuperacao.md`, seção 5.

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
