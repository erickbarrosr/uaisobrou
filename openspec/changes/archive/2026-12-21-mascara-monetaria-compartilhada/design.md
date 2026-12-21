# Design

## Context

Contas e Transações usam formulários reativos do Angular com campos de texto, teclado decimal e prefixo R$. Cada componente tem seu próprio conversor. As funções de criação e edição do Supabase já recebem valores inteiros em centavos. A regra de dívida disponível para pagamentos também já é aplicada no servidor.

## Goals / Non-Goals

O campo deve aplicar a mesma interpretação aos dois formulários e disponibilizar um valor inteiro para o envio. A revisão de lançamentos gravados anteriormente e a alteração dos contratos das RPCs ficam fora do escopo.

## Decisions

### Integrar a entrada aos formulários reativos

Usar um campo compartilhado integrado por `ControlValueAccessor`. O campo formata o texto enquanto a pessoa digita e comunica ao formulário os centavos validados. O adaptador também aplica a formatação quando o formulário carrega um registro, cancela a edição ou volta ao estado inicial. Manter os rótulos associados ao input, o teclado decimal e o prefixo R$ visível.

Formatar a cada edição, com o cursor no fim ao entrar ou clicar no campo. Preservar a navegação por teclado e ajustar a posição do cursor quando separadores são acrescentados ou removidos.

### Interpretar dígitos como centavos

Interpretar os dígitos como um inteiro de centavos e apresentar sempre duas casas decimais. Por exemplo, `1` corresponde a R$ 0,01 e `123456` a R$ 1.234,56. A colagem de `R$ 1.234,56` produz o mesmo valor. Verificar que o resultado é inteiro seguro e respeita o limite de 99.999.999.999 centavos. Se o limite for excedido, manter a entrada para correção e impedir o envio.

### Manter a validação perto do valor

O campo diferencia entrada vazia de entrada inválida para exibir a mensagem adequada. Os formulários aplicam os mínimos de zero centavos para saldo ou dívida inicial e um centavo para movimentações. O estado inicial continua sendo zero explícito para Contas e vazio para Transações. O pagamento continua sujeito à validação de dívida na data pela RPC.

## Risks / Trade-offs

- Envio sem perda de foco → aplicar a mesma validação e formatação antes da chamada ao serviço, sem reutilizar o último valor válido quando o texto atual é inválido.
- Edição de valor existente → carregar os centavos diretamente no controle e verificar que salvar sem mudar o campo envia o mesmo inteiro.
- Erros em tela estreita → associar a mensagem ao campo e verificar correção por teclado, colagem e visibilidade do erro junto ao input.

## Migration Plan

Publicar a versão atualizada do frontend. A reversão pode ser feita pelo deploy da versão anterior do frontend, pois as RPCs e o armazenamento em centavos já dão suporte aos dois formatos de formulário.
