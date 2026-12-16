import { Injectable, inject, signal } from '@angular/core';
import {
  AuthChangeEvent,
  Session,
  SupabaseClient,
} from '@supabase/supabase-js';
import { SupabaseService } from './supabase.service';

@Injectable({ providedIn: 'root' })
export class AutenticacaoService {
  private readonly servicoSupabase = inject(SupabaseService);

  readonly sessaoAtual = signal<Session | null>(null);
  readonly restauracaoConcluida = signal(false);
  readonly eventoAtual = signal<AuthChangeEvent | null>(null);
  private promessaRestauracao: Promise<void> = Promise.resolve();

  private get cliente(): SupabaseClient | null {
    return this.servicoSupabase.cliente;
  }

  constructor() {
    const cliente = this.cliente;
    if (!cliente) {
      this.restauracaoConcluida.set(true);
      return;
    }

    cliente.auth.onAuthStateChange((evento, sessao) => {
      this.eventoAtual.set(evento);
      this.sessaoAtual.set(sessao);
    });

    this.promessaRestauracao = this.restaurarSessao();
  }

  get autenticacaoConfigurada(): boolean {
    return this.cliente !== null;
  }

  async entrar(email: string, senha: string): Promise<void> {
    const { error } = await this.obterCliente().auth.signInWithPassword({ email, password: senha });
    if (error) throw error;
  }

  async cadastrar(nome: string, email: string, senha: string): Promise<void> {
    const { error } = await this.obterCliente().auth.signUp({
      email,
      password: senha,
      options: {
        data: { nome },
        emailRedirectTo: `${window.location.origin}/auth/confirmar`,
      },
    });
    if (error) throw error;
  }

  async solicitarRecuperacao(email: string): Promise<void> {
    const { error } = await this.obterCliente().auth.resetPasswordForEmail(email, {
      redirectTo: `${window.location.origin}/auth/recuperar`,
    });
    if (error) throw error;
  }

  async alterarSenha(senha: string): Promise<void> {
    const { error } = await this.obterCliente().auth.updateUser({ password: senha });
    if (error) throw error;
  }

  async sair(): Promise<void> {
    const { error } = await this.obterCliente().auth.signOut({ scope: 'local' });
    if (error) throw error;
    this.sessaoAtual.set(null);
  }

  async obterSessaoValida(): Promise<Session | null> {
    await this.promessaRestauracao;
    if (!this.cliente) return null;

    const { data, error } = await this.cliente.auth.getSession();
    if (error) {
      this.sessaoAtual.set(null);
      return null;
    }

    this.sessaoAtual.set(data.session);
    return data.session;
  }

  private async restaurarSessao(): Promise<void> {
    try {
      const { data, error } = await this.obterCliente().auth.getSession();
      this.sessaoAtual.set(error ? null : data.session);
    } catch {
      this.sessaoAtual.set(null);
    } finally {
      this.restauracaoConcluida.set(true);
    }
  }

  private obterCliente(): SupabaseClient {
    if (!this.cliente) {
      throw new Error('Configure SUPABASE_URL e SUPABASE_ANON_KEY no arquivo .env.');
    }
    return this.cliente;
  }
}
