begin;

create extension if not exists pgtap with schema extensions;

select plan(26);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  'b0000000-0000-4000-8000-00000000000b', null, 'authenticated', 'authenticated',
  'pagamentos@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa dos pagamentos"}', now(), now()
);

do $$ begin
  perform set_config('request.jwt.claim.sub', 'b0000000-0000-4000-8000-00000000000b', true);
end $$;

select lives_ok(
  $$select set_config('teste.conta', public.criar_conta('Conta corrente', 'conta_corrente', 50000)::text, true)$$,
  'é possível criar conta de origem'
);
select lives_ok(
  $$select set_config('teste.cartao', public.criar_conta('Cartão principal', 'cartao_credito', 0)::text, true)$$,
  'é possível criar cartão de destino'
);
select lives_ok(
  $$select public.criar_movimentacao(
    'b1000000-0000-4000-8000-000000000001', 'compra_cartao', 12000, current_date - 30, current_setting('teste.cartao')::uuid,
    (select id from private.categorias where proprietario_id = 'b0000000-0000-4000-8000-00000000000b' and nome = 'Alimentação'),
    'Compra parcelada'
  )$$,
  'é possível registrar uma compra anterior ao pagamento'
);
select lives_ok(
  $$select set_config('teste.pagamento_parcial', public.criar_pagamento_cartao(
    'b1000000-0000-4000-8000-000000000002', 5000, current_date - 20, current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, 'Pagamento parcial'
  )::text, true)$$,
  'é possível pagar parte da dívida'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta')::uuid),
  45000::bigint,
  'o pagamento parcial reduz o saldo da origem'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao')::uuid),
  7000::bigint,
  'o pagamento parcial reduz a dívida do cartão'
);
select throws_ok(
  $$select public.criar_pagamento_cartao(
    'b1000000-0000-4000-8000-000000000003', 7001, current_date - 10, current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, null
  )$$,
  '23514', null,
  'não é possível pagar mais do que a dívida na data informada'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao')::uuid),
  7000::bigint,
  'a tentativa acima da dívida não altera os saldos'
);
select lives_ok(
  $$select set_config('teste.pagamento_final', public.criar_pagamento_cartao(
    'b1000000-0000-4000-8000-000000000004', 7000, current_date - 10, current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, null
  )::text, true)$$,
  'é possível quitar a dívida restante'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao')::uuid),
  0::bigint,
  'a quitação leva a dívida do cartão a zero'
);
select throws_ok(
  $$select public.editar_pagamento_cartao(
    current_setting('teste.pagamento_parcial')::uuid, 8000, current_date - 20,
    current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, 'Valor incorreto'
  )$$,
  '23514', null,
  'correção retroativa que deixaria a dívida negativa é rejeitada'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao')::uuid),
  0::bigint,
  'a correção retroativa rejeitada preserva os saldos'
);
select lives_ok(
  $$select public.excluir_pagamento_cartao(current_setting('teste.pagamento_final')::uuid)$$,
  'a exclusão do pagamento recompõe o saldo de origem e a dívida do cartão'
);
select lives_ok(
  $$select public.editar_pagamento_cartao(
    current_setting('teste.pagamento_parcial')::uuid, 4000, current_date - 20,
    current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, 'Pagamento corrigido'
  )$$,
  'é possível corrigir pagamento mantendo a dívida válida'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao')::uuid),
  8000::bigint,
  'a correção válida recompõe a dívida do cartão'
);

select lives_ok(
  $$select set_config('teste.cartao_mesmo_dia', public.criar_conta('Cartão no mesmo dia', 'cartao_credito', 0)::text, true)$$,
  'é possível criar outro cartão para validar compras e pagamentos na mesma data'
);
select lives_ok(
  $$select public.criar_movimentacao(
    'b1000000-0000-4000-8000-000000000005', 'compra_cartao', 3000, current_date - 2, current_setting('teste.cartao_mesmo_dia')::uuid,
    (select id from private.categorias where proprietario_id = 'b0000000-0000-4000-8000-00000000000b' and nome = 'Alimentação'), null
  )$$,
  'é possível registrar compra para quitação no mesmo dia'
);
select lives_ok(
  $$select public.criar_pagamento_cartao(
    'b1000000-0000-4000-8000-000000000006', 3000, current_date - 2, current_setting('teste.conta')::uuid, current_setting('teste.cartao_mesmo_dia')::uuid, null
  )$$,
  'compra e pagamento no mesmo dia compõem o saldo do dia'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao_mesmo_dia')::uuid),
  0::bigint,
  'o cartão fica zerado após compra e pagamento na mesma data'
);

select lives_ok(
  $$select set_config('teste.conta_arquivada', public.criar_conta('Origem arquivada', 'conta_corrente', 5000)::text, true)$$,
  'é possível criar origem para testar pagamento histórico arquivado'
);
select lives_ok(
  $$select set_config('teste.cartao_arquivado', public.criar_conta('Cartão arquivado', 'cartao_credito', 0)::text, true)$$,
  'é possível criar cartão para testar pagamento histórico arquivado'
);
select lives_ok(
  $$select public.criar_movimentacao(
    'b1000000-0000-4000-8000-000000000007', 'compra_cartao', 5000, current_date - 5, current_setting('teste.cartao_arquivado')::uuid,
    (select id from private.categorias where proprietario_id = 'b0000000-0000-4000-8000-00000000000b' and nome = 'Alimentação'), null
  )$$,
  'é possível criar histórico no cartão arquivado posteriormente'
);
select lives_ok(
  $$select set_config('teste.pagamento_arquivado', public.criar_pagamento_cartao(
    'b1000000-0000-4000-8000-000000000008', 5000, current_date - 4, current_setting('teste.conta_arquivada')::uuid,
    current_setting('teste.cartao_arquivado')::uuid, null
  )::text, true)$$,
  'é possível quitar a dívida antes de arquivar a origem'
);
select lives_ok(
  $$select public.arquivar_conta(current_setting('teste.conta_arquivada')::uuid)$$,
  'a origem sem saldo pode ser arquivada preservando o histórico'
);
select throws_ok(
  $$select public.excluir_pagamento_cartao(current_setting('teste.pagamento_arquivado')::uuid)$$,
  '23514', null,
  'excluir pagamento não pode alterar o saldo de uma origem arquivada'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta_arquivada')::uuid),
  0::bigint,
  'a rejeição preserva o saldo zero da origem arquivada'
);

select * from finish();
rollback;
