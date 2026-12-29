# 022. Desenvolvimento em um projeto gratuito, sem Docker

- Situação: Aceita em parte. Falta definir onde ficam os dados reais.
- Data: 29/12/2026
- Ajusta: 011

## Contexto

O computador do autor tem 8 GB de memória. O Supabase local precisa do Docker Desktop e de vários serviços abertos ao mesmo tempo. O projeto também precisa ser todo gratuito.

## Problema

Onde desenvolver e testar o banco sem travar o computador e sem pagar.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Supabase local com Docker | Disputaria a memória com o editor, a API e o app. |
| PostgreSQL instalado no Windows | Leve, mas sem o login do Supabase. |

## Decisão

- **Desenvolvimento:** projeto gratuito no Supabase, na região Ohio, só com dados fictícios.
- **Testes automáticos:** PostgreSQL temporário no GitHub Actions.
- **Dados reais:** a definir na tarefa 3.6.

O plano gratuito permite dois projetos ativos, e o autor já usa um deles em outro trabalho. O plano anterior, de criar mais um projeto para os dados reais, não cabe nesse limite.

## Justificativa

A API deve ficar no Render, que tem servidores em Ohio e não tem no Brasil. Com banco e API na mesma região, as várias consultas de cada tela percorrem uma distância curta.

## Consequências

**Ganhos**
- Nada pesado no computador.
- O desenvolvimento usa o mesmo serviço da versão final.

**Custos**
- Precisa de internet para desenvolver.
- O projeto gratuito é pausado depois de um período sem uso.
- Os testes que apagam dados não rodam no projeto de desenvolvimento.

## Quando rever

Na tarefa 3.6, ou se o Render não for confirmado como provedor.
