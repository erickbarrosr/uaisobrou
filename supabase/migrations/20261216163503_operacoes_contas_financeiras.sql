create or replace function private.calcular_saldo_conta(
  identificador_proprietario uuid,
  identificador_conta uuid,
  data_consulta date
)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select conta.saldo_inicial_centavos + coalesce(sum(
    case
      when conta.tipo = 'cartao_credito' and movimento.tipo = 'compra_cartao'
        and movimento.conta_id = conta.id then movimento.valor_centavos
      when conta.tipo = 'cartao_credito' and movimento.tipo = 'pagamento_cartao'
        and movimento.cartao_destino_id = conta.id then -movimento.valor_centavos
      when conta.tipo <> 'cartao_credito' and movimento.tipo = 'receita'
        and movimento.conta_id = conta.id then movimento.valor_centavos
      when conta.tipo <> 'cartao_credito' and movimento.tipo = 'despesa'
        and movimento.conta_id = conta.id then -movimento.valor_centavos
      when conta.tipo <> 'cartao_credito' and movimento.tipo = 'pagamento_cartao'
        and movimento.conta_origem_id = conta.id then -movimento.valor_centavos
      else 0
    end
  ), 0)::bigint
  from private.contas_financeiras as conta
  left join private.movimentacoes as movimento
    on movimento.proprietario_id = conta.proprietario_id
    and movimento.data_movimentacao <= data_consulta
    and (
      movimento.conta_id = conta.id
      or movimento.conta_origem_id = conta.id
      or movimento.cartao_destino_id = conta.id
    )
  where conta.proprietario_id = identificador_proprietario
    and conta.id = identificador_conta
  group by conta.id, conta.tipo, conta.saldo_inicial_centavos;
$$;

revoke all on function private.calcular_saldo_conta(uuid, uuid, date) from public, anon, authenticated;

create or replace function private.cartao_mantem_saldo_valido(
  identificador_proprietario uuid,
  identificador_cartao uuid,
  saldo_inicial_centavos bigint
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  with movimentos_por_dia as (
    select movimento.data_movimentacao,
      sum(case
        when movimento.tipo = 'compra_cartao' and movimento.conta_id = identificador_cartao
          then movimento.valor_centavos
        when movimento.tipo = 'pagamento_cartao' and movimento.cartao_destino_id = identificador_cartao
          then -movimento.valor_centavos
        else 0
      end) as variacao_centavos
    from private.movimentacoes as movimento
    where movimento.proprietario_id = identificador_proprietario
      and (movimento.conta_id = identificador_cartao or movimento.cartao_destino_id = identificador_cartao)
    group by movimento.data_movimentacao
  ),
  saldos_por_dia as (
    select saldo_inicial_centavos
      + sum(variacao_centavos) over (order by data_movimentacao rows between unbounded preceding and current row)
      as saldo_centavos
    from movimentos_por_dia
  )
  select coalesce(bool_and(saldo_centavos >= 0), true)
  from saldos_por_dia;
$$;

revoke all on function private.cartao_mantem_saldo_valido(uuid, uuid, bigint) from public, anon, authenticated;

create or replace function public.listar_contas()
returns table (
  id uuid,
  nome text,
  tipo text,
  saldo_inicial_centavos bigint,
  saldo_atual_centavos bigint,
  arquivada_em timestamptz,
  data_criacao timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select conta.id, conta.nome, conta.tipo, conta.saldo_inicial_centavos,
    private.calcular_saldo_conta(
      auth.uid(), conta.id, (now() at time zone 'America/Sao_Paulo')::date
    ), conta.arquivada_em, conta.data_criacao
  from private.contas_financeiras as conta
  where conta.proprietario_id = auth.uid()
  order by conta.arquivada_em nulls first, conta.data_criacao, conta.id;
$$;

create or replace function public.criar_conta(
  nome_conta text,
  tipo_conta text,
  saldo_inicial_centavos bigint
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  identificador_conta uuid;
  nome_normalizado text := btrim(nome_conta);
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;

  if nome_normalizado is null or nome_normalizado = '' or length(nome_normalizado) > 80 then
    raise exception 'O nome da conta deve ter até 80 caracteres.' using errcode = '22023';
  end if;

  if tipo_conta not in ('conta_corrente', 'carteira', 'cartao_credito', 'investimento') then
    raise exception 'Tipo de conta inválido.' using errcode = '22023';
  end if;

  if saldo_inicial_centavos not between 0 and 99999999999 then
    raise exception 'O saldo inicial está fora do limite permitido.' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));

  insert into private.contas_financeiras (proprietario_id, nome, tipo, saldo_inicial_centavos)
  values (identificador_proprietario, nome_normalizado, tipo_conta, saldo_inicial_centavos)
  returning id into identificador_conta;

  return identificador_conta;
end;
$$;

create or replace function public.editar_conta(
  identificador_conta uuid,
  nome_conta text,
  tipo_conta text,
  novo_saldo_inicial_centavos bigint
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  conta_atual private.contas_financeiras%rowtype;
  nome_normalizado text := btrim(nome_conta);
  possui_historico boolean;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;

  if nome_normalizado is null or nome_normalizado = '' or length(nome_normalizado) > 80 then
    raise exception 'O nome da conta deve ter até 80 caracteres.' using errcode = '22023';
  end if;

  if tipo_conta not in ('conta_corrente', 'carteira', 'cartao_credito', 'investimento') then
    raise exception 'Tipo de conta inválido.' using errcode = '22023';
  end if;

  if novo_saldo_inicial_centavos not between 0 and 99999999999 then
    raise exception 'O saldo inicial está fora do limite permitido.' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));

  select * into conta_atual
  from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = identificador_conta
  for update;

  if not found then
    raise exception 'Conta não encontrada.' using errcode = 'P0002';
  end if;

  if conta_atual.arquivada_em is not null then
    raise exception 'Reative a conta antes de editá-la.' using errcode = '23514';
  end if;

  select exists (
    select 1 from private.movimentacoes as movimento
    where movimento.proprietario_id = identificador_proprietario
      and (movimento.conta_id = identificador_conta
        or movimento.conta_origem_id = identificador_conta
        or movimento.cartao_destino_id = identificador_conta)
  ) into possui_historico;

  if conta_atual.tipo <> tipo_conta
    and (possui_historico or conta_atual.saldo_inicial_centavos <> 0) then
    raise exception 'Não é possível mudar o tipo de uma conta com saldo inicial ou histórico.'
      using errcode = '23514';
  end if;

  if tipo_conta = 'cartao_credito'
    and not private.cartao_mantem_saldo_valido(
      identificador_proprietario, identificador_conta, novo_saldo_inicial_centavos
    ) then
    raise exception 'O saldo inicial deixaria a dívida do cartão negativa em uma data do histórico.'
      using errcode = '23514';
  end if;

  update private.contas_financeiras
  set nome = nome_normalizado,
      tipo = tipo_conta,
      saldo_inicial_centavos = novo_saldo_inicial_centavos
  where proprietario_id = identificador_proprietario and id = identificador_conta;
