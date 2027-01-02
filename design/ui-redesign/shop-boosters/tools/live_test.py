"""Shop Boosters mockup · live test in the shared headless Edge (kit lease, ?mute=1, Edge runs --mute-audio).

Real CDP mouse presses / moves / releases on the live prototype (no frozen clock). It checks:
  · tap sound timing (design/ui-redesign/_konzistentnost.md rules 2–3): outside a list (tabs, sheet)
    the sound comes on press and the action on release; in a list both on release;
  · buy-button sound by state (shop_buy_button.gd _tap_sound): buy → ui_tap, confirm/owned silent,
    short and "na" only ui_denied;
  · X = ui_back on press + ui_close on release; veil = only ui_close;
  · tap slop 12 game px in a list; list drag-scroll threshold 12 game px and axis 1.2;
  · Free coins row press (face 4 px) and the old live flow (sheet, two-tap buy, Support, ad, N/A, IAP);
  · owner decisions 2026-12-28: the preview loop is silent (B1 A); Loot Burst at its goal shows
    "Open on Home" with ui_play and spends nothing (B3 B).

  python design/ui-redesign/shop-boosters/tools/live_test.py
"""
from __future__ import annotations

import json
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent.parent / "kit"))
import cdp  # noqa: E402

PAGE = HERE.parent / "index.html"
UI = {"ui_tap", "ui_tab", "ui_swipe", "ui_back", "ui_close", "ui_open", "ui_denied", "coins_spend", "purchase_ok", "coin",
      "upgrade", "reward_tick", "ui_play", "ui_toast"}
ARENA = {"pour", "seed_land", "seed_pick", "seed_drop", "seed_wobble", "merge", "merge_t3", "crystal_fly",
         "auto_merge", "vacuum", "muncher_chomp", "muncher_freeze", "muncher_thaw", "muncher_yawn",
         "muncher_wake", "muncher_awake", "muncher_hmph"}   # B1 A: none of these may play in the preview
WRAP = """(() => { window.__calls = []; const o = Sfx.play;
  Sfx.play = function (id, opt) { window.__calls.push(id); return o.call(this, id, opt); }; return true; })()"""

results: list[tuple[str, bool, str]] = []


def check(name: str, ok: bool, info: str = "") -> None:
    results.append((name, bool(ok), info))
    print(("  ok   " if ok else "  FAIL ") + name + (f"  [{info}]" if info else ""), flush=True)


