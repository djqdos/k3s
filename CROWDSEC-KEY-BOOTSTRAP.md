# CrowdSec key bootstrap

From a trusted shell with kubectl access to the target cluster and openssl:

```bash
bash bootstrap/create-crowdsec-key.sh
kubectl apply -f applications/crowdsec.yaml
kubectl -n crowdsec get pods
```

Run the script BEFORE deploying CrowdSec and Traefik. It generates a random
32-byte key, stores the same value in crowdsec/crowdsec-keys and
traefik/crowdsec-bouncer-key, and does not print it. Re-runs reuse existing
keys, repair a missing copy, and stop if the copies disagree. It does not
rotate existing credentials. Do not run with shell tracing (set -x).

The CrowdSec LAPI chart values already reference crowdsec-keys as
BOUNCER_KEY_traefik; CrowdSec registers it at startup. Traefik mounts the
other secret as a file. Existing LAPI registrations with a different key are
not automatically replaced: back up and reconcile the existing registration
before changing keys. This script is for initial bootstrap, not rotation.
Kubernetes Secrets are not encrypted merely by base64 encoding. Protect
cluster access and back up secrets securely. These secrets are not in Git.

After CrowdSec is healthy, deploy Traefik and the middleware, then verify:

```bash
kubectl apply -f applications/traefik.yaml
kubectl -n traefik get pods
kubectl apply -f applications/crowdsec-middleware.yaml
kubectl -n crowdsec get deployments
kubectl -n crowdsec exec deploy/crowdsec-lapi -- cscli bouncers list
```

If the LAPI deployment name differs, use the name from the deployment list.
Check the last API pull after sending traffic through a protected route.
The rest of the deployment order is unchanged. Do not apply root before
prerequisites and secrets exist. This bootstrap is a local script, not an
Argo CD reconciled secret controller. No live cluster test was performed.
