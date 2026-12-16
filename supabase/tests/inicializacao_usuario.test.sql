begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  '50000000-0000-4000-8000-000000000005', null, 'authenticated', 'authenticated',
  'primeiro-acesso@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa Teste"}', now(), now()
);

select is(
  (select nome from private.perfis where id = '50000000-0000-4000-8000-000000000005'),
  'Pessoa Teste',
  'o perfil recebe o nome do cadastro'
);

select ok(
  (select data_criacao is not null from private.perfis where id = '50000000-0000-4000-8000-000000000005'),
  'o perfil tem data de criação'
);

select is(
  (select count(*)::integer from private.categorias where proprietario_id = '50000000-0000-4000-8000-000000000005'),
  9,
  'a inicialização cria nove categorias'
);

select is(
  (select count(*)::integer from private.categorias where proprietario_id = '50000000-0000-4000-8000-000000000005' and tipo = 'despesa'),
  6,
  'a inicialização cria seis categorias de despesa'
);

select is(
  (select count(*)::integer from private.categorias where proprietario_id = '50000000-0000-4000-8000-000000000005' and tipo = 'receita'),
  3,
  'a inicialização cria três categorias de receita'
);

select is(
  (select string_agg(tipo || ':' || nome, '|' order by tipo, nome)
   from private.categorias where proprietario_id = '50000000-0000-4000-8000-000000000005'),
  'despesa:Alimentação|despesa:Educação|despesa:Lazer|despesa:Moradia|despesa:Saúde|despesa:Transporte|receita:Investimentos|receita:Renda extra|receita:Salário',
  'os nomes padrão ficam associados aos tipos corretos'
);

select lives_ok(
  $$select private.inicializar_dados_usuario('50000000-0000-4000-8000-000000000005', 'Outro nome')$$,
  'repetir a inicialização é seguro'
);

select is(
  (select count(*)::integer from private.categorias where proprietario_id = '50000000-0000-4000-8000-000000000005'),
  9,
  'repetir a inicialização não duplica categorias'
);

select * from finish();
rollback;
