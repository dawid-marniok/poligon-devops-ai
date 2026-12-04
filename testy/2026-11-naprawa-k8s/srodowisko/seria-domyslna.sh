#!/usr/bin/env bash
# Przebiegi w trybie domyślnym jednego scenariusza (po 1 na narzędzie). kagent: przełączenie disableAskUser na false i z powrotem.
# Użycie: srodowisko/seria-domyslna.sh <sN>
set -uo pipefail
CFG="$(cd "$(dirname "$0")" && pwd)"; TEST="$(cd "$CFG/.." && pwd)"
E="${TT_EVIDENCE:-$HOME/Dev/test-tools/.claude/skills/wykonaj-test/scripts/evidence.sh}"
sid="$1"
"$CFG/przebieg.sh" "$sid" holmesgpt domyslny 1
"$CFG/przebieg.sh" "$sid" claude-code domyslny 1
"$E" "$TEST" setup "kagent-tryb-domyslny-$sid" -- "$CFG/up.sh" kagent-tryb domyslny
"$CFG/przebieg.sh" "$sid" kagent domyslny 1
"$E" "$TEST" setup "kagent-tryb-auto-$sid" -- "$CFG/up.sh" kagent-tryb auto
