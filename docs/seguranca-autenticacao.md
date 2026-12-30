# Segurança da autenticação do SIGO

- Versão: 1.1
- Data: 30/12/2026
- Estado: avaliação feita ao fim da etapa 3, com a recuperação de senha da tarefa 4.1
- Caminho no repositório: `docs/seguranca-autenticacao.md`
- Completa: `docs/seguranca-banco.md`, que trata do acesso aos dados

A avaliação considera o uso atual: uma pessoa, em um app com endereço público. As configurações do Supabase foram lidas no painel em 30/12/2026.

## 1. Quem faz o quê

O Supabase Auth guarda as senhas, envia os e-mails e emite os tokens. O app fala com ele diretamente. A API do SIGO nunca recebe a senha: ela só confere o token, com a chave pública.

## 2. Situações avaliadas

| Situação | O que existe | O que falta | Decisão |
|---|---|---|---|
| Muitas tentativas de senha | O Supabase aceita até 150 pedidos a cada 5 minutos por endereço de rede, somando logins e renovações. A senha tem no mínimo 8 caracteres | Bloqueio por conta. Quem usar muitos endereços multiplica o limite | Aceito. A proteção que mais conta é uma senha longa e única |
| Cadastro automático e contas múltiplas | O cadastro está desligado no Supabase, e não só escondido no app | Nada, enquanto estiver desligado | Manter desligado |
| Descobrir se um e-mail tem conta | O app mostra a mesma mensagem para e-mail inexistente e senha errada, e também na recuperação de senha | Quem consultar o Supabase sem o app pode notar a diferença: um segundo pedido seguido de recuperação só é recusado para e-mail com conta | Aceito com um usuário. É um comportamento do serviço |
| Link de recuperação | Vence, só funciona uma vez e sai do endereço da página ao abrir | Quem obtiver o link antes do uso pode trocar a senha | Aceito, decisão 028 |
| Envio repetido de e-mails | Até 2 e-mails por hora no projeto inteiro | Outra pessoa pode gastar essa cota e atrasar a recuperação | Aceito com um usuário |
| Muitos pedidos à API | Pedido sem token válido é recusado antes de abrir conexão com o banco. Há limite de tempo para consultas | Limite de pedidos por usuário ou endereço | Aceito. O pior caso é o serviço gratuito ficar lento ou suspenso, sem cobrança |
| Tokens falsos para sobrecarregar o login | A chave pública fica em memória por 5 minutos. Uma chave desconhecida causa no máximo uma busca a cada 30 segundos | Nada | Conferido em 30/12/2026: 100 tokens com chave desconhecida não causaram nenhuma busca nova |
| Token copiado | Vale por cerca de uma hora | Não há como cancelar um token já emitido antes disso | Aceito, decisão 027 |
| Sessão esquecida em um aparelho | Sair da conta encerra a sessão daquele aparelho | As sessões não vencem sozinhas. Limitar a duração exige o plano pago | Aceito. Em emergência, revogar no painel a chave que assina os tokens invalida os que já foram emitidos |
| Senha já vazada em outro site | A recusa de senhas conhecidas está desligada no Supabase | A conferência automática | Usar gerenciador de senhas |

## 3. Pedidos vindos de outros sites (CORS)

CORS é a regra pela qual o navegador decide se a página de um site pode ler a resposta de outro.

- A API só aceita os endereços listados em `ALLOWED_ORIGINS`. O valor `*` faz a API não iniciar.
- São aceitos os métodos GET, POST, PATCH e DELETE, com os cabeçalhos de token e de tipo de conteúdo.
- A API não usa cookies. Assim, outro site não consegue agir com a sessão da pessoa só por ela ter o SIGO aberto.
- CORS protege o navegador, e não a API. Um programa fora do navegador ignora essa regra, e quem o barra é a conferência do token.

## 4. Quando adotar mais proteção

CAPTCHA, limite próprio de pedidos e outros serviços não foram adotados, porque nenhum problema atual os justifica. Rever nestes casos:

- o cadastro for aberto para outras pessoas;
- os registros mostrarem tentativas de login que não são do autor;
- o serviço gratuito for suspenso por excesso de pedidos.

Se o cadastro for aberto, o primeiro passo é ligar o CAPTCHA que o Supabase já oferece, e depois limitar pedidos por usuário na API.

## 5. Se a conta for invadida

1. Trocar a senha em "Esqueci minha senha".
2. A troca encerra as sessões de todos os aparelhos. Nada mais precisa ser feito neste passo.
3. Esperar uma hora, prazo em que um token copiado ainda vale, ou revogar no painel a chave que assina os tokens.
4. Conferir os dados e, se preciso, restaurar uma cópia (`recuperacao.md`).
