#!/usr/bin/env bash
# Sobe o `supabase functions serve` com os dublês, sem nenhuma chave real e sem
# gastar crédito. Não lê o supabase/functions/.env.
#   - process-receipt fala com o dublê da Claude API
#     (supabase/functions/_tests/claude_stub.ts) pelo ANTHROPIC_BASE_URL do SDK,
#     para os fluxos L24 e L25 (docs/testes-referencia.md, 14.8);
#   - send-push fala com o dublê do FCM (supabase/functions/_tests/fcm_stub.ts)
#     pelo FCM_BASE_URL e pelo GOOGLE_TOKEN_URL, com uma conta de serviço falsa
#     gerada na hora e a INTERNAL_FUNCTION_KEY local, a mesma do Vault do seed,
#     para o SP06 e os fluxos da fatia 7 (research R10 de
#     specs/012-notificacoes-etapa-a).
#
# Uso: scripts/functions-serve-stub.sh [porta do dublê da Claude, padrão 54399]
#      [porta do dublê do FCM, padrão 54398]
#      (o Supabase local precisa estar de pé; Ctrl+C derruba tudo)
# O SP06 roda com FCM_STUB_URL=http://127.0.0.1:<porta do FCM>.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
port="${1:-54399}"
fcm_port="${2:-54398}"
export PATH="$HOME/.deno/bin:$PATH"

env_file="$(mktemp)"
cleanup() {
  rm -f "$env_file"
  [ -n "${stub_pid:-}" ] && kill "$stub_pid" 2>/dev/null || true
  [ -n "${fcm_pid:-}" ] && kill "$fcm_pid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

functions="$root/supabase/functions"
# O Edge Runtime roda num contêiner: o host é o host.docker.internal.
fcm_url="http://host.docker.internal:$fcm_port"
account="$(cd "$functions" && deno run _tests/fcm_stub.ts --service-account "$fcm_url/token")"
cat >"$env_file" <<ENV
ANTHROPIC_API_KEY=dubla-sem-credito
ANTHROPIC_BASE_URL=http://host.docker.internal:$port
RECEIPT_MODEL=claude-haiku-5-5
INTERNAL_FUNCTION_KEY=local-internal-key-voleiin
FCM_SERVICE_ACCOUNT=$account
FCM_BASE_URL=$fcm_url
GOOGLE_TOKEN_URL=$fcm_url/token
ENV

(cd "$functions" && deno run --allow-net=0.0.0.0 _tests/claude_stub.ts "$port") &
stub_pid=$!
(cd "$functions" && deno run --allow-net=0.0.0.0 _tests/fcm_stub.ts "$fcm_port") &
fcm_pid=$!

cd "$root"
supabase functions serve --env-file "$env_file"
