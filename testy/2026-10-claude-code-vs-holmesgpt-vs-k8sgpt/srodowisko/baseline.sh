#!/usr/bin/env bash
# Baseline: stały skrypt triage bez AI (tak zaczyna człowiek). Użycie: baseline.sh <namespace> [promql]
set -uo pipefail
CFG="$(cd "$(dirname "$0")" && pwd)"
export KUBECONFIG="$CFG/kubeconfig-readonly"
ns="$1"
echo "### kubectl get pods"; kubectl -n "$ns" get pods -o wide
echo "### kubectl get events"; kubectl -n "$ns" get events --sort-by=.lastTimestamp
echo "### kubectl describe pods"; kubectl -n "$ns" describe pods
for p in $(kubectl -n "$ns" get pods -o name); do
  echo "### logs $p"; kubectl -n "$ns" logs "$p" --all-containers --tail=50 2>&1
  echo "### logs --previous $p"; kubectl -n "$ns" logs "$p" --all-containers --previous --tail=50 2>&1
done
if [[ -n "${2:-}" ]]; then echo "### PromQL: $2"; curl -sG http://127.0.0.1:9090/api/v1/query --data-urlencode "query=$2"; echo; fi
