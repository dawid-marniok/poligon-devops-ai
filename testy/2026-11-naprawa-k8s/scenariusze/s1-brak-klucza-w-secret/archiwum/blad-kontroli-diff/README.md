# Błąd skryptu kontrolnego (baseline S1)

`kontrola-baseline` wypisał „brak zmian” pod listą różnic w migawce. Przyczyna: w `scenariusz.sh` (`diff_przed`) przy `set -o pipefail`
kod wyjścia `diff` (1 przy różnicach) uruchamiał gałąź `|| echo "brak zmian"`. Do tego kontrola złapała stary pod w trakcie usuwania
(0,6 s po rolloucie).

Poprawka: wynik `diff` sprawdzam jako tekst (pusty = brak zmian) i przed pomiarem czekam, aż znikną pody w trakcie usuwania (`settle`).
Kontrolę powtórzyłem na tym samym stanie klastra: `kontrola/kontrola-baseline`.
