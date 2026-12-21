# Proposal

## Why

Hoje, para sair da conta, é preciso abrir Configurações. Disponibilizar a ação junto ao perfil reduz os passos a partir de qualquer tela privada.

## What Changes

- Adicionar um botão com ícone de saída ao lado do avatar no desktop e junto ao e-mail no menu compacto.
- Manter a opção em Configurações e compartilhar o fluxo de saída, incluindo o estado de processamento, o aviso de falha e o redirecionamento para a tela de entrada.

## Capabilities

### New Capabilities

### Modified Capabilities

- `navegacao-responsiva` passa a oferecer saída da conta na navegação compartilhada em telas largas e estreitas.

## Impact

A mudança afeta o layout financeiro e a ação de saída em Configurações. O frontend reutilizará o serviço de autenticação e o encerramento da sessão atual neste dispositivo.
