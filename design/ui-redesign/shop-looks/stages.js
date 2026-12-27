/* Shop · Looks mockup · stages.js — bine (scene) za Pip skinove.
 *
 * Bine su iz ui-art (design/ui-redesign/art/skin_stages, gen/stage_art.js): 960 × 1080, slojevi
 * sky · back · ground · side · [Pip] · front · fx, svaki 1080 × 1080 (60 px preklopa lijevo/desno).
 * Pip stopala na (480, 880); prednji rig ×1.8 (Pip ~410 visok) = MM.Pip box 460.8.
 * Ista bina u izlogu kartice (mala, mirna, <img>) i u pop-upu (velika, inline SVG, živi dijelovi).
 *
 *   MM.Stage.geom(W, H, zoom)          → { k, ox, oy, top, left, right }: CSS = o + art × k
 *   MM.Stage.mount(box, skin, W, H, { inline, zoom }) → geom + slojevi u kutiji (z 1 iza Pipa, z 3 ispred)
 *   MM.Stage.FEET                      → { x, y, x0, x1 } u jedinicama bine (hod: x0..x1)
 *   MM.Stage.PIP_BOX                   → 460.8: MM.Pip size = PIP_BOX × k
 *   new MM.StageAnim(g)                → živi dijelovi bine (oblaci, zastavice, čestice fx-*) po MM.now
 *   new MM.StageFx({ parent, kind, geom }) + burst(at, n, x)  → prasak čestica iz Pipa (kupovina, potpis)
 *
 * Kutija je uvijek POKRIVENA: k = max(W / 1060, H / 1080). Visoka kutija (20:9) reže bokove
 * bine, niska (16:9) reže vrh neba. Pip je uvijek u sredini (x 480).
 */
