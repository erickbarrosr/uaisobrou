import { Component, effect, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { AutenticacaoService } from '../core/autenticacao.service';

type ModoAutenticacao = 'entrar' | 'cadastro' | 'recuperacao' | 'nova_senha' | 'email_pendente' | 'confirmacao';

@Component({
  selector: 'app-autenticacao',
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './autenticacao.component.html',
  styleUrl: './autenticacao.component.scss',
})
export class AutenticacaoComponent {
  private readonly construtorFormulario = inject(FormBuilder).nonNullable;
  private readonly autenticacao = inject(AutenticacaoService);
  private readonly roteador = inject(Router);

  readonly modo = signal<ModoAutenticacao>('entrar');
  readonly carregando = signal(false);
  readonly mensagem = signal('');
  readonly erro = signal('');

  readonly formulario = this.construtorFormulario.group({
    nome: ['', [Validators.required, Validators.maxLength(120)]],
    email: ['', [Validators.required, Validators.email]],
    senha: ['', [Validators.required, Validators.minLength(8)]],
    confirmarSenha: [''],
  });

  constructor() {
    effect(() => {
      const evento = this.autenticacao.eventoAtual();
      const sessao = this.autenticacao.sessaoAtual();
      const restauracaoConcluida = this.autenticacao.restauracaoConcluida();

      if (evento === 'PASSWORD_RECOVERY') {
        this.modo.set('nova_senha');
        this.mensagem.set('Escolha uma senha nova para sua conta.');
      }

      if (sessao && this.modo() === 'confirmacao') {
        this.mensagem.set('E-mail confirmado. Sua conta está pronta.');
        void this.roteador.navigateByUrl('/dashboard');
      }

      if (!sessao && restauracaoConcluida && this.modo() === 'confirmacao' && !this.erro()) {
        this.definirErroDoLink();
      }
    });

    const url = new URL(window.location.href);
    const parametrosDoLink = new URLSearchParams(url.hash.replace(/^#/, ''));
    const erroDoLink = url.searchParams.has('error')
      || url.searchParams.has('error_code')
      || parametrosDoLink.has('error')
      || parametrosDoLink.has('error_code');

    if (url.pathname.endsWith('/auth/confirmar')) {
      this.modo.set('confirmacao');
      this.mensagem.set('Confirmando seu e-mail…');
      if (erroDoLink) this.definirErroDoLink();
      if (this.autenticacao.sessaoAtual()) void this.roteador.navigateByUrl('/dashboard');
    } else if (url.pathname.endsWith('/auth/recuperar') && erroDoLink) {
      this.modo.set('recuperacao');
      this.definirErroDoLink();
    }
  }

  async enviarFormulario(): Promise<void> {
    this.erro.set('');
    this.mensagem.set('');

    if (!this.autenticacao.autenticacaoConfigurada) {
      this.erro.set('A conexão com o serviço de autenticação ainda não foi configurada.');
      return;
    }

    const modoAtual = this.modo();
    const camposInvalidos = this.formulario.controls.email.invalid
      && ['entrar', 'cadastro', 'recuperacao'].includes(modoAtual)
      || this.formulario.controls.nome.invalid && modoAtual === 'cadastro'
      || this.formulario.controls.senha.invalid && ['entrar', 'cadastro', 'nova_senha'].includes(modoAtual);

    if (camposInvalidos) {
      this.formulario.markAllAsTouched();
      this.erro.set('Confira os campos destacados antes de continuar.');
      return;
    }

    const { nome, email, senha, confirmarSenha } = this.formulario.getRawValue();
    this.carregando.set(true);

    try {
      switch (this.modo()) {
        case 'entrar':
          await this.autenticacao.entrar(email, senha);
          await this.roteador.navigateByUrl('/dashboard');
          break;
        case 'cadastro':
          if (senha !== confirmarSenha) {
            this.erro.set('As senhas não coincidem.');
            return;
          }
          await this.autenticacao.cadastrar(nome.trim(), email, senha);
          this.modo.set('email_pendente');
          this.mensagem.set('Se o cadastro estiver disponível, enviaremos um link para confirmar seu e-mail.');
          break;
        case 'recuperacao':
          await this.autenticacao.solicitarRecuperacao(email);
          this.mensagem.set('Se este endereço tiver uma conta, enviaremos um link para recuperar o acesso.');
          break;
        case 'nova_senha':
          if (senha !== confirmarSenha) {
            this.erro.set('As senhas não coincidem.');
            return;
          }
          await this.autenticacao.alterarSenha(senha);
          await this.autenticacao.sair();
          this.modo.set('entrar');
          this.formulario.controls.senha.reset('');
          this.formulario.controls.confirmarSenha.reset('');
          this.mensagem.set('Senha alterada. Entre com sua nova senha.');
          break;
        case 'confirmacao':
          break;
      }
    } catch {
      if (this.modo() === 'entrar') {
        this.erro.set('E-mail ou senha inválidos. Confira os dados e tente novamente.');
      } else if (this.modo() === 'recuperacao') {
        this.erro.set('Não foi possível enviar o link agora. Tente novamente em instantes.');
      } else if (this.modo() === 'nova_senha') {
        this.definirErroDoLink();
      } else {
        this.erro.set('Não foi possível concluir o cadastro. Confira os dados e tente novamente.');
      }
    } finally {
      this.carregando.set(false);
    }
  }

  trocarModo(modo: ModoAutenticacao): void {
    this.modo.set(modo);
    this.mensagem.set('');
    this.erro.set('');
    this.formulario.controls.senha.reset('');
    this.formulario.controls.confirmarSenha.reset('');
  }

  textoBotao(): string {
    switch (this.modo()) {
      case 'entrar': return 'Entrar';
      case 'cadastro': return 'Criar conta';
      case 'recuperacao': return 'Enviar link';
      case 'nova_senha': return 'Salvar nova senha';
      case 'email_pendente': return 'Confirme seu e-mail';
      case 'confirmacao': return 'Aguardando confirmação';
    }
  }

  autenticacaoConfigurada(): boolean {
    return this.autenticacao.autenticacaoConfigurada;
  }

  titulo(): string {
    switch (this.modo()) {
      case 'entrar': return 'Que bom ter você de volta.';
      case 'cadastro': return 'Vamos começar pelo seu nome.';
      case 'recuperacao': return 'Vamos recuperar seu acesso.';
      case 'nova_senha': return 'Escolha uma senha nova.';
      case 'email_pendente': return 'Confirme seu e-mail.';
      case 'confirmacao': return 'Confira seu e-mail.';
    }
  }

  private definirErroDoLink(): void {
    this.erro.set('Este link expirou ou já foi usado. Peça um novo para continuar.');
  }
}
