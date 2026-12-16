import { CanActivateFn, Router } from '@angular/router';
import { inject } from '@angular/core';
import { AutenticacaoService } from './autenticacao.service';

export const protegerRota: CanActivateFn = async (_rota, estado) => {
  const autenticacao = inject(AutenticacaoService);
  const roteador = inject(Router);
  const sessao = await autenticacao.obterSessaoValida();

  return sessao
    ? true
    : roteador.createUrlTree(['/entrar'], { queryParams: { retorno: estado.url } });
};
