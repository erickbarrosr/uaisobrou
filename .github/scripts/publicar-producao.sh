#!/usr/bin/env bash
set -euo pipefail

revisao_atual() {
  local ponta_main
  ponta_main=$(gh api "repos/$GITHUB_REPOSITORY/git/ref/heads/main" --jq '.object.sha') || exit 1
  if [[ "$ponta_main" != "$GITHUB_SHA" ]]; then
    echo "A revisão $GITHUB_SHA foi superada pela main ($ponta_main)."
    return 1
  fi
}

revisao_atual || exit 0

: "${VERCEL_TOKEN:?Configure VERCEL_TOKEN no ambiente production do GitHub.}"
: "${VERCEL_ORG_ID:?Configure VERCEL_ORG_ID no ambiente production do GitHub.}"
: "${VERCEL_PROJECT_ID:?Configure VERCEL_PROJECT_ID no ambiente production do GitHub.}"
: "${DOMINIO_PRODUCAO:?Configure DOMINIO_PRODUCAO no ambiente production do GitHub.}"
: "${SUPABASE_DB_URL:?Configure SUPABASE_DB_URL no ambiente production do GitHub.}"
: "${SUPABASE_REF_PRODUCAO:?Configure SUPABASE_REF_PRODUCAO no ambiente production do GitHub.}"

node --input-type=module <<'JS'
const referencia = process.env.SUPABASE_REF_PRODUCAO;
const endereco = URL.parse(process.env.SUPABASE_DB_URL);
const conexaoDireta = endereco?.hostname === `db.${referencia}.supabase.co` &&
  endereco.username === 'postgres';
const conexaoPooler = endereco?.hostname.endsWith('.pooler.supabase.com') &&
  endereco.username === `postgres.${referencia}`;

if (!/^[a-z]{20}$/.test(referencia) || !['postgres:', 'postgresql:'].includes(endereco?.protocol) ||
    !(conexaoDireta || conexaoPooler) || endereco.pathname !== '/postgres' ||
    !['', '5432'].includes(endereco.port) || !endereco.password) {
  throw new Error('A conexão do banco deve apontar ao projeto Supabase de produção e usar a porta 5432.');
}
JS

consultar_deploy() {
  node --input-type=module - "$1" <<'JS'
const identificador = process.argv[2];
const endereco = new URL(`https://api.vercel.com/v13/deployments/${encodeURIComponent(identificador)}`);
endereco.searchParams.set('teamId', process.env.VERCEL_ORG_ID);
const resposta = await fetch(endereco, {
  headers: { Authorization: `Bearer ${process.env.VERCEL_TOKEN}` },
  signal: AbortSignal.timeout(15_000),
});
if (!resposta.ok) throw new Error(`Falha ao consultar deploy na Vercel (HTTP ${resposta.status}).`);
const deploy = await resposta.json();
if (deploy.projectId !== process.env.VERCEL_PROJECT_ID || deploy.target !== 'production') {
  throw new Error('O deploy encontrado não pertence ao projeto e ambiente de produção esperados.');
}
console.log(JSON.stringify({ id: deploy.id, estado: deploy.readyState, revisao: deploy.meta?.revisaoPublicada }));
JS
}

deploy_atual=$(consultar_deploy "$DOMINIO_PRODUCAO")
if jq -e --arg revisao "$GITHUB_SHA" '.revisao == $revisao and .estado == "READY"' <<< "$deploy_atual" >/dev/null; then
  echo "A revisão $GITHUB_SHA já está no domínio de produção."
  exit 0
fi

revisao_atual || exit 0
echo "Aplicando as migrações pendentes da revisão $GITHUB_SHA."
frontend/node_modules/.bin/supabase db push --remote="$SUPABASE_DB_URL" --skip-vault --yes
unset SUPABASE_DB_URL

