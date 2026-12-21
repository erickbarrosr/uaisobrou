import { TestBed } from '@angular/core/testing';
import { describe, expect, it, vi } from 'vitest';
import { ContasComponent } from './contas.component';
import { ContaFinanceira, ContasService } from './contas.service';

describe('entrada monetária em contas', () => {
  it('envia zero e centavos colados, bloqueia vazio e preserva valor na edição', async () => {
    const conta: ContaFinanceira = {
      id: 'conta', nome: 'Conta', tipo: 'conta_corrente', saldo_inicial_centavos: 123456,
      saldo_atual_centavos: 123456, arquivada_em: null, data_criacao: '2026-01-01',
    };
    const servico = {
      listar: vi.fn().mockResolvedValue([conta]),
      criar: vi.fn().mockResolvedValue(undefined),
      editar: vi.fn().mockResolvedValue(undefined),
    };
    await TestBed.configureTestingModule({
      imports: [ContasComponent],
      providers: [{ provide: ContasService, useValue: servico }],
    }).compileComponents();
    const fixture = TestBed.createComponent(ContasComponent);
    await fixture.whenStable();
    fixture.detectChanges();
    const componente = fixture.componentInstance;
    const entrada = fixture.nativeElement.querySelector('#saldo-inicial') as HTMLInputElement;

    componente.formulario.controls.nome.setValue('Conta zero');
    await componente.salvar();
    expect(servico.criar).toHaveBeenCalledWith('Conta zero', 'conta_corrente', 0);

    componente.formulario.controls.nome.setValue('Conta colada');
    entrada.value = 'R$ 1.234,56';
    entrada.dispatchEvent(new Event('input'));
    await componente.salvar();
    expect(servico.criar).toHaveBeenCalledWith('Conta colada', 'conta_corrente', 123456);

    componente.formulario.controls.nome.setValue('Conta vazia');
    entrada.value = '';
    entrada.dispatchEvent(new Event('input'));
    await componente.salvar();
    expect(servico.criar).toHaveBeenCalledTimes(2);

    componente.editar(conta);
    await componente.salvar();
    expect(servico.editar).toHaveBeenCalledWith(conta, 'Conta', 'conta_corrente', 123456);
  });
});