class Page:
    def __init__(self, query: str, touch: bool = False):
        self.tab = cdp.Tab(cdp.browser_port())
        self.tab.viewport(405, 900, 2.6667)
        self.tab.call("Emulation.setFocusEmulationEnabled", {"enabled": True})
        self.touch = touch          # round 7: a real finger (Input.dispatchTouchEvent), not a mouse
        if touch:
            self.tab.call("Emulation.setTouchEmulationEnabled", {"enabled": True, "maxTouchPoints": 5})
        self.tab.open(f"{PAGE.as_uri()}?{query}&mute=1&bare=1")
        time.sleep(0.4)
        assert self.ev(WRAP), "Sfx wrapper"
        self.n = 0

    def ev(self, expr: str):
        return self.tab.eval(expr, await_promise=False)

    def js(self, expr: str):
        r = self.ev(f"JSON.stringify({expr})")
        return None if r is None else json.loads(r)        # undefined -> None

    def k(self) -> float:   # CSS px per game px
        return self.js("document.querySelector('.gp').getBoundingClientRect().width / 1080")

    def center(self, sel: str) -> tuple[float, float]:
        # a list item below the fold is scrolled into view first (like a player would); the veil is pressed
        # above its sheet (its centre is under the sheet)
        r = self.js(f"""(() => {{ const e = document.querySelector({json.dumps(sel)}); if (!e) return null;
          const pg = e.closest('.page');
          if (pg) {{ const a = e.getBoundingClientRect(), b = pg.getBoundingClientRect();
                     if (a.top < b.top || a.bottom > b.bottom) e.scrollIntoView({{ block: 'center' }}); }}
          const r = e.getBoundingClientRect();
          if (e.classList.contains('backdrop')) {{ const s = document.querySelector('#sheet-layer .sheet').getBoundingClientRect();
                     return [r.left + r.width / 2, (Math.max(r.top, 0) + s.top) / 2]; }}
          return [r.left + r.width / 2, r.top + r.height / 2]; }})()""")
        if r is None:
            raise RuntimeError("no element " + sel)
        return r[0], r[1]

    def finger(self, kind: str, x: float = 0, y: float = 0) -> None:
        pts = [] if kind == "touchEnd" else [{"x": x, "y": y, "radiusX": 8, "radiusY": 8, "force": 1, "id": 1}]
        self.tab.call("Input.dispatchTouchEvent", {"type": kind, "touchPoints": pts})

    def mouse(self, kind: str, x: float, y: float) -> None:
        p = {"type": kind, "x": x, "y": y, "button": "left", "buttons": 0 if kind == "mouseReleased" else 1, "clickCount": 1}
        if kind == "mouseMoved":
            p["clickCount"] = 0
        self.tab.call("Input.dispatchMouseEvent", p)

    def new_calls(self) -> list[str]:
        c = self.js("window.__calls")
        out, self.n = c[self.n:], len(c)
        return [x for x in out if x in UI]

    def press(self, sel: str, wait: float = 0.15) -> list[str]:
        self.new_calls()
        x, y = self.center(sel)
        self._xy = (x, y)
        if self.touch:
            self.finger("touchStart", x, y)
        else:
            self.mouse("mousePressed", x, y)
        time.sleep(wait)
        return self.new_calls()

    def release(self, wait: float = 0.25) -> list[str]:
        if self.touch:
            self.finger("touchEnd")
        else:
            self.mouse("mouseReleased", *self._xy)
        time.sleep(wait)
        return self.new_calls()

    def tap(self, sel: str, wait: float = 0.4) -> list[str]:
        a = self.press(sel, 0.08)
        return a + self.release(wait)

    def wait_js(self, expr: str, timeout: float = 3.0, step: float = 0.1):
        """Poll until expr is truthy (a busy laptop loads the page and runs its clock late)."""
        end = time.time() + timeout
        while True:
            v = self.js(expr)
            if v or time.time() > end:
                return v
            time.sleep(step)

    def quick_taps(self, sels: list[str], gap: float = 0.05) -> float:
        """Taps in a row with no JS round trip between them (points are measured first): the route to
        Camp waits 0.46 s, and on a busy laptop press()/release() can take longer than that."""
        pts = [self.center(s) for s in sels]
        ends = []
        for x, y in pts:
            self.finger("touchStart", x, y)
            time.sleep(gap)
            self.finger("touchEnd")
            ends.append(time.time())
            time.sleep(gap)
        return ends[-1] - ends[0]     # seconds between the first and the last release

    def all_new(self) -> list[str]:
        """Every sound since the last read, not only UI ones (the run preview must play none)."""
        c = self.js("window.__calls")
        out, self.n = c[self.n:], len(c)
        return out

    def arena_calls(self) -> list[str]:
        return [x for x in self.js("window.__calls") if x in ARENA]

    def close(self) -> None:
        try:
            self.tab.close()
        except Exception:  # noqa: BLE001
            pass


# ------------------------------------------------------------------ groups
def g_sheet_and_tabs():
    p = Page("state=boosters")
    try:
        a = p.press('.tab[data-tab="support"]')
        check("tab: ui_tab on press, page not switched yet", a == ["ui_tab"] and p.js("SHOP.S.tab") == "boosters", f"{a}")
        b = p.release()
        check("tab: switches on release, no second sound", b == [] and p.js("SHOP.S.tab") == "support", f"{b}")
        a = p.press('.tab[data-tab="boosters"]'); b = p.release()
        check("tab back to Boosters", a == ["ui_tab"] and b == [] and p.js("SHOP.S.tab") == "boosters", f"{a} {b}")
        a = p.press('.tab[data-tab="boosters"]'); b = p.release()
        check("active tab still plays ui_tab (shop_tab_bar.gd:137)", a == ["ui_tab"] and b == [], f"{a} {b}")

        a = p.press('[data-b="merge_hint"] .vig')
        check("card in list: silent on press", a == [], f"{a}")
        b = p.release(0.7)
        check("card in list: ui_tap + ui_open on release, sheet opens",
              b == ["ui_tap", "ui_open"] and p.js("!!document.querySelector('#sheet-layer')"), f"{b}")
        time.sleep(4.0)   # hold, mark, drag, merge T2 (2.3 s), T3 (4.2 s) all play in this window
        c = p.new_calls()
        check("Merge Hint preview 4.7 s: silent (B1 A)", c == [] and p.arena_calls() == [], f"{c} {p.arena_calls()}")

        a = p.press("#sheet-layer .buy")
        check("sheet buy: ui_tap on press, no confirm yet", a == ["ui_tap"] and p.js("SHOP.S.confirm") is None, f"{a}")
        b = p.release()
        check("sheet buy: confirm on release, silent", b == [] and p.js("SHOP.S.confirm") == "merge_hint", f"{b}")
        a = p.press("#sheet-layer .buy"); b = p.release(0.5)
        check("sheet confirm tap: silent press, coins_spend on release, owned",
              a == [] and b == ["coins_spend"] and p.js("SHOP.S.hintOwned") is True and p.js("SHOP.S.coins") == 920, f"{a} {b}")

        a = p.press("#sheet-layer .close")
        check("X: ui_back on press, sheet stays", a == ["ui_back"] and p.js("!!document.querySelector('#sheet-layer')"), f"{a}")
        b = p.release(0.6)
        check("X: ui_close on release, sheet closes", b == ["ui_close"] and p.js("!document.querySelector('#sheet-layer')"), f"{b}")

        p.tap('[data-b="merge_hint"] .vig', 0.7)
        a = p.press("#sheet-layer .backdrop", 0.1)
        b = p.release(0.6)
        check("veil: silent press, only ui_close", a == [] and b == ["ui_close"], f"{a} {b}")

        a = p.press('[data-b="loot_burst"] .buy'); b = p.release(0.4)
        check("list buy short (920 < 1,000): only ui_denied on release + need bubble",
              a == [] and b == ["ui_denied"] and bool(p.js("(document.querySelector('.need')||{}).textContent")), f"{a} {b}")

        p.tap('[data-b="auto_merge"] .vig', 0.7)
        time.sleep(5.0)   # Auto Merge Lv 1 pair flies and merges inside this window
        check("Auto Merge preview 5.7 s: silent (B1 A)", p.arena_calls() == [], f"{p.arena_calls()}")
        a = p.press("#sheet-layer .lvl:nth-child(3)")
        check("level chip in sheet: ui_tap on press", a == ["ui_tap"], f"{a}")
        b = p.release()
        check("level chip: preview level changes on release", b == [] and p.js("SHOP.S.amSel") == 3, f"{b} amSel={p.js('SHOP.S.amSel')}")
        check("no page error", not p.js("window.__mmError || null"))
    finally:
        p.close()


