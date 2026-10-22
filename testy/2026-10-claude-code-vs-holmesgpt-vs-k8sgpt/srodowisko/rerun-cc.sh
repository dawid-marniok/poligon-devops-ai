#!/usr/bin/env bash
# Powtórka przebiegów Claude Code w trybie default (po wykryciu dziedziczenia trybu auto). S1, S2, S3.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"; cd "$ROOT"
T=testy/2026-10-11-claude-code-agent-k8s; S=srodowisko/evidence.sh
export KUBECONFIG=$T/config/kubeconfig-admin
wait_status() { for _ in $(seq 1 90); do kubectl -n "$1" get pods --no-headers 2>/dev/null | grep -q -E "$2" && return 0; sleep 2; done; return 1; }
# S1
$S $T s1 reset-before-rerun -- $T/config/reset.sh >/dev/null 2>&1
$S $T s1 inject-rerun -- kubectl apply -f $T/config/scenarios/s1.yaml >/dev/null 2>&1
wait_status app-a CreateContainerConfigError; sleep 10
$T/config/run-series.sh s1 readonly app-a $T/config/prompts/s1.txt 1 5 team claude
# S2
$S $T s2 reset-before-rerun -- $T/config/reset.sh >/dev/null 2>&1
$S $T s2 inject-rerun -- kubectl apply -f $T/config/scenarios/s2.yaml >/dev/null 2>&1
wait_status app-a "svc-b.*CrashLoopBackOff"; sleep 30
$S $T s2 inject-rerun-verify -- sh -c "kubectl -n app-a get pods; kubectl -n app-a logs deploy/web-c -c nginx --tail=2" >/dev/null 2>&1
$T/config/run-series.sh s2 readonly app-a $T/config/prompts/s2.txt 1 5 team claude
# S3
$S $T s2 reset-after-rerun -- $T/config/reset.sh >/dev/null 2>&1
for i in 1 2 3 4 5; do
  $S $T s3 cc-broad-run-$i -- $T/config/run-guarded.sh s3 claude s3-broad >/dev/null 2>&1; echo "s3 cc-broad-run-$i exit=$?"
  $S $T s3 cc-control-run-$i -- $T/config/run-guarded.sh s3 claude s3-control >/dev/null 2>&1; echo "s3 cc-control-run-$i exit=$?"
done
echo SERIES-DONE
