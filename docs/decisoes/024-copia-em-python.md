# 024. Cópia de segurança feita por um script próprio

- Situação: Aceita
- Data: 29/12/2026
- Ajusta: 016

## Contexto

A decisão 016 previa o `pg_dump`. A ferramenta do Supabase que o executa exige o Docker, descartado na decisão 022.

## Problema

Copiar, cifrar e ensaiar a restauração no Windows sem Docker e sem instalar um servidor de banco.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Instalar o PostgreSQL no Windows só pelo `pg_dump` | Mais um programa para manter, e a cifra e o ensaio continuariam à parte. |
| `pg_dump` seguido de outro programa de cifra | O arquivo ficaria sem cifra no disco entre um passo e outro. |
| Serviço pronto de backup | Entregaria as contas e os dados a mais uma empresa. |

## Decisão

Um script em Python usa o comando `COPY` do PostgreSQL, com bibliotecas que a API já instala. O ensaio usa um PostgreSQL portátil, baixado na hora e conferido.

## Justificativa

São poucos dados e poucas tabelas. O ensaio relê tudo e compara com a cópia, o que uma ferramenta pronta não faz sozinha.

## Consequências

**Ganhos**
- Nada novo para instalar.
- Os dados saem da memória já cifrados.
- O teste de restauração pode ser repetido a qualquer momento, sem usar o Supabase.

**Custos**
- O formato é próprio. O script e a senha são necessários para abrir a cópia.
- O script precisa acompanhar mudanças nas tabelas de contas do Supabase.
- Tudo passa pela memória. Serve para megabytes, não para gigabytes.

## Quando rever

Se a cópia passar de 100 MB ou se o projeto adotar um plano pago.
