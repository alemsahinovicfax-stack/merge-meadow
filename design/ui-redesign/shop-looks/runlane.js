/* Shop · Looks mockup · runlane.js — run staza odozgo iz Season Kita, kao lane_background.gd.
 *
 * Slojevi (isti red kao igra): tlo · daljina (0,35×) · staze · materijal staze · rubovi/šavovi ·
 * blizina (1×) · [ukras Trail] · svijet (prepreke, coini) · Pip (kit MM.Pip, pogled top) · ambijent.
 * Nijansa livade (look.tint) množi SAMO pozadinu (LaneBackground.modulate) — ne Pipa, coine,
 * prepreke ni ukras (kao u igri).
 *
 *   const run = new MM.RunLane({ parent, width: 381, height: 400, season: "country_bloom",
 *       tint: [1.08,.94,.86], decor: "windmill", skin: "frost", cycle: true, speed: 520 });
 *   run.setTint(arr|null) · run.setSeason(id) · run.setCompare(bool) · run.steer(-1|1, at) → promijenjena?
 *   run.tapDecor(at) · run.ambientCount(sezona) · run.drawStatic(S) — jedan mirni kadar (kartice u listi)
 *
 * Kamera (v2, „snimak runa"): cam: { w: 560, follow: 0.6 } — pogled širok w px igre prati Pipa
 * (centar = 540 + (x Pipa − 540) × follow, istim tweenom kao traka: 0,12 s QUAD OUT); cam: { w, x } = mirna kamera.
 * swish: true — motifs/lane_swish.svg (ui-art) iza Pipa dok mijenja traku. Shop Looks ga ne koristi od faze 2
 * (igra ga nema, vlasnik ga nije tražio). onDraw(run, S, now) poslije kadra.
 *
 * Sve je determinističko po vremenu (MM.now): isti t = isti kadar (PNG / video frejmovi).
 */
