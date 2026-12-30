# Cópia de segurança e recuperação do SIGO

- Versão: 2.1
- Data: 30/12/2026
- Estado: em uso; primeira cópia real ensaiada em 29/12/2026
- Caminho no repositório: `docs/backup.md`

O plano gratuito do Supabase não inclui cópia de segurança, então ela é responsabilidade do projeto. O script é `supabase/copia.py`.

## 1. Objetivo

| Medida | Valor | Significado |
|---|---|---|
| Perda máxima aceita | 7 dias | O que foi registrado desde a última cópia pode se perder |
| Tempo para voltar | 1 dia | Prazo para restaurar e voltar a usar |

## 2. O que é copiado

- Todas as tabelas do esquema `pos`.
- As contas do Supabase Auth: `auth.users` e `auth.identities`. Sem elas, os registros restaurados ficariam sem dono.

A estrutura não entra, porque já está nas migrações. A chave de assinatura também não: é mais seguro criar outra.

## 3. Uso

Na pasta principal do projeto:

```powershell
api\.venv\Scripts\python.exe supabase\copia.py criar
api\.venv\Scripts\python.exe supabase\copia.py ensaiar backups\ARQUIVO.sigo
```

| Comando | O que faz |
|---|---|
| `criar` | Lê tudo de uma vez só, cifra, grava em `backups/`, abre o arquivo de novo e compara |
| `ensaiar` | Restaura em um PostgreSQL temporário no computador, compara valor por valor, confere as ligações, testa a proteção entre usuários e apaga tudo |
| `restaurar` | Grava a cópia no projeto ligado, que precisa estar vazio e com as migrações da cópia |

- **Quando copiar:** uma vez por semana e antes de cada migração.
- **Onde guardar:** o arquivo cifrado vai também para uma nuvem pessoal, como o Google Drive. Uma cópia só no computador se perde junto com ele.
- **Quantas guardar:** pelo menos as quatro últimas, no computador e na nuvem.
- **Quando ensaiar:** a cada 3 meses e depois de mudar as tabelas.
- **Senha da cópia:** 16 caracteres ou mais, em um gerenciador de senhas. **Sem ela, a cópia não abre, e ninguém consegue recuperá-la.**

## 4. Como os dados são protegidos

- Cifra AES-256-GCM, com a chave derivada da senha por Scrypt. Uma alteração em qualquer ponto do arquivo impede a abertura.
- `criar` nunca grava dados sem cifra no disco.
- `ensaiar` usa uma pasta temporária sem cifra por alguns segundos, apaga no final e avisa se não conseguir.
- O PostgreSQL do ensaio é baixado e só é executado se a soma SHA-512 for a esperada. Ele aceita conexões só do próprio computador.
- A pasta `backups/` é ignorada pelo Git.

## 5. Recuperação de verdade

O passo a passo de cada situação está em `recuperacao.md`.

A cópia guarda quais migrações o banco tinha. O ensaio monta o banco daquele dia, põe os dados e só então aplica as migrações mais novas. O comando `restaurar` exige que o destino tenha exatamente as migrações da cópia.

Durante a carga, os gatilhos ficam desligados, porque recusariam o histórico de itens excluídos. Por isso, o script confere cada ligação entre tabelas por conta própria.

## 6. O que foi testado

- Cópia e restauração com dados fictícios, textos difíceis e tarefa excluída com bloco, em PostgreSQL 16 e 17.
- Senha errada, arquivo alterado em três pontos, cortado e de outro tipo: todos recusados.
- Cópias adulteradas de propósito, com registros sem par, tabela faltando e coluna desconhecida: todas acusadas.
- Restauração sobre um banco com dados: recusada.
- Cópia feita antes de uma migração que cria tabela e transforma dados: volta, e a transformação alcança os dados dela.
- 21 pessoas e cerca de 21 mil linhas.
- Administrador sem superpoderes, como no Supabase, em um servidor imitado.

Esses testes, menos o último, rodam no GitHub a cada mudança.

**Não testado:** restaurar em um projeto novo do Supabase, porque não há vaga gratuita para criá-lo. O ensaio local prova que a cópia está completa e correta, mas não que o Supabase aceitará cada passo.

## 7. Outras formas de perder dados

- O Supabase pausa um projeto gratuito depois de um período sem uso. O uso diário evita isso.
- Uma migração errada atinge os dados reais, porque há um só projeto (decisão 023). Daí a cópia antes de cada uma.
