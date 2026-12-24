import { Component, ElementRef, forwardRef, input, signal, viewChild } from '@angular/core';
import { ControlValueAccessor, NG_VALUE_ACCESSOR } from '@angular/forms';
import { converterParaCentavos, formatarCentavos } from './entrada-monetaria';

@Component({
  selector: 'app-campo-monetario',
  template: `
    <div class="campo">
      <span aria-hidden="true">R$</span>
      <input #entrada type="text" inputmode="decimal" [id]="identificador()" [disabled]="desabilitado()" [value]="texto()" [attr.aria-label]="rotulo()"
        [attr.aria-describedby]="descricaoAjuda()" [attr.aria-invalid]="mensagemErro() ? 'true' : null"
        (focus)="posicionarCursorNoFim($event)" (click)="posicionarCursorNoFim($event)"
        (input)="aoDigitar($event)" (keydown)="aoPressionar($event)" (blur)="aoSair()" />
    </div>
    @if (mensagemErro()) { <p class="erro-campo" role="alert">{{ mensagemErro() }}</p> }
  `,
  styles: [`
    .campo{display:flex;align-items:center;gap:8px;border:1px solid #cbd8ce;border-radius:8px;background:#fff;padding:0 12px;color:#527565}
    .campo:focus-within{outline:3px solid #bfd66b;outline-offset:2px}
    input{width:100%;min-width:0;border:0;outline:0;background:transparent;padding:12px 0;color:#183d33;font:inherit;text-align:right}
    .erro-campo{margin:5px 0 0;color:#a53a32;font-size:12px}
  `],
  providers: [{ provide: NG_VALUE_ACCESSOR, useExisting: forwardRef(() => CampoMonetarioComponent), multi: true }],
})
export class CampoMonetarioComponent implements ControlValueAccessor {
  readonly rotulo = input.required<string>();
  readonly identificador = input.required<string>();
  readonly descricaoAjuda = input<string | null>(null);
  readonly centavosMinimos = input(0);
  readonly texto = signal('');
  readonly mensagemErro = signal('');
  private readonly entrada = viewChild<ElementRef<HTMLInputElement>>('entrada');
  private valorCentavos: number | null = null;
  private alterado: () => void = () => {};
  private tocado: () => void = () => {};
  readonly desabilitado = signal(false);

  writeValue(centavos: number | null): void {
    this.valorCentavos = centavos;
    const texto = centavos === null ? '' : formatarCentavos(centavos);
    this.texto.set(texto);
    const elemento = this.entrada()?.nativeElement;
    if (elemento) elemento.value = texto;
    this.mensagemErro.set('');
  }

  registerOnChange(funcao: (centavos: number | null) => void): void { this.alterado = () => funcao(this.valorCentavos); }
  registerOnTouched(funcao: () => void): void { this.tocado = funcao; }
  setDisabledState(desabilitado: boolean): void {
    this.desabilitado.set(desabilitado);
    const elemento = this.entrada()?.nativeElement;
    if (elemento) elemento.disabled = desabilitado;
  }

  posicionarCursorNoFim(evento: Event): void {
    const elemento = evento.target as HTMLInputElement;
    const fim = elemento.value.length;
    elemento.setSelectionRange(fim, fim);
  }

  aoDigitar(evento: Event): void {
    const elemento = evento.target as HTMLInputElement;
    const texto = elemento.value;
    const digitosDepois = texto.slice(elemento.selectionStart ?? texto.length).replace(/\D/g, '').length;
    const centavos = converterParaCentavos(texto);
    if (centavos === null && /\d/.test(texto)) {
      this.texto.set(texto);
      this.valorCentavos = null;
      this.mensagemErro.set('O valor informado está fora do limite permitido.');
      this.alterado();
      return;
    }

    const formatado = centavos === null ? '' : formatarCentavos(centavos);
    this.texto.set(formatado);
    elemento.value = formatado;
    let posicao = formatado.length;
    let restantes = digitosDepois;
    while (posicao > 0 && restantes > 0) {
      posicao--;
      if (/\d/.test(formatado[posicao])) restantes--;
    }
    elemento.setSelectionRange(posicao, posicao);
    this.atualizarValor(centavos);
  }

  aoPressionar(evento: KeyboardEvent): void {
    const elemento = evento.target as HTMLInputElement;
    const inicio = elemento.selectionStart ?? 0;
    const fim = elemento.selectionEnd ?? inicio;
    if (inicio !== fim) return;
    if (evento.key === 'Backspace' && inicio > 0 && /[.,]/.test(elemento.value[inicio - 1])) {
      elemento.setSelectionRange(inicio - 1, inicio - 1);
    } else if (evento.key === 'Delete' && /[.,]/.test(elemento.value[inicio] ?? '')) {
      elemento.setSelectionRange(inicio + 1, inicio + 1);
    }
  }

  aoSair(): void {
    this.tocado();
    const centavos = converterParaCentavos(this.texto());
    if (centavos === null && /\d/.test(this.texto())) return;
    this.atualizarValor(centavos);
  }

  private atualizarValor(centavos: number | null): void {
    if (centavos !== null && centavos >= this.centavosMinimos()) {
      this.valorCentavos = centavos;
      this.mensagemErro.set('');
    } else {
      this.valorCentavos = null;
      this.mensagemErro.set(centavos === null ? 'Informe um valor.' : 'Informe um valor maior que zero.');
    }
    this.alterado();
  }
}
