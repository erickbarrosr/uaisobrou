begin;

set local time zone 'America/Sao_Paulo';

create extension if not exists pgtap with schema extensions;

select plan(16);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  '60000000-0000-4000-8000-000000000006', null, 'authenticated', 'authenticated',
  'contas@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa das contas"}', now(), now()
);

do $$ begin
  perform set_config('request.jwt.claim.sub', '60000000-0000-4000-8000-000000000006', true);
end $$;

select lives_ok(
  $$select set_config('teste.conta_corrente', public.criar_conta('Conta corrente', 'conta_corrente', 80000)::text, true)$$,
  'é possível cadastrar conta corrente com posição inicial'
);
select lives_ok(
  $$select set_config('teste.carteira', public.criar_conta('Carteira', 'carteira', 0)::text, true)$$,
  'é possível cadastrar carteira'
);
select lives_ok(
  $$select set_config('teste.investimento', public.criar_conta('Investimentos', 'investimento', 0)::text, true)$$,
  'é possível cadastrar conta de investimento'
);
select lives_ok(
  $$select set_config('teste.cartao', public.criar_conta('Cartão principal', 'cartao_credito', 20000)::text, true)$$,
  'é possível cadastrar cartão com dívida inicial'
);

select is(
  (select count(*)::integer from public.listar_contas()),
  4,
  'a listagem mostra os quatro tipos de conta'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta_corrente')::uuid),
  80000::bigint,
  'a conta mostra o saldo inicial fora das movimentações'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.cartao')::uuid),
  20000::bigint,
  'o cartão mostra a dívida inicial'
);

select lives_ok(
  $$select public.editar_conta(current_setting('teste.conta_corrente')::uuid, 'Conta atualizada', 'conta_corrente', 90000)$$,
  'é possível editar nome e posição inicial de uma conta sem histórico'
);
select is(
  (select saldo_atual_centavos from public.listar_contas() where id = current_setting('teste.conta_corrente')::uuid),
  90000::bigint,
  'a edição atualiza o saldo exibido'
);

select lives_ok(
  $$select set_config('teste.conta_historica', public.criar_conta('Conta histórica', 'conta_corrente', 0)::text, true)$$,
  'é possível criar conta sem saldo inicial'
);

insert into private.movimentacoes (
  proprietario_id, tipo, valor_centavos, data_movimentacao, conta_id, categoria_id, descricao
)
values
  ('60000000-0000-4000-8000-000000000006', 'receita', 10000, current_date,
    current_setting('teste.conta_historica')::uuid,
    (select id from private.categorias where proprietario_id = '60000000-0000-4000-8000-000000000006' and tipo = 'receita' limit 1),
    'Entrada de teste'),
  ('60000000-0000-4000-8000-000000000006', 'despesa', 10000, current_date,
    current_setting('teste.conta_historica')::uuid,
    (select id from private.categorias where proprietario_id = '60000000-0000-4000-8000-000000000006' and tipo = 'despesa' limit 1),
    'Saída de teste');

select lives_ok(
  $$select public.arquivar_conta(current_setting('teste.conta_historica')::uuid)$$,
  'uma conta com histórico e saldo zero pode ser arquivada'
);
select is(
  (select count(*)::integer from public.listar_contas()
   where id = current_setting('teste.conta_historica')::uuid and arquivada_em is not null and saldo_atual_centavos = 0),
  1,
  'a conta arquivada continua visível com seu histórico'
);

select throws_ok(
  $$select public.arquivar_conta(current_setting('teste.cartao')::uuid)$$,
  '23514', null,
  'cartão com dívida aberta não pode ser arquivado'
);

select lives_ok(
  $$select set_config('teste.conta_vazia', public.criar_conta('Conta sem histórico', 'carteira', 0)::text, true)$$,
  'é possível criar conta vazia'
);
select lives_ok(
  $$select public.excluir_conta(current_setting('teste.conta_vazia')::uuid)$$,
  'é possível excluir a conta vazia sem histórico'
);
select is(
  (select count(*)::integer from public.listar_contas() where id = current_setting('teste.conta_vazia')::uuid),
  0,
  'uma conta vazia sem histórico pode ser excluída'
);

select * from finish();
rollback;
