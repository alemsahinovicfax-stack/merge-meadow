"""UI kit · bench.py — koliko stanje mockupa košta: FPS i rad po frejmu, uživo (bez ?t=).

    python design/ui-redesign/kit/bench.py demo.html -s particles -s stage --secs 4 --cpu 4
    python design/ui-redesign/kit/bench.py motion-demo.html -s ALL --cpu 4 --rm --json out.json

Mjeri u dijeljenom headless Edgeu (cdp.py, zakup, svoj prozor): rAF intervali → FPS, p95 i
broj kadrova > 20 ms; Performance.getMetrics → ms skripte / layouta+stila po sekundi; DOM čvorovi,
JS heap. --cpu N = Emulation.setCPUThrottlingRate (4 ≈ telefon srednje klase prema laptopu).
Zvuk: Edge je --mute-audio, a audio.js bez dodira ne svira — bench je tih.

--seek: umjesto živog rAF-a (koji u headless Edgeu na ovom laptopu staje kad CPU zagusi ili druga
sesija renderuje — FPS tada mjeri Edge, ne stranicu) mjeri rad STRANICE po kadru: za svaki kadar
60 fps-a MM.seek-ov posao (tickeri, timeline, CSS currentTime) + prisilni stil/layout, sinhrono,
uz isti --cpu. To je ponovljivo i za A/B (stari kit: `git archive` u privremeni folder, ista
stanja). Paint/raster nisu uključeni (GPU/kompozitor).

Ovo NIJE mjerenje telefona: brojevi služe za poređenje stanja i za budžet (vizuelni-jezik § 9);
pravi FPS u igri se mjeri u Godotu na telefonu.
"""
from __future__ import annotations

import argparse
import json
import re
import statistics
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cdp  # noqa: E402
import render  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

PROBE = """
(() => { window.__bf = []; const loop = (ts) => { window.__bf.push(ts); if (window.__bf.length < 20000) requestAnimationFrame(loop); };
  requestAnimationFrame(loop); return true; })()
"""


SEEK = """
(() => { const fps = %d, n = %d, t0 = %f, out = [];
  for (let i = 0; i < n; i++) { const t = t0 + i / fps; const a = performance.now();
    MM.frozen = true; MM.frozenT = t; MM.tickOnce(); MM.freezeCss(t);
    void document.documentElement.offsetHeight;
    out.push(performance.now() - a); }
  return out; })()
"""


def seek_state(port: int, page: Path, state: str, secs: float, cpu: float, rm: bool, q: str, t0: float) -> dict:
    """Rad stranice po kadru (ms) kroz MM.seek, 60 fps, od t0 do t0 + secs."""
    tab = cdp.Tab(port)
    try:
        tab.viewport(render.PHONE_W, render.RATIOS["20x9"], render.DSF)
        tab.open(render.build_url(page, state, "20x9", t0, q, rm))
        if cpu > 1:
            tab.call("Emulation.setCPUThrottlingRate", {"rate": cpu})
        n = int(round(secs * 60))
        r = tab.call("Runtime.evaluate", {"expression": SEEK % (60, n, t0), "returnByValue": True}, timeout=240)
        dt = r.get("result", {}).get("value") or []
        nodes = tab.eval("document.getElementsByTagName('*').length", await_promise=False)
        if cpu > 1:
            tab.call("Emulation.setCPUThrottlingRate", {"rate": 1})
    finally:
        tab.close()
    dt = dt[2:] or dt   # prva dva kadra grade stanje (slike, fontovi)
    srt = sorted(dt)
    return {
        "state": state, "cpu": cpu, "rm": rm, "mode": "seek", "frames": len(dt),
        "mean_ms": round(statistics.fmean(dt), 2) if dt else 0,
        "p95_ms": round(srt[int(len(srt) * 0.95)], 2) if dt else 0,
        "max_ms": round(srt[-1], 2) if dt else 0,
        "over8": sum(1 for x in dt if x > 8.0),
        "nodes": nodes,
    }


def metrics(tab: cdp.Tab) -> dict:
    return {m["name"]: m["value"] for m in tab.call("Performance.getMetrics")["metrics"]}


