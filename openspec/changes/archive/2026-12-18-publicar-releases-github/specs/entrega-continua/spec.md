# Delta de entrega contínua

## ADDED Requirements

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
