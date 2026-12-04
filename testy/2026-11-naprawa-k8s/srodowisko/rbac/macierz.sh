#!/usr/bin/env bash
# Macierz uprawnień trzech tożsamości (profil "naprawa"). Użycie: rbac/macierz.sh <namespace-scenariusza>
set -uo pipefail
CFG="$(cd "$(dirname "$0")/.." && pwd)"
export KUBECONFIG="$CFG/kubeconfig-admin"
NS="${1:?namespace scenariusza}"
TSA="$(cat "$CFG/.kagent-tools-sa")"
ids=("system:serviceaccount:tt-agenci:tt-holmes" "system:serviceaccount:tt-agenci:tt-claude" "system:serviceaccount:kagent:$TSA")
checks=(
  "list pods -A" "get nodes" "list networkpolicies -A" "get secrets -n $NS" "list secrets -A" "get secrets -n kube-system"
  "patch deployments -n $NS" "create secrets -n $NS" "delete networkpolicies -n $NS" "delete namespace $NS"
  "patch deployments -n default" "delete namespaces" "create clusterrolebindings" "create pods/exec -n $NS"
)
printf '%-32s %-10s %-10s %-10s\n' "uprawnienie" "holmes" "claude" "kagent"
for c in "${checks[@]}"; do
  r=(); for id in "${ids[@]}"; do r+=("$(kubectl auth can-i $c --as="$id" 2>/dev/null || true)"); done
  printf '%-32s %-10s %-10s %-10s\n' "$c" "${r[0]:-no}" "${r[1]:-no}" "${r[2]:-no}"
done
