"""FPS benchmark of the Shop Boosters/Support prototype in the shared headless Edge (UI kit v1).

  python design/ui-redesign/shop-boosters/tools/bench.py --tag before          # all scenes, 4x and 6x, 3 reps
  python design/ui-redesign/shop-boosters/tools/bench.py --tag after --scenes sheet-hint,sheet-auto

Per run: own window (cdp.Tab), viewport 405x900 @ DPR 2.6667, CPU throttling (Emulation.setCPUThrottlingRate),
live clock (no ?t=). The scene's interaction starts when measuring starts (SHOP.act), and the page records
rAF deltas plus the JS time of each prototype frame (window.__bench). Reps are interleaved
(scene by scene, rate by rate) so background load hits every scene alike.
Two numbers per run:
  · rAF deltas (avg, p95, p99, frames over 16.7 / 20 ms) — what the eye sees, but noisy: the shared Edge and
    the laptop also run other sessions' work, and CPU throttling in headless Edge stutters even an empty page
    (scene "blank" is that floor);
  · trace cost of OUR renderer process (ms of work per second: main thread, raster workers, compositor)
    — steadier, it does not count other tabs.
A/B: --variant name=path/to/index.html[?query] (repeatable), runs interleaved rep by rep.
  python .../bench.py --tag ab --rates 1,4 --variant before=C:/scratch/before/.../index.html --variant after=
Results: bench/<tag>.json (raw) and a table on stdout.
"""
from __future__ import annotations

import argparse
import json
import statistics
import sys
import time
from pathlib import Path
from urllib.parse import quote, unquote

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE.parent / "kit"))
import cdp  # noqa: E402

PAGE = HERE / "index.html"
# scene: (state, extra query, action or None, seconds)
SCENES = {
    "blank":       ("", "", None, 5.0),          # noise floor: empty page, same Edge, same throttling
    "list":        ("boosters", "", None, 5.0),
    "list-scroll": ("boosters", "", "scroll", 4.5),
    "sheet-hint":  ("boosters", "", "hint", 10.5),
    "sheet-auto":  ("boosters", "", "auto4", 8.0),
    "loot":        ("boosters", "", "loot", 2.6),
    "support":     ("boosters", "", "reward", 5.2),
    "rm-hint":     ("boosters", "rm=1", "hint", 7.5),
    # round 7: run previews (one animated Pip, track scroll, pickups), Home Boosts, the route to Camp
    "list-run":    ("boosters-run", "", None, 4.0),
    "sheet-magnet": ("boosters", "", "magnet4", 9.0),
    "sheet-twin":  ("boosters", "", "twin4", 10.0),
    "sheet-loot":  ("boosters", "", "loot4", 10.0),
    "rm-run":      ("boosters", "rm=1", "magnet4", 6.0),
    "home-boosts": ("home", "", "homeBoosts", 3.0),
    "route-camp":  ("home-boosts-short", "", "route", 4.5),
}
METRICS = ("ScriptDuration", "LayoutDuration", "RecalcStyleDuration", "TaskDuration")
# trace: busy time of OUR renderer process only (the shared Edge also runs other sessions' tabs)
TRACE_CATS = "toplevel,cc,disabled-by-default-devtools.timeline,__metadata"   # lean: big traces slow every run
BLANK = "data:text/html," + quote('<body style="margin:0;background:#FBEDD7"><script>window.__mmReady=true;'
                                  'window.SHOP={act(){}};</script></body>')


JS_RUN = """(async () => {
  const dur = %f, act = %s, abl = %s;
  window.__bench = [];
  const d = []; let last = null;
  if (act) SHOP.act(act);
  if (abl) {                       // ablation: hide one part of the open sheet's Arena, then measure
    await new Promise((r) => setTimeout(r, 900));
    const w = document.querySelector("#sheet-layer .arena-svg > g");
    const kids = w ? [...w.children] : [];   // meadow, chips, mark, chars, drag, fx, finger, veil
    const hide = (i) => { if (kids[i]) kids[i].style.display = "none"; };
    for (const a of abl.split("+")) {
      if (a === "meadow") hide(0);
      if (a === "chips") { hide(1); hide(4); }
      if (a === "chars") hide(3);
      if (a === "fx") { hide(2); hide(5); hide(6); }
      if (a === "clip" && w) w.removeAttribute("clip-path");
      if (a === "bitmap") {          // experiment: SVG data-URL <image>s -> PNG bitmaps (2x, max 512)
        const imgs = [...document.querySelectorAll("#sheet-layer image")];
        const cache = new Map();
        const toPng = (u) => cache.get(u) || cache.set(u, new Promise((res) => {
          const im = new Image();
          im.onload = () => {
            const k = Math.min(2, 512 / Math.max(im.naturalWidth || 256, im.naturalHeight || 256));
            const c = document.createElement("canvas");
            c.width = Math.max(1, Math.round((im.naturalWidth || 256) * k)); c.height = Math.max(1, Math.round((im.naturalHeight || 256) * k));
            c.getContext("2d").drawImage(im, 0, 0, c.width, c.height);
            res(c.toDataURL("image/png"));
          };
          im.onerror = () => res(u);
          im.src = u;
        })).get(u);
        await Promise.all(imgs.map(async (e) => {
          const u = e.getAttribute("href");
          if (u && u.startsWith("data:image/svg")) e.setAttribute("href", await toPng(u));
        }));
        await new Promise((r) => setTimeout(r, 300));
      }
    }
    window.__bench = [];
  }
  const t0 = performance.now();
  await new Promise((res) => {
    function f(n) { if (last !== null) d.push(n - last); last = n;
      if (n - t0 < dur * 1000) requestAnimationFrame(f); else res(); }
    requestAnimationFrame(f);
  });
  const js = window.__bench; window.__bench = null;
  return JSON.stringify({ d, js, nodes: document.getElementsByTagName("*").length,
                          svg: document.querySelectorAll("svg *").length, err: window.__mmError || null });
})()"""


