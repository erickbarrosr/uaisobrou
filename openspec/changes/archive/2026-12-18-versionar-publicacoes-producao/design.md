# Design

## Contexto

O CI roda em PRs para a `main`. O workflow de produção é serializado e roda em pushes à `main`, com permissão de leitura do repositório. O script verifica a ponta da branch antes de publicar, registra o SHA nos metadados da Vercel e encerra cedo quando encontra esse SHA no domínio. Esse retorno antecipado é o ponto de entrada para recuperar a tag.

## Objetivos

Vincular a tag ao commit cujo manifesto passou pelo CI e cujo deploy chegou ao domínio. Usar o domínio e os metadados do deploy como evidência da publicação durante a recuperação.

## Decisões

### Preparar a versão no PR

Documentar `npm version patch --no-git-tag-version` em `frontend/` para atualizar o manifesto e o lockfile no mesmo PR. O CI usa a versão no commit base do PR como referência, confere o incremento de patch e a versão raiz do lockfile, incluindo `packages[""]`, e mantém os comandos `npm ci`. Se outro PR entrar primeiro, a pessoa atualiza a branch e ajusta ambos os arquivos para o próximo patch da nova base. A proteção da `main` exige que o PR esteja atualizado e que a checagem passe.

A versão no commit mesclado identifica o candidato. A tag indica que ele chegou a produção. Assim, os números de patch podem ter lacunas entre as tags quando um candidato falha ou é superado pela `main`.

### Registrar a tag a partir do deploy confirmado

Ler `frontend/package.json` do SHA da execução e incluir a versão junto com `revisaoPublicada` nos metadados da Vercel. Após promover, consultar o domínio canônico e conferir o projeto, o ambiente, o estado `READY`, o ID promovido, o SHA e a versão. Criar a referência `refs/tags/v<versão>` via API do GitHub para esse mesmo SHA. Conceder escrita de conteúdo apenas ao job de produção que registra as tags e manter o checkout sem credenciais persistidas.

Ao encontrar uma tag existente, resolver seu commit e comparar com o SHA esperado. Tratar o mesmo SHA como sucesso, inclusive se a criação retornou erro depois de gravar. Reportar um SHA diferente como conflito e preservar a tag. Registrar nos logs a versão, o SHA e o ID do deploy mesmo quando a falha ocorrer ao gravar a tag.

### Recuperar antes de executar qualquer etapa de publicação

Consultar o domínio antes de preparar ferramentas de deploy ou exigir credenciais de migração. Se o domínio já serve o SHA da execução, conferir a versão e registrar a tag ou reconhecer a referência existente, então encerrar. Essa verificação vem antes de descartar uma execução antiga, pois a `main` pode ter avançado enquanto o domínio ainda serve o deploy da execução retomada.

Se a execução está obsoleta e outro SHA já está no domínio, encerrar sem promover nem inferir uma tag para a revisão antiga. Se uma execução elegível encontra outra publicação versionada no domínio, reconciliar a tag dela antes de iniciar as migrações da próxima publicação. Isso preserva a evidência usada para recuperar uma tag pendente. Revalidar a ponta da `main` antes de migrar ou promover, como no fluxo atual.

## Riscos e contrapartidas

- GitHub e Vercel confirmam operações separadamente. Uma falha de registro deixa a publicação ativa com a execução em erro até que a tag seja registrada. O próximo deploy automatizado também tenta concluir esse registro antes de substituir a publicação ativa.
- Uma restauração manual pela Vercel pode trocar o domínio durante a recuperação. O guia de entrega deve orientar a concluir o registro pendente antes de uma troca manual planejada e preservar o SHA e o ID do deploy em caso de restauração emergencial.

## Implantação

Incluir o primeiro patch no PR de implementação e validar o novo fluxo no CI. Confirmar que a checagem é obrigatória e que o job de produção pode criar tags segundo as regras do repositório. O primeiro deploy desse fluxo pode encontrar uma publicação anterior sem metadado de versão. Tratar essa publicação como anterior ao versionamento e começar a registrar tags com o primeiro deploy confirmado pelo novo fluxo.
