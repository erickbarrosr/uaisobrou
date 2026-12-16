import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { CategoriaFinanceira, CategoriasService, TipoCategoria } from './categorias.service';

@Component({
  selector: 'app-categorias',
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './categorias.component.html',
  styleUrl: './categorias.component.scss',
})
export class CategoriasComponent {
  private readonly construtorFormulario = inject(FormBuilder).nonNullable;
  private readonly servicoCategorias = inject(CategoriasService);

  readonly categorias = signal<CategoriaFinanceira[]>([]);
  readonly carregando = signal(true);
  readonly salvando = signal(false);
  readonly erro = signal('');
  readonly mensagem = signal('');
  readonly categoriaEmEdicao = signal<string | null>(null);
  readonly formulario = this.construtorFormulario.group({
    nome: ['', [Validators.required, Validators.maxLength(80)]],
    tipo: ['despesa' as TipoCategoria, Validators.required],
  });

  constructor() {
    void this.atualizarCategorias();
  }

  async atualizarCategorias(): Promise<void> {
    this.erro.set('');
    try {
      this.categorias.set(await this.servicoCategorias.listar());
    } catch {
      this.erro.set('Não foi possível carregar suas categorias. Atualize a página e tente novamente.');
    } finally {
      this.carregando.set(false);
    }
  }

  async salvar(): Promise<void> {
    this.erro.set('');
    this.mensagem.set('');
    if (this.formulario.invalid) {
      this.formulario.markAllAsTouched();
      this.erro.set('Informe um nome com até 80 caracteres e escolha o tipo.');
      return;
    }

    const valores = this.formulario.getRawValue();
    this.salvando.set(true);
    try {
      const identificador = this.categoriaEmEdicao();
      if (identificador) {
        const categoria = this.categorias().find((item) => item.id === identificador);
        if (!categoria) return;
        await this.servicoCategorias.editar(categoria, valores.nome.trim(), valores.tipo);
        this.mensagem.set('Categoria atualizada.');
      } else {
        await this.servicoCategorias.criar(valores.nome.trim(), valores.tipo);
        this.mensagem.set('Categoria adicionada.');
      }
      this.cancelarEdicao();
      await this.atualizarCategorias();
    } catch {
      this.erro.set('Já existe uma categoria ativa com esse nome, ou a alteração não combina com o histórico.');
    } finally {
      this.salvando.set(false);
    }
  }

  editar(categoria: CategoriaFinanceira): void {
    if (categoria.arquivada_em) return;
    this.categoriaEmEdicao.set(categoria.id);
    this.formulario.setValue({ nome: categoria.nome, tipo: categoria.tipo });
    this.erro.set('');
    this.mensagem.set('');
  }

  cancelarEdicao(): void {
    this.categoriaEmEdicao.set(null);
    this.formulario.reset({ nome: '', tipo: 'despesa' });
  }

  async remover(categoria: CategoriaFinanceira): Promise<void> {
    this.erro.set('');
    try {
      const resultado = await this.servicoCategorias.remover(categoria);
      this.mensagem.set(resultado === 'arquivada'
        ? 'Categoria arquivada. Ela continua no histórico e nos filtros.'
        : 'Categoria excluída.');
      await this.atualizarCategorias();
    } catch {
      this.erro.set('Não foi possível remover esta categoria. Tente novamente.');
    }
  }

  async reativar(categoria: CategoriaFinanceira): Promise<void> {
    this.erro.set('');
    try {
      await this.servicoCategorias.reativar(categoria);
      this.mensagem.set('Categoria reativada e disponível para novos lançamentos.');
      await this.atualizarCategorias();
    } catch {
      this.erro.set('Já existe uma categoria ativa com esse nome. Renomeie a categoria antes de reativá-la.');
    }
  }

  contarPorTipo(tipo: TipoCategoria): number {
    return this.categorias().filter((categoria) => categoria.tipo === tipo).length;
  }
}
