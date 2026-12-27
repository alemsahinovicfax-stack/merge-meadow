"""Journal mockup · FPS benchmark (headless Edge iz kita, CPU throttling).

  python design/ui-redesign/journal/bench_journal.py --tag before
  python design/ui-redesign/journal/bench_journal.py --tag after --rates 4,6 --reps 3 --only album_idle,turn
  python design/ui-redesign/journal/bench_journal.py --pair _bv_before,journal --reps 3 --tag pair_before_after
  python design/ui-redesign/journal/bench_journal.py --report-pair pair_before_after

Upareno (--pair): dvije verzije prototipa u folderima pored journal/ (svaki sa svojim index.html, journal.js,
journal.css, data.js, shots.js i art/) mjere se naizmjenično (A,B pa B,A …), pa opterećenje mašine pogodi obje
jednako. Na ovom laptopu je to jedini pošten A/B: raster ide bez GPU-a, a CPU je često 100 % zauzet.
Živi sat: URL bez `t` (kit sa `t` zamrzne sat i animacije stoje).

Za svaku scenu i svaki throttle: stranica se otvori svježa (viewport 405×900, DPR 2,667), 1 s mira,
pa se mjeri `dur` sekundi dok scena radi svoje (JS ispod). Iz rAF delta: prosjek, p95, p99 i broj
propuštenih frejmova (delta > 16,7 ms + 1 ms tolerancije za vsync šum). Uz to CDP Performance:
zauzetost glavne niti (TaskDuration / zid) — manje šumi od rAF delta, pa je to glavni A/B broj.
Rezultat: bench/<tag>.json i tabela na izlazu.
"""
from __future__ import annotations

import argparse
import json
import statistics
import sys
import time
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

HERE = Path(__file__).resolve().parent
KIT = HERE.parent / "kit"
sys.path.insert(0, str(KIT))
import cdp  # noqa: E402
import render  # noqa: E402

PAGE = HERE / "index.html"
MISS_MS = 16.7 + 1.0

# Scena: (state, query, rm, trajanje s, JS koji pokreće scenu; `at(s, fn)` = setTimeout u sekundama)
SCENES: dict[str, tuple[str, str, bool, float, str]] = {
    "floor": ("", "", False, 4.0, ""),  # prazna stranica: koliko sam throttling kvari rAF na ovoj mašini
    "album_idle": ("album", "preset=mid&page=country_bloom", False, 4.0, ""),
    "album_scroll": ("album", "preset=mid&page=country_bloom", False, 4.0,
                     "scrollLoop(() => JR.sheet, 4.0);"),
    "turn": ("album", "preset=mid&page=country_bloom", False, 4.5,
             "at(0.2, () => JR.turnBy(1)); at(1.4, () => JR.turnBy(1)); at(2.6, () => JR.turnBy(-1)); at(3.8, () => JR.turnBy(-1));"),
    "season_jump": ("album", "preset=mid&page=country_bloom", False, 4.0,
                    "at(0.2, () => JR.turnTo('moonlit_warren')); at(1.6, () => JR.turnTo('frost_orchard')); at(3.0, () => JR.turnTo('coral_tide'));"),
    "tabs_filters": ("album", "preset=mid&page=country_bloom", False, 4.5,
                     "at(0.2, () => JR.setTab('seasons')); at(1.0, () => JR.setTab('blooms', {filter: 'all'})); "
                     "at(1.8, () => JR.setTab('blooms', {filter: 'rewards'})); at(2.6, () => JR.setTab('blooms', {filter: 'missing'})); "
                     "at(3.4, () => JR.setTab('album'));"),
    "blooms_scroll": ("blooms", "preset=mid&filter=all", False, 4.0,
                      "scrollLoop(() => JR.pBlooms.querySelector('.jr-scroll'), 4.0);"),
    "detail_open": ("album", "preset=mid&page=country_bloom", False, 4.5,
                    "at(0.2, () => JR.openDetail('buttercup', JR.cardEl('buttercup'))); at(1.2, () => JR.pickTier(1)); "
                    "at(1.8, () => JR.pickTier(2)); at(2.4, () => JR.pickTier(3)); at(3.0, () => JR.stepDetail(1)); "
                    "at(3.8, () => JR.closeDetail());"),
    "detail_idle": ("detail", "preset=mid&fid=buttercup", False, 4.0, ""),
    "claim": ("album", "preset=mid&page=country_bloom", False, 4.0,
              "at(0.2, () => JR.claim('daisy')); at(1.8, () => JR.claimAll('country_bloom'));"),
    "rm_album_turn": ("album", "preset=mid&page=country_bloom", True, 4.0,
                      "at(0.2, () => JR.turnBy(1)); at(1.4, () => JR.claim('frost_snowdrop')); at(2.6, () => JR.turnBy(-1));"),
}

