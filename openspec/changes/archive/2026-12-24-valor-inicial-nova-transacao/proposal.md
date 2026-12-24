# Proposta

## Why

O campo **Valor** abre vazio em **Nova transação**, enquanto o campo monetário de **Contas** já mostra `0,00`. Exibir a mesma referência inicial ajuda a reconhecer o formato de reais e centavos antes de digitar.

## What Changes

- Exibir `0,00` no campo **Valor** ao abrir **Nova transação** e ao reiniciar o formulário após salvar ou cancelar uma edição.
- Continuar exigindo pelo menos R$ 0,01 para salvar e carregar o valor registrado ao editar uma movimentação.

## Capabilities

### New Capabilities

### Modified Capabilities

- `transacoes` terá um estado inicial definido para a entrada monetária no cadastro.

## Impact

Formulário de movimentações no frontend e verificações da entrada monetária.
