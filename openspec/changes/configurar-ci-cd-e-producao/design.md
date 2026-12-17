# Design

## Contexto

A Vercel já registrou deploys de Production da `main` e deploys de Preview das branches dos PRs. O projeto usa Node.js 26 na Vercel. O Angular e o `vercel.json` ficam em `frontend/`, enquanto as migrações e os testes pgTAP ficam em `supabase/`. O GitHub ainda precisa do workflow e da proteção da `main` descritos na [proposta](proposal.md).

O Supabase `uaisobrou-homologacao` está ativo. As nove migrações registradas nele têm os mesmos nomes das versões no Git, com timestamps diferentes. Os nomes, por si só, são insuficientes para comprovar equivalência do esquema ou dos dados iniciais.

## Objetivos e limites

- Ter um único caminho automático de publicação em produção, com logs que associem commit, migrações e deploy.
- Validar mudanças de banco em instâncias descartáveis no CI, com o ambiente hospedado reservado para homologação integrada.
- Manter o fluxo de dois ambientes hospedados e os contratos de autenticação descritos no projeto.

## Decisões

### Usar GitHub Actions para CI e manter a integração Git para Preview

O workflow de `pull_request` para a `main` instala dependências com `npm ci` em `frontend/` e usa Node.js 26 para acompanhar a Vercel. Executa `npm run build` e `npm test -- --watch=false`. Em outro job, inicia o Supabase local com Docker usando o CLI fixado pelo lockfile, aplica as migrações em uma instância limpa e executa `npm run supabase:test`. Os jobs têm nomes estáveis, executam em PRs de forks e usam somente configuração local ou de teste, sem acesso a credenciais hospedadas. Após observar um primeiro run, as verificações passam a ser obrigatórias em uma regra da `main` que exige PR atualizado em relação à base e permite que o único mantenedor faça o merge sem outro revisor.

Os pushes das branches de trabalho continuam gerando Preview pela integração Git da Vercel. Confirmar `frontend/` como diretório raiz do projeto Vercel e preservar os rewrites das rotas Angular. `SUPABASE_URL` e `SUPABASE_ANON_KEY` são definidos por ambiente e entram no bundle durante o build. O build hospedado falha se faltar configuração ou se a URL resolver para o ambiente local. O desenvolvimento local continua usando as opções já previstas pelo projeto.

### Reconciliar a homologação antes de automatizar migrações remotas

Comparar o estado remoto com um banco local construído a partir das migrações versionadas. A comparação cobre esquema, funções, políticas RLS, permissões e inicialização de dados. Com equivalência comprovada, alinhar o histórico remoto aos identificadores do Git sem reaplicar o SQL. Se houver divergência, manter o histórico atual e preparar uma reconciliação revisável a partir do diff. Preservar os dados de homologação durante esse ajuste.

Os Previews compartilham a homologação, com contas e dados de teste. Atualizações dessa base são coordenadas, a partir de revisões confiáveis e com migrações compatíveis com os Previews em uso. O CI descartável é o primeiro destino de toda migração de PR. Supabase Branching fica como opção futura caso seja necessário exercitar, em URLs hospedadas, esquemas incompatíveis de PRs simultâneos. [Supabase Branching](https://supabase.com/docs/guides/deployment/branching)

### Publicar a main com migração e promoção no mesmo workflow

Manter `main` como branch de Production na Vercel e desativar o deploy Git automático somente para `main` com `git.deploymentEnabled`. A publicação é disparada por `push` à `main` via GitHub Actions e usa o ambiente `production`, com credenciais disponíveis somente para esse fluxo. A escolha dá ao mesmo workflow controle sobre a execução de migrações, o teste do candidato e a promoção. [Configuração Git da Vercel](https://vercel.com/docs/project-configuration/git-configuration)

1. Serializar as execuções de produção sem cancelar uma execução ativa. Conferir o SHA da ponta da `main` antes de alterar o banco e novamente antes de promover o deploy. Uma execução antiga encerra sem promoção. Reexecutar a ponta atual se uma execução pendente for substituída ou falhar.
2. Fixar as revisões e destinos no workflow e aplicar somente as migrações pendentes, usando o histórico do Supabase. Usar um projeto dedicado, sem seed com dados de teste. Validar as variáveis públicas do bundle separadamente das credenciais operacionais do workflow.
3. Criar um candidato com configuração de Production usando `vercel deploy --prod --skip-domain`. Exercitar a URL do candidato com a autenticação de automação apropriada à proteção da Vercel. Verificar o carregamento da aplicação, as rotas SPA e a integração com o Supabase esperado. Promover o mesmo deploy por ID e conferir a atribuição do domínio. [Deploy e promoção pela Vercel CLI](https://vercel.com/docs/cli/deploying-from-cli)

### Configurar Auth por ambiente

Usar o domínio canônico como `site_url` no Supabase de produção e permitir os callbacks explícitos `/auth/confirmar` e `/auth/recuperar`. Em homologação, restringir as URLs aceitas ao projeto Vercel e às rotas usadas em Preview. Usar o SMTP padrão do Supabase na primeira publicação e validar os fluxos com um endereço da equipe. O envio externo fica para a etapa de configuração de domínio próprio e Resend. O Mailpit continua atendendo às verificações locais. [Redirecionamentos do Supabase Auth](https://supabase.com/docs/guides/auth/redirect-urls) · [SMTP do Supabase Auth](https://supabase.com/docs/guides/auth/auth-smtp)

## Riscos e contrapartidas

- Previews concorrentes podem depender de esquemas diferentes. Coordenar migrações na homologação e usar o banco descartável do CI para validar alterações isoladas.
- Um build bem-sucedido pode carregar uma configuração inválida, pois o script atual aceita fallback local. Validar a configuração no build hospedado e testar o candidato antes da promoção.
- Uma falha depois da migração pode deixar a versão anterior do frontend em uso com o esquema novo. Manter compatibilidade entre versões sucessivas e dividir alterações destrutivas em entregas separadas.

## Plano de implantação e recuperação

Publicar e exercitar o CI, ativar a proteção da `main` e confirmar um Preview ligado à homologação. Provisionar o Supabase de produção, configurar Auth e o ambiente de credenciais no GitHub antes de ativar o novo fluxo. Validar a primeira publicação via PR com CI aprovado e registrar o commit, a migração e o deploy que chegaram ao domínio.

Se uma etapa falhar antes da promoção, manter o deploy atual, investigar o histórico do banco e retomar a revisão elegível. Se o problema aparecer após a promoção, restaurar um deploy anterior compatível na Vercel. Para falhas no esquema, preparar uma migração corretiva ou usar o procedimento de restauração do banco conforme o incidente. A recuperação do frontend e a recuperação do banco têm registros e passos próprios.
