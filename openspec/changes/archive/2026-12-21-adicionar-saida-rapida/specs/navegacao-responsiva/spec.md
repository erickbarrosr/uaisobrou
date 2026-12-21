# Spec Delta

## ADDED Requirements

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
