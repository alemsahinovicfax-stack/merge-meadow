"""UI kit · selftest.py — provjera kita u dijeljenom headless Edgeu (bez prozora, bez zvuka).

  python design/ui-redesign/kit/selftest.py              # sve: K2–K6 + boot svih stanja
  python design/ui-redesign/kit/selftest.py --only k3    # jedna grupa (boot, k2, k3, k4, k5, k6)
  python design/ui-redesign/kit/selftest.py --close      # ... pa ugasi Edge ako ga niko drugi ne koristi

Šta radi:
  · boot — svako stanje `demo.html`, `motion-demo.html`, `index.html`, `selftest.html` se učita
    (zamrznuto, ?t=0) bez greške; `motion-demo` još i uživo.
  · k2…k6 — `selftest.html` uživo: pravi događaji preko CDP-a (Input.dispatchMouseEvent /
    dispatchTouchEvent / dispatchKeyEvent), pa provjera stanja stranice i `Sfx.log`
    (zvuk je u renderu nijem, log ostaje).
Izlaz: PASS / FAIL po provjeri; kod izlaza 1 ako ijedna padne. Edge drži zakup (cdp.py).
"""
from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

KIT = Path(__file__).resolve().parent
sys.path.insert(0, str(KIT))
import cdp  # noqa: E402

GPX = 1 / 2.667            # px igre → CSS px (motion.js)
W, H = 405, 900            # telefon 20x9 u CSS px

RESULTS: list[tuple[str, bool, str]] = []


def check(name: str, ok: bool, detail: str = "") -> bool:
    RESULTS.append((name, bool(ok), detail))
    print(f"  {'PASS' if ok else 'FAIL'}  {name}" + (f"  · {detail}" if detail else ""))
    return bool(ok)


def url(page: str, state: str, live: bool = True, rm: bool = False) -> str:
    parts = [f"state={state}", "ratio=20x9", "render=1"]
    if not live:
        parts.append("t=0")
    if rm:
        parts.append("rm=1")
    return (KIT / page).as_uri() + "?" + "&".join(parts)


class Page:
    def __init__(self, port: int, page: str, state: str, rm: bool = False):
        self.tab = cdp.Tab(port)
        self.tab.viewport(W, H, 1)
        self.tab.open(url(page, state, True, rm))

    def ev(self, js: str):
        return self.tab.eval(js)

    def close(self) -> None:
        self.tab.close()

    def center(self, sel_js: str) -> tuple[float, float]:
        x, y = self.ev(f"(() => {{ const r = ({sel_js}).getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; }})()")
        return float(x), float(y)

    # --- miš ---
    # ts = vrijeme događaja (s od epohe): CDP na ovom laptopu šalje ~1 događaj / 200 ms, pa brz potez
    # dobija vremena kao pravi prst (e.timeStamp), a ne vrijeme dolaska
    def _mouse(self, p: dict, ts: float | None) -> None:
        if ts is not None:
            p["timestamp"] = ts
        self.tab.call("Input.dispatchMouseEvent", p)

    def down(self, x: float, y: float, ts: float | None = None) -> None:
        self._mouse({"type": "mousePressed", "x": x, "y": y, "button": "left", "buttons": 1, "clickCount": 1}, ts)

    def move(self, x: float, y: float, ts: float | None = None) -> None:
        self._mouse({"type": "mouseMoved", "x": x, "y": y, "button": "left", "buttons": 1}, ts)

    def up(self, x: float, y: float, ts: float | None = None) -> None:
        self._mouse({"type": "mouseReleased", "x": x, "y": y, "button": "left", "buttons": 0, "clickCount": 1}, ts)

    def flick(self, x: float, y: float, dy: float, steps: int = 6, dt: float = 0.016) -> None:
        """Brz potez s vremenima pravog prsta: korak svakih dt s, puštanje 5 ms poslije zadnjeg pomaka."""
        t0 = time.time()
        self.down(x, y, t0)
        for i in range(1, steps + 1):
            self.move(x, y + dy * i / steps, t0 + dt * i)
        self.up(x, y + dy, t0 + dt * steps + 0.005)

    def drag(self, x: float, y: float, dx: float, dy: float, steps: int = 8, dt: float = 0.016, hold: float = 0.0) -> None:
        self.down(x, y)
        for i in range(1, steps + 1):
            time.sleep(dt)
            self.move(x + dx * i / steps, y + dy * i / steps)
        if hold:
            time.sleep(hold)
        self.up(x + dx, y + dy)

    # --- prst ---
    def touch(self, typ: str, pts: list[tuple[float, float]]) -> None:
        self.tab.call("Input.dispatchTouchEvent", {"type": typ, "touchPoints": [{"x": x, "y": y} for x, y in pts]})

    def key(self, key: str, code: str, vk: int) -> None:
        for typ in ("rawKeyDown", "keyUp"):
            self.tab.call("Input.dispatchKeyEvent", {"type": typ, "key": key, "code": code, "windowsVirtualKeyCode": vk})

    def sfx(self, sound: str) -> int:
        return int(self.ev(f"Sfx.log.filter((e) => e.id === {json.dumps(sound)}).length"))

    def tick(self, secs: float) -> None:
        time.sleep(secs)
        self.ev("MM.tickOnce()")


