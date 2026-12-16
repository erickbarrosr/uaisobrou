import { TestBed } from '@angular/core/testing';
import { AplicacaoPrincipal } from './app';

describe('AplicacaoPrincipal', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AplicacaoPrincipal],
    })
      .compileComponents();
  });

  it('should create the app', () => {
    const fixture = TestBed.createComponent(AplicacaoPrincipal);
    const aplicacao = fixture.componentInstance;
    expect(aplicacao).toBeTruthy();
  });

  it('renderiza a área de navegação', async () => {
    const fixture = TestBed.createComponent(AplicacaoPrincipal);
    await fixture.whenStable();
    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('router-outlet')).not.toBeNull();
  });
});
