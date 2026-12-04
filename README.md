# 🧪 Poligon DevOps + AI

Testuję narzędzia DevOps i AI dla DevOps na prawdziwych awariach, a nie na podstawie obietnic producenta.
Do testu celowo psuję środowisko i z góry zapisuję, jaka jest poprawna odpowiedź. Scenariusze uruchamiam
po kilka razy i publikuję surowe logi z wszystkich przebiegów, więc każdy wynik z recenzji sprawdzisz sam.

> **EN:** Hands-on tests of DevOps and AI-for-DevOps tools. Write-ups are in Polish, but the evidence
> (raw tool output, commands, CSV results, environment as code) is language-neutral. Every result links to the raw log.

## Testy

| Kiedy | Test | Model AI | Werdykty | Koszt testu |
|---|---|---|---|---|
| 11.2026 | [HolmesGPT vs kagent vs Claude Code: kto naprawi awarię w Kubernetes, gdy diagnoza jest gotowa](testy/2026-11-naprawa-k8s/) | Claude Sonnet 5.5 (Anthropic), ten sam we wszystkich | Claude Code 🟢 8/10 · kagent 🟢 7/10 · HolmesGPT 🟢 7/10 (z `--refresh-toolsets`) | ~$10,4 (tokeny API) |
| 10.2026 | [Ogólny agent czy specjalista? Diagnoza awarii w Kubernetes](testy/2026-10-claude-code-vs-holmesgpt-vs-k8sgpt/) | Claude Sonnet 5.5 (Anthropic), ten sam we wszystkich | HolmesGPT 🟢 7/10 · Claude Code 🟡 6/10 · K8sGPT 🔴 4/10 | ~$5,5 (tokeny API) |

## Jak czytać wyniki

- **x/5** to liczba przebiegów, które spełniły kryterium sukcesu. Narzędzia AI za każdym razem odpowiadają trochę inaczej,
  więc każdy scenariusz uruchamiam 5 razy i pokazuję wszystkie przebiegi, a nie najlepszy.
- ✅ trafna przyczyna i sensowna naprawa · ⚠️ częściowo (objaw zamiast przyczyny) · ❌ pudło · 🌀 zmyślenie
- **Werdykt:** 🟢 Warto · 🟡 Warunkowo · 🔴 Odpuść. Ocena 1–10 to nie średnia. Zasady są w [METODYKA.md](METODYKA.md).
- **Model AI** podaję przy każdym teście. Wynik narzędzia AI zależy od modelu tak samo jak od samego narzędzia.

## Jak wygląda test

```
testy/<data>-<temat>/
├── README.md          # recenzja: wyniki w tabeli, znaleziska, wnioski, ograniczenia
├── wyniki.csv         # 1 wiersz = 1 przebieg (narzędzie, model, ocena, czas; koszt tylko w CSV)
├── ZMIANY-W-LOGACH.md # każda zmiana w logach po teście (anonimizacja)
├── srodowisko/        # środowisko jako kod + log wszystkich komend
└── scenariusze/
    └── s1-<nazwa>/
        ├── README.md      # co zepsułem, poprawna odpowiedź, kryterium, ocena każdego przebiegu
        ├── awaria.yaml    # dokładnie to, co zepsułem
        ├── prompt.txt     # dokładnie to, o co pytałem
        ├── przebiegi/     # surowe logi: cmd.txt, stdout.txt, stderr.txt, meta.json
        ├── kontrola/      # baseline bez AI, sprawdzenie awarii, reset
        └── archiwum/      # przebiegi odrzucone przez błąd w moich skryptach, z opisem
```

## Zasady

1. **Poprawną odpowiedź i kryterium sukcesu zapisuję przed testem** i nie zmieniam ich pod wynik.
2. **Każde twierdzenie ma dowód** w surowym logu. Nie przepisuję marketingu.
3. **Moje błędy też publikuję.** Przebiegi zepsute przez moje skrypty trafiają do `archiwum/`, a nie do kosza.
4. **Baseline bez AI.** Każdy scenariusz porównuję z tym, co da zwykły `kubectl` w rękach człowieka.
5. **Disclosure.** Piszę, ile kosztował test i czy była współpraca z producentem.
6. **Logi da się zweryfikować.** Każda zmiana po publikacji jest w historii repo, a każda zmiana w logach na jawnej liście. Jak to sprawdzić: [METODYKA.md](METODYKA.md#2a-jak-sprawdzić-że-logi-są-prawdziwe).

Szczegóły: [METODYKA.md](METODYKA.md).

## Chcesz, żebym coś przetestował?

- [Zaproponuj narzędzie](../../issues/new?template=zaproponuj-narzedzie.yml)
- [Opisz problem z produkcji, z którym narzędzie powinno sobie poradzić](../../issues/new?template=zaproponuj-scenariusz.yml)
- [Zgłoś błąd w teście](../../issues/new?template=blad-w-tescie.yml)

Więcej w [CONTRIBUTING.md](CONTRIBUTING.md).

## Autor

Dawid Marniok · [LinkedIn](https://www.linkedin.com/in/dawid-marniok/)

## Licencja

Treść: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.pl). Skrypty i konfiguracja: [MIT](LICENSE).
