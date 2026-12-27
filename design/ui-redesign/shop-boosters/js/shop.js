/* Shop · Boosters / Support — interactive mockup (UI kit v0 phone + game-px content).
 *
 * Time: everything runs on MM.now() through an event queue, so a frozen ?t= or MM.seek(t)
 * (kit render.py / --seq) shows exactly what the live prototype shows at that time.
 * Content is laid out in real game px (1080 wide) inside a layer scaled to the kit phone.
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
      try { e.fn(); } catch (err) { console.error(err); }
    }
    CUR = nowT;
    for (const tw of tweens) { const p = clamp((nowT - tw.t0) / tw.dur); tw.fn(tw.ease(p), p); }
    renderers.forEach((fn) => {
      try { fn(nowT); } catch (err) { console.error(err); window.__mmError = String(err && err.stack || err); }
    });
  }
  const live = () => { if (!MM.frozen) CUR = MM.now(); };

  // =========================================================== state
  const S = {
    coins: 2420, hintOwned: false, amLevel: 1, amSel: 2,
    stash: { tulip: 7, sunflower: 12, pumpkin: 3 },
    loot: { have: 11, need: 40, flower: "pumpkin", season: "Frost Orchard", seasonFlower: "crystal_peony", step: 0, allOpen: false },
    iap: false, freeCoins: true, fc: { state: "ready", left: 3, daily: 3, amount: 40 },
    removeAds: false, starter: false, example: false,
    tab: "boosters", confirm: null, busy: null, restoring: false,
    reduce: MM.reduceMotion,
  };
  // Loot Burst art (ui-capture branch): the season whose ★3 flower the burst gives
  const LOOT_ART = { pumpkin: "art/loot_burst_country_bloom.svg", crystal_peony: "art/loot_burst_frost_orchard.svg" };
  const LOOT_CHAIN = [
    { season: "Frost Orchard", flower: "pumpkin", seasonFlower: "crystal_peony", need: 40 },
    { season: "Lantern Meadow", flower: "crystal_peony", seasonFlower: "midnight_lotus", need: 45 },
  ];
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

  // =========================================================== press handling (fires on release)
  function onTap(el, fn, pressEl) {
    el._tap = fn;
    el._press = pressEl || el;
    let sx = 0, sy = 0, down = false;
    el.addEventListener("pointerdown", (e) => { down = true; sx = e.clientX; sy = e.clientY; (el._press).classList.add("pressed"); e.stopPropagation(); });
    el.addEventListener("pointermove", (e) => { if (down && Math.hypot(e.clientX - sx, e.clientY - sy) > 8) { down = false; el._press.classList.remove("pressed"); } });
    el.addEventListener("pointerleave", () => { down = false; el._press.classList.remove("pressed"); });
    el.addEventListener("pointerup", (e) => {
      el._press.classList.remove("pressed");
      if (!down) return; down = false; e.stopPropagation();
      live(); fn();
    });
  }
  function enableDragScroll(page) {
    let y0 = 0, s0 = 0, drag = false;
    page.addEventListener("pointerdown", (e) => { drag = true; y0 = e.clientY; s0 = page.scrollTop; });
    addEventListener("pointermove", (e) => { if (drag) page.scrollTop = s0 - (e.clientY - y0) / (gp.getBoundingClientRect().width / 1080); });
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
    after(0.12, () => { el._press.classList.remove("pressed"); el._tap(); });
  }

  // =========================================================== tabs (awning)
  const TAB_IDS = [["seasons", "Seasons"], ["looks", "Looks"], ["boosters", "Boosters"], ["support", "Support"]];
  function buildTabs() {
    const t = h("nav", "", gp); t.id = "tabs";
    const W = 1080, svg = MM.svgEl("svg", { class: "awning", viewBox: `0 0 ${W} 172`, preserveAspectRatio: "none" }, t);
    for (let x = 0, i = 0; x < W; x += 60, i++) MM.svgEl("rect", { x, y: 0, width: 60, height: 150, fill: i % 2 ? "#FFF8F0" : "#A8E6CF" }, svg);
    for (let x = 0, i = 0; x < W + 60; x += 60, i++) MM.svgEl("circle", { cx: x + 30, cy: 150, r: 30, fill: i % 2 ? "#FFF8F0" : "#A8E6CF", stroke: "#2D3436", "stroke-width": 4 }, svg);
    MM.svgEl("rect", { x: 0, y: 0, width: W, height: 150, fill: "none" }, svg);
    tabsRow = h("div", "row", t);
    for (const [id, label] of TAB_IDS) {
      const b = h("button", "tab" + (id === S.tab ? " on" : ""), tabsRow, label);
      b.dataset.tab = id;
      onTap(b, () => selectTab(id));
    }
  }
  function selectTab(id) {
    if (id === S.tab) return;
    const old = S.tab, dir = TAB_IDS.findIndex((x) => x[0] === id) > TAB_IDS.findIndex((x) => x[0] === old) ? 1 : -1;
    S.tab = id;
    tabsRow.querySelectorAll(".tab").forEach((b) => b.classList.toggle("on", b.dataset.tab === id));
    clearNeed(); S.confirm = null;
    const pOld = pages[old], pNew = pages[id];
    pNew.classList.remove("hidden");
    if (S.reduce) { pOld.classList.add("hidden"); pNew.style.opacity = ""; refresh(); return; }
    tween(0.2, (f) => {
      pOld.style.opacity = (1 - f).toFixed(3);
      pNew.style.opacity = f.toFixed(3);
      pNew.style.transform = `translateX(${(dir * 48 * (1 - f)).toFixed(1)}px)`;
    }, E.cubicOut, () => { pOld.classList.add("hidden"); pOld.style.opacity = ""; pNew.style.transform = ""; });
    refresh();
  }

  // =========================================================== buy button
  /** cfg: {state, coins, flowers:[{type,n,miss}], label, money} */
  function setBuy(btn, cfg) {
    const key = JSON.stringify(cfg);
    if (btn._key === key) return;
    const prevState = btn._state;
    btn._key = key; btn._state = cfg.state;
    btn.className = "buy " + (btn.classList.contains("big") ? "big " : "") + ({ "coins.buy": "", "coins.confirm": "confirm", "coins.short": "short", "money.buy": "money", "money.busy": "busy", "money.dim": "dim", owned: "owned", na: "na" }[cfg.state] || "");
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
        html += `${coin()}<span>${fmt(cfg.coins)}</span>`; break;
      case "money.buy": case "money.dim": html = `<span>${cfg.money}</span>`; break;
      case "money.busy": html = `<span class="dots"><i></i><i></i><i></i></span>`; break;
      case "owned": html = `<img class="ck" src="${ic("ui/chrome/check_ink.svg")}" alt=""><span>${cfg.label}</span>`; break;
      case "na": html = `<img src="${ic("ui/chrome/icon_lock_ink.svg")}" alt=""><span>Not available</span>`; break;
    }
    btn.innerHTML = html;
    if (cfg.state === "money.busy") animateDots(btn);
    if (prevState && prevState !== cfg.state && !S.reduce && cfg.state !== "money.busy") {
      tween(0.22, (f) => { btn.style.transform = `scale(${(1 + 0.06 * Math.sin(Math.PI * f)).toFixed(4)})`; }, E.linear, () => { btn.style.transform = ""; });
    }
  }
  // the ONE loop of the shop: three dots while the store / ad answers (0.9 s)
  function animateDots(host) {
    const dots = [...host.querySelectorAll(".dots i")];
    const fn = (n) => {
      if (!host.isConnected || !host.querySelector(".dots")) { renderers.delete(fn); return; }
      dots.forEach((d, i) => {
        const p = ((n / 0.9 - i * 0.18) % 1 + 1) % 1;
        const k = S.reduce ? 0.6 : 0.35 + 0.65 * Math.max(0, Math.sin(Math.PI * p));
        d.style.opacity = k.toFixed(2);
        d.style.transform = S.reduce ? "" : `translateY(${(-8 * Math.max(0, Math.sin(Math.PI * p))).toFixed(1)}px)`;
      });
    };
    renderers.add(fn);
  }
  function shake(el) {
    if (S.reduce) return;
    tween(0.32, (f, p) => { el.style.translate = `${(16 * Math.sin(p * Math.PI * 5) * (1 - p)).toFixed(1)}px 0`; }, E.linear, () => { el.style.translate = ""; });
  }
  function pulseCoinChip() {
    const c = ph.coinChip;
    if (S.reduce) return;
    tween(0.36, (f, p) => { c.style.transform = `scale(${(1 + 0.08 * Math.sin(Math.PI * p)).toFixed(4)})`; }, E.linear, () => { c.style.transform = ""; });
  }
  function showNeed(btn, text) {
    clearNeed();
    const p = ovPos(btn, 0.5, 0);
    needEl = h("div", "need", ov, text);
    const w = needEl.offsetWidth;
    needEl.style.left = clamp(p.x - w / 2, 24, 1056 - w) + "px";
    needEl.style.top = (p.y - 110) + "px";
    const me = needEl;
    if (!S.reduce) tween(0.16, (f) => { me.style.transform = `translateY(${(10 * (1 - f)).toFixed(1)}px)`; me.style.opacity = f.toFixed(2); });
    after(1.6, () => { if (needEl === me) clearNeed(); });
  }
  function clearNeed() { if (needEl) { needEl.remove(); needEl = null; } }
  function toast(text, iconSrc, bg) {
    if (toastEl) toastEl.remove();
    const t = toastEl = h("div", "toast", ov, `<span class="d"><img src="${iconSrc}" alt=""></span><span>${text}</span>`);
    const navTop = ph.nav ? ovPos(ph.nav, 0.5, 0).y : OVH;
    t.style.top = (navTop - 150) + "px";
    t.style.left = (540 - t.offsetWidth / 2) + "px";
    if (S.reduce) t.style.opacity = "1";
    else tween(0.18, (f) => { t.style.opacity = f.toFixed(2); t.style.transform = `translateY(${(24 * (1 - f)).toFixed(1)}px)`; });
    after(1.6, () => { if (toastEl !== t) return; tween(0.18, (f) => { t.style.opacity = (1 - f).toFixed(2); }, E.linear, () => { t.remove(); if (toastEl === t) toastEl = null; }); });
  }
  function setCoins(to, opts = {}) {
    const from = S.coins; S.coins = to;
    const b = ph.coinChip.querySelector("b");
    if (opts.instant || S.reduce) { b.textContent = fmt(to); return; }
    tween(0.5, (f) => { b.textContent = fmt(Math.round(lerp(from, to, f))); });
    const d = to - from;
    if (d === 0) return;
    const p = ovPos(ph.coinChip, 0.5, 1);
    const pop = h("div", "spend-pop" + (d > 0 ? " plus" : ""), ov, (d > 0 ? "+" : "−") + fmt(Math.abs(d)));
    pop.style.left = (p.x - 60) + "px"; pop.style.top = (p.y + 14) + "px";
    tween(0.7, (f, raw) => { pop.style.transform = `translateY(${(46 * f).toFixed(1)}px)`; pop.style.opacity = (raw < 0.6 ? 1 : 1 - (raw - 0.6) / 0.4).toFixed(2); }, E.cubicOut, () => pop.remove());
  }

  // =========================================================== purchase logic
  function coinFlow(id, price, btn, grant, flowers) {
    clearNeed();
    const missF = (flowers || []).filter((f) => f.miss);
    if (S.coins < price || missF.length) {
      S.confirm = null; refresh();
      shake(btn);
      if (S.coins < price) pulseCoinChip();
      const parts = [];
      for (const f of missF) parts.push(`${f.need} more ${FLOWER_NAME[f.type]}`);
      if (S.coins < price) parts.push(`${fmt(price - S.coins)} more coins`);
      showNeed(btn, "Need " + parts.join(" + "));
      return;
    }
    if (S.confirm !== id) {
      S.confirm = id; const stamp = CUR; S.confirmAt = stamp; refresh();
      after(3.0, () => { if (S.confirm === id && S.confirmAt === stamp) { S.confirm = null; refresh(); } });
      return;
    }
    S.confirm = null;
    setCoins(S.coins - price);
    grant();
    refresh();
  }
  function amCost() {
    const nx = S.amLevel + 1;
    if (nx > 4) return null;
    const c = AM_COST[nx];
    const have = S.stash[c.f] || 0;
    return { level: nx, coins: c.c, flowers: [{ type: c.f, n: c.n, miss: have < c.n, need: c.n - have }] };
  }
  function buyHint(btn) {
    coinFlow("merge_hint", 1500, btn, () => {
      S.hintOwned = true;
      toast("Merge Hint is on", ic("ui/arena/icon_target.svg"));
    });
  }
  function buyAuto(btn) {
    const c = amCost();
    if (!c) return;
    coinFlow("auto_merge", c.coins, btn, () => {
      for (const f of c.flowers) S.stash[f.type] -= f.n;
      S.amLevel = c.level;
      S.amSel = Math.min(4, S.amLevel + 1);
      if (sheet && sheet.id === "auto_merge") { sheet.stage.setLevel(S.amSel); sheet.stageT0 = CUR; }
      toast(`Auto Merge · every ${AM_SEC[S.amLevel]}s`, ic("ui/arena/icon_auto_merge.svg"));
    }, c.flowers);
  }
  function buyLoot(btn) {
    coinFlow("loot_burst", 1000, btn, () => lootGrant());
  }
  function buyExample(btn) {
    coinFlow("example", 500, btn, () => { S.exampleCount = (S.exampleCount || 3) + 1; toast("+1 Example booster", ic("ui/chrome/icon_special.svg")); });
  }
  function lootGrant() {
    const L = S.loot, card = document.querySelector('[data-b="loot_burst"]');
    const from = L.have, to = Math.min(L.need, L.have + 5);
    L.have = L.have + 5;
    const port = card.querySelector(".port"), bar = card.querySelector(".bar");
    const pp = ovPos(port), bp = ovPos(bar);
    const flowerSrc = window.flowerUrl(L.flower, 3);
    const haveEl = card.querySelector(".bar .have"), nEl = card.querySelector(".gl .n");
    const setBar = (v) => { haveEl.style.width = (100 * Math.min(v, L.need) / L.need).toFixed(2) + "%"; haveEl.style.borderRightWidth = v > 0 ? "" : "0"; nEl.innerHTML = `${Math.round(v)} / ${L.need}`; };
    card._lootAnim = true;
    if (S.reduce) {
      setBar(to);
    } else {
      for (let i = 0; i < 5; i++) {
        after(i * 0.07, () => {
          const fl = h("img", "flyflower", ov); fl.src = flowerSrc;
          const x0 = pp.x - 48 + (i - 2) * 14, y0 = pp.y - 48;
          const tx = bp.x - bp.w / 2 + bp.w * ((from + i + 0.5) / L.need) - 48, ty = bp.y - 48;
          fl.style.left = x0 + "px"; fl.style.top = y0 + "px";
          tween(0.55, (f) => {
            const dx = (tx - x0) * f, dy = (ty - y0) * f - Math.sin(Math.PI * f) * 120;
            fl.style.transform = `translate(${dx.toFixed(1)}px, ${dy.toFixed(1)}px) scale(${lerp(1, 0.55, f).toFixed(3)})`;
          }, E.cubicInOut, () => fl.remove());
        });
      }
      after(0.45, () => tween(0.6, (f) => setBar(lerp(from, to, f)), E.cubicOut));
    }
    after(S.reduce ? 0 : 1.1, () => {
      card._lootAnim = false;
      toast(`+5 ${FLOWER_NAME[L.flower]}`, flowerSrc, "#FFDB80");
      if (L.have >= L.need) {
        after(0.4, () => {
          toast(`${L.season} unlocked!`, ic("ui/chrome/icon_lock.svg"), "#A8E6CF");
          L.step++;
          const nx = LOOT_CHAIN[L.step];
          if (!nx) L.allOpen = true; else Object.assign(L, { have: 0, need: nx.need, flower: nx.flower, season: nx.season, seasonFlower: nx.seasonFlower });
          rebuildBoosters();
        });
      }
      refresh();
    });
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
    onTap(btn, () => buyFn(btn), btn);
    if (b.preview) onTap(card, () => openSheet(b.id), card);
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
    onTap(btn, () => buyLoot(btn), btn);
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
        setBuy(card._btn, S.hintOwned ? { state: "owned", label: "Yours" } : { state: S.confirm === b.id ? "coins.confirm" : S.coins < b.price ? "coins.short" : "coins.buy", coins: b.price });
      } else if (b.id === "auto_merge") {
        const max = S.amLevel >= 4;
        card.classList.toggle("yours", max);
        card._tag.className = "tag" + (S.amLevel > 0 ? " mint" : "");
        card._tag.innerHTML = S.amLevel > 0 ? `Lv ${S.amLevel} · every ${AM_SEC[S.amLevel]}s` : "Off";
        card._lv.innerHTML = [1, 2, 3, 4].map((l) => `<span class="${l <= S.amLevel ? "on" : ""}"></span>`).join("") + `<b>${max ? "Max" : "Country Bloom"}</b>`;
        card._sub.textContent = b.sub;
        const c = amCost();
        if (max) setBuy(card._btn, { state: "owned", label: "Max" });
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
        if (!card._lootAnim) {
          const hv = card.querySelector(".bar .have");
          hv.style.width = (100 * Math.min(L.have, L.need) / L.need).toFixed(2) + "%";
          hv.style.borderRightWidth = L.have > 0 ? "" : "0";
          card.querySelector(".gl .n").innerHTML = `${L.have} / ${L.need}`;
        }
        const add = card.querySelector(".bar .add");
        const a0 = Math.min(L.have, L.need) / L.need, a1 = Math.min(L.have + 5, L.need) / L.need;
        add.style.left = `calc(${(100 * a0).toFixed(2)}% + 4px)`;
        add.style.width = `calc(${(100 * (a1 - a0)).toFixed(2)}% - 8px)`;
        add.style.display = a1 > a0 ? "" : "none";
        const unlocks = L.have + 5 >= L.need;
        card._sub.className = unlocks ? "ok" : "";
        card._sub.textContent = unlocks ? `Unlocks ${L.season}` : `+5 ★3 ${FLOWER_NAME[L.flower]}, right away`;
        card._cap.textContent = `★3 ${FLOWER_NAME[L.flower]} needed to open ${L.season}`;
        setBuy(card._btn, { state: S.confirm === b.id ? "coins.confirm" : S.coins < b.price ? "coins.short" : "coins.buy", coins: b.price });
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
    const s = { id, layer, back, sh, stage, sub, t0: CUR, stageT0: CUR - (opt.stageT || 0), closing: false };
    if (id === "merge_hint") {
      const steps = h("div", "steps", sh);
      s.steps = ["Hold a seed", "Closest match is marked", "Drop to merge"].map((t, i) => h("div", "step", steps, `<span class="n">${i + 1}</span><span>${t}</span>`));
      s.say = h("p", "say", sh, "Only you see the mark. You still choose where to drop.");
    } else {
      const lv = h("div", "levels", sh);
      s.lvls = [1, 2, 3, 4].map((l) => {
        const e = h("button", "lvl", lv, `<b>Lv ${l}</b><small>every ${AM_SEC[l]}s</small>`);
        onTap(e, () => { S.amSel = l; stage.setLevel(l); s.stageT0 = CUR; refreshSheet(); });
        return e;
      });
      s.say = h("p", "say", sh, "");
    }
    const row = h("div", "buyrow", sh);
    s.btn = h("button", "buy big", row);
    onTap(s.btn, () => (id === "merge_hint" ? buyHint(s.btn) : buyAuto(s.btn)), s.btn);
    s.fine = h("p", "fine", sh, id === "merge_hint" ? "Yours for good, in every season." : "Each season has its own Auto Merge level.");
    onTap(close, () => closeSheet());
    onTap(back, () => closeSheet());
    sheetDrag(s, sh);
    sheet = s;
    // fit: on short phones the stage gives up height (bottom-aligned field keeps Pip + seeds)
    const room = OVH - 110;
    if (sh.offsetHeight > room) sw.style.height = Math.max(600, 880 - (sh.offsetHeight - room)) + "px";
    refreshSheet();
    if (opt.instant) { back.style.opacity = "1"; sh.style.transform = ""; }
    else if (S.reduce) {
      tween(0.12, (f) => { back.style.opacity = f.toFixed(3); sh.style.opacity = f.toFixed(3); }, E.linear, () => { sh.style.opacity = ""; });
    } else {
      tween(0.2, (f) => { back.style.opacity = f.toFixed(3); }, E.linear);
      tween(0.42, (f) => { sh.style.transform = `translateY(${(100 * (1 - f)).toFixed(3)}%)`; }, (x) => E.spring(x, 0.78, 16), () => { sh.style.transform = ""; });
    }
    renderers.add(sheetFrame);
  }
  function sheetDrag(s, sh) {
    let y0 = 0, dy = 0, drag = false;
    const startEls = [sh.querySelector(".grab"), sh.querySelector(".hd")];
    startEls.forEach((e) => e.addEventListener("pointerdown", (ev) => { drag = true; y0 = ev.clientY; dy = 0; ev.stopPropagation(); }));
    addEventListener("pointermove", (ev) => {
      if (!drag || sheet !== s) return;
      dy = Math.max(0, (ev.clientY - y0) / (ov.getBoundingClientRect().width / 1080));
      sh.style.transform = `translateY(${dy}px)`;
    });
    addEventListener("pointerup", () => {
      if (!drag || sheet !== s) return; drag = false; live();
      if (dy > 160) closeSheet();
      else { const from = dy; tween(0.22, (f) => { sh.style.transform = `translateY(${(from * (1 - f)).toFixed(1)}px)`; }, (x) => E.backOut(x)); }
    });
  }
  function closeSheet() {
    if (!sheet || sheet.closing) return;
    const s = sheet; s.closing = true; S.confirm = null; clearNeed();
    const done = () => { s.layer.remove(); renderers.delete(sheetFrame); if (sheet === s) sheet = null; refresh(); };
    if (S.reduce) { tween(0.12, (f) => { s.layer.style.opacity = (1 - f).toFixed(3); }, E.linear, done); return; }
    tween(0.2, (f) => { s.sh.style.transform = `translateY(${(100 * f).toFixed(2)}%)`; s.back.style.opacity = (1 - f).toFixed(3); }, E.cubicIn, done);
  }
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
      setBuy(s.btn, S.hintOwned ? { state: "owned", label: "Yours" } : { state: S.confirm === "merge_hint" ? "coins.confirm" : S.coins < 1500 ? "coins.short" : "coins.buy", coins: 1500 });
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
      if (!c) setBuy(s.btn, { state: "owned", label: "Max level" });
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
      onTap(fc, () => freeCoinsTap());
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
    onTap(sup.raBtn, () => moneyTap("remove_ads", sup.raBtn), sup.raBtn);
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
    onTap(sup.spBtn, () => moneyTap("starter_pack", sup.spBtn), sup.spBtn);
    sup.sp = sp;
    sup.restore = h("div", "restore", page, "Restore purchases");
    onTap(sup.restore, () => restoreTap());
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
      openAd(() => {
        f.left -= 1; f.state = f.left > 0 ? "ready" : "done"; refresh();
        setCoins(S.coins + f.amount);
        sup.fcPill._mint = true; sup.fcPill.className = "pill mint"; sup.fcPill.innerHTML = `<img src="${ic("ui/chrome/check_ink.svg")}" alt="">+${f.amount}`;
        if (!S.reduce) tween(0.3, (k) => { sup.fcPill.style.transform = `scale(${(1 + 0.1 * Math.sin(Math.PI * k)).toFixed(3)})`; }, E.linear, () => { sup.fcPill.style.transform = ""; });
        after(0.6, () => { sup.fcPill._mint = false; refresh(); });
        toast(`+${f.amount} coins`, ic("ui/chrome/icon_coin.svg"), "#FFD56B");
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
    if (!S.iap) { showNeed(btn, "Not available in your country yet"); return; }
    if (S.busy || S.restoring || (sku === "remove_ads" ? S.removeAds : S.starter)) return;
    S.busy = sku; refresh();
    after(1.6, () => {
      S.busy = null;
      if (sku === "remove_ads") { S.removeAds = true; toast("Ads are off", ic("ui/chrome/check_ink.svg")); }
      else { S.starter = true; setCoins(S.coins + 1000); toast("Pack added", ic("ui/chrome/icon_special.svg")); }
      refresh();
    });
  }
  function restoreTap() {
    if (!S.iap || S.restoring || S.busy) return;
    S.restoring = true; refresh();
    after(1.4, () => { S.restoring = false; refresh(); toast("Purchases restored", ic("ui/chrome/check_ink.svg")); });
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
    ch("c-rm", (e) => { S.reduce = e.checked; });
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
  def("boosters-loot-unlock", (s) => { s.loot.have = 37; }, () => { atT(0, q('[data-b="loot_burst"] .buy')); atT(0.4, q('[data-b="loot_burst"] .buy')); });
  def("boosters-all-open-stock", (s) => { s.loot.allOpen = true; s.example = true; s.hintOwned = true; s.amLevel = 2; });
  def("boosters-rm", (s) => { s.reduce = true; });
  // ---- Merge Hint sheet (stageT = time inside the 10 s preview loop)
  // PNGs are taken at t = 0.5 (taps at 0..0.17 have settled), so the stage runs 0.5 s behind `t` here
  const hintAt = (t, extra) => () => { atT(0, () => openSheet("merge_hint", { instant: true, stageT: t - 0.5 })); if (extra) extra(); };
  def("hint-hold", null, hintAt(1.3));
  def("hint-drag", null, hintAt(1.9));
  def("hint-merge-t2", null, hintAt(2.3));
  def("hint-t3-muncher-frozen", null, hintAt(4.35));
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
