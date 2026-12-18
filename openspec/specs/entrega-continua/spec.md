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

### Requirement: Release da versão publicada em produção
O fluxo SHALL publicar uma Release no GitHub para a versão confirmada em produção, usando a tag existente que aponta para o commit publicado e as notas automáticas do GitHub. A execução SHALL informar o link da Release pública dessa versão.

#### Scenario: Deploy confirmado e tag válida
- **WHEN** o domínio de produção aponta para o deploy pronto e a tag da versão está no commit publicado
- **THEN** o GitHub exibe uma Release pública para essa tag, com notas automáticas e sem anexos de build.

#### Scenario: Deploy ou tag sem confirmação
- **WHEN** o domínio de produção ainda não foi confirmado ou a tag está ausente ou aponta para outro commit
- **THEN** o fluxo encerra essa etapa sem publicar a Release da versão.

### Requirement: Recuperação da Release após a publicação em produção
Se a publicação da Release falhar após o registro da tag de produção, o fluxo SHALL indicar a falha com a versão e o commit publicado. A reexecução da publicação ainda ativa SHALL recuperar a Release usando a mesma tag, sem repetir build, migrações ou promoção.

#### Scenario: Release pendente para o deploy ativo
- **WHEN** a tag está correta e a Release segue pendente ao reexecutar a publicação do deploy ativo
- **THEN** o fluxo conclui a publicação da Release sem refazer o deploy.

#### Scenario: Release pública existente para a tag
- **WHEN** o GitHub já tem uma Release pública para a tag confirmada, inclusive se a tentativa anterior gravou a Release antes de perder a resposta
- **THEN** o fluxo informa o link existente e preserva o conteúdo da Release.

#### Scenario: Nova publicação com Release anterior pendente
- **WHEN** uma nova revisão fica elegível enquanto existe uma tag válida cuja Release anterior está pendente
- **THEN** a pendência de notas permite que a nova revisão prossiga pelas verificações normais de publicação.
