/* Merge Meadow · Shop › Seasons — mockup (prijedlog redizajna, bez koda u game/).
 *
 * Sve što se kreće je funkcija vremena MM.now() (kit.js): ?t= zamrzne tačan kadar, render.py --seq
 * snima video kadar po kadar. Akcije (tap, kupovina, otvaranje) primaju vrijeme T i idu kroz red
 * događaja `at(T, fn)` — isti kod radi uživo (miš/prst) i u skriptovanom demo snimku.
 *
 * Podaci: SS_DATA (data.js: seasons.json + seasons_kit.json + boje cvijeća), SS_ART (art_data.js:
 * kartice sezona iz ui-art), SK (vendor/kit_render.js: renderer recepata polja), MM (UI kit v0).
 */
(function () {
  "use strict";
  const MM = window.MM, D = window.SS_DATA, ART = window.SS_ART || {}, SK = window.SK;
  Object.assign(SK.SHAPES, D.shapes);

  const G = 1080 / 405;                       // css px → px igre
  const RM = () => MM.reduceMotion;
  const ALL = D.seasons.concat(D.soon);        // fiksni redoslijed kao Home i Journal (katalog), „Coming soon" na kraju
  const BY = Object.fromEntries(ALL.map((s) => [s.id, s]));
  const DARK = { lantern_meadow: 1, moonlit_warren: 1, starfall_glade: 1, ember_fen: 1 };
  const RNAME = ["", "Common", "Rare", "Epic"];
  const RDEEP = ["", "#3F86D1", "#8A56D6", "#E0A21C"];
  const RBG = ["", "#B8D4F0", "#DCC2FB", "#FFDB80"];
  const REDGE = ["", "#7FA8D4", "#A983D8", "#D9A73A"];
  const BURST_SHAPE = {
    country_bloom: "petal", frost_orchard: "flake", lantern_meadow: "firefly", amber_canopy: "leaf",
    moonlit_warren: "sparkle", coral_tide: "shell", starfall_glade: "sparkle", ember_fen: "ember", rainpetal_hollow: "drop",
  };

  /* ---------- male pomoćne ---------- */
  const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
  const frac = (x) => x - Math.floor(x);
  const lerp = (a, b, k) => a + (b - a) * k;
  const easeOut = (p) => 1 - Math.pow(1 - p, 3);
  const easeIn = (p) => p * p * p;
  const easeIO = (p) => (p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2);
  const backOut = (p) => { const c = 1.70158; return 1 + (c + 1) * Math.pow(p - 1, 3) + c * Math.pow(p - 1, 2); };
  const tw = (t0, dur, t, e = easeOut) => (t <= t0 ? 0 : t >= t0 + dur ? 1 : e((t - t0) / dur));
  const hexRgb = (h) => { h = h.replace("#", ""); return [0, 2, 4].map((i) => parseInt(h.substr(i, 2), 16)); };
  const rgbHex = (c) => "#" + c.map((v) => Math.round(clamp(v, 0, 255)).toString(16).padStart(2, "0")).join("");
  const mixHex = (a, b, k) => { const A = hexRgb(a), B = hexRgb(b); return rgbHex(A.map((v, i) => lerp(v, B[i], k))); };
  const rgba = (h, a) => { const c = hexRgb(h); return `rgba(${c[0]},${c[1]},${c[2]},${a})`; };
  const fmt = MM.fmt;
  const el = MM.el;
  const svgEl = MM.svgEl;

  /* ---------- stanje igrača (demo) ---------- */
  const S = {
    wallet: 12400, seeds: 100, flowers: 38,
    owned: { country_bloom: 1, frost_orchard: 1, moonlit_warren: 1 },
    active: "frost_orchard",
    star3: { pumpkin: 52, crystal_peony: 31, midnight_lotus: 0, amber_magnolia: 12 },
    confirm: null, confirmAt: 0, busy: null, busyAt: 0,
    fx: {},   // efekti po sezoni: {shakeAt, boughtAt, chipAt}
  };
  const star3Of = (s) => { const p = BY[s.prev_free]; return p ? p.roster.find((r) => r.rarity === 3) : null; };
  const star3Have = (s) => { const f = star3Of(s); return f ? S.star3[f.id] || 0 : 0; };
  const price = (s) => (s.kind === "paid" ? s.coin_price : s.coins_cost);

  function stateOf(s) {
    if (s.soon) return "soon";
    if (S.owned[s.id]) return S.active === s.id ? "active" : "owned";
    if (S.busy === s.id) return "buying";
    if (S.confirm === s.id) return "confirm";
    if (s.kind === "paid") return S.wallet >= s.coin_price ? "buy" : "short";
    if (s.prev_free && !S.owned[s.prev_free]) return "chain";
    return S.wallet >= s.coins_cost && star3Have(s) >= s.t3_required ? "ready" : "progress";
  }

  /* ---------- red događaja (deterministički) ---------- */
  const QUEUE = [];
  let lastT = 0;
  function at(t, fn) { QUEUE.push({ t, fn }); QUEUE.sort((a, b) => a.t - b.t); }
  function runQueue(now) {
    let guard = 0;
    while (QUEUE.length && QUEUE[0].t <= now + 1e-6 && guard++ < 500) { const e = QUEUE.shift(); e.fn(e.t); }
  }

  /* ---------- telefon ---------- */
  let ph, phoneEl, layer, shopEl, listEl, trackEl, railEl, railThumb;
  const cards = [];
  const L = { pos: 0, anim: null, drag: null, step: 0, max: 0, PT: 16, PB: 12, GAP: 9, cardH: 0, listH: 0,
              railUntil: 0, nudgeAt: null, tint: { from: "#FBEDD7", to: "#FBEDD7", t0: -9 }, mid: -1 };

  function mount() {
    ph = MM.phone.mount({ tab: "shop", coins: S.wallet, seeds: S.seeds, flowers: S.flowers, badges: {} });
    phoneEl = ph.phone;
    layer = ph.layer;
    const shop = (shopEl = el("div", "ss-shop", ph.page));
    const awn = el("div", "ss-awning", shop);
    const tabs = el("div", "ss-tabs", awn);
    ["Seasons", "Looks", "Boosters"].forEach((n, i) => el("div", "ss-tab" + (i === 0 ? " is-active" : ""), tabs, n));
    listEl = el("div", "ss-list", shop);
    trackEl = el("div", "ss-track", listEl);
    railEl = el("div", "ss-rail", listEl);
    railThumb = el("i", "", railEl);
    layout();
    ALL.forEach((s, i) => cards.push(makeCard(s, i)));
    trackEl.style.height = L.PT + ALL.length * (L.cardH + L.GAP) - L.GAP + L.PB + "px";
    bindList();
    MM.onFrame(frame);
  }

  /** Tri kartice = cijela visina taba (nikad fiksna 1920): kartica = (lista − rubovi − 2 razmaka) / 3. */
  function layout() {
    L.listH = listEl.clientHeight;
    L.cardH = Math.floor((L.listH - L.PT - L.PB - 2 * L.GAP) / 3);
    L.step = L.cardH + L.GAP;
    L.max = Math.max(0, (ALL.length - 3) * L.step);
  }
  const phoneH = () => phoneEl.clientHeight;
  const fitScale = () => { const v = parseFloat(getComputedStyle(ph.bezel).getPropertyValue("--fit")); return MM.rendering || !v ? 1 : v; };
  function rel(node) {
    const a = node.getBoundingClientRect(), b = phoneEl.getBoundingClientRect(), f = fitScale();
    return { x: (a.left - b.left) / f, y: (a.top - b.top) / f, w: a.width / f, h: a.height / f };
  }

  /* =====================================================================================
     KARTICA SEZONE
     ===================================================================================== */
  const ART_LAYERS = ["sky", "far", "mid", "near", "rim", "fx"];
  const PARALLAX = { sky: 30, far: 18, mid: 8, near: 0, rim: 0, fx: 4 };   // px umjetnosti pri pomaku ±1 visine liste

  function makeCard(s, i) {
    const c = { s, i, flowers: [], anims: [], named: [], fl: [], ct: 0, acc: 0, since: 0, isF: false, po: null, drawnRm: null };
    const card = el("div", "ss-card", trackEl);
    c.el = card;
    card.dataset.id = s.id;
    card.style.top = L.PT + i * L.step + "px";
    card.style.height = L.cardH + "px";
    const dark = !!DARK[s.id];
    card.style.setProperty("--card-ink", dark ? "#FFF8F0" : "#1A1A14");
    card.style.setProperty("--card-ts", dark ? "0 0 4px rgba(10,6,20,.85), 0 1px 2px rgba(0,0,0,.6)" : "0 0 4px rgba(255,250,240,.95), 0 0 2px rgba(255,250,240,.95)");
    card.style.setProperty("--card-shadow", dark ? "rgba(0,0,0,.42)" : "rgba(45,52,54,.20)");

    const Wi = 381 - 5, Hi = L.cardH - 5;
    c.Wi = Wi; c.Hi = Hi;
    c.sc = Wi / 1080; c.crop = 720 * c.sc - Hi;
    // Svaki sloj umjetnosti = svoj <svg> (svoj kompozitni sloj, kao „pečena" tekstura u Godotu):
    // paralaksa pomjera cijeli sloj CSS transformom (bez ponovnog crtanja), a animirani detalj
    // precrtava samo svoj sloj.
    const box = el("div", "ss-artbox", card);
    c.artBox = box;
    c.artScale = Math.max(Wi / 1080, Hi / 720);
    const art = ART[s.id];
    c.layers = {}; c.layerSvg = {};
    const layerSvg = (n) => {
      const sv = svgEl("svg", { class: "ss-art", viewBox: "0 0 1080 720", preserveAspectRatio: "xMidYMax slice", "data-l": n }, box);
      c.layerSvg[n] = sv;
      return (c.layers[n] = svgEl("g", {}, sv));
    };
    if (art) {
      ART_LAYERS.forEach((n) => { if (art.layers[n]) layerSvg(n).innerHTML = art.layers[n].inner; });
    } else {
      // Rainpetal Hollow (9. sezona, prijedlog): nema ui-art kartice — mala scena iz recepta + kiša
      sceneInto(layerSvg("far"), s.card, 1080, 720, s.card.w);
      c.amb = ambientInto(layerSvg("fx"), s.ambient, 1080, 720, 1);
    }
    c.veil = el("div", "ss-veil", card);
    c.veilTop = dark ? "linear-gradient(180deg, rgba(20,14,30,.42) 0%, rgba(20,14,30,0) 34%)" : "";

    // šest pravih cvjetova (game/assets/sprites/flowers *_t3) u srednjem planu, Epic u sredini-desno
    c.bed = el("div", "ss-bed", card);
    const r = s.roster;
    const r1 = r.filter((x) => x.rarity === 1), r2 = r.filter((x) => x.rarity === 2), r3 = r.filter((x) => x.rarity === 3);
    const order = [r1[0], r1[1], r2[0], r3[0], r2[1], r1[2]].filter(Boolean);
    const xs = [0.19, 0.31, 0.43, 0.565, 0.695, 0.815];
    const base = Hi - 10 - 48 - 7;
    const f0 = Hi > 190 ? 44 : 32;
    order.forEach((f, k) => {
      const size = f.rarity === 3 ? Math.round(f0 * 1.24) : f0;
      const box = el("div", "ss-fl" + (s.soon ? " is-sil" : ""), c.bed);
      box.style.cssText = `left:${(xs[k] * Wi - size / 2).toFixed(1)}px;top:${(base - size).toFixed(1)}px;width:${size}px;height:${size}px;transform-origin:50% 100%;`;
      const sh = el("div", "sh", box);
      sh.style.top = size - 5 + "px";
      if (s.soon) {
        const q = el("img", "", box);
        q.src = MM.Flower.url(["daisy", "clover", "buttercup", "tulip", "sunflower", "pumpkin"][k], 3);
        q.style.cssText = `position:absolute;inset:0;width:${size}px;height:${size}px`;
      } else {
        // sat kartice: cvijet se njiše samo dok je kartica u fokusu (tickCardArt), inače stoji
        const fw = new MM.Flower({ parent: box, id: f.id, tier: 3, size, sway: true, index: i * 6 + k });
        fw._unsub(); fw._unsub = null;
        c.flw = (c.flw || []).concat(fw);
      }
      c.fl.push({ box, f, k });
    });

    c.nameEl = el("div", "ss-name", card, s.name);
    c.tagEl = el("div", "ss-tag", card, s.tagline);
    c.chip = el("div", "ss-chip", card);
    c.foot = el("div", "ss-foot", card);
    c.info = el("div", "ss-info", c.foot);
    el("div", "ss-spacer", c.foot);
    c.btn = el("button", "ss-btn", c.foot);
    c.btn.dataset.sid = s.id;

    if (art) collectCardAnims(c, art);
    budgetCard(c);
    updateCard(c, 0);
    return c;
  }

  function sceneInto(g, recipe, w, h, baseW) {
    const sc = SK.buildScene(recipe, w, h, baseW || 1080, null);
    let html = "";
    for (const p of sc.groups) html += `<path d="${p.d}" fill="${p.f}" stroke="${p.s}" stroke-width="${p.sw}"/>`;
    g.innerHTML = html;
  }

  /** Ambijent iz kita (SK.ambientLayers / ambientAt) — čestice kao <g>, pomak po vremenu. */
  function ambientInto(g, def, w, h, k) {
    const out = [];
    SK.ambientLayers(def).forEach((Lr) => {
      Lr.parts.forEach((p) => {
        const size = p.size * k;
        const pal = [p.col].concat(Lr.pal2 && Lr.pal2.length ? Lr.pal2 : Lr.pal);
        const gg = svgEl("g", {}, g);
        gg.innerHTML = SK.shapePaths(Lr.shape, pal, size).map((q) => `<path d="${q.d}" fill="${q.f}" stroke="${q.s}" stroke-width="${q.sw}"/>`).join("");
        out.push({ g: gg, L: Lr, p, x: (p.x / 100) * w - size, y: (p.y / 100) * h - size, size });
      });
    });
    return { g, parts: out, k };
  }
  function tickAmbient(A, t) {
    if (!A) return;
    for (const q of A.parts) {
      const Lr = q.L;
      const u = RM() ? 0.37 : frac((t - q.p.delay) / Lr.sec);
      const st = SK.ambientAt(Lr, u);
      const a = RM() ? Math.max(0.5, st.a) : st.a;
      const rot = (st.rot || 0) + (q.p.angle || 0);
      const c = q.size;
      setAt(q.g, "transform", `translate(${(q.x + st.dx * A.k).toFixed(1)} ${(q.y + st.dy * A.k).toFixed(1)}) rotate(${rot.toFixed(1)} ${c} ${c}) translate(${c} ${c}) scale(${st.s.toFixed(3)}) translate(${-c} ${-c})`);
      setSt(q.g, "opacity", a.toFixed(3));
    }
  }

  /* ---------- animacije kartice: čestice iz fx sloja + imenovani elementi (ui-art) ---------- */
  const FX = {
    petal: { m: "drift", sec: 10, dx: 300, dy: 140, sway: 16, rot: 220 },
    butterfly: { m: "flutter" },
    flake: { m: "fall", sec: 11, dx: 50, sway: 18, rot: 160 },
    firefly: { m: "float", sec: 5.5, ax: 24, ay: 14, blink: 2.4 },
    leaf: { m: "fall", sec: 10, dx: 90, sway: 34, rot: 320 },
    mote: { m: "float", sec: 7, ax: 14, ay: 18, blink: 4 },
    star: { m: "twinkle", sec: 3.4 },
    twinkle: { m: "twinkle", sec: 3.0 },
    glint: { m: "twinkle", sec: 3.6 },
    spark: { m: "twinkle", sec: 1.8 },
    bubble: { m: "rise", sec: 6, dy: -200, sway: 8 },
    ember: { m: "rise", sec: 6.5, dy: -420, sway: 14, flicker: true },
    meteor: { m: "streak", sec: 7.5 },
  };
  function bboxC(node) { const b = node.getBBox(); return { cx: b.x + b.width / 2, cy: b.y + b.height / 2, b }; }

  function collectCardAnims(c, art) {
    const svg = c.artBox;
    svg.querySelectorAll('[id^="fx-"]').forEach((node, i) => {
      const kind = node.id.split("-")[1];
      const m = FX[kind];
      if (!m) return;
      const { cx, cy } = bboxC(node);
      c.anims.push({ node, m, cx, cy, i, ph: frac(i * 0.618 + cy / 720), orig: node.getAttribute("transform") || "" });
    });
    const named = (sel, fn) => svg.querySelectorAll(sel).forEach((node, i) => {
      const { cx, cy, b } = bboxC(node);
      c.named.push({ node, fn, cx, cy, b, i, orig: node.getAttribute("transform") || "" });
    });
    // oblaci (i njihove sjene) lagano plove
    named('[id^="cloud-"]', (n, t) => ({ dx: 26 * Math.sin((2 * Math.PI * t) / 40 + parseInt(n.node.id.split("-")[1], 10) * 1.7) }));
    // Lantern Meadow: fenjeri se njišu oko kačenja, sjaj diše
    named('[id^="lantern-"]', (n, t) => ({ rot: 4 * Math.sin(2 * Math.PI * (t / 3.4 + n.i * 0.17)), px: n.cx, py: n.b.y, a: 0.86 + 0.14 * Math.sin(2 * Math.PI * (t / 2.1) + n.i) }));
    // Amber Canopy: snopovi svjetla i mrlje svjetla dišu
    named("#light-beams", (n, t) => ({ a: 0.55 + 0.45 * Math.sin((2 * Math.PI * t) / 8) }));
    named("#dapples", (n, t) => ({ a: 0.6 + 0.4 * Math.sin((2 * Math.PI * t) / 5 + 1) }));
    // Coral Tide: pjena i talasići — blagi talasi
    named("#foam", (n, t) => ({ dx: 14 * Math.sin((2 * Math.PI * t) / 5), dy: 4 * Math.sin((2 * Math.PI * t) / 5 + 1.2) }));
    named("#ripples", (n, t) => ({ dx: 22 * Math.sin((2 * Math.PI * t) / 7 + 0.6), a: 0.7 + 0.3 * Math.sin((2 * Math.PI * t) / 3.5) }));
    // Moonlit / Starfall: zvjezdice, Mliječni put, rosa
    named("#twinkles", (n, t) => ({ a: 0.6 + 0.4 * Math.sin((2 * Math.PI * t) / 3) }));
    named("#milky-way", (n, t) => ({ a: 0.72 + 0.28 * Math.sin((2 * Math.PI * t) / 9) }));
    named("#dew", (n, t) => ({ a: 0.55 + 0.45 * Math.sin((2 * Math.PI * t) / 2.6) }));
    named("#pond-shine", (n, t) => ({ a: 0.55 + 0.45 * Math.sin((2 * Math.PI * t) / 4), dx: 6 * Math.sin((2 * Math.PI * t) / 6) }));
    // Ember Fen: trake dima klize
    named('[id^="smoke-band-"]', (n, t) => ({ dx: 40 * Math.sin((2 * Math.PI * t) / 18 + n.i * 2), a: 0.7 + 0.3 * Math.sin((2 * Math.PI * t) / 9 + n.i) }));
    // Starfall Glade: zvijezde padalice (glava dolje desno), svaka svojih 5,5 s
    named('[id^="meteor-"]', (n, t) => {
      const u = frac((t + n.i * 2.7) / 5.5);
      if (u > 0.24) return { a: 0 };
      const p = u / 0.24;
      return { dx: -70 + 300 * p, dy: -40 + 170 * p, a: Math.sin(Math.PI * p) };
    });
    // Moonlit Warren: 8 faza mjeseca (ui-art motivi), 2,4 s po fazi, pretapanje 0,6 s
    const moon = svg.querySelector("#moon");
    if (moon && art.motifs.moon_phase_0_new) {
      const { cx, cy, b } = bboxC(moon);
      const k = b.width / 2 / 52;
      const names = Object.keys(art.motifs).filter((m) => m.startsWith("moon_phase_")).sort();
      moon.style.opacity = "0";   // pun mjesec iz umjetnosti zamijene faze (počinju od pune, 4_full)
      c.moon = names.map((nm) => {
        const g = svgEl("g", { transform: `translate(${cx - 60 * k} ${cy - 60 * k}) scale(${k})` }, moon.parentNode);
        g.innerHTML = art.motifs[nm].inner;
        return g;
      });
    }
    // Frost Orchard: inje iskri na ledenicama
    if (c.s.id === "frost_orchard") {
      const g = svgEl("g", {}, c.layers.rim);
      c.rime = [110, 300, 520, 760, 960].map((x, k) => {
        const gg = svgEl("g", {}, g);
        gg.innerHTML = SK.shapePaths("sparkle", ["#FFFFFF", "#CFE3F7"], 26).map((q) => `<path d="${q.d}" fill="${q.f}" stroke="${q.s}" stroke-width="${q.sw}"/>`).join("");
        return { g: gg, x: x - 26, y: 52 + (k % 2) * 22 - 26, k };
      });
    }
  }

  /* Budžet ekrana (vizuelni-jezik § 9, UiSeasons.AMBIENT_MAX / LOOPS_MAX): na listi se kreće samo
     kartica u fokusu (najbliža sredini liste) — jedan ambijent (≤ 24 stvari koje se kreću) + njihanje
     cvijeća = 2 petlje. Ostale vidljive kartice stoje kao pečena slika (kao statična tekstura u igri). */
  const ITEMS_MAX = 24;
  function budgetCard(c) {
    const fixed = c.named.length + (c.moon ? 1 : 0) + (c.rime ? c.rime.length : 0) + (c.amb ? c.amb.parts.length : 0);
    const keep = Math.max(0, ITEMS_MAX - fixed), n = c.anims.length, drop = n - keep;
    c.items = fixed + Math.min(n, keep);
    c.trimmed = Math.max(0, drop);
    if (drop <= 0) return;
    // višak se uzima od najbrojnije vrste (latice, mjehurići, zvijezde…) — rijetke (leptiri, padalica) ostaju;
    // unutar vrste ravnomjerno, ne sve s jednog kraja. Višak se ne crta ni na slici.
    const kinds = new Map();
    c.anims.forEach((a, i) => { if (!kinds.has(a.m)) kinds.set(a.m, []); kinds.get(a.m).push(i); });
    const cut = new Map([...kinds.keys()].map((k) => [k, 0]));
    for (let d = 0; d < drop; d++) {
      let best = null;
      for (const [k, ids] of kinds) if (!best || ids.length - cut.get(k) > kinds.get(best).length - cut.get(best)) best = k;
      cut.set(best, cut.get(best) + 1);
    }
    const gone = new Set();
    for (const [k, ids] of kinds) {
      const m = ids.length, dk = cut.get(k);
      ids.forEach((id, j) => { if (Math.floor(((j + 1) * dk) / m) > Math.floor((j * dk) / m)) gone.add(id); });
    }
    c.cut = [...kinds].map(([k, ids]) => [Object.keys(FX).find((n) => FX[n] === k), ids.length, ids.length - cut.get(k)]);
    c.anims = c.anims.filter((a, i) => { if (gone.has(i)) { a.node.style.display = "none"; return false; } return true; });
  }

  function tickCardArt(c, tAbs, off) {
    const rm = RM();
    // paralaksa prati skrol (nije petlja): piši samo kad se pomak promijeni
    const po = rm ? 0 : Math.round(off * 2000) / 2000;
    if (po !== c.po) {
      c.po = po;
      for (const n of ART_LAYERS) {
        const sv = c.layerSvg[n];
        if (!sv) continue;
        const dy = -po * (PARALLAX[n] || 0) * c.artScale;
        sv.style.transform = dy ? `translate3d(0, ${dy.toFixed(2)}px, 0)` : "";
      }
    }
    // kartica van fokusa: jedan kadar pa mirno (isti kadar kao kad je izgubila fokus)
    const live = c.isF && !rm;
    if (!live) { if (c.drawnRm === rm) return; c.drawnRm = rm; } else c.drawnRm = null;
    const t = c.ct;
    if (c.flw) for (const fw of c.flw) fw.tick(t);
    if (c.amb) tickAmbient(c.amb, t);
    for (const a of c.anims) {
      const m = a.m, T = rm ? 0 : t;
      let dx = 0, dy = 0, r = 0, s = 1, al = 1;
      const u = frac(T / (m.sec || 5) + a.ph);
      if (rm) { /* mirno: originalna pozicija iz umjetnosti */ }
      else if (m.m === "drift") {
        dx = m.dx * (u - 0.5); dy = m.dy * (u - 0.5) + m.sway * Math.sin(2 * Math.PI * 2 * u + a.i);
        r = m.rot * u; al = Math.min(1, u / 0.14, (1 - u) / 0.14);
      } else if (m.m === "fall") {
        const y = ((a.cy + 760 * u) % 800) - 40;
        dy = y - a.cy; dx = m.dx * (u - 0.5) + m.sway * Math.sin(2 * Math.PI * 1.5 * u + a.i);
        r = m.rot * u; al = clamp((y + 30) / 70, 0, 1) * clamp((750 - y) / 60, 0, 1);
      } else if (m.m === "rise") {
        dy = m.dy * (u - 0.35); dx = m.sway * Math.sin(2 * Math.PI * 1.4 * u + a.i);
        al = Math.min(1, u / 0.18, (1 - u) / 0.2);
        if (m.flicker) al *= 0.65 + 0.35 * Math.sin(2 * Math.PI * T * 3 + a.i);
      } else if (m.m === "float") {
        dx = m.ax * Math.sin(2 * Math.PI * (T / m.sec + a.ph)); dy = m.ay * 0.5 * Math.sin(4 * Math.PI * (T / m.sec + a.ph));
        al = 0.35 + 0.65 * (0.5 + 0.5 * Math.sin(2 * Math.PI * (T / m.blink + a.ph * 3)));
      } else if (m.m === "twinkle") {
        const w = 0.5 + 0.5 * Math.sin(2 * Math.PI * (T / m.sec + a.ph));
        al = 0.25 + 0.75 * w; s = 0.8 + 0.3 * w;
      } else if (m.m === "streak") {
        const v = frac(T / m.sec + 0.4);
        if (v > 0.18) al = 0; else { const p = v / 0.18; dx = -60 + 260 * p; dy = -30 + 140 * p; al = Math.sin(Math.PI * p); }
      } else if (m.m === "flutter") {
        dx = 110 * Math.sin((2 * Math.PI * T) / 9 + a.i * 2); dy = 36 * Math.sin((2 * Math.PI * T) / 4.5 + a.i);
        s = -1; // posebno: lepet krilima
      }
      let tr = "";
      if (dx || dy) tr += `translate(${dx.toFixed(1)} ${dy.toFixed(1)}) `;
      if (s === -1) { const sx = 0.35 + 0.65 * Math.abs(Math.cos(2 * Math.PI * T * 2.6 + a.i)); tr += `translate(${a.cx} ${a.cy}) scale(${sx.toFixed(3)} 1) translate(${-a.cx} ${-a.cy}) `; }
      else if (s !== 1) tr += `translate(${a.cx} ${a.cy}) scale(${s.toFixed(3)}) translate(${-a.cx} ${-a.cy}) `;
      if (r) tr += `rotate(${r.toFixed(1)} ${a.cx.toFixed(1)} ${a.cy.toFixed(1)}) `;
      a.node.setAttribute("transform", tr + a.orig);
      a.node.style.opacity = rm ? "" : al.toFixed(3);
    }
    for (const n of c.named) {
      const o = rm ? {} : n.fn(n, t);
      let tr = "";
      if (o.dx || o.dy) tr += `translate(${(o.dx || 0).toFixed(1)} ${(o.dy || 0).toFixed(1)}) `;
      if (o.rot) tr += `rotate(${o.rot.toFixed(2)} ${o.px.toFixed(1)} ${o.py.toFixed(1)}) `;
      n.node.setAttribute("transform", tr + n.orig);
      n.node.style.opacity = o.a != null ? clamp(o.a, 0, 1).toFixed(3) : "";
    }
    if (c.moon) {
      const n = c.moon.length, f = rm ? 4 : 4 + t / 2.4;
      const k0 = Math.floor(f) % n, k1 = (k0 + 1) % n, x = frac(f);
      const blend = rm ? 0 : clamp((x - 0.75) / 0.25, 0, 1);
      c.moon.forEach((g, k) => { g.style.opacity = k === k0 ? (1 - blend).toFixed(3) : k === k1 ? blend.toFixed(3) : "0"; });
    }
    if (c.rime) for (const q of c.rime) {
      const w = rm ? 0.7 : 0.5 + 0.5 * Math.sin(2 * Math.PI * (t / 2.8 + q.k * 0.37));
      q.g.setAttribute("transform", `translate(${q.x + 26} ${q.y + 26}) scale(${(0.6 + 0.5 * w).toFixed(3)}) translate(-26 -26)`);
      q.g.style.opacity = (0.2 + 0.8 * w).toFixed(3);
    }
  }

  /* ---------- sadržaj kartice po stanju ---------- */
  const ICON = (n) => MM.iconUrl("ui/chrome/" + n);
  const CLOSE_SVG = '<svg viewBox="0 0 16 16"><path d="M3 3L13 13M13 3L3 13" stroke="#2D3436" stroke-width="3" stroke-linecap="round"/></svg>';

  function bar(k, full) { return `<span class="ss-bar${full ? " is-full" : ""}"><i style="width:${(clamp(k, 0, 1) * 100).toFixed(1)}%"></i></span>`; }
  function progressRows(s) {
    const f = star3Of(s), have = star3Have(s), coinsOk = S.wallet >= s.coins_cost, flOk = have >= s.t3_required;
    return `<div class="row"><img src="${ICON("icon_coin")}"><span><b>${fmt(Math.min(S.wallet, s.coins_cost))}</b>/${fmt(s.coins_cost)}</span>${bar(S.wallet / s.coins_cost, coinsOk)}${coinsOk ? '<span class="ok">✓</span>' : ""}</div>` +
      `<div class="row"><img src="${MM.Flower.url(f.id, 3)}"><span><b>${Math.min(have, s.t3_required)}</b>/${s.t3_required}</span>${bar(have / s.t3_required, flOk)}${flOk ? '<span class="ok">✓</span>' : ""}</div>`;
  }

  function chipFor(s, st) {
    if (st === "active") return ["playing", "<i></i>Playing now"];
    if (st === "owned") return ["yours", "Yours"];
    if (st === "soon") return ["soon", "Coming soon"];
    if (s.kind === "free") return ["free", "Free"];
    return ["", ""];
  }

  function infoFor(s, st) {
    const flowers = `<div class="row"><img src="${ICON("icon_flower")}"><b>6 flowers</b> · 1 Epic</div>`;
    switch (st) {
      case "buy": return flowers;
      case "owned": return flowers;
      case "active": return `<div class="row"><img src="${ICON("tab_home")}"><b>On your Home now</b></div>`;
      case "confirm": return `<div class="row"><b>Tap again to buy</b></div><div class="sub">One-time · yours to keep</div>`;
      case "buying": return `<div class="row"><b>Planting…</b></div>`;
      case "short": return `<div class="row"><span><b>${fmt(price(s) - S.wallet)}</b> more coins</span></div><div class="row">${bar(S.wallet / price(s))}</div>`;
      case "progress": case "ready": return progressRows(s);
      case "chain": return `<div class="row"><img src="${ICON("icon_lock_ink")}"><b>After ${BY[s.prev_free].name}</b></div><div class="sub">Free · unlocks with progress</div>`;
      case "soon": return `<div class="row"><b>Free season</b></div><div class="sub">Arrives in a later update</div>`;
    }
    return "";
  }

  function btnHtml(s, st, big) {
    const coin = `<img src="${ICON("icon_coin")}">`;
    switch (st) {
      case "buy": return ["buy", s.kind === "paid" ? coin + fmt(price(s)) : "Unlock"];
      case "short": return ["short", coin + fmt(price(s))];
      case "confirm": return ["confirm", `<img src="${ICON("check_confirm")}">` + (s.kind === "paid" ? fmt(price(s)) : "Unlock") + '<span class="cbar"></span>'];
      case "buying": return ["buying", `<img src="${ICON("check_ink")}"><span class="ring"></span>`];
      case "owned": case "active": return ["play", `<img src="${ICON("tab_home")}">Open on Home`];
      case "ready": return ["unlock", "Unlock"];
      case "progress": return ["locked", `<img src="${ICON("icon_lock_ink")}">Unlock`];
      case "soon": return big ? ["locked", "Coming soon"] : [null, ""];
      case "chain": return big ? ["locked", `<img src="${ICON("icon_lock_ink")}">Locked`] : [null, ""];
    }
    return [null, ""];
  }

  function updateCard(c, T) {
    const s = c.s, st = stateOf(s);
    c.st = st;
    const [ck, ch] = chipFor(s, st);
    c.chip.dataset.k = ck;
    c.chip.innerHTML = ch;
    c.chip.style.display = ck ? "" : "none";
    c.info.innerHTML = infoFor(s, st);
    const [bk, bh] = btnHtml(s, st, false);
    c.btn.style.display = bk ? "" : "none";
    c.btn.dataset.k = bk || "";
    c.btn.innerHTML = bh;
    c.el.classList.toggle("is-active", st === "active");
    // zaključan lanac: scena malo prigušena (bez velikog vela — da i dalje „maže oči")
    const dim = st === "chain" ? "rgba(42,34,51,.30)" : st === "soon" ? "rgba(42,34,51,.18)" : "";
    c.veil.style.background = [c.veilTop, dim && `linear-gradient(${dim}, ${dim})`].filter(Boolean).join(", ");
    c.cbar = c.btn.querySelector(".cbar");
    c.ring = c.btn.querySelector(".ring");
  }
  function refreshAll(T) { cards.forEach((c) => updateCard(c, T)); if (SH) updateSheetBuy(T); }

  function tickCard(c, t, off) {
    tickCardArt(c, t, off);
    const fx = S.fx[c.s.id] || {};
    // cvjetovi: talas procvata poslije kupovine
    c.fl.forEach((q) => {
      let sc = 1;
      if (fx.boughtAt != null && !RM()) { const u = (t - fx.boughtAt - 0.06 * q.k) / 0.5; if (u > 0 && u < 1) sc = 1 + 0.24 * Math.sin(Math.PI * u); }
      setSt(q.box, "transform", sc !== 1 ? `scale(${sc.toFixed(3)})` : "");
    });
    // oznaka: „pečat" kad sezona postane tvoja
    let cs = 1;
    if (fx.chipAt != null && !RM()) { const u = clamp((t - fx.chipAt) / 0.28, 0, 1); cs = u < 1 ? lerp(1.45, 1, backOut(u)) : 1; }
    c.chip.style.transform = cs !== 1 ? `scale(${cs.toFixed(3)})` : "";
    btnFx(c.btn, c.s, t, c.cbar, c.ring);
  }

  /** Dugme: tresenje (nema coina), traka potvrde 3 s, prsten kupovine. */
  function btnFx(btn, s, t, cbar, ring) {
    const fx = S.fx[s.id] || {};
    let x = 0;
    if (fx.shakeAt != null && !RM()) { const u = (t - fx.shakeAt) / 0.32; if (u > 0 && u < 1) x = 6 * Math.sin(2 * Math.PI * 4 * u) * (1 - u); }
    const st = btn.dataset.k;
    btn.style.transform = (st === "short" || st === "locked" || st === "buying" ? "translateY(3px) " : "") + (x ? `translateX(${x.toFixed(1)}px)` : "");
    if (cbar && S.confirm === s.id) {
      const k = 1 - clamp((t - S.confirmAt) / 3, 0, 1);
      cbar.style.width = ((btn.offsetWidth - 44) * k).toFixed(1) + "px";
    }
    if (ring && S.busy === s.id) {
      const u = clamp((t - S.busyAt) / 0.42, 0, 1), d = btn.offsetHeight * lerp(0.3, 1.6, u);
      ring.style.cssText = `width:${d}px;height:${d}px;margin:${-d / 2}px 0 0 ${-d / 2}px;opacity:${(1 - u).toFixed(3)}`;
    }
  }

  /* =====================================================================================
     LISTA: skrol s lijepljenjem po kartici, povlačenje, točkić, tap na puštanje
     ===================================================================================== */
  function listPos(t) {
    let p = L.pos;
    if (L.anim) {
      const a = L.anim, k = tw(a.t0, a.dur, t, easeOut);
      p = lerp(a.from, a.to, k);
      if (k >= 1 && !MM.frozen) L.anim = null;
    }
    if (L.nudgeAt != null && !RM()) { const u = (t - L.nudgeAt) / 0.9; if (u > 0 && u < 1) p += 24 * Math.sin(Math.PI * u); }
    return p;
  }
  function scrollToIndex(i, T, dur = 0.36) {
    const to = clamp(i * L.step, 0, L.max);
    if (RM()) dur = 0;
    L.anim = dur ? { from: listPos(T), to, t0: T, dur } : null;
    L.pos = to;
    L.railUntil = T + dur + 1.2;
  }

  function bindList() {
    if (MM.rendering) return;
    let v = 0, lastY = 0, lastTs = 0;
    listEl.addEventListener("pointerdown", (e) => {
      listEl.setPointerCapture(e.pointerId);
      const T = MM.now();
      L.drag = { y0: e.clientY, p0: listPos(T), moved: false, x: e.clientX, y: e.clientY };
      L.anim = null; L.pos = L.drag.p0; v = 0; lastY = e.clientY; lastTs = performance.now();
    });
    listEl.addEventListener("pointermove", (e) => {
      if (!L.drag) return;
      const f = fitScale(), dy = (e.clientY - L.drag.y0) / f;
      if (Math.abs(dy) > 6) L.drag.moved = true;
      if (!L.drag.moved) return;
      let p = L.drag.p0 - dy;
      if (p < 0) p *= 0.35; else if (p > L.max) p = L.max + (p - L.max) * 0.35;
      L.pos = p;
      const now = performance.now();
      v = (-(e.clientY - lastY) / f) / Math.max(1, now - lastTs) * 1000;
      lastY = e.clientY; lastTs = now;
      L.railUntil = MM.now() + 1.2;
    });
    const up = (e) => {
      if (!L.drag) return;
      const d = L.drag; L.drag = null;
      const T = MM.now();
      if (!d.moved) { tapAt(d.x, d.y, T); return; }   // dugme u skrol listi okida na PUŠTANJE
      const idx = Math.round((L.pos + clamp(v, -1500, 1500) * 0.12) / L.step);
      const cur = Math.round(d.p0 / L.step);
      scrollToIndex(clamp(idx, cur - 1, cur + 1), T);
    };
    listEl.addEventListener("pointerup", up);
    listEl.addEventListener("pointercancel", () => { L.drag = null; scrollToIndex(Math.round(L.pos / L.step), MM.now()); });
    listEl.addEventListener("wheel", (e) => {
      e.preventDefault();
      if (L.anim && MM.now() < L.anim.t0 + L.anim.dur * 0.6) return;
      scrollToIndex(Math.round(L.pos / L.step) + (e.deltaY > 0 ? 1 : -1), MM.now());
    }, { passive: false });
  }

  function tapAt(x, y, T) {
    const hit = document.elementFromPoint(x, y);
    if (!hit) return;
    const b = hit.closest(".ss-btn"), card = hit.closest(".ss-card");
    if (b && b.dataset.sid && b.style.display !== "none") return onButton(BY[b.dataset.sid], T, "card");
    if (card) return openSheet(BY[card.dataset.id], T);
  }

  function frame(t) {
    if (!cards.length) return;
    // lista se postavi PRIJE događaja: mjehur / čestice čitaju položaj dugmeta na ekranu
    trackEl.style.transform = `translateY(${(-listPos(t)).toFixed(2)}px)`;
    runQueue(t);
    lastT = t;
    const pos = listPos(t);
    trackEl.style.transform = `translateY(${(-pos).toFixed(2)}px)`;
    const vc = pos + L.listH / 2;
    // pop-up preko cijelog ekrana: lista ispod se ne crta i ne animira (Godot: visible = false)
    const covered = !!(SH && SH.full && SH.closeAt == null);
    if (covered !== L.covered) { L.covered = covered; shopEl.style.visibility = covered ? "hidden" : ""; }
    if (covered && L.focus) { L.focus.acc = L.focus.ct; L.focus.isF = false; L.focus = null; }   // sat kartice stane
    if (!covered) {
      const live = [];
      for (const c of cards) {
        const top = L.PT + c.i * L.step;
        const vis = !(top + L.cardH < pos - 4 || top > pos + L.listH + 4);
        if (vis !== c.vis) { c.vis = vis; c.el.style.display = vis ? "" : "none"; }   // van ekrana: ne crta se i ne animira
        if (!vis) continue;
        c.off = (top + L.cardH / 2 - vc) / L.listH;
        live.push(c);
      }
      // fokus = kartica najbliža sredini; njen sat ide, ostale stoje gdje su stale (bez skoka pri povratku)
      let fc = null;
      for (const c of live) if (!fc || Math.abs(c.off) < Math.abs(fc.off) - 1e-6) fc = c;
      if (fc !== L.focus) {
        if (L.focus) { L.focus.acc = L.focus.ct; L.focus.isF = false; }
        if (fc) { fc.since = t; fc.isF = true; }
        L.focus = fc;
      }
      for (const c of live) {
        if (c.isF) c.ct = c.acc + Math.max(0, t - c.since);
        tickCard(c, t, c.off);
      }
    }
    // stranica iza kartica prati sezonu u sredini
    const mid = clamp(Math.round(pos / L.step) + 1, 0, ALL.length - 1);
    if (mid !== L.mid) {
      const now = L.mid < 0 ? -9 : t;
      L.tint = { from: listBg(t), to: ALL[mid].palette.page || "#FBEDD7", t0: now };
      L.mid = mid;
    }
    setSt(listEl, "background", listBg(t));
    // traka skrola
    const n = ALL.length, trackH = L.listH - 30, th = trackH * 3 / n;
    setSt(railThumb, "height", th + "px");
    setSt(railThumb, "top", ((L.max ? clamp(pos / L.max, 0, 1) : 0) * (trackH - th)).toFixed(1) + "px");
    setSt(railEl, "opacity", RM() ? "0.7" : (0.15 + 0.85 * clamp((L.railUntil - t) / 0.3, 0, 1)).toFixed(3));
    tickSheet(t);
    tickFloaters(t);
  }
  /** Piši stil samo kad se vrijednost promijeni (bez nepotrebnog stila/bojenja u petlji). */
  function setSt(node, k, v) { const c = node.__st || (node.__st = {}); if (c[k] !== v) { c[k] = v; node.style[k] = v; } }
  function setAt(node, k, v) { const c = node.__at || (node.__at = {}); if (c[k] !== v) { c[k] = v; node.setAttribute(k, v); } }
  function listBg(t) { return mixHex(L.tint.from, L.tint.to, tw(L.tint.t0, 0.5, t)); }

  /* =====================================================================================
     KUPOVINA (kartica i pop-up dijele isti tok — kao danas: dva tapa, „Need N more coins")
     ===================================================================================== */
  function onButton(s, T, src) {
    const st = stateOf(s);
    const fx = (S.fx[s.id] = S.fx[s.id] || {});
    if (st === "buy" || st === "ready") {
      S.confirm = s.id; S.confirmAt = T;
      at(T + 3, (t) => { if (S.confirm === s.id && S.confirmAt === T) { S.confirm = null; refreshAll(t); } });
    } else if (st === "confirm") {
      S.confirm = null; S.busy = s.id; S.busyAt = T;
      at(T + 0.6, (t) => complete(s, t, src));
    } else if (st === "short") {
      fx.shakeAt = T;
      bubble(s, T, src, `Need ${fmt(price(s) - S.wallet)} more coins`);
    } else if (st === "progress") {
      fx.shakeAt = T;
      const f = star3Of(s), need = s.t3_required - star3Have(s);
      bubble(s, T, src, need > 0 ? `Grow ${need} more ${f.name}` : `Need ${fmt(s.coins_cost - S.wallet)} more coins`);
    } else if (st === "owned" || st === "active") {
      S.active = s.id;
      toast(T, `Opening Home · ${s.name}`);
      if (SH) closeSheet(T);
    }
    refreshAll(T);
  }

  function complete(s, T, src) {
    S.busy = null;
    const cost = price(s);
    S.wallet -= cost;
    if (s.kind === "free") { const f = star3Of(s); S.star3[f.id] -= s.t3_required; S.active = s.id; }
    S.owned[s.id] = 1;
    const fx = (S.fx[s.id] = S.fx[s.id] || {});
    fx.boughtAt = T; fx.chipAt = T;
    ph.setCoins(S.wallet, { pop: true });
    if (SH && SH.coinsB) SH.coinsB.textContent = fmt(S.wallet);
    floatText(T, "−" + fmt(cost), src === "sheet" && SH ? SH.coinsEl : ph.coinChip);
    const btn = src === "sheet" && SH ? SH.btn : cardOf(s).btn;
    burst(T, btn, s);
    toast(T + 0.15, s.kind === "free" ? `${s.name} unlocked` : `${s.name} is yours`);
    if (SH && SH.s === s) { SH.boughtAt = T; SH.pipCtl.cheer(T); }
    refreshAll(T);
  }
  const cardOf = (s) => cards.find((c) => c.s === s);

  /* ---------- plutajući elementi (mjehur, tost, coin let, čestice) ---------- */
  const floaters = [];
  function bubble(s, T, src, text) {
    floaters.filter((f) => f.kind === "bubble").forEach((f) => (f.dead = true));
    const btn = src === "sheet" && SH ? SH.btn : cardOf(s).btn;
    const r = rel(btn);
    const node = el("div", "ss-bubble", layer, text);
    const w = node.offsetWidth;
    const x = clamp(r.x + r.w - w + 4, 8, 405 - w - 8), y = r.y - node.offsetHeight - 12;
    node.style.left = x + "px"; node.style.top = y + "px";
    node.style.setProperty("--tail", r.x + r.w / 2 - x + "px");
    floaters.push({ kind: "bubble", node, t0: T, dur: 2.2, y });
  }
  function toast(T, text) {
    floaters.filter((f) => f.kind === "toast").forEach((f) => (f.dead = true));
    const node = el("div", "ss-toast", layer, text);
    const y = SH ? phoneH() - SH.dh - 52 : phoneH() - 140;   // u pop-upu iznad ladice, da ne pokrije dugme
    node.style.top = y + "px";
    floaters.push({ kind: "toast", node, t0: T, dur: 1.9, y });
  }
  function floatText(T, text, anchor) {
    if (!anchor) return;
    const r = rel(anchor);
    const node = el("div", "ss-float", layer, text);
    const beside = SH && anchor === SH.coinsEl;   // u pop-upu pored coin čipa (ispod je naslov)
    node.style.left = (beside ? r.x + r.w + 8 : r.x + 14) + "px";
    const y = beside ? r.y + 7 : r.y + r.h - 4;
    node.style.top = y + "px";
    floaters.push({ kind: "float", node, t0: T, dur: 1.0, y, still: beside });
  }
  function burst(T, anchor, s) {
    if (RM()) return;
    const r = rel(anchor);
    const cx = r.x + r.w / 2, cy = r.y + r.h / 2;
    const svg = svgEl("svg", { class: "ss-burst", viewBox: `0 0 405 ${phoneH()}` }, layer);
    const pal = D.flower_palette[(s.roster.find((x) => x.rarity === 3) || s.roster[0]).id] || ["#FFD56B", "#FFB88C", "#FFF8F0"];
    const rng = MM.rng(Math.round(T * 1000) + 3);
    const parts = [];
    for (let i = 0; i < 24; i++) {                  // ≤ 24 živih komada (ScatterBurst u igri: 24)
      const shape = i % 3 === 0 ? "petal" : BURST_SHAPE[s.id] || "sparkle";
      const col = i % 3 === 0 ? pal[0] : i % 3 === 1 ? pal[1] : "#FFD56B";
      const size = 7 + rng() * 6;
      const g = svgEl("g", {}, svg);
      g.innerHTML = SK.shapePaths(shape, [col, "#FFF8F0", "#2D3436"], size).map((q) => `<path d="${q.d}" fill="${q.f}" stroke="${q.s === "none" ? "none" : "#2D3436"}" stroke-width="${q.s === "none" ? 0 : 0.8}"/>`).join("");
      const ang = (-165 + rng() * 150) * Math.PI / 180, sp = 170 + rng() * 210;
      parts.push({ g, size, vx: Math.cos(ang) * sp, vy: Math.sin(ang) * sp, spin: -400 + rng() * 800, delay: rng() * 0.08 });
    }
    floaters.push({ kind: "burst", node: svg, t0: T, dur: 1.25, parts, cx, cy });
  }
  /** Oznaka dodira (samo u demo snimku): krug na mjestu „prsta". */
  function tapFx(T, node, dx = 0, dy = 0) {
    if (!node) return;
    const r = rel(node);
    const d = el("div", "ss-tapfx", layer);
    d.style.left = r.x + r.w / 2 + dx - 22 + "px";
    d.style.top = r.y + r.h / 2 + dy - 22 + "px";
    floaters.push({ kind: "tap", node: d, t0: T - 0.12, dur: 0.55 });
  }
  function tickFloaters(t) {
    for (const f of floaters) {
      if (f.dead) { f.node.remove(); continue; }
      const u = (t - f.t0) / f.dur;
      if (u < 0) { f.node.style.opacity = "0"; continue; }
      if (u >= 1 && !MM.frozen) { f.dead = true; f.node.remove(); continue; }
      const uu = clamp(u, 0, 1), age = t - f.t0;
      if (f.kind === "bubble") {
        const a = clamp(age / 0.15, 0, 1) * clamp((f.dur - age) / 0.25, 0, 1);
        f.node.style.opacity = a.toFixed(3);
        f.node.style.transform = RM() ? "" : `translateY(${(4 * (1 - clamp(age / 0.2, 0, 1))).toFixed(1)}px)`;
      } else if (f.kind === "toast") {
        const a = clamp(age / 0.2, 0, 1) * clamp((f.dur - age) / 0.3, 0, 1);
        f.node.style.opacity = a.toFixed(3);
        f.node.style.transform = `translateX(-50%) translateY(${RM() ? 0 : (10 * (1 - easeOut(clamp(age / 0.25, 0, 1)))).toFixed(1)}px)`;
      } else if (f.kind === "tap") {
        const k = clamp(age / 0.18, 0, 1);
        f.node.style.opacity = (age < 0.18 ? 0.9 : 0.9 * (1 - clamp((age - 0.18) / 0.37, 0, 1))).toFixed(3);
        f.node.style.transform = `scale(${(age < 0.18 ? lerp(1.25, 0.85, k) : lerp(0.85, 1.35, clamp((age - 0.18) / 0.37, 0, 1))).toFixed(3)})`;
      } else if (f.kind === "float") {
        f.node.style.opacity = (1 - easeIn(uu)).toFixed(3);
        f.node.style.transform = `translateY(${(RM() || f.still ? 0 : 26 * easeOut(uu)).toFixed(1)}px)`;
      } else if (f.kind === "burst") {
        for (const p of f.parts) {
          const a2 = Math.max(0, age - p.delay);
          const x = f.cx + p.vx * a2, y = f.cy + p.vy * a2 + 0.5 * 560 * a2 * a2;
          const al = a2 <= 0 ? 0 : clamp(1 - (a2 - 0.55) / 0.6, 0, 1);
          const sc = a2 < 0.12 ? a2 / 0.12 : 1;
          p.g.setAttribute("transform", `translate(${(x - p.size).toFixed(1)} ${(y - p.size).toFixed(1)}) rotate(${(p.spin * a2).toFixed(1)} ${p.size} ${p.size}) translate(${p.size} ${p.size}) scale(${sc.toFixed(3)}) translate(${-p.size} ${-p.size})`);
          p.g.style.opacity = al.toFixed(3);
        }
      }
    }
    for (let i = floaters.length - 1; i >= 0; i--) if (floaters[i].dead) floaters.splice(i, 1);
  }

  /* =====================================================================================
     POP-UP SEZONE: polje kao Home (recept polja + spotovi), cvijeće raste, Pip, ladica
     ===================================================================================== */
  let SH = null;
  const SEASON_CLIPS = {
    country_bloom: ["cb_butterfly", "cb_dandelion"], frost_orchard: ["fo_snowflake", "fo_shake"],
    lantern_meadow: ["lm_firefly", "lm_eartip"], amber_canopy: ["ac_leafhat", "ac_acorn"],
    moonlit_warren: ["mw_moon", "mw_burrow"], coral_tide: ["ct_bubble", "ct_shell"],
    starfall_glade: ["sg_wish", "sg_petal"], ember_fen: ["ef_ember", "ef_smoke"], rainpetal_hollow: ["periscope", "idle_look"],
  };
  const IDLES = ["idle_look", "ear_twitch", "groom", "periscope", "sniff"];

  function openSheet(s, T, opt = {}) {
    if (SH) return;
    const tb = performance.now();
    const card = cardOf(s);
    const sh = el("div", "ss-sheet", layer);
    const H = phoneH();
    const dark = !!DARK[s.id];
    const short = H < 800;
    sh.classList.toggle("is-short", short);
    sh.style.setProperty("--sheet-ink", dark ? "#FFF8F0" : "#1A1A14");
    sh.style.setProperty("--card-ts", dark ? "0 1px 3px rgba(0,0,0,.6)" : "0 1px 0 rgba(255,255,255,.7)");
    sh.style.background = s.palette.near || s.palette.page || "#E9DCC4";   // tlo polja ispod ladice (bez tamnog šava pri ulazu)
    const o = { s, el: sh, t0: T, short, closeAt: null, rect: card ? rel(card.el) : null, spots: [], sel: null, selAt: -9, prevSel: null, boughtAt: null };
    SH = o;

    // --- ladica (prvo, da znamo visinu polja) ---
    const dr = el("div", "ss-drawer", sh);
    o.drawer = dr;
    el("div", "ss-grab", dr);
    o.chips = el("div", "ss-chips", dr);
    o.detail = el("div", "ss-detail", dr);
    const cont = el("div", "ss-contents", dr);
    cont.innerHTML = s.soon
      ? `<span><img src="${ICON("icon_flower")}">6 new flowers</span><span><img src="${ICON("tab_home")}">Home meadow</span><span><img src="${ICON("icon_lock_ink")}">After ${BY[s.prev_free].name}</span>`
      : `<span><img src="${ICON("icon_flower")}">6 flowers</span><span><img src="${ICON("tab_home")}">Home meadow</span><span><img src="${ICON("tab_arena")}">Run path</span><span><img src="${MM.Pip.headIcon("classic").src}">Pip moments</span>`;
    const buy = el("div", "ss-buy", dr);
    o.note = el("div", "ss-note", buy);
    o.btn = el("button", "ss-btn is-big", buy);
    o.btn.addEventListener("click", () => onButton(s, MM.now(), "sheet"));
    s.roster.forEach((f) => {
      const b = el("button", "ss-fchip" + (s.soon ? " is-q" : ""), o.chips);
      if (s.soon) { b.textContent = "?"; return; }
      b.style.setProperty("--bg", RBG[f.rarity]);
      b.style.setProperty("--edge", REDGE[f.rarity]);
      const im = el("img", "", b); im.src = MM.Flower.url(f.id, 3);
      b.insertAdjacentHTML("beforeend", rarityMark(f.rarity, "mk"));
      b.dataset.fid = f.id;
      b.addEventListener("click", () => selectFlower(f.id, MM.now(), { walk: true }));
    });
    o.dh = dr.offsetHeight;

    // --- polje ---
    const fieldH = H - o.dh + 26;
    o.fieldH = fieldH;
    const field = el("div", "ss-field", sh);
    field.style.height = fieldH + "px";
    o.field = field;
    const hg = fieldH * G;
    const gsvg = svgEl("svg", { viewBox: `0 0 1080 ${hg.toFixed(0)}`, preserveAspectRatio: "none" }, field);
    sceneInto(svgEl("g", {}, gsvg), s.soon ? s.card : s.field, 1080, hg, s.soon ? s.card.w : 1080);
    const asvg = svgEl("svg", { class: "ss-amb", viewBox: `0 0 1080 ${hg.toFixed(0)}`, preserveAspectRatio: "none" }, field);
    o.amb = ambientInto(svgEl("g", {}, asvg), s.ambient, 1080, hg, 1);
    o.tintA = el("div", "ss-tint", field);
    o.ringSvg = svgEl("svg", { class: "ss-ringsvg", viewBox: `0 0 405 ${fieldH}` }, field);
    o.petals = svgEl("g", {}, svgEl("svg", { class: "ss-ringsvg", viewBox: `0 0 405 ${fieldH}` }, field));
    const spotsEl = el("div", "ss-spots", field);
    o.spotsEl = spotsEl;
    const spots = s.soon ? [] : SK.spotRects({ spots: s.spots }, 1080, hg);
    spots.forEach((sp, k) => {
      const f = s.roster[sp.idx];
      const size = sp.size / G, cx = sp.cx / G, by = sp.by / G;
      const box = el("div", "ss-spot", spotsEl);
      box.style.cssText = `left:${(cx - size / 2).toFixed(1)}px;top:${(by - size).toFixed(1)}px;width:${size}px;height:${size}px;z-index:${Math.round(by)};transform-origin:50% 100%;`;
      const fl = new MM.Flower({ parent: box, id: f.id, tier: RM() ? 3 : 1, size, sway: true, index: k });
      const shade = el("div", "ss-shade");
      if (DARK[s.id]) shade.classList.add("is-dark");
      fl.el.insertBefore(shade, fl.img);
      homeFit(fl, f.id, RM() ? 3 : 1, size);
      const delay = 0.42 + 0.055 * k;
      const ring = svgEl("ellipse", { cx: cx.toFixed(1), cy: (by - 2).toFixed(1), rx: (size * 0.46).toFixed(1), ry: (size * 0.15).toFixed(1), fill: "none", "stroke-width": "2.5" }, o.ringSvg);
      const sp2 = { k, f, box, fl, cx, by, size, delay, tier: RM() ? 3 : 0, ring, wigAt: null };
      box.addEventListener("click", (e) => { e.stopPropagation(); selectFlower(f.id, MM.now(), { walk: true, spot: sp2 }); });
      o.spots.push(sp2);
    });
    if (RM()) o.spots.forEach((p) => { p.fl.setTier(3); homeFit(p.fl, p.f.id, 3, p.size); });
    field.addEventListener("click", (e) => {
      if (e.target.closest(".mm-rig")) return;
      const r = field.getBoundingClientRect(), f = fitScale();
      o.pipCtl.walkTo((e.clientX - r.left) / f, (e.clientY - r.top) / f, MM.now());
    });

    // --- Pip ---
    const pip = new MM.Pip({ parent: spotsEl, size: 74, view: "front", loop: "idle" });
    pip.el.classList.add("ss-pip");
    pip.el.addEventListener("click", (e) => { e.stopPropagation(); o.pipCtl.tap(MM.now()); });
    o.pip = pip;
    const homeY = fieldH * (1 - 0.34), homeX = 405 * 0.6;
    o.zone = { x0: 26, x1: 379, y0: fieldH * (1 - 0.6), y1: fieldH * (1 - 0.22) };
    o.pipCtl = new PipCtl(pip, o, RM() ? homeX : -50, homeY);
    if (!RM()) o.pipCtl.walkTo(homeX, homeY, T + 0.55, (t) => pip.play("greet", { at: t }));

    // --- vrh: coini, zatvori, ime ---
    const top = el("div", "ss-top", sh);
    o.top = top;
    const row = el("div", "ss-toprow", top);
    o.coinsEl = el("div", "ss-coins", row);
    o.coinsEl.innerHTML = `<img src="${ICON("icon_coin")}"><b>${fmt(S.wallet)}</b>`;
    o.coinsB = o.coinsEl.querySelector("b");
    const close = el("button", "ss-close", row);
    close.setAttribute("aria-label", "Close");
    close.innerHTML = `<span>${CLOSE_SVG}</span>`;
    close.addEventListener("click", () => closeSheet(MM.now()));
    const head = el("div", "ss-head", top);
    o.kind = el("div", "ss-kind", head);
    el("div", "ss-title", head, s.name);
    el("div", "ss-tagline", head, s.tagline);

    const def = s.roster.find((x) => x.rarity === 3) || s.roster[0];
    selectFlower(opt.flower || def.id, T, { silent: true });
    updateSheetBuy(T);
    o.buildMs = performance.now() - tb;   // bench: koliko traje gradnja pop-upa
    return o;
  }

  function rarityMark(r, cls) {
    const c = RDEEP[r];
    const shp = r === 1 ? `<circle cx="8" cy="8" r="5.2" fill="${c}"/>`
      : r === 2 ? `<path d="M8 1.8L14.2 8L8 14.2L1.8 8Z" fill="${c}"/>`
      : `<path d="M8 1L13 4.5V11.5L8 15L3 11.5V4.5Z" fill="${c}"/><path d="M8 1L13 4.5L8 8Z" fill="#FFE9A8" opacity=".75"/>`;
    return `<svg class="${cls}" viewBox="0 0 16 16"><g stroke="#FFF8F0" stroke-width="2.4" stroke-linejoin="round">${shp.replace(/fill="#FFE9A8" opacity=".75"/, 'fill="#FFE9A8" opacity=".75" stroke="none"')}</g>${shp}</svg>`;
  }

  function selectFlower(fid, T, opt = {}) {
    const o = SH;
    if (!o || o.s.soon) { if (o && !o.detailBuilt) buildSoonDetail(o); return; }
    if (o.sel === fid && !opt.walk) return;
    o.prevSel = o.sel || fid;
    o.sel = fid;
    o.selAt = opt.silent ? -9 : T;
    const f = o.s.roster.find((x) => x.id === fid);
    o.chips.querySelectorAll(".ss-fchip").forEach((b) => b.classList.toggle("is-sel", b.dataset.fid === fid));
    // detalj: veliki cvijet, rijetkost, tri tiera
    o.detail.innerHTML = "";
    // bina: ui-art pozadina cvijeta (art/flower_bg) + veliki cvijet na postolju; tier mijenja bogatstvo pozadine
    const hasBg = !!(window.SS_FBG || {})[fid + "_t1"];
    const halo = el("div", hasBg ? "ss-stage" : "ss-halo", o.detail);
    o.halo = halo;
    o.stage = hasBg ? halo : null;
    o.stCur = o.stPrev = null;
    o.stTier = 0;
    const SZ = (o.short ? 84 : 116) - 5;                // unutra, bez ink ruba 2,5
    const fsz = hasBg ? Math.round(SZ * 0.76) : o.short ? 66 : 86;
    const flBox = el("div", "ss-stfl", halo);
    o.stageFl = flBox;
    if (hasBg) {                                        // baza cvijeta na y 700 od 960 (viewBox 100 90 760 760)
      flBox.style.left = ((SZ - fsz) / 2).toFixed(1) + "px";
      flBox.style.top = (SZ * (700 - 90) / 760 - fsz * 0.92).toFixed(1) + "px";
    }
    const big = new MM.Flower({ parent: flBox, id: fid, tier: hasBg ? 1 : 3, size: fsz, sway: true, index: 3 });
    if (o.bigFl) o.bigFl.destroy();
    o.bigFl = big;
    o.tierBtns = [];
    // tierovi se sami nižu T1 → T2 → T3 (pri otvaranju kad ladica uđe, pri izboru odmah); tap na tier ga prikaže
    o.stAuto = RM() || !hasBg ? null : opt.silent ? o.t0 + 0.55 : T;
    if (hasBg) setStageTier(o, RM() ? 3 : 1, -9, false);
    if (o.stAuto != null) big.grow({ at: o.stAuto });
    else if (!opt.silent && !RM()) big.grow({ at: T });
    const tx = el("div", "ss-dtext", o.detail);
    el("div", "ss-fname", tx, f.name);
    const rr = el("div", "ss-rar", tx);
    rr.style.color = RDEEP[f.rarity];
    rr.innerHTML = rarityMark(f.rarity, "") + RNAME[f.rarity];
    const tiers = el("div", "ss-tiers", tx);
    [1, 2, 3].forEach((n) => {
      if (n > 1) el("i", "ss-arrow", tiers);
      const tb = el(hasBg ? "button" : "div", "ss-tier", tiers);
      const im = el("img", "", tb); im.src = MM.Flower.url(fid, n);
      el("b", "", tb, "T" + n);
      if (hasBg) {
        tb.setAttribute("aria-label", `Tier ${n}`);
        tb.addEventListener("click", (e) => { e.stopPropagation(); o.stAuto = null; setStageTier(o, n, MM.now(), true); });
        o.tierBtns.push(tb);
      }
    });
    o.tierBtns.forEach((b, i) => b.classList.toggle("is-on", i + 1 === o.stTier));
    el("div", "ss-tcap", tiers, "Grows in<br>3 tiers");
    // čestice u bojama cvijeta (pozadina prati cvijet)
    buildPetals(o, fid);
    if (opt.walk && !RM()) {
      const sp = opt.spot || nearestSpot(o, fid);
      if (sp) {
        sp.wigAt = T;
        const side = sp.cx > o.pipCtl.x ? -1 : 1;
        o.pipCtl.walkTo(sp.cx + side * (sp.size * 0.55 + 16), sp.by + 3, T, (t) => {
          o.pip.play(f.rarity === 3 ? "admire" : "sniff", { at: t });
          sp.wigAt = t;
        });
      }
    }
  }
  /* ---------- Cvijet na livadi pop-upa = kao na Homeu (season_field_flower.gd:616, :38) ----------
     Tekstura se odreže na vidljivi crtež (FlowerCropTable) i puni mjesto po dužoj strani, dno na dnu;
     T1 / T2 su niži (TIER_SCALE 0,72 / 0,86, pivot = baza); sjena = pilula 56 % × 17 %, 2 px od dna. */
  const TIER_SCALE = { 1: 0.72, 2: 0.86, 3: 1 };
  const VIEWBOX_OK = MM.param("novb") !== "1" && !!(window.CSS && CSS.supports && CSS.supports("object-view-box", "inset(1px)"));
  const FPX = {};
  /** Prirodna širina SVG-a cvijeta (atribut width; viewBox je 256 kao tablica isječaka). */
  function flowerPx(fid, tier) {
    const key = `${fid}_t${tier}`;
    if (FPX[key]) return FPX[key];
    const m = (MM.svgText(`res://assets/sprites/flowers/${key}.svg`) || "").match(/<svg[^>]*?\swidth="([\d.]+)/);
    return (FPX[key] = m ? parseFloat(m[1]) : 256);
  }
  function homeFit(fl, fid, tier, size) {
    const c = (D.crop || {})[`${fid}_t${tier}`];
    if (c) {
      const [x, y, w, h, tw, th] = c, k = size / Math.max(w, h), img = fl.img;
      img.style.inset = "auto";
      img.style.left = ((size - w * k) / 2).toFixed(2) + "px";
      img.style.top = (size - h * k).toFixed(2) + "px";
      img.style.width = (w * k).toFixed(2) + "px";
      img.style.height = (h * k).toFixed(2) + "px";
      if (VIEWBOX_OK) {
        // kao FlowerCropTable u igri: crta se samo isječak crteža (bez praznog ruba) → manja slika za bojenje
        const q = flowerPx(fid, tier) / tw;
        img.style.objectViewBox = `inset(${(y * q).toFixed(2)}px ${((tw - x - w) * q).toFixed(2)}px ${((th - y - h) * q).toFixed(2)}px ${(x * q).toFixed(2)}px)`;
        img.style.transformOrigin = "50% 100%";
      } else {
        img.style.width = img.style.height = (tw * k).toFixed(2) + "px";
        img.style.left = ((size - w * k) / 2 - x * k).toFixed(2) + "px";
        img.style.top = (size - (y + h) * k).toFixed(2) + "px";
        img.style.transformOrigin = `${((x + w / 2) * k).toFixed(2)}px ${((y + h) * k).toFixed(2)}px`;
      }
    }
    fl.el.style.transformOrigin = "50% 100%";
    fl.el.style.transform = `scale(${TIER_SCALE[tier] || 1})`;
  }

  /* ---------- Bina cvijeta (ladica): ui-art art/flower_bg, 960×960, cvijet u (480, 450), stoji na y 700 ---------- */
  const FBG_VB = "100 90 760 760";   // halo, prsten T3 i postolje stanu; ugaono lišće ostaje van
  function stageLayer(o, fid, tier) {
    const inner = (window.SS_FBG || {})[`${fid}_t${tier}`];
    if (!inner || !o.stage) return null;
    const svg = svgEl("svg", { viewBox: FBG_VB, preserveAspectRatio: "xMidYMid slice", class: "ss-stbg" });
    svg.innerHTML = inner;
    o.stage.insertBefore(svg, o.stageFl);             // ispod cvijeta, nova iznad stare
    const wrap = (n) => { const g = svgEl("g"); n.parentNode.insertBefore(g, n); g.appendChild(n); return g; };
    const L = { svg, tier, rays: [], spin: [], tw: [], fl: [] };
    svg.querySelectorAll("#rays, #rays-2").forEach((n) => L.rays.push({ g: wrap(n), sp: n.id === "rays" ? 4 : -2.6 }));
    svg.querySelectorAll("#halo-stars, #halo-dots").forEach((n) => L.spin.push(wrap(n)));
    svg.querySelectorAll('[id^="fx-sparkle-"]').forEach((n, i) => L.tw.push({ n, ph: frac(i * 0.618) }));
    svg.querySelectorAll('[id^="fx-petal-"]').forEach((n, i) => L.fl.push({ g: wrap(n), ph: frac(i * 0.381 + 0.2) }));
    return L;
  }
  /** Prikaži tier n na bini: pozadina se pretapa (0,3 s), cvijet promijeni tier i izraste (0,42 s). */
  function setStageTier(o, n, at, pop) {
    if (!o.stage || o.stTier === n) return;
    o.stTier = n;
    const L = stageLayer(o, o.sel, n);
    if (L) {
      if (o.stPrev) o.stPrev.svg.remove();
      o.stPrev = o.stCur;
      o.stCur = L;
      L.at = o.stPrev ? at : -9;
    }
    o.bigFl.setTier(n);
    o.stKick = at;                                     // bina se pokrene pa smiri (bez beskonačne petlje)
    if (pop && !RM()) o.bigFl.grow({ at });
    (o.tierBtns || []).forEach((b, i) => b.classList.toggle("is-on", i + 1 === n));
  }
  const STAGE_SETTLE = 1.1;
  function tickStage(o, t) {
    if (!o.stage) return;
    if (o.stAuto != null) {                            // T1 → T2 → T3, korak 0,45 s
      const want = t < o.stAuto ? 1 : Math.min(3, 1 + Math.floor((t - o.stAuto) / 0.45 + 1e-6));
      if (want !== o.stTier) setStageTier(o, want, o.stAuto + (want - 1) * 0.45, true);
      if (want >= 3) o.stAuto = null;
    }
    const rm = RM();
    if (o.stCur) {
      const k = rm ? tw(o.stCur.at, 0.15, t, (p) => p) : tw(o.stCur.at, 0.3, t, easeIO);
      o.stCur.svg.style.opacity = k.toFixed(3);
      if (o.stPrev && k >= 1) { o.stPrev.svg.remove(); o.stPrev = null; }
    }
    // poslije izbora / tiera bina „udahne": zraci i zvjezdice se dovrte do mjesta, iskre trepnu, latice
    // slete (STAGE_SETTLE s, ease-out) — pa stoji; jednokratno kao tween u igri, ne petlja
    const age = o.stKick == null ? 99 : t - o.stKick;
    const e = rm ? 0 : 1 - easeOut(clamp(age / STAGE_SETTLE, 0, 1));
    for (const L of [o.stPrev, o.stCur]) {
      if (!L || L.e === e) continue;
      L.e = e;
      for (const r of L.rays) setAt(r.g, "transform", e ? `rotate(${(-r.sp * 3 * e).toFixed(2)} 480 450)` : "");
      for (const g of L.spin) setAt(g, "transform", e ? `rotate(${(-7.2 * e).toFixed(2)} 480 450)` : "");
      for (const q of L.tw) setSt(q.n, "opacity", (0.85 * (1 - e) + e * (0.3 + 0.7 * Math.abs(Math.sin(Math.PI * (age / 0.55 + q.ph))))).toFixed(3));
      for (const q of L.fl) setAt(q.g, "transform", e ? `translate(${(7 * e * Math.sin(2 * Math.PI * (age / 1.4 + q.ph))).toFixed(1)} ${(-14 * e).toFixed(1)})` : "");
    }
  }

  function nearestSpot(o, fid) {
    let best = null, bd = 1e9;
    for (const sp of o.spots) if (sp.f.id === fid) { const d = Math.abs(sp.cx - o.pipCtl.x) + Math.abs(sp.by - o.pipCtl.y); if (d < bd) { bd = d; best = sp; } }
    return best;
  }
  function buildSoonDetail(o) {
    o.detailBuilt = true;
    o.detail.innerHTML = "";
    const halo = el("div", "ss-halo", o.detail);
    halo.style.background = "radial-gradient(circle, #DDEFEA 0%, rgba(221,239,234,0) 70%)";
    const im = el("img", "", halo); im.src = MM.iconUrl("ui/chrome/icon_seed"); im.style.cssText = "position:absolute;left:23px;top:20px;width:50px;height:50px;opacity:.7";
    const tx = el("div", "ss-dtext", o.detail);
    el("div", "ss-fname", tx, "Six rain-loving flowers");
    const sub = el("div", "ss-tcap", tx, "Revealed when the season arrives. No dates, no rush — it will be free for everyone.");
    sub.style.marginLeft = "0"; sub.style.marginTop = "4px";
  }

  function buildPetals(o, fid) {
    o.petals.innerHTML = "";
    o.petalParts = [];
    const pal = D.flower_palette[fid] || ["#FFB88C", "#FFD56B", "#FFF0E0"];
    // latice su dio istog ambijenta: zajedno s česticama sezone najviše 24 (UiSeasons.AMBIENT_MAX)
    const nP = clamp(ITEMS_MAX - (o.amb ? o.amb.parts.length : 0), 0, 9);
    o.petalN = nP;
    for (let i = 0; i < nP; i++) {
      const g = svgEl("g", {}, o.petals);
      const size = 6 + (i % 3) * 1.5;
      g.innerHTML = SK.shapePaths("petal", [i % 2 ? pal[0] : pal[1], "#FFF8F0"], size).map((q) => `<path d="${q.d}" fill="${q.f}" stroke="${q.s}" stroke-width="${q.sw}"/>`).join("");
      o.petalParts.push({ g, size, x: 30 + frac(0.21 + 0.754877 * (i + 1)) * 345, y: frac(0.63 + 0.569840 * (i + 1)) * o.fieldH * 0.55 + 70, ph: frac(i * 0.381) });
    }
  }

  function updateSheetBuy(T) {
    const o = SH;
    if (!o) return;
    const s = o.s, st = stateOf(s);
    const [kk, kh] = s.soon ? ["soon", "Coming soon · Free"] : st === "active" ? ["playing", "Playing now"] : st === "owned" ? ["yours", "Yours"]
      : s.kind === "paid" ? ["premium", "Premium season"] : ["", "Free season"];
    o.kind.dataset.k = kk; o.kind.textContent = kh;
    const [bk, bh] = btnHtml(s, st, true);
    o.btn.dataset.k = bk || "locked";
    o.btn.innerHTML = bh;
    o.cbar = o.btn.querySelector(".cbar");
    o.ring = o.btn.querySelector(".ring");
    let note = "";
    switch (st) {
      case "buy": note = `<b>${fmt(price(s))} coins</b> · one-time, yours to keep`; break;
      case "confirm": note = `<b>Tap again to buy</b> · ${fmt(S.wallet)} → ${fmt(S.wallet - price(s))}`; break;
      case "buying": note = "<b>Planting your new season…</b>"; break;
      case "short": note = `<b>${fmt(price(s) - S.wallet)}</b> more coins ${bar(S.wallet / price(s))} <span>Runs & Arena</span>`; break;
      case "owned": note = "<b>Yours</b> · switch to it on Home any time"; break;
      case "active": note = "<b>Playing on Home now</b>"; break;
      case "progress": case "ready": note = reqRows(s); break;
      case "chain": note = `<b>Unlock ${BY[s.prev_free].name} first</b> · free with progress`; break;
      case "soon": note = `<b>Free</b> · ${fmt(s.coins_cost)} coins + ${s.t3_required} ${star3Of(s).name}`; break;
    }
    o.note.innerHTML = note;
  }

  /** Uslovi besplatne sezone (ladica): coini + T3 cvijeće prethodne besplatne sezone, svaki svoj red. */
  function reqRows(s) {
    const f = star3Of(s), have = star3Have(s);
    const row = (img, lbl, k, v, ok) => `<div class="ss-req"><img src="${img}"><span class="lbl">${lbl}</span>${bar(k, ok)}<span class="v">${v}</span><span class="ok">${ok ? "✓" : ""}</span></div>`;
    return `<div class="ss-reqs">` +
      row(ICON("icon_coin"), "Coins", S.wallet / s.coins_cost, `<b>${fmt(Math.min(S.wallet, s.coins_cost))}</b>/${fmt(s.coins_cost)}`, S.wallet >= s.coins_cost) +
      row(MM.Flower.url(f.id, 3), `${f.name} T3`, have / s.t3_required, `<b>${Math.min(have, s.t3_required)}</b>/${s.t3_required}`, have >= s.t3_required) +
      `</div>`;
  }

  function closeSheet(T) { if (SH && SH.closeAt == null) SH.closeAt = T; }

  function tickSheet(t) {
    const o = SH;
    if (!o) return;
    const H = phoneH();
    // ulaz: kartica se raširi u pop-up (clip-path), ladica i naslov ulaze, polje raste
    let k = RM() ? 1 : tw(o.t0, 0.38, t, easeOut);
    let fade = RM() ? tw(o.t0, 0.15, t, (p) => p) : 1;
    if (o.closeAt != null) {
      const kc = RM() ? tw(o.closeAt, 0.15, t, (p) => p) : tw(o.closeAt, 0.26, t, easeIn);
      if (RM()) fade = 1 - kc; else k = 1 - kc;
      if (kc >= 1) { o.el.remove(); if (o.bigFl) o.bigFl.destroy(); o.pip.destroy(); SH = null; return; }
    }
    if (o.rect && !RM()) {
      const r = o.rect;
      const ins = [r.y * (1 - k), (405 - r.x - r.w) * (1 - k), (H - r.y - r.h) * (1 - k), r.x * (1 - k)];
      setSt(o.el, "clipPath", k >= 1 ? "" : `inset(${ins.map((v) => v.toFixed(1) + "px").join(" ")} round ${lerp(20, 0, k).toFixed(1)}px)`);
    }
    setSt(o.el, "opacity", fade.toFixed(3));
    o.full = k >= 1 && fade >= 1;
    const dk = RM() ? 1 : tw(o.t0 + 0.1, 0.42, t, easeOut);
    const dclose = o.closeAt != null && !RM() ? tw(o.closeAt, 0.2, t, easeIn) : 0;
    o.drawer.style.transform = `translateY(${((1 - dk + dclose) * (o.dh + 10)).toFixed(1)}px)`;
    o.top.style.opacity = (RM() ? 1 : tw(o.t0 + 0.14, 0.28, t)).toFixed(3);
    o.top.style.transform = RM() ? "" : `translateY(${(-12 * (1 - tw(o.t0 + 0.14, 0.32, t))).toFixed(1)}px)`;

    // polje: ambijent kita + cvijeće raste t1 → t2 → t3 (talas slijeva), prstenovi izabranog cvijeta
    tickAmbient(o.amb, t);
    const sel = o.sel, pal = D.flower_palette[sel] || ["#FFB88C", "#FFD56B", "#FFF0E0"];
    for (const sp of o.spots) {
      if (!RM()) {
        const age = t - o.t0 - sp.delay;
        const tier = age < 0 ? 0 : age < 0.5 ? 1 : age < 1.0 ? 2 : 3;
        if (tier !== sp.tier) {
          sp.tier = tier;
          if (tier > 0) { sp.fl.setTier(tier); homeFit(sp.fl, sp.f.id, tier, sp.size); sp.fl.grow({ at: o.t0 + sp.delay + (tier - 1) * 0.5 }); }
          sp.box.style.visibility = tier ? "" : "hidden";
        }
      }
      let tr = "";
      if (sp.wigAt != null && !RM()) { const u = (t - sp.wigAt) / 0.8; if (u > 0 && u < 1) tr += `rotate(${(10 * Math.sin(2 * Math.PI * 3 * u) * (1 - u)).toFixed(2)}deg) `; }
      if (o.boughtAt != null && !RM()) { const u = (t - o.boughtAt - sp.cx / 405 * 0.5) / 0.5; if (u > 0 && u < 1) tr += `scale(${(1 + 0.25 * Math.sin(Math.PI * u)).toFixed(3)})`; }
      setSt(sp.box, "transform", tr);
      // prsten izabranog cvijeta: uđe za 0,3 s i stoji (bez pulsa — petlje ekrana su ambijent + njihanje)
      const on = sp.f.id === sel && sp.tier >= 2;
      setAt(sp.ring, "stroke", "#FFF8F0");
      setAt(sp.ring, "fill", rgba(pal[0], 0.28));
      setSt(sp.ring, "opacity", on ? (0.85 * (o.selAt < 0 || RM() ? 1 : tw(o.selAt, 0.3, t, (p) => p))).toFixed(3) : "0");
    }
    // pozadina prati izabrani cvijet: sjaj neba i ladica se pretapaju (0,45 s)
    const kk = o.selAt < 0 ? 1 : tw(o.selAt, 0.45, t, easeIO);
    const prevPal = D.flower_palette[o.prevSel] || pal;
    const main = mixHex(prevPal[0], pal[0], kk), soft = mixHex(prevPal[2], pal[2], kk);
    const dark = !!DARK[o.s.id];
    if (!o.s.soon) {
      setSt(o.tintA, "background", `radial-gradient(120% 62% at 50% 14%, ${rgba(main, dark ? 0.5 : 0.42)} 0%, ${rgba(main, dark ? 0.2 : 0.16)} 42%, ${rgba(main, 0)} 74%)`);
      setSt(o.drawer, "background", mixHex("#FBEDD7", soft, 0.55));
      if (!o.stage) setSt(o.halo, "background", `radial-gradient(circle, ${soft} 0%, ${rgba(soft, 0.85)} 45%, ${rgba(soft, 0)} 72%)`);
      else setSt(o.stage, "background", soft);
      const dIn = o.selAt < 0 || RM() ? 1 : tw(o.selAt, 0.22, t);
      setSt(o.detail, "opacity", dIn.toFixed(3));
    }
    tickStage(o, t);
    // latice u bojama cvijeta
    if (o.petalParts) for (const p of o.petalParts) {
      const u = RM() ? 0.4 : frac(t / 9 + p.ph);
      const x = p.x + 60 * (u - 0.5) + 10 * Math.sin(2 * Math.PI * 2 * u);
      const y = p.y + 120 * (u - 0.5);
      const a = (RM() ? 0.8 : Math.min(1, u / 0.15, (1 - u) / 0.15)) * clamp(kk, 0.2, 1);
      p.g.setAttribute("transform", `translate(${(x - p.size).toFixed(1)} ${(y - p.size).toFixed(1)}) rotate(${(RM() ? 30 : 280 * u).toFixed(1)} ${p.size} ${p.size})`);
      p.g.style.opacity = a.toFixed(3);
    }
    o.pipCtl.tick(t);
    btnFx(o.btn, o.s, t, o.cbar, o.ring);
  }

  /* ---------- Pip na polju: hoda gdje tapneš, kod cvijeta njuši / divi se, tap → giggle … flop ---------- */
  class PipCtl {
    constructor(pip, o, x, y) {
      this.pip = pip; this.o = o; this.x = x; this.y = y; this.walk = null; this.tapN = 0; this.tapT = -9;
      this.nextIdle = o.t0 + 4.4; this.nextSeason = o.t0 + 2.9; this.seasonN = 0; this.idleN = 0; this.flip = false;
      this.place();
    }
    frameInfo() { const v = this.pip.rig.views[this.pip.view]; return { fw: v.frame[0], fh: v.frame[1], ox: v.origin[0], oy: v.origin[1] }; }
    place() {
      const f = this.frameInfo(), s = this.pip.opts.size;
      this.pip.el.style.transform = `translate(${(this.x - (s * f.ox) / f.fw).toFixed(1)}px, ${(this.y - (s * f.oy) / f.fw).toFixed(1)}px)`;
      this.pip.inner.style.transform = this.flip && this.pip.view === "side" ? "scaleX(-1)" : "";
      this.pip.el.style.zIndex = String(Math.round(this.y) + 1);
    }
    busy(t) { const b = this.pip.base; return !!(b && b.once && t < b.t0 + (this.pip.anims[b.id] || { length: 0 }).length); }
    walkTo(x, y, T, then) {
      const z = this.o.zone;
      x = clamp(x, z.x0, z.x1); y = clamp(y, z.y0, z.y1);
      if (RM()) { this.x = x; this.y = y; this.place(); if (then) at(T, then); return; }
      const d = Math.hypot(x - this.x, y - this.y);
      const dur = Math.max(0.3, d / 120);   // ~320 px igre / s
      this.walk = { x0: this.x, y0: this.y, x1: x, y1: y, t0: T, dur, then };
      this.flip = x < this.x;
      this.pip.build("side");
      this.pip.loopId = "hop"; this.pip.base = { id: "hop", t0: T };
    }
    tap(T) {
      if (T - this.tapT > 3) this.tapN = 0;
      this.tapT = T;
      const seq = ["tap_giggle", "tap_hop", "tap_huff", "tap_flop"];
      const id = seq[Math.min(this.tapN, seq.length - 1)];
      this.tapN++;
      if (this.walk) this.stop(T);
      this.pip.play(id, { at: T });
      this.nextIdle = T + 5;
    }
    cheer(T) { if (this.walk) this.stop(T); this.pip.play("binky", { at: T + 0.1 }); at(T + 1.25, (t) => this.pip.play("greet", { at: t })); this.nextIdle = T + 6; }
    stop(T) {
      this.walk = null;
      this.pip.build("front");
      this.pip.loopId = "idle"; this.pip.base = { id: "idle", t0: T };
      this.flip = false;
      this.place();
    }
    tick(t) {
      const w = this.walk;
      if (w) {
        const p = clamp((t - w.t0) / w.dur, 0, 1);
        this.x = lerp(w.x0, w.x1, p); this.y = lerp(w.y0, w.y1, p);
        if (p >= 1) {
          this.stop(w.t0 + w.dur);
          if (w.then) w.then(w.t0 + w.dur);
          this.nextIdle = Math.max(this.nextIdle, t + 3.5);
        }
      } else if (!RM() && this.o.closeAt == null && !this.busy(t)) {
        if (t >= this.nextSeason) {
          const clips = SEASON_CLIPS[this.o.s.id] || [];
          if (clips.length) this.pip.play(clips[this.seasonN++ % clips.length], { at: this.nextSeason });
          this.nextSeason += 13;
          this.nextIdle = Math.max(this.nextIdle, t + 4);
        } else if (t >= this.nextIdle) {
          this.pip.play(IDLES[this.idleN++ % IDLES.length], { at: this.nextIdle });
          this.nextIdle += 5.5;
        }
      }
      this.place();
    }
  }

  /* =====================================================================================
     RADNI STO (samo pregled u pregledniku): coini, ★3 cvijeće, Reduce motion, visina, scenariji
     ===================================================================================== */
  function devPanel() {
    if (MM.rendering) return;
    const p = el("div", "ss-dev", document.body);
    const fps = { n: 0, t: performance.now(), v: 0 };
    p.innerHTML = `<h3>Shop · Seasons — mockup</h3>
      <div>Tap a card to open it, the button to buy. Drag or scroll the list. In the pop-up: tap Pip, the ground, a flower or a chip.</div>
      <div class="grp"><b>Coins</b> <button data-a="c+">+5,000</button><button data-a="c-">−5,000</button><button data-a="c0">6,450</button></div>
      <div class="grp"><b>Free</b> <button data-a="f">Give 45 Crystal Peony</button></div>
      <div class="grp"><b>Screen</b> <a href="?ratio=20x9"><button>1080×2400</button></a><a href="?ratio=16x9"><button>1080×1920</button></a></div>
      <div class="grp"><b>Motion</b> <a href="?rm=0"><button>Full</button></a><a href="?rm=1"><button>Reduce motion</button></a></div>
      <div class="grp"><b>Pop-up</b> ${ALL.map((s) => `<button data-a="o:${s.id}">${s.name.split(" ")[0]}</button>`).join("")}</div>
      <div class="grp"><a href="?state=demo"><button>▶ Demo (18 s)</button></a><a href="?"><button>Reset</button></a></div>
      <div class="grp fps">FPS: <b id="ssfps">–</b></div>`;
    p.addEventListener("click", (e) => {
      const b = e.target.closest("button[data-a]");
      if (!b) return;
      const a = b.dataset.a, T = MM.now();
      if (a === "c+") S.wallet += 5000; else if (a === "c-") S.wallet = Math.max(0, S.wallet - 5000); else if (a === "c0") S.wallet = 6450;
      else if (a === "f") S.star3.crystal_peony = 45;
      else if (a.startsWith("o:")) { if (SH) { SH.el.remove(); SH.pip.destroy(); SH = null; } const s = BY[a.slice(2)]; scrollToIndex(ALL.indexOf(s) - 1, T, 0); openSheet(s, T); }
      ph.setCoins(S.wallet, { pop: true });
      refreshAll(T);
    });
    const out = p.querySelector("#ssfps");
    (function loop() { fps.n++; const n = performance.now(); if (n - fps.t > 500) { fps.v = (fps.n * 1000) / (n - fps.t); fps.n = 0; fps.t = n; out.textContent = fps.v.toFixed(0); } requestAnimationFrame(loop); })();
  }

  /* =====================================================================================
     STANJA (render.py --state …) i DEMO snimak
     ===================================================================================== */
  function preloadAll() { ALL.forEach((s) => s.roster.forEach((f) => [1, 2, 3].forEach((n) => !s.soon && MM.Flower.url(f.id, n)))); }
  function boot(setup) {
    return async () => {
      preloadAll();
      mount();
      devPanel();
      await new Promise((r) => requestAnimationFrame(r));
      setup && setup();
      refreshAll(0);
      if (MM.frozen) {
        // Zamrznut kadar (?t=): odvrti vremensku liniju u koracima od 1/24 s, isto kao video (Pip hoda, lista
        // skrola između događaja) — inače bi svi skriptovani događaji pali u jedan trenutak.
        const T = MM.frozenT;
        for (let tt = 0; tt < T - 1e-6; tt += 1 / 24) { MM.frozenT = tt; MM.tickOnce(); }
        MM.frozenT = T;
        frame(T);
      }
    };
  }
  const idx = (id) => ALL.indexOf(BY[id]);
  const sc = (i) => { L.pos = clamp(i * L.step, 0, L.max); L.anim = null; };

  MM.state("list", boot(() => { if (!MM.frozen) L.nudgeAt = MM.now() + 0.6; L.railUntil = MM.now() + 1.8; }));
  MM.state("list-top", boot(() => { sc(0); L.railUntil = 9; }));
  MM.state("list-mid", boot(() => { sc(3); L.railUntil = 9; }));
  MM.state("list-end", boot(() => { sc(ALL.length - 3); L.railUntil = 9; }));
  MM.state("list-short", boot(() => { S.wallet = 6450; sc(4); }));
  MM.state("list-need", boot(() => { S.wallet = 6450; sc(4); at(0.3, (t) => onButton(BY.coral_tide, t, "card")); }));
  MM.state("list-confirm", boot(() => { sc(4); at(0.3, (t) => onButton(BY.coral_tide, t, "card")); }));
  MM.state("list-bought", boot(() => { sc(4); at(0.1, (t) => onButton(BY.coral_tide, t, "card")); at(0.5, (t) => onButton(BY.coral_tide, t, "card")); }));
  MM.state("list-free-ready", boot(() => { S.star3.crystal_peony = 45; sc(0); }));

  // pop-up: ?ss=<sezona>&fl=<cvijet>&scn=open|confirm|bought|short|pip|ready
  MM.state("sheet", boot(() => {
    const s = BY[MM.param("ss", "coral_tide")] || BY.coral_tide;
    const scn = MM.param("scn", "");
    if (scn === "short") S.wallet = 6450;
    if (scn === "ready") S.star3.crystal_peony = 45;
    sc(clamp(idx(s.id) - 1, 0, ALL.length - 3));
    const fl = MM.param("fl", "");
    at(0, (t) => openSheet(s, t, { flower: fl && !fl.startsWith("walk") ? fl : null }));
    if (scn === "confirm") at(2.0, (t) => onButton(s, t, "sheet"));
    if (scn === "bought") { at(1.6, (t) => onButton(s, t, "sheet")); at(2.0, (t) => onButton(s, t, "sheet")); }
    if (scn === "short") at(2.2, (t) => onButton(s, t, "sheet"));
    if (scn === "pip") at(2.0, (t) => selectFlower(MM.param("pf", s.roster[0].id), t, { walk: true }));
    if (scn === "tap") at(2.4, (t) => SH.pipCtl.tap(t));
    if (scn === "tier") at(2.5, (t) => { tapFx(t, SH.tierBtns[1]); SH.stAuto = null; setStageTier(SH, 2, t, true); });
  }));

  // Tura za video (14 s): lista polako prođe kroz svih 9 sezona — animacije svake kartice.
  MM.state("tour", boot(() => {
    sc(0); L.railUntil = 99;
    for (let k = 1; k <= ALL.length - 3; k++) at(1.6 + (k - 1) * 2.0, (t) => { scrollToIndex(k, t, 0.6); L.railUntil = 99; });
  }));

  // Demo za video (18 s): lista → skrol → tap na Coral Tide → polje raste, Pip → cvijeće (pozadina prati boju)
  // → kupovina u dva tapa → proslava → zatvori → druga sezona nema dovoljno coina.
  MM.state("demo", boot(() => {
    sc(0); L.nudgeAt = 0.5; L.railUntil = 2.2;
    const C = BY.coral_tide;
    const chip = (fid) => SH && SH.chips.querySelector(`[data-fid="${fid}"]`);
    at(1.7, (t) => scrollToIndex(3, t, 0.5));
    at(3.1, (t) => { tapFx(t, cardOf(C).el, -40, -20); openSheet(C, t); });
    at(5.5, (t) => { tapFx(t, SH.pip.el, 0, 10); SH.pipCtl.tap(t); });
    at(6.7, (t) => { tapFx(t, chip("sea_thrift")); selectFlower("sea_thrift", t, { walk: true }); });
    at(8.2, (t) => { tapFx(t, SH.tierBtns[0]); SH.stAuto = null; setStageTier(SH, 1, t, true); });
    at(9.0, (t) => { tapFx(t, chip("pearl_waterlily")); selectFlower("pearl_waterlily", t, { walk: true }); });
    at(10.9, (t) => { tapFx(t, SH.btn); onButton(C, t, "sheet"); });
    at(11.8, (t) => { tapFx(t, SH.btn); onButton(C, t, "sheet"); });
    at(14.2, (t) => { tapFx(t, SH.el.querySelector(".ss-close")); closeSheet(t); });
    at(14.9, (t) => scrollToIndex(4, t, 0.45));
    at(16.1, (t) => { tapFx(t, cardOf(BY.starfall_glade).btn); onButton(BY.starfall_glade, t, "card"); });
  }));

  // FPS benchmark (tools/bench.py): žive scene koje se ponavljaju ~60 s (bez ?t=, bez zamrzavanja).
  const REP = 60;
  MM.state("bench-list-mid", boot(() => { sc(3); }));                  // Amber (lišće), Moonlit (mijene), Coral (talasi)
  MM.state("bench-list-end", boot(() => { sc(ALL.length - 3); }));     // Starfall (padalice), Ember (žar), Rainpetal (kiša)
  MM.state("bench-scroll", boot(() => {                                // skrol kroz svih 9 kartica, tamo-amo
    sc(0);
    const path = [1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1, 0];
    for (let k = 0; k < REP; k++) at(0.3 + k, (t) => scrollToIndex(path[k % path.length], t, 0.9));
  }));
  MM.state("bench-sheet", boot(() => {                                 // pop-up Coral Tide: otvori / zatvori u krug (2,4 s)
    sc(4);
    for (let k = 0; k < REP / 2.4; k++) {
      at(0.3 + k * 2.4, (t) => openSheet(BY.coral_tide, t));
      at(0.3 + k * 2.4 + 1.7, (t) => closeSheet(t));
    }
  }));
  MM.state("bench-meadow", boot(() => {                                // livada: Pip hoda svakih 1,6 s
    sc(4); at(0.1, (t) => openSheet(BY.coral_tide, t));
    const pts = [[80, 0.5], [320, 0.62], [200, 0.45], [120, 0.7], [300, 0.48], [220, 0.66]];
    for (let k = 0; k < REP / 1.6; k++) at(2.2 + k * 1.6, (t) => { const [x, fy] = pts[k % pts.length]; if (SH) SH.pipCtl.walkTo(x, SH.fieldH * fy, t); });
  }));
  MM.state("bench-tier", boot(() => {                                  // bina: novi cvijet svakih 1,5 s (T1 → T3 + pretapanje)
    sc(4); at(0.1, (t) => openSheet(BY.coral_tide, t));
    const ids = BY.coral_tide.roster.map((f) => f.id);
    for (let k = 0; k < REP / 1.5; k++) at(2.2 + k * 1.5, (t) => selectFlower(ids[k % ids.length], t));
  }));

  // za bench/dokumentaciju: šta se kreće na ekranu
  window.__ssBudget = () => ({
    cards: cards.map((c) => ({ id: c.s.id, items: c.items, trimmed: c.trimmed, cut: c.cut, focus: c.isF, vis: !!c.vis })),
    sheet: SH ? { amb: SH.amb ? SH.amb.parts.length : 0, petals: SH.petalN || 0, full: !!SH.full, buildMs: SH.buildMs, nodes: SH.el.querySelectorAll('*').length } : null,
  });
  MM.boot("list");
})();
