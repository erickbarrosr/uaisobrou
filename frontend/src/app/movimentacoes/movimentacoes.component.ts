import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ContaFinanceira, ContasService } from '../contas/contas.service';
import { CategoriaFinanceira, CategoriasService, TipoCategoria } from '../categorias/categorias.service';
import {
  FiltrosMovimentacao,
  MovimentacaoFinanceira,
  MovimentacoesService,
  TipoFiltroMovimentacao,
  TipoMovimentacao,
} from './movimentacoes.service';

type TipoFormulario = TipoMovimentacao | 'pagamento_cartao';

@Component({
  selector: 'app-movimentacoes',
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './movimentacoes.component.html',
  styleUrl: './movimentacoes.component.scss',
})
export class MovimentacoesComponent {
  private readonly construtorFormulario = inject(FormBuilder).nonNullable;
  private readonly servicoContas = inject(ContasService);
  private readonly servicoCategorias = inject(CategoriasService);
  private readonly servicoMovimentacoes = inject(MovimentacoesService);
  private readonly limitePagina = 20;

  readonly contas = signal<ContaFinanceira[]>([]);
  readonly categorias = signal<CategoriaFinanceira[]>([]);
  readonly movimentacoes = signal<MovimentacaoFinanceira[]>([]);
  readonly carregando = signal(true);
  readonly carregandoLista = signal(false);
  readonly salvando = signal(false);
  readonly erro = signal('');
  readonly mensagem = signal('');
  readonly podeAvancar = signal(false);
  readonly deslocamentoAtual = signal(0);
  readonly movimentacaoEmEdicao = signal<MovimentacaoFinanceira | null>(null);
  readonly exclusaoEmConfirmacao = signal<string | null>(null);
  readonly idSolicitacaoAtual = signal(crypto.randomUUID());
  readonly hoje = this.dataDeHoje();

  readonly formulario = this.construtorFormulario.group({
    tipo: ['despesa' as TipoFormulario, Validators.required],
    valor: ['', Validators.required],
    data: [this.dataDeHoje(), Validators.required],
    contaId: ['', Validators.required],
    cartaoId: [''],
    categoriaId: [''],
    descricao: ['', Validators.maxLength(200)],
  });

  readonly filtros = this.construtorFormulario.group({
    inicioPeriodo: [''],
    fimPeriodo: [''],
    identificadorCategoria: [''],
    identificadorConta: [''],
    tipo: ['' as '' | TipoFiltroMovimentacao],
    termoBusca: [''],
  });

  readonly tiposFormulario: { valor: TipoFormulario; rotulo: string }[] = [
    { valor: 'despesa', rotulo: 'Despesa' },
    { valor: 'receita', rotulo: 'Receita' },
    { valor: 'compra_cartao', rotulo: 'Compra no cartão' },
    { valor: 'pagamento_cartao', rotulo: 'Pagamento de cartão' },
  ];
  readonly tiposFiltro: { valor: TipoFiltroMovimentacao; rotulo: string }[] = [
    { valor: 'receita', rotulo: 'Receitas' },
    { valor: 'despesa', rotulo: 'Despesas' },
    { valor: 'compra_cartao', rotulo: 'Compras no cartão' },
    { valor: 'pagamento_cartao', rotulo: 'Pagamentos' },
  ];

  constructor() {
    void this.carregarDados();
  }

  async carregarDados(): Promise<void> {
    this.erro.set('');
    try {
      const [contas, categorias] = await Promise.all([
        this.servicoContas.listar(),
        this.servicoCategorias.listar(),
      ]);
      this.contas.set(contas);
      this.categorias.set(categorias);
      const contaInicial = contas.find((conta) => !conta.arquivada_em && conta.tipo !== 'cartao_credito');
      const categoriaInicial = categorias.find((categoria) => !categoria.arquivada_em && categoria.tipo === 'despesa');
      this.formulario.patchValue({ contaId: contaInicial?.id ?? '', categoriaId: categoriaInicial?.id ?? '' });
      await this.atualizarLista();
    } catch {
      this.erro.set('Não foi possível carregar seus dados financeiros. Tente atualizar a página.');
    } finally {
      this.carregando.set(false);
    }
  }

  async atualizarLista(): Promise<void> {
    this.carregandoLista.set(true);
    this.erro.set('');
    try {
      const valores = this.filtros.getRawValue();
      const filtrosAtivos: FiltrosMovimentacao = {
        inicioPeriodo: valores.inicioPeriodo || undefined,
        fimPeriodo: valores.fimPeriodo || undefined,
        identificadorCategoria: valores.identificadorCategoria || undefined,
        identificadorConta: valores.identificadorConta || undefined,
        tipo: valores.tipo || undefined,
        termoBusca: valores.termoBusca || undefined,
      };
      const lista = await this.servicoMovimentacoes.listar(filtrosAtivos, this.limitePagina, this.deslocamentoAtual());
      this.movimentacoes.set(lista);
      this.podeAvancar.set(lista.length === this.limitePagina);
    } catch {
      this.erro.set('Não foi possível carregar o histórico. Confira os filtros e tente novamente.');
    } finally {
      this.carregandoLista.set(false);
    }
  }