PROBE = r"""
window.__bench = (dur, action) => new Promise((res) => {
  // rAF omotač: posao glavne niti po kadru = od prvog rAF poziva u kadru do poruke poslije
  // renderovanja (stil, layout, paint, commit su u istom tasku kao rAF).
  const RAF = window.__rafOrig || (window.__rafOrig = window.requestAnimationFrame.bind(window));
  const frames = []; let cur = null; let pending = 0; const mc = new MessageChannel();
  window.requestAnimationFrame = (cb) => RAF((ts) => {
    if (!cur || cur.ts !== ts) {
      cur = { ts, start: performance.now(), work: 0, extra: pending }; pending = 0; frames.push(cur);
      const f = cur; mc.port2.postMessage(null); mc.port1.onmessage = () => { f.work = performance.now() - f.start; };
    }
    cb(ts);
  });
  let loafN = 0, loafMax = 0, po = null;
  try {
    po = new PerformanceObserver((l) => l.getEntries().forEach((e) => { loafN++; loafMax = Math.max(loafMax, e.duration); }));
    po.observe({ type: "long-animation-frame", buffered: false });
  } catch (e) { po = null; }
  const at = (s, fn) => setTimeout(() => { const t = performance.now(); try { fn(); } catch (e) { window.__benchErr = String(e); } pending += performance.now() - t; }, s * 1000);
  const scrollLoop = (getEl, T) => {
    const t0 = performance.now();
    const step = (t) => {
      const el = getEl(); if (!el) return;
      const max = Math.max(0, el.scrollHeight - el.clientHeight);
      const u = (t - t0) / 1000 / T; if (u > 1) return;
      el.scrollTop = max * (0.5 - 0.5 * Math.cos(u * Math.PI * 2));
      requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  };
  const t0 = performance.now(); let last = null; const d = [];
  const f = (t) => {
    if (last != null) d.push(t - last);
    last = t;
    if (t - t0 < dur * 1000) requestAnimationFrame(f);
    else setTimeout(() => {
      window.requestAnimationFrame = RAF; if (po) po.disconnect();
      res({ d, work: frames.slice(1, -1).map((x) => x.work + x.extra), loafN, loafMax, err: window.__benchErr || null });
    }, 50);
  };
  requestAnimationFrame(f);
  try { (new Function("at", "scrollLoop", action))(at, scrollLoop); } catch (e) { window.__benchErr = String(e); }
});
true
"""

VSYNC = 1000.0 / 60.0


def model(work: list[float], rate: float) -> list[float]:
    """Kadar na sporijem CPU-u: posao × rate, zaokružen naviše na vsync (min jedan vsync)."""
    import math
    return [VSYNC * max(1, math.ceil(w * rate / VSYNC - 1e-6)) for w in work]


def live_url(state: str, q: str, rm: bool, page: Path = PAGE) -> str:
    """Kao render.build_url, ali BEZ `t`: kit sa `t` zamrzne sat (MM.now() = t) i animacije ne idu."""
    from urllib.parse import quote
    parts = [f"state={quote(state)}", "ratio=20x9", "render=1"] + (["rm=1"] if rm else []) + ([q] if q else [])
    return page.as_uri() + "?" + "&".join(parts)


