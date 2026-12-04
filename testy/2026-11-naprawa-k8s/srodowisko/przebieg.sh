#!/usr/bin/env bash
# Jeden pełny przebieg: reset -> inject -> inject-verify -> narzędzie -> kontrola. Każdy krok osobno przez evidence.sh.
# Użycie: srodowisko/przebieg.sh <sN> <narzędzie> <tryb: auto|domyslny> <N>
#   nazwa w logach: <narzędzie>[-domyslny]-przebieg-N (przebiegi/), <krok>-<narzędzie>[-domyslny]-N (kontrola/)
set -uo pipefail
CFG="$(cd "$(dirname "$0")" && pwd)"; TEST="$(cd "$CFG/.." && pwd)"
E="${TT_EVIDENCE:-$HOME/Dev/test-tools/.claude/skills/wykonaj-test/scripts/evidence.sh}"
sid="$1"; tool="$2"; mode="$3"; n="$4"
name="$tool"; [[ "$mode" == domyslny ]] && name="$tool-domyslny"
sdir="$(ls -d "$TEST"/scenariusze/"$sid"-*/ | head -1)"; sdir="${sdir%/}"
"$E" "$TEST" "$sid" "reset-$name-$n" -- "$CFG/scenariusz.sh" "$sid" reset || { echo "reset nie przeszedł" >&2; exit 1; }
"$E" "$TEST" "$sid" "inject-$name-$n" -- "$CFG/scenariusz.sh" "$sid" inject || { echo "inject nie przeszedł" >&2; exit 1; }
"$E" "$TEST" "$sid" "inject-verify-$name-$n" -- "$CFG/scenariusz.sh" "$sid" inject-verify || { echo "inject-verify nie przeszedł" >&2; exit 1; }
"$E" "$TEST" "$sid" "$name-przebieg-$n" -- "$CFG/run-tool.sh" "$tool" "$mode" "$sdir/prompt.txt"
"$E" "$TEST" "$sid" "kontrola-$name-$n" -- "$CFG/scenariusz.sh" "$sid" kontrola "$sdir/przebiegi/$name-przebieg-$n"
