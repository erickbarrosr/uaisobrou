# Design

## Context

O repositório tem as convenções de contribuição e um OpenSpec sem capacidades anteriores. A primeira entrega define o frontend, as migrações e as regras de acesso. A motivação está em [proposal.md](proposal.md).

## Goals / Non-Goals

**Objetivos**

- Manter uma origem comum para histórico, saldos por conta e agregados mensais.
- Autorizar e validar o dado no banco, com gravação atômica, repetição segura e testes de isolamento.
- Permitir evolução por área funcional e oferecer um fluxo de registro curto em telas estreitas.

**Limites**

- O cartão tem saldo devedor aberto. Fechamento de fatura e parcelamento são entregas futuras.
- O modelo da primeira versão usa BRL e datas de movimentação até hoje. Ajustes de fuso por perfil, integrações e regras de cobrança podem evoluir em mudanças próprias.

## Decisions

### Aplicação Angular e serviços gerenciados

Uma aplicação Angular com rotas privadas por área consome Supabase Auth e a API REST do Supabase. O SDK concentra sessão e chamadas autenticadas. Serviços Angular por área adaptam os contratos de dados ao vocabulário da interface e concentram o tratamento de falhas. Foi considerada uma API própria. A Data API já oferece o transporte necessário e permite manter a autorização e as regras transacionais no PostgreSQL.

O Supabase Auth guarda a identidade, o e-mail, a data de criação e o hash da senha. Um perfil vinculado ao identificador de Auth guarda o nome. Cadastro e recuperação usam links com redirecionamentos autorizados por ambiente. Um fluxo transacional inicializa o perfil e as categorias padrão de forma idempotente antes do primeiro acesso privado. Sair limpa o estado financeiro da interface e termina a renovação da sessão atual. As rotas privadas aguardam a restauração da sessão antes de mostrar dados.

### Um registro para cada movimentação

O modelo tem perfis, contas, categorias e movimentações. Cada entidade financeira tem um proprietário. Contas registram nome, tipo, saldo inicial, data de criação e estado de arquivamento. Categorias registram nome, tipo e estado de arquivamento. Referências compostas com o proprietário garantem vínculos dentro da mesma identidade. O tipo de uma conta com histórico ou saldo inicial incompatível fica protegido contra mudanças que reinterpretariam valores anteriores.

Movimentações têm tipo, valor, data civil, data de criação, conta, categoria quando aplicável e descrição opcional. O pagamento tem tipo próprio e guarda conta de origem e cartão de destino no mesmo registro. Receita e despesa exigem categoria do tipo correspondente. A compra usa a conta do cartão e a categoria de despesa. O pagamento usa as duas contas e não tem categoria.

| Evento | Conta com dinheiro | Dívida do cartão | Agregados mensais |
| --- | --- | --- | --- |
| Receita | Aumenta | | Receita |
| Despesa em conta | Diminui | | Despesa |
| Compra no cartão | | Aumenta | Despesa na data da compra |
| Pagamento do cartão | Diminui na origem | Diminui no destino | Histórico de movimentações |
| Saldo de abertura | Define saldo inicial quando aplicável | Define dívida inicial quando aplicável | Saldo disponível para consulta |

Saldo total é a soma dos saldos das contas com dinheiro menos a soma das dívidas abertas. Uma compra de R$ 120 reduz esse total imediatamente. O pagamento de R$ 120 reduz o dinheiro e a dívida pelo mesmo valor. Foi considerado armazenar dois lançamentos para cada pagamento. Um registro com os dois vínculos torna a alteração e a exclusão atômicas e simplifica o histórico.

### Validação e consistência no PostgreSQL

Guardar valores em centavos inteiros com limites explícitos para entrada e interoperabilidade. Representar a data de movimentação como data civil. Adotar `America/Sao_Paulo` como referência inicial de hoje na interface e no backend. O mês contábil vem da data da movimentação. O saldo inicial representa uma posição de abertura anterior ao histórico registrado. O valor de abertura do cartão é apresentado como dívida inicial.

Usar RLS por proprietário em todas as tabelas privadas e manter as tabelas de base fora dos esquemas expostos pela API. Autorizar consultas e agregações sob a identidade da sessão. Encaminhar alterações de domínio por funções com permissões mínimas e caminhos de resolução fixos, sem gravação direta pelo navegador. O servidor deriva o proprietário da sessão. O cliente usa apenas a chave pública. Manter privilégios de funções restritos aos papéis necessários e verificar o isolamento das agregações com dois usuários.

Serializar alterações financeiras conflitantes por usuário na mesma transação, incluindo alterações de saldo inicial, criação de pagamentos e arquivamento. Validar a dívida acumulada do cartão por dia até hoje nas datas afetadas. Compras e pagamentos na mesma data compõem o saldo desse dia. Uma correção que deixaria crédito indevido em alguma data falha por inteiro. Contas com histórico podem ser arquivadas com saldo zerado e reativadas antes de novas movimentações. Se uma correção afetar uma conta arquivada, sua posição final precisa continuar zerada.

O cliente gera um identificador de solicitação ao salvar e conserva esse identificador nas tentativas da mesma operação. O backend registra o resultado da criação por usuário e identificador de forma transacional. A repetição com os mesmos dados recupera o resultado. A reutilização do identificador para dados diferentes retorna conflito. Um registro de idempotência separado protege contra a repetição tardia de um lançamento já excluído. Comparar campos de negócio seria insuficiente, pois duas compras iguais podem ser legítimas.

### Consultas e interação mobile-first

Calcular saldos e agregados no servidor a partir dos mesmos lançamentos, com consultas indexadas por proprietário e data e paginação estável do histórico. Calcular gastos por categoria, série mensal e comparação sob as mesmas regras de classificação. A lista recente inclui pagamentos com rótulo próprio. Usar cards curtos, gráficos com rótulos e acesso aos valores em texto, com uma identidade visual própria em pt-BR.

Na tela estreita, manter o acesso ao registro rápido junto ao resumo. Usar entrada monetária que abra o teclado numérico, categorias acionáveis diretamente, data de hoje e última conta elegível. Na ausência de preferência, escolher uma conta elegível de forma determinística. O retorno do formulário preserva os dados após falha, restaura o foco ao fechar e atualiza os dados após confirmação. O pagamento tem entrada própria a partir do cartão e da lista de movimentações.

## Risks / Trade-offs

- Pagamentos simultâneos ou correções retroativas podem invalidar a dívida em datas posteriores. A serialização e a validação por data cobrem os dois casos.
- Agregados calculados a partir do histórico exigem índices e paginação conforme o volume aumenta. Verificar o plano de consultas com volume representativo antes da entrega.
- E-mails de confirmação e recuperação dependem dos redirecionamentos e do provedor configurado. Exercitar os links completos no ambiente de homologação.
- A meta de três acionamentos depende de haver uma conta ativa e de as categorias permitirem seleção direta. Validar o formulário renderizado no celular, inclusive com categorias personalizadas.

## Migration Plan

1. Criar o frontend e validar as migrações em Supabase local com dados de teste, incluindo dois usuários, contas abertas e cartões com pagamentos em meses diferentes.
2. Aplicar as migrações em homologação, configurar os redirecionamentos de autenticação e testar os fluxos com a chave pública e a sessão de usuário.
3. Publicar o frontend após validar o mesmo contrato em homologação. Se a publicação do frontend falhar, retirar a versão publicada preservando dados e migrações aplicadas. Corrigir o esquema com uma migração subsequente quando já houver dados.
