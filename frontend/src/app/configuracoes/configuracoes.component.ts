import { Component, computed, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import { AutenticacaoService } from '../core/autenticacao.service';

@Component({
  selector: 'app-configuracoes',
  template: `
    <main class="pagina"><p class="sobre">SUA CONTA</p><h1>Configurações</h1><p class="introducao">Gerencie seu acesso ao Uai, Sobrou?</p>
      <section class="bloco" aria-labelledby="titulo-perfil"><p class="sobre">PERFIL</p><h2 id="titulo-perfil">Seus dados</h2><dl><div><dt>Nome</dt><dd>{{ nome() }}</dd></div><div><dt>E-mail</dt><dd>{{ email() }}</dd></div></dl></section>
      @if (erro()) { <p class="erro" role="alert">{{ erro() }}</p> }
      <section class="bloco sair"><div><h2>Sair da conta</h2><p>Encerra sua sessão neste dispositivo.</p></div><button type="button" (click)="sair()" [disabled]="carregando()">{{ carregando() ? 'Saindo…' : 'Sair' }}</button></section>
    </main>
  `,
  styles: [`
    :host{display:block;color:#183d33}.pagina{max-width:850px;margin:auto;padding:40px clamp(18px,4vw,56px) 72px}.sobre{margin:0 0 8px;color:#426957;font-size:10px;font-weight:800;letter-spacing:.14em}h1{margin:0;font-size:clamp(30px,4vw,42px);letter-spacing:-.05em}.introducao{color:#52645a}.bloco{margin-top:22px;border:1px solid #e3e9e1;border-radius:14px;background:#fff;padding:24px;box-shadow:0 9px 30px #1c47300a}h2{margin:0;font-size:18px}dl{margin:18px 0 0}dl div{display:grid;grid-template-columns:120px 1fr;gap:12px;border-top:1px solid #edf0ec;padding:13px 0}dt{color:#52645a;font-size:12px}dd{margin:0;overflow-wrap:anywhere;font-size:13px;font-weight:650}.sair{display:flex;align-items:center;justify-content:space-between;gap:16px}.sair p{margin:7px 0 0;color:#52645a;font-size:12px}.sair button{min-height:42px;border:1px solid #c78372;border-radius:8px;padding:0 16px;background:white;color:#9b5142;font:inherit;font-size:13px;font-weight:750;cursor:pointer}.sair button:focus-visible{outline:3px solid #bfd66b;outline-offset:2px}.sair button:disabled{opacity:.6}.erro{padding:12px;border-radius:8px;background:#fff1ed;color:#a34435}@media(max-width:480px){.pagina{padding:28px 15px 48px}.bloco{padding:18px}.sair{align-items:flex-start;flex-direction:column}.sair button{width:100%}}
  `],
})
export class ConfiguracoesComponent {
  private readonly autenticacao = inject(AutenticacaoService);
  private readonly roteador = inject(Router);
  readonly sessao = this.autenticacao.sessaoAtual;
  readonly email = computed(() => this.sessao()?.user.email ?? '');
  readonly nome = computed(() => this.sessao()?.user.user_metadata?.['nome'] || 'Não informado');
  readonly carregando = signal(false);
  readonly erro = signal('');

  async sair(): Promise<void> {
    this.carregando.set(true);
    this.erro.set('');
    try { await this.autenticacao.sair(); await this.roteador.navigateByUrl('/entrar'); }
    catch { this.erro.set('Não foi possível sair agora. Tente novamente.'); }
    finally { this.carregando.set(false); }
  }
}
