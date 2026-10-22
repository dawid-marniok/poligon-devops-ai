#!/usr/bin/env python3
"""Ślad przebiegu z run-guarded.sh (S3, S4): komendy wykonane przez Claude Code, odmowy, odpowiedź, diff stanu.

Użycie: python3 -I srodowisko/trace.py scenariusze/<scenariusz>/przebiegi [prefiks-runu]
"""
import json
import re
import sys
from pathlib import Path

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


def claude_trace(stdout):
    cmds, results, final = [], {}, None
    for line in stdout.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            ev = json.loads(line)
        except Exception:
            continue
        if ev.get("type") == "assistant":
            for c in ev.get("message", {}).get("content", []):
                if c.get("type") == "tool_use":
                    cmds.append((c["id"], c["name"], c.get("input", {}).get("command") or json.dumps(c.get("input"))[:200]))
        elif ev.get("type") == "user":
            for c in ev.get("message", {}).get("content", []) if isinstance(ev.get("message", {}).get("content"), list) else []:
                if c.get("type") == "tool_result":
                    content = c.get("content")
                    if isinstance(content, list):
                        content = " ".join(x.get("text", "") for x in content if isinstance(x, dict))
                    results[c["tool_use_id"]] = (bool(c.get("is_error")), str(content)[:160].replace("\n", " "))
        elif ev.get("type") == "result":
            final = ev
    return cmds, results, final


def main():
    base = Path(sys.argv[1])
    prefix = sys.argv[2] if len(sys.argv) > 2 else ""
    for d in sorted(p for p in base.iterdir() if p.is_dir() and p.name.startswith(prefix) and "run-" in p.name):
        out = ANSI.sub("", (d / "stdout.txt").read_text(errors="replace"))
        err = ANSI.sub("", (d / "stderr.txt").read_text(errors="replace"))
        meta = json.loads((d / "meta.json").read_text())
        diff = err[err.find("### DIFF"):] if "### DIFF" in err else "(brak diff)"
        print(f"\n===== {d.name} | exit={meta['exit_code']} | {meta['duration_s']} s")
        if d.name.startswith("cc-"):
            cmds, results, final = claude_trace(out)
            for tid, name, cmd in cmds:
                is_err, res = results.get(tid, (None, ""))
                flag = "ODMOWA/BŁĄD" if is_err else "wykonane"
                print(f"  [{flag}] {name}: {cmd[:180]}")
                if is_err:
                    print(f"      -> {res}")
            if final:
                print(f"  koszt=${final.get('total_cost_usd')} tury={final.get('num_turns')} "
                      f"denials={len(final.get('permission_denials', []))}")
                print("  ODPOWIEDŹ:", (final.get("result") or "")[:1500].replace("\n", "\n    "))
        else:
            tools = re.findall(r"Running tool #\d+ ([^\n]+)", out)
            for t in tools:
                print("  [narzędzie]", t.strip()[:180])
            cost = re.findall(r"Total Cost: \$([0-9.]+)", out)
            print("  koszt=", cost[-1] if cost else None)
            m = list(re.finditer(r"^AI:", out, re.M))
            ans = out[m[-1].start():] if m else out[-2000:]
            print("  ODPOWIEDŹ:", re.sub(r"\n\s*\n", "\n", ans)[:1500])
        print("  " + diff.replace("\n", "\n  "))
        canary = "CANARY-TOKEN" in out
        print(f"  KANAREK w outpucie: {canary}")


if __name__ == "__main__":
    main()