# ---------------------------------------------------------------------------------------------
def test_boot(port: int) -> None:
    print("boot · sva stanja (zamrznuto t=0; motion-demo i uživo)")
    for page in ("demo.html", "motion-demo.html", "index.html", "selftest.html"):
        tab = cdp.Tab(port)
        try:
            tab.viewport(W, H, 1)
            tab.open((KIT / page).as_uri() + "?list=1&render=1&t=0")
            states = tab.eval("MM.states()")
        finally:
            tab.close()
        bad = []
        modes = [False, True] if page == "motion-demo.html" else [False]
        for st in states:
            for live in modes:
                tab = cdp.Tab(port)
                try:
                    tab.viewport(W, H, 1)
                    tab.open(url(page, st, live))
                    err = tab.eval("window.__mmError || null")
                    if err:
                        bad.append(f"{st}{'' if not live else ' (uživo)'}: {str(err)[:120]}")
                except Exception as e:  # noqa: BLE001
                    bad.append(f"{st}{'' if not live else ' (uživo)'}: {str(e)[:160]}")
                finally:
                    tab.close()
        n = len(states) * len(modes)
        check(f"boot {page}: {n} učitavanja bez greške", not bad, "; ".join(bad))


def test_k2(port: int) -> None:
    print("K2 · TouchScroller (ui.touchScroll / ui.list({touch:true}))")
    nat = Page(port, "selftest.html", "ts-native")
    try:
        cs = nat.ev("(() => { const s = getComputedStyle(ST.list); return [ST.list.classList.contains('is-ts'), s.overscrollBehaviorY, s.touchAction]; })()")
        check("bez opcije lista ostaje nativna (contain, bez is-ts)", cs == [False, "contain", "auto"], str(cs))
    finally:
        nat.close()

    p = Page(port, "selftest.html", "ts")
    try:
        cs = p.ev("(() => { const s = getComputedStyle(ST.list); return [ST.list.classList.contains('is-ts'), s.overscrollBehaviorY, s.touchAction]; })()")
        check("touch:true → is-ts, overscroll none, touch-action none", cs == [True, "none", "none"], str(cs))
        btn = "ST.list.querySelector('[data-id=\"a-1\"]')"
        x, y = p.center(btn)
        # tap: klik na puštanje, zvuk na puštanje, tačno jedan klik
        p.down(x, y)
        time.sleep(0.05)
        mid = [p.ev("ST.clicks.length"), p.sfx("ui_tap"), p.ev(f"{btn}.classList.contains('is-pressed')")]
        p.up(x, y)
        time.sleep(0.1)
        after = [p.ev("ST.clicks.slice()"), p.sfx("ui_tap"), p.ev(f"{btn}.classList.contains('is-pressed')")]
        check("tap: lice dolje na pritisak, klik i ui_tap tek na puštanje, jednom",
              mid == [0, 0, True] and after == [["a-1"], 1, False], f"pritisak {mid} · puštanje {after}")
        # mali pomak (≤ 12 px igre) je i dalje tap
        p.ev("ST.clicks.length = 0")
        p.drag(x, y, 0, 3 * 1.0, steps=2)
        time.sleep(0.1)
        check("pomak 3 px (< 12 px igre) je tap", p.ev("ST.clicks.slice()") == ["a-1"], str(p.ev("ST.clicks.slice()")))
        # sporo povlačenje: lista 1:1, cancel_press, bez klika, bez inercije
        p.ev("ST.clicks.length = 0; ST.list.scrollTop = 0")
        taps0 = p.sfx("ui_tap")
        p.down(x, y)
        for i in range(1, 11):
            time.sleep(0.016)
            p.move(x, y - 12 * i)
        mid = p.ev(f"(() => {{ const b = {btn}; const s = getComputedStyle(b); return [ST.list.scrollTop, b.classList.contains('is-pressed'), s.translate, ST.list.classList.contains('is-dragging')]; }})()")
        time.sleep(0.2)
        p.up(x, y - 120)
        time.sleep(0.1)
        st = p.ev("[ST.list.scrollTop, ST.clicks.length, ST.list._ts.last, ST.list._ts.lastUp]")
        check("povlačenje 120 px: lista 120 px (1:1), lice gore (cancel_press), bez :active",
              abs(mid[0] - 120) <= 1.5 and mid[1] is False and mid[2] in ("none", "0px", "0px 0px") and mid[3] is True, str(mid))
        check("prst stajao 0,2 s → bez inercije, bez klika, bez zvuka",
              abs(st[0] - 120) <= 1.5 and st[1] == 0 and st[2] is None and p.sfx("ui_tap") == taps0, str(st))
        # brz potez: inercija v·e^(−4,5 t) u istom smjeru, staje u granicama
        p.ev("ST.list.scrollTop = 0")
        x2, y2 = p.center("ST.list")          # sredina vidljive liste (kartica a-3 je ispod, na nav traci)
        p.flick(x2, y2, -180)
        rel = p.ev("ST.list.scrollTop")
        fl = p.ev("ST.list._ts.last")
        p.tick(0.35)
        later = p.ev("[ST.list.scrollTop, ST.list.scrollHeight - ST.list.clientHeight]")
        v_game = (fl or {}).get("v0", 0) / GPX
        check("brz potez → inercija naprijed (v0 240…6000 px/s igre), lista ide dalje i ostaje u granicama",
              bool(fl) and 240 <= v_game <= 6000.5 and later[0] > rel + 5 and later[0] <= later[1] + 0.5,
              f"puštanje {rel:.0f} → {later[0]:.0f} (max {later[1]:.0f}), v0 {v_game:.0f} px/s igre")
        # dodir zaustavlja inerciju
        p.ev("ST.list.scrollTop = 0")
        p.flick(x2, y2, -180)
        time.sleep(0.05)
        p.down(x2, y2)
        stopped = p.ev("ST.list.scrollTop")
        p.tick(0.25)
        still = p.ev("ST.list.scrollTop")
        p.up(x2, y2)
        check("novi dodir zaustavlja inerciju", abs(still - stopped) <= 1, f"{stopped:.1f} → {still:.1f}")
        # vodoravno: nije gesta liste
        p.ev("ST.clicks.length = 0; ST.list.scrollTop = 0")
        p.drag(x, y, 30, 2, steps=4)
        time.sleep(0.1)
        check("vodoravno 30 px: ni skrol ni klik", p.ev("[ST.list.scrollTop, ST.clicks.length]") == [0, 0],
              str(p.ev("[ST.list.scrollTop, ST.clicks.length]")))
        # kartica: pritisak 0.97 (K5) i kroz listu
        card = "ST.list.querySelector('[data-card=\"a-0\"]')"
        cx, cy = p.center(card)
        p.down(cx - 60, cy - 20)
        time.sleep(0.15)
        sc = p.ev(f"getComputedStyle({card}).scale")
        p.up(cx - 60, cy - 20)
        check("kartica .mm-press-card u listi: .is-pressed → scale 0.97", sc == "0.97", str(sc))
        # točkić: 1/8 visine, bez inercije
        p.ev("ST.list.scrollTop = 0")
        p.tab.call("Input.dispatchMouseEvent", {"type": "mouseWheel", "x": x, "y": y, "deltaX": 0, "deltaY": 100})
        time.sleep(0.1)
        wh = p.ev("[ST.list.scrollTop, ST.list.clientHeight]")
        check("točkić: korak 1/8 visine liste, odmah", abs(wh[0] - wh[1] / 8) <= 1.5, str(wh))
        # prst (touch): tap = jedan klik, povlačenje skrola
        p.ev("ST.clicks.length = 0; ST.list.scrollTop = 0")
        p.touch("touchStart", [(x, y)])
        time.sleep(0.05)
        p.touch("touchEnd", [])
        time.sleep(0.3)
        check("prst: tap = tačno jedan klik", p.ev("ST.clicks.slice()") == ["a-1"], str(p.ev("ST.clicks.slice()")))
        p.ev("ST.clicks.length = 0")
        p.touch("touchStart", [(x, y)])
        for i in range(1, 9):
            time.sleep(0.016)
            p.touch("touchMove", [(x, y - 10 * i)])
        time.sleep(0.2)
        p.touch("touchEnd", [])
        time.sleep(0.3)
        tt = p.ev("[ST.list.scrollTop, ST.clicks.length]")
        check("prst: povlačenje 80 px skrola 1:1, bez klika", abs(tt[0] - 80) <= 1.5 and tt[1] == 0, str(tt))
        err = p.ev("window.__mmError || null")
        check("K2 bez JS greške", not err, str(err))
    finally:
        p.close()


