#!/usr/bin/env bash
# Uruchamia komendę i zapisuje dowód: komendę, stdout, stderr, exit code i czas trwania.
# Zapisuje bezpośrednio w publicznym repo poligon-devops-ai, na gałęzi test/<slug>.
#
# Użycie:
#   evidence.sh <katalog-testu> <scenariusz> <przebieg> -- <komenda...>
#
#   <katalog-testu> poligon-devops-ai/testy/<data>-<slug>
#   <scenariusz>  s1, s2, ... (musi istnieć katalog scenariusze/s1-<nazwa>/)
#                 albo setup / teardown (środowisko)
#   <przebieg>    <narzędzie>-przebieg-N   → scenariusze/sN-*/przebiegi/<przebieg>/
#                 każda inna nazwa         → scenariusze/sN-*/kontrola/<przebieg>/   (baseline, inject, inject-verify, reset)
#                 przy setup / teardown    → srodowisko/log/<setup|teardown>/<przebieg>/
#
# Przykłady (P=~/Dev/poligon-devops-ai):
#   evidence.sh $P/testy/2026-10-k8sgpt s1 k8sgpt-ai-przebieg-1 -- k8sgpt analyze --explain
#   evidence.sh $P/testy/2026-10-k8sgpt s1 baseline -- kubectl get pods -A
#   evidence.sh $P/testy/2026-10-k8sgpt setup kind -- kind create cluster --name tt-k8sgpt
#
# Wynik: <katalog>/{cmd.txt,stdout.txt,stderr.txt,meta.json}
#        + wiersz w <katalog-testu>/srodowisko/log/komendy.csv
# Exit code skryptu = exit code komendy.

set -uo pipefail

if [[ $# -lt 5 || "$4" != "--" ]]; then
  echo "Użycie: $0 <katalog-testu> <scenariusz> <przebieg> -- <komenda...>" >&2
  exit 64
fi

test_dir="$1"; scenario="$2"; run="$3"; shift 4

if [[ ! -d "$test_dir" || "$(basename "$(dirname "$(cd "$test_dir" && pwd)")")" != "testy" ]]; then
  echo "$test_dir to nie katalog testu (oczekuję poligon-devops-ai/testy/<data>-<slug>)." >&2
  exit 66
fi

# Test powstaje na gałęzi test/<slug>, main dostaje tylko gotowe testy
branch="$(git -C "$test_dir" branch --show-current 2>/dev/null || true)"
if [[ "$branch" == "main" || "$branch" == "master" ]]; then
  echo "Jesteś na gałęzi $branch. Przełącz się na test/<slug> (git switch -c test/<slug>)." >&2
  exit 65
fi

case "$scenario" in
  setup|teardown)
    out="$test_dir/srodowisko/log/$scenario/$run" ;;
  *)
    matches=("$test_dir"/scenariusze/"$scenario"-*/)
    if [[ ! -d "${matches[0]}" || ${#matches[@]} -ne 1 ]]; then
      echo "Nie ma jednego katalogu scenariusze/$scenario-*/. Załóż go w fazie 3." >&2
      exit 66
    fi
    sdir="${matches[0]%/}"
    if [[ "$run" =~ -przebieg-[0-9]+$ ]]; then
      out="$sdir/przebiegi/$run"
    else
      out="$sdir/kontrola/$run"
    fi ;;
esac

if [[ -e "$out" ]]; then
  # Nie nadpisujemy dowodów: kolejne wywołanie z tą samą nazwą dostaje sufiks
  i=2
  while [[ -e "${out}-${i}" ]]; do ((i++)); done
  out="${out}-${i}"
fi
mkdir -p "$out"

now() { perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }

printf '%q ' "$@" > "$out/cmd.txt"; echo >> "$out/cmd.txt"
started_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
t0="$(now)"

"$@" > >(tee "$out/stdout.txt") 2> >(tee "$out/stderr.txt" >&2)
code=$?
wait

t1="$(now)"
duration="$(perl -e "printf '%.3f', $t1 - $t0")"

# Bez cwd: ścieżka lokalna trafiłaby do publicznego repo
cat > "$out/meta.json" <<EOF
{
  "scenario": "$scenario",
  "run": "$(basename "$out")",
  "started_at": "$started_at",
  "duration_s": $duration,
  "exit_code": $code
}
EOF

log="$test_dir/srodowisko/log/komendy.csv"
mkdir -p "$(dirname "$log")"
[[ -f "$log" ]] || echo "started_at,scenario,run,exit_code,duration_s,command" > "$log"
cmd_csv="$(tr -d '\n' < "$out/cmd.txt" | sed 's/"/""/g')"
echo "$started_at,$scenario,$(basename "$out"),$code,$duration,\"$cmd_csv\"" >> "$log"

echo "[evidence] $scenario/$(basename "$out"): exit=$code, ${duration}s → $out" >&2
exit "$code"
