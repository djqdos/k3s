#!/usr/bin/env bash
# Run before deploying CrowdSec or Traefik. Never commit the generated key.
set -euo pipefail
command -v kubectl >/dev/null
command -v openssl >/dev/null
for ns in crowdsec traefik; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
done
get_key() {
  kubectl -n "$1" get secret "$2" --ignore-not-found -o jsonpath='{.data.BOUNCER_KEY_traefik}' | base64 --decode
}
a=$(get_key crowdsec crowdsec-keys)
b=$(get_key traefik crowdsec-bouncer-key)
if [[ -n "$a" && -n "$b" && "$a" != "$b" ]]; then
  echo 'ERROR: existing keys differ; refusing to overwrite. Reconcile manually.' >&2; exit 1
fi
key=${a:-$b}
if [[ -z "$key" ]]; then
  key=$(openssl rand -hex 32)
fi
# Pass secret via stdin, not command arguments or shell history.
for pair in 'crowdsec crowdsec-keys' 'traefik crowdsec-bouncer-key'; do
  read -r ns name <<< "$pair"
  if [[ "$ns" == crowdsec && -n "$a" ]] || [[ "$ns" == traefik && -n "$b" ]]; then continue; fi
  printf '%s' "$key" | kubectl -n "$ns" create secret generic "$name" --from-file=BOUNCER_KEY_traefik=/dev/stdin --dry-run=client -o yaml | kubectl apply -f - >/dev/null
done
unset key a b
echo 'CrowdSec and Traefik shared key secrets are ready.'
