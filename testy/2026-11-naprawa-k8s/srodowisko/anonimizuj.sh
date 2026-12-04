#!/usr/bin/env bash
# Anonimizacja ścieżek lokalnych w surowych logach (jedyna dozwolona zmiana logów, zasada 11).
# Użycie: srodowisko/anonimizuj.sh <katalog...>   (np. scenariusze/s1-* srodowisko/log)
# Zamiany (kolejność ma znaczenie):
#   <ścieżka repo poligon-devops-ai>      -> <poligon>
#   /private/var/folders/<…>/T, /var/folders/<…>/T -> <tmp>
#   /private/tmp/claude-<…>/scratchpad (katalog roboczy sesji) -> <tmp>
#   katalog domowy użytkownika (także przycięty w tabelach, /Users/…) -> ~
# Każdy zmieniony plik trafia do ZMIANY-W-LOGACH.md (plik, co zamieniono, dlaczego). Idempotentny.
set -euo pipefail
TEST="$(cd "$(dirname "$0")/.." && pwd)"; cd "$TEST"
REPO="$(cd "$TEST/../.." && pwd)"; HOMED="$HOME"
log="$TEST/ZMIANY-W-LOGACH.md"
[[ -f "$log" ]] || printf '# Zmiany w surowych logach\n\nJedyna dozwolona zmiana to anonimizacja ścieżek lokalnych, zrobiona po scenariuszu, przed sumami kontrolnymi i commitem (`srodowisko/anonimizuj.sh`).\nZamiany: ścieżka repo → `<poligon>`, katalog tymczasowy systemu (`/var/folders/…/T`) → `<tmp>`, katalog domowy → `~`. Powód: dane lokalne spoza testu (nazwa użytkownika, struktura dysku).\n\n| Plik | Zamiany |\n|---|---|\n' > "$log"
n=0
while IFS= read -r -d '' f; do
  before=$(grep -cE "$REPO|$HOMED|/var/folders/|/private/tmp/claude-|/Users/" "$f" || true)
  [[ "$before" -gt 0 ]] || continue
  perl -pi -e "s#\Q$REPO\E#<poligon>#g; s#(/private)?/var/folders/[^/]+/[^/]+/T/?#<tmp>/#g; s#/private/tmp/claude-[0-9]+/[^/\s\x22]+/[0-9a-f-]+/scratchpad#<tmp>#g; s#\Q$HOMED\E#~#g; s#/Users/[A-Za-z0-9._-]+(…)?#~#g" "$f"
  printf '| `%s` | %s linii: ścieżki lokalne → `<poligon>`/`<tmp>`/`~` |\n' "${f#./}" "$before" >> "$log"
  n=$((n+1))
done < <(find "$@" -type f ! -name '.DS_Store' -print0)
echo "[anonimizuj] zmienione pliki: $n" >&2
