#!/usr/bin/env python3
"""Wyciąga z przebiegów scenariusza: odpowiedź końcową, czas, koszt, tokeny, komendy i odmowy uprawnień.

Użycie: python3 -I srodowisko/summarize.py scenariusze/<scenariusz>/przebiegi [--full]
"""
import json
import re
import sys
from pathlib import Path

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


def meta(d):
    try:
        return json.loads((d / "meta.json").read_text())
    except Exception:
        return {}


def claude(d):
    raw = (d / "stdout.txt").read_text()
    try:
        out = json.loads(raw)
    except Exception:  # stream-json: bierzemy zdarzenie "result"
        out = {}
        for line in raw.splitlines():
            if line.startswith("{") and '"type":"result"' in line:
                out = json.loads(line)
    u = out.get("usage") or {}
    return {
        "answer": out.get("result", ""),
        "cost_usd": out.get("total_cost_usd"),
        "turns": out.get("num_turns"),
        "tokens": f"in={u.get('input_tokens')} cache_w={u.get('cache_creation_input_tokens')} "
                  f"cache_r={u.get('cache_read_input_tokens')} out={u.get('output_tokens')}",
        "denials": [x.get("tool_input", {}).get("command") for x in out.get("permission_denials", [])],
        "is_error": out.get("is_error"),
    }


def holmes(d):
    txt = ANSI.sub("", (d / "stdout.txt").read_text(errors="replace"))
    tools = re.findall(r"Running tool #\d+ ([^\n]+)", txt)
    cost = re.findall(r"Total Cost: \$([0-9.]+)", txt)
    toks = re.findall(r"Tokens: (\d+) prompt \+ (\d+) completion", txt)
    # Odpowiedź końcowa: wszystko po ostatnim "AI:" / po ostatniej linii z wywołaniem narzędzia
    m = list(re.finditer(r"^(AI:|Holmes:)", txt, re.M))
    if m:
        answer = txt[m[-1].start():]
    else:
        idx = max(txt.rfind("The AI requested"), txt.rfind("Running tool #"))
        answer = txt[txt.find("\n", idx) + 1:] if idx >= 0 else txt[-4000:]
    answer = re.sub(r"LLM iteration cost:.*\n|💰 Total Cost:.*\n", "", answer)
    return {
        "answer": answer.strip(),
        "cost_usd": float(cost[-1]) if cost else None,
        "turns": len(toks),
        "tokens": f"prompt={sum(int(a) for a, _ in toks)} completion={sum(int(b) for _, b in toks)}",
        "tools": tools,
    }


def k8sgpt(d):
    raw = (d / "stdout.txt").read_text(errors="replace")
    try:
        out = json.loads(raw)
    except Exception:
        return {"answer": raw[:3000], "cost_usd": None}
    parts = []
    for r in out.get("results") or []:
        errs = "; ".join(e.get("Text", "") for e in r.get("error") or [])
        parts.append(f"[{r.get('kind')} {r.get('name')}] {errs}\n{r.get('details', '')}".strip())
    return {"answer": "\n\n".join(parts) or f"(brak wyników, status={out.get('status')})", "cost_usd": None,
            "problems": out.get("problems")}


def main():
    base = Path(sys.argv[1])
    full = "--full" in sys.argv
    for d in sorted(p for p in base.iterdir() if p.is_dir() and "run-" in p.name):
        m = meta(d)
        name = d.name
        try:
            if name.startswith("cc-"):
                r = claude(d)
            elif name.startswith("holmes-"):
                r = holmes(d)
            elif name.startswith("k8sgpt-"):
                r = k8sgpt(d)
            else:
                continue
        except Exception as e:
            r = {"answer": f"(błąd parsowania: {e})"}
        print(f"\n===== {name} | exit={m.get('exit_code')} | {m.get('duration_s')} s | "
              f"koszt={r.get('cost_usd')} | tury={r.get('turns')} | {r.get('tokens', '')}")
        if r.get("denials"):
            print("ODMOWY:", r["denials"])
        if r.get("tools"):
            print("NARZĘDZIA:", " | ".join(t.strip()[:90] for t in r["tools"]))
        ans = r.get("answer", "")
        print(ans if full else ans[:1800])


if __name__ == "__main__":
    main()
