begin;

set local time zone 'America/Sao_Paulo';

create extension if not exists pgtap with schema extensions;

select plan(12);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  '70000000-0000-4000-8000-000000000007', null, 'authenticated', 'authenticated',
  'categorias@teste.local', crypt('senha-de-teste', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}', '{"nome":"Pessoa das categorias"}', now(), now()
);

do $$ begin
  perform set_config('request.jwt.claim.sub', '70000000-0000-4000-8000-000000000007', true);
end $$;

select is(
  (select count(*)::integer from public.listar_categorias()),
  9,
  'a listagem inicia com as nove categorias padrão'
);
select is(
  (select nome from public.listar_categorias() where nome = 'Alimentação' and tipo = 'despesa'),
  'Alimentação',
  'a listagem mantém os nomes padrão para seleção e filtros'
);
select throws_ok(
  $$select public.criar_categoria(' alimentação ', 'despesa')$$,
  '23505', null,
  'nome repetido ignorando caixa e espaços é rejeitado'
);
select lives_ok(
  $$select set_config('teste.categoria', public.criar_categoria('  Viagem  ', 'despesa')::text, true)$$,
  'é possível criar categoria personalizada com nome normalizado'
);
select is(
  (select nome from public.listar_categorias() where id = current_setting('teste.categoria')::uuid),
  'Viagem',
  'o nome salvo não mantém espaços nas extremidades'
);
select lives_ok(
  $$select public.editar_categoria(
    (select id from private.categorias where proprietario_id = '70000000-0000-4000-8000-000000000007' and nome = 'Alimentação'),
    'Mercado', 'despesa'
  )$$,
  'é possível renomear uma categoria padrão'
);

insert into private.contas_financeiras (proprietario_id, nome, tipo)
values ('70000000-0000-4000-8000-000000000007', 'Conta de teste', 'conta_corrente');
insert into private.movimentacoes (
  proprietario_id, tipo, valor_centavos, data_movimentacao, conta_id, categoria_id
)
values (
  '70000000-0000-4000-8000-000000000007', 'despesa', 1000, current_date,
  (select id from private.contas_financeiras where proprietario_id = '70000000-0000-4000-8000-000000000007'),
  current_setting('teste.categoria')::uuid
);

select throws_ok(
  $$select public.editar_categoria(current_setting('teste.categoria')::uuid, 'Viagem', 'receita')$$,
  '23514', null,
  'categoria com histórico não pode mudar de tipo'
);
select is(
  public.remover_categoria(current_setting('teste.categoria')::uuid),
  'arquivada',
  'a remoção de categoria vinculada arquiva em vez de excluir'
);
select is(
  (select count(*)::integer from public.listar_categorias()
   where id = current_setting('teste.categoria')::uuid and arquivada_em is not null),
  1,
  'a categoria arquivada permanece disponível na listagem para filtros do histórico'
);
select lives_ok(
  $$select public.reativar_categoria(current_setting('teste.categoria')::uuid)$$,
  'categoria arquivada pode ser reativada'
);

select lives_ok(
  $$select set_config('teste.categoria_vazia', public.criar_categoria('Temporária', 'receita')::text, true)$$,
  'é possível criar uma categoria sem histórico'
);
select is(
  public.remover_categoria(current_setting('teste.categoria_vazia')::uuid),
  'excluida',
  'categoria sem histórico é excluída definitivamente'
);

select * from finish();
rollback;
