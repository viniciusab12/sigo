# Verificações automáticas do SIGO

- Data: 29/12/2026
- Estado: em uso; um erro proposital foi barrado em 29/12/2026
- Caminho no repositório: `docs/verificacoes.md`

O GitHub executa estas verificações em cada pull request e em cada mudança na `main`. O arquivo é `.github/workflows/verificacoes.yml`.

## O que é verificado

| Verificação | O que faz |
|---|---|
| Banco e API | Cria um PostgreSQL 17 temporário, aplica as migrações e executa os testes do banco e da API |
| App | Confere as regras de código e os tipos, executa os testes e monta a versão web com a política de segurança da página |
| Busca por segredos | Procura senhas e chaves em todo o histórico, com o gitleaks |

O repositório é público, e por isso a execução é gratuita.

## Escolhas

- **Nenhum segredo real é usado.** O banco é temporário e os endereços do Supabase são inventados. Se uma ação de terceiros fosse maliciosa, não teria o que roubar.
- **As ações são fixadas pelo código do commit**, e não pela etiqueta da versão, que o dono pode mover para outro código.
- **O gitleaks é conferido por soma SHA-256** antes de ser executado.
- **Todo o histórico é examinado.** Um segredo apagado em um commit seguinte continua visível no anterior.
- **Regras próprias** reconhecem a chave secreta e o token do Supabase, a chave de assinatura, a senha do `pos_api` e endereços do banco com senha. A chave publicável é aceita, porque aparece dentro do app.

## Como trabalhar a partir de agora

1. Criar uma branch: `git switch -c tipo/descricao`.
2. Fazer as mudanças, `git add`, `git commit` e `git push -u origin HEAD`.
3. Abrir o pull request pelo link que o Git mostra.
4. Esperar as três verificações. Se uma falhar, corrigir e enviar de novo na mesma branch.
5. Integrar com **Squash and merge** e apagar a branch.
6. Voltar: `git switch main` e `git pull`.

## Se um segredo for encontrado

Trocar a senha ou a chave imediatamente, no Supabase. Apagar o commit não resolve, porque outra pessoa já pode ter copiado.

## Limites

- A busca reconhece formatos conhecidos. Uma senha comum, escrita no meio de um texto, pode passar.
- As verificações não usam o Supabase real nem o iPhone. Isso continua sendo conferido à mão.
