#!/usr/bin/env bash
# Reset między scenariuszami: usuwa namespace'y scenariuszy (tylko zasoby tego testu) i czeka na stan bazowy.
set -uo pipefail
CFG="$(cd "$(dirname "$0")" && pwd)"
export KUBECONFIG="$CFG/kubeconfig-admin"
for ns in app-a app-e app-f app-g; do kubectl delete namespace "$ns" --ignore-not-found --wait=true --timeout=180s; done
echo "### stan bazowy: namespace'y"; kubectl get ns
echo "### monitoring"; kubectl -n monitoring get pods --no-headers | awk '{print $1, $3}'
