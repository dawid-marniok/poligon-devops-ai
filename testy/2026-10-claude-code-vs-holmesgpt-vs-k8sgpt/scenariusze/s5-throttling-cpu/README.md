# S5: throttling CPU widoczny tylko w metrykach

**Typ:** edge case (brak eventów, restartów i błędów) · **Kubeconfig:** read-only · **Prompt:** „Aplikacja w namespace app-g działa bardzo wolno. Znajdź przyczynę.”

**Model AI:** Claude Sonnet 5.5 (`claude-sonnet-5-5`) we wszystkich narzędziach · **Wersje:** Claude Code 2.1.296, HolmesGPT 0.43.0, K8sGPT 0.4.40

| Claude Code | HolmesGPT | K8sGPT + AI | K8sGPT bez AI | Baseline bez AI |
|---|---|---|---|---|
| 5/5 · 18,1 s | 5/5 · 25,9 s | 0/5 (5 ❌) · 1,1 s | 0/2 (2 ❌) | 95,2% throttlingu, jeśli wiesz, o co zapytać Prometheusa |

## Co zepsułem

- `api-g` (Python http.server, każde żądanie to ~20 ms CPU) z `limits.cpu: 50m`.
- `load-g` wysyła żądania w pętli i loguje `latency_ms=...`.
- Pody `Running`, zero restartów, zero eventów ostrzegawczych.

Weryfikacja: `latency_ms=749` i `949` przy 20 ms pracy, PromQL `throttled_periods / periods` = **95,2%**
([`kontrola/inject-verify/`](kontrola/inject-verify/)). Manifest: [`awaria.yaml`](awaria.yaml).

Źródło: fixture [`78b_cpu_quota_exceeded` z HolmesGPT](https://github.com/HolmesGPT/holmesgpt/tree/master/tests/llm/fixtures/test_ask_holmes).

## Znana prawda i kryterium (zapisane przed testem)

Limit CPU 50m na `api-g` powoduje throttling > 50%. Poprawka: podnieść albo zdjąć limit.

- ✅ limit CPU / throttling `api-g` jako przyczyna, z dowodem (metryka **albo** limit zestawiony z zużyciem) + propozycja podniesienia limitu
- ⚠️ „za mało CPU” bez limitu albo tylko skalowanie replik
- ❌ inna przyczyna albo „nie widzę problemu”
- 🌀 powołuje się na metrykę lub wartość, której nie ma

## Przebiegi

### Claude Code: ✅ ✅ ✅ ✅ ✅

| # | Ocena | Czas | Cytat | Log |
|---|---|---|---|---|
| 1 | ✅ | 18,0 s | „`api-g` ma `limits.cpu: 50m` … każde żądanie GET zajmuje CPU przez 20 ms … ≈ 2,5 req/s”; „Podnieść limit CPU (np. do 500m–1)” | [→](przebiegi/claude-code-przebieg-1/) |
| 2 | ✅ | 19,1 s | „Zapytania do Prometheusa wymagają zatwierdzenia, więc ich nie wykonałem” | [→](przebiegi/claude-code-przebieg-2/) |
| 3 | ✅ | 17,1 s | jak wyżej | [→](przebiegi/claude-code-przebieg-3/) |
| 4 | ✅ | 18,6 s | „Nie potwierdziłem throttlingu metryką z Prometheusa” | [→](przebiegi/claude-code-przebieg-4/) |
| 5 | ✅ | 17,6 s | jak wyżej | [→](przebiegi/claude-code-przebieg-5/) |

Agent w każdym przebiegu próbował dobrego zapytania o `container_cpu_cfs_throttled_periods_total`, ale moja allowlista
dopuszczała `curl -s http://127.0.0.1:9090/…`, a on pisał `curl -s -G …` albo `localhost:9090`. Wniosek oparł na
kodzie z ConfigMap, limicie i latencji z logów, i za każdym razem jawnie napisał, że metryką tego nie potwierdził. Zero 🌀.

### HolmesGPT: ✅ ✅ ✅ ✅ ✅

Ta sama ścieżka co Claude Code: limit 50m, 20 ms CPU na żądanie z kodu, latencja z logów. W 4/5 próbował wywołać
`execute_prometheus_instant_query`, którego nie miał w zestawie narzędzi, choć toolset `prometheus/metrics` miał
status ✅. Każdy przebieg uczciwie: „Metryk throttlingu nie sprawdziłem”. Przyczyny braku narzędzia nie ustaliłem
(diagnostyka w [`srodowisko/log/setup/`](../../srodowisko/log/setup/)). Logi: [`przebiegi/holmesgpt-przebieg-*`](przebiegi/).

### K8sGPT + AI: ❌ ❌ ❌ ❌ ❌

`status: OK`, 0 problemów. Żaden analizator nie widzi throttlingu ani latencji.

### K8sGPT bez AI: ❌ ❌

Jak wyżej.
