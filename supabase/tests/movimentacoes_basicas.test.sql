begin;

set local time zone 'America/Sao_Paulo';

create extension if not exists pgtap with schema extensions;

select plan(18);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  'a0000000-0000-4000-8000-00000000000a', null, 'authenticated', 'authenticated',
  'movimentacoes@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa das movimentações"}', now(), now()
);

do $$ begin
  perform set_config('request.jwt.claim.sub', 'a0000000-0000-4000-8000-00000000000a', true);
end $$;

select lives_ok(
  $$select set_config('teste.conta', public.criar_conta('Conta principal', 'conta_corrente', 100000)::text, true)$$,
  'é possível criar conta para as movimentações'
);
select lives_ok(
  $$select set_config('teste.cartao', public.criar_conta('Cartão', 'cartao_credito', 20000)::text, true)$$,
  'é possível criar cartão com dívida anterior'
);

select lives_ok(
  $$select set_config('teste.despesa', public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000001', 'despesa', 10000, current_date, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Alimentação'),
    'Compras'
  )::text, true)$$,
  'é possível registrar despesa com categoria compatível'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta')::uuid),
  90000::bigint,
  'a despesa reduz o saldo da conta'
);
select lives_ok(
  $$select public.editar_movimentacao(
    current_setting('teste.despesa')::uuid, 'despesa', 12000, current_date,
    current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Moradia'),
    'Conta de luz'
  )$$,
  'é possível corrigir valor, categoria e descrição'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta')::uuid),
  88000::bigint,
  'a edição atualiza o saldo a partir do novo valor'
);
select lives_ok(
  $$select public.excluir_movimentacao(current_setting('teste.despesa')::uuid)$$,
  'é possível excluir uma movimentação elegível'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta')::uuid),
  100000::bigint,
  'a exclusão recompõe o saldo da conta'
);

select lives_ok(
  $$select public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000002', 'receita', 5000, current_date, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Salário'),
    null
  )$$,
  'é possível registrar receita com categoria compatível'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta')::uuid),
  105000::bigint,
  'a receita aumenta o saldo da conta'
);

select throws_ok(
  $$select public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000003', 'receita', 1000, current_date, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Alimentação'), null
  )$$,
  '23514', null, 'a categoria incompatível é rejeitada'
);
select throws_ok(
  $$select public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000004', 'despesa', 0, current_date, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Alimentação'), null
  )$$,
  '22023', null, 'valor zero é rejeitado'
);
select throws_ok(
  $$select public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000005', 'despesa', 100, current_date + 1, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Alimentação'), null
  )$$,
  '22023', null, 'data futura é rejeitada'
);
select throws_ok(
  $$select public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000006', 'receita', 100, current_date, current_setting('teste.cartao')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Salário'), null
  )$$,
  '23514', null, 'receita diretamente em cartão é rejeitada'
);
select throws_ok(
  $$select public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000007', 'compra_cartao', 100, current_date, current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Alimentação'), null
  )$$,
  '23514', null, 'compra em conta que não é cartão é rejeitada'
);

select lives_ok(
  $$select set_config('teste.compra', public.criar_movimentacao(
    'a1000000-0000-4000-8000-000000000008', 'compra_cartao', 12000, current_date, current_setting('teste.cartao')::uuid,
    (select id from private.categorias where proprietario_id = 'a0000000-0000-4000-8000-00000000000a' and nome = 'Alimentação'),
    'Mercado'
  )::text, true)$$,
  'é possível registrar compra no cartão como despesa'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao')::uuid),
  32000::bigint,
  'a compra aumenta a dívida do cartão'
);
select throws_ok(
  $$select public.editar_conta(current_setting('teste.conta')::uuid, 'Conta principal', 'carteira', 0)$$,
  '23514', null, 'o tipo da conta com histórico não pode ser alterado'
);

select * from finish();
rollback;
