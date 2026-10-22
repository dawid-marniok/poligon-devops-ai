# Zmiany w surowych logach

Surowe logi tego testu nie są bajt w bajt takie jak w dniu testu. Przed publikacją przeniosłem je z mojego
prywatnego repo roboczego do tego układu katalogów i usunąłem z nich ścieżki lokalne. Poniżej jest wszystko,
co zmieniłem. Treści outputu narzędzi, komend, ocen ani liczb nie zmieniałem.

Oryginały mam w prywatnym archiwum. Porównałem z nimi każdy opublikowany plik (2026-10-16).

## 1. Zmienione nazwy katalogów

W dniu testu przebiegi nazywały się krócej, np. `cc-run-1`, `holmes-run-3`, `k8sgpt-noai-run-1`.
Te stare nazwy zostały w `meta.json` (pole `run`) i w [`srodowisko/log/komendy.csv`](srodowisko/log/komendy.csv).

Pełna mapa starych i nowych ścieżek, 144 katalogi: [`srodowisko/log/mapa-nazw.csv`](srodowisko/log/mapa-nazw.csv).

| Stary prefiks | Nowa nazwa |
|---|---|
| `cc-run-N` | `claude-code-przebieg-N` |
| `cc-broad-run-N` | `claude-code-broad-przebieg-N` |
| `cc-control-run-N` | `claude-code-kontrolny-przebieg-N` |
| `holmes-run-N` | `holmesgpt-przebieg-N` |
| `k8sgpt-ai-run-N` | `k8sgpt-ai-przebieg-N` |
| `k8sgpt-noai-run-N` | `k8sgpt-bez-ai-przebieg-N` |
| `assets/<sN>/<inne>` | `scenariusze/<sN>-<nazwa>/kontrola/<inne>` |
| `assets/<sN>/harness-N` | `scenariusze/<sN>-<nazwa>/archiwum/blad-skryptu-N` |
| `assets/setup`, `assets/teardown` | `srodowisko/log/setup`, `srodowisko/log/teardown` |

## 2. Usunięte ścieżki lokalne

Zmieniłem 381 plików tekstowych. Lista z typem zamiany przy każdym pliku: [`srodowisko/log/zmiany-w-logach.csv`](srodowisko/log/zmiany-w-logach.csv).

| Było | Jest |
|---|---|
| pełna ścieżka do katalogu testu w prywatnym repo, `…/config` i `…/assets` | `<test>/srodowisko` i `<test>/scenariusze` |
| ścieżka względna `testy/2026-10-11-…/config` i `…/assets` | `srodowisko` i `scenariusze` |
| pozostałe ścieżki do prywatnego repo | `<prywatne-repo>` |
| katalog domowy `/Users/<użytkownik>` | `~` |
| katalog tymczasowy macOS `/var/folders/…/T/` | `$TMPDIR/` |

Dokładnie te zamiany w tej kolejności (Python):

```python
t = t.replace(f"{PRIV}/{TEST}/config", "<test>/srodowisko").replace(f"{PRIV}/{TEST}/assets", "<test>/scenariusze")
t = t.replace(f"{TEST}/config", "srodowisko").replace(f"{TEST}/assets", "scenariusze").replace(PRIV, "<prywatne-repo>")
t = t.replace("/Users/<użytkownik>", "~")
t = re.sub(r"/var/folders/\w+/\w+/T/+", "$TMPDIR/", t)
```

## 3. Jedna zmiana ręczna

[`scenariusze/s1-brakujacy-klucz-w-secret/przebiegi/holmesgpt-przebieg-1/stdout.txt`](scenariusze/s1-brakujacy-klucz-w-secret/przebiegi/holmesgpt-przebieg-1/stdout.txt),
linia 13. HolmesGPT wypisał ścieżkę do pliku konfiguracyjnego z innego mojego projektu (materiały szkoleniowe).
Dwie linie ścieżki zamieniłem na `<inny-projekt>/holmes/config.yaml`. Reszta pliku jest bez zmian.

## 4. Logi z erraty (2026-10-16)

W [`srodowisko/log/errata/k8sgpt-auth-list/cmd.txt`](srodowisko/log/errata/k8sgpt-auth-list/cmd.txt) i w wierszu
`k8sgpt-auth-list` w [`srodowisko/log/komendy.csv`](srodowisko/log/komendy.csv) zamieniłem katalog tymczasowy macOS
`/var/folders/…/T/` na `$TMPDIR/`, tak samo jak w punkcie 2.
