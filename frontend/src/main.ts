import { bootstrapApplication } from '@angular/platform-browser';
import { configuracaoAplicacao } from './app/app.config';
import { AplicacaoPrincipal } from './app/app';

bootstrapApplication(AplicacaoPrincipal, configuracaoAplicacao)
  .catch((erro) => console.error(erro));
