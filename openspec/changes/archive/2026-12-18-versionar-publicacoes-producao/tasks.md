# Tarefas

## 1. Versão no pull request

- [x] 1.1 Adicionar ao CI uma checagem que compara a versão do PR com o manifesto no commit base e confere o patch e os campos de versão do lockfile. Verificar patch válido, versão inalterada, salto de patch, alteração de major ou minor e lockfile ausente ou divergente.
- [x] 1.2 Tornar a checagem obrigatória pela proteção da `main` ou incorporá-la a um check já obrigatório. Confirmar que PRs com a base desatualizada ou com patch inválido ficam impedidos de mesclar.
- [x] 1.3 Aplicar o primeiro incremento no PR de implementação e documentar o comando em `docs/entrega.md`. Conferir que o manifesto e o lockfile têm a mesma versão, que a árvore de dependências é preservada e que `npm ci` continua funcionando.

## 2. Registro da publicação

- [x] 2.1 Incluir a versão do manifesto nos metadados do candidato e conferir projeto, ambiente, estado, ID, SHA e versão ao confirmar a promoção. Verificar que confirmação ausente ou divergente encerra a execução antes de tentar criar a tag.
- [x] 2.2 Criar a tag via API do GitHub no SHA confirmado, com escrita de conteúdo limitada ao job de produção. Verificar tag ausente, tag existente no mesmo SHA, criação gravada com resposta perdida e conflito com outro SHA.

## 3. Recuperação da tag

- [x] 3.1 Mover a consulta do domínio para antes da checagem de SHA desatualizado e da preparação das ferramentas de publicação. Simular uma falha na criação da tag após a promoção e verificar que a reexecução registra a mesma tag sem instalar ferramentas de deploy, executar migrações, gerar build ou promover de novo, inclusive se a `main` já avançou.
- [x] 3.2 Reconciliar a tag da publicação ativa antes de iniciar a próxima em uma execução elegível. Verificar tag pendente resolvida, erro persistente que preserva o domínio, deploy anterior à adoção e revisão antiga superada.
- [x] 3.3 Atualizar `docs/entrega.md` com a confirmação da publicação e a recuperação da tag. Conferir que o guia identifica a execução a repetir e os registros de versão, SHA e ID do deploy necessários para investigar conflitos ou uma troca manual do domínio.