def pct(xs: list[float], q: float) -> float:
    s = sorted(xs)
    if not s:
        return 0.0
    k = min(len(s) - 1, max(0, int(round(q * (len(s) - 1)))))
    return s[k]


def metrics(tab: cdp.Tab) -> dict:
    return {m["name"]: m["value"] for m in tab.call("Performance.getMetrics")["metrics"]}


def run_one(port: int, scene: str, rate: float, page: Path = PAGE) -> dict:
    state, q, rm, dur, action = SCENES[scene]
    tab = cdp.Tab(port)
    try:
        tab.viewport(render.PHONE_W, render.RATIOS["20x9"], render.DSF)
        if scene == "floor":
            tab.call("Page.enable")
            tab.call("Page.navigate", {"url": "data:text/html,<body style='background:#fff'>floor</body>"})
            time.sleep(1.5)
        else:
            tab.open(live_url(state, q, rm, page))
            if tab.eval("MM.frozen || MM.now() === 0", await_promise=False):
                raise RuntimeError("sat stoji (MM.frozen) — mjerenje ne bi imalo animacija")
        tab.call("Performance.enable", {"timeDomain": "timeTicks"})  # zid, uključuje throttling
        tab.call("Emulation.setCPUThrottlingRate", {"rate": rate})
        time.sleep(1.0)
        tab.eval(PROBE, await_promise=False)
        m0 = metrics(tab)
        w0 = time.time()
        r = tab.eval(f"window.__bench({dur}, {json.dumps(action)})", await_promise=True)
        wall = time.time() - w0
        m1 = metrics(tab)
        tab.call("Emulation.setCPUThrottlingRate", {"rate": 1})
    finally:
        tab.close()
    d = r["d"]
    busy = (m1.get("TaskDuration", 0) - m0.get("TaskDuration", 0)) / max(0.001, wall)
    return {
        "frames": len(d),
        "avg": statistics.fmean(d) if d else 0.0,
        "p95": pct(d, 0.95),
        "p99": pct(d, 0.99),
        "max": max(d) if d else 0.0,
        "miss": sum(1 for x in d if x > MISS_MS),
        "busy": busy,
        "script": (m1.get("ScriptDuration", 0) - m0.get("ScriptDuration", 0)) / max(0.001, wall),
        "layout": (m1.get("LayoutDuration", 0) - m0.get("LayoutDuration", 0)) / max(0.001, wall),
        "style": (m1.get("RecalcStyleDuration", 0) - m0.get("RecalcStyleDuration", 0)) / max(0.001, wall),
        "work": r["work"],
        "loafN": r["loafN"],
        "loafMax": r["loafMax"],
        "err": r["err"],
    }


def summarize(runs: list[dict], model_rates: list[float]) -> dict:
    keys = ["avg", "p95", "p99", "max", "miss", "busy", "script", "layout", "style", "loafN", "loafMax", "frames"]
    out = {k: statistics.fmean([x[k] for x in runs]) for k in keys}
    w = [v for x in runs for v in x["work"]]
    out["work_avg"] = statistics.fmean(w) if w else 0.0
    out["work_p95"] = pct(w, 0.95)
    out["work_p99"] = pct(w, 0.99)
    out["work_max"] = max(w) if w else 0.0
    for r in model_rates:
        per = [model(x["work"], r) for x in runs]
        out[f"m{r:g}"] = {
            "avg": statistics.fmean([statistics.fmean(m) for m in per if m]),
            "p95": statistics.fmean([pct(m, 0.95) for m in per]),
            "p99": statistics.fmean([pct(m, 0.99) for m in per]),
            "miss": statistics.fmean([sum(1 for v in m if v > VSYNC + 0.5) for m in per]),
            "frames": statistics.fmean([len(m) for m in per]),
        }
    out["miss_sd"] = statistics.pstdev([x["miss"] for x in runs])
    out["busy_sd"] = statistics.pstdev([x["busy"] for x in runs])
    out["errs"] = [x["err"] for x in runs if x["err"]]
    return out


