# Diretrizes do projeto

Estas diretrizes se aplicam a todo o projeto. Use-as ao implementar e revisar mudanças. Atualize este arquivo à medida que a equipe consolidar novas convenções.

## Idioma e nomes no código

- Use português brasileiro (pt-BR) em todos os identificadores definidos pelo projeto, incluindo variáveis, constantes, parâmetros, propriedades de objetos, funções, métodos, classes e tipos.
- Use o vocabulário do produto. Prefira `saldoDisponivel` a `valor` quando a variável representar dinheiro disponível. Dê a funções nomes que descrevam a ação, como `calcularSaldo`, e a valores booleanos nomes que expressem uma condição, como `transacaoConfirmada`.
- Siga a convenção de escrita da linguagem e do projeto. Por exemplo, onde se usa `camelCase` para funções e `PascalCase` para classes, escreva `listarDespesas` e `ContaBancaria`.
- Preserve nomes exigidos pela linguagem, por bibliotecas, frameworks e contratos externos. Se uma API retornar `created_at`, mantenha esse campo no contrato e use um nome como `dataCriacao` no código interno quando houver conversão para o modelo do projeto.

## Simplicidade e legibilidade

- Escreva código que uma pessoa no início da carreira consiga acompanhar. Use a menor quantidade de código que resolva o problema com clareza. Prefira etapas explícitas quando encurtar uma expressão dificultar sua leitura.
- Reaproveite funções, componentes e padrões existentes quando resolverem o mesmo problema. Crie uma abstração quando ela der nome a uma regra relevante ou reduzir repetição sem esconder o fluxo.
- Mantenha cada função focada em uma responsabilidade. Use comentários para explicar o motivo de uma decisão, uma regra de negócio pouco evidente ou uma limitação externa.
- Adicione dependências quando resolverem uma necessidade concreta e simplificarem a manutenção. Evite estruturas criadas para necessidades que ainda não existem.
- Mantenha a mudança focada no que foi pedido. Preserve o comportamento de fluxos que a mudança não precisa afetar.

## Design e experiência de uso

- Ao criar uma tela ou componente, comece pela tarefa da pessoa usuária. Defina o que ela precisa entender primeiro, qual ação deve encontrar e como saberá se a ação funcionou.
- Dê identidade visual à aplicação. Escolha composição, tipografia, cores e espaçamento de acordo com o conteúdo e com o estilo do produto. Evite copiar layouts genéricos ou repetir fórmulas visuais típicas de interfaces geradas por IA. Use cartões, ícones e animações quando ajudarem a organizar informação ou comunicar uma ação.
- Reaproveite os padrões visuais existentes para interações semelhantes. Explore soluções próprias quando o conteúdo pedir outra composição. Em uma visão de despesas, por exemplo, priorize o período, o total e os lançamentos que a pessoa precisa consultar.
- Considere os estados que a interface pode apresentar, como carregamento, lista vazia, erro e sucesso. Escreva textos claros em pt-BR e indique o próximo passo quando a pessoa precisar agir.
- Verifique a adaptação a telas estreitas e largas. Use rótulos claros, contraste legível e foco visível. Garanta que os controles funcionem por teclado e que informações importantes possam ser entendidas sem depender apenas da cor.
- Use skills, plugins e MCPs especializados em UI/UX sempre que ajudarem a pesquisar referências, explorar alternativas ou validar a interface. Instale recursos adequados quando necessário e permitido.

## Antes de concluir uma mudança

- Revise os nomes introduzidos e confirme que seguem o idioma e o vocabulário do projeto.
- Confira se o fluxo principal está fácil de seguir e execute as verificações disponíveis que forem pertinentes à mudança.
- Ao criar ou alterar uma interface, inspecione o resultado renderizado em tamanhos de tela relevantes e exercite a ação principal e os estados afetados.

## Versionamento e commits

- Use a GitHub CLI (`gh`) como interface padrão para operações hospedadas no GitHub, como consultar repositórios, pull requests e verificações, além de abrir e revisar pull requests. Use `git` somente para operações locais que `gh` não oferece, como criar branches, preparar arquivos, criar commits e enviar commits (`git push`).
- Siga o GitHub Flow: crie uma branch para cada mudança, publique-a e abra um pull request para revisão antes de integrar o trabalho.
- Nomeie branches como `<tipo>/<descricao-curta>`; use um tipo Conventional Commits e uma descrição em `kebab-case`, sem acentos ou espaços. Exemplos: `feat/resumo-mensal`, `fix/calculo-saldo` e `docs/fluxo-contribuicao`.
- Não faça commits diretamente na branch `main`. Toda mudança deve chegar à `main` por um pull request com os checks obrigatórios concluídos com sucesso. Enquanto o projeto tiver um único mantenedor, o autor pode integrar o próprio PR sem aprovação de outra pessoa.
- Em cada PR para `main`, incremente o patch da versão de `frontend/package.json` em relação à versão da base atual e sincronize `frontend/package-lock.json`. Execute `npm version patch --no-git-tag-version` em `frontend/` se a versão ainda for igual à da base. Antes de publicar, confira os dois arquivos e valide o incremento com `.github/scripts/validar-versao-pr.mjs`. Se a base avançar, atualize a branch e confira novamente o próximo patch.
- Faça commits atômicos: cada commit deve conter uma mudança pequena, coerente e independente, fácil de revisar e, sempre que possível, funcional por si só.
- Escreva mensagens no formato Conventional Commits: `<tipo>[escopo opcional]: <descrição curta>`.
- Use tipos convencionais como `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `build`, `ci`, `chore` e `perf`. O escopo é opcional; mantenha a descrição curta, no imperativo e sem ponto final.
- O hook `commit-msg` do Husky valida as mensagens com Commitlint. Corrija mensagens rejeitadas, em vez de ignorar o hook.
- Consulte `CONTRIBUTING.md` para exemplos e orientações adicionais sobre commits.
