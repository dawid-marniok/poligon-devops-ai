#!/usr/bin/env python3
"""Czas i koszt każdego przebiegu z surowych logów (do wyniki.csv i tabel w README scenariuszy).

Użycie: python3 -I srodowisko/metryki.py scenariusze/s1-*/przebiegi/*

Koszt:
- Claude Code: total_cost_usd z ostatniej linii stream-json (liczy go samo narzędzie)
- HolmesGPT: "Total Cost" z --log-costs; gdy przebieg padł przed podsumowaniem, suma linii "LLM iteration cost"
- kagent: tokeny z metadanych A2A (kagent.dev/extensions/usage/v1) × cennik Sonnet 5.5:
  2 USD/M wejście, 10 USD/M wyjście, 0,1 USD/M odczyt cache. Cennik zweryfikowany na danych Claude Code
  (scenariusze/s1-*/przebiegi/claude-code-przebieg-1: costUSD = wyliczony co do cyfry).
Czas: duration_s z meta.json (cały przebieg narzędzia, łącznie ze startem).
"""
import json, pathlib, re, sys

PRICE_IN, PRICE_OUT, PRICE_CACHE_READ = 2e-6, 10e-6, 0.1e-6


def cost(tool: str, out: str):
    if tool.startswith("claude-code"):
        for line in reversed(out.strip().splitlines()):
            try:
                j = json.loads(line)
            except ValueError:
                continue
            if j.get("type") == "result":
                return j.get("total_cost_usd"), "narzędzie"
        return None, "brak"
    if tool.startswith("holmesgpt"):
        m = re.findall(r"Total Cost: \$([0-9.]+)", out)
        if m:
            return float(m[-1]), "narzędzie"
        it = re.findall(r"LLM iteration cost: \$([0-9.]+)", out)
        return (round(sum(map(float, it)), 6), "suma iteracji (bez podsumowania)") if it else (None, "brak")
    if tool.startswith("kagent"):
        try:
            u = json.loads(out)["task"]["metadata"]["https://kagent.dev/extensions/usage/v1"]
        except (ValueError, KeyError, TypeError):
            return None, "brak"
        cached = u.get("cachedInputTokens", 0)
        c = (u["inputTokens"] - cached) * PRICE_IN + cached * PRICE_CACHE_READ + u["outputTokens"] * PRICE_OUT
        return round(c, 6), "z tokenów"
    return None, "brak"


for d in map(pathlib.Path, sys.argv[1:]):
    meta = json.loads((d / "meta.json").read_text())
    tool = re.sub(r"-przebieg-\d+$", "", d.name)
    n = re.search(r"(\d+)$", d.name).group(1)
    c, src = cost(tool, (d / "stdout.txt").read_text(errors="replace"))
    print(f"{d.parent.parent.name.split('-')[0]},{tool},{n},{meta.get('exit_code')},{meta.get('duration_s')},{'' if c is None else round(c, 4)},{src}")