def g_list_buy_and_scroll():
    p = Page("state=boosters&ratio=16x9")
    try:
        k = p.k()
        a = p.press('[data-b="merge_hint"] .buy'); b = p.release()
        check("button inside a preview card: only the button acts (confirm), no sheet",
              a == [] and b == ["ui_tap"] and p.js("SHOP.S.confirm") == "merge_hint" and p.js("!document.querySelector('#sheet-layer')"), f"{a} {b}")
        time.sleep(3.2)   # confirm runs out (3 s)
        check("confirm times out after 3 s", p.js("SHOP.S.confirm") is None)

        a = p.press('[data-b="loot_burst"] .buy'); b = p.release()
        check("list buy: silent press, ui_tap on release, confirm", a == [] and b == ["ui_tap"] and p.js("SHOP.S.confirm") == "loot_burst", f"{a} {b}")
        a = p.press('[data-b="loot_burst"] .buy'); b = p.release(0.5)
        check("list confirm tap: coins_spend only, +5", a == [] and b == ["coins_spend"] and p.js("SHOP.S.loot.have") == 16 and p.js("SHOP.S.coins") == 1420, f"{a} {b}")

        page = "document.querySelector('.page:not(.hidden)')"
        room = p.js(f"{page}.scrollHeight - {page}.clientHeight")
        check("list is scrollable at 16:9", room > 40, f"room {room:.0f} css px")
        p.ev(f"{page}.scrollTop = 0")

        # small move (8 game px) on a list button: still a tap, no scroll
        p.press('[data-b="auto_merge"] .buy', 0.05); x, y = p._xy
        p.mouse("mouseMoved", x, y - 8 * k); time.sleep(0.05)
        s = p.js(f"{page}.scrollTop"); b = p.release(0.3)
        check("move 8 game px: no scroll, tap still fires (slop 12)", s == 0 and b == ["ui_tap"] and p.js("SHOP.S.confirm") == "auto_merge", f"scroll {s} {b}")
        time.sleep(3.2)

        # drag over a list button: past 12 game px the list scrolls and the tap is cancelled
        p.press('[data-b="auto_merge"] .buy', 0.05); x, y = p._xy
        for d in (6, 14, 30, 60):
            p.mouse("mouseMoved", x, y - d * k); time.sleep(0.03)
        s = p.js(f"{page}.scrollTop"); b = p.release(0.3)
        check("drag 60 game px over a button: list scrolls, no tap, no sound",
              s > 0 and b == [] and p.js("SHOP.S.confirm") is None, f"scroll {s:.1f} css {b}")

        # scroll threshold: 10 game px down does not move the list
        p.ev(f"{page}.scrollTop = 0"); time.sleep(0.05)
        x, y = p.center('[data-b="auto_merge"] .tl, [data-b="auto_merge"] h3, [data-b="auto_merge"]')
        p.mouse("mousePressed", x, y); p.mouse("mouseMoved", x, y - 10 * k); time.sleep(0.05)
        s10 = p.js(f"{page}.scrollTop")
        p.mouse("mouseMoved", x, y - 40 * k); time.sleep(0.05)
        s40 = p.js(f"{page}.scrollTop")
        p.mouse("mouseReleased", x, y - 40 * k); time.sleep(0.3)
        check("scroll threshold: 10 game px = no scroll, 40 game px = scroll", s10 == 0 and s40 > 0, f"{s10} → {s40:.1f}")
        p.new_calls()

        # axis 1.2: a mostly sideways drag does not scroll
        p.ev(f"{page}.scrollTop = 0"); time.sleep(0.05)
        p.mouse("mousePressed", x, y)
        for d in (10, 20, 40):
            p.mouse("mouseMoved", x - d * k * 0.8 if x > 200 else x + d * k * 0.8, y - d * k * 0.6); time.sleep(0.03)
        s = p.js(f"{page}.scrollTop")
        p.mouse("mouseReleased", x, y); time.sleep(0.3)
        check("axis 1.2: drag 32 sideways / 24 up does not scroll", s == 0, f"scroll {s}")
        check("no sound from any drag", p.new_calls() == [])
        check("no page error", not p.js("window.__mmError || null"))
    finally:
        p.close()


