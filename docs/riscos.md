# Riscos do SIGO

- Versão: 1.4
- Data: 30/12/2026
- Estado: revisto ao fim da etapa 3
- Caminho no repositório: `docs/riscos.md`

As avaliações de chance e impacto são julgamentos, não medições. Este documento é revisto ao fim de cada etapa.

| ID | Risco | Chance | Impacto | Sinal de alerta | Prevenção | Se acontecer |
|---|---|---|---|---|---|---|
| R1 | Falta de tempo durante o semestre | Alta | Alto | Duas semanas sem avanço | Tarefas pequenas; Analyzer concluído antes da API | Cortar os itens adiáveis |
| R2 | Escopo crescer durante o MVP | Alta | Alto | Item novo sem outro sair | Regra da seção 8 do escopo | Mover para depois do MVP |
| R3 | Dados de um usuário visíveis para outro | Baixa | Muito alto | Teste de isolamento ausente ou falhando; consulta montada com texto | Parâmetros em toda consulta, contexto assinado, RLS e testes por tabela | Tirar a API do ar, trocar a chave, corrigir e verificar os registros |
| R4 | Credencial publicada no GitHub | Média | Muito alto | Alerta na verificação automática | `.env` ignorado e busca por credenciais | Trocar a credencial na hora |
| R5 | Perda de dados | Média | Alto | Semana sem exportação do banco | Cópia semanal cifrada e restauração testada antes do uso real | Restaurar a última cópia |
| R6 | Abandono por registro demorado | Média | Alto | Tarefas fora do app durante o uso real | Meta de 10 segundos | Simplificar o cadastro antes de criar módulo novo |
| R7 | Planos ruins do motor | Média | Médio | Propostas recusadas com frequência | Exemplos reais como testes | Ajustar limites e pesos; depois, comparar duas ordens; por último, avaliar OR-Tools |
| R8 | Erros de fuso e repetição | Média | Médio | Evento no dia ou na hora errada | Testes antes da tela da agenda | Corrigir e criar teste para o caso |
| R9 | Código que o autor não sabe explicar | Média | Alto | Travar ao explicar um arquivo | Revisão ao fim de cada tarefa | Parar e refazer a parte com explicação |
| R10 | Mudança nos planos gratuitos | Média | Médio | Aviso do provedor | Decisão 011 com alternativa | Migrar ou pagar o plano mínimo |
| R11 | Atualização do Expo quebrar o app | Média | Médio | Falha após atualizar | Versão fixa; atualizar em branch própria | Voltar à versão anterior |
| R12 | Computador não rodar o Supabase local | Ocorreu | Baixo | 8 GB de memória | Decisão 022: desenvolver sem Docker | Projeto gratuito de desenvolvimento e testes no GitHub |
| R13 | Token lido por código malicioso na versão web | Baixa | Alto | Dependência suspeita ou script externo | Sem scripts de terceiros, CSP e token curto | Encerrar as sessões, remover a causa e publicar de novo |
| R14 | Diferença entre a versão web e o Expo Go | Média | Médio | Tela que funciona em um e falha no outro | Conferir cada tela nos dois | Corrigir antes de seguir para outro módulo |
| R15 | Uma migração alterar ou apagar dados reais, porque há um só banco | Baixa | Alto | `update`, `delete` ou `drop` em uma migração | Roteiro de `migracoes.md`, cópia antes de aplicar e ensaio com a cópia | `recuperacao.md`, seção 5 |
| R16 | Perder o acesso à conta do SIGO por esquecer a senha | Média | Médio | Senha fora do gerenciador | Tarefa 4.1, no começo da etapa 4 | Os dados continuam no banco; ainda não há caminho testado para entrar |

## Os três que exigem mais atenção

1. **R1 e R2**, porque são os que mais provavelmente impedem a conclusão.
2. **R3**, porque o dano não pode ser desfeito.
