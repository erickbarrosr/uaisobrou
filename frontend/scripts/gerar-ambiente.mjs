import { config } from 'dotenv';
import { writeFile } from 'node:fs/promises';

config();

const urlSupabase = process.env.SUPABASE_URL || 'http://127.0.0.1:55421';
const chaveInformada = process.env.SUPABASE_ANON_KEY || '';
const chavePublicaSupabase = chaveEhPublica(chaveInformada) ? chaveInformada : '';
const buildHospedado = process.env.VERCEL === '1' ||
  ['preview', 'production'].includes(process.env.VERCEL_ENV);

if (buildHospedado) {
  const enderecoSupabase = URL.parse(urlSupabase);
  const hostSupabase = enderecoSupabase?.hostname.replace(/\.$/, '') ?? '';

  if (enderecoSupabase?.protocol !== 'https:' || enderecoSupabase.username ||
      enderecoSupabase.password || hostSupabase === 'localhost' ||
      hostSupabase.endsWith('.localhost') || hostSupabase.startsWith('127.') ||
      hostSupabase === '0.0.0.0' || hostSupabase.startsWith('[')) {
    throw new Error('Configure SUPABASE_URL com a URL HTTPS do Supabase deste ambiente.');
  }

  if (!chavePublicaSupabase) {
    throw new Error('Configure SUPABASE_ANON_KEY com uma chave pública do Supabase deste ambiente.');
  }
}

const conteudoAmbiente = `export const ambiente = {
  urlSupabase: ${JSON.stringify(urlSupabase)},
  chavePublicaSupabase: ${JSON.stringify(chavePublicaSupabase)},
};
`;

await writeFile('src/environments/environment.ts', conteudoAmbiente, 'utf8');

function chaveEhPublica(chave) {
  if (/^sb_publishable_[\w-]+$/.test(chave)) return true;
  if (!/^eyJ[\w-]+\.[\w-]+\.[\w-]+$/.test(chave)) return false;

  try {
    const dadosChave = Buffer.from(chave.split('.')[1], 'base64url').toString('utf8');
    return JSON.parse(dadosChave)?.role === 'anon';
  } catch {
    return false;
  }
}
