create or replace function public.obter_visao_financeira(
  inicio_periodo date,
  fim_periodo date,
  quantidade_meses integer default 6,
  limite_movimentacoes integer default 6,
  mes_categoria date default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  identificador_proprietario uuid := auth.uid();
  inicio_mes_periodo date := date_trunc('month', inicio_periodo)::date;
  fim_mes_exclusivo date := (date_trunc('month', fim_periodo) + interval '1 month')::date;
  resultado jsonb;
begin
  if identificador_proprietario is null then
    raise exception 'Sessão necessária.' using errcode = '42501';
  end if;
  if inicio_periodo is null or fim_periodo is null or inicio_periodo > fim_periodo then
    raise exception 'Período inválido.' using errcode = '22023';
  end if;
  if quantidade_meses < 1 or quantidade_meses > 24 or limite_movimentacoes < 1 or limite_movimentacoes > 20 then
    raise exception 'Limite inválido.' using errcode = '22023';
  end if;

  with meses as (
    select valor_serie::date as inicio_mes
    from generate_series(
      date_trunc('month', fim_periodo)::timestamp - make_interval(months => quantidade_meses - 1),
      date_trunc('month', fim_periodo)::timestamp,
      interval '1 month'
    ) as serie(valor_serie)
  ),
  movimentacoes_periodo as (
    select movimento.*, categoria.nome as nome_categoria
    from private.movimentacoes as movimento
    left join private.categorias as categoria
      on categoria.proprietario_id = movimento.proprietario_id and categoria.id = movimento.categoria_id
    where movimento.proprietario_id = identificador_proprietario
      and movimento.data_movimentacao >= least(
        inicio_mes_periodo,
        (date_trunc('month', fim_periodo)::date - make_interval(months => quantidade_meses - 1))::date
      )
      and movimento.data_movimentacao < fim_mes_exclusivo
  ),
  gastos_por_categoria as (
    select nome_categoria, sum(valor_centavos)::bigint as valor_centavos
    from movimentacoes_periodo
    where data_movimentacao >= coalesce(date_trunc('month', mes_categoria)::date, inicio_periodo)
      and data_movimentacao < coalesce(date_trunc('month', mes_categoria)::date + interval '1 month', fim_periodo + 1)
      and tipo in ('despesa', 'compra_cartao')
    group by nome_categoria
  ),
  saldos as (
    select coalesce(sum(
      case when conta.tipo = 'cartao_credito' then -saldo.valor else saldo.valor end
    ), 0)::bigint as total
    from private.contas_financeiras as conta
    cross join lateral (
      select private.calcular_saldo_conta(
        identificador_proprietario, conta.id, (now() at time zone 'America/Sao_Paulo')::date
      ) as valor
    ) as saldo
    where conta.proprietario_id = identificador_proprietario
  ),
  resumo_mes as (
    select
      coalesce(sum(valor_centavos) filter (where tipo = 'receita'), 0)::bigint as receitas,
      coalesce(sum(valor_centavos) filter (where tipo in ('despesa', 'compra_cartao')), 0)::bigint as despesas
    from movimentacoes_periodo
    where data_movimentacao >= inicio_periodo and data_movimentacao <= fim_periodo
  ),
  serie_mensal as (
    select meses.inicio_mes,
      coalesce(sum(movimento.valor_centavos) filter (where movimento.tipo = 'receita'), 0)::bigint as receitas,
      coalesce(sum(movimento.valor_centavos) filter (where movimento.tipo in ('despesa', 'compra_cartao')), 0)::bigint as despesas
    from meses
    left join movimentacoes_periodo as movimento
      on movimento.data_movimentacao >= meses.inicio_mes
      and movimento.data_movimentacao < meses.inicio_mes + interval '1 month'
    group by meses.inicio_mes
  ),
  recentes as (
    select jsonb_agg(jsonb_build_object(
      'id', movimento.id,
      'tipo', movimento.tipo,
      'valor_centavos', movimento.valor_centavos,
      'data_movimentacao', movimento.data_movimentacao,
      'descricao', movimento.descricao,
      'nome_categoria', movimento.nome_categoria,
      'nome_conta', coalesce(conta.nome, origem.nome || ' → ' || cartao.nome)
    ) order by movimento.data_movimentacao desc, movimento.data_criacao desc, movimento.id desc) as itens
    from (
      select movimento.*, categoria.nome as nome_categoria
      from private.movimentacoes as movimento
      left join private.categorias as categoria
        on categoria.proprietario_id = movimento.proprietario_id and categoria.id = movimento.categoria_id
      where movimento.proprietario_id = identificador_proprietario
      order by movimento.data_movimentacao desc, movimento.data_criacao desc, movimento.id desc
      limit limite_movimentacoes
    ) as movimento
    left join private.contas_financeiras as conta on conta.proprietario_id = movimento.proprietario_id and conta.id = movimento.conta_id
    left join private.contas_financeiras as origem on origem.proprietario_id = movimento.proprietario_id and origem.id = movimento.conta_origem_id
    left join private.contas_financeiras as cartao on cartao.proprietario_id = movimento.proprietario_id and cartao.id = movimento.cartao_destino_id
  )
  select jsonb_build_object(
    'saldo_total_centavos', saldos.total,
    'receitas_mes_centavos', resumo_mes.receitas,
    'despesas_mes_centavos', resumo_mes.despesas,
    'gastos_por_categoria', coalesce((select jsonb_agg(jsonb_build_object('nome', nome_categoria, 'valor_centavos', valor_centavos) order by valor_centavos desc, nome_categoria) from gastos_por_categoria), '[]'::jsonb),
    'serie_mensal', coalesce((select jsonb_agg(jsonb_build_object('mes', inicio_mes, 'receitas_centavos', receitas, 'despesas_centavos', despesas) order by inicio_mes) from serie_mensal), '[]'::jsonb),
    'movimentacoes_recentes', coalesce(recentes.itens, '[]'::jsonb)
  ) into resultado
  from saldos cross join resumo_mes cross join recentes;
  return resultado;
end;
$$;

revoke all on function public.obter_visao_financeira(date, date, integer, integer, date) from public, anon, authenticated;
grant execute on function public.obter_visao_financeira(date, date, integer, integer, date) to authenticated;