def bench_state(port: int, page: Path, state: str, secs: float, cpu: float, rm: bool, q: str, warm: float) -> dict:
    tab = cdp.Tab(port)
    try:
        tab.viewport(render.PHONE_W, render.RATIOS["20x9"], render.DSF)
        # uživo: bez ?t= (inače je sve zamrznuto)
        url = re.sub(r"([?&])t=[^&]*&?", r"\1", render.build_url(page, state, "20x9", None, q, rm)).rstrip("&")
        tab.open(url)
        tab.call("Performance.enable")
        if cpu > 1:
            tab.call("Emulation.setCPUThrottlingRate", {"rate": cpu})
        time.sleep(warm)
        tab.eval(PROBE, await_promise=False)
        m0 = metrics(tab)
        time.sleep(secs)
        m1 = metrics(tab)
        ts = tab.eval("window.__bf", await_promise=False) or []
        nodes = tab.eval("document.getElementsByTagName('*').length", await_promise=False)
        canv = tab.eval("document.querySelectorAll('canvas').length", await_promise=False)
        if cpu > 1:
            tab.call("Emulation.setCPUThrottlingRate", {"rate": 1})
    finally:
        tab.close()
    dt = [b - a for a, b in zip(ts, ts[1:])]
    span = (ts[-1] - ts[0]) / 1000 if len(ts) > 1 else secs
    d = lambda k: (m1.get(k, 0) - m0.get(k, 0)) * 1000 / max(span, 1e-6)  # noqa: E731  ms rada po s
    return {
        "state": state, "cpu": cpu, "rm": rm,
        "fps": round((len(ts) - 1) / span, 1) if len(ts) > 1 else 0,
        "p95_ms": round(sorted(dt)[int(len(dt) * 0.95)] if dt else 0, 1),
        "max_ms": round(max(dt) if dt else 0, 1),
        "slow_frames": sum(1 for x in dt if x > 20),
        "frames": len(dt),
        "median_ms": round(statistics.median(dt) if dt else 0, 1),
        "script_ms_s": round(d("ScriptDuration"), 1),
        "layout_style_ms_s": round(d("LayoutDuration") + d("RecalcStyleDuration"), 1),
        "task_ms_s": round(d("TaskDuration"), 1),
        "nodes": nodes, "canvases": canv,
        "heap_mb": round(m1.get("JSHeapUsedSize", 0) / 1048576, 1),
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("page")
    ap.add_argument("-s", "--state", action="append", required=True)
    ap.add_argument("--secs", type=float, default=4.0)
    ap.add_argument("--warm", type=float, default=1.0, help="s poslije učitavanja prije mjerenja")
    ap.add_argument("--cpu", type=float, default=4.0)
    ap.add_argument("--rm", action="store_true")
    ap.add_argument("--q", default="")
    ap.add_argument("--json", help="zapiši rezultate u JSON")
    ap.add_argument("--close", action="store_true")
    ap.add_argument("--seek", action="store_true", help="rad stranice po kadru kroz MM.seek (ponovljivo, za A/B)")
    ap.add_argument("--t0", type=float, default=0.0, help="--seek: početak")
    a = ap.parse_args()
    page = render.find_page(a.page)
    cdp.acquire()
    rows = []
    try:
        port = cdp.browser_port(start=True)
        states = a.state
        if states == ["ALL"]:
            t = cdp.Tab(port)
            try:
                t.open(render.build_url(page, "__list__", "20x9", 0, "", False).replace("state=__list__", "list=1"))
                states = t.eval("MM.states()")
            finally:
                t.close()
        for st in states:
            for attempt in range(2):  # dijeljeni Edge: jedan ponovni pokušaj
                try:
                    r = (seek_state(port, page, st, a.secs, a.cpu, a.rm, a.q, a.t0) if a.seek
                         else bench_state(port, page, st, a.secs, a.cpu, a.rm, a.q, a.warm))
                    break
                except Exception as e:  # noqa: BLE001
                    if attempt:
                        raise
                    print(f"  ({st}: {e} — ponavljam)")
                    port = cdp.browser_port(start=True)
            rows.append(r)
            if a.seek:
                print(f"  {st:<16} kadar Ø {r['mean_ms']:>6} ms  p95 {r['p95_ms']:>6} ms  max {r['max_ms']:>6} ms  "
                      f">8ms {r['over8']:>3}/{r['frames']}  čvorova {r['nodes']}")
                continue
            print(f"  {st:<16} {r['fps']:>5} fps  p95 {r['p95_ms']:>5} ms  >20ms {r['slow_frames']:>3}  "
                  f"skripta {r['script_ms_s']:>6} ms/s  layout+stil {r['layout_style_ms_s']:>6} ms/s  "
                  f"čvorova {r['nodes']}")
    finally:
        if a.close:
            cdp.close_browser()
        else:
            cdp.release()
    if a.json:
        Path(a.json).write_text(json.dumps(rows, indent=1), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
