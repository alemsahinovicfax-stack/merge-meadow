"""FPS benchmark prototipa Shop › Seasons — živo (bez ?t=), headless Edge preko kita, CPU throttling.

  python design/ui-redesign/shop-seasons/tools/bench.py --out bench/before.json            # sve scene, 4× i 6×, 3 puta
  python design/ui-redesign/shop-seasons/tools/bench.py --only scroll --runs 1 --out x.json
  python design/ui-redesign/shop-seasons/tools/bench.py --compare bench/before.json bench/after.json
  python design/ui-redesign/shop-seasons/tools/bench.py --ab out/before/index.html --out-a bench/ab_before.json --out bench/after.json
      (A/B naizmjenično: isti run stare pa nove stranice, da opterećenje mašine pogodi obje jednako)

Svaka scena: novi prozor (kit v1), viewport 405×900 uz DPR 2,667 (1080×2400), Emulation.setCPUThrottlingRate,
zagrijavanje, pa --sec sekundi rAF delti. Izlaz po sceni i brzini: prosjek, p95, p99, frejmovi > 16,7 ms
i > 33,3 ms, plus Performance.getMetrics po frejmu (skripta, stil, layout, svi zadaci glavne niti) i DOM čvorovi.
Napomena: headless Edge crta softverski — brojevi služe za A/B (prije/poslije), ne kao FPS telefona.
"""
from __future__ import annotations

import argparse
import json
import statistics
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE.parent / "kit"))
import cdp  # noqa: E402

PAGE = HERE / "index.html"
# ime, state, dodatni query, zagrijavanje (s)
SCENES = [
    ("list_idle_mid", "bench-list-mid", "", 1.5),
    ("list_idle_end", "bench-list-end", "", 1.5),
    ("list_scroll", "bench-scroll", "", 1.0),
    ("sheet_open_close", "bench-sheet", "", 0.2),
    ("meadow_pip", "bench-meadow", "", 2.5),
    ("tier_stage", "bench-tier", "", 2.5),
    ("rm_list_idle", "bench-list-mid", "rm=1", 1.5),
    ("rm_meadow_pip", "bench-meadow", "rm=1", 2.5),
]
COLLECT = """(() => {
  const d = []; let last = 0, on = true;
  window.__bench = { d, stop() { on = false; } };
  const f = (ts) => { if (!on) return; if (last) d.push(ts - last); last = ts; requestAnimationFrame(f); };
  requestAnimationFrame(f);
  return true;
})()"""
METRICS = ("ScriptDuration", "RecalcStyleDuration", "LayoutDuration", "TaskDuration")


def pct(a: list[float], p: float) -> float:
    if not a:
        return 0.0
    s = sorted(a)
    return s[min(len(s) - 1, int(round(p / 100 * (len(s) - 1))))]


def metrics(tab: cdp.Tab) -> dict:
    r = tab.call("Performance.getMetrics")
    return {m["name"]: m["value"] for m in r["metrics"]}


def run_one(port: int, state: str, q: str, warm: float, sec: float, rate: float, page: Path = PAGE, css: str = "") -> dict:
    tab = cdp.Tab(port)
    try:
        tab.viewport(405, 900, 1080 / 405)
        tab.call("Emulation.setCPUThrottlingRate", {"rate": rate})
        tab.call("Performance.enable")
        url = f"{page.as_uri()}?state={state}&ratio=20x9&bare=1" + ("&" + q if q else "&rm=0")
        tab.open(url, timeout=120)
        if css:  # samo za dijagnozu: CSS ubačen poslije učitavanja (npr. bez transform na slojevima)
            tab.eval(f"(() => {{ const s = document.createElement('style'); s.textContent = {json.dumps(css)}; document.head.appendChild(s); return 1; }})()", await_promise=False)
        time.sleep(warm)
        m0 = metrics(tab)
        tab.eval(COLLECT, await_promise=False)
        time.sleep(sec)
        d = tab.eval("(window.__bench.stop(), window.__bench.d)", await_promise=False)
        m1 = metrics(tab)
        err = tab.eval("window.__mmError || null", await_promise=False)
    finally:
        tab.close()
    n = max(1, len(d))
    per = {k: (m1.get(k, 0) - m0.get(k, 0)) * 1000 / n for k in METRICS}
    return {
        "frames": len(d), "avg": sum(d) / n, "p95": pct(d, 95), "p99": pct(d, 99),
        "over16": sum(1 for x in d if x > 16.7), "over33": sum(1 for x in d if x > 33.4),
        "script": per["ScriptDuration"], "style": per["RecalcStyleDuration"], "layout": per["LayoutDuration"],
        "task": per["TaskDuration"], "nodes": int(m1.get("Nodes", 0)), "error": err,
    }


def summary(runs: list[dict]) -> dict:
    keys = ("avg", "p95", "p99", "over16", "over33", "script", "style", "layout", "task", "nodes", "frames")
    # medijan ponavljanja: druge sesije dijele mašinu, jedno ponavljanje zna biti izuzetak
    out = {k: statistics.median(r[k] for r in runs) for k in keys}
    out["avg_sd"] = statistics.pstdev([r["avg"] for r in runs]) if len(runs) > 1 else 0.0
    out["fps"] = 1000 / out["avg"] if out["avg"] else 0
    return out


