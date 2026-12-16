import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { VisaoFinanceira, VisaoFinanceiraService } from '../visao-financeira/visao-financeira.service';

@Component({
  selector: 'app-relatorios',
  imports: [FormsModule],
  template: `
    <main class="pagina"><header><div><p class="sobre">ENTENDA SEUS HÁBITOS</p><h1>Relatórios</h1><p>Compare períodos e veja para onde seu dinheiro está indo.</p></div></header>
      @if (erro()) { <p class="aviso" role="alert">{{ erro() }}</p> }
      <section class="selecao" aria-label="Meses para comparar"><label>Mês de referência<input type="month" [(ngModel)]="mesReferencia" (change)="carregar()" [min]="mesMinimo" [max]="mesAtual" /></label><label>Comparar com<input type="month" [(ngModel)]="mesComparacao" (change)="carregar()" [min]="mesMinimo" [max]="mesAtual" /></label></section>
      @if (carregando()) { <p class="vazio" role="status">Preparando seus relatórios…</p> }
      @else if (visao(); as dados) {
        <section class="bloco"><div class="titulo"><div><p class="sobre">DISTRIBUIÇÃO</p><h2>Gastos por categoria · {{ rotuloMes(mesReferencia) }}</h2></div><strong>{{ reais(totalMes(mesReferencia, dados)) }}</strong></div>
          @if (dados.gastos_por_categoria.length) { <ul class="categorias">@for (categoria of dados.gastos_por_categoria; track categoria.nome) { <li><div class="linha"><span>{{ categoria.nome }}</span><strong>{{ reais(categoria.valor_centavos) }}</strong><b>{{ percentual(categoria.valor_centavos, despesasMes(mesReferencia, dados)) }}%</b></div><progress [value]="categoria.valor_centavos" [max]="despesasMes(mesReferencia, dados)">{{ percentual(categoria.valor_centavos, despesasMes(mesReferencia, dados)) }}%</progress></li> }</ul><p class="acessivel">Valores listados em reais e percentuais sobre as despesas totais do mês.</p> }
          @else { <p class="vazio">Não há despesas em {{ rotuloMes(mesReferencia) }}. Selecione outro mês para consultar a distribuição.</p> }
        </section>
        <section class="bloco"><div class="titulo"><div><p class="sobre">EVOLUÇÃO</p><h2>Receitas e despesas por mês</h2></div></div><div class="legenda"><span><i class="receita"></i>Receitas</span><span><i class="despesa"></i>Despesas</span></div>
          <ul class="evolucao">@for (mes of dados.serie_mensal; track mes.mes) { <li><strong>{{ rotuloMes(mes.mes.slice(0,7)) }}</strong><div><span>Receitas {{ reais(mes.receitas_centavos) }}</span><progress class="barra-receita" [value]="mes.receitas_centavos" [max]="maiorValor(dados)"></progress></div><div><span>Despesas {{ reais(mes.despesas_centavos) }}</span><progress class="barra-despesa" [value]="mes.despesas_centavos" [max]="maiorValor(dados)"></progress></div></li> }</ul>
          <p class="acessivel">Cada mês mostra receitas e despesas em valores textuais; as barras indicam a proporção entre os meses.</p>
        </section>
        <section class="bloco"><div class="titulo"><div><p class="sobre">COMPARAÇÃO</p><h2>{{ rotuloMes(mesReferencia) }} e {{ rotuloMes(mesComparacao) }}</h2></div></div><div class="comparacao"><article><span>{{ rotuloMes(mesReferencia) }}</span><strong>{{ reais(despesasMes(mesReferencia, dados)) }}</strong><small>despesas</small></article><article><span>{{ rotuloMes(mesComparacao) }}</span><strong>{{ reais(despesasMes(mesComparacao, dados)) }}</strong><small>despesas</small></article><p>{{ variacao(mesReferencia, mesComparacao, dados) }}</p></div></section>
      }
    </main>
  `,
  styles: [`
    :host{display:block;color:#183d33}.pagina{max-width:1050px;margin:auto;padding:40px clamp(18px,4vw,56px) 72px}h1{margin:0;font-size:clamp(30px,4vw,42px);letter-spacing:-.05em}header>div>p:last-child{color:#52645a}header{margin-bottom:26px}.sobre{margin:0 0 8px;color:#426957;font-size:10px;font-weight:800;letter-spacing:.14em}.selecao{display:flex;gap:12px;margin-bottom:16px}.selecao label{display:grid;gap:6px;color:#435e4c;font-size:12px;font-weight:700}.selecao input{min-height:42px;border:1px solid #dce4dc;border-radius:8px;padding:0 10px;background:#fff;color:#244538;font:inherit}.bloco{margin-top:15px;border:1px solid #e3e9e1;border-radius:14px;background:white;padding:22px;box-shadow:0 9px 30px #1c47300a}.titulo{display:flex;align-items:flex-end;justify-content:space-between;gap:14px;margin-bottom:18px}.titulo h2{margin:0;font-size:18px;letter-spacing:-.03em}.titulo>strong{font-size:22px}.categorias,.evolucao{list-style:none;margin:0;padding:0}.categorias li{margin:14px 0}.linha{display:grid;grid-template-columns:1fr auto 42px;gap:12px;align-items:center;font-size:13px}.linha strong,.linha b{font-size:12px}.linha b{text-align:right;color:#57735d}progress{width:100%;height:8px;margin-top:8px;accent-color:#79a65a}.acessivel{color:#52645a;font-size:11px}.legenda{display:flex;gap:18px;color:#56685d;font-size:12px}.legenda span{display:flex;align-items:center;gap:6px}.legenda i{width:9px;height:9px;border-radius:50%}.receita{background:#578e61}.despesa{background:#c98261}.evolucao li{display:grid;grid-template-columns:82px 1fr 1fr;align-items:center;gap:14px;border-top:1px solid #eef1ed;padding:12px 0}.evolucao li>strong{font-size:12px}.evolucao li>div{display:grid;gap:3px}.evolucao li span{color:#66756b;font-size:10px}.barra-receita{accent-color:#578e61}.barra-despesa{accent-color:#c98261}.comparacao{display:grid;grid-template-columns:1fr 1fr auto;align-items:center;gap:12px}.comparacao article{display:grid;gap:5px;border-radius:10px;padding:14px;background:#f7f9f6}.comparacao article span,.comparacao small{color:#52645a;font-size:11px}.comparacao article strong{font-size:24px}.comparacao>p{max-width:170px;color:#426b50;font-size:12px;font-weight:700}.vazio{border-radius:8px;padding:18px;background:#f7f9f6;color:#52645a;font-size:13px;line-height:1.5}.aviso{padding:12px;border-radius:8px;background:#fff1ed;color:#a34435}@media(max-width:620px){.pagina{padding:28px 15px 48px}.selecao{display:grid;grid-template-columns:1fr 1fr}.bloco{padding:17px}.evolucao li{grid-template-columns:1fr 1fr}.evolucao li>strong{grid-column:1/-1}.comparacao{grid-template-columns:1fr 1fr}.comparacao>p{grid-column:1/-1;max-width:none;margin:0}}
  `],
})
export class RelatoriosComponent {
  private readonly servico = inject(VisaoFinanceiraService);
  readonly visao = signal<VisaoFinanceira | null>(null);
  readonly carregando = signal(true);
  readonly erro = signal('');
  readonly mesAtual: string;
  readonly mesMinimo: string;
  mesReferencia: string;
  mesComparacao: string;

