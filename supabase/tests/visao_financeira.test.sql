begin;

create extension if not exists pgtap with schema extensions;
select plan(16);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  'f0000000-0000-4000-8000-00000000000f', null, 'authenticated', 'authenticated',
  'visao@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa da visão"}', now(), now()
);
select set_config('request.jwt.claim.sub', 'f0000000-0000-4000-8000-00000000000f', true);

select lives_ok($$select public.criar_conta('Conta corrente', 'conta_corrente', 100000)$$,
  'a conta com saldo inicial é preparada para o resumo');
select lives_ok($$select public.criar_conta('Cartão principal', 'cartao_credito', 0)$$,
  'o cartão é preparado para contabilizar a compra');
select lives_ok($$select public.criar_movimentacao(
  'f1000000-0000-4000-8000-000000000004', 'despesa', 2500, '2026-02-12',
  (select id from private.contas_financeiras where proprietario_id = auth.uid() and tipo = 'conta_corrente'),
  (select id from private.categorias where proprietario_id = auth.uid() and nome = 'Alimentação'), 'Despesa anterior')$$,
  'uma despesa anterior prepara a evolução mensal');
select lives_ok($$select public.criar_movimentacao(
  'f1000000-0000-4000-8000-000000000005', 'receita', 2500, '2026-02-12',
  (select id from private.contas_financeiras where proprietario_id = auth.uid() and tipo = 'conta_corrente'),
  (select id from private.categorias where proprietario_id = auth.uid() and nome = 'Salário'), 'Entrada anterior')$$,
  'a entrada de fevereiro mantém o saldo total do cenário');
select is((public.obter_visao_financeira('2026-03-01', '2026-03-31')->>'saldo_total_centavos')::bigint, 100000::bigint,
  'o resumo sem movimentações preserva o saldo inicial');

select lives_ok($$select public.criar_movimentacao(
  'f1000000-0000-4000-8000-000000000001', 'compra_cartao', 12000, '2026-03-15',
  (select id from private.contas_financeiras where proprietario_id = auth.uid() and tipo = 'cartao_credito'),
  (select id from private.categorias where proprietario_id = auth.uid() and nome = 'Alimentação'), 'Compra de março')$$,
  'a compra é registrada no mês em que aconteceu');
select lives_ok($$select public.criar_pagamento_cartao(
  'f1000000-0000-4000-8000-000000000002', 5000, '2026-04-10',
  (select id from private.contas_financeiras where proprietario_id = auth.uid() and tipo = 'conta_corrente'),
  (select id from private.contas_financeiras where proprietario_id = auth.uid() and tipo = 'cartao_credito'), 'Pagamento parcial')$$,
  'o pagamento parcial ocorre no mês seguinte');
select is((public.obter_visao_financeira('2026-04-01', '2026-04-30')->>'saldo_total_centavos')::bigint, 88000::bigint,
  'o saldo total continua em R$ 880 após o pagamento parcial');
select lives_ok($$select public.criar_pagamento_cartao(
  'f1000000-0000-4000-8000-000000000003', 7000, '2026-04-20',
  (select id from private.contas_financeiras where proprietario_id = auth.uid() and tipo = 'conta_corrente'),
  (select id from private.contas_financeiras where proprietario_id = auth.uid() and tipo = 'cartao_credito'), 'Quitação')$$,
  'a dívida restante é quitada em abril');

select is((public.obter_visao_financeira('2026-03-01', '2026-03-31')->>'saldo_total_centavos')::bigint, 88000::bigint,
  'a compra reduz o saldo total para R$ 880');
select is((public.obter_visao_financeira('2026-03-01', '2026-03-31')->>'despesas_mes_centavos')::bigint, 12000::bigint,
  'março contabiliza a compra de R$ 120 como despesa');
select is((public.obter_visao_financeira('2026-04-01', '2026-04-30')->>'despesas_mes_centavos')::bigint, 0::bigint,
  'abril não duplica a compra como despesa');
select is((public.obter_visao_financeira('2026-04-01', '2026-04-30')->>'saldo_total_centavos')::bigint, 88000::bigint,
  'os pagamentos não alteram o saldo total combinado');
select is((select saldo_atual_centavos from public.listar_contas() where tipo = 'cartao_credito'), 0::bigint,
  'a dívida do cartão fica zerada após a quitação');
select is((
  select (mes->>'despesas_centavos')::bigint
  from jsonb_array_elements(public.obter_visao_financeira('2026-03-01', '2026-03-31')->'serie_mensal') as mes
  where mes->>'mes' = '2026-02-01'
), 2500::bigint, 'a evolução inclui valores dos meses anteriores ao mês de referência');
select is((
  select (categoria->>'valor_centavos')::bigint
  from jsonb_array_elements(public.obter_visao_financeira('2026-03-01', '2026-03-31', 6, 6, '2026-03-01')->'gastos_por_categoria') as categoria
  where categoria->>'nome' = 'Alimentação'
), 12000::bigint, 'o detalhamento por categoria corresponde ao mês selecionado');

select * from finish();
rollback;
