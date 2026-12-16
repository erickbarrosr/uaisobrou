# Tasks

## 1. Fundação e autenticação

- [x] 1.1 Inicializar Angular e Supabase local, documentar as variáveis públicas e os comandos de desenvolvimento, e verificar instalação, build e inicialização pela documentação.
- [x] 1.2 Criar migrações para perfil, contas, categorias e movimentações, com valores em centavos, vínculos por proprietário, restrições e privilégios. Verificar migração limpa e rejeição de referências cruzadas e acessos sem sessão.
- [x] 1.3 Integrar cadastro, confirmação por e-mail, login, recuperação e logout. Verificar links válidos, expirados e reutilizados, tratamento de credenciais inválidas e ausência de dados privados após saída ou expiração.
- [x] 1.4 Inicializar perfil e as nove categorias padrão. Verificar que os nomes, tipos e data de criação estão disponíveis no primeiro acesso e que repetir a inicialização não duplica registros.

## 2. Contas e categorias

- [x] 2.1 Implementar cadastro, listagem, edição, exclusão elegível, arquivamento e reativação de contas, com os quatro tipos e posição inicial. Verificar conta sem histórico, cartão com dívida inicial e conta arquivada preservada no histórico.
- [x] 2.2 Implementar os fluxos de categorias personalizadas e padrão, com normalização do nome, bloqueio de alterações incompatíveis e reativação. Verificar nome repetido, categoria vinculada e presença de categoria arquivada nos filtros.
- [x] 2.3 Aplicar e testar autorização nas operações de contas e categorias. Com dois usuários, verificar que leitura, alteração, arquivamento e vínculos externos ao proprietário são rejeitados.

## 3. Transações e pagamentos

- [x] 3.1 Implementar as operações de criar, editar, excluir e consultar receitas, despesas e compras no cartão. Verificar categoria incompatível, valor inválido, data futura, atualização de saldo após edição e exclusão, e a restrição de tipo da conta quando houver histórico.
- [x] 3.2 Implementar criação, alteração e exclusão de pagamento de cartão em uma única transação de banco. Verificar pagamento parcial e total, valor superior à dívida, pagamentos concorrentes, correções retroativas, compra e pagamento no mesmo dia, e saldos de contas arquivadas.
- [x] 3.3 Aplicar idempotência à criação por identificador de solicitação. Verificar duplo envio, perda da confirmação, reenvio após exclusão e lançamentos legítimos idênticos com identificadores distintos.
- [x] 3.4 Criar a busca por descrição e a listagem paginada com filtros combináveis de período, categoria, conta e tipo. Verificar ordenação estável, histórico isolado e o mesmo pagamento encontrado tanto pela origem quanto pelo cartão.
- [x] 3.5 Construir o formulário rápido, a edição, a confirmação de exclusão e o fluxo de pagamento. Verificar no celular um registro em até três acionamentos além de digitar o valor, o primeiro uso sem conta, a confirmação e a tentativa após erro com os campos preservados.

## 4. Dashboard, relatórios e navegação

- [x] 4.1 Construir o dashboard com saldo total, receitas e despesas do mês, gastos por categoria e movimentações recentes. Verificar posição inicial, compra em cartão e resumo sem movimentações.
- [x] 4.2 Construir relatórios de gastos por categoria em valores e percentuais, evolução mensal e comparação entre meses. Verificar mês vazio, base zero, consistência com o dashboard e valores disponíveis em texto.
- [x] 4.3 Integrar as seis áreas privadas com navegação responsiva, acesso ao registro rápido e Configurações com perfil e logout. Inspecionar a interface renderizada a 360 px e 1280 px, percorrer o fluxo principal por teclado e verificar foco, contraste e feedback.

## 5. Verificação integrada

- [x] 5.1 Executar ponta a ponta o cenário com R$ 1.000 de saldo inicial, compra de R$ 120 em março, pagamento parcial de R$ 50 e quitação de R$ 70 em abril. Verificar R$ 880 de saldo total ao longo dos pagamentos, R$ 120 de despesas em março, nenhum gasto referente à compra em abril e dívida final zerada.
- [x] 5.2 Exercitar em homologação cadastro, recuperação e histórico com dois usuários. Verificar acesso isolado a listas e agregados, rotas protegidas e compatibilidade do frontend publicado com as migrações e a sessão do ambiente.
