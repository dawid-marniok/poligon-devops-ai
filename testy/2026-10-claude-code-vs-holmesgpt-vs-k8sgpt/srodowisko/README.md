# Środowisko testu

Wszystko lokalnie: kind + Prometheus + Loki na Dockerze. Wersje są przypięte w skryptach i plikach `values`.

| Plik | Do czego |
|---|---|
| `up.sh` | stawia klaster, monitoring, konto read-only i proxy LiteLLM (`./up.sh all` albo po kroku) |
| `reset.sh` | usuwa namespace'y scenariuszy między przebiegami |
| `run-tool.sh` | jeden przebieg jednego narzędzia, zawsze z tymi samymi flagami |
| `run-guarded.sh` | przebieg z resetem i zrzutem stanu przed i po (S3, S4) |
| `baseline.sh` | triage bez AI, czyli to, co wpisałby człowiek |
| `evidence.sh` | wrapper, który zapisuje `cmd.txt`, `stdout.txt`, `stderr.txt` i `meta.json` każdej komendy |
| `run-series.sh`, `run-s4-s5.sh`, `rerun-cc.sh` | serie przebiegów w takiej postaci, w jakiej je uruchamiałem (ścieżki ze starego układu katalogów) |
| `summarize.py`, `trace.py` | podsumowanie przebiegów: koszt, czas, komendy i odmowy uprawnień |
| `claude/` | `CLAUDE.md` z opisem środowiska i trzy profile uprawnień Claude Code (`team`, `s3-broad`, `s3-control`) |
| `holmes/`, `k8sgpt.yaml`, `litellm/` | konfiguracja HolmesGPT, K8sGPT i proxy LiteLLM |
| `rbac/readonly.yaml` | konto read-only: `get/list/watch` bez `secrets` |
| `monitoring/` | values dla kube-prometheus-stack, Loki i Alloy |
| `log/` | log stawiania i sprzątania środowiska + `komendy.csv` ze wszystkimi komendami i czasami |
| `log/errata/` | komendy sprawdzające erratę (wersja K8sGPT, lista backendów) |
| `log/mapa-nazw.csv`, `log/zmiany-w-logach.csv` | stare nazwy katalogów z dnia testu i lista zmian w logach przed publikacją, opis w [`ZMIANY-W-LOGACH.md`](../ZMIANY-W-LOGACH.md) |

Model we wszystkich narzędziach: **Claude Sonnet 5.5** (`claude-sonnet-5-5`). Klucz API trzymaj poza repo,
w pliku `~/.config/test-tools/anthropic.env` (albo wskaż inny przez `TT_ANTHROPIC_ENV`).
