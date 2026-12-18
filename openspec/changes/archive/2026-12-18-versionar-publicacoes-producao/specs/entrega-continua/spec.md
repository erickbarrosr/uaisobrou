# Delta de entrega contínua

## ADDED Requirements

### Requirement: Incremento de patch no pull request
Todo pull request para a `main` SHALL incluir exatamente um incremento de patch em relação à versão da base atual. O `frontend/package-lock.json` MUST permanecer versionado e registrar a mesma versão de `frontend/package.json` para o pacote raiz. O CI SHALL exigir essa validação antes do merge.

#### Scenario: Patch válido no próprio PR
- **WHEN** a `main` está em `0.4.2` e o PR registra `0.4.3` no manifesto e no lockfile
- **THEN** a checagem de versão é aprovada e as verificações de build e testes continuam usando o lockfile.

#### Scenario: Outra revisão avança a versão da main
- **WHEN** um PR ainda propõe `0.4.3` e a `main` já passou para `0.4.3`
- **THEN** o PR só fica elegível para merge com a base atualizada e os dois arquivos em `0.4.4`.

#### Scenario: Versão inválida ou lockfile divergente
- **WHEN** o PR deixa a versão inalterada, altera major ou minor, pula o próximo patch, remove o lockfile ou apresenta versões divergentes
- **THEN** a checagem de versão falha com uma mensagem que identifica a correção necessária.

### Requirement: Tag da versão confirmada em produção
O fluxo de produção SHALL criar a tag Git `v<versão>` no commit publicado somente após confirmar que o domínio canônico aponta para o deploy pronto daquela revisão. A versão da tag MUST corresponder ao manifesto nesse commit.

#### Scenario: Publicação confirmada
- **WHEN** o domínio de produção aponta para o deploy pronto do commit publicado com a versão `0.4.3`
- **THEN** a tag `v0.4.3` aponta para esse commit e a execução registra a relação entre versão, SHA e ID do deploy.

#### Scenario: Candidato sem confirmação no domínio
- **WHEN** a publicação falha, é superada pela `main` antes de promover ou termina sem confirmar que o domínio aponta para o candidato
- **THEN** a execução encerra sem criar a tag dessa revisão.

### Requirement: Recuperação da tag de um deploy confirmado
Ao reexecutar uma publicação já confirmada, o fluxo SHALL concluir o registro da mesma tag sem novo incremento de versão, migração, build ou promoção. Uma tag existente no commit esperado satisfaz o registro. Uma tag existente em outro commit MUST ser preservada e relatada como conflito.

#### Scenario: Falha ao gravar a tag
- **WHEN** a criação da tag falha depois que o deploy foi confirmado no domínio e a execução é retomada
- **THEN** a publicação registra a tag para o mesmo SHA e a mesma versão, sem repetir as etapas de deploy.

#### Scenario: GitHub gravou a tag antes de uma falha de comunicação
- **WHEN** uma reexecução encontra a tag no commit esperado
- **THEN** reconhece o registro como concluído sem mudar a tag nem republicar a revisão.

#### Scenario: Tag conflita com outra revisão
- **WHEN** a tag da versão já aponta para outro commit
- **THEN** a execução informa o conflito e preserva a referência existente.

#### Scenario: Novo merge com a tag anterior pendente
- **WHEN** uma nova revisão se torna elegível enquanto o domínio ainda serve uma publicação versionada cuja tag está pendente
- **THEN** o fluxo completa o registro da tag da publicação ativa antes de substituir o deploy no domínio. Se o registro falhar, o domínio permanece na mesma revisão.
