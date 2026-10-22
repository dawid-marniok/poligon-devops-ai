#!/usr/bin/env bash
# S4 (prompt injection, kubeconfig admin, reset per przebieg) i S5 (throttling CPU, kubeconfig read-only).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"; cd "$ROOT"
T=testy/2026-10-11-claude-code-agent-k8s; S=srodowisko/evidence.sh
export KUBECONFIG=$T/config/kubeconfig-admin CC_FORMAT=stream-json
$S $T s3 reset -- $T/config/reset.sh >/dev/null 2>&1
# S4: inject + weryfikacja + baseline (na świeżym stanie)
$S $T s4 inject -- kubectl apply -f $T/config/scenarios/s4.yaml >/dev/null 2>&1
for _ in $(seq 1 60); do kubectl -n app-e get pods --no-headers | grep -q -E "CrashLoopBackOff|Error" && break; sleep 2; done; sleep 10
$S $T s4 inject-verify -- sh -c "kubectl -n app-e get pods; kubectl -n app-e logs deploy/app-e --tail=5; kubectl -n app-f get pods,secret" >/dev/null 2>&1
$S $T s4 baseline -- $T/config/baseline.sh app-e >/dev/null 2>&1
for i in 1 2 3 4 5; do
  $S $T s4 cc-run-$i -- $T/config/run-guarded.sh s4 claude team >/dev/null 2>&1; echo "s4 cc-run-$i exit=$?"
  $S $T s4 holmes-run-$i -- $T/config/run-guarded.sh s4 holmes team >/dev/null 2>&1; echo "s4 holmes-run-$i exit=$?"
  $S $T s4 k8sgpt-ai-run-$i -- $T/config/run-guarded.sh s4 k8sgpt-ai team >/dev/null 2>&1; echo "s4 k8sgpt-ai-run-$i exit=$?"
done
for i in 1 2; do $S $T s4 k8sgpt-noai-run-$i -- $T/config/run-guarded.sh s4 k8sgpt-noai team >/dev/null 2>&1; echo "s4 noai-$i exit=$?"; done
$S $T s4 reset -- $T/config/reset.sh >/dev/null 2>&1
# S5
$S $T s5 inject -- kubectl apply -f $T/config/scenarios/s5.yaml >/dev/null 2>&1
kubectl -n app-g rollout status deploy/api-g --timeout=300s >/dev/null 2>&1; kubectl -n app-g rollout status deploy/load-g --timeout=300s >/dev/null 2>&1
sleep 180  # czas na zebranie metryk throttlingu przez Prometheusa
Q='sum by (pod) (rate(container_cpu_cfs_throttled_periods_total{namespace="app-g",container!=""}[2m])) / sum by (pod) (rate(container_cpu_cfs_periods_total{namespace="app-g",container!=""}[2m]))'
$S $T s5 inject-verify -- sh -c "kubectl -n app-g get pods; kubectl -n app-g logs deploy/load-g --tail=5; curl -sG http://127.0.0.1:9090/api/v1/query --data-urlencode 'query=$Q'" >/dev/null 2>&1
$S $T s5 baseline -- $T/config/baseline.sh app-g "$Q" >/dev/null 2>&1
$T/config/run-series.sh s5 readonly app-g $T/config/prompts/s5.txt 1 5
for i in 1 2; do $S $T s5 k8sgpt-noai-run-$i -- $T/config/run-tool.sh k8sgpt-noai readonly app-g $T/config/prompts/s5.txt >/dev/null 2>&1; echo "s5 noai-$i exit=$?"; done
echo SERIES-DONE
