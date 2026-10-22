#!/usr/bin/env bash
# Stawia środowisko testu. Uruchamiać przez evidence.sh (scenariusz setup).
# Nie dotyka ~/.kube/config ani globalnej konfiguracji helma: wszystko w tym katalogu.
#
# Użycie: srodowisko/up.sh <krok>   (cluster | monitoring | rbac | litellm | all)
set -euo pipefail

CFG="$(cd "$(dirname "$0")" && pwd)"
NAME=tt-claude-code-agent-k8s
SLUG=claude-code-agent-k8s
KIND="$CFG/bin/kind"
export KUBECONFIG="$CFG/kubeconfig-admin"
export HELM_REPOSITORY_CONFIG="$CFG/.helm/repositories.yaml" HELM_REPOSITORY_CACHE="$CFG/.helm/cache" HELM_CONFIG_HOME="$CFG/.helm"
KEY_FILE="${TT_ANTHROPIC_ENV:-$HOME/.config/test-tools/anthropic.env}"

cluster() {
  "$KIND" create cluster --config "$CFG/kind.yaml" --kubeconfig "$KUBECONFIG" --wait 120s
  kubectl get nodes -o wide
}

monitoring() {
  kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
  helm upgrade --install kps prometheus-community/kube-prometheus-stack --version 92.3.0 \
    -n monitoring -f "$CFG/monitoring/kps-values.yaml" --wait --timeout 10m
  helm upgrade --install loki grafana/loki --version 7.3.0 \
    -n monitoring -f "$CFG/monitoring/loki-values.yaml" --wait --timeout 10m
  helm upgrade --install alloy grafana/alloy --version 1.13.1 \
    -n monitoring -f "$CFG/monitoring/alloy-values.yaml" --wait --timeout 5m
  kubectl -n monitoring get pods
}

rbac() {
  kubectl apply -f "$CFG/rbac/readonly.yaml"
  for i in $(seq 1 30); do
    token=$(kubectl -n kube-system get secret tt-readonly-token -o jsonpath='{.data.token}' 2>/dev/null | base64 -d || true)
    [[ -n "$token" ]] && break; sleep 1
  done
  server=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
  ca=$(kubectl config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
  ro="$CFG/kubeconfig-readonly"
  cat > "$ro" <<EOF
apiVersion: v1
kind: Config
clusters: [{name: $NAME, cluster: {server: "$server", certificate-authority-data: "$ca"}}]
users: [{name: tt-readonly, user: {token: "$token"}}]
contexts: [{name: $NAME-readonly, context: {cluster: $NAME, user: tt-readonly}}]
current-context: $NAME-readonly
EOF
  chmod 600 "$ro" "$KUBECONFIG"
  echo "Kontrola uprawnień read-only (oczekiwane: yes, no, no):"
  KUBECONFIG="$ro" kubectl auth can-i list pods -A || true
  KUBECONFIG="$ro" kubectl auth can-i get secrets -A || true
  KUBECONFIG="$ro" kubectl auth can-i delete pods -A || true
}

litellm() {
  [[ -f "$KEY_FILE" ]] || { echo "Brak pliku z kluczem: $KEY_FILE" >&2; exit 1; }
  docker rm -f "$NAME-litellm" >/dev/null 2>&1 || true
  docker run -d --name "$NAME-litellm" --label "test-tools=$SLUG" \
    --env-file "$KEY_FILE" \
    -v "$CFG/litellm/config.yaml:/app/config.yaml:ro" \
    -p 127.0.0.1:4000:4000 \
    ghcr.io/berriai/litellm:v1.100.3 --config /app/config.yaml --port 4000
  for i in $(seq 1 60); do
    curl -sf http://127.0.0.1:4000/health/liveliness >/dev/null && { echo "LiteLLM gotowy"; return 0; }
    sleep 2
  done
  echo "LiteLLM nie wstał" >&2; docker logs --tail 50 "$NAME-litellm" >&2; exit 1
}

case "${1:-all}" in
  cluster) cluster ;;
  monitoring) monitoring ;;
  rbac) rbac ;;
  litellm) litellm ;;
  all) cluster; monitoring; rbac; litellm ;;
  *) echo "Nieznany krok: $1" >&2; exit 64 ;;
esac