(function () {
  "use strict";
  const MM = window.MM;
  const D = () => window.MM_LOOKS;

  /* ---------- boje ---------- */
  const colCache = new Map();
  function parseCol(s) {
    let c = colCache.get(s);
    if (c) return c;
    if (s[0] === "#") {
      const h = s.slice(1);
      const v = (i) => parseInt(h.substr(i, 2), 16);
      c = [v(0), v(2), v(4), h.length >= 8 ? v(6) / 255 : 1];
    } else {
      const m = /rgba?\(([^)]+)\)/.exec(s);
      const p = m ? m[1].split(",").map((x) => parseFloat(x)) : [0, 0, 0, 1];
      c = [p[0], p[1], p[2], p.length > 3 ? p[3] : 1];
    }
    colCache.set(s, c);
    return c;
  }
  function col(s, tint, alpha = 1) {
    const c = parseCol(s);
    const t = tint || [1, 1, 1];
    const ch = (v, k) => Math.max(0, Math.min(255, Math.round(v * t[k])));
    return `rgba(${ch(c[0], 0)},${ch(c[1], 1)},${ch(c[2], 2)},${(c[3] * alpha).toFixed(3)})`;
  }
  MM.tintCss = col;

  /* ---------- oblici kita (SeasonBackdrop.shape_mesh) ---------- */
  function drawShape(ctx, id, pal, x, y, size, rot, tint, alpha = 1, palExtra) {
    const prims = D().shapes[id];
    if (!prims) return;
    ctx.save();
    ctx.translate(x, y);
    if (rot) ctx.rotate((rot * Math.PI) / 180);
    ctx.scale(size, size);
    for (const p of prims) {
      const ci = p[p.length - 1];
      const all = palExtra ? pal.concat(palExtra) : pal;
      const c = all[Math.min(ci, all.length - 1)];
      ctx.fillStyle = col(c, tint, alpha);
      ctx.strokeStyle = ctx.fillStyle;
      ctx.beginPath();
      switch (p[0]) {
        case "c": ctx.ellipse(p[1], p[2], p[3], p[3], 0, 0, Math.PI * 2); ctx.fill(); break;
        case "e": ctx.ellipse(p[1], p[2], p[3], p[4], 0, 0, Math.PI * 2); ctx.fill(); break;
        case "p": p[1].forEach((q, i) => (i ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1]))); ctx.closePath(); ctx.fill(); break;
        case "r": {
          const r = Math.min(p[5], Math.min(p[3], p[4]) * 0.5);
          if (ctx.roundRect) ctx.roundRect(p[1], p[2], p[3], p[4], r); else ctx.rect(p[1], p[2], p[3], p[4]);
          ctx.fill(); break;
        }
        case "l": ctx.lineWidth = p[5]; ctx.lineCap = "butt"; ctx.moveTo(p[1], p[2]); ctx.lineTo(p[3], p[4]); ctx.stroke(); break;
        case "a": {
          ctx.lineWidth = p[6]; ctx.lineCap = "butt";
          ctx.arc(p[1], p[2], p[3], (p[4] * Math.PI) / 180, (p[5] * Math.PI) / 180, p[5] < p[4]);
          ctx.stroke(); break;
        }
      }
    }
    ctx.restore();
  }
  MM.drawKitShape = drawShape;

  /* ---------- slike (SVG prepreke / ukrasi / coin) ---------- */
  const imgCache = new Map();
  let imgGen = 0;   // raste kad se neka slika učita → potpis kadra se mijenja → kadar se crta ponovo
  function img(key, text) {
    let im = imgCache.get(key);
    if (!im) {
      im = new Image();
      im.addEventListener("load", () => { imgGen++; });
      im.src = text.startsWith("data:") ? text : MM.svgUrl(text);
      imgCache.set(key, im);
      MM.wait && MM.wait(new Promise((r) => { if (im.complete) r(); else { im.onload = im.onerror = () => r(); } }));
    }
    return im;
  }
  MM.looksImg = img;

  const SURF = () => D().run_surface;
  const LANE_EDGE = 4, SEAM_W = 6, SEAM_ON = 46, SEAM_OFF = 62;
  const R2A = 0.7548776662466927, R2B = 0.5698402909980532;
  const frac = (x) => x - Math.floor(x);
  const fposmod = (x, m) => ((x % m) + m) % m;
  const seasonById = (id) => D().seasons.find((s) => s.id === id) || D().seasons[0];
  MM.LOOKS_SEASONS = () => D().seasons.map((s) => s.id);

  /* ---------- ambijent runa (SeasonAmbient, približno) ---------- */
  function ambientParts(run) {
    const out = [];
    for (const L of (run.ambient && run.ambient.layers) || []) {
      for (let i = 0; i < L.n; i++) {
        const u = frac(0.5 + R2A * (i + 1)), v = frac(0.5 + R2B * (i + 1));
        const z = L.zone;
        out.push({
          L, x: (z[0] + u * z[2]) / 100, y: (z[1] + v * z[3]) / 100,
          size: L.size[0] + (L.size[1] - L.size[0]) * frac(u * 1.7 + v),
          delay: (i / L.n) * L.sec + (L.ph ? L.ph[0] * L.sec * frac(i * 0.37) : 0),
          ci: i % (L.pal.length || 1), seed: i,
        });
      }
    }
    return out;
  }
  function ambientState(L, t, seed) {
    const a = L.alpha || [0, 1];
    const fade = L.fade || 0.1;
    const env = t < fade ? t / fade : t > 1 - fade ? (1 - t) / fade : 1;
    const d = L.drift || [0, 0];
    const sw = L.sway ? Math.sin(Math.PI * 2 * (L.sway[1] * t + seed * 0.13)) * L.sway[0] : 0;
    switch (L.motion) {
      case "drift": case "fall": case "rise":
        return { dx: d[0] * t + sw, dy: d[1] * t, rot: (L.rot || 0) * t, s: 1, a: a[0] + (a[1] - a[0]) * Math.max(0, env) };
      case "float":
        return { dx: Math.sin(Math.PI * 2 * (t + seed * 0.21)) * d[0], dy: Math.cos(Math.PI * 2 * (t + seed * 0.17)) * d[1], rot: 0,
                 s: 1 + (L.pulse || 0) * Math.sin(Math.PI * 4 * t), a: a[0] + (a[1] - a[0]) * (0.5 + 0.5 * Math.sin(Math.PI * 2 * (t + seed * 0.3))) };
      case "twinkle":
        return { dx: 0, dy: 0, rot: 0, s: 1 + (L.pulse || 0) * Math.sin(Math.PI * 2 * t), a: a[0] + (a[1] - a[0]) * (0.5 + 0.5 * Math.sin(Math.PI * 2 * (t + seed * 0.29))) };
      case "streak": {
        const duty = L.duty || 0.2;
        if (t > duty) return { a: 0 };
        const k = t / duty;
        return { dx: d[0] * k, dy: d[1] * k, rot: (L.angle ? L.angle[0] : 0) - 180, s: 1, a: Math.sin(Math.PI * k) };
      }
    }
    return { dx: 0, dy: 0, rot: 0, s: 1, a: a[1] };
  }

  /* ---------- pločice (daljina / blizina / materijal) u offscreen canvas ----------
   * Perf (v3): perioda je CIJELI broj piksela (visina × hP/period, razlika < 0,1 %), pa se pločica crta 1:1 na
   * cijelom pikselu — brzi blit bez preuzorkovanja (prije: visina ceil(), crtano skalirano → filtriranje svaki kadar). */
  function tileCanvas(items, period, scale, tint) {
    const cv = document.createElement("canvas");
    cv.width = Math.ceil(1080 * scale);
    cv.height = Math.max(1, Math.round(period * scale));
    const ctx = cv.getContext("2d");
    ctx.scale(scale, cv.height / period);
    for (const off of [-period, 0, period]) {
      for (const it of items) {
        for (const a of it.at) drawShape(ctx, it.shape, it.pal, a[0], a[1] + off, a[2], a[3] || 0, tint);
      }
    }
    return cv;
  }
  function laneTileCanvas(tile, scale, tint) {
    if (!tile || !tile.items || !tile.items.length || tile.period < 1) return null;
    const w = SURF().lane_w;
    const cv = document.createElement("canvas");
    cv.width = Math.ceil(w * scale);
    cv.height = Math.max(1, Math.round(tile.period * scale));
    const ctx = cv.getContext("2d");
    ctx.scale(scale, cv.height / tile.period);
    for (const off of [-tile.period, 0, tile.period]) {
      for (const it of tile.items) {
        ctx.fillStyle = col(it.f, tint);
        ctx.beginPath();
        const x = LANE_EDGE + it.x;
        if (it.k === "circle") ctx.ellipse(x, it.y + off, it.r, it.r, 0, 0, Math.PI * 2);
        else if (ctx.roundRect) ctx.roundRect(x, it.y + off, it.w, it.h, Math.min(it.r || 0, Math.min(it.w, it.h) / 2));
        else ctx.rect(x, it.y + off, it.w, it.h);
        ctx.fill();
      }
    }
    return cv;
  }

  /* ---------- svijet: plan traka, coini, prepreke (deterministički po pređenom putu) ---------- */
  const SEG = 380;
  function hash(k) { let x = (k * 2654435761) >>> 0; x ^= x >>> 16; x = Math.imul(x, 2246822507) >>> 0; x ^= x >>> 13; return (x >>> 0) / 4294967296; }
  const laneCache = [1];
  function planLane(k) {
    if (k < 0) return 1;
    while (laneCache.length <= k) {
      const i = laneCache.length, prev = laneCache[i - 1], r = hash(i + 7);
      let n = prev;
      if (r < 0.5) n = prev === 0 ? 1 : prev === 2 ? 1 : r < 0.25 ? prev - 1 : prev + 1;
      laneCache.push(n);
    }
    return laneCache[k];
  }

  class RunLane {
    constructor(o) {
      this.o = Object.assign({ width: 381, height: 400, season: "country_bloom", tint: null, decor: "", skin: "classic",
        cycle: false, speed: 520, view: null, pip: true, coins: true, obstacles: true, ambient: true, seasonLen: 4.0,
        decorGap: 1400, decorAt: null, label: true, live: true, cam: null, swish: false, onDraw: null }, o);
      this.el = MM.el("div", "rl", o.parent);
      this.el.style.width = this.o.width + "px";
      this.el.style.height = this.o.height + "px";
      this.cv = MM.el("canvas", "rl-cv", this.el);
      // perf: živa staza je neprozirna (tlo pokriva cijeli kadar) — kompozitor je ne miješa s pozadinom
      this.ctx = this.cv.getContext("2d", { alpha: !this.o.live });
      // perf: živi canvas u svom kompozitnom sloju — novi kadar staze ne crta ponovo staklo, oznake i Pipa iznad
      if (this.o.live) this.cv.style.willChange = "transform";
      const dpr = Math.max(1, window.devicePixelRatio || 1);
      this.dpr = dpr;
      this.cv.width = Math.round(this.o.width * dpr);
      this.cv.height = Math.round(this.o.height * dpr);
      this.cv.style.width = this.o.width + "px";
      this.cv.style.height = this.o.height + "px";
      // pogled u px igre: x0..x0+w (default cijela širina 1080); kamera (cam) mijenja vx svaki kadar
      const v = this.o.cam ? { x: this.o.cam.x != null ? this.o.cam.x : (1080 - this.o.cam.w) / 2, w: this.o.cam.w, pipY: this.o.cam.pipY }
        : this.o.view || { x: 0, w: 1080 };
      this.vx = v.x; this.vw = v.w;
      this.k = this.o.width / this.vw;               // CSS px po px igre
      this.H = this.o.height / this.k;                // visina pogleda u px igre
      this.pipY = v.pipY != null ? v.pipY : this.H * 0.76;
      // decorGap "screen": ukras najviše 820 px igre, ali uvijek bar jedan u kadru (niski 16:9 ekran)
      if (this.o.decorGap === "screen") this.o.decorGap = Math.round(Math.min(820, this.H * 0.95));
      this._decorBase = null;
      this.tint = this.o.tint;
      this.compare = false;
      this.seasonOffset = 0;
      this.fixedSeason = this.o.cycle ? null : this.o.season;
      this.order = D().seasons.map((s) => s.id);
      this.startIdx = Math.max(0, this.order.indexOf(this.o.season));
      this.caches = new Map();
      this.manual = null;
      this.lastS = null;
      this.decorTapAt = -9;
      this.t0 = MM.now();
      this.S0 = 1500;
      if (this.o.cycle) {
        // Pip kreće na početku pojasa početne sezone (granica sljedeće je ispred njega)
        const len = this.o.seasonLen * this.o.speed;
        // nova sezona se vidi u gornjem dijelu kadra (Reduce motion: staza stoji → Pip usred svoje sezone)
        this.S0 = Math.ceil(1500 / len) * len + (MM.reduceMotion ? 0.45 : 0.07) * len;
        this.seasonOffset = -Math.floor(this.S0 / len);
      }
      // laneMap: npr. [1, 2, 2] — Pip i coini samo u trakama koje pogled pokazuje
      this.lane = this.o.laneMap ? (k) => this.o.laneMap[planLane(k)] : planLane;
      this.overlay = MM.el("div", "rl-over", this.el);
      if (this.o.label) {
        this.chip = MM.el("div", "rl-chip", this.el);
      }
      RunLane.preload(this.o.decor);
      if (this.o.pip) this._makePip();
      if (this.o.live) this._unsub = MM.onFrame((now) => this.frame(now));
    }

    /** Sve slike unaprijed (render čeka MM.ready → prvi zamrznuti kadar ih već ima). */
    static preload(decor) {
      const d = D();
      img("coin", d.coin_png);
      for (const key in d.obstacles) img("ob/" + key, d.obstacles[key]);
      const tr = decor && d.trail.decor[decor];
      if (tr) { img("tr/" + tr.base, d.trail_svg[tr.base]); if (tr.part) img("tr/" + tr.part, d.trail_svg[tr.part]); }
    }

    _makePip() {
      const top = window.MM_DATA_PIP.pip.rig.views.top;
      this.pipFrame = top.frame; this.pipOrigin = top.origin;
      const size = top.frame[0] * this.k * 1.0;
      this.pip = new MM.Pip({ parent: this.overlay, size, skin: this.o.skin, view: "top", loop: "run_gallop" });
      this.pip.el.style.position = "absolute";
      this.pip.el.style.left = "0px";
      this.pip.el.style.top = "0px";
      // perf: položaj = translate (kompozitor), živi Pip u svom sloju (njegov kadar ne crta stazu ponovo)
      if (this.o.live) this.pip.el.style.willChange = "transform";
      this.pipSize = size;
    }
    setSkin(k) { if (this.pip) this.pip.setSkin(k); }
    setTint(t) { this.tint = t; }
    setCompare(on) { this.compare = !!on; this.el.classList.toggle("is-compare", this.compare); }
    setDecor(d) { this.o.decor = d; }
    /** Sezona: u ciklusu = skok na sezonu (Pipova zona), inače fiksno. */
    setSeason(id) {
      if (!this.o.cycle) { this.fixedSeason = id; return; }
      const S = this.S(MM.now());
      const cur = this._seasonIndexRaw(S);
      this.seasonOffset = (this.order.indexOf(id) - cur + 80 * this.order.length) % this.order.length;
      this.pauseUntil = MM.now() + 6;
    }
    S(now) { return this.S0 + Math.max(0, now - this.t0) * (MM.reduceMotion ? 0 : this.o.speed); }
    _seasonIndexRaw(w) { return this.startIdx + Math.floor(w / (this.o.seasonLen * this.o.speed)); }
    seasonAt(w) {
      if (this.fixedSeason) return this.fixedSeason;
      const n = this.order.length;
      return this.order[(((this._seasonIndexRaw(w) + this.seasonOffset) % n) + n) % n];
    }
    currentSeason(now = MM.now()) { return this.seasonAt(this.S(now)); }

    /** Igrač mijenja traku; vraća true ako se traka stvarno promijenila (na rubu staze ne — kao run, bez zvuka). */
    steer(dir, now = MM.now()) {
      const S = this.S(now);
      const base = this.manual && now < this.manual.until ? this.manual.lane : this._autoLane(S).lane;
      const lane = Math.max(0, Math.min(2, base + dir));
      this.manual = { lane, from: this._pipX(now, S), at: now, until: now + 2.2 };
      if (this.pip && lane !== base) this.pip.play(dir < 0 ? "lane_left" : "lane_right", { at: now });
      return lane !== base;
    }

    _cache(season, tint) {
      const key = season + "|" + (tint ? tint.join(",") : "-");
      let c = this.caches.get(key);
      if (c) { this.caches.delete(key); this.caches.set(key, c); return c; }   // LRU: zadnji korišten na kraj
      while (this.caches.size >= 6) this.caches.delete(this.caches.keys().next().value);
      const run = seasonById(season).run;
      const s = this.k * this.dpr;
      c = {
        run,
        far: tileCanvas(run.far.items || [], run.far.period || 720, s, tint),
        near: tileCanvas(run.near.items || [], run.near.period || 480, s, tint),
        mat: laneTileCanvas(run.material_tile, s, tint),
        amb: ambientParts(run),
      };
      this.caches.set(key, c);
      return c;
    }

    /* x Pipa (px igre) */
    _autoLane(S) {
      const k = Math.floor((S + SEG * 0.55) / SEG);
      const lane = this.lane(k), prev = this.lane(k - 1);
      const switchAt = (k - 1) * SEG + SEG * 0.45;
      return { lane, prev, p: Math.min(1, Math.max(0, (S - switchAt) / (0.12 * this.o.speed))), k };
    }
    /** x Pipa: prelaz trake LANE_TWEEN_DURATION 0,12 s TRANS_QUAD EASE_OUT (player.gd:36, :188). */
    _pipX(now, S) { return this._laneX(now, S, 0.12, (p) => 1 - (1 - p) * (1 - p)); }
    /** x trake u trenutku: prelaz traje dur s. */
    _laneX(now, S, dur, ease) {
      const lanes = SURF().lanes, m = this.manual, rm = MM.reduceMotion;
      if (m && now < m.until) {
        const p = rm ? 1 : Math.min(1, (now - m.at) / dur);
        return m.from + (lanes[m.lane] - m.from) * ease(p);
      }
      const a = this._autoLane(S);
      const switchAt = (a.k - 1) * SEG + SEG * 0.45;
      const p = rm ? 1 : Math.min(1, Math.max(0, (S - switchAt) / (dur * this.o.speed)));
      const auto = lanes[a.prev] + (lanes[a.lane] - lanes[a.prev]) * ease(p);
      // kraj ručnog upravljanja: glatko nazad na plan staze (bez skoka)
      if (m && !rm && now < m.until + dur) return lanes[m.lane] + (auto - lanes[m.lane]) * ease((now - m.until) / dur);
      return auto;
    }
    /** Kamera: lijevi rub pogleda (px igre), prati Pipa istim tweenom kao traka (LANE_TWEEN 0,12 QUAD OUT) —
     *  run nema kameru koja se pomjera, pa pregled ne uvodi svoju krivulju. */
    _camX(now, S) {
      const c = this.o.cam;
      if (!c || c.x != null) return this.vx;
      const x = this._pipX(now, S);
      const center = 540 + (x - 540) * (c.follow != null ? c.follow : 0.6);
      let vx = center - this.vw / 2;
      // Pip uvijek u kadru (kamera kasni za njim, pa ga „gura" kad pređe traku): ≥ 105 px igre od ruba
      const px = this._pipX(now, S), m = 105;
      vx = Math.max(px + m - this.vw, Math.min(px - m, vx));
      return Math.max(0, Math.min(1080 - this.vw, vx));
    }
    /** Zadnja promjena trake: { age (s), dir (−1|1) } ili null. */
    _lastChange(now, S) {
      if (this.manual && now < this.manual.until) {
        const dir = Math.sign(SURF().lanes[this.manual.lane] - this.manual.from);
        return dir ? { age: now - this.manual.at, dir } : null;
      }
      const a = this._autoLane(S);
      if (a.lane === a.prev) return null;
      const age = (S - ((a.k - 1) * SEG + SEG * 0.45)) / this.o.speed;
      return age >= 0 ? { age, dir: Math.sign(a.lane - a.prev) } : null;
    }

    /** Potpis kadra: sve što mijenja sliku. Vrijeme ulazi samo dok nešto živi (petlje bez Reduce motiona,
     *  poskok ukrasa) — inače isti potpis = isti kadar, pa se canvas ne crta ponovo (Reduce motion, mirna staza). */
    _sig(now, S) {
      const live = !MM.reduceMotion;   // RM: staza stoji, ukras ne skače (UiMotion.peak) → mirna slika
      const cx = this.o.cam ? this._camX(now, S) : this.vx;
      return `${S}|${cx}|${this.pip ? this._pipX(now, S) : 0}|${this.compare}|${this.tint}|${this.seasonOffset}|${this.fixedSeason}|${this.o.decor}|${imgGen}|${live ? now : 0}`;
    }
    frame(now) {
      const S = this.S(now);
      const sig = this._sig(now, S);
      if (sig !== this._lastSig) { this._lastSig = sig; this.draw(S, now); }
      else if (this.o.onDraw) this.o.onDraw(this, S, now);   // pejzaž oko kadra (pretapanje) i dalje teče
      // događaji između prošlog i ovog kadra (coin pokupljen, promjena trake)
      if (this.pip && this.lastS != null && S > this.lastS && !MM.reduceMotion) {
        const manual = this.manual && now < this.manual.until;
        for (let k = Math.floor(this.lastS / SEG) + 1; k <= Math.floor(S / SEG); k++) {
          if (!manual) this.pip.play("pickup_coin", { at: now - (S - k * SEG) / this.o.speed });
        }
        const a0 = this._autoLane(this.lastS), a1 = this._autoLane(S);
        if (!manual && a1.k !== a0.k && a1.lane !== a1.prev) this.pip.play(a1.lane < a1.prev ? "lane_left" : "lane_right");
      }
      this.lastS = S;
    }

    /** Jedan kadar za pređeni put S (px igre). */
    draw(S, now = MM.now()) {
      const ctx = this.ctx;
      const k = this.k * this.dpr;
      const W = this.cv.width, Hc = this.cv.height;
      const tint = this.compare ? null : this.tint;
      if (this.o.cam) this.vx = this._camX(now, S);
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      if (this.o.live === false) ctx.clearRect(0, 0, W, Hc);   // pojasevi sezona ionako pokrivaju cijeli kadar
      // zone sezona po visini ekrana: world w = S + (pipY - y)
      const bands = [];
      const wTop = S + this.pipY, wBot = S + this.pipY - this.H;
      if (this.fixedSeason) bands.push({ season: this.fixedSeason, y0: 0, y1: this.H });
      else {
        const len = this.o.seasonLen * this.o.speed;
        let w = wTop;
        let y = 0;
        while (y < this.H) {
          const bStart = Math.floor(w / len) * len;           // granica ispod (manji w)
          const yB = Math.min(this.H, this.pipY - (bStart - S));
          bands.push({ season: this.seasonAt(w - 1e-3), y0: y, y1: yB, boundaryAt: yB < this.H ? yB : null });
          y = yB; w = bStart - 1e-3;
        }
      }
      for (const b of bands) this._drawBand(ctx, k, S, b, tint, now);
      // granice sezona (traka + ime nove sezone)
      for (const b of bands) {
        if (b.boundaryAt == null) continue;
        const y = b.boundaryAt * k;
        ctx.fillStyle = "rgba(255,248,240,0.9)";
        ctx.fillRect(0, y - 3 * this.dpr, W, 6 * this.dpr);
        ctx.fillStyle = "rgba(45,52,54,0.5)";
        for (let x = 0; x < W; x += 18 * this.dpr) ctx.fillRect(x, y - 1 * this.dpr, 9 * this.dpr, 2 * this.dpr);
      }
      // svijet: ukrasi, prepreke, coini
      ctx.setTransform(k, 0, 0, k, -this.vx * k, 0);
      if (this.o.decor) this._drawDecor(ctx, S, now);
      this._drawWorld(ctx, S);
      if (this.o.swish && this.pip) this._drawSwish(ctx, now, S);
      // ambijent sezone u Pipovoj zoni (ekranski prostor)
      ctx.setTransform(k, 0, 0, k, -this.vx * k, 0);
      if (this.o.ambient) this._drawAmbient(ctx, this.seasonAt(S), tint, now);
      // Pip
      if (this.pip) {
        const x = this._pipX(now, S);
        const kk = this.k;
        const v = `${((x - this.vx) * kk - this.pipSize * this.pipOrigin[0] / this.pipFrame[0]).toFixed(2)}px ` +
          `${(this.pipY * kk - this.pipSize * this.pipOrigin[1] / this.pipFrame[1]).toFixed(2)}px`;
        if (v !== this._pipT) { this._pipT = v; this.pip.el.style.translate = v; }
        this.pipCx = (x - this.vx) * kk;   // sredina Pipa u CSS px kadra (tap lijevo/desno od njega)
      }
      if (this.chip) {
        const s = seasonById(this.seasonAt(S));
        if (this.chip.dataset.s !== s.id) {
          this.chip.dataset.s = s.id;
          this.chip.textContent = s.name;
          this.chip.dataset.dark = parseCol(s.run.ground)[0] + parseCol(s.run.ground)[1] < 160 ? "1" : "0";
        }
      }
      this._labels(bands);
      this.curSeason = this.seasonAt(S);
      if (this.o.onDraw) this.o.onDraw(this, S, now);
    }

    /** Swish (ui-art motifs/lane_swish.svg, 300 × 160) iza Pipa dok mijenja traku: 0.06 s pojava, 0.36 s nestaje. */
    _drawSwish(ctx, now, S) {
      if (MM.reduceMotion) return;
      const ch = this._lastChange(now, S);
      if (!ch || ch.age > 0.42) return;
      const L = window.MM_SEASON_LAND;
      if (!L || !L.swish) return;
      const im = img("swish", L.swish);
      if (!im.complete) return;
      const a = ch.age < 0.06 ? ch.age / 0.06 : 1 - (ch.age - 0.06) / 0.36;
      const x = this._pipX(now, S), y = this.pipY;
      ctx.save();
      ctx.globalAlpha = Math.max(0, Math.min(1, a));
      ctx.translate(x, y);
      ctx.scale(ch.dir, 1);
      // kraj trake (250, 80 u motivu) je iza Pipa, ostatak se vuče u smjeru iz kojeg dolazi
      ctx.drawImage(im, -250 - 34, -100, 300, 160);
      ctx.restore();
    }

    _labels(bands) {
      // ime nove sezone uz granicu (HTML pilula, da bude oštra)
      this.labelEls = this.labelEls || [];
      let i = 0;
      for (const b of bands) {
        if (b.boundaryAt == null || !this.o.label) continue;
        let el = this.labelEls[i];
        if (!el) { el = MM.el("div", "rl-gate", this.el); el.style.top = "0px"; this.labelEls.push(el); }
        const s = seasonById(b.season);
        if (el.textContent !== s.name) el.textContent = s.name;
        const top = b.boundaryAt * this.k - 26;
        // ne preko čipa sezone (gore u sredini kadra, do ~44 px)
        const disp = this.chip && top < 48 ? "none" : "";
        if (el.style.display !== disp) el.style.display = disp;
        el.style.transform = `translateY(${top.toFixed(1)}px)`;   // perf: transform, ne top (bez layouta)
        i++;
      }
      for (; i < this.labelEls.length; i++) if (this.labelEls[i].style.display !== "none") this.labelEls[i].style.display = "none";
    }

    _drawBand(ctx, k, S, b, tint, now) {
      const c = this._cache(b.season, tint);
      const run = c.run;
      const W = this.cv.width;
      const y0 = Math.floor(b.y0 * k), y1 = Math.ceil(b.y1 * k);
      ctx.save();
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.beginPath(); ctx.rect(0, y0, W, y1 - y0); ctx.clip();
      const ox = -this.vx * k;
      const oxi = Math.round(ox);   // pločice na cijelom pikselu (blit 1:1)
      // tlo
      ctx.fillStyle = col(run.ground, tint);
      ctx.fillRect(0, y0, W, y1 - y0);
      // daljina
      this._tile(ctx, c.far, run.far.period || 720, S * (run.far.speed || 0.35), oxi, y0, y1);
      // staze
      const lanes = SURF().lanes, lw = SURF().lane_w;
      ctx.fillStyle = col(run.lane, tint);
      for (const lx of lanes) ctx.fillRect(ox + (lx - lw / 2) * k, y0, lw * k, y1 - y0);
      // materijal
      if (c.mat) {
        const per = c.mat.height;
        const off = Math.round(fposmod(S, run.material_tile.period) * per / run.material_tile.period);
        for (const lx of lanes) {
          const left = Math.round(ox + (lx - lw / 2) * k);
          for (let y = off - per; y < y1; y += per) if (y + per > y0) ctx.drawImage(c.mat, left, y);
        }
      }
      // rubovi + šavovi (šavovi su statični, kao u igri)
      ctx.fillStyle = col(run.laneEdge, tint);
      for (const lx of lanes) {
        const left = ox + (lx - lw / 2) * k;
        ctx.fillRect(left, y0, LANE_EDGE * k, y1 - y0);
        ctx.fillRect(left + (lw - LANE_EDGE) * k, y0, LANE_EDGE * k, y1 - y0);
      }
      ctx.fillStyle = col(run.seam, tint);
      for (const sx of SURF().seams) {
        for (let y = 0; y < this.cv.height; y += (SEAM_ON + SEAM_OFF) * k) {
          ctx.fillRect(ox + (sx - SEAM_W / 2) * k, y, SEAM_W * k, SEAM_ON * k);
        }
      }
      // blizina
      this._tile(ctx, c.near, run.near.period || 480, S * (run.near.speed || 1), oxi, y0, y1);
      ctx.restore();
    }

    /** Pločica (perioda `period` px igre, pomak `w` px igre) na cijelim pikselima, 1:1. */
    _tile(ctx, cv, period, w, oxi, y0, y1) {
      const per = cv.height, off = Math.round(fposmod(w, period) * per / period);
      for (let y = off - per; y < y1; y += per) if (y + per > y0) ctx.drawImage(cv, oxi, y);
    }

    _drawWorld(ctx, S) {
      const lanes = SURF().lanes;
      const yOf = (w) => this.pipY - (w - S);
      const k0 = Math.floor((S - (this.H - this.pipY) - 200) / SEG), k1 = Math.ceil((S + this.pipY + 200) / SEG);
      const coin = this.o.coins ? img("coin", D().coin_png) : null;
      for (let k = k0; k <= k1; k++) {
        const w = k * SEG;
        const y = yOf(w);
        const lane = this.lane(k);
        // prepreka: svaki treći segment, u traci koja nije ni ova ni sljedeća
        if (this.o.obstacles && k % 3 === 1) {
          const nxt = this.lane(k + 1);
          let ol = [0, 1, 2].find((l) => l !== lane && l !== nxt);
          if (ol == null) ol = (lane + 1) % 3;
          const season = this.seasonAt(w + SEG / 2);
          const run = seasonById(season).run;
          const obs = run.obstacles || [];
          if (obs.length) {
            const ob = obs[k % obs.length];
            const svg = D().obstacles[`${season}/${ob.id}`];
            const oy = yOf(w + SEG / 2);
            const cl = run.collar || ["#C9B98A", "#A99A6A"];
            ctx.fillStyle = col(cl[0]); ctx.strokeStyle = col(cl[1]); ctx.lineWidth = 4;
            ctx.beginPath(); ctx.ellipse(lanes[ol], oy + 52, 112, 24, 0, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
            if (svg) { const im = img(`ob/${season}/${ob.id}`, svg); if (im.complete) ctx.drawImage(im, lanes[ol] - 88, oy - 90, 176, 150); }
          }
        }
        // coin u Pipovoj traci (pokupljen kad prođe Pipa)
        if (coin && coin.complete && w > S && !(this.manual && MM.now() < this.manual.until && false)) {
          ctx.drawImage(coin, lanes[lane] - 42, y - 42, 84, 84);
        }
      }
    }

    /** Svijet-y prvog ukrasa: default gap × 0.3; decorAt = t (s) poslije otvaranja kad je ukras na 55 % kadra. */
    decorBase() {
      const gap = this.o.decorGap;
      if (this.o.decorAt == null) return gap * 0.3;
      if (this._decorBase == null) {
        const run = MM.reduceMotion ? 0 : this.o.decorAt * this.o.speed;
        this._decorBase = fposmod(this.S0 + run + this.pipY - 0.55 * this.H, gap);
      }
      return this._decorBase;
    }
    _drawDecor(ctx, S, now) {
      const tr = D().trail.decor[this.o.decor];
      if (!tr) return;
      const gap = this.o.decorGap, wy0 = this.decorBase();
      const yOf = (w) => this.pipY - (w - S);
      const k0 = Math.floor((S - (this.H - this.pipY) - 300) / gap), k1 = Math.ceil((S + this.pipY + 300) / gap);
      const base = img("tr/" + tr.base, D().trail_svg[tr.base]);
      const part = tr.part ? img("tr/" + tr.part, D().trail_svg[tr.part]) : null;
      const [w, h] = tr.size, [fx, fy] = tr.foot;
      const rm = MM.reduceMotion;
      // tap na ukras: skok kao lik na pozornici (item_preview.gd:334, UiWardrobe.T_STAGE_HOP 0,28 s): luk sin(π·k),
      // skala 1 → 1,12 od stopala, podignut 11 % visine. RM kroz UiMotion: peak → 1 i bez pomaka → nema skoka.
      const HOP = 0.28, HOP_SCALE = 1.12, MO = MM.motion;
      const hk = (now - this.decorTapAt) / HOP;
      const arc = hk >= 0 && hk < 1 && (!MO || MO.fx()) ? Math.sin(Math.PI * hk) : 0;
      const sc = 1 + ((MO ? MO.peak(HOP_SCALE) : HOP_SCALE) - 1) * arc;
      for (let i = k0; i <= k1; i++) {
        const wy = i * gap + wy0;
        const y = yOf(wy);
        const left = 995 - w / 2, top = y - fy;
        ctx.save();
        if (arc > 0) {
          const fx0 = left + fx, fy0 = top + fy;
          ctx.translate(fx0, fy0 - arc * h * 0.11);
          ctx.scale(sc, sc);
          ctx.translate(-fx0, -fy0);
        }
        if (base.complete) ctx.drawImage(base, left, top, w, h);
        if (part && part.complete) {
          const [px, py] = tr.part_pivot;
          let ang = 0, alpha = 1;
          const tt = rm ? 0 : now;   // dio ukrasa: isti pokret kao u runu (RM: stoji)
          const per = tr.period || 2;
          if (tr.anim === "spin") ang = rm ? 45 : (tt / per) * 360;
          else if (tr.anim === "sway" || tr.anim === "flutter") ang = rm ? 0 : (tr.amp || 4) * Math.sin((Math.PI * 2 * tt) / per);
          else if (tr.anim === "glint") {
            const g = fposmod(tt, per);
            alpha = rm ? 0 : g < tr.glint_sec ? Math.sin((Math.PI * g) / tr.glint_sec) : 0;
          }
          ctx.globalAlpha = alpha;
          ctx.translate(left + px, top + py);
          ctx.rotate((ang * Math.PI) / 180);
          ctx.translate(-(left + px), -(top + py));
          if (alpha > 0.01) ctx.drawImage(part, left, top, w, h);
        }
        ctx.restore();
      }
    }
    /** Je li tap (CSS px u bini) na ukrasu? */
    hitDecor(cx, cy) {
      const tr = this.o.decor && D().trail.decor[this.o.decor];
      if (!tr) return false;
      const gx = cx / this.k + this.vx, gy = cy / this.k;
      if (gx < 995 - tr.size[0] / 2 - 20) return false;
      const S = this.S(MM.now()), gap = this.o.decorGap;
      for (let i = Math.floor((S - 2000) / gap); i <= Math.ceil((S + 2000) / gap); i++) {
        const y = this.pipY - (i * gap + this.decorBase() - S);
        if (gy > y - tr.foot[1] - 20 && gy < y + 30) return true;
      }
      return false;
    }
    tapDecor(at = MM.now()) { this.decorTapAt = at; }
    /** Broj čestica ambijenta staze u sezoni (0 ako je ambijent isključen) — za budžet AMBIENT_MAX. */
    ambientCount(season) { return this.o.ambient ? ambientParts(seasonById(season).run).length : 0; }

    _drawAmbient(ctx, season, tint, now) {
      const c = this._cache(season, tint);
      const run = c.run;
      const rm = MM.reduceMotion;
      for (const p of c.amb) {
        const L = p.L;
        let st;
        if (rm) st = { dx: 0, dy: 0, rot: 0, s: 1, a: L.motion === "streak" ? 0 : Math.min(1, ((L.alpha || [0, 1])[0] + (L.alpha || [0, 1])[1]) / 2 + 0.25) };
        else st = ambientState(L, fposmod((now - p.delay) / L.sec, 1), p.seed);
        if (!st.a || st.a < 0.01) continue;
        const x = p.x * 1080 + (st.dx || 0), y = p.y * 1920 + (st.dy || 0);
        if (y > this.H + 60 || y < -60) continue;
        drawShape(ctx, L.shape, [L.pal[p.ci % L.pal.length]], x, y, p.size * (st.s || 1), st.rot || 0, tint, st.a, L.pal2 || null);
      }
      void run;
    }

    /** Mirni kadar (kartica): bez petlje. */
    drawStatic(S = 1500) {
      this.draw(S, 0);
      if (this.pip && this.pip._unsub) { this.pip.tick(0.15); this.pip._unsub(); this.pip._unsub = null; }
    }
    destroy() { this._unsub && this._unsub(); this.pip && this.pip.destroy(); this.el.remove(); }
  }
  MM.RunLane = RunLane;
})();
