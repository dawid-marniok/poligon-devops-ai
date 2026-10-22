#!/usr/bin/env bash
# Seria przebiegów jednego scenariusza, naprzemiennie: claude, holmes, k8sgpt-ai (+ k8sgpt-noai w run 2).
# Użycie: srodowisko/run-series.sh <scenariusz> <kubeconfig> <namespace> <prompt> <od> <do> [profil-claude] [narzędzia]
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
T="testy/$(basename "$(cd "$(dirname "$0")/.." && pwd)")"
S="$ROOT/srodowisko/evidence.sh"
sc="$1"; kc="$2"; ns="$3"; prompt="$4"; from="$5"; to="$6"; profile="${7:-team}"; tools="${8:-claude holmes k8sgpt-ai}"
cd "$ROOT"
export CC_FORMAT=stream-json  # pełny ślad komend i tryb uprawnień Claude Code w dowodach
for i in $(seq "$from" "$to"); do
  for tool in $tools; do
    name="$tool"; [[ "$tool" == claude ]] && name=cc
    "$S" "$T" "$sc" "$name-run-$i" -- "$T/config/run-tool.sh" "$tool" "$kc" "$ns" "$prompt" "$profile" >/dev/null 2>&1
    echo "$sc $name-run-$i exit=$?"
  done
done
