# transacoes Specification

## Purpose

Permitir registrar, corrigir e encontrar movimentações rapidamente, mantendo os saldos e o histórico de gastos coerentes.

## Requirements

### Requirement: Registro de receitas e despesas
O sistema SHALL permitir criar receitas e despesas com valor positivo em reais de até duas casas decimais, data até hoje, conta e categoria compatível, com descrição opcional. Uma compra no cartão SHALL ser registrada como despesa do cartão na data da compra.

#### Scenario: Compra no cartão
- **WHEN** a pessoa salva uma compra de R$ 120 em Alimentação no cartão
- **THEN** a compra aparece no histórico e a dívida do cartão aumenta em R$ 120

#### Scenario: Dados inválidos
- **WHEN** a pessoa envia valor inválido, data futura, tipo de lançamento incompatível com a categoria ou uma receita para cartão
- **THEN** o sistema indica o campo a corrigir e rejeita a gravação

### Requirement: Registro rápido de uma despesa
O sistema SHALL disponibilizar uma ação de registro rápido com tipo Despesa, data de hoje e uma conta elegível pré-selecionada. Com a conta sugerida e sem campos opcionais, o lançamento SHALL exigir até três acionamentos na interface, além da digitação do valor.

#### Scenario: Despesa comum em tela estreita
- **WHEN** a pessoa tem conta e categoria elegíveis, abre Nova transação, digita o valor, escolhe a categoria em um acionamento e salva
- **THEN** a despesa é gravada e a interface confirma o registro

#### Scenario: Usuário sem conta
- **WHEN** a pessoa abre Nova transação sem contas elegíveis
- **THEN** o sistema orienta a criar uma conta e disponibiliza o retorno ao registro

### Requirement: Pagamento de saldo do cartão
O sistema SHALL registrar pagamentos totais ou parciais com valor, data, conta de origem ativa que não seja cartão, cartão ativo de destino e descrição opcional. O valor MUST ser positivo e não exceder a dívida do cartão até a data informada. O lançamento SHALL aparecer como Pagamento de cartão e atualizar os dois saldos em uma única operação.

#### Scenario: Quitação do saldo
- **WHEN** a pessoa paga R$ 120 de um cartão com R$ 120 a pagar usando sua conta corrente
- **THEN** o saldo da conta corrente diminui em R$ 120, a dívida do cartão vai a zero e o pagamento fica fora dos totais de receitas e despesas

#### Scenario: Pagamento acima do saldo devedor na data
- **WHEN** a pessoa informa R$ 150 para uma dívida de R$ 120 na data do pagamento
- **THEN** o sistema rejeita o lançamento e mantém os dois saldos

### Requirement: Correção e exclusão
O sistema SHALL permitir editar e excluir lançamentos, inclusive pagamentos, com atualização coerente dos saldos e relatórios. Uma correção MUST preservar a integridade da dívida em todas as datas afetadas e manter contas arquivadas com saldo zero.

#### Scenario: Exclusão de pagamento
- **WHEN** a pessoa confirma a exclusão de um pagamento válido de R$ 50
- **THEN** o saldo da origem é recomposto e o cartão volta a dever R$ 50 a mais

#### Scenario: Compra já coberta por pagamento
- **WHEN** excluir uma compra deixaria um pagamento maior do que a dívida na data em que foi feito
- **THEN** o sistema rejeita a exclusão e orienta a corrigir primeiro o pagamento

### Requirement: Proteção contra gravação duplicada
O sistema SHALL salvar uma única movimentação para reenvios da mesma solicitação, inclusive se dois envios ocorrerem em paralelo. Solicitações distintas SHALL permitir lançamentos com campos idênticos.

#### Scenario: Falha na confirmação
- **WHEN** o servidor grava o lançamento, a conexão cai antes da confirmação e a pessoa repete o mesmo envio
- **THEN** a operação recupera o resultado anterior e o valor afeta os saldos uma única vez

### Requirement: Listagem e filtros combináveis
O sistema SHALL listar movimentações da mais recente para a mais antiga e permitir combinar período, categoria, conta, tipo e busca parcial por descrição. A consulta por conta SHALL encontrar pagamentos associados à origem ou ao cartão de destino. A pessoa SHALL poder filtrar pagamentos separadamente de receitas e despesas.

#### Scenario: Busca filtrada
- **WHEN** a pessoa filtra março, despesas, Alimentação e seu cartão, buscando "mercado" pela descrição
- **THEN** a lista mostra apenas compras desse cartão que correspondem a todos os critérios

#### Scenario: Pagamento encontrado nos dois lados
- **WHEN** a pessoa consulta separadamente a conta de origem e o cartão de destino
- **THEN** a mesma movimentação aparece uma única vez em cada consulta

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

### Requirement: Valor inicial de uma nova transação

O formulário **Nova transação** SHALL exibir `0,00` no campo **Valor** antes da primeira digitação e sempre que for reiniciado. O valor mínimo para salvar SHALL continuar sendo R$ 0,01. Ao editar uma movimentação, o formulário SHALL carregar o valor registrado.

#### Scenario: Abertura de Nova transação

- **WHEN** a pessoa abre **Nova transação**
- **THEN** o campo **Valor** exibe `0,00` antes de receber qualquer entrada

#### Scenario: Reinício após salvar ou cancelar uma edição

- **WHEN** o formulário volta a **Nova transação** após salvar uma movimentação ou cancelar uma edição
- **THEN** o campo **Valor** volta a exibir `0,00`

#### Scenario: Tentativa de salvar com o zero inicial

- **WHEN** a pessoa preenche os demais campos e tenta salvar com o valor inicial de `0,00`
- **THEN** o sistema indica junto ao campo que o valor precisa ser de pelo menos R$ 0,01 e impede a gravação

#### Scenario: Valor mínimo aceito

- **WHEN** a pessoa informa R$ 0,01 e salva uma nova transação com os demais dados válidos
- **THEN** o sistema registra um centavo

#### Scenario: Edição com o valor registrado

- **WHEN** a pessoa abre a edição de uma movimentação de R$ 12,34
- **THEN** o campo **Valor** exibe `12,34`
