import { config } from 'dotenv';
import { writeFile } from 'node:fs/promises';

config();

const urlSupabase = process.env.SUPABASE_URL || 'http://127.0.0.1:55421';
const chaveInformada = process.env.SUPABASE_ANON_KEY || '';
const chavePublicaSupabase = chaveInformada.startsWith('eyJ') || chaveInformada.startsWith('sb_publishable_')
  ? chaveInformada
  : '';

const conteudoAmbiente = `export const ambiente = {
  urlSupabase: ${JSON.stringify(urlSupabase)},
  chavePublicaSupabase: ${JSON.stringify(chavePublicaSupabase)},
};
`;

await writeFile('src/environments/environment.ts', conteudoAmbiente, 'utf8');
