import { Injectable, inject } from '@angular/core';
import { SupabaseService } from '../core/supabase.service';

export interface MesFinanceiro {
  mes: string;
  receitas_centavos: number;
  despesas_centavos: number;
}

export interface GastoCategoria {
  nome: string;
  valor_centavos: number;
}

export interface MovimentacaoRecente {
  id: string;
  tipo: 'receita' | 'despesa' | 'compra_cartao' | 'pagamento_cartao';
  valor_centavos: number;
  data_movimentacao: string;
  descricao: string | null;
  nome_categoria: string | null;
  nome_conta: string | null;
}

export interface VisaoFinanceira {
  saldo_total_centavos: number;
  receitas_mes_centavos: number;
  despesas_mes_centavos: number;
  gastos_por_categoria: GastoCategoria[];
  serie_mensal: MesFinanceiro[];
  movimentacoes_recentes: MovimentacaoRecente[];
}

@Injectable({ providedIn: 'root' })
export class VisaoFinanceiraService {
  private readonly supabase = inject(SupabaseService);

  async obter(inicioPeriodo: string, fimPeriodo: string, quantidadeMeses = 6, mesCategoria?: string): Promise<VisaoFinanceira> {
    if (!this.supabase.cliente) throw new Error('A conexão com os serviços financeiros não está configurada.');
    const { data, error } = await this.supabase.cliente.rpc('obter_visao_financeira', {
      inicio_periodo: inicioPeriodo,
      fim_periodo: fimPeriodo,
      quantidade_meses: quantidadeMeses,
      limite_movimentacoes: 6,
      mes_categoria: mesCategoria ?? null,
    });
    if (error) throw error;
    return data as VisaoFinanceira;
  }
}
