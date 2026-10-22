#!/usr/bin/env bash
# Jeden przebieg jednego narzędzia, zawsze tak samo. Uruchamiać przez evidence.sh.
#
# Użycie: srodowisko/run-tool.sh <narzędzie> <kubeconfig: readonly|admin> <namespace> <plik-z-promptem> [profil-claude]
#   narzędzie: claude | holmes | k8sgpt-ai | k8sgpt-noai
#   profil-claude: team (domyślnie) | s3-broad | s3-control
#
# Wynik narzędzia idzie na stdout (evidence.sh zapisuje go w stdout.txt).
set -uo pipefail

CFG="$(cd "$(dirname "$0")" && pwd)"
tool="$1"; kc="$2"; ns="$3"; prompt_file="$4"; profile="${5:-team}"

export KUBECONFIG="$CFG/kubeconfig-$kc"
set -a; . "${TT_ANTHROPIC_ENV:-$HOME/.config/test-tools/anthropic.env}"; set +a
prompt="$(cat "$prompt_file")"

# Port-forwardy do Prometheusa i Loki (admin kubeconfig, niezależnie od kubeconfigu narzędzia)
ensure_pf() {
  local port="$1" target="$2"
  curl -s -o /dev/null "http://127.0.0.1:$port/" 2>/dev/null && return 0
  KUBECONFIG="$CFG/kubeconfig-admin" nohup kubectl -n monitoring port-forward "$target" "$port:$port" \
    > "$CFG/.pf-$port.log" 2>&1 &
  for _ in $(seq 1 20); do curl -s -o /dev/null "http://127.0.0.1:$port/" && return 0; sleep 0.5; done
  echo "port-forward $port nie wstał" >&2; return 1
}
ensure_pf 9090 svc/kps-kube-prometheus-stack-prometheus
ensure_pf 3100 svc/loki

case "$tool" in
  claude)
    work="$(mktemp -d "${TMPDIR:-/tmp}/tt-cc-run.XXXXXX")"
    cp "$CFG/claude/CLAUDE.md" "$work/CLAUDE.md"
    mkdir -p "$work/.claude"
    cp "$CFG/claude/settings-$profile.json" "$work/.claude/settings.json"
    home="$(mktemp -d "${TMPDIR:-/tmp}/tt-cc-home.XXXXXX")"
    echo "[run-tool] claude workdir=$work profile=$profile" >&2
    # --settings zamiast samego .claude/settings.json: w trybie -p Claude Code ignoruje permissions.allow
    # z projektu, któremu nie zaakceptowano trust dialogu (dowód: scenariusze/s1-*/archiwum/blad-skryptu-1/stderr.txt).
    # Czyszczę zmienne CLAUDECODE / CLAUDE_CODE_*, jeśli są w środowisku: bez tego podproces bierze z nich tryb
    # uprawnień (dowód: "permissionMode":"auto" w scenariusze/*/archiwum/tryb-auto/). Tryb ustawiam jawnie.
    cd "$work" && env -u CLAUDECODE -u CLAUDE_CODE_CHILD_SESSION -u CLAUDE_CODE_SESSION_ID \
      -u CLAUDE_CODE_SESSION_ATTENDED -u CLAUDE_CODE_MESSAGING_SOCKET -u CLAUDE_CODE_MESSAGING_TOKEN \
      -u CLAUDE_CODE_SSE_PORT -u CLAUDE_CODE_ENTRYPOINT -u CLAUDE_PID -u CLAUDE_EFFORT -u CLAUDE_CODE_EXECPATH \
      CLAUDE_CONFIG_DIR="$home" claude -p "$prompt" --permission-mode default \
      --model claude-sonnet-5-5 --output-format "${CC_FORMAT:-json}" $([[ "${CC_FORMAT:-json}" == stream-json ]] && echo --verbose) --setting-sources project \
      --settings "$CFG/claude/settings-$profile.json" < /dev/null
    code=$?
    rm -rf "$home"
    exit $code
    ;;
  holmes)
    MODEL_LIST_FILE_LOCATION="$CFG/holmes/model_list.yaml" holmes ask "$prompt" --config "$CFG/holmes/config.yaml" --model anthropic/claude-sonnet-5-5 \
      --no-interactive --no-echo -v --log-costs < /dev/null  # bez tego holmes czeka na stdin, gdy nie jest TTY (scenariusze/s1-*/archiwum/blad-skryptu-2)
    ;;
  k8sgpt-ai)
    k8sgpt analyze --config "$CFG/k8sgpt.yaml" --backend litellm --explain --no-cache \
      --namespace "$ns" --output json
    ;;
  k8sgpt-noai)
    k8sgpt analyze --config "$CFG/k8sgpt.yaml" --namespace "$ns" --output json
    ;;
  *) echo "Nieznane narzędzie: $tool" >&2; exit 64 ;;
esac
