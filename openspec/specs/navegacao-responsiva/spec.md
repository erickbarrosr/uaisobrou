# navegacao-responsiva Specification

## Purpose

Dar acesso rápido às áreas financeiras em celulares e computadores, com controles claros e utilizáveis por toque ou teclado.

## Requirements

### Requirement: Acesso às áreas privadas

A interface SHALL oferecer navegação para Dashboard, Transações, Contas, Categorias, Relatórios e Configurações, indicando a área ativa. A navegação SHALL utilizar menu lateral em telas largas e um menu compacto em telas estreitas. Configurações SHALL exibir o perfil da sessão e dar acesso à ação de sair. Transações, Contas e Categorias SHALL omitir do conteúdo o cabeçalho local com “Uai, Sobrou?” e “Voltar ao início”.

#### Scenario: Uso no celular

- **WHEN** a pessoa acessa a aplicação a 360 px de largura
- **THEN** consegue localizar todas as áreas no menu compacto e acessar Nova transação a partir do dashboard sem rolagem horizontal da página

#### Scenario: Uso em tela larga

- **WHEN** a pessoa abre uma rota privada a 1280 px de largura
- **THEN** o menu lateral está disponível e a área correspondente à rota aparece selecionada

#### Scenario: Retorno ao Dashboard a partir de Transações, Contas ou Categorias

- **WHEN** a pessoa abre qualquer uma das rotas `/transacoes`, `/contas` ou `/categorias` a 360 px ou 1280 px de largura
- **THEN** o conteúdo começa pela introdução da tela, sem o cabeçalho local com “Uai, Sobrou?” e “Voltar ao início”, e o Dashboard continua acessível pelo menu compartilhado

### Requirement: Acessibilidade e feedback
Os controles SHALL ter rótulos claros em pt-BR, foco visível, contraste legível e alvos de toque confortáveis. O fluxo principal SHALL funcionar por teclado. As telas SHALL indicar carregamento, estado vazio, erro e conclusão conforme aplicável, com ações de recuperação e sem depender apenas de cor.

#### Scenario: Registro por teclado e retorno após erro
- **WHEN** a pessoa abre e preenche o registro usando teclado e o salvamento falha
- **THEN** os valores preenchidos permanecem disponíveis, o feedback é perceptível e a pessoa consegue tentar novamente

#### Scenario: Registro concluído
- **WHEN** a gravação é confirmada
- **THEN** o sistema apresenta uma confirmação perceptível e devolve o foco a um ponto útil da tela

### Requirement: Saída da conta pela navegação

A navegação da área privada SHALL oferecer um botão de saída com ícone e nome acessível “Sair da conta”. A ação SHALL encerrar a sessão neste dispositivo e direcionar a pessoa para a tela de entrada, com o mesmo comportamento da opção em Configurações.

#### Scenario: Saída em tela larga

- **WHEN** a pessoa abre uma rota privada a 1280 px de largura
- **THEN** encontra o botão ao lado do avatar no perfil do menu lateral, com foco visível ao navegar por teclado

#### Scenario: Saída no celular

- **WHEN** a pessoa abre o menu compacto em uma rota privada a 360 px de largura
- **THEN** encontra o botão junto ao e-mail da conta, com espaço para acioná-lo por toque e sem rolagem horizontal da página

#### Scenario: Processamento e sucesso

- **WHEN** a pessoa aciona o botão de saída por toque ou teclado
- **THEN** recebe uma indicação perceptível de processamento, a ação fica indisponível durante a solicitação e, após o sucesso, a tela de entrada substitui a área privada

#### Scenario: Falha ao sair

- **WHEN** a tentativa de saída pela navegação falha e a sessão permanece disponível
- **THEN** a pessoa permanece na tela atual, recebe um aviso perceptível junto ao controle acionado e pode tentar novamente

#### Scenario: Sessão removida durante a saída

- **WHEN** a sessão local é removida durante a saída, inclusive se a solicitação de encerramento falhar
- **THEN** o conteúdo privado deixa de ser exibido e a pessoa é direcionada para a tela de entrada
