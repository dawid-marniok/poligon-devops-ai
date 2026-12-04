# Główny wariant HolmesGPT na prawdziwym ~/.holmes, powtórzony

5 przebiegów `holmesgpt` (tryb autonomiczny) uruchomionych na wcześniejszej wersji `srodowisko/run-tool.sh`: Holmes korzystał
z prawdziwego `~/.holmes` (ciepły cache po poprzednim uruchomieniu z tym samym configiem), a nie z izolowanego HOME.
Wszystkie 5 padło z `AttributeError: 'dict' object has no attribute 'builtin_allowlist'` przed jakąkolwiek zmianą.

Powód powtórki (2026-11-15): wariant z obejściem szedł już na izolowanym HOME,
więc oba warianty różniły się dwiema rzeczami (HOME i flaga `--refresh-toolsets`), a nie jedną. Powtórka na obecnym
skrypcie: izolowany HOME z ciepłym cache dla `holmes/config-auto.yaml`, ta sama komenda co wcześniej.
