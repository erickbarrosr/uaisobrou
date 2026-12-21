import { Component, computed, effect, inject, signal } from '@angular/core';
import { NavigationEnd, Router, RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { filter } from 'rxjs';
import { AutenticacaoService } from './autenticacao.service';
import { SaidaContaService } from './saida-conta.service';

@Component({
  selector: 'app-layout-financeiro',
  imports: [RouterLink, RouterLinkActive, RouterOutlet],
  providers: [SaidaContaService],
  template: `
    @if (sessao()) {
    <div class="estrutura">
      <aside class="lateral"><a class="marca" routerLink="/dashboard">Uai, Sobrou?<span>CONTROLE FINANCEIRO</span></a><nav aria-label="Navegação principal">@for (item of areas; track item.rota) { <a [routerLink]="item.rota" routerLinkActive="ativo" [routerLinkActiveOptions]="{exact:true}"><span aria-hidden="true">{{ item.icone }}</span>{{ item.nome }}</a> }</nav><div class="perfil"><span class="avatar" aria-hidden="true">{{ iniciais() }}</span><div><strong>{{ nomePerfil() }}</strong><small>{{ email() }}</small></div><button class="botao-sair" type="button" aria-label="Sair da conta" title="Sair da conta" [disabled]="saida.carregando()" (click)="saida.sair('navegacao')"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10 17v2H5V5h5v2M14 8l4 4-4 4M8 12h10"/></svg></button></div>@if (saida.origem() === 'navegacao' && saida.erro()) { <p class="erro-saida" role="alert">{{ saida.erro() }}</p> } @if (saida.carregando()) { <p class="estado-saida" role="status">Saindo…</p> }</aside>
      <details class="menu-mobile"><summary>☰ Menu <span>{{ areaAtual() }}</span></summary><nav aria-label="Navegação principal">@for (item of areas; track item.rota) { <a [routerLink]="item.rota" routerLinkActive="ativo" [routerLinkActiveOptions]="{exact:true}" (click)="fecharMenu()"><span aria-hidden="true">{{ item.icone }}</span>{{ item.nome }}</a> }<div class="perfil-mobile"><p>{{ email() }}</p><button class="botao-sair" type="button" aria-label="Sair da conta" title="Sair da conta" [disabled]="saida.carregando()" (click)="saida.sair('navegacao')"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10 17v2H5V5h5v2M14 8l4 4-4 4M8 12h10"/></svg></button></div>@if (saida.origem() === 'navegacao' && saida.erro()) { <p class="erro-saida" role="alert">{{ saida.erro() }}</p> } @if (saida.carregando()) { <p class="estado-saida" role="status">Saindo…</p> }</nav></details>
      <div class="conteudo"><router-outlet /></div>
    </div>
    }
  `,
  styles: [`
    .perfil div{flex:1}.botao-sair{flex:0 0 44px;width:44px;height:44px;border:0;border-radius:8px;background:transparent;color:#fff;font-size:24px;cursor:pointer}.botao-sair:hover{background:#2a5947}.botao-sair:focus-visible{outline:3px solid #bfd66b;outline-offset:2px}.botao-sair:disabled{opacity:.6}.perfil-mobile{display:flex;align-items:center;min-width:0}.perfil-mobile p{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.erro-saida,.estado-saida{color:#fff;font-size:12px;overflow-wrap:anywhere}
    :host{display:block;min-height:100dvh;background:#f4f6f1;color:#183d33}.estrutura{min-height:100dvh}.lateral{position:fixed;inset:0 auto 0 0;z-index:2;display:flex;flex-direction:column;width:238px;padding:27px 16px;background:#183d33;color:#fff}.marca{margin:0 10px 32px;color:#fff;font-size:19px;font-weight:850;letter-spacing:-.04em;text-decoration:none}.marca span{display:block;margin-top:7px;color:#a8c3ae;font-size:9px;letter-spacing:.13em}.lateral nav,.menu-mobile nav{display:grid;gap:5px}.lateral nav a,.menu-mobile nav a{display:flex;align-items:center;gap:11px;min-height:44px;border-radius:8px;padding:0 12px;color:#d5e2d7;font-size:13px;font-weight:650;text-decoration:none}.lateral nav a span,.menu-mobile nav a span{width:19px;color:#b8d2be;text-align:center;font-size:16px}.lateral nav a:hover,.lateral nav a.ativo{background:#2a5947;color:#fff}.perfil{display:flex;align-items:center;gap:10px;margin-top:auto;border-top:1px solid #ffffff24;padding:17px 5px 0}.avatar{display:grid;place-items:center;flex:0 0 34px;height:34px;border-radius:50%;background:#bfd66b;color:#234732;font-size:12px;font-weight:800}.perfil div{min-width:0;display:grid;gap:4px}.perfil strong,.perfil small{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.perfil strong{font-size:11px}.perfil small{color:#b5c8b8;font-size:10px}.conteudo{min-height:100dvh;margin-left:238px}.menu-mobile{display:none}.lateral a:focus-visible,.menu-mobile a:focus-visible,.menu-mobile summary:focus-visible{outline:3px solid #bfd66b;outline-offset:2px}@media(max-width:760px){.lateral{display:none}.conteudo{margin:0;padding-top:54px}.menu-mobile{position:fixed;inset:0 0 auto;z-index:5;display:block;background:#183d33;color:#fff}.menu-mobile summary{display:flex;align-items:center;justify-content:space-between;min-height:54px;padding:0 17px;cursor:pointer;font-weight:750;list-style:none}.menu-mobile summary::-webkit-details-marker{display:none}.menu-mobile summary span{font-size:12px;color:#cfdfd1}.menu-mobile nav{padding:8px 12px 14px}.menu-mobile nav a{min-height:42px}.menu-mobile nav a.ativo{background:#2a5947}.menu-mobile nav p{margin:4px 12px;color:#c6d6c9;font-size:11px}}
  `],
})
export class LayoutFinanceiroComponent {
  private readonly autenticacao = inject(AutenticacaoService);
  readonly saida = inject(SaidaContaService);
  private readonly roteador = inject(Router);
  readonly areas = [
    { nome: 'Dashboard', rota: '/dashboard', icone: '◫' },
    { nome: 'Transações', rota: '/transacoes', icone: '↗' },
    { nome: 'Contas', rota: '/contas', icone: '▤' },
    { nome: 'Categorias', rota: '/categorias', icone: '◉' },
    { nome: 'Relatórios', rota: '/relatorios', icone: '▥' },
    { nome: 'Configurações', rota: '/configuracoes', icone: '⚙' },
  ];
  readonly sessao = this.autenticacao.sessaoAtual;
  readonly email = computed(() => this.sessao()?.user.email ?? 'Sessão ativa');
  readonly nomePerfil = computed(() => this.sessao()?.user.user_metadata?.['nome'] || this.email());
  readonly iniciais = computed(() => this.nomePerfil().split(/[\s@._-]+/).filter(Boolean).slice(0, 2).map((parte: string) => parte[0].toLocaleUpperCase('pt-BR')).join('') || 'US');
  readonly areaAtual = signal('Dashboard');

  constructor() {
    effect(() => {
      if (!this.sessao()) {
        void this.roteador.navigateByUrl('/entrar', { replaceUrl: true });
      }
    });
    this.atualizarArea();
    this.roteador.events.pipe(filter(evento => evento instanceof NavigationEnd)).subscribe(() => this.atualizarArea());
  }

  private atualizarArea(): void {
    this.areaAtual.set(this.areas.find(area => this.roteador.url.startsWith(area.rota))?.nome ?? 'Navegação');
  }
  fecharMenu(): void { document.querySelector('.menu-mobile')?.removeAttribute('open'); }
}
