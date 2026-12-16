import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { config } from 'dotenv';
import { createClient } from '@supabase/supabase-js';

config();

const urlSupabase = process.env.SUPABASE_URL;
const chavePublicaSupabase = process.env.SUPABASE_ANON_KEY;
const urlMailpit = process.env.MAILPIT_URL || 'http://127.0.0.1:55424';

if (!urlSupabase || !chavePublicaSupabase) {
  throw new Error('Configure SUPABASE_URL e SUPABASE_ANON_KEY no arquivo .env.');
}

const cliente = createClient(urlSupabase, chavePublicaSupabase, {
  auth: { autoRefreshToken: false, detectSessionInUrl: false, persistSession: false },
});
const emailTeste = `uai-teste-${Date.now()}@example.local`;
const senhaInicial = 'TesteLocal-1234';
const senhaNova = 'TesteLocal-5678';
const emailExpirado = `uai-expirado-${Date.now()}@example.local`;

function registrarVerificacao(descricao) {
  console.log(`✓ ${descricao}`);
}

async function listarMensagens() {
  const resposta = await fetch(`${urlMailpit}/api/v1/messages?limit=100`);
  assert.equal(resposta.ok, true, 'Mailpit local precisa estar disponível.');
  const dados = await resposta.json();
  return dados.messages ?? [];
}