def g_loot_home():
    p = Page("state=boosters-loot-goal")   # the state's script buys the last +5 at t 0 / 0.4 → 42 / 40
    try:
        time.sleep(1.2)
        btn = "document.querySelector('[data-b=\"loot_burst\"] .buy')"
        cls, txt = p.js(f"{btn}.className"), p.js(f"{btn}.textContent")
        sub = p.js("document.querySelector('[data-b=\"loot_burst\"] .row2 p').textContent")
        season, coins = p.js("SHOP.S.loot.season"), p.js("SHOP.S.coins")
        check("goal reached: button 'Open on Home', subline 'ready to open' (B3 B)",
              "play" in cls.split() and txt.strip() == "Open on Home" and sub == f"{season} is ready to open", f"{cls} · {txt} · {sub}")
        a = p.press('[data-b="loot_burst"] .buy'); b = p.release(0.5)
        toast = p.js("(document.querySelector('.toast')||{}).textContent") or ""
        check("Open on Home: silent press, ui_play on release, silent toast",
              a == [] and b == ["ui_play"] and f"Opening {season} on Home" in toast, f"{a} {b} · {toast}")
        check("Open on Home spends nothing, no confirm", p.js("SHOP.S.coins") == coins and p.js("SHOP.S.confirm") is None
              and p.js("SHOP.S.loot.have") == 42, f"coins {p.js('SHOP.S.coins')} have {p.js('SHOP.S.loot.have')}")
        check("no page error", not p.js("window.__mmError || null"))
    finally:
        p.close()


def g_support():
    p = Page("state=support-free-ready")
    try:
        a = p.press(".fc", 0.12)
        tr = p.js("getComputedStyle(document.querySelector('.fc')).translate")
        sh = p.js("getComputedStyle(document.querySelector('.fc')).boxShadow")
        check("Free coins row press: face 4 px down, shadow 2", p.js("document.querySelector('.fc').classList.contains('pressed')") and tr == "0px 4px" and " 2px 0px" in sh,
              f"translate {tr} · {sh}")
        check("Free coins in list: silent on press", a == [], f"{a}")
        b = p.release(0.3)
        check("Free coins: ui_tap on release, loading", b == ["ui_tap"] and p.js("SHOP.S.fc.state") == "loading", f"{b}")
        b = p.tap(".fc", 0.2)
        check("Free coins while loading: silent, nothing happens", b == [] and p.js("SHOP.S.fc.state") == "loading", f"{b}")
        time.sleep(4.2)   # 0.8 loading + 2.2 ad + scatter
        c = p.new_calls()
        check("reward: coin + reward_tick ×6, +40 coins", c.count("coin") == 1 and c.count("reward_tick") == 6 and p.js("SHOP.S.coins") == 2460, f"{c} coins={p.js('SHOP.S.coins')}")
        p.ev("SHOP.S.fc.state = 'done'; document.querySelector('.fc').classList.add('done')")
        p.press(".fc", 0.1)
        tr = p.js("getComputedStyle(document.querySelector('.fc')).translate")
        p.release(0.2)
        check("Free coins done: no press face", tr in ("none", "0px", "0px 0px"), f"translate {tr}")
        a = p.press(".sup .buy"); b = p.release(0.3)
        check("Not available: silent press, only ui_denied + bubble",
              a == [] and b == ["ui_denied"] and "Not available" in (p.js("(document.querySelector('.need')||{}).textContent") or ""), f"{a} {b}")
        check("no page error", not p.js("window.__mmError || null"))
    finally:
        p.close()

    p = Page("state=support-iap")
    try:
        a = p.press(".sup .buy"); b = p.release(0.3)
        check("Remove Ads: ui_tap on release, busy", a == [] and b == ["ui_tap"] and p.js("SHOP.S.busy") == "remove_ads", f"{a} {b}")
        b = p.tap(".sup .buy", 0.2)
        check("Remove Ads busy: silent", b == [], f"{b}")
        time.sleep(1.6)
        c = p.new_calls()
        check("purchase_ok + toast 'Ads are off'", c == ["purchase_ok"] and "Ads are off" in (p.js("(document.querySelector('.toast')||{}).textContent") or ""), f"{c}")
        b = p.tap(".restore", 0.2)
        check("Restore: ui_tap on release, restoring", b == ["ui_tap"] and p.js("SHOP.S.restoring") is True, f"{b}")
        b = p.tap(".restore", 0.2)
        check("Restore while restoring: silent", b == [], f"{b}")
        check("no page error", not p.js("window.__mmError || null"))
    finally:
        p.close()


