create or replace function public.buscar_movimentacoes(
  inicio_periodo date default null,
  fim_periodo date default null,
  identificador_categoria uuid default null,
  identificador_conta uuid default null,
  tipo_filtro text default null,
  termo_busca text default null,
  limite_resultados integer default 20,
  deslocamento_resultados integer default 0
)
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
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if tipo_filtro is not null and tipo_filtro not in ('receita', 'despesa', 'compra_cartao', 'pagamento_cartao') then
    raise exception 'Tipo de movimentação inválido.' using errcode = '22023';
  end if;
  if limite_resultados not between 1 and 100 then
    raise exception 'A quantidade por página deve estar entre 1 e 100.' using errcode = '22023';
  end if;
  if deslocamento_resultados < 0 then
    raise exception 'O número da página é inválido.' using errcode = '22023';
  end if;
  if inicio_periodo is not null and fim_periodo is not null and inicio_periodo > fim_periodo then
    raise exception 'O início do período precisa ser anterior ao fim.' using errcode = '22023';
  end if;

  return query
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
    and (inicio_periodo is null or movimento.data_movimentacao >= inicio_periodo)
    and (fim_periodo is null or movimento.data_movimentacao <= fim_periodo)
    and (identificador_categoria is null or movimento.categoria_id = identificador_categoria)
    and (identificador_conta is null or movimento.conta_id = identificador_conta
      or movimento.conta_origem_id = identificador_conta
      or movimento.cartao_destino_id = identificador_conta)
    and (tipo_filtro is null or movimento.tipo = tipo_filtro
      or (tipo_filtro = 'despesa' and movimento.tipo = 'compra_cartao'))
    and (nullif(btrim(termo_busca), '') is null
      or pg_catalog.strpos(pg_catalog.lower(coalesce(movimento.descricao, '')),
        pg_catalog.lower(btrim(termo_busca))) > 0)
  order by movimento.data_movimentacao desc, movimento.data_criacao desc, movimento.id desc
  limit limite_resultados offset deslocamento_resultados;
end;
$$;

revoke all on function public.buscar_movimentacoes(date, date, uuid, uuid, text, text, integer, integer) from public, anon, authenticated;
revoke all on function public.listar_movimentacoes() from public, anon, authenticated;
grant execute on function public.buscar_movimentacoes(date, date, uuid, uuid, text, text, integer, integer) to authenticated;
