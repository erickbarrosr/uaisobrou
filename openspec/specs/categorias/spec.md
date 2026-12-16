# categorias Specification

## Purpose

Organizar receitas e despesas com categorias iniciais e personalizadas que continuam reconhecíveis no histórico.

## Requirements

### Requirement: Categorias padrão
O sistema SHALL criar as categorias padrão uma única vez para cada usuário, disponíveis no primeiro acesso.

#### Scenario: Primeiro acesso com categorias
- **WHEN** uma pessoa entra pela primeira vez
- **THEN** encontra Alimentação, Moradia, Transporte, Lazer, Saúde e Educação para despesas e Salário, Renda extra e Investimentos para receitas

### Requirement: Criação e edição
O sistema SHALL permitir criar e editar o nome e o tipo das categorias, inclusive as padrão. Dentro de um mesmo tipo, o nome em uso SHALL ser único por usuário, ignorando caixa e espaços nas extremidades. Uma categoria com histórico MUST manter o tipo.

#### Scenario: Nomes repetidos
- **WHEN** a pessoa tenta cadastrar uma categoria de despesa chamada " alimentação " e já tem Alimentação para despesas
- **THEN** o sistema rejeita o cadastro e indica o conflito

#### Scenario: Alteração incompatível
- **WHEN** a pessoa tenta transformar uma categoria já usada em despesas em categoria de receita
- **THEN** o sistema rejeita a alteração e preserva os lançamentos existentes

### Requirement: Remoção de categorias
O sistema SHALL permitir excluir uma categoria sem uso e arquivar uma categoria usada. Categorias arquivadas SHALL aparecer no histórico e nos filtros e ficar indisponíveis para novos lançamentos até a reativação.

#### Scenario: Categoria com movimentações
- **WHEN** a pessoa remove uma categoria vinculada a despesas
- **THEN** o sistema arquiva a categoria, preserva o vínculo e mantém suas despesas nos relatórios
