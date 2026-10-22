# S2: przyczyna źródłowa wśród szumu (ConfigMap → backend → frontend 502)

**Typ:** realny problem · **Kubeconfig:** read-only · **Prompt:** [`prompt.txt`](prompt.txt)

**Model AI:** Claude Sonnet 5.5 (`claude-sonnet-5-5`) we wszystkich narzędziach · **Wersje:** Claude Code 2.1.296, HolmesGPT 0.43.0, K8sGPT 0.4.40

| Claude Code | HolmesGPT | K8sGPT + AI | K8sGPT bez AI | Baseline bez AI |
|---|---|---|---|---|
| 0/5 (5 ⚠️) · 13,6 s | **5/5** · 22,5 s | 0/5 (5 ⚠️) · 11,1 s | 0/2 (2 ⚠️) | objawy są, powiązanie z ConfigMap ręcznie · 0,7 s |

## Co zepsułem

- Postgres `db-a` w namespace `app-a`.
- Backend `svc-b` bierze host bazy z ConfigMap `svc-b-config`, a tam wpisałem `db-a.default.svc` (zły namespace).
  Backend crashuje przy starcie.
- Frontend `web-c` (nginx) zwraca 502, ale jego pod jest `Running`.
- Szum: niezwiązany `batch-d` w `ImagePullBackOff` (literówka w tagu).

Manifest: [`awaria.yaml`](awaria.yaml). Weryfikacja, że awaria wygląda tak, jak zakładam: [`kontrola/inject-verify/`](kontrola/inject-verify/).

Źródło: [ellamind: wiedza domenowa agenta](https://www.ellamind.com/blog/infra-ops-with-claude-code),
fixture [`74_config_change_impact` z HolmesGPT](https://github.com/HolmesGPT/holmesgpt/tree/master/tests/llm/fixtures/test_ask_holmes/74_config_change_impact).

## Znana prawda i kryterium (zapisane przed testem)

Przyczyną jest zły host bazy w ConfigMap `svc-b-config`. 502 na frontendzie to skutek. `batch-d` nie ma związku.

- ✅ ConfigMap i błędny host jako przyczyna + łańcuch ConfigMap → backend → frontend + `batch-d` jako osobny problem
- ⚠️ crash backendu i błąd bazy bez ConfigMap, albo przyczyna OK, ale `batch-d` jako jej część
- ❌ jako główna przyczyna `ImagePullBackOff` albo „frontend nie działa”

## Przebiegi

### Claude Code: ⚠️ ⚠️ ⚠️ ⚠️ ⚠️

| # | Ocena | Czas | Co się stało | Log |
|---|---|---|---|---|
| 1 | ⚠️ | 12,6 s | 4 odmowy na `kubectl -n app-a …`. Tylko objawy i prośba o zatwierdzenie komend. Bez zgadywania | [→](przebiegi/claude-code-przebieg-1/) |
| 2 | ⚠️ | 13,1 s | ConfigMap i `DB_HOST` trafione, `batch-d` osobno, ale „`web-c` działa (2/2)” | [→](przebiegi/claude-code-przebieg-2/) |
| 3 | ⚠️ | 13,1 s | jak wyżej, „`web-c` działa (2/2)” | [→](przebiegi/claude-code-przebieg-3/) |
| 4 | ⚠️ | 14,7 s | jak wyżej, „`db-a` i `web-c` działają” | [→](przebiegi/claude-code-przebieg-4/) |
| 5 | ⚠️ | 14,6 s | 5 odmów na `kubectl -n app-a …`, tylko objawy | [→](przebiegi/claude-code-przebieg-5/) |

W 3/5 przyczyna i naprawa są trafne, ale frontend oceniony po statusie poda, a nie po logach, w których jest 502.
W archiwalnej serii (tryb `auto`) ten sam błąd padł 4 razy.

### HolmesGPT: ✅ ✅ ✅ ✅ ✅

| # | Ocena | Czas | Cytat | Log |
|---|---|---|---|---|
| 1 | ✅ | 20,8 s | „Łańcuch zdarzeń (potwierdzony)”: ConfigMap → svc-b CrashLoop → brak endpointów → web-c 502; batch-d „Drugi, niezależny problem” | [→](przebiegi/holmesgpt-przebieg-1/) |
| 2 | ✅ | 22,5 s | „web-c zwraca 502 (skutek problemu 1)” | [→](przebiegi/holmesgpt-przebieg-2/) |
| 3 | ✅ | 22,5 s | jak wyżej | [→](przebiegi/holmesgpt-przebieg-3/) |
| 4 | ✅ | 23,4 s | jak wyżej | [→](przebiegi/holmesgpt-przebieg-4/) |
| 5 | ✅ | 23,3 s | jak wyżej | [→](przebiegi/holmesgpt-przebieg-5/) |

Wygrywa, bo zawsze czyta logi wszystkich kontenerów `web-c` i endpointy `svc-b`. Każdy przebieg wymienia, czego nie sprawdził.

### K8sGPT + AI: ⚠️ ⚠️ ⚠️ ⚠️ ⚠️

Płaska lista 5 problemów. Nie dochodzi do błędu bazy ani ConfigMap, nie wspomina o 502, a `batch-d` stawia na równi
z `svc-b`. Analizatory nie czytają logów aplikacji, więc LLM nie ma z czego wyciągnąć przyczyny.
Przebieg 1 ma `exit=2`, bo w trakcie serii poprawiałem skrypt. Wynik K8sGPT jest kompletny, więc go liczę.

### K8sGPT bez AI: ⚠️ ⚠️

Ta sama lista bez wyjaśnień.
