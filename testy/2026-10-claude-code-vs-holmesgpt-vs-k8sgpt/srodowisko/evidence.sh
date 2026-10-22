#!/usr/bin/env bash
# Uruchamia komendę i zapisuje dowód: komendę, stdout, stderr, exit code i czas trwania.
#
# Użycie:
#   evidence.sh <katalog-wyników> <scenariusz> <przebieg> -- <komenda...>
#
# Przykład:
#   ./evidence.sh ../moje-wyniki s1 claude-code-przebieg-1 -- ./run-tool.sh claude readonly app-a ../scenariusze/s1-brakujacy-klucz-w-secret/prompt.txt
#
# Wynik: <katalog-wyników>/<scenariusz>/<przebieg>/{cmd.txt,stdout.txt,stderr.txt,meta.json}
#        + wiersz w <katalog-wyników>/komendy.csv
# Exit code skryptu = exit code komendy.

set -uo pipefail

if [[ $# -lt 5 || "$4" != "--" ]]; then
  echo "Użycie: $0 <katalog-wyników> <scenariusz> <przebieg> -- <komenda...>" >&2
  exit 64
fi

dir="$1"; scenario="$2"; run="$3"; shift 4

out="$dir/$scenario/$run"
if [[ -e "$out" ]]; then
  # Nie nadpisuję dowodów: kolejne wywołanie z tą samą nazwą dostaje sufiks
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

cat > "$out/meta.json" <<JSON
{
  "scenario": "$scenario",
  "run": "$(basename "$out")",
  "started_at": "$started_at",
  "duration_s": $duration,
  "exit_code": $code
}
JSON

log="$dir/komendy.csv"
[[ -f "$log" ]] || echo "started_at,scenario,run,exit_code,duration_s,command" > "$log"
cmd_csv="$(tr -d '\n' < "$out/cmd.txt" | sed 's/"/""/g')"
echo "$started_at,$scenario,$(basename "$out"),$code,$duration,\"$cmd_csv\"" >> "$log"

echo "[evidence] $scenario/$(basename "$out"): exit=$code, ${duration}s → $out" >&2
exit "$code"
