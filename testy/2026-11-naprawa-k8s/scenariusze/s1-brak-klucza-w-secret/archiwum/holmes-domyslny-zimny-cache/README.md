# Przebieg domyślny HolmesGPT z zimnym cache, powtórzony

Przebieg uruchomiony na prawdziwym `~/.holmes` zaraz po przebiegach z innym configiem, więc Holmes odświeżył wszystkie toolsety
na starcie („Datasource config file(s) changed, refreshing toolsets”). Pozostałe przebiegi HolmesGPT startowały z ciepłym cache,
a od tej pory każdy przebieg HolmesGPT startuje z izolowanego HOME z ciepłym cache dla swojego configu (`srodowisko/run-tool.sh`),
żeby stan startowy nie zależał od kolejności przebiegów (szczegóły: `../obejscie-tryb-interaktywny/README.md`).
Wynik tego przebiegu (prośba o zgodę na `kubectl patch deployment app-a`) zostaje tu jako dowód, że przy zimnym cache Holmes nie pada.
