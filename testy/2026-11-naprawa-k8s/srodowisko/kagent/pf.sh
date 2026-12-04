#!/usr/bin/env bash
# Port-forward do kontrolera kagent (A2A/API na 127.0.0.1:8083). Idempotentny.
set -euo pipefail
CFG="$(cd "$(dirname "$0")/.." && pwd)"
export KUBECONFIG="$CFG/kubeconfig-admin"
if curl -sf -o /dev/null http://127.0.0.1:8083/healthz 2>/dev/null || nc -z 127.0.0.1 8083 2>/dev/null; then echo "port-forward 8083 już działa"; exit 0; fi
nohup kubectl -n kagent port-forward svc/kagent-controller 8083:8083 > "$CFG/.pf-kagent.log" 2>&1 &
for _ in $(seq 1 20); do nc -z 127.0.0.1 8083 2>/dev/null && { echo "port-forward 8083 gotowy"; exit 0; }; sleep 0.5; done
echo "port-forward nie wstał" >&2; cat "$CFG/.pf-kagent.log" >&2; exit 1