  async filtrar(): Promise<void> {
    this.deslocamentoAtual.set(0);
    await this.atualizarLista();
  }

  async mudarPagina(direcao: -1 | 1): Promise<void> {
    const novoDeslocamento = Math.max(0, this.deslocamentoAtual() + direcao * this.limitePagina);
    this.deslocamentoAtual.set(novoDeslocamento);
    await this.atualizarLista();
  }

  async salvar(): Promise<void> {
    this.erro.set('');
    this.mensagem.set('');
    if (this.formulario.invalid) {
      this.formulario.markAllAsTouched();
      this.erro.set('Confira os campos obrigatórios antes de continuar.');
      return;
    }

    const valores = this.formulario.getRawValue();
    const valorCentavos = this.converterParaCentavos(valores.valor);
    if (valorCentavos === null || valorCentavos <= 0) {
      this.erro.set('Digite um valor positivo com até duas casas decimais.');
      return;
    }

    const contaOrigem = valores.contaId;
    const contaDestino = valores.tipo === 'pagamento_cartao' ? valores.cartaoId : valores.contaId;
    const categoriaId = valores.tipo === 'pagamento_cartao' ? '' : valores.categoriaId;
    if (valores.tipo !== 'pagamento_cartao' && !categoriaId) {
      this.erro.set('Escolha uma categoria ativa para continuar.');
      return;
    }
    if (valores.tipo === 'pagamento_cartao' && (!contaOrigem || !contaDestino)) {
      this.erro.set('Escolha uma conta de origem e um cartão de destino.');
      return;
    }

    this.salvando.set(true);
    try {
      const emEdicao = this.movimentacaoEmEdicao();
      if (emEdicao) {
        if (emEdicao.tipo === 'pagamento_cartao') {
          await this.servicoMovimentacoes.editarPagamento(
            emEdicao, valorCentavos, valores.data, contaOrigem, contaDestino, valores.descricao,
          );
        } else {
          await this.servicoMovimentacoes.editar(
            emEdicao, valores.tipo as TipoMovimentacao, valorCentavos, valores.data,
            valores.contaId, categoriaId, valores.descricao,
          );
        }
        this.mensagem.set('Movimentação atualizada.');
      } else if (valores.tipo === 'pagamento_cartao') {
        await this.servicoMovimentacoes.criarPagamento(
          this.idSolicitacaoAtual(), valorCentavos, valores.data, contaOrigem, contaDestino, valores.descricao,
        );
        this.mensagem.set('Pagamento registrado.');
      } else {
        await this.servicoMovimentacoes.criar(
          this.idSolicitacaoAtual(), valores.tipo, valorCentavos, valores.data,
          valores.contaId, valores.categoriaId, valores.descricao,
        );
        this.mensagem.set(valores.tipo === 'despesa' ? 'Despesa registrada.' : 'Movimentação registrada.');
      }
      this.limparFormulario();
      await Promise.all([this.atualizarLista(), this.atualizarContas()]);
    } catch {
      this.erro.set('Não foi possível salvar. Confira a data, o saldo do cartão e os campos preservados no formulário.');
    } finally {
      this.salvando.set(false);
    }
  }

  editar(movimentacao: MovimentacaoFinanceira): void {
    this.movimentacaoEmEdicao.set(movimentacao);
    this.exclusaoEmConfirmacao.set(null);
    this.formulario.setValue({
      tipo: movimentacao.tipo,
      valor: this.formatarCentavos(movimentacao.valor_centavos),
      data: movimentacao.data_movimentacao,
      contaId: movimentacao.tipo === 'pagamento_cartao'
        ? movimentacao.conta_origem_id ?? '' : movimentacao.conta_id ?? '',
      cartaoId: movimentacao.cartao_destino_id ?? '',
      categoriaId: movimentacao.categoria_id ?? '',
      descricao: movimentacao.descricao ?? '',
    });
    this.erro.set('');
    this.mensagem.set('');
    document.querySelector('#titulo-formulario')?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }

  cancelarEdicao(): void {
    this.movimentacaoEmEdicao.set(null);
    this.limparFormulario();
  }

  async confirmarExclusao(movimentacao: MovimentacaoFinanceira): Promise<void> {
    this.erro.set('');
    this.mensagem.set('');
    try {
      if (movimentacao.tipo === 'pagamento_cartao') {
        await this.servicoMovimentacoes.excluirPagamento(movimentacao);
      } else {
        await this.servicoMovimentacoes.excluir(movimentacao);
      }
      this.exclusaoEmConfirmacao.set(null);
      this.mensagem.set('Movimentação excluída e saldos atualizados.');
      await Promise.all([this.atualizarLista(), this.atualizarContas()]);
    } catch {
      this.erro.set('Não foi possível excluir. Uma compra pode estar vinculada a um pagamento posterior.');
    }
  }

