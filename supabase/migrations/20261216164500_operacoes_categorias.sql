create or replace function public.listar_categorias()
returns table (
  id uuid,
  nome text,
  tipo text,
  padrao boolean,
  arquivada_em timestamptz,
  data_criacao timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select categoria.id, categoria.nome, categoria.tipo, categoria.padrao,
    categoria.arquivada_em, categoria.data_criacao
  from private.categorias as categoria
  where categoria.proprietario_id = auth.uid()
  order by categoria.arquivada_em nulls first, categoria.padrao desc,
    categoria.tipo, categoria.nome;
$$;

create or replace function public.criar_categoria(nome_categoria text, tipo_categoria text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  nome_normalizado text := btrim(nome_categoria);
  identificador_categoria uuid;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  if nome_normalizado is null or nome_normalizado = '' or length(nome_normalizado) > 80 then
    raise exception 'O nome da categoria deve ter até 80 caracteres.' using errcode = '22023';
  end if;
  if tipo_categoria is null or tipo_categoria not in ('receita', 'despesa') then
    raise exception 'Tipo de categoria inválido.' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  if exists (
    select 1 from private.categorias as categoria
    where categoria.proprietario_id = identificador_proprietario
      and categoria.tipo = tipo_categoria and categoria.arquivada_em is null
      and lower(btrim(categoria.nome)) = lower(nome_normalizado)
  ) then
    raise exception 'Já existe uma categoria ativa com esse nome e tipo.' using errcode = '23505';
  end if;

  insert into private.categorias (proprietario_id, nome, tipo)
  values (identificador_proprietario, nome_normalizado, tipo_categoria)
  returning id into identificador_categoria;
  return identificador_categoria;
end;
$$;

create or replace function public.editar_categoria(
  identificador_categoria uuid,
  novo_nome_categoria text,
  novo_tipo_categoria text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  nome_normalizado text := btrim(novo_nome_categoria);
  categoria_atual private.categorias%rowtype;
  possui_historico boolean;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  if nome_normalizado is null or nome_normalizado = '' or length(nome_normalizado) > 80 then
    raise exception 'O nome da categoria deve ter até 80 caracteres.' using errcode = '22023';
  end if;
  if novo_tipo_categoria is null or novo_tipo_categoria not in ('receita', 'despesa') then
    raise exception 'Tipo de categoria inválido.' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into categoria_atual
  from private.categorias
  where proprietario_id = identificador_proprietario and id = identificador_categoria
  for update;
  if not found then
    raise exception 'Categoria não encontrada.' using errcode = 'P0002';
  end if;
  if categoria_atual.arquivada_em is not null then
    raise exception 'Reative a categoria antes de editá-la.' using errcode = '23514';
  end if;

  select exists (
    select 1 from private.movimentacoes as movimento
    where movimento.proprietario_id = identificador_proprietario
      and movimento.categoria_id = identificador_categoria
  ) into possui_historico;
  if categoria_atual.tipo <> novo_tipo_categoria and possui_historico then
    raise exception 'Não é possível mudar o tipo de uma categoria com histórico.' using errcode = '23514';
  end if;
  if exists (
    select 1 from private.categorias as categoria
    where categoria.proprietario_id = identificador_proprietario
      and categoria.id <> identificador_categoria and categoria.tipo = novo_tipo_categoria
      and categoria.arquivada_em is null
      and lower(btrim(categoria.nome)) = lower(nome_normalizado)
  ) then
    raise exception 'Já existe uma categoria ativa com esse nome e tipo.' using errcode = '23505';
  end if;

  update private.categorias
  set nome = nome_normalizado, tipo = novo_tipo_categoria
  where proprietario_id = identificador_proprietario and id = identificador_categoria;
end;
$$;

create or replace function public.remover_categoria(identificador_categoria uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  categoria_atual private.categorias%rowtype;
  possui_historico boolean;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into categoria_atual
  from private.categorias
  where proprietario_id = identificador_proprietario and id = identificador_categoria
  for update;
  if not found then
    raise exception 'Categoria não encontrada.' using errcode = 'P0002';
  end if;

  select exists (
    select 1 from private.movimentacoes as movimento
    where movimento.proprietario_id = identificador_proprietario
      and movimento.categoria_id = identificador_categoria
  ) into possui_historico;
  if possui_historico then
    update private.categorias set arquivada_em = coalesce(arquivada_em, now())
    where proprietario_id = identificador_proprietario and id = identificador_categoria;
    return 'arquivada';
  end if;

  delete from private.categorias
  where proprietario_id = identificador_proprietario and id = identificador_categoria;
  return 'excluida';
end;
$$;

create or replace function public.reativar_categoria(identificador_categoria uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  categoria_atual private.categorias%rowtype;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into categoria_atual
  from private.categorias
  where proprietario_id = identificador_proprietario and id = identificador_categoria
  for update;
  if not found then
    raise exception 'Categoria não encontrada.' using errcode = 'P0002';
  end if;
  if categoria_atual.arquivada_em is null then
    return;
  end if;
  if exists (
    select 1 from private.categorias as categoria
    where categoria.proprietario_id = identificador_proprietario
      and categoria.id <> identificador_categoria and categoria.tipo = categoria_atual.tipo
      and categoria.arquivada_em is null
      and lower(btrim(categoria.nome)) = lower(btrim(categoria_atual.nome))
  ) then
    raise exception 'Renomeie a categoria arquivada: já existe uma categoria ativa com esse nome e tipo.'
      using errcode = '23505';
  end if;
  update private.categorias
  set arquivada_em = null
  where proprietario_id = identificador_proprietario and id = identificador_categoria;
end;
$$;

revoke all on function public.listar_categorias() from public, anon, authenticated;
revoke all on function public.criar_categoria(text, text) from public, anon, authenticated;
revoke all on function public.editar_categoria(uuid, text, text) from public, anon, authenticated;
revoke all on function public.remover_categoria(uuid) from public, anon, authenticated;
revoke all on function public.reativar_categoria(uuid) from public, anon, authenticated;

grant execute on function public.listar_categorias() to authenticated;
grant execute on function public.criar_categoria(text, text) to authenticated;
grant execute on function public.editar_categoria(uuid, text, text) to authenticated;
grant execute on function public.remover_categoria(uuid) to authenticated;
grant execute on function public.reativar_categoria(uuid) to authenticated;
