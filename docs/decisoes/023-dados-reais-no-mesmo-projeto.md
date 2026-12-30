# 023. Os dados reais ficam no projeto que já existe

- Situação: Aceita
- Data: 29/12/2026
- Completa: 022

## Contexto

O plano gratuito do Supabase permite dois projetos ativos. Um deles é de outro trabalho do autor, que decidiu não mexer nele. O outro é o `sigo-dev`.

## Problema

Não há vaga gratuita para separar o desenvolvimento do uso real em dois projetos.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Pausar o outro projeto | O autor preferiu não mexer nele por enquanto. |
| Pagar um plano | O projeto precisa ser gratuito. |
| Criar outra conta no Supabase para ganhar mais projetos | Contorna o limite do serviço e pode levar à suspensão. |
| Banco gratuito de outro serviço | O login continuaria no Supabase, e o banco perderia a ligação com as contas. |

## Decisão

O `sigo-dev` passa a ser o projeto de uso real, apesar do nome. Os testes que gravam dados rodam só no banco temporário do GitHub.

## Regras que compensam a falta de separação

1. Nenhum script de teste nem `seed.sql` roda nesse projeto. O `configurar_api.py` e o `seed.sql` já recusam um banco com contas.
2. Uma migração só é aplicada depois de passar nas verificações do GitHub e de uma cópia de segurança.
3. Para experimentar o app no computador, usar uma conta de teste separada. O RLS impede que ela veja ou altere os dados reais.
4. Dados reais só entram depois da tarefa 3.7, com a restauração testada.

## Consequências

**Ganhos**
- Custo zero, sem outro serviço para manter.

**Custos**
- Um erro em uma migração atinge os dados reais. A defesa é a cópia de segurança.
- O nome `sigo-dev` engana quem não conhece esta decisão.

## Quando rever

Se surgir uma vaga gratuita ou se o app tiver outros usuários. As condições completas estão em `migracoes.md`, seção 2.