async function aguardarLink(email, mensagensAnteriores = new Set()) {
  for (let tentativa = 0; tentativa < 30; tentativa += 1) {
    const mensagens = await listarMensagens();
    const mensagem = mensagens.find((item) => {
      const identificador = item.ID ?? item.Id ?? item.id;
      return JSON.stringify(item).toLowerCase().includes(email.toLowerCase())
        && !mensagensAnteriores.has(identificador);
    });

    if (mensagem) {
      const identificador = mensagem.ID ?? mensagem.Id ?? mensagem.id;
      const resposta = await fetch(`${urlMailpit}/api/v1/message/${identificador}`);
      assert.equal(resposta.ok, true, 'A mensagem de teste precisa estar disponível no Mailpit.');
      const detalhe = await resposta.json();
      const conteudos = [detalhe.Text, detalhe.HTML, detalhe.text, detalhe.html]
        .filter((conteudo) => typeof conteudo === 'string');
      const links = conteudos.flatMap((conteudo) =>
        [...conteudo.replaceAll('&amp;', '&').matchAll(/https?:\/\/[^\s"'<>]+/g)]
          .map((correspondencia) => correspondencia[0]),
      );
      const link = links.find((item) => item.includes('/auth/v1/verify?'));
      if (link) return { link, identificador };
    }

    await new Promise((resolver) => setTimeout(resolver, 300));
  }

  throw new Error('A mensagem de autenticação não chegou ao Mailpit local.');
}

async function verificarLink(link) {
  const resposta = await fetch(link, { redirect: 'manual' });
  const destino = resposta.headers.get('location') ?? '';
  return { status: resposta.status, destino };
}

function retrocederDataDoToken(identificadorUsuario, coluna) {
  const colunasPermitidas = ['confirmation_sent_at', 'recovery_sent_at'];
  assert.ok(colunasPermitidas.includes(coluna), 'A coluna de expiração precisa ser permitida.');
  const consulta = `update auth.users set ${coluna} = now() - interval '2 hours' where id = '${identificadorUsuario}'`;
  execFileSync('docker', [
    'exec', 'supabase_db_uaisobrou', 'psql', '-U', 'postgres', '-d', 'postgres',
    '-v', 'ON_ERROR_STOP=1', '-c', consulta,
  ], { stdio: 'ignore' });
}

const { data: cadastro, error: erroCadastro } = await cliente.auth.signUp({
  email: emailTeste,
  password: senhaInicial,
  options: {
    data: { nome: 'Pessoa de teste local' },
    emailRedirectTo: 'http://127.0.0.1:4200/auth/confirmar',
  },
});

assert.equal(erroCadastro, null, 'O cadastro local deve ser aceito.');
assert.equal(Boolean(cadastro.session), false, 'A sessão só deve existir depois da confirmação do e-mail.');
registrarVerificacao('cadastro exige confirmação de e-mail');

await new Promise((resolver) => setTimeout(resolver, 1200));
const { data: cadastroRepetido, error: erroCadastroRepetido } = await cliente.auth.signUp({
  email: emailTeste,
  password: senhaInicial,
  options: { emailRedirectTo: 'http://127.0.0.1:4200/auth/confirmar' },
});
assert.ok(
  !erroCadastroRepetido || erroCadastroRepetido.code === 'over_email_send_rate_limit',
  'A repetição de cadastro não pode retornar um erro que identifique o e-mail.',
);
assert.equal(Boolean(cadastroRepetido?.session), false, 'A tentativa repetida não deve criar outra sessão.');
registrarVerificacao('cadastro repetido não revela se o endereço já existe');

const linkConfirmacao = await aguardarLink(emailTeste);
const confirmacao = await verificarLink(linkConfirmacao.link);
assert.ok([302, 303].includes(confirmacao.status), 'O link de confirmação válido deve redirecionar.');
assert.ok(confirmacao.destino.includes('/auth/confirmar'), 'A confirmação retorna ao frontend.');
registrarVerificacao('link de confirmação válido redireciona para o frontend');

const confirmacaoRepetida = await verificarLink(linkConfirmacao.link);
assert.ok(
  confirmacaoRepetida.destino.includes('error') || [400, 401, 403, 422].includes(confirmacaoRepetida.status),
  'Um link de confirmação usado não pode ser aceito novamente.',
);
registrarVerificacao('link de confirmação reutilizado é rejeitado');

const { data: cadastroExpiracao, error: erroCadastroExpiracao } = await cliente.auth.signUp({
  email: emailExpirado,
  password: senhaInicial,
  options: { data: { nome: 'Teste de link expirado' } },
});
assert.equal(erroCadastroExpiracao, null, 'A conta descartável para testar expiração deve ser criada.');
const linkConfirmacaoExpirado = await aguardarLink(emailExpirado);
retrocederDataDoToken(cadastroExpiracao.user.id, 'confirmation_sent_at');
const confirmacaoExpirada = await verificarLink(linkConfirmacaoExpirado.link);
assert.ok(
  confirmacaoExpirada.destino.includes('error') || [400, 401, 403, 422].includes(confirmacaoExpirada.status),
  'O link de confirmação vencido não pode ser aceito.',
);
registrarVerificacao('link de confirmação expirado é rejeitado');

const { error: erroSenhaInvalida } = await cliente.auth.signInWithPassword({
  email: emailTeste,
  password: 'senha-incorreta-de-teste',
});
assert.ok(erroSenhaInvalida, 'Credenciais inválidas precisam ser rejeitadas.');
registrarVerificacao('credenciais inválidas são rejeitadas');

const { error: erroEntrada } = await cliente.auth.signInWithPassword({ email: emailTeste, password: senhaInicial });
assert.equal(erroEntrada, null, 'A conta confirmada deve permitir a entrada.');
const { data: sessaoAtiva } = await cliente.auth.getSession();
assert.ok(sessaoAtiva.session, 'A entrada válida precisa manter uma sessão.');
await cliente.auth.signOut({ scope: 'local' });
const { data: sessaoEncerrada } = await cliente.auth.getSession();
assert.equal(sessaoEncerrada.session, null, 'Sair deve remover a sessão local.');
registrarVerificacao('entrada válida mantém sessão e logout a encerra');

const mensagensAnteriores = new Set((await listarMensagens()).map((mensagem) => mensagem.ID ?? mensagem.Id ?? mensagem.id));
const { error: erroRecuperacao } = await cliente.auth.resetPasswordForEmail(emailTeste, {
  redirectTo: 'http://127.0.0.1:4200/auth/recuperar',
});
assert.equal(erroRecuperacao, null, 'A solicitação de recuperação deve ser aceita.');

const linkRecuperacao = await aguardarLink(emailTeste, mensagensAnteriores);
const recuperacao = await verificarLink(linkRecuperacao.link);
assert.ok([302, 303].includes(recuperacao.status), 'O link de recuperação válido deve redirecionar.');
const sessaoRedefinicao = new URL(recuperacao.destino);
const tokens = new URLSearchParams(sessaoRedefinicao.hash.replace(/^#/, ''));
const tokenAcesso = tokens.get('access_token');
const tokenRenovacao = tokens.get('refresh_token');
assert.ok(tokenAcesso && tokenRenovacao, 'O link deve criar uma sessão de redefinição.');

const clienteRecuperacao = createClient(urlSupabase, chavePublicaSupabase, {
  auth: { autoRefreshToken: false, detectSessionInUrl: false, persistSession: false },
});
const { error: erroSessaoRecuperacao } = await clienteRecuperacao.auth.setSession({
  access_token: tokenAcesso,
  refresh_token: tokenRenovacao,
});
assert.equal(erroSessaoRecuperacao, null, 'A sessão do link de recuperação deve ser válida.');
const { error: erroAlteracaoSenha } = await clienteRecuperacao.auth.updateUser({ password: senhaNova });
assert.equal(erroAlteracaoSenha, null, 'A sessão de recuperação deve permitir uma senha nova.');
registrarVerificacao('link de recuperação válido permite trocar a senha');

const { error: erroEmailDesconhecido } = await cliente.auth.resetPasswordForEmail(
  `nao-cadastrado-${Date.now()}@example.local`,
  { redirectTo: 'http://127.0.0.1:4200/auth/recuperar' },
);
assert.equal(erroEmailDesconhecido, null, 'A resposta de recuperação deve preservar a privacidade do e-mail.');
registrarVerificacao('recuperação usa uma resposta que não revela e-mail cadastrado');

const recuperacaoRepetida = await verificarLink(linkRecuperacao.link);
assert.ok(
  recuperacaoRepetida.destino.includes('error') || [400, 401, 403, 422].includes(recuperacaoRepetida.status),
  'Um link de recuperação usado não pode ser aceito novamente.',
);
registrarVerificacao('link de recuperação reutilizado é rejeitado');

const { error: erroSenhaAntiga } = await cliente.auth.signInWithPassword({ email: emailTeste, password: senhaInicial });
assert.ok(erroSenhaAntiga, 'A senha anterior precisa deixar de funcionar.');
const { data: entradaNova, error: erroSenhaNova } = await cliente.auth.signInWithPassword({ email: emailTeste, password: senhaNova });
assert.equal(erroSenhaNova, null, 'A senha nova precisa permitir a entrada.');
assert.ok(entradaNova.session, 'A senha nova deve abrir uma sessão.');
await cliente.auth.signOut({ scope: 'local' });
registrarVerificacao('senha antiga falha, senha nova funciona e a sessão pode ser encerrada');

const mensagensAntesDaExpiracao = new Set((await listarMensagens()).map((mensagem) => mensagem.ID ?? mensagem.Id ?? mensagem.id));
const { error: erroRecuperacaoExpiracao } = await cliente.auth.resetPasswordForEmail(emailTeste, {
  redirectTo: 'http://127.0.0.1:4200/auth/recuperar',
});
assert.equal(erroRecuperacaoExpiracao, null, 'Uma segunda solicitação de recuperação deve ser aceita.');
const linkRecuperacaoExpirado = await aguardarLink(emailTeste, mensagensAntesDaExpiracao);
retrocederDataDoToken(cadastro.user.id, 'recovery_sent_at');
const recuperacaoExpirada = await verificarLink(linkRecuperacaoExpirado.link);
assert.ok(
  recuperacaoExpirada.destino.includes('error') || [400, 401, 403, 422].includes(recuperacaoExpirada.status),
  'O link de recuperação vencido não pode ser aceito.',
);
registrarVerificacao('link de recuperação expirado é rejeitado');
