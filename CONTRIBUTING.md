# Contribuindo

## Fluxo de trabalho

O projeto segue o GitHub Flow e usa a GitHub CLI (`gh`) como interface padrão para operações hospedadas no GitHub, como consultar repositórios, pull requests e verificações, além de abrir e revisar pull requests. Use `git` somente para operações que `gh` não oferece, como criar branches, preparar arquivos, criar commits e enviar commits (`git push`).

Crie uma branch para cada mudança, publique a branch e abra um pull request para revisão antes de integrar o trabalho. Commits diretamente na `main` são proibidos; toda mudança deve chegar à `main` por um pull request com os checks obrigatórios concluídos com sucesso. Enquanto o projeto tiver um único mantenedor, o autor pode integrar o próprio PR sem aprovação de outra pessoa.

Nos PRs para a `main`, acompanhe `Build e testes do frontend` e `Migrações e testes do banco` no GitHub. Abra o link de Preview da Vercel para verificar a mudança integrada ao Supabase de homologação, usando contas e dados de teste. Quando um PR alterar o banco, exercite as migrações no Supabase local e coordene com a equipe qualquer atualização no banco compartilhado. Consulte o [guia de entrega](docs/entrega.md).

Use o formato `<tipo>/<descricao-curta>` para nomes de branch. Escolha um tipo Conventional Commits e escreva a descrição em `kebab-case`, sem acentos ou espaços.

```text
feat/resumo-mensal
fix/calculo-saldo
docs/fluxo-contribuicao
```

## Commits

Cada commit deve representar uma mudança pequena, coerente e independente. Evite misturar correções, funcionalidades e formatação sem relação; mantenha cada commit revisável e, sempre que possível, funcional por si só.

As mensagens seguem Conventional Commits:

```text
<tipo>[escopo opcional]: <descrição curta>
```

Exemplos:

```text
feat: adicionar resumo mensal
fix(transacoes): corrigir cálculo do saldo
docs: explicar como executar o projeto
```

Tipos comuns: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `build`, `ci`, `chore` e `perf`. O escopo é opcional. Escreva a descrição de forma curta e no imperativo, sem ponto final.

O hook `commit-msg` valida automaticamente o formato antes de concluir cada commit.

Execute `npm install` em `frontend/` para instalar as dependências e ativar o hook. Para registrar novamente o hook em um clone com as dependências instaladas, execute `npm run prepare` em `frontend/`.