end;
$$;

create or replace function public.excluir_conta(identificador_conta uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  conta_atual private.contas_financeiras%rowtype;
  possui_historico boolean;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));

  select * into conta_atual
  from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = identificador_conta
  for update;

  if not found then
    raise exception 'Conta não encontrada.' using errcode = 'P0002';
  end if;

  select exists (
    select 1 from private.movimentacoes as movimento
    where movimento.proprietario_id = identificador_proprietario
      and (movimento.conta_id = identificador_conta
        or movimento.conta_origem_id = identificador_conta
        or movimento.cartao_destino_id = identificador_conta)
  ) into possui_historico;

  if possui_historico or conta_atual.saldo_inicial_centavos <> 0 then
    raise exception 'Contas com histórico ou posição inicial devem ser arquivadas.' using errcode = '23514';
  end if;

  delete from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = identificador_conta;
end;
$$;

create or replace function public.arquivar_conta(identificador_conta uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  conta_atual private.contas_financeiras%rowtype;
  saldo_atual bigint;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(identificador_proprietario::text, 0));

  select * into conta_atual
  from private.contas_financeiras
  where proprietario_id = identificador_proprietario and id = identificador_conta
  for update;

  if not found then
    raise exception 'Conta não encontrada.' using errcode = 'P0002';
  end if;

  saldo_atual := private.calcular_saldo_conta(
    identificador_proprietario, identificador_conta,
    (now() at time zone 'America/Sao_Paulo')::date
  );

  if saldo_atual <> 0 then
    raise exception 'Zere o saldo ou a dívida antes de arquivar a conta.' using errcode = '23514';
  end if;

  update private.contas_financeiras
  set arquivada_em = now()
  where proprietario_id = identificador_proprietario and id = identificador_conta;
end;
$$;

create or replace function public.reativar_conta(identificador_conta uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;

  update private.contas_financeiras
  set arquivada_em = null
  where proprietario_id = auth.uid() and id = identificador_conta;

  if not found then
    raise exception 'Conta não encontrada.' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.listar_contas() from public, anon, authenticated;
revoke all on function public.criar_conta(text, text, bigint) from public, anon, authenticated;
revoke all on function public.editar_conta(uuid, text, text, bigint) from public, anon, authenticated;
revoke all on function public.excluir_conta(uuid) from public, anon, authenticated;
revoke all on function public.arquivar_conta(uuid) from public, anon, authenticated;
revoke all on function public.reativar_conta(uuid) from public, anon, authenticated;

grant execute on function public.listar_contas() to authenticated;
grant execute on function public.criar_conta(text, text, bigint) to authenticated;
grant execute on function public.editar_conta(uuid, text, text, bigint) to authenticated;
grant execute on function public.excluir_conta(uuid) to authenticated;
grant execute on function public.arquivar_conta(uuid) to authenticated;
grant execute on function public.reativar_conta(uuid) to authenticated;