url_candidata=$(vercel deploy --prod --skip-domain --yes --meta "revisaoPublicada=$GITHUB_SHA")
if [[ ! "$url_candidata" =~ ^https://[a-z0-9-]+\.vercel\.app$ ]]; then
  echo 'A Vercel não retornou uma URL de deploy válida.' >&2
  exit 1
fi
deploy_candidato=$(consultar_deploy "${url_candidata#https://}")
id_candidato=$(jq -er --arg revisao "$GITHUB_SHA" \
  'select(.revisao == $revisao and .estado == "READY") | .id' <<< "$deploy_candidato")
printf 'Candidato %s (%s) para %s\n' "$id_candidato" "$url_candidata" "$GITHUB_SHA"

# A autorização expira em cinco minutos e vale somente para este deploy.
autorizacao=$(node --input-type=module - "$id_candidato" <<'JS'
const url = new URL(`https://api.vercel.com/aliases/${encodeURIComponent(process.argv[2])}/protection-bypass`);
url.searchParams.set('teamId', process.env.VERCEL_ORG_ID);
const resposta = await fetch(url, {
  method: 'PATCH',
  headers: { Authorization: `Bearer ${process.env.VERCEL_TOKEN}`, 'Content-Type': 'application/json' },
  body: JSON.stringify({ ttl: 300 }),
  signal: AbortSignal.timeout(15_000),
});
if (!resposta.ok) throw new Error(`Autorização do candidato falhou (HTTP ${resposta.status}).`);
const { protectionBypass } = await resposta.json();
const chaves = Object.entries(protectionBypass).filter(([, acesso]) =>
  acesso.scope === 'shareable-link' && acesso.expires > Date.now() / 1000 &&
  acesso.expires - acesso.createdAt / 1000 <= 301);
if (chaves.length !== 1) throw new Error('Não foi possível identificar o acesso temporário.');
console.log(chaves[0][0]);
JS
)
echo "::add-mask::$autorizacao"
diretorio=$(mktemp -d)
trap 'rm -f "$diretorio/cookies" "$diretorio/resposta"; rmdir "$diretorio"' EXIT

autorizar_candidato() {
  # Não siga redirecionamentos com a credencial. O cookie vale no host do candidato.
  : > "$diretorio/cookies"
  curl --silent --show-error --max-time 15 --cookie-jar "$diretorio/cookies" \
    --output /dev/null "$url_candidata/?_vercel_share=$autorizacao"
}

baixar_do_candidato() {
  local status_http
  status_http=$(curl --silent --show-error --max-time 15 --cookie "$diretorio/cookies" \
    --output "$diretorio/resposta" --write-out '%{http_code}' "$url_candidata$1") || return 1
  printf '%s HTTP %s\n' "$1" "$status_http" >&2
  [[ "$status_http" == 200 ]] || return 1
  cat "$diretorio/resposta"
}

# A autorização temporária pode levar alguns segundos para valer na rede da Vercel.
pagina=''
for tentativa in {1..12}; do
  if autorizar_candidato && pagina=$(baixar_do_candidato /); then
    break
  fi
  if [[ "$tentativa" == 12 ]]; then
    echo 'A aplicação candidata não respondeu com HTTP 200 após as tentativas de autenticação.' >&2
    exit 1
  fi
  sleep 5
done
arquivo_principal=$(sed -nE 's/.*<script src="(main-[A-Za-z0-9]+\.js)"[^>]*>.*/\1/p' <<< "$pagina")
[[ "$arquivo_principal" =~ ^main-[A-Za-z0-9]+\.js$ ]] || { echo 'Bundle Angular ausente no candidato.' >&2; exit 1; }
for rota in /entrar /auth/confirmar /auth/recuperar; do
  pagina_rota=$(baixar_do_candidato "$rota")
  if [[ "$pagina_rota" != *"src=\"$arquivo_principal\""* ]]; then
    echo "A rota $rota não retornou a página da aplicação." >&2
    exit 1
  fi
done

bundle=$(baixar_do_candidato "/$arquivo_principal")
url_supabase="https://$SUPABASE_REF_PRODUCAO.supabase.co"
chave_publica=$(grep -oE 'sb_publishable_[A-Za-z0-9_-]+' <<< "$bundle" | sort -u)
if [[ "$bundle" != *"\"$url_supabase\""* && "$bundle" != *"'$url_supabase'"* && "$bundle" != *"\`$url_supabase\`"* ]] ||
  [[ ! "$chave_publica" =~ ^sb_publishable_[A-Za-z0-9_-]+$ ]]; then
  echo 'O bundle não aponta ao Supabase de produção com uma chave publicável.' >&2
  exit 1
fi
curl --fail --silent --show-error --max-time 30 --output /dev/null \
  --header "apikey: $chave_publica" "$url_supabase/auth/v1/settings"

revisao_atual || exit 0
vercel promote "$id_candidato" --yes

for tentativa in {1..10}; do
  if deploy_atual=$(consultar_deploy "$DOMINIO_PRODUCAO") &&
    jq -e --arg id "$id_candidato" '.id == $id' <<< "$deploy_atual" >/dev/null; then
    printf 'Revisão %s publicada em https://%s (deploy %s).\n' "$GITHUB_SHA" "$DOMINIO_PRODUCAO" "$id_candidato"
    exit 0
  fi
  sleep 2
done

echo 'A promoção foi solicitada, mas o domínio ainda não aponta ao candidato. Consulte o deploy antes de repetir.' >&2
exit 1
