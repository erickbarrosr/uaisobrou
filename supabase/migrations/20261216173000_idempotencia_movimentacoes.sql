create table private.solicitacoes_movimentacao (
  proprietario_id uuid not null references auth.users (id) on delete cascade,
  identificador_solicitacao uuid not null,
  dados_solicitacao jsonb not null,
  identificador_movimentacao uuid not null,
  data_criacao timestamptz not null default now(),
  primary key (proprietario_id, identificador_solicitacao)
);

alter table private.solicitacoes_movimentacao enable row level security;
revoke all on table private.solicitacoes_movimentacao from public, anon, authenticated;
alter default privileges in schema private revoke all on tables from public, anon, authenticated;

alter function public.criar_movimentacao(text, bigint, date, uuid, uuid, text) set schema private;
alter function private.criar_movimentacao(text, bigint, date, uuid, uuid, text) rename to criar_movimentacao_validada;
revoke all on function private.criar_movimentacao_validada(text, bigint, date, uuid, uuid, text) from public, anon, authenticated;

alter function public.criar_pagamento_cartao(bigint, date, uuid, uuid, text) set schema private;
alter function private.criar_pagamento_cartao(bigint, date, uuid, uuid, text) rename to criar_pagamento_cartao_validado;
revoke all on function private.criar_pagamento_cartao_validado(bigint, date, uuid, uuid, text) from public, anon, authenticated;

create or replace function public.criar_movimentacao(
  id_solicitacao uuid,
  tipo_movimentacao text,
  valor_centavos bigint,
  data_movimentacao date,
  identificador_conta uuid,
  identificador_categoria uuid,
  descricao_movimentacao text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  dados_normalizados jsonb := pg_catalog.jsonb_build_object(
    'tipo', tipo_movimentacao,
    'valor_centavos', valor_centavos,
    'data_movimentacao', data_movimentacao,
    'conta_id', identificador_conta,
    'categoria_id', identificador_categoria,
    'descricao', nullif(btrim(descricao_movimentacao), '')
  );
  solicitacao_existente private.solicitacoes_movimentacao%rowtype;
  identificador_movimentacao uuid;
begin
  if identificador_proprietario is null then raise exception 'Sessão necessária.' using errcode = '42501'; end if;
  if id_solicitacao is null then raise exception 'Informe o identificador da solicitação.' using errcode = '22023'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));

  select solicitacao.* into solicitacao_existente from private.solicitacoes_movimentacao as solicitacao
  where solicitacao.proprietario_id = identificador_proprietario
    and solicitacao.identificador_solicitacao = id_solicitacao;
  if found then
    if solicitacao_existente.dados_solicitacao <> dados_normalizados then
      raise exception 'O identificador já foi usado para outra solicitação.' using errcode = '23505';
    end if;
    return solicitacao_existente.identificador_movimentacao;
  end if;

  identificador_movimentacao := private.criar_movimentacao_validada(
    tipo_movimentacao, valor_centavos, data_movimentacao,
    identificador_conta, identificador_categoria, descricao_movimentacao
  );
  insert into private.solicitacoes_movimentacao (
    proprietario_id, identificador_solicitacao, dados_solicitacao, identificador_movimentacao
  ) values (
    identificador_proprietario, id_solicitacao,
    dados_normalizados, identificador_movimentacao
  );
  return identificador_movimentacao;
end;
$$;

create or replace function public.criar_pagamento_cartao(
  id_solicitacao uuid,
  valor_centavos bigint,
  data_movimentacao date,
  identificador_conta_origem uuid,
  identificador_cartao_destino uuid,
  descricao_movimentacao text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  dados_normalizados jsonb := pg_catalog.jsonb_build_object(
    'tipo', 'pagamento_cartao',
    'valor_centavos', valor_centavos,
    'data_movimentacao', data_movimentacao,
    'conta_origem_id', identificador_conta_origem,
    'cartao_destino_id', identificador_cartao_destino,
    'descricao', nullif(btrim(descricao_movimentacao), '')
  );
  solicitacao_existente private.solicitacoes_movimentacao%rowtype;
  identificador_movimentacao uuid;
begin
  if identificador_proprietario is null then raise exception 'Sessão necessária.' using errcode = '42501'; end if;
  if id_solicitacao is null then raise exception 'Informe o identificador da solicitação.' using errcode = '22023'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));

  select solicitacao.* into solicitacao_existente from private.solicitacoes_movimentacao as solicitacao
  where solicitacao.proprietario_id = identificador_proprietario
    and solicitacao.identificador_solicitacao = id_solicitacao;
  if found then
    if solicitacao_existente.dados_solicitacao <> dados_normalizados then
      raise exception 'O identificador já foi usado para outra solicitação.' using errcode = '23505';
    end if;
    return solicitacao_existente.identificador_movimentacao;
  end if;

  identificador_movimentacao := private.criar_pagamento_cartao_validado(
    valor_centavos, data_movimentacao, identificador_conta_origem,
    identificador_cartao_destino, descricao_movimentacao
  );
  insert into private.solicitacoes_movimentacao (
    proprietario_id, identificador_solicitacao, dados_solicitacao, identificador_movimentacao
  ) values (
    identificador_proprietario, id_solicitacao,
    dados_normalizados, identificador_movimentacao
  );
  return identificador_movimentacao;
end;
$$;

revoke all on function public.criar_movimentacao(uuid, text, bigint, date, uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.criar_pagamento_cartao(uuid, bigint, date, uuid, uuid, text) from public, anon, authenticated;
grant execute on function public.criar_movimentacao(uuid, text, bigint, date, uuid, uuid, text) to authenticated;
grant execute on function public.criar_pagamento_cartao(uuid, bigint, date, uuid, uuid, text) to authenticated;
