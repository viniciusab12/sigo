# 004. RLS com papel próprio de banco

- Situação: Aceita
- Data: 29/12/2026

## Contexto

Papéis administrativos do PostgreSQL ignoram o RLS. Se a API usasse um deles, as políticas existiriam sem proteger nada.

## Decisão

A API conecta com o papel `pos_api`, que não é dono das tabelas e não pode ignorar o RLS. Cada requisição abre uma transação, informa o usuário do token já verificado e assume o papel `authenticated` só dentro dela.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Filtrar só no código | Um filtro esquecido exporia dados de outro usuário. |
| Papel administrativo na API | Mais simples, mas anula o RLS. |

## Consequências

**Ganhos**
- Um erro na API não expõe dados de outro usuário.
- O isolamento pode ser testado direto no banco.

**Custos**
- Configuração mais difícil de entender e depurar.
- Uma política errada faz a consulta voltar vazia, sem mensagem de erro.

## Quando rever

Não se aplica. Remover essa proteção exigiria outra decisão de segurança.
