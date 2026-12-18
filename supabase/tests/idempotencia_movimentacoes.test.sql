begin;

set local time zone 'America/Sao_Paulo';

create extension if not exists pgtap with schema extensions;

select plan(19);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  'c0000000-0000-4000-8000-00000000000c', null, 'authenticated', 'authenticated',
  'idempotencia@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa da idempotência"}', now(), now()
);

do $$ begin
  perform set_config('request.jwt.claim.sub', 'c0000000-0000-4000-8000-00000000000c', true);
end $$;

select lives_ok(
  $$select set_config('teste.conta', public.criar_conta('Conta', 'conta_corrente', 5000)::text, true)$$,
  'é possível preparar conta para a solicitação'
);
select lives_ok(
  $$select set_config('teste.cartao', public.criar_conta('Cartão', 'cartao_credito', 5000)::text, true)$$,
  'é possível preparar cartão para a solicitação'
);
select lives_ok(
  $$select set_config('teste.movimentacao', public.criar_movimentacao(
    'c1000000-0000-4000-8000-000000000001', 'despesa', 1000, current_date,
    current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'c0000000-0000-4000-8000-00000000000c' and nome = 'Alimentação'),
    'Lançamento igual'
  )::text, true)$$,
  'a primeira solicitação cria movimentação e resultado em conjunto'
);
select is(
  public.criar_movimentacao(
    'c1000000-0000-4000-8000-000000000001', 'despesa', 1000, current_date,
    current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'c0000000-0000-4000-8000-00000000000c' and nome = 'Alimentação'),
    'Lançamento igual'
  )::text,
  current_setting('teste.movimentacao'),
  'reenvio com a mesma solicitação recupera o identificador original'
);
select is(
  (select count(*)::integer from private.movimentacoes where proprietario_id = 'c0000000-0000-4000-8000-00000000000c'),
  1,
  'repetir a solicitação não duplica a movimentação'
);
select throws_ok(
  $$select public.criar_movimentacao(
    'c1000000-0000-4000-8000-000000000001', 'despesa', 2000, current_date,
    current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'c0000000-0000-4000-8000-00000000000c' and nome = 'Alimentação'),
    'Lançamento igual'
  )$$,
  '23505', null,
  'a solicitação não pode ser reutilizada com dados diferentes'
);
select lives_ok(
  $$select set_config('teste.segunda_movimentacao', public.criar_movimentacao(
    'c1000000-0000-4000-8000-000000000002', 'despesa', 1000, current_date,
    current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'c0000000-0000-4000-8000-00000000000c' and nome = 'Alimentação'),
    'Lançamento igual'
  )::text, true)$$,
  'solicitações diferentes permitem dados de negócio iguais'
);
select isnt(current_setting('teste.segunda_movimentacao'), current_setting('teste.movimentacao'),
  'solicitações diferentes geram identificadores de movimentação diferentes');
select lives_ok(
  $$select public.excluir_movimentacao(current_setting('teste.movimentacao')::uuid)$$,
  'a movimentação pode ser excluída depois da primeira confirmação'
);
select is(
  public.criar_movimentacao(
    'c1000000-0000-4000-8000-000000000001', 'despesa', 1000, current_date,
    current_setting('teste.conta')::uuid,
    (select id from private.categorias where proprietario_id = 'c0000000-0000-4000-8000-00000000000c' and nome = 'Alimentação'),
    'Lançamento igual'
  )::text,
  current_setting('teste.movimentacao'),
  'reenvio tardio após exclusão recupera o resultado sem recriar o lançamento'
);
select is(
  (select count(*)::integer from private.movimentacoes where id = current_setting('teste.movimentacao')::uuid),
  0,
  'o reenvio após exclusão não ressuscita o lançamento removido'
);
select is(
  (select count(*)::integer from private.movimentacoes where id = current_setting('teste.segunda_movimentacao')::uuid),
  1,
  'o lançamento independente continua preservado'
);

select lives_ok(
  $$select set_config('teste.pagamento', public.criar_pagamento_cartao(
    'c1000000-0000-4000-8000-000000000003', 2000, current_date,
    current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, 'Pagamento'
  )::text, true)$$,
  'o pagamento também grava resultado idempotente'
);
select is(
  public.criar_pagamento_cartao(
    'c1000000-0000-4000-8000-000000000003', 2000, current_date,
    current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, 'Pagamento'
  )::text,
  current_setting('teste.pagamento'),
  'repetir a solicitação de pagamento recupera seu identificador'
);
select is(
  (select count(*)::integer from private.movimentacoes where tipo = 'pagamento_cartao'
    and proprietario_id = 'c0000000-0000-4000-8000-00000000000c'),
  1,
  'a repetição do pagamento não cria uma segunda saída'
);
select throws_ok(
  $$select public.criar_pagamento_cartao(
    'c1000000-0000-4000-8000-000000000003', 1000, current_date,
    current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, 'Pagamento'
  )$$,
  '23505', null,
  'o identificador do pagamento não pode ser reaproveitado com outro valor'
);
select lives_ok(
  $$select public.excluir_pagamento_cartao(current_setting('teste.pagamento')::uuid)$$,
  'é possível excluir o pagamento original mantendo o cartão válido'
);
select is(
  public.criar_pagamento_cartao(
    'c1000000-0000-4000-8000-000000000003', 2000, current_date,
    current_setting('teste.conta')::uuid, current_setting('teste.cartao')::uuid, 'Pagamento'
  )::text,
  current_setting('teste.pagamento'),
  'uma repetição tardia também recupera o resultado de pagamento excluído'
);
select is(
  (select count(*)::integer from private.movimentacoes where id = current_setting('teste.pagamento')::uuid),
  0,
  'o reenvio tardio não duplica nem restaura o pagamento excluído'
);

select * from finish();
rollback;
