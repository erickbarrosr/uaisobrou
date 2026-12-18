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

: "${VERCEL_TOKEN:?Configure VERCEL_TOKEN no ambiente production do GitHub.}"
: "${VERCEL_ORG_ID:?Configure VERCEL_ORG_ID no ambiente production do GitHub.}"
: "${VERCEL_PROJECT_ID:?Configure VERCEL_PROJECT_ID no ambiente production do GitHub.}"
: "${DOMINIO_PRODUCAO:?Configure DOMINIO_PRODUCAO no ambiente production do GitHub.}"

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
console.log(JSON.stringify({
  id: deploy.id,
  estado: deploy.readyState,
  revisao: deploy.meta?.revisaoPublicada,
  versao: deploy.meta?.versaoPublicada,
}));
JS
}

versao=$(jq -er '.version | strings' frontend/package.json)
formato_versao='^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'
if [[ ! "$versao" =~ $formato_versao ]]; then
  echo 'A versão de produção deve usar o formato major.minor.patch.' >&2
  exit 1
fi

identificar_deploy_da_revisao() {
  jq -er --arg revisao "$GITHUB_SHA" --arg versao "$versao" \
    'select(.revisao == $revisao and .versao == $versao and .estado == "READY") | .id | strings | select(length > 0)' <<< "$1"
}

consultar_objeto_tag() {
  local tag=$1
  gh api "repos/$GITHUB_REPOSITORY/git/matching-refs/tags/$tag" |
    jq -c --arg ref "refs/tags/$tag" '.[] | select(.ref == $ref) | .object'
}

registrar_tag() {
  local versao_publicada=$1 revisao_publicada=$2 id_deploy=$3
  local tag="v$versao_publicada" objeto sha_tag erro

  printf 'Registrando %s para %s (deploy %s).\n' "$tag" "$revisao_publicada" "$id_deploy"
  objeto=$(consultar_objeto_tag "$tag") || return 1
  if [[ -z "$objeto" ]]; then
    if erro=$(gh api --silent --method POST "repos/$GITHUB_REPOSITORY/git/refs" \
      -f "ref=refs/tags/$tag" -f "sha=$revisao_publicada" 2>&1); then
      printf 'Tag %s criada.\n' "$tag"
      return 0
    fi

    objeto=$(consultar_objeto_tag "$tag") || return 1
    if [[ -z "$objeto" ]]; then
      printf 'Falha ao criar a tag %s para o deploy %s. %s\n' "$tag" "$id_deploy" "$erro" >&2
      return 1
    fi
  fi

  while [[ $(jq -r '.type' <<< "$objeto") == tag ]]; do
    sha_tag=$(jq -er '.sha' <<< "$objeto") || return 1
    objeto=$(gh api "repos/$GITHUB_REPOSITORY/git/tags/$sha_tag" --jq '.object') || return 1
  done
  if ! jq -e --arg sha "$revisao_publicada" '.type == "commit" and .sha == $sha' <<< "$objeto" >/dev/null; then
    printf 'Conflito: a tag %s já existe em outro objeto Git. Tag preservada.\n' "$tag" >&2
    return 1
  fi

  printf 'Tag %s já aponta para %s.\n' "$tag" "$revisao_publicada"
}

registrar_release() {
  local versao_publicada=$1 revisao_publicada=$2 id_deploy=$3
  local tag="v$versao_publicada" link_release estado_release erro_release

  if ! gh release view "$tag" --json isDraft,url --jq '[.isDraft, .url] | @tsv' >/dev/null 2>&1; then
    if erro_release=$(gh release create "$tag" --verify-tag --generate-notes --title "$tag" 2>&1); then
      printf '%s\n' "$erro_release"
    elif ! gh release view "$tag" --json isDraft,url >/dev/null 2>&1; then
      printf 'Falha ao criar a Release %s após publicar o deploy %s (%s). %s\n' \
        "$tag" "$id_deploy" "$revisao_publicada" "$erro_release" >&2
      return 1
    fi
  fi

  local release
  if ! release=$(gh release view "$tag" --json isDraft,url --jq '[.isDraft, .url] | @tsv'); then
    printf 'Falha ao consultar a Release %s do deploy %s (%s).\n' \
      "$tag" "$id_deploy" "$revisao_publicada" >&2
    return 1
  fi
  IFS=$'\t' read -r estado_release link_release <<< "$release"
  if [[ "$estado_release" == true || -z "$link_release" ]]; then
    printf 'A Release %s ainda está em rascunho para o deploy %s (%s).\n' \
      "$tag" "$id_deploy" "$revisao_publicada" >&2
    return 1
  fi
  printf 'Release %s publicada para %s (deploy %s): %s\n' \
    "$tag" "$revisao_publicada" "$id_deploy" "$link_release"
}

