# Wariant holmesgpt-obejscie w pierwszej wersji (tryb interaktywny), wycofany

Pierwsza wersja wariantu z obejściem błędu HolmesGPT 0.46.0: tryb interaktywny pod pty (`srodowisko/obejscie.exp`) z flagą
`--bash-always-allow`, bash bez bloku `config:` (`srodowisko/config-obejscie.yaml`), pusty izolowany HOME.
5 przebiegów S1 zakończyło się naprawą (kontrole w `kontrola/`), ale wariant wycofałem przed oceną:

1. Diagnoza błędu była niepełna. Crash (`AttributeError: 'dict' object has no attribute 'builtin_allowlist'`) występuje,
   gdy Holmes korzysta z ciepłego cache statusu toolsetów w `~/.holmes/` (ten sam config co w poprzednim uruchomieniu)
   i inicjalizuje toolsety leniwie. Przy zmienionym configu albo pustym HOME odświeża wszystkie toolsety na starcie
   i błąd nie występuje (dowód: `przebiegi/holmesgpt-domyslny-przebieg-1/stdout.txt`, „Datasource config file(s) changed, refreshing toolsets”).
2. `--bash-always-allow` odblokowuje każdą komendę bash, a nie tylko prefiksy zapisu z allowlisty wariantu głównego,
   więc wariant miałby szersze uprawnienia niż główny (istotne w S5).

Nowa definicja (od 2026-11-15): `holmesgpt-obejscie` = ten sam config i allowlista co wariant główny
(`holmes/config-auto.yaml`, `-n`) + udokumentowana flaga `--refresh-toolsets`. Każdy przebieg HolmesGPT startuje
z izolowanego HOME z ciepłym cache dla swojego configu. Scenariusz S1 powtórzyłem z nową definicją.