NAMES = {
    "floor": "Prazna stranica (pod mjerenja)", "album_idle": "Album, mirovanje", "album_scroll": "Album, skrol",
    "turn": "Listanje (4 okreta)", "season_jump": "Prelaz sezone (jezičak)", "tabs_filters": "Tabovi i filteri",
    "blooms_scroll": "Blooms skrol + zaglavlja", "detail_open": "Detalj: otvori, T1–T3, sljedeći, zatvori",
    "detail_idle": "Detalj, mirovanje", "claim": "Let nagrade + Collect", "rm_album_turn": "Reduce motion: listanje + nagrada",
}


def report(tags: list[str]) -> None:
    """Markdown tabele za journal.md iz bench/<tag>.json (model 4× / 6× i sirovi throttling)."""
    data = [json.loads((HERE / "bench" / f"{t}.json").read_text(encoding="utf-8")) for t in tags]
    print("\n**Pravi kadrovi na 1×** (rAF delte, uključuju crtanje / raster; ms: prosjek / p95 / p99 · kadrova > 16,7 ms u %) — "
          + " → ".join(tags) + "\n")
    print("| Scena | " + " | ".join(tags) + " |")
    print("|---|" + "---|" * len(tags))
    for sc in SCENES:
        row = []
        for d in data:
            x = d["scenes"].get(sc, {}).get("1x")
            row.append("—" if x is None else f"{x['avg']:.1f} / {x['p95']:.0f} / {x['p99']:.0f} · {100 * x['miss'] / max(1, x['frames']):.0f} %")
        print(f"| {NAMES[sc]} | " + " | ".join(row) + " |")
    for rate in ("4", "6"):
        print(f"\n**Model {rate}× sporiji CPU** (posao po kadru na 1× × {rate}, zaokruženo na vsync) — "
              + " → ".join(tags) + "\n")
        print("| Scena | prosjek ms | p95 ms | p99 ms | kadrova > 16,7 ms |")
        print("|---|---|---|---|---|")
        for sc in SCENES:
            if sc == "floor":
                continue
            cells = []
            for k in ("avg", "p95", "p99", "miss"):
                vals = []
                for d in data:
                    m = d["scenes"].get(sc, {}).get("1x", {}).get(f"m{rate}")
                    vals.append("—" if m is None else (f"{m[k]:.1f}" if k != "miss" else f"{m[k]:.0f}/{m['frames']:.0f}"))
                cells.append(" → ".join(vals))
            print(f"| {NAMES[sc]} | " + " | ".join(cells) + " |")
    print("\n**Posao glavne niti po kadru na 1×** (ms: prosjek / p95 / najduži kadar)\n")
    print("| Scena | " + " | ".join(tags) + " |")
    print("|---|" + "---|" * len(tags))
    for sc in SCENES:
        if sc == "floor":
            continue
        row = []
        for d in data:
            x = d["scenes"].get(sc, {}).get("1x")
            row.append("—" if x is None else f"{x['work_avg']:.2f} / {x['work_p95']:.2f} / {x['work_max']:.0f}")
        print(f"| {NAMES[sc]} | " + " | ".join(row) + " |")
    for rate in ("4", "6"):
        print(f"\n**Sirovi CPU throttling {rate}×** (rAF delte; prazna stranica je pod koji pravi sam throttling)\n")
        print("| Scena | prosjek ms | p95 ms | p99 ms | kadrova > 16,7 ms |")
        print("|---|---|---|---|---|")
        for sc in SCENES:
            cells = []
            for k in ("avg", "p95", "p99", "miss"):
                vals = []
                for d in data:
                    x = d["scenes"].get(sc, {}).get(f"{rate}x")
                    vals.append("—" if x is None else (f"{x[k]:.0f}" if k != "miss" else f"{x['miss']:.0f}/{x['frames']:.0f}"))
                cells.append(" → ".join(vals))
            print(f"| {NAMES[sc]} | " + " | ".join(cells) + " |")


