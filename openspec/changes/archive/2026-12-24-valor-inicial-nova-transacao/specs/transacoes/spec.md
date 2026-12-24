# Delta de Transações

## ADDED Requirements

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
