# contas-financeiras Specification

## Purpose

Representar onde a pessoa mantém dinheiro e quanto deve em seus cartões, preservando os saldos e o histórico de cada conta.

## Requirements

### Requirement: Cadastro e edição de contas
O sistema SHALL permitir criar, listar e editar contas com nome, tipo e saldo inicial, mantendo a data de criação. Os tipos iniciais SHALL incluir conta corrente, carteira, cartão de crédito e conta de investimento. A abertura de um cartão SHALL aceitar dívida preexistente ou zero.

#### Scenario: Conta com saldo inicial
- **WHEN** a pessoa cria uma conta corrente com R$ 800 de saldo inicial
- **THEN** a conta aparece com R$ 800 e a abertura fica fora das receitas do mês

#### Scenario: Cartão com dívida anterior
- **WHEN** a pessoa cadastra um cartão com R$ 200 de dívida já existente
- **THEN** o cartão mostra R$ 200 a pagar e a abertura fica fora das despesas do mês

### Requirement: Saldos por conta
O sistema SHALL calcular o saldo de cada conta até a data consultada. Receitas aumentam o saldo da conta e despesas o reduzem. No cartão, compras aumentam a dívida e pagamentos a reduzem. Na conta de origem, o pagamento de cartão reduz o saldo.

#### Scenario: Compra e pagamento parcial
- **WHEN** a pessoa registra uma compra de R$ 120 no cartão e paga R$ 50 a partir da conta corrente
- **THEN** a dívida do cartão aumenta em R$ 70 no total e o saldo da conta corrente diminui R$ 50

### Requirement: Remoção e arquivamento de contas
O sistema SHALL permitir excluir contas elegíveis sem histórico e arquivar contas em uso cujo saldo ou dívida seja zero. Contas arquivadas SHALL continuar visíveis no histórico e ficar indisponíveis para novos lançamentos até a reativação.

#### Scenario: Conta com histórico e saldo zero
- **WHEN** a pessoa remove uma conta com movimentações e saldo zerado
- **THEN** o sistema arquiva a conta e conserva suas movimentações

#### Scenario: Cartão ainda deve
- **WHEN** a pessoa tenta remover um cartão com dívida em aberto
- **THEN** o sistema mantém o cartão ativo e informa que a dívida precisa ser zerada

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