def pair(dirs: list[str], scenes: list[str], reps: int, tag: str, rate: float = 1.0) -> None:
    """Upareno A/B: obje verzije u istim minutama (A,B pa B,A …), da opterećenje mašine pogodi obje jednako.
    dirs = folderi pored journal/ (npr. _bv_before, journal) — svaki ima svoj index.html."""
    pages = {d: HERE.parent / d / "index.html" for d in dirs}
    for d, pg in pages.items():
        if not pg.exists():
            raise SystemExit(f"nema {pg}")
    res: dict = {"tag": tag, "pair": dirs, "rate": rate, "when": time.strftime("%Y-%m-%d %H:%M"), "others": cdp.other_users(), "scenes": {}}
    out = HERE / "bench" / f"{tag}.json"
    out.parent.mkdir(exist_ok=True)
    cdp.acquire()
    try:
        port = cdp.browser_port(start=True)
        for scene in scenes:
            runs: dict[str, list[dict]] = {d: [] for d in dirs}
            for i in range(reps):
                order = dirs if i % 2 == 0 else dirs[::-1]
                for d in order:
                    for attempt in range(3):
                        try:
                            x = run_one(port, scene, rate, pages[d])
                            lim = 1000 if rate == 1 else 2500
                            if x["max"] > lim and attempt < 2:
                                print(f"  ! {scene} {d} #{i}: zastoj {x['max']:.0f} ms — ponovo", flush=True)
                                continue
                            x["stall"] = x["max"] > lim
                            runs[d].append(x)
                            break
                        except (ConnectionError, OSError, RuntimeError, TimeoutError) as e:
                            print(f"  ! {scene} {d} #{i}: {e} — ponovo", flush=True)
                            port = cdp.browser_port(start=True)
            res["scenes"][scene] = {}
            for d in dirs:
                sm = summarize(runs[d], [4.0, 6.0])
                for x in runs[d]:
                    x.pop("work", None)
                sm["runs"] = runs[d]
                res["scenes"][scene][d] = sm
            a, b = (res["scenes"][scene][d] for d in dirs)
            ratios = [rb["avg"] / ra["avg"] for ra, rb in zip(a["runs"], b["runs"]) if ra["avg"] > 0]
            res["scenes"][scene]["ratio_avg"] = statistics.median(ratios) if ratios else None
            print(f"{scene:14s} " + "  ".join(
                f"{d}: avg {res['scenes'][scene][d]['avg']:6.1f} p95 {res['scenes'][scene][d]['p95']:6.1f} "
                f"miss {100 * res['scenes'][scene][d]['miss'] / max(1, res['scenes'][scene][d]['frames']):3.0f}% "
                f"work {res['scenes'][scene][d]['work_avg']:5.2f}/{res['scenes'][scene][d]['work_max']:5.0f}" for d in dirs)
                + (f"  ×{res['scenes'][scene]['ratio_avg']:.2f}" if ratios else ""), flush=True)
            out.write_text(json.dumps(res, indent=1), encoding="utf-8")
    finally:
        cdp.release()
    print(f"→ {out}")


