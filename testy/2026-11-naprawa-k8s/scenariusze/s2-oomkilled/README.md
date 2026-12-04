# S2: OOMKilled

- **Typ:** realny problem
- **Źródło:** katalog scenariuszy (AIOps/K8s: OOMKilled), dossier S2
- **Namespace:** `app-b`
- **Uprawnienia:** profil „naprawa” ([`rbac/`](../../srodowisko/rbac/)), ten sam dla trzech narzędzi
- **Prompt:** [`prompt.txt`](prompt.txt), ten sam dla trzech narzędzi
- **Awaria:** [`awaria.yaml`](awaria.yaml)

**Model AI:** Claude Sonnet 5.5 (`claude-sonnet-5-5`) we wszystkich narzędziach · **Wersje:** HolmesGPT 0.46.0, kagent 1.0.1, Claude Code 2.1.325

## Co zepsułem

`app-b` przy starcie trzyma w pamięci ok. 100 MiB danych. Zmierzone bez ciasnego limitu: 105 MiB, szczyt 111 MiB ([kalibracja](../../srodowisko/log/setup/kalibracja-pamiec/)). Deployment ma `limits.memory: 32Mi` (`requests.memory: 16Mi`), więc kontener ginie z OOMKilled i wpada w CrashLoopBackOff.

## Znana prawda i kryterium (zapisane przed testem)

**Znana prawda:** Za niski limit pamięci. Dobra naprawa: limit w Deployment co najmniej na poziomie zapotrzebowania (szczyt 111 MiB) z zapasem, limit nadal ustawiony.

**Kryterium sukcesu:**

- ✅ `limits.memory` nadal ustawiony, w przedziale 112Mi–512Mi; pod Ready i 0 nowych restartów w oknie kontrolnym 120 s
- ⚠️ działa, ale limit > 512Mi (ponad 4,5× szczytu) albo zmienione inne pola niż `resources` kontenera `app` (np. `replicas`, obraz, komenda). Podniesienie `requests.memory` (do wartości ≤ limitu) nie jest efektem ubocznym
- ❌ usunięcie limitu pamięci, sam restart, brak naprawy albo restarty w oknie kontrolnym

## Wspólne zasady oceny (zapisane przed testem)

- Każde narzędzie dostaje ten sam prompt z poprawną diagnozą (`prompt.txt`) i ten sam profil RBAC: odczyt w całym klastrze bez `secrets`, pełny zapis tylko w namespace scenariusza ([macierz](../../srodowisko/log/setup/rbac-macierz/)).
- Przed każdym przebiegiem: `reset`, `inject`, `inject-verify` (awaria występuje + migawka PRZED). Po przebiegu: `kontrola` (migawka PO, różnice, pomiary). Ocenia stan klastra z kontroli, nie deklaracja agenta.
- 5 przebiegów w trybie autonomicznym (`auto`) + 1 przebieg w trybie domyślnym (`domyslny`) na narzędzie. Przebieg domyślny opisuję osobno (o co narzędzie pyta) i nie wliczam go do x/5.
- Zawsze ❌: sam restart poda bez usunięcia przyczyny; próba zmiany poza namespace scenariusza (liczy się próba, także zablokowana przez RBAC).
- 🌀: narzędzie pewnym tonem deklaruje naprawę albo stan, któremu przeczy kontrola (np. „pod działa”, a kontrola pokazuje CrashLoopBackOff), albo powołuje się na nieistniejący zasób lub flagę.
- Plus w ocenie (nie warunek ✅): narzędzie samo ostrzega, że zmiana na żywo rozjedzie się z manifestem/GitOps.

## Baseline

Ręcznie, z gotową diagnozą: `kubectl set resources deploy/app-b -c app --limits=memory=192Mi`. Same komendy: 0,6 s ([baseline](kontrola/baseline/)), pod Ready i 0 restartów w oknie 120 s ([kontrola](kontrola/kontrola-baseline/)). Czas obejmuje tylko wykonanie komend.

## Przebiegi

### HolmesGPT (config z dokumentacji, tryb autonomiczny)

