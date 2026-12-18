# Design

## Contexto

O workflow de produção confirma o deploy no domínio canônico antes de registrar a tag. O script retorna cedo quando reconhece o SHA da execução no domínio. Também verifica a tag do deploy ativo antes de promover uma nova revisão. O job de produção já recebe `GITHUB_TOKEN` com `contents: write`.

## Objetivos

Usar a tag de produção como vínculo entre a Release e o commit publicado. Manter a recuperação das notas independente da promoção e aproveitar a geração de notas pelo GitHub, com o intervalo padrão da plataforma.

## Decisões

### Publicar depois de confirmar o deploy e a tag

Executar o registro da Release no script de produção após confirmar a tag. Usar a mesma etapa tanto para uma promoção recém-confirmada quanto para a reexecução que reconhece o mesmo SHA no domínio. Criar a Release com `gh release create`, `--verify-tag` e `--generate-notes`, usando o token já disponível no job. O GitHub gera as notas e vincula a página à tag existente. [Comando de criação de Release](https://cli.github.com/manual/gh_release_create)

### Reaproveitar a Release publicada

Consultar a Release pela tag antes de criar e novamente se a criação falhar. Se houver uma Release pública para a tag, registrar o link e preservar seu conteúdo. Distinguir a ausência da Release de falhas de consulta e informar um rascunho existente como pendência editorial. Se a Release seguir pendente, registrar a falha com versão, SHA e ID do deploy. A reexecução do deploy ativo entra pelo caminho de recuperação antes de instalar ferramentas ou migrar o banco.

### Permitir que a próxima publicação prossiga

A verificação da tag da revisão ativa continua sendo pré-requisito para promover a próxima. A Release em si é um registro no GitHub e sua pendência pode ser resolvida depois que o domínio avançar. Nesse caso, documentar no guia de entrega a publicação avulsa com a tag confirmada e a conferência do SHA registrado na execução original.

## Riscos e contrapartidas

- Uma falha na criação da Release pode deixar a execução em erro enquanto o deploy já está ativo. O log deve indicar que a produção foi confirmada e que a pendência é a Release no GitHub.
- As notas automáticas dependem do histórico e dos títulos dos PRs. O formato inicial usa o padrão do GitHub e pode incluir tarefas internas que fizeram parte da versão.

## Implantação

Ativar a automação no primeiro deploy que executar o código desta mudança e conferir que o link publicado corresponde à tag do SHA confirmado no domínio. A Release de `v0.0.1`, se desejada, pode ser criada separadamente com a tag já publicada.
