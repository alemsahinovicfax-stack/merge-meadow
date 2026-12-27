/* Merge Meadow · UI kit · particles.js — canvas čestice za pozadine (ambijent sezone) i praske.
 *
 *   const fx = new MM.Particles({ parent: el, preset: "petals", n: 14, seed: 3, alpha: 1 });
 *   fx.setPreset("snow")
 *   MM.Particles.presets          → ["petals","leaves","snow","sparkle","fireflies","waves","meteors","moon","embers","lanterns"]
 *   MM.Particles.forSeason(id)    → preset sezone (kao SeasonAmbient u igri)
 *   MM.Particles.burst({ parent, x, y, at, kind: "sparkle"|"petals"|"coins", n })   jednokratni prasak
 *
 * Pravila (vizuelni-jezik.md § Animacija i § Budžet):
 *  - najviše 24 čestice po sceni (UiSeasons.AMBIENT_MAX), najviše 2 petlje po ekranu
 *  - sve je ČISTA funkcija vremena t (isti t = isti kadar) → ?t= i MM.seek rade
 *  - Reduce motion: čestice stoje na srednjoj providnosti, bez petlje (REDUCE_MOTION_STOPS_AMBIENT);
 *    praskovi se ne crtaju (UiMotion: bez konfeta/iskri)
 *  - oblici su fx SVG-ovi igre (assets/pip/fx: petal, leaf, snowflake, sparkle, firefly, ember, bubble…)
 */
