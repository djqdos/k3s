
#!/bin/sh
# Run before deploying CrowdSec or Traefik.
# Never commit the generated key.

set -eu

# Check dependencies
command -v kubectl >/dev/null 2>&1 || {
    echo "ERROR: kubectl is required." >&2
    exit 1
}

command -v openssl >/dev/null 2>&1 || {
    echo "ERROR: openssl is required." >&2
    exit 1
}

# Create namespaces if they don't already exist
for ns in crowdsec traefik; do
    kubectl create namespace "$ns" \
        --dry-run=client -o yaml |
        kubectl apply -f - >/dev/null
done

# Retrieve an existing key, if present
get_key() {
    kubectl -n "$1" get secret "$2" \
        --ignore-not-found \
        -o jsonpath='{.data.BOUNCER_KEY_traefik}' |
        base64 --decode
}

a=$(get_key crowdsec crowdsec-keys)
b=$(get_key traefik crowdsec-bouncer-key)

# Refuse to overwrite mismatched keys
if [ -n "$a" ] && [ -n "$b" ] && [ "$a" != "$b" ]; then
    echo "ERROR: Existing keys differ. Refusing to overwrite." >&2
    exit 1
fi

# Reuse an existing key, or generate a new one
if [ -n "$a" ]; then
    key=$a
elif [ -n "$b" ]; then
    key=$b
else
    key=$(openssl rand -hex 32)
fi

# Create whichever secrets are missing
create_secret() {
    namespace=$1
    secret_name=$2

    printf '%s' "$key" |
        kubectl -n "$namespace" create secret generic "$secret_name" \
            --from-file=BOUNCER_KEY_traefik=/dev/stdin \
            --dry-run=client -o yaml |
        kubectl apply -f - >/dev/null
}

if [ -z "$a" ]; then
    create_secret crowdsec crowdsec-keys
fi

if [ -z "$b" ]; then
    create_secret traefik crowdsec-bouncer-key
fi

unset key a b

echo "CrowdSec and Traefik shared key secrets are ready."