(function () {
  "use strict";
  const MM = window.MM;
  const AW = 960, AH = 1080, OVER = 60;
  const FEET = { x: 480, y: 880, x0: 220, x1: 740 };
  const PIP_BOX = 256 * 1.8;
  const LAYERS = ["sky", "back", "ground", "side", "front", "fx"];
  const FRONT = new Set(["front", "fx"]);
  const NS = "http://www.w3.org/2000/svg";
  const art = (skin) => {
    const A = window.MM_STAGE_ART || {};
    return A[skin] || A.classic;
  };

  function geom(Wb, Hb, zoom = 1) {
    const k = Math.max(Wb / (AW + 2 * OVER - 20), Hb / AH) * zoom;
    const ox = Wb / 2 - FEET.x * k;
    const oy = Hb - AH * k;
    return { k, ox, oy, top: -oy / k, left: -ox / k, right: (Wb - ox) / k, Wb, Hb };
  }

  /** URL-ovi slojeva (kartice, video warm-up). */
  const layerUrl = (skin, name) => {
    const a = art(skin);
    if (!a || !a[name]) return "";
    const u = MM.svgUrl(a[name]);
    MM.preload(u);
    return u;
  };

  function mount(box, skin, Wb, Hb, o = {}) {
    const a = art(skin);
    const g = geom(Wb, Hb, o.zoom || 1);
    g.skin = skin;
    g.layers = {};
    if (!a) return g;
    box.style.background = a.top;
    const css = `position:absolute;left:${(g.ox - OVER * g.k).toFixed(2)}px;top:${g.oy.toFixed(2)}px;` +
      `width:${(1080 * g.k).toFixed(2)}px;height:${(AH * g.k).toFixed(2)}px;pointer-events:none;overflow:visible;`;
    for (const name of LAYERS) {
      if (!a[name]) continue;
      let node;
      if (o.inline) {
        const d = document.createElement("div");
        d.innerHTML = a[name];
        node = d.firstElementChild;
      } else {
        node = document.createElement("img");
        node.src = layerUrl(skin, name);
        node.alt = "";
        node.draggable = false;
      }
      node.setAttribute("class", "st-layer st-" + name);
      node.style.cssText = css + `z-index:${FRONT.has(name) ? 3 : 1}`;
      box.appendChild(node);
      g.layers[name] = node;
    }
    return g;
  }

  /* ---------------- živi dijelovi bine (samo inline, pop-up) ----------------
   * Svaki imenovani dio dobije omotač <g> (transformacija ide na omotač, original ostaje netaknut).
   * Reduce motion: ništa se ne pomjera (bina ostaje kakva je nacrtana). */
  const MOTION = [
    [/^fx-petal-/, "fall", { v: [70, 110], sway: 34, spin: 40 }],
    [/^fx-leaf-/, "fall", { v: [80, 120], sway: 40, spin: 70 }],
    [/^fx-flake-/, "fall", { v: [55, 85], sway: 22, spin: 30 }],
    [/^fx-(bubble|ember)-/, "fall", { v: [-60, -35], sway: 16, spin: 0 }],   // pejzaži sezona (clip.js): penju se
    [/^fx-(star|twinkle)-/, "twinkle", {}],
    [/^(twinkles|dapples|milky-way)$/, "glow", {}],
    [/^fx-drop-/, "drip", {}],
    [/^fx-sparkle-/, "twinkle", {}],
    [/^fx-firefly-/, "float", {}],
    [/^fx-bee-/, "buzz", {}],
    [/^fx-butterfly-/, "flutter", {}],
    [/^fx-birds$/, "glide", {}],
    [/^cloud-/, "drift", {}],
    [/^(rays|light-beams)$/, "glow", {}],
    [/^rainbow-/, "shimmer", {}],
    [/^tower-flag-/, "flag", {}],
    [/^(s-sun|g-sun)$/, "pulse", {}],
  ];

  /** Koliko se dio najviše pomakne od svog mjesta (jedinice umjetnine, x i y) po vrsti pokreta — za odbacivanje
   *  dijelova koji se nikad ne vide (perf: ne animira se ono što je van kutije / iza kadra). */
  const REACH = { fall: [40, 0], drip: [0, 80], twinkle: [12, 12], glow: [0, 0], float: [34, 26], buzz: [52, 30],
    flutter: [76, 40], glide: [64, 14], drift: [50, 0], shimmer: [0, 0], flag: [8, 8], pulse: [6, 6] };

  class StageAnim {
    /** Zadrži samo dijelove koje `keep(it, rect, reach)` prihvati (rect = getBoundingClientRect, reach u CSS px). */
    cull(keep) {
      const sc = this.g.k || 1;
      this.items = this.items.filter((it) => {
        const r = it.w.getBoundingClientRect();
        if (!r.width && !r.height) return true;
        const [mx, my] = REACH[it.kind] || [40, 40];
        return keep(it, r, [mx * sc, my * sc]);
      });
      return this;
    }
    constructor(g) {
      this.g = g;
      this.items = [];
      const rnd = MM.rng(97);
      let i = 0;
      for (const name of LAYERS) {
        const svg = g.layers[name];
        if (!svg || svg.tagName.toLowerCase() !== "svg") continue;
        for (const el of svg.querySelectorAll("[id]")) {
          const m = MOTION.find(([re]) => re.test(el.id));
          if (!m) continue;
          const w = document.createElementNS(NS, "g");
          el.parentNode.insertBefore(w, el);
          w.appendChild(el);
          this.items.push({ w, kind: m[1], cfg: m[2], ph: rnd(), r2: rnd(), i: i++, box: null });
        }
      }
      this._unsub = MM.onFrame((now) => this.tick(now));
    }
    tick(now) {
      if (MM.reduceMotion) return;
      const t = now, top = Math.max(-40, this.g.top - 40), bot = this.g.bot || 1030;
      for (const it of this.items) {
        if (!it.box) {
          const b = it.w.getBBox();
          if (!b.width && !b.height) continue;
          it.box = { cx: b.x + b.width / 2, cy: b.y + b.height / 2, x: b.x, w: b.width, h: b.height };
        }
        const { cx, cy } = it.box, ph = it.ph * Math.PI * 2;
        let tr = "", op = null;
        switch (it.kind) {
          case "fall": {
            const v = it.cfg.v[0] + (it.cfg.v[1] - it.cfg.v[0]) * it.r2, span = bot - top;
            const y = top + ((((cy - top) + v * t) % span) + span) % span;
            const dx = Math.sin(t * 0.9 + ph) * it.cfg.sway;
            const rot = Math.sin(t * 1.1 + ph) * it.cfg.spin;
            tr = `translate(${dx.toFixed(1)} ${(y - cy).toFixed(1)}) rotate(${rot.toFixed(1)} ${cx.toFixed(1)} ${cy.toFixed(1)})`;
            op = Math.min(1, (bot - y) / 60, (y - top) / 40);
            break;
          }
          case "drip": {
            const p = ((t / 1.1 + it.ph) % 1);
            tr = `translate(0 ${(p * 70).toFixed(1)})`;
            op = p < 0.75 ? 1 : 1 - (p - 0.75) / 0.25;
            break;
          }
          case "twinkle": {
            const k = 0.5 + 0.5 * Math.sin((t / 1.6 + it.ph) * Math.PI * 2);
            const s = 0.6 + 0.5 * k;
            tr = `translate(${cx} ${cy}) scale(${s.toFixed(3)}) translate(${-cx} ${-cy})`;
            op = 0.35 + 0.65 * k;
            break;
          }
          case "float": {
            tr = `translate(${(Math.sin(t * 0.7 + ph) * 30).toFixed(1)} ${(Math.cos(t * 0.55 + ph * 0.8) * 22).toFixed(1)})`;
            op = 0.35 + 0.65 * (0.5 + 0.5 * Math.sin(t * 2.2 + ph * 3));
            break;
          }
          case "buzz": {
            const dx = Math.sin(t * 0.9 + ph) * 46, dy = Math.sin(t * 1.7 + ph * 1.3) * 24;
            tr = `translate(${dx.toFixed(1)} ${dy.toFixed(1)}) rotate(${(Math.sin(t * 16 + it.i) * 6).toFixed(1)} ${cx} ${cy})`;
            break;
          }
          case "flutter": {
            const dx = Math.sin(t * 0.5 + ph) * 70, dy = Math.sin(t * 0.9 + ph * 1.7) * 34;
            const f = 0.4 + 0.6 * Math.abs(Math.sin(t * 9 + it.i));
            tr = `translate(${(cx + dx).toFixed(1)} ${(cy + dy).toFixed(1)}) scale(${f.toFixed(3)} 1) translate(${-cx} ${-cy})`;
            break;
          }
          case "glide": tr = `translate(${(Math.sin(t * 0.2 + ph) * 60).toFixed(1)} ${(Math.sin(t * 0.9) * 10).toFixed(1)})`; break;
          case "drift": tr = `translate(${(Math.sin(t * 0.12 + ph) * 46).toFixed(1)} 0)`; break;
          case "glow": op = 0.72 + 0.28 * Math.sin(t * 0.8 + ph); break;
          case "shimmer": op = 0.86 + 0.14 * Math.sin(t * 1.4 - it.i * 0.5); break;
          case "flag": {
            const px = it.box.x, py = cy;
            const r = Math.sin(t * 3 + it.i * 1.7) * 5, sx = 0.92 + 0.08 * Math.sin(t * 5.3 + it.i);
            tr = `translate(${px} ${py}) rotate(${r.toFixed(2)}) scale(${sx.toFixed(3)} 1) translate(${-px} ${-py})`;
            break;
          }
          case "pulse": {
            const s = 1 + 0.035 * Math.sin(t * 1.3);
            tr = `translate(${cx} ${cy}) scale(${s.toFixed(4)}) translate(${-cx} ${-cy})`;
            break;
          }
        }
        if (tr) it.w.setAttribute("transform", tr);
        if (op !== null) it.w.setAttribute("opacity", Math.max(0, Math.min(1, op)).toFixed(3));
      }
    }
    destroy() { this._unsub && this._unsub(); }
  }

  /* ---------------- prasak čestica (kupovina, potpis) ---------------- */
  const fxUrl = (name) => {
    const res = name.startsWith("ov_") ? `res://assets/pip/overlays/${name}.svg` : `res://assets/pip/fx/${name}.svg`;
    const t = MM.svgText(res);
    if (!t) return "";
    const u = MM.svgUrl(t);
    MM.preload(u);
    return u;
  };
  const BURST = {
    classic: ["petal", "petal2"], blossom: ["petal", "petal2"], sky: ["sparkle", "seedfluff"],
    knight: ["k_star", "sparkle"], frost: ["snowflake", "sparkle"], lantern: ["firefly", "sparkle"],
    acorn: ["leaf", "sparkle"], honey: ["sparkle", "petal"], gardener: ["leaf", "petal"],
  };

  class StageFx {
    constructor(o) {
      this.o = o;
      this.imgs = BURST[o.kind] || BURST.classic;
      const g = o.geom;
      this.svg = MM.svgEl("svg", {
        viewBox: `${g.left.toFixed(1)} ${g.top.toFixed(1)} ${(g.Wb / g.k).toFixed(1)} ${(g.Hb / g.k).toFixed(1)}`,
        class: "st-fx", overflow: "visible",
      }, o.parent);
      this.svg.style.cssText = "position:absolute;inset:0;width:100%;height:100%;z-index:4;pointer-events:none;overflow:visible";
      this.imgs.forEach(fxUrl);
      this.bursts = [];
      this._unsub = MM.onFrame((now) => this.tick(now));
    }
    burst(at = MM.now(), n = 10, x0 = FEET.x) {
      if (MM.reduceMotion) return;
      const rnd = MM.rng(Math.floor(at * 1000) + 5);
      for (let i = 0; i < n; i++) {
        const size = 52 * (0.9 + rnd() * 0.5);
        const im = MM.svgEl("image", { href: fxUrl(this.imgs[i % this.imgs.length]), width: size, height: size, x: -size / 2, y: -size / 2 }, this.svg);
        const a = -Math.PI / 2 + (rnd() - 0.5) * 2.4;
        this.bursts.push({ im, at, x0, vx: Math.cos(a) * (230 + rnd() * 280), vy: Math.sin(a) * (380 + rnd() * 300), rot: (rnd() - 0.5) * 540 });
      }
    }
    tick(now) {
      for (const b of this.bursts) {
        const t = now - b.at;
        if (t < 0 || t > 1.3) { b.im.style.display = "none"; continue; }
        b.im.style.display = "";
        const x = b.x0 + b.vx * t, y = FEET.y - 230 + b.vy * t + 660 * t * t;
        b.im.setAttribute("transform", `translate(${x.toFixed(1)} ${y.toFixed(1)}) rotate(${(b.rot * t).toFixed(1)})`);
        b.im.style.opacity = Math.max(0, 1 - Math.max(0, t - 0.8) / 0.5).toFixed(3);
      }
    }
    destroy() { this._unsub && this._unsub(); this.svg.remove(); }
  }

  MM.Stage = { FEET, PIP_BOX, AW, AH, geom, mount, layerUrl, fxUrl, LAYERS };
  MM.StageAnim = StageAnim;
  StageAnim.REACH = REACH;
  MM.StageFx = StageFx;
})();
