import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';
import { Session } from '@supabase/supabase-js';
import { describe, expect, it } from 'vitest';
import { AutenticacaoService } from './autenticacao.service';
import { LayoutFinanceiroComponent } from './layout-financeiro.component';

@Component({ template: 'Tela de entrada' })
class EntradaTesteComponent {}

describe('LayoutFinanceiroComponent', () => {
  it('oculta o conteúdo privado e abre a entrada quando a sessão é removida', async () => {
    const sessao = signal({
      user: { email: 'pessoa@example.com', user_metadata: { nome: 'Pessoa' } },
    } as unknown as Session | null);
    await TestBed.configureTestingModule({
      imports: [LayoutFinanceiroComponent],
      providers: [
        provideRouter([{ path: 'entrar', component: EntradaTesteComponent }]),
        { provide: AutenticacaoService, useValue: { sessaoAtual: sessao } },
      ],
    }).compileComponents();

    const fixture = TestBed.createComponent(LayoutFinanceiroComponent);
    fixture.detectChanges();
    expect(fixture.nativeElement.textContent).toContain('Pessoa');

    sessao.set(null);
    fixture.detectChanges();
    expect(fixture.nativeElement.textContent).not.toContain('Pessoa');
    await fixture.whenStable();
    expect(TestBed.inject(Router).url).toBe('/entrar');
  });
});
