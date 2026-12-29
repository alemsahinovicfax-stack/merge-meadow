/* Arena preview scenes for the Boosters mockup.
 *
 * Everything is a pure function of time: stage.render(t) draws the scene at loop time t, so the
 * same code drives the live prototype and the frame-exact PNG / video capture.
 *
 * Sizes are real Arena game px (base 1080 wide): seed chip r 67.2 (48 × 1.4), T1 flower box 80,
 * T2 88, T3 140, Merge Hint frame 156 / arm 40 / ink 18 / band 10, Muncher speed 110.5 px/s,
 * eat 0.5 s, auto merge aim 0.25 s + flight 0.32 + d/2400 (≤ 0.55) s, S-arc 18 % (≤ 48 px).
 * Sources: arena_seed_chip.gd, arena_chip_draw.gd, ui_arena.gd, merge_hint_mark.gd,
 * arena_auto_merge.gd, game_state.gd (ARENA_PEST_*), boost-auto-merge.md.
 */
(function () {
  "use strict";
  const NS = "http://www.w3.org/2000/svg";
  const G = window.GAME;

  // ---------- small helpers ----------
  const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
  const lerp = (a, b, f) => a + (b - a) * f;
  const seg = (t, a, b) => clamp((t - a) / Math.max(1e-6, b - a));
  const E = {
    linear: (x) => x,
    cubicOut: (x) => 1 - Math.pow(1 - x, 3),
    cubicIn: (x) => x * x * x,
    cubicInOut: (x) => (x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2),
    sineInOut: (x) => -(Math.cos(Math.PI * x) - 1) / 2,
    quadOut: (x) => 1 - (1 - x) * (1 - x),
    backOut: (x, s = 1.70158) => 1 + (s + 1) * Math.pow(x - 1, 3) + s * Math.pow(x - 1, 2),
    // critically-damped-ish spring, settles at x = 1
    spring: (x, z = 0.72, w = 14) => {
      const t = x * 0.6;
      const wd = w * Math.sqrt(1 - z * z);
      return 1 - Math.exp(-z * w * t) * (Math.cos(wd * t) + (z * w / wd) * Math.sin(wd * t));
    },
  };
  window.EASE = E;

  function el(tag, attrs, parent) {
    const n = document.createElementNS(NS, tag);
    if (attrs) for (const k in attrs) n.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(n);
    return n;
  }
  const flowerUrl = (type, tier) => {
    const key = `${type}_t${tier}`;
    const txt = G.flowers[key];
    if (!txt) return "";
    const u = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(txt);
    if (window.MM && window.MM.preload) window.MM.preload(u);
    return u;
  };
  const flowerSize = (type, tier) => {
    const m = /width="([0-9.]+)"[^>]*height="([0-9.]+)"/.exec(G.flowers[`${type}_t${tier}`] || "");
    return m ? [parseFloat(m[1]), parseFloat(m[2])] : [1, 1];
  };
  /** <image> of a cropped flower whose longer side = box, centred on 0,0 */
  function flowerImage(parent, type, tier, box) {
    const [w, h] = flowerSize(type, tier);
    const s = box / Math.max(w, h);
    return el("image", { href: flowerUrl(type, tier), x: (-w * s / 2).toFixed(2), y: (-h * s / 2).toFixed(2),
      width: (w * s).toFixed(2), height: (h * s).toFixed(2), preserveAspectRatio: "none" }, parent);
  }
  window.flowerUrl = flowerUrl;
  window.flowerImage = flowerImage;

  // ---------- colours (ui_palette.gd, ui_arena.gd, ui_arena_v2.gd) ----------
  const C = {
    ink: "#2D3436", seedBase: "#2D3436", well: "#22342A", wellEdge: "#16211B",
    shadow: "rgba(20,32,26,0.42)", shadowDrag: "rgba(20,32,26,0.34)",
    hintRing: "#FFF8F0", hintInk: "rgba(45,52,54,0.85)", flash: "#FFF5D1",
    markBand: "#DCF5EC", mint: "#7FC9AC", cream: "#FFF8F0",
    rbg: { 1: "#B8D4F0", 2: "#DCC2FB", 3: "#FFDB80" },
    rdeep: { 1: "#3F86D1", 2: "#8A56D6", 3: "#E0A21C" },
  };
  const CHIP_R = 67.2;
  // Game motion (the game is the model): arena_seed_chip.gd, merge_arena_controller.gd, arena_auto_merge_badge.gd
  const POUR_SEC = 0.42, POUR_START_SCALE = 0.6, POUR_STAGGER = 0.04;            // chip:32-33, mac:61
  const VAC_SEC = 0.38, VAC_STAGGER = 0.05, VAC_END_SCALE = 0.34;                 // mac:54-56
  const VAC_LEAD = 0.9;          // the vacuum starts this long before the loop ends (all seeds back in time)
  const T3_RING = { r: 124, w: 12, from: 0.4, to: 1.9, sec: 0.22, alpha: 0.75 };  // mac:62-66 (260 px, 12 px ring)
  const T3_FLY_SEC = 0.52, T3_FLY_END_SCALE = 0.45;                               // mac:67-68
  const CRYSTAL_EXIT = { x: 120, y: 90 };                                         // ui_arena.gd:87 (from the top-right)
  const BADGE_POP = { peak: 1.12, sec: 0.18 };                                    // arena_auto_merge_badge.gd:18-19
  const PAINT = new URLSearchParams(location.search).get("paint") || "canvas";
  window.MM_PAINT = PAINT;
  const FIELD_REAL_H = 1589;

  // ---------- meadow (Country Bloom recipe; colours sampled from the live Arena) ----------
  function buildMeadow(parent, W, H, opt = {}) {
    const g = el("g", { class: "meadow" }, parent);
    const y0 = opt.yOffset || 0; // shift the real field up (cards show a strip lower down)
    el("rect", { x: 0, y: 0, width: W, height: H, fill: "#EEF6E6" }, g);
    const wave = (yPct, amp, phase, fill) => {
      const yy = (yPct / 100) * FIELD_REAL_H - y0;
      let d = `M -10 ${H + 10} L -10 ${yy}`;
      for (let x = 0; x <= W + 20; x += 40) {
        const y = yy + Math.sin((x / W) * Math.PI * 2.2 + phase) * amp + Math.sin((x / W) * Math.PI * 5.1 + phase * 2) * amp * 0.35;
        d += ` L ${x} ${y.toFixed(1)}`;
      }
      d += ` L ${W + 10} ${H + 10} Z`;
      el("path", { d, fill }, g);
    };
    wave(10.4, 22, 0.6, "#D3E7C0");
    wave(15.2, 16, 2.1, "#C3DDA8");
    // pasture + mown stripes
    const pTop = (19 / 100) * FIELD_REAL_H - y0;
    wave(19, 8, 4.0, "#B4D497");
    const stripe = 132;
    for (let i = 0, y = pTop + 70; y < H + stripe; i++, y += stripe) {
      if (i % 2 === 0) el("rect", { x: 0, y: y.toFixed(1), width: W, height: stripe, fill: "#A9CD8C" }, g);
    }
    // fence on the ridge (scatter "fence": 14 posts, y 16.9 %)
    const fy = (16.9 / 100) * FIELD_REAL_H - y0;
    if (fy > -60 && fy < H) {
      el("rect", { x: 0, y: fy - 22, width: W, height: 7, fill: "#DCCDB0" }, g);
      el("rect", { x: 0, y: fy - 4, width: W, height: 7, fill: "#DCCDB0" }, g);
      for (let i = 0; i < 14; i++) {
        const x = (i + 0.5) * (W / 14);
        el("rect", { x: x - 5, y: fy - 42, width: 10, height: 46, rx: 4, fill: "#F4EAD6" }, g);
      }
    }
    // tufts, little clovers and stones (deterministic scatter)
    let s = opt.seed || 7;
    const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
    const tuft = (x, y, k) => {
      const p = `M ${x - 18 * k} ${y} L ${x - 10 * k} ${y - 30 * k} L ${x - 4 * k} ${y} L ${x + 2 * k} ${y - 40 * k} L ${x + 8 * k} ${y} L ${x + 16 * k} ${y - 26 * k} L ${x + 20 * k} ${y} Z`;
      el("path", { d: p, fill: "#97C07C" }, g);
    };
    const clover = (x, y, k) => {
      for (const [dx, dy] of [[-7, -4], [7, -4], [0, 6]]) el("circle", { cx: x + dx * k, cy: y + dy * k, r: 8 * k, fill: "#9AC583" }, g);
    };
    const n = Math.round((W * H) / 52000);
    for (let i = 0; i < n; i++) {
      const x = rnd() * W, y = pTop + 60 + rnd() * (H - pTop - 60);
      const k = 0.8 + rnd() * 0.6;
      const r = rnd();
      if (r < 0.5) tuft(x, y, k); else if (r < 0.85) clover(x, y, k);
      else el("ellipse", { cx: x, cy: y, rx: 22 * k, ry: 12 * k, fill: "#C9D6BF" }, g);
    }
    return g;
  }
  window.buildMeadow = buildMeadow;

  // ---------- seed chip ----------
  class ChipView {
    constructor(parent, type, tier) {
      this.g = el("g", { class: "chip" }, parent);
      this.type = type; this.tier = 0;
      this.setTier(tier);
    }
    setTier(tier) {
      if (tier === this.tier) return;
      this.tier = tier;
      while (this.g.firstChild) this.g.removeChild(this.g.firstChild);
      const rar = G.rarity[this.type] || 1;
      this.ringG = null;
      if (tier >= 3) {
        this.body = el("g", {}, this.g);
        // soft drop so the bloom sits on the grass
        el("ellipse", { cx: 0, cy: 60, rx: 46, ry: 12, fill: "rgba(20,32,26,0.22)" }, this.body);
        flowerImage(this.body, this.type, 3, 140);
        this.shadow = null;
        return;
      }
      const R = CHIP_R;
      this.ringG = el("g", { class: "ring" }, this.g);
      this.body = el("g", {}, this.g);
      if (tier === 1) {
        el("circle", { r: R + 4, fill: C.seedBase }, this.body);
        this.shadow = el("circle", { r: R, cy: 6, fill: C.shadow }, this.body);
        el("circle", { r: R - 1.5, fill: C.rbg[rar], stroke: C.rdeep[rar], "stroke-width": 3 }, this.body);
        el("circle", { r: R - 8 - 1, fill: C.well, stroke: C.wellEdge, "stroke-width": 2 }, this.body);
        flowerImage(this.body, this.type, 1, 80);
      } else {
        const sq = (inset, rx, attrs) => el("rect", Object.assign({ x: -R + inset, y: -R + inset, width: 2 * (R - inset), height: 2 * (R - inset), rx }, attrs), this.body);
        sq(-4, 42, { fill: C.seedBase });
        this.shadow = sq(0, 38, { fill: C.shadow, transform: "translate(0 6)" });
        sq(1.5, 36.5, { fill: C.rbg[rar], stroke: C.rdeep[rar], "stroke-width": 3 });
        sq(11 + 1, 26, { fill: C.well, stroke: C.wellEdge, "stroke-width": 2 });
        sq(5 + 1, 32, { fill: "none", stroke: C.rdeep[rar], "stroke-width": 2 });
        flowerImage(this.body, this.type, 2, 88);
      }
      // rings (pulse / partner / merge) — drawn under the body edge like the game
      const mk = (grow, w) => {
        const g = el("g", {}, this.ringG);
        if (tier === 1) {
          el("circle", { r: R + grow + 1.5, fill: "none", stroke: C.hintInk, "stroke-width": 3 }, g);
          el("circle", { r: R + grow - w / 2, fill: "none", stroke: C.hintRing, "stroke-width": w }, g);
        } else {
          const rr = (gr, sw, col) => el("rect", { x: -R - gr + sw / 2, y: -R - gr + sw / 2, width: 2 * (R + gr) - sw, height: 2 * (R + gr) - sw, rx: 38 + gr - sw / 2, fill: "none", stroke: col, "stroke-width": sw }, g);
          rr(grow + 3, 3, C.hintInk);
          rr(grow, w, C.hintRing);
        }
        g.style.display = "none";
        return g;
      };
      this.rPulse = mk(10, 12);
      this.rPartner = mk(12, 14);
      this.rMerge = el("circle", { r: R + 26 - 5, fill: "none", stroke: C.flash, "stroke-width": 10 }, this.ringG);
      this.rMerge.style.display = "none";
      // chomp wedge (being eaten)
      this.chomp = el("path", { d: `M ${R + 4} ${-R + 30} h -27 a 27 27 0 1 0 27 27 z`, fill: "#FFCCD5", stroke: "#E89AAA", "stroke-width": 3 }, this.body);
      this.chomp.style.display = "none";
    }
    /** s: {x,y,scale,rot,alpha,drag,ring:'pulse'|'partner'|null,ringA,mergeA,chomp,visible} */
    update(s) {
      if (!s.visible) { this.g.style.display = "none"; return; }
      this.g.style.display = "";
      this.setTier(s.tier);
      this.g.setAttribute("transform", `translate(${s.x.toFixed(2)} ${s.y.toFixed(2)}) rotate(${(s.rot || 0).toFixed(2)}) scale(${(s.scale ?? 1).toFixed(4)})`);
      this.g.style.opacity = s.alpha < 0.999 ? s.alpha.toFixed(3) : "";
      if (this.tier >= 3) return;
      if (this.shadow) {
        const dy = s.drag ? 18 : 6;
        if (this.tier === 1) { this.shadow.setAttribute("cy", dy); } else { this.shadow.setAttribute("transform", `translate(0 ${dy})`); }
        this.shadow.setAttribute("fill", s.drag ? C.shadowDrag : C.shadow);
      }
      this.rPulse.style.display = s.ring === "pulse" ? "" : "none";
      this.rPartner.style.display = s.ring === "partner" ? "" : "none";
      const ra = s.ringA ?? 1;
      this.rPulse.style.opacity = ra.toFixed(3);
      this.rPartner.style.opacity = ra.toFixed(3);
      const ma = s.mergeA || 0;
      this.rMerge.style.display = ma > 0.01 ? "" : "none";
      this.rMerge.setAttribute("stroke-opacity", (0.55 * ma).toFixed(3));
      this.chomp.style.display = s.chomp ? "" : "none";
    }
  }

  // ---------- Merge Hint mark (four L brackets) ----------
  function buildMark(parent) {
    const g = el("g", { class: "hint-mark" }, parent);
    const h = 78, arm = 40;
    for (const [w, col] of [[18, C.ink], [10, C.markBand]]) {
      for (const sx of [-1, 1]) for (const sy of [-1, 1]) {
        const cx = sx * h, cy = sy * h;
        el("path", { d: `M ${cx - sx * arm} ${cy} L ${cx} ${cy} L ${cx} ${cy - sy * arm}`, fill: "none", stroke: col, "stroke-width": w, "stroke-linecap": "round", "stroke-linejoin": "round" }, g);
      }
    }
    g.style.display = "none";
    return g;
  }

  // ---------- finger ----------
  function buildFinger(parent) {
    const g = el("g", { class: "finger" }, parent);
    const inner = el("g", { transform: "rotate(-24)" }, g);
    const fill = "#FFF8F0", ink = C.ink, sw = 6;
    el("rect", { x: -32, y: 70, width: 100, height: 104, rx: 40, fill, stroke: ink, "stroke-width": sw }, inner);
    el("path", { d: "M -28 150 Q 18 182 64 148 L 64 160 Q 18 196 -28 162 Z", fill: "#F1E2CF" }, inner);
    for (const [x, y] of [[30, 78], [52, 96], [62, 122]]) el("circle", { cx: x, cy: y, r: 20, fill, stroke: ink, "stroke-width": sw }, inner);
    el("rect", { x: -17, y: 0, width: 36, height: 118, rx: 18, fill, stroke: ink, "stroke-width": sw }, inner);
    el("path", { d: "M -9 16 Q 1 8 11 16", fill: "none", stroke: "#F1C7CF", "stroke-width": 5, "stroke-linecap": "round" }, inner);
    el("ellipse", { cx: -34, cy: 118, rx: 18, ry: 32, transform: "rotate(-18 -34 118)", fill, stroke: ink, "stroke-width": sw }, inner);
    g.style.display = "none";
    return g;
  }

  // ---------- Auto Merge badge (76 px, ring #7FC9AC) ----------
  function buildBadge(parent) {
    const g = el("g", { class: "am-badge" }, parent);
    const R = 38;
    el("circle", { r: R + 2, fill: C.ink }, g);
    el("circle", { r: R - 2, fill: "#FFFFFF" }, g);
    el("circle", { r: R - 6, fill: "none", stroke: "#E4F2EC", "stroke-width": 8 }, g);
    const arc = el("circle", { r: R - 6, fill: "none", stroke: C.mint, "stroke-width": 8, "stroke-linecap": "round", transform: "rotate(-90)", "stroke-dasharray": `0 999` }, g);
    el("circle", { r: R - 10.5, fill: "none", stroke: C.ink, "stroke-width": 1.5, opacity: 0.35 }, g);
    el("image", { href: window.svgUrl("ui/arena/icon_auto_merge.svg"), x: -25, y: -25, width: 50, height: 50 }, g);
    return { g, arc, circ: 2 * Math.PI * (R - 6) };
  }

  // ---------- Muncher simulation (pre-computed timeline) ----------
  const PEST_SPEED = 110.5, EAT_R = 36, EAT_SEC = 0.5;
  function dirOf(dx, dy) {
    if (Math.abs(dx) >= 0.8 * Math.abs(dy)) return dx < 0 ? "left" : "right";
    return dy > 0 ? "down" : "up";
  }
  /** plan: start {x,y}; targets: [seedId...]; freezes: [[t0,t1]...]; seeds: map id → {x,y};
   *  blocked(id, t) → true if the seed is gone (merged) at t. Returns sampler(t) and eat log. */
  function simulateMuncher(start, targets, freezes, seedPos, L, opts = {}) {
    const dt = 1 / 120;
    const samples = [];
    let x = start.x, y = start.y, dir = opts.dir || "right";
    let state = "hunt", stateT0 = 0, ti = 0, eatT0 = 0;
    const eats = {};
    const sfx = [];      // arena_pest.gd: chomp at bite 1 and half-way (:272, :281), freeze (:508), thaw (:206), yawn (:511)
    let lastDirChange = -1;
    for (let t = 0; t <= L + 1e-6; t += dt) {
      const fz = freezes.find((f) => t >= f[0] && t < f[1]);
      if (fz) {
        if (state !== "frozen") { state = "frozen"; stateT0 = fz[0]; sfx.push([fz[0], "muncher_freeze"]); }
      } else if (state === "frozen") {
        state = ti < targets.length ? "hunt" : "doze"; stateT0 = t;
        sfx.push([t, "muncher_thaw"]);
        if (state === "doze") sfx.push([t, "muncher_yawn"]);
      }
      // a bite that would not end before the vacuum is not started: the Muncher dozes off instead
      if (state === "hunt" && opts.until != null && t + EAT_SEC > opts.until) { state = "doze"; stateT0 = t; sfx.push([t, "muncher_yawn"]); }
      if (state === "hunt") {
        const id = targets[ti];
        if (id === undefined) { state = "doze"; stateT0 = t; sfx.push([t, "muncher_yawn"]); }
        else {
          const p = seedPos(id, t);
          if (!p) { ti++; }
          else {
            const dx = p.x - x, dy = p.y - y, d = Math.hypot(dx, dy);
            if (d <= EAT_R * 0.35) {
              state = "eat"; stateT0 = t; eatT0 = t; eats[id] = [t, t + EAT_SEC, dir];
              sfx.push([t, "muncher_chomp"], [t + EAT_SEC * 0.5, "muncher_chomp"]);
            }
            else {
              const nd = dirOf(dx, dy);
              if (nd !== dir && t - lastDirChange > 0.2) { dir = nd; lastDirChange = t; }
              const step = Math.min(d, PEST_SPEED * dt);
              x += (dx / d) * step; y += (dy / d) * step;
            }
          }
        }
      } else if (state === "eat") {
        if (t - eatT0 >= EAT_SEC) {
          ti++; state = ti < targets.length ? "hunt" : "doze"; stateT0 = t;
          if (state === "doze") sfx.push([t, "muncher_yawn"]);
        }
      }
      samples.push({ x, y, dir, state, t0: stateT0 });
    }
    const sampler = (t) => samples[clamp(Math.round(t / dt), 0, samples.length - 1)];
    return { sampler, eats, sfx };
  }
  function muncherPose(rig, s, t, reduce) {
    const lt = t - s.t0;
    rig.flipX = s.dir === "left";
    const side = s.dir === "left" || s.dir === "right";
    if (reduce && s.state !== "frozen") {
      // Reduce motion: no bobbing walk; a calm hunt pose (first key only)
      rig.pose(side ? "m_hunt_side" : s.dir === "up" ? "m_hunt_back" : "m_hunt_front", 0);
      return;
    }
    switch (s.state) {
      case "hunt": rig.pose(side ? "m_hunt_side" : s.dir === "up" ? "m_hunt_back" : "m_hunt_front", t); break;
      case "eat": rig.pose(side ? "m_eat_side" : "m_eat_front", lt); break;
      case "frozen": {
        rig.flipX = false;
        const dur = s.dur || 1.0;
        if (lt < 0.18) rig.pose("m_freeze", lt);
        else if (lt < dur - 0.25) rig.pose("m_frozen", lt - 0.18);
        else rig.pose("m_thaw", lt - (dur - 0.25));
        break;
      }
      case "doze": rig.flipX = false; if (lt < 0.9) rig.pose("m_doze", lt); else rig.pose("m_sleep_spot", lt - 0.9); break;
      default: rig.pose("m_hunt_front", 0);
    }
  }

  // =====================================================================================
  //  Stage
  // =====================================================================================
  class ArenaStage {
    /** host: element; opts: {kind: 'hint'|'auto'|'card-hint'|'card-auto', W, H, level, reduce} */
    constructor(host, opts) {
      this.opts = Object.assign({ level: 2, reduce: false }, opts);
      this.kind = this.opts.kind;
      this.W = this.opts.W; this.H = this.opts.H;
      // canvas (default): the SVG below is only the scene model, js/paint.js draws it into one <canvas>;
      // ?paint=svg puts the SVG itself in the page (the old way, kept for A/B in tools/bench.py)
      const useCanvas = PAINT === "canvas" && window.CanvasPainter;
      this.svg = el("svg", { viewBox: `0 0 ${this.W} ${this.H}`, class: "arena-svg", preserveAspectRatio: this.opts.align || "xMidYMax slice" }, useCanvas ? null : host);
      const defs = el("defs", {}, this.svg);
      const cp = el("clipPath", { id: `clip-${Math.random().toString(36).slice(2)}` }, defs);
      el("rect", { x: 0, y: 0, width: this.W, height: this.H }, cp);
      this.world = el("g", { "clip-path": `url(#${cp.id})` }, this.svg);
      const meadow = buildMeadow(this.world, this.W, this.H, { yOffset: this.opts.meadowY || 0, seed: this.opts.meadowSeed || 11 });
      this.painter = useCanvas ? new window.CanvasPainter(this.svg, host, { static: [meadow] }) : null;
      this.lChips = el("g", {}, this.world);
      this.lMark = el("g", {}, this.world);
      this.lChars = el("g", {}, this.world);
      this.lDrag = el("g", {}, this.world);
      this.lFx = el("g", {}, this.world);
      this.lFinger = el("g", {}, this.world);
      this.build();
    }

    setReduce(on) { this.opts.reduce = !!on; }
    setLevel(l) { this.opts.level = l; this.buildScenario(); }

    build() {
      this.chips = {};
      this.mark = buildMark(this.lMark);
      this.finger = buildFinger(this.lFinger);
      this.ripple = el("g", {}, this.lFx);
      this.rip1 = el("circle", { r: 30, fill: "none", stroke: C.cream, "stroke-width": 8 }, this.ripple);
      this.rip2 = el("circle", { r: 34, fill: "none", stroke: C.ink, "stroke-width": 2.5 }, this.ripple);
      this.ripple.style.display = "none";
      // T3 ring (mac:1847 _play_t3_moment): 260 px, 12 px, FLASH, scale 0.4 -> 1.9 and alpha 0.75 -> 0, CUBIC OUT 0.22 s
      this.flash = el("circle", { r: T3_RING.r, fill: "none", stroke: C.flash, "stroke-width": T3_RING.w }, this.lFx);
      this.flash.style.display = "none";
      this.vortex = el("g", {}, this.lFx);
      this.vArcs = [];
      for (let i = 0; i < 2; i++) {
        const g = el("g", {}, this.vortex);
        const sh = el("path", { fill: "none", stroke: "rgba(45,52,54,0.22)", "stroke-width": 12, "stroke-linecap": "round" }, g);
        const m = el("path", { fill: "none", stroke: C.mint, "stroke-width": 11, "stroke-linecap": "round" }, g);
        const w = el("path", { fill: "none", stroke: "#FFFFFF", "stroke-width": 5, "stroke-linecap": "round" }, g);
        this.vArcs.push([sh, m, w]);
      }
      this.vortex.style.display = "none";
      this.flyer = el("g", {}, this.lFx);
      this.flyer.style.display = "none";
      this.buildScenario();
    }

    // ------------------------------------------------------------------ scenarios
    buildScenario() {
      // wipe old chips + characters
      for (const k in this.chips) this.chips[k].g.remove();
      this.chips = {};
      while (this.lChars.firstChild) this.lChars.removeChild(this.lChars.firstChild);
      this.muncher = null; this.pip = null; this.badge = null;
      const k = this.kind;
      if (k === "hint") this.sc = this.hintScenario();
      else if (k === "auto") this.sc = this.autoScenario();
      else if (k === "card-hint") this.sc = this.cardHint();
      else if (k === "card-auto") this.sc = this.cardAuto();
      for (const s of this.sc.seeds) this.chips[s.id] = new ChipView(this.lChips, s.type, s.tier);
      if (!this.sc.static) this.planLoop();
      if (this.sc.muncher) {
        this.muncherG = el("g", {}, this.lChars);
        this.muncher = new window.Rig(this.muncherG, "muncher", { views: ["front", "side", "back"] });
      }
      if (this.sc.pip) {
        this.pipG = el("g", {}, this.lChars);
        this.pip = new window.Rig(this.pipG, "pip", { views: ["front"], skin: "classic" });
        if (this.sc.badge) this.badge = buildBadge(this.lChars);
      }
    }

    /** Loop seam, done the way the Arena does it: at the end the seeds left on the field fly back into
     *  the bag mouth (vacuum, mac:1938), at the start they pour out of it (pour, mac:1641 / chip:242).
     *  The preview has no bag, so the mouth is the game's fallback: bottom centre (mac:1934).
     *  sc.sfx = [[loop time, id, opts]] — the Arena moments; the Shop preview stays silent (owner B1 A). */
    planLoop() {
      const sc = this.sc;
      sc.mouth = { x: this.W * 0.5, y: this.H - 24 };
      sc.vac0 = sc.L - VAC_LEAD;
      const st0 = this.kind === "hint" ? this.stateHint(sc.vac0) : this.stateAuto(sc.vac0);
      sc.vac = sc.seeds.map((s) => s.id).filter((id) => st0.seeds[id] && st0.seeds[id].visible);
      const sfx = (sc.sfx || []).concat(sc.sim ? sc.sim.sfx : []);
      sfx.push([0, "pour"]);                                                       // mac:997
      sc.seeds.forEach((s, i) => sfx.push([i * POUR_STAGGER + POUR_SEC, "seed_land"]));   // chip:267
      sc.vac.forEach((id, j) => sfx.push([sc.vac0 + j * VAC_STAGGER, "vacuum"]));        // mac:1955
      sc.sfx = sfx.filter((e) => e[0] >= 0 && e[0] < sc.L).sort((a, b) => a[0] - b[0]);
    }
    loopCut(st, t) {
      const sc = this.sc;
      if (sc.static || !sc.mouth) return;
      const m = sc.mouth, R = this.opts.reduce;
      const pourE = R ? E.cubicOut : E.backOut;            // UiMotion.trans(BACK) -> CUBIC
      sc.seeds.forEach((s, i) => {
        const o = st.seeds[s.id];
        if (!o || !o.visible) return;
        const d = i * POUR_STAGGER;
        if (t < d) { o.visible = false; return; }
        if (t < d + POUR_SEC) {
          const k = pourE((t - d) / POUR_SEC);
          o.x = m.x + (o.x - m.x) * k; o.y = m.y + (o.y - m.y) * k;
          o.scale *= POUR_START_SCALE + (1 - POUR_START_SCALE) * k;
        }
      });
      sc.vac.forEach((id, j) => {
        const o = st.seeds[id];
        if (!o || !o.visible) return;
        const t0 = sc.vac0 + j * VAC_STAGGER;
        if (t < t0) return;
        const k = Math.min(1, (t - t0) / VAC_SEC);
        if (k >= 1) { o.visible = false; return; }
        const e = E.cubicIn(k);
        Object.assign(o, { x: lerp(o.x, m.x, e), y: lerp(o.y, m.y, e), scale: lerp(o.scale, VAC_END_SCALE, e), top: true, ring: null });
      });
      // the Muncher's loop restart is the one seam the Arena never shows: a plain fade there
      st.muncherA = clamp(Math.min(t / 0.3, (sc.L - t) / 0.3));
    }

    /** Merge Hint: hold → closest match marked → drag → T2; again → T3 bloom (Muncher freezes). */
    hintScenario() {
      const L = 10.0;
      const seeds = [
        { id: "A", type: "daisy", tier: 1, x: 800, y: 790 },
        { id: "B", type: "daisy", tier: 1, x: 612, y: 585 },
        { id: "C", type: "daisy", tier: 1, x: 1000, y: 330 },
        { id: "D", type: "daisy", tier: 2, x: 872, y: 410 },
        { id: "E", type: "tulip", tier: 1, x: 470, y: 820 },
        { id: "F", type: "clover", tier: 1, x: 690, y: 300 },
        { id: "H", type: "sunflower", tier: 1, x: 1000, y: 760 },
        { id: "L1", type: "buttercup", tier: 1, x: 330, y: 470 },
        { id: "L2", type: "clover", tier: 1, x: 150, y: 300 },
        { id: "L3", type: "sunflower", tier: 1, x: 300, y: 690 },
      ];
      const byId = Object.fromEntries(seeds.map((s) => [s.id, s]));
      const T = { fIn: 0.35, press1: 0.9, lift1: 1.0, drag1: 1.4, drop1: 2.2, move2: 2.55, press2: 2.95, lift2: 3.05, drag2: 3.4, drop2: 4.15, end: L };
      T.fly = T.drop2 + T3_RING.sec; T.flyEnd = T.fly + T3_FLY_SEC;   // ring, then the crystal flies (mac:1847-1880)
      const freeze = [T.drop2, T.drop2 + 1.0];
      const sim = simulateMuncher({ x: 110, y: 520 }, ["L1", "L2", "L3"], [freeze], (id) => byId[id], L, { dir: "right", until: L - VAC_LEAD });
      // sounds as in the Arena: pick up (mac:766), T2 merge combo 1 (mac:1808), T3 (mac:1802), crystal (mac:1892)
      const sfx = [[T.lift1, "seed_pick"], [T.drop1, "merge", { step: 0 }], [T.lift2, "seed_pick"],
        [T.drop2, "merge_t3"], [T.fly, "crystal_fly"]];
      return { L, seeds, byId, T, sim, muncher: true, pip: true, badge: false, freeze, sfx,
        steps: [[T.lift1, T.drop1 + 0.3], [T.lift1 + 0.1, T.drop1 + 0.3], [T.drop1, T.drop2 + 1.4]],
        stills: [1.3, 2.45, T.drop2 + 0.12] };     // RM: no ring, the crystal leaves at once
    }

    /** Auto Merge: badge ring fills over the level interval, pair aims, S-arc flight, vortex, T2. */
    autoScenario() {
      const lvl = clamp(this.opts.level || 1, 1, 4);
      const I = [0, 8, 6, 4, 2][lvl];
      const seeds = [
        { id: "P1a", type: "clover", tier: 1, x: 700, y: 330 },
        { id: "P1b", type: "clover", tier: 1, x: 905, y: 505 },
        { id: "P2a", type: "tulip", tier: 1, x: 585, y: 770 },
        { id: "P2b", type: "tulip", tier: 1, x: 845, y: 800 },
        { id: "X1", type: "daisy", tier: 1, x: 1000, y: 300 },
        { id: "X2", type: "buttercup", tier: 1, x: 560, y: 560 },
        { id: "X3", type: "sunflower", tier: 2, x: 1005, y: 690 },
        { id: "L1", type: "buttercup", tier: 1, x: 330, y: 450 },
        { id: "L2", type: "daisy", tier: 1, x: 140, y: 290 },
        { id: "L3", type: "clover", tier: 1, x: 330, y: 700 },
      ];
      const byId = Object.fromEntries(seeds.map((s) => [s.id, s]));
      const pairs = [["P1a", "P1b"], ["P2a", "P2b"]].map(([a, b], i) => {
        const A = byId[a], B = byId[b];
        const d = Math.hypot(B.x - A.x, B.y - A.y);
        const fly = Math.min(0.55, 0.32 + d / 2400);
        const aim = (i + 1) * I; // timer full → aim 0.25 s → flight
        return { a, b, aim, flyStart: aim + 0.25, land: aim + 0.25 + fly, fly, meet: { x: (A.x + B.x) / 2, y: (A.y + B.y) / 2 }, d };
      });
      // loop: two pairs, then the T2 pop (0.26 s) and the vacuum (0.9 s) before the pour of the next loop
      const L = Math.max(2 * I + 1.4, pairs[1].land + 0.3 + 0.9);
      const sim = simulateMuncher({ x: 110, y: 560 }, ["L1", "L2", "L3"], [], (id) => byId[id], L, { dir: "right", until: L - VAC_LEAD });
      // arena_auto_merge: auto_merge when the flight starts (mac:2360), merge (no combo step) on landing (mac:1805)
      const sfx = [];
      for (const p of pairs) sfx.push([p.flyStart, "auto_merge"], [p.land, "merge"]);
      return { L, I, seeds, byId, pairs, sim, muncher: true, pip: true, badge: true, sfx,
        stills: [I - 0.5, pairs[0].flyStart + pairs[0].fly * 0.5, pairs[0].land + 0.3] };
    }

    /** Static card vignette: Merge Hint (984 × 300). */
    cardHint() {
      const seeds = [
        { id: "a", type: "daisy", tier: 1, x: 150, y: 150 }, { id: "b", type: "clover", tier: 1, x: 330, y: 150 },
        { id: "c", type: "daisy", tier: 1, x: 516, y: 150 }, { id: "d", type: "tulip", tier: 1, x: 704, y: 150 },
        { id: "e", type: "daisy", tier: 1, x: 880, y: 150 },
      ];
      return { L: 1, seeds, static: true };
    }
    /** Static card vignette: Auto Merge (984 × 300) — pair mid-flight + Pip badge + Muncher. */
    cardAuto() {
      const seeds = [
        { id: "a", type: "clover", tier: 1, x: 440, y: 132 }, { id: "b", type: "clover", tier: 1, x: 640, y: 178 },
        { id: "c", type: "tulip", tier: 1, x: 860, y: 118 }, { id: "m", type: "daisy", tier: 1, x: 262, y: 196 },
      ];
      return { L: 1, seeds, static: true, muncher: true, pip: true, badge: true };
    }

    // ------------------------------------------------------------------ render
    render(tAbs) {
      const sc = this.sc;
      const t = sc.static ? 0 : ((tAbs % sc.L) + sc.L) % sc.L;
      this.t = t;
      const st = this.kind === "hint" ? this.stateHint(t) : this.kind === "auto" ? this.stateAuto(t)
        : this.kind === "card-hint" ? this.stateCardHint() : this.stateCardAuto();
      this.loopCut(st, t);
      this.apply(st);
      if (this.painter) this.painter.paint();
      return st;
    }

    /** Reduce motion: storyboard stills, cross-faded (no movement). */
    renderStill(i) {
      const sc = this.sc;
      const t = sc.stills[clamp(i, 0, sc.stills.length - 1)];
      const st = this.kind === "hint" ? this.stateHint(t, true) : this.stateAuto(t, true);
      st.finger = st.finger && Object.assign({}, st.finger);
      this.apply(st, true);
      if (this.painter) this.painter.paint();
      return st;
    }

    pulseA(t) { return this.opts.reduce ? 1 : 0.55 + 0.45 * (0.5 + 0.5 * Math.sin((t * Math.PI * 2) / 0.7)); }

    baseSeedStates(t) {
      const out = {};
      for (const s of this.sc.seeds) out[s.id] = { id: s.id, type: s.type, tier: s.tier, x: s.x, y: s.y, scale: 1, rot: 0, alpha: 1, visible: true, ring: null, ringA: 1, mergeA: 0, drag: false, top: false };
      // Muncher eats
      const eats = this.sc.sim ? this.sc.sim.eats : {};
      for (const id in eats) {
        const [e0, e1] = eats[id];
        const o = out[id];
        if (!o) continue;
        if (t >= e1) o.visible = false;
        else if (t >= e0) {
          const f = seg(t, e0, e1);
          o.scale = lerp(1, 0.62, f); o.alpha = lerp(1, 0.4, f); o.chomp = true;
        }
      }
      return out;
    }

    stateHint(t, still = false) {
      const sc = this.sc, T = sc.T, R = this.opts.reduce, L = sc.L;
      const S = this.baseSeedStates(t);
      const A = sc.byId.A, B = sc.byId.B, D = sc.byId.D;
      const st = { seeds: S, mark: null, finger: null, ripple: null, flash: null, flyer: null, step: -1, stepP: 0 };
      const ease = R ? E.linear : E.cubicInOut;

      // finger path
      const off = { x: 1150, y: 1080 };
      let fx = off.x, fy = off.y, fs = 1, fa = 0;
      // phase 1: A → B
      if (t >= T.fIn) {
        fa = 1;
        const f = E.cubicOut(seg(t, T.fIn, T.press1));
        fx = lerp(off.x, A.x, f); fy = lerp(off.y, A.y, f);
      }
      if (t >= T.press1 && t < T.drop1) fs = lerp(1, 0.9, E.cubicOut(seg(t, T.press1, T.lift1)));
      let ax = A.x, ay = A.y;
      if (t >= T.lift1 && t < T.drop1) {
        const f = ease(seg(t, T.drag1, T.drop1));
        // gentle curve, like a real thumb
        const cx = lerp(A.x, B.x, f) + Math.sin(f * Math.PI) * -38;
        const cy = lerp(A.y, B.y, f) + Math.sin(f * Math.PI) * 10;
        ax = cx; ay = cy; fx = cx; fy = cy;
        const lift = R ? 1 : E.cubicOut(seg(t, T.lift1, T.lift1 + 0.12));
        Object.assign(S.A, { x: ax, y: ay, scale: lerp(1, 1.12, lift), rot: lerp(0, -3, lift), drag: true, top: true });
        // pulses on every same seed + mark on the closest
        for (const id of ["B", "C"]) { S[id].ring = "pulse"; S[id].ringA = this.pulseA(t); }
        const mi = R ? 1 : seg(t, T.lift1, T.lift1 + 0.18);
        st.mark = { x: B.x, y: B.y, scale: R ? 1 : lerp(1.35, 1, E.backOut(mi)), alpha: mi };
      }
      // merge 1 → T2 at B
      if (t >= T.drop1) {
        S.A.visible = false;
        Object.assign(S.B, { tier: 2 });
        const mp = t - T.drop1;
        if (mp < 0.26 && !R) {
          S.B.scale = mp < 0.104 ? lerp(1, 1.3, E.cubicOut(mp / 0.104)) : lerp(1.3, 1, E.backOut((mp - 0.104) / 0.156));
        }
        S.B.mergeA = clamp(1 - mp / 0.26);
        const mo = seg(t, T.drop1, T.drop1 + 0.12);
        if (mo < 1) st.mark = { x: B.x, y: B.y, scale: R ? 1 : lerp(1, 1.2, mo), alpha: 1 - mo };
        // finger lifts off, then goes to the new T2
        fs = lerp(0.9, 1, E.cubicOut(seg(t, T.drop1, T.drop1 + 0.15)));
        fx = B.x + 30 * E.cubicOut(seg(t, T.drop1, T.move2)); fy = B.y + 40 * E.cubicOut(seg(t, T.drop1, T.move2));
        if (t >= T.move2) {
          const f = E.cubicInOut(seg(t, T.move2, T.press2));
          fx = lerp(B.x + 30, B.x, f); fy = lerp(B.y + 40, B.y, f);
        }
        if (t >= T.press2) fs = lerp(1, 0.9, E.cubicOut(seg(t, T.press2, T.lift2)));
      }
      // phase 2: T2 (at B) → D (T2) = T3
      if (t >= T.lift2 && t < T.drop2) {
        const f = ease(seg(t, T.drag2, T.drop2));
        const cx = lerp(B.x, D.x, f) + Math.sin(f * Math.PI) * 30;
        const cy = lerp(B.y, D.y, f) + Math.sin(f * Math.PI) * -24;
        fx = cx; fy = cy;
        const lift = R ? 1 : E.cubicOut(seg(t, T.lift2, T.lift2 + 0.12));
        Object.assign(S.B, { x: cx, y: cy, scale: lerp(1, 1.12, lift), rot: lerp(0, -3, lift), drag: true, top: true, mergeA: 0 });
        S.D.ring = "pulse"; S.D.ringA = this.pulseA(t);
        const mi = R ? 1 : seg(t, T.lift2, T.lift2 + 0.18);
        st.mark = { x: D.x, y: D.y, scale: R ? 1 : lerp(1.35, 1, E.backOut(mi)), alpha: mi };
      }
      if (t >= T.drop2) {
        S.B.visible = false;
        const mp = t - T.drop2;
        // the T3 chip leaves the field at once; its crystal (ArenaVacuumFly) waits under the ring, then flies
        Object.assign(S.D, { tier: 3, scale: 1, top: true });
        const mo = seg(t, T.drop2, T.drop2 + 0.12);
        if (mo < 1) st.mark = { x: D.x, y: D.y, scale: R ? 1 : lerp(1, 1.2, mo), alpha: 1 - mo };
        if (!R && mp < T3_RING.sec) {          // UiMotion.fx() = false -> no ring
          const k = E.cubicOut(mp / T3_RING.sec);
          st.flash = { x: D.x, y: D.y, s: lerp(T3_RING.from, T3_RING.to, k), a: T3_RING.alpha * (1 - k) };
        }
        fs = lerp(0.9, 1, E.cubicOut(seg(t, T.drop2, T.drop2 + 0.15)));
        fx = D.x + 60 * E.cubicOut(seg(t, T.drop2, T.drop2 + 0.6)); fy = D.y + 90 * E.cubicOut(seg(t, T.drop2, T.drop2 + 0.6));
        fa = 1 - seg(t, T.drop2 + 0.2, T.drop2 + 0.55);
        // ★3 crystal flies to the top-right corner: CUBIC IN 0.52 s, scale -> 0.45, fades in the second
        // half (mac:1866-1876); Reduce motion: no ring, the flight starts at once
        const fly0 = R ? T.drop2 : T.fly, fly1 = fly0 + T3_FLY_SEC;
        if (t >= fly0) {
          const f = E.cubicIn(seg(t, fly0, fly1));
          S.D.x = lerp(D.x, this.W - CRYSTAL_EXIT.x, f);
          S.D.y = lerp(D.y, CRYSTAL_EXIT.y, f);
          S.D.scale = lerp(1, T3_FLY_END_SCALE, f);
          S.D.alpha = 1 - seg(t, fly0 + T3_FLY_SEC * 0.5, fly1);
          if (t >= fly1) S.D.visible = false;
        }
      }
      // touch ripples
      for (const [tp, x, y] of [[T.press1, A.x, A.y], [T.press2, B.x, B.y]]) {
        const p = seg(t, tp, tp + 0.4);
        if (t >= tp && p < 1 && !R) st.ripple = { x, y, r: lerp(30, 86, E.cubicOut(p)), a: 0.9 * (1 - p) };
      }
      if (fa > 0.01) st.finger = { x: fx, y: fy, s: fs, a: fa };
      // steps 1 hold · 2 marked · 3 merge
      if (t >= T.lift1 && t < T.drag1) st.step = 0;
      else if (t >= T.drag1 && t < T.drop1) st.step = 1;
      else if (t >= T.drop1 && t < T.lift2) st.step = 2;
      else if (t >= T.lift2 && t < T.drag2) st.step = 0;
      else if (t >= T.drag2 && t < T.drop2) st.step = 1;
      else if (t >= T.drop2 && t < T.flyEnd + 0.4) st.step = 2;
      st.stepT = t;
      // Muncher
      st.muncher = sc.sim.sampler(t);
      if (st.muncher.state === "frozen") st.muncher = Object.assign({}, st.muncher, { dur: 1.0 });
      // Pip reactions
      st.pip = this.pipReact(t, [[T.drop1, "merge_t2"], [T.drop2, "merge_t3"]]);
      return st;
    }
    get L() { return this.sc.L; }

    stateAuto(t) {
      const sc = this.sc, R = this.opts.reduce;
      const S = this.baseSeedStates(t);
      const st = { seeds: S, vortex: null, step: -1 };
      let prog = 0, lastLand = 0;
      for (const p of sc.pairs) {
        const A = sc.byId[p.a], B = sc.byId[p.b];
        if (t >= p.aim && t < p.flyStart) {
          S[p.a].ring = "partner"; S[p.b].ring = "partner";
        } else if (t >= p.flyStart && t < p.land) {
          const dur = R ? 0.3 : p.fly;
          const u = clamp((t - p.flyStart) / dur);
          const f = R ? u : E.cubicInOut(u);           // arena_auto_merge.gd: CUBIC IN_OUT
          const dx = p.meet.x - A.x, dy = p.meet.y - A.y, len = Math.hypot(dx, dy) || 1;
          const nx = -dy / len, ny = dx / len;
          const arc = R ? 0 : Math.min(48, 0.18 * p.d) * Math.sin(Math.PI * f);
          const grow = R ? 1 : 1 + 0.06 * Math.sin(Math.PI * f);
          Object.assign(S[p.a], { x: lerp(A.x, p.meet.x, f) + nx * arc, y: lerp(A.y, p.meet.y, f) + ny * arc, scale: grow, ring: "partner", top: true });
          Object.assign(S[p.b], { x: lerp(B.x, p.meet.x, f) - nx * arc, y: lerp(B.y, p.meet.y, f) - ny * arc, scale: grow, ring: "partner", top: true });
        } else if (t >= p.land) {
          S[p.b].visible = false;
          const mp = t - p.land;
          Object.assign(S[p.a], { x: p.meet.x, y: p.meet.y, tier: 2 });
          if (mp < 0.26 && !R) S[p.a].scale = mp < 0.104 ? lerp(1, 1.3, E.cubicOut(mp / 0.104)) : lerp(1.3, 1, E.backOut((mp - 0.104) / 0.156));
          S[p.a].mergeA = clamp(1 - mp / 0.26);
          if (!R && mp < 0.32) st.vortex = { x: p.meet.x, y: p.meet.y, p: mp / 0.32 };
          lastLand = Math.max(lastLand, p.land);
        }
      }
      // badge ring = timer progress inside the current interval (full while aiming/flying)
      const I = sc.I;
      const k = Math.floor(t / I);
      prog = (t - k * I) / I;
      const inAim = sc.pairs.some((p) => t >= p.aim && t < p.land);
      if (inAim) prog = 1;
      st.badge = { p: prog, pop: sc.pairs.map((p) => t - p.flyStart).find((x) => x >= 0 && x < BADGE_POP.sec) };   // mac:2361
      st.muncher = sc.sim.sampler(t);
      st.pip = this.pipReact(t, sc.pairs.map((p) => [p.land, "merge_t2"]));
      st.auto = { next: sc.pairs.find((p) => t < p.land) };
      return st;
    }

    stateCardHint() {
      const S = this.baseSeedStates(0);
      Object.assign(S.a, { scale: 1.12, rot: -3, drag: true, top: true });
      S.c.ring = "pulse"; S.e.ring = "pulse";
      return { seeds: S, mark: { x: 516, y: 150, scale: 1, alpha: 1 }, finger: { x: 156, y: 160, s: 0.9, a: 1, small: true } };
    }
    stateCardAuto() {
      const S = this.baseSeedStates(0);
      Object.assign(S.a, { ring: "partner", scale: 1.05, top: true });
      Object.assign(S.b, { ring: "partner", scale: 1.05, top: true });
      Object.assign(S.m, { scale: 0.8, alpha: 0.7, chomp: true });
      return { seeds: S, arcs: [[440, 132, 540, 155], [640, 178, 540, 155]], vortex: { x: 540, y: 155, p: 0.35 }, muncher: { x: 262, y: 196, dir: "left", state: "eat", t0: -0.12 }, pip: { anim: "arena_idle", lt: 0.5 }, badge: { p: 0.72 }, pipAt: { x: 92, y: 262, s: 0.5 }, badgeAt: { x: 150, y: 232, s: 0.8 } };
    }

    pipReact(t, events) {
      let best = null;
      for (const [t0, anim] of events) {
        const len = this.pip ? this.pip.animLength(anim) : 0;
        if (t >= t0 && t < t0 + len) best = { anim, lt: t - t0 };
      }
      return best || { anim: "arena_idle", lt: t };
    }

    // ------------------------------------------------------------------ apply state to SVG
    apply(st, still = false) {
      const R = this.opts.reduce;
      // chips: dragged / flying ones go to the top layer
      for (const id in this.chips) {
        const v = this.chips[id], s = st.seeds[id];
        const want = s && s.top ? this.lDrag : this.lChips;
        if (v.g.parentNode !== want) want.appendChild(v.g);
        v.update(s || { visible: false });
      }
      // mark
      if (st.mark && st.mark.alpha > 0.01) {
        this.mark.style.display = "";
        this.mark.setAttribute("transform", `translate(${st.mark.x} ${st.mark.y}) scale(${st.mark.scale.toFixed(4)})`);
        this.mark.style.opacity = st.mark.alpha.toFixed(3);
      } else this.mark.style.display = "none";
      // finger
      if (st.finger && st.finger.a > 0.01) {
        const f = st.finger;
        this.finger.style.display = "";
        const k = (f.small ? 0.62 : 0.8) * f.s;
        this.finger.setAttribute("transform", `translate(${(f.x + 6).toFixed(1)} ${(f.y + 8).toFixed(1)}) scale(${k.toFixed(3)})`);
        this.finger.style.opacity = f.a.toFixed(3);
      } else this.finger.style.display = "none";
      // ripple
      if (st.ripple) {
        this.ripple.style.display = "";
        this.ripple.setAttribute("transform", `translate(${st.ripple.x} ${st.ripple.y})`);
        this.rip1.setAttribute("r", st.ripple.r.toFixed(1));
        this.rip2.setAttribute("r", (st.ripple.r + 5).toFixed(1));
        this.ripple.style.opacity = st.ripple.a.toFixed(3);
      } else this.ripple.style.display = "none";
      // flash
      if (st.flash && st.flash.a > 0.01) {
        this.flash.style.display = "";
        this.flash.setAttribute("cx", st.flash.x); this.flash.setAttribute("cy", st.flash.y);
        this.flash.setAttribute("r", (T3_RING.r * st.flash.s).toFixed(1));
        this.flash.setAttribute("stroke-width", (T3_RING.w * st.flash.s).toFixed(2));
        this.flash.style.opacity = st.flash.a.toFixed(3);
      } else this.flash.style.display = "none";
      // vortex (auto merge) — two arcs r 46 → 104, quarter turn, fade 1 − t²
      if (st.vortex && !R) {
        this.vortex.style.display = "";
        const p = st.vortex.p, r = lerp(46, 104, E.cubicOut(p)), rot = 90 * E.cubicOut(p);
        this.vArcs.forEach((paths, i) => {
          const a0 = ((rot + i * 180 - 70) * Math.PI) / 180, a1 = ((rot + i * 180 + 40) * Math.PI) / 180;
          const d = `M ${(st.vortex.x + Math.cos(a0) * r).toFixed(1)} ${(st.vortex.y + Math.sin(a0) * r).toFixed(1)} A ${r.toFixed(1)} ${r.toFixed(1)} 0 0 1 ${(st.vortex.x + Math.cos(a1) * r).toFixed(1)} ${(st.vortex.y + Math.sin(a1) * r).toFixed(1)}`;
          paths[0].setAttribute("d", d); paths[0].setAttribute("transform", "translate(0 3)");
          paths[1].setAttribute("d", d); paths[2].setAttribute("d", d);
        });
        this.vortex.style.opacity = (1 - p * p).toFixed(3);
      } else this.vortex.style.display = "none";
      // dashed S-arcs on the card vignette
      if (st.arcs && !this.arcsDrawn) {
        for (const [x0, y0, x1, y1] of st.arcs) {
          el("path", { d: `M ${x0} ${y0} Q ${(x0 + x1) / 2} ${(y0 + y1) / 2 - 40} ${x1} ${y1}`, fill: "none", stroke: C.cream, "stroke-width": 7, "stroke-dasharray": "2 16", "stroke-linecap": "round" }, this.lChips).parentNode.insertBefore(this.lChips.lastChild, this.lChips.firstChild);
        }
        this.arcsDrawn = true;
      }
      // Muncher
      if (this.muncher && st.muncher) {
        muncherPose(this.muncher, st.muncher, this.t ?? 0, R || still);
        const sc = this.kind.startsWith("card") ? 0.78 : 1;
        this.muncher.place(st.muncher.x, st.muncher.y, sc);
        const ma = st.muncherA == null ? 1 : st.muncherA;
        this.muncherG.style.opacity = ma < 0.999 ? ma.toFixed(3) : "";
        this.muncherG.style.display = ma < 0.001 ? "none" : "";
      }
      // Pip + badge (bottom-left, PIP_SIZE 150, inset 30 / 26)
      if (this.pip && st.pip) {
        const pa = st.pipAt || { x: 105, y: this.H - 26, s: 150 / 256 };
        this.pip.pose(R || still ? "arena_idle" : st.pip.anim, R || still ? 0 : st.pip.lt);
        this.pip.place(pa.x, pa.y, pa.s);
        if (this.badge && st.badge) {
          const ba = st.badgeAt || { x: pa.x + 75 - 10, y: pa.y - 44, s: 1 };
          // pop(): 1.12 CUBIC OUT in 40 %, back CUBIC IN in 60 % of 0.18 s; UiMotion.fx() = false -> none
          const bp = st.badge.pop, up = BADGE_POP.sec * 0.4;
          const pop = bp === undefined || R ? 1 : bp < up ? lerp(1, BADGE_POP.peak, E.cubicOut(bp / up))
            : lerp(BADGE_POP.peak, 1, E.cubicIn(seg(bp, up, BADGE_POP.sec)));
          this.badge.g.setAttribute("transform", `translate(${ba.x} ${ba.y}) scale(${(ba.s * pop).toFixed(3)})`);
          const p = Math.floor(clamp(st.badge.p) * 96) / 96;
          this.badge.arc.setAttribute("stroke-dasharray", `${(this.badge.circ * p).toFixed(1)} 999`);
        }
      }
    }
  }
  window.ArenaStage = ArenaStage;
})();