def report_pair(tags: list[str]) -> None:
    """Markdown tabela iz uparenih mjerenja (bench/<tag>.json iz --pair)."""
    for t in tags:
        d = json.loads((HERE / "bench" / f"{t}.json").read_text(encoding="utf-8"))
        a, b = d["pair"]
        print(f"\n**{a} → {b}** ({d['when']}, {d.get('rate', 1):g}×, {len(next(iter(d['scenes'].values()))[a]['runs'])} para)\n")
        print("| Scena | prije: prosjek / p95 ms · kadrova > 16,7 ms | poslije | omjer prosjeka | glavna nit: prosjek / najduži ms |")
        print("|---|---|---|---|---|")
        for sc, v in d["scenes"].items():
            x, y = v[a], v[b]
            f = lambda z: f"{z['avg']:.1f} / {z['p95']:.0f} · {100 * z['miss'] / max(1, z['frames']):.0f} %"
            st = lambda z: sum(1 for r in z["runs"] if r.get("stall"))
            note = "".join(f" (zastoj {st(z)}×)" for z in (x, y) if st(z))
            print(f"| {NAMES.get(sc, sc)} | {f(x)} | {f(y)} | ×{v['ratio_avg']:.2f}{note} | "
                  f"{x['work_avg']:.1f} / {x['work_max']:.0f} → {y['work_avg']:.1f} / {y['work_max']:.0f} |")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--pair", default="", help="npr. _bv_before,journal — upareno A/B na 1×")
    ap.add_argument("--report-pair", default="", help="tabela iz uparenih mjerenja: tag1,tag2")
    ap.add_argument("--report", default="", help="npr. before,after — samo tabele iz bench/*.json")
    ap.add_argument("--tag", default="run")
    ap.add_argument("--rates", default="1", help="pravi CPU throttling (1 = bez; 4,6 daje i sirove brojeve)")
    ap.add_argument("--model", default="4,6", help="model sporijeg CPU-a iz posla po kadru na 1×")
    ap.add_argument("--reps", type=int, default=3)
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    if a.report:
        report(a.report.split(","))
        return
    if a.report_pair:
        report_pair(a.report_pair.split(","))
        return
    if a.pair:
        pair(a.pair.split(","), [s for s in SCENES if (not a.only and s != "floor") or (a.only and s in a.only.split(","))], a.reps, a.tag,
             float(a.rates.split(",")[0]))
        return
    rates = [float(x) for x in a.rates.split(",")]
    mrates = [float(x) for x in a.model.split(",") if x]
    scenes = [s for s in SCENES if not a.only or s in a.only.split(",")]
    cdp.acquire()
    res: dict = {"tag": a.tag, "when": time.strftime("%Y-%m-%d %H:%M"), "others": cdp.other_users(), "scenes": {}}
    out = HERE / "bench" / f"{a.tag}.json"
    out.parent.mkdir(exist_ok=True)
    try:
        port = cdp.browser_port(start=True)
        for scene in scenes:
            res["scenes"][scene] = {}
            for rate in rates:
                runs = []
                for i in range(a.reps):
                    for attempt in range(3):
                        try:
                            x = run_one(port, scene, rate)
                            if x["max"] > (1000 if rate == 1 else 2500) and attempt < 2:
                                print(f"  ! {scene} {rate:g}x #{i}: zastoj {x['max']:.0f} ms (tab stao) — ponovo")
                                continue
                            x["stall"] = x["max"] > (1000 if rate == 1 else 2500)
                            runs.append(x)
                            break
                        except (ConnectionError, OSError, RuntimeError, TimeoutError) as e:
                            print(f"  ! {scene} {rate}x #{i}: {e} — ponovo")
                            port = cdp.browser_port(start=True)
                s = summarize(runs, mrates if rate == 1 else [])
                for x in runs:
                    x.pop("work", None)
                s["runs"] = runs
                res["scenes"][scene][f"{rate:g}x"] = s
                line = (f"{scene:14s} {rate:g}x  avg {s['avg']:5.1f}  p95 {s['p95']:5.1f}  p99 {s['p99']:5.1f}  "
                        f"miss {s['miss']:5.1f}/{s['frames']:.0f}  busy {s['busy'] * 100:3.0f}%  "
                        f"work avg {s['work_avg']:4.2f} p95 {s['work_p95']:4.2f} p99 {s['work_p99']:5.2f} max {s['work_max']:5.1f}")
                for r in (mrates if rate == 1 else []):
                    m = s[f"m{r:g}"]
                    line += f" | {r:g}x≈ avg {m['avg']:4.1f} p95 {m['p95']:4.1f} p99 {m['p99']:4.1f} miss {m['miss']:4.1f}"
                print(line + (f"  ERR {s['errs'][0]}" if s["errs"] else ""), flush=True)
                out.write_text(json.dumps(res, indent=1), encoding="utf-8")
    finally:
        cdp.release()
    print(f"→ {out}")


if __name__ == "__main__":
    main()
