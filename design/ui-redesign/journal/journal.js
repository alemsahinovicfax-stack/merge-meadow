/* Merge Meadow · Journal mockup · journal.js
 *
 * Sve animacije idu kroz JR.tween / JR.loop na satu kita (MM.now), pa ?t= i MM.seek(t) daju
 * tačan kadar (PNG i video). CSS tranzicije se NE koriste za ono što se snima.
 * Reduce motion (?rm=1): petlje stoje, čestice mirne, ulazi su kratki fade-ovi, bez leta.
 */
(function () {
  "use strict";
  const MM = window.MM, JR = window.JR;

  /* ================================================================== pomoćnici */
  const el = (tag, cls, parent, html) => MM.el(tag, cls, parent, html);
  const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  const ico = (short) => MM.iconUrl(short.startsWith("res://") ? short : "ui/" + short);
  const img = (src, cls, parent) => { const i = el("img", cls || "", parent); i.alt = ""; i.src = src; i.draggable = false; return i; };
  const fmt = (n) => MM.fmt(n);
  const RM = () => MM.reduceMotion;

  const E = {
    lin: (p) => p,
    out: (p) => 1 - Math.pow(1 - p, 4),               // ≈ --ease-out (0.22, 1, 0.36, 1)
    in: (p) => p * p * p,
    inOut: (p) => (p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2),
    soft: (p) => 0.5 - 0.5 * Math.cos(Math.PI * p),
    back: (p) => { const c1 = 1.70158 * 1.1, c3 = c1 + 1; return 1 + c3 * Math.pow(p - 1, 3) + c1 * Math.pow(p - 1, 2); },
  };
  JR.E = E;

  /* ---------- sat i tweenovi (funkcija vremena: seek daje isti kadar) ---------- */
  const tweens = new Set();
  JR._tweens = tweens;
  const loops = new Set();
  JR._at = null;
  JR.clock = () => (JR._at != null ? JR._at : MM.now());
  /** JR.tween({ dur, delay, ease, update(e, p), done }) — update odmah dobije e(0). */
  JR.tween = (o) => {
    const a = Object.assign({ dur: 0.3, delay: 0, ease: E.out }, o);
    a.t0 = JR.clock() + a.delay;
    if (a.update && a.pre !== false) a.update(a.ease(0), 0);
    tweens.add(a);
    added++;
    return a;
  };
  /** Sloj za kompozitor: wc(n, "transform, opacity") prije animacije, wc(n, "") poslije. */
  const wc = (n, v) => { if (n) n.style.willChange = v; };
  JR.after = (sec, fn) => JR.tween({ dur: 0, delay: sec, pre: false, update: null, done: fn });
  // Više prolaza: done() može napraviti novi tween (lanac) koji je u istom kadru već počeo — skok
  // vremena (PNG na t=1.2 ili scenarij) mora dati isti rezultat kao glatko odigravanje.
  let added = 0;
  function stepTweens(now) {
    for (let pass = 0; pass < 12; pass++) {
      const before = added;
      let finished = 0;
      const list = [...tweens].sort((x, y) => x.t0 + x.dur - (y.t0 + y.dur));
      for (const a of list) {
        if (!tweens.has(a) || now < a.t0) continue;
        const p = a.dur > 0 ? clamp((now - a.t0) / a.dur) : 1;
        if (a.update) a.update(a.ease(p), p);
        if (p >= 1) {
          tweens.delete(a);
          finished++;
          if (a.done) { const prev = JR._at; JR._at = a.t0 + a.dur; try { a.done(); } finally { JR._at = prev; } }
        }
      }
      if (!finished && added === before) break;
    }
  }
  /** Petlja (njihanje, sjaj, iskre): fn(now) dok je element u DOM-u. Reduce motion: jednom, mirno. */
  // FPS: petlja van ekrana (skrol, skriveni tab) ne radi — IntersectionObserver javlja vidljivost;
  // dok je detalj otvoren, lista ispod zastora stoji (kao `paused_scroller` u igri).
  const loopVis = new WeakMap();
  const loopIO = typeof IntersectionObserver === "function"
    ? new IntersectionObserver((es) => es.forEach((e) => loopVis.set(e.target, e.isIntersecting)), { rootMargin: "24px" })
    : null;
  JR.loop = (node, fn) => {
    const L = { node, fn };
    loops.add(L);
    if (loopIO) loopIO.observe(node);
    fn(RM() ? 0 : MM.now(), RM());
    return L;
  };
  function stepLoops(now) {
    if (RM()) return;
    const det = JR.detail && JR.detail.root;
    for (const L of loops) {
      if (!L.node.isConnected) { loops.delete(L); if (loopIO) loopIO.unobserve(L.node); continue; }
      if (loopVis.get(L.node) === false) continue;
      if (det && !det.contains(L.node)) continue;
      L.fn(now, false);
    }
  }

  /* ---------- koordinate u telefonu (za letove i prst) ---------- */
  JR.local = (node) => {
    const ph = JR.ph.phone.getBoundingClientRect();
    const s = ph.width / JR.ph.phone.offsetWidth;
    const r = node.getBoundingClientRect();
    return { x: (r.left - ph.left) / s, y: (r.top - ph.top) / s, w: r.width / s, h: r.height / s,
      cx: (r.left - ph.left + r.width / 2) / s, cy: (r.top - ph.top + r.height / 2) / s };
  };

  /** Prikazani pravougaonik slike s object-fit: contain i object-position 50% 100%. */
  const shown = (node) => {
    const r = JR.local(node), nw = node.naturalWidth || r.w, nh = node.naturalHeight || r.h;
    const k = Math.min(r.w / nw, r.h / nh), w = nw * k, h = nh * k;
    return { x: r.x + (r.w - w) / 2, y: r.y + r.h - h, w, h };
  };
  /** FLIP slike iz `from` u `to` samo transformom (translate + jednaka skala) — bez layouta po kadru. */
  JR.flip = (from, to, dur, ease, done) => {
    const a = shown(from), b = shown(to);
    if (!b.w || !b.h) return null;
    const fly = img(to.src, "", JR.ph.layer);
    fly.style.cssText = `position:absolute;left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;pointer-events:none;z-index:90;transform-origin:0 0;will-change:transform`;
    const set = (e) => {
      const w = lerp(a.w, b.w, e);
      fly.style.transform = `translate(${(lerp(a.x, b.x, e) - b.x).toFixed(2)}px, ${(lerp(a.y, b.y, e) - b.y).toFixed(2)}px) scale(${(w / b.w).toFixed(4)})`;
    };
    JR.tween({ dur, ease, update: set, done: () => { fly.remove(); if (done) done(); } });
    return fly;
  };

  /* ================================================================== SVG ikone */
  const S = {
    chev: (d = "r", c = "#2D3436") => `<svg viewBox="0 0 24 24"><path d="${d === "r" ? "M9 5l7 7-7 7" : d === "l" ? "M15 5l-7 7 7 7" : "M5 9l7 7 7-7"}" fill="none" stroke="${c}" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
    x: `<svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6L6 18" stroke="#2D3436" stroke-width="3.2" stroke-linecap="round"/></svg>`,
    book: `<svg viewBox="0 0 24 24"><path d="M3 5.5c3-1.5 6-1.5 9 .5 3-2 6-2 9-.5V19c-3-1.5-6-1.5-9 .5-3-2-6-2-9-.5z" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linejoin="round"/><path d="M12 6v13.5" stroke="currentColor" stroke-width="2.4"/></svg>`,
    list: `<svg viewBox="0 0 24 24"><rect x="3" y="4" width="5" height="5" rx="1.5" fill="currentColor"/><rect x="3" y="15" width="5" height="5" rx="1.5" fill="currentColor"/><path d="M11 6.5h10M11 17.5h10" stroke="currentColor" stroke-width="2.6" stroke-linecap="round"/></svg>`,
    grid: `<svg viewBox="0 0 24 24"><rect x="3" y="3" width="7.5" height="7.5" rx="2" fill="currentColor"/><rect x="13.5" y="3" width="7.5" height="7.5" rx="2" fill="currentColor"/><rect x="3" y="13.5" width="7.5" height="7.5" rx="2" fill="currentColor"/><rect x="13.5" y="13.5" width="7.5" height="7.5" rx="2" fill="currentColor"/></svg>`,
    check: (c = "#2E7A5E") => `<svg viewBox="0 0 24 24" width="16" height="16"><path d="M5 12.5l4.5 4.5L19 7.5" fill="none" stroke="${c}" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
    spark: (c = "#FFF3C4") => `<svg viewBox="0 0 20 20"><path d="M10 0.8l2.3 6.9 6.9 2.3-6.9 2.3L10 19.2l-2.3-6.9L0.8 10l6.9-2.3z" fill="${c}" stroke="#2D3436" stroke-width="1.4" stroke-linejoin="round"/></svg>`,
    bunting: `<svg width="34" height="22" viewBox="0 0 34 22"><path d="M1 3 Q17 10 33 3" fill="none" stroke="#2D3436" stroke-width="2"/><path d="M4 4.5l3 8 3-6.6z" fill="#F2899F" stroke="#2D3436" stroke-width="1.6" stroke-linejoin="round"/><path d="M13 6.6l3 8 3-7.6z" fill="#FFD56B" stroke="#2D3436" stroke-width="1.6" stroke-linejoin="round"/><path d="M22 6.6l3 7.8 3-9z" fill="#A8E6CF" stroke="#2D3436" stroke-width="1.6" stroke-linejoin="round"/></svg>`,
  };
  /** Znak rijetkosti (build 24 · K10): ★1 krug, ★2 romb, ★3 šesterougao s fasetom. */
  JR.rarityMark = (r) => {
    const deep = ["", "#3F86D1", "#8A56D6", "#E0A21C"][r] || "#999";
    const shape = r === 1 ? `<circle cx="10" cy="10" r="7"/>`
      : r === 2 ? `<path d="M10 1.8L18.2 10 10 18.2 1.8 10z"/>`
      : `<path d="M10 1.5l7.4 4.25v8.5L10 18.5l-7.4-4.25v-8.5z"/>`;
    const facet = r === 3 ? `<path d="M10 1.5l7.4 4.25L10 10z" fill="#FFE8A0" stroke="none"/>` : "";
    return `<svg viewBox="0 0 20 20"><g fill="${deep}" stroke="#FFF8F0" stroke-width="2.4" stroke-linejoin="round">${shape}</g>${facet}<g fill="none" stroke="#2D3436" stroke-width="1.2" stroke-linejoin="round" opacity="0.55">${shape}</g></svg>`;
  };
  /** Tačkice tiera: T1 mala, T2 veća, T3 romb (zlatni kad je kristal). */
  const ART = "art/journal/";
  const ART_SEASONS = ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy", "moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"];
  JR.emblemUrl = (sid) => (ART_SEASONS.includes(sid) ? ART + "headers/" + sid + "/emblem.svg" : null);
  JR.fk = () => ({ petals: "pressed", pressed: "pressed", night: "night", gold: "gold" })[app.frame] || "base";
  /** Medaljon sezone (art: headers/<sezona>/emblem.svg); sezona bez arta: krug s ★3 cvijetom. */
  JR.emblem = (sid, parent, play) => {
    const u = JR.emblemUrl(sid);
    if (u) { const i = img(u, "em" + (play ? "" : " is-off"), parent); return i; }
    const c = el("span", "em-gen", parent);
    const sig = JR.signature(sid);
    const i = img(play && JR.hasArt(sig.id) ? JR.flowerUrl(sig.id, 3) : JR.silhouetteUrl(sig.id, 3), "", c);
    if (!play) i.style.opacity = "0.45";
    return c;
  };
  /** Tačkice tiera: art flower/tier_dots_N.svg (zelene T1–T2, zlatna T3). */
  function pips(tier) { return `<img src="${ART}flower/tier_dots_${Math.max(0, Math.min(3, tier))}.svg" alt="">`; }
  function pipsOld(tier) {
    const on = "#2D3436", off = "rgba(45,52,54,0.32)";
    const c1 = tier >= 1, c2 = tier >= 2, c3 = tier >= 3;
    return `<svg width="62" height="16" viewBox="0 0 62 16">
      <circle cx="7" cy="8" r="${c1 ? 4 : 3.4}" fill="${c1 ? on : "none"}" stroke="${c1 ? on : off}" stroke-width="1.8"/>
      <circle cx="25" cy="8" r="${c2 ? 5.4 : 4.8}" fill="${c2 ? on : "none"}" stroke="${c2 ? on : off}" stroke-width="1.8"/>
      <path d="M49 1.2L55.8 8 49 14.8 42.2 8z" fill="${c3 ? "#FFD56B" : "none"}" stroke="${c3 ? on : off}" stroke-width="1.8" stroke-linejoin="round"/></svg>`;
  }

  /* ================================================================== sezone: izgled */
  const SV = {
    country_bloom: { tab: "#CFE6B6", tabInk: "#1A1A14", dark: 0, pos: "50% 42%" },
    frost_orchard: { tab: "#D8E6F6", tabInk: "#1A1A14", dark: 0, pos: "50% 40%" },
    lantern_meadow: { tab: "#3B2F55", tabInk: "#FFF8F0", dark: 1, pos: "50% 38%" },
    amber_canopy: { tab: "#F4CB7A", tabInk: "#1A1A14", dark: 0, pos: "50% 52%" },
    rainpetal_hollow: { tab: "#AFD8D8", tabInk: "#1A1A14", dark: 0, pos: "50% 50%", gen: true,
      sky: ["#DCE8EC", "#E2EDEC", "#E8F2EA", "#EEF6E8"], hills: ["#C6DFC2", "#B5D9A6", "#A9D39A"], accent: "#9CC6CC" },
    moonlit_warren: { tab: "#4A5290", tabInk: "#FFF8F0", dark: 1, pos: "50% 30%" },
    coral_tide: { tab: "#F8B9AC", tabInk: "#1A1A14", dark: 0, pos: "50% 44%" },
    starfall_glade: { tab: "#342C5C", tabInk: "#FFF2BF", dark: 1, pos: "50% 30%" },
    ember_fen: { tab: "#8C4426", tabInk: "#FFF8F0", dark: 1, pos: "50% 46%" },
    bloom_festival: { tab: "#FFCCD5", tabInk: "#1A1A14", dark: 0, pos: "50% 50%", gen: true,
      sky: ["#FFE6DE", "#FFEDE3", "#FFF3E8", "#FFF8EE"], hills: ["#D9EFC9", "#C3E5B0", "#B0DC9A"], accent: "#F2899F" },
  };
  JR.SV = SV;
  const AMB = { country_bloom: "petals", frost_orchard: "snow", lantern_meadow: "fireflies", amber_canopy: "leaves",
    rainpetal_hollow: "rain", moonlit_warren: "motes", coral_tide: "bubbles", starfall_glade: "starfall", ember_fen: "embers", bloom_festival: "confetti" };

  /** Scena sezone: karta iz ui-art (design/ui-redesign/art/season_cards, 1080×720); 9. sezona i festival = generisana. */
  const genCache = {};
  JR.sceneUrl = (sid) => {
    const v = SV[sid];
    if (!v.gen) return "art/seasons/" + sid + ".svg";
    if (genCache[sid]) return genCache[sid];
    const [a, b, c, d] = v.sky, [h1, h2, h3] = v.hills;
    let extra = "";
    if (sid === "rainpetal_hollow") {
      extra += `<g fill="#9CC6CC" stroke="#5F8F96" stroke-width="3"><ellipse cx="300" cy="610" rx="120" ry="22"/><ellipse cx="760" cy="640" rx="160" ry="26"/></g>
        <g fill="none" stroke="#E9F5F4" stroke-width="3"><ellipse cx="300" cy="610" rx="60" ry="10"/><ellipse cx="760" cy="640" rx="80" ry="12"/></g>
        <g fill="#6FAE7E" stroke="#2D3436" stroke-width="5"><path d="M40 720 C60 600 140 560 210 540 C170 600 120 650 120 720Z"/><path d="M1040 720 C1020 610 950 560 880 545 C920 610 960 650 960 720Z"/></g>`;
      for (let i = 0; i < 26; i++) { const x = (i * 97) % 1080, y = (i * 53) % 420; extra += `<path d="M${x} ${y} l-8 26" stroke="#7FA9B8" stroke-width="4" stroke-linecap="round" opacity="0.55"/>`; }
    } else {
      const cols = ["#F2899F", "#FFD56B", "#A8E6CF", "#D4A5FF", "#FFB88C"];
      for (let row = 0; row < 2; row++) {
        const y0 = 70 + row * 120;
        extra += `<path d="M-20 ${y0} Q540 ${y0 + 110} 1100 ${y0}" fill="none" stroke="#2D3436" stroke-width="5"/>`;
        for (let i = 0; i < 14; i++) {
          const t = (i + 0.5) / 14, x = -20 + t * 1120, y = y0 + 4 * 110 * t * (1 - t) * 0.5 + 6;
          extra += `<path d="M${(x - 22).toFixed(0)} ${y.toFixed(0)} L${(x + 22).toFixed(0)} ${y.toFixed(0)} L${x.toFixed(0)} ${(y + 52).toFixed(0)}Z" fill="${cols[(i + row * 2) % 5]}" stroke="#2D3436" stroke-width="4" stroke-linejoin="round"/>`;
        }
      }
    }
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 720"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="${a}"/><stop offset="0.35" stop-color="${b}"/><stop offset="0.65" stop-color="${c}"/><stop offset="1" stop-color="${d}"/></linearGradient></defs>
      <rect width="1080" height="720" fill="url(#g)"/><circle cx="820" cy="140" r="70" fill="#FFF3C4" opacity="0.85"/>
      <path d="M0 470 C200 400 380 430 540 450 C720 470 900 400 1080 440 V720 H0Z" fill="${h1}"/>
      <path d="M0 540 C220 500 420 520 620 540 C820 560 960 520 1080 530 V720 H0Z" fill="${h2}"/>
      <path d="M0 620 C260 590 520 610 760 620 C900 626 1000 610 1080 615 V720 H0Z" fill="${h3}"/>${extra}</svg>`;
    genCache[sid] = MM.svgUrl(svg);
    MM.preload(genCache[sid]);
    return genCache[sid];
  };

  /* ================================================================== čestice po sezoni */
  // Bez stanja: položaj je funkcija vremena → isti kadar za isti t. Budžet: ≤ 12 u baneru, ≤ 16 u detalju.
  class Ambient {
    constructor(canvas, kind, n, seed) {
      this.c = canvas; this.kind = kind; this.ctx = canvas.getContext("2d");
      const r = MM.rng(seed || 7);
      this.parts = Array.from({ length: n }, () => ({ u: r(), v: r(), s: r(), ph: r(), sp: 0.7 + r() * 0.6 }));
      this.w = 0; this.h = 0;
    }
    fit() {
      if (!this.ro && typeof ResizeObserver === "function") {
        this.ro = new ResizeObserver((es) => { const r = es[0].contentRect; this.cw = Math.round(r.width); this.ch = Math.round(r.height); });
        this.ro.observe(this.c);
      }
      let w = this.cw, h = this.ch;
      if (!w || !h) { w = this.c.clientWidth; h = this.c.clientHeight; this.cw = w; this.ch = h; } // samo dok veličina nije poznata
      if (!w || !h) return false;
      if (w !== this.w || h !== this.h) { this.w = w; this.h = h; this.c.width = Math.round(w * 2); this.c.height = Math.round(h * 2); }
      return true;
    }
    draw(now, still) {
      if (!this.fit()) return;
      const g = this.ctx, W = this.w, H = this.h, k = this.kind;
      g.setTransform(2, 0, 0, 2, 0, 0);
      g.clearRect(0, 0, W, H);
      const t = still ? 1.7 : now;
      const A = still ? 0.6 : 1;
      for (const p of this.parts) {
        let x, y, a = 1, rot = 0;
        const fr = (period) => ((p.v + (t * p.sp) / period) % 1 + 1) % 1;
        if (k === "snow" || k === "petals" || k === "leaves" || k === "confetti" || k === "rain") {
          const per = k === "rain" ? 1.6 : k === "snow" ? 9 : 10;
          const f = fr(per);
          y = -12 + f * (H + 24);
          x = p.u * W + (k === "petals" ? f * 60 - 20 : 0) + (k === "rain" ? -f * 18 : Math.sin(t * 1.1 + p.ph * 6.3) * (k === "snow" ? 6 : 10));
          rot = t * (40 + p.s * 80) * (p.ph > 0.5 ? 1 : -1) + p.ph * 360;
          a = Math.min(1, f * 6, (1 - f) * 6);
        } else if (k === "embers" || k === "bubbles") {
          const f = fr(k === "embers" ? 6 : 8);
          y = H + 10 - f * (H + 20);
          x = p.u * W + Math.sin(t * 1.5 + p.ph * 6.3) * 7;
          a = Math.min(1, f * 5, (1 - f) * 4) * (k === "embers" ? 0.6 + 0.4 * Math.sin(t * 9 + p.ph * 20) : 1);
        } else {
          x = p.u * W + Math.sin(t * 0.6 + p.ph * 6.3) * 10;
          y = (0.12 + p.v * 0.7) * H + Math.cos(t * 0.8 + p.ph * 5) * 7;
          a = 0.35 + 0.65 * (0.5 + 0.5 * Math.sin(t * (1.5 + p.s) + p.ph * 6.3));
        }
        g.save();
        g.globalAlpha = clamp(a) * A;
        g.translate(x, y);
        g.rotate((rot * Math.PI) / 180);
        const sz = 1 + p.s * 0.6;
        switch (k) {
          case "petals": g.fillStyle = p.s > 0.5 ? "#FFCCD5" : "#FFF8F0"; g.strokeStyle = "rgba(184,96,122,.5)"; g.lineWidth = 0.8; g.beginPath(); g.ellipse(0, 0, 4.6 * sz, 2.6 * sz, 0, 0, 7); g.fill(); g.stroke(); break;
          case "snow": g.fillStyle = "#FFFFFF"; g.strokeStyle = "rgba(157,179,207,.8)"; g.lineWidth = 0.8; g.beginPath(); g.arc(0, 0, 2.4 * sz, 0, 7); g.fill(); g.stroke(); break;
          case "leaves": g.fillStyle = ["#E07B39", "#E8AE58", "#C8643A"][Math.floor(p.s * 3)]; g.strokeStyle = "#6B3410"; g.lineWidth = 0.9; g.beginPath(); g.moveTo(-5 * sz, 0); g.quadraticCurveTo(0, -4 * sz, 5 * sz, 0); g.quadraticCurveTo(0, 4 * sz, -5 * sz, 0); g.fill(); g.stroke(); break;
          case "confetti": g.fillStyle = ["#F2899F", "#FFD56B", "#A8E6CF", "#D4A5FF", "#FFB88C"][Math.floor(p.s * 5)]; g.fillRect(-3.4, -2, 6.8, 4); break;
          case "rain": g.strokeStyle = "rgba(127,169,184,.85)"; g.lineWidth = 1.6; g.lineCap = "round"; g.rotate(-(rot * Math.PI) / 180); g.beginPath(); g.moveTo(0, 0); g.lineTo(-1.6, 7 * sz); g.stroke(); break;
          case "embers": { const gr = g.createRadialGradient(0, 0, 0, 0, 0, 5 * sz); gr.addColorStop(0, "#FFE3B8"); gr.addColorStop(0.35, "#FFB074"); gr.addColorStop(1, "rgba(200,100,58,0)"); g.fillStyle = gr; g.beginPath(); g.arc(0, 0, 5 * sz, 0, 7); g.fill(); break; }
          case "bubbles": g.strokeStyle = "rgba(255,255,255,.9)"; g.lineWidth = 1.2; g.beginPath(); g.arc(0, 0, 2.5 * sz + 1, 0, 7); g.stroke(); break;
          case "fireflies": { const gr = g.createRadialGradient(0, 0, 0, 0, 0, 7 * sz); gr.addColorStop(0, "#FFF8D6"); gr.addColorStop(0.3, "#FFE27A"); gr.addColorStop(1, "rgba(255,226,122,0)"); g.fillStyle = gr; g.beginPath(); g.arc(0, 0, 7 * sz, 0, 7); g.fill(); break; }
          default: { // motes / starfall: zvjezdica s 4 kraka
            const r = 2.6 * sz; g.fillStyle = k === "starfall" ? "#FFF2BF" : "#EDEBFF";
            g.beginPath(); g.moveTo(0, -r * 1.8); g.lineTo(r * 0.45, -r * 0.45); g.lineTo(r * 1.8, 0); g.lineTo(r * 0.45, r * 0.45);
            g.lineTo(0, r * 1.8); g.lineTo(-r * 0.45, r * 0.45); g.lineTo(-r * 1.8, 0); g.lineTo(-r * 0.45, -r * 0.45); g.closePath(); g.fill();
          }
        }
        g.restore();
      }
      if (k === "starfall" && !still) { // zvijezda padalica svakih ~4 s
        const f = (t % 4.2) / 0.9;
        if (f < 1) {
          const x0 = W * 0.85 - f * W * 0.5, y0 = H * 0.12 + f * H * 0.35;
          const gr = g.createLinearGradient(x0, y0, x0 + 40, y0 - 22); gr.addColorStop(0, "rgba(255,242,191,.95)"); gr.addColorStop(1, "rgba(255,242,191,0)");
          g.strokeStyle = gr; g.lineWidth = 2; g.lineCap = "round"; g.globalAlpha = Math.sin(f * Math.PI);
          g.beginPath(); g.moveTo(x0, y0); g.lineTo(x0 + 40, y0 - 22); g.stroke(); g.globalAlpha = 1;
        }
      }
    }
  }
  JR.ambient = (canvas, sid, n, seed) => {
    const a = new Ambient(canvas, AMB[sid] || "petals", n, seed);
    JR.loop(canvas, (now, still) => a.draw(now, still));
    if (RM()) requestAnimationFrame(() => a.draw(0, true));
    return a;
  };

  /* ================================================================== model igrača */
  const app = (JR.app = { tab: "album", page: null, filter: "all", frame: "", fest: "active" });
  const P = () => app.player;
  JR.fs = (fid) => P().flowers[fid] || { tier: 0, claim: "", isNew: 0, grown: 0, stash: 0, seeds: 0, week: false };
  JR.ss = (sid) => P().seasons[sid] || { status: "locked" };
  JR.playable = (sid) => { const st = JR.ss(sid).status; return st === "active" || st === "open" || st === "owned" || (st === "event" && app.fest !== "off" && app.fest !== "before"); };
  JR.stats = (sid) => {
    const s = JR.season(sid);
    const o = { total: s.roster.length, kept: 0, crystals: 0, seen: 0, rewards: 0, coins: 0, fresh: 0, grown: 0 };
    s.roster.forEach((r) => {
      const f = JR.fs(r.id);
      if (f.tier >= 1) o.seen++;
      if (f.tier >= 2) o.kept++;
      if (f.tier >= 3) { o.crystals++; o.grown++; }
      if (f.claim === "ready") { o.rewards++; o.coins += JR.T3_COINS[r.rarity]; }
      if (f.isNew) o.fresh++;
    });
    return o;
  };
  JR.meadow = (sid) => {
    const s = JR.season(sid);
    const spots = JR.spots(sid);
    let n = 0;
    const grown = spots.map((sp) => { const r = s.roster[Math.min(sp[3], s.roster.length - 1)]; const g = JR.fs(r.id).grown >= sp[4]; if (g) n++; return g; });
    return { n, of: spots.length, grown };
  };
  JR.totals = () => {
    let kept = 0, total = 0, grown = 0, rewards = 0, meadows = 0, fresh = 0;
    JR.SEASONS.forEach((s) => {
      if (s.kind === "event" && (app.fest === "off" || app.fest === "before")) return;
      const st = JR.stats(s.id);
      kept += st.kept; total += st.total; rewards += st.rewards; fresh += st.fresh;
      s.roster.forEach((r) => (grown += JR.fs(r.id).grown));
      if (s.kind !== "event" && JR.playable(s.id) && JR.meadow(s.id).n >= 13) meadows++;
    });
    return { kept, total, grown, rewards, meadows, fresh };
  };
  /** Redoslijed knjige: besplatne po redu, 9. sezona, teme; festival prvi dok traje, zadnji poslije. */
  JR.book = () => {
    const base = JR.SEASONS.filter((s) => s.kind !== "event").map((s) => s.id);
    if (app.fest === "active") return ["bloom_festival", ...base];
    if (app.fest === "after") return [...base, "bloom_festival"];
    return base;
  };
  JR.chapterNo = (sid) => JR.SEASONS.filter((s) => s.kind !== "event").findIndex((s) => s.id === sid) + 1;
  /** Ulazak u Album: stranica s NEW (aktivna prva), pa s nagradom, pa aktivna sezona. */
  JR.entryPage = () => {
    const b = JR.book();
    const act = P().active;
    if (JR.stats(act).fresh) return act;
    return b.find((id) => JR.stats(id).fresh) || b.find((id) => JR.stats(id).rewards) || act;
  };

  /* ================================================================== montiranje */
  JR.mount = (opt = {}) => {
    const preset = MM.param("preset", opt.preset || "mid");
    app.player = JSON.parse(JSON.stringify(JR.PRESETS[preset]));
    app.preset = preset;
    app.fest = MM.param("fest", opt.fest || app.player.festival || "active");
    app.frame = MM.param("frame", opt.frame || "");
    const tot = JR.totals();
    const ph = (JR.ph = MM.phone.mount({ tab: "journal", coins: P().coins, seeds: P().seeds, flowers: P().crystals,
      badges: tot.rewards ? { journal: tot.rewards } : {}, season: P().active }));
    const root = (JR.root = el("div", "jr", ph.page));
    const fk = JR.fk();
    root.dataset.frame = fk; // base | pressed | night | gold — sve tačke okvira su --jf-* + 3 crteža ispod
    el("div", "jr-frame", root);
    ["tl", "tr", "bl", "br"].forEach((c) => img(ART + "book/corner_" + fk + ".svg", "jr-orn " + c, root));
    const inn = el("div", "jr-in", root);

    const head = el("div", "jr-head", inn);
    const pl = el("div", "jr-plaque", head);
    img(ART + "book/ribbon_" + JR.fk() + ".svg", "jr-ribbon", pl);
    el("span", "jr-title", pl, "Bloom Album");
    const total = el("div", "jr-total", head);
    img(ico("chrome/icon_flower"), "", total);
    JR.totalEl = el("div", "", total, `<b>${tot.kept} / ${tot.total}</b><span>blooms kept</span>`);

    const tabs = (JR.tabsEl = el("div", "jr-tabs", inn));
    [["album", "Album", S.book], ["seasons", "Seasons", S.list], ["blooms", "Blooms", S.grid]].forEach(([id, label, icon]) => {
      const b = el("button", "jr-tab", tabs, icon + `<span>${label}</span>`);
      b.dataset.tab = id;
      b.addEventListener("click", () => JR.setTab(id));
    });
    JR.panels = el("div", "jr-panels", inn);
    JR.pAlbum = el("div", "jr-panel", JR.panels);
    JR.pSeasons = el("div", "jr-panel", JR.panels);
    JR.pBlooms = el("div", "jr-panel", JR.panels);
    const short = ph.page.clientHeight < 680;
    if (short) root.dataset.short = "1";
    JR.updateBadges();
    JR.layerFinger();
    return ph;
  };

  JR.updateBadges = () => {
    const tot = JR.totals();
    const ab = JR.tabsEl.querySelector('[data-tab="album"]');
    let bd = ab.querySelector(".jr-tab-badge");
    if (tot.rewards) { if (!bd) bd = el("span", "jr-tab-badge", ab); bd.textContent = tot.rewards; } else if (bd) bd.remove();
    const nb = JR.ph.nav && JR.ph.nav.querySelector('[data-tab="journal"] .mm-badge');
    if (nb) { if (tot.rewards) nb.textContent = tot.rewards; else nb.remove(); }
    JR.totalEl.innerHTML = `<b>${tot.kept} / ${tot.total}</b><span>blooms kept</span>`;
  };

  JR.setTab = (id, o = {}) => {
    app.tab = id;
    JR.tabsEl.querySelectorAll(".jr-tab").forEach((b) => b.classList.toggle("is-on", b.dataset.tab === id));
    JR.pAlbum.hidden = id !== "album";
    JR.pSeasons.hidden = id !== "seasons";
    JR.pBlooms.hidden = id !== "blooms";
    if (id === "album" && !JR.pAlbum.firstChild) JR.renderAlbum(o.page);
    if (id === "seasons") JR.renderSeasons();
    if (id === "blooms") JR.renderBlooms(o.filter);
    const panel = id === "album" ? JR.pAlbum : id === "seasons" ? JR.pSeasons : JR.pBlooms;
    if (!RM() && o.anim !== false && JR.ready) {
      wc(panel, "transform, opacity");
      JR.tween({ dur: 0.18, update: (e) => { panel.style.opacity = e; panel.style.transform = `translateY(${(1 - e) * 6}px)`; }, done: () => { panel.style.transform = ""; wc(panel, ""); } });
    }
  };

  /* ================================================================== Album */
  JR.renderAlbum = (page) => {
    const p = JR.pAlbum;
    p.innerHTML = "";
    JR.rail = el("div", "jr-rail", p);
    JR.bookEl = el("div", "jr-book", p);
    app.page = page || app.page || JR.entryPage();
    JR.buildRail();
    JR.sheet = JR.buildSheet(app.page);
    JR.bookEl.appendChild(JR.sheet);
    JR.wireSheet(JR.sheet);
    JR.centerRail(false);
  };

  JR.buildRail = () => {
    JR.rail.innerHTML = "";
    JR.book().forEach((sid) => {
      const s = JR.season(sid), v = SV[sid], st = JR.stats(sid), play = JR.playable(sid);
      const b = el("button", "jr-dt" + (sid === app.page ? " is-on" : ""), JR.rail);
      b.dataset.sid = sid;
      b.style.setProperty("--dt-bg", v.tab);
      b.style.setProperty("--dt-ink", v.tabInk);
      JR.emblem(sid, b, play);
      el("span", "jr-dt-name", b, s.name);
      if (!play) img(ico("chrome/icon_lock_ink"), "jr-dt-lock", b);
      if (st.rewards) el("span", "jr-dt-dot", b, String(st.rewards));
      else if (st.fresh) el("span", "jr-dt-dot is-new", b);
      b.addEventListener("click", () => JR.turnTo(sid));
    });
  };
  JR.centerRail = (anim) => {
    const b = JR.rail.querySelector(".is-on");
    if (!b) return;
    const target = clamp(b.offsetLeft - (JR.rail.clientWidth - b.offsetWidth) / 2, 0, JR.rail.scrollWidth - JR.rail.clientWidth);
    if (!anim || RM()) { JR.rail.scrollLeft = target; return; }
    const from = JR.rail.scrollLeft;
    JR.tween({ dur: 0.36, ease: E.inOut, update: (e) => (JR.rail.scrollLeft = lerp(from, target, e)) });
  };

  JR.buildSheet = (sid) => {
    const s = JR.season(sid), v = SV[sid], ss = JR.ss(sid), st = JR.stats(sid), play = JR.playable(sid);
    const sh = el("div", "jr-sheet");
    sh.dataset.sid = sid;
    sh.dataset.season = sid;
    /* ---- baner ---- */
    const ban = el("div", "jr-ban", sh);
    const sc = el("div", "jr-scene", ban);
    const bg = img(JR.sceneUrl(sid), "jr-scene-bg", sc);
    bg.style.objectPosition = v.pos;
    if (!play) bg.style.filter = "saturate(0.55) brightness(" + (v.dark ? 0.8 : 1.02) + ")";
    const veil = el("div", "jr-scene-veil", sc);
    veil.style.background = v.dark
      ? "linear-gradient(90deg, rgba(14,10,28,.62) 0%, rgba(14,10,28,.38) 45%, rgba(14,10,28,0) 75%)"
      : "linear-gradient(90deg, rgba(255,248,240,.82) 0%, rgba(255,248,240,.55) 45%, rgba(255,248,240,0) 75%)";
    const cv = el("canvas", "", sc);
    JR.ambient(cv, sid, 12, s.index * 31 + 5);
    const txt = el("div", "jr-scene-txt", sc);
    txt.style.setProperty("--scene-ink", v.dark ? "#FFF8F0" : "#1A1A14");
    el("div", "jr-chapter", txt, s.kind === "event" ? "Festival" : s.kind === "paid" ? "Theme · Chapter " + JR.chapterNo(sid) : "Chapter " + JR.chapterNo(sid));
    el("div", "jr-tagline", txt, s.kind === "event" ? "Comes back every year.<br>Nothing is lost." : s.tagline);
    const sig = JR.signature(sid);
    const fl = img(play && JR.hasArt(sig.id) ? JR.flowerUrl(sig.id, 3) : JR.silhouetteUrl(sig.id, 3), "jr-scene-flower", sc);
    if (!play) fl.style.opacity = "0.35"; // stoji: na stranici su već ambijent + sjaj nagrade (budžet § 9)

    const bar = el("div", "jr-bar", ban);
    const L = el("div", "jr-bar-l", bar);
    el("div", "jr-bar-name", L, s.name);
    const sub = el("div", "jr-bar-sub", L);
    if (s.kind === "event") {
      const grown = s.roster.filter((r) => JR.fs(r.id).tier >= 3).length;
      sub.innerHTML = `<span class="jr-meter"><i style="width:${(grown / 6) * 100}%;background:var(--pink-deep)"></i></span>${grown} / 6 grown · Mar 18 – Apr 7`;
    } else if (play) {
      sub.innerHTML = `<span class="jr-meter"><i style="width:${(st.kept / st.total) * 100}%"></i></span>${st.kept} / ${st.total} kept
        <span class="jr-chip-mini"><img src="${ico("chrome/icon_flower")}">${st.crystals}</span>`;
    } else if (ss.status === "theme") {
      sub.innerHTML = `Theme pack · ${st.total} blooms`;
    } else {
      sub.innerHTML = `<img src="${ico("chrome/icon_lock_ink")}">Locked · ${st.total} blooms`;
    }
    JR.barAction(bar, sid);
    bar.addEventListener("click", (e) => { if (!e.target.closest(".jr-btn")) JR.scrollSheet(0); });

    /* ---- kartice iznad mreže ---- */
    if (!play && ss.status !== "theme" && s.kind !== "event") sh.appendChild(JR.unlockCard(sid));
    if (ss.status === "theme") sh.appendChild(JR.themeCard(sid));
    if (s.kind === "event") sh.appendChild(JR.festCard());

    /* ---- mreža ---- */
    const grid = el("div", "jr-grid", sh);
    s.roster.forEach((r) => grid.appendChild(JR.card(r.id)));

    /* ---- livada ---- */
    if (play && s.kind !== "event") {
      const m = JR.meadow(sid);
      if (JR.emblemUrl(sid)) {
        // ukras zaglavlja sezone (art headers/<sezona>/ornament.svg): naslov ide u mirnu sredinu
        const oh = el("div", "jr-ornhead", sh);
        img(ART + "headers/" + sid + "/ornament.svg", "", oh);
        el("div", "", oh, `<b>Meadow</b><span>${m.n >= m.of ? "Complete" : m.n + " / " + m.of + " grown"}</span>`);
      }
      sh.appendChild(JR.meadowCard(sid, !!JR.emblemUrl(sid)));
    }
    if (s.kind === "event" && app.fest === "after") {
      const c = el("div", "jr-card", sh);
      c.innerHTML = `<div class="jr-card-h">${S.bunting}<b>See you next year</b></div><p>The festival flowers rest until next year. Your collection stays.</p>`;
    }
    if (play && st.crystals === st.total && s.kind !== "event") el("div", "jr-stamp", sc, "Complete");
    el("div", "jr-page-end", sh);
    return sh;
  };

  JR.barAction = (bar, sid) => {
    const old = bar.querySelector(".jr-btn, .jr-state-chip");
    if (old) old.remove();
    const st = JR.stats(sid), ss = JR.ss(sid), play = JR.playable(sid), s = JR.season(sid);
    if (st.rewards) {
      const b = el("button", "jr-btn gold", bar, `<img src="${ico("chrome/icon_coin")}">Collect ${st.coins}`);
      b.addEventListener("click", (e) => { e.stopPropagation(); JR.claimAll(sid); });
    } else if (play && s.kind !== "event" && st.crystals === st.total) {
      el("span", "jr-state-chip ok", bar, S.check() + "Complete");
    } else if (ss.status === "ready") {
      el("span", "jr-state-chip ok", bar, S.check() + "Ready");
    }
  };

  JR.card = (fid) => {
    const r = JR.flower(fid), f = JR.fs(fid), sid = r.season;
    const locked = f.tier < 1 || !JR.playable(sid);
    const c = el("div", "fc r" + r.rarity + (locked ? " is-locked" : "") + (f.isNew && !locked ? " is-new" : "") + (f.claim === "ready" ? " is-ready" : ""));
    c.dataset.fid = fid;
    const glow = el("div", "fc-glow", c);
    const pl = el("div", "fc-plate", c);
    el("div", "fc-soil", pl);
    const art = img(locked ? JR.silhouetteUrl(fid, 3) : JR.flowerUrl(fid, f.tier), "fc-art", pl);
    el("div", "fc-hi", pl);
    if (!locked) el("div", "fc-rar", pl, JR.rarityMark(r.rarity));
    if (f.isNew && !locked) el("div", "fc-tag", pl, "NEW");
    if (f.week && !locked) el("div", "fc-week", pl, "Week");
    el("div", "fc-name", c, locked ? "???" : r.display_name);
    const foot = el("div", "fc-foot", c);
    if (f.claim === "ready") {
      const b = el("button", "fc-claim", foot, `<img src="${ico("chrome/icon_coin")}">+${JR.T3_COINS[r.rarity]}`);
      b.addEventListener("click", (e) => { e.stopPropagation(); JR.claim(fid); });
    } else {
      el("div", "fc-pips", foot, pips(locked ? 0 : f.tier));
    }
    // T3: iskre na ploči. Budžet § 9 (≤ 2 petlje po ekranu): kartica sama stoji (kao red u
    // Journalu igre); jedina petlja na kartici je nagrada koja čeka — sjaj + njene iskre zajedno.
    const sparks = [];
    if (!locked && f.tier >= 3) {
      [[0.16, 0.34, 0], [0.84, 0.5, 0.9], [0.22, 0.66, 1.7]].forEach(([x, y, ph], i) => {
        const sp = el("div", "fc-spark", pl, S.spark());
        sp.style.left = x * 100 + "%"; sp.style.top = y * 100 + "%";
        if (i > 0 && f.claim !== "ready") { sp.remove(); return; }
        sp.style.opacity = "0.8"; sp.style.transform = "scale(0.85)";
        sparks.push([sp, ph]);
      });
    }
    if (f.claim === "ready" && !locked) {
      wc(glow, "opacity");
      sparks.forEach(([sp]) => wc(sp, "transform, opacity"));
      JR.loop(glow, (now) => {
        glow.style.opacity = (0.45 + 0.45 * (0.5 + 0.5 * Math.sin((now / 1.6) * Math.PI * 2 + fid.length))).toFixed(3);
        for (const [sp, ph] of sparks) { const k = 0.5 + 0.5 * Math.sin((now + ph + fid.length * 0.3) * 2.4); sp.style.opacity = k.toFixed(2); sp.style.transform = `scale(${(0.6 + 0.5 * k).toFixed(2)})`; }
      });
      if (RM()) { glow.style.opacity = "0.8"; sparks.forEach(([sp]) => { sp.style.opacity = "0.8"; sp.style.transform = "scale(0.85)"; }); }
    }
    c.addEventListener("click", () => (locked ? JR.openMystery(fid) : JR.openDetail(fid, c)));
    return c;
  };

  JR.unlockCard = (sid) => {
    const s = JR.season(sid), ss = JR.ss(sid), prev = JR.season(s.prev);
    const c = el("div", "jr-card");
    const ready = ss.status === "ready";
    const t3 = ss.req ? ss.req.t3 : 0, coins = ss.req ? ss.req.coins : 0;
    const ok1 = t3 >= s.t3_flowers_required, ok2 = coins >= s.coins_cost;
    c.innerHTML = `<div class="jr-card-h"><img src="${ico("chrome/icon_lock_ink")}" style="width:24px;height:24px"><b>To unlock ${s.name}</b></div>
      <div class="jr-req">
        <div class="jr-req-row"><img src="${ico("chrome/icon_flower")}">★3 from ${prev ? prev.name : "last season"}<span class="jr-r ${ok1 ? "ok" : ""}">${fmt(Math.min(t3, s.t3_flowers_required))} / ${s.t3_flowers_required}</span></div>
        <span class="jr-meter"><i style="width:${clamp(t3 / s.t3_flowers_required) * 100}%"></i></span>
        <div class="jr-req-row"><img src="${ico("chrome/icon_coin")}">Coins<span class="jr-r ${ok2 ? "ok" : ""}">${fmt(Math.min(coins, s.coins_cost))} / ${fmt(s.coins_cost)}</span></div>
        <span class="jr-meter is-gold"><i style="width:${clamp(coins / s.coins_cost) * 100}%"></i></span>
      </div>`;
    if (ready) el("div", "jr-ready", c, S.check() + "Ready to unlock!");
    const b = el("button", "jr-btn " + (ready ? "peach wide" : "ghost"), c, ready ? "Unlock on Home" : "See it on Home");
    b.style.width = "100%";
    b.addEventListener("click", () => JR.toast(ready ? "Opens Home → season card with Unlock" : "Opens Home → season card"));
    return c;
  };
  JR.themeCard = (sid) => {
    const c = el("div", "jr-card");
    c.innerHTML = `<div class="jr-card-h"><img src="${ico("ui/chrome/tab_shop".replace("ui/", ""))}" style="width:26px;height:26px"><b>Theme pack</b></div>
      <p>Six new flowers, a new field and music. Play it any time once it is yours.</p>`;
    const b = el("button", "jr-btn ghost", c, "See in the Shop");
    b.style.width = "100%";
    b.addEventListener("click", () => JR.toast("Opens Shop → Seasons"));
    return c;
  };
  JR.festCard = () => {
    const s = JR.FEST;
    const grown = s.roster.filter((r) => JR.fs(r.id).tier >= 3).length;
    const c = el("div", "jr-card");
    c.innerHTML = `<div class="jr-card-h">${S.bunting}<b>Festival rewards</b><span class="jr-r">${grown} / 6</span></div>`;
    const tr = el("div", "jr-track", c);
    const line = el("div", "jr-track-line", tr);
    // medalje su u sredinama tri kolone (1/6, 3/6, 5/6); traka puni do medalje koju je igrač dostigao
    const x = grown <= 2 ? (grown / 2) * (1 / 6) : 1 / 6 + ((grown - 2) / 4) * (4 / 6);
    el("i", "", line).style.width = `calc((100% + 100% / 5) * ${x.toFixed(4)})`;
    const icons = { frame: ico("res://assets/ui/wardrobe/slot_album.svg"), meadow: ico("res://assets/ui/home/meadow_wreath.svg"), pip: ico("res://assets/ui/wardrobe/slot_pip.svg") };
    s.track.forEach((m) => {
      const on = grown >= m.at;
      const d = el("div", "jr-medal" + (on ? " on" : ""), tr);
      d.innerHTML = `<div class="m"><img src="${icons[m.kind]}"></div>${on ? `<span class="ck">${S.check("#2D3436")}</span>` : ""}
        <b>${m.title}</b><span>${on ? "Yours" : m.at + " grown"}</span>`;
    });
    el("p", "", c, "Looks only. A look you miss can be bought for coins after the festival.");
    return c;
  };
  JR.meadowCard = (sid, noHead) => {
    const s = JR.season(sid), m = JR.meadow(sid), ss = JR.ss(sid);
    const c = el("div", "jr-card");
    if (!noHead) c.innerHTML = `<div class="jr-card-h"><img src="${ico("res://assets/ui/home/meadow_wreath.svg")}"><b>Meadow</b><span class="jr-r">${m.n >= m.of ? "Complete" : m.n + " / " + m.of}</span></div>`;
    const f = el("div", "jr-mfield", c);
    const bg = img(JR.sceneUrl(sid), "bg", f);
    if (!SV[sid].gen) bg.style.objectPosition = "50% 92%";
    JR.spots(sid).forEach((sp, i) => {
      const r = s.roster[Math.min(sp[3], s.roster.length - 1)];
      const g = m.grown[i];
      const d = el("div", "jr-mspot" + (g ? "" : " is-empty"), f);
      const size = 16 + (sp[2] / 168) * 22;
      d.style.width = size + "px"; d.style.height = size * 1.05 + "px";
      d.style.left = sp[0] + "%";
      d.style.top = (6 + ((sp[1] - 22) / 38) * 88) + "%";
      img(g ? JR.flowerUrl(r.id, 3) : JR.silhouetteUrl(r.id, 1), "", d);
    });
    const p = el("p", "", c);
    if (m.n >= m.of) p.innerHTML = ss.trophy === "claimed" ? "Meadow complete. The wreath is yours." : "Meadow complete!";
    else p.textContent = "Every ★3 you grow fills a spot in your meadow on Home.";
    if (m.n >= m.of && ss.trophy === "ready") {
      const b = el("button", "jr-btn peach", c, "Wreath ready on Home");
      b.addEventListener("click", () => JR.toast("Opens Home → wreath"));
    }
    return c;
  };

  JR.wireSheet = (sh) => {
    const bar = sh.querySelector(".jr-bar");
    let sceneH = 0;
    const upd = () => { if (!sceneH) sceneH = sh.querySelector(".jr-scene").offsetHeight; bar.classList.toggle("is-stuck", sh.scrollTop > sceneH - 2); };
    sh.addEventListener("scroll", upd);
    upd();
    // prevlačenje lijevo / desno = listanje (u knjizi; swipe huba ne radi ovdje)
    let sx = 0, sy = 0, on = false;
    sh.addEventListener("pointerdown", (e) => { sx = e.clientX; sy = e.clientY; on = true; });
    sh.addEventListener("pointerup", (e) => {
      if (!on) return; on = false;
      const dx = e.clientX - sx, dy = e.clientY - sy;
      if (Math.abs(dx) > 50 && Math.abs(dx) > Math.abs(dy) * 1.4) JR.turnBy(dx < 0 ? 1 : -1);
    });
  };
  JR.scrollSheet = (y, anim = true) => {
    const sh = JR.sheet;
    if (!sh) return;
    if (!anim || RM()) { sh.scrollTop = y; sh.dispatchEvent(new Event("scroll")); return; }
    const from = sh.scrollTop;
    JR.tween({ dur: 0.45, ease: E.inOut, update: (e) => { sh.scrollTop = lerp(from, y, e); sh.dispatchEvent(new Event("scroll")); } });
  };
  JR.cardEl = (fid) => (JR.sheet ? JR.sheet.querySelector(`.fc[data-fid="${fid}"]`) : null);

  /* ================================================================== listanje */
  JR.turnBy = (d) => {
    const b = JR.book();
    const i = b.indexOf(app.page) + d;
    if (i < 0 || i >= b.length) { JR.nudge(d); return; }
    JR.turnTo(b[i]);
  };
  JR.nudge = (d) => { // kraj knjige: mali odskok
    if (RM()) return;
    const sh = JR.sheet;
    wc(sh, "transform");
    JR.tween({ dur: 0.32, ease: E.lin, update: (e, p) => (sh.style.transform = `translateX(${(-d * 14 * Math.sin(p * Math.PI)).toFixed(1)}px)`), done: () => { sh.style.transform = ""; wc(sh, ""); } });
  };
  JR.turning = false;
  /** Stara stranica se okreće oko hrpta (scale.x 1 → 0, pivot lijevo), nova je ispod — ili obrnuto unazad. */
  JR.turnTo = (sid, o = {}) => {
    if (sid === app.page || JR.turning) return;
    const b = JR.book();
    const dir = b.indexOf(sid) > b.indexOf(app.page) ? 1 : -1;
    const old = JR.sheet;
    const nw = JR.buildSheet(sid);
    app.page = sid;
    JR.rail.querySelectorAll(".jr-dt").forEach((t) => t.classList.toggle("is-on", t.dataset.sid === sid));
    JR.centerRail(true);
    JR.sheet = nw;
    JR.wireSheet(nw);
    const DUR = o.dur || 0.52;
    if (RM()) {
      JR.bookEl.appendChild(nw);
      nw.style.opacity = 0;
      JR.turning = true;
      wc(nw, "opacity");
      JR.tween({ dur: 0.16, ease: E.lin, update: (e) => (nw.style.opacity = e), done: () => { old.remove(); nw.style.opacity = ""; wc(nw, ""); JR.turning = false; } });
      return;
    }
    JR.turning = true;
    const top = dir > 0 ? old : nw, under = dir > 0 ? nw : old;
    if (dir > 0) JR.bookEl.insertBefore(nw, old); else JR.bookEl.appendChild(nw);
    const shade = el("div", "jr-shade", under);
    shade.style.background = "linear-gradient(90deg, rgba(26,26,20,.32), rgba(26,26,20,.12))";
    const edge = el("div", "jr-edge", top);
    edge.style.right = "0";
    edge.style.transformOrigin = "100% 50%";
    top.style.boxShadow = "6px 0 14px rgba(26,26,20,0.18)";
    [top, under, edge].forEach((n) => wc(n, "transform"));
    wc(shade, "opacity");
    JR.tween({
      dur: DUR, ease: dir > 0 ? E.inOut : E.inOut,
      update: (e) => {
        const k = dir > 0 ? e : 1 - e;            // 0 = stranica ravna, 1 = okrenuta
        const sx = Math.max(0.001, 1 - k);
        top.style.transform = `scaleX(${sx.toFixed(4)})`;
        edge.style.opacity = (Math.sin(k * Math.PI) * 1.1).toFixed(3);
        edge.style.transform = `scaleX(${(1 / sx).toFixed(4)})`; // 18 px na ekranu dok se stranica sužava
        shade.style.opacity = (dir > 0 ? (1 - e) : e) * 0.9;
        under.style.transform = `translateX(${((dir > 0 ? 1 - e : e) * 10).toFixed(1)}px)`;
      },
      done: () => {
        old.remove();
        [top, under].forEach((x) => { x.style.transform = ""; x.style.boxShadow = ""; wc(x, ""); });
        shade.remove(); edge.remove();
        JR.turning = false;
      },
    });
  };

  /* ================================================================== Seasons (sadržaj) */
  JR.renderSeasons = () => {
    const p = JR.pSeasons;
    if (p.dataset.ver === String(JR.ver) && p.firstChild) return; // već izgrađeno za ovo stanje
    p.dataset.ver = String(JR.ver);
    p.innerHTML = "";
    const sc = el("div", "jr-scroll", p);
    JR.seasonsScroll = sc;
    const w = el("div", "jr-seasons", sc);
    const tot = JR.totals();
    const sum = el("div", "jr-sum", w);
    sum.innerHTML = `<div><div class="jr-cap">Your Album</div><div class="jr-sum-big">${tot.kept} / ${tot.total}<small>blooms kept</small></div>
      <div class="jr-sum-row"><span><img src="${ico("chrome/icon_flower")}">${fmt(tot.grown)} ★3 grown</span><span><img src="${ico("res://assets/ui/home/meadow_wreath.svg")}" style="width:24px">${tot.meadows} full meadows</span></div></div>
      <div class="jr-sum-pip"><img src="${JR.pipHead()}"></div>`;
    if (tot.rewards) {
      const b = el("button", "jr-btn gold", sum, `<img src="${ico("chrome/icon_coin")}">${tot.rewards} rewards waiting · Show`);
      b.addEventListener("click", () => JR.setTab("blooms", { filter: "rewards" }));
    }
    if (app.fest === "before") el("div", "jr-note", w, S.bunting + "<span>Bloom Festival — from Mar 18</span>");
    const groups = [["Events", (s) => s.kind === "event"], ["Seasons", (s) => s.kind === "free"], ["Theme packs", (s) => s.kind === "paid"]];
    if (app.fest === "after") groups.push(groups.shift());
    groups.forEach(([title, f]) => {
      const list = JR.book().map(JR.season).filter(f);
      if (!list.length) return;
      img(ART + "dividers/divider_flourish_" + JR.fk() + ".svg", "jr-divider", w);
      el("div", "jr-sec", w, `<span class="jr-cap">${title}</span><span class="jr-r">${list.length}</span>`);
      list.forEach((s) => w.appendChild(JR.chapterRow(s.id)));
    });
  };
  JR.chapterRow = (sid) => {
    const s = JR.season(sid), st = JR.stats(sid), ss = JR.ss(sid), play = JR.playable(sid), v = SV[sid];
    const r = el("button", "jr-ch");
    r.style.textAlign = "left";
    const th = el("div", "jr-ch-thumb", r);
    const bg = img(JR.sceneUrl(sid), "bg", th);
    bg.style.objectPosition = v.pos;
    if (!play) bg.style.filter = "saturate(0.55)";
    const sig = JR.signature(sid);
    const fl = img(play && JR.hasArt(sig.id) ? JR.flowerUrl(sig.id, 3) : JR.silhouetteUrl(sig.id, 3), "fl", th);
    if (!play) fl.style.opacity = "0.4";
    const t = el("div", "jr-ch-txt", r);
    el("div", "jr-ch-name", t, s.name);
    el("div", "jr-ch-tag", t, s.kind === "event" ? (app.fest === "after" ? "Rests until next year" : "Mar 18 – Apr 7 · Nothing is lost") : s.tagline);
    const pr = el("div", "jr-ch-prog", t);
    if (play) {
      const done = s.kind === "event" ? s.roster.filter((x) => JR.fs(x.id).tier >= 3).length : st.kept;
      pr.innerHTML = `<span class="jr-meter"><i style="width:${(done / st.total) * 100}%;${s.kind === "event" ? "background:var(--pink-deep)" : ""}"></i></span>${done} / ${st.total}`;
    } else if (ss.status === "theme") pr.innerHTML = `<span style="color:var(--ink-sub);font-weight:800">Theme pack · in the Shop</span>`;
    else if (ss.status === "ready") pr.innerHTML = `<span style="color:var(--ok-ink)">Ready to unlock!</span>`;
    else pr.innerHTML = `<span class="jr-meter"><i style="width:${clamp((ss.req ? ss.req.t3 : 0) / s.t3_flowers_required) * 100}%"></i></span>★3 ${ss.req ? ss.req.t3 : 0} / ${s.t3_flowers_required}`;
    const R = el("div", "jr-ch-r", r);
    if (st.rewards) el("span", "jr-ch-badge", R, String(st.rewards));
    else if (st.fresh && play) el("span", "jr-ch-badge new", R, "NEW");
    if (!play) img(ico("chrome/icon_lock_ink"), "lock", R);
    else if (st.crystals === st.total && s.kind !== "event") R.insertAdjacentHTML("beforeend", S.check());
    R.insertAdjacentHTML("beforeend", `<span class="chev">${S.chev("r")}</span>`);
    r.addEventListener("click", () => JR.openPage(sid));
    return r;
  };
  JR.openPage = (sid) => {
    if (!JR.pAlbum.firstChild) { app.page = sid; JR.setTab("album"); return; }
    JR.setTab("album", { anim: false });
    JR.turnTo(sid);
  };

  /* ================================================================== Blooms (indeks) */
  const FILTERS = [["all", "All"], ["rewards", "Rewards"], ["new", "New"], ["missing", "Missing"]];
  function passes(fid, flt) {
    const f = JR.fs(fid), r = JR.flower(fid), play = JR.playable(r.season);
    if (flt === "rewards") return f.claim === "ready";
    if (flt === "new") return !!f.isNew && play;
    if (flt === "missing") return play && f.tier < 3;
    return true;
  }
  JR.renderBlooms = (flt) => {
    const prev = app.filter;
    app.filter = flt || app.filter || "all";
    const p = JR.pBlooms;
    if (p.dataset.ver === String(JR.ver) && JR.bloomsScroll && p.contains(JR.bloomsScroll)) {
      JR.filterBlooms(app.filter !== prev);
      return;
    }
    p.dataset.ver = String(JR.ver);
    p.innerHTML = "";
    const fb = el("div", "jr-filters", p);
    const seasons = JR.book().filter((sid) => !(JR.season(sid).kind === "event" && (app.fest === "off" || app.fest === "before")));
    FILTERS.forEach(([id, label]) => {
      let n = 0;
      seasons.forEach((sid) => JR.season(sid).roster.forEach((r) => (n += passes(r.id, id) ? 1 : 0)));
      const c = el("button", "jr-chip" + (id === app.filter ? " is-on" : ""), fb, (id === "rewards" && n ? '<span class="dot"></span>' : "") + `${label}<em>${n}</em>`);
      c.dataset.f = id;
      c.addEventListener("click", () => JR.renderBlooms(id));
    });
    const sc = el("div", "jr-scroll", p);
    JR.bloomsScroll = sc;
    const w = el("div", "jr-index", sc);
    seasons.forEach((sid) => {
      const s = JR.season(sid), st = JR.stats(sid);
      const list = s.roster; // sve pločice; filter ih samo sakrije (JR.filterBlooms)
      const sec = el("div", "jr-isec", w); // svaka sezona svoj blok: zaglavlje se lijepi samo dok traje njen blok
      const h = el("div", "jr-ih", sec);
      h.dataset.sid = sid;
      JR.emblem(sid, h, JR.playable(sid));
      el("b", "", h, s.name);
      el("span", "", h, JR.playable(sid) ? `${st.kept} / ${st.total}` : "Locked");
      el("span", "open", h, "Open " + S.chev("r"));
      // Zalijepljeno zaglavlje je pravi element: tap OTVARA stranicu sezone; red ispod ga nikad ne dobije.
      h.addEventListener("click", () => JR.openPage(sid));
      const g = el("div", "jr-igrid", sec);
      list.forEach((r) => g.appendChild(JR.tile(r.id)));
    });
    JR.filterBlooms(false);
  };
  /** Filter Blooms: sakrij pločice i sezone koje ne prolaze; prazan filter = Pip i poruka. */
  JR.filterBlooms = (toTop) => {
    const p = JR.pBlooms, w = p.querySelector(".jr-index");
    p.querySelectorAll(".jr-chip").forEach((c) => c.classList.toggle("is-on", c.dataset.f === app.filter));
    let any = 0;
    w.querySelectorAll(".jr-isec").forEach((sec) => {
      let n = 0;
      sec.querySelectorAll(".ft").forEach((t) => { const ok = passes(t.dataset.fid, app.filter); t.hidden = !ok; n += ok ? 1 : 0; });
      sec.hidden = !n;
      any += n;
    });
    const old = w.querySelector(".jr-empty");
    if (old) old.remove();
    if (toTop) JR.bloomsScroll.scrollTop = 0;
    if (!any) {
      const e = el("div", "jr-empty", w);
      const box = el("div", "jr-pipbox", e);
      try { new MM.Pip({ parent: box, size: 170, skin: "classic", view: "front", loop: "idle" }); } catch (err) { img(JR.pipHead(), "", box).style.cssText = "width:120px;margin:30px"; }
      const msg = { rewards: ["No rewards waiting", "Grow ★3 crystals in the Arena. Each new one gives coins here."],
        new: ["Nothing new yet", "Play a run to spot new blooms."], missing: ["Nothing missing!", "Every bloom you can grow is a ★3 crystal."] }[app.filter] || ["", ""];
      el("b", "", e, msg[0]); el("span", "", e, msg[1]);
    }
  };
  JR.tile = (fid) => {
    const r = JR.flower(fid), f = JR.fs(fid), locked = f.tier < 1 || !JR.playable(r.season);
    const t = el("button", "ft r" + r.rarity + (locked ? " is-locked" : ""));
    t.dataset.fid = fid;
    const pl = el("div", "ft-plate", t);
    img(locked ? JR.silhouetteUrl(fid, 3) : JR.flowerUrl(fid, f.tier), "a", pl);
    if (!locked) el("div", "fc-rar", pl, JR.rarityMark(r.rarity));
    const b = el("div", "ft-b", pl);
    if (f.claim === "ready") el("div", "ft-coin", b, `<img src="${ico("chrome/icon_coin")}">`);
    else if (f.isNew && !locked) el("div", "ft-new", b);
    el("div", "ft-name", t, locked ? "???" : r.display_name);
    t.addEventListener("click", () => (locked ? JR.openMystery(fid) : JR.openDetail(fid, t)));
    return t;
  };

  /* ================================================================== detalj cvijeta */
  JR.pipHead = () => {
    const svg = MM.svgText("res://assets/pip/hud/pip_hud_classic.svg");
    return svg ? MM.svgUrl(svg.replace(/<metadata>[\s\S]*?<\/metadata>/g, "")) : "";
  };
  const TIER_LABEL = { 1: "Seen", 2: "Kept", 3: "Crystal" };
  JR.detail = null;
  /** Otvori detalj: slika leti iz kartice (FLIP 0,32 s), zastor 0,22 s, sadržaj se pojavi redom. */
  JR.openDetail = (fid, fromEl, o = {}) => {
    const r = JR.flower(fid), f = JR.fs(fid), s = JR.season(r.season), v = SV[r.season];
    const page = JR.ph.page;
    if (JR.detail) JR.detail.root.remove();
    const D = {};
    const root = el("div", "jd", page);
    root.dataset.season = r.season;
    JR.root.style.setProperty("--x", "0");
    const veil = el("div", "jd-veil", root);
    const card = el("div", "jd-card", root);
    // okvir: detalj nosi iste --jf-* varijable (papir, zrnce)
    const cs = getComputedStyle(JR.root);
    ["--jf-paper", "--jf-well", "--jf-grain", "--jf-grain-size", "--hero-h", "--art-h", "--jf-active"].forEach((k) => card.style.setProperty(k, cs.getPropertyValue(k)));
    if (JR.root.dataset.short) card.dataset.short = "1";
    el("div", "jd-grab", card);
    const top = el("div", "jd-top", card);
    const x = el("button", "jd-x", top, S.chev("d"));
    x.setAttribute("aria-label", "Close");
    x.addEventListener("click", () => JR.closeDetail());
    const idx = s.roster.findIndex((q) => q.id === fid);
    el("div", "jd-crumb", top, `${s.name} · ${idx + 1} of ${s.roster.length}`);
    el("div", "", top).style.width = "48px";
    const scroll = el("div", "jd-scroll", card);

    const hero = el("div", "jd-hero", scroll);
    hero.dataset.dark = v.dark;
    const hb = img(JR.sceneUrl(r.season), "bg", hero);
    hb.style.objectPosition = "50% 58%";
    el("div", "jd-glow", hero);
    const cv = el("canvas", "", hero);
    JR.ambient(cv, r.season, 16, idx * 13 + 3);
    img(ART + "flower/portrait_" + ["", "common", "rare", "epic"][r.rarity] + ".svg", "jd-portrait", hero); // okvir detalja po rijetkosti
    ["tl", "tr", "bl", "br"].forEach((c) => img(ART + "flower/photo_corner_" + JR.fk() + ".svg", "jd-pc " + c, hero));
    const sel = Math.max(1, o.tier || f.tier);
    const has0 = f.tier >= sel; // T3 „Not yet" otvoren direktno: silueta, ne zadnji tier
    const art = img(has0 ? JR.flowerUrl(fid, sel) : JR.silhouetteUrl(fid, sel), "jd-art" + (has0 ? "" : " is-sil"), hero);
    el("div", "jd-rar", hero, JR.rarityMark(r.rarity));
    const tags = el("div", "jd-tags", hero);
    if (f.isNew) el("span", "fc-tag", tags, "NEW");
    if (f.week) el("span", "fc-week", tags, "Week");
    const sparks = [], sparkFns = [];
    [[0.24, 0.2, 0], [0.74, 0.28, 1.1], [0.66, 0.08, 2.1]].forEach(([sx, sy, ph]) => {
      const sp = el("div", "jd-sparkle", hero, S.spark());
      sp.style.left = sx * 100 + "%"; sp.style.top = sy * 100 + "%";
      sparks.push(sp);
      D.tier = sel;
      sparkFns.push((now) => { const k = 0.5 + 0.5 * Math.sin((now + ph) * 2.2); sp.style.opacity = (D.tier >= 3 && JR.fs(fid).tier >= 3 ? k : 0).toFixed(2); sp.style.transform = `scale(${(0.5 + 0.6 * k).toFixed(2)}) rotate(${(now * 40) % 360}deg)`; });
      if (RM()) { sp.style.opacity = sel >= 3 && has0 ? "0.85" : "0"; sp.style.transform = "scale(0.9)"; }
    });
    const prev = el("button", "jd-nav prev", hero, S.chev("l"));
    const next = el("button", "jd-nav next", hero, S.chev("r"));
    if (idx === 0) prev.setAttribute("disabled", "");
    if (idx === s.roster.length - 1) next.setAttribute("disabled", "");
    prev.addEventListener("click", () => JR.stepDetail(-1));
    next.addEventListener("click", () => JR.stepDetail(1));

    const name = el("div", "jd-name", scroll, r.display_name);
    const pills = el("div", "jd-pills", scroll);
    const rp = el("span", "jd-pill rar r" + r.rarity, pills, JR.rarityMark(r.rarity) + JR.RARITY[r.rarity]);
    const rc = ["", "r1", "r2", "r3"][r.rarity];
    rp.style.setProperty("--rc-bg", `var(--${rc}-bg)`); rp.style.setProperty("--rc-edge", `var(--${rc}-edge)`);
    const sig = JR.signature(r.season);
    el("span", "jd-pill", pills, `<img src="${JR.hasArt(sig.id) ? JR.flowerUrl(sig.id, 3) : ""}">${s.name}`);
    if (f.week) el("span", "jd-pill week", pills, "Seed of the week");

    const tiers = el("div", "jd-tiers", scroll);
    const tierEls = [1, 2, 3].map((t) => {
      const has = f.tier >= t;
      const b = el("button", "jd-tier" + (has ? "" : " is-off") + (t === sel ? " is-sel" : ""), tiers);
      const pp = el("div", "p", b);
      const im = img(has ? JR.flowerUrl(fid, t) : JR.silhouetteUrl(fid, t), has ? "" : "is-sil", pp);
      el("b", "", b, "T" + t + (t === 3 ? " ✦" : ""));
      el("span", "", b, has ? TIER_LABEL[t] : "Not yet");
      b.addEventListener("click", () => JR.pickTier(t));
      return b;
    });

    const note = el("div", "jd-note", scroll);
    note.innerHTML = `<img src="${JR.pipHead()}"><q>${JR.NOTES[fid] || ""}</q><small>— from Pip's notes</small>`;
    const stats = el("div", "jd-stats", scroll);
    const isFest = s.kind === "event";
    [["chrome/icon_flower", f.grown, "Grown"], ["chrome/icon_flower", f.stash, "In stash"], ["chrome/icon_seed", f.seeds, "Seeds"]].forEach(([ic, n, l], i) => {
      const t = el("div", "jd-stat", stats);
      t.innerHTML = `<div><img src="${ico(ic)}" style="${i === 0 ? "filter:saturate(1.4)" : ""}"><b>${n}</b></div><span>${l}</span>`;
    });
    const find = el("div", "jd-find", scroll);
    find.innerHTML = `<div><img src="${ico("chrome/icon_seed")}">${isFest ? "Found in festival runs, any season" : `Found in ${s.name} runs and levels`}</div>
      <div><img src="${ico("chrome/tab_arena")}">Merge seeds in the Arena: T1 → T2 → T3</div>
      ${f.week ? `<div><img src="${ico("chrome/icon_special")}">Seed of the week: 1.5× this week</div>` : ""}`;

    const cta = el("div", "jd-cta", card);
    Object.assign(D, { root, veil, card, scroll, hero, art, fid, tier: sel, tierEls, sparks, cta, from: fromEl, name, pills, tiers, note, stats, find });
    JR.detail = D;
    JR.renderCta();
    // jedna petlja heroja: njihanje + disanje + iskre T3 (druga petlja ekrana je ambijent)
    wc(art, "transform");
    sparks.forEach((sp) => wc(sp, "transform, opacity"));
    JR.loop(art, (now) => { art.style.transform = `rotate(${(2.6 * Math.sin((now / 3.4) * Math.PI * 2)).toFixed(2)}deg) scale(${(1 + 0.018 * Math.sin((now / 2.3) * Math.PI * 2)).toFixed(4)})`; sparkFns.forEach((fn) => fn(now)); });

    // swipe dolje na heroju = zatvori
    let sy = 0, on = false;
    hero.addEventListener("pointerdown", (e) => { sy = e.clientY; on = true; });
    hero.addEventListener("pointerup", (e) => { if (on && e.clientY - sy > 70) JR.closeDetail(); on = false; });
    veil.addEventListener("click", () => JR.closeDetail());

    if (o.instant || !JR.ready) return D;
    /* ---- ulaz ---- */
    if (RM()) {
      JR.tween({ dur: 0.15, ease: E.lin, update: (e) => (root.style.opacity = e), done: () => (root.style.opacity = "") });
      return D;
    }
    veil.style.opacity = 0;
    wc(veil, "opacity"); wc(card, "transform, opacity");
    JR.tween({ dur: 0.22, ease: E.out, update: (e) => (veil.style.opacity = e), done: () => wc(veil, "") });
    JR.tween({ dur: 0.32, ease: E.out, update: (e) => { card.style.transform = `translateY(${((1 - e) * 46).toFixed(1)}px)`; card.style.opacity = Math.min(1, e * 1.6); }, done: () => wc(card, "") });
    // FLIP: slika iz kartice
    const src = fromEl && (fromEl.querySelector(".fc-art") || fromEl.querySelector("img.a"));
    if (src) {
      const fly = JR.flip(src, art, 0.34, E.out, () => { art.style.visibility = ""; src.style.visibility = ""; });
      if (fly) { art.style.visibility = "hidden"; src.style.visibility = "hidden"; }
    }
    [name, pills, tiers, note, stats, find, cta].forEach((n, i) => {
      wc(n, "transform, opacity");
      JR.tween({ delay: 0.08 + i * 0.04, dur: 0.24, ease: E.out, update: (e) => { n.style.opacity = e; n.style.transform = `translateY(${((1 - e) * 10).toFixed(1)}px)`; }, done: () => wc(n, "") });
    });
    return D;
  };
  JR.renderCta = () => {
    const D = JR.detail, r = JR.flower(D.fid), f = JR.fs(D.fid), coins = JR.T3_COINS[r.rarity];
    const s = JR.season(r.season);
    D.cta.innerHTML = "";
    if (s.kind === "event") {
      const grown = s.roster.filter((x) => JR.fs(x.id).tier >= 3).length;
      el("div", "jd-info", D.cta, `${S.bunting}<span>${f.tier >= 3 ? "Counts toward festival looks" : "Grow it to ★3 for festival looks"} · ${grown} / 6</span>`);
    } else if (f.claim === "ready") {
      const b = el("button", "jr-btn gold wide", D.cta, `<img src="${ico("chrome/icon_coin")}">Collect ${coins} coins`);
      b.addEventListener("click", () => JR.claim(D.fid, { from: b }));
    } else if (f.claim === "done") {
      el("div", "jd-info ok", D.cta, S.check() + "<span>Crystal reward collected</span>");
    } else {
      el("div", "jd-info", D.cta, `<img src="${ico("chrome/icon_coin")}"><span>Grow a ★3 crystal to earn ${coins} coins</span>`);
    }
  };
  JR.pickTier = (t) => {
    const D = JR.detail;
    if (!D || t === D.tier) return;
    const f = JR.fs(D.fid);
    D.tier = t;
    D.tierEls.forEach((b, i) => b.classList.toggle("is-sel", i + 1 === t));
    const has = f.tier >= t;
    const swap = () => { D.art.src = has ? JR.flowerUrl(D.fid, t) : JR.silhouetteUrl(D.fid, t); D.art.classList.toggle("is-sil", !has); };
    if (RM()) { swap(); D.art.style.opacity = ""; D.sparks.forEach((s) => (s.style.opacity = t >= 3 && has ? "0.85" : "0")); return; }
    const o0 = D.art.classList.contains("is-sil") ? 0.28 : 1, o1 = has ? 1 : 0.28; // silueta ostaje blijeda
    JR.tween({ dur: 0.12, ease: E.in, update: (e) => { D.art.style.opacity = (o0 * (1 - e)).toFixed(3); }, done: () => {
      swap();
      JR.tween({ dur: 0.28, ease: E.back, update: (e, p) => { D.art.style.opacity = (o1 * Math.min(1, p * 3)).toFixed(3); D.art.style.scale = (0.82 + 0.18 * e).toFixed(3); }, done: () => { D.art.style.scale = ""; D.art.style.opacity = ""; } });
    } });
  };
  JR.stepDetail = (d) => {
    const D = JR.detail;
    const r = JR.flower(D.fid), s = JR.season(r.season);
    const i = s.roster.findIndex((q) => q.id === D.fid) + d;
    if (i < 0 || i >= s.roster.length) return;
    const nf = s.roster[i].id;
    if (JR.fs(nf).tier < 1) { JR.toast("Not found yet"); return; }
    const from = JR.cardEl(nf);
    const old = D.root;
    JR.detail = null; // stari ostaje u DOM-u dok ne isklizi
    const nd = JR.openDetail(nf, from, { instant: true });
    // vodoravni klizni prelaz heroja
    if (RM()) { old.remove(); return; }
    nd.veil.style.opacity = 1;
    old.style.zIndex = 31;
    old.querySelector(".jd-veil").style.opacity = 0;
    const oc = old.querySelector(".jd-card");
    wc(oc, "transform"); wc(nd.card, "transform");
    JR.tween({ dur: 0.3, ease: E.inOut, update: (e) => { oc.style.transform = `translateX(${(-d * e * 105).toFixed(1)}%)`; nd.card.style.transform = `translateX(${(d * (1 - e) * 105).toFixed(1)}%)`; }, done: () => { old.remove(); nd.card.style.transform = ""; wc(nd.card, ""); } });
  };
  JR.closeDetail = () => {
    const D = JR.detail;
    if (!D) return;
    JR.detail = null;
    if (RM() || !JR.ready) {
      JR.tween({ dur: RM() ? 0.12 : 0, ease: E.lin, update: (e) => (D.root.style.opacity = 1 - e), done: () => D.root.remove() });
      return;
    }
    const tgt = JR.cardEl(D.fid) || (JR.bloomsScroll && JR.bloomsScroll.querySelector(`.ft[data-fid="${D.fid}"]`));
    const dst = tgt && (tgt.querySelector(".fc-art") || tgt.querySelector("img.a"));
    if (dst && dst.getBoundingClientRect().height > 0) {
      if (JR.flip(D.art, dst, 0.26, E.inOut, () => { dst.style.visibility = ""; })) { D.art.style.visibility = "hidden"; dst.style.visibility = "hidden"; }
    }
    wc(D.veil, "opacity"); wc(D.card, "transform, opacity");
    JR.tween({ dur: 0.22, ease: E.in, update: (e) => { D.veil.style.opacity = 1 - e; D.card.style.transform = `translateY(${(e * 60).toFixed(1)}px)`; D.card.style.opacity = 1 - e; }, done: () => D.root.remove() });
  };

  /* ---- cvijet još nije pronađen ---- */
  JR.openMystery = (fid) => {
    const r = JR.flower(fid), s = JR.season(r.season), play = JR.playable(r.season), ss = JR.ss(r.season);
    const root = el("div", "jm", JR.ph.page);
    const veil = el("div", "jd-veil", root);
    const c = el("div", "jm-card", root);
    c.style.setProperty("--jf-paper", getComputedStyle(JR.root).getPropertyValue("--jf-paper"));
    c.innerHTML = `<div class="jm-art"><img src="${JR.silhouetteUrl(fid, 3)}"></div><b>???</b><span class="s">Not found yet</span>
      <p>${play ? `Keep playing ${s.name} runs to discover this bloom.` : ss.status === "theme" ? `Part of the ${s.name} theme pack.` : `Unlock ${s.name} to discover this bloom.`}</p>`;
    const b = el("button", "jr-btn peach wide", c, "Got it");
    const close = () => { if (RM() || !JR.ready) { root.remove(); return; } JR.tween({ dur: 0.18, ease: E.in, update: (e) => { veil.style.opacity = 1 - e; c.style.transform = `translateY(${e * 100}%)`; }, done: () => root.remove() }); };
    b.addEventListener("click", close);
    veil.addEventListener("click", close);
    JR.mystery = { root, close, card: c, btn: b };
    if (!JR.ready) return;
    if (RM()) { JR.tween({ dur: 0.15, ease: E.lin, update: (e) => (root.style.opacity = e) }); return; }
    JR.tween({ dur: 0.2, ease: E.out, update: (e) => (veil.style.opacity = e) });
    JR.tween({ dur: 0.3, ease: E.out, update: (e) => (c.style.transform = `translateY(${((1 - e) * 100).toFixed(1)}%)`) });
  };

  /* ================================================================== uzimanje nagrade */
  /** Tap na „+60": coini u novčanik, bljesak i prsten, 6 coina lukom do brojača, pilula nestane. */
  JR.ver = 0; // mijenja se sa stanjem (nagrada): Seasons / Blooms se tada grade ponovo
  JR.claim = (fid, o = {}) => {
    JR.ver++;
    const f = JR.fs(fid), r = JR.flower(fid);
    if (f.claim !== "ready") return;
    const coins = JR.T3_COINS[r.rarity];
    f.claim = "done";
    const card = JR.cardEl(fid);
    const pill = o.from || (card && card.querySelector(".fc-claim"));
    const at = pill ? JR.local(pill) : { cx: 200, cy: 400 };
    JR.coinFly(at.cx, at.cy, coins, o.delay || 0, Math.min(6, o.maxCoins || 6));
    const done = () => {
      if (card) {
        const foot = card.querySelector(".fc-foot");
        card.classList.remove("is-ready");
        const glow = card.querySelector(".fc-glow");
        const tile = el("div", "fc-pips", null, pips(f.tier));
        if (RM()) { foot.innerHTML = ""; foot.appendChild(tile); glow.style.opacity = 0; return; }
        const p = foot.querySelector(".fc-claim");
        JR.tween({ dur: 0.16, ease: E.in, update: (e) => { if (p) { p.style.transform = `scale(${1 - e * 0.6})`; p.style.opacity = 1 - e; } glow.style.opacity = (1 - e) * 0.8; }, done: () => {
          foot.innerHTML = ""; foot.appendChild(tile); glow.remove();
          JR.tween({ dur: 0.3, ease: E.back, update: (e) => (tile.style.transform = `scale(${(0.6 + 0.4 * e).toFixed(3)})`) });
        } });
        card.querySelectorAll(".fc-spark").forEach((s, i) => i > 0 && s.remove());
      }
    };
    const fromDetail = !!(JR.detail && JR.detail.fid === fid);
    if (fromDetail && !RM()) {
      // iz detalja: pritisak dugmeta i prsten oko dugmeta; kartica ispod se tiho osvježi
      JR.tween({ delay: o.delay || 0, dur: 0.08, ease: E.out, update: (e) => pill && (pill.style.transform = `scale(${1 - 0.05 * e})`), done: () => pill && (pill.style.transform = "") });
      JR.ring(at.cx, at.cy, o.delay || 0);
      JR.after((o.delay || 0) + 0.22, done);
    } else if (card && !RM()) {
      // pritisak, bljesak ploče, prsten i iskre
      const box = card.querySelector(".fc-plate");
      JR.tween({ delay: o.delay || 0, dur: 0.08, ease: E.out, update: (e) => pill && (pill.style.transform = `scale(${1 - 0.07 * e})`) });
      const hi = card.querySelector(".fc-hi");
      JR.tween({ delay: (o.delay || 0) + 0.08, dur: 0.26, ease: E.lin, update: (e, p) => (hi.style.opacity = (Math.sin(p * Math.PI) * 0.65).toFixed(3)) });
      wc(card, "transform"); wc(hi, "opacity");
      JR.tween({ delay: (o.delay || 0) + 0.08, dur: 0.34, ease: E.back, update: (e, p) => (card.style.transform = `scale(${(1 + 0.06 * Math.sin(p * Math.PI)).toFixed(4)})`), done: () => { card.style.transform = ""; wc(card, ""); wc(hi, ""); } });
      const b = JR.local(box);
      JR.ring(b.cx, b.cy, o.delay || 0);
      JR.after((o.delay || 0) + 0.22, done);
    } else JR.after(o.delay || 0, done);
    if (JR.detail && JR.detail.fid === fid) JR.after((o.delay || 0) + 0.25, JR.renderCta);
    JR.after((o.delay || 0) + 0.3, () => {
      if (JR.sheet) JR.barAction(JR.sheet.querySelector(".jr-bar"), JR.flower(fid).season);
      JR.buildRail && JR.rail && (JR.buildRail(), JR.centerRail(false));
      JR.updateBadges();
    });
  };
  JR.claimAll = (sid) => {
    const list = JR.season(sid).roster.filter((r) => JR.fs(r.id).claim === "ready");
    list.forEach((r, i) => JR.claim(r.id, { delay: i * 0.14, maxCoins: Math.max(3, Math.floor(12 / list.length)) }));
  };
  JR.ring = (x, y, delay) => {
    const R = el("div", "fx-ring", JR.ph.layer);
    R.style.left = x + "px"; R.style.top = y + "px";
    wc(R, "transform, opacity");
    JR.tween({ delay: delay + 0.08, dur: 0.42, ease: E.out, update: (e) => { R.style.transform = `scale(${(0.5 + 1.1 * e).toFixed(3)})`; R.style.opacity = (1 - e).toFixed(3); }, done: () => R.remove() });
    for (let i = 0; i < 8; i++) {
      const sp = el("div", "fc-spark", JR.ph.layer, S.spark(i % 2 ? "#FFD56B" : "#FFF3C4"));
      sp.style.zIndex = 121;
      sp.style.left = x - 7 + "px"; sp.style.top = y - 7 + "px";
      wc(sp, "transform, opacity");
      const a = (i / 8) * Math.PI * 2 + 0.3;
      JR.tween({ delay: delay + 0.08, dur: 0.46, ease: E.out, update: (e, p) => {
        const d = 14 + 46 * e;
        sp.style.opacity = (1 - p * p).toFixed(3);
        sp.style.transform = `translate(${(Math.cos(a) * d).toFixed(2)}px, ${(Math.sin(a) * d).toFixed(2)}px) scale(${(1.1 - 0.6 * p).toFixed(3)})`;
      }, done: () => sp.remove() });
    }
  };
  /** Coini lete lukom do čipa u zaglavlju (kao berba na Home polju: ScatterBurst). */
  JR.coinFly = (x, y, coins, delay = 0, n = 6) => {
    const chip = JR.ph.coinChip;
    const t = JR.local(chip.querySelector("img"));
    const b = chip.querySelector("b");
    b.style.display = "inline-block";
    const startCoins = P().coins;
    P().coins += coins;
    const plus = el("div", "fx-plus", JR.ph.layer, "+" + coins);
    plus.style.left = x + "px"; plus.style.top = y - 26 + "px";
    wc(plus, "transform, opacity");
    JR.tween({ delay: delay + 0.1, dur: 0.8, ease: E.out, update: (e, p) => { plus.style.transform = `translateY(${(-30 * e).toFixed(2)}px)`; plus.style.opacity = (p < 0.7 ? Math.min(1, p * 6) : (1 - p) / 0.3).toFixed(3); }, done: () => plus.remove() });
    if (RM()) {
      const c = img(ico("chrome/icon_coin"), "fx-coin", JR.ph.layer);
      c.style.left = t.cx + "px"; c.style.top = t.cy + "px";
      JR.tween({ delay, dur: 0.3, ease: E.lin, update: (e, p) => (c.style.opacity = Math.sin(p * Math.PI).toFixed(3)), done: () => c.remove() });
      JR.after(delay + 0.15, () => { b.textContent = fmt(P().coins); b.style.color = "var(--gold)"; JR.after(0.4, () => (b.style.color = "")); });
      return;
    }
    let arrived = 0;
    for (let i = 0; i < n; i++) {
      const c = img(ico("chrome/icon_coin"), "fx-coin", JR.ph.layer);
      const a = -Math.PI / 2 + (i - (n - 1) / 2) * 0.55;
      const sx = x + Math.cos(a) * 34, sy = y + Math.sin(a) * 26 - 6;
      c.style.opacity = 0;
      c.style.left = "0px"; c.style.top = "0px";
      wc(c, "transform, opacity");
      const at = (px, py, k) => (c.style.transform = `translate(${px.toFixed(2)}px, ${py.toFixed(2)}px) scale(${k.toFixed(3)})`);
      JR.tween({ delay: delay + 0.1 + i * 0.05, dur: 0.18, ease: E.out, update: (e) => { c.style.opacity = 1; at(lerp(x, sx, e), lerp(y, sy, e), 0.5 + 0.6 * e); },
        done: () => JR.tween({ dur: 0.56, ease: E.inOut, update: (e) => {
          const mx = (sx + t.cx) / 2 + 40, my = Math.min(sy, t.cy) - 40;
          const u = 1 - e;
          at(u * u * sx + 2 * u * e * mx + e * e * t.cx, u * u * sy + 2 * u * e * my + e * e * t.cy, 1.1 - 0.35 * e);
        }, done: () => {
          c.remove();
          arrived++;
          b.textContent = fmt(Math.round(startCoins + (coins * arrived) / n));
          JR.tween({ dur: 0.36, ease: E.lin, update: (e, p) => { b.style.transform = `scale(${(1 + 0.22 * Math.sin(p * Math.PI)).toFixed(3)})`; b.style.color = p < 0.8 ? "var(--gold)" : ""; }, done: () => { b.style.transform = ""; b.style.color = ""; } });
        } }) });
    }
  };

  JR.toast = (txt) => {
    const t = el("div", "jr-toast", JR.ph.page, txt);
    JR.tween({ dur: 1.8, ease: E.lin, update: (e, p) => (t.style.opacity = (p < 0.1 ? p * 10 : p > 0.8 ? (1 - p) * 5 : 1).toFixed(3)), done: () => t.remove() });
  };

  /* ================================================================== prst i scenariji (video) */
  JR.layerFinger = () => { JR.finger = el("div", "jr-finger", JR.ph.layer); };
  let scen = null;
  JR.runScenario = (steps) => { scen = { steps: steps.map((s) => Object.assign({ done: false }, s)) }; };
  function stepScenario(now) {
    if (!scen) return;
    for (const s of scen.steps) {
      if (s.done || now < s.t) continue;
      stepTweens(s.t); // sve što je trebalo završiti prije ovog koraka (npr. listanje) je završeno
      stepLoops(s.t);
      s.done = true;
      const prev = JR._at; JR._at = s.t;
      try { s.do(); } catch (e) { console.error(e); window.__mmError = String(e); } finally { JR._at = prev; }
    }
  }
  /** Prst dođe do mete (0,45 s), pritisne (0,12 s) i okine akciju u trenutku t. */
  JR.tapStep = (t, target, action, opt = {}) => [
    { t: t - 0.5, do: () => {
      const node = typeof target === "function" ? target() : target;
      if (!node) return;
      const p = JR.local(node);
      const fx = JR.finger._x != null ? JR.finger._x : p.cx + 60, fy = JR.finger._y != null ? JR.finger._y : p.cy + 120;
      const tx = p.cx + (opt.dx || 0), ty = p.cy + (opt.dy || 0);
      JR.finger._x = tx; JR.finger._y = ty;
      JR.tween({ dur: 0.42, ease: E.inOut, update: (e) => { JR.finger.style.left = lerp(fx, tx, e) + "px"; JR.finger.style.top = lerp(fy, ty, e) + "px"; JR.finger.style.opacity = Math.max(parseFloat(JR.finger.style.opacity || 0), e); } });
    } },
    { t: t - 0.06, do: () => JR.tween({ dur: 0.2, ease: E.lin, update: (e, p) => (JR.finger.style.transform = `scale(${(1 - 0.22 * Math.sin(p * Math.PI)).toFixed(3)})`) }) },
    { t, do: () => { const node = typeof target === "function" ? target() : target; action ? action(node) : node && node.click(); } },
  ];
  JR.swipeStep = (t, dir, action) => [
    { t: t - 0.4, do: () => {
      const b = JR.local(JR.bookEl);
      const x0 = dir > 0 ? b.x + b.w * 0.8 : b.x + b.w * 0.2, x1 = dir > 0 ? b.x + b.w * 0.2 : b.x + b.w * 0.8, y = b.y + b.h * 0.45;
      const fx = JR.finger._x != null ? JR.finger._x : x0, fy = JR.finger._y != null ? JR.finger._y : y;
      JR.tween({ dur: 0.3, ease: E.inOut, update: (e) => { JR.finger.style.left = lerp(fx, x0, e) + "px"; JR.finger.style.top = lerp(fy, y, e) + "px"; JR.finger.style.opacity = 1; },
        done: () => JR.tween({ dur: 0.28, ease: E.in, update: (e) => { JR.finger.style.left = lerp(x0, x1, e) + "px"; JR.finger.style.transform = `scale(${(0.85).toFixed(2)})`; }, done: () => { JR.finger.style.transform = ""; JR.finger._x = x1; JR.finger._y = y; } }) });
    } },
    { t, do: () => (action ? action() : JR.turnBy(dir)) },
  ];
  JR.fingerHide = (t) => ({ t, do: () => JR.tween({ dur: 0.25, ease: E.lin, update: (e) => (JR.finger.style.opacity = 1 - e), done: () => { JR.finger._x = null; JR.finger._y = null; } }) });

  /* ================================================================== jedan tik */
  MM.onFrame((now) => { stepScenario(now); stepTweens(now); stepLoops(now); });
})();