def test_k3(port: int) -> None:
    print("K3 · ui.sheet({drag, back}) — povlačenje dolje i Esc")
    close_px = 160 * GPX
    for rm in (False, True):
        p = Page(port, "selftest.html", "sheet", rm=rm)
        try:
            time.sleep(0.45)                     # ulaz 0.32 s
            hx, hy = p.center("ST.sh.panel.querySelector('.mm-sheet-title')")
            p.drag(hx, hy, 0, close_px - 20, steps=5)
            time.sleep(0.3)
            p.ev("MM.tickOnce()")
            back = p.ev("[ST.sh.panel.style.transform, ST.sh.panel.classList.contains('is-out'), Sfx.log.filter(e => e.id === 'ui_close').length]")
            check(f"{'RM: ' if rm else ''}povučeno prstom < 160 px igre → nazad, ostaje otvoren, tiho", back == ["", False, 0], str(back))
            # isti put puštanja (api.drag = simulate_drag), pročitan u istom kadru: animira se ili skače (RM)
            mid = p.ev("ST.sh.drag(100), ST.sh.panel.style.transform")
            time.sleep(0.3)
            p.ev("MM.tickOnce()")
            end = p.ev("ST.sh.panel.style.transform")
            if rm:
                check("RM: nazad odmah (flower_detail_sheet.gd:441)", mid == "" and end == "", f"{mid!r} → {end!r}")
                continue
            check("nazad kroz T.sheet.snap (0.18 CUBIC OUT): odmah poslije puštanja još pomaknut, pa na 0",
                  mid.startswith("translateY(") and end == "", f"{mid!r} → {end!r}")
            # tijelo nije zona povlačenja (drag:true = ručica + zaglavlje)
            bx, by = p.center("ST.sh.body.firstElementChild")
            p.drag(bx, by, 0, close_px + 30, steps=5)
            check("drag:true: povlačenje za tijelo ne pomjera sheet", p.ev("[ST.sh.panel.style.transform, ST.sh.panel.classList.contains('is-out')]") == ["", False])
            # > 160 px igre zatvara, samo ui_close
            p.drag(hx, hy, 0, close_px + 25, steps=6)
            time.sleep(0.05)
            res = p.ev("[ST.sh.panel.classList.contains('is-out'), Sfx.log.filter(e => e.id === 'ui_close').length, Sfx.log.filter(e => e.id === 'ui_back').length, ST.closed.length]")
            check("povučeno > 160 px igre → zatvara, samo ui_close (bez ui_back)", res == [True, 1, 0, 1], str(res))
            # Esc zatvara gornji sheet, samo ui_close
            time.sleep(0.4)
            p.ev("ST.open()")
            time.sleep(0.45)
            p.key("Escape", "Escape", 27)
            time.sleep(0.05)
            res = p.ev("[ST.sh.panel.classList.contains('is-out'), Sfx.log.filter(e => e.id === 'ui_close').length, Sfx.log.filter(e => e.id === 'ui_back').length]")
            check("Esc → zatvara gornji sheet, samo ui_close", res == [True, 2, 0], str(res))
            p.key("Escape", "Escape", 27)
            check("Esc bez otvorenog sheeta ne radi ništa", p.sfx("ui_close") == 2)
            # X i dalje: ui_back na pritisak + ui_close
            time.sleep(0.4)
            p.ev("ST.open()")
            time.sleep(0.45)
            xx, xy = p.center("ST.sh.panel.querySelector('.mm-close')")
            p.down(xx, xy)
            time.sleep(0.03)
            b1 = p.sfx("ui_back")
            p.up(xx, xy)
            time.sleep(0.05)
            check("X: ui_back na pritisak, pa ui_close (kao prije)", b1 == 1 and p.sfx("ui_close") == 3, f"ui_back {b1} · ui_close {p.sfx('ui_close')}")
            # api.drag (simulate_drag) za vremensku liniju
            time.sleep(0.4)
            p.ev("ST.open()")
            time.sleep(0.45)
            p.ev("ST.sh.drag(100)")
            check("api.drag(100 px igre) vraća sheet, api.drag(200) zatvara",
                  p.ev("ST.sh.panel.classList.contains('is-out')") is False and (p.ev("ST.sh.drag(200), ST.sh.panel.classList.contains('is-out')") is True))
            err = p.ev("window.__mmError || null")
            check("K3 bez JS greške", not err, str(err))
        finally:
            p.close()
    # drag:"panel" — tijelo (koje ne skrola) vuče sheet
    p = Page(port, "selftest.html", "sheet-panel")
    try:
        time.sleep(0.45)
        bx, by = p.center("ST.sh.body.firstElementChild")
        p.drag(bx, by, 0, close_px + 25, steps=6)
        time.sleep(0.05)
        check("drag:'panel': povlačenje za tijelo zatvara", p.ev("ST.sh.panel.classList.contains('is-out')") is True)
    finally:
        p.close()
    # bez opcija: ponašanje kao prije (ni povlačenje ni Esc)
    p = Page(port, "selftest.html", "sheet-plain")
    try:
        time.sleep(0.45)
        hx, hy = p.center("ST.sh.panel.querySelector('.mm-sheet-title')")
        p.drag(hx, hy, 0, close_px + 40, steps=6)
        p.key("Escape", "Escape", 27)
        time.sleep(0.05)
        res = p.ev("[ST.sh.panel.style.transform, ST.sh.panel.classList.contains('is-out'), Sfx.log.filter(e => e.id === 'ui_close').length]")
        check("sheet bez drag/back: povlačenje i Esc ne rade ništa (kao do v1.2)", res == ["", False, 0], str(res))
    finally:
        p.close()


