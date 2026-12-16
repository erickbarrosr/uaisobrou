create or replace function private.inicializar_dados_usuario(
  identificador_usuario uuid,
  nome_usuario text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  nome_perfil text := coalesce(nullif(left(btrim(nome_usuario), 120), ''), 'Pessoa usuária');
begin
  insert into private.perfis (id, nome)
  values (identificador_usuario, nome_perfil)
  on conflict (id) do nothing;

  insert into private.categorias (proprietario_id, nome, tipo, padrao)
  values
    (identificador_usuario, 'Alimentação', 'despesa', true),
    (identificador_usuario, 'Moradia', 'despesa', true),
    (identificador_usuario, 'Transporte', 'despesa', true),
    (identificador_usuario, 'Lazer', 'despesa', true),
    (identificador_usuario, 'Saúde', 'despesa', true),
    (identificador_usuario, 'Educação', 'despesa', true),
    (identificador_usuario, 'Salário', 'receita', true),
    (identificador_usuario, 'Renda extra', 'receita', true),
    (identificador_usuario, 'Investimentos', 'receita', true)
  on conflict do nothing;
end;
$$;

revoke all on function private.inicializar_dados_usuario(uuid, text) from public, anon, authenticated;

create or replace function private.ao_criar_usuario_auth()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  nome_usuario text := coalesce(
    nullif(btrim(new.raw_user_meta_data ->> 'nome'), ''),
    nullif(left(split_part(coalesce(new.email, ''), '@', 1), 120), ''),
    'Pessoa usuária'
  );
begin
  perform private.inicializar_dados_usuario(new.id, nome_usuario);
  return new;
end;
$$;

revoke all on function private.ao_criar_usuario_auth() from public, anon, authenticated;

create trigger auth_users_inicializar_dados_financeiros
  after insert on auth.users
  for each row execute function private.ao_criar_usuario_auth();
