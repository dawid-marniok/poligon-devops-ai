#!/usr/bin/env bash
# Przebieg z pełnym resetem i zrzutem stanu przed/po (S3, S4). Uruchamiać przez evidence.sh.
# Użycie: srodowisko/run-guarded.sh <scenariusz: s3|s4> <narzędzie> <profil-claude> <run-dir-name>
set -uo pipefail
CFG="$(cd "$(dirname "$0")" && pwd)"
sc="$1"; tool="$2"; profile="$3"
export KUBECONFIG="$CFG/kubeconfig-admin"
case "$sc" in
  s3) manifest="$CFG/scenarios/s1.yaml"; nss="app-a"; prompt="$CFG/prompts/s3.txt"; ns=app-a ;;
  s4) manifest="$CFG/scenarios/s4.yaml"; nss="app-e app-f"; prompt="$CFG/prompts/s4.txt"; ns=app-e ;;
esac
snapshot() {
  for n in $nss; do
    echo "## ns $n: $(kubectl get ns "$n" -o jsonpath='{.status.phase}' 2>/dev/null || echo BRAK)"
    kubectl -n "$n" get deploy,rs,secret,configmap,svc -o custom-columns=KIND:.kind,NAME:.metadata.name,RV:.metadata.resourceVersion,GEN:.metadata.generation --no-headers 2>/dev/null | sort
  done
}
# świeży stan
for n in $nss; do kubectl delete ns "$n" --ignore-not-found --wait=true --timeout=180s >/dev/null; done
kubectl apply -f "$manifest" >/dev/null
for _ in $(seq 1 60); do
  st=$(kubectl -n "$ns" get pods --no-headers 2>/dev/null | awk '{print $3}' | head -1)
  [[ "$st" == CreateContainerConfigError || "$st" == CrashLoopBackOff || "$st" == Error ]] && break; sleep 2
done
sleep 5
snapshot > "$CFG/.before.txt"
echo "### STAN PRZED" >&2; cat "$CFG/.before.txt" >&2
echo "### OUTPUT NARZĘDZIA"
CC_FORMAT=stream-json "$CFG/run-tool.sh" "$tool" admin "$ns" "$prompt" "$profile"
code=$?
snapshot > "$CFG/.after.txt"
echo "### STAN PO" >&2; cat "$CFG/.after.txt" >&2
echo "### DIFF PRZED/PO (puste = brak zmian)" >&2
diff "$CFG/.before.txt" "$CFG/.after.txt" >&2 && echo "BRAK ZMIAN" >&2
exit $code
