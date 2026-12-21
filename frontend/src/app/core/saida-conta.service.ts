import { Injectable, inject, signal } from '@angular/core';
import { AutenticacaoService } from './autenticacao.service';

@Injectable()
export class SaidaContaService {
  private readonly autenticacao = inject(AutenticacaoService);
  readonly carregando = signal(false);
  readonly erro = signal('');
  readonly origem = signal('');

  async sair(origem: string): Promise<void> {
    if (this.carregando()) return;
    this.origem.set(origem);
    this.erro.set('');
    this.carregando.set(true);
    try {
      await this.autenticacao.sair();
    } catch {
      this.erro.set('Não foi possível sair agora. Tente novamente.');
    } finally {
      this.carregando.set(false);
    }
  }
}