(function () {
  "use strict";
  const MM = window.MM;
  const TAU = Math.PI * 2;
  const FX = (name) => `res://assets/pip/fx/${name}.svg`;

  const sprites = {};
  function sprite(name) {
    if (sprites[name] !== undefined) return sprites[name];
    const txt = MM.svgText(FX(name));
    if (!txt) { sprites[name] = null; return null; }
    const img = new Image();
    img.src = MM.svgUrl(txt);
    MM.preload(img.src);
    sprites[name] = img;
    return img;
  }

  /** SVG → bitmapa jednom (kao tekstura u igri, vizuelni-jezik § 9 „ne runtime SVG"): drawImage iz
   *  SVG slike rasterizuje SVG pri svakom crtanju i to je bio najskuplji dio kadra čestica. */
  const BM = 128;   // px: dovoljno za česticu ≤ 40 CSS px na DSF 3
  const bitmaps = {};
  function bitmap(name) {
    const hit = typeof name === "string" ? bitmaps[name] : name && name.__mmBm;
    if (hit) return hit;
    const im = typeof name === "string" ? sprites[name] : name;
    if (!im || !im.complete || !im.naturalWidth) return null;
    const r = im.naturalHeight / im.naturalWidth;
    const c = document.createElement("canvas");
    c.width = BM; c.height = Math.max(1, Math.round(BM * r));
    c.getContext("2d").drawImage(im, 0, 0, c.width, c.height);
    c.r = r;
    if (typeof name === "string") bitmaps[name] = c; else im.__mmBm = c;
    return c;
  }

  const PRESETS = {
    petals:    { n: 14, kind: "fall", sprites: ["petal", "petal2"], size: [11, 17], speed: [16, 28], sway: [10, 24], spin: [-70, 70], alpha: [0.75, 1] },
    leaves:    { n: 12, kind: "fall", sprites: ["leaf"], size: [14, 20], speed: [18, 30], sway: [16, 30], spin: [-90, 90], alpha: [0.8, 1] },
    snow:      { n: 20, kind: "fall", sprites: ["snowflake"], size: [7, 13], speed: [10, 20], sway: [6, 14], spin: [-30, 30], alpha: [0.6, 1] },
    sparkle:   { n: 10, kind: "twinkle", sprites: ["sparkle"], size: [8, 16], period: [1.8, 3.2], alpha: [0.6, 1] },
    fireflies: { n: 16, kind: "wander", color: "#FFE27A", core: "#FFF8D6", size: [2.2, 3.4], drift: [18, 30], period: [4.5, 7], alpha: [0.25, 1] },
    waves:     { n: 4, kind: "waves", color: "#FFFFFF", bubbles: 8 },
    meteors:   { n: 3, kind: "meteors", color: "#FFF2BF", stars: 18, period: [3.5, 6.5] },
    moon:      { n: 1, kind: "moon", color: "#EDEBFF", stars: 16, phaseSec: 1.6 },
    embers:    { n: 16, kind: "rise", color: "#FFB074", core: "#FFE3C2", size: [1.8, 3.4], speed: [14, 26], sway: [6, 14], alpha: [0.35, 1] },
    lanterns:  { n: 6, kind: "lanterns", color: "#FFB88C", glow: "#FFE3B8", size: [9, 13], speed: [6, 10] },
  };
  const SEASON = {
    country_bloom: "petals", frost_orchard: "snow", lantern_meadow: "fireflies", amber_canopy: "leaves",
    moonlit_warren: "moon", coral_tide: "waves", starfall_glade: "meteors", ember_fen: "embers",
  };

  const lerp = (a, b, k) => a + (b - a) * k;
  const range = (r, k) => (Array.isArray(r) ? lerp(r[0], r[1], k) : r);

  class Particles {
    constructor(o = {}) {
      this.o = Object.assign({ preset: "petals", seed: 1, alpha: 1 }, o);
      this.canvas = MM.el("canvas", "mm-particles");
      this.canvas.style.cssText = "position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:3;";
      if (o.parent) o.parent.appendChild(this.canvas);
      this.ctx = this.canvas.getContext("2d");
      this.setPreset(this.o.preset);
      this._un = MM.onFrame((now) => this.draw(now));
    }
    setPreset(name) {
      this.name = name;
      this.p = Object.assign({}, PRESETS[name] || PRESETS.petals);
      const n = Math.min(24, this.o.n || this.p.n);
      const rnd = MM.rng(this.o.seed * 7919 + name.length * 31);
      this.items = [...Array(n)].map(() => [rnd(), rnd(), rnd(), rnd(), rnd(), rnd(), rnd()]);
      this.stars = [...Array(this.p.stars || 0)].map(() => [rnd(), rnd(), rnd(), rnd()]);
      (this.p.sprites || []).forEach(sprite);
      if (this.p.kind === "waves") sprite("bubble");
      return this;
    }
    _size() {
      const c = this.canvas;
      // veličina iz keša: čitanje clientWidth svaki kadar prisiljava layout (poslije Pip-ovih
      // setAttribute u istom kadru); ResizeObserver javi kad se kutija stvarno promijeni
      if (!this._ro && window.ResizeObserver) {
        this._ro = new ResizeObserver(() => { this._wh = null; });
        this._ro.observe(c);
      }
      if (!this._wh || !this._wh[0]) this._wh = [c.clientWidth, c.clientHeight];
      const [w, h] = this._wh;
      const dpr = Math.min(3, window.devicePixelRatio || 1);
      if (c.width !== Math.round(w * dpr) || c.height !== Math.round(h * dpr)) {
        c.width = Math.round(w * dpr);
        c.height = Math.round(h * dpr);
      }
      this.ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      this._dpr = dpr;
      return [w, h];
    }
    draw(now) {
      const [W, H] = this._size();
      const ctx = this.ctx;
      ctx.clearRect(0, 0, W, H);
      if (!W || !H) return;
      const rm = MM.reduceMotion;
      const t = rm ? 0 : now;
      ctx.globalAlpha = 1;
      const A = this.o.alpha * (rm ? 0.55 : 1);
      const p = this.p;
      const kind = p.kind;
      if (this.stars.length) this._stars(ctx, W, H, t, A, rm);
      if (kind === "fall" || kind === "rise") this._fall(ctx, W, H, t, A, kind === "rise");
      else if (kind === "twinkle") this._twinkle(ctx, W, H, t, A, rm);
      else if (kind === "wander") this._wander(ctx, W, H, t, A, rm);
      else if (kind === "waves") this._waves(ctx, W, H, t, A, rm);
      else if (kind === "meteors") { if (!rm) this._meteors(ctx, W, H, t, A); }
      else if (kind === "moon") this._moon(ctx, W, H, now, A, rm);
      else if (kind === "lanterns") this._lanterns(ctx, W, H, t, A, rm);
      ctx.globalAlpha = 1;
    }
    _img(ctx, name, x, y, s, rot, a) {
      const bm = bitmap(name);
      if (!bm) return;
      // bez save/restore: transform se postavi direktno (isti rezultat, manje rada po čestici)
      const d = this._dpr || 1, co = Math.cos(rot || 0) * d, si = Math.sin(rot || 0) * d;
      ctx.globalAlpha = a;
      ctx.setTransform(co, si, -si, co, x * d, y * d);
      ctx.drawImage(bm, -s / 2, (-s * bm.r) / 2, s, s * bm.r);
      ctx.setTransform(d, 0, 0, d, 0, 0);
    }
    _glow(ctx, x, y, r, color, core, a) {
      ctx.save();
      ctx.globalAlpha = a;
      const g = ctx.createRadialGradient(x, y, 0, x, y, r * 4);
      g.addColorStop(0, color);
      g.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = g;
      ctx.beginPath(); ctx.arc(x, y, r * 4, 0, TAU); ctx.fill();
      ctx.fillStyle = core || color;
      ctx.beginPath(); ctx.arc(x, y, r, 0, TAU); ctx.fill();
      ctx.restore();
    }
    _fall(ctx, W, H, t, A, up) {
      const p = this.p, M = 30;
      this.items.forEach((r, i) => {
        const sp = range(p.speed, r[2]);
        const travel = H + 2 * M;
        let y = (r[1] * travel + sp * t) % travel;
        y = up ? H + M - y : y - M;
        const x = r[0] * W + range(p.sway, r[3]) * Math.sin(TAU * (t / (3 + r[4] * 3)) + r[5] * TAU);
        const a = A * range(p.alpha, r[6]);
        if (p.sprites) {
          const s = range(p.size, r[4]);
          const rot = ((range(p.spin, r[5]) * t + r[6] * 360) * Math.PI) / 180;
          this._img(ctx, p.sprites[i % p.sprites.length], x, y, s, rot, a);
        } else {
          const fl = 0.6 + 0.4 * Math.sin(TAU * (t * (1.5 + r[3]) + r[0]));
          this._glow(ctx, x, y, range(p.size, r[4]), p.color, p.core, a * fl);
        }
      });
    }
    _twinkle(ctx, W, H, t, A, rm) {
      const p = this.p;
      this.items.forEach((r, i) => {
        const per = range(p.period, r[2]);
        const k = rm ? 0.5 : 0.5 - 0.5 * Math.cos(TAU * (t / per + r[3]));
        const s = range(p.size, r[4]) * (0.4 + 0.6 * k);
        this._img(ctx, p.sprites[0], r[0] * W, r[1] * H * 0.8, s, (rm ? 0 : t * 0.4) + r[5], A * range(p.alpha, r[6]) * (0.3 + 0.7 * k));
      });
    }
    _wander(ctx, W, H, t, A, rm) {
      const p = this.p;
      this.items.forEach((r) => {
        const per = range(p.period, r[2]);
        const d = range(p.drift, r[3]);
        const x = r[0] * W + d * Math.sin(TAU * (t / per) + r[4] * TAU);
        const y = (0.15 + r[1] * 0.75) * H + d * 0.6 * Math.sin(TAU * (t / (per * 0.7)) + r[5] * TAU);
        const pulse = rm ? 0.6 : 0.5 + 0.5 * Math.sin(TAU * (t / (1.4 + r[6])) + r[2] * TAU);
        this._glow(ctx, x, y, range(p.size, r[6]), p.color, p.core, A * range(p.alpha, pulse));
      });
    }
    _waves(ctx, W, H, t, A, rm) {
      const p = this.p;
      ctx.save();
      ctx.lineCap = "round";
      for (let i = 0; i < p.n; i++) {
        const y0 = H * (0.55 + i * 0.1);
        const amp = 3 + i;
        const len = 120 + i * 30;
        const sh = rm ? 0 : t * (18 + i * 6);
        ctx.globalAlpha = A * (0.55 - i * 0.08);
        ctx.strokeStyle = p.color;
        ctx.lineWidth = 2.2;
        ctx.beginPath();
        for (let x = -10; x <= W + 10; x += 6) {
          const y = y0 + amp * Math.sin(TAU * ((x + sh) / len)) + 2 * Math.sin(TAU * ((x - sh * 0.6) / (len * 0.45)));
          x === -10 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
        }
        ctx.stroke();
      }
      ctx.restore();
      // mjehurići se dižu
      const rnd = this.items;
      for (let i = 0; i < p.bubbles; i++) {
        const r = rnd[i % rnd.length];
        const sp = 14 + r[2] * 14;
        const y = H - ((r[1] * H + (rm ? 0 : t) * sp + i * 37) % (H * 0.7));
        const x = r[0] * W + 6 * Math.sin(TAU * (t / 2.2) + i);
        this._img(ctx, "bubble", x, y, 8 + r[3] * 8, 0, A * 0.8);
      }
    }
    _stars(ctx, W, H, t, A, rm) {
      ctx.save();
      this.stars.forEach((s) => {
        const k = rm ? 0.6 : 0.55 + 0.45 * Math.sin(TAU * (t / (2 + s[2] * 3) + s[3]));
        ctx.globalAlpha = A * k * 0.9;
        ctx.fillStyle = this.p.color || "#FFF";
        const x = s[0] * W, y = s[1] * H * 0.6, r = 0.7 + s[2] * 1.2;
        ctx.beginPath(); ctx.arc(x, y, r, 0, TAU); ctx.fill();
      });
      ctx.restore();
    }
    _meteors(ctx, W, H, t, A) {
      const p = this.p;
      this.items.forEach((r, i) => {
        const per = range(p.period, r[2]);
        const ph = (t + r[3] * per) % per;
        const life = 0.9;
        if (ph > life) return;
        const k = ph / life;
        const x0 = W * (0.25 + r[0] * 0.7), y0 = H * (0.05 + r[1] * 0.25);
        const L = 70 + r[4] * 50, ang = Math.PI * (0.78 + r[5] * 0.08);
        const x = x0 + Math.cos(ang) * L * 2 * k, y = y0 + Math.sin(ang) * L * 2 * k;
        const tail = L * Math.min(1, k * 3) * (1 - k * 0.5);
        const g = ctx.createLinearGradient(x, y, x - Math.cos(ang) * tail, y - Math.sin(ang) * tail);
        g.addColorStop(0, p.color);
        g.addColorStop(1, "rgba(255,242,191,0)");
        ctx.save();
        ctx.globalAlpha = A * Math.sin(Math.PI * k);
        ctx.strokeStyle = g; ctx.lineWidth = 2.4; ctx.lineCap = "round";
        ctx.beginPath(); ctx.moveTo(x, y); ctx.lineTo(x - Math.cos(ang) * tail, y - Math.sin(ang) * tail); ctx.stroke();
        ctx.fillStyle = "#FFFFFF";
        ctx.beginPath(); ctx.arc(x, y, 2, 0, TAU); ctx.fill();
        ctx.restore();
      });
    }
    /* faza mjeseca 0..7 (mlad → pun → mlad); u igri bi to bila prava faza, ovdje se vrti za demo */
    _moon(ctx, W, H, now, A, rm) {
      const p = this.p;
      const phase = this.o.phase != null ? this.o.phase : rm ? 4 : Math.floor(now / p.phaseSec) % 8;
      const R = Math.min(W, H) * 0.11, cx = W * 0.78, cy = H * 0.2;
      ctx.save();
      ctx.globalAlpha = A;
      const g = ctx.createRadialGradient(cx, cy, R, cx, cy, R * 2.6);
      g.addColorStop(0, "rgba(237,235,255,0.35)");
      g.addColorStop(1, "rgba(237,235,255,0)");
      ctx.fillStyle = g; ctx.beginPath(); ctx.arc(cx, cy, R * 2.6, 0, TAU); ctx.fill();
      // tamni disk + osvijetljeni dio (terminator kao elipsa)
      ctx.fillStyle = "rgba(255,255,255,0.10)";
      ctx.beginPath(); ctx.arc(cx, cy, R, 0, TAU); ctx.fill();
      const f = phase / 8;                 // 0 mlad, 0.5 pun
      const waxing = f <= 0.5;
      const k = Math.cos(f * TAU);         // 1 mlad … -1 pun
      ctx.fillStyle = p.color;
      ctx.beginPath();
      ctx.arc(cx, cy, R, -Math.PI / 2, Math.PI / 2, !waxing);
      ctx.ellipse(cx, cy, Math.abs(k) * R, R, 0, Math.PI / 2, -Math.PI / 2, (k > 0) === waxing);
      ctx.fill();
      ctx.fillStyle = "rgba(210,208,242,0.9)";
      if (phase >= 3 && phase <= 5) [[-0.3, -0.2, 0.18], [0.25, 0.25, 0.12], [0.1, -0.45, 0.09]].forEach(([dx, dy, r]) => { ctx.beginPath(); ctx.arc(cx + dx * R, cy + dy * R, r * R, 0, TAU); ctx.fill(); });
      ctx.restore();
    }
    _lanterns(ctx, W, H, t, A, rm) {
      const p = this.p;
      this.items.forEach((r) => {
        const sp = range(p.speed, r[2]);
        const travel = H + 60;
        const y = H + 30 - ((r[1] * travel + sp * t) % travel);
        const x = r[0] * W + 8 * Math.sin(TAU * (t / (5 + r[3] * 3)) + r[4] * TAU);
        const s = range(p.size, r[5]);
        const fl = rm ? 0.85 : 0.8 + 0.2 * Math.sin(TAU * (t * 1.3 + r[6]));
        ctx.save();
        ctx.globalAlpha = A * 0.55 * fl;
        const g = ctx.createRadialGradient(x, y, 0, x, y, s * 3);
        g.addColorStop(0, p.glow); g.addColorStop(1, "rgba(255,227,184,0)");
        ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, y, s * 3, 0, TAU); ctx.fill();
        ctx.globalAlpha = A;
        ctx.fillStyle = p.color; ctx.strokeStyle = "#3B2F55"; ctx.lineWidth = 1.5;
        ctx.beginPath(); ctx.roundRect(x - s * 0.6, y - s * 0.8, s * 1.2, s * 1.6, s * 0.45); ctx.fill(); ctx.stroke();
        ctx.fillStyle = p.glow; ctx.globalAlpha = A * fl;
        ctx.beginPath(); ctx.roundRect(x - s * 0.3, y - s * 0.45, s * 0.6, s * 0.9, s * 0.25); ctx.fill();
        ctx.restore();
      });
    }
    destroy() { this._un && this._un(); this._ro && this._ro.disconnect(); this.canvas.remove(); }

    static get presets() { return Object.keys(PRESETS); }
    static forSeason(id) { return SEASON[id] || "petals"; }

    /** Jednokratni prasak (kupovina, claim). Deterministički; Reduce motion → ništa. */
    static burst(o = {}) {
      const cfg = Object.assign({ n: 10, kind: "sparkle", at: MM.now(), dur: 0.7, x: 0, y: 0, spread: 70 }, o);
      const c = MM.el("canvas", "mm-burst", cfg.parent);
      const box = 2 * (cfg.spread + 30);
      c.style.cssText = `position:absolute;left:${cfg.x - box / 2}px;top:${cfg.y - box / 2}px;width:${box}px;height:${box}px;pointer-events:none;z-index:85;`;
      const ctx = c.getContext("2d");
      const names = cfg.kind === "petals" ? ["petal", "petal2"] : cfg.kind === "coins" ? ["coin"] : ["sparkle", "star"];
      names.forEach((n) => n !== "coin" && sprite(n));
      const coinImg = cfg.kind === "coins" ? MM.icon("ui/chrome/icon_coin") : null;
      const rnd = MM.rng(cfg.seed || 11);
      const parts = [...Array(cfg.n)].map((_, i) => ({ a: (i / cfg.n) * TAU + rnd() * 0.5, d: cfg.spread * (0.6 + rnd() * 0.4), s: 10 + rnd() * 8, r: rnd() }));
      const un = MM.onFrame((now) => {
        const dpr = Math.min(3, window.devicePixelRatio || 1);
        c.width = box * dpr; c.height = box * dpr;
        ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
        ctx.clearRect(0, 0, box, box);
        const k = (now - cfg.at) / cfg.dur;
        if (MM.reduceMotion || k < 0 || k > 1) { if (k > 1 && !MM.frozen) { un(); c.remove(); } return; }
        const e = 1 - Math.pow(1 - k, 3);
        parts.forEach((p, i) => {
          const x = box / 2 + Math.cos(p.a) * p.d * e;
          const y = box / 2 + Math.sin(p.a) * p.d * e + 30 * k * k;
          const a = k < 0.7 ? 1 : 1 - (k - 0.7) / 0.3;
          if (coinImg) {
            const bm = bitmap(coinImg);
            if (bm) { ctx.globalAlpha = a; ctx.drawImage(bm, x - p.s / 2, y - p.s / 2, p.s, p.s); }
          } else {
            const im = bitmap(names[i % names.length]);
            if (im) {
              ctx.save(); ctx.globalAlpha = a; ctx.translate(x, y); ctx.rotate(p.r * TAU + k * 3);
              const s = p.s * (1 - 0.4 * k);
              ctx.drawImage(im, -s / 2, -s / 2, s, s); ctx.restore();
            }
          }
        });
        ctx.globalAlpha = 1;
      });
      return c;
    }
  }
  MM.Particles = Particles;
})();
