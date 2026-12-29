# Revisão técnica da Etapa 1

- Data: 29/12/2026
- Estado: validado em 29/12/2026
- Caminho no repositório: `docs/revisao-etapa-1.md`

## 1. Conclusão

A arquitetura se sustenta e não precisa ser refeita. O motor tinha uma falha de ordem que comprometeria a etapa 6, e outros assuntos estavam só citados. As correções não aumentam o escopo do MVP nem mudam a stack.

Prioridades: **crítico**, resolver antes de avançar; **alto**, resolver na próxima etapa; **médio**, etapa posterior; **baixo**, opcional.

## 2. Problemas e correções

| Nº | Problema | Prioridade | Por que importa | Correção | Impacto na arquitetura | Etapa |
|---|---|---|---|---|---|---|
| 1 | O motor dava horas da prova a projetos sem prazo a partir do 8º dia e ignorava quem vence antes | Crítico | Plano errado em semana de prova | Grupo de 14 dias, ordenado por prazo | Só o motor, em `planning` | Regra pronta; código na 6 |
| 2 | Atividades sem prazo podiam nunca acontecer | Alto | Objetivos parados o semestre todo | Bloco garantido de até 1 hora após 14 dias | Uma preferência em `profiles` | Regra pronta; código na 6 |
| 3 | A aprovação não dizia que o servidor é a fonte dos itens | Alto | Um app alterado poderia gravar horários não propostos | Proposta imutável; o app envia só identificadores | Coluna `accepted` e privilégio por coluna | 2 e 6 |
| 4 | A aprovação não conferia se a atividade mudou | Alto | Bloco criado para tarefa já concluída | Conferência das atividades na mesma transação | Só `planning` | 6 |
| 5 | Privilégios do banco sem detalhe | Alto | Um erro de configuração expõe todos os dados | Papéis definidos, checagem ao iniciar e 12 testes | Um ponto único que abre transações | 2 e 3 |
| 6 | Backup sem procedimento | Alto | Perda total de dados no plano gratuito | Cópia cifrada e restauração testada | Script fora da API | 3, antes de dados reais |
| 7 | Cache sem validade | Médio | Agenda antiga lida como atual | Prazos de 5 minutos, 24 horas e 7 dias | Só o app | 3 e 4 |
| 8 | Consultas sem limite | Médio | Respostas lentas conforme os dados crescem | 62 dias na agenda e 50 itens por página | Regra comum da API | 3 |
| 9 | Fluxos entre módulos sem teste previsto | Médio | Cada módulo funciona sozinho e falha junto | Quatro fluxos definidos | Nenhum | 5 e 6 |
| 10 | Base dos 75% de frequência não definida | Médio | Aviso de faltas errado | Carga horária total como estimativa | Uma função em `academic` | 5 |

## 3. Pontos complementares

| Área | Quando resolver | Situação |
|---|---|---|
| Exclusão e integridade | Antes da etapa 2 | Exclusão física, com regras no modelo lógico |
| Acesso indevido entre usuários | Durante a etapa 2 | Testes definidos em `seguranca-banco.md` |
| Divisão e encaixe de tarefas | Antes da etapa 2 | Definidos em `motor.md` |
| Carregamento, erro e dados antigos | Etapa posterior (3 e 4) | Definidos em `comunicacao.md` |
| Integração entre módulos | Etapa posterior (5 e 6) | Fluxos definidos em `comunicacao.md` |
| Limites e paginação | Etapa posterior (3) | Definidos em `comunicacao.md` |
| Backup | Etapa posterior (3) | Definido em `backup.md` |
| Explicação do que não coube | Antes da etapa 2 | Definida em `motor.md` |

## 4. O que foi mantido

Stack, monólito modular, API como único caminho, RLS, migrações em SQL, MVP reduzido, edição só com internet, tabelas únicas, motor determinístico e aprovação obrigatória.

A exclusão lógica foi avaliada e descartada, porque obrigaria toda consulta a filtrar registros apagados. O histórico de propostas e a cópia de segurança cobrem as necessidades atuais.

## 5. Base das conclusões

- Os casos do motor foram calculados em um rascunho de simulação com dados fictícios.
- O isolamento foi ensaiado em um PostgreSQL temporário, sem o Supabase e sem a API.
- As regras acadêmicas vêm da Resolução CONGRAD nº 46/2022, em cópia publicada pela Faculdade de Computação da UFU.
- Os prazos do cache, os limites de página e a hora garantida são julgamentos, a rever com o uso.

## 6. Versões

A versão 1.0 do relatório está em `etapas/etapa-1-v1.pdf`. As decisões anteriores permanecem no registro; a 009 foi substituída pela 012.
