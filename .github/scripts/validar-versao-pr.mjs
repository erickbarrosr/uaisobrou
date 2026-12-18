import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';

const shaBase = process.argv[2];
if (!/^[a-f0-9]{40}$/.test(shaBase ?? '')) {
  throw new Error('Informe o SHA do commit base do PR.');
}

const manifestoBase = JSON.parse(execFileSync(
  'git', ['show', `${shaBase}:frontend/package.json`], { encoding: 'utf8' },
));
const partes = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/.exec(manifestoBase.version);
if (!partes) {
  throw new Error('A versão na base deve ter o formato major.minor.patch.');
}

const [, maior, menor, patch] = partes;
const versaoEsperada = `${maior}.${menor}.${BigInt(patch) + 1n}`;
const manifesto = JSON.parse(readFileSync('package.json', 'utf8'));
if (manifesto.version !== versaoEsperada) {
  throw new Error(`Atualize o package.json de ${manifestoBase.version} para ${versaoEsperada}. Versão encontrada: ${manifesto.version}.`);
}

if (!existsSync('package-lock.json')) {
  throw new Error('Inclua o package-lock.json versionado no PR.');
}
const lockfile = JSON.parse(readFileSync('package-lock.json', 'utf8'));
if (lockfile.version !== versaoEsperada || lockfile.packages?.['']?.version !== versaoEsperada) {
  throw new Error(`Sincronize a versão do pacote raiz no package-lock.json para ${versaoEsperada} e inclua o arquivo no PR.`);
}

console.log(`Versão ${versaoEsperada} validada para o PR.`);
