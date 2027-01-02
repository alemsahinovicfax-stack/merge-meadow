/* Shop Boosters prototype · run.js — the mini run behind the Magnet, Twin Seeds and Loot Boost
 * previews (round 7, 2026-12-28).
 *
 * The stage is a crop of the real run screen: the lower 966 px of a 1080 × 1920 run, so Pip sits
 * where the game puts him (y 0.82 h) and 1 stage px = 1 game px. Every number comes from the game
 * (branch claude/next-build-integration-88396f) and is named with its source below. What a level does
 * is not drawn by hand: the scenario is a list of pickups, and the collection rule of the game decides,
 * per level, which pickups Pip gets and when (player.gd:373 — a "pickup" area that overlaps the
 * MagnetField circle is collected at once). So the preview cannot show more than the level gives.
 *
 * Same model as arena.js: an SVG scene model painted into ONE canvas by js/paint.js; render(t) is a
 * pure function of time (frame-exact PNG / video); Reduce motion shows stills (the loop stops).
 * Text (HUD counters, twin tally, loot tray) is a small DOM layer over the canvas, written only when
 * a value changes.
 */
(function () {
  "use strict";
  const NS = "http://www.w3.org/2000/svg";
  const G = window.GAME;
  const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
  const lerp = (a, b, f) => a + (b - a) * f;
  const seg = (t, a, b) => clamp((t - a) / Math.max(1e-6, b - a));
  const quadIn = (x) => x * x, quadOut = (x) => 1 - (1 - x) * (1 - x), sineIn = (x) => 1 - Math.cos((x * Math.PI) / 2);
  const cubicOut = (x) => 1 - Math.pow(1 - x, 3);
  const backOut = (x) => { const c1 = 1.70158, c3 = c1 + 1; return 1 + c3 * Math.pow(x - 1, 3) + c1 * Math.pow(x - 1, 2); };
  function el(tag, attrs, parent) {
    const n = document.createElementNS(NS, tag);
    if (attrs) for (const k in attrs) n.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(n);
    return n;
  }
  const html = (tag, cls, parent, inner) => { const e = document.createElement(tag); if (cls) e.className = cls; if (inner != null) e.innerHTML = inner; if (parent) parent.appendChild(e); return e; };
  const url = (rel) => window.svgUrl(rel);
  const show = (e, on) => { const v = on ? "" : "none"; if (e.style.display !== v) e.style.display = v; };
  const setT = (e, tr) => { if (e._tr !== tr) { e._tr = tr; e.setAttribute("transform", tr); } };
  const setO = (e, a) => { const v = a >= 0.999 ? "" : a.toFixed(3); if (e._o !== v) { e._o = v; if (v) e.setAttribute("opacity", v); else e.removeAttribute("opacity"); } };
  const f2 = (x) => x.toFixed(2);

  // ================================================================ game numbers
  const LANES = [270, 540, 810];                    // ui_run.gd:356-358 (width × 0.25 / 0.5 / 0.75)
  const LANE_W = 200;                                // ui_run.gd:59, lane_background.gd:21
  const SEAMS = [405, 675];                          // lane_background.gd:121-122
  const SPEED = 456;                                 // BASE_SCROLL_SPEED 400 × Level 1 scroll_speed_mult 1.14 (run_controller.gd:33, levels.json)
  const GALLOP_K = SPEED / 400;                      // run_gallop speed_bind: scroll_speed / 400 (ui_pip.gd:1237-1241)
  const LANE_SEC = 0.12;                             // player.gd:36 LANE_TWEEN_DURATION, QUAD OUT
  const PICK_R = { coin: 36, seed: 26 };             // coin.tscn / seed_pickup.tscn collision radii
  const BODY = { hw: 28, cy: -18, hh: 46 };          // run_scene.tscn: body CollisionShape2D 56 × 92 at (0, -18)
  const ANCHOR_C = -46, ANCHOR_B = 12;               // pickup_fx.json anchors: C (0,-46) nose, B (0,12)
  const COIN_PX = 96, SAPLING_H = 104;               // ui_run.gd:25 COIN_SIZE; pickup_art.gd:127 sapling_h
  const RING = { alpha: 0.32, degPerSec: 18, pulse: 1.04, pulseSec: 0.1, dotEvery: 30 };   // pip_visual.gd:9-11, 154-185; pickup_fx.json:117-133
  const FLY = { min: 0.12, max: 0.2, ref: 232, arc: 0.22, endScale: 0.85 };              // pickup_fx.gd:199-210, 318-342
  const EV_LEN = { coin: 0.38, seed: 0.36, twin: 0.38 };                                 // pickup_fx.json coin_n1 / seed_r1 / seed_r1_twin
  const REACT = { coin: ["pickup_coin", 0, 0.22], seed: ["pickup_seed", 1, 0.30], twin: ["pickup_twin", 2, 0.36], rare: ["pickup_seed_rare", 3, 0.40] };   // ui_run.gd:38, run_controller.gd:1650-1658
  const HUD_T0 = { coin: 0.08, seed: 0.06, rare: 0.1 }, PIECE_SEC = 0.35, PIECE_GAP = 0.045;   // pickup_fx.gd:29-32, scatter_burst.gd:22-37
  const BUMP = { coin: 1.1, seed: 1.1, twin: 1.16, up: 0.06, down: 0.14 };                  // run_controller.gd:1662-1702
  const RDEEP = { 1: "#3F86D1", 2: "#8A56D6", 3: "#E0A21C" };                                // ui_palette.gd:39-41 (seed halo tint)
  // Country Bloom run kit (seasons_kit.json kits.country_bloom.run, lane_background.gd)
  const K = { ground: "#2F4A33", lane: "#44663F", laneEdge: "rgba(255,248,240,0.20)", seam: "rgba(255,248,240,0.16)",
    mow: "rgba(255,248,240,0.07)", moss: "#36553A", post: "#E9DCC0", postEdge: "#B9A47E", rail: "#D8C9A6", tuft: "#4E7A4F",
    daisy: "#FFF8F0", daisyC: "#FFD56B" };

  // boost values (game_state.gd:90-93, 57; ui_camp.gd:325)
  const magnetR = (l) => 40 + 55 * l;
  const twinChance = (l) => 0.08 * l;
  const LOOT_MULT = [1, 1.25, 1.5, 1.75, 2];
  /** game_state.gd:2172 scale_loot_coins */
  const scaleLootCoins = (raw, m) => Math.max(raw, Math.round(raw * m));
  /** game_state.gd:2133-2169 scale_loot_seeds: bonus on the TOTAL, handed out by largest remainder;
   *  tie = more collected first, then the id; no type gets less than it collected. */
  function scaleLootSeeds(byType, m) {
    const out = {}, rows = [];
    let total = 0, floorSum = 0;
    for (const id of Object.keys(byType)) {
      const n = byType[id] | 0;
      if (n <= 0) continue;
      const exact = n * m, base = Math.max(n, Math.floor(exact + 1e-9));
      out[id] = base; total += n; floorSum += base;
      rows.push([exact - base, n, id]);
    }
    const target = Math.max(total, Math.round(total * m));
    rows.sort((a, b) => (Math.abs(a[0] - b[0]) > 1e-9 ? b[0] - a[0] : a[1] !== b[1] ? b[1] - a[1] : (a[2] < b[2] ? -1 : 1)));
    let extra = target - floorSum, i = 0;
    while (extra > 0 && rows.length) { out[rows[i % rows.length][2]] += 1; extra--; i++; }
    return out;
  }
  /** Loot Boost pill on the end screen: "Loot Boost ×%s" % String.num(mult, 2) (loot_screen.gd:183-201) */
  const lootPill = (m) => "Loot Boost ×" + String(+m.toFixed(2));
  window.RUN = { magnetR, twinChance, LOOT_MULT, scaleLootCoins, scaleLootSeeds, lootPill, SPEED };

  /** Magnet ring as one bitmap per level (the game draws it in code: dots every ~30 px). */
  const ringCache = {};
  function ringUrl(r) {
    if (ringCache[r]) return ringCache[r];
    const n = Math.max(12, Math.round((2 * Math.PI * r) / RING.dotEvery)), R = r + 6;
    let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${2 * R}" height="${2 * R}" viewBox="${-R} ${-R} ${2 * R} ${2 * R}">`;
    for (let i = 0; i < n; i++) {
      const a = (2 * Math.PI * i) / n;
      s += `<circle cx="${(r * Math.cos(a)).toFixed(2)}" cy="${(r * Math.sin(a)).toFixed(2)}" r="4.5" fill="#FFF8F0" stroke="#2D3436" stroke-width="2"/>`;
    }
    s += "</svg>";
    const u = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(s);
    if (window.MM && MM.preload) MM.preload(u);
    return (ringCache[r] = u);
  }
  function flowerSize(type) {
    const m = /width="([0-9.]+)"[^>]*height="([0-9.]+)"/.exec(G.flowers[`${type}_t1`] || "");
    return m ? [parseFloat(m[1]), parseFloat(m[2])] : [80, 120];
  }
  /** Sapling = the tier-1 flower, 104 px tall, anchored at its stem base (0, 20) (pickup_art.gd:110-130). */
  function sapling(parent, type) {
    const g = el("g", {}, parent);
    const [w, h] = flowerSize(type), k = SAPLING_H / h;
    el("image", { href: window.flowerUrl(type, 1), x: f2(-w * k / 2), y: f2(20 - SAPLING_H), width: f2(w * k), height: SAPLING_H, preserveAspectRatio: "none" }, g);
    return g;
  }
  const image = (parent, rel, w, h, x, y) => el("image", { href: url(rel), x: x == null ? -w / 2 : x, y: y == null ? -h / 2 : y, width: w, height: h, preserveAspectRatio: "none" }, parent);

  // ================================================================ track
  function buildTrack(parent, W, H) {
    const st = el("g", { class: "track-static" }, parent);
    el("rect", { x: 0, y: 0, width: W, height: H, fill: K.ground }, st);
    for (const x of LANES) {
      el("rect", { x: x - LANE_W / 2, y: -10, width: LANE_W, height: H + 20, fill: K.lane }, st);
      el("rect", { x: x - LANE_W / 2, y: -10, width: 4, height: H + 20, fill: K.laneEdge }, st);
      el("rect", { x: x + LANE_W / 2 - 4, y: -10, width: 4, height: H + 20, fill: K.laneEdge }, st);
    }
    for (const x of [62, 1018]) el("rect", { x: x - 5, y: -10, width: 10, height: H + 20, fill: K.rail }, st);
    const mv = el("g", { class: "track-move" }, parent);
    const rows = [];
    const add = (period, speed, make) => { const n = Math.ceil(H / period) + 2; for (let i = 0; i < n; i++) rows.push({ period, speed, i, n, g: make(el("g", {}, mv)) }); };
    // far "clover_patches" (moss, period 720, ×0.35)
    add(720, 0.35, (g) => { el("ellipse", { cx: 112, cy: 0, rx: 70, ry: 120, fill: K.moss }, g); el("ellipse", { cx: 968, cy: 360, rx: 60, ry: 110, fill: K.moss }, g); return g; });
    // lane material "mown": 40 px stripe every 124 px
    add(124, 1, (g) => { for (const x of LANES) el("rect", { x: x - 96, y: 0, width: 192, height: 40, fill: K.mow }, g); return g; });
    // seams: dashes 6 px wide, 46 on / 62 off (lane_background.gd:22-24, 474-478)
    add(108, 1, (g) => { for (const x of SEAMS) el("rect", { x: x - 3, y: 0, width: 6, height: 46, fill: K.seam }, g); return g; });
    // near "fence_edge": posts at x 62 / 1018 every 240, tufts and daisies (period 480)
    add(240, 1, (g) => { for (const x of [62, 1018]) el("rect", { x: x - 13, y: -17, width: 26, height: 34, rx: 6, fill: K.post, stroke: K.postEdge, "stroke-width": 3 }, g); return g; });
    add(480, 1, (g) => {
      const tuft = (x, y) => el("path", { d: `M ${x - 16} ${y} L ${x - 9} ${y - 26} L ${x - 3} ${y} L ${x + 2} ${y - 34} L ${x + 7} ${y} L ${x + 14} ${y - 22} L ${x + 18} ${y} Z`, fill: K.tuft }, g);
      const daisy = (x, y) => { for (let k = 0; k < 5; k++) { const a = (k / 5) * Math.PI * 2; el("circle", { cx: x + Math.cos(a) * 8, cy: y + Math.sin(a) * 8, r: 6, fill: K.daisy }, g); } el("circle", { cx: x, cy: y, r: 5, fill: K.daisyC }, g); };
      tuft(130, 60); tuft(950, 200); tuft(404, 330); daisy(28, 150); daisy(1050, 390); daisy(676, 90);
      return g;
    });
    return {
      move(scroll) {
        for (const r of rows) {
          const off = (scroll * r.speed) % r.period;
          setT(r.g, `translate(0 ${f2(-r.period + r.i * r.period + off)})`);
        }
      },
    };
  }

  // ================================================================ scenarios
  // A pickup: {kind: coin|seed, type, lane, ta} — ta = when it reaches Pip's line if nobody takes it.
  // Pip: lane index over time (0 left, 1 middle, 2 right); swipes are QUAD OUT 0.12 s.
  function magnetScript() {
    // Pip swipes away from a coin trail twice: what the ring already reaches is pulled in, the rest
    // stays behind. Then a column passes in the next lane (only a reach above 270 px gets it).
    const P = [], v = SPEED;
    const swA = 2.2, swB = 4.4;
    for (let k = 0; k < 5; k++) P.push({ kind: "coin", lane: 1, ta: swA + (15 + 110 * k) / v });
    P.push({ kind: "seed", type: "tulip", lane: 2, ta: 3.1 });
    for (let k = 0; k < 4; k++) P.push({ kind: "coin", lane: 2, ta: swB + (60 + 105 * k) / v });
    for (let k = 0; k < 3; k++) P.push({ kind: "coin", lane: 0, ta: 5.75 + 0.24 * k });
    P.push({ kind: "seed", type: "daisy", lane: 0, ta: 6.55 });
    P.push({ kind: "seed", type: "clover", lane: 1, ta: 7.1 });
    P.push({ kind: "coin", lane: 1, ta: 7.45 }, { kind: "coin", lane: 1, ta: 7.69 });
    return { L: 8.6, swipes: [{ t: swA, lane: 2 }, { t: swB, lane: 1 }], P, stills: [2.27, 4.47, 6.0, 7.3], card: 2.26 };
  }
  // Country Bloom seeds in the order they come (★3 pumpkin is rare)
  const TWIN_TYPES = ["clover", "daisy", "tulip", "buttercup", "clover", "sunflower", "daisy", "buttercup", "tulip", "clover",
    "daisy", "pumpkin", "buttercup", "clover", "sunflower", "daisy", "tulip", "clover", "buttercup", "daisy", "sunflower", "clover", "tulip", "daisy", "buttercup"];
  const TWIN_N = 25, TWIN_GAP = 0.38, TWIN_T0 = 1.5;
  /** Which seeds drop as a pair at a level: exactly round(chance × 25) of 25, spread over the loop. */
  function twinIndices(level) {
    const k = Math.round(twinChance(level) * TWIN_N), out = new Set();
    for (let j = 0; j < k; j++) out.add(Math.floor(((j + 0.5) * TWIN_N) / k));
    return out;
  }
  function twinScript(level) {
    const tw = twinIndices(level), P = [];
    for (let i = 0; i < TWIN_N; i++) P.push({ kind: "seed", type: TWIN_TYPES[i], lane: 1, ta: TWIN_T0 + i * TWIN_GAP, twin: tw.has(i) });
    const firstTwin = P.find((p) => p.twin), single = P[0];
    return { L: TWIN_T0 + (TWIN_N - 1) * TWIN_GAP + 0.9, swipes: [], P, twins: tw.size,
      stills: [single.ta + 0.1, firstTwin ? firstTwin.ta + 0.22 : 3, TWIN_T0 + 12 * TWIN_GAP + 0.15, TWIN_T0 + (TWIN_N - 1) * TWIN_GAP + 0.6],
      cardAt: (sc) => { const p = sc.P.find((q) => q.twin); return p ? p.tc + p.tf + 0.2 : 3; } };
  }
  function lootScript() {
    const P = [];
    for (let k = 0; k < 6; k++) P.push({ kind: "coin", lane: 1, ta: 1.3 + 0.24 * k });
    P.push({ kind: "seed", type: "clover", lane: 1, ta: 2.85 });
    P.push({ kind: "seed", type: "tulip", lane: 2, ta: 3.4 });
    for (let k = 0; k < 4; k++) P.push({ kind: "coin", lane: 2, ta: 3.7 + 0.24 * k });
    P.push({ kind: "seed", type: "daisy", lane: 1, ta: 4.85 });
    P.push({ kind: "seed", type: "clover", lane: 1, ta: 5.1 });
    P.push({ kind: "coin", lane: 1, ta: 5.35 }, { kind: "coin", lane: 1, ta: 5.59 });
    return { L: 10.6, swipes: [{ t: 3.05, lane: 2 }, { t: 4.55, lane: 1 }], P, end: 6.35, trayAt: 6.55, stills: [2.0, 4.0, 7.6], card: 8.0 };
  }

  // ================================================================ stage
  class RunStage {
    /** host: element; opts: {kind: 'magnet'|'twin'|'loot', W, H, pipY, level, reduce, card, align} */
    constructor(host, opts) {
      this.opts = Object.assign({ level: 2, reduce: false, W: 1080, H: 966, pipY: 620, align: "xMidYMax slice" }, opts);
      this.kind = this.opts.kind; this.W = this.opts.W; this.H = this.opts.H; this.pipY = this.opts.pipY;
      this.host = host;
      const useCanvas = window.MM_PAINT === "canvas" && window.CanvasPainter;
      this.svg = el("svg", { viewBox: `0 0 ${this.W} ${this.H}`, class: "arena-svg run-svg", preserveAspectRatio: this.opts.align }, useCanvas ? null : host);
      const defs = el("defs", {}, this.svg);
      const cp = el("clipPath", { id: `rclip-${Math.random().toString(36).slice(2)}` }, defs);
      el("rect", { x: 0, y: 0, width: this.W, height: this.H }, cp);
      this.world = el("g", { "clip-path": `url(#${cp.id})` }, this.svg);
      this.track = buildTrack(this.world, this.W, this.H);
      this.painter = useCanvas ? new window.CanvasPainter(this.svg, host, { static: [this.world.querySelector(".track-static")] }) : null;
      this.lWorld = el("g", {}, this.world);
      this.lRing = el("g", {}, this.world);
      this.lPip = el("g", {}, this.world);
      this.lFx = el("g", {}, this.world);
      this.lPieces = el("g", {}, this.world);
      this.lDim = el("rect", { x: 0, y: 0, width: this.W, height: this.H, fill: "#1A161E" }, this.world);
      this.ring = el("image", { preserveAspectRatio: "none" }, this.lRing);
      this.pip = new window.Rig(this.lPip, "pip", { views: ["top"], skin: "classic" });
      this.buildDom();
      this.buildScenario();
    }
    setReduce(on) { this.opts.reduce = !!on; }
    setLevel(l) { this.opts.level = l; this.buildScenario(); }

    // ---------------------------------------------------------------- DOM layer (text)
    buildDom() {
      const d = this.dom = html("div", "runov" + (this.opts.card ? " is-card" : ""), this.host);
      d.style.height = this.H + "px";
      this.hud = null;
      if (!this.opts.card) {
        const hud = html("div", "rhud", d);
        const chip = (cls, icon) => { const c = html("div", "rchip " + cls, hud); html("img", "", c).src = url(icon); c._b = html("b", "", c, "0"); return c; };
        this.hud = { coin: chip("coin", "ui/chrome/icon_coin.svg"), seed: chip("seed", "ui/chrome/icon_seed.svg") };
        // chip centres in stage px (for the pieces): rhud is at top 24, right 16; chips 180 × 128, gap 12
        this.chipAt = { coin: { x: this.W - 16 - 180 - 12 - 90, y: 24 + 64 }, seed: { x: this.W - 16 - 90, y: 24 + 64 } };
      }
      if (this.kind === "twin" && !this.opts.card) this.tally = html("div", "rtally", d);
      if (this.kind === "loot") {
        const tray = this.tray = html("div", "rtray", d);
        tray._pill = html("div", "pill", tray);
        tray._row = html("div", "row", tray);
        tray._note = html("p", "note", tray);
      }
      const fit = () => {
        const cw = this.host.clientWidth, ch = this.host.clientHeight;
        if (!cw || !ch) return;
        const slice = /slice/.test(this.opts.align), s = slice ? Math.max(cw / this.W, ch / this.H) : Math.min(cw / this.W, ch / this.H);
        const ay = /YMax/.test(this.opts.align) ? 1 : /YMin/.test(this.opts.align) ? 0 : 0.5;
        d.style.transform = `translate(${((cw - this.W * s) / 2).toFixed(2)}px, ${((ch - this.H * s) * ay).toFixed(2)}px) scale(${s.toFixed(5)})`;
      };
      this.ro = new ResizeObserver(fit); this.ro.observe(this.host); fit();
    }

    // ---------------------------------------------------------------- scenario + collection
    buildScenario() {
      for (const p of (this.sc ? this.sc.P : [])) { p.gw.remove(); p.gf.remove(); (p.pieces || []).forEach((x) => x.remove()); }
      const lv = this.opts.level;
      const k = this.kind;
      const sc = k === "magnet" ? magnetScript() : k === "twin" ? twinScript(lv) : lootScript();
      this.sc = sc;
      sc.R = k === "magnet" ? magnetR(lv) : magnetR(0);       // the Twin / Loot previews keep Magnet at Lv 0
      sc.swipes.sort((a, b) => a.t - b.t);
      // collection: first moment the pickup overlaps the magnet circle or Pip's body (player.gd:363-376)
      const dt = 1 / 240;
      for (const p of sc.P) {
        p.x = LANES[p.lane];
        p.pr = PICK_R[p.kind];
        p.rar = p.kind === "seed" ? G.rarity[p.type] || 1 : 0;
        p.tc = null;
        for (let t = p.ta - 2.2; t <= p.ta + 1.2; t += dt) {
          if (sc.end != null && t > sc.end) break;
          const y = this.yAt(p, t), px = this.pipX(t);
          if (y < -80) continue;                                   // spawn y -80 (run_controller.gd:39)
          const dx = p.x - px, dy = y - this.pipY;
          const inRing = Math.hypot(dx, dy) <= sc.R + p.pr;
          const inBody = Math.abs(dx) <= BODY.hw + p.pr && Math.abs(dy - BODY.cy) <= BODY.hh + p.pr;
          if (inRing || inBody) { p.tc = t; p.cy0 = y; p.side = Math.sign(dx); break; }
        }
        if (p.tc == null) continue;
        const tx = this.pipX(p.tc), d0 = Math.hypot(p.x - tx, p.cy0 - (this.pipY + ANCHOR_C));
        p.d0 = d0;
        p.tf = lerp(FLY.min, FLY.max, clamp(d0 / FLY.ref));
        p.tTouch = p.tc + p.tf;
        p.ev = p.kind === "coin" ? "coin" : p.twin ? "twin" : "seed";
        p.evLen = EV_LEN[p.ev];
        p.react = p.kind === "coin" ? REACT.coin : p.twin ? REACT.twin : p.rar >= 3 ? REACT.rare : REACT.seed;
        const t0 = p.kind === "coin" ? HUD_T0.coin : p.rar >= 3 ? HUD_T0.rare : HUD_T0.seed;
        p.pieceT = (p.twin ? [0, PIECE_GAP] : [0]).map((g) => p.tTouch + t0 + g);
      }
      // HUD arrivals
      sc.arr = { coin: [], seed: [] };
      for (const p of sc.P) if (p.tc != null) for (const t of p.pieceT) sc.arr[p.kind].push({ t: t + PIECE_SEC, bump: p.twin ? BUMP.twin : BUMP[p.kind] });
      sc.arr.coin.sort((a, b) => a.t - b.t); sc.arr.seed.sort((a, b) => a.t - b.t);
      sc.touches = sc.P.filter((p) => p.tc != null).sort((a, b) => a.tTouch - b.tTouch);
      if (k === "loot") {
        const m = LOOT_MULT[lv], coins = sc.P.filter((p) => p.kind === "coin" && p.tc != null).length, seeds = {};
        for (const p of sc.P) if (p.kind === "seed" && p.tc != null) seeds[p.type] = (seeds[p.type] || 0) + 1;
        sc.loot = { m, coins, seeds, boostedCoins: scaleLootCoins(coins, m), boostedSeeds: scaleLootSeeds(seeds, m) };
        this.fillTray();
      }
      if (this.opts.card && sc.cardAt) sc.card = sc.cardAt(sc);
      // visuals per pickup
      for (const p of sc.P) this.buildPickup(p);
      this.ring.setAttribute("href", ringUrl(sc.R));
      const R = sc.R + 6;
      this.ring.setAttribute("x", -R); this.ring.setAttribute("y", -R);
      this.ring.setAttribute("width", 2 * R); this.ring.setAttribute("height", 2 * R);
      this._hudShown = {};
    }
    /** Pickup y at time t: it scrolls down with the world (stops when the loot run ends). */
    scroll(t) {
      const e = this.sc.end;
      if (e == null || t <= e) return SPEED * t;
      const u = Math.min(t - e, 0.3);                       // the run stops: ease out over 0.3 s
      return SPEED * e + SPEED * (u - (u * u) / 0.6);
    }
    yAt(p, t) { return this.pipY - (SPEED * p.ta - this.scroll(t)); }
    pipLane(t) { let l = 1; for (const s of this.sc.swipes) if (t >= s.t) l = s.lane; return l; }
    pipX(t) {
      let x = LANES[1], from = LANES[1];
      for (const s of this.sc.swipes) {
        if (t < s.t) break;
        from = x; const to = LANES[s.lane];
        const u = seg(t, s.t, s.t + LANE_SEC);
        x = lerp(from, to, quadOut(u));
        if (u < 1) return x;
        x = to;
      }
      return x;
    }

    buildPickup(p) {
      // on the track (world layer)
      const gw = p.gw = el("g", {}, this.lWorld);
      if (p.kind === "coin") {
        p.wShadow = image(gw, "run/pickup_shadow.svg", 64, 18, -32, 40 - 9);
        p.wCoin = image(gw, "run/coin.svg", COIN_PX, COIN_PX);
        p.wEdge = image(gw, "run/coin_edge.svg", COIN_PX, COIN_PX);
      } else {
        const sh = el("g", { transform: "translate(0 34) scale(1.6 1.3)" }, gw); image(sh, "run/pickup_shadow.svg", 64, 18);
        p.wHalo = el("g", {}, gw);
        if (p.rar === 1) el("circle", { r: 54, fill: RDEEP[1], opacity: 0.3 }, p.wHalo);
        else image(p.wHalo, p.rar === 3 ? "run/seed_halo_r3.svg" : "run/seed_halo_r2.svg", p.rar === 3 ? 170 : 150, p.rar === 3 ? 170 : 150);
        image(gw, "run/seed_soil.svg", 112, 52, -56, 18 - 26);
        p.wSap = sapling(gw, p.type);
      }
      // flight + touch (above Pip, z 40)
      const gf = p.gf = el("g", {}, this.lFx);
      p.fRing = image(gf, p.kind === "coin" ? "run/fx_ring_gold.svg" : "run/fx_ring_lav.svg", 128, 128);
      if (p.kind === "coin") {
        p.fCoin = image(gf, "run/coin.svg", COIN_PX, COIN_PX);
        p.fChips = [0, 1, 2].map(() => el("circle", { r: 9, fill: "#FFD56B", stroke: "#2D3436", "stroke-width": 3 }, gf));
      } else {
        p.fSoil = image(gf, "run/seed_soil.svg", 112, 52);
        p.fSapA = sapling(gf, p.type);
        if (p.twin) { p.fSapB = sapling(gf, p.type); p.fX2 = image(gf, "run/fx_x2.svg", 84, 84); }
      }
      // HUD pieces (one per +1: twin = 2)
      p.pieces = (p.pieceT || []).map(() => (p.kind === "coin" ? image(this.lPieces, "ui/chrome/icon_coin.svg", 64, 64) : (() => { const g = el("g", {}, this.lPieces); const s = sapling(g, p.type); s.setAttribute("transform", "scale(0.8) translate(0 30)"); return g; })()));
    }

    // ---------------------------------------------------------------- render
    render(tAbs) {
      const sc = this.sc;
      const t = this.opts.card ? sc.card : ((tAbs % sc.L) + sc.L) % sc.L;
      this.t = t;
      this.apply(t);
      if (this.painter) this.painter.paint();
      return { step: -1 };
    }
    renderStill(i) {
      const sc = this.sc;
      const t = sc.stills[clamp(i, 0, sc.stills.length - 1)];
      this.t = t;
      this.apply(t, true);
      if (this.painter) this.painter.paint();
      return { step: i };
    }

    apply(t, still = false) {
      const sc = this.sc, pipY = this.pipY;
      const scroll = this.scroll(t);
      this.track.move(scroll);
      const px = this.pipX(t), cx = px, cy = pipY + ANCHOR_C;
      // Pip: gallop (stops when the loot run ends) + lane lean + pickup reaction (priority: a lower one cannot cut a higher one)
      const over = [];
      for (const s of sc.swipes) {
        if (t >= s.t && t < s.t + 0.22) over.push({ id: s.lane < this.laneBefore(s) ? "lane_left" : "lane_right", t: t - s.t });
      }
      let cur = null;
      for (const p of sc.touches) {
        if (p.tTouch > t) break;
        if (!cur || p.tTouch >= cur.tTouch + cur.react[2] || p.react[1] >= cur.react[1]) cur = p;
      }
      if (cur && t < cur.tTouch + cur.react[2]) over.push({ id: cur.react[0], t: t - cur.tTouch });
      const gT = sc.end != null && t > sc.end ? 0 : t * GALLOP_K;
      this.pip.pose("run_gallop", gT, { over });
      this.pip.place(px, pipY, 1);
      // magnet ring: rotates 18°/s, pulses to 1.04 in the first 0.1 s of a flight
      let pull = 0;
      for (const p of sc.touches) if (t >= p.tc && t < p.tc + RING.pulseSec) pull = Math.max(pull, 1 - (t - p.tc) / RING.pulseSec);
      const rs = 1 + (RING.pulse - 1) * pull;
      setT(this.ring, `translate(${f2(px)} ${pipY}) rotate(${f2((t * RING.degPerSec) % 360)}) scale(${rs.toFixed(4)})`);
      setO(this.ring, RING.alpha);
      // pickups
      for (const p of sc.P) this.applyPickup(p, t, cx, cy, px);
      // run end dim (loot)
      const dimA = sc.end != null ? 0.5 * seg(t, sc.end + 0.05, sc.end + 0.35) : 0;
      show(this.lDim, dimA > 0.001); setO(this.lDim, dimA);
      this.applyDom(t, still);
    }
    laneBefore(s) { let l = 1; for (const x of this.sc.swipes) { if (x === s) break; l = x.lane; } return l; }

    applyPickup(p, t, cx, cy, px) {
      const onTrack = p.tc == null || t < p.tc;
      const y = this.yAt(p, Math.min(t, p.tc == null ? t : p.tc));
      const ph = p.ta * 1.7;
      // ---- on the track
      const visW = onTrack && y > -140 && y < this.H + 140;
      show(p.gw, visW);
      if (visW) {
        if (p.kind === "coin") {
          // bob 5 px (2.6 rad/s); every 1.6 s a 0.48 s flip (coin_visual.gd:65-93)
          const bob = 5 * Math.sin(2.6 * t + ph), c = (t + ph) % 1.6;
          let sx = 1, edge = false;
          if (c < 0.48) { const cs = Math.abs(Math.cos((2 * Math.PI * c) / 0.48)); sx = Math.max(0.12, cs); edge = cs < 0.25; }
          setT(p.gw, `translate(${p.x} ${f2(y)})`);
          setT(p.wCoin, `translate(0 ${f2(bob)}) scale(${sx.toFixed(3)} 1)`);
          setT(p.wEdge, `translate(0 ${f2(bob)}) scale(${sx.toFixed(3)} 1)`);
          show(p.wCoin, !edge); show(p.wEdge, edge);
        } else {
          // sway ±6° / 1.6 s about the stem base; bob 3 px up only (seed_visual.gd:177-198)
          const sway = 6 * Math.sin((2 * Math.PI * (t + ph)) / 1.6), bob = -3 * Math.abs(Math.sin(2.4 * (t + ph)));
          setT(p.gw, `translate(${p.x} ${f2(y)})`);
          setT(p.wSap, `translate(0 ${f2(bob + 20)}) rotate(${f2(sway)}) translate(0 -20)`);
          const hr = p.rar === 1 ? 24 : p.rar === 2 ? 40 : -30, hp = p.rar === 3 ? 0.05 : p.rar === 2 ? 0.04 : 0.03, hs = p.rar === 1 ? 1 : 1;
          setT(p.wHalo, `rotate(${f2((t * hr) % 360)}) scale(${(hs * (1 + hp * Math.sin((2 * Math.PI * t) / 1.6))).toFixed(4)})`);
        }
      }
      // ---- flight + touch
      const inFx = p.tc != null && t >= p.tc && t < p.tTouch + p.evLen;
      show(p.gf, inFx);
      if (inFx) {
        if (t < p.tTouch) {
          // fly to C: quad in, arc 0.22·d to the pickup's side, scale 1 -> 0.85, homing on Pip
          const u = (t - p.tc) / p.tf, q = quadIn(u);
          const sx = p.x, sy = p.cy0, tx = cx, ty = cy;
          let vx = tx - sx, vy = ty - sy; const vl = Math.hypot(vx, vy) || 1; vx /= vl; vy /= vl;
          let nx = -vy, ny = vx; if (p.side && nx * p.side < 0) { nx = -nx; ny = -ny; }
          const b = p.side ? FLY.arc * p.d0 * Math.sin(Math.PI * u) : 0;
          const x = lerp(sx, tx, q) + nx * b, yy = lerp(sy, ty, q) + ny * b, s = lerp(1, FLY.endScale, u);
          setT(p.gf, `translate(${f2(x)} ${f2(yy)}) scale(${s.toFixed(3)})`);
          show(p.fRing, false);
          if (p.kind === "coin") { show(p.fCoin, true); setT(p.fCoin, ""); setO(p.fCoin, 1); p.fChips.forEach((c) => show(c, false)); }
          else {
            show(p.fSoil, true); setT(p.fSoil, "translate(0 18)"); setO(p.fSoil, 1);
            show(p.fSapA, true); setT(p.fSapA, `rotate(${f2(-8 * Math.sin(Math.PI * u))})`); setO(p.fSapA, 1);
            if (p.fSapB) { show(p.fSapB, false); show(p.fX2, false); }
          }
        } else this.applyTouch(p, t - p.tTouch, cx, cy);
      }
      // ---- pieces to the HUD chip (straight, sine in, scale -> 0.7)
      if (p.pieces.length) {
        const chip = this.chipAt && this.chipAt[p.kind];
        p.pieces.forEach((g, i) => {
          const t0 = p.pieceT[i], u = (t - t0) / PIECE_SEC;
          const on = chip && u >= 0 && u < 1;
          show(g, on);
          if (!on) return;
          const fx = cx, fy = cy - 40, e = sineIn(u);
          setT(g, `translate(${f2(lerp(fx, chip.x, e))} ${f2(lerp(fy, chip.y, e))}) scale(${lerp(1, 0.7, u).toFixed(3)})`);
        });
      }
    }

    /** Touch events at C (pickup_fx.json coin_n1 / seed_r1 / seed_r1_twin), lt = time since touch. */
    applyTouch(p, lt, cx, cy) {
      setT(p.gf, `translate(${f2(cx)} ${f2(cy)})`);
      if (p.kind === "coin") {
        // squash 1.25 × 0.75, flip to the edge by 0.07, gone at 0.12, drops 12 px
        const on = lt < 0.12;
        show(p.fCoin, on);
        if (on) {
          const sq = lt < 0.05 ? [lerp(1, 1.25, lt / 0.05), lerp(1, 0.75, lt / 0.05)] : [lerp(1.25, 0.12, seg(lt, 0.05, 0.12)), 0.75];
          setT(p.fCoin, `translate(0 ${f2(12 * seg(lt, 0, 0.12))}) scale(${sq[0].toFixed(3)} ${sq[1].toFixed(3)})`);
          setO(p.fCoin, 1 - seg(lt, 0.07, 0.12));
        }
        // gold ring 0.3 -> 1, fades, 0.03-0.26
        const ru = seg(lt, 0.03, 0.26); show(p.fRing, lt >= 0.03 && lt < 0.26);
        setT(p.fRing, `scale(${lerp(0.3, 1, cubicOut(ru)).toFixed(3)})`); setO(p.fRing, 1 - ru);
        // 3 gold chips fly out ~64 px
        p.fChips.forEach((c, i) => {
          const a = ((-150 + 60 * i) * Math.PI) / 180, d = 64 * quadOut(seg(lt, 0, 0.3));
          show(c, lt < EV_LEN.coin);
          c.setAttribute("cx", f2(Math.cos(a) * d)); c.setAttribute("cy", f2(Math.sin(a) * d));
          setO(c, 1 - seg(lt, 0.2, 0.38));
        });
        return;
      }
      // seed / twin: sapling squash, grows to 1.12, shrinks to 0.45 and drops 58 px into the soil
      const sap = (g, d, dir, xTo, fadeA, fadeB) => {
        const l = lt - d;
        if (l >= fadeB || l < -1e-6) { show(g, l < 0 && d > 0); if (l < 0) setT(g, ""); return; }
        show(g, true);
        let sx, sy;
        if (l < 0.05) { sx = lerp(1, 0.82, l / 0.05); sy = lerp(1, 1.28, l / 0.05); }
        else if (l < 0.16) { const f = seg(l, 0.05, 0.16); sx = lerp(0.82, 1.12, f); sy = lerp(1.28, 1.12, f); }
        else { const f = seg(l, 0.16, 0.28); sx = sy = lerp(1.12, 0.45, f); }
        const m = seg(l, 0.06, 0.26);
        setT(g, `translate(${f2(xTo * quadOut(m))} ${f2(58 * quadIn(seg(l, 0.06, 0.28)))}) rotate(${f2(dir * 20 * quadOut(m))}) scale(${sx.toFixed(3)} ${sy.toFixed(3)})`);
        setO(g, 1 - seg(l, fadeA, fadeB));
      };
      if (p.twin) { sap(p.fSapA, 0, -1, -24, 0.24, 0.28); sap(p.fSapB, 0.04, 1, 24, 0.24, 0.28); }
      else sap(p.fSapA, 0, -1, 0, 0.24, 0.28);
      show(p.fSoil, lt < 0.3);
      setT(p.fSoil, `translate(0 18) scale(${lerp(1.14, 0.55, seg(lt, 0, 0.28)).toFixed(3)})`); setO(p.fSoil, 1 - seg(lt, 0.2, 0.3));
      const r0 = p.twin ? 0.26 : 0.24, r1 = p.twin ? 0.38 : 0.36, ru = seg(lt, r0, r1);
      show(p.fRing, lt >= r0 && lt < r1);
      setT(p.fRing, `translate(0 ${ANCHOR_B - ANCHOR_C}) scale(${lerp(0.3, 0.8, ru).toFixed(3)})`); setO(p.fRing, 1 - ru);
      if (p.fX2) {
        // x2 stamp at C + (0, -64 -> -84): back out in by 0.18, holds, quad in out by 0.38; rotation -20 -> 0
        const on = lt >= 0.08 && lt < 0.38;
        show(p.fX2, on);
        if (on) {
          const inU = seg(lt, 0.08, 0.18), outU = seg(lt, 0.30, 0.38);
          const s = backOut(inU) * (1 - quadIn(outU)), y = lerp(-64, -84, backOut(seg(lt, 0.08, 0.38)));
          setT(p.fX2, `translate(0 ${f2(y)}) rotate(${f2(-20 * (1 - backOut(inU)))}) scale(${Math.max(0.001, s).toFixed(3)})`);
        }
      }
    }

    // ---------------------------------------------------------------- DOM (HUD, tally, tray)
    applyDom(t, still) {
      const sc = this.sc;
      const val = (arr) => { let n = 0, bump = 1; for (const a of arr) { if (a.t <= t) { n++; const l = t - a.t; if (!still && l < BUMP.up + BUMP.down) bump = l < BUMP.up ? lerp(1, a.bump, quadOut(l / BUMP.up)) : lerp(a.bump, 1, backOut((l - BUMP.up) / BUMP.down)); } } return [n, bump]; };
      if (this.hud) {
        for (const k of ["coin", "seed"]) {
          const [n, b] = val(sc.arr[k]), c = this.hud[k];
          if (c._n !== n) { c._n = n; c._b.textContent = String(n); }
          const sv = b === 1 ? "" : b.toFixed(3);
          if (c._s !== sv) { c._s = sv; c.style.scale = sv; }
        }
      }
      if (this.tally) {
        let seeds = 0, pairs = 0;
        for (const p of sc.touches) if (p.tTouch <= t) { seeds++; if (p.twin) pairs++; }
        const txt = `<b>${pairs}</b> ${pairs === 1 ? "pair" : "pairs"} in <b>${seeds}</b> ${seeds === 1 ? "seed" : "seeds"}`;
        if (this.tally._t !== txt) { this.tally._t = txt; this.tally.innerHTML = txt; }
      }
      if (this.tray) {
        const a = seg(t, sc.trayAt - 0.2, sc.trayAt);
        const on = t >= sc.trayAt - 0.2;
        if (this.tray._on !== on) { this.tray._on = on; this.tray.style.display = on ? "" : "none"; }
        if (on) {
          this.tray.style.opacity = a >= 1 ? "" : a.toFixed(3);
          // chips pop 0.6 -> 1 BACK OUT + fade, 0.24 s, 0.09 s apart (ui_popups.gd:104-108, 299-312)
          this.tray._chips.forEach((c, i) => {
            const u = seg(t, sc.trayAt + i * 0.09, sc.trayAt + i * 0.09 + 0.24);
            const s = still || this.opts.reduce ? 1 : lerp(0.6, 1, backOut(u));
            const sv = u >= 1 || still ? "" : s.toFixed(3), ov = u >= 1 || still ? "" : u.toFixed(3);
            if (c._s !== sv) { c._s = sv; c.style.scale = sv; }
            if (c._o !== ov) { c._o = ov; c.style.opacity = ov; }
          });
        }
      }
    }
    fillTray() {
      const L = this.sc.loot, tray = this.tray;
      tray._pill.textContent = lootPill(L.m);
      tray._row.innerHTML = "";
      const chip = (iconHtml, n, raw) => {
        const c = html("div", "rc", tray._row);
        html("div", "i", c, iconHtml);
        html("b", "", c, String(n));
        html("small", "", c, raw === n ? "&nbsp;" : `from ${raw}`);
        return c;
      };
      const chips = [chip(`<img src="${url("ui/chrome/icon_coin.svg")}" alt="">`, L.boostedCoins, L.coins)];
      for (const id of Object.keys(L.seeds)) chips.push(chip(`<img class="sap" src="${window.flowerUrl(id, 1)}" alt="">`, L.boostedSeeds[id], L.seeds[id]));
      tray._chips = chips;
      const tot = Object.values(L.seeds).reduce((a, b) => a + b, 0), totB = Object.values(L.boostedSeeds).reduce((a, b) => a + b, 0);
      tray._note.innerHTML = `This run: <b>${L.coins}</b> coins, <b>${tot}</b> seeds · with ×${+L.m.toFixed(2)}: <b>${L.boostedCoins}</b> and <b>${totB}</b>`;
    }
  }
  window.RunStage = RunStage;
})();
