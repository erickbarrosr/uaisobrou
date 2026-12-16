import { Routes } from '@angular/router';
import { protegerRota } from './core/proteger-rota.guard';
import { LayoutFinanceiroComponent } from './core/layout-financeiro.component';
export const rotas: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'entrar' },
  {
    path: 'entrar',
    loadComponent: () => import('./autenticacao/autenticacao.component').then(({ AutenticacaoComponent }) => AutenticacaoComponent),
  },
  {
    path: 'auth/confirmar',
    loadComponent: () => import('./autenticacao/autenticacao.component').then(({ AutenticacaoComponent }) => AutenticacaoComponent),
  },
  {
    path: 'auth/recuperar',
    loadComponent: () => import('./autenticacao/autenticacao.component').then(({ AutenticacaoComponent }) => AutenticacaoComponent),
  },
  {
    path: '',
    component: LayoutFinanceiroComponent,
    canActivate: [protegerRota],
    children: [
      { path: 'dashboard', loadComponent: () => import('./dashboard/dashboard-inicial.component').then(({ DashboardInicialComponent }) => DashboardInicialComponent) },
      { path: 'contas', loadComponent: () => import('./contas/contas.component').then(({ ContasComponent }) => ContasComponent) },
      { path: 'categorias', loadComponent: () => import('./categorias/categorias.component').then(({ CategoriasComponent }) => CategoriasComponent) },
      { path: 'transacoes', loadComponent: () => import('./movimentacoes/movimentacoes.component').then(({ MovimentacoesComponent }) => MovimentacoesComponent) },
      { path: 'relatorios', loadComponent: () => import('./relatorios/relatorios.component').then(({ RelatoriosComponent }) => RelatoriosComponent) },
      { path: 'configuracoes', loadComponent: () => import('./configuracoes/configuracoes.component').then(({ ConfiguracoesComponent }) => ConfiguracoesComponent) },
      { path: '', pathMatch: 'full', redirectTo: 'dashboard' },
    ],
  },
  { path: '**', redirectTo: 'entrar' },
];
