# Entrada monetária em Contas

## ADDED Requirements

### Requirement: Entrada de saldo inicial e dívida inicial

No cadastro e na edição de contas e cartões, o sistema SHALL formatar os dígitos como centavos durante a digitação, com duas casas decimais e separador de milhar em pt-BR. O campo SHALL aceitar colagem no formato brasileiro e valores de R$ 0,00 a R$ 999.999.999,99, enviar centavos inteiros e indicar entradas vazias ou acima do limite junto ao campo.

#### Scenario: Digitação automática
- **WHEN** a pessoa substitui o saldo inicial por `123456`
- **THEN** o campo exibe `1.234,56` durante a digitação e envia 123456 centavos ao salvar

#### Scenario: Dívida inicial colada
- **WHEN** a pessoa cola `R$ 1.234,56` na dívida inicial de um cartão e salva
- **THEN** o campo exibe `1.234,56` e envia 123456 centavos

#### Scenario: Campo obrigatório
- **WHEN** a pessoa apaga o saldo inicial e tenta salvar
- **THEN** o sistema indica que o valor é obrigatório e impede o envio

#### Scenario: Zero inicial
- **WHEN** a pessoa informa zero e salva
- **THEN** o campo exibe `0,00` e o sistema envia zero centavos

#### Scenario: Limite excedido
- **WHEN** a pessoa informa valor acima de R$ 999.999.999,99
- **THEN** o sistema indica o limite junto ao campo e impede o envio até a correção

#### Scenario: Edição preserva centavos
- **WHEN** a pessoa abre uma conta com saldo inicial de 123456 centavos e altera somente o nome
- **THEN** o campo mostra `1.234,56` e o envio conserva 123456 centavos
