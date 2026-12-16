create or replace function private.saldos_contas_arquivadas_validos(
  identificador_proprietario uuid,
  identificadores_contas uuid[]
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(bool_and(
    private.calcular_saldo_conta(
      identificador_proprietario, conta.id, (now() at time zone 'America/Sao_Paulo')::date
    ) = 0
  ), true)
  from private.contas_financeiras as conta
  where conta.proprietario_id = identificador_proprietario
    and conta.id = any(identificadores_contas)
    and conta.arquivada_em is not null;
$$;

revoke all on function private.saldos_contas_arquivadas_validos(uuid, uuid[]) from public, anon, authenticated;

create or replace function public.criar_movimentacao(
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
  identificador_movimentacao uuid;
  conta_atual private.contas_financeiras%rowtype;
  categoria_atual private.categorias%rowtype;
  descricao_normalizada text := nullif(btrim(descricao_movimentacao), '');
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  if tipo_movimentacao is null or tipo_movimentacao not in ('receita', 'despesa', 'compra_cartao') then
    raise exception 'Tipo de movimentação inválido.' using errcode = '22023';
  end if;
  if valor_centavos not between 1 and 99999999999 then
    raise exception 'O valor deve ser positivo e estar dentro do limite permitido.' using errcode = '22023';
  end if;
  if data_movimentacao is null or data_movimentacao > (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'A data não pode ser futura.' using errcode = '22023';
  end if;
  if length(descricao_normalizada) > 200 then
    raise exception 'A descrição deve ter até 200 caracteres.' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into conta_atual from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = identificador_conta for update;
  if not found then raise exception 'Conta não encontrada.' using errcode = 'P0002'; end if;
  if conta_atual.arquivada_em is not null then
    raise exception 'Reative a conta antes de lançar uma movimentação.' using errcode = '23514';
  end if;
  if tipo_movimentacao = 'compra_cartao' and conta_atual.tipo <> 'cartao_credito' then
    raise exception 'Uma compra no cartão exige uma conta de cartão de crédito.' using errcode = '23514';
  end if;
  if tipo_movimentacao in ('receita', 'despesa') and conta_atual.tipo = 'cartao_credito' then
    raise exception 'Escolha uma conta que não seja cartão de crédito.' using errcode = '23514';
  end if;

  select * into categoria_atual from private.categorias
  where proprietario_id = identificador_proprietario and id = identificador_categoria for update;
  if not found then raise exception 'Categoria não encontrada.' using errcode = 'P0002'; end if;
  if categoria_atual.arquivada_em is not null then
    raise exception 'Reative a categoria antes de usá-la.' using errcode = '23514';
  end if;
  if categoria_atual.tipo <> (case when tipo_movimentacao = 'receita' then 'receita' else 'despesa' end) then
    raise exception 'O tipo da categoria não combina com a movimentação.' using errcode = '23514';
  end if;

  insert into private.movimentacoes (
    proprietario_id, tipo, valor_centavos, data_movimentacao, conta_id, categoria_id, descricao
  ) values (
    identificador_proprietario, tipo_movimentacao, valor_centavos, data_movimentacao,
    identificador_conta, identificador_categoria, descricao_normalizada
  ) returning id into identificador_movimentacao;

  if tipo_movimentacao = 'compra_cartao'
    and not private.cartao_mantem_saldo_valido(
      identificador_proprietario, identificador_conta, conta_atual.saldo_inicial_centavos
    ) then
    raise exception 'A compra não pode gerar uma dívida negativa em outra data.' using errcode = '23514';
  end if;
  return identificador_movimentacao;
end;
$$;

create or replace function public.editar_movimentacao(
  identificador_movimentacao uuid,
  novo_tipo_movimentacao text,
  novo_valor_centavos bigint,
  nova_data_movimentacao date,
  novo_identificador_conta uuid,
  novo_identificador_categoria uuid,
  nova_descricao_movimentacao text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  movimentacao_atual private.movimentacoes%rowtype;
  conta_atual private.contas_financeiras%rowtype;
  categoria_atual private.categorias%rowtype;
  descricao_normalizada text := nullif(btrim(nova_descricao_movimentacao), '');
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  if novo_tipo_movimentacao is null or novo_tipo_movimentacao not in ('receita', 'despesa', 'compra_cartao') then
    raise exception 'Tipo de movimentação inválido.' using errcode = '22023';
  end if;
  if novo_valor_centavos not between 1 and 99999999999 then
    raise exception 'O valor deve ser positivo e estar dentro do limite permitido.' using errcode = '22023';
  end if;
  if nova_data_movimentacao is null or nova_data_movimentacao > (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'A data não pode ser futura.' using errcode = '22023';
  end if;
  if length(descricao_normalizada) > 200 then
    raise exception 'A descrição deve ter até 200 caracteres.' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into movimentacao_atual from private.movimentacoes
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao for update;
  if not found then raise exception 'Movimentação não encontrada.' using errcode = 'P0002'; end if;
  if movimentacao_atual.tipo = 'pagamento_cartao' then
    raise exception 'Pagamentos de cartão têm um fluxo próprio.' using errcode = '23514';
  end if;

  select * into conta_atual from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = novo_identificador_conta for update;
  if not found then raise exception 'Conta não encontrada.' using errcode = 'P0002'; end if;
  if conta_atual.arquivada_em is not null then raise exception 'Reative a conta antes de editar.' using errcode = '23514'; end if;
  if novo_tipo_movimentacao = 'compra_cartao' and conta_atual.tipo <> 'cartao_credito' then
    raise exception 'Uma compra no cartão exige uma conta de cartão de crédito.' using errcode = '23514';
  end if;
  if novo_tipo_movimentacao in ('receita', 'despesa') and conta_atual.tipo = 'cartao_credito' then
    raise exception 'Escolha uma conta que não seja cartão de crédito.' using errcode = '23514';
  end if;

  select * into categoria_atual from private.categorias
  where proprietario_id = identificador_proprietario and id = novo_identificador_categoria for update;
  if not found then raise exception 'Categoria não encontrada.' using errcode = 'P0002'; end if;
  if categoria_atual.arquivada_em is not null then raise exception 'Reative a categoria antes de usá-la.' using errcode = '23514'; end if;
  if categoria_atual.tipo <> (case when novo_tipo_movimentacao = 'receita' then 'receita' else 'despesa' end) then
    raise exception 'O tipo da categoria não combina com a movimentação.' using errcode = '23514';
  end if;

  update private.movimentacoes
  set tipo = novo_tipo_movimentacao, valor_centavos = novo_valor_centavos,
      data_movimentacao = nova_data_movimentacao, conta_id = novo_identificador_conta,
      categoria_id = novo_identificador_categoria, descricao = descricao_normalizada
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao;

  if movimentacao_atual.tipo = 'compra_cartao' then
    if not private.cartao_mantem_saldo_valido(
      identificador_proprietario, movimentacao_atual.conta_id,
      (select saldo_inicial_centavos from private.contas_financeiras
       where proprietario_id = identificador_proprietario and id = movimentacao_atual.conta_id)
    ) then
      raise exception 'A alteração deixaria a dívida do cartão anterior negativa.' using errcode = '23514';
    end if;
  end if;

  if novo_tipo_movimentacao = 'compra_cartao'
    and (movimentacao_atual.tipo <> 'compra_cartao' or novo_identificador_conta <> movimentacao_atual.conta_id)
    and not private.cartao_mantem_saldo_valido(
      identificador_proprietario, novo_identificador_conta, conta_atual.saldo_inicial_centavos
    ) then
    raise exception 'A alteração não pode gerar dívida negativa no novo cartão.' using errcode = '23514';
  end if;

  if not private.saldos_contas_arquivadas_validos(
    identificador_proprietario, array[movimentacao_atual.conta_id, novo_identificador_conta]
  ) then
    raise exception 'A alteração precisa manter em zero o saldo das contas arquivadas.' using errcode = '23514';
  end if;
end;
$$;

create or replace function public.excluir_movimentacao(identificador_movimentacao uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  movimentacao_atual private.movimentacoes%rowtype;
  saldo_inicial_cartao bigint;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into movimentacao_atual from private.movimentacoes
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao for update;
  if not found then raise exception 'Movimentação não encontrada.' using errcode = 'P0002'; end if;
  if movimentacao_atual.tipo = 'pagamento_cartao' then
    raise exception 'Pagamentos de cartão têm um fluxo próprio.' using errcode = '23514';
  end if;

  delete from private.movimentacoes
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao;

  if movimentacao_atual.tipo = 'compra_cartao' then
    select saldo_inicial_centavos into saldo_inicial_cartao
    from private.contas_financeiras
    where proprietario_id = identificador_proprietario and id = movimentacao_atual.conta_id;
    if not private.cartao_mantem_saldo_valido(
      identificador_proprietario, movimentacao_atual.conta_id, saldo_inicial_cartao
    ) then
      raise exception 'A exclusão deixaria um pagamento maior que a dívida do cartão.' using errcode = '23514';
    end if;
  end if;

  if not private.saldos_contas_arquivadas_validos(
    identificador_proprietario, array[movimentacao_atual.conta_id]
  ) then
    raise exception 'A exclusão precisa manter em zero o saldo da conta arquivada.' using errcode = '23514';
  end if;
end;
$$;

create or replace function public.listar_movimentacoes()
returns table (
  id uuid,
  tipo text,
  valor_centavos bigint,
  data_movimentacao date,
  conta_id uuid,
  nome_conta text,
  categoria_id uuid,
  nome_categoria text,
  conta_origem_id uuid,
  cartao_destino_id uuid,
  descricao text,
  data_criacao timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select movimento.id, movimento.tipo, movimento.valor_centavos,
    movimento.data_movimentacao, movimento.conta_id, conta.nome,
    movimento.categoria_id, categoria.nome, movimento.conta_origem_id,
    movimento.cartao_destino_id, movimento.descricao, movimento.data_criacao
  from private.movimentacoes as movimento
  left join private.contas_financeiras as conta
    on conta.proprietario_id = movimento.proprietario_id and conta.id = movimento.conta_id
  left join private.categorias as categoria
    on categoria.proprietario_id = movimento.proprietario_id and categoria.id = movimento.categoria_id
  where movimento.proprietario_id = auth.uid()
  order by movimento.data_movimentacao desc, movimento.data_criacao desc, movimento.id desc;
$$;

revoke all on function public.criar_movimentacao(text, bigint, date, uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.editar_movimentacao(uuid, text, bigint, date, uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.excluir_movimentacao(uuid) from public, anon, authenticated;
revoke all on function public.listar_movimentacoes() from public, anon, authenticated;

grant execute on function public.criar_movimentacao(text, bigint, date, uuid, uuid, text) to authenticated;
grant execute on function public.editar_movimentacao(uuid, text, bigint, date, uuid, uuid, text) to authenticated;
grant execute on function public.excluir_movimentacao(uuid) to authenticated;
grant execute on function public.listar_movimentacoes() to authenticated;
