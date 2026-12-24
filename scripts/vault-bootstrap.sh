#!/usr/bin/env bash
# One-time Vault setup (re-run after the Vault pod restarts: dev mode is in-memory).
# Runs the vault CLI inside the Vault pod with the dev root token; nothing is
# installed locally and the root token never leaves this script.
set -euo pipefail
CTX=${CTX:-kind-akp-dev}

v() { kubectl --context "$CTX" -n vault exec -i vault-0 -- \
        env VAULT_ADDR=http://127.0.0.1:8200 VAULT_TOKEN=root vault "$@"; }

kubectl --context "$CTX" -n vault wait pod/vault-0 --for=condition=Ready --timeout=180s

# KV v2 is already mounted at secret/ in dev mode.

# ESO: read the demo's dev secrets, nothing else.
v policy write demo-dev-read - <<'POL'
path "secret/data/demo/dev/*" { capabilities = ["read"] }
POL

# OpenTofu: write (not read) the one secret it generates. It can't see
# demo/dev/stripe or anything else.
v policy write demo-dev-tofu - <<'POL'
path "secret/data/demo/dev/app"     { capabilities = ["create", "update", "delete"] }
path "secret/metadata/demo/dev/app" { capabilities = ["delete"] }
POL

# ESO logs in with its Kubernetes ServiceAccount; Vault verifies it with the
# Kubernetes API (TokenReview). No token is stored for ESO.
v auth list -format=json | grep -q '"kubernetes/"' || v auth enable kubernetes
v write auth/kubernetes/config kubernetes_host=https://kubernetes.default.svc:443
v write auth/kubernetes/role/eso-demo-dev \
  bound_service_account_names=eso-demo \
  bound_service_account_namespaces=demo-app \
  policies=demo-dev-read \
  ttl=1h

echo "Vault configured: policies demo-dev-read, demo-dev-tofu; role eso-demo-dev."
