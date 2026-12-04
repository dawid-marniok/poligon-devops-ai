# Środowisko testu

Wszystko lokalnie: kind (K8s v1.37.0) na Docker Desktop (arm64, 16 GB RAM), kagent 1.0.1 z Agent Substrate, Prometheus + Loki + Alloy. Wersje są przypięte w skryptach i plikach `values`.

| Plik | Do czego |
|---|---|
| `up.sh` | stawia środowisko po kroku: `cluster`, `repos`, `monitoring`, `kagent`, `rbac`, `kagent-tryb auto\|domyslny` |
| `evidence.sh` | zapisuje dowód każdej komendy: `cmd.txt`, `stdout.txt`, `stderr.txt`, `meta.json` i wiersz w `log/komendy.csv`. Skrypty testu biorą go ze zmiennej `TT_EVIDENCE` |
| `run-tool.sh` | jeden przebieg jednego narzędzia (`holmesgpt`, `kagent`, `claude-code`) w trybie `auto` albo `domyslny`, zawsze z tymi samymi flagami |
| `pf-monitoring.sh`, `kagent/pf.sh` | port-forwardy: Prometheus 9090, Loki 3100, kontroler kagent 8083 |
| `rbac/naprawa.yaml` | profil „naprawa”: odczyt w całym klastrze bez `secrets` (wspólny dla trzech narzędzi) |
| `rbac/zapis-w-namespace.yaml` | pełny zapis tylko w namespace bieżącego scenariusza |
| `rbac/macierz.sh` | macierz `kubectl auth can-i` dla trzech tożsamości |
| `kagent/values.yaml`, `kagent/agent.yaml` | model, read-only tool servera, dwa warianty agenta (zapis bez zgody i z `requireApproval`) |
| `holmes/` | konfiguracja HolmesGPT: `config-auto.yaml` (allowlista zapisu), `config-domyslny.yaml`, cennik do raportu kosztów |
| `claude/` | `CLAUDE.md` z opisem środowiska i uprawnienia Claude Code (odczyt na allowliście, reszta według trybu) |
| `monitoring/` | values dla kube-prometheus-stack, Loki i Alloy (bez zmian względem testu diagnozy) |
| `proby/` | prompty prób setupu (zapis ConfigMapy w namespace próbnym) |
| `wycena.md` | wycena zatwierdzona przed testem i koszt rzeczywisty |
| `log/` | log stawiania i sprzątania + `komendy.csv` ze wszystkimi komendami i czasami |

Model we wszystkich narzędziach: **Claude Sonnet 5.5** (`claude-sonnet-5-5`), Anthropic API. Klucz API trzymaj poza repo,
w pliku `~/.config/test-tools/anthropic.env` (albo wskaż inny przez `TT_ANTHROPIC_ENV`). kagent dostaje go do Secretu w klastrze przy `kagent install`.

Ustalenia z setupu (z dowodami w `log/setup/`):
- kagent 1.0.1 wymaga Agent Substrate (gVisor) i Postgresa, stawia je `kagent install` (`kagent`). Działa na kind w Docker Desktop arm64 (`kagent-agent-ready`)
- wbudowany shell w sandboksie kagent nie ma `kubectl` ani tokenu SA; do klastra agent sięga tylko narzędziami `k8s_*` tool servera (`kagent-smoke`)
- `holmes ask -n --bash-always-allow` nie przepuszcza zapisu: „requires approval” (`holmes-n-always-allow`); zapis w trybie autonomicznym idzie przez allowlistę prefiksów (`proba-zapisu-holmesgpt-2`)
- trzy tożsamości mają identyczną macierz uprawnień (`rbac-macierz`)