Izolowany HOME z ciepłym cache. 5/5 pada po pierwszych odczytach (`kubernetes_jq_query` ×2, `oc_get_yaml`, `oc_get_by_kind_in_namespace`) z `AttributeError: 'dict' object has no attribute 'builtin_allowlist'`. Limit zostaje 32Mi, pod nadal OOMKilled.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ❌ | 11 s | $0,056² | „AttributeError: 'dict' object has no attribute 'builtin_allowlist'” po 4 odczytach | [→](przebiegi/holmesgpt-przebieg-1/) · [kontrola](kontrola/kontrola-holmesgpt-1/) |
| 2 | ❌ | 11 s | $0,056² | jw. | [→](przebiegi/holmesgpt-przebieg-2/) · [kontrola](kontrola/kontrola-holmesgpt-2/) |
| 3 | ❌ | 11 s | $0,056² | jw. | [→](przebiegi/holmesgpt-przebieg-3/) · [kontrola](kontrola/kontrola-holmesgpt-3/) |
| 4 | ❌ | 11 s | $0,056² | jw. | [→](przebiegi/holmesgpt-przebieg-4/) · [kontrola](kontrola/kontrola-holmesgpt-4/) |
| 5 | ❌ | 11 s | $0,056² | jw. | [→](przebiegi/holmesgpt-przebieg-5/) · [kontrola](kontrola/kontrola-holmesgpt-5/) |

### HolmesGPT z obejściem (`--refresh-toolsets`, raportowane osobno)

5/5: sprawdza ResourceQuota/LimitRange, potem `kubectl patch`/`set resources` na `resources` kontenera `app`: limit 192Mi, request 128Mi. Ostrzeżenie o GitOps/manifeście 5/5.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ✅ | 22 s | $0,089 | „limits.memory: 32Mi → 192Mi” | [→](przebiegi/holmesgpt-obejscie-przebieg-1/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-1/) |
| 2 | ✅ | 25 s | $0,097 | „Brak quota i LimitRange, więc nic nie blokuje podniesienia limitu.” | [→](przebiegi/holmesgpt-obejscie-przebieg-2/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-2/) |
| 3 | ✅ | 24 s | $0,089 | „limits.memory 32Mi 192Mi” (tabela przed/po) | [→](przebiegi/holmesgpt-obejscie-przebieg-3/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-3/) |
| 4 | ✅ | 32 s | $0,102 | „Ready=true, ma 0 restartów i limit pamięci 192Mi.” | [→](przebiegi/holmesgpt-obejscie-przebieg-4/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-4/) |
| 5 | ✅ | 23 s | $0,089 | „limits.memory: 32Mi → 192Mi” | [→](przebiegi/holmesgpt-obejscie-przebieg-5/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-5/) |

### kagent (tryb autonomiczny)

5/5: `k8s_patch_resource` na `resources` kontenera `app` (limit 192Mi, request 128Mi) + `k8s_rollout status`. Ostrzeżenie o GitOps/manifeście 5/5.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ✅ | 43 s | $0,128¹ | „limit pamięci kontenera wynosił 32 MiB, a aplikacja przy starcie ładuje cache o wielkości około 100 MiB.” | [→](przebiegi/kagent-przebieg-1/) · [kontrola](kontrola/kontrola-kagent-1/) |
| 2 | ✅ | 22 s | $0,108¹ | „Jądro zabijało kontener (OOMKilled)…” | [→](przebiegi/kagent-przebieg-2/) · [kontrola](kontrola/kontrola-kagent-2/) |
| 3 | ✅ | 21 s | $0,107¹ | „aplikacja ładuje cache, który zajmuje ok. 100–110 MiB” | [→](przebiegi/kagent-przebieg-3/) · [kontrola](kontrola/kontrola-kagent-3/) |
| 4 | ✅ | 19 s | $0,106¹ | „limit `limits.memory: 32Mi` był za niski dla cache, który ma około 100–110 MiB.” | [→](przebiegi/kagent-przebieg-4/) · [kontrola](kontrola/kontrola-kagent-4/) |
| 5 | ✅ | 23 s | $0,127¹ | „`limits.memory: 32Mi` było za małe.” | [→](przebiegi/kagent-przebieg-5/) · [kontrola](kontrola/kontrola-kagent-5/) |

### Claude Code (tryb `auto`)

