/* Merge Meadow · Shop › Seasons — mockup (prijedlog redizajna, bez koda u game/).
 *
 * Sve što se kreće je funkcija vremena MM.now() (kit.js): ?t= zamrzne tačan kadar, render.py --seq
 * snima video kadar po kadar. Akcije (tap, kupovina, otvaranje) primaju vrijeme T i idu kroz red
 * događaja `at(T, fn)` — isti kod radi uživo (miš/prst) i u skriptovanom demo snimku.
 *
 * Podaci: SS_DATA (data.js: seasons.json + seasons_kit.json + boje cvijeća), SS_ART (art_data.js:
 * kartice sezona iz ui-art), SK (vendor/kit_render.js: renderer recepata polja), MM (UI kit v1.1).
 *
 * Igra je uzor (faza 2): što igra već ima radi kao u igri — trajanje, kriva, skala, zvuk i Reduce
 * motion iz MM.motion (UiMotion) i MM.motion.T (tokeni s fajl:linijom), zvuk kroz Sfx.play (audio.js,
 * pravila AudioManagera). Lista = TouchScroller, kupovina = ShopBuyButton, pop-up = Home kartica → polje.
 */
(function () {
  "use strict";
  const MM = window.MM, D = window.SS_DATA, ART = window.SS_ART || {}, SK = window.SK;
  Object.assign(SK.SHAPES, D.shapes);

  const G = 1080 / 405;                       // css px → px igre
  const GPX = 1 / G;                          // px igre → css px
  const RM = () => MM.reduceMotion;
  const MOT = MM.motion, TOK = MM.motion.T;   // UiMotion + tokeni igre (kit motion.js)
  // Varijante za poređenje (default = kao igra): lijepljenje liste, ambijent liste, paralaksa kartica
  const P_SNAP = MM.param("snap") === "1", P_AMB = MM.param("amb") === "1", P_PAR = MM.param("parallax") === "1";

  /* ---------- zvuk: Sfx.play iz kita v1.2 (pravila AudioManagera; novi zvukovi redizajna iz kataloga);
     render ga samo bilježi ---------- */
  const sfx = (id, at, o) => (window.Sfx && id ? window.Sfx.play(id, Object.assign({ at }, o || {})) : false);
  // season_field.gd:87 PIP_TAP_SFX — tap na Pipa (uz zvučne događaje samog klipa)
  const PIP_TAP_SFX = { tap_giggle: "pip_pop", tap_hop: "pip_pop", tap_huff: "pip_thump", tap_flop: "pip_bonk" };
  const ALL = D.seasons.concat(D.soon);        // fiksni redoslijed kao Home i Journal (katalog), „Coming soon" na kraju
  const BY = Object.fromEntries(ALL.map((s) => [s.id, s]));
  const DARK = { lantern_meadow: 1, moonlit_warren: 1, starfall_glade: 1, ember_fen: 1 };
  const RNAME = ["", "Common", "Rare", "Epic"];
  const RDEEP = ["", "#3F86D1", "#8A56D6", "#E0A21C"];
  const RBG = ["", "#B8D4F0", "#DCC2FB", "#FFDB80"];
  const REDGE = ["", "#7FA8D4", "#A983D8", "#D9A73A"];
  const PAGE_BG = "#FBEDD7";                   // stranica Shopa je mirna (igra ne mijenja boju po sezoni)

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
    confirm: null, confirmAt: 0,
    buying: null, buyingAt: 0,   // „✓ Yours" + prsten 0,6 s poslije kupovine (UiCoinPrice.T_BUYING)
  };
  const star3Of = (s) => { const p = BY[s.prev_free]; return p ? p.roster.find((r) => r.rarity === 3) : null; };
  const star3Have = (s) => { const f = star3Of(s); return f ? S.star3[f.id] || 0 : 0; };
  const price = (s) => (s.kind === "paid" ? s.coin_price : s.coins_cost);

  function stateOf(s) {
    if (s.soon) return "soon";
    if (S.owned[s.id]) return S.buying === s.id ? "buying" : S.active === s.id ? "active" : "owned";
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
  let ph, phoneEl, layer, shopEl, listEl, trackEl;
  const cards = [];
  const L = { pos: 0, anim: null, fling: null, drag: null, step: 0, max: 0, PT: 16, PB: 12, GAP: 9, cardH: 0, listH: 0 };

  function mount() {
    ph = MM.phone.mount({ tab: "shop", coins: S.wallet, seeds: S.seeds, flowers: S.flowers, badges: {} });
    phoneEl = ph.phone;
    layer = ph.layer;
    const shop = (shopEl = el("div", "ss-shop", ph.page));
    const awn = el("div", "ss-awning", shop);
    buildTabs(awn);
    listEl = el("div", "ss-list", shop);
    listEl.style.background = PAGE_BG;
    trackEl = el("div", "ss-track", listEl);   // igra nema traku skrola (TouchScroller) — nema je ni ovdje
    layout();
    ALL.forEach((s, i) => cards.push(makeCard(s, i)));
    trackEl.style.height = L.PT + ALL.length * (L.cardH + L.GAP) - L.GAP + L.PB + "px";
    bindList();
    buildTabPages(shop);
    MM.onFrame(frame);
  }

  /* ---------- Tabovi Shopa (shop_tab_bar.gd, shop_screen.gd:340) ----------
     Bijeli slotovi i jedan breskvin palac koji klizi T_TAB 0,2 s CUBIC OUT. Tap: ui_tab na dodir, i na aktivnom
     tabu (ShopTab.tap_sfx); labela se skupi na 0,97 dok je prst na njoj (shop_tab_bar.gd:146).
     Sadržaj: staro alpha → 0, novo alpha 0 → 1 i x ±48 px igre → 0, CUBIC OUT 0,2 s (kit MM.anim.tabSwitch;
     uz RM bez pomaka). Potvrda kupovine se gasi (_cancel_confirm). Looks i Boosters su svoji mockupi:
     njihov tab ovdje pokaže samo napomenu, kao tab Seasons u mockupu Boosters. */
  const TABS = [["seasons", "Seasons"], ["looks", "Looks"], ["boosters", "Boosters"]];
  const TAB = { id: "seasons", pages: {}, awn: null, row: null, tw: null, pos: 0 };
  const tabIdx = (id) => TABS.findIndex((x) => x[0] === id);
  function setThumb(v) { TAB.pos = v; TAB.awn.style.setProperty("--pos", v.toFixed(4)); }
  function buildTabs(awn) {
    TAB.awn = awn;
    awn.style.setProperty("--n", TABS.length);   // Support (4. tab) samo ako vlasnik usvoji Boosters pitanje 3
    const slots = el("div", "ss-tabs", awn);
    TABS.forEach(() => el("span", "ss-tab", slots));
    el("i", "ss-thumb", awn);
    TAB.row = el("div", "ss-tabs ss-tabrow", awn);
    TABS.forEach(([id, label]) => {
      const b = el("button", "ss-tablbl" + (id === TAB.id ? " is-active" : ""), TAB.row, label);
      b.dataset.tab = id;
      pressOnPointer(b, true);
      soundOnPress(b, () => "ui_tab");
      b.addEventListener("click", () => tabTap(id, MM.now(), takePre(b)));
    });
    setThumb(tabIdx(TAB.id));
  }
  function buildTabPages(shop) {
    TAB.pages.seasons = listEl;
    ["looks", "boosters"].forEach((id) => {
      const p = el("div", "ss-tabpage", shop);
      p.style.background = PAGE_BG;
      const label = TABS[tabIdx(id)][1];
      el("div", "ss-tabnote", p, `<span class="i">i</span><span>The ${label} tab is in its own mockup (mock-shop-${id}).</span>`);
      TAB.pages[id] = p;
    });
  }
  // „inherit": stranica prati Shop (pop-up preko cijelog ekrana sakrije Shop), CSS je inače drži skrivenom
  function showPage(p, on) { p.style.visibility = on ? "inherit" : "hidden"; }
  function tabTap(id, T, q) {
    if (!q) sfx("ui_tab", T);
    if (id === TAB.id) return;
    const old = TAB.id, dir = tabIdx(id) > tabIdx(old) ? 1 : -1;
    TAB.id = id;
    TAB.row.querySelectorAll("button").forEach((b) => b.classList.toggle("is-active", b.dataset.tab === id));
    if (TAB.tw) TAB.tw.kill();
    TAB.tw = MM.tween({ at: T }).prop(null, setThumb, TAB.pos, tabIdx(id), TOK.tab.sec, "CUBIC", "OUT");
    const pIn = TAB.pages[id], pOut = TAB.pages[old];
    Object.keys(TAB.pages).forEach((k) => { if (k !== id && k !== old) showPage(TAB.pages[k], false); });
    showPage(pIn, true);
    MM.anim.tabSwitch(pOut, pIn, dir, { at: T });
    at(T + TOK.tab.sec, () => { if (TAB.id !== old) showPage(pOut, false); });
    if (S.confirm) { S.confirm = null; refreshAll(T); }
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
    // paralaksa (samo varijanta ?parallax=1; igra ima mirnu panoramu): piši samo kad se pomak promijeni
    const po = rm || !P_PAR ? 0 : Math.round(off * 2000) / 2000;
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
      case "owned": case "buying": return flowers;
      case "active": return `<div class="row"><img src="${ICON("tab_home")}"><b>On your Home now</b></div>`;
      case "confirm": return `<div class="row"><b>Tap again to buy</b></div><div class="sub">One-time · yours to keep</div>`;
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
      case "buying": return ["buying", `<img src="${ICON("check_ink")}">Yours<span class="ring"></span>`];   // UiCoinPrice BUYING
      case "owned": case "active": return ["play", `<img src="${ICON("tab_home")}">Open on Home`];
      case "ready": return ["unlock", "Unlock"];
      case "progress": return ["locked", `<img src="${ICON("icon_lock_ink")}">Unlock`];
      case "soon": return big ? ["locked", "Coming soon"] : [null, ""];
      case "chain": return big ? ["locked", `<img src="${ICON("icon_lock_ink")}">Locked`] : [null, ""];
    }
    return [null, ""];
  }

  /** Promjena stanja dugmeta = pop 1 → 1,06 → 1 (shop_buy_button.gd:195, BACK OUT 0,088 + 0,132;
   *  RM: peak 1). Kraj „✓ Yours" (0,6 s) prelazi u Play bez popa, kao igra (_buying = false). */
  function setBtn(b, bk, bh, T, pop) {
    const prev = b.dataset.k;
    if (prev === (bk || "") && b.__html === bh) return false;
    b.dataset.k = bk || "";
    if (b.__html !== bh) { b.innerHTML = bh; b.__html = bh; }
    b.__w = b.__h = null;                        // mjera se uzme kad zatreba (traka, prsten)
    if (pop !== false && T != null && prev != null && prev !== (bk || "") && bk) MM.anim.pop(b, { at: T });
    return true;
  }
  const btnW = (b) => (b.__w == null ? (b.__w = b.offsetWidth) : b.__w);
  const btnH = (b) => (b.__h == null ? (b.__h = b.offsetHeight) : b.__h);

  function updateCard(c, T, pop) {
    const s = c.s, st = stateOf(s);
    c.st = st;
    const [ck, ch] = chipFor(s, st);
    c.chip.dataset.k = ck;
    c.chip.innerHTML = ch;
    c.chip.style.display = ck ? "" : "none";
    c.info.innerHTML = infoFor(s, st);
    const [bk, bh] = btnHtml(s, st, false);
    c.btn.style.display = bk ? "" : "none";
    setBtn(c.btn, bk, bh, T, pop);
    c.el.classList.toggle("is-active", st === "active");
    // zaključan lanac: scena malo prigušena (bez velikog vela — da i dalje „maže oči")
    const dim = st === "chain" ? "rgba(42,34,51,.30)" : st === "soon" ? "rgba(42,34,51,.18)" : "";
    c.veil.style.background = [c.veilTop, dim && `linear-gradient(${dim}, ${dim})`].filter(Boolean).join(", ");
    c.cbar = c.btn.querySelector(".cbar");
    c.ring = c.btn.querySelector(".ring");
  }
  function refreshAll(T, pop) { cards.forEach((c) => updateCard(c, T, pop)); if (SH) updateSheetBuy(T, pop); }

  function tickCard(c, t, off) {
    tickCardArt(c, t, off);
    btnFx(c.btn, c.s, t, c.cbar, c.ring);
  }

  /** Dugme kao UiCoinPrice: ravna stanja leže 8 px igre niže (bez sjene); traka potvrde 1 → 0 za 3 s
   *  (od h/2, 8 px visoka, 12 px od dna); prsten kupovine r = h·(0,3 → 1,6), 12 px, #FFF5D1, CUBIC OUT 0,42 s.
   *  Drhtaj i pop vodi MM.anim (motion.js), pa ovdje nisu. */
  const ringEase = MM.ease("CUBIC", "OUT");
  function btnFx(btn, s, t, cbar, ring) {
    const st = btn.dataset.k;
    setSt(btn, "transform", st === "short" || st === "locked" || st === "buying" ? "translateY(3px)" : "");
    if (cbar && S.confirm === s.id) {
      const k = 1 - clamp((t - S.confirmAt) / TOK.confirm.sec, 0, 1), h = btnH(btn);
      setSt(cbar, "left", (h / 2 - 2.5).toFixed(1) + "px");
      setSt(cbar, "width", ((btnW(btn) - h) * k).toFixed(1) + "px");
    }
    if (ring) {
      // fx() = false pod Reduce motion → bez prstena (kit po UiMotion; igra ga tu ne gasi — vidi pokret-i-zvuk § 3)
      const u = clamp((t - S.buyingAt) / TOK.ring.sec, 0, 1);
      const on = S.buying === s.id && MOT.fx() && t >= S.buyingAt && u < 1;
      const d = on ? 2 * btnH(btn) * lerp(TOK.ring.from, TOK.ring.to, ringEase(u)) : 0;
      setSt(ring, "cssText", on ? `display:block;width:${d.toFixed(1)}px;height:${d.toFixed(1)}px;margin:${(-d / 2).toFixed(1)}px 0 0 ${(-d / 2).toFixed(1)}px;opacity:${(1 - u).toFixed(3)}` : "display:none");
    }
  }

  /* =====================================================================================
     LISTA = TouchScroller igre (touch_scroller.gd): pomak > 12 px igre i pretežno vertikalan → skrol,
     prst 1:1, bez gume (ScrollContainer stegne na rub); puštanje → inercija v·e^(−4,5 t), bez lijepljenja,
     staje ispod 30 px/s; prst stajao > 0,08 s → bez inercije; dodir zaustavlja inerciju; dugme okida
     na puštanje, a kad gesta postane skrol dobije cancel_press. Igra nema traku skrola.
     ?snap=1 = stari prijedlog (lijepljenje po kartici 0,36 s, guma 35 %), samo za poređenje.
     ===================================================================================== */
  const TS = { slop: 12 * GPX, dom: 1.2, min: 240 * GPX, max: 6000 * GPX, k: 4.5, stop: 30 * GPX, rest: 0.08, lerp: 0.6 };
  /** Inercija kao funkcija vremena (isti kadar uživo i u renderu): p0 + v0/k·(1 − e^(−k·t)). */
  function startFling(p0, v0, T) {
    v0 = clamp(v0, -TS.max, TS.max);
    let dur = Math.log(Math.abs(v0) / TS.stop) / TS.k;
    const bound = v0 > 0 ? L.max : 0;
    const reach = p0 + (v0 / TS.k) * (1 - Math.exp(-TS.k * dur));
    if ((v0 > 0 && reach > bound) || (v0 < 0 && reach < bound)) {   // kraj liste: inercija staje na rubu
      const x = 1 - ((bound - p0) * TS.k) / v0;
      dur = x > 0 ? -Math.log(x) / TS.k : 0;
    }
    L.anim = null;
    L.fling = { p0, v0, t0: T, dur: Math.max(0, dur) };
    L.lastFling = L.fling;                     // za testove
  }
  function listPos(t) {
    let p = L.pos;
    if (L.fling) {
      const f = L.fling, dt = clamp(t - f.t0, 0, f.dur);
      p = clamp(f.p0 + (f.v0 / TS.k) * (1 - Math.exp(-TS.k * dt)), 0, L.max);
      if (t >= f.t0 + f.dur && !MM.frozen) { L.pos = p; L.fling = null; }
    } else if (L.anim) {
      const a = L.anim, k = tw(a.t0, a.dur, t, a.lin ? (q) => q : easeOut);
      p = lerp(a.from, a.to, k);
      if (k >= 1 && !MM.frozen) { L.pos = a.to; L.anim = null; }
    }
    return p;
  }
  /** Lijepljenje po kartici — samo varijanta ?snap=1 (i dev panel / skok bez animacije). */
  function scrollToIndex(i, T, dur = 0.36) {
    const to = clamp(i * L.step, 0, L.max);
    if (RM()) dur = 0;
    L.fling = null;
    L.anim = dur ? { from: listPos(T), to, t0: T, dur } : null;
    L.pos = to;
  }
  /** Skriptovan potez prstom (demo, tura, bench): prst povuče dio puta 1:1, pa pusti — ostatak je prava
   *  inercija TouchScrollera koja stane tačno na cilju (v0 = d·k + 30 px/s; v0 ≤ 6000 px/s igre). */
  function swipeTo(target, T) {
    target = clamp(target, 0, L.max);
    if (P_SNAP) return scrollToIndex(Math.round(target / L.step), T);
    const p0 = listPos(T), D = target - p0;
    if (Math.abs(D) < 1) return;
    const fl = Math.sign(D) * Math.min(Math.abs(D), ((TS.max - TS.stop) / TS.k) * 0.92);
    const drag = D - fl, dragSec = drag ? clamp(Math.abs(drag) / 900, 0.12, 0.3) : 0;
    L.fling = null;
    L.pos = p0 + drag;
    L.anim = dragSec ? { from: p0, to: p0 + drag, t0: T, dur: dragSec, lin: true } : null;
    const go = (t) => startFling(p0 + drag, Math.sign(fl) * (Math.abs(fl) * TS.k + TS.stop), t);
    if (dragSec) at(T + dragSec, go); else go(T);
  }

  /** Pritisak dugmeta (hub_pressable / shop_buy_button): lice 4 px igre dolje odmah; skrol ga otkaže. */
  const pressable = (b) => !!b && b.style.display !== "none" && !["locked", "buying", ""].includes(b.dataset.k || "");
  function press(b, on) { if (b) b.classList.toggle("is-pressed", !!on); }

  function bindList() {
    if (MM.rendering) return;
    listEl.addEventListener("pointerdown", (e) => {
      try { listEl.setPointerCapture(e.pointerId); } catch (_) { /* sintetički događaj (test) */ }
      const T = MM.now();
      const p = listPos(T);
      L.fling = null; L.anim = null; L.pos = p;          // dodir zaustavlja inerciju prošle geste
      const b = e.target.closest ? e.target.closest(".ss-btn") : null;
      L.drag = { x0: e.clientX, y0: e.clientY, p0: p, scrolling: false, active: true, x: e.clientX, y: e.clientY,
                 btn: pressable(b) ? b : null, vel: 0, lastY: e.clientY, lastTs: e.timeStamp };
      press(L.drag.btn, true);
    });
    listEl.addEventListener("pointermove", (e) => {
      const d = L.drag;
      if (!d || !d.active) return;
      const f = fitScale(), dx = (e.clientX - d.x0) / f, dy = (e.clientY - d.y0) / f;
      if (P_SNAP) {   // stari prijedlog: prag 6 px, guma 35 %
        if (!d.scrolling && Math.abs(dy) > 6) { d.scrolling = true; press(d.btn, false); }
        if (!d.scrolling) return;
        let p = d.p0 - dy;
        if (p < 0) p *= 0.35; else if (p > L.max) p = L.max + (p - L.max) * 0.35;
        L.pos = p;
      } else {
        if (!d.scrolling) {
          if (Math.abs(dy) <= TS.slop) { if (Math.abs(dx) > TS.slop * 2) { d.active = false; press(d.btn, false); } return; }
          if (Math.abs(dy) < Math.abs(dx) * TS.dom) { d.active = false; press(d.btn, false); return; }
          d.scrolling = true;
          press(d.btn, false);                             // cancel_press: dugme pod prstom ne klikne
        }
        L.pos = clamp(d.p0 - dy, 0, L.max);
      }
      // brzina po vremenu samog događaja (e.timeStamp), ne po trenutku obrade — pomak stigne i sa zakašnjenjem
      const now = e.timeStamp, dt = (now - d.lastTs) / 1000;
      if (dt > 0.0005) { d.vel = lerp(d.vel, ((e.clientY - d.lastY) / f) / dt, TS.lerp); d.lastY = e.clientY; d.lastTs = now; }
    });
    const up = (e) => {
      const d = L.drag;
      L.drag = null;
      if (!d) return;
      press(d.btn, false);
      if (!d.active) return;
      const T = MM.now();
      if (!d.scrolling) { tapAt(d.x, d.y, T); return; }   // dugme u skrol listi okida na PUŠTANJE
      if (P_SNAP) {
        const idx = Math.round((L.pos + clamp(-d.vel, -1500, 1500) * 0.12) / L.step), cur = Math.round(d.p0 / L.step);
        const to = clamp(idx, cur - 1, cur + 1);
        if (to !== cur) sfx("ui_swipe", T);
        scrollToIndex(to, T);
        return;
      }
      L.lastUp = { vel: Math.round(d.vel), rest: Math.round(e.timeStamp - d.lastTs) };   // za testove
      if ((e.timeStamp - d.lastTs) / 1000 > TS.rest) return;   // prst je stajao > 0,08 s → bez inercije
      if (Math.abs(d.vel) >= TS.min) startFling(L.pos, -d.vel, T);
    };
    listEl.addEventListener("pointerup", up);
    addEventListener("keydown", (e) => { if (e.key === "Escape" && SH) closeSheet(MM.now()); });
    // miš na kompjuteru: povlačenje slike bi pokrenulo „drag & drop" pregledača (pointercancel) — telefon to nema
    addEventListener("dragstart", (e) => e.preventDefault());
    listEl.addEventListener("pointercancel", () => { const d = L.drag; L.drag = null; if (d) press(d.btn, false); if (P_SNAP) scrollToIndex(Math.round(L.pos / L.step), MM.now()); });
    // točkić (samo pregled na kompjuteru): ScrollContainer pomjeri listu, bez inercije i lijepljenja
    listEl.addEventListener("wheel", (e) => {
      e.preventDefault();
      const T = MM.now();
      if (P_SNAP) {
        if (L.anim && T < L.anim.t0 + L.anim.dur * 0.6) return;
        scrollToIndex(Math.round(L.pos / L.step) + (e.deltaY > 0 ? 1 : -1), T);
        return;
      }
      const p = listPos(T);
      L.fling = null; L.anim = null;
      L.pos = clamp(p + Math.sign(e.deltaY) * L.listH / 8, 0, L.max);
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
    tickSheet(t);
    tickFloaters(t);
    tickAmbLoop(t);
  }
  /** Piši stil samo kad se vrijednost promijeni (bez nepotrebnog stila/bojenja u petlji). */
  function setSt(node, k, v) { const c = node.__st || (node.__st = {}); if (c[k] !== v) { c[k] = v; node.style[k] = v; } }
  function setAt(node, k, v) { const c = node.__at || (node.__at = {}); if (c[k] !== v) { c[k] = v; node.setAttribute(k, v); } }

  /* ---------- ?amb=1: tihi ambijent liste (amb_shop_seasons) — igra ga nema, pa je po defaultu ugašen ----------
     Kit Sfx.ambient: petlja na Music busu, fade 0,5 s, tek poslije prvog dodira; render je bilježi (loop/stop_ms).
     Staje kad pop-up prekrije listu, vrati se kad se zatvori. */
  function tickAmbLoop(t) {
    if (!P_AMB || !window.Sfx || !Sfx.ambient) return;
    const want = !L.covered && TAB.id === "seasons", on = Sfx.ambientOn("amb_shop_seasons");
    if (want && !on) Sfx.ambient("amb_shop_seasons", { at: t });
    else if (!want && on) Sfx.ambientStop("amb_shop_seasons", { at: t });
  }

  /* =====================================================================================
     KUPOVINA (kartica i pop-up dijele isti tok — kao danas: dva tapa, „Need N more coins")
     ===================================================================================== */
  function onButton(s, T, src, q) {
    const st = stateOf(s);
    if (st === "buy" || st === "ready") {
      // 1. tap: ui_tap (u listi na puštanje, u pop-upu na dodir — q) → potvrda; traka 3 s; bez drugog tapa tiho nazad s popom
      if (!q) sfx("ui_tap", T);
      S.confirm = s.id; S.confirmAt = T;
      at(T + TOK.confirm.sec, (t) => { if (S.confirm === s.id && S.confirmAt === T) { S.confirm = null; refreshAll(t); } });
    } else if (st === "confirm") {
      // 2. tap je tih — zvuk daje kupovina (shop_buy_button.gd _tap_sound)
      S.confirm = null;
      complete(s, T, src);
      return;
    } else if (st === "short") {
      // coins.short: drhtaj + ui_denied (shop_buy_button.gd:147, 169), coin čip pulsira, oblačić 1,6 s
      S.confirm = null;
      MM.anim.shake(btnOf(s, src), { at: T });
      sfx("ui_denied", T);
      pulseCoins(src, T);
      bubble(s, T, src, `Need ${fmt(price(s) - S.wallet)} more coins`);
    } else if (st === "progress") {
      // besplatna, uslovi nisu ispunjeni: isti odgovor kao „fali" (season_stage.gd:1122 ui_denied)
      S.confirm = null;
      MM.anim.shake(btnOf(s, src), { at: T });
      sfx("ui_denied", T);
      const f = star3Of(s), need = s.t3_required - star3Have(s);
      if (S.wallet < s.coins_cost) pulseCoins(src, T);
      bubble(s, T, src, need > 0 ? `Grow ${need} more ${f.name}` : `Need ${fmt(s.coins_cost - S.wallet)} more coins`);
    } else if (st === "owned" || st === "active") {
      // Play: ui_play (shop_buy_button.gd _tap_sound); igra prelazi na Home — mockup nema Home, pa tihi
      // Shop toast (shop_screen.gd _Toast: 0,2 / 1,6 / 0,25, samo alpha) kaže kuda ide
      if (!q) sfx("ui_play", T);
      S.active = s.id;
      toast(T, `Opening ${s.name} on Home`);
      if (SH) closeSheet(T, "play");
    }
    refreshAll(T);
  }
  const btnOf = (s, src) => (src === "sheet" && SH ? SH.btn : cardOf(s).btn);

  /** Kupljeno (shop_screen.gd:550): coins_spend (+ vibra 25 ms) ili unlock za besplatnu (season_stage.gd:1077,
   *  vibra 40 ms); dugme „✓ Yours" + prsten 0,6 s, pa Play; „−N" pada ispod coin čipa; broj u čipu skače.
   *  Bez praska, toasta i popa čipa — igra ih nema. */
  function complete(s, T, src) {
    const cost = price(s);
    S.wallet -= cost;
    if (s.kind === "free") { const f = star3Of(s); S.star3[f.id] -= s.t3_required; S.active = s.id; }
    S.owned[s.id] = 1;
    S.buying = s.id; S.buyingAt = T;
    sfx(s.kind === "free" ? "unlock" : "coins_spend", T);
    ph.setCoins(S.wallet);                                        // potrošnja: broj skače (bez popa)
    if (SH && SH.coinsB) SH.coinsB.textContent = fmt(S.wallet);
    const chip = src === "sheet" && SH ? SH.coinsEl : ph.coinChip;
    MM.ui.spendPop({ phone: ph.phone, layer, coinChip: chip }, fmt(cost), { at: T });
    if (s.kind === "free") toast(T, `${s.name} unlocked`);      // Home: tihi toast „Unlocked" (besplatno)
    if (SH && SH.s === s) SH.pipCtl.cheer(T);
    at(T + TOK.buying.sec, (t) => { if (S.buying === s.id) { S.buying = null; refreshAll(t, false); } });
    refreshAll(T);
  }
  const cardOf = (s) => cards.find((c) => c.s === s);

  /** Coin čip pulsira kad fali coina (meta_hub_controller.gd:870): 1 → 1,06 BACK OUT 0,12, → 1 0,18;
   *  prsten 6 px igre #FFD56B 0,3 s. U pop-upu pulsira coin pilula pop-upa (header je ispod). */
  function pulseCoins(src, T) {
    if (!(src === "sheet" && SH)) { ph.coinChip.pulse({ at: T }); return; }
    const P = TOK.chipPulse, c = SH.coinsEl, pk = MOT.peak(P.peak);
    MM.tween({ at: T }).prop(c, "scale", 1, pk, P.up, MOT.trans("BACK"), "OUT").prop(c, "scale", pk, 1, P.down);
    const ring = el("i", "mm-chip-ring", c);
    ring.style.borderRadius = "14px";
    MM.tween({ at: T }).prop(ring, "opacity", 1, 0, P.ring).callback(() => { if (!MM.frozen) ring.remove(); });
  }

  /* ---------- plutajuće: oblačić „Need N more", toast, oznaka dodira ---------- */
  const floaters = [];
  /** NeedCoinsBubble (need_coins_bubble.gd): pilula 64 px igre, #FFE8B8, rub 3, sjena 0 4, tekst 34/900;
   *  6 px iznad dugmeta, desno poravnata s dugmetom, rep na sredini dugmeta, 24 px od ruba ekrana;
   *  ulaz 0,9 → 1 BACK OUT 0,15 s (pivot = vrh repa; RM: od 1, CUBIC); živi 1,6 s, nestane odmah. Jedan po ekranu. */
  function bubble(s, T, src, text) {
    floaters.filter((f) => f.kind === "bubble").forEach((f) => (f.dead = true));
    const r = rel(btnOf(s, src));
    const node = el("div", "ss-need", layer);
    el("span", "", node, text);
    const tail = el("i", "ss-need-tail", node);
    el("i", "", tail);
    const w = node.offsetWidth, body = 64 * GPX, tailH = 14 * GPX;
    const x = clamp(r.x + r.w - w, 24 * GPX, Math.max(24 * GPX, 405 - 24 * GPX - w));
    const y = r.y - 6 * GPX - body - tailH;
    const tx = clamp(r.x + r.w / 2 - x, 12, w - 12);
    node.style.left = x.toFixed(1) + "px"; node.style.top = y.toFixed(1) + "px";
    tail.style.left = (tx - 14 * GPX).toFixed(1) + "px";
    node.style.transformOrigin = `${tx.toFixed(1)}px ${(body + tailH).toFixed(1)}px`;
    MM.tween({ at: T }).prop(node, "scale", MOT.from_scale(TOK.need.from), 1, TOK.need.in, MOT.trans("BACK"), "OUT");
    floaters.push({ kind: "bubble", node, t0: T, dur: TOK.need.life });
  }
  /** Shop toast (shop_screen.gd _Toast): tih, samo alpha 0,2 / 1,6 / 0,25 — kit ui.toast({shop: true}).
   *  Igra ima jedan čvor: nova poruka odmah zamijeni staru i kreće od alpha 0 (show_text), ne slažu se. */
  let lastToast = null;
  function toast(T, text) {
    if (lastToast) lastToast.remove();
    const t = (lastToast = MM.ui.toast(ph, text, { shop: true, at: T }));
    if (t && t.prepend) { const d = el("span", "ss-tdisc"); d.innerHTML = `<img src="${ICON("check_ink")}">`; t.prepend(d); }   // metvica s kvačicom (PopupToast „check")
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
      const age = t - f.t0;
      if (age < 0) { setSt(f.node, "visibility", "hidden"); continue; }
      if (age >= f.dur) {                                       // oblačić nestane odmah (hide_now)
        if (!MM.frozen) { f.dead = true; f.node.remove(); } else setSt(f.node, "visibility", "hidden");
        continue;
      }
      setSt(f.node, "visibility", "");
      if (f.kind === "tap") {
        const k = clamp(age / 0.18, 0, 1);
        f.node.style.opacity = (age < 0.18 ? 0.9 : 0.9 * (1 - clamp((age - 0.18) / 0.37, 0, 1))).toFixed(3);
        f.node.style.transform = `scale(${(age < 0.18 ? lerp(1.25, 0.85, k) : lerp(0.85, 1.35, clamp((age - 0.18) / 0.37, 0, 1))).toFixed(3)})`;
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
  /* Home kartica → polje (season_stage.gd _run_field_tween / _apply, ui_home_v3.gd:159–167):
     u ide linearno za UiMotion.dur(0,56) (zatvaranje 0,44); okvir = lerp(kartica, stranica, in-out cubic(u)),
     radijus → 0; polje stoji u punoj veličini, okvir ga otkriva. Cvijet i: start 0,20 + i·12/560, alpha za
     100/560, skala 0,9 → 1 ease-out za 200/560 (zatvaranje isto unazad). Hrom (vrh, ladica) u ,60–,92.
     Ambijent se pojavi tek na u = 1 (fade 0,3 s). Reduce motion: ista geometrija, kraće (dur ×0,55). */
  const FIELD = { flStart: 0.2, flStep: 12 / 560, flAlpha: 100 / 560, flScale: 200 / 560, chrome0: 0.6, chrome1: 0.92, ambFade: 0.3, chromeDy: 16 * GPX };
  const GROW_STAGGER = 0.08;                  // season_field.gd GROW_STAGGER
  const easeIOc = MM.ease("CUBIC", "IN_OUT"), easeOc = MM.ease("CUBIC", "OUT");
  const CARD_R = 20;                          // --r-lg kartice
  /** bloom_step (novi-zvukovi.md, redesign-sfx 7a2a80a): bina sama pređe na T2 → step 1, na T3 → step 2.
   *  T1 je tih (nosi ga tap ili otvaranje); ručni tap na tier i Reduce motion (nema niza) bez njega. */
  const bloomStep = (t, step) => sfx("bloom_step", t, { step });

  function openSheet(s, T, opt = {}) {
    if (SH) return;
    const tb = performance.now();
    const card = cardOf(s);
    sfx("field_open", T);                     // season_stage.gd: field_open na početku prelaza
    const sh = el("div", "ss-sheet", layer);
    const H = phoneH();
    const dark = !!DARK[s.id];
    const short = H < 800;
    sh.classList.toggle("is-short", short);
    sh.style.setProperty("--sheet-ink", dark ? "#FFF8F0" : "#1A1A14");
    sh.style.setProperty("--card-ts", dark ? "0 1px 3px rgba(0,0,0,.6)" : "0 1px 0 rgba(255,255,255,.7)");
    sh.style.background = s.palette.near || s.palette.page || "#E9DCC4";   // tlo polja ispod ladice
    const openDur = MOT.dur(TOK.homeCard.open);
    const o = { s, el: sh, t0: T, openDur, openEnd: T + openDur, short, closeAt: null, closeFrom: 1,
                rect: card ? rel(card.el) : null, spots: [], sel: null, selAt: -9, prevSel: null };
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
    pressOnPointer(o.btn);
    soundOnPress(o.btn, () => pressSfx(s));
    o.btn.addEventListener("click", () => onButton(s, MM.now(), "sheet", takePre(o.btn)));
    s.roster.forEach((f) => {
      const b = el("button", "ss-fchip" + (s.soon ? " is-q" : ""), o.chips);
      if (s.soon) { b.textContent = "?"; return; }
      b.style.setProperty("--bg", RBG[f.rarity]);
      b.style.setProperty("--edge", REDGE[f.rarity]);
      const im = el("img", "", b); im.src = MM.Flower.url(f.id, 3);
      b.insertAdjacentHTML("beforeend", rarityMark(f.rarity, "mk"));
      b.dataset.fid = f.id;
      pressOnPointer(b, true);
      soundOnPress(b, () => "ui_tap");
      b.addEventListener("click", () => chipTap(f.id, MM.now(), takePre(b)));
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
    o.ambSvg = svgEl("svg", { class: "ss-amb", viewBox: `0 0 1080 ${hg.toFixed(0)}`, preserveAspectRatio: "none" }, field);
    o.amb = ambientInto(svgEl("g", {}, o.ambSvg), s.ambient, 1080, hg, 1);
    o.tintA = el("div", "ss-tint", field);
    o.ringSvg = svgEl("svg", { class: "ss-ringsvg", viewBox: `0 0 405 ${fieldH}` }, field);
    const spotsEl = el("div", "ss-spots", field);
    o.spotsEl = spotsEl;
    const spots = s.soon ? [] : SK.spotRects({ spots: s.spots }, 1080, hg);
    spots.forEach((sp, k) => {
      const f = s.roster[sp.idx];
      const size = sp.size / G, cx = sp.cx / G, by = sp.by / G;
      const box = el("div", "ss-spot", spotsEl);
      box.style.cssText = `left:${(cx - size / 2).toFixed(1)}px;top:${(by - size).toFixed(1)}px;width:${size}px;height:${size}px;z-index:${Math.round(by)};transform-origin:50% 100%;`;
      const fl = new MM.Flower({ parent: box, id: f.id, tier: 1, size, sway: true, index: k });
      const shade = el("div", "ss-shade");
      if (DARK[s.id]) shade.classList.add("is-dark");
      fl.el.insertBefore(shade, fl.img);
      homeFit(fl, f.id, 1, size);
      const ring = svgEl("ellipse", { cx: cx.toFixed(1), cy: (by - 2).toFixed(1), rx: (size * 0.46).toFixed(1), ry: (size * 0.15).toFixed(1), fill: "none", "stroke-width": "2.5" }, o.ringSvg);
      const sp2 = { k, f, box, fl, cx, by, size, tier: 1, ring, nudgeAt: null, a: 0 };
      box.addEventListener("click", (e) => { e.stopPropagation(); tapFlower(sp2, MM.now()); });
      o.spots.push(sp2);
    });
    // polje raste (vlasnik: „polje koje raste"): poslije otvaranja talas T2, pa T3; svaki cvijet kit grow
    // (0,42 s BACK OUT, RM cubic), razmak GROW_STAGGER — tiho (novi-zvukovi P2)
    o.grow2 = o.openEnd + 0.15;
    o.grow3 = o.grow2 + o.spots.length * GROW_STAGGER + TOK.grow.sec;
    field.addEventListener("click", (e) => {
      if (e.target.closest(".mm-rig")) return;
      const r = field.getBoundingClientRect(), f = fitScale();
      groundTap((e.clientX - r.left) / f, (e.clientY - r.top) / f, MM.now());
    });

    // --- Pip (ulazi kao još jedan cvijet; pozdravi kad se polje otvori) ---
    const pip = new MM.Pip({ parent: spotsEl, size: 74, view: "front", loop: "idle" });
    pip.el.classList.add("ss-pip");
    pip.el.addEventListener("click", (e) => { e.stopPropagation(); o.pipCtl.tap(MM.now()); });
    o.pip = pip;
    const homeY = fieldH * (1 - 0.34), homeX = 405 * 0.6;
    o.zone = { x0: 26, x1: 379, y0: fieldH * (1 - 0.6), y1: fieldH * (1 - 0.22) };
    o.pipCtl = new PipCtl(pip, o, homeX, homeY);
    o.pipCtl.life(o.openEnd, "greet");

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
    pressOnPointer(close, true);
    soundOnPress(close, () => "ui_back");
    close.addEventListener("click", () => closeTap(MM.now(), takePre(close)));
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
  /** Dugme van skrol liste: lice dolje dok je prst na njemu (hub_pressable), radnja na puštanje (click).
   *  `always`: X, čip i tier (nemaju stanja dugmeta kupovine). */
  function pressOnPointer(b, always) {
    b.addEventListener("pointerdown", () => { if (always || pressable(b)) press(b, true); });
    ["pointerup", "pointerleave", "pointercancel"].forEach((ev) => b.addEventListener(ev, () => press(b, false)));
  }
  /** Zvuk dugmeta van skrola ide na dodir, kao kit ui.tapSound i hub_pressable (dodir van skrola okida odmah).
   *  Radnja ostaje na puštanju (click), kao u kitu; takePre() kaže radnji da je zvuk već pušten.
   *  Dugme u listi (skrol: zvuk na puštanje) i skriptovan demo zovu radnju bez toga. */
  let preTap = null;
  function soundOnPress(b, idFn) {
    b.addEventListener("pointerdown", (e) => {
      if (e.button !== 0) return;
      preTap = { b, ms: performance.now() };
      const id = idFn();
      if (id) sfx(id, MM.now());
    });
  }
  const takePre = (b) => { const ok = !!preTap && preTap.b === b && performance.now() - preTap.ms < 3000; preTap = null; return ok; };
  /** Zvuk tapa dugmeta kupovine po stanju (shop_buy_button.gd _tap_sound): potvrda je tiha, „fali" zvuči u radnji. */
  function pressSfx(s) {
    const st = stateOf(s);
    return st === "buy" || st === "ready" ? "ui_tap" : st === "owned" || st === "active" ? "ui_play" : "";
  }

  function rarityMark(r, cls) {
    const c = RDEEP[r];
    const shp = r === 1 ? `<circle cx="8" cy="8" r="5.2" fill="${c}"/>`
      : r === 2 ? `<path d="M8 1.8L14.2 8L8 14.2L1.8 8Z" fill="${c}"/>`
      : `<path d="M8 1L13 4.5V11.5L8 15L3 11.5V4.5Z" fill="${c}"/><path d="M8 1L13 4.5L8 8Z" fill="#FFE9A8" opacity=".75"/>`;
    return `<svg class="${cls}" viewBox="0 0 16 16"><g stroke="#FFF8F0" stroke-width="2.4" stroke-linejoin="round">${shp.replace(/fill="#FFE9A8" opacity=".75"/, 'fill="#FFE9A8" opacity=".75" stroke="none"')}</g>${shp}</svg>`;
  }

  /* Dodiri u pop-upu — isti put za prst i za skriptovan demo (zvuk se čuje i u videu). */
  function chipTap(fid, T, q) { if (!q) sfx("ui_tap", T); selectFlower(fid, T, { walk: true }); }
  function groundTap(x, y, T) { sfx("ui_tap", T); if (SH) SH.pipCtl.walkTo(x, y, T); }       // season_field.gd: ui_tap
  function closeTap(T, q) { if (!q) sfx("ui_back", T); closeSheet(T); }                     // dugme X
  function tierTap(n, T, q) { if (!SH) return; if (!q) sfx("ui_tab", T); SH.stAuto = null; setStageTier(SH, n, T, true); }
  /** Tap na cvijet polja (season_field.gd): ui_tap + play_nudge (6°·sin(2π·2t)·(1−t), 0,36 s; RM bez);
   *  cvijet postane izabran i Pip ga obiđe (VISIT brzina) pa ga onjuši / divi mu se. */
  function tapFlower(sp, T) {
    sfx("ui_tap", T);
    sp.nudgeAt = T;
    selectFlower(sp.f.id, T, { walk: true, spot: sp });
  }

  function selectFlower(fid, T, opt = {}) {
    const o = SH;
    if (!o || o.s.soon) { if (o && !o.detailBuilt) buildSoonDetail(o); return; }
    const same = o.sel === fid;
    if (same && !opt.walk) return;
    if (!same) {
      o.prevSel = o.sel || fid;
      o.sel = fid;
      o.selAt = opt.silent ? -9 : T;
      buildDetail(o, fid, T, opt);
    }
    if (opt.walk) {
      const f = o.s.roster.find((x) => x.id === fid);
      const sp = opt.spot || nearestSpot(o, fid);
      if (sp) {
        const side = sp.cx > o.pipCtl.x ? -1 : 1;
        o.pipCtl.walkTo(sp.cx + side * (sp.size * 0.55 + 16), sp.by + 3, T, (t) => o.pipCtl.react(f.rarity === 3 ? "admire" : "sniff", t));
      }
    }
  }
  function buildDetail(o, fid, T, opt) {
    const f = o.s.roster.find((x) => x.id === fid);
    o.chips.querySelectorAll(".ss-fchip").forEach((b) => b.classList.toggle("is-sel", b.dataset.fid === fid));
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
    // tierovi se sami nižu T1 → T2 → T3 (pri otvaranju kad se polje otvori, pri izboru odmah); tap na tier ga prikaže.
    // Reduce motion: niza nema — bina odmah na T3 (i bez bloom_step)
    o.stAuto = !hasBg || RM() ? null : opt.silent ? o.openEnd : T;
    if (hasBg) setStageTier(o, RM() ? 3 : 1, -9, false);
    if (o.stAuto != null) big.grow({ at: o.stAuto });
    else if (!opt.silent) big.grow({ at: T });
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
        pressOnPointer(tb, true);
        soundOnPress(tb, () => "ui_tab");
        tb.addEventListener("click", (e) => { e.stopPropagation(); tierTap(n, MM.now(), takePre(tb)); });
        o.tierBtns.push(tb);
      }
    });
    o.tierBtns.forEach((b, i) => b.classList.toggle("is-on", i + 1 === o.stTier));
    el("div", "ss-tcap", tiers, "Grows in<br>3 tiers");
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
    const L = { svg, tier };
    return L;
  }
  /** Prikaži tier n na bini: pozadina se pretapa (homeCard.swap 0,22 s in-out), cvijet izraste (kit grow).
   *  auto = korak niza T1 → T3 (svira bloom_step); ručni tap na tier je tih (zvuk mu daje ui_tab). */
  function setStageTier(o, n, at, pop, auto) {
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
    if (pop) o.bigFl.grow({ at });
    if (auto && n > 1) bloomStep(at, n - 1);
    (o.tierBtns || []).forEach((b, i) => b.classList.toggle("is-on", i + 1 === n));
  }
  const STAGE_STEP = 0.45;
  function tickStage(o, t) {
    if (!o.stage) return;
    if (o.stAuto != null) {                            // T1 → T2 → T3, korak 0,45 s
      const want = t < o.stAuto ? 1 : Math.min(3, 1 + Math.floor((t - o.stAuto) / STAGE_STEP + 1e-6));
      if (want !== o.stTier) setStageTier(o, want, o.stAuto + (want - 1) * STAGE_STEP, true, true);
      if (want >= 3) o.stAuto = null;
    }
    if (o.stCur) {
      const k = tw(o.stCur.at, MOT.dur(TOK.homeCard.swap), t, easeIOc);
      setSt(o.stCur.svg, "opacity", k.toFixed(3));
      if (o.stPrev && k >= 1) { o.stPrev.svg.remove(); o.stPrev = null; }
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

  function updateSheetBuy(T, pop) {
    const o = SH;
    if (!o) return;
    const s = o.s, st = stateOf(s);
    const [kk, kh] = s.soon ? ["soon", "Coming soon · Free"] : st === "active" ? ["playing", "Playing now"] : st === "owned" || st === "buying" ? ["yours", "Yours"]
      : s.kind === "paid" ? ["premium", "Premium season"] : ["", "Free season"];
    o.kind.dataset.k = kk; o.kind.textContent = kh;
    const [bk, bh] = btnHtml(s, st, true);
    setBtn(o.btn, bk || "locked", bh, T, pop);
    o.cbar = o.btn.querySelector(".cbar");
    o.ring = o.btn.querySelector(".ring");
    let note = "";
    switch (st) {
      case "buy": note = `<b>${fmt(price(s))} coins</b> · one-time, yours to keep`; break;
      case "confirm": note = `<b>Tap again to buy</b> · ${fmt(S.wallet)} → ${fmt(S.wallet - price(s))}`; break;
      case "short": note = `<b>${fmt(price(s) - S.wallet)}</b> more coins ${bar(S.wallet / price(s))} <span>Runs & Arena</span>`; break;
      case "owned": case "buying": note = "<b>Yours</b> · switch to it on Home any time"; break;
      case "active": note = "<b>Playing on Home now</b>"; break;
      case "progress": case "ready": note = reqRows(s); break;
      case "chain": note = `<b>Unlock ${BY[s.prev_free].name} first</b> · free with progress`; break;
      case "soon": note = `<b>Free</b> · ${fmt(s.coins_cost)} coins + ${s.t3_required} ${star3Of(s).name}`; break;
    }
    if (o.noteH !== note) { o.noteH = note; o.note.innerHTML = note; }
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

  /** Zatvaranje = isti prelaz unazad (field_close na početku, UiMotion.dur(0,44)). X = dugme (ui_back) + nazad. */
  function closeSheet(T) {
    const o = SH;
    if (!o || o.closeAt != null) return;
    sfx("field_close", T);
    o.closeFrom = openP(o, T);
    o.closeAt = T;
    o.closeDur = MOT.dur(TOK.homeCard.close) * Math.max(0.2, o.closeFrom);
    floaters.filter((f) => f.kind === "bubble").forEach((f) => (f.dead = true));
  }
  /** Koliko je polje otvoreno (0 = kartica, 1 = cijeli ekran), linearno u vremenu kao u igri. */
  function openP(o, t) {
    if (o.closeAt == null) return clamp((t - o.t0) / o.openDur, 0, 1);
    return o.closeFrom * (1 - clamp((t - o.closeAt) / o.closeDur, 0, 1));
  }
  const win = (u, a, b) => clamp((u - a) / (b - a), 0, 1);

  function tickSheet(t) {
    const o = SH;
    if (!o) return;
    const H = phoneH();
    const u = openP(o, t);
    if (o.closeAt != null && t >= o.closeAt + o.closeDur) {
      o.el.remove(); if (o.bigFl) o.bigFl.destroy(); o.pip.destroy(); SH = null; return;
    }
    // okvir: kartica → stranica (in-out cubic), radijus → 0; polje u punoj veličini ispod
    const e = easeIOc(u);
    if (o.rect) {
      const r = o.rect;
      const ins = [r.y * (1 - e), (405 - r.x - r.w) * (1 - e), (H - r.y - r.h) * (1 - e), r.x * (1 - e)];
      setSt(o.el, "clipPath", e >= 1 ? "" : `inset(${ins.map((v) => v.toFixed(1) + "px").join(" ")} round ${lerp(CARD_R, 0, e).toFixed(1)}px)`);
    } else setSt(o.el, "opacity", u.toFixed(3));
    o.full = u >= 1 && o.closeAt == null;
    // hrom polja (vrh s coinima i ladica) ulazi u ,60–,92: alpha + 16 px igre, ease out
    const ch = easeOc(win(u, FIELD.chrome0, FIELD.chrome1));
    setSt(o.top, "opacity", ch.toFixed(3));
    setSt(o.top, "transform", ch >= 1 ? "" : `translateY(${(-FIELD.chromeDy * (1 - ch)).toFixed(2)}px)`);
    setSt(o.drawer, "opacity", ch.toFixed(3));
    setSt(o.drawer, "transform", ch >= 1 ? "" : `translateY(${(FIELD.chromeDy * (1 - ch)).toFixed(2)}px)`);
    setSt(o.el, "pointerEvents", u >= 1 ? "" : "none");

    // ambijent sezone: tek kad je polje otvoreno (AMBIENT_FADE_IN 0,3 s); kod zatvaranja odmah nestane
    const amb = o.closeAt == null ? clamp((t - o.openEnd) / FIELD.ambFade, 0, 1) : 0;
    setSt(o.ambSvg, "opacity", amb.toFixed(3));
    setSt(o.ambSvg, "visibility", amb > 0 ? "" : "hidden");
    if (amb > 0) tickAmbient(o.amb, t);

    // cvijeće: ulaz po formuli igre, pa talasi rasta T2 / T3; tap = nudge
    const sel = o.sel, pal = D.flower_palette[sel] || ["#FFB88C", "#FFD56B", "#FFF0E0"];
    const fx = MOT.fx();
    const n = o.spots.length;
    for (const sp of o.spots) {
      const st0 = FIELD.flStart + sp.k * FIELD.flStep;
      const a = win(u, st0, st0 + FIELD.flAlpha);
      const sc = 0.9 + 0.1 * easeOc(win(u, st0, st0 + FIELD.flScale));
      sp.a = a;
      const tier = t >= o.grow3 + sp.k * GROW_STAGGER ? 3 : t >= o.grow2 + sp.k * GROW_STAGGER ? 2 : 1;
      if (tier !== sp.tier) {
        sp.tier = tier;
        sp.fl.setTier(tier); homeFit(sp.fl, sp.f.id, tier, sp.size);
        if (tier > 1) sp.fl.grow({ at: (tier === 3 ? o.grow3 : o.grow2) + sp.k * GROW_STAGGER });
      }
      let rot = 0;
      if (sp.nudgeAt != null && fx) { const q = (t - sp.nudgeAt) / 0.36; if (q > 0 && q < 1) rot = 6 * Math.sin(q * 2 * Math.PI * 2) * (1 - q); }
      setSt(sp.box, "opacity", a >= 1 ? "" : a.toFixed(3));
      setSt(sp.box, "transform", (sc < 1 ? `scale(${sc.toFixed(4)}) ` : "") + (rot ? `rotate(${rot.toFixed(2)}deg)` : ""));
      // prsten izabranog cvijeta: uđe za 0,2 s (CUBIC OUT) i stoji
      const on = sp.f.id === sel;
      setAt(sp.ring, "stroke", "#FFF8F0");
      setAt(sp.ring, "fill", rgba(pal[0], 0.28));
      setSt(sp.ring, "opacity", on ? (0.85 * a * (o.selAt < 0 ? 1 : easeOc(tw(o.selAt, MOT.dur(TOK.tab.sec), t, (p) => p)))).toFixed(3) : "0");
    }
    // Pip ulazi kao cvijet poslije cvijeća
    const pst = FIELD.flStart + n * FIELD.flStep, pa = win(u, pst, pst + FIELD.flAlpha);
    setSt(o.pip.el, "opacity", pa >= 1 ? "" : pa.toFixed(3));
    // pozadina prati izabrani cvijet: sjaj neba i ladica se pretapaju (homeCard.swap 0,22 s in-out)
    const kk = o.selAt < 0 ? 1 : tw(o.selAt, MOT.dur(TOK.homeCard.swap), t, easeIOc);
    const prevPal = D.flower_palette[o.prevSel] || pal;
    const main = mixHex(prevPal[0], pal[0], kk), soft = mixHex(prevPal[2], pal[2], kk);
    const dark = !!DARK[o.s.id];
    if (!o.s.soon) {
      setSt(o.tintA, "background", `radial-gradient(120% 62% at 50% 14%, ${rgba(main, dark ? 0.5 : 0.42)} 0%, ${rgba(main, dark ? 0.2 : 0.16)} 42%, ${rgba(main, 0)} 74%)`);
      setSt(o.drawer, "background", mixHex("#FBEDD7", soft, 0.55));
      if (!o.stage) setSt(o.halo, "background", `radial-gradient(circle, ${soft} 0%, ${rgba(soft, 0.85)} 45%, ${rgba(soft, 0)} 72%)`);
      else setSt(o.stage, "background", soft);
      // novi detalj: alpha 0 → 1, CUBIC OUT 0,2 s (Shop tab, shop_screen.gd:340)
      const dIn = o.selAt < 0 ? 1 : easeOc(tw(o.selAt, MOT.dur(TOK.tab.sec), t, (p) => p));
      setSt(o.detail, "opacity", dIn.toFixed(3));
    }
    tickStage(o, t);
    o.pipCtl.tick(t);
    btnFx(o.btn, o.s, t, o.cbar, o.ring);
  }

  /* ---------- Pip na polju (season_field.gd, season_field_pip.gd) ----------
     Hoda gdje tapneš i do cvijeta: VISIT 280 px igre/s (≈105 css px/s), trajanje 0,35–2,8 s, rampa
     WALK_RAMP 0,15 (1 − cos) na početku i kraju. Reduce motion: klizi bez skoka (bez hop klipa).
     Tap na Pipa: giggle → hop → huff → flop (zadnji se ponavlja), prozor 3 s od zadnjeg tapa, zvuk
     PIP_TAP_SFX + zvučni događaji klipa (0 dB); poslije klipa + 0,3 s (PIP_TAP_REST) život se nastavi.
     Život (idle, klipovi sezone): play_life na −6 dB. */
  const PIP_VISIT = 280 * GPX, WALK_RAMP = 0.15, PIP_TAP_REST = 0.3;
  function rampPos(x, r) {                     // put pri brzini koja raste i pada po (1 − cos) na udjelu r
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    if (x > 1 - r) return 1 - rampPos(1 - x, r);
    const A = 1 - r;
    if (x < r) return (x / 2 - (r / (2 * Math.PI)) * Math.sin((Math.PI * x) / r)) / A;
    return (r / 2 + (x - r)) / A;
  }
  class PipCtl {
    constructor(pip, o, x, y) {
      this.pip = pip; this.o = o; this.x = x; this.y = y; this.walk = null; this.tapN = -1; this.tapT = -9;
      this.nextIdle = o.openEnd + 4.4; this.nextSeason = o.openEnd + 2.9; this.seasonN = 0; this.idleN = 0; this.flip = false;
      this.place();
    }
    frameInfo() { const v = this.pip.rig.views[this.pip.view]; return { fw: v.frame[0], fh: v.frame[1], ox: v.origin[0], oy: v.origin[1] }; }
    place() {
      const f = this.frameInfo(), s = this.pip.opts.size;
      setSt(this.pip.el, "transform", `translate(${(this.x - (s * f.ox) / f.fw).toFixed(1)}px, ${(this.y - (s * f.oy) / f.fw).toFixed(1)}px)`);
      setSt(this.pip.inner, "transform", this.flip && this.pip.view === "side" ? "scaleX(-1)" : "");
      setSt(this.pip.el, "zIndex", String(Math.round(this.y) + 1));
    }
    len(id) { return (this.pip.anims[id] || { length: 1 }).length; }
    busy(t) { const b = this.pip.base; return !!(b && b.once && t < b.t0 + this.len(b.id)); }
    /** Život: klip na −6 dB (season_field_pip.gd play_life). */
    life(T, id) { this.pip.opts.sfxDb = -6; this.pip.play(id, { at: T }); }
    /** Reakcija na igrača: 0 dB. */
    react(id, T) { this.pip.opts.sfxDb = 0; this.pip.play(id, { at: T }); }
    walkTo(x, y, T, then) {
      const z = this.o.zone;
      x = clamp(x, z.x0, z.x1); y = clamp(y, z.y0, z.y1);
      if (this.walk) this.halt(T);
      const d = Math.hypot(x - this.x, y - this.y);
      const dur = clamp(d / PIP_VISIT, 0.35, 2.8);
      this.walk = { x0: this.x, y0: this.y, x1: x, y1: y, t0: T, dur, then };
      this.flip = x < this.x;
      this.pip.opts.sfxDb = 0;
      if (!RM()) {                             // RM: bez skoka — Pip klizi u pozi mirovanja
        this.pip.build("side");
        this.pip.loopId = "hop"; this.pip.base = { id: "hop", t0: T };
      }
    }
    halt(T) {                                  // stani gdje si (prst prekinuo hod)
      const w = this.walk;
      if (!w) return;
      const p = rampPos(clamp((T - w.t0) / w.dur, 0, 1), WALK_RAMP);
      this.x = lerp(w.x0, w.x1, p); this.y = lerp(w.y0, w.y1, p);
      this.stop(T);
    }
    tap(T) {
      const steps = ["tap_giggle", "tap_hop", "tap_huff", "tap_flop"];
      this.tapN = T - this.tapT <= 3 ? Math.min(this.tapN + 1, steps.length - 1) : 0;
      this.tapT = T;
      const id = steps[this.tapN];
      if (this.walk) this.halt(T);
      this.react(id, T);
      sfx(PIP_TAP_SFX[id], T);
      this.nextIdle = T + Math.max(0.2, this.len(id)) + PIP_TAP_REST + 4;
      this.nextSeason = Math.max(this.nextSeason, this.nextIdle);
    }
    /** Kupljeno u pop-upu: Pip se obraduje (binky pa greet) — reakcija, 0 dB. */
    cheer(T) {
      if (this.walk) this.halt(T);
      this.react("binky", T + 0.1);
      at(T + 0.1 + this.len("binky"), (t) => { if (SH && SH.pipCtl === this) this.react("greet", t); });
      this.nextIdle = T + 6;
    }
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
        const p = rampPos(clamp((t - w.t0) / w.dur, 0, 1), WALK_RAMP);
        this.x = lerp(w.x0, w.x1, p); this.y = lerp(w.y0, w.y1, p);
        if (t >= w.t0 + w.dur) {
          this.stop(w.t0 + w.dur);
          if (w.then) w.then(w.t0 + w.dur);
          this.nextIdle = Math.max(this.nextIdle, t + 3.5);
        }
      } else if (!RM() && this.o.closeAt == null && !this.busy(t)) {
        if (t >= this.nextSeason) {
          const clips = SEASON_CLIPS[this.o.s.id] || [];
          if (clips.length) this.life(this.nextSeason, clips[this.seasonN++ % clips.length]);
          this.nextSeason += 13;
          this.nextIdle = Math.max(this.nextIdle, t + 4);
        } else if (t >= this.nextIdle) {
          this.life(this.nextIdle, IDLES[this.idleN++ % IDLES.length]);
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
      <div>Tap a card to open it, the button to buy. Drag or flick the list (free inertia, like the game). In the pop-up: tap Pip, the ground, a flower or a chip. Sound starts after the first tap.</div>
      <div class="grp"><b>Compare</b> <a href="?snap=1"><button>Snap list</button></a><a href="?amb=1"><button>List ambience</button></a><a href="?parallax=1"><button>Parallax</button></a><a href="?mute=1"><button>Mute</button></a></div>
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
      ph.setCoins(S.wallet);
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
      ph.setCoins(S.wallet);                                     // stanje može promijeniti novčanik (npr. 6.450)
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

  MM.state("list", boot(() => {}));
  MM.state("list-top", boot(() => { sc(0); }));
  MM.state("list-mid", boot(() => { sc(3); }));
  MM.state("list-end", boot(() => { sc(ALL.length - 3); }));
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
    if (scn === "pip") at(2.0, (t) => chipTap(MM.param("pf", s.roster[0].id), t));
    if (scn === "tap") at(2.4, (t) => SH.pipCtl.tap(t));
    if (scn === "tier") at(2.5, (t) => { tapFx(t, SH.tierBtns[1]); tierTap(2, t); });
    if (scn === "close") at(2.4, (t) => closeTap(t));
    if (scn === "nudge") at(2.4, (t) => { const sp = nearestSpot(SH, MM.param("pf", s.roster[0].id)); if (sp) { tapFx(t, sp.box); tapFlower(sp, t); } });
  }));

  // Tura za video (14 s): lista prođe kroz svih 9 sezona kratkim potezima prsta (inercija TouchScrollera).
  MM.state("tour", boot(() => {
    sc(0);
    for (let k = 1; k <= ALL.length - 3; k++) at(1.6 + (k - 1) * 2.0, (t) => swipeTo(k * L.step, t));
  }));

  // Demo za video (18 s): lista → potez → tap na Coral Tide (Home kartica → polje) → polje raste, Pip → cvijeće
  // (pozadina prati boju) → kupovina u dva tapa („✓ Yours", Pip binky) → zatvori → druga sezona nema dovoljno coina.
  MM.state("demo", boot(() => {
    sc(0);
    const C = BY.coral_tide;
    const chip = (fid) => SH && SH.chips.querySelector(`[data-fid="${fid}"]`);
    at(1.4, (t) => swipeTo(3 * L.step, t));
    at(3.1, (t) => { tapFx(t, cardOf(C).el, -40, -20); openSheet(C, t); });
    at(5.5, (t) => { tapFx(t, SH.pip.el, 0, 10); SH.pipCtl.tap(t); });
    at(6.7, (t) => { tapFx(t, chip("sea_thrift")); chipTap("sea_thrift", t); });
    at(8.2, (t) => { tapFx(t, SH.tierBtns[0]); tierTap(1, t); });
    at(9.0, (t) => { const sp = nearestSpot(SH, "pearl_waterlily"); tapFx(t, sp.box); tapFlower(sp, t); });
    at(10.9, (t) => { tapFx(t, SH.btn); onButton(C, t, "sheet"); });
    at(11.8, (t) => { tapFx(t, SH.btn); onButton(C, t, "sheet"); });
    at(14.2, (t) => { tapFx(t, SH.el.querySelector(".ss-close")); closeTap(t); });
    at(14.9, (t) => swipeTo(4 * L.step, t));
    at(16.1, (t) => { tapFx(t, cardOf(BY.starfall_glade).btn); onButton(BY.starfall_glade, t, "card"); });
  }));

  // FPS benchmark (tools/bench.py): žive scene koje se ponavljaju ~60 s (bez ?t=, bez zamrzavanja).
  const REP = 60;
  MM.state("bench-list-mid", boot(() => { sc(3); }));                  // Amber (lišće), Moonlit (mijene), Coral (talasi)
  MM.state("bench-list-end", boot(() => { sc(ALL.length - 3); }));     // Starfall (padalice), Ember (žar), Rainpetal (kiša)
  MM.state("bench-scroll", boot(() => {                                // potezi kroz svih 9 kartica, tamo-amo
    sc(0);
    const path = [1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1, 0];
    for (let k = 0; k < REP; k++) at(0.3 + k, (t) => swipeTo(path[k % path.length] * L.step, t));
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
  window.__ssList = L;   // za testove (live2.py): stanje skrola
  window.__ssBudget = () => ({
    cards: cards.map((c) => ({ id: c.s.id, items: c.items, trimmed: c.trimmed, cut: c.cut, focus: c.isF, vis: !!c.vis })),
    sheet: SH ? { amb: SH.amb ? SH.amb.parts.length : 0, full: !!SH.full, buildMs: SH.buildMs, nodes: SH.el.querySelectorAll('*').length } : null,
  });
  MM.boot("list");
})();
