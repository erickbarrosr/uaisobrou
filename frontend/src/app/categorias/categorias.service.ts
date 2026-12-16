import { Injectable, inject } from '@angular/core';
import { SupabaseService } from '../core/supabase.service';

export type TipoCategoria = 'receita' | 'despesa';

export interface CategoriaFinanceira {
  id: string;
  nome: string;
  tipo: TipoCategoria;
  padrao: boolean;
  arquivada_em: string | null;
  data_criacao: string;
}

@Injectable({ providedIn: 'root' })
export class CategoriasService {
  private readonly supabase = inject(SupabaseService);

  async listar(): Promise<CategoriaFinanceira[]> {
    const { data, error } = await this.obterCliente().rpc('listar_categorias');
    if (error) throw error;
    return (data ?? []) as CategoriaFinanceira[];
  }

  async criar(nome: string, tipo: TipoCategoria): Promise<void> {
    const { error } = await this.obterCliente().rpc('criar_categoria', {
      nome_categoria: nome,
      tipo_categoria: tipo,
    });
    if (error) throw error;
  }

  async editar(categoria: CategoriaFinanceira, nome: string, tipo: TipoCategoria): Promise<void> {
    const { error } = await this.obterCliente().rpc('editar_categoria', {
      identificador_categoria: categoria.id,
      novo_nome_categoria: nome,
      novo_tipo_categoria: tipo,
    });
    if (error) throw error;
  }

  async remover(categoria: CategoriaFinanceira): Promise<'arquivada' | 'excluida'> {
    const { data, error } = await this.obterCliente().rpc('remover_categoria', {
      identificador_categoria: categoria.id,
    });
    if (error) throw error;
    return data;
  }

  async reativar(categoria: CategoriaFinanceira): Promise<void> {
    const { error } = await this.obterCliente().rpc('reativar_categoria', {
      identificador_categoria: categoria.id,
    });
    if (error) throw error;
  }

  private obterCliente() {
    if (!this.supabase.cliente) throw new Error('A conexão com os serviços financeiros não está configurada.');
    return this.supabase.cliente;
  }
}
