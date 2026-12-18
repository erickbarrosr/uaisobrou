# Entrega do Uai, Sobrou?

## Preview e CI

O GitHub Actions executa build e testes do Angular e recria o Supabase em um runner descartável para executar pgTAP. A Vercel publica a branch de trabalho em Preview e disponibiliza o link no PR. Use o Supabase `uaisobrou-homologacao` e dados de teste. Mudanças de banco em PRs usam primeiro o Supabase local e o CI. Combine com a equipe antes de aplicar no banco compartilhado uma migração que afete outros Previews.

Em cada PR para a `main`, suba um patch sobre a versão da base atual. Se o PR ainda tem a mesma versão da base, execute o comando abaixo em `frontend/`.

```sh
npm version patch --no-git-tag-version
```

Inclua `frontend/package.json` e `frontend/package-lock.json` no próprio PR. Se outro PR entrar primeiro, atualize sua branch e confira se os dois arquivos registram exatamente o próximo patch da nova base. O check **Build e testes do frontend** valida a versão antes de executar `npm ci`.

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

O merge na `main` inicia a publicação. O workflow consulta o domínio e conclui qualquer tag pendente da publicação ativa antes de aplicar as migrações da próxima revisão. Se a tag pendente continuar falhando, o domínio permanece na mesma revisão.

O workflow cria um deploy de Production sem atribuir o domínio, testa as rotas e a configuração do Supabase no candidato e promove o mesmo deploy por ID. A revisão precisa estar na ponta da `main` antes da migração e da promoção. Só depois de confirmar que o domínio aponta para o candidato pronto, com o SHA e a versão esperados, o workflow registra `v<versão>` no commit publicado e cria uma Release pública com notas automáticas. A página da execução mostra a versão, o SHA, o ID do deploy, o resultado da tag e o link da Release. Uma revisão superada antes da promoção pode deixar uma lacuna na sequência de tags.

## Recuperação de uma publicação

1. Localize a execução e confira seu SHA contra a ponta atual da `main`.

   ```sh
   gh run list --workflow producao.yml --branch main
   gh run view <id-da-execucao> --log
   gh api repos/erickbarrosr/uaisobrou/git/ref/heads/main --jq '.object.sha'
   ```

2. Se a execução falhou antes da promoção, confira o deploy atual na Vercel e o histórico de migrações do Supabase. Corrija a configuração ou o código via PR. Para uma falha transitória já resolvida, reexecute a execução do SHA atual com `gh run rerun <id-da-execucao>`. As migrações já aplicadas ficam registradas.
3. Se o deploy está no domínio e apenas a tag falhou, use `gh run rerun <id-da-execucao>` na execução que publicou aquele deploy, mesmo se a `main` já avançou. A reexecução completa a tag para o mesmo SHA, sem novo incremento, migração, build ou promoção. Se a tag apontar para outro commit, use o SHA, a versão e o ID do deploy nos logs para investigar o conflito. A referência existente é preservada.
4. Se o deploy e a tag foram confirmados, mas a Release está pendente, reexecute a execução original com `gh run rerun <id-da-execucao>`. O caminho de recuperação cria ou encontra a Release da mesma tag e informa seu link, mesmo se o domínio já avançou. Se a execução já não estiver disponível, publique-a manualmente com `gh release create v<versão> --verify-tag --generate-notes` após conferir que `gh api repos/erickbarrosr/uaisobrou/git/ref/tags/v<versão> --jq '.object.sha'` coincide com o SHA do deploy. Não edite uma Release já publicada pela recuperação.
5. Se precisar restaurar um deploy, confira a compatibilidade do frontend anterior com o esquema aplicado. Aguarde o fim de uma publicação em andamento e conclua qualquer tag pendente antes de uma troca planejada. Em uma restauração emergencial, registre o SHA, a versão e o ID do deploy que está saindo do domínio. Restaure o deploy compatível pela Vercel e confira o destino do domínio e as rotas de entrada e autenticação.
6. Se o esquema também precisar de correção, prepare uma migração corretiva revisada. Se for necessária restauração do banco, confirme o ponto de recuperação e quais dados recentes serão afetados antes de executar o procedimento no Supabase. Valide a recuperação com os testes SQL, o login e uma operação financeira de teste antes de retomar publicações.