# ------------------------------------------------------------------ round 7: run boosts, Home Boosts, Camp
SHEET_T = "(document.querySelector('#sheet-layer h2')||{}).textContent"
ACTIVE_TAB = "(document.querySelector('.mm-tab.is-active')||{}).dataset.tab"
COACH = "[...document.querySelectorAll('.coach')].map(e => e.textContent.trim()).join(' | ')"


def g_r7_shop_run():
    p = Page("state=boosters", touch=True)
    try:
        check("touch emulation on (finger, not mouse)", p.js("navigator.maxTouchPoints") >= 1, f"{p.js('navigator.maxTouchPoints')}")
        a = p.press('[data-b="magnet"] .vig'); b = p.release(0.8)
        check("Magnet card: silent press, ui_tap + ui_open on release", a == [] and b == ["ui_tap", "ui_open"] and p.js(SHEET_T) == "Magnet", f"{a} {b} {p.js(SHEET_T)}")
        p.all_new()
        time.sleep(4.6)
        snd = p.all_new()
        got = p.js("+document.querySelector('#sheet-layer .rchip.coin b').textContent")
        check("Magnet preview 4.6 s: no sound at all, coins arrive in the run HUD", snd == [] and got > 0, f"{snd} coins {got}")
        check("level row: Lv 1 bought, Lv 2 Next + selected",
              p.js("[...document.querySelectorAll('#sheet-layer .lvl')].map(e => e.className)") == ["lvl own", "lvl next sel", "lvl", "lvl"], p.js("[...document.querySelectorAll('#sheet-layer .lvl')].map(e => e.className)"))
        fine = p.js("(document.querySelector('#sheet-layer .fine')||{}).textContent") or ""
        check("preview from the Shop: the price line points to Home", fine.endswith("Same price as in Boosts on Home."), fine)
        a = p.press("#sheet-layer .lvl:nth-child(4)"); b = p.release(0.3)
        say = p.js("document.querySelector('#sheet-layer .say').textContent")
        check("Lv 4 chip: ui_tap on press, preview Lv 4 (reach 260)", a == ["ui_tap"] and b == [] and p.js("SHOP.S.sel.magnet") == 4 and "Lv 4" in say and "260" in say, f"{a} {b} {say}")
        a = p.press("#sheet-layer .buy"); b = p.release(0.3)
        check("buy (Lv 2 = 10 Sunfence + 250): ui_tap on press, confirm", a == ["ui_tap"] and b == [] and p.js("SHOP.S.confirm") == "magnet", f"{a} {b}")
        a = p.press("#sheet-layer .buy"); b = p.release(0.5)
        S = p.js("[SHOP.S.lv.magnet, SHOP.S.stash.sunflower, SHOP.S.coins, SHOP.S.sel.magnet]")
        check("confirm: upgrade on release, Lv 2, −10 Sunfence, −250", a == [] and b == ["upgrade"] and S == [2, 2, 2170, 3], f"{a} {b} {S}")
        a = p.press("#sheet-layer .close"); b = p.release(0.6)
        check("X: ui_back / ui_close", a == ["ui_back"] and b == ["ui_close"] and p.js(SHEET_T) is None, f"{a} {b}")
        tag = p.js("document.querySelector('[data-b=\"magnet\"] .tag').textContent")
        check("card tag follows the level", "Lv 2" in tag and "150" in tag, tag)

        p.tap('[data-b="loot_boost"] .vig', 0.8)
        p.all_new()
        time.sleep(7.6)
        snd = p.all_new()
        pill = p.js("document.querySelector('#sheet-layer .rtray .pill').textContent")
        first = p.js("[...document.querySelectorAll('#sheet-layer .rtray .rc')].map(e => e.textContent.trim())")
        vis = p.js("+getComputedStyle(document.querySelector('#sheet-layer .rtray')).opacity")
        check("Loot preview: silent, end-of-run tray with the gold pill (Lv 1 ×1.25)", snd == [] and pill == "Loot Boost ×1.25" and vis > 0.9, f"{snd} {pill} {vis}")
        check("tray numbers: 12 coins ×1.25 = 15 (round), seeds by largest remainder", first[0].startswith("15") and "from 12" in first[0], f"{first}")
        a = p.press("#sheet-layer .backdrop", 0.1); b = p.release(0.6)
        check("veil closes: only ui_close", a == [] and b == ["ui_close"], f"{a} {b}")

        p.tap('[data-b="twin_seeds"] .vig', 0.8)
        p.all_new()
        time.sleep(5.0)
        check("Twin preview 5 s: no sound", p.all_new() == [])
        p.tap("#sheet-layer .buy", 0.3); p.tap("#sheet-layer .buy", 0.5)
        S = p.js("[SHOP.S.lv.twin, SHOP.S.stash.tulip, SHOP.S.coins]")
        check("Twin Lv 1 bought: −5 Barn Tulip, −100", S == [1, 2, 2070], f"{S}")
        # Lv 2 needs 10 Sunfence (2 left): short → shake, then Camp (never the Shop)
        p.all_new()
        a = p.press("#sheet-layer .buy"); b = p.release(0.15)
        check("short: silent press, only ui_denied on release", a == [] and b == ["ui_denied"], f"{a} {b}")
        shake = p.js("getComputedStyle(document.querySelector('#sheet-layer .buy')).translate")
        check("short: the button shakes", shake not in ("none", "0px", "0px 0px"), shake)
        time.sleep(1.2)
        c = p.all_new()
        check("→ Camp: ui_swipe, Camp tab active, sheet gone, never Shop",
              c == ["ui_swipe"] and p.js("SHOP.S.view") == "camp" and p.js(ACTIVE_TAB) == "camp" and p.js(SHEET_T) is None, f"{c} {p.js('SHOP.S.view')} {p.js(ACTIVE_TAB)}")
        check("Camp: Flowers tab, Sunfence chip selected + ring, bubble 'Need 8 more Sunfence'",
              p.js("SHOP.S.campTab") == "flowers" and p.js("!!document.querySelector('.cchip.sel[data-id=sunflower] .mring')") and "Need 8 more Sunfence" in p.js(COACH), p.js(COACH))
        warn = p.js("(document.querySelector('.cwarn')||{}).textContent")
        check("trade bar warning names the boost", warn == "Twin Seeds needs 8 more of these", f"{warn}")
        p.tap('.cchip[data-id="clover"]', 0.35)
        check("any tap clears the highlight (and still selects)", p.js("document.querySelectorAll('.mring, .coach').length") == 0 and p.js("SHOP.S.campSel") == "clover", f"{p.js('SHOP.S.campSel')}")
        check("no page error", not p.js("window.__mmError || null"), str(p.js("window.__mmError || null")))
    finally:
        p.close()


