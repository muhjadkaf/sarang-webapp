#!/usr/bin/env bash
# Pasang canapena.lokal.or.id sebagai Workers Custom Domain yang mem-proxy ke
# situs Canapena production di Freebuff Sites.
#
# Butuh (jangan simpan di repo):
#   CLOUDFLARE_API_TOKEN   token dengan izin Workers Scripts:Edit, Workers
#                          Routes/Domains:Edit, dan Zone DNS:Edit untuk lokal.or.id
#   CLOUDFLARE_ACCOUNT_ID  opsional, dicari otomatis dari zona bila kosong
#
# Pemakaian:
#   CLOUDFLARE_API_TOKEN=... bash scripts/deploy-canapena-domain.sh
set -euo pipefail

: "${CLOUDFLARE_API_TOKEN:?Set CLOUDFLARE_API_TOKEN}"
ZONE_NAME="${ZONE_NAME:-lokal.or.id}"
DOMAIN="${DOMAIN:-canapena.lokal.or.id}"
SERVICE="${SERVICE:-canapena-proxy}"
COMPAT_DATE="${COMPAT_DATE:-2026-12-05}"
SCRIPT_FILE="${SCRIPT_FILE:-$(cd "$(dirname "$0")/.." && pwd)/sarang-webapp/cloudflare/canapena-proxy.js}"
API="https://api.cloudflare.com/client/v4"

# curl bawaan Windows tidak memahami path gaya MSYS (/c/...), jadi ubah ke C:/...
if command -v cygpath >/dev/null 2>&1; then
  SCRIPT_FILE="$(cygpath -m "$SCRIPT_FILE")"
fi
[ -r "$SCRIPT_FILE" ] || { echo "Berkas worker tidak ditemukan: $SCRIPT_FILE" >&2; exit 1; }

json_field() { node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{let j;try{j=JSON.parse(s)}catch(e){console.error(s.slice(0,400));process.exit(1)}if(j.success===false){console.error(JSON.stringify(j.errors));process.exit(1)}let v=j;for(const k of '$1'.split('.')){v=v&&v[k]}if(v===undefined||v===null){console.error('field $1 kosong');process.exit(1)}console.log(v)})"; }

echo "== zona $ZONE_NAME"
ZONE_ID="$(curl -sS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "$API/zones?name=$ZONE_NAME" | json_field result.0.id)"
ACCOUNT_ID="${CLOUDFLARE_ACCOUNT_ID:-$(curl -sS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "$API/zones/$ZONE_ID" | json_field result.account.id)}"
echo "   zone=$ZONE_ID account=$ACCOUNT_ID"

echo "== upload worker $SERVICE"
curl -sS --fail-with-body -X PUT \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  -F "metadata={\"main_module\":\"canapena-proxy.js\",\"compatibility_date\":\"$COMPAT_DATE\"};type=application/json" \
  -F "canapena-proxy.js=@$SCRIPT_FILE;type=application/javascript+module" \
  "$API/accounts/$ACCOUNT_ID/workers/scripts/$SERVICE" | head -c 300; echo

echo "== hapus DNS record lama untuk $DOMAIN (bila ada)"
for id in $(curl -sS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "$API/zones/$ZONE_ID/dns_records?name=$DOMAIN" \
  | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{const j=JSON.parse(s);for(const r of (j.result||[]))console.log(r.id)})"); do
  echo "   hapus $id"
  curl -sS -X DELETE -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "$API/zones/$ZONE_ID/dns_records/$id" >/dev/null
done

echo "== daftarkan Workers Custom Domain $DOMAIN -> $SERVICE"
curl -sS --fail-with-body -X PUT \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" -H "Content-Type: application/json" \
  --data "{\"zone_id\":\"$ZONE_ID\",\"hostname\":\"$DOMAIN\",\"service\":\"$SERVICE\",\"environment\":\"production\"}" \
  "$API/accounts/$ACCOUNT_ID/workers/domains" | head -c 400; echo

echo "== tunggu DNS & uji"
for i in 1 2 3 4 5 6; do
  code="$(curl -s -m 20 -o /dev/null -w '%{http_code}' "https://$DOMAIN/" || true)"
  echo "   percobaan $i: HTTP $code"
  [ "$code" = "200" ] && break
  sleep 10
done
curl -s -m 20 -D - -o /dev/null "https://$DOMAIN/" | grep -i "^HTTP/\|x-canapena-proxy" || true
