import { Injectable, inject } from '@angular/core';
import { SupabaseService } from '../core/supabase.service';

export type TipoMovimentacao = 'receita' | 'despesa' | 'compra_cartao';
export type TipoFiltroMovimentacao = TipoMovimentacao | 'pagamento_cartao';

export interface FiltrosMovimentacao {
  inicioPeriodo?: string;
  fimPeriodo?: string;
  identificadorCategoria?: string;
  identificadorConta?: string;
  tipo?: TipoFiltroMovimentacao;
  termoBusca?: string;
}

export interface MovimentacaoFinanceira {
  id: string;
  tipo: TipoMovimentacao | 'pagamento_cartao';
  valor_centavos: number;
  data_movimentacao: string;
  conta_id: string | null;
  nome_conta: string | null;
  categoria_id: string | null;
  nome_categoria: string | null;
  conta_origem_id: string | null;
  cartao_destino_id: string | null;
  descricao: string | null;
  data_criacao: string;
}

@Injectable({ providedIn: 'root' })
export class MovimentacoesService {
  private readonly supabase = inject(SupabaseService);

  async listar(
    filtros: FiltrosMovimentacao = {},
    limite = 20,
    deslocamento = 0,
  ): Promise<MovimentacaoFinanceira[]> {
    const { data, error } = await this.obterCliente().rpc('buscar_movimentacoes', {
      inicio_periodo: filtros.inicioPeriodo ?? null,
      fim_periodo: filtros.fimPeriodo ?? null,
      identificador_categoria: filtros.identificadorCategoria ?? null,
      identificador_conta: filtros.identificadorConta ?? null,
      tipo_filtro: filtros.tipo ?? null,
      termo_busca: filtros.termoBusca ?? null,
      limite_resultados: limite,
      deslocamento_resultados: deslocamento,
    });
    if (error) throw error;
    return (data ?? []) as MovimentacaoFinanceira[];
  }

  async criar(
    identificadorSolicitacao: string,
    tipo: TipoMovimentacao,
    valorCentavos: number,
    dataMovimentacao: string,
    identificadorConta: string,
    identificadorCategoria: string,
    descricao?: string,
  ): Promise<string> {
    const { data, error } = await this.obterCliente().rpc('criar_movimentacao', {
      id_solicitacao: identificadorSolicitacao,
      tipo_movimentacao: tipo,
      valor_centavos: valorCentavos,
      data_movimentacao: dataMovimentacao,
      identificador_conta: identificadorConta,
      identificador_categoria: identificadorCategoria,
      descricao_movimentacao: descricao?.trim() || null,
    });
    if (error) throw error;
    return data;
  }

  async editar(
    movimentacao: MovimentacaoFinanceira,
    tipo: TipoMovimentacao,
    valorCentavos: number,
    dataMovimentacao: string,
    identificadorConta: string,
    identificadorCategoria: string,
    descricao?: string,
  ): Promise<void> {
    const { error } = await this.obterCliente().rpc('editar_movimentacao', {
      identificador_movimentacao: movimentacao.id,
      novo_tipo_movimentacao: tipo,
      novo_valor_centavos: valorCentavos,
      nova_data_movimentacao: dataMovimentacao,
      novo_identificador_conta: identificadorConta,
      novo_identificador_categoria: identificadorCategoria,
      nova_descricao_movimentacao: descricao?.trim() || null,
    });
    if (error) throw error;
  }

  async excluir(movimentacao: MovimentacaoFinanceira): Promise<void> {
    const { error } = await this.obterCliente().rpc('excluir_movimentacao', {
      identificador_movimentacao: movimentacao.id,
    });
    if (error) throw error;
  }

  async criarPagamento(
    identificadorSolicitacao: string,
    valorCentavos: number,
    dataMovimentacao: string,
    identificadorContaOrigem: string,
    identificadorCartaoDestino: string,
    descricao?: string,
  ): Promise<string> {
    const { data, error } = await this.obterCliente().rpc('criar_pagamento_cartao', {
      id_solicitacao: identificadorSolicitacao,
      valor_centavos: valorCentavos,
      data_movimentacao: dataMovimentacao,
      identificador_conta_origem: identificadorContaOrigem,
      identificador_cartao_destino: identificadorCartaoDestino,
      descricao_movimentacao: descricao?.trim() || null,
    });
    if (error) throw error;
    return data;
  }

  async editarPagamento(
    movimentacao: MovimentacaoFinanceira,
    valorCentavos: number,
    dataMovimentacao: string,
    identificadorContaOrigem: string,
    identificadorCartaoDestino: string,
    descricao?: string,
  ): Promise<void> {
    const { error } = await this.obterCliente().rpc('editar_pagamento_cartao', {
      identificador_movimentacao: movimentacao.id,
      novo_valor_centavos: valorCentavos,
      nova_data_movimentacao: dataMovimentacao,
      novo_identificador_conta_origem: identificadorContaOrigem,
      novo_identificador_cartao_destino: identificadorCartaoDestino,
      nova_descricao_movimentacao: descricao?.trim() || null,
    });
    if (error) throw error;
  }

  async excluirPagamento(movimentacao: MovimentacaoFinanceira): Promise<void> {
    const { error } = await this.obterCliente().rpc('excluir_pagamento_cartao', {
      identificador_movimentacao: movimentacao.id,
    });
    if (error) throw error;
  }

  private obterCliente() {
    if (!this.supabase.cliente) throw new Error('A conexão com os serviços financeiros não está configurada.');
    return this.supabase.cliente;
  }
}