  constructor() {
    this.mesAtual = this.dataHoje().slice(0, 7);
    this.mesMinimo = this.deslocarMes(this.mesAtual, -23);
    this.mesReferencia = this.mesAtual;
    this.mesComparacao = this.deslocarMes(this.mesAtual, -1);
    void this.carregar();
  }

  async carregar(): Promise<void> {
    this.carregando.set(true);
    this.erro.set('');
    try {
      const menorMes = this.mesReferencia < this.mesComparacao ? this.mesReferencia : this.mesComparacao;
      const maiorMes = this.mesReferencia > this.mesComparacao ? this.mesReferencia : this.mesComparacao;
      const inicio = `${menorMes}-01`;
      const fim = maiorMes === this.mesAtual ? this.dataHoje() : `${maiorMes}-${this.diasNoMes(maiorMes)}`;
      this.visao.set(await this.servico.obter(inicio, fim, 24, `${this.mesReferencia}-01`));
    } catch { this.erro.set('Não foi possível carregar os relatórios. Tente novamente.'); }
    finally { this.carregando.set(false); }
  }

  reais(centavos: number): string { return (centavos / 100).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' }); }
  percentual(parte: number, total: number): number { return total ? Math.round(parte / total * 100) : 0; }
  totalMes(mes: string, dados: VisaoFinanceira): number { return dados.serie_mensal.find(item => item.mes.slice(0, 7) === mes)?.despesas_centavos ?? 0; }
  despesasMes(mes: string, dados: VisaoFinanceira): number { return this.totalMes(mes, dados); }
  maiorValor(dados: VisaoFinanceira): number { return Math.max(1, ...dados.serie_mensal.flatMap(item => [item.receitas_centavos, item.despesas_centavos])); }
  rotuloMes(mes: string): string { return new Intl.DateTimeFormat('pt-BR', { month: 'long', year: 'numeric', timeZone: 'UTC' }).format(new Date(`${mes}-01T12:00:00Z`)); }
  variacao(mesBase: string, mesNovo: string, dados: VisaoFinanceira): string {
    const base = this.despesasMes(mesBase, dados);
    const novo = this.despesasMes(mesNovo, dados);
    if (!base) return 'Variação percentual indisponível: o mês de referência tem despesas zeradas.';
    const diferenca = Math.round((novo - base) / base * 100);
    return diferenca === 0 ? 'As despesas foram iguais nos dois meses.' : `As despesas ${diferenca > 0 ? 'aumentaram' : 'diminuíram'} ${Math.abs(diferenca)}% em ${this.rotuloMes(mesNovo)}.`;
  }

  private dataHoje(): string { return new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Sao_Paulo', year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date()); }
  private deslocarMes(mes: string, quantidade: number): string { const [ano, numero] = mes.split('-').map(Number); return `${new Date(Date.UTC(ano, numero - 1 + quantidade, 1)).toISOString().slice(0, 7)}`; }
  private diasNoMes(mes: string): string { const [ano, numero] = mes.split('-').map(Number); return String(new Date(Date.UTC(ano, numero, 0)).getUTCDate()).padStart(2, '0'); }
}
