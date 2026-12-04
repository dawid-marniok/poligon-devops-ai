# Przebieg domyślny HolmesGPT z nieaktualnym cache, powtórzony

Błąd harnessu: po rozgrzaniu szablonu cache (`srodowisko/.holmes-cache/config-domyslny`) zmieniłem komentarz w
`srodowisko/holmes/config-domyslny.yaml`. Hash configu przestał się zgadzać z `config_hashes` w szablonie, więc Holmes
odświeżył toolsety na starcie („Refreshing available datasources”) zamiast użyć ciepłego cache, jak każdy inny przebieg HolmesGPT.
Dlatego tu nie padł i poprosił o zgodę na `kubectl patch deployment app-b`.

Poprawka: `run-tool.sh` przebudowuje szablon, gdy config jest nowszy niż szablon. Przebieg powtórzony z ciepłym cache.
