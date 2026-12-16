create or replace function public.criar_pagamento_cartao(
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
  identificador_movimentacao uuid;
  conta_origem private.contas_financeiras%rowtype;
  cartao_destino private.contas_financeiras%rowtype;
  saldo_devedor bigint;
  descricao_normalizada text := nullif(btrim(descricao_movimentacao), '');
begin
  if identificador_proprietario is null then raise exception 'Sessão necessária.' using errcode = '42501'; end if;
  if valor_centavos not between 1 and 99999999999 then
    raise exception 'O valor do pagamento deve ser positivo e estar dentro do limite permitido.' using errcode = '22023';
  end if;
  if data_movimentacao is null or data_movimentacao > (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'A data não pode ser futura.' using errcode = '22023';
  end if;
  if length(descricao_normalizada) > 200 then raise exception 'A descrição deve ter até 200 caracteres.' using errcode = '22023'; end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into conta_origem from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = identificador_conta_origem for update;
  if not found then raise exception 'Conta de origem não encontrada.' using errcode = 'P0002'; end if;
  if conta_origem.arquivada_em is not null then raise exception 'Reative a conta de origem antes de pagar.' using errcode = '23514'; end if;
  if conta_origem.tipo = 'cartao_credito' then raise exception 'Escolha uma conta que não seja cartão.' using errcode = '23514'; end if;

  select * into cartao_destino from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = identificador_cartao_destino for update;
  if not found then raise exception 'Cartão não encontrado.' using errcode = 'P0002'; end if;
  if cartao_destino.arquivada_em is not null then raise exception 'Reative o cartão antes de pagar.' using errcode = '23514'; end if;
  if cartao_destino.tipo <> 'cartao_credito' then raise exception 'Escolha um cartão de crédito.' using errcode = '23514'; end if;

  saldo_devedor := private.calcular_saldo_conta(
    identificador_proprietario, identificador_cartao_destino, data_movimentacao
  );
  if saldo_devedor <= 0 or valor_centavos > saldo_devedor then
    raise exception 'O pagamento não pode exceder a dívida do cartão na data informada.' using errcode = '23514';
  end if;

  insert into private.movimentacoes (
    proprietario_id, tipo, valor_centavos, data_movimentacao,
    conta_origem_id, cartao_destino_id, descricao
  ) values (
    identificador_proprietario, 'pagamento_cartao', valor_centavos, data_movimentacao,
    identificador_conta_origem, identificador_cartao_destino, descricao_normalizada
  ) returning id into identificador_movimentacao;

  if not private.cartao_mantem_saldo_valido(
    identificador_proprietario, identificador_cartao_destino, cartao_destino.saldo_inicial_centavos
  ) then
    raise exception 'O pagamento cria uma dívida negativa em uma data posterior.' using errcode = '23514';
  end if;
  return identificador_movimentacao;
end;
$$;

create or replace function public.editar_pagamento_cartao(
  identificador_movimentacao uuid,
  novo_valor_centavos bigint,
  nova_data_movimentacao date,
  novo_identificador_conta_origem uuid,
  novo_identificador_cartao_destino uuid,
  nova_descricao_movimentacao text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  pagamento_atual private.movimentacoes%rowtype;
  conta_origem private.contas_financeiras%rowtype;
  cartao_destino private.contas_financeiras%rowtype;
  descricao_normalizada text := nullif(btrim(nova_descricao_movimentacao), '');
begin
  if identificador_proprietario is null then raise exception 'Sessão necessária.' using errcode = '42501'; end if;
  if novo_valor_centavos not between 1 and 99999999999 then
    raise exception 'O valor do pagamento deve ser positivo e estar dentro do limite permitido.' using errcode = '22023';
  end if;
  if nova_data_movimentacao is null or nova_data_movimentacao > (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'A data não pode ser futura.' using errcode = '22023';
  end if;
  if length(descricao_normalizada) > 200 then raise exception 'A descrição deve ter até 200 caracteres.' using errcode = '22023'; end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into pagamento_atual from private.movimentacoes
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao for update;
  if not found or pagamento_atual.tipo <> 'pagamento_cartao' then
    raise exception 'Pagamento de cartão não encontrado.' using errcode = 'P0002';
  end if;

  select * into conta_origem from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = novo_identificador_conta_origem for update;
  if not found then raise exception 'Conta de origem não encontrada.' using errcode = 'P0002'; end if;
  if conta_origem.tipo = 'cartao_credito' then raise exception 'Escolha uma conta que não seja cartão.' using errcode = '23514'; end if;
  if conta_origem.arquivada_em is not null and conta_origem.id <> pagamento_atual.conta_origem_id then
    raise exception 'Reative a nova conta de origem antes de usá-la.' using errcode = '23514';
  end if;

  select * into cartao_destino from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = novo_identificador_cartao_destino for update;
  if not found then raise exception 'Cartão não encontrado.' using errcode = 'P0002'; end if;
  if cartao_destino.tipo <> 'cartao_credito' then raise exception 'Escolha um cartão de crédito.' using errcode = '23514'; end if;
  if cartao_destino.arquivada_em is not null and cartao_destino.id <> pagamento_atual.cartao_destino_id then
    raise exception 'Reative o novo cartão antes de usá-lo.' using errcode = '23514';
  end if;

  update private.movimentacoes
  set valor_centavos = novo_valor_centavos,
      data_movimentacao = nova_data_movimentacao,
      conta_origem_id = novo_identificador_conta_origem,
      cartao_destino_id = novo_identificador_cartao_destino,
      descricao = descricao_normalizada
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao;

  if not private.cartao_mantem_saldo_valido(
    identificador_proprietario, pagamento_atual.cartao_destino_id,
    (select saldo_inicial_centavos from private.contas_financeiras
     where proprietario_id = identificador_proprietario and id = pagamento_atual.cartao_destino_id)
  ) then
    raise exception 'A alteração deixa a dívida negativa no cartão anterior.' using errcode = '23514';
  end if;
  if novo_identificador_cartao_destino <> pagamento_atual.cartao_destino_id
    and not private.cartao_mantem_saldo_valido(
      identificador_proprietario, novo_identificador_cartao_destino, cartao_destino.saldo_inicial_centavos
    ) then
    raise exception 'A alteração deixa a dívida negativa no novo cartão.' using errcode = '23514';
  end if;
  if not private.saldos_contas_arquivadas_validos(
    identificador_proprietario, array[pagamento_atual.conta_origem_id, novo_identificador_conta_origem]
  ) then
    raise exception 'A alteração precisa manter em zero o saldo das contas arquivadas.' using errcode = '23514';
  end if;
end;
$$;

create or replace function public.excluir_pagamento_cartao(identificador_movimentacao uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  pagamento_atual private.movimentacoes%rowtype;
  saldo_inicial_cartao bigint;
begin
  if identificador_proprietario is null then raise exception 'Sessão necessária.' using errcode = '42501'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));
  select * into pagamento_atual from private.movimentacoes
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao for update;
  if not found or pagamento_atual.tipo <> 'pagamento_cartao' then
    raise exception 'Pagamento de cartão não encontrado.' using errcode = 'P0002';
  end if;

  delete from private.movimentacoes
  where proprietario_id = identificador_proprietario and id = identificador_movimentacao;

  select saldo_inicial_centavos into saldo_inicial_cartao from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = pagamento_atual.cartao_destino_id;
  if not private.cartao_mantem_saldo_valido(
    identificador_proprietario, pagamento_atual.cartao_destino_id, saldo_inicial_cartao
  ) then
    raise exception 'A exclusão deixa a dívida negativa em uma data posterior.' using errcode = '23514';
  end if;
  if not private.saldos_contas_arquivadas_validos(
    identificador_proprietario, array[pagamento_atual.conta_origem_id, pagamento_atual.cartao_destino_id]
  ) then
    raise exception 'A exclusão precisa manter em zero o saldo das contas arquivadas.' using errcode = '23514';
  end if;
end;
$$;

revoke all on function public.criar_pagamento_cartao(bigint, date, uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.editar_pagamento_cartao(uuid, bigint, date, uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.excluir_pagamento_cartao(uuid) from public, anon, authenticated;

grant execute on function public.criar_pagamento_cartao(bigint, date, uuid, uuid, text) to authenticated;
grant execute on function public.editar_pagamento_cartao(uuid, bigint, date, uuid, uuid, text) to authenticated;
grant execute on function public.excluir_pagamento_cartao(uuid) to authenticated;
