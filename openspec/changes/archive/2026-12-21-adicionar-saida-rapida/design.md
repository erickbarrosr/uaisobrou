# Design

## Context

O `LayoutFinanceiroComponent` envolve as rotas privadas. A barra lateral exibe avatar, nome e e-mail. O menu compacto exibe o e-mail. Hoje, `ConfiguracoesComponent` chama `AutenticacaoService.sair()`, redireciona para `/entrar` e apresenta o estado de processamento e o erro.

## Goals / Non-Goals

Compartilhar a execução da saída e coordenar os controles enquanto a solicitação estiver em andamento. A mudança fica no frontend e usa a sessão local existente.

## Decisions

- Usar um botão nativo com ícone de saída, nome acessível “Sair da conta” e foco visível. Reservar espaço para o botão nas linhas de perfil e de e-mail, com truncamento do texto longo e área de toque confortável.
- Compartilhar a ação de saída entre o layout e Configurações no escopo das rotas privadas. Usar `AutenticacaoService.sair()` e redirecionar para `/entrar` após sucesso. Durante a solicitação, desabilitar os controles e anunciar “Saindo…”. Em caso de falha, exibir a mensagem atual junto ao ponto acionado e liberar a nova tentativa.
- Manter o menu compacto aberto durante a solicitação para que o aviso de erro fique visível. Após sucesso, a navegação para a tela de entrada desmonta o layout privado.
- Observar a sessão no layout privado e ocultar seu conteúdo assim que ela deixar de existir, direcionando a pessoa para a entrada mesmo se a solicitação de saída ainda estiver pendente ou falhar. Se a sessão continuar disponível após uma falha, manter o aviso e permitir outra tentativa.

## Risks / Trade-offs

- O ícone economiza espaço. Usar um símbolo de saída reconhecível e exibir a dica “Sair da conta” ao passar o ponteiro ou focar o botão.
- A tela de Configurações pode exibir dois pontos de saída ao mesmo tempo. Usar um estado de processamento compartilhado para evitar solicitações duplicadas.