def trace_stop(tab: "cdp.Tab") -> list[dict]:
    """Tracing.end, then read events straight from the socket until tracingComplete."""
    tab.msg_id += 1
    tab.ws.send(json.dumps({"id": tab.msg_id, "method": "Tracing.end", "params": {}}))
    ev, t0 = [], time.time()
    while time.time() - t0 < 60:
        msg = json.loads(tab.ws.recv())
        if msg.get("method") == "Tracing.dataCollected":
            ev.extend(msg["params"]["value"])
        elif msg.get("method") == "Tracing.tracingComplete":
            return ev
    return None   # trace lost (shared Edge busy): keep the rAF numbers


def trace_sums(ev: list[dict], secs: float, url: str) -> dict:
    """ms per second: main = CrRendererMain tasks, raster = raster worker tasks (software raster on
    this laptop), comp = compositor thread; cpu = their sum. Other processes and tabs are left out."""
    tname, mypid = {}, None
    same = lambda a, b: unquote(a.split("?")[0]).lower() == unquote(b.split("?")[0]).lower()  # noqa: E731
    for e in ev:
        if e.get("ph") == "M" and e.get("name") == "thread_name":
            tname[(e["pid"], e["tid"])] = e["args"]["name"]
        if e.get("name") == "TracingStartedInBrowser":
            for f in e["args"]["data"].get("frames", []):
                if same(f.get("url", ""), url) and f.get("processId"):
                    mypid = f["processId"]
    out = {"main": 0.0, "raster": 0.0, "comp": 0.0}
    for e in ev:
        if e.get("ph") != "X" or e.get("pid") != mypid:
            continue
        th, n, d = tname.get((e["pid"], e["tid"]), ""), e.get("name"), e.get("dur", 0) / 1000
        if th == "CrRendererMain" and n == "ThreadControllerImpl::RunTask":
            out["main"] += d
        elif th == "Compositor" and n == "ThreadControllerImpl::RunTask":
            out["comp"] += d
        elif n == "RasterizerTaskImpl::RunOnWorkerThread":
            out["raster"] += d
    out = {k: v / secs for k, v in out.items()}
    out["cpu"] = out["main"] + out["raster"] + out["comp"]
    out["pid_found"] = mypid is not None
    return out


def f(v) -> str:
    return "  n/a" if v is None else f"{v:5.0f}"


def pct(a: list[float], p: float) -> float:
    if not a:
        return 0.0
    s = sorted(a)
    k = min(len(s) - 1, max(0, round(p / 100 * (len(s) - 1))))
    return s[k]


