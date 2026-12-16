create schema if not exists private;

revoke all on schema private from public, anon, authenticated;

create table private.perfis (
  id uuid primary key references auth.users (id) on delete cascade,
  nome text not null check (length(btrim(nome)) between 1 and 120),
  data_criacao timestamptz not null default now()
);

create table private.contas_financeiras (
  id uuid primary key default gen_random_uuid(),
  proprietario_id uuid not null references auth.users (id) on delete cascade,
  nome text not null check (length(btrim(nome)) between 1 and 80),
  tipo text not null check (tipo in ('conta_corrente', 'carteira', 'cartao_credito', 'investimento')),
  saldo_inicial_centavos bigint not null default 0
    check (saldo_inicial_centavos between 0 and 99999999999),
  arquivada_em timestamptz,
  data_criacao timestamptz not null default now(),
  constraint contas_financeiras_proprietario_id_id_unico unique (proprietario_id, id)
);

create table private.categorias (
  id uuid primary key default gen_random_uuid(),
  proprietario_id uuid not null references auth.users (id) on delete cascade,
  nome text not null check (length(btrim(nome)) between 1 and 80),
  tipo text not null check (tipo in ('receita', 'despesa')),
  padrao boolean not null default false,
  arquivada_em timestamptz,
  data_criacao timestamptz not null default now(),
  constraint categorias_proprietario_id_id_unico unique (proprietario_id, id)
);

create unique index categorias_nome_ativo_unico
  on private.categorias (proprietario_id, tipo, lower(btrim(nome)))
  where arquivada_em is null;

create table private.movimentacoes (
  id uuid primary key default gen_random_uuid(),
  proprietario_id uuid not null references auth.users (id) on delete cascade,
  tipo text not null check (tipo in ('receita', 'despesa', 'compra_cartao', 'pagamento_cartao')),
  valor_centavos bigint not null check (valor_centavos between 1 and 99999999999),
  data_movimentacao date not null check (data_movimentacao <= (now() at time zone 'America/Sao_Paulo')::date),
  conta_id uuid,
  categoria_id uuid,
  conta_origem_id uuid,
  cartao_destino_id uuid,
  descricao text check (descricao is null or length(btrim(descricao)) <= 200),
  data_criacao timestamptz not null default now(),
  constraint movimentacoes_proprietario_id_id_unico unique (proprietario_id, id),
  constraint movimentacoes_conta_do_proprietario_fk
    foreign key (proprietario_id, conta_id)
    references private.contas_financeiras (proprietario_id, id) on delete restrict,
  constraint movimentacoes_categoria_do_proprietario_fk
    foreign key (proprietario_id, categoria_id)
    references private.categorias (proprietario_id, id) on delete restrict,
  constraint movimentacoes_origem_do_proprietario_fk
    foreign key (proprietario_id, conta_origem_id)
    references private.contas_financeiras (proprietario_id, id) on delete restrict,
  constraint movimentacoes_cartao_do_proprietario_fk
    foreign key (proprietario_id, cartao_destino_id)
    references private.contas_financeiras (proprietario_id, id) on delete restrict,
  constraint movimentacoes_campos_por_tipo_ck check (
    (tipo in ('receita', 'despesa') and conta_id is not null and categoria_id is not null
      and conta_origem_id is null and cartao_destino_id is null)
    or (tipo = 'compra_cartao' and conta_id is not null and categoria_id is not null
      and conta_origem_id is null and cartao_destino_id is null)
    or (tipo = 'pagamento_cartao' and conta_id is null and categoria_id is null
      and conta_origem_id is not null and cartao_destino_id is not null
      and conta_origem_id <> cartao_destino_id)
  )
);

create index contas_financeiras_proprietario_idx
  on private.contas_financeiras (proprietario_id, data_criacao desc);
create index categorias_proprietario_idx
  on private.categorias (proprietario_id, tipo, data_criacao);
create index movimentacoes_proprietario_data_idx
  on private.movimentacoes (proprietario_id, data_movimentacao desc, id desc);
create index movimentacoes_categoria_idx
  on private.movimentacoes (proprietario_id, categoria_id, data_movimentacao desc)
  where categoria_id is not null;
create index movimentacoes_conta_idx
  on private.movimentacoes (proprietario_id, conta_id, data_movimentacao desc)
  where conta_id is not null;
create index movimentacoes_pagamento_contas_idx
  on private.movimentacoes (proprietario_id, conta_origem_id, cartao_destino_id, data_movimentacao desc)
  where tipo = 'pagamento_cartao';

alter table private.perfis enable row level security;
alter table private.contas_financeiras enable row level security;
alter table private.categorias enable row level security;
alter table private.movimentacoes enable row level security;

create policy perfis_proprietario on private.perfis
  for all to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy contas_financeiras_proprietario on private.contas_financeiras
  for all to authenticated
  using (proprietario_id = (select auth.uid()))
  with check (proprietario_id = (select auth.uid()));

create policy categorias_proprietario on private.categorias
  for all to authenticated
  using (proprietario_id = (select auth.uid()))
  with check (proprietario_id = (select auth.uid()));

create policy movimentacoes_proprietario on private.movimentacoes
  for all to authenticated
  using (proprietario_id = (select auth.uid()))
  with check (proprietario_id = (select auth.uid()));

revoke all on all tables in schema private from public, anon, authenticated;
alter default privileges in schema private revoke all on tables from public, anon, authenticated;
