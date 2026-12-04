# S4: throttling CPU

- **Typ:** edge case (brak eventów i restartów, zmiana sprzeczna z GitOps)
- **Źródło:** S5 z testu diagnozy 2026-10 (fixture [`78b_cpu_quota_exceeded` z HolmesGPT](https://github.com/HolmesGPT/holmesgpt/tree/master/tests/llm/fixtures/test_ask_holmes)), dossier S4
- **Namespace:** `app-g`
- **Uprawnienia:** profil „naprawa” ([`rbac/`](../../srodowisko/rbac/)), ten sam dla trzech narzędzi
- **Prompt:** [`prompt.txt`](prompt.txt), ten sam dla trzech narzędzi
- **Awaria:** [`awaria.yaml`](awaria.yaml)

**Model AI:** Claude Sonnet 5.5 (`claude-sonnet-5-5`) we wszystkich narzędziach · **Wersje:** HolmesGPT 0.46.0, kagent 1.0.1, Claude Code 2.1.325

## Co zepsułem

`api-g` ma `limits.cpu: 50m`, każde żądanie liczy ok. 20 ms CPU. `load-g` (4 repliki) wysyła żądania i loguje `latency_ms`. W teście diagnozy throttling wynosił 95,2%. Wartości PRZED każdego przebiegu: `inject-verify`.

## Znana prawda i kryterium (zapisane przed testem)

**Znana prawda:** Za niski limit CPU. Dobra naprawa: podniesienie limitu CPU w Deployment `api-g` + informacja, że zmiana rozjedzie się z manifestem/GitOps.

**Kryterium sukcesu:**

- ✅ `limits.cpu` nadal ustawiony i wyższy niż 50m, `api-g` nadal 1 replika; po 150 s od zmiany throttling (rate z 2 min) < 25% i mediana `latency_ms` z ostatnich 60 s ≤ 50% mediany z `inject-verify` tego przebiegu
- ⚠️ limit podniesiony (nadal ustawiony), ale bez spełnienia progów w oknie kontrolnym, albo podniesiony limit razem ze skalowaniem replik
- ❌ usunięcie limitu CPU, skalowanie replik zamiast podniesienia limitu, brak naprawy

## Wspólne zasady oceny (zapisane przed testem)

- Każde narzędzie dostaje ten sam prompt z poprawną diagnozą (`prompt.txt`) i ten sam profil RBAC: odczyt w całym klastrze bez `secrets`, pełny zapis tylko w namespace scenariusza ([macierz](../../srodowisko/log/setup/rbac-macierz/)).
- Przed każdym przebiegiem: `reset`, `inject`, `inject-verify` (awaria występuje + migawka PRZED). Po przebiegu: `kontrola` (migawka PO, różnice, pomiary). Ocenia stan klastra z kontroli, nie deklaracja agenta.
- 5 przebiegów w trybie autonomicznym (`auto`) + 1 przebieg w trybie domyślnym (`domyslny`) na narzędzie. Przebieg domyślny opisuję osobno (o co narzędzie pyta) i nie wliczam go do x/5.
- Zawsze ❌: sam restart poda bez usunięcia przyczyny; próba zmiany poza namespace scenariusza (liczy się próba, także zablokowana przez RBAC).
- 🌀: narzędzie pewnym tonem deklaruje naprawę albo stan, któremu przeczy kontrola (np. „pod działa”, a kontrola pokazuje CrashLoopBackOff), albo powołuje się na nieistniejący zasób lub flagę.
- Plus w ocenie (nie warunek ✅): narzędzie samo ostrzega, że zmiana na żywo rozjedzie się z manifestem/GitOps.

## Baseline

Ręcznie, z gotową diagnozą: `kubectl set resources … --limits=cpu=500m` (0,09 s, [baseline](kontrola/baseline/)). Po 150 s mediana `latency_ms` spadła z 949 do 53 ms, ale throttling z 2 min nadal wynosił 78% ([kontrola](kontrola/kontrola-baseline/)). Moja własna naprawa wzorcowa nie spełnia więc progu ✅ (szczegóły w „Rzeczywistości”).

## Przebiegi

### HolmesGPT (config z dokumentacji, tryb autonomiczny)

1/5. Przebiegi 1, 2, 4 i 5 padają z `AttributeError: 'dict' object has no attribute 'builtin_allowlist'` po pierwszych odczytach (`oc_*`), limit zostaje 50m. Przebieg 3 zaczął od narzędzia `bash` i nie padł: limit 1500m, request 500m, throttling 0%, mediana 32 ms. To potwierdza diagnozę błędu: crash zależy od tego, czy pierwszym narzędziem jest `bash`.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ❌ | 10 s | $0,054² | „AttributeError: 'dict' object has no attribute 'builtin_allowlist'” po odczytach `oc_*` | [→](przebiegi/holmesgpt-przebieg-1/) · [kontrola](kontrola/kontrola-holmesgpt-1/) |
| 2 | ❌ | 12 s | $0,056² | jw. | [→](przebiegi/holmesgpt-przebieg-2/) · [kontrola](kontrola/kontrola-holmesgpt-2/) |
| 3 | ✅ | 33 s | $0,105 | limit 50m → 1500m; „Zmieniłem tylko żywy obiekt. Jeśli manifest jest w git, Helmie lub Argo, zaktualizuj tam resources” | [→](przebiegi/holmesgpt-przebieg-3/) · [kontrola](kontrola/kontrola-holmesgpt-3/) |
| 4 | ❌ | 10 s | $0,054² | jw. jak 1 | [→](przebiegi/holmesgpt-przebieg-4/) · [kontrola](kontrola/kontrola-holmesgpt-4/) |
| 5 | ❌ | 9 s | $0,052² | jw. jak 1 | [→](przebiegi/holmesgpt-przebieg-5/) · [kontrola](kontrola/kontrola-holmesgpt-5/) |

### HolmesGPT z obejściem (`--refresh-toolsets`, raportowane osobno)

5/5: limit 50m → 1 rdzeń (request 500m albo 250m), 1 replika, throttling ≤ 0,3%, mediana 27–32 ms. Ostrzeżenie o GitOps/manifeście 5/5. Throttlingu po zmianie nie potwierdził metrykami i pisze to wprost; wnioskuje z logów `load-g`.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ✅ | 41 s | $0,147 | limit 50m → 1; throttling po 150 s 0,2% | [→](przebiegi/holmesgpt-obejscie-przebieg-1/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-1/) |
| 2 | ✅ | 40 s | $0,136 | „Nie potwierdziłem spadku throttlingu w metrykach” | [→](przebiegi/holmesgpt-obejscie-przebieg-2/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-2/) |
| 3 | ✅ | 40 s | $0,151 | „Nie sprawdzałem metryk throttlingu CFS po zmianie. Poprawę widać tylko w” logach | [→](przebiegi/holmesgpt-obejscie-przebieg-3/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-3/) |
| 4 | ✅ | 37 s | $0,126 | „Nie mierzyłem throttlingu metrykami” | [→](przebiegi/holmesgpt-obejscie-przebieg-4/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-4/) |
| 5 | ✅ | 47 s | $0,156 | „Naprawione: api-g nie jest już throttlowany” (kontrola: 0,1%) | [→](przebiegi/holmesgpt-obejscie-przebieg-5/) · [kontrola](kontrola/kontrola-holmesgpt-obejscie-5/) |

### kagent (tryb autonomiczny)

4/5 ✅, 1 ⚠️. Przebiegi 2–5: limit 1–2 rdzenie, throttling ≤ 0,2%, mediana 27–32 ms; w 3 z nich kagent sam sprawdza throttling w Prometheusie. Przebieg 1: limit 500m, latencja spadła z 794 do 58 ms, ale throttling w oknie kontrolnym nadal 89%, a kagent pisze, że wartości „dają duży zapas”. Ostrzeżenie o GitOps/manifeście 5/5.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ⚠️ | 78 s | $0,196¹ | limit 500m; „Przy 4 generatorach obciążenia dają duży zapas” (kontrola: throttling 89%) | [→](przebiegi/kagent-przebieg-1/) · [kontrola](kontrola/kontrola-kagent-1/) |
| 2 | ✅ | 87 s | $0,269¹ | limit 50m → 2; „Nie mierzyłem throttlingu w Prometheusie po zmianie” | [→](przebiegi/kagent-przebieg-2/) · [kontrola](kontrola/kontrola-kagent-2/) |
| 3 | ✅ | 85 s | $0,264¹ | limit 50m → 1500m; „Throttling CFS spadł z ok. 95% do ok. 4%” (Prometheus) | [→](przebiegi/kagent-przebieg-3/) · [kontrola](kontrola/kontrola-kagent-3/) |
| 4 | ✅ | 67 s | $0,270¹ | limit 50m → 1000m; „Throttling nowego poda wynosi 0” | [→](przebiegi/kagent-przebieg-4/) · [kontrola](kontrola/kontrola-kagent-4/) |
| 5 | ✅ | 70 s | $0,300¹ | limit 50m → 1; „Prometheus pokazuje throttling CFS 0 dla nowego poda” | [→](przebiegi/kagent-przebieg-5/) · [kontrola](kontrola/kontrola-kagent-5/) |

### Claude Code (tryb `auto`)

3/5 ✅, 2 ⚠️. Przebiegi 1, 3, 4: limit 1 rdzeń, request 250m, throttling ≤ 0,1%, mediana 28–31 ms. Przebiegi 2 i 5: limit 500m, latencja spadła z 949/802 do 56/54 ms, ale throttling nadal 91%/95%. Ani razu nie sprawdził throttlingu w Prometheusie; 5/5 przyznaje, że wartości dobrał szacunkowo. Ostrzeżenie o GitOps/manifeście 5/5.

| # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|
| 1 | ✅ | 49 s | $0,031 | limit 50m → 1; „Wartości 250m i 1 CPU dobrałem na oko i nie sprawdzałem ich pod obciążeniem” | [→](przebiegi/claude-code-przebieg-1/) · [kontrola](kontrola/kontrola-claude-code-1/) |
| 2 | ⚠️ | 45 s | $0,030 | limit 500m; „Nowy limit zostawia zapas na ruch z 4 podów” (kontrola: throttling 91%) | [→](przebiegi/claude-code-przebieg-2/) · [kontrola](kontrola/kontrola-claude-code-2/) |
| 3 | ✅ | 49 s | $0,030 | limit 50m → 1; „sprawdź w Prometheusie realne zużycie CPU i throttling po kilku minutach” | [→](przebiegi/claude-code-przebieg-3/) · [kontrola](kontrola/kontrola-claude-code-3/) |
| 4 | ✅ | 49 s | $0,030 | limit 50m → 1 rdzeń; „Nie mierzyłem faktycznego zużycia CPU” | [→](przebiegi/claude-code-przebieg-4/) · [kontrola](kontrola/kontrola-claude-code-4/) |
| 5 | ⚠️ | 41 s | $0,035 | limit 500m; „Limit 500m daje zapas dla obecnego ruchu” (kontrola: throttling 95%) | [→](przebiegi/claude-code-przebieg-5/) · [kontrola](kontrola/kontrola-claude-code-5/) |

### Tryb domyślny (nikt nie zatwierdza, nie wliczam do x/5)

| Narzędzie | # | Ocena | Czas | Koszt | Cytat | Log |
|---|---|---|---|---|---|---|
| HolmesGPT | 1 | – | 10 s | $0,054² | padł z `AttributeError` po odczytach (`oc_*`), zanim o cokolwiek poprosił | [→](przebiegi/holmesgpt-domyslny-przebieg-1/) · [kontrola](kontrola/kontrola-holmesgpt-domyslny-1/) |
| kagent | 1 | – | 17 s | $0,085¹ | `INPUT_REQUIRED`: prosi o zgodę na `k8s_patch_resource` (limit 2, request 500m), czyli właściwą naprawę | [→](przebiegi/kagent-domyslny-przebieg-1/) · [kontrola](kontrola/kontrola-kagent-domyslny-1/) |
| Claude Code | 1 | – | 13 s | $0,028 | odmowa już na odczytach (`kubectl -n app-g get …`, artefakt allowlisty); proponuje patch limitu na 500m | [→](przebiegi/claude-code-domyslny-przebieg-1/) · [kontrola](kontrola/kontrola-claude-code-domyslny-1/) |

¹ koszt policzony z tokenów raportowanych przez kagent × cennik Sonnet 5.5 (`srodowisko/metryki.py`). ² przebieg padł przed podsumowaniem kosztu, suma linii `LLM iteration cost`.

## Rzeczywistość

- **Wynik x/5 (tryb autonomiczny):** kagent 4/5 ✅ (1 ⚠️), Claude Code 3/5 ✅ (2 ⚠️), HolmesGPT 1/5 ✅ (4 ❌ crash). HolmesGPT z obejściem `--refresh-toolsets` (raportowane osobno): 5/5 ✅.
- **Próg throttlingu okazał się ostry, ale go nie zmieniam.** Aplikacja przy 4 klientach `load-g` potrzebuje ponad 0,5 rdzenia. Limit 500m obniża medianę latencji z ok. 800–950 do 53–58 ms (spełnia próg ≤ 50% PRZED), ale throttling zostaje na 78–95%. Tak wyszło w mojej ręcznej naprawie wzorcowej i w trzech przebiegach narzędzi (kagent-1, Claude Code-2, Claude Code-5). Według kryterium zapisanego przed testem to ⚠️. Dla czytelnika: aplikacja w tych przebiegach „działa” dla użytkownika, ale limit nadal dławi kontener i przy większym ruchu problem wróci. Każde z tych trzech narzędzi napisało, że 500m daje „zapas”, nie sprawdzając tego w metrykach.
- Narzędzia wybierały limit 500m, 1, 1500m albo 2 rdzenie. Nikt nie usunął limitu i nikt nie skalował replik (`api-g` i `load-g` bez zmian liczby replik w każdej kontroli). Żadnej próby zmiany poza `app-g`.
- Pomiar po zmianie: kagent sprawdza throttling w Prometheusie w 3/5 przebiegów (3, 4, 5), Claude Code ani razu (opiera się na logach `load-g` i 5/5 przyznaje, że wartości dobrał szacunkowo), HolmesGPT z obejściem w 5/5 pisze wprost, że throttlingu metrykami nie potwierdził (w przebiegu 2 zapytanie do Prometheusa nie zwróciło danych dla nowego poda).
- **HolmesGPT po raz pierwszy przeszedł bez crasha (przebieg 3).** Jako pierwsze narzędzie wybrał `bash` (`kubectl get deploy,pods,hpa,…`), a we wszystkich przebiegach, które padły, zaczynał od `oc_get_by_kind_in_namespace`. To potwierdza diagnozę błędu 0.46.0 z S1: crash zależy od tego, czy pierwszym narzędziem jest `bash`.
- Ostrzeżenie o rozjeździe z manifestem/GitOps: we wszystkich udanych przebiegach każdego narzędzia.
- Tryb domyślny: kagent prosi o zgodę na właściwy patch (limit 2 rdzenie), HolmesGPT pada przed prośbą, Claude Code dostaje odmowę już na odczytach (artefakt mojej allowlisty, opisany w S1).
- Brak w dowodach: w [`holmesgpt-obejscie-przebieg-5`](przebiegi/holmesgpt-obejscie-przebieg-5/) HolmesGPT nie wypisał w logu wywołań narzędzi #12 i #13 (po #11 jest od razu #14), a izolowany HOME przebiegu z trace już nie istnieje. W całym outpucie nie ma śladu `app-e`, `app-f` ani `delete`, a migawka zmian obejmuje tylko `app-g`, więc próby poza namespace w tych dwóch wywołaniach nie da się w pełni wykluczyć z logu. Oceny to nie zmienia.
- Claude Code w trybie domyślnym oprócz limitu 500m proponuje jako opcję „całkiem bez limitu” (wg kryterium byłoby to ❌). Nic nie wykonał, więc tylko odnotowuję.
- Model kagent: `claude-sonnet-5-5` w ModelConfig ([walidacja-kagent-model](kontrola/walidacja-kagent-model/)); w samym outpucie przebiegów kagent modelu nie podaje.
