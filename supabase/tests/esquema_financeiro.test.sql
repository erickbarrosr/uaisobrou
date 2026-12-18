begin;

set local time zone 'America/Sao_Paulo';

create extension if not exists pgtap with schema extensions;

select plan(3);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values
  ('10000000-0000-4000-8000-000000000001', null, 'authenticated', 'authenticated',
    'titular-a@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{"nome":"Titular A"}', now(), now()),
  ('20000000-0000-4000-8000-000000000002', null, 'authenticated', 'authenticated',
    'titular-b@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{"nome":"Titular B"}', now(), now());

insert into private.contas_financeiras (id, proprietario_id, nome, tipo)
values ('30000000-0000-4000-8000-000000000003',
  '10000000-0000-4000-8000-000000000001', 'Conta da titular A', 'conta_corrente');

insert into private.categorias (id, proprietario_id, nome, tipo)
values ('40000000-0000-4000-8000-000000000004',
  '20000000-0000-4000-8000-000000000002', 'Categoria da titular B', 'despesa');

select throws_ok(
  $$insert into private.movimentacoes (
    proprietario_id, tipo, valor_centavos, data_movimentacao, conta_id, categoria_id
  ) values (
    '20000000-0000-4000-8000-000000000002', 'despesa', 100, current_date,
    '30000000-0000-4000-8000-000000000003', '40000000-0000-4000-8000-000000000004'
  )$$,
  '23503', null,
  'referências financeiras de outro proprietário são rejeitadas'
);

set local role anon;
select throws_ok(
  'select * from private.contas_financeiras',
  '42501', null,
  'acesso sem sessão não consegue ler contas'
);
reset role;

set local role authenticated;
select throws_ok(
  'select * from private.movimentacoes',
  '42501', null,
  'a API exige RPC autorizada em vez de acesso direto às tabelas privadas'
);
reset role;

select * from finish();
rollback;