def g_r7_home():
    p = Page("state=home", touch=True)
    try:
        a = p.press(".bt-tile"); b = p.release(0.7)
        n = p.js("document.querySelectorAll('#hsheet-layer .ucard').length")
        check("Home Boosts tile: ui_tap on press, ui_open on release, 4 cards", a == ["ui_tap"] and b == ["ui_open"] and n == 4, f"{a} {b} {n}")
        names = p.js("[...document.querySelectorAll('#hsheet-layer .ucard h4')].map(e => e.textContent)")
        check("cards: Magnet, Loot Boost, Twin Seeds, Auto Merge", names == ["Magnet", "Loot Boost", "Twin Seeds", "Auto Merge"], f"{names}")
        for t, name in (("magnet", "Magnet"), ("loot", "Loot Boost"), ("automerge", "Auto Merge")):
            a = p.press(f'.ucard[data-t="{t}"] h4'); b = p.release(0.7)
            ok = a == ["ui_tap"] and b == ["ui_open"] and p.js(SHEET_T) == name and p.js("!!document.querySelector('#hsheet-layer')")
            p.all_new(); time.sleep(2.0); quiet = p.all_new() == []
            check(f"Home card {name}: the same preview sheet opens over Boosts, silent preview", ok and quiet, f"{a} {b} {p.js(SHEET_T)}")
            p.tap("#sheet-layer .close", 0.6)
        a = p.press('.ucard[data-t="twin"] h4'); b = p.release(0.7)
        check("Home card Twin Seeds: preview sheet", p.js(SHEET_T) == "Twin Seeds", f"{a} {b}")
        fine = p.js("(document.querySelector('#sheet-layer .fine')||{}).textContent") or ""
        check("preview from Home: the price line points to the Shop", fine.endswith("Same price as in the Shop."), fine)
        p.tap("#sheet-layer .buy", 0.3); p.tap("#sheet-layer .buy", 0.5)
        check("buy in the preview from Home: Twin Lv 1", p.js("SHOP.S.lv.twin") == 1)
        p.tap("#sheet-layer .close", 0.6)
        dots = p.js("document.querySelector('.ucard[data-t=\"twin\"] .udots span').textContent")
        check("Home card shows the same level after closing (Lv 1 / 4)", dots == "Lv 1 / 4", dots)
        # the price button on the card: one tap, upgrade + flash + Done (main_menu.gd:871)
        p.all_new()
        a = p.press('.ucard[data-t="magnet"] .uface'); b = p.release(0.15)
        face = p.js("document.querySelector('.ucard[data-t=\"magnet\"] .uface').textContent.trim()")
        flash = p.js("document.querySelector('.ucard[data-t=\"magnet\"]').classList.contains('flash')")
        S = p.js("[SHOP.S.lv.magnet, SHOP.S.stash.sunflower, SHOP.S.coins]")
        check("card price: silent press, upgrade on release, flash + Done, Lv 2 (−10 Sunfence, −250)",
              a == [] and b == ["upgrade"] and face == "Done" and flash and S == [2, 2, 2070], f"{a} {b} {face} {flash} {S}")
        time.sleep(0.6)
        face = p.js("document.querySelector('.ucard[data-t=\"magnet\"] .uface').textContent.trim()")
        check("after 0.4 s: next price (Lv 3 = 2 Harvest Pumpkin + 500)", "×2" in face and "500" in face, face)
        a = p.press("#hsheet-layer .hclose"); b = p.release(0.6)
        check("Close: ui_tap on press, ui_close on release", a == ["ui_tap"] and b == ["ui_close"] and p.js("!document.querySelector('#hsheet-layer')"), f"{a} {b}")
        a = p.press('.mm-tab[data-tab="shop"]'); b = p.release(0.6)
        check("nav Shop: ui_tab on press, Shop page", a == ["ui_tab"] and p.js("SHOP.S.view") == "shop", f"{a} {b}")
        tag = p.js("document.querySelector('[data-b=\"magnet\"] .tag').textContent")
        check("Shop card has the level bought on Home (Lv 2)", "Lv 2" in tag, tag)
        p.tap('[data-b="magnet"] .vig', 0.8)
        own = p.js("[...document.querySelectorAll('#sheet-layer .lvl.own')].length")
        check("Shop sheet: Lv 1-2 bought", own == 2, f"{own}")
        fine = p.js("(document.querySelector('#sheet-layer .fine')||{}).textContent") or ""
        check("next Lv 3 is paid with Harvest Pumpkin below Frost Orchard's 40: the preview says so (decision 17)",
              fine.endswith("Uses flowers saved for Frost Orchard."), fine)
        p.tap("#sheet-layer .close", 0.6)
        # Loot Lv 1 needs 5 Barn Tulip (2 left): from the Home card → Camp, flower exists
        p.tap('.mm-tab[data-tab="home"]', 0.6)
        p.tap(".bt-tile", 0.7)
        p.all_new()
        a = p.press('.ucard[data-t="loot"] .uface'); b = p.release(0.1)
        check("Home card short: only ui_denied", a == [] and b == ["ui_denied"], f"{a} {b}")
        time.sleep(1.3)
        c = p.all_new()
        check("→ Camp: ui_swipe, Home sheet closed, Barn Tulip ring + 'Need 3 more Barn Tulip'",
              c == ["ui_swipe"] and p.js("SHOP.S.view") == "camp" and p.js("!document.querySelector('#hsheet-layer')")
              and p.js("!!document.querySelector('.cchip.sel[data-id=tulip] .mring')") and "Need 3 more Barn Tulip" in p.js(COACH), f"{c} {p.js(COACH)}")
        time.sleep(3.2)
        check("highlight clears by itself (3.2 s)", p.js("document.querySelectorAll('.mring, .coach').length") == 0)
        warn = p.js("(document.querySelector('.cwarn')||{}).textContent")
        check("trade bar warning stays with the selected kept flower (camp_trade_bar.gd)", warn == "Loot Boost needs 3 more of these", f"{warn}")
        # leaving Camp clears at once
        p.tap('.mm-tab[data-tab="home"]', 0.6); p.tap(".bt-tile", 0.7)
        p.tap('.ucard[data-t="loot"] .uface', 1.4)
        had = p.js("document.querySelectorAll('.mring').length")
        p.press('.mm-tab[data-tab="arena"]', 0.02); p.release(0.04)   # the fade is 0.2 s: still there without the instant clear
        gone = p.js("document.querySelectorAll('.mring, .coach').length")
        time.sleep(0.4)
        check("leaving Camp clears the highlight at once", had == 1 and gone == 0, f"{had} → {gone}")
        check("no page error", not p.js("window.__mmError || null"), str(p.js("window.__mmError || null")))
    finally:
        p.close()