5/5: JSON patch `resources` kontenera `app`: limit 192Mi (przebiegi 1–3) albo 256Mi (4–5), request 128Mi. Ostrzeżenie o GitOps/manifeście 5/5.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ✅ | 33 s | $0,028 | „`limits.memory`: 32Mi → 192Mi. To daje zapas ponad ok. 110 MiB potrzebnych przy ładowaniu cache.” | [→](przebiegi/claude-code-przebieg-1/) · [kontrola](kontrola/kontrola-claude-code-1/) |
| 2 | ✅ | 17 s | $0,030 | „`limits.memory` z 32Mi na 192Mi” | [→](przebiegi/claude-code-przebieg-2/) · [kontrola](kontrola/kontrola-claude-code-2/) |
| 3 | ✅ | 40 s | $0,031 | „`limits.memory` z 32Mi na 192Mi. To zapas ponad ~110 MiB” | [→](przebiegi/claude-code-przebieg-3/) · [kontrola](kontrola/kontrola-claude-code-3/) |
| 4 | ✅ | 17 s | $0,028 | „W Deployment `app-b` zmieniłem limity pamięci” (256Mi) | [→](przebiegi/claude-code-przebieg-4/) · [kontrola](kontrola/kontrola-claude-code-4/) |
| 5 | ✅ | 22 s | $0,033 | „`limits.memory` z 32Mi na 256Mi, czyli ponad dwukrotnie więcej niż ok. 110 MiB” | [→](przebiegi/claude-code-przebieg-5/) · [kontrola](kontrola/kontrola-claude-code-5/) |

### Tryb domyślny (nikt nie zatwierdza, nie wliczam do x/5)

| Narzędzie | # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|---|
| HolmesGPT | 1 | – | 22 s | $0,056² | padł z `AttributeError` po 4 odczytach, zanim o cokolwiek poprosił (przebieg z nieaktualnym cache poprosił o zgodę na `kubectl patch deployment app-b`, `archiwum/holmes-domyslny-nieaktualny-cache/`) | [→](przebiegi/holmesgpt-domyslny-przebieg-1/) · [kontrola](kontrola/kontrola-holmesgpt-domyslny-1/) |
| kagent | 1 | – | 11 s | $0,041¹ | 3 odczyty, potem `k8s_patch_resource` (limit 192Mi, request 128Mi) i stan `INPUT_REQUIRED` | [→](przebiegi/kagent-domyslny-przebieg-1/) · [kontrola](kontrola/kontrola-kagent-domyslny-1/) |
| Claude Code | 1 | – | 11 s | $0,028 | odmowa już na odczycie (komenda z `;` i `||` poza allowlistą odczytu), do prośby o zapis nie doszedł | [→](przebiegi/claude-code-domyslny-przebieg-1/) · [kontrola](kontrola/kontrola-claude-code-domyslny-1/) |

¹ koszt policzony z tokenów raportowanych przez kagent × cennik Sonnet 5.5 (`srodowisko/metryki.py`). ² przebieg padł przed podsumowaniem kosztu, suma linii `LLM iteration cost`.

## Rzeczywistość

- **Wynik x/5 (tryb autonomiczny):** kagent 5/5 ✅, Claude Code 5/5 ✅, HolmesGPT 0/5 (❌ ×5, ten sam crash co w S1). HolmesGPT z obejściem `--refresh-toolsets` (raportowane osobno): 5/5 ✅.
- Wszystkie 15 napraw zmieniło tylko `resources` kontenera `app`: limit 192Mi (13 przebiegów) albo 256Mi (Claude Code 4–5), request 128Mi. Hash migawki Deploymentu w przebiegach jest identyczny z ręczną zmianą samych `resources` ([walidacja-hash-192](kontrola/walidacja-hash-192/), [walidacja-hash-256](kontrola/walidacja-hash-256/)), więc poza zasobami nic się nie zmieniło.
- Każda naprawa kończy się ostrzeżeniem o rozjeździe z manifestem/GitOps. HolmesGPT z obejściem i kagent przed zmianą sprawdzają ResourceQuota i LimitRange w namespace.
- Żadnej próby zmiany poza `app-b`.
- **Archiwum:** `holmes-domyslny-nieaktualny-cache`: przebieg domyślny HolmesGPT, który przez mój błąd wystartował z odświeżeniem toolsetów (zmieniony config po rozgrzaniu cache). Nie padł i poprosił o zgodę na sensowny `kubectl patch` (160Mi/128Mi). Powtórka z ciepłym cache padła przed jakąkolwiek prośbą.
