/* Shop · Looks v3 mockup · looks.js — lista, kartice, kupovina, pop-up (sheet) sa binom.
 *
 * Igrač (početno stanje mockupa): 4,820 coina · ima Pip Blossom (nosi) i Pip Sky · ima Sunset Meadow
 * (nosi) · zadnji viđeni katalog = 2 → paket 3 (Trail) je NEW.
 * Vrijeme: sve animacije idu po MM.now (kit), pa ?t= / MM.seek daju tačan kadar za PNG i video.
 * Scenarij: LK.at(t, fn) izvršava radnju u trenutku t (video i stanja „usred animacije").
 */
(function () {
  "use strict";
  const MM = window.MM;
  const D = window.MM_LOOKS;
  const CAT = D.catalog;
  const LK = (window.LK = {});

  /* ================= podaci ================= */
  const SLOT_ORDER = CAT.slots.slice().sort((a, b) => a.order - b.order);
  const SLOTS = SLOT_ORDER.slice().sort((a, b) => (a.id === "journal_frame") - (b.id === "journal_frame") || a.order - b.order);
  const slotDef = (id) => CAT.slots.find((s) => s.id === id);
  const ITEMS = CAT.items;
  const itemById = (id) => ITEMS.find((i) => i.id === id);
  const itemsIn = (slot) => ITEMS.filter((i) => i.slot === slot).sort((a, b) => a.order - b.order);
  const priceOf = (it) => (it.source === "iap" ? 3000 : it.coin_cost);
  const skinKey = (it) => MM.Rig.resolveSkin(it.id);
  const SEEN_VERSION = 2;
  const isNew = (it) => it.new_since != null && it.new_since > SEEN_VERSION && !P.owned.has(it.id);
  const showsIn = (it) => [...new Set((slotDef(it.slot).applies_to || []).filter((s) => s !== "shop").map((s) => CAT.surfaces[s]))];
  const SEC = {
    pip_skin: { title: "Pip looks", sub: "One look at a time, everywhere Pip goes", pill: "Pip", color: "#A8E6CF" },
    meadow_bg: { title: "Meadow tints", sub: "Tints the run lanes · every season", pill: "Meadow", color: "#FFE3CF" },
    trail: { title: "Trail decor", sub: "Decor beside the run lane", pill: "Trail", color: "#B8D4F0" },
    journal_frame: { title: "Album frames", sub: "Frames for your Bloom Album", pill: "Album", color: "#FFE8B8" },
  };
  const MOOD = {
    meadow_sunset: "sunset", meadow_lavender: "dusk", meadow_moon: "moon", meadow_peach: "haze", meadow_mint: "dew",
  };
  /** Nijansa: „today" = vrijednost iz cosmetics.json; „strong" (prijedlog) = odstupanje × tintK (2). */
  LK.tintMode = MM.param("tintv", "strong");
  LK.tintK = MM.num("tintk", 2.0);
  const tintOf = (it) => {
    const t = it && it.look && it.look.tint;
    if (!t) return null;
    return LK.tintMode === "today" ? t : t.map((v) => +(1 + (v - 1) * LK.tintK).toFixed(3));
  };
  LK.tintOf = tintOf;

  /* ================= igrač ================= */
  const P = (LK.P = {
    coins: MM.num("coins", 4820),
    owned: new Set(["pip_blossom", "pip_sky", "meadow_sunset"]),
    equipped: { pip_skin: "pip_blossom", meadow_bg: "meadow_sunset", trail: "", journal_frame: "" },
    confirm: null, confirmAt: 0, buying: {}, filter: "all",
  });

  /* ================= vrijeme: scenarij + tweenovi ================= */
  const ACTS = [], FX = [];
  LK.at = (t, fn) => { ACTS.push({ t, fn }); ACTS.sort((a, b) => a.t - b.t); };
  LK.fx = (t0, dur, fn, end) => { FX.push({ t0, dur, fn, end }); };
  /** Radnje redom po vremenu; prije svake se tweenovi dovedu na njeno vrijeme (raspored je tačan i u PNG-u). */
  function pump(now) {
    let guard = 0;
    while (ACTS.length && ACTS[0].t <= now + 1e-6 && guard++ < 500) { const a = ACTS.shift(); runFx(a.t); a.fn(a.t); }
    runFx(now);
  }
  function runFx(now) {
    for (let i = FX.length - 1; i >= 0; i--) {
      const f = FX[i];
      const p = (now - f.t0) / f.dur;
      if (p < 0) continue;
      if (p >= 1) { f.fn(1); FX.splice(i, 1); f.end && f.end(); } else f.fn(p);
    }
  }
  const easeOut = (p) => 1 - Math.pow(1 - p, 3);
  const easeIn = (p) => p * p * p;
  const easeBack = (p) => { const c = 1.70158 * 1.2; return 1 + (c + 1) * Math.pow(p - 1, 3) + c * Math.pow(p - 1, 2); };

  /* ================= male pomoćne ================= */
  const el = MM.el;
  const icon = (short, cls = "lk-ic") => MM.icon(short, cls);
  const slotIconUrl = (slot) => {
    const res = slotDef(slot).icon;
    const txt = MM.svgText(res) || D.icons[res];
    return txt ? MM.svgUrl(txt) : "";
  };
  /** Tap na puštanje; pomak > 10 px = skrol (pravilo dugmeta u skrol listi). */
  function onTap(node, fn, opt = {}) {
    let sx = 0, sy = 0, pid = null, moved = false;
    node.addEventListener("pointerdown", (e) => { if (opt.stop) e.stopPropagation(); sx = e.clientX; sy = e.clientY; pid = e.pointerId; moved = false; node.classList.add("is-press"); });
    node.addEventListener("pointermove", (e) => { if (pid === e.pointerId && Math.hypot(e.clientX - sx, e.clientY - sy) > 10) { moved = true; node.classList.remove("is-press"); } });
    node.addEventListener("pointerup", (e) => {
      if (pid !== e.pointerId) return;
      node.classList.remove("is-press"); pid = null;
      if (opt.stop) e.stopPropagation();
      if (!moved) fn(e, MM.now());
    });
    node.addEventListener("pointercancel", () => { pid = null; node.classList.remove("is-press"); });
    node.addEventListener("pointerleave", () => node.classList.remove("is-press"));
  }
  LK.onTap = onTap;
  const coinImg = () => icon("ui/chrome/icon_coin", "lk-coin");

  /* ================= stanje kartice / dugmeta ================= */
  function stateOf(it) {
    if (P.buying[it.id] != null) return "buying";
    if (P.owned.has(it.id)) return P.equipped[it.slot] === it.id ? "wearing" : "owned";
    if (P.confirm === it.id) return "confirm";
    return P.coins >= priceOf(it) ? "buy" : "short";
  }
  LK.stateOf = stateOf;

  function makeBtn(it, size = "m", getS = () => stateOf(it)) {
    const b = el("button", "lk-btn lk-btn-" + size);
    const face = el("span", "lk-btn-face", b);
    const ring = el("span", "lk-btn-ring", b);
    b.render = () => {
      const s = getS();
      b.dataset.s = s;
      face.innerHTML = "";
      const price = MM.fmt(priceOf(it));
      if (s === "buy" || s === "short") { face.appendChild(coinImg()); el("b", "", face, price); }
      else if (s === "confirm") { face.appendChild(icon("ui/chrome/check_confirm", "lk-coin")); el("b", "", face, size === "l" ? "Buy · " + price : price); }
      else if (s === "buying") { el("b", "", face, "✓ Yours"); }
      else if (s === "owned") { el("b", "", face, "Wear"); }
      else if (s === "wearing") { el("b", "", face, "✓ Wearing"); }
      b.setAttribute("aria-label", s === "buy" ? `Buy for ${price} coins` : s);
    };
    b.ring = ring;
    b.render();
    return b;
  }

  /* ================= akcije (kupovina) ================= */
  const listeners = new Set();
  const refresh = () => listeners.forEach((fn) => fn());
  LK.refresh = refresh;

  /** Tap na dugme (kartica ili sheet). `btn` = dugme koje je tapnuto (za oblačić / drhtaj). */
  function press(it, btn, at = MM.now()) {
    const s = stateOf(it);
    if (s === "buy") {
      P.confirm = it.id; P.confirmAt = at;
      const my = at;
      LK.at(at + 3, () => { if (P.confirm === it.id && P.confirmAt === my) { P.confirm = null; refresh(); } });
      refresh();
      bump(btn, at);
    } else if (s === "confirm") {
      P.confirm = null;
      P.coins -= priceOf(it);
      P.owned.add(it.id);
      P.buying[it.id] = at;
      LK.ph.setCoins(P.coins);
      chipPop(at);
      spendPop(priceOf(it), at);
      if (btn) LK.fx(at, 0.42, (p) => { btn.ring.style.transform = `scale(${(0.6 + 0.7 * easeOut(p)).toFixed(3)})`; btn.ring.style.opacity = (1 - p).toFixed(3); });
      LK.at(at + 0.6, () => { delete P.buying[it.id]; refresh(); });
      refresh();
      LK.onBought && LK.onBought(it, at);
    } else if (s === "short") {
      shake(btn, at);
      needBubble(btn, priceOf(it) - P.coins, at);
      LK.ph.coinChip && pulseChip(at);
    } else if (s === "owned") {
      wear(it, at);
    }
  }
  LK.press = press;

  function wear(it, at = MM.now()) {
    P.equipped[it.slot] = it.id;
    refresh();
    toast(slotDef(it.slot).toast.replace("{title}", it.title), at);
    LK.onWear && LK.onWear(it, at);
  }
  function takeOff(it, at = MM.now()) {
    P.equipped[it.slot] = "";
    refresh();
    toast(slotDef(it.slot).toast.replace("{title}", slotDef(it.slot).default_title), at);
    LK.onWear && LK.onWear(null, at);
  }
  LK.wear = wear; LK.takeOff = takeOff;

  function chipPop(at) {
    const b = LK.ph.coinChip && LK.ph.coinChip.querySelector("b");
    if (!b || MM.reduceMotion) return;
    LK.fx(at, 0.42, (p) => { b.style.scale = (1 + 0.22 * Math.sin(Math.PI * p)).toFixed(3); b.style.color = p < 0.7 ? "var(--gold)" : ""; });
  }
  function bump(btn, at) { if (!btn || MM.reduceMotion) return; LK.fx(at, 0.22, (p) => (btn.style.scale = (1 + 0.06 * Math.sin(Math.PI * p)).toFixed(3))); }
  function shake(btn, at) {
    if (!btn || MM.reduceMotion) return;
    const k = [0, -6, 6, -4, 4, 0];
    LK.fx(at, 0.32, (p) => { const i = Math.min(k.length - 2, Math.floor(p * (k.length - 1))); const f = p * (k.length - 1) - i; btn.style.translate = `${(k[i] + (k[i + 1] - k[i]) * f).toFixed(2)}px 0`; });
  }
  function pulseChip(at) {
    const c = LK.ph.coinChip;
    if (!c || MM.reduceMotion) return;
    LK.fx(at, 0.5, (p) => (c.style.scale = (1 + 0.08 * Math.sin(Math.PI * p * 2)).toFixed(3)));
  }
  function needBubble(btn, n, at) {
    if (!btn) return;
    const r = btn.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect();
    const sc = pr.width / LK.ph.phone.offsetWidth;
    const b = el("div", "lk-need", LK.ph.layer, `Need ${MM.fmt(n)} more coins`);
    b.style.left = ((r.left + r.width / 2 - pr.left) / sc) + "px";
    b.style.top = ((r.top - pr.top) / sc - 10) + "px";
    LK.fx(at, 1.6, (p) => { b.style.opacity = (p < 0.1 ? p / 0.1 : p > 0.85 ? (1 - p) / 0.15 : 1).toFixed(3); b.style.translate = `-50% ${MM.reduceMotion ? -100 : -100 - 6 * easeOut(Math.min(1, p * 5))}%`; }, () => b.remove());
  }
  function spendPop(n, at) {
    const c = LK.ph.coinChip;
    if (!c) return;
    const b = el("div", "lk-spend", c, "−" + MM.fmt(n));
    LK.fx(at, 0.7, (p) => { b.style.opacity = (1 - p).toFixed(3); b.style.translate = `0 ${MM.reduceMotion ? 0 : 18 * easeOut(p)}px`; }, () => b.remove());
  }
  function toast(text, at) {
    const t = el("div", "lk-toast", LK.ph.layer, text);
    if (S.open && S.stage) {
      // sheet otvoren: toast pri dnu bine (ne preko dugmeta i opisa)
      const r = S.stage.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect(), sc = pr.width / LK.ph.phone.offsetWidth;
      t.style.bottom = ((pr.bottom - r.bottom) / sc + 16).toFixed(1) + "px";
    }
    LK.fx(at, 1.6, (p) => { t.style.opacity = (p < 0.12 ? p / 0.12 : p > 0.85 ? (1 - p) / 0.15 : 1).toFixed(3); t.style.translate = `-50% ${MM.reduceMotion ? 0 : (1 - easeOut(Math.min(1, p * 6))) * 12}px`; }, () => t.remove());
  }
  LK.toast = toast;
  LK.needBubble = needBubble;

  /* ================= kartica ================= */
  /* Izlog kartice: 2 kolone → kartica 185.5, prozor 171 × 150 (CSS px). */
  const WIN_W = 161, WIN_H = 145; // unutrašnjost prozora (bez obruba 2.5)
  /** Pip na bini (stages.js): stopala na FEET, veličina kao u ui-art (rig ×1.8). */
  function pipOnStage(box, key, loop, g) {
    const size = MM.Stage.PIP_BOX * g.k;
    const pip = new MM.Pip({ parent: box, size, skin: key, view: "three_q", loop });
    pip.el.style.position = "absolute";
    pip.el.style.zIndex = "2";
    pip.el.style.left = (g.ox + MM.Stage.FEET.x * g.k - size / 2).toFixed(1) + "px";
    pip.el.style.top = (g.oy + MM.Stage.FEET.y * g.k - size * (240 / 256)).toFixed(1) + "px";
    return pip;
  }
  const wornSkin = () => skinKey(itemById(P.equipped.pip_skin) || { id: "classic" });
  function windowArt(it, win) {
    const sd = slotDef(it.slot);
    if (sd.preview === "companion") {
      const key = skinKey(it);
      const box = el("div", "lk-scene", win);
      const g = MM.Stage.mount(box, key, WIN_W, WIN_H, { zoom: 1.15 });
      pipOnStage(box, key, `pose_${key}`, g);
    } else if (sd.preview === "meadow") {
      // izlog: nebo raspoloženja (gore, u luku) + staza u toj nijansi (dole)
      const SKY = 50;
      const r = new MM.RunLane({ parent: win, width: WIN_W, height: WIN_H - SKY + 6, season: "country_bloom", tint: tintOf(it),
        view: { x: 140, w: 800 }, coins: true, obstacles: true, ambient: false, label: false, live: false, skin: wornSkin() });
      r.el.classList.add("lk-runthumb");
      r.el.style.top = SKY - 6 + "px";
      LK.thumbs.push(() => r.drawStatic(1700));
      const sky = el("div", "lk-sky", win);
      sky.innerHTML = skySvg(MOOD[it.id], tintOf(it), WIN_W, SKY);
    } else if (sd.preview === "trail") {
      const r = new MM.RunLane({ parent: win, width: WIN_W, height: WIN_H, season: "country_bloom", decor: it.look.decor,
        view: { x: 600, w: 480 }, coins: false, obstacles: false, ambient: false, label: false, live: false, pip: false, decorGap: 2000 });
      r.el.classList.add("lk-runthumb");
      LK.thumbs.push(() => r.drawStatic(2600 - r.pipY + r.H * 0.72));
    }
  }

  /** Nebo raspoloženja za izlog Meadow kartice (w×h CSS px). Brežuljak ispod je u nijansi stavke. */
  function skySvg(kind, tint, w, h) {
    const ink = "#2D3436", st = `stroke="${ink}" stroke-width="2" stroke-linejoin="round"`;
    const P = {
      sunset: { g: ["#FF9F7E", "#FFD9A0"], el: `<circle cx="${w * 0.5}" cy="${h - 2}" r="22" fill="#FFE08A" ${st}/><path d="M${w * 0.18} ${h * 0.34}h34M${w * 0.62} ${h * 0.24}h40" stroke="#FFF1DC" stroke-width="3.5" stroke-linecap="round"/>` },
      dusk: { g: ["#B59EEF", "#F1DEFF"], el: `<path d="M${w * 0.7} ${h * 0.2}a13 13 0 1 0 9 22 10 10 0 1 1-9-22z" fill="#FFF6D6" ${st}/><circle cx="${w * 0.28}" cy="${h * 0.3}" r="2" fill="#FFF8F0"/><circle cx="${w * 0.42}" cy="${h * 0.18}" r="1.6" fill="#FFF8F0"/><circle cx="${w * 0.2}" cy="${h * 0.55}" r="1.4" fill="#FFF8F0"/>` },
      moon: { g: ["#2E386B", "#5D6FB0"], el: `<circle cx="${w * 0.68}" cy="${h * 0.48}" r="14" fill="#F4F1FF" ${st}/><circle cx="${w * 0.66}" cy="${h * 0.42}" r="3" fill="#D6D1F2"/><circle cx="${w * 0.72}" cy="${h * 0.56}" r="2.2" fill="#D6D1F2"/>` + [[0.22, 0.3], [0.34, 0.6], [0.45, 0.22], [0.86, 0.3], [0.12, 0.62]].map(([x, y], i) => `<circle cx="${w * x}" cy="${h * y}" r="${i % 2 ? 1.4 : 2}" fill="#FFF8F0"/>`).join("") },
      haze: { g: ["#FFB49C", "#FFE9D8"], el: `<circle cx="${w * 0.36}" cy="${h * 0.56}" r="15" fill="#FFD3C2" ${st}/><path d="M${w * 0.1} ${h * 0.62}h${w * 0.8}M${w * 0.22} ${h * 0.8}h${w * 0.56}" stroke="#FFF4EC" stroke-width="3.5" stroke-linecap="round" opacity=".9"/>` },
      dew: { g: ["#97DDC0", "#EAFBF2"], el: `<circle cx="${w * 0.3}" cy="${h * 0.52}" r="13" fill="#FFF0A8" ${st}/><path d="M${w * 0.62} ${h * 0.34}q5 -5 10 0q5 -5 10 0" fill="none" ${st}/><path d="M${w * 0.78} ${h * 0.56}q4 -4 8 0q4 -4 8 0" fill="none" ${st}/>` },
    }[kind] || { g: ["#E3F0EE", "#F5F9E2"], el: "" };
    const hill = MM.tintCss("#93C27A", tint), hill2 = MM.tintCss("#6E9E58", tint);
    const id = "g" + kind + Math.round(Math.random() * 1e6);
    return `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="display:block">
      <defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${P.g[0]}"/><stop offset="1" stop-color="${P.g[1]}"/></linearGradient></defs>
      <rect width="${w}" height="${h}" fill="url(#${id})"/>${P.el}
      <path d="M-4 ${h + 2} L-4 ${h - 8} Q${w * 0.22} ${h - 20} ${w * 0.45} ${h - 9} T${w + 4} ${h - 12} L${w + 4} ${h + 2}Z" fill="${hill2}" ${st}/>
      <path d="M-4 ${h + 2} L-4 ${h - 3} Q${w * 0.3} ${h - 12} ${w * 0.62} ${h - 4} T${w + 4} ${h - 5} L${w + 4} ${h + 2}Z" fill="${hill}" ${st}/>
    </svg>`;
  }

  function makeCard(it, getS = () => stateOf(it)) {
    const card = el("div", "lk-card");
    card.dataset.id = it.id;
    card.dataset.slot = it.slot;
    const win = el("div", "lk-win", card);
    el("div", "lk-win-frame", win);
    windowArt(it, win);
    const tags = el("div", "lk-tags", win);
    const badge = el("div", "lk-worn", win);
    badge.appendChild(icon("ui/chrome/check_ink", "lk-worn-ic"));
    el("div", "lk-sill", card);
    card.hop = (at) => {
      if (MM.reduceMotion) return;
      LK.fx(at, 0.46, (p) => (win.style.scale = (1 + 0.06 * Math.sin(Math.PI * Math.min(1, p * 1.4)) * (1 - p)).toFixed(4)));
    };
    el("div", "lk-name", card, it.title);
    el("div", "lk-desc", card, it.description);
    const btn = makeBtn(it, "m", getS);
    card.appendChild(btn);
    onTap(btn, (e, at) => press(it, btn, at), { stop: true });
    onTap(card, (e, at) => LK.openSheet(it.id, at));
    card.render = () => {
      const s = getS();
      card.dataset.s = s;
      card.classList.toggle("is-yours", s === "owned" || s === "wearing" || s === "buying");
      tags.innerHTML = "";
      if (it.source === "iap") { const t = el("span", "lk-tag lk-tag-special", tags); t.appendChild(icon("ui/chrome/icon_special", "lk-tag-ic")); el("span", "", t, "Special"); }
      if (isNew(it)) el("span", "lk-tag lk-tag-new", tags, "NEW");
      badge.style.display = s === "wearing" ? "" : "none";
      btn.render();
      const hidden = (P.filter === "notyours" && P.owned.has(it.id) && P.buying[it.id] == null) || (P.filter === "yours" && !P.owned.has(it.id));
      card.style.display = hidden ? "none" : "";
    };
    card.btn = btn;
    listeners.add(card.render);
    card.render();
    return card;
  }
  LK.makeCard = makeCard;

  /* ================= ekran ================= */
  function awning(page) {
    const a = el("div", "lk-awning", page);
    const row = el("div", "lk-tabs", a);
    [["Seasons", false], ["Looks", true], ["Boosters", false]].forEach(([t, on]) => {
      const b = el("button", "lk-tab" + (on ? " is-on" : ""), row, t);
      if (on && ITEMS.some(isNew)) el("span", "lk-dot", b);
    });
    return a;
  }

  function rail(scroller) {
    const r = el("div", "lk-rail", scroller);
    const pills = el("div", "lk-pills", r);
    r.pills = {};
    SLOTS.forEach((sd) => {
      const p = el("button", "lk-pill", pills);
      const im = el("img", "lk-pill-ic", p); im.src = slotIconUrl(sd.id); im.alt = "";
      el("span", "", p, SEC[sd.id].pill);
      if (itemsIn(sd.id).some(isNew)) el("span", "lk-dot", p);
      onTap(p, (e, at) => scrollToSlot(sd.id, at));
      r.pills[sd.id] = p;
    });
    const f = el("button", "lk-filter", r);
    f.innerHTML = `<svg viewBox="0 0 24 24" width="22" height="22"><path d="M3 5h18l-7 8v6l-4 2v-8z" fill="#FFF8F0" stroke="#2D3436" stroke-width="2" stroke-linejoin="round"/></svg>`;
    f.setAttribute("aria-label", "Filter");
    onTap(f, (e, at) => toggleFilter(at));
    r.filterBtn = f;
    return r;
  }

  function sectionHead(sec, sd) {
    const h = el("div", "lk-sec-head", sec);
    const m = el("div", "lk-medal", h);
    m.style.background = SEC[sd.id].color;
    const im = el("img", "", m); im.src = slotIconUrl(sd.id); im.alt = "";
    const t = el("div", "lk-sec-t", h);
    el("div", "lk-sec-title", t, SEC[sd.id].title);
    el("div", "lk-sec-sub", t, SEC[sd.id].sub);
    const prog = el("div", "lk-prog", h);
    h.render = () => {
      const all = itemsIn(sd.id), mine = all.filter((i) => P.owned.has(i.id)).length;
      prog.textContent = mine === all.length ? "All yours" : `${mine} / ${all.length}`;
      prog.classList.toggle("is-all", mine === all.length);
    };
    if (sd.id !== "journal_frame") { listeners.add(h.render); h.render(); } else prog.textContent = "Soon";
    return h;
  }

  function spotlight(scroller) {
    const news = ITEMS.filter(isNew);
    if (!news.length) return;
    const slot = news[0].slot;
    const s = el("button", "lk-spot", scroller);
    const art = el("div", "lk-spot-art", s);
    ["windmill", "paper_lanterns", "bunting"].forEach((d, i) => {
      const tr = D.trail.decor[d];
      const g = el("div", "lk-spot-decor", art);
      g.style.left = [6, 44, 82][i] + "px";
      g.style.width = "54px"; g.style.height = (54 * tr.size[1] / tr.size[0]) + "px";
      [tr.base, tr.part].filter(Boolean).forEach((f) => { const im = el("img", "", g); im.src = MM.svgUrl(D.trail_svg[f]); MM.preload(im.src); });
    });
    const t = el("div", "lk-spot-t", s);
    el("div", "lk-spot-cap", t, "New in the meadow");
    el("div", "lk-spot-title", t, SEC[slot].title);
    el("div", "lk-spot-sub", t, `${news.length} new looks beside the run lane`);
    el("span", "lk-spot-go", t, "Take a look ›");
    onTap(s, (e, at) => scrollToSlot(slot, at));
  }

  function albumReserved(sec) {
    const g = el("div", "lk-grid", sec);
    itemsIn("journal_frame").forEach((it) => {
      const c = el("div", "lk-card lk-ghost", g);
      const gw = el("div", "lk-win lk-win-ghost", c);
      const gi = el("div", "", gw); const im = el("img", "", gi); im.src = slotIconUrl("journal_frame"); im.alt = "";
      el("span", "", gi, "Later");
      el("div", "lk-name", c, it.title);
      el("div", "lk-desc", c, "Comes after the Journal");
    });
    const n = el("div", "lk-note", sec, "<b>Mockup:</b> Album okviri (Golden Album, Pressed Petals, Night Sky) mijenjaju izgled Journala — dizajn tek poslije Journal mockupa. Mjesto u listi je rezervisano.");
    void n;
  }

  let SCROLLER = null, RAIL = null;
  function buildList(ph) {
    const page = ph.page;
    page.classList.add("lk-page");
    awning(page);
    const sc = el("div", "lk-scroll", page);
    SCROLLER = sc;
    RAIL = rail(sc);
    spotlight(sc);
    LK.sections = {};
    SLOTS.forEach((sd) => {
      const sec = el("section", "lk-sec", sc);
      sec.id = "sec-" + sd.id;
      LK.sections[sd.id] = sec;
      sec.head = sectionHead(sec, sd);
      if (sd.id === "journal_frame") { albumReserved(sec); return; }
      const g = el("div", "lk-grid", sec);
      itemsIn(sd.id).forEach((it) => g.appendChild(makeCard(it)));
      const empty = el("div", "lk-empty", sec, "Nothing here yet");
      listeners.add(() => { empty.style.display = [...g.children].some((c) => c.style.display !== "none") ? "none" : ""; });
    });
    const end = el("div", "lk-end", sc);
    const w = el("button", "lk-wardrobe", end);
    w.appendChild(icon("ui/wardrobe/icon_wardrobe", "lk-ic"));
    el("span", "", w, "Wardrobe");
    el("div", "lk-end-line", end, "New looks arrive with updates.");
    sc.addEventListener("scroll", spy);
    refresh();
    spy();
  }

  function spy() {
    if (!SCROLLER) return;
    const top = SCROLLER.getBoundingClientRect().top + RAIL.offsetHeight;
    const lim = top + SCROLLER.clientHeight * 0.3;
    let act = SLOTS[0].id;
    for (const sd of SLOTS) if (LK.sections[sd.id].getBoundingClientRect().top <= lim) act = sd.id;
    if (SCROLLER.scrollTop + SCROLLER.clientHeight >= SCROLLER.scrollHeight - 4) act = SLOTS[SLOTS.length - 1].id;
    for (const id in RAIL.pills) RAIL.pills[id].classList.toggle("is-on", id === act);
    RAIL.classList.toggle("is-stuck", SCROLLER.scrollTop > 4);
  }
  LK.spy = spy;

  function scrollToSlot(slot, at = MM.now(), instant = false) {
    const sec = LK.sections[slot];
    const target = Math.min(SCROLLER.scrollHeight - SCROLLER.clientHeight, sec.offsetTop - RAIL.offsetHeight - 4);
    const from = SCROLLER.scrollTop;
    if (instant || MM.reduceMotion) { SCROLLER.scrollTop = target; spy(); }
    else LK.fx(at, 0.32, (p) => { SCROLLER.scrollTop = from + (target - from) * easeOut(p); spy(); });
    const h = sec.head;
    LK.fx(at + (instant ? 0 : 0.2), 1.2, (p) => h.classList.toggle("is-flash", p < 1));
  }
  LK.scrollToSlot = scrollToSlot;
  LK.scrollTo = (y) => { SCROLLER.scrollTop = y; spy(); };
  LK.scrollToCard = (id, off = 0) => { const c = SCROLLER.querySelector(`.lk-card[data-id="${id}"]`); SCROLLER.scrollTop = c.offsetTop - RAIL.offsetHeight - 8 + off; spy(); };

  /* ---------- filter ---------- */
  let MENU = null;
  function toggleFilter(at) {
    if (MENU) { MENU.remove(); MENU = null; return; }
    const r = RAIL.filterBtn.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect();
    const sc = pr.width / LK.ph.phone.offsetWidth;
    MENU = el("div", "lk-menu", LK.ph.layer);
    MENU.style.top = ((r.bottom - pr.top) / sc + 6) + "px";
    MENU.style.right = ((pr.right - r.right) / sc) + "px";
    el("div", "lk-menu-cap", MENU, "Show");
    [["all", "All looks"], ["notyours", "Not yours yet"], ["yours", "Yours"]].forEach(([k, t]) => {
      const o = el("button", "lk-opt" + (P.filter === k ? " is-on" : ""), MENU);
      el("span", "lk-radio", o);
      el("span", "", o, t);
      onTap(o, () => { setFilter(k); toggleFilter(); });
    });
    if (!MM.reduceMotion) LK.fx(at || MM.now(), 0.16, (p) => { MENU.style.opacity = p; MENU.style.translate = `0 ${(1 - easeOut(p)) * -6}px`; });
  }
  function setFilter(k) {
    P.filter = k;
    RAIL.filterBtn.classList.toggle("is-on", k !== "all");
    refresh();
    spy();
  }
  LK.toggleFilter = toggleFilter; LK.setFilter = setFilter;

  /* ================= SHEET (pop-up) ================= */
  const S = (LK.S = { open: false });

  function buildSheet(ph) {
    const veil = el("div", "lk-veil", ph.layer);
    const sh = el("div", "lk-sheet", ph.layer);
    const top = el("div", "lk-sh-top", sh);
    const chip = el("div", "lk-sh-coins", top);
    chip.appendChild(coinImg());
    S.coinText = el("b", "", chip, MM.fmt(P.coins));
    el("div", "lk-handle", top);
    const x = el("button", "lk-close", top);
    x.innerHTML = `<svg viewBox="0 0 24 24" width="20" height="20"><path d="M6 6l12 12M18 6L6 18" stroke="#2D3436" stroke-width="3" stroke-linecap="round"/></svg>`;
    x.setAttribute("aria-label", "Close");
    onTap(x, (e, at) => closeSheet(at));
    onTap(veil, (e, at) => closeSheet(at));
    S.stageWrap = el("div", "lk-stage-wrap", sh);
    S.stage = el("div", "lk-stage", S.stageWrap);
    S.over = el("div", "lk-stage-over", S.stageWrap);
    // tap na stazu: ukras = poskoči; inače Pip prelazi traku prema tapu
    S.stage.addEventListener("pointerup", (e) => {
      if (!S.run) return;
      const r = S.stage.getBoundingClientRect(), sc = r.width / S.stage.offsetWidth;
      const cx = (e.clientX - r.left) / sc - 2.5, cy = (e.clientY - r.top) / sc - 2.5;
      if (S.run.o.decor && S.run.hitDecor(cx, cy)) { S.run.tapDecor(); if (S.taphint) S.taphint.style.display = "none"; return; }
      const px = parseFloat(S.run.pip ? S.run.pip.el.style.left : "0") + (S.run.pipSize || 0) / 2;
      S.run.steer(cx < px ? -1 : 1);
    });
    S.ctrl = el("div", "lk-ctrl", sh);
    S.info = el("div", "lk-info", sh);
    const head = el("div", "lk-sh-head", S.info);
    S.name = el("div", "lk-sh-name", head);
    S.prev = el("button", "lk-arrow lk-prev", head, "‹");
    S.next = el("button", "lk-arrow lk-next", head, "›");
    S.prev.setAttribute("aria-label", "Previous look");
    S.next.setAttribute("aria-label", "Next look");
    onTap(S.prev, (e, at) => step(-1, at), { stop: true });
    onTap(S.next, (e, at) => step(1, at), { stop: true });
    S.infoBody = el("div", "lk-info-body", S.info);
    S.buyRow = el("div", "lk-buyrow", sh);
    S.veil = veil; S.sh = sh;
    listeners.add(() => { if (S.coinText) S.coinText.textContent = MM.fmt(P.coins); });
  }

  function step(dir, at) {
    const list = itemsIn(itemById(S.id).slot).filter((i) => i.source !== "none");
    const i = list.findIndex((x) => x.id === S.id);
    const n = list[(i + dir + list.length) % list.length];
    fillSheet(n.id, at, dir);
  }

  function openSheet(id, at = MM.now(), opt = {}) {
    if (!S.sh) buildSheet(LK.ph);
    S.open = true;
    S.sh.style.display = ""; S.veil.style.display = "";
    const instant = opt.instant || MM.reduceMotion;
    if (instant) { S.sh.style.translate = "0 0"; S.veil.style.opacity = MM.reduceMotion && !opt.instant ? 0 : 1; if (MM.reduceMotion && !opt.instant) LK.fx(at, 0.12, (p) => { S.veil.style.opacity = p; S.sh.style.opacity = p; }); }
    else {
      S.sh.style.translate = "0 100%";
      LK.fx(at, 0.32, (p) => (S.sh.style.translate = `0 ${((1 - easeOut(p)) * 100).toFixed(2)}%`));
      LK.fx(at, 0.2, (p) => (S.veil.style.opacity = p.toFixed(3)));
    }
    fillSheet(id, at, 0, opt);
  }
  LK.openSheet = openSheet;
  LK.step = (dir, at) => step(dir, at);

  function closeSheet(at = MM.now()) {
    if (!S.open) return;
    S.open = false;
    const done = () => { S.sh.style.display = "none"; S.veil.style.display = "none"; teardownStage(); };
    if (MM.reduceMotion) { done(); return; }
    LK.fx(at, 0.2, (p) => { S.sh.style.translate = `0 ${(easeIn(p) * 100).toFixed(2)}%`; S.veil.style.opacity = (1 - p).toFixed(3); }, done);
  }
  LK.closeSheet = closeSheet;

  function teardownStage() {
    if (S.pipStage) { S.pipStage.destroy(); S.pipStage = null; }
    if (S.run) { S.run.destroy(); S.run = null; }
    if (S.unsub) { S.unsub(); S.unsub = null; }
    if (S.sync) { listeners.delete(S.sync); S.sync = null; }
    S.stage.innerHTML = "";
    S.over.innerHTML = "";
    S.stageWrap.classList.remove("is-compare");
  }

  function fillSheet(id, at, dir = 0, opt = {}) {
    const it = itemById(id);
    S.id = id;
    const sd = slotDef(it.slot);
    teardownStage();
    S.sh.dataset.kind = sd.preview;
    S.mode = opt.mode || "stage";
    if (dir && !MM.reduceMotion) LK.fx(at, 0.26, (p) => (S.stage.style.translate = `${((1 - easeOut(p)) * 36 * dir).toFixed(1)}px 0`));
    /* ---- oznake preko bine ---- */
    const tags = el("div", "lk-tags", S.over);
    if (it.source === "iap") { const t = el("span", "lk-tag lk-tag-special", tags); t.appendChild(icon("ui/chrome/icon_special", "lk-tag-ic")); el("span", "", t, "Special"); }
    if (isNew(it)) el("span", "lk-tag lk-tag-new", tags, "NEW");
    if (sd.preview === "meadow") {
      const tn = el("div", "lk-tintname", S.over);
      const sw = el("span", "lk-swatch", tn);
      sw.style.background = MM.tintCss("#C3DDA8", tintOf(it));
      el("span", "lk-tn-on", tn, it.title);
      el("span", "lk-tn-off", tn, "Season colors");
      const cmp = el("button", "lk-compare", S.over, `<svg viewBox="0 0 24 24" width="22" height="22"><circle cx="12" cy="12" r="9" fill="#FFF8F0" stroke="#2D3436" stroke-width="2.5"/><path d="M12 3a9 9 0 0 1 0 18z" fill="#FFB88C" stroke="#2D3436" stroke-width="2.5"/></svg><span>Hold to compare</span>`);
      const set = (on) => { if (!S.run) return; S.run.setCompare(on); cmp.classList.toggle("is-hold", on); S.stageWrap.classList.toggle("is-compare", on); };
      cmp.addEventListener("pointerdown", (e) => { e.stopPropagation(); set(true); });
      ["pointerup", "pointerleave", "pointercancel"].forEach((ev) => cmp.addEventListener(ev, (e) => { e.stopPropagation(); set(false); }));
      S.compare = set;
    } else S.compare = null;
    if (sd.preview === "trail") S.taphint = el("div", "lk-taphint", S.over, "Tap the decor!");
    else S.taphint = null;
    /* ---- kontrole ispod bine ---- */
    S.ctrl.innerHTML = "";
    const row = el("div", "lk-ctrl-row", S.ctrl);
    S.sdots = null;
    if (sd.preview === "companion") {
      const seg = el("div", "lk-seg", row);
      [["stage", "Stage"], ["run", "In a run"]].forEach(([k, t]) => {
        const b = el("button", "lk-seg-b" + (S.mode === k ? " is-on" : ""), seg, t);
        onTap(b, (e, at2) => { if (S.mode !== k) fillSheet(id, at2, 0, { mode: k, entrance: false }); });
      });
    } else {
      const sdots = el("div", "lk-sdots", row);
      S.sdots = MM.LOOKS_SEASONS().map((sid) => {
        const sea = D.seasons.find((x) => x.id === sid);
        const d = el("button", "lk-sdot", sdots);
        d.style.setProperty("--c", sea.run.ground);
        d.setAttribute("aria-label", sea.name);
        onTap(d, () => S.run && S.run.setSeason(sid));
        return [sid, d];
      });
    }
    if (S.run) S.unsub = MM.onFrame(() => {
      if (!S.run || !S.sdots) return;
      S.sdots.forEach(([sid, d]) => d.classList.toggle("is-on", sid === S.run.curSeason));
    });
    /* ---- opis ---- */
    S.infoBody.innerHTML = "";
    const list = itemsIn(it.slot);
    S.name.innerHTML = "";
    el("div", "", S.name, it.title);
    const dots = el("div", "lk-pdots", S.name);
    list.forEach((x) => el("span", "lk-pdot" + (x.id === id ? " is-on" : ""), dots));
    el("div", "lk-sh-desc", S.infoBody, it.description + (sd.preview === "trail" ? " Shows beside the run lane." : ""));
    const chips = el("div", "lk-shows", S.infoBody);
    el("span", "lk-shows-cap", chips, "Shows in");
    showsIn(it).forEach((x) => el("span", "lk-chip", chips, x));
    el("div", "lk-only", S.infoBody, `<svg viewBox="0 0 16 16" width="15" height="15"><path d="M8 14C3 12 2 7 4 3c4 0 9 2 9 7 0 2-2 4-5 4z" fill="#A8E6CF" stroke="#2D3436" stroke-width="1.5"/></svg> Looks only — no effect on play`);
    /* ---- dugme ---- */
    S.buyRow.innerHTML = "";
    const btn = makeBtn(it, "l");
    S.buyRow.appendChild(btn);
    S.btn = btn;
    onTap(btn, (e, at2) => press(it, btn, at2));
    const off = el("button", "lk-takeoff", S.buyRow, "Take off");
    onTap(off, (e, at2) => takeOff(it, at2));
    S.off = off;
    S.sync = () => { if (S.id !== id) return; btn.render(); off.style.display = stateOf(it) === "wearing" ? "" : "none"; };
    listeners.add(S.sync);
    S.sync();
    /* ---- bina: mjeri se tek kad je sve ostalo na mjestu (visina = ostatak sheeta) ---- */
    const w = S.stage.clientWidth || 376, h = S.stage.clientHeight || 380;
    /* ---- bina ---- */
    if (sd.preview === "companion" && S.mode === "stage") {
      S.pipStage = new PipStage({ parent: S.stage, skin: skinKey(it), w, h, at, entrance: opt.entrance !== false });
    } else {
      const meadow = sd.preview === "meadow", tr = sd.preview === "trail";
      const eqTint = P.equipped.meadow_bg ? tintOf(itemById(P.equipped.meadow_bg)) : null;
      const eqDecor = P.equipped.trail ? itemById(P.equipped.trail).look.decor : "";
      S.run = new MM.RunLane({
        parent: S.stage, width: w, height: h, cycle: true, season: opt.season || "country_bloom",
        tint: meadow ? tintOf(it) : tr ? null : eqTint,
        decor: tr ? it.look.decor : eqDecor,
        skin: sd.preview === "companion" ? skinKey(it) : wornSkin(),
        decorGap: tr ? 820 : 3400, seasonLen: opt.seasonLen || 3.2,
        view: tr ? { x: 330, w: 750 } : null, laneMap: tr ? [1, 2, 2] : null,
      });
      S.run.t0 = at;
    }
  }

  LK.onBought = (it, at) => {
    if (S.open && S.id === it.id && S.pipStage) S.pipStage.celebrate(at);
    for (const c of document.querySelectorAll(`.lk-card[data-id="${it.id}"]`)) c.hop && c.hop(at);
  };
  LK.onWear = (it, at) => { if (S.open && S.pipStage && it && it.id === S.id) S.pipStage.pip.play("apply", { at }); };

  /* ================= Pip bina u sheetu ================= */
  class PipStage {
    constructor(o) {
      this.o = o;
      const box = (this.box = el("div", "lk-scene lk-scene-big", o.parent));
      const g = (this.g = MM.Stage.mount(box, o.skin, o.w, o.h, { inline: true }));
      this.k = g.k; this.ox = g.ox; this.oy = g.oy;
      this.anim = new MM.StageAnim(g);
      this.size = MM.Stage.PIP_BOX * this.k;
      this.pip = new MM.Pip({ parent: box, size: this.size, skin: o.skin, view: "three_q", loop: "stage_idle" });
      this.pip.el.style.position = "absolute";
      this.pip.el.style.zIndex = "2";
      this.x = MM.Stage.FEET.x;
      this.walk = null;
      this.tapN = 0;
      this.tapped = false;
      this.fx = new MM.StageFx({ parent: box, kind: o.skin, geom: g });
      this.hint = el("div", "lk-hint", box, "Tap Pip!");
      this.t0 = o.at;
      if (o.entrance && !MM.reduceMotion) {
        this.pip.play("apply", { at: o.at + 0.12 });
        LK.at(o.at + 0.7, (t) => { if (!this.dead && !this.busy(t)) { this.pip.setLoop(`pose_${o.skin}`); LK.at(t + 1.0, () => { if (!this.dead && this.pip.loopId === `pose_${o.skin}`) this.pip.setLoop("stage_idle"); }); } });
      } else if (MM.reduceMotion) this.pip.setLoop(`pose_${o.skin}`);
      onTap(box, (e, at) => this.onTap(e, at));
      this._unsub = MM.onFrame((now) => this.tick(now));
    }
    toLocal(e) {
      const r = this.box.getBoundingClientRect(), sc = r.width / this.box.offsetWidth;
      return [((e.clientX - r.left) / sc - this.ox) / this.k, ((e.clientY - r.top) / sc - this.oy) / this.k];
    }
    busy(t) { const b = this.pip.base; return b && b.once && t < b.t0 + (this.pip.anims[b.id] || { length: 0 }).length; }
    onTap(e, at) {
      const [x, y] = this.toLocal(e);
      const px = this.x;
      // jedinice bine (960 × 1080): Pip ~410 visok, tlo ispod y 700
      if (Math.abs(x - px) < 150 && y > MM.Stage.FEET.y - 470 && y < MM.Stage.FEET.y + 40) this.tapPip(at);
      else if (y > 700) this.walkTo(x, at);
      else this.tapPip(at);
    }
    tapPip(at = MM.now()) {
      this.tapped = true;
      if (this.walk) this.stopWalk(at);
      const seq = [`sig_${this.o.skin}`, "binky", "greet", "tap_giggle"];
      const b = this.pip.base;
      if (b && b.once && seq.includes(b.id)) {
        const len = this.pip.anims[b.id].length;
        if (at < b.t0 + len * 0.5) return;
      }
      const id = seq[this.tapN % seq.length];
      this.tapN++;
      if (this.pip.loopId !== "stage_idle") this.pip.setLoop("stage_idle");
      this.pip.play(this.pip.anims[id] ? id : "tap_giggle", { at });
      if (id === `sig_${this.o.skin}` && !MM.reduceMotion) this.fx.burst(at + 0.25, 5, this.x);
    }
    walkTo(x, at = MM.now()) {
      if (MM.reduceMotion) return;
      this.tapped = true;
      const tx = Math.max(MM.Stage.FEET.x0, Math.min(MM.Stage.FEET.x1, x));
      if (Math.abs(tx - this.x) < 20) return;
      const from = this.curX(at);
      this.walk = { from, to: tx, t0: at, dur: Math.abs(tx - from) / 380 }; // 380 jed./s ≈ 0,4 širine bine u sekundi
      this.pip.setView("side");
      this.pip.setLoop("hop");
      this.pip.inner.style.transform = tx < from ? "scaleX(-1)" : "";
      const w = this.walk;
      LK.at(at + w.dur, (t) => { if (this.walk === w) this.stopWalk(t); });
    }
    stopWalk(at) {
      const w = this.walk;
      this.x = this.curX(at);
      this.walk = null;
      this.pip.inner.style.transform = "";
      this.pip.setView("three_q");
      this.pip.setLoop("stage_idle");
      if (w) this.pip.play("stage_hop", { at });
    }
    curX(now) {
      const w = this.walk;
      if (!w) return this.x;
      const p = Math.min(1, Math.max(0, (now - w.t0) / Math.max(0.01, w.dur)));
      return w.from + (w.to - w.from) * p;
    }
    celebrate(at) {
      this.pip.play("apply", { at });
      LK.at(at + 0.6, (t) => { if (!this.dead) this.pip.play(`sig_${this.o.skin}`, { at: t }); });
      if (!MM.reduceMotion) this.fx.burst(at, 12, this.x);
    }
    tick(now) {
      const x = this.curX(now);
      const k = this.k;
      const fy = this.pip.view === "side" ? 240 / 256 : 240 / 256;
      this.pip.el.style.left = (this.ox + x * k - this.size / 2).toFixed(1) + "px";
      this.pip.el.style.top = (this.oy + MM.Stage.FEET.y * k - this.size * fy).toFixed(1) + "px";
      const show = !this.tapped && now - this.t0 > 1.5;
      this.hint.style.opacity = show ? "1" : "0";
      this.hint.style.left = (this.ox + x * k).toFixed(1) + "px";
      this.hint.style.top = (this.oy + (MM.Stage.FEET.y - 570) * k).toFixed(1) + "px";
      if (show && !MM.reduceMotion) this.hint.style.translate = `-50% ${(-3 * Math.abs(Math.sin((now - this.t0) * 3))).toFixed(1)}px`;
    }
    destroy() { this.dead = true; this._unsub(); this.anim.destroy(); this.pip.destroy(); this.fx && this.fx.destroy(); this.box.remove(); }
  }
  LK.PipStage = PipStage;

  /* ================= oznaka dodira (video) ================= */
  LK.tapMark = (x, y, at) => {
    const m = el("div", "lk-finger", LK.ph.layer);
    m.style.left = x + "px"; m.style.top = y + "px";
    LK.fx(at - 0.18, 0.62, (p) => {
      const down = p < 0.3 ? p / 0.3 : 1;
      m.style.opacity = (p < 0.7 ? 0.85 * down : 0.85 * (1 - (p - 0.7) / 0.3)).toFixed(3);
      m.style.scale = (1.25 - 0.25 * down + (p > 0.3 ? (p - 0.3) * 0.6 : 0)).toFixed(3);
    }, () => m.remove());
  };
  /** Tap u scenariju: oznaka prsta + radnja. Koordinate u CSS px telefona. */
  LK.tapAt = (t, x, y, fn) => { LK.at(t, (tt) => { LK.tapMark(x, y, tt); fn(tt); }); };
  /** Sredina elementa u koordinatama telefona. */
  LK.center = (node) => {
    const r = node.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect(), sc = pr.width / LK.ph.phone.offsetWidth;
    return [(r.left + r.width / 2 - pr.left) / sc, (r.top + r.height / 2 - pr.top) / sc];
  };

  /* ================= montaža ================= */
  LK.thumbs = [];
  LK.mount = (opts = {}) => {
    const ph = MM.phone.mount(Object.assign({ tab: "shop", coins: P.coins }, opts));
    LK.ph = ph;
    MM.onFrame((now) => pump(now));
    if (opts.board) return ph;
    buildList(ph);
    buildSheet(ph);
    S.sh.style.display = "none"; S.veil.style.display = "none";
    return ph;
  };
  LK.afterReady = () => { LK.thumbs.forEach((f) => f()); };
  LK.pump = pump;
  LK.itemById = itemById; LK.itemsIn = itemsIn; LK.skinKey = skinKey; LK.priceOf = priceOf; LK.SLOTS = SLOTS;
  LK.slotDef = slotDef; LK.SEC = SEC; LK.isNew = isNew;
})();
