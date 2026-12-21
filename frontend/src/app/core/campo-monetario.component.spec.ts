import { TestBed } from '@angular/core/testing';
import { Component } from '@angular/core';
import { FormControl, ReactiveFormsModule, Validators } from '@angular/forms';
import { describe, expect, it } from 'vitest';
import { CampoMonetarioComponent } from './campo-monetario.component';

@Component({
  imports: [ReactiveFormsModule, CampoMonetarioComponent],
  template: `<app-campo-monetario [formControl]="valor" identificador="valor" rotulo="Valor" [centavosMinimos]="1" />`,
})
class FormularioDeTeste {
  readonly valor = new FormControl<number | null>(null, Validators.required);
}

describe('CampoMonetarioComponent', () => {
  it('formata a entrada, invalida excesso e permite corrigir', async () => {
    await TestBed.configureTestingModule({ imports: [FormularioDeTeste] }).compileComponents();
    const fixture = TestBed.createComponent(FormularioDeTeste);
    fixture.detectChanges();
    const entrada = fixture.nativeElement.querySelector('input') as HTMLInputElement;

    entrada.value = '123456';
    entrada.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    expect(entrada.value).toBe('1.234,56');
    expect(fixture.componentInstance.valor.value).toBe(123456);

    entrada.value = '100000000000';
    entrada.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    expect(fixture.componentInstance.valor.invalid).toBe(true);
    expect(fixture.componentInstance.valor.value).toBeNull();
    expect(fixture.nativeElement.textContent).toContain('fora do limite');

    entrada.value = '1050';
    entrada.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    expect(entrada.value).toBe('10,50');
    expect(fixture.componentInstance.valor.value).toBe(1050);

    fixture.componentInstance.valor.setValue(123456);
    fixture.detectChanges();
    expect(entrada.value).toBe('1.234,56');
    entrada.value = '';
    entrada.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    expect(fixture.componentInstance.valor.value).toBeNull();
    expect(fixture.componentInstance.valor.invalid).toBe(true);
  });
});
