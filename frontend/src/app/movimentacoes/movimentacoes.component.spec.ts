import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { describe, expect, it, vi } from 'vitest';
import { ContasService } from '../contas/contas.service';
import { CategoriasService } from '../categorias/categorias.service';
import { MovimentacoesComponent } from './movimentacoes.component';
import { MovimentacoesService } from './movimentacoes.service';

describe('entrada monetária em movimentações', () => {
  it('envia centavos nos tipos de lançamento e bloqueia valores inválidos', async () => {
    const contas = [
      { id: 'conta', nome: 'Conta', tipo: 'conta_corrente', arquivada_em: null },
      { id: 'cartao', nome: 'Cartão', tipo: 'cartao_credito', arquivada_em: null },
    ];
    const categorias = [
      { id: 'despesa', nome: 'Despesa', tipo: 'despesa', arquivada_em: null },
      { id: 'receita', nome: 'Receita', tipo: 'receita', arquivada_em: null },
    ];
    const servico = {
      listar: vi.fn().mockResolvedValue([]),
      criar: vi.fn().mockResolvedValue('movimentacao'),
      editar: vi.fn().mockResolvedValue(undefined),
      editarPagamento: vi.fn().mockResolvedValue(undefined),
      criarPagamento: vi.fn().mockRejectedValue(new Error('Dívida insuficiente')),
    };
    await TestBed.configureTestingModule({
      imports: [MovimentacoesComponent],
      providers: [
        provideRouter([]),
        { provide: ContasService, useValue: { listar: vi.fn().mockResolvedValue(contas) } },
        { provide: CategoriasService, useValue: { listar: vi.fn().mockResolvedValue(categorias) } },
        { provide: MovimentacoesService, useValue: servico },
      ],
    }).compileComponents();
    const fixture = TestBed.createComponent(MovimentacoesComponent);
    await fixture.whenStable();
    fixture.detectChanges();
    const componente = fixture.componentInstance;
    const entrada = fixture.nativeElement.querySelector('#valor-movimentacao') as HTMLInputElement;
    const titulo = fixture.nativeElement.querySelector('#titulo-formulario') as HTMLElement;
    titulo.scrollIntoView = vi.fn();

    expect(entrada.value).toBe('0,00');
    await componente.salvar();
    fixture.detectChanges();
    expect(servico.criar).not.toHaveBeenCalled();
    expect(fixture.nativeElement.textContent).toContain('Informe um valor maior que zero.');

    for (const tipo of ['despesa', 'receita', 'compra_cartao'] as const) {
      componente.formulario.controls.tipo.setValue(tipo);
      componente.ajustarSelecoes();
      entrada.value = '123456';
      entrada.dispatchEvent(new Event('input'));
      await componente.salvar();
      expect(servico.criar).toHaveBeenLastCalledWith(
        expect.any(String), tipo, 123456, expect.any(String),
        tipo === 'compra_cartao' ? 'cartao' : 'conta',
        tipo === 'receita' ? 'receita' : 'despesa', '',
      );
      fixture.detectChanges();
      expect(entrada.value).toBe('0,00');
    }

    entrada.value = '1';
    entrada.dispatchEvent(new Event('input'));
    await componente.salvar();
    expect(servico.criar).toHaveBeenLastCalledWith(
      expect.any(String), 'despesa', 1, expect.any(String), 'conta', 'despesa', '',
    );
    fixture.detectChanges();
    entrada.value = '0';
    entrada.dispatchEvent(new Event('input'));
    await componente.salvar();
    entrada.value = '100000000000';
    entrada.dispatchEvent(new Event('input'));
    await componente.salvar();
    expect(servico.criar).toHaveBeenCalledTimes(4);

    componente.formulario.controls.tipo.setValue('pagamento_cartao');
    componente.ajustarSelecoes();
    entrada.value = '12001';
    entrada.dispatchEvent(new Event('input'));
    await componente.salvar();
    expect(servico.criarPagamento).toHaveBeenCalledWith(
      expect.any(String), 12001, expect.any(String), 'conta', 'cartao', '',
    );
    expect(componente.erro()).toContain('Não foi possível salvar');
    expect(componente.formulario.controls.valor.value).toBe(12001);

    const movimentacao = {
      id: 'edicao', tipo: 'despesa' as const, valor_centavos: 123456,
      data_movimentacao: componente.hoje, conta_id: 'conta', nome_conta: 'Conta',
      categoria_id: 'despesa', nome_categoria: 'Despesa', conta_origem_id: null,
      cartao_destino_id: null, descricao: 'Teste', data_criacao: componente.hoje,
    };
    componente.editar(movimentacao);
    fixture.detectChanges();
    expect(entrada.value).toBe('1.234,56');
    await componente.salvar();
    expect(servico.editar).toHaveBeenCalledWith(
      movimentacao, 'despesa', 123456, componente.hoje, 'conta', 'despesa', 'Teste',
    );
    componente.editar(movimentacao);
    componente.cancelarEdicao();
    fixture.detectChanges();
    expect(entrada.value).toBe('0,00');
    const pagamento = {
      ...movimentacao, tipo: 'pagamento_cartao' as const, conta_origem_id: 'conta',
      cartao_destino_id: 'cartao', conta_id: null, categoria_id: null,
    };
    componente.editar(pagamento);
    await componente.salvar();
    expect(servico.editarPagamento).toHaveBeenCalledWith(
      pagamento, 123456, componente.hoje, 'conta', 'cartao', 'Teste',
    );
  });
});
