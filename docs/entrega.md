# Entrega do Uai, Sobrou?

## Preview e CI

O GitHub Actions executa build e testes do Angular e recria o Supabase em um runner descartável para executar pgTAP. A Vercel publica a branch de trabalho em Preview e disponibiliza o link no PR. Use o Supabase `uaisobrou-homologacao` e dados de teste. Mudanças de banco em PRs usam primeiro o Supabase local e o CI. Combine com a equipe antes de aplicar no banco compartilhado uma migração que afete outros Previews.

O `vercel.json` e o build Angular ficam em `frontend/`. Mantenha `SUPABASE_URL` e `SUPABASE_ANON_KEY` em cada escopo da Vercel. No Supabase de homologação, use os callbacks `/auth/confirmar` e `/auth/recuperar` com as URLs deste projeto. Para Previews variáveis, restrinja o padrão ao projeto e à equipe da Vercel, ou cadastre o URL exato do Preview quando só um PR precisar do fluxo de e-mail.

## Produção

O domínio configurado é `uaisobrou.vercel.app`. Na Vercel, o escopo Production usa o Supabase `uaisobrou-producao` e sua chave publicável. O `site_url` do Supabase Auth deve usar o domínio canônico com HTTPS. Cadastre as URLs completas de `/auth/confirmar` e `/auth/recuperar`. Nesta etapa, o SMTP padrão do Supabase atende apenas aos endereços da equipe. Para abrir o cadastro ao público, configure SMTP próprio com remetente verificado e valide o envio para uma caixa externa. [Configuração de SMTP do Supabase](https://supabase.com/docs/guides/auth/auth-smtp) · [URLs de redirecionamento](https://supabase.com/docs/guides/auth/redirect-urls)

O ambiente `production` do GitHub aceita deploys da `main`. Configure os seguintes valores nele.

| Tipo | Nome | Origem |
| --- | --- | --- |
| Variável | `VERCEL_ORG_ID` e `VERCEL_PROJECT_ID` | Equipe e projeto do Uai, Sobrou? na Vercel |
| Variável | `SUPABASE_REF_PRODUCAO` | Referência de `uaisobrou-producao` |
| Variável | `DOMINIO_PRODUCAO` | Host canônico do aplicativo, sem protocolo |
| Secret | `VERCEL_TOKEN` | Token da Vercel com acesso ao projeto |
| Secret | `SUPABASE_DB_URL` | Conexão de `uaisobrou-producao`. Use o Session Pooler na porta 5432 para runners sem IPv6. Codifique caracteres especiais da senha na URL. |

O merge na `main` inicia a publicação. O workflow aplica as migrações pendentes, cria um deploy de Production sem atribuir o domínio, testa as rotas e a configuração do Supabase no candidato e promove o mesmo deploy por ID. O workflow verifica se a revisão ainda está na ponta da `main` antes da migração e da promoção. Use a página da execução para consultar o SHA, os logs de migração, o ID do deploy e o resultado da atribuição do domínio.

## Recuperação de uma publicação

1. Localize a execução e confira seu SHA contra a ponta atual da `main`.

   ```sh
   gh run list --workflow producao.yml --branch main
   gh run view <id-da-execucao> --log
   gh api repos/erickbarrosr/uaisobrou/git/ref/heads/main --jq '.object.sha'
   ```

2. Se a execução falhou antes da promoção, confira o deploy atual na Vercel e o histórico de migrações do Supabase. Corrija a configuração ou o código via PR. Para uma falha transitória já resolvida, reexecute o SHA atual com `gh run rerun <id-da-execucao>`. Migrações aplicadas ficam registradas, e uma execução que já publicou seu SHA encerra com sucesso ao reconhecer o deploy ativo.
3. Se a falha foi percebida após a promoção, confira a compatibilidade do frontend anterior com o esquema aplicado. Aguarde o fim de uma publicação em andamento e restaure o deploy compatível pelo painel da Vercel. Confira o destino do domínio e as rotas de entrada e autenticação.
4. Se o esquema também precisar de correção, prepare uma migração corretiva revisada. Se for necessária restauração do banco, confirme o ponto de recuperação e quais dados recentes serão afetados antes de executar o procedimento no Supabase. Valide a recuperação com os testes SQL, o login e uma operação financeira de teste antes de retomar publicações.
