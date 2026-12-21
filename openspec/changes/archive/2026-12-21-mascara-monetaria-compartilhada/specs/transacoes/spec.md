# Entrada monetária em Transações

## ADDED Requirements

### Requirement: Entrada do valor de uma movimentação em reais

Na criação e na edição de receitas, despesas, compras e pagamentos de cartão, o sistema SHALL formatar os dígitos como centavos durante a digitação e aceitar colagem no formato brasileiro. O campo SHALL mostrar duas casas decimais e separador de milhar em pt-BR e enviar centavos inteiros. O valor SHALL estar entre R$ 0,01 e R$ 999.999.999,99. O sistema SHALL impedir o envio de entradas vazias ou fora desses limites e indicar o problema junto ao campo.

#### Scenario: Digitação em centavos
- **WHEN** a pessoa digita `123456`
- **THEN** o campo mostra `1.234,56` e envia 123456 centavos ao salvar

#### Scenario: Colagem com milhar e centavos
- **WHEN** a pessoa cola `R$ 1.234,56` no valor de uma despesa
- **THEN** o campo exibe `1.234,56` e o envio registra 123456 centavos

#### Scenario: Cursor no fim
- **WHEN** a pessoa foca ou clica no valor monetário
- **THEN** o cursor fica após o último dígito

#### Scenario: Entrada vazia, zero ou limite excedido
- **WHEN** a pessoa tenta salvar um valor vazio, zero ou superior a R$ 999.999.999,99
- **THEN** o sistema indica o problema junto ao campo e impede o envio

#### Scenario: Edição preserva os centavos existentes
- **WHEN** a pessoa edita outra informação de uma movimentação de 123456 centavos
- **THEN** o campo mostra `1.234,56` e o envio conserva 123456 centavos

#### Scenario: Pagamento mantém a validação da dívida
- **WHEN** a pessoa informa R$ 120,01 para pagar um cartão cuja dívida na data do pagamento é R$ 120,00
- **THEN** o sistema rejeita o pagamento e conserva os saldos
