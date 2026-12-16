# Proposal

## Why

Quem quer entender para onde vai o dinheiro precisa conseguir registrar um gasto no celular em segundos e consultar o mês com confiança. O Uai, Sobrou? começa por esse fluxo e integra os cartões ao controle diário, contabilizando cada compra uma única vez.

## What Changes

- Criar uma aplicação web mobile-first em pt-BR com Dashboard, Transações, Contas, Categorias, Relatórios e Configurações.
- Oferecer cadastro, login, logout, recuperação de senha e sessão autenticada com isolamento dos dados financeiros por usuário.
- Permitir criar, editar, excluir e consultar receitas e despesas, com filtros combináveis e busca por descrição. O lançamento de uma despesa comum leva até três acionamentos além da digitação do valor.
- Disponibilizar contas financeiras e categorias padrão e personalizadas. Preservar o histórico quando uma conta ou categoria em uso é desativada.
- Registrar compras em cartão e pagamentos totais ou parciais do saldo devedor. A compra entra nas despesas pela data do lançamento. O pagamento movimenta a conta de origem e reduz a dívida do cartão.
- Apresentar saldo, receitas e despesas do mês, gastos por categoria, movimentações recentes, evolução mensal e comparação entre meses.
- Deixar fechamento de fatura e parcelamento para uma entrega posterior. Metas, orçamentos, recorrências, importação, sincronização bancária, aplicativo nativo e assinatura ficam para mudanças futuras.

## Capabilities

### New Capabilities

- `autenticacao` — identidade, recuperação de acesso, sessão e isolamento por usuário.
- `contas-financeiras` — cadastro, saldo, ciclo de vida das contas e cartões.
- `categorias` — categorias iniciais, categorias personalizadas e preservação do histórico.
- `transacoes` — registro rápido, manutenção e consulta de lançamentos, incluindo pagamentos de cartão.
- `visao-financeira` — dashboard e relatórios mensais com regras compartilhadas de agregação.
- `navegacao-responsiva` — acesso às áreas e ao registro rápido em telas pequenas e grandes.

### Modified Capabilities

## Impact

Primeira aplicação no repositório. A entrega inclui frontend Angular, Supabase Auth, API de dados e operações transacionais sobre PostgreSQL, migrações, configuração de recuperação por e-mail e verificações de integridade, isolamento e usabilidade.
