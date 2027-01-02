/* Shop · Boosters / Support — interactive mockup (UI kit v1.1 phone + game-px content).
 *
 * Time: everything runs on MM.now() through an event queue, so a frozen ?t= or MM.seek(t)
 * (kit render.py / --seq) shows exactly what the live prototype shows at that time. Each queue
 * event runs with MM.eventT = its time, so kit tweens and Sfx.play start exactly there.
 * Content is laid out in real game px (1080 wide) inside a layer scaled to the kit phone.
 *
 * Motion and sound follow the game (Faza 2): durations and curves are kit/motion.js tokens
 * (MM.motion.T, each with its game source), Reduce motion goes through MM.motion (= UiMotion),
 * sounds are game ids from sounds.json played through kit/audio.js.
 */
(function () {
  "use strict";
  const MM = window.MM, E = window.EASE, G = window.GAME;
  const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
  const lerp = (a, b, f) => a + (b - a) * f;
  const fmt = (n) => MM.fmt(n);
  const ic = (rel) => window.svgUrl(rel);
  const h = (tag, cls, parent, html) => MM.el(tag, cls, parent, html);
  const img = (src, cls, parent) => { const i = h("img", cls || "", parent); i.src = src; i.alt = ""; return i; };
  const SCALE = 0.375;
  const M = MM.motion, TT = M.T;
  const lin = (x) => x, cubicOut = MM.ease("CUBIC", "OUT"), cubicIn = MM.ease("CUBIC", "IN");
  const backOutRM = () => MM.ease(M.trans("BACK"), "OUT");           // UiMotion.trans(BACK): CUBIC in RM
  const sfx = (id, o) => { if (window.Sfx) window.Sfx.play(id, o); };
  addEventListener("unhandledrejection", (e) => { window.__mmError = String((e.reason && e.reason.stack) || e.reason); });

  // =========================================================== clock + events
  const Q = [];
  const tweens = [];
  const renderers = new Set();
  let CUR = 0;
  const at = (t, fn) => { Q.push({ at: t, fn, i: Q.length + Math.random() }); Q.sort((a, b) => a.at - b.at || a.i - b.i); };
  const after = (d, fn) => at(CUR + d, fn);
  /** Tween: fn(eased, raw) every frame; the end is a queue event, so `done` runs at its exact time. */
  function tween(dur, fn, ease = E.cubicOut, done) {
    const tw = { t0: CUR, dur: Math.max(1e-3, dur), fn, ease, done, dead: false };
    tweens.push(tw);
    fn(ease(0), 0);
    at(CUR + tw.dur, () => {
      if (tw.dead) return;
      tw.dead = true;
      tweens.splice(tweens.indexOf(tw), 1);
      fn(ease(1), 1);
      if (done) done();
    });
    return tw;
  }
  function frame(nowT) {
    let guard = 0;
    while (Q.length && Q[0].at <= nowT + 1e-6 && guard++ < 2000) {
      const e = Q.shift(); CUR = e.at;
      const prevT = MM.eventT; MM.eventT = e.at;         // kit tweens / Sfx start at the event's time
      try { e.fn(); } catch (err) { console.error(err); } finally { MM.eventT = prevT; }
    }
    CUR = nowT;
    for (const tw of tweens) { const p = clamp((nowT - tw.t0) / tw.dur); tw.fn(tw.ease(p), p); }
    renderers.forEach((fn) => {
      try { fn(nowT); } catch (err) { console.error(err); window.__mmError = String(err && err.stack || err); }
    });
  }
  const live = () => { if (!MM.frozen) CUR = MM.now(); };
  const kill = (tw) => { if (!tw || tw.dead) return; tw.dead = true; const i = tweens.indexOf(tw); if (i >= 0) tweens.splice(i, 1); };
  /** Reduce motion: MM.motion (UiMotion) reads MM.reduceMotion; CSS reads .mm-rm. */
  function setReduce(on) {
    S.reduce = !!on;
    MM.reduceMotion = S.reduce;
    document.documentElement.classList.toggle("mm-rm", S.reduce);
    if (ph) ph.phone.classList.toggle("is-rm", S.reduce);
  }

  // =========================================================== state
  const S = {
    coins: 2420, hintOwned: false,
    // field boosts (game_state.gd season_upgrades[season] = {magnet, loot, twin, automerge}); the Shop
    // sheet and the Home Boosts sheet read and write the same levels
    lv: { magnet: 1, loot: 0, twin: 0, automerge: 1 },
    sel: { magnet: 2, loot: 1, twin: 1, automerge: 2 },
    stash: { tulip: 7, sunflower: 12, pumpkin: 11, clover: 9, daisy: 6, buttercup: 4 },
    seeds: { clover: 14, daisy: 9, buttercup: 6, tulip: 3, sunflower: 2 },
    view: "shop", route: null, miss: null,
    loot: { need: 40, flower: "pumpkin", season: "Frost Orchard", seasonFlower: "crystal_peony", step: 0, allOpen: false },
    iap: false, freeCoins: true, fc: { state: "ready", left: 3, daily: 3, amount: 40 },
    removeAds: false, starter: false, example: false,
    tab: "boosters", confirm: null, bought: null, busy: null, restoring: false,
    reduce: MM.reduceMotion,
  };
  // Loot Burst art (ui-capture branch): the season whose ★3 flower the burst gives
  const LOOT_ART = { pumpkin: "art/loot_burst_country_bloom.svg", crystal_peony: "art/loot_burst_frost_orchard.svg" };
  // the Loot Burst goal counts the same ★3 flowers the Camp shows (Harvest Pumpkin for Frost Orchard)
  Object.defineProperty(S.loot, "have", { get: () => S.stash.pumpkin, set: (v) => { S.stash.pumpkin = v; }, enumerable: true });
  // Auto Merge level is S.lv.automerge (older states set amLevel / amSel)
  Object.defineProperty(S, "amLevel", { get: () => S.lv.automerge, set: (v) => { S.lv.automerge = v; }, enumerable: true });
  Object.defineProperty(S, "amSel", { get: () => S.sel.automerge, set: (v) => { S.sel.automerge = v; }, enumerable: true });
  const AM_SEC = [0, 8, 6, 4, 2];
  // display names from seasons.json (Country Bloom roster)
  const FLOWER_NAME = { tulip: "Barn Tulip", sunflower: "Sunfence", pumpkin: "Harvest Pumpkin", crystal_peony: "Crystal Peony",
    clover: "Meadow Clover", daisy: "Field Daisy", buttercup: "Buttercup Lane" };

  // ---- field boosts (round 7): one table, same for Shop and Home
  // names ui_camp.gd:748 BOOST_NAMES; text upgrade_card.gd:23-28; effect main_menu.gd:721-739 _effect_parts
  const TRACKS = {
    magnet: { name: "Magnet", sub: "Pulls nearby pickups to Pip", label: "Reach", vals: [40, 95, 150, 205, 260], fmt: (v) => String(v), iconBg: "#FDE3DE", where: "Run" },
    loot: { name: "Loot Boost", sub: "More coins & seeds every run", label: "Loot", vals: [1, 1.25, 1.5, 1.75, 2], fmt: (v) => "×" + (Number.isInteger(v) ? v.toFixed(1) : String(v)), iconBg: "#F1E6DA", where: "Run" },
    twin: { name: "Twin Seeds", sub: "A seed can drop as a pair", label: "Pairs", vals: [0, 8, 16, 24, 32], fmt: (v) => v + "%", iconBg: "#E2F3E8", where: "Run" },
    automerge: { name: "Auto Merge", sub: "Merges a matching pair for you", label: "Timer", vals: [0, 8, 6, 4, 2], fmt: (v) => (v ? v + "s" : "Off"), iconBg: "#DCF0F0", where: "Arena" },
  };
  const TRACK_ORDER = ["magnet", "loot", "twin", "automerge"];            // game_state.gd:3146 UPGRADE_TRACKS
  // ui_camp.gd:101-120: the index is the CURRENT level (0-3); slot 0/1 = the season's ★2 flowers, 2 = its ★3
  const UP_FLOWER_COSTS = [5, 10, 2, 5], UP_FLOWER_SLOT = [0, 1, 2, 2], UP_COIN_COST = [100, 250, 500, 800];
  const SEASON_SLOTS = { country_bloom: ["tulip", "sunflower", "pumpkin"] };  // boost_price_smoke.gd:10-23
  const SEED_COIN = { 1: 1, 2: 2, 3: 4 }, FLOWER_COIN = { 1: 5, 2: 10, 3: 20 };   // game_state.gd:62-64 exchange
  /** Next level's price and what is missing (game_state.gd:3180-3199 upgrade_shortfall). */
  function trackCost(track) {
    const l = S.lv[track];
    if (l >= 4) return null;
    const f = SEASON_SLOTS.country_bloom[UP_FLOWER_SLOT[l]], n = UP_FLOWER_COSTS[l], c = UP_COIN_COST[l];
    const have = S.stash[f] || 0;
    return { track, level: l + 1, coins: c, flower: f, n, have, needF: Math.max(0, n - have), needC: Math.max(0, c - S.coins),
      flowers: [{ type: f, n, miss: have < n, need: n - have }] };
  }
  const isShort = (c) => !!c && (c.needF > 0 || c.needC > 0);

  // Booster catalog — a new booster is one row here (+ a preview scenario if it has a sheet).
  const SECTIONS = [
    { id: "arena", title: "Arena helpers", icon: "ui/arena/icon_target.svg" },
    { id: "run", title: "Run boosts", icon: "ui/chrome/icon_seed.svg" },
    { id: "season", title: "Season boosts", icon: "ui/chrome/icon_flower.svg" },
  ];
  const BOOSTERS = [
    { id: "merge_hint", section: "arena", kind: "once", name: "Merge Hint", sub: "Marks the closest match", price: 1500, preview: "hint", icon: "ui/arena/icon_target.svg", iconBg: "#DCF5EC" },
    { id: "auto_merge", section: "arena", kind: "levels", track: "automerge", name: "Auto Merge", sub: "Merges a matching pair for you", preview: "auto", icon: "ui/arena/icon_auto_merge.svg", iconBg: "#DCF0F0" },
    { id: "example", section: "arena", kind: "stock", name: "Example booster", sub: "How a booster with stock looks", price: 500, preview: null, icon: "ui/chrome/icon_special.svg", demo: true },
    { id: "magnet", section: "run", kind: "levels", track: "magnet", name: "Magnet", sub: "Pulls nearby pickups to Pip", preview: "run" },
    { id: "loot_boost", section: "run", kind: "levels", track: "loot", name: "Loot Boost", sub: "More coins & seeds every run", preview: "run" },
    { id: "twin_seeds", section: "run", kind: "levels", track: "twin", name: "Twin Seeds", sub: "A seed can drop as a pair", preview: "run" },
    { id: "loot_burst", section: "season", kind: "repeat", name: "Loot Burst", sub: "", price: 1000, preview: null },
  ];
  const boosterOf = (track) => BOOSTERS.find((b) => b.track === track);
  /** What a level does, in the words of the preview (numbers = the game's, main_menu.gd:721-739). */
  function levelText(tr, l) {
    const v = TRACKS[tr].vals[l];
    return tr === "automerge" ? `every ${v}s` : tr === "magnet" ? `reach ${v}` : tr === "twin" ? `${v}% pairs` : `loot ${TRACKS.loot.fmt(v)}`;
  }
  /** Level button small line: "every 8s" / "reach 95" / "8%" / "×1.25" */
  const lvlSmall = (tr, l) => (tr === "automerge" ? `every ${AM_SEC[l]}s` : tr === "magnet" ? `reach ${TRACKS.magnet.vals[l]}` : tr === "twin" ? `${TRACKS.twin.vals[l]}%` : TRACKS.loot.fmt(TRACKS.loot.vals[l]));
  function previewSay(tr, sel, lv) {
    const now = lv ? (tr === "automerge" ? `every ${AM_SEC[lv]}s` : tr === "magnet" ? `reach ${TRACKS.magnet.vals[lv]}` : tr === "twin" ? `${TRACKS.twin.vals[lv]}%` : TRACKS.loot.fmt(TRACKS.loot.vals[lv]))
      : tr === "magnet" ? `reach ${TRACKS.magnet.vals[0]}` : "off";
    const what = tr === "automerge" ? `a pair every ${AM_SEC[sel]}s` : tr === "magnet" ? `reach ${TRACKS.magnet.vals[sel]}` :
      tr === "twin" ? `${TRACKS.twin.vals[sel]}% of seeds drop as a pair` : `loot ${TRACKS.loot.fmt(TRACKS.loot.vals[sel])} at run end`;
    return `Preview: Lv ${sel}, ${what} · Now <b>${now}</b>`;
  }
  const SHEET_SUB = { automerge: "Merges a matching pair for you, in the Arena", magnet: "Pulls nearby pickups to Pip, in runs",
    twin: "A seed can drop as a pair, in runs", loot: "More coins & seeds at the end of every run" };
  /** Boost icon like UpgradeCard._draw_glyph (upgrade_card.gd:223-304), as HTML in a 120 px box. */
  function glyph(track) {
    if (track === "automerge") return `<img class="g-am" src="${ic("ui/arena/icon_auto_merge.svg")}" alt="">`;
    if (track === "magnet") {
      // horseshoe opening up: ink 26 under red #E8665A 18, r 22, legs 20, tips #DCE3E8, three pull dashes
      const cx = 60, cy = 70, r = 22, leg = 20;
      const d = `M ${cx - r} ${cy - leg} L ${cx - r} ${cy} A ${r} ${r} 0 0 0 ${cx + r} ${cy} L ${cx + r} ${cy - leg}`;
      return `<svg viewBox="0 0 120 120"><path d="${d}" fill="none" stroke="#2D3436" stroke-width="26"/><path d="${d}" fill="none" stroke="#E8665A" stroke-width="18"/>` +
        [cx - r, cx + r].map((x) => `<rect x="${x - 13}" y="${cy - leg - 16}" width="26" height="16" fill="#DCE3E8" stroke="#2D3436" stroke-width="3"/>`).join("") +
        [[44, 18, 40, 8], [60, 14, 60, 4], [76, 18, 80, 8]].map(([a, b, c, e]) => `<path d="M ${a} ${b} L ${c} ${e}" stroke="#2D3436" stroke-width="5" stroke-linecap="round"/>`).join("") + `</svg>`;
    }
    if (track === "loot") {
      return `<svg viewBox="0 0 120 120"><path d="M 30 98 Q 24 62 46 52 L 74 52 Q 96 62 90 98 Q 60 106 30 98 Z" fill="#D9A066" stroke="#2D3436" stroke-width="4"/>` +
        `<path d="M 44 52 L 40 34 Q 60 26 80 34 L 76 52 Z" fill="#D9A066" stroke="#2D3436" stroke-width="4"/><rect x="40" y="46" width="40" height="10" rx="4" fill="#9B6A3C" stroke="#2D3436" stroke-width="3"/></svg>` +
        `<img class="g-coin" src="${ic("ui/chrome/icon_coin.svg")}" alt="">`;
    }
    return `<img class="g-sa" src="${ic("ui/chrome/icon_seed.svg")}" alt=""><img class="g-sb" src="${ic("ui/chrome/icon_seed.svg")}" alt="">`;
  }
  const visibleBooster = (b) => (b.id === "example" ? S.example : b.id === "loot_burst" ? !S.loot.allOpen : true);

  // =========================================================== mount
  let ph, gp, ov, pages = {}, tabsRow, sheet = null, needEl = null, toastEl = null;
  let OVH = 2400;
  function mount() {
    ph = MM.phone.mount({ tab: S.view, coins: S.coins, onTab: (id) => { live(); goView(id, { navSet: false }); },
      seeds: Object.values(S.seeds).reduce((a, b) => a + b, 0), flowers: Object.values(S.stash).reduce((a, b) => a + b, 0) });
    pageH = ph.page.clientHeight / SCALE;
    gp = h("div", "gp", ph.page);
    gp.style.height = pageH + "px";
    gp.style.transform = `scale(${SCALE})`;
    OVH = ph.phone.clientHeight / SCALE;
    ov = h("div", "ov", ph.layer);
    ov.style.height = OVH + "px";
    ov.style.transform = `scale(${SCALE})`;
    buildTabs();
    const pg = h("div", "", gp); pg.id = "pages";
    pages.boosters = h("section", "page", pg);
    pages.support = h("section", "page hidden", pg);
    pages.seasons = h("section", "page hidden", pg);
    pages.looks = h("section", "page hidden", pg);
    for (const k of ["seasons", "looks"]) {
      h("div", "note", pages[k], `<span class="i">i</span><span>The ${k === "seasons" ? "Seasons" : "Looks"} tab is in its own mockup (mock-shop-${k}).</span>`);
    }
    for (const k in pages) enableDragScroll(pages[k]);
    buildBoosters();
    buildSupport();
    buildViews();
    // confirm bar: 1 -> 0 linear over T_CONFIRM_TIMEOUT (shop_buy_button.gd:77); also in Reduce motion
    renderers.add((n) => {
      if (!S.confirm) return;
      const k = clamp(1 - (n - S.confirmAt) / TT.confirm.sec);
      document.querySelectorAll(".buy.confirm .cbar").forEach((b) => { b.style.scale = `${k.toFixed(4)} 1`; });
    });
    // bench (tools/bench.py): JS time of one frame when window.__bench is an array
    MM.onFrame((n) => {
      if (!window.__bench) { frame(n); return; }
      const t = performance.now(); frame(n); window.__bench.push(performance.now() - t);
    });
  }
  window.SHOP = { S, frame, at, after, get CUR() { return CUR; } };
  /** Bench actions: start a scripted interaction now (live clock), same taps as the videos. */
  SHOP.act = (name) => {
    live();
    const page = () => pages[S.tab];
    const A = {
      hint: () => demoTap('[data-b="merge_hint"] .vig'),
      auto4: () => { S.amSel = 4; demoTap('[data-b="auto_merge"] .vig'); },
      loot: () => { demoTap('[data-b="loot_burst"] .buy'); after(0.4, () => demoTap('[data-b="loot_burst"] .buy')); },
      reward: () => { selectTab("support"); after(0.4, () => demoTap(".fc")); },
      magnet4: () => { S.sel.magnet = 4; demoTap('[data-b="magnet"] .vig'); },
      twin4: () => { S.sel.twin = 4; demoTap('[data-b="twin_seeds"] .vig'); },
      loot4: () => { S.sel.loot = 4; demoTap('[data-b="loot_boost"] .vig'); },
      homeBoosts: () => { goView("home"); after(0.5, () => demoTap(".bt-tile")); },
      route: () => demoTap('.ucard[data-t="twin"] .uface'),
      scroll: () => {            // drag-scroll the list down and back, 4 s (4 cards so it scrolls on 20:9 too)
        if (!S.example) { S.example = true; buildBoosters(); }
        const pg = page(), max = pg.scrollHeight - pg.clientHeight, t0 = CUR;
        const fn = (n) => { const p = clamp((n - t0) / 4); pg.scrollTop = max * Math.sin(Math.PI * p); if (p >= 1) renderers.delete(fn); };
        renderers.add(fn);
      },
    };
    A[name]();
  };

  // =========================================================== press handling: action on release; outside a list the tap sound plays on press (kit ui.tapSound)
  /** snd = tap sound id, or a function that returns it by state (tap_sfx / _tap_sound()); "" = silent, the action plays its own.
   *  Outside a list (.page): sound on pointerdown, action on release (kit components.js:45-50).
   *  In a list: sound and action on release; the touch goes on to the list's drag-scroll (hub_pressable.gd:79-101). */
  function onTap(el, fn, pressEl, snd) {
    el._tap = fn;
    el._press = pressEl || el;
    el._snd = () => (typeof snd === "function" ? snd() : snd || "");
    let sx = 0, sy = 0, down = false, pre = false;
    el.addEventListener("pointerdown", (e) => {
      if (e._mmTap || e.button !== 0) { down = false; return; }   // the deepest onTap takes the tap (button before its card)
      e._mmTap = true; down = true; sx = e.clientX; sy = e.clientY; (el._press).classList.add("pressed");
      pre = !el.closest(".page");
      if (pre) { e.stopPropagation(); const id = el._snd(); if (id) sfx(id); }
    });
    el.addEventListener("pointermove", (e) => { if (down && !pre && Math.hypot(e.clientX - sx, e.clientY - sy) > 12 * gp.getBoundingClientRect().width / 1080) { down = false; el._press.classList.remove("pressed"); } });   // DragScroll.TAP_SLOP 12 game px, only in a list (drag_scroll.gd:7)
    el.addEventListener("pointerleave", () => { down = false; el._press.classList.remove("pressed"); });
    el.addEventListener("pointerup", () => {          // no stopPropagation: the list's drag-scroll must see the release (B4)
      el._press.classList.remove("pressed");
      if (!down) return; down = false;
      live();
      if (!pre) { const id = el._snd(); if (id) sfx(id); }
      fn();
    });
  }
  function enableDragScroll(page) {
    let y0 = 0, x0 = 0, s0 = 0, drag = false, on = false;
    page.addEventListener("pointerdown", (e) => { drag = true; on = false; x0 = e.clientX; y0 = e.clientY; s0 = page.scrollTop; });
    addEventListener("pointermove", (e) => { if (!drag) return; const k = gp.getBoundingClientRect().width / 1080, dx = (e.clientX - x0) / k, dy = (e.clientY - y0) / k; if (!on) { if (Math.abs(dy) <= 12) { if (Math.abs(dx) > 24) drag = false; return; } if (Math.abs(dy) < Math.abs(dx) * 1.2) { drag = false; return; } on = true; } page.scrollTop = s0 - dy; });   // TouchScroller: 12 game px threshold, axis 1.2 (touch_scroller.gd:105-122)
    addEventListener("pointerup", () => { drag = false; });
  }
  /** Element centre in overlay game px. */
  function ovPos(el, ax = 0.5, ay = 0.5) {
    const o = ov.getBoundingClientRect(), r = el.getBoundingClientRect();
    const k = o.width / 1080;
    return { x: (r.left + r.width * ax - o.left) / k, y: (r.top + r.height * ay - o.top) / k, w: r.width / k, h: r.height / k };
  }
  /** Scripted tap (videos): touch dot + press flash + the element's own handler. */
  function demoTap(sel) {
    const hit = typeof sel === "string" ? document.querySelector(sel) : sel;
    let el = hit;
    while (el && !el._tap) el = el.parentElement;   // like a real tap: the nearest handler up the tree
    if (!el) { window.__mmError = "demoTap: no target " + sel; return; }
    const p = ovPos(hit);
    const dot = h("div", "touch", ov);
    dot.style.left = p.x + "px"; dot.style.top = p.y + "px";
    tween(0.45, (f, raw) => { dot.style.transform = `scale(${lerp(0.6, 1.15, f)})`; dot.style.opacity = (1 - raw).toFixed(3); }, E.cubicOut, () => dot.remove());
    el._press.classList.add("pressed");
    const pre = !el.closest(".page"), snd = () => { const id = el._snd(); if (id) sfx(id); };
    if (pre) snd();                                  // like a real press: outside a list the sound comes on press
    after(0.12, () => { el._press.classList.remove("pressed"); if (!pre) snd(); el._tap(); });
  }

  // =========================================================== tabs (awning)
  const TAB_IDS = [["seasons", "Seasons"], ["looks", "Looks"], ["boosters", "Boosters"], ["support", "Support"]];
  function buildTabs() {
    const t = h("nav", "", gp); t.id = "tabs";
    const W = 1080, svg = MM.svgEl("svg", { class: "awning", viewBox: `0 0 ${W} 172`, preserveAspectRatio: "none" }, t);
    for (let x = 0, i = 0; x < W; x += 60, i++) MM.svgEl("rect", { x, y: 0, width: 60, height: 150, fill: i % 2 ? "#FFF8F0" : "#A8E6CF" }, svg);
    for (let x = 0, i = 0; x < W + 60; x += 60, i++) MM.svgEl("circle", { cx: x + 30, cy: 150, r: 30, fill: i % 2 ? "#FFF8F0" : "#A8E6CF", stroke: "#2D3436", "stroke-width": 4 }, svg);
    MM.svgEl("rect", { x: 0, y: 0, width: W, height: 150, fill: "none" }, svg);
    // ShopTabBar: white slots, one peach thumb that slides (0.2 s CUBIC OUT), labels on top
    const slots = h("div", "row slots", t);
    for (let i = 0; i < TAB_IDS.length; i++) h("span", "slot", slots);
    tabThumb = h("div", "thumb", t);
    tabsRow = h("div", "row", t);
    for (const [id, label] of TAB_IDS) {
      const b = h("button", "tab" + (id === S.tab ? " on" : ""), tabsRow, label);
      b.dataset.tab = id;
      onTap(b, () => selectTab(id), null, "ui_tab");   // ShopTab.tap_sfx = "ui_tab" (shop_tab_bar.gd:137)
    }
    setThumb(tabIndex(S.tab) * TAB_STEP);
  }
  const TAB_STEP = (1032 - 36) / 4 + 12;     // slot width + gap (game px)
  let tabThumb = null, thumbX = 0, thumbTw = null;
  const tabIndex = (id) => TAB_IDS.findIndex((x) => x[0] === id);
  function setThumb(x) { thumbX = x; if (tabThumb) tabThumb.style.translate = `${x.toFixed(1)}px 0`; }
  /** Shop tab (shop_screen.gd:340, shop_tab_bar.gd:64): thumb slides, old page alpha -> 0, new page
   *  alpha 0 -> 1 and x +-48 -> 0, all CUBIC OUT T_TAB 0.2 s. The game does not pass this through
   *  UiMotion.dur; Reduce motion keeps the fade and drops the slide (kit A.tabSwitch). */
  function selectTab(id) {
    if (id === S.tab) return;
    const old = S.tab, dir = tabIndex(id) > tabIndex(old) ? 1 : -1;
    S.tab = id;
    tabsRow.querySelectorAll(".tab").forEach((b) => b.classList.toggle("on", b.dataset.tab === id));
    clearNeed(); S.confirm = null;
    const pOld = pages[old], pNew = pages[id];
    pNew.classList.remove("hidden");
    const x0 = thumbX, x1 = tabIndex(id) * TAB_STEP, d = TT.tab.sec, slide = M.shake(TT.tab.slide);
    kill(thumbTw);
    thumbTw = tween(d, (f) => setThumb(lerp(x0, x1, f)), cubicOut);
    tween(d, (f) => {
      pOld.style.opacity = (1 - f).toFixed(3);
      pNew.style.opacity = f.toFixed(3);
      pNew.style.translate = `${(dir * slide * (1 - f)).toFixed(1)}px 0`;
    }, cubicOut, () => { pOld.classList.add("hidden"); pOld.style.opacity = ""; pNew.style.opacity = ""; pNew.style.translate = ""; });
    refresh();
  }

  // =========================================================== buy button
  /** Tap sound of a buy button by state (shop_buy_button.gd:176-182 _tap_sound): buy → ui_tap; confirm and owned
   *  are silent (the purchase plays its own); short and "na" play ui_denied in the action (_emit_clicked :166-171). */
  const buySnd = (btn) => () => (btn._state === "coins.buy" || btn._state === "money.buy" ? "ui_tap" : btn._state === "play" ? "ui_play" : "");
  /** cfg: {state, coins, flowers:[{type,n,miss}], label, money} */
  function setBuy(btn, cfg) {
    const key = JSON.stringify(cfg);
    if (btn._key === key) return;
    const prevState = btn._state;
    btn._key = key; btn._state = cfg.state;
    btn.className = "buy " + (btn.classList.contains("big") ? "big " : "") + (btn.classList.contains("uface") ? "uface " : "") + ({ "coins.buy": "", "coins.confirm": "confirm", "coins.short": "short", "money.buy": "money", "money.busy": "busy", "money.dim": "dim", owned: "owned", bought: "owned bought", na: "na", play: "play" }[cfg.state] || "");
    let html = "";
    const coin = (cls = "coin") => `<img class="${cls}" src="${ic("ui/chrome/icon_coin.svg")}" alt="">`;
    const fl = (f) => `<img class="fl${f.miss ? " miss" : ""}" style="background:${G.rarity[f.type] === 3 ? "#FFDB80" : "#DCC2FB"}" src="${window.flowerUrl(f.type, 3)}" alt="">`;
    switch (cfg.state) {
      case "coins.buy": case "coins.short":
        if (cfg.flowers) for (const f of cfg.flowers) html += `${fl(f)}<span class="${f.miss ? "" : "have"}">${f.n}</span><span class="sep"></span>`;
        html += `${coin()}<span>${fmt(cfg.coins)}</span>`; break;
      case "coins.confirm":
        html = `<img class="ck" src="${ic("ui/chrome/check_ink.svg")}" alt="">`;
        if (cfg.flowers) for (const f of cfg.flowers) html += `${fl(f)}<span>${f.n}</span>`;
        html += `${coin()}<span>${fmt(cfg.coins)}</span><i class="cbar"></i>`; break;
      case "money.buy": case "money.dim": html = `<span>${cfg.money}</span>`; break;
      case "money.busy": html = `<span class="dots"><i></i><i></i><i></i></span>`; break;
      case "owned": html = `<img class="ck" src="${ic("ui/chrome/check_ink.svg")}" alt=""><span>${cfg.label}</span>`; break;
      case "bought": html = `<img class="ck" src="${ic("ui/chrome/check_ink.svg")}" alt=""><span>${cfg.label}</span><i class="ring"></i>`; break;
      case "na": html = `<img src="${ic("ui/chrome/icon_lock_ink.svg")}" alt=""><span>Not available</span>`; break;
      case "play": html = `<img class="home" src="${ic("ui/chrome/tab_home.svg")}" alt=""><span>Open on Home</span>`; break;
    }
    btn.innerHTML = html;
    if (cfg.state === "money.busy") animateDots(btn);
    if (cfg.state === "bought") ringOut(btn);
    // every state change pops 1 -> 1.06 -> 1, BACK OUT 0.088 + 0.132 s (shop_buy_button.gd:195);
    // "Yours" -> owned does not (kit render(..., {pop: false})); Reduce motion: peak 1 -> no pop
    if (prevState && prevState !== cfg.state && prevState !== "bought") statePop(btn);
  }
  function statePop(el) {
    const pk = M.peak(TT.pop.peak);
    if (pk === 1) return;
    kill(el._popTw);
    const up = TT.pop.up, all = TT.pop.up + TT.pop.down, bo = backOutRM();
    el._popTw = tween(all, (_, p) => {
      const t = p * all;
      el.style.scale = (t < up ? lerp(1, pk, bo(t / up)) : lerp(pk, 1, bo((t - up) / TT.pop.down))).toFixed(4);
    }, lin, () => { el.style.scale = ""; });
  }
  /** Bought: ring from the button centre, r = h * 0.3 -> 1.6, 12 px #FFF5D1, alpha 1 - k, CUBIC OUT
   *  0.42 s (ui_coin_price.gd:48-55, 160). UiMotion.fx() = false -> no ring. */
  function ringOut(btn) {
    const ring = btn.querySelector(".ring");
    if (!ring) return;
    if (!M.fx()) { ring.remove(); return; }
    const bh = btn.offsetHeight;
    tween(TT.ring.sec, (f) => {
      const d = bh * 2 * lerp(TT.ring.from, TT.ring.to, f);
      ring.style.width = ring.style.height = d.toFixed(1) + "px";
      ring.style.opacity = (1 - f).toFixed(3);
    }, cubicOut, () => ring.remove());
  }
  // the ONE loop of the shop: three dots while the store / ad answers. Alpha only, 0.3 -> 1 by a
  // cosine, period T_BUSY_DOT 0.9 s, each dot 0.15 s later (kit .mm-busy); Reduce motion: still 0.65
  function animateDots(host) {
    const dots = [...host.querySelectorAll(".dots i")];
    const fn = (n) => {
      if (!host.isConnected || !host.querySelector(".dots")) { renderers.delete(fn); return; }
      dots.forEach((d, i) => {
        const p = (n - i * 0.15) / TT.busy.sec;
        d.style.opacity = (S.reduce ? 0.65 : 0.3 + 0.35 * (1 - Math.cos(2 * Math.PI * p))).toFixed(3);
      });
    };
    renderers.add(fn);
  }
  /** Not enough: 5 linear steps of 0.064 s, x -12 / 12 / -8 / 8 / 0 (shop_buy_button.gd:147); RM: none. */
  function shake(el) {
    if (!M.fx()) return;
    const xs = [0].concat(TT.shake.xs), st = TT.shake.step;
    tween(st * TT.shake.xs.length, (_, p) => {
      const u = p * TT.shake.xs.length, i = Math.min(xs.length - 2, Math.floor(u));
      el.style.translate = `${lerp(xs[i], xs[i + 1], u - i).toFixed(1)}px 0`;
    }, lin, () => { el.style.translate = ""; });
  }
  /** "Need ..." bubble (need_coins_bubble.gd): 0.9 -> 1 BACK OUT 0.15 s from the tail, lives 1.6 s,
   *  then goes at once. Reduce motion: from_scale 1 -> appears without growing. */
  function showNeed(btn, text) {
    clearNeed();
    const p = ovPos(btn, 0.5, 0);
    needEl = h("div", "need", ov, text);
    const w = needEl.offsetWidth;
    const left = clamp(p.x - w / 2, 24, 1056 - w);
    needEl.style.left = left + "px";
    needEl.style.top = (p.y - 110) + "px";
    const tail = clamp(p.x - left, 40, w - 40);
    needEl.style.setProperty("--tail", tail.toFixed(1) + "px");
    needEl.style.transformOrigin = `${tail.toFixed(1)}px 100%`;
    const me = needEl, fs = M.from_scale(TT.need.from);
    if (fs !== 1) tween(TT.need.in, (f) => { me.style.scale = lerp(fs, 1, f).toFixed(4); }, backOutRM(), () => { me.style.scale = ""; });
    after(TT.need.life, () => { if (needEl === me) clearNeed(); });
  }
  function clearNeed() { if (needEl) { needEl.remove(); needEl = null; } }
  /** Shop _Toast (shop_screen.gd:979): system pill with the mint check, alpha only — in 0.2 s,
   *  holds 1.6 s, out 0.25 s, linear, no sound. The game does not run it through UiMotion. */
  function toast(text) {
    if (toastEl) toastEl.remove();
    const t = toastEl = h("div", "toast", ov, `<span class="d"><img src="${ic("ui/chrome/check_ink.svg")}" alt=""></span><span>${text}</span>`);
    const navTop = ph.nav ? ovPos(ph.nav, 0.5, 0).y : OVH;
    t.style.top = (navTop - 150) + "px";
    t.style.left = (540 - t.offsetWidth / 2) + "px";
    const ST = TT.shopToast;
    t.style.opacity = "0";
    tween(ST.in, (f) => { t.style.opacity = f.toFixed(3); }, lin);
    after(ST.in + ST.hold, () => {
      if (toastEl !== t) return;
      tween(ST.out, (f) => { t.style.opacity = (1 - f).toFixed(3); }, lin, () => { t.remove(); if (toastEl === t) toastEl = null; });
    });
  }
  /** Coin chip like the hub: a spend jumps at once and drops a pink "−N" under the chip; a gain
   *  counts up (coin_count_up.gd) unless the coins are still flying (opts.later). */
  function setCoins(to, opts = {}) {
    const from = S.coins; S.coins = to;
    if (opts.instant) { ph.coinChip.setValue(to); return; }
    if (to < from) { ph.coinChip.setValue(to); spendPop(from - to); }
    else if (to > from && !opts.later) ph.coinChip.countTo(to);
  }
  /** "−N" (float_pop.gd:111 ANIM.pop_spend): y +60 px and alpha -> 0, CUBIC IN 0.6 s. */
  function spendPop(amount) {
    const p = ovPos(ph.coinChip, 0.5, 1);
    const pop = h("div", "spend-pop", ov, `<img src="${ic("ui/chrome/icon_coin.svg")}" alt="">−${fmt(amount)}`);
    pop.style.left = p.x + "px"; pop.style.top = (p.y + 5) + "px";
    tween(TT.spend.sec, (f) => { pop.style.translate = `-50% ${(TT.spend.dy * f).toFixed(1)}px`; pop.style.opacity = (1 - f).toFixed(3); }, cubicIn, () => pop.remove());
  }

  // =========================================================== purchase logic
  /** Coin purchase like ShopBuyButton: tap 1 = ui_tap, confirm + 3 s bar; tap 2 = silent tap,
   *  then the purchase sound (coins_spend, or the act's own sound), coins jump, "−N".
   *  Short = ui_denied, shake, "Need ..." bubble, coin chip pulse (shop_buy_button.gd:169, shop_screen.gd:579). */
  function coinFlow(id, price, btn, grant, flowers, opt = {}) {
    if (S.bought && S.bought.id === id) return;
    clearNeed();
    const missF = (flowers || []).filter((f) => f.miss);
    if (S.coins < price || missF.length) {
      S.confirm = null; refresh();
      sfx("ui_denied");
      shake(btn);
      if (S.coins < price) ph.coinChip.pulse();
      const parts = [];
      for (const f of missF) parts.push(`${f.need} more ${FLOWER_NAME[f.type]}`);
      if (S.coins < price) parts.push(`${fmt(price - S.coins)} more coins`);
      showNeed(btn, "Need " + parts.join(" + "));
      return;
    }
    if (S.confirm !== id) {
      S.confirm = id; const stamp = CUR; S.confirmAt = stamp; refresh();
      after(TT.confirm.sec, () => { if (S.confirm === id && S.confirmAt === stamp) { S.confirm = null; refresh(); } });
      return;
    }
    S.confirm = null;
    sfx(opt.sound || "coins_spend");              // audio_manager.gd:106 (+ haptic 25 ms on the phone)
    setCoins(S.coins - price);
    grant();
    refresh();
  }
  /** One-time buys and upgrades show "✓ Yours" + ring for T_BUYING 0.6 s (shop_buy_button.gd:95). */
  function markBought(id, label) {
    const bt = S.bought = { id, label, at: CUR };
    after(TT.buying.sec, () => { if (S.bought === bt) { S.bought = null; refresh(); } });
  }
  const boughtCfg = (id) => (S.bought && S.bought.id === id ? { state: "bought", label: S.bought.label } : null);
  const amCost = () => trackCost("automerge");
  function buyHint(btn) {
    // like a coin look (shop_screen.gd:540): coins_spend, "✓ Yours" + ring, no toast
    coinFlow("merge_hint", 1500, btn, () => { S.hintOwned = true; markBought("merge_hint", "Yours"); });
  }
  /** Next level of a field boost from the Shop (card or preview sheet). Short of flowers or coins:
   *  ui_denied + shake, then to Camp (FIX-TEL-9d, never the Shop). Enough: the Shop's two taps, then
   *  the same act as the Boosts sheet on Home (main_menu.gd:871): upgrade (+ haptic 25), no toast. */
  function buyTrack(track, btn) {
    const c = trackCost(track);
    if (!c) return;
    const id = boosterOf(track).id;
    if (isShort(c)) { S.confirm = null; refresh(); missingToCamp(track, btn); return; }
    coinFlow(id, c.coins, btn, () => grantTrack(track, c), c.flowers, { sound: "upgrade" });
  }
  function grantTrack(track, c) {
    for (const f of c.flowers) S.stash[f.type] -= f.n;
    S.lv[track] = c.level;
    S.sel[track] = Math.min(4, c.level + 1);
    markBought(boosterOf(track).id, `Lv ${c.level}`);
    if (sheet && sheet.track === track) restartPreview(sheet, S.sel[track]);
  }
  const buyAuto = (btn) => buyTrack("automerge", btn);
  function buyLoot(btn) {
    if (btn._state === "play") return openOnHome();
    coinFlow("loot_burst", 1000, btn, () => lootGrant());
  }
  /** Goal reached (owner B3 B, 2026-12-28): the button leads to Home, same as Seasons "Open on Home"
   *  (S1): ui_play comes from the tap (buySnd). The game switches to Home and the player opens the
   *  season there; the mockup has no Home, so a silent Shop toast says where it goes. */
  function openOnHome() {
    toast(`Opening ${S.loot.season} on Home`);
  }
  function buyExample(btn) {
    coinFlow("example", 500, btn, () => { S.exampleCount = (S.exampleCount || 3) + 1; toast("+1 Example booster"); });
  }
  /** Loot Burst today (shop_screen.gd:704-715): coins_spend, "−N", the card refreshes (bar and count
   *  jump), Shop toast "+5 <flower>". No flight and no unlock here: the player opens the season on
   *  Home (season_stage.gd _unlock). The card stays on the same season until then (boosters.gd:62). */
  function lootGrant() {
    const L = S.loot;
    L.have += 5;
    toast(`+5 ${FLOWER_NAME[L.flower]}`);
  }

  // =========================================================== Boosters tab
  const cards = {};
  function buildBoosters() {
    const page = pages.boosters;
    page.innerHTML = "";
    for (const sec of SECTIONS) {
      const list = BOOSTERS.filter((b) => b.section === sec.id && visibleBooster(b));
      if (!list.length) continue;
      const head = h("div", "sec" + (sec.id !== SECTIONS[0].id ? " later" : ""), page);
      head.dataset.sec = sec.id;
      const i = h("div", "ic", head); img(ic(sec.icon), "", i);
      h("h3", "", head, sec.title);
      for (const b of list) page.appendChild(buildCard(b));
    }
    h("div", "", page).style.height = "40px";
    refresh();
  }
  const rebuildBoosters = () => buildBoosters();

  function buildCard(b) {
    const card = h("div", "card");
    card.dataset.b = b.id;
    cards[b.id] = card;
    if (b.id === "loot_burst") return buildLootCard(card);
    const vig = h("div", "vig", card);
    if (b.preview === "run") {
      // still of the mini run (js/run.js) at Lv 2, a moment that shows the boost; no loop on the list (FPS § 9)
      vig.classList.add("run");
      const stage = new window.RunStage(vig, { kind: b.track, card: true, W: 1080, H: 330, pipY: 236, level: 2, align: "xMidYMid slice" });
      stage.render(0);
      h("div", "pv", vig, "<i></i>Preview");
    } else if (b.preview) {
      const stage = new window.ArenaStage(vig, { kind: b.preview === "hint" ? "card-hint" : "card-auto", W: 980, H: 300, meadowY: 230, align: "xMidYMid slice" });
      stage.render(0);
      h("div", "pv", vig, "<i></i>Preview");
    } else {
      // stock example: meadow + icon
      const st = new window.ArenaStage(vig, { kind: "card-hint", W: 980, H: 300, meadowY: 230, align: "xMidYMid slice" });
      st.lChips.style.display = "none"; st.lMark.style.display = "none"; st.lFinger.style.display = "none";
      st.render(0);
      const d = h("div", "", vig);
      Object.assign(d.style, { position: "absolute", left: "50%", top: "50%", width: "190px", height: "190px", margin: "-95px 0 0 -95px", borderRadius: "50%", background: "#FFF8F0", border: "6px solid #2D3436", display: "grid", placeItems: "center" });
      img(ic(b.icon), "", d).style.width = "120px";
      card._count = h("div", "count", vig, "×3");
    }
    card._tag = h("div", "tag", vig);
    const row = h("div", "row2", card);
    const nm = h("div", "nm", row);
    h("h4", "", nm, b.name);
    card._sub = h("p", "", nm, b.sub);
    if (b.kind === "levels") card._lv = h("div", "lv", nm);
    const btn = h("button", "buy", row);
    card._btn = btn;
    const buyFn = b.id === "merge_hint" ? buyHint : b.track ? (bt) => buyTrack(b.track, bt) : buyExample;
    onTap(btn, () => buyFn(btn), btn, buySnd(btn));
    if (b.preview) onTap(card, () => openSheet(b.id), card, "ui_tap");   // HubPressable tap_sfx
    else card.classList.add("flat");
    return card;
  }

  function buildLootCard(card) {
    card.classList.add("flat");
    const L = S.loot;
    const top = h("div", "loot", card);
    const art = LOOT_ART[L.flower];
    const port = h("div", "port" + (art ? " art" : ""), top);
    if (art) img(art, "", port);
    else { img(window.flowerUrl(L.flower, 3), "", port); h("div", "plus", port, "+5"); }
    const goal = h("div", "goal", top);
    const gl = h("div", "gl", goal);
    img(ic("ui/chrome/icon_lock_ink.svg"), "", gl);
    h("span", "", gl, L.season);
    h("span", "n", gl, `${L.have} / ${L.need}`);
    const track = h("div", "track", goal);
    const bar = h("div", "bar", track);
    h("div", "have", bar);
    h("div", "add", bar, "+5");
    const sp = h("div", "seasonport", track);
    if (L.seasonFlower) img(window.flowerUrl(L.seasonFlower, 3), "f", sp);
    img(ic("ui/chrome/icon_lock.svg"), "lk", sp);
    card._cap = h("div", "cap", goal);
    const row = h("div", "row2", card);
    const nm = h("div", "nm", row);
    h("h4", "", nm, "Loot Burst");
    card._sub = h("p", "", nm, "");
    const btn = h("button", "buy", row);
    card._btn = btn;
    onTap(btn, () => buyLoot(btn), btn, buySnd(btn));
    return card;
  }

  function refreshBoosters() {
    for (const b of BOOSTERS) {
      const card = cards[b.id];
      if (!card || !card.isConnected) continue;
      if (b.id === "merge_hint") {
        card.classList.toggle("yours", S.hintOwned);
        card._tag.style.display = S.hintOwned ? "" : "none";
        card._tag.className = "tag mint";
        card._tag.innerHTML = `<img src="${ic("ui/chrome/check_ink.svg")}" alt="">Yours`;
        card._sub.textContent = S.hintOwned ? "On in every Arena" : b.sub;
        setBuy(card._btn, boughtCfg(b.id) || (S.hintOwned ? { state: "owned", label: "Yours" } : { state: S.confirm === b.id ? "coins.confirm" : S.coins < b.price ? "coins.short" : "coins.buy", coins: b.price }));
      } else if (b.track) {
        const tr = b.track, lv = S.lv[tr], max = lv >= 4;
        card.classList.toggle("yours", max);
        card._tag.className = "tag" + (lv > 0 ? " mint" : "");
        card._tag.innerHTML = lv > 0 ? `Lv ${lv} · ${levelText(tr, lv)}` : "Off";
        card._lv.innerHTML = [1, 2, 3, 4].map((l) => `<span class="${l <= lv ? "on" : ""}"></span>`).join("") + `<b>${max ? "Max" : "Country Bloom"}</b>`;
        card._sub.textContent = b.sub;
        const c = trackCost(tr);
        if (boughtCfg(b.id)) setBuy(card._btn, boughtCfg(b.id));
        else if (max) setBuy(card._btn, { state: "owned", label: "Max" });
        else setBuy(card._btn, { state: S.confirm === b.id ? "coins.confirm" : isShort(c) ? "coins.short" : "coins.buy", coins: c.coins, flowers: c.flowers.map((f) => ({ type: f.type, n: f.n, miss: f.miss })) });
      } else if (b.id === "example") {
        card._tag.style.display = "none";
        card._count.textContent = "×" + (S.exampleCount || 3);
        card._sub.textContent = `You have ${S.exampleCount || 3} · used in the Arena`;
        setBuy(card._btn, { state: S.confirm === b.id ? "coins.confirm" : S.coins < b.price ? "coins.short" : "coins.buy", coins: b.price });
      } else if (b.id === "loot_burst") {
        const L = S.loot;
        const hv = card.querySelector(".bar .have");
        hv.style.width = (100 * Math.min(L.have, L.need) / L.need).toFixed(2) + "%";
        hv.style.borderRightWidth = L.have > 0 ? "" : "0";
        card.querySelector(".gl .n").innerHTML = `${L.have} / ${L.need}`;
        const add = card.querySelector(".bar .add");
        const a0 = Math.min(L.have, L.need) / L.need, a1 = Math.min(L.have + 5, L.need) / L.need;
        add.style.left = `calc(${(100 * a0).toFixed(2)}% + 4px)`;
        add.style.width = `calc(${(100 * (a1 - a0)).toFixed(2)}% - 8px)`;
        add.style.display = a1 > a0 ? "" : "none";
        const ready = L.have >= L.need, unlocks = L.have + 5 >= L.need;
        card._sub.className = ready || unlocks ? "ok" : "";
        card._sub.textContent = ready ? `${L.season} is ready to open` : unlocks ? `Enough to open ${L.season}` : `+5 ★3 ${FLOWER_NAME[L.flower]}, right away`;
        card._cap.textContent = `★3 ${FLOWER_NAME[L.flower]} needed to open ${L.season}`;
        if (ready) { if (S.confirm === b.id) S.confirm = null; setBuy(card._btn, { state: "play" }); }
        else setBuy(card._btn, { state: S.confirm === b.id ? "coins.confirm" : S.coins < b.price ? "coins.short" : "coins.buy", coins: b.price });
      }
    }
  }

  // =========================================================== sheet (Merge Hint / Auto Merge)
  /** Preview sheet — ONE component for the Shop and the Home Boosts sheet (owner, round 7).
   *  id: a booster id (merge_hint, auto_merge, magnet, loot_boost, twin_seeds) or a track id;
   *  opt.from = "home" when it opens over the Home Boosts sheet. */
  function openSheet(id, opt = {}) {
    if (sheet) return;
    if (TRACKS[id]) id = boosterOf(id).id;
    const b = BOOSTERS.find((x) => x.id === id);
    const track = b.track || null;
    clearNeed(); S.confirm = null;
    const layer = h("div", "", ov); layer.id = "sheet-layer"; layer.className = "open";
    const back = h("div", "backdrop", layer);
    const sh = h("div", "sheet", layer);
    h("div", "grab", sh);
    const close = h("button", "close", sh, "<span>×</span>");
    const hd = h("div", "hd", sh);
    const icd = h("div", "ic", hd);
    icd.style.background = track ? TRACKS[track].iconBg : b.iconBg;
    if (track) { icd.classList.add("glyph"); icd.innerHTML = glyph(track); } else img(ic(b.icon), "", icd);
    const tx = h("div", "", hd);
    h("h2", "", tx, b.name);
    const sub = h("p", "", tx, id === "merge_hint" ? "Hold a seed: its closest match gets marked" : SHEET_SUB[track]);
    const sw = h("div", "stagew" + (b.preview === "run" ? " run" : ""), sh);
    const lvSel = track ? S.sel[track] : 2;
    const stage = b.preview === "run"
      ? new window.RunStage(sw, { kind: track, level: lvSel, reduce: S.reduce })
      : new window.ArenaStage(sw, { kind: id === "merge_hint" ? "hint" : "auto", W: 1093, H: 978, level: lvSel, reduce: S.reduce });
    h("div", "chipl", sw, b.preview === "run" ? "Country Bloom · Run" : "Country Bloom · Arena");
    if (S.reduce) h("div", "chipl rm", sw, "Reduce motion");
    const ticker = h("div", "ticker", sw); h("i", "", ticker);
    const s = { id, track, from: opt.from || "shop", layer, back, sh, stage, sub, t0: CUR, stageT0: CUR - (opt.stageT || 0), closing: false, dragY: 0 };
    if (id === "merge_hint") {
      const steps = h("div", "steps", sh);
      s.steps = ["Hold a seed", "Closest match is marked", "Drop to merge"].map((t, i) => h("div", "step", steps, `<span class="n">${i + 1}</span><span>${t}</span>`));
      s.say = h("p", "say", sh, "Only you see the mark. You still choose where to drop.");
    } else {
      const lv = h("div", "levels", sh);
      s.lvls = [1, 2, 3, 4].map((l) => {
        const e = h("button", "lvl", lv, `<b>Lv ${l}</b><small>${lvlSmall(track, l)}</small>`);
        onTap(e, () => { S.sel[track] = l; restartPreview(s, l); refreshSheet(); }, null, "ui_tap");
        return e;
      });
      s.say = h("p", "say", sh, "");
    }
    const row = h("div", "buyrow", sh);
    s.btn = h("button", "buy big", row);
    onTap(s.btn, () => (id === "merge_hint" ? buyHint(s.btn) : buyTrack(track, s.btn)), s.btn, buySnd(s.btn));
    s.fine = h("p", "fine", sh, "");
    onTap(close, () => closeSheet(), null, "ui_back");       // X: ui_back on press (wardrobe_sheet.gd:932, kit ui.sheet); closeSheet plays ui_close on release
    onTap(back, () => closeSheet());
    sheetDrag(s, sh);
    sheet = s;
    // fit: on short phones the stage gives up height (bottom-aligned field keeps Pip + seeds)
    const room = OVH - 110;
    if (sh.offsetHeight > room) sw.style.height = Math.max(600, 880 - (sh.offsetHeight - room)) + "px";
    refreshSheet();
    // SheetSlide (sheet_slide.gd:70, main_menu.gd:1571): ui_open; panel y +h -> 0 CUBIC OUT 0.32 s,
    // dim 0 -> 1 linear 0.22 s, both through UiMotion.dur (Reduce motion: 0.176 / 0.121 s)
    if (!opt.instant) sfx("ui_open");
    if (opt.instant) { back.style.opacity = "1"; sh.style.translate = ""; }
    else {
      const hh = sh.offsetHeight;
      tween(M.dur(TT.sheet.dim), (f) => { back.style.opacity = f.toFixed(3); }, lin);
      tween(M.dur(TT.sheet.in), (f) => { sh.style.translate = `0 ${(hh * (1 - f)).toFixed(1)}px`; }, cubicOut, () => { sh.style.translate = ""; });
    }
    renderers.add(sheetFrame);
  }
  /** New preview level (or a bought level): the loop starts again. */
  function restartPreview(s, level) {
    s.stage.setLevel(level);
    s.stageT0 = CUR;
    s.stillI = -1;
  }
  function sheetDrag(s, sh) {
    let y0 = 0, dy = 0, drag = false;
    const startEls = [sh.querySelector(".grab"), sh.querySelector(".hd")];
    startEls.forEach((e) => e.addEventListener("pointerdown", (ev) => { drag = true; y0 = ev.clientY; dy = 0; ev.stopPropagation(); }));
    addEventListener("pointermove", (ev) => {
      if (!drag || sheet !== s) return;
      dy = Math.max(0, (ev.clientY - y0) / (ov.getBoundingClientRect().width / 1080));
      s.dragY = dy;
      sh.style.translate = `0 ${dy}px`;
    });
    // main_menu.gd:1603-1624: past 160 px closes, otherwise back CUBIC OUT 0.18 s (not through UiMotion)
    addEventListener("pointerup", () => {
      if (!drag || sheet !== s) return; drag = false; live();
      if (dy > TT.sheet.closePx) closeSheet();
      else { const from = dy; tween(TT.sheet.snap, (f) => { s.dragY = from * (1 - f); sh.style.translate = `0 ${s.dragY.toFixed(1)}px`; }, cubicOut); }
    });
  }
  /** Close (main_menu.gd:1583): ui_close; from where the panel is, down CUBIC IN 0.28 s through
   *  UiMotion.dur; the dim fades 0.28 s linear (not through UiMotion). opt.instant: gone at once, no
   *  sound (the route to Camp: the page slides away with it, main_menu.gd MISSING_SHEET_CLOSE_AFTER). */
  function closeSheet(opt = {}) {
    if (!sheet || sheet.closing) return;
    const s = sheet; s.closing = true; S.confirm = null; clearNeed();
    const done = () => { s.layer.remove(); renderers.delete(sheetFrame); if (sheet === s) sheet = null; refresh(); };
    if (opt.instant) { done(); return; }
    sfx("ui_close");
    const hh = s.sh.offsetHeight, y0 = s.dragY || 0;
    tween(M.dur(TT.sheet.out), (f) => { s.sh.style.translate = `0 ${lerp(y0, hh, f).toFixed(1)}px`; }, cubicIn);
    tween(TT.sheet.out, (f) => { s.back.style.opacity = (1 - f).toFixed(3); }, lin, done);
  }
  // The preview loop is silent (owner B1 A, 2026-12-28; novi-zvukovi.md rule 4): a sound with no
  // player action reads as "something happened". Only the player's own taps sound in the sheet.
  function sheetFrame(n) {
    const s = sheet;
    if (!s) return;
    const st = s.stage;
    st.setReduce(S.reduce);
    if (S.reduce) {
      // Reduce motion really stops the loop (fps-budzet-godot.md § 9 rule 10): a still is drawn
      // once when it changes (every 2.4 s), not every frame
      const i = Math.floor(Math.max(0, n - s.stageT0) / 2.4) % st.sc.stills.length;
      if (s.stillI === i) return;
      s.stillI = i;
      st.renderStill(i);
      if (s.steps) s.steps.forEach((e, k) => e.classList.toggle("on", k === i));
      s.sh.querySelector(".ticker i").style.transform = "scaleX(0)";
      return;
    }
    s.stillI = -1;
    const res = st.render(n - s.stageT0);
    if (s.steps) s.steps.forEach((e, k) => e.classList.toggle("on", k === res.step));
    s.sh.querySelector(".ticker i").style.transform = `scaleX(${(st.t / st.sc.L).toFixed(4)})`;
  }
  function refreshSheet() {
    const s = sheet;
    if (!s) return;
    if (s.id === "merge_hint") {
      setBuy(s.btn, boughtCfg("merge_hint") || (S.hintOwned ? { state: "owned", label: "Yours" } : { state: S.confirm === "merge_hint" ? "coins.confirm" : S.coins < 1500 ? "coins.short" : "coins.buy", coins: 1500 }));
      s.fine.textContent = S.hintOwned ? "On automatically whenever you hold a seed." : "Yours for good, in every season.";
      return;
    }
    const tr = s.track, lv = S.lv[tr], sel = S.sel[tr];
    s.lvls.forEach((e, k) => {
      const l = k + 1;
      e.className = "lvl" + (l <= lv ? " own" : "") + (l === lv + 1 ? " next" : "") + (l === sel ? " sel" : "");
      e.querySelectorAll(".ck,.nx").forEach((x) => x.remove());
      if (l <= lv) h("span", "ck", e, `<img src="${ic("ui/chrome/check_confirm.svg")}" alt="">`);
      if (l === lv + 1) h("span", "nx", e, "Next");
    });
    s.say.innerHTML = previewSay(tr, sel, lv);
    const c = trackCost(tr), id = s.id;
    if (boughtCfg(id)) setBuy(s.btn, boughtCfg(id));
    else if (!c) setBuy(s.btn, { state: "owned", label: "Max level" });
    else setBuy(s.btn, { state: S.confirm === id ? "coins.confirm" : isShort(c) ? "coins.short" : "coins.buy", coins: c.coins, flowers: c.flowers.map((f) => ({ type: f.type, n: f.n, miss: f.miss })) });
    const nm = TRACKS[tr].name;
    // Buying here skips the Home Boosts sheet, so its note comes along (decision 17, 2026-12-29): a buyable
    // level paid with the ★3 flower that dips below what the next season keeps (game_state.gd:3156
    // upgrade_uses_kept_flowers, for this one track; text ui_home_field.gd:120 S_UPGRADE_USES_KEPT)
    const kept = c && !isShort(c) && UP_FLOWER_SLOT[c.level - 1] === 2 && (S.stash[c.flower] || 0) - c.n < S.loot.need;
    s.fine.textContent = c ? `Upgrade to Lv ${c.level}: ${tr === "automerge" ? `a pair every ${AM_SEC[c.level]}s` : levelText(tr, c.level)}. ${kept ? `Uses flowers saved for ${S.loot.season}.` : s.from === "home" ? "Same price as in the Shop." : "Same price as in Boosts on Home."}`
      : `Top level. Each season has its own ${nm} level.`;
  }

  // =========================================================== Support tab
  const sup = {};
  function buildSupport() {
    const page = pages.support;
    page.innerHTML = "";
    if (S.freeCoins) {
      const head = h("div", "sec", page);
      const i = h("div", "ic", head); img(ic("ui/chrome/icon_coin.svg"), "", i);
      h("h3", "", head, "Free");
      const fc = h("div", "fc", page);
      const v = h("div", "vid", fc); img(ic("ui/chrome/icon_video.svg"), "", v);
      const t = h("div", "t", fc); h("h4", "", t, "Free coins"); sup.fcSub = h("p", "", t, "");
      const r = h("div", "r", fc); sup.fcPill = h("div", "pill", r); sup.fcLeft = h("div", "left", r);
      sup.fc = fc;
      onTap(fc, () => freeCoinsTap(), null, () => (S.fc.state === "ready" || S.fc.state === "none" ? "ui_tap" : ""));   // ShopFreeCoinsRow (HubPressable): ui_tap, silent while not tappable
    }
    const head = h("div", "sec" + (S.freeCoins ? " later" : ""), page);
    const i = h("div", "ic", head); img(ic("ui/chrome/icon_special.svg"), "", i);
    h("h3", "", head, "Store");
    sup.note = h("div", "note", page, `<span class="i">i</span><span>Store purchases aren’t available in your country yet. Everything in the game can still be earned by playing.</span>`);
    // Remove Ads
    const ra = h("div", "card flat", page);
    const rr = h("div", "sup", ra);
    const d = h("div", "disc", rr); img(ic("ui/chrome/icon_video.svg"), "", d); h("span", "x", d);
    const nm = h("div", "nm", rr); nm.style.flex = "1"; h("h4", "", nm, "Remove Ads"); sup.raSub = h("p", "", nm, "No ads between runs");
    sup.raBtn = h("button", "buy", rr);
    onTap(sup.raBtn, () => moneyTap("remove_ads", sup.raBtn), sup.raBtn, buySnd(sup.raBtn));
    sup.ra = ra;
    // Starter Pack
    const sp = h("div", "card flat", page);
    const tiles = h("div", "tiles", sp);
    const c = h("div", "tile c", tiles); img(ic("ui/chrome/icon_coin.svg"), "", c); h("span", "", c, "1,000");
    const s = h("div", "tile s", tiles);
    const canvasPip = window.MM_PAINT === "canvas" && window.CanvasPainter;   // see js/paint.js
    const pipSvg = MM.svgEl("svg", { viewBox: "-128 -232 256 248" }, canvasPip ? null : s);
    sup.pip = new window.Rig(pipSvg, "pip", { views: ["three_q", "front"], skin: "blossom" });
    sup.pipPaint = canvasPip ? new window.CanvasPainter(pipSvg, s) : null;
    sup.pip.pose("idle", 0);
    if (sup.pipPaint) sup.pipPaint.paint();
    h("span", "", s, "Pip Blossom");
    const z = h("div", "tile z", tiles);
    const seeds = h("div", "seeds", z);
    for (const t of ["clover", "daisy", "buttercup", "tulip", "sunflower"]) {
      const e = h("span", "", seeds); e.style.background = G.rarity[t] === 2 ? "#DCC2FB" : "#B8D4F0";
      img(window.flowerUrl(t, 1), "", e);
    }
    h("span", "", z, "×10");
    const row = h("div", "row2", sp);
    const nm2 = h("div", "nm", row); h("h4", "", nm2, "Starter Pack"); sup.spSub = h("p", "", nm2, "Coins, a look for Pip and seeds");
    sup.spBtn = h("button", "buy", row);
    onTap(sup.spBtn, () => moneyTap("starter_pack", sup.spBtn), sup.spBtn, buySnd(sup.spBtn));
    sup.sp = sp;
    sup.restore = h("div", "restore", page, "Restore purchases");
    onTap(sup.restore, () => restoreTap(), null, () => (S.iap && !S.restoring && !S.busy ? "ui_tap" : ""));   // _RestoreLink: disabled while busy (shop_screen.gd:906-909)
    h("div", "", page).style.height = "40px";
    // idle loop only while the tile is on screen (pause off-screen, FPS rule)
    sup.pipSeen = true;
    new IntersectionObserver((es) => { sup.pipSeen = es[es.length - 1].isIntersecting; }).observe(s);
    renderers.add((n) => {
      if (S.tab !== "support" || S.reduce || !sup.pipSeen) return;
      sup.pip.setView("three_q"); sup.pip.pose("idle", n);
      if (sup.pipPaint) sup.pipPaint.paint();
    });
    refresh();
  }
  function refreshSupport() {
    if (!sup.note || !sup.note.isConnected) return;
    if (sup.fc) {
      const f = S.fc;
      sup.fc.classList.toggle("done", f.state === "done");
      sup.fcSub.innerHTML = { ready: "Watch a short video", loading: "Getting a video…", none: "No video right now · <u>Retry</u>", done: "Back tomorrow" }[f.state];
      if (f.state === "loading") { if (!sup.fcPill.querySelector(".dots")) { sup.fcPill.className = "pill"; sup.fcPill.innerHTML = `<span class="dots"><i></i><i></i><i></i></span>`; animateDots(sup.fcPill); } }
      else if (!sup.fcPill._mint) { sup.fcPill.className = "pill"; sup.fcPill.innerHTML = `<img src="${ic("ui/chrome/icon_coin.svg")}" alt="">+${f.amount}`; }
      sup.fcLeft.innerHTML = Array.from({ length: f.daily }, (_, i) => `<i class="${i < f.left ? "" : "off"}"></i>`).join("");
    }
    sup.note.style.display = S.iap ? "none" : "";
    sup.restore.style.display = S.iap ? "" : "none";
    sup.restore.className = "restore" + (S.restoring ? " busy" : "");
    sup.restore.textContent = S.restoring ? "Restoring…" : "Restore purchases";
    const money = (sku, owned, label, price) => {
      if (!S.iap) return { state: "na" };
      if (owned) return { state: "owned", label };
      if (S.busy === sku) return { state: "money.busy" };
      if (S.busy || S.restoring) return { state: "money.dim", money: price };
      return { state: "money.buy", money: price };
    };
    setBuy(sup.raBtn, money("remove_ads", S.removeAds, "Ads off", "€3.99"));
    setBuy(sup.spBtn, money("starter_pack", S.starter, "Claimed", "€1.99"));
    sup.ra.classList.toggle("yours", S.removeAds && S.iap);
    sup.sp.classList.toggle("yours", S.starter && S.iap);
  }
  function freeCoinsTap() {
    const f = S.fc;
    if (f.state !== "ready" && f.state !== "none") return;
    f.state = "loading"; refresh();
    after(0.8, () => {
      if (f.noFill) { f.state = "none"; f.noFill = false; refresh(); return; }
      // reward (branch b24-rewarded, shop_screen.gd:283): pill turns mint for T_MINT 0.6 s (colour
      // only, also in Reduce motion), coin, then the hub's ScatterBurst flies coins from the pill into
      // the coin chip (reward_tick each, chip bump) and the count-up starts when the last one lands.
      // No toast.
      openAd(() => {
        f.left -= 1; f.state = f.left > 0 ? "ready" : "done"; refresh();
        setCoins(S.coins + f.amount, { later: true });
        sup.fcPill._mint = true; sup.fcPill.classList.add("mint");
        after(0.6, () => { sup.fcPill._mint = false; sup.fcPill.classList.remove("mint"); refresh(); });
        sfx("coin");
        const a = ovPos(sup.fcPill), b = ovPos(ph.coinChip.querySelector("img") || ph.coinChip);
        const to = S.coins;
        MM.anim.scatter(ph.layer, { x: a.x * SCALE, y: a.y * SCALE }, { x: b.x * SCALE, y: b.y * SCALE, chip: ph.coinChip },
          { n: 6, onDone: (t) => ph.coinChip.countTo(to, { at: t }) });
      });
    });
  }
  function openAd(done) {
    const ad = h("div", "", ov); ad.id = "ad-layer"; ad.className = "open";
    ad.innerHTML = `<div class="box"><span class="lbl">Ad</span><h2>A short video plays here</h2><p>Google AdMob rewarded video · mockup placeholder</p><div class="prog"><i></i></div></div>`;
    const bar = ad.querySelector(".prog i");
    tween(2.2, (f) => { bar.style.transform = `scaleX(${f.toFixed(4)})`; }, E.linear, () => { ad.remove(); done(); });
  }
  function moneyTap(sku, btn) {
    clearNeed();
    if (!S.iap) { sfx("ui_denied"); shake(btn); showNeed(btn, "Not available in your country yet"); return; }
    if (S.busy || S.restoring || (sku === "remove_ads" ? S.removeAds : S.starter)) return;
    S.busy = sku; refresh();
    // store answers -> purchase_ok (audio_manager.gd:112, + haptic 35) and the Shop toast (shop_screen.gd:709)
    after(1.6, () => {
      S.busy = null;
      sfx("purchase_ok");
      if (sku === "remove_ads") { S.removeAds = true; toast("Ads are off"); }
      else { S.starter = true; setCoins(S.coins + 1000); toast("Pack added"); }
      refresh();
    });
  }
  function restoreTap() {
    if (!S.iap || S.restoring || S.busy) return;
    S.restoring = true; refresh();
    after(1.4, () => { S.restoring = false; refresh(); toast("Purchases restored"); });
  }

  // =========================================================== hub pages (round 7): Home, Camp
  // Hub pages in the game (meta_hub_pages.gd:6-10): SHOP 0, COLLECTION 1, MAIN 2, CAMP 3, ARENA 4.
  const VIEW_ORDER = ["shop", "journal", "home", "camp", "arena"];
  const views = {};
  let pageH = 2113;
  function buildViews() {
    views.shop = gp;
    for (const id of ["journal", "home", "camp", "arena"]) {
      const v = h("div", "gp hub " + id, ph.page);
      v.style.height = pageH + "px";
      v.style.transform = `scale(${SCALE})`;
      views[id] = v;
    }
    for (const id of ["journal", "arena"]) h("div", "note hubnote", views[id], `<span class="i">i</span><span>The ${id === "journal" ? "Journal" : "Arena"} page is not part of this mockup.</span>`);
    buildHome();
    for (const id in views) views[id].style.display = id === S.view ? "" : "none";
    if (S.view === "camp") buildCamp();
    // scripted taps (videos) reach the kit's nav buttons the same way as a finger: ui_tab on press
    ph.nav.querySelectorAll(".mm-tab").forEach((b) => {
      b._tap = () => { if (ph.setTab(b.dataset.tab)) goView(b.dataset.tab, { navSet: false }); };
      b._press = b; b._snd = () => "ui_tab";
    });
  }
  /** Page change like SwipePager.go_to_page (swipe_pager.gd:155-163): pages host x, CUBIC OUT,
   *  UiMotion.dur(0.28). The mockup slides straight from the old page to the new one. */
  function goView(id, opt = {}) {
    if (id === S.view || !views[id]) return;
    const old = S.view; S.view = id;
    if (opt.navSet !== false) ph.setTab(id, { sfx: opt.sfx });
    if (old === "camp") clearMissing(true);                  // leaving Camp clears the highlight at once
    clearNeed(); S.confirm = null;
    if (id === "camp" && !opt.keepCamp) buildCamp();
    if (id === "home") refreshHome();
    const vOld = views[old], vNew = views[id];
    vNew.style.display = "";
    const dir = VIEW_ORDER.indexOf(id) > VIEW_ORDER.indexOf(old) ? 1 : -1, W = 1080 * SCALE;
    kill(S.pagerTw);
    S.pagerTw = tween(M.dur(0.28), (f) => {
      vOld.style.translate = `${(-dir * W * f).toFixed(2)}px 0`;
      vNew.style.translate = `${(dir * W * (1 - f)).toFixed(2)}px 0`;
    }, cubicOut, () => { vOld.style.display = "none"; vOld.style.translate = ""; vNew.style.translate = ""; S.pagerTw = null; });
    refresh();
  }

  // ----------------------------------------------------------- Home: field + Boosts tile
  const home = {};
  function buildHome() {
    const v = views.home;
    v.innerHTML = "";
    const svg = MM.svgEl("svg", { class: "field", viewBox: `0 0 1080 ${pageH}`, preserveAspectRatio: "xMidYMid slice" }, v);
    window.buildMeadow(svg, 1080, pageH, { yOffset: 120, seed: 5 });
    const fl = MM.svgEl("g", {}, svg);
    const spots = [["tulip", 230, 0.52], ["clover", 400, 0.6], ["sunflower", 700, 0.55], ["daisy", 860, 0.64], ["buttercup", 180, 0.72], ["pumpkin", 820, 0.8], ["clover", 560, 0.78], ["daisy", 330, 0.86]];
    for (const [t, x, yk] of spots) { const g = MM.svgEl("g", { transform: `translate(${x} ${Math.round(pageH * yk)})` }, fl); window.flowerImage(g, t, 3, 130); }
    const pg = MM.svgEl("g", { transform: `translate(540 ${Math.round(pageH * 0.7)}) scale(1.25)` }, svg);
    new window.Rig(pg, "pip", { views: ["front"], skin: "classic" }).pose("idle", 0);
    h("div", "hseason-name", v, "Country Bloom");
    // field_upgrades_button.gd: 180 × 180 sticker at (876, 24), glyph 74 + 4 rows of 4 level dots, no text
    const tile = home.tile = h("button", "bt-tile", v);
    tile.setAttribute("aria-label", "Boosts");
    h("span", "gl", tile, `<svg viewBox="0 0 74 74"><path d="M 18 34 L 37 20 L 56 34 M 18 50 L 37 36 L 56 50" fill="none" stroke="#2D3436" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/></svg>`);
    home.rows = TRACK_ORDER.map(() => { const r = h("span", "row", tile); return [0, 1, 2, 3].map(() => h("i", "", r)); });
    home.dot = h("span", "ndot", tile);
    onTap(tile, () => openHomeSheet(), tile, "ui_tap");          // field_upgrades_button.gd:131-146
    // notify dot breath 1 -> 1.12, 1.6 s (notify_dot.gd:17-32); only while Home is on screen, none in Reduce motion
    renderers.add((n) => {
      if (S.view !== "home" || !home.dot.isConnected) return;
      const k = S.reduce || hsheet ? 1 : 1 + 0.06 * (1 - Math.cos((2 * Math.PI * n) / 1.6));
      home.dot.style.scale = k === 1 ? "" : k.toFixed(4);
    });
    refreshHome();
  }
  const anyCan = () => TRACK_ORDER.some((tr) => { const c = trackCost(tr); return c && !isShort(c); });
  function refreshHome() {
    if (!home.tile) return;
    TRACK_ORDER.forEach((tr, i) => home.rows[i].forEach((d, k) => d.classList.toggle("on", k < S.lv[tr])));
    home.dot.style.display = anyCan() ? "" : "none";
    refreshHomeSheet();
  }

  // ----------------------------------------------------------- Home Boosts sheet (main_menu.gd:1560-1648)
  let hsheet = null;
  function openHomeSheet(opt = {}) {
    if (hsheet) return;
    clearNeed();
    const layer = h("div", "", ov); layer.id = "hsheet-layer";
    const dim = h("div", "hdim", layer);
    // round 8 (owner, 2026-12-29): the list speaks the Shop / preview language — page paper, ink 6,
    // radius 64 top, grab + X like the preview sheet, one compact track card per boost (same card as
    // the Shop, mode "home": the Shop's vignette still cropped beside the name, one-tap price)
    const panel = h("div", "hpanel k8", layer);
    h("div", "hhandle", panel);
    const close = h("button", "close", panel, "<span>×</span>");
    const head = h("div", "hhead", panel);
    h("div", "hic", head, `<svg viewBox="0 0 74 74"><path d="M 18 34 L 37 20 L 56 34 M 18 50 L 37 36 L 56 50" fill="none" stroke="#2D3436" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/></svg>`);
    const ht = h("div", "", head);
    h("h2", "", ht, "Boosts");
    h("p", "", ht, "Levels for <b>Country Bloom</b>");
    const note = h("div", "hnote", panel, "");
    const list = h("div", "hcards", panel);
    const hs = { layer, dim, panel, note, list, cards: {}, closing: false, dragY: 0, flash: null };
    for (const tr of TRACK_ORDER) hs.cards[tr] = buildUpCard(tr, list);
    onTap(close, () => closeHomeSheet(), null, "ui_back");             // X: ui_back on press, like the preview sheet
    onTap(dim, () => closeHomeSheet());
    // content height; on a short phone the list scrolls inside the sheet (never a fixed 1486 / 1920)
    const room = OVH - 110;
    if (panel.offsetHeight > room) { panel.style.height = room + "px"; panel.classList.add("scroll"); }
    hsheet = hs;
    homeSheetDrag(hs);
    refreshHomeSheet();
    if (!opt.instant) sfx("ui_open");
    if (opt.instant) { dim.style.opacity = "1"; return; }
    const hh = panel.offsetHeight;
    panel.style.translate = `0 ${hh}px`;
    // SheetSlide starts 2 frames late; panel 0.32 s CUBIC OUT, dim 0.22 s (main_menu.gd:1595-1604)
    after(2 / 60, () => tween(M.dur(TT.sheet.in), (f) => { panel.style.translate = `0 ${(hh * (1 - f)).toFixed(1)}px`; }, cubicOut, () => { panel.style.translate = ""; }));
    tween(M.dur(TT.sheet.dim), (f) => { dim.style.opacity = f.toFixed(3); }, lin);
  }
  function closeHomeSheet(opt = {}) {
    const hs = hsheet;
    if (!hs || hs.closing) return;
    hs.closing = true;
    const done = () => { hs.layer.remove(); if (hsheet === hs) hsheet = null; refreshHome(); };
    if (opt.instant) { done(); return; }
    sfx("ui_close");
    const hh = hs.panel.offsetHeight, y0 = hs.dragY || 0;
    tween(M.dur(TT.sheet.out), (f) => { hs.panel.style.translate = `0 ${lerp(y0, hh, f).toFixed(1)}px`; }, cubicIn);
    tween(TT.sheet.out, (f) => { hs.dim.style.opacity = (1 - f).toFixed(3); }, lin, done);
  }
  function homeSheetDrag(hs) {
    let y0 = 0, dy = 0, drag = false;
    [hs.panel.querySelector(".hhandle"), hs.panel.querySelector(".hhead")].forEach((e) => e.addEventListener("pointerdown", (ev) => { drag = true; y0 = ev.clientY; dy = 0; ev.stopPropagation(); }));
    addEventListener("pointermove", (ev) => { if (!drag || hsheet !== hs) return; dy = Math.max(0, (ev.clientY - y0) / (ov.getBoundingClientRect().width / 1080)); hs.dragY = dy; hs.panel.style.translate = `0 ${dy}px`; });
    addEventListener("pointerup", () => {
      if (!drag || hsheet !== hs) return; drag = false; live();
      if (dy > TT.sheet.closePx) closeHomeSheet();
      else { const from = dy; tween(TT.sheet.snap, (f) => { hs.dragY = from * (1 - f); hs.panel.style.translate = `0 ${hs.dragY.toFixed(1)}px`; }, cubicOut); }
    });
  }
  /** Round 8: the Home track card = the Shop track card in mode "home" (one card, two places).
   *  Left: the Shop vignette still (same stage, same moment), cropped to 340 × 248 around the action.
   *  Right: name + level dashes, "Reach 95 → 150", and the Shop's price button (one tap here, odluka 15).
   *  Tap on the card (not the price) opens the same preview sheet as the Shop. Class names .ucard /
   *  .uface stay, so the round 7 states and tests still find them. */
  // crop of the Shop still (980 × 300 px) shown in the 328 × 236 window: x, width; the whole width scales to 328
  const HOME_CROP = { automerge: [326, 417], magnet: [432, 417], loot: [262, 444], twin: [276, 417] };
  function buildUpCard(tr, list) {
    const T = TRACKS[tr];
    const card = h("div", "ucard k8", list);
    card.dataset.t = tr;
    const vig = h("div", "uvig" + (tr === "automerge" ? "" : " run"), card);
    const inn = h("div", "in vig" + (tr === "automerge" ? "" : " run"), vig);
    const [cx, cw] = HOME_CROP[tr], k = 328 / cw;
    Object.assign(inn.style, { left: (-cx * k).toFixed(1) + "px", top: ((236 - 300 * k) / 2).toFixed(1) + "px", transform: `scale(${k.toFixed(5)})` });
    const stage = tr === "automerge"
      ? new window.ArenaStage(inn, { kind: "card-auto", W: 980, H: 300, meadowY: 230, align: "xMidYMid slice" })
      : new window.RunStage(inn, { kind: tr, card: true, W: 1080, H: 330, pipY: 236, level: 2, align: "xMidYMid slice" });
    stage.render(0);                                                     // a still: no loop on the list (FPS § 9)
    card._tag = h("div", "utag", vig);
    h("div", "upv", vig, "<i></i>");
    const cp = h("div", "ucopy", card);
    const top = h("div", "utop", cp);
    h("h4", "", top, T.name);
    card._dash = h("div", "udash", top);
    card._eff = h("div", "ueff", cp);
    card._face = h("button", "buy uface", cp);
    onTap(card._face, () => homeBuy(tr, card._face), card._face, "");   // tap_sfx "" (upgrade_price_button.gd:43): the act plays its sound
    onTap(card, () => openSheet(tr, { from: "home" }), card, "ui_tap");
    return card;
  }
  const flowerChip = (f, have, n) => `<span class="uneed"><span class="gd" style="background:${G.rarity[f] === 3 ? "#FFDB80" : "#DCC2FB"}"><img src="${window.flowerUrl(f, 3)}" alt=""></span><b>${have}</b>&nbsp;/ ${n}</span>`;
  const coinChip = (have, n) => `<span class="uneed"><img class="coin" src="${ic("ui/chrome/icon_coin.svg")}" alt=""><b>${fmt(have)}</b>&nbsp;/ ${fmt(n)}</span>`;
  function refreshHomeSheet() {
    const hs = hsheet;
    if (!hs) return;
    let kept = false;
    for (const tr of TRACK_ORDER) {
      const card = hs.cards[tr], T = TRACKS[tr], lv = S.lv[tr], c = trackCost(tr);
      const flash = hs.flash && hs.flash.tr === tr;
      card.classList.toggle("yours", !c);
      card._tag.className = "utag" + (lv > 0 ? " mint" : "");
      card._tag.textContent = lv > 0 ? `Lv ${lv}` : "Off";
      card._dash.innerHTML = [1, 2, 3, 4].map((l) => `<span class="${l <= lv ? "on" : ""}${flash && l === lv ? " pop" : ""}"></span>`).join("");
      const now = T.fmt(T.vals[lv]);
      const short = isShort(c);
      // missing flower or coins: ghost chip "have / need" like the Camp ghost card (0 / 5) -> the tap goes to Camp
      const chips = short ? (c.needF ? flowerChip(c.flower, c.have, c.n) : "") + (c.needC ? coinChip(S.coins, c.coins) : "") : "";
      const eff = c ? `<span class="l">${T.label}</span><span class="v">${now}</span><i class="arr"></i><span class="nx">${T.fmt(T.vals[lv + 1])}</span>`
        : `<span class="l">${T.label}</span><span class="v max">${now}</span><span class="top">Top level</span>`;
      card._eff.innerHTML = short && c.needF && c.needC ? chips : eff + chips;
      card._eff.classList.toggle("is-short", short);
      if (flash) setBuy(card._face, { state: "bought", label: `Lv ${lv}` });
      else if (!c) setBuy(card._face, { state: "owned", label: "Max" });
      else setBuy(card._face, { state: short ? "coins.short" : "coins.buy", coins: c.coins, flowers: c.flowers.map((f) => ({ type: f.type, n: f.n, miss: f.miss })) });
      // "Uses flowers saved for <next season>" (game_state.gd:3123-3136): a buyable level paid with the ★3
      // flower that would drop below what Frost Orchard needs (40 ★3)
      if (c && !short && G.rarity[c.flower] === 3 && S.stash.pumpkin - c.n < S.loot.need) kept = true;
    }
    hs.note.innerHTML = kept ? `<img src="${ic("ui/chrome/icon_lock_ink.svg")}" alt="">Uses flowers saved for Frost Orchard` : "";
    hs.note.classList.toggle("on", kept);
  }
  /** Tap on the price (main_menu.gd:767-879): enough = upgrade + haptic, then the Shop's "✓ Lv N" + ring
   *  on the button (TT.buying); short = ui_denied + nudge, then to Camp. One tap (odluka 15). */
  function homeBuy(tr, face) {
    const c = trackCost(tr);
    if (!c || (hsheet && hsheet.flash)) return;
    if (isShort(c)) { missingToCamp(tr, face); return; }
    sfx("upgrade");
    setCoins(S.coins - c.coins, { instant: true });   // no "−N": only the Shop calls show_coin_spend_pop (shop_screen.gd:770)
    grantTrack(tr, c);
    const fl = hsheet.flash = { tr, at: CUR };
    after(TT.buying.sec, () => { if (hsheet && hsheet.flash === fl) { hsheet.flash = null; refresh(); } });
    refresh();
  }

  // ----------------------------------------------------------- missing flower / coins -> Camp (FIX-TEL-9d)
  // main_menu.gd:816-867 (_deny_upgrade, _route_missing_to_camp), meta_hub_controller.gd:1072-1201,
  // camp_controller.gd:1098-1290, ui_camp.gd:986-1033. Never the Shop (Pillar 2).
  const MISS = { ring: "#EF5D7A", blinks: 3, blink: 0.16, low: 0.15, hold: 3.2, out: 0.2, tapOut: 0.12, beat: 0.14, rmWait: 0.3, sheetCloseAfter: 0.35 };
  function nudge(el) { shake(el); return M.fx() ? TT.shake.step * TT.shake.xs.length : 0; }   // UpgradePriceButton.nudge(): 0.32 s, RM 0
  function missingToCamp(tr, btn) {
    sfx("ui_denied");
    const sh = nudge(btn);
    if (S.route) return;                                            // two taps = one move (smoke 8a)
    const c = trackCost(tr);
    if (!isShort(c)) return;
    const src = { sheet, hsheet };
    const route = S.route = { tr };
    const wait = S.reduce ? MISS.rmWait : sh + MISS.beat;          // 0.46 s; Reduce motion 0.3 s
    after(wait, () => {
      if (S.route !== route) return;
      S.route = null;
      // cancelled when the sheet it came from was closed meanwhile (smoke 8b)
      if ((src.sheet && (sheet !== src.sheet || src.sheet.closing)) || (src.hsheet && !src.sheet && (hsheet !== src.hsheet || src.hsheet.closing))) return;
      const req = trackCost(tr);
      if (!isShort(req)) return;
      prepareMissingFocus(req);
      goView("camp", { sfx: "ui_swipe", keepCamp: true });
      after(MISS.sheetCloseAfter, () => { if (S.view !== "home") { closeSheet({ instant: true }); closeHomeSheet({ instant: true }); } });
      after(M.dur(0.28) + 1 / 60, () => { if (S.view === "camp" && S.miss && S.miss.req === req) playMissing(); });
    });
  }

  // ----------------------------------------------------------- Camp page
  const camp = {};
  S.campTab = "seeds";
  function prepareMissingFocus(req) {
    clearMissing(true);
    S.miss = { req, at: CUR, started: false };
    S.campTab = req.needF ? "flowers" : "seeds";
    S.campSel = req.needF && req.have > 0 ? req.flower : null;
    // trade bar warning "Twin Seeds needs 3 more of these" (camp_trade_bar.gd:207-215): it belongs to the
    // selected flower kept for a boost, so it stays after the highlight is gone (until enough or deselected)
    if (req.needF) S.warnFor = { flower: req.flower, track: req.track };
    buildCamp();
  }
  const KEPT_FOR = { tulip: "Boosts", sunflower: "Boosts", pumpkin: "Frost Orchard" };
  function buildCamp() {
    const v = views.camp;
    v.innerHTML = "";
    const wrap = h("div", "camp", v);
    // SeasonLinkCard for the next season (simplified)
    const sc = h("div", "cseason", wrap);
    const hd = h("div", "shd", sc);
    h("div", "st", hd, `<b>Frost Orchard</b><small>Next season</small>`);
    h("div", "sbtn", hd, `<img src="${ic("ui/chrome/icon_lock_ink.svg")}" alt="">Unlock`);
    const pr = h("div", "spr", sc);
    h("div", "sc", pr, `<img src="${ic("ui/chrome/icon_coin.svg")}" alt=""><b>2,500</b>`);
    h("i", "split", pr);
    const have = Math.min(S.stash.pumpkin || 0, S.loot.need);
    h("div", "sf", pr, `<span class="art"><img src="${window.flowerUrl("pumpkin", 3)}" alt=""></span><span class="tx"><b>Harvest Pumpkin</b><span class="bar"><i style="width:${(100 * have / S.loot.need).toFixed(1)}%"></i></span><small>${S.stash.pumpkin || 0} / ${S.loot.need}</small></span>`);
    // stash section
    const st = h("div", "cstash", wrap);
    const tabs = h("div", "ctabs", st);
    const fCount = Object.keys(S.stash).filter((k) => S.stash[k] > 0).length, sCount = Object.keys(S.seeds).filter((k) => S.seeds[k] > 0).length;
    const tab = (id, label, icon, n) => {
      const b = h("button", "ctab" + (S.campTab === id ? " on" : ""), tabs, `<span class="tf"><img src="${ic(icon)}" alt=""></span><span class="tl">${label}</span><span class="tc">${n}</span>`);
      onTap(b, () => { if (S.campTab !== id) { S.campTab = id; S.campSel = null; buildCamp(); } }, b, "ui_tab");
      return b;
    };
    tab("seeds", "Seeds", "ui/chrome/icon_seed.svg", sCount);
    tab("flowers", "Flowers", "ui/chrome/icon_flower.svg", fCount);
    const list = camp.list = h("div", "clist page", st);
    camp.chips = {};
    const chip = (kind, id, n, parent) => {
      const r = G.rarity[id] || 1, kept = kind === "flower" && KEPT_FOR[id];
      const c = h("div", `cchip r${r}` + (S.campSel === id ? " sel" : ""), parent);
      c.dataset.id = id;
      h("div", "cart" + (kind === "seed" ? " round" : ""), c, `<img src="${window.flowerUrl(id, kind === "seed" ? 1 : 3)}" alt="">`);
      const body = h("div", "cbody", c);
      h("b", "cn", body, FLOWER_NAME[id]);
      const price = (kind === "seed" ? SEED_COIN : FLOWER_COIN)[r];
      h("div", "cp", body, (kept ? `<span class="cfor">for ${kept}</span>` : "") + `<span class="cnt"><img src="${ic(kind === "seed" ? "ui/chrome/icon_seed.svg" : "ui/chrome/icon_flower.svg")}" alt="">${n}</span>` + (kept ? "" : `<span class="cpr"><img src="${ic("ui/chrome/icon_coin.svg")}" alt="">${price}</span>`));
      onTap(c, () => { S.campSel = id; buildCamp(); }, null, "ui_tap");
      camp.chips[id] = c;
      return c;
    };
    const head = (cls, title, sub, icon, extra) => h("div", "csec " + cls, list, `<span class="d"><img src="${ic(icon)}" alt=""></span><span class="tx"><b>${title}</b><small>${sub}</small></span>${extra || ""}`);
    const miss = S.miss && S.miss.req;
    if (S.campTab === "flowers") {
      const keptIds = ["tulip", "sunflower", "pumpkin"].filter((k) => S.stash[k] > 0);
      const sellIds = ["clover", "daisy", "buttercup"].filter((k) => S.stash[k] > 0);
      const ghost = miss && miss.needF && miss.have === 0 ? miss.flower : null;
      if (keptIds.length || ghost) head("kept", "Not recommended to sell", "Kept for boosts and the next season.", "ui/camp/icon_reserved.svg");
      const keptGrid = keptIds.length || ghost ? h("div", "cgrid", list) : null;
      if (ghost) {
        const g = camp.ghost = h("div", "cghost", keptGrid);
        h("div", "gart", g, `<img src="${window.flowerUrl(ghost, 3)}" alt="">`);
        h("div", "gb", g, `<b>${FLOWER_NAME[ghost]}</b><small>Not in your Camp</small><span class="cnt"><img src="${ic("ui/chrome/icon_flower.svg")}" alt="">0 / ${miss.n}</span>`);
      } else camp.ghost = null;
      keptIds.forEach((k) => chip("flower", k, S.stash[k], keptGrid));
      if (sellIds.length) {
        if (keptIds.length || ghost) h("div", "csplit", list);
        const total = sellIds.reduce((a, k) => a + S.stash[k] * FLOWER_COIN[G.rarity[k] || 1], 0);
        head("sell", "Recommended to sell", "Extra flowers — sell for coins.", "ui/chrome/icon_coin.svg", `<span class="sellall"><b>Sell all</b><small><img src="${ic("ui/chrome/icon_coin.svg")}" alt="">+${fmt(total)}</small></span>`);
        const gr = h("div", "cgrid", list); sellIds.forEach((k) => chip("flower", k, S.stash[k], gr));
      }
      if (!keptIds.length && !sellIds.length && !ghost) h("div", "cempty", list, "No flowers yet. Merge seeds in the Arena.");
    } else {
      head("seeds", "Seeds", "Seeds merge into flowers in the Arena.", "ui/chrome/icon_seed.svg");
      const ids = ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"].filter((k) => (S.seeds[k] || 0) > 0);
      const gr = h("div", "cgrid", list); ids.forEach((k) => chip("seed", k, S.seeds[k], gr));
      if (!ids.length) h("div", "cempty", list, "No seeds yet. Catch them in runs.");
    }
    h("div", "", list).style.height = "24px";
    enableDragScroll(list);
    // Trade bar (hidden when there is nothing to sell)
    const sel = S.campSel && (S.campTab === "flowers" ? S.stash[S.campSel] : S.seeds[S.campSel]) ? S.campSel : null;
    const anyItem = S.campTab === "flowers" ? Object.values(S.stash).some((n) => n > 0) : Object.values(S.seeds).some((n) => n > 0);
    if (anyItem) {
      const tb = h("div", "ctrade", st);
      const wf = S.warnFor, wc = wf && trackCost(wf.track);
      if (S.campTab === "flowers" && wf && sel === wf.flower && wc && wc.flower === wf.flower && wc.needF)
        h("div", "cwarn", tb, `${TRACKS[wf.track].name} needs ${wc.needF} more of these`);
      const row = h("div", "trow", tb);
      const kind = S.campTab === "flowers" ? "flower" : "seed";
      const tid = sel || (kind === "flower" ? ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"].find((k) => S.stash[k] > 0) : Object.keys(S.seeds).find((k) => S.seeds[k] > 0));
      const r = G.rarity[tid] || 1, price = (kind === "seed" ? SEED_COIN : FLOWER_COIN)[r];
      h("div", "tinfo", row, `<span class="cart${kind === "seed" ? " round" : ""} r${r}"><img src="${window.flowerUrl(tid, kind === "seed" ? 1 : 3)}" alt=""></span><span class="tx"><b>${FLOWER_NAME[tid]}</b><small>1 → <img src="${ic("ui/chrome/icon_coin.svg")}" alt="">${price}</small></span>`);
      h("div", "tbtn", row, "Trade");
    }
  }
  /** Ring + shake + bubble (camp_controller.gd:1129-1147, camp_missing_fx.gd); coins: ring around the
   *  header coin chip + bubble (meta_hub_controller.gd:1164-1201). No sound. Clears after 3.2 s, on any
   *  tap, or at once when leaving Camp. */
  function playMissing() {
    const m = S.miss;
    if (!m || m.started) return;
    m.started = true; m.startAt = CUR;
    const req = m.req;
    m.els = missEls = [];
    if (req.needF) {
      const target = req.have > 0 ? camp.chips[req.flower] : camp.ghost;
      if (target) {
        // chip near the top of the list (_scroll_missing_into_view)
        const lr = camp.list.getBoundingClientRect(), tr0 = target.getBoundingClientRect(), k = lr.height / camp.list.clientHeight;
        camp.list.scrollTop += (tr0.top - lr.top) / k - 120;
        const ring = h("i", "mring", target);
        m.els.push(ring); blinkRing(ring);
        shake(target);
        const rows = [`<span class="bd r${G.rarity[req.flower] || 2}"><img class="fl" src="${window.flowerUrl(req.flower, 3)}" alt=""></span><span>${req.have > 0 ? `Need ${req.needF} more ${FLOWER_NAME[req.flower]}` : `Need ${req.n} ${FLOWER_NAME[req.flower]}`}</span>`];
        if (req.have === 0) rows.push((S.seeds[req.flower] || 0) > 0
          ? `<span class="bd"><img src="${ic("ui/chrome/tab_arena.svg")}" alt=""></span><span>Merge its seeds in the Arena</span>`
          : `<span class="bd"><img src="${ic("ui/chrome/icon_seed.svg")}" alt=""></span><span>Catch its seeds in runs</span>`);
        m.els.push(coachBubble(target, rows, "flower"));
      }
    }
    if (req.needC) {
      const chipEl = ph.coinChip, p = ovPos(chipEl);
      const ring = h("i", "mring coin", ov);
      Object.assign(ring.style, { left: (p.x - p.w / 2 - 6) + "px", top: (p.y - p.h / 2 - 6) + "px", width: (p.w + 12) + "px", height: (p.h + 12) + "px" });
      m.els.push(ring); blinkRing(ring);
      // the coin chip shakes, the ring follows it (CSS px in the kit header)
      if (M.fx()) {
        const xs = [0].concat(TT.shake.xs), st = TT.shake.step;
        tween(st * TT.shake.xs.length, (_, pp) => {
          const u = pp * TT.shake.xs.length, i = Math.min(xs.length - 2, Math.floor(u)), x = lerp(xs[i], xs[i + 1], u - i);
          chipEl.style.translate = `${(x * SCALE).toFixed(2)}px 0`; ring.style.translate = `${x.toFixed(1)}px 0`;
        }, lin, () => { chipEl.style.translate = ""; ring.style.translate = ""; });
      }
      const rows = [`<span class="bd coin"><img src="${ic("ui/chrome/icon_coin.svg")}" alt=""></span><span>Need ${fmt(req.needC)} more coins</span>`];
      if (!req.needF) rows.push(`<span class="bd"><img src="${ic("ui/chrome/icon_seed.svg")}" alt=""></span><span>Trade spare seeds for coins</span>`);
      m.els.push(coachBubble(chipEl, rows, "coin"));
    }
    const mm = m;
    after(MISS.hold, () => { if (S.miss === mm) clearMissing(false); });
  }
  /** Ring blink: alpha 1 -> 0.15 -> 1 three times (0.16 s each way), then solid; Reduce motion: solid. */
  function blinkRing(ring) {
    if (!M.fx()) return;
    const per = 2 * MISS.blink, all = per * MISS.blinks;
    tween(all, (_, p) => {
      const t = (p * all) % per, a = t < MISS.blink ? lerp(1, MISS.low, t / MISS.blink) : lerp(MISS.low, 1, (t - MISS.blink) / MISS.blink);
      ring.style.opacity = p >= 1 ? "" : a.toFixed(3);
    }, lin);
  }
  /** CoachBubble (coach_bubble.gd): cream box, ink 4, radius 32, hard shadow 8, tail 52 × 32; under the
   *  target pointing up, or above it when there is no room; pop 0.85 -> 1 BACK OUT + fade 0.18 s. */
  function coachBubble(target, rows, kind) {
    const b = h("div", "coach " + kind, ov, rows.map((r) => `<div class="cr">${r}</div>`).join(""));
    const p = ovPos(target, 0.5, 1), w = b.offsetWidth, hh = b.offsetHeight;
    const left = clamp(p.x - w / 2, 24, 1056 - w);
    let top = p.y + 8 + 32, up = true;
    const navTop = ph.nav ? ovPos(ph.nav, 0.5, 0).y : OVH;
    if (top + hh > navTop - 20) { top = ovPos(target, 0.5, 0).y - 8 - 32 - hh; up = false; }
    b.classList.add(up ? "up" : "down");
    b.style.left = left + "px"; b.style.top = top + "px";
    b.style.setProperty("--tail", clamp(p.x - left, 56, w - 56).toFixed(1) + "px");
    b.style.transformOrigin = `${clamp(p.x - left, 56, w - 56).toFixed(1)}px ${up ? "0" : "100%"}`;
    const fs = M.from_scale(0.85);
    tween(0.18, (f, raw) => { b.style.scale = lerp(fs, 1, f).toFixed(4); b.style.opacity = raw.toFixed(3); }, backOutRM(), () => { b.style.scale = ""; b.style.opacity = ""; });
    return b;
  }
  let missEls = [];          // ring + bubbles, also while they fade out (leaving Camp removes them at once)
  function clearMissing(instant) {
    const m = S.miss;
    if (instant) { missEls.forEach((e) => e.remove()); missEls = []; }
    if (!m) return;
    S.miss = null;
    const els = m.els || [];
    if (instant || !m.started) { els.forEach((e) => e.remove()); if (camp.ghost && S.view === "camp") buildCamp(); return; }
    els.forEach((e) => {
      const d = e.classList.contains("coin") ? MISS.tapOut : MISS.out;
      tween(d, (f) => { e.style.opacity = (1 - f).toFixed(3); }, lin, () => e.remove());
    });
    if (camp.ghost) { const g = camp.ghost; tween(MISS.out, (f) => { g.style.opacity = (1 - f).toFixed(3); }, lin, () => { if (!S.miss && S.view === "camp") buildCamp(); }); }
  }
  // any tap anywhere clears the highlight (meta_hub_controller.gd:131-135); the tap still does its job
  addEventListener("pointerdown", () => { live(); if (S.miss && S.miss.started && CUR > S.miss.startAt + 0.05) clearMissing(false); }, true);

  function refresh() { refreshBoosters(); refreshSupport(); refreshSheet(); refreshHome(); refreshHeader(); }
  function refreshHeader() {
    if (!ph || !ph.flowerChip) return;
    const fl = Object.values(S.stash).reduce((a, b) => a + Math.max(0, b), 0), sd = Object.values(S.seeds).reduce((a, b) => a + b, 0);
    if (ph.flowerChip.value() !== fl) ph.flowerChip.setValue(fl);
    if (ph.seedChip.value() !== sd) ph.seedChip.setValue(sd);
  }

  // =========================================================== controls panel (browser only)
  function buildControls() {
    if (MM.rendering || MM.param("bare") === "1") return;
    const c = h("aside", "", document.body); c.id = "controls";
    c.innerHTML = `<h1>Shop · Boosters & Support</h1>
      <p>Mockup za odobrenje. Tap na karticu = pregled (sheet). Dugme kupuje direktno (dva tapa za coine).</p>
      <h2>Stanje</h2>
      <label>Coini <input type="number" id="c-coins" step="100" style="width:110px"></label>
      <label><input type="checkbox" id="c-hint"> Merge Hint kupljen</label>
      <label>Auto Merge nivo <select id="c-am"><option>0</option><option>1</option><option>2</option><option>3</option><option>4</option></select></label>
      <label>Loot Burst imaš <input type="number" id="c-loot" min="0" max="40" style="width:70px"> / 40</label>
      <label><input type="checkbox" id="c-allopen"> Sve besplatne sezone otvorene</label>
      <label><input type="checkbox" id="c-example"> Primjer boostera sa zalihom (×3)</label>
      <h2>Support</h2>
      <label><input type="checkbox" id="c-iap"> Kupovine pravim novcem rade</label>
      <label><input type="checkbox" id="c-fc"> Free coins (rewarded) uključen</label>
      <label>Free coins <select id="c-fcs"><option>ready</option><option>none</option><option>done</option></select></label>
      <h2>Pristupačnost</h2>
      <label><input type="checkbox" id="c-rm"> Reduce motion</label>
      <h2>Brzo</h2>
      <div class="btns"><button id="c-oh">Otvori Merge Hint</button><button id="c-oa">Otvori Auto Merge</button><button id="c-reset">Reset</button></div>
      <h2>Stanja (PNG)</h2><div class="presets" id="c-presets"></div>
      <p style="margin-top:10px">Visina telefona: <a href="?ratio=20x9">1080×2400</a> · <a href="?ratio=16x9">1080×1920</a></p>`;
    const $ = (id) => c.querySelector("#" + id);
    const sync = () => {
      $("c-coins").value = S.coins; $("c-hint").checked = S.hintOwned; $("c-am").value = S.amLevel; $("c-loot").value = S.loot.have;
      $("c-allopen").checked = S.loot.allOpen; $("c-example").checked = S.example; $("c-iap").checked = S.iap; $("c-fc").checked = S.freeCoins;
      $("c-fcs").value = ["ready", "none", "done"].includes(S.fc.state) ? S.fc.state : "ready"; $("c-rm").checked = S.reduce;
    };
    sync();
    const ch = (id, fn) => $(id).addEventListener("change", (e) => { live(); fn(e.target); refresh(); });
    ch("c-coins", (e) => setCoins(parseInt(e.value || "0", 10), { instant: true }));
    ch("c-hint", (e) => { S.hintOwned = e.checked; });
    ch("c-am", (e) => { S.amLevel = +e.value; S.amSel = Math.min(4, S.amLevel + 1); });
    ch("c-loot", (e) => { S.loot.have = +e.value; });
    ch("c-allopen", (e) => { S.loot.allOpen = e.checked; buildBoosters(); });
    ch("c-example", (e) => { S.example = e.checked; buildBoosters(); });
    ch("c-iap", (e) => { S.iap = e.checked; });
    ch("c-fc", (e) => { S.freeCoins = e.checked; buildSupport(); });
    ch("c-fcs", (e) => { S.fc.state = e.value; S.fc.left = e.value === "done" ? 0 : 3; });
    ch("c-rm", (e) => { setReduce(e.checked); });
    $("c-oh").onclick = () => { live(); selectTab("boosters"); openSheet("merge_hint"); };
    $("c-oa").onclick = () => { live(); selectTab("boosters"); openSheet("auto_merge"); };
    $("c-reset").onclick = () => { location.href = location.pathname; };
    const pr = $("c-presets");
    for (const name of MM.states()) {
      const b = h("button", "", pr, name);
      b.onclick = () => { const q = new URLSearchParams(location.search); q.set("state", name); q.delete("t"); location.search = q.toString(); };
    }
  }

  // =========================================================== states (PNG) and scripted videos
  /** Each state: setup(S) before mount, then fn() after mount (may schedule actions with at()). */
  const ST = {};
  function def(name, setup, after_) { ST[name] = { setup, after: after_ }; MM.state(name, () => run(name)); }
  async function run(name) {
    try {
      const st = ST[name];
      if (st.setup) st.setup(S);
      setReduce(S.reduce);
      mount();
      if (S.tab !== "boosters") { const t = S.tab; S.tab = "boosters"; selectTabInstant(t); }
      refresh();
      if (st.after) st.after();
      buildControls();
    } catch (e) {
      window.__mmError = String(e && e.stack || e);
      throw e;
    }
  }
  function selectTabInstant(id) {
    S.tab = id;
    tabsRow.querySelectorAll(".tab").forEach((b) => b.classList.toggle("on", b.dataset.tab === id));
    for (const k in pages) pages[k].classList.toggle("hidden", k !== id);
  }
  const q = (sel) => () => demoTap(sel);
  const atT = (t, fn) => at(t, fn);

  // ---- Boosters list
  def("boosters");
  def("boosters-confirm", null, () => atT(0, q('[data-b="merge_hint"] .buy')));
  def("boosters-short", (s) => { s.coins = 320; s.stash.tulip = 2; s.amLevel = 0; }, () => atT(0, () => {}));
  def("boosters-short-tap", (s) => { s.coins = 320; }, () => atT(0, q('[data-b="loot_burst"] .buy')));
  def("boosters-owned", (s) => { s.hintOwned = true; s.amLevel = 2; s.coins = 920; });
  def("boosters-max", (s) => { s.hintOwned = true; s.amLevel = 4; s.coins = 5120; s.loot.have = 36; });
  def("boosters-loot-confirm", null, () => atT(0, q('[data-b="loot_burst"] .buy')));
  def("boosters-loot-bought", null, () => { atT(0, q('[data-b="loot_burst"] .buy')); atT(0.4, q('[data-b="loot_burst"] .buy')); });
  def("boosters-loot-goal", (s) => { s.loot.have = 37; }, () => { atT(0, q('[data-b="loot_burst"] .buy')); atT(0.4, q('[data-b="loot_burst"] .buy')); });
  def("boosters-loot-home", (s) => { s.loot.have = 42; }, () => atT(0, q('[data-b="loot_burst"] .buy')));   // owner B3 B
  def("boosters-all-open-stock", (s) => { s.loot.allOpen = true; s.example = true; s.hintOwned = true; s.amLevel = 2; });
  def("boosters-rm", (s) => { s.reduce = true; });
  // ---- Merge Hint sheet (stageT = time inside the 10 s preview loop)
  // PNGs are taken at t = 0.5 (taps at 0..0.17 have settled), so the stage runs 0.5 s behind `t` here
  const hintAt = (t, extra) => () => { atT(0, () => openSheet("merge_hint", { instant: true, stageT: t - 0.5 })); if (extra) extra(); };
  def("hint-hold", null, hintAt(1.3));
  def("hint-drag", null, hintAt(1.9));
  def("hint-merge-t2", null, hintAt(2.3));
  def("hint-t3-muncher-frozen", null, hintAt(4.2));   // T3 ring (0.22 s) still visible
  def("hint-confirm", null, hintAt(1.3, () => atT(0.05, q("#sheet-layer .buy"))));
  def("hint-owned", (s) => { s.hintOwned = true; s.coins = 920; }, hintAt(1.3));
  def("hint-short", (s) => { s.coins = 320; }, hintAt(1.3, () => atT(0.05, q("#sheet-layer .buy"))));
  def("hint-reduce-motion", (s) => { s.reduce = true; }, () => atT(0, () => openSheet("merge_hint", { instant: true })));
  def("hint-opening", null, () => atT(0, () => openSheet("merge_hint", { stageT: 0.2 })));
  // ---- Auto Merge sheet
  const autoAt = (t, setLv) => () => atT(0, () => { if (setLv) S.amSel = setLv; openSheet("auto_merge", { instant: true, stageT: t - 0.5 }); });
  def("auto-wait", (s) => { s.amSel = 2; }, autoAt(4.5));
  def("auto-aim", (s) => { s.amSel = 2; }, autoAt(6.1));
  def("auto-flight", (s) => { s.amSel = 2; }, autoAt(6.45));
  def("auto-merge", (s) => { s.amSel = 2; }, autoAt(6.75));
  def("auto-short-flower", (s) => { s.amSel = 2; s.stash.sunflower = 4; }, () => { autoAt(4.5)(); atT(0.05, q("#sheet-layer .buy")); });
  def("auto-confirm", (s) => { s.amLevel = 1; s.amSel = 2; s.stash.sunflower = 12; }, () => { autoAt(4.5)(); atT(0.05, q("#sheet-layer .buy")); });
  def("auto-max", (s) => { s.amLevel = 4; s.amSel = 4; }, autoAt(2.7));
  def("auto-reduce-motion", (s) => { s.reduce = true; s.amSel = 2; }, autoAt(0));
  // ---- Run boosts (round 7): Magnet, Twin Seeds, Loot Boost — the same sheet as Auto Merge
  const runAt = (track, t, setLv) => () => atT(0, () => { if (setLv) S.sel[track] = setLv; openSheet(track, { instant: true, stageT: t - 0.5 }); });
  const toRun = () => { const e = document.querySelector('[data-sec="run"]'); pages.boosters.scrollTop = e.offsetTop - 24; };
  def("boosters-run", null, () => atT(0, toRun));
  def("magnet-pull", (s) => { s.sel.magnet = 2; }, runAt("magnet", 2.3));
  def("magnet-lv1", (s) => { s.sel.magnet = 1; }, runAt("magnet", 6.0));
  def("magnet-lv4", (s) => { s.sel.magnet = 4; }, runAt("magnet", 6.0));
  def("magnet-confirm", (s) => { s.coins = 2420; }, () => { runAt("magnet", 4.47)(); atT(0.05, q("#sheet-layer .buy")); });
  def("magnet-rm", (s) => { s.reduce = true; }, runAt("magnet", 0.5));
  def("twin-pair", (s) => { s.sel.twin = 2; }, () => atT(0, () => { openSheet("twin", { instant: true, stageT: 0 }); sheet.stageT0 = CUR - (sheet.stage.sc.cardAt(sheet.stage.sc) - 0.05) + 0.5; }));
  def("twin-lv4-end", (s) => { s.sel.twin = 4; }, () => atT(0, () => { openSheet("twin", { instant: true, stageT: 0 }); sheet.stageT0 = CUR - (sheet.stage.sc.L - 0.6) + 0.5; }));
  def("twin-rm", (s) => { s.reduce = true; s.sel.twin = 1; }, runAt("twin", 0.5));
  def("loot-run", (s) => { s.sel.loot = 2; }, runAt("loot", 4.6));
  def("loot-tray", (s) => { s.sel.loot = 2; }, runAt("loot", 8.2));
  def("loot-lv4-tray", (s) => { s.sel.loot = 4; }, runAt("loot", 8.2));
  def("loot-rm", (s) => { s.reduce = true; s.sel.loot = 3; }, () => atT(0, () => { openSheet("loot", { instant: true }); }));
  def("magnet-max", (s) => { s.lv.magnet = 4; s.sel.magnet = 4; }, runAt("magnet", 6.5));
  // decision 17: the next level is paid with Harvest Pumpkin (11 - 2 < 40 kept for Frost Orchard)
  def("magnet-kept", (s) => { s.lv.magnet = 2; s.sel.magnet = 3; }, runAt("magnet", 6.0));
  // ---- missing flower / coins: the Shop button shakes, then the hub slides to Camp (FIX-TEL-9d)
  const SHORT_TWIN = (s) => { s.stash.tulip = 2; s.sel.twin = 1; };
  def("route-shake", SHORT_TWIN, () => { runAt("twin", 3.0)(); atT(0.05, q("#sheet-layer .buy")); });
  def("route-slide", SHORT_TWIN, () => { runAt("twin", 3.0)(); atT(0.05, q("#sheet-layer .buy")); });
  // ---- Home: Boosts tile + sheet (main_menu.gd), the same preview sheet from a card
  const HOME = (extra) => (s) => { s.view = "home"; if (extra) extra(s); };
  def("home", HOME());
  def("home-boosts", HOME(), () => atT(0, () => openHomeSheet({ instant: true })));
  def("home-boosts-tap", HOME(), () => atT(0, q(".bt-tile")));
  def("home-boosts-done", HOME((s) => { s.coins = 2420; }), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0.05, q('.ucard[data-t="loot"] .uface')); });
  def("home-boosts-short", HOME((s) => { s.stash.tulip = 2; s.stash.sunflower = 4; s.coins = 300; s.lv.loot = 2; }), () => atT(0, () => openHomeSheet({ instant: true })));
  def("home-boosts-max", HOME((s) => { s.lv = { magnet: 4, loot: 4, twin: 4, automerge: 4 }; }), () => atT(0, () => openHomeSheet({ instant: true })));
  def("home-preview", HOME(), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, () => { openSheet("magnet", { instant: true, from: "home", stageT: 2.27 }); }); });
  def("home-preview-loot", HOME(), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, () => { openSheet("loot", { instant: true, from: "home", stageT: 8.2 }); }); });
  // round 8: the new Home list (owner 2026-12-29: "make it look like the Shop and the Journal")
  const K8 = (extra) => HOME((s) => { s.lv = { magnet: 2, loot: 1, twin: 0, automerge: 3 }; s.sel = { magnet: 3, loot: 2, twin: 1, automerge: 4 }; if (extra) extra(s); });
  def("k8-home", K8(), () => atT(0, () => openHomeSheet({ instant: true })));
  def("k8-home-max", K8((s) => { s.lv.magnet = 4; }), () => atT(0, () => openHomeSheet({ instant: true })));
  def("k8-home-short", K8((s) => { s.stash.tulip = 2; s.stash.sunflower = 4; s.coins = 300; }), () => atT(0, () => openHomeSheet({ instant: true })));
  def("k8-home-bought", K8(), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0.05, q('.ucard[data-t="twin"] .uface')); });
  def("k8-home-preview", K8(), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, () => { openSheet("twin", { instant: true, from: "home", stageT: 4.4 }); }); });
  def("k8-home-opening", K8(), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0.05, q('.ucard[data-t="twin"] h4')); });
  def("k8-home-route", K8((s) => { s.stash.tulip = 2; }), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0.05, q('.ucard[data-t="twin"] .uface')); });
  def("home-preview-open", HOME(), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0.05, q('.ucard[data-t="twin"] h4')); });
  def("home-rm", HOME((s) => { s.reduce = true; }), () => atT(0, () => openHomeSheet({ instant: true })));
  // ---- Camp: the three cases of the missing highlight (taps at 0 -> Camp settles at ~0.75 s)
  const CAMP_T = 1.2;    // PNG time: ring blink done (0.46 + 0.28 + 1 frame + 0.96)
  def("camp-need-flower", HOME((s) => { s.stash.tulip = 2; }), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, q('.ucard[data-t="twin"] .uface')); });
  def("camp-ghost-catch", HOME((s) => { s.stash.tulip = 0; s.seeds.tulip = 0; }), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, q('.ucard[data-t="twin"] .uface')); });
  def("camp-ghost-merge", HOME((s) => { s.stash.tulip = 0; s.seeds.tulip = 3; }), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, q('.ucard[data-t="twin"] .uface')); });
  def("camp-need-coins", HOME((s) => { s.coins = 300; s.lv.loot = 2; }), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, q('.ucard[data-t="loot"] .uface')); });
  def("camp-from-shop", (s) => { s.coins = 300; s.lv.loot = 2; s.sel.loot = 3; }, () => { runAt("loot", 3.0)(); atT(0.05, q("#sheet-layer .buy")); });
  def("camp-rm", HOME((s) => { s.reduce = true; s.stash.tulip = 2; }), () => { atT(0, () => openHomeSheet({ instant: true })); atT(0, q('.ucard[data-t="twin"] .uface')); });
  def("camp", (s) => { s.view = "camp"; s.campTab = "flowers"; });
  // ---- Support
  def("support-unavailable", (s) => { s.tab = "support"; s.freeCoins = false; });
  def("support-free-ready", (s) => { s.tab = "support"; });
  def("support-free-loading", (s) => { s.tab = "support"; }, () => atT(0, q(".fc")));
  def("support-free-none", (s) => { s.tab = "support"; s.fc.state = "none"; });
  def("support-free-done", (s) => { s.tab = "support"; s.fc.state = "done"; s.fc.left = 0; });
  def("support-ad-playing", (s) => { s.tab = "support"; }, () => atT(0, q(".fc")));
  def("support-free-reward", (s) => { s.tab = "support"; }, () => atT(0, q(".fc")));
  def("boosters-bought", null, () => { atT(0, q('[data-b="merge_hint"] .buy')); atT(0.3, q('[data-b="merge_hint"] .buy')); });
  def("support-na-tap", (s) => { s.tab = "support"; }, () => atT(0, q(".sup .buy")));
  def("support-iap", (s) => { s.tab = "support"; s.iap = true; });
  def("support-iap-busy", (s) => { s.tab = "support"; s.iap = true; }, () => atT(0, q(".sup .buy")));
  def("support-iap-owned", (s) => { s.tab = "support"; s.iap = true; s.removeAds = true; s.starter = true; });
  def("support-restoring", (s) => { s.tab = "support"; s.iap = true; }, () => atT(0, q(".restore")));
  // ---- Videos (render.py --seq): taps are scripted on the same clock
  def("video-merge-hint", (s) => { s.coins = 2420; }, () => {
    atT(0.8, q('[data-b="merge_hint"] .vig'));
    atT(12.6, q("#sheet-layer .buy"));
    atT(13.5, q("#sheet-layer .buy"));
    atT(16.0, q("#sheet-layer .close"));
  });
  def("video-auto-merge", (s) => { s.amLevel = 1; s.amSel = 2; s.stash.sunflower = 12; s.coins = 2420; }, () => {
    atT(0.8, q('[data-b="auto_merge"] .vig'));       // Lv 2 preview: first pair at ~6.9 s
    atT(8.4, q("#sheet-layer .lvl:nth-child(4)"));   // Lv 4: a pair every 2 s
    atT(14.2, q("#sheet-layer .buy"));
    atT(15.0, q("#sheet-layer .buy"));               // bought: Lv 2 own, Lv 3 is next
  });
  def("video-loot-support", null, () => {
    atT(0.8, q('[data-b="loot_burst"] .buy'));
    atT(1.6, q('[data-b="loot_burst"] .buy'));
    atT(5.2, q('.tab[data-tab="support"]'));
    atT(6.4, q(".fc"));
    atT(12.4, q(".sup .buy"));
  });

  // Round 7 videos: each preview from the Shop, then the same sheet from Home, then the missing route
  def("video-magnet", (s) => { s.coins = 2420; }, () => {
    atT(0.3, toRun);
    atT(0.9, q('[data-b="magnet"] .vig'));             // Lv 2 preview (reach 150)
    atT(10.2, q("#sheet-layer .lvl:nth-child(4)"));   // Lv 4: reach 260, the next lane too
    atT(19.4, q("#sheet-layer .buy"));
    atT(20.2, q("#sheet-layer .buy"));                // two taps: Lv 2 bought (10 Sunfence + 250 coins)
    atT(22.4, q("#sheet-layer .close"));
  });
  def("video-twin", (s) => { s.coins = 2420; s.view = "home"; }, () => {
    atT(0.8, q(".bt-tile"));                          // Home: Boosts tile -> the four cards
    atT(2.2, q('.ucard[data-t="twin"] h4'));          // a card opens the same preview as the Shop (Lv 1: 2 pairs in 25)
    atT(8.4, q("#sheet-layer .lvl:nth-child(4)"));   // Lv 4: 8 pairs in 25
    atT(15.0, q("#sheet-layer .buy"));
    atT(15.8, q("#sheet-layer .buy"));
    atT(17.6, q("#sheet-layer .close"));
  });
  def("video-loot", (s) => { s.coins = 2420; }, () => {
    atT(0.3, toRun);
    atT(0.9, q('[data-b="loot_boost"] .vig'));
    atT(12.0, q("#sheet-layer .lvl:nth-child(4)"));
    atT(22.4, q("#sheet-layer .close"));
  });
  def("video-missing-camp", (s) => { s.view = "home"; s.stash.tulip = 2; s.stash.pumpkin = 4; s.coins = 300; s.lv.twin = 0; s.lv.loot = 2; s.sel.loot = 3; }, () => {
    atT(0.8, q(".bt-tile"));
    atT(2.2, q('.ucard[data-t="twin"] .uface'));     // short of Barn Tulip: shake, then Camp
    atT(6.6, () => {});                               // the highlight clears itself at ~6.4 s
    atT(7.2, q('.mm-tab[data-tab="shop"]'));
    atT(8.4, toRun);
    atT(8.9, q('[data-b="loot_boost"] .vig'));
    atT(11.6, q("#sheet-layer .buy"));                // short of coins: Camp · Seeds + coin ring
  });

  window.addEventListener("DOMContentLoaded", () => MM.boot("boosters"));
})();
