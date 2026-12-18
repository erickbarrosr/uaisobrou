# Design

## Context

As três rotas são filhas de `LayoutFinanceiroComponent`. Cada componente de tela declara seu próprio cabeçalho com os dois links para o Dashboard. A introdução de cada página tem espaçamento superior próprio, inclusive em telas estreitas.

## Goals / Non-Goals

A remoção deve fazer a introdução ocupar o início da área de conteúdo e preservar o menu e a indicação de rota ativa fornecidos pelo layout compartilhado. Os formulários, as listas e os atalhos contextuais continuam disponíveis.

## Decisions

- Remover o bloco nos templates de Movimentações, Contas e Categorias e limpar os seletores locais exclusivos dele. Ocultar o bloco via CSS manteria a marcação duplicada nos templates.
- Retirar a importação de `RouterLink` em Contas e Categorias. Movimentações ainda usa a diretiva nos links de cadastro e no atalho para Contas no histórico.

## Risks / Trade-offs

O espaço acima da introdução pode ficar excessivo após a remoção. Conferir as três telas renderizadas a 360 px e 1280 px e ajustar o espaçamento superior local onde houver uma lacuna deixada pelo cabeçalho.
