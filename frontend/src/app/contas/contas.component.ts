import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ContasService, ContaFinanceira, TipoConta } from './contas.service';

@Component({
  selector: 'app-contas',
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './contas.component.html',
  styleUrl: './contas.component.scss',
})
export class ContasComponent {
  private readonly construtorFormulario = inject(FormBuilder).nonNullable;
  private readonly servicoContas = inject(ContasService);

  readonly contas = signal<ContaFinanceira[]>([]);
  readonly carregando = signal(true);
  readonly salvando = signal(false);
  readonly erro = signal('');
  readonly mensagem = signal('');
  readonly contaEmEdicao = signal<string | null>(null);
  readonly formulario = this.construtorFormulario.group({
    nome: ['', [Validators.required, Validators.maxLength(80)]],
    tipo: ['conta_corrente' as TipoConta, Validators.required],
    saldoInicial: ['0,00', Validators.required],
  });

  readonly tiposConta: { valor: TipoConta; rotulo: string }[] = [
    { valor: 'conta_corrente', rotulo: 'Conta corrente' },
    { valor: 'carteira', rotulo: 'Carteira' },
    { valor: 'cartao_credito', rotulo: 'Cartão de crédito' },
    { valor: 'investimento', rotulo: 'Investimento' },
  ];

  constructor() {
    void this.atualizarContas();
  }

  async atualizarContas(): Promise<void> {
    this.erro.set('');
    try {
      this.contas.set(await this.servicoContas.listar());
    } catch {
      this.erro.set('Não foi possível carregar suas contas. Atualize a página e tente novamente.');
    } finally {
      this.carregando.set(false);
    }
  }

  async salvar(): Promise<void> {
    this.erro.set('');
    this.mensagem.set('');
    if (this.formulario.invalid) {
      this.formulario.markAllAsTouched();
      this.erro.set('Confira o nome, o tipo e o saldo inicial.');
      return;
    }

    const valores = this.formulario.getRawValue();
    const saldoInicialCentavos = this.converterParaCentavos(valores.saldoInicial);
    if (saldoInicialCentavos === null) {
      this.erro.set('Digite um saldo válido, como 1250,00.');
      return;
    }

    this.salvando.set(true);
    try {
      const contaId = this.contaEmEdicao();
      if (contaId) {
        const conta = this.contas().find((item) => item.id === contaId);
        if (!conta) return;
        await this.servicoContas.editar(conta, valores.nome.trim(), valores.tipo, saldoInicialCentavos);
        this.mensagem.set('Conta atualizada.');
      } else {
        await this.servicoContas.criar(valores.nome.trim(), valores.tipo, saldoInicialCentavos);
        this.mensagem.set('Conta adicionada.');
      }
      this.cancelarEdicao();
      await this.atualizarContas();
    } catch {
      this.erro.set('Não foi possível salvar. Confira se a conta tem saldo ou histórico antes de mudar o tipo.');
    } finally {
      this.salvando.set(false);
    }
  }

  editar(conta: ContaFinanceira): void {
    if (conta.arquivada_em) return;
    this.contaEmEdicao.set(conta.id);
    this.formulario.setValue({
      nome: conta.nome,
      tipo: conta.tipo,
      saldoInicial: this.formatarCentavos(conta.saldo_inicial_centavos),
    });
    this.mensagem.set('');
    this.erro.set('');
  }

  cancelarEdicao(): void {
    this.contaEmEdicao.set(null);
    this.formulario.reset({ nome: '', tipo: 'conta_corrente', saldoInicial: '0,00' });
  }

  async arquivar(conta: ContaFinanceira): Promise<void> {
    this.erro.set('');
    try {
      await this.servicoContas.arquivar(conta);
      this.mensagem.set('Conta arquivada. O histórico continua disponível.');
      await this.atualizarContas();
    } catch {
      this.erro.set('Para arquivar, deixe o saldo ou a dívida da conta zerados.');
    }
  }

  async reativar(conta: ContaFinanceira): Promise<void> {
    this.erro.set('');
    try {
      await this.servicoContas.reativar(conta);
      this.mensagem.set('Conta reativada.');
      await this.atualizarContas();
    } catch {
      this.erro.set('Não foi possível reativar esta conta. Tente novamente.');
    }
  }

  async excluir(conta: ContaFinanceira): Promise<void> {
    this.erro.set('');
    try {
      await this.servicoContas.excluir(conta);
      this.mensagem.set('Conta excluída.');
      await this.atualizarContas();
    } catch {
      this.erro.set('Esta conta tem saldo inicial ou histórico. Arquive-a para preservar os dados.');
    }
  }

  nomeTipo(tipo: TipoConta): string {
    return this.tiposConta.find((item) => item.valor === tipo)?.rotulo ?? 'Conta';
  }

  formatarCentavos(centavos: number): string {
    return (centavos / 100).toLocaleString('pt-BR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  }

  private converterParaCentavos(texto: string): number | null {
    const normalizado = texto.trim().replace(/\./g, '').replace(',', '.');
    if (!/^\d+(\.\d{1,2})?$/.test(normalizado)) return null;
    const valor = Number(normalizado);
    if (!Number.isFinite(valor) || valor < 0 || valor > 999999999.99) return null;
    return Math.round(valor * 100);
  }
}
