# Proposal

## Why

O `AGENTS.md` e o `CONTRIBUTING.md` descrevem uma validação automática das mensagens de commit, mas o repositório ainda não tem as dependências nem o hook. Ativar essa verificação permite corrigir mensagens fora do formato antes de concluir o commit.

## What Changes

- Adicionar Husky e Commitlint às dependências de desenvolvimento do frontend.
- Registrar o hook `commit-msg` na instalação local do frontend e validar as mensagens com a configuração Conventional Commits do Commitlint.
- Documentar como ativar o hook em um clone que já tenha as dependências instaladas.

## Capabilities

### New Capabilities

### Modified Capabilities

## Impact

A mudança afeta a instalação das dependências do frontend e a criação de commits locais em todo o repositório. As especificações existentes descrevem o produto e dispensam atualização para esta mudança de ferramental.
