#!/usr/bin/env bash
# Stawia środowisko testu naprawa-k8s. Uruchamiać przez evidence.sh (scenariusz setup), po kroku.
# Nie dotyka ~/.kube/config ani globalnej konfiguracji helma: wszystko w tym katalogu.
#
# Użycie: srodowisko/up.sh <krok>   (cluster | repos | monitoring | kagent | rbac | kagent-tryb auto|domyslny | all)
set -euo pipefail

CFG="$(cd "$(dirname "$0")" && pwd)"
NAME=tt-naprawa-k8s
export KUBECONFIG="$CFG/kubeconfig-admin"
export HELM_REPOSITORY_CONFIG="$CFG/.helm/repositories.yaml" HELM_REPOSITORY_CACHE="$CFG/.helm/cache" HELM_CONFIG_HOME="$CFG/.helm"
KEY_FILE="${TT_ANTHROPIC_ENV:-$HOME/.config/test-tools/anthropic.env}"
KAGENT_NS=kagent

cluster() {
  kind create cluster --config "$CFG/kind.yaml" --kubeconfig "$KUBECONFIG" --wait 120s
  chmod 600 "$KUBECONFIG"
  kubectl get nodes -o wide
  kubectl api-resources --api-group=certificates.k8s.io
}

repos() {
  helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
  helm repo add grafana https://grafana.github.io/helm-charts
  helm repo update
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

kagent_() {
  [[ -f "$KEY_FILE" ]] || { echo "Brak pliku z kluczem: $KEY_FILE" >&2; exit 1; }
  # Klucz tylko w zmiennej środowiskowej procesu, nie w argumentach ani w logu
  set -a; . "$KEY_FILE"; set +a
  # Ścieżka z dokumentacji 1.0: CLI stawia Substrate, Postgres, pule tożsamości i sekrety bazy
  kagent install --provider Anthropic --profile minimal --namespace "$KAGENT_NS" --timeout 15m
  # Nasze wartości (model, read-only tool servera) na wierzch istniejącego wydania
  helm upgrade kagent oci://ghcr.io/kagent-dev/kagent/helm/kagent --version 1.0.1 \
    -n "$KAGENT_NS" --reuse-values -f "$CFG/kagent/values.yaml" --wait --timeout 10m
  unset ANTHROPIC_API_KEY
  kubectl -n "$KAGENT_NS" get pods
  kubectl -n ate-system get pods
  kubectl -n "$KAGENT_NS" get harnesses,modelconfigs,remotemcpservers
}

kagent_tools_sa() {
  kubectl -n "$KAGENT_NS" get deploy kagent-tools -o jsonpath='{.spec.template.spec.serviceAccountName}'
}

kubeconfig_for() {
  local sa="$1" out="$CFG/kubeconfig-$1" token server ca
  for _ in $(seq 1 30); do
    token=$(kubectl -n tt-agenci get secret "tt-$sa-token" -o jsonpath='{.data.token}' 2>/dev/null | base64 -d || true)
    [[ -n "$token" ]] && break; sleep 1
  done
  server=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
  ca=$(kubectl config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
  cat > "$out" <<EOF
apiVersion: v1
kind: Config
clusters: [{name: $NAME, cluster: {server: "$server", certificate-authority-data: "$ca"}}]
users: [{name: tt-$sa, user: {token: "$token"}}]
contexts: [{name: $NAME-$sa, context: {cluster: $NAME, user: tt-$sa}}]
current-context: $NAME-$sa
EOF
  chmod 600 "$out"
}

rbac() {
  kubectl apply -f "$CFG/rbac/naprawa.yaml"
  local tsa; tsa="$(kagent_tools_sa)"
  echo "SA tool servera kagent: $tsa"
  kubectl create clusterrolebinding tt-naprawa-odczyt-kagent --clusterrole=tt-naprawa-odczyt \
    --serviceaccount="$KAGENT_NS:$tsa" --dry-run=client -o yaml | kubectl apply -f -
  kubeconfig_for holmes
  kubeconfig_for claude
  echo "$tsa" > "$CFG/.kagent-tools-sa"
}

kagent_tryb() {
  # disableAskUser to ustawienie globalne kontrolera (config.runtimeDefaults.builtinTools), nie per agent.
  # auto: true (przebiegi autonomiczne), domyslny: false (przebieg w trybie domyślnym)
  local v; case "${1:-}" in auto) v=true ;; domyslny) v=false ;; *) echo "tryb: auto|domyslny" >&2; exit 64 ;; esac
  helm upgrade kagent oci://ghcr.io/kagent-dev/kagent/helm/kagent --version 1.0.1 \
    -n "$KAGENT_NS" --reuse-values --set "config.runtimeDefaults.builtinTools.disableAskUser=$v" --wait --timeout 10m
  kubectl -n "$KAGENT_NS" rollout status deploy/kagent-controller --timeout 5m
  kubectl -n "$KAGENT_NS" wait agent --all --for=condition=Ready --timeout=8m
  helm get values kagent -n "$KAGENT_NS" -o json | jq '.config.runtimeDefaults.builtinTools'
}

case "${1:-}" in
  cluster) cluster ;;
  repos) repos ;;
  monitoring) monitoring ;;
  kagent) kagent_ ;;
  rbac) rbac ;;
  kagent-tryb) kagent_tryb "${2:-}" ;;
  all) cluster; repos; monitoring; kagent_; rbac ;;
  *) echo "Użycie: $0 cluster|repos|monitoring|kagent|rbac|all" >&2; exit 64 ;;
esac
