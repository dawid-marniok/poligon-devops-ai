#!/usr/bin/env bash
# Port-forward Prometheusa (127.0.0.1:9090) i Loki (127.0.0.1:3100) dla HolmesGPT i Claude Code. Idempotentny.
set -euo pipefail
CFG="$(cd "$(dirname "$0")" && pwd)"
export KUBECONFIG="$CFG/kubeconfig-admin"
pf() { local svc="$1" port="$2"
  nc -z 127.0.0.1 "$port" 2>/dev/null && { echo "$svc: $port już działa"; return; }
  nohup kubectl -n monitoring port-forward "svc/$svc" "$port:$port" > "$CFG/.pf-$svc.log" 2>&1 &
  for _ in $(seq 1 20); do nc -z 127.0.0.1 "$port" 2>/dev/null && { echo "$svc: $port gotowy"; return; }; sleep 0.5; done
  echo "$svc: port-forward nie wstał" >&2; exit 1; }
pf kps-kube-prometheus-stack-prometheus 9090
pf loki 3100
