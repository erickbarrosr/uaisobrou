# Proposta

## Por quê

A tag de produção identifica o commit publicado. Uma Release no GitHub dá à equipe uma página por versão com as mudanças entregues e o histórico entre publicações.

## O que muda

- Publicar uma Release por versão confirmada em produção, usando a tag existente e as notas geradas pelo GitHub. A Release inicial terá notas e os links de código-fonte oferecidos pelo GitHub, sem anexos de build.
- Registrar o link da Release na execução e permitir recuperar uma falha de publicação das notas usando a mesma tag, sem refazer o deploy.
- Aplicar a automação a partir do primeiro deploy que executar o novo fluxo. Versões anteriores, como `v0.0.1`, podem receber uma Release avulsa a partir da tag existente.

## Capacidades

### Novas capacidades

### Capacidades modificadas

- `entrega-continua` passa a incluir a publicação e a recuperação das Releases no GitHub.

## Impacto

- Workflow e script de produção, que já confirmam o domínio e registram a tag com o token do job.
- Guia de entrega, com o procedimento de recuperação de uma Release pendente.
