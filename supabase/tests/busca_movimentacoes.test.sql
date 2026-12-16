begin;

create extension if not exists pgtap with schema extensions;

select plan(23);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  'd0000000-0000-4000-8000-00000000000d', null, 'authenticated', 'authenticated',
  'busca@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa da busca"}', now(), now()
);

do $$ begin
  perform set_config('request.jwt.claim.sub', 'd0000000-0000-4000-8000-00000000000d', true);
end $$;

select lives_ok(
  $$select set_config('teste.conta', public.criar_conta('Conta corrente', 'conta_corrente', 50000)::text, true)$$,
  'é possível criar conta para os filtros'
);
select lives_ok(
  $$select set_config('teste.cartao', public.criar_conta('Cartão', 'cartao_credito', 0)::text, true)$$,
  'é possível criar cartão para os filtros'
);
select lives_ok(
  $$select public.criar_movimentacao('d1000000-0000-4000-8000-000000000010', 'receita', 10000,
    current_date - 50, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Salário'),
    'Salário de maio')$$,
  'é possível registrar receita para busca'
);
select lives_ok(
  $$select public.criar_movimentacao('d1000000-0000-4000-8000-000000000011', 'despesa', 4000,
    current_date - 40, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Alimentação'),
    'Supermercado mercado')$$,
  'é possível registrar despesa para busca'
);
select lives_ok(
  $$select public.criar_movimentacao('d1000000-0000-4000-8000-000000000012', 'compra_cartao', 10000,
    current_date - 35, current_setting('teste.cartao')::uuid,
    (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Alimentação'),
    'Compra mercado')$$,
  'é possível registrar compra no cartão para busca'
);
select lives_ok(
  $$select public.criar_pagamento_cartao('d1000000-0000-4000-8000-000000000013', 2000,
    current_date - 34, current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid,
    'Pagamento mercado')$$,
  'é possível registrar pagamento para busca por conta'
);
select lives_ok(
  $$select public.criar_movimentacao('d1000000-0000-4000-8000-000000000014', 'despesa', 1000,
    current_date - 10, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Moradia'),
    'Conta de luz')$$,
  'é possível registrar lançamento recente para ordenar a busca'
);

insert into private.movimentacoes (
  id, proprietario_id, tipo, valor_centavos, data_movimentacao, conta_id, categoria_id, descricao, data_criacao
)
values
  ('d1000000-0000-4000-8000-000000000021', 'd0000000-0000-4000-8000-00000000000d', 'despesa', 100,
    current_date - 5, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Moradia'),
    'Teste estável A', current_timestamp),
  ('d1000000-0000-4000-8000-000000000022', 'd0000000-0000-4000-8000-00000000000d', 'despesa', 100,
    current_date - 5, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Moradia'),
    'Teste estável B', current_timestamp);

select is((select count(*)::integer from public.buscar_movimentacoes(limite_resultados => 100)), 7,
  'a busca lista o histórico do proprietário');
select is((select descricao from public.buscar_movimentacoes(limite_resultados => 1)), 'Teste estável B',
  'a busca ordena por data e desempata de forma estável pelo identificador');
select is((select count(*)::integer from public.buscar_movimentacoes(
    inicio_periodo => current_date - 40, fim_periodo => current_date - 35,
    tipo_filtro => 'despesa', limite_resultados => 100)), 2,
  'período e tipo podem ser combinados, incluindo compra no cartão como despesa');
select is((select count(*)::integer from public.buscar_movimentacoes(
    identificador_categoria => (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Alimentação'),
    limite_resultados => 100)), 2,
  'o filtro de categoria reúne os lançamentos vinculados');
select is((select count(*)::integer from public.buscar_movimentacoes(
    identificador_conta => current_setting('teste.cartao')::uuid, limite_resultados => 100)), 2,
  'o filtro de cartão encontra a compra e o pagamento');
select is((select count(*)::integer from public.buscar_movimentacoes(
    identificador_conta => current_setting('teste.conta')::uuid, limite_resultados => 100)), 6,
  'o filtro da conta de origem encontra também o pagamento sem duplicá-lo');
select is((select count(*)::integer from public.buscar_movimentacoes(
    tipo_filtro => 'pagamento_cartao', limite_resultados => 100)), 1,
  'pagamentos podem ser filtrados separadamente');
select is((select count(*)::integer from public.buscar_movimentacoes(
    identificador_categoria => (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Alimentação'),
    identificador_conta => current_setting('teste.cartao')::uuid, tipo_filtro => 'despesa',
    termo_busca => 'mercado', limite_resultados => 100)), 1,
  'busca parcial por descrição combina categoria, cartão e tipo');
select is((select count(*)::integer from public.buscar_movimentacoes(limite_resultados => 2, deslocamento_resultados => 0)), 2,
  'a primeira página respeita o limite solicitado');
select is((select count(*)::integer from public.buscar_movimentacoes(limite_resultados => 2, deslocamento_resultados => 2)), 2,
  'a página seguinte não repete nem pula o limite anterior');
select is((select string_agg(id::text, ',' order by id desc)
  from public.buscar_movimentacoes(limite_resultados => 2)
  where data_movimentacao = current_date - 5),
  'd1000000-0000-4000-8000-000000000022,d1000000-0000-4000-8000-000000000021',
  'identificadores dão ordenação estável quando data e instante coincidem');
select is(public.remover_categoria(
    (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Alimentação')
  ), 'arquivada', 'categoria usada é arquivada sem perder seu vínculo');
select is((select count(*)::integer from public.buscar_movimentacoes(
    identificador_categoria => (select id from private.categorias where proprietario_id = 'd0000000-0000-4000-8000-00000000000d' and nome = 'Alimentação'),
    limite_resultados => 100)), 2,
  'categorias arquivadas continuam disponíveis para filtrar o histórico');
select throws_ok($$select * from public.buscar_movimentacoes(tipo_filtro => 'invalido')$$,
  '22023', null, 'tipo de filtro inválido é rejeitado');
select throws_ok($$select * from public.buscar_movimentacoes(limite_resultados => 0)$$,
  '22023', null, 'limite inválido de página é rejeitado');
select throws_ok($$select * from public.buscar_movimentacoes(
  inicio_periodo => current_date, fim_periodo => current_date - 1)$$,
  '22023', null, 'intervalo de datas invertido é rejeitado');

select * from finish();
rollback;