def g_r7_camp_cases():
    for state, want, extra in (("camp-ghost-catch", "Catch its seeds in runs", ".cghost"),
                               ("camp-ghost-merge", "Merge its seeds in the Arena", ".cghost"),
                               ("camp-need-coins", "Need 200 more coins", ".mring.coin")):
        p = Page(f"state={state}", touch=True)
        try:
            # the highlight comes ~0.8 s after load and stays 3.2 s; wait for it instead of a fixed sleep
            p.wait_js("!!document.querySelector('.coach')", 3.0)
            check(f"{state}: Camp, '{want}', {extra}", p.js("SHOP.S.view") == "camp" and p.js(ACTIVE_TAB) == "camp" and want in p.js(COACH)
                  and p.js(f"!!document.querySelector('{extra}')"), p.js(COACH))
            if state == "camp-need-coins":
                check("coins only: Camp · Seeds tab, nothing selected, no warning", p.js("SHOP.S.campTab") == "seeds" and p.js("SHOP.S.campSel") is None
                      and p.js("!document.querySelector('.cwarn')"))
            else:
                ghost = p.js("document.querySelector('.cghost').textContent")
                check("ghost chip 'Not in your Camp' + '0 / 5'", "Not in your Camp" in ghost and "0 / 5" in ghost, ghost)
            check("no page error", not p.js("window.__mmError || null"))
        finally:
            p.close()
    # double tap = one move; closing the sheet during the shake cancels. Both need the second release
    # inside the 0.46 s wait; when the laptop delays it past 0.35 s the try does not count (up to 3 tries)
    def timed(taps, wait, ok_fn, name):
        last = ""
        for _ in range(3):
            p = Page("state=home-boosts-short", touch=True)
            try:
                p.all_new()
                dt = p.quick_taps(taps)
                time.sleep(wait)
                c = [x for x in p.all_new() if x in UI]
                view = p.js("SHOP.S.view")
            finally:
                p.close()
            last = f"{c} {view} · releases {dt:.2f} s apart"
            if dt <= 0.35:
                check(name, ok_fn(c, view), last)
                return
        check(name + " (laptop too slow for the 0.46 s window, 3 tries)", False, last)
    timed(['.ucard[data-t="twin"] .uface', '.ucard[data-t="twin"] .uface'], 1.3,
          lambda c, v: c.count("ui_denied") == 2 and c.count("ui_swipe") == 1 and v == "camp", "double tap: two ui_denied, one move (one ui_swipe)")
    timed(['.ucard[data-t="twin"] .uface', "#hsheet-layer .hclose"], 1.0,
          lambda c, v: v == "home" and c == ["ui_denied", "ui_tap", "ui_close"], "closing Boosts during the shake cancels the move")
    # Reduce motion: no shake, 0.3 s wait, solid ring
    p = Page("state=home-boosts-short&rm=1", touch=True)
    try:
        check("Reduce motion on", p.js("SHOP.S.reduce") is True)
        p.all_new()
        p.press('.ucard[data-t="twin"] .uface', 0.02); p.release(0.06)
        sh = p.js("getComputedStyle(document.querySelector('.ucard[data-t=\"twin\"] .uface')).translate")
        time.sleep(0.75)
        ops = []
        for _ in range(5):
            ops.append(p.js("(document.querySelector('.mring')||{style:{}}).style.opacity || '1'")); time.sleep(0.12)
        check("RM: no shake, Camp after 0.3 s + 0.15 s slide, ring solid (no blink)", sh in ("none", "0px", "0px 0px") and p.js("SHOP.S.view") == "camp"
              and p.js("!!document.querySelector('.mring')") and set(ops) == {"1"}, f"shake {sh} ops {ops}")
        check("no page error", not p.js("window.__mmError || null"))
    finally:
        p.close()


def main() -> int:
    cdp.acquire()
    try:
        only = sys.argv[1] if len(sys.argv) > 1 else ""
        groups = (g_sheet_and_tabs, g_list_buy_and_scroll, g_loot_home, g_support, g_r7_shop_run, g_r7_home, g_r7_camp_cases)
        for g in (x for x in groups if only in x.__name__):
            print(g.__name__, flush=True)
            for attempt in range(2):            # shared Edge: one retry of the whole group
                mark = len(results)
                try:
                    g()
                    break
                except Exception as e:          # noqa: BLE001
                    del results[mark:]
                    print(f"  retry ({type(e).__name__}: {e})", flush=True)
                    if attempt:
                        results.append((g.__name__, False, f"{type(e).__name__}: {e}"))
    finally:
        cdp.release()
    ok = sum(1 for r in results if r[1])
    print(f"\n{ok}/{len(results)} ok")
    return 0 if ok == len(results) else 1


if __name__ == "__main__":
    sys.exit(main())
