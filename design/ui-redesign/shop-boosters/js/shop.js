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
    coins: 2420, hintOwned: false, amLevel: 1, amSel: 2,
    stash: { tulip: 7, sunflower: 12, pumpkin: 3 },
    loot: { have: 11, need: 40, flower: "pumpkin", season: "Frost Orchard", seasonFlower: "crystal_peony", step: 0, allOpen: false },
    iap: false, freeCoins: true, fc: { state: "ready", left: 3, daily: 3, amount: 40 },
    removeAds: false, starter: false, example: false,
    tab: "boosters", confirm: null, bought: null, busy: null, restoring: false,
    reduce: MM.reduceMotion,
  };
  // Loot Burst art (ui-capture branch): the season whose ★3 flower the burst gives
  const LOOT_ART = { pumpkin: "art/loot_burst_country_bloom.svg", crystal_peony: "art/loot_burst_frost_orchard.svg" };
  const AM_SEC = [0, 8, 6, 4, 2];
  const AM_COST = [null, { f: "tulip", n: 5, c: 100 }, { f: "sunflower", n: 10, c: 250 }, { f: "pumpkin", n: 2, c: 500 }, { f: "pumpkin", n: 5, c: 800 }];
  const FLOWER_NAME = { tulip: "Tulip", sunflower: "Sunflower", pumpkin: "Pumpkin", crystal_peony: "Crystal Peony" };

  // Booster catalog — a new booster is one row here (+ a preview scenario if it has a sheet).
  const SECTIONS = [
    { id: "arena", title: "Arena helpers", icon: "ui/arena/icon_target.svg" },
    { id: "season", title: "Season boosts", icon: "ui/chrome/icon_flower.svg" },
  ];
  const BOOSTERS = [
    { id: "merge_hint", section: "arena", kind: "once", name: "Merge Hint", sub: "Marks the closest match", price: 1500, preview: "hint", icon: "ui/arena/icon_target.svg", iconBg: "#DCF5EC" },
    { id: "auto_merge", section: "arena", kind: "levels", name: "Auto Merge", sub: "Merges a matching pair for you", preview: "auto", icon: "ui/arena/icon_auto_merge.svg", iconBg: "#DCF0F0" },
    { id: "example", section: "arena", kind: "stock", name: "Example booster", sub: "How a booster with stock looks", price: 500, preview: null, icon: "ui/chrome/icon_special.svg", demo: true },
    { id: "loot_burst", section: "season", kind: "repeat", name: "Loot Burst", sub: "", price: 1000, preview: null },
  ];
  const visibleBooster = (b) => (b.id === "example" ? S.example : b.id === "loot_burst" ? !S.loot.allOpen : true);

  // =========================================================== mount
  let ph, gp, ov, pages = {}, tabsRow, sheet = null, needEl = null, toastEl = null;
  let OVH = 2400;
  function mount() {
    ph = MM.phone.mount({ tab: "shop", coins: S.coins, seeds: 100, flowers: 38 });
    const pageH = ph.page.clientHeight / SCALE;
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
    btn.className = "buy " + (btn.classList.contains("big") ? "big " : "") + ({ "coins.buy": "", "coins.confirm": "confirm", "coins.short": "short", "money.buy": "money", "money.busy": "busy", "money.dim": "dim", owned: "owned", bought: "owned bought", na: "na", play: "play" }[cfg.state] || "");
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
  function amCost() {
    const nx = S.amLevel + 1;
    if (nx > 4) return null;
    const c = AM_COST[nx];
    const have = S.stash[c.f] || 0;
    return { level: nx, coins: c.c, flowers: [{ type: c.f, n: c.n, miss: have < c.n, need: c.n - have }] };
  }
  function buyHint(btn) {
    // like a coin look (shop_screen.gd:540): coins_spend, "✓ Yours" + ring, no toast
    coinFlow("merge_hint", 1500, btn, () => { S.hintOwned = true; markBought("merge_hint", "Yours"); });
  }
  function buyAuto(btn) {
    const c = amCost();
    if (!c) return;
    // the same act as the Boosts sheet on Home (main_menu.gd:871): upgrade (+ haptic 25), no toast
    coinFlow("auto_merge", c.coins, btn, () => {
      for (const f of c.flowers) S.stash[f.type] -= f.n;
      S.amLevel = c.level;
      S.amSel = Math.min(4, S.amLevel + 1);
      markBought("auto_merge", `Lv ${c.level}`);
      if (sheet && sheet.id === "auto_merge") restartPreview(sheet, S.amSel);
    }, c.flowers, { sound: "upgrade" });
  }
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
    if (b.preview) {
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
    const buyFn = b.id === "merge_hint" ? buyHint : b.id === "auto_merge" ? buyAuto : buyExample;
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
      } else if (b.id === "auto_merge") {
        const max = S.amLevel >= 4;
        card.classList.toggle("yours", max);
        card._tag.className = "tag" + (S.amLevel > 0 ? " mint" : "");
        card._tag.innerHTML = S.amLevel > 0 ? `Lv ${S.amLevel} · every ${AM_SEC[S.amLevel]}s` : "Off";
        card._lv.innerHTML = [1, 2, 3, 4].map((l) => `<span class="${l <= S.amLevel ? "on" : ""}"></span>`).join("") + `<b>${max ? "Max" : "Country Bloom"}</b>`;
        card._sub.textContent = b.sub;
        const c = amCost();
        if (boughtCfg(b.id)) setBuy(card._btn, boughtCfg(b.id));
        else if (max) setBuy(card._btn, { state: "owned", label: "Max" });
        else {
          const short = S.coins < c.coins || c.flowers.some((f) => f.miss);
          setBuy(card._btn, { state: S.confirm === b.id ? "coins.confirm" : short ? "coins.short" : "coins.buy", coins: c.coins, flowers: c.flowers.map((f) => ({ type: f.type, n: f.n, miss: f.miss })) });
        }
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
  function openSheet(id, opt = {}) {
    if (sheet) return;
    const b = BOOSTERS.find((x) => x.id === id);
    clearNeed(); S.confirm = null;
    const layer = h("div", "", ov); layer.id = "sheet-layer"; layer.className = "open";
    const back = h("div", "backdrop", layer);
    const sh = h("div", "sheet", layer);
    h("div", "grab", sh);
    const close = h("button", "close", sh, "<span>×</span>");
    const hd = h("div", "hd", sh);
    const icd = h("div", "ic", hd); icd.style.background = b.iconBg; img(ic(b.icon), "", icd);
    const tx = h("div", "", hd);
    h("h2", "", tx, b.name);
    const sub = h("p", "", tx, id === "merge_hint" ? "Hold a seed: its closest match gets marked" : "Merges a matching pair for you, in the Arena");
    const sw = h("div", "stagew", sh);
    const stage = new window.ArenaStage(sw, { kind: id === "merge_hint" ? "hint" : "auto", W: 1093, H: 978, level: S.amSel, reduce: S.reduce });
    h("div", "chipl", sw, "Country Bloom · Arena");
    if (S.reduce) h("div", "chipl rm", sw, "Reduce motion");
    const ticker = h("div", "ticker", sw); const tick = h("i", "", ticker);
    const s = { id, layer, back, sh, stage, sub, t0: CUR, stageT0: CUR - (opt.stageT || 0), closing: false, dragY: 0 };
    if (id === "merge_hint") {
      const steps = h("div", "steps", sh);
      s.steps = ["Hold a seed", "Closest match is marked", "Drop to merge"].map((t, i) => h("div", "step", steps, `<span class="n">${i + 1}</span><span>${t}</span>`));
      s.say = h("p", "say", sh, "Only you see the mark. You still choose where to drop.");
    } else {
      const lv = h("div", "levels", sh);
      s.lvls = [1, 2, 3, 4].map((l) => {
        const e = h("button", "lvl", lv, `<b>Lv ${l}</b><small>every ${AM_SEC[l]}s</small>`);
        onTap(e, () => { S.amSel = l; restartPreview(s, l); refreshSheet(); }, null, "ui_tap");
        return e;
      });
      s.say = h("p", "say", sh, "");
    }
    const row = h("div", "buyrow", sh);
    s.btn = h("button", "buy big", row);
    onTap(s.btn, () => (id === "merge_hint" ? buyHint(s.btn) : buyAuto(s.btn)), s.btn, buySnd(s.btn));
    s.fine = h("p", "fine", sh, id === "merge_hint" ? "Yours for good, in every season." : "Each season has its own Auto Merge level.");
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
  /** New preview level (or a bought level): the loop starts again, and so do its two sound loops. */
  function restartPreview(s, level) {
    s.stage.setLevel(level);
    s.stageT0 = CUR;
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
   *  UiMotion.dur; the dim fades 0.28 s linear (not through UiMotion). */
  function closeSheet() {
    if (!sheet || sheet.closing) return;
    const s = sheet; s.closing = true; S.confirm = null; clearNeed();
    sfx("ui_close");
    const done = () => { s.layer.remove(); renderers.delete(sheetFrame); if (sheet === s) sheet = null; refresh(); };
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
      const i = Math.floor(Math.max(0, n - s.stageT0) / 2.4) % st.sc.stills.length;
      st.renderStill(i);
      if (s.steps) s.steps.forEach((e, k) => e.classList.toggle("on", k === i));
      s.sh.querySelector(".ticker i").style.transform = "scaleX(0)";
      return;
    }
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
    } else {
      s.lvls.forEach((e, k) => {
        const l = k + 1;
        e.className = "lvl" + (l <= S.amLevel ? " own" : "") + (l === S.amLevel + 1 ? " next" : "") + (l === S.amSel ? " sel" : "");
        e.querySelectorAll(".ck,.nx").forEach((x) => x.remove());
        if (l <= S.amLevel) h("span", "ck", e, `<img src="${ic("ui/chrome/check_confirm.svg")}" alt="">`);
        if (l === S.amLevel + 1) h("span", "nx", e, "Next");
      });
      const now = S.amLevel ? `Now <b>every ${AM_SEC[S.amLevel]}s</b>` : "Now <b>off</b>";
      s.say.innerHTML = `Preview: Lv ${S.amSel}, a pair every ${AM_SEC[S.amSel]}s · ${now}`;
      const c = amCost();
      if (boughtCfg("auto_merge")) setBuy(s.btn, boughtCfg("auto_merge"));
      else if (!c) setBuy(s.btn, { state: "owned", label: "Max level" });
      else {
        const short = S.coins < c.coins || c.flowers.some((f) => f.miss);
        setBuy(s.btn, { state: S.confirm === "auto_merge" ? "coins.confirm" : short ? "coins.short" : "coins.buy", coins: c.coins, flowers: c.flowers.map((f) => ({ type: f.type, n: f.n, miss: f.miss })) });
      }
      s.fine.textContent = c ? `Upgrade to Lv ${c.level}: a pair every ${AM_SEC[c.level]}s. Same price as in Boosts on Home.` : "Fastest level. Each season has its own.";
    }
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

  function refresh() { refreshBoosters(); refreshSupport(); refreshSheet(); }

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

  window.addEventListener("DOMContentLoaded", () => MM.boot("boosters"));
})();
