import { Component, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { VisaoFinanceira, VisaoFinanceiraService } from '../visao-financeira/visao-financeira.service';

@Component({
  selector: 'app-dashboard-inicial',
  imports: [RouterLink],
  template: `
    <main class="pagina">
      <header><div><p class="sobre">SEU DINHEIRO, NO SEU RITMO</p><h1>Resumo financeiro</h1><p class="periodo">{{ mesAtual }}</p></div><a class="acao" routerLink="/transacoes">＋ Nova transação</a></header>
      @if (erro()) { <p class="aviso" role="alert">{{ erro() }}</p> }
      @if (carregando()) { <p class="vazio" role="status">Atualizando seu resumo…</p> }
      @else if (visao(); as dados) {
        <section class="indicadores" aria-label="Resumo do mês">
          <article class="saldo"><span>Saldo total</span><strong>{{ reais(dados.saldo_total_centavos) }}</strong><small>Contas e dinheiro, menos dívidas em cartões</small></article>
          <article><span>Entrou no mês</span><strong class="entrada">{{ reais(dados.receitas_mes_centavos) }}</strong><small>Receitas registradas</small></article>
          <article><span>Saiu no mês</span><strong class="saida">{{ reais(dados.despesas_mes_centavos) }}</strong><small>Despesas e compras no cartão</small></article>
        </section>
        <div class="colunas">
          <section class="bloco"><div class="titulo"><div><p class="sobre">ONDE FOI</p><h2>Gastos por categoria</h2></div><a routerLink="/relatorios">Ver relatórios</a></div>
            @if (dados.gastos_por_categoria.length) { <ul class="categorias">@for (categoria of dados.gastos_por_categoria; track categoria.nome) { <li><div><span>{{ categoria.nome }}</span><strong>{{ reais(categoria.valor_centavos) }}</strong></div><progress [value]="categoria.valor_centavos" [max]="dados.despesas_mes_centavos">{{ percentual(categoria.valor_centavos, dados.despesas_mes_centavos) }}%</progress></li> }</ul> }
            @else { <p class="vazio">Nenhuma despesa neste mês. Seus gastos por categoria aparecerão aqui.</p> }
          </section>
          <section class="bloco"><div class="titulo"><div><p class="sobre">RECENTES</p><h2>Movimentações</h2></div><a routerLink="/transacoes">Ver histórico</a></div>
            @if (dados.movimentacoes_recentes.length) { <ul class="recentes">@for (movimento of dados.movimentacoes_recentes; track movimento.id) { <li><span class="marcador" [class.positivo]="movimento.tipo === 'receita'" [class.neutro]="movimento.tipo === 'pagamento_cartao'" aria-hidden="true">{{ sinal(movimento.tipo) }}</span><div><strong>{{ movimento.descricao || rotulo(movimento.tipo) }}</strong><small>{{ movimento.nome_categoria || movimento.nome_conta || rotulo(movimento.tipo) }} · {{ data(movimento.data_movimentacao) }}</small></div><b>{{ reais(movimento.valor_centavos) }}</b></li> }</ul> }
            @else { <p class="vazio">Seu histórico está pronto para começar. Registre a primeira transação.</p><a class="link-acao" routerLink="/transacoes">Registrar agora →</a> }
          </section>
        </div>
      }
    </main>
  `,
  styles: [`
    :host{display:block;color:#183d33}.pagina{max-width:1240px;margin:auto;padding:40px clamp(18px,4vw,56px) 72px}header,.titulo{display:flex;align-items:center;justify-content:space-between;gap:20px}header{margin-bottom:28px}.sobre{margin:0 0 8px;color:#426957;font-size:10px;font-weight:800;letter-spacing:.14em}h1{margin:0;font-size:clamp(30px,4vw,42px);letter-spacing:-.05em}.periodo{margin:8px 0 0;color:#52645a}.acao,.link-acao{display:inline-flex;align-items:center;justify-content:center;min-height:46px;border-radius:8px;padding:0 16px;background:#1d5945;color:white;font-weight:750;text-decoration:none}.indicadores{display:grid;grid-template-columns:1.3fr 1fr 1fr;gap:14px}.indicadores article,.bloco{border:1px solid #e3e9e1;border-radius:14px;background:white;padding:22px;box-shadow:0 9px 30px #1c47300a}.indicadores article{display:grid;gap:9px}.indicadores span{color:#67756c;font-size:13px}.indicadores strong{font-size:clamp(25px,4vw,34px);letter-spacing:-.04em}.indicadores small,.recentes small{color:#52645a;font-size:11px}.indicadores .saldo{background:#1d5945;color:white}.saldo span,.saldo small{color:#d2e5d5}.entrada{color:#36724b}.saida{color:#a15e47}.colunas{display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:16px}.titulo{margin-bottom:18px}.titulo h2{margin:0;font-size:18px;letter-spacing:-.03em}.titulo a{color:#386b50;font-size:12px;font-weight:750}.categorias,.recentes{list-style:none;margin:0;padding:0}.categorias li{margin-top:15px}.categorias li>div{display:flex;justify-content:space-between;gap:12px;font-size:13px}.categorias strong{font-size:12px}.categorias progress{width:100%;height:7px;margin-top:8px;accent-color:#79a65a}.recentes li{display:grid;grid-template-columns:34px minmax(0,1fr) auto;align-items:center;gap:10px;border-top:1px solid #edf0ec;padding:12px 0}.recentes li:first-child{border-top:0;padding-top:0}.recentes li>div{min-width:0;display:grid;gap:4px}.recentes li>div strong{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-size:12px}.recentes li>b{font-size:12px;white-space:nowrap}.marcador{display:grid;place-items:center;width:32px;height:32px;border-radius:10px;background:#fcf0e9;color:#b1694f}.marcador.positivo{background:#eaf5e9;color:#4e9062}.marcador.neutro{background:#edf2fa;color:#657d9c}.vazio{border-radius:8px;padding:18px;background:#f7f9f6;color:#52645a;font-size:13px;line-height:1.5}.link-acao{min-height:40px;font-size:12px}.aviso{padding:12px;border-radius:8px;background:#fff1ed;color:#a34435}@media(max-width:720px){.indicadores{grid-template-columns:1fr 1fr}.indicadores .saldo{grid-column:1/-1}.colunas{grid-template-columns:1fr}}@media(max-width:480px){.pagina{padding:26px 15px 48px}header{align-items:flex-start;flex-direction:column}.acao{width:100%}.indicadores article,.bloco{padding:17px}.indicadores strong{font-size:25px}}
  `],
})
export class DashboardInicialComponent {
  private readonly servico = inject(VisaoFinanceiraService);
  readonly visao = signal<VisaoFinanceira | null>(null);
  readonly carregando = signal(true);
  readonly erro = signal('');
  readonly mesAtual: string;

  constructor() {
    const hoje = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Sao_Paulo', year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date());
    const inicio = `${hoje.slice(0, 7)}-01`;
    this.mesAtual = new Intl.DateTimeFormat('pt-BR', { month: 'long', year: 'numeric', timeZone: 'America/Sao_Paulo' }).format(new Date(`${inicio}T12:00:00`));
    void this.carregar(inicio, hoje);
  }

  async carregar(inicio: string, fim: string): Promise<void> {
    try { this.visao.set(await this.servico.obter(inicio, fim)); }
    catch { this.erro.set('Não foi possível carregar o resumo. Tente atualizar a página.'); }
    finally { this.carregando.set(false); }
  }

  reais(centavos: number): string { return (centavos / 100).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' }); }
  percentual(parte: number, total: number): number { return total ? Math.round(parte / total * 100) : 0; }
  sinal(tipo: string): string { return tipo === 'receita' ? '+' : tipo === 'pagamento_cartao' ? '↘' : '−'; }
  rotulo(tipo: string): string { return ({ receita: 'Receita', despesa: 'Despesa', compra_cartao: 'Compra no cartão', pagamento_cartao: 'Pagamento de cartão' } as Record<string, string>)[tipo] ?? 'Movimentação'; }
  data(valor: string): string { return new Date(`${valor}T12:00:00`).toLocaleDateString('pt-BR', { day: '2-digit', month: 'short' }); }
}
