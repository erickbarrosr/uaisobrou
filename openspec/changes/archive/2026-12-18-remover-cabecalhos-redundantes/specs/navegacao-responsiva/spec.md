# Navegação responsiva

## MODIFIED Requirements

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
