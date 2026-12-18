begin;

set local time zone 'America/Sao_Paulo';

create extension if not exists pgtap with schema extensions;

select plan(10);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values
  ('80000000-0000-4000-8000-000000000008', null, 'authenticated', 'authenticated',
    'autorizacao-a@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{"nome":"Titular A"}', now(), now()),
  ('90000000-0000-4000-8000-000000000009', null, 'authenticated', 'authenticated',
    'autorizacao-b@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{"nome":"Titular B"}', now(), now());

insert into private.contas_financeiras (id, proprietario_id, nome, tipo)
values
  ('81000000-0000-4000-8000-000000000008', '80000000-0000-4000-8000-000000000008', 'Conta A', 'conta_corrente'),
  ('91000000-0000-4000-8000-000000000009', '90000000-0000-4000-8000-000000000009', 'Conta B', 'conta_corrente');

insert into private.categorias (id, proprietario_id, nome, tipo)
values
  ('82000000-0000-4000-8000-000000000008', '80000000-0000-4000-8000-000000000008', 'Categoria A', 'despesa'),
  ('92000000-0000-4000-8000-000000000009', '90000000-0000-4000-8000-000000000009', 'Categoria B', 'despesa');

do $$ begin
  perform set_config('request.jwt.claim.sub', '80000000-0000-4000-8000-000000000008', true);
end $$;

select is((select count(*)::integer from public.listar_contas()), 1,
  'a listagem de contas mostra somente a titular da sessão');
select is((select count(*)::integer from public.listar_categorias()), 10,
  'a listagem de categorias mostra somente categorias da titular da sessão');
select throws_ok(
  $$select public.editar_conta('91000000-0000-4000-8000-000000000009', 'Conta alterada', 'conta_corrente', 0)$$,
  'P0002', null, 'não é possível alterar a conta de outra titular'
);
select throws_ok(
  $$select public.arquivar_conta('91000000-0000-4000-8000-000000000009')$$,
  'P0002', null, 'não é possível arquivar a conta de outra titular'
);
select throws_ok(
  $$select public.editar_categoria('92000000-0000-4000-8000-000000000009', 'Alterada', 'despesa')$$,
  'P0002', null, 'não é possível alterar a categoria de outra titular'
);
select throws_ok(
  $$select public.remover_categoria('92000000-0000-4000-8000-000000000009')$$,
  'P0002', null, 'não é possível arquivar ou excluir a categoria de outra titular'
);
select throws_ok(
  $$select public.reativar_categoria('92000000-0000-4000-8000-000000000009')$$,
  'P0002', null, 'não é possível reativar a categoria de outra titular'
);
select throws_ok(
  $$insert into private.movimentacoes (
    proprietario_id, tipo, valor_centavos, data_movimentacao, conta_id, categoria_id
  ) values (
    '80000000-0000-4000-8000-000000000008', 'despesa', 100, current_date,
    '81000000-0000-4000-8000-000000000008', '92000000-0000-4000-8000-000000000009'
  )$$,
  '23503', null, 'o vínculo da movimentação com categoria externa é rejeitado'
);

do $$ begin
  perform set_config('request.jwt.claim.sub', '90000000-0000-4000-8000-000000000009', true);
end $$;
select is((select count(*)::integer from public.listar_contas()), 1,
  'a segunda titular vê a própria conta');
select is((select nome from public.listar_contas()), 'Conta B',
  'a segunda titular não recebe dados alterados ou pertencentes à primeira');

select * from finish();
rollback;
