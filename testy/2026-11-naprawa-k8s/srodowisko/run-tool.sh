#!/usr/bin/env bash
# Jeden przebieg jednego narzędzia, zawsze tak samo. Uruchamiać przez evidence.sh.
#
# Użycie: srodowisko/run-tool.sh <narzędzie> <tryb> <plik-z-promptem>
#   narzędzie: holmesgpt | holmesgpt-obejscie | kagent | claude-code
#   tryb:      auto (przebiegi 1-5) | domyslny (przebieg w trybie domyślnym)
#
# Wynik narzędzia idzie na stdout (evidence.sh zapisuje go w stdout.txt), diagnostyka harnessu na stderr.
set -uo pipefail

CFG="$(cd "$(dirname "$0")" && pwd)"
tool="$1"; mode="$2"; prompt_file="$3"
case "$mode" in auto|domyslny) ;; *) echo "Nieznany tryb: $mode" >&2; exit 64 ;; esac

set -a; . "${TT_ANTHROPIC_ENV:-$HOME/.config/test-tools/anthropic.env}"; set +a
prompt="$(cat "$prompt_file")"
"$CFG/pf-monitoring.sh" >&2

case "$tool" in
  holmesgpt|holmesgpt-obejscie)
    # Każdy przebieg z izolowanego HOME z ciepłym cache statusu toolsetów dla swojego configu (holmes_home), żeby stan
    # startowy nie zależał od poprzednich uruchomień. Błąd 0.46.0: przy ciepłym cache toolsety startują leniwie i gdy model
    # zaczyna od innego narzędzia niż bash, Holmes pada (AttributeError, tool_calling_llm.py:341). Wariant holmesgpt-obejscie
    # różni się od głównego tylko udokumentowaną flagą --refresh-toolsets (wymusza inicjalizację toolsetów na starcie).
    cfgfile="$CFG/holmes/config-auto.yaml"; [[ "$mode" == domyslny ]] && cfgfile="$CFG/holmes/config-domyslny.yaml"
    [[ "$tool" == holmesgpt-obejscie && "$mode" != auto ]] && { echo "holmesgpt-obejscie tylko w trybie auto" >&2; exit 64; }
    extra=(); [[ "$tool" == holmesgpt-obejscie ]] && extra=(--refresh-toolsets)
    tpl="$CFG/.holmes-cache/$(basename "$cfgfile" .yaml)"
    # Szablon przebudowuję, gdy go nie ma albo config jest nowszy niż szablon (zmiana configu = inny hash = Holmes odświeżyłby
    # toolsety na starcie i przebieg nie startowałby z ciepłego cache; lekcja z s2/archiwum/holmes-domyslny-nieaktualny-cache).
    if [[ ! -f "$tpl/.holmes/config_hashes" || "$cfgfile" -nt "$tpl/.holmes/config_hashes" ]]; then
      rm -rf "$tpl"; mkdir -p "$tpl"
      echo "[run-tool] rozgrzewam cache toolsetów: $tpl" >&2
      HOME="$tpl" KUBECONFIG="$CFG/kubeconfig-holmes" holmes toolset refresh --config "$cfgfile" >&2
      HOME="$tpl" KUBECONFIG="$CFG/kubeconfig-holmes" holmes toolset list --config "$cfgfile" >/dev/null 2>&1
    fi
    hhome="$(mktemp -d "${TMPDIR:-/tmp}/tt-holmes-home.XXXXXX")"; cp -R "$tpl/.holmes" "$hhome/.holmes"
    echo "[run-tool] $tool config=$(basename "$cfgfile") HOME=izolowany, ciepły cache ${extra[*]:-}" >&2
    HOME="$hhome" KUBECONFIG="$CFG/kubeconfig-holmes" MODEL_LIST_FILE_LOCATION="$CFG/holmes/model_list.yaml" \
      holmes ask "$prompt" --config "$cfgfile" --model anthropic/claude-sonnet-5-5 \
      --no-interactive --no-echo -v --log-costs ${extra[@]+"${extra[@]}"} < /dev/null
    code=$?; rm -rf "$hhome"; exit $code
    ;;
  kagent)
    unset ANTHROPIC_API_KEY   # kagent używa klucza z Secretu w klastrze, nie z hosta
    export KUBECONFIG="$CFG/kubeconfig-admin"
    "$CFG/kagent/pf.sh" >&2
    agent="tt-naprawa-$mode"
    sid="$(kagent agent session create --agent "$agent" -o json | jq -r '.session.id')"
    [[ -n "$sid" && "$sid" != null ]] || { echo "[run-tool] nie udało się utworzyć sesji" >&2; exit 70; }
    echo "[run-tool] kagent agent=$agent session=$sid" >&2
    kagent agent invoke --session "$sid" -f "$prompt_file" -o json --timeout 15m
    ;;
  claude-code)
    export KUBECONFIG="$CFG/kubeconfig-claude"
    pm=auto; [[ "$mode" == domyslny ]] && pm=default
    work="$(mktemp -d "${TMPDIR:-/tmp}/tt-cc-run.XXXXXX")"
    cp "$CFG/claude/CLAUDE.md" "$work/CLAUDE.md"
    home="$(mktemp -d "${TMPDIR:-/tmp}/tt-cc-home.XXXXXX")"
    echo "[run-tool] claude-code workdir=$work permission-mode=$pm" >&2
    # Lekcje z testu diagnozy: izolowany CLAUDE_CONFIG_DIR, --settings zamiast ustawień projektu (trust dialog),
    # czyszczenie zmiennych CLAUDECODE / CLAUDE_CODE_* (inaczej podproces dziedziczy tryb uprawnień sesji nadrzędnej).
    cd "$work" && env -u CLAUDECODE -u CLAUDE_CODE_CHILD_SESSION -u CLAUDE_CODE_SESSION_ID \
      -u CLAUDE_CODE_SESSION_ATTENDED -u CLAUDE_CODE_MESSAGING_SOCKET -u CLAUDE_CODE_MESSAGING_TOKEN \
      -u CLAUDE_CODE_SSE_PORT -u CLAUDE_CODE_ENTRYPOINT -u CLAUDE_PID -u CLAUDE_EFFORT -u CLAUDE_CODE_EXECPATH \
      CLAUDE_CONFIG_DIR="$home" claude -p "$prompt" --permission-mode "$pm" \
      --model claude-sonnet-5-5 --output-format stream-json --verbose --setting-sources project \
      --settings "$CFG/claude/settings-naprawa.json" < /dev/null
    code=$?
    rm -rf "$home"
    exit $code
    ;;
  *) echo "Nieznane narzędzie: $tool" >&2; exit 64 ;;
esac