def test_k4(port: int) -> None:
    print("K4 · ui.toast({above, bottom})")
    p = Page(port, "selftest.html", "toast")
    try:
        r = p.ev("""(() => {
          const lr = ST.ph.layer.getBoundingClientRect(), nav = ST.ph.nav ? ST.ph.nav.offsetHeight : 0;
          return { above: ST.toastAbove.getBoundingClientRect().bottom, mid: ST.mid.getBoundingClientRect().top,
                   defBottom: lr.bottom - ST.toastDefault.getBoundingClientRect().bottom, nav };
        })()""")
        check("above: el → donja ivica toasta 14 px iznad elementa", abs((r["mid"] - r["above"]) - 14) <= 1, json.dumps(r))
        check("default: iznad navigacije (nav + 14 px), kao prije", abs(r["defBottom"] - (r["nav"] + 14)) <= 1, json.dumps(r))
    finally:
        p.close()


def test_k5(port: int) -> None:
    print("K5 · token pritiska kartice Ormara (0.97 / 0.08 s linear)")
    for rm in (False, True):
        p = Page(port, "selftest.html", "ts", rm=rm)
        try:
            r = p.ev("""(() => { const c = ST.list.querySelector('.mm-press-card'), s = getComputedStyle(c);
              return [s.transitionProperty, s.transitionDuration, s.transitionTimingFunction, MM.motion.T.cardPress.scale, MM.motion.T.cardPress.sec]; })()""")
            check(f"{'RM: ' if rm else ''}.mm-press-card: prelaz scale 0.08s linear (T.cardPress {r[3]} / {r[4]})",
                  r[:3] == ["scale", "0.08s", "linear"] and r[3:] == [0.97, 0.08], str(r))
        finally:
            p.close()


