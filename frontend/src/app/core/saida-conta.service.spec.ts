import { TestBed } from '@angular/core/testing';
import { describe, expect, it, vi } from 'vitest';
import { AutenticacaoService } from './autenticacao.service';
import { SaidaContaService } from './saida-conta.service';

describe('SaidaContaService', () => {
  it('impede solicitações simultâneas durante o encerramento', async () => {
    let concluirSaida!: () => void;
    const sair = vi.fn(() => new Promise<void>((resolver) => { concluirSaida = resolver; }));
    TestBed.configureTestingModule({
      providers: [
        SaidaContaService,
        { provide: AutenticacaoService, useValue: { sair } },
      ],
    });
    const saida = TestBed.inject(SaidaContaService);

    const primeiraTentativa = saida.sair('configuracoes');
    await saida.sair('navegacao');
    expect(saida.carregando()).toBe(true);
    expect(sair).toHaveBeenCalledTimes(1);
    concluirSaida();
    await primeiraTentativa;
    expect(saida.carregando()).toBe(false);
  });

  it('informa a falha no ponto acionado e permite tentar novamente', async () => {
    const sair = vi.fn().mockRejectedValueOnce(new Error()).mockResolvedValueOnce(undefined);
    TestBed.configureTestingModule({
      providers: [
        SaidaContaService,
        { provide: AutenticacaoService, useValue: { sair } },
      ],
    });
    const saida = TestBed.inject(SaidaContaService);

    await saida.sair('navegacao');
    expect(saida.origem()).toBe('navegacao');
    expect(saida.erro()).toBe('Não foi possível sair agora. Tente novamente.');
    expect(saida.carregando()).toBe(false);
    await saida.sair('navegacao');
    expect(saida.erro()).toBe('');
    expect(sair).toHaveBeenCalledTimes(2);
  });
});