def table(res: dict) -> str:
    rows = ["| Scena | CPU | FPS | prosjek ms | p95 | p99 | > 16,7 ms (od frejmova) | skripta / stil / layout / zadaci ms po frejmu | DOM |",
            "|---|---|---|---|---|---|---|---|---|"]
    for name, by_rate in res["scenes"].items():
        for rate, s in by_rate.items():
            m = summary(s["runs"])
            rows.append(f"| {name} | {rate}× | {m['fps']:.0f} | {m['avg']:.1f} ± {m['avg_sd']:.1f} | {m['p95']:.1f} | {m['p99']:.1f} | "
                        f"{m['over16']:.0f} / {m['frames']:.0f} | {m['script']:.1f} / {m['style']:.1f} / {m['layout']:.1f} / {m['task']:.1f} | {m['nodes']:.0f} |")
    return "\n".join(rows)


def compare(a: dict, b: dict) -> str:
    rows = ["| Scena | CPU | FPS prije → poslije | p95 ms | p99 ms | > 16,7 ms (udio) | zadaci ms/frejm | DOM |",
            "|---|---|---|---|---|---|---|---|"]
    for name, by_rate in a["scenes"].items():
        for rate, s in by_rate.items():
            if name not in b["scenes"] or rate not in b["scenes"][name]:
                continue
            x, y = summary(s["runs"]), summary(b["scenes"][name][rate]["runs"])
            sh = lambda m: 100 * m["over16"] / max(1, m["frames"])  # noqa: E731
            rows.append(f"| {name} | {rate}× | {x['fps']:.0f} → **{y['fps']:.0f}** | {x['p95']:.1f} → {y['p95']:.1f} | "
                        f"{x['p99']:.1f} → {y['p99']:.1f} | {sh(x):.0f} % → {sh(y):.0f} % | {x['task']:.1f} → {y['task']:.1f} | "
                        f"{x['nodes']:.0f} → {y['nodes']:.0f} |")
    return "\n".join(rows)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--rates", default="4,6")
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--sec", type=float, default=6.0)
    ap.add_argument("--only")
    ap.add_argument("--out")
    ap.add_argument("--compare", nargs=2)
    ap.add_argument("--css", default="", help="dijagnoza: dodatni CSS")
    ap.add_argument("--page", help="druga kopija stranice (npr. out/before/index.html za A/B)")
    ap.add_argument("--ab", help="stranica A (npr. out/before/index.html): naizmjenično A pa ova stranica")
    ap.add_argument("--out-a", help="izlaz za stranicu A u --ab modu")
    ap.add_argument("--css-a", default=None, help="dijagnoza: CSS samo za stranicu A u --ab modu")
    a = ap.parse_args()
    if a.compare:
        x, y = (json.loads(Path(p).read_text(encoding="utf-8")) for p in a.compare)
        print(compare(x, y))
        return 0
    rates = [float(r) for r in a.rates.split(",")]
    page = (HERE / a.page).resolve() if a.page else PAGE
    pages = [("B", page)]
    if a.ab:
        pages = [("A", (HERE / a.ab).resolve()), ("B", page)]
    head = lambda pg: {"page": str(pg.relative_to(HERE)), "when": time.strftime("%Y-%m-%d %H:%M"), "viewport": "405x900 @2.667", "sec": a.sec, "runs": a.runs, "scenes": {}}
    out = {k: head(pg) for k, pg in pages}
    res = out["B"]
    cdp.acquire()
    try:
        port = cdp.browser_port(start=True)
        for name, state, q, warm in SCENES:
            if a.only and a.only not in name:
                continue
            for rate in rates:
                runs = {k: [] for k, _ in pages}
                for i in range(a.runs):
                    for k, pg in pages:
                        for attempt in range(3):
                            try:
                                runs[k].append(run_one(port, state, q, warm, a.sec, rate, pg, a.css_a if (k == "A" and a.css_a is not None) else a.css))
                                break
                            except Exception as e:  # noqa: BLE001
                                print(f"  ! {k} {name} {rate}× run {i + 1}: {e} — ponavljam", flush=True)
                                time.sleep(2)
                                port = cdp.browser_port(start=True)
                        r = runs[k][-1]
                        print(f"  {k} {name:18s} {rate:.0f}× #{i + 1}: {1000 / r['avg']:5.1f} fps  p95 {r['p95']:5.1f}  p99 {r['p99']:5.1f}  "
                              f">16.7 {r['over16']:3d}/{r['frames']:3d}  task {r['task']:5.1f} ms  nodes {r['nodes']}", flush=True)
                for k, _ in pages:
                    out[k]["scenes"].setdefault(name, {})[f"{rate:.0f}"] = {"runs": runs[k], "summary": summary(runs[k])}
    finally:
        cdp.release()
    for k, dest in (("B", a.out), ("A", a.out_a)):
        if dest and k in out:
            f = Path(dest) if Path(dest).is_absolute() else HERE / dest
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text(json.dumps(out[k], indent=1), encoding="utf-8")
    if a.ab:
        print(compare(out["A"], out["B"]))
    else:
        print(table(res))
    return 0


if __name__ == "__main__":
    sys.exit(main())
