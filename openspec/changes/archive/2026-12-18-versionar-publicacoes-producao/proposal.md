# Proposta

## Por quê

A publicação atual identifica no log o commit e o deploy, mas não cria uma referência de versão no Git. Uma tag criada após a confirmação no domínio permite localizar o código e as dependências exatas de cada versão publicada.

## O que muda

- Incluir no próprio PR um incremento de patch sobre a versão da `main` e validar a versão em `frontend/package.json` e `frontend/package-lock.json`. O lockfile continua no Git e alimenta o `npm ci`.
- Criar a tag `v<versão>` no commit publicado depois que o domínio de produção apontar para o deploy confirmado.
- Se a tag falhar após a promoção, concluir apenas o registro da tag ao reexecutar a publicação. A versão, as migrações e o deploy já confirmado são reaproveitados.

## Capacidades

### Novas capacidades

### Capacidades modificadas

- `entrega-continua` passa a exigir incremento de patch no PR, tag após confirmação em produção e recuperação de tag pendente.

## Impacto

- Checagem obrigatória de versão nos PRs para a `main` e atualização do guia de entrega.
- Workflow de publicação, script de produção e permissão de escrita de tags no GitHub.
- Metadados do deploy na Vercel para associar versão, commit e deploy confirmado.
