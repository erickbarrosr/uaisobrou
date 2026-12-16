import { Injectable, inject } from '@angular/core';
import { SupabaseService } from '../core/supabase.service';

export type TipoConta = 'conta_corrente' | 'carteira' | 'cartao_credito' | 'investimento';

export interface ContaFinanceira {
  id: string;
  nome: string;
  tipo: TipoConta;
  saldo_inicial_centavos: number;
  saldo_atual_centavos: number;
  arquivada_em: string | null;
  data_criacao: string;
}

@Injectable({ providedIn: 'root' })
export class ContasService {
  private readonly supabase = inject(SupabaseService);

  async listar(): Promise<ContaFinanceira[]> {
    const { data, error } = await this.obterCliente().rpc('listar_contas');
    if (error) throw error;
    return (data ?? []) as ContaFinanceira[];
  }

  async criar(nome: string, tipo: TipoConta, saldoInicialCentavos: number): Promise<void> {
    const { error } = await this.obterCliente().rpc('criar_conta', {
      nome_conta: nome,
      tipo_conta: tipo,
      saldo_inicial_centavos: saldoInicialCentavos,
    });
    if (error) throw error;
  }

  async editar(conta: ContaFinanceira, nome: string, tipo: TipoConta, saldoInicialCentavos: number): Promise<void> {
    const { error } = await this.obterCliente().rpc('editar_conta', {
      identificador_conta: conta.id,
      nome_conta: nome,
      tipo_conta: tipo,
      novo_saldo_inicial_centavos: saldoInicialCentavos,
    });
    if (error) throw error;
  }

  async excluir(conta: ContaFinanceira): Promise<void> {
    const { error } = await this.obterCliente().rpc('excluir_conta', { identificador_conta: conta.id });
    if (error) throw error;
  }

  async arquivar(conta: ContaFinanceira): Promise<void> {
    const { error } = await this.obterCliente().rpc('arquivar_conta', { identificador_conta: conta.id });
    if (error) throw error;
  }

  async reativar(conta: ContaFinanceira): Promise<void> {
    const { error } = await this.obterCliente().rpc('reativar_conta', { identificador_conta: conta.id });
    if (error) throw error;
  }

  private obterCliente() {
    if (!this.supabase.cliente) throw new Error('A conexão com os serviços financeiros não está configurada.');
    return this.supabase.cliente;
  }
}
