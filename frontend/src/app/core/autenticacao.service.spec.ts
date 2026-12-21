import { TestBed } from '@angular/core/testing';
import { AuthChangeEvent, Session } from '@supabase/supabase-js';
import { describe, expect, it, vi } from 'vitest';
import { AutenticacaoService } from './autenticacao.service';
import { SupabaseService } from './supabase.service';

describe('AutenticacaoService', () => {
  it('preserva uma nova sessão quando a saída anterior termina depois da entrada', async () => {
    let concluirSaida!: (resultado: { error: null }) => void;
    let avisarMudanca!: (evento: AuthChangeEvent, sessao: Session | null) => void;
    const cliente = {
      auth: {
        onAuthStateChange: vi.fn((callback) => { avisarMudanca = callback; }),
        getSession: vi.fn().mockResolvedValue({ data: { session: null }, error: null }),
        signOut: vi.fn(() => new Promise<{ error: null }>((resolver) => { concluirSaida = resolver; })),
      },
    };
    TestBed.configureTestingModule({
      providers: [{ provide: SupabaseService, useValue: { cliente } }],
    });
    const autenticacao = TestBed.inject(AutenticacaoService);
    await autenticacao.obterSessaoValida();
    const saida = autenticacao.sair();
    avisarMudanca('SIGNED_OUT', null);
    const novaSessao = { access_token: 'nova-sessao' } as Session;
    avisarMudanca('SIGNED_IN', novaSessao);
    concluirSaida({ error: null });
    await saida;
    expect(autenticacao.sessaoAtual()).toBe(novaSessao);
  });
});
