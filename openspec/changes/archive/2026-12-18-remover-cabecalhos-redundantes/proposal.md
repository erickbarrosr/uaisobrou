# Proposta

## Why

Transações, Contas e Categorias exibem um cabeçalho com dois links para o Dashboard, que já está disponível na navegação compartilhada. A remoção desse cabeçalho faz o conteúdo de cada tela começar pela própria introdução, seguindo o padrão das demais áreas privadas.

## What Changes

- Remover o cabeçalho com “Uai, Sobrou?” e “Voltar ao início” do conteúdo de `/transacoes`, `/contas` e `/categorias`.
- Manter o acesso ao Dashboard pelo menu lateral em telas largas e pelo menu compacto em telas estreitas.

## Capabilities

### New Capabilities

### Modified Capabilities

- `navegacao-responsiva` passa a prever a remoção dos atalhos duplicados para o Dashboard nas três telas.

## Impact

A mudança afeta os componentes Angular de Movimentações, Contas e Categorias.
