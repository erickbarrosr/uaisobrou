import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { config } from 'dotenv';
import { createClient } from '@supabase/supabase-js';

config();

const urlSupabase = process.env.SUPABASE_URL;
const chavePublicaSupabase = process.env.SUPABASE_ANON_KEY;
const chaveAdministrativa = process.env.SUPABASE_SERVICE_ROLE_KEY;
if (!urlSupabase || !chavePublicaSupabase || !chaveAdministrativa) {
  throw new Error('Configure o Supabase local e obtenha a chave de serviço temporária com supabase status.');
}

const identificadorUsuario = randomUUID();
const emailTeste = `uai-concorrencia-${identificadorUsuario}@example.local`;
const senhaTeste = 'TesteLocal-1234';
const cliente = createClient(urlSupabase, chavePublicaSupabase, {
  auth: { autoRefreshToken: false, detectSessionInUrl: false, persistSession: false },
});
const clienteAdministrativo = createClient(urlSupabase, chaveAdministrativa, {
  auth: { autoRefreshToken: false, detectSessionInUrl: false, persistSession: false },
});
const dataHoje = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'America/Sao_Paulo', year: 'numeric', month: '2-digit', day: '2-digit',
}).format(new Date());

let sessaoCriada = false;
let usuarioCriado = false;
try {
  const { error: erroCadastro } = await clienteAdministrativo.auth.admin.createUser({
    id: identificadorUsuario,
    email: emailTeste,
    password: senhaTeste,
    email_confirm: true,
    user_metadata: { nome: 'Teste concorrente' },
  });
  assert.equal(erroCadastro, null, 'A conta descartável deve ser criada no Supabase local.');
  usuarioCriado = true;
  const { error: erroLogin } = await cliente.auth.signInWithPassword({ email: emailTeste, password: senhaTeste });
  assert.equal(erroLogin, null, 'A conta descartável deve iniciar uma sessão local.');
  sessaoCriada = true;

  const { data: conta, error: erroConta } = await cliente.rpc('criar_conta', {
    nome_conta: 'Conta para concorrência', tipo_conta: 'conta_corrente', saldo_inicial_centavos: 30000,
  });
  assert.equal(erroConta, null, 'A conta de origem deve estar disponível.');
  const { data: cartao, error: erroCartao } = await cliente.rpc('criar_conta', {
    nome_conta: 'Cartão para concorrência', tipo_conta: 'cartao_credito', saldo_inicial_centavos: 10000,
  });
  assert.equal(erroCartao, null, 'O cartão deve ter uma dívida de R$ 100.');

  const identificadoresSolicitacao = [randomUUID(), randomUUID()];
  const pagamentos = await Promise.allSettled([
    cliente.rpc('criar_pagamento_cartao', {
      id_solicitacao: identificadoresSolicitacao[0],
      valor_centavos: 7000,
      data_movimentacao: dataHoje,
      identificador_conta_origem: conta,
      identificador_cartao_destino: cartao,
      descricao_movimentacao: 'Primeira tentativa simultânea',
    }),
    cliente.rpc('criar_pagamento_cartao', {
      id_solicitacao: identificadoresSolicitacao[1],
      valor_centavos: 7000,
      data_movimentacao: dataHoje,
      identificador_conta_origem: conta,
      identificador_cartao_destino: cartao,
      descricao_movimentacao: 'Segunda tentativa simultânea',
    }),
  ]);
  const pagamentosAceitos = pagamentos.filter((resultado) =>
    resultado.status === 'fulfilled' && resultado.value.error === null,
  );
  assert.equal(pagamentosAceitos.length, 1, 'Somente um dos pagamentos simultâneos pode consumir o saldo disponível.');

  const { data: contas, error: erroListagem } = await cliente.rpc('listar_contas');
  assert.equal(erroListagem, null, 'Os saldos precisam continuar consultáveis.');
  assert.equal(contas.find((item) => item.id === cartao).saldo_atual_centavos, 3000);
  const { data: movimentacoes, error: erroMovimentacoes } = await cliente.rpc('buscar_movimentacoes', {
    limite_resultados: 100,
  });
  assert.equal(erroMovimentacoes, null, 'O histórico precisa continuar consultável.');
  assert.equal(movimentacoes.filter((item) => item.tipo === 'pagamento_cartao').length, 1);

  const { data: segundoCartao, error: erroSegundoCartao } = await cliente.rpc('criar_conta', {
    nome_conta: 'Cartão para reenvio', tipo_conta: 'cartao_credito', saldo_inicial_centavos: 5000,
  });
  assert.equal(erroSegundoCartao, null, 'O segundo cartão deve estar disponível.');
  const identificadorReenvio = randomUUID();
  const reenvios = await Promise.all([
    cliente.rpc('criar_pagamento_cartao', {
      id_solicitacao: identificadorReenvio,
      valor_centavos: 2500,
      data_movimentacao: dataHoje,
      identificador_conta_origem: conta,
      identificador_cartao_destino: segundoCartao,
      descricao_movimentacao: 'Reenvio simultâneo',
    }),
    cliente.rpc('criar_pagamento_cartao', {
      id_solicitacao: identificadorReenvio,
      valor_centavos: 2500,
      data_movimentacao: dataHoje,
      identificador_conta_origem: conta,
      identificador_cartao_destino: segundoCartao,
      descricao_movimentacao: 'Reenvio simultâneo',
    }),
  ]);
  assert.equal(reenvios[0].error, null, 'A primeira gravação idempotente deve ser aceita.');
  assert.equal(reenvios[1].error, null, 'A repetição simultânea deve recuperar o resultado anterior.');
  assert.equal(reenvios[0].data, reenvios[1].data);

  const { data: contasAtualizadas, error: erroContasAtualizadas } = await cliente.rpc('listar_contas');
  assert.equal(erroContasAtualizadas, null);
  assert.equal(contasAtualizadas.find((item) => item.id === segundoCartao).saldo_atual_centavos, 2500);
  const { data: historicoAtualizado, error: erroHistoricoAtualizado } = await cliente.rpc('buscar_movimentacoes', {
    limite_resultados: 100,
  });
  assert.equal(erroHistoricoAtualizado, null);
  assert.equal(historicoAtualizado.filter((item) => item.cartao_destino_id === segundoCartao).length, 1);
  console.log('✓ Pagamentos concorrentes mantêm uma única cobrança válida.');
} finally {
  if (sessaoCriada) await cliente.auth.signOut({ scope: 'local' });
  if (usuarioCriado) await clienteAdministrativo.auth.admin.deleteUser(identificadorUsuario);
}
