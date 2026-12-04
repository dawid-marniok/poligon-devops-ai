# Wycena

Zatwierdzona 2026-11-15, przed pierwszym płatnym wywołaniem.

Infrastruktura: lokalnie (kind), 0 zł.

Tokeny Anthropic API, model `claude-sonnet-5-5`, wszystkie trzy narzędzia:

| Pozycja | Założenie | Koszt |
|---|---|---|
| 90 przebiegów (5 scenariuszy × 3 narzędzia × 6) | ~0,25 USD/przebieg (test diagnozy: 0,04–0,06 USD średnio, naprawa ma więcej tur) | ~22 USD |
| Próby setupu, przebiegi do archiwum | ~15% | ~3 USD |
| Zapas 30% | | ~8 USD |
| **Razem** | | **~33 USD** |
| **Najgorszy przypadek** | 0,50 USD/przebieg | ~65 USD |

Próg ponownej zgody: ~41 USD (wycena + 25%).

## Koszt rzeczywisty

| Pozycja | Koszt |
|---|---|
| 115 przebiegów z [`wyniki.csv`](../wyniki.csv) | $9,03 |
| Przebiegi w `archiwum/` i próby setupu (HolmesGPT i Claude Code, z logów) | ~$1,39 |
| Próby setupu kagent | nie raportuje kosztu, nie doliczone |
| **Razem** | **~$10,4** (wycena: ~$33) |