deploy_atual=$(consultar_deploy "$DOMINIO_PRODUCAO")
if jq -e --arg revisao "$GITHUB_SHA" '.revisao == $revisao' <<< "$deploy_atual" >/dev/null; then
  if ! id_ativo=$(identificar_deploy_da_revisao "$deploy_atual"); then
    echo "O deploy ativo não está pronto com a revisão $GITHUB_SHA e a versão $versao." >&2
    exit 1
  fi
  registrar_tag "$versao" "$GITHUB_SHA" "$id_ativo"
  registrar_release "$versao" "$GITHUB_SHA" "$id_ativo"
  exit 0
fi

revisao_atual || exit 0

# A tag pendente precisa ser registrada enquanto o deploy ainda está no domínio.
if jq -e '.versao != null' <<< "$deploy_atual" >/dev/null; then
  versao_ativa=$(jq -er '.versao | strings' <<< "$deploy_atual")
  revisao_ativa=$(jq -er '.revisao | strings' <<< "$deploy_atual")
  id_ativo=$(jq -er 'select(.estado == "READY") | .id | strings | select(length > 0)' <<< "$deploy_atual")
  if [[ ! "$versao_ativa" =~ $formato_versao || ! "$revisao_ativa" =~ ^[a-f0-9]{40}$ ]]; then
    echo "Versão ou revisão inválida nos metadados do deploy ativo $id_ativo." >&2
    exit 1
  fi
  versao_no_git=$(gh api "repos/$GITHUB_REPOSITORY/contents/frontend/package.json?ref=$revisao_ativa" \
    --jq '.content' | base64 --decode | jq -er '.version | strings')
  if [[ "$versao_no_git" != "$versao_ativa" ]]; then
    echo "A versão do deploy ativo $id_ativo diverge do manifesto em $revisao_ativa." >&2
    exit 1
  fi
  registrar_tag "$versao_ativa" "$revisao_ativa" "$id_ativo"
fi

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

(
  unset GH_TOKEN SUPABASE_DB_URL VERCEL_TOKEN
  npm ci --prefix frontend
  npm install --global vercel@69.4.0
)

revisao_atual || exit 0
echo "Aplicando as migrações pendentes da revisão $GITHUB_SHA."
env -u GH_TOKEN -u VERCEL_TOKEN frontend/node_modules/.bin/supabase \
  db push --remote="$SUPABASE_DB_URL" --skip-vault --yes
unset SUPABASE_DB_URL

url_candidata=$(env -u GH_TOKEN vercel deploy --prod --skip-domain --yes \
  --meta "revisaoPublicada=$GITHUB_SHA" --meta "versaoPublicada=$versao")
if [[ ! "$url_candidata" =~ ^https://[a-z0-9-]+\.vercel\.app$ ]]; then
  echo 'A Vercel não retornou uma URL de deploy válida.' >&2
  exit 1
fi
deploy_candidato=$(consultar_deploy "${url_candidata#https://}")
if ! id_candidato=$(identificar_deploy_da_revisao "$deploy_candidato"); then
  echo "O candidato não está pronto com a revisão $GITHUB_SHA e a versão $versao." >&2
  exit 1
fi
printf 'Candidato %s (%s) para %s (%s)\n' "$id_candidato" "$url_candidata" "$GITHUB_SHA" "$versao"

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
env -u GH_TOKEN vercel promote "$id_candidato" --yes

for tentativa in {1..10}; do
  if deploy_atual=$(consultar_deploy "$DOMINIO_PRODUCAO") &&
    id_ativo=$(identificar_deploy_da_revisao "$deploy_atual") && [[ "$id_ativo" == "$id_candidato" ]]; then
    printf 'Versão %s (%s) publicada em https://%s (deploy %s).\n' "$versao" "$GITHUB_SHA" "$DOMINIO_PRODUCAO" "$id_candidato"
    registrar_tag "$versao" "$GITHUB_SHA" "$id_ativo"
    registrar_release "$versao" "$GITHUB_SHA" "$id_ativo"
    exit 0
  fi
  sleep 2
done

echo 'A promoção foi solicitada, mas o domínio ainda não aponta ao candidato. Consulte o deploy antes de repetir.' >&2
exit 1
