# visao-financeira Specification

## Purpose

Ajudar a pessoa a entender sua posição financeira e comparar gastos entre períodos com números consistentes em toda a aplicação.

## Requirements

### Requirement: Resumo financeiro inicial
O dashboard SHALL mostrar saldo total até hoje, receitas e despesas do mês atual, gastos do mês por categoria e últimas movimentações. O saldo total SHALL somar os saldos das contas que guardam dinheiro e deduzir as dívidas dos cartões. Receitas e despesas mensais SHALL considerar o mês da data de cada lançamento.

#### Scenario: Saldo com dívida em cartão
- **WHEN** a pessoa tem R$ 1.000 em conta e R$ 120 de dívida em cartão
- **THEN** o dashboard mostra R$ 880 como saldo total

#### Scenario: Sem movimentações
- **WHEN** a pessoa abre o dashboard sem movimentações
- **THEN** os totais consideram os saldos iniciais, receitas e despesas ficam zeradas e a interface oferece registrar a primeira transação

### Requirement: Relatórios mensais
O sistema SHALL exibir gastos por categoria em valor e participação, evolução mensal de receitas e despesas e comparação entre dois meses selecionáveis. Gráficos SHALL apresentar rótulos, valores em reais e uma forma textual de consultar os dados. Períodos sem despesas SHALL exibir um estado vazio sem calcular percentuais indefinidos.

#### Scenario: Distribuição das despesas
- **WHEN** o mês contém R$ 75 de Alimentação e R$ 25 de Transporte
- **THEN** o relatório mostra R$ 100 de despesas, com participações de 75% e 25% respectivamente

#### Scenario: Comparação com mês vazio
- **WHEN** a pessoa compara um mês com despesas a outro sem despesas
- **THEN** os dois totais são exibidos e a variação percentual fica indisponível se o mês usado como base tiver total zero

### Requirement: Consistência dos totais
O dashboard e os relatórios SHALL incluir cada compra no cartão uma única vez no mês da compra. Pagamentos de cartão e saldos iniciais MUST ficar fora das receitas, despesas e distribuição por categoria. Correções SHALL refletir nos saldos, no histórico e nos agregados após confirmação.

#### Scenario: Compra em um mês e pagamento em outro
- **WHEN** a pessoa compra R$ 120 no cartão em março e paga os R$ 120 pela conta corrente em abril
- **THEN** março mostra R$ 120 de despesas referentes à compra, abril registra o pagamento no histórico sem somar despesa e o saldo total permanece igual imediatamente antes e depois do pagamento
