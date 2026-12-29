# 018. Uso diário pela versão web gratuita

- Situação: Aceita
- Data: 29/12/2026
- Ajusta: 001, 007 e o escopo

## Contexto

O autor usa iPhone e Windows e quer desenvolver e usar o app sem custo.

## Problema

O plano previa instalar por APK, que só existe no Android. Para instalar um app próprio no iPhone a partir do Windows, é preciso a conta paga da Apple. O Expo Go é gratuito, mas depende do computador ligado.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Conta paga da Apple | Custo anual para um único usuário. |
| Só o Expo Go | O app não abriria longe do computador. |
| Android emprestado | Não serve para uso diário. |
| Refazer a interface em outra tecnologia web | Perderia o app para celular e o aprendizado de React Native. |

## Decisão

Gerar a versão web a partir do mesmo código do Expo, publicá-la em um plano gratuito e colocá-la na tela de início do iPhone. O Expo Go é usado para conferir que o app continua funcionando como nativo. Os lembretes saem do MVP.

## Justificativa

É a única opção gratuita que funciona longe do computador. A versão web também serve como demonstração no portfólio, sem exigir instalação.

## Consequências

**Ganhos**
- Uso diário sem custo.
- Um link para mostrar o projeto.

**Custos**
- Sem lembretes.
- O token fica no armazenamento do navegador, menos protegido.
- Cada tela precisa ser conferida em dois ambientes.
- Bibliotecas que só funcionam no app nativo não podem ser usadas nas telas do MVP.

## Quando rever

Se os lembretes fizerem falta no uso real, ou se o autor decidir publicar nas lojas.