  iniciarConfirmacaoExclusao(movimentacao: MovimentacaoFinanceira): void {
    this.exclusaoEmConfirmacao.set(movimentacao.id);
  }

  cancelarConfirmacaoExclusao(): void {
    this.exclusaoEmConfirmacao.set(null);
  }

  ajustarSelecoes(): void {
    const tipo = this.formulario.controls.tipo.value;
    const categoriasElegiveis = this.categoriasElegiveis(tipo);
    const contasElegiveis = this.contasElegiveis(tipo);
    const categoriaAtual = this.formulario.controls.categoriaId.value;

    if (tipo !== 'pagamento_cartao' && !categoriasElegiveis.some((categoria) => categoria.id === categoriaAtual)) {
      this.formulario.controls.categoriaId.setValue(categoriasElegiveis[0]?.id ?? '');
    }
    if (tipo === 'pagamento_cartao') {
      if (!this.contasDeOrigem().some((conta) => conta.id === this.formulario.controls.contaId.value)) {
        this.formulario.controls.contaId.setValue(this.contasDeOrigem()[0]?.id ?? '');
      }
      if (!this.contasDeCartao().some((conta) => conta.id === this.formulario.controls.cartaoId.value)) {
        this.formulario.controls.cartaoId.setValue(this.contasDeCartao()[0]?.id ?? '');
      }
      return;
    }
    if (!contasElegiveis.some((conta) => conta.id === this.formulario.controls.contaId.value)) {
      this.formulario.controls.contaId.setValue(contasElegiveis[0]?.id ?? '');
    }
  }

  categoriasElegiveis(tipo: TipoFormulario): CategoriaFinanceira[] {
    if (tipo === 'pagamento_cartao') return [];
    const tipoCategoria: TipoCategoria = tipo === 'receita' ? 'receita' : 'despesa';
    return this.categorias().filter((categoria) => !categoria.arquivada_em && categoria.tipo === tipoCategoria);
  }

  contasElegiveis(tipo: TipoFormulario): ContaFinanceira[] {
    return this.contas().filter((conta) => {
      if (conta.arquivada_em) return false;
      return tipo === 'compra_cartao' || tipo === 'pagamento_cartao'
        ? conta.tipo === 'cartao_credito'
        : conta.tipo !== 'cartao_credito';
    });
  }

  contasDeOrigem(): ContaFinanceira[] {
    return this.contas().filter((conta) => !conta.arquivada_em && conta.tipo !== 'cartao_credito');
  }

  contasDeCartao(): ContaFinanceira[] {
    return this.contas().filter((conta) => !conta.arquivada_em && conta.tipo === 'cartao_credito');
  }

  rotuloTipo(tipo: MovimentacaoFinanceira['tipo']): string {
    switch (tipo) {
      case 'receita': return 'Receita';
      case 'despesa': return 'Despesa';
      case 'compra_cartao': return 'Compra no cartão';
      case 'pagamento_cartao': return 'Pagamento de cartão';
    }
  }

  nomeConta(identificador: string | null): string {
    return this.contas().find((conta) => conta.id === identificador)?.nome ?? 'Conta arquivada';
  }

  dataFormatada(data: string): string {
    return new Date(`${data}T12:00:00`).toLocaleDateString('pt-BR');
  }

  formatarCentavos(centavos: number): string {
    return (centavos / 100).toLocaleString('pt-BR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  }

  private async atualizarContas(): Promise<void> {
    try { this.contas.set(await this.servicoContas.listar()); } catch { /* A lista já contém os dados carregados no início. */ }
  }

  private limparFormulario(): void {
    const tipo: TipoFormulario = 'despesa';
    this.movimentacaoEmEdicao.set(null);
    this.idSolicitacaoAtual.set(crypto.randomUUID());
    this.formulario.reset({
      tipo,
      valor: '',
      data: this.dataDeHoje(),
      contaId: this.contasElegiveis(tipo)[0]?.id ?? '',
      cartaoId: this.contasDeCartao()[0]?.id ?? '',
      categoriaId: this.categoriasElegiveis(tipo)[0]?.id ?? '',
      descricao: '',
    });
  }

  private dataDeHoje(): string {
    return new Intl.DateTimeFormat('en-CA', {
      timeZone: 'America/Sao_Paulo', year: 'numeric', month: '2-digit', day: '2-digit',
    }).format(new Date());
  }

  private converterParaCentavos(texto: string): number | null {
    const normalizado = texto.trim().replace(/\./g, '').replace(',', '.');
    if (!/^\d+(\.\d{1,2})?$/.test(normalizado)) return null;
    const valor = Number(normalizado);
    if (!Number.isFinite(valor) || valor <= 0 || valor > 999999999.99) return null;
    return Math.round(valor * 100);
  }
}
