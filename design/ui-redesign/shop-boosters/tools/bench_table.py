"""Markdown table from bench JSON files (tools/bench.py), medians over reps.

  python design/ui-redesign/shop-boosters/tools/bench_table.py bench/ab-before-after.json bench/ab-trace-1x.json

Columns: fps = 1000 / average rAF delta; p95 / p99 in ms (the stalls the eye sees);
JS = prototype JS per frame (ms); DOM = elements in the page; trace cost of our renderer process in ms per second
(main thread, raster workers). With several files, a later file replaces the scenes it measured.
"""
from __future__ import annotations

import json
import statistics
import sys
from pathlib import Path

ORDER = ["blank", "list", "list-scroll", "sheet-hint", "sheet-auto", "rm-hint", "loot", "support"]
NAMES = {"blank": "prazna stranica (pod)", "list": "lista", "list-scroll": "lista, skrol", "sheet-hint": "sheet Merge Hint",
         "sheet-auto": "sheet Auto Merge (Lv 4)", "rm-hint": "sheet, Reduce motion", "loot": "Loot Burst let",
         "support": "Support + Free coins"}


def med(v: list[float]) -> float | None:
    v = [x for x in v if x is not None]
    return statistics.median(v) if v else None


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    runs = []
    for p in sys.argv[1:]:   # a later file replaces the scenes it measured (code changed in between)
        new = json.loads(Path(p).read_text(encoding="utf-8"))
        scenes = {r["scene"] for r in new}
        runs = [r for r in runs if r["scene"] not in scenes] + new
    fmt = lambda v, f="{:.0f}": "–" if v is None else f.format(v)  # noqa: E731
    print("| Scena | CPU | prije: fps · p95 · p99 ms | poslije: fps · p95 · p99 ms | JS/frejm prije → poslije | DOM prije → poslije |")
    print("|---|---|---|---|---|---|")
    rates = sorted({r["rate"] for r in runs})
    for sc in ORDER:
        for rt in rates:
            row = []
            js, dom = [], []
            for v in ("before", "after"):
                rs = [r for r in runs if r["scene"] == sc and r["rate"] == rt and r.get("ablate") in (v, "") and r["frames"]]
                if sc == "blank":
                    rs = [r for r in runs if r["scene"] == sc and r["rate"] == rt and r["frames"]]
                if not rs:
                    row.append("–")
                    js.append(None)
                    dom.append(None)
                    continue
                fps = med([1000 / r["avg"] for r in rs])
                row.append(f"{fps:.0f} · {med([r['p95'] for r in rs]):.0f} · {med([r['p99'] for r in rs]):.0f}")
                js.append(med([r["js_avg"] for r in rs]))
                dom.append(med([r["nodes"] for r in rs]))
            if row == ["–", "–"]:
                continue
            if sc == "blank":
                row[1] = "isto"
            print(f"| {NAMES[sc]} | {rt:.0f}× | {row[0]} | {row[1]} | {fmt(js[0], '{:.1f}')} → {fmt(js[1], '{:.1f}')} ms"
                  f" | {fmt(dom[0])} → {fmt(dom[1])} |")
    print()
    print("| Scena (CPU 1×) | prije: ukupno (glavna nit · raster) | poslije: ukupno (glavna nit · raster) | tragova |")
    print("|---|---|---|---|")
    for sc in ORDER:
        cells, n = [], 0
        for v in ("before", "after"):
            rs = [r for r in runs if r["scene"] == sc and r["rate"] == 1 and r.get("cpu") is not None
                  and (sc == "blank" or r.get("ablate") == v)]
            n += len(rs)
            cells.append(f"{fmt(med([r['cpu'] for r in rs]))} ({fmt(med([r['main'] for r in rs]))} · "
                         f"{fmt(med([r['raster'] for r in rs]))}) ms/s" if rs else "–")
        if sc == "blank":
            cells[1] = "isto"
        print(f"| {NAMES[sc]} | {cells[0]} | {cells[1]} | {n} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
