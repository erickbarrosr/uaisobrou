# entrega-continua Specification

## Purpose

Permitir que a equipe valide mudanças em Preview e publique revisões validadas pelo CI da `main`, com dados de produção isolados e banco compatível com a versão em uso.

## Requirements

### Requirement: Verificações obrigatórias antes do merge
O repositório SHALL aceitar alterações na `main` via pull request atualizado em relação à base, com build do frontend, testes do frontend e testes do banco bem-sucedidos. No fluxo individual, o autor pode integrar o PR sem aprovação de outra pessoa.

#### Scenario: Pull request novo ou atualizado
- **WHEN** um pull request para a `main` é aberto ou atualizado
- **THEN** o GitHub exibe o resultado das verificações da revisão avaliada e impede o merge enquanto algum check obrigatório estiver pendente ou tiver falhado.

#### Scenario: Tentativa de push direto
- **WHEN** uma pessoa tenta enviar um commit diretamente à `main`
- **THEN** o GitHub rejeita a atualização fora de um pull request.

### Requirement: Preview por branch com dados de teste
A Vercel SHALL publicar as branches de trabalho em Preview e disponibilizar o link da revisão no pull request. O Preview MUST utilizar um Supabase de homologação separado do Supabase de produção.

#### Scenario: Validação de uma branch de trabalho
- **WHEN** uma revisão de uma branch de trabalho é publicada com sucesso
- **THEN** a equipe pode abrir o Preview daquela revisão e cadastrar usuários ou movimentar dados de teste sem afetar usuários ou dados de produção.

### Requirement: Publicação coordenada a partir da main
O fluxo de publicação SHALL selecionar revisões da `main` e atribuir o domínio de produção a uma revisão somente após a conclusão bem-sucedida das migrações correspondentes, a validação do deploy e a confirmação de que essa revisão ainda é elegível para publicação.

#### Scenario: Merge pronto para publicação
- **WHEN** um pull request com CI aprovado é integrado à `main` e as etapas de produção concluem com sucesso
- **THEN** o domínio de produção serve o frontend daquela revisão com o esquema esperado no banco de produção.

#### Scenario: Falha antes da publicação
- **WHEN** uma migração ou uma verificação do deploy candidato falha
- **THEN** a execução indica a falha e o domínio de produção continua apontando para a versão anterior, com as migrações já aplicadas preservadas.

#### Scenario: Execução atrasada ou repetida
- **WHEN** uma execução antiga ainda não publicada é retomada depois que uma revisão mais recente entrou na `main`
- **THEN** a execução antiga termina sem promover sua revisão e a execução da revisão mais recente pode aplicar as migrações pendentes.

### Requirement: Autenticação no domínio de produção
O ambiente de produção SHALL enviar e-mails de confirmação e recuperação a usuários da equipe nesta etapa e direcionar os links de autenticação às rotas permitidas do domínio de produção.

#### Scenario: Confirmação e recuperação em produção
- **WHEN** uma pessoa com um e-mail da equipe cadastra uma conta ou solicita recuperação de senha
- **THEN** recebe a mensagem correspondente e consegue concluir a ação no endereço de produção.
