# Proposta

## Why

Os campos monetários de Contas e Transações removem os pontos antes de validar a entrada. Assim, digitar `10.50` pode gravar R$ 1.050,00 quando a pessoa quis informar R$ 10,50.

## What Changes

- Aplicar o mesmo campo monetário à criação e à edição de contas, receitas, despesas, compras no cartão e pagamentos de cartão.
- Formatar os dígitos durante a digitação como centavos, com separador de milhar e duas casas decimais em pt-BR. Aceitar a colagem de valores no formato brasileiro.
- Indicar no próprio campo valores vazios ou fora dos limites. Preservar a diferença entre campo vazio e zero.
- Converter a entrada validada diretamente para centavos inteiros, garantindo que o valor exibido corresponda ao valor enviado, inclusive ao salvar com Enter.

## Capabilities

### New Capabilities

### Modified Capabilities

- `contas-financeiras` — entrada de saldo inicial e dívida inicial no cadastro e na edição de contas.
- `transacoes` — entrada do valor na criação e na edição de movimentações, inclusive pagamentos de cartão.

## Impact

A mudança afeta os dois formulários reativos do frontend Angular e os testes da entrada monetária. Os serviços já enviam centavos inteiros ao Supabase. Correções em valores gravados anteriormente ficam fora do escopo.