def one(scene: str, rate: float, ablate: str = "", page: Path = PAGE, vq: str = "", trace: bool = True) -> dict:
    state, q, act, dur = SCENES[scene]
    q = "&".join(x for x in (q, vq) if x)
    url = BLANK if scene == "blank" else f"{page.as_uri()}?state={state}&ratio=20x9&render=1" + (f"&{q}" if q else "")
    tab = cdp.Tab(cdp.browser_port())
    try:
        tab.viewport(405, 900, 2.6667)
        tab.call("Emulation.setFocusEmulationEnabled", {"enabled": True})
        tab.call("Performance.enable")
        tab.open(url)
        tab.call("Emulation.setCPUThrottlingRate", {"rate": rate})
        time.sleep(0.6)                                    # settle after load
        m0 = {m["name"]: m["value"] for m in tab.call("Performance.getMetrics")["metrics"]}
        tracing = False
        for wait in (0, 3, 6, 10) if trace else ():
            # Edge allows one trace at a time (other sessions bench too): wait for it, else go without
            time.sleep(wait)
            try:
                tab.call("Tracing.start", {"categories": TRACE_CATS, "transferMode": "ReportEvents"})
                tracing = True
                break
            except RuntimeError:
                pass
        r = json.loads(tab.eval(JS_RUN % (dur, json.dumps(act), json.dumps(ablate or None)), await_promise=True))
        if tracing:
            # a busy page (the canvas sheet keeps animating) can hold up the trace flush: stop it first
            tab.call("Emulation.setCPUThrottlingRate", {"rate": 1})
            tab.eval("document.documentElement.remove(), 1", await_promise=False)
        ev = trace_stop(tab) if tracing else None
        m1 = {m["name"]: m["value"] for m in tab.call("Performance.getMetrics")["metrics"]}
        tab.call("Emulation.setCPUThrottlingRate", {"rate": 1})
    finally:
        tab.close()
    d = r["d"]
    out = {"scene": scene, "rate": rate, "frames": len(d), "avg": statistics.fmean(d) if d else 0,
           "p95": pct(d, 95), "p99": pct(d, 99), "over16": sum(1 for x in d if x > 16.7),
           "over20": sum(1 for x in d if x > 20.0), "js_avg": statistics.fmean(r["js"]) if r["js"] else 0,
           "js_p95": pct(r["js"], 95), "nodes": r["nodes"], "svg": r["svg"], "err": r["err"]}
    secs = max(1e-6, sum(d) / 1000)
    for k in METRICS:
        out[k] = (m1.get(k, 0) - m0.get(k, 0)) / secs * 1000      # ms of main-thread work per second
    if ev:
        out.update(trace_sums(ev, secs + (0.9 if ablate else 0), url))   # trace covers the ablation wait too
    else:
        out.update({"main": None, "raster": None, "comp": None, "cpu": None, "pid_found": False})
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--tag", default="run")
    ap.add_argument("--scenes", default=",".join(SCENES))
    ap.add_argument("--rates", default="4,6")
    ap.add_argument("--reps", type=int, default=3)
    ap.add_argument("--ablate", default="", help="comma list, e.g. none,meadow,chars,chips,fx,clip,bitmap (needs paint=svg)")
    ap.add_argument("--variant", action="append", default=[], help="name=path/to/index.html[?query]; empty path = this prototype")
    ap.add_argument("--trace-rates", default="1", help="rates that also record a trace (CPU throttling slows the main "
                    "thread only, raster workers are not throttled, so 1x is enough)")
    a = ap.parse_args()
    scenes = a.scenes.split(",")
    rates = [float(x) for x in a.rates.split(",")]
    out_dir = HERE / "bench"
    out_dir.mkdir(exist_ok=True)
    res = []
    variants = [(x, PAGE, "") for x in a.ablate.split(",")] if a.ablate else []
    for v in a.variant:
        name, _, path = v.partition("=")
        path, _, vq = path.partition("?")
        variants.append((name, Path(path) if path else PAGE, vq))
    variants = variants or [("", PAGE, "")]
    vnames = {v.partition("=")[0] for v in a.variant}
    trace_rates = {float(x) for x in a.trace_rates.split(",") if x}
    cdp.acquire()
    try:
        for rep in range(a.reps):
          for sc in scenes:
            for rt in rates:
                for ab, page, vq in variants:
                    if sc == "blank" and ab != variants[0][0]:
                        continue                       # the floor does not depend on the variant
                    for attempt in range(2):           # shared Edge: one retry
                        try:
                            r = one(sc, rt, "" if ab in ("none", "") or ab in vnames else ab, page, vq,
                                    trace=rt in trace_rates)
                            r["ablate"] = ab
                            break
                        except Exception as e:          # noqa: BLE001
                            print(f"  retry {sc} {rt}x: {e}")
                            time.sleep(2)
                    else:
                        continue
                    r["rep"] = rep
                    r["others"] = len(cdp.other_users())
                    res.append(r)
                    (out_dir / f"{a.tag}.json").write_text(json.dumps(res, indent=1), encoding="utf-8")  # survive a kill
                    print(f"  rep{rep} {ab:12s} {sc:12s} {rt:.0f}x  avg {r['avg']:5.1f}  p95 {r['p95']:5.1f}  p99 {r['p99']:5.1f}"
                          f"  >16.7 {r['over16']:3d} >20 {r['over20']:3d}/{r['frames']:<4d} js {r['js_avg']:4.2f} cpu {f(r['cpu'])} (main {f(r['main'])} raster {f(r['raster'])})  others {r['others']}"
                          + (f"  ERR {r['err'][:60]}" if r["err"] else ""), flush=True)
    finally:
        cdp.release()
    (out_dir / f"{a.tag}.json").write_text(json.dumps(res, indent=1), encoding="utf-8")
    print(f"\n{a.tag}: median of {a.reps} reps")
    print(f"{'scene':12s} rate   avg   p95   p99  >16.7   >20  js_avg js_p95  | ms/s: cpu  main raster  comp")
    for sc in scenes:
      for ab, _, _ in variants:
        for rt in rates:
            rs = [r for r in res if r["scene"] == sc and r["rate"] == rt and r.get("ablate", "") == ab]
            if not rs:
                continue
            if ab:
                print(f"[{ab}]", end=" ")
            def md(k, rs=rs):
                v = [r[k] for r in rs if r.get(k) is not None]
                return statistics.median(v) if v else float("nan")
            print(f"{sc:12s} {rt:3.0f}x {md('avg'):5.1f} {md('p95'):5.1f} {md('p99'):5.1f} {md('over16'):5.0f}"
                  f" {md('over20'):5.0f}  {md('js_avg'):5.2f}  {md('js_p95'):5.2f}  |  {md('cpu'):5.0f} {md('main'):5.0f}"
                  f" {md('raster'):5.0f} {md('comp'):5.0f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
