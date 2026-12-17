# Tarefas

## 1. CI e proteção da main

- [x] 1.1 Criar o workflow de PR para a `main`, com Node.js 26, `npm ci`, build e testes Angular em `frontend/`. Verificar os resultados do build e dos testes em um PR.
- [x] 1.2 Adicionar um job que inicie o Supabase local com Docker no runner, aplique as migrações e execute os testes pgTAP. Confirmar que o job recria o esquema a partir do Git, passa sem credenciais remotas e falha se uma asserção falhar.
- [ ] 1.3 Confirmar que há um revisor elegível e proteger a `main` via `gh` após os checks terem sido publicados. Verificar que push direto, ausência de aprovação e check com falha bloqueiam o merge e atualizar `CONTRIBUTING.md` com o fluxo.

## 2. Homologação e Preview

- [x] 2.1 Comparar as nove migrações locais com o esquema e o histórico de `uaisobrou-homologacao`. Registrar o mapeamento e o resultado da comparação de funções, políticas, permissões e dados iniciais.
- [x] 2.2 Reconciliar o histórico da homologação conforme o resultado da comparação. Confirmar que a lista de migrações remotas está alinhada ao Git, que o plano de aplicação não reaplica migrações antigas e que os dados de teste foram preservados.
- [ ] 2.3 Configurar os valores públicos de Preview e a lista de callbacks no Supabase de homologação. Fazer o build hospedado rejeitar configuração ausente ou local e verificar a falha com variáveis inválidas. Confirmar em um PR o link para a revisão, os callbacks de autenticação e uma operação de teste persistida na homologação. Documentar o uso do banco compartilhado para quem abre PRs com migrações.

## 3. Banco e autenticação de produção

- [ ] 3.1 Provisionar ou identificar o Supabase dedicado a Production e preparar as variáveis públicas da Vercel e as credenciais do ambiente `production` no GitHub. Confirmar em inspeção que Preview e Production apontam para projetos diferentes e que as credenciais operacionais estão disponíveis somente ao fluxo de produção.
- [ ] 3.2 Validar o domínio canônico e configurar `site_url`, URLs exatas de confirmação e recuperação e SMTP com remetente verificado. Conferir a lista de redirecionamentos e testar o envio do Supabase para uma caixa externa à equipe. Documentar a configuração necessária sem registrar credenciais.

## 4. Publicação e recuperação

- [x] 4.1 Implementar o workflow de `push` da `main` com serialização, verificação de SHA e aplicação somente das migrações pendentes. Exercitar uma repetição e uma falha controlada em ambiente isolado para verificar o histórico e a interrupção antes da promoção.
- [ ] 4.2 Preparar o deploy de Production sem atribuir o domínio, validar o candidato e promover seu ID somente após sucesso. Desativar o deploy Git automático da `main` no mesmo corte, preservando os Previews. Verificar que uma execução superada é ignorada e que a atribuição do domínio ocorre uma única vez no fluxo de sucesso.
- [ ] 4.3 Documentar como localizar commit, migrações e deploy da publicação, reexecutar a ponta da `main` e recuperar frontend e banco. Validar o procedimento de recuperação em um ensaio sem alterar o domínio de produção.

## 5. Verificação integrada

- [ ] 5.1 Acompanhar um PR de ponta a ponta. Confirmar checks obrigatórios e aprovação, Preview com dados isolados e, após o merge, correspondência entre SHA na `main`, histórico de migrações e deploy no domínio de produção. Testar confirmação de cadastro, login e recuperação de senha no domínio publicado.

## Registro da reconciliação de homologação

O SQL armazenado nas nove entradas remotas coincide com os arquivos do Git após normalizar as quebras de linha. A comparação do catálogo local com o remoto confirmou cinco relações, 33 colunas, 28 restrições, 15 índices, 27 funções, quatro políticas RLS e o trigger de inicialização de usuários. As assinaturas incluem as definições e permissões das relações e funções. A inicialização usa a mesma função e trigger nos dois bancos, cobertos pelos testes pgTAP locais.

| Versão antiga em homologação | Versão do Git |
| --- | --- |
| `20261216224251` | `20261216155824` |
| `20261216224256` | `20261216163006` |
| `20261216224319` | `20261216163503` |
| `20261216224331` | `20261216164500` |
| `20261216224348` | `20261216165500` |
| `20261216224416` | `20261216170500` |
| `20261216224421` | `20261216173000` |
| `20261216224427` | `20261216174500` |
| `20261216224431` | `20261216180000` |

Uma atualização atômica alterou apenas a coluna `version` das entradas correspondentes em `supabase_migrations.schema_migrations`, preservando o SQL registrado e os dados de teste. A comparação após a atualização confirmou que as nove versões e nomes coincidem com o Git, sem entradas extras ou migrações antigas pendentes.
