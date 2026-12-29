# 001. React Native com Expo, FastAPI e PostgreSQL no Supabase

- Situação: Aceita
- Data: 29/12/2026

## Contexto

O produto precisa de um app Android compatível com iOS, um motor em Python e um banco relacional com login. O autor está aprendendo Python e TypeScript e trabalha sozinho.

## Decisão

Usar React Native com Expo e TypeScript no app, FastAPI no backend, e PostgreSQL com autenticação no Supabase.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Flutter | Bom desempenho, mas acrescenta a linguagem Dart sem aproveitar o estudo de TypeScript. |
| App nativo em Kotlin | Atende só Android. |
| Streamlit | Já conhecido, mas não produz um app mobile com lembretes locais. |

## Consequências

**Ganhos**
- Uma base de código para Android e iOS.
- Duas linguagens relevantes para o portfólio.

**Custos**
- Duas linguagens para manter ao mesmo tempo.
- O Expo lança versões novas com frequência, e atualizar dá trabalho.

## Quando rever

Se uma função essencial do aparelho não funcionar no Expo.