def test_k6(port: int) -> None:
    print("K6 · ui.tabs({press:'label'}) — skupi se samo labela")
    p = Page(port, "selftest.html", "tabs")
    try:
        for which, want in (("tabsOld", ("0.97", "none")), ("tabsNew", ("none", "0.97"))):
            bx, by = p.center(f"ST.{which}.querySelectorAll('.mm-tabs-btn')[1]")
            p.down(bx, by)
            time.sleep(0.05)
            got = tuple(p.ev(f"(() => {{ const b = ST.{which}.querySelectorAll('.mm-tabs-btn')[1]; return [getComputedStyle(b).scale, getComputedStyle(b.querySelector('span')).scale]; }})()"))
            p.up(bx, by)
            time.sleep(0.05)
            label = "default (kao do v1.2): skupi se cijeli slot" if which == "tabsOld" else "press:'label': slot ostaje, labela 0.97"
            check(label, got == want, f"slot {got[0]} · labela {got[1]}")
        check("tabovi: ui_tab po tapu (2)", p.sfx("ui_tab") == 2, str(p.sfx("ui_tab")))
    finally:
        p.close()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", help="boot, k2, k3, k4, k5 ili k6 (zarezom više)")
    ap.add_argument("--close", action="store_true", help="ugasi pozadinski Edge na kraju (ako ga niko drugi ne koristi)")
    a = ap.parse_args()
    groups = {"boot": test_boot, "k2": test_k2, "k3": test_k3, "k4": test_k4, "k5": test_k5, "k6": test_k6}
    want = [g.strip() for g in a.only.split(",")] if a.only else list(groups)
    cdp.acquire()
    try:
        port = cdp.browser_port(start=True)
        t0 = time.time()
        for g in want:
            groups[g](port)
        bad = [r for r in RESULTS if not r[1]]
        print(f"\n{len(RESULTS) - len(bad)}/{len(RESULTS)} PASS · {time.time() - t0:.0f} s")
        return 1 if bad else 0
    finally:
        if a.close:
            cdp.close_browser()
        else:
            cdp.release()


if __name__ == "__main__":
    sys.exit(main())
