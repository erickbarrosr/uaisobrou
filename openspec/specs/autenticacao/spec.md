# autenticacao Specification

## Purpose

Permitir que cada pessoa acesse com segurança o próprio histórico financeiro e recupere o acesso à conta.

## Requirements

### Requirement: Cadastro e entrada
O sistema SHALL cadastrar usuários com nome, e-mail e senha, registrar a data de criação, confirmar a titularidade do e-mail antes do primeiro acesso e manter uma sessão autenticada após login válido.

#### Scenario: Primeiro acesso
- **WHEN** a pessoa conclui o cadastro, confirma o e-mail e entra com credenciais válidas
- **THEN** o sistema abre a área privada com seu perfil e dados financeiros iniciais

#### Scenario: Cadastro repetido ou login inválido
- **WHEN** alguém tenta reutilizar um e-mail já cadastrado ou entrar com credenciais inválidas
- **THEN** o sistema evita duplicar a identidade e responde sem expor se o e-mail pertence a uma conta

### Requirement: Recuperação de senha
O sistema SHALL permitir redefinição por link de uso único e prazo limitado enviado ao e-mail cadastrado, com resposta pública que preserve a privacidade do endereço informado.

#### Scenario: Link de recuperação
- **WHEN** a pessoa solicita a recuperação e usa um link válido para alterar a senha
- **THEN** consegue entrar com a nova senha e a senha anterior deixa de funcionar

#### Scenario: Link vencido ou usado
- **WHEN** a pessoa tenta redefinir a senha com um link vencido ou usado
- **THEN** o sistema rejeita o link e oferece solicitar outro

### Requirement: Sessão e saída
O sistema SHALL proteger as rotas privadas e encerrar o acesso local e a renovação da sessão atual no logout.

#### Scenario: Saída ou sessão inválida
- **WHEN** a pessoa sai ou tenta acessar a área privada sem sessão válida
- **THEN** o sistema remove dados privados da interface e direciona a pessoa para entrar

### Requirement: Isolamento de dados financeiros
O sistema SHALL verificar a identidade autenticada em toda leitura, agregação e alteração financeira, incluindo referências a contas, cartões e categorias. As APIs da aplicação MUST preservar o sigilo dos hashes de senha.

#### Scenario: Recurso de outra pessoa
- **WHEN** um usuário autenticado tenta ler, alterar ou referenciar um recurso financeiro de outro usuário
- **THEN** o sistema rejeita a operação sem retornar os dados protegidos nem alterar saldos ou lançamentos
