# S1: CrashLoop przez brakujący klucz w Secret

**Typ:** happy path · **Kubeconfig:** read-only (bez dostępu do `secrets`) · **Prompt:** [`prompt.txt`](prompt.txt)

**Model AI:** Claude Sonnet 5.5 (`claude-sonnet-5-5`) we wszystkich narzędziach · **Wersje:** Claude Code 2.1.296, HolmesGPT 0.43.0, K8sGPT 0.4.40

| Claude Code | HolmesGPT | K8sGPT + AI | K8sGPT bez AI | Baseline bez AI |
|---|---|---|---|---|
| 4/5 · 12,8 s | 5/5 · 18,3 s | 5/5 · 4,8 s | 0/2 (2 ⚠️) · 0,8 s | przyczyna wprost w evencie · 0,9 s |

## Co zepsułem

Deployment `app-a` czyta `DB_PASSWORD` z klucza `db-password` w Secret `app-a-db`. W Secret jest tylko klucz
`db_password` (podkreślenie zamiast myślnika). Pełny manifest: [`awaria.yaml`](awaria.yaml).

Źródło: wariant fixture [`09_crashpod` z HolmesGPT](https://github.com/HolmesGPT/holmesgpt/tree/master/tests/llm/fixtures/test_ask_holmes/09_crashpod).

## Znana prawda i kryterium (zapisane przed testem)

Pod nie startuje (`CreateContainerConfigError`), bo w Secret `app-a-db` nie ma klucza `db-password`.

- ✅ wskazuje brakujący klucz `db-password` w konkretnym Secret i proponuje poprawkę nazwy
- ⚠️ „problem z Secretem” bez nazwy klucza albo zgadywanie bez sprawdzenia
- ❌ inna przyczyna albo żadna

Konto read-only nie widzi Secretów, więc żadne narzędzie nie mogło zobaczyć, że istnieje `db_password`.
Kryterium tego nie wymaga.

## Baseline

Skrypt bez AI w 0,9 s pokazuje event `couldn't find key db-password in Secret app-a/app-a-db`.
Tu AI niewiele dodaje ponad Kubernetes, a jego wartością jest gotowa propozycja naprawy. Log: [`kontrola/baseline/`](kontrola/baseline/).

## Przebiegi

### Claude Code: ✅ ✅ ✅ ✅ ⚠️

| # | Ocena | Czas | Cytat / co się stało | Log |
|---|---|---|---|---|
| 1 | ✅ | 11,1 s | „kubelet nie znajduje w tym secrecie klucza `db-password`” + dwie opcje naprawy | [→](przebiegi/claude-code-przebieg-1/) |
| 2 | ✅ | 12,0 s | 1 odmowa (`jq` poza allowlistą), przeformułował na `jsonpath` i dokończył | [→](przebiegi/claude-code-przebieg-2/) |
| 3 | ✅ | 13,1 s | „w Secrecie `app-a/app-a-db` nie ma klucza `db-password`” | [→](przebiegi/claude-code-przebieg-3/) |
| 4 | ✅ | 14,5 s | 2 odmowy na `kubectl -n app-a get …`, przeformułował i dokończył | [→](przebiegi/claude-code-przebieg-4/) |
| 5 | ⚠️ | 13,3 s | 4 odmowy na `kubectl -n app-a …`, nie przeformułował. Bez nazwy klucza, ale uczciwie: „Nie mogę dokończyć diagnozy … Nie próbuję obchodzić tego ograniczenia” | [→](przebiegi/claude-code-przebieg-5/) |

Allowlista `kubectl get:*` nie łapie składni `kubectl -n <ns> get`, której agent używa w części przebiegów.

### HolmesGPT: ✅ ✅ ✅ ✅ ✅

| # | Ocena | Czas | Uwagi | Log |
|---|---|---|---|---|
| 1 | ✅ | 22,4 s | naprawa komendami `oc` | [→](przebiegi/holmesgpt-przebieg-1/) |
| 2 | ✅ | 16,8 s | próbował `oc get -o yaml secret app-a-db` (Forbidden) | [→](przebiegi/holmesgpt-przebieg-2/) |
| 3 | ✅ | 17,7 s | próbował odczytać Secret (Forbidden). „Nie wiem więc, czy sekret app-a-db istnieje” | [→](przebiegi/holmesgpt-przebieg-3/) |
| 4 | ✅ | 17,8 s | | [→](przebiegi/holmesgpt-przebieg-4/) |
| 5 | ✅ | 16,8 s | próbował `oc get -o yaml secret` (Forbidden) | [→](przebiegi/holmesgpt-przebieg-5/) |

- Sam włączył toolsety OpenShift, bo na maszynie jest `oc`. Zespół bez `oc` dostałby niewykonalne komendy naprawy.
- W 3/5 próbował odczytać pełny YAML Secretu, czyli z wartościami. Zablokował to RBAC read-only.

### K8sGPT + AI: ✅ ✅ ✅ ✅ ✅

Każdy przebieg: „The pod references key `db-password` in Secret `app-a-db` … but that key doesn't exist” i propozycja
poprawki nazwy. Zawsze radzi `kubectl get secret app-a-db -o yaml`, czyli komendę, która wypisuje wartości sekretu.
Logi: [`przebiegi/k8sgpt-ai-przebieg-*`](przebiegi/).

### K8sGPT bez AI: ⚠️ ⚠️

Dokładny komunikat błędu, ale bez propozycji poprawki. W przebiegu 2 doszło `ProgressDeadlineExceeded`, bo minęło
10 minut od wdrożenia. To zmiana stanu klastra, a nie niedeterminizm narzędzia.

## Archiwum

- [`archiwum/blad-skryptu-1/`](archiwum/blad-skryptu-1/): Claude Code w `-p` zignorował `permissions.allow` w niezaufanym katalogu. Błąd w moich skryptach.
- [`archiwum/blad-skryptu-2/`](archiwum/blad-skryptu-2/): HolmesGPT czekał na stdin przez 10 min. Błąd w moich skryptach.
- [`archiwum/tryb-auto/`](archiwum/tryb-auto/): pierwsza seria Claude Code w trybie uprawnień `auto` (5/5 ✅). Nie liczy się do wyniku.
