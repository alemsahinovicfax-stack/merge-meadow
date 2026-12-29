/* Shop Boosters prototype · paint.js — draws an SVG scene into ONE <canvas> (FPS, Phase 1).
 *
 * Why: the sheet's mini-Arena is ~970 SVG nodes with vector <image>s (flowers, rig parts). Every frame
 * the browser re-rasterized the dirty tiles of that SVG in software: ~1.2 s of raster work per second
 * on this laptop (bench/before.json). Here the SVG tree stays the scene MODEL (arena.js / rig.js keep
 * setting the same attributes), but it is not in the page: CanvasPainter walks it and draws it with
 * Canvas2D. Static parts (the meadow) are drawn once into a cache; vector images become bitmaps once
 * per size bucket. The picture is the same (A/B in tools/bench.py, pixel diff in tools/paint_diff.py).
 *
 * Supported subset (what arena.js and rig.js use): svg viewBox + preserveAspectRatio, g, rect (rx),
 * circle, ellipse, path, image; transform translate/scale/rotate/matrix; fill, stroke, stroke-width,
 * stroke-linecap, stroke-linejoin, stroke-dasharray, stroke-opacity, opacity (attribute or style),
 * style.display; clip-path = url(#id) of a clipPath with one rect. Group opacity < 1 is composited in an
 * offscreen layer (like SVG), not multiplied into the children.
 */
(function () {
  "use strict";

  // Drawing a bitmap each frame: it is 1-2x the size on screen (power-of-two bucket), so plain bilinear is
  // enough; "high" (mipmaps) costs a lot in software raster. ?smooth=high for A/B.
  const SMOOTH = new URLSearchParams(location.search).get("smooth") || "low";

  // ---- decoded <img> for every data URL that went through MM.preload (kit) ----
  const IMG = new Map();
  const waiting = new Set();
  if (window.MM && MM.preload) {
    const orig = MM.preload;
    MM.preload = (url) => {
      const p = orig(url);
      if (!IMG.has(url)) {
        IMG.set(url, null);
        p.then((im) => {
          IMG.set(url, im && im.naturalWidth ? im : null);
          waiting.forEach((fn) => fn());
        });
      }
      return p;
    };
  }
  function imageFor(url) {
    const im = IMG.get(url);
    if (im) return im;
    if (!IMG.has(url) && window.MM && MM.preload) MM.preload(url);
    return null;
  }

  // ---- vector image → bitmap, one per power-of-two size bucket (sharp like the SVG raster) ----
  const BMP = new Map();   // url → Map(bucket → canvas)
  function bitmapFor(url, pxW, pxH) {
    const im = imageFor(url);
    if (!im) return null;
    const need = Math.max(pxW, pxH, 1);
    let b = 16;
    while (b < need && b < 2048) b *= 2;
    let byB = BMP.get(url);
    if (!byB) BMP.set(url, (byB = new Map()));
    const have = byB.get(b);
    if (have) return have;
    const k = b / Math.max(pxW, pxH, 1);
    const cv = document.createElement("canvas");
    cv.width = Math.max(1, Math.round(pxW * k));
    cv.height = Math.max(1, Math.round(pxH * k));
    const cx = cv.getContext("2d");
    cx.imageSmoothingQuality = "high";
    cx.drawImage(im, 0, 0, cv.width, cv.height);
    byB.set(b, cv);
    return cv;
  }

  // ---- transforms ----
  /** Matrix of an element's transform attribute, cached on the element until the string changes. */
  function transformOf(el) {
    const s = el.getAttribute("transform");
    if (!s) return null;
    if (el.__pt !== s) { el.__pt = s; el.__pm = parseTransform(s); }
    return el.__pm;
  }
  function parseTransform(s) {
    let m = [1, 0, 0, 1, 0, 0];
    const re = /(matrix|translate|scale|rotate)\s*\(([^)]*)\)/g;
    let r;
    while ((r = re.exec(s))) {
      const a = r[2].trim().split(/[\s,]+/).map(Number);
      let t;
      if (r[1] === "matrix") t = a;
      else if (r[1] === "translate") t = [1, 0, 0, 1, a[0] || 0, a[1] || 0];
      else if (r[1] === "scale") t = [a[0], 0, 0, a.length > 1 ? a[1] : a[0], 0, 0];
      else {
        const rad = (a[0] * Math.PI) / 180, c = Math.cos(rad), sn = Math.sin(rad);
        t = [c, sn, -sn, c, 0, 0];
        if (a.length > 2) t = mul(mul([1, 0, 0, 1, a[1], a[2]], t), [1, 0, 0, 1, -a[1], -a[2]]);
      }
      m = mul(m, t);
    }
    return m;
  }
  function mul(a, b) {
    return [a[0] * b[0] + a[2] * b[1], a[1] * b[0] + a[3] * b[1], a[0] * b[2] + a[2] * b[3], a[1] * b[2] + a[3] * b[3],
      a[0] * b[4] + a[2] * b[5] + a[4], a[1] * b[4] + a[3] * b[5] + a[5]];
  }
  const scaleOf = (m) => Math.sqrt(Math.abs(m[0] * m[3] - m[1] * m[2]));

  // ---- paths: Path2D + local bounds (for layer rectangles), cached by d ----
  const PATHS = new Map();
  function pathFor(d) {
    let p = PATHS.get(d);
    if (p) return p;
    p = { p2: new Path2D(d), box: pathBox(d) };
    if (PATHS.size > 2000) PATHS.clear();
    PATHS.set(d, p);
    return p;
  }
  /** Conservative bounds: end points + control points; arcs add their radius around both ends. */
  function pathBox(d) {
    const tok = d.match(/[a-zA-Z]|-?[0-9]*\.?[0-9]+(?:e[-+]?[0-9]+)?/g) || [];
    let i = 0, cmd = "", x = 0, y = 0, sx = 0, sy = 0;
    const b = [Infinity, Infinity, -Infinity, -Infinity];
    const add = (px, py, r = 0) => { b[0] = Math.min(b[0], px - r); b[1] = Math.min(b[1], py - r); b[2] = Math.max(b[2], px + r); b[3] = Math.max(b[3], py + r); };
    const num = () => parseFloat(tok[i++]);
    while (i < tok.length) {
      if (/[a-zA-Z]/.test(tok[i])) cmd = tok[i++];
      const rel = cmd === cmd.toLowerCase(), C = cmd.toUpperCase();
      const ox = rel ? x : 0, oy = rel ? y : 0;
      if (C === "Z") { x = sx; y = sy; continue; }
      if (C === "M" || C === "L" || C === "T") { x = ox + num(); y = oy + num(); add(x, y); if (C === "M") { sx = x; sy = y; cmd = rel ? "l" : "L"; } }
      else if (C === "H") { x = ox + num(); add(x, y); }
      else if (C === "V") { y = oy + num(); add(x, y); }
      else if (C === "Q" || C === "S") { add(ox + num(), oy + num()); x = ox + num(); y = oy + num(); add(x, y); }
      else if (C === "C") { add(ox + num(), oy + num()); add(ox + num(), oy + num()); x = ox + num(); y = oy + num(); add(x, y); }
      else if (C === "A") {
        const rx = num(), ry = num(); num(); num(); num();
        const r = Math.max(rx, ry);
        add(x, y, r); x = ox + num(); y = oy + num(); add(x, y, r);
      } else i++;   // unknown token: skip
    }
    return b[0] === Infinity ? null : b;
  }

  const num = (el, a, d = 0) => { const v = el.getAttribute(a); return v === null || v === "" ? d : parseFloat(v); };
  function opacityOf(el) {
    const s = el.style.opacity;
    let o = s !== "" ? parseFloat(s) : 1;
    const a = el.getAttribute("opacity");
    if (a !== null && a !== "") o *= parseFloat(a);
    return o;
  }
  const hidden = (el) => el.style.display === "none" || el.getAttribute("display") === "none";

  /** Local bounds of an element (before its own transform), stroke included; null = unknown. */
  function boxOf(el) {
    const tag = el.localName;
    const sw = el.getAttribute("stroke") && el.getAttribute("stroke") !== "none" ? num(el, "stroke-width", 1) / 2 + 1 : 1;
    if (tag === "rect" || tag === "image") {
      const x = num(el, "x"), y = num(el, "y");
      return [x - sw, y - sw, x + num(el, "width") + sw, y + num(el, "height") + sw];
    }
    if (tag === "circle") { const cx = num(el, "cx"), cy = num(el, "cy"), r = num(el, "r") + sw; return [cx - r, cy - r, cx + r, cy + r]; }
    if (tag === "ellipse") { const cx = num(el, "cx"), cy = num(el, "cy"), rx = num(el, "rx") + sw, ry = num(el, "ry") + sw; return [cx - rx, cy - ry, cx + rx, cy + ry]; }
    if (tag === "path") { const b = pathFor(el.getAttribute("d") || "").box; return b && [b[0] - sw, b[1] - sw, b[2] + sw, b[3] + sw]; }
    return null;
  }

  class CanvasPainter {
    /** svg: the scene model (not in the document); host: element that gets the canvas (fills it). */
    constructor(svg, host, opts = {}) {
      this.svg = svg;
      this.canvas = document.createElement("canvas");
      this.canvas.className = (svg.getAttribute("class") || "") + " arena-canvas";
      host.appendChild(this.canvas);
      this.ctx = this.canvas.getContext("2d");
      this.layers = [];
      this.staticEls = new Set(opts.static || []);   // drawn once into a cache (meadow)
      this.cache = null;
      this.vb = (svg.getAttribute("viewBox") || "0 0 100 100").split(/[\s,]+/).map(Number);
      this.par = (svg.getAttribute("preserveAspectRatio") || "xMidYMid meet").split(/\s+/);
      this.onLoad = () => { if (this.missing) this.paint(); };
      waiting.add(this.onLoad);
      this.missing = false;
      // a static picture (card vignette) painted before it had a size: paint again once it has one
      this.ro = new ResizeObserver(() => { if (this.painted) this.paint(); });
      this.ro.observe(this.canvas);
    }

    destroy() { waiting.delete(this.onLoad); this.ro.disconnect(); this.canvas.remove(); }

    /** Canvas pixel size = CSS box × devicePixelRatio × every CSS scale above it (the .gp ×0.375). */
    fit() {
      const c = this.canvas, r = c.getBoundingClientRect();
      const w = Math.max(1, Math.round(r.width * devicePixelRatio)), h = Math.max(1, Math.round(r.height * devicePixelRatio));
      if (c.width !== w || c.height !== h) { c.width = w; c.height = h; this.cache = null; }
      const [vx, vy, vw, vh] = this.vb;
      const align = this.par[0], slice = this.par[1] === "slice";
      if (align === "none") return (this.base = [w / vw, 0, 0, h / vh, -vx * w / vw, -vy * h / vh]);
      const s = slice ? Math.max(w / vw, h / vh) : Math.min(w / vw, h / vh);
      const ax = align.includes("xMin") ? 0 : align.includes("xMax") ? 1 : 0.5;
      const ay = align.includes("YMin") ? 0 : align.includes("YMax") ? 1 : 0.5;
      this.base = [s, 0, 0, s, (w - vw * s) * ax - vx * s, (h - vh * s) * ay - vy * s];
      return this.base;
    }

    paint() {
      const c = this.canvas;
      this.painted = true;
      if (!c.isConnected) return;
      const base = this.fit();
      const ctx = this.ctx;
      this.missing = false;
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.clearRect(0, 0, c.width, c.height);
      if (this.staticEls.size && !this.cache) this.buildCache(base);
      this.drawChildren(ctx, this.svg, base, 1, 0);
    }

    /** The static elements, painted once at the current size (cleared again when the size changes). */
    buildCache(base) {
      const cv = document.createElement("canvas");
      cv.width = this.canvas.width; cv.height = this.canvas.height;
      const cx = cv.getContext("2d");
      this.inCache = true;
      for (const el of this.staticEls) {
        let m = base, p = el.parentNode, chain = [];
        while (p && p !== this.svg) { chain.unshift(p); p = p.parentNode; }
        for (const g of chain) { const t = transformOf(g); if (t) m = mul(m, t); }
        this.drawEl(cx, el, m, 1, 0);
      }
      this.inCache = false;
      if (!this.missing) this.cache = cv;
    }

    drawChildren(ctx, node, m, alpha, depth) {
      for (let el = node.firstElementChild; el; el = el.nextElementSibling) this.drawEl(ctx, el, m, alpha, depth);
    }

    drawEl(ctx, el, m, alpha, depth) {
      const tag = el.localName;
      if (tag === "defs" || tag === "clipPath" || hidden(el)) return;
      if (!this.inCache && this.staticEls.has(el)) {
        if (this.cache) { ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = alpha; ctx.drawImage(this.cache, 0, 0); }
        else { this.inCache = true; this.drawEl(ctx, el, m, alpha, depth); this.inCache = false; }
        return;
      }
      const t = transformOf(el);
      if (t) m = mul(m, t);
      const op = opacityOf(el);
      if (op <= 0.001) return;
      const clip = el.getAttribute("clip-path");
      if (clip) {
        const id = /url\(#([^)]+)\)/.exec(clip);
        const r = id && this.svg.querySelector(`#${CSS.escape(id[1])} rect`);
        if (r) {
          ctx.save();
          ctx.setTransform(m[0], m[1], m[2], m[3], m[4], m[5]);
          ctx.beginPath(); ctx.rect(num(r, "x"), num(r, "y"), num(r, "width"), num(r, "height")); ctx.clip();
          this.drawGroupOrLeaf(ctx, el, tag, m, alpha, op, depth);
          ctx.restore();
          return;
        }
      }
      this.drawGroupOrLeaf(ctx, el, tag, m, alpha, op, depth);
    }

    drawGroupOrLeaf(ctx, el, tag, m, alpha, op, depth) {
      if (tag === "g" || tag === "svg") {
        if (op < 0.999 && this.needsLayer(el)) this.drawLayer(ctx, el, m, alpha, op, depth);
        else this.drawChildren(ctx, el, m, alpha * op, depth);
        return;
      }
      // a leaf with fill AND stroke fades as one picture in SVG: layer it too
      if (op < 0.999 && tag !== "image" && this.paints(el, "fill") && this.paints(el, "stroke")) {
        this.drawLayer(ctx, el, m, alpha, op, depth, true);
        return;
      }
      this.drawLeaf(ctx, el, tag, m, alpha * op);
    }

    paints(el, what) {
      const v = el.getAttribute(what);
      if (what === "fill") return v !== "none";
      return v !== null && v !== "none" && num(el, "stroke-width", 1) > 0;
    }

    /** More than one visible drawable below → needs a layer for exact group opacity. */
    needsLayer(g) {
      let n = 0;
      const walk = (e) => {
        for (let c = e.firstElementChild; c; c = c.nextElementSibling) {
          if (hidden(c) || c.localName === "defs") continue;
          if (c.localName === "g") walk(c); else n += this.paints(c, "fill") && this.paints(c, "stroke") ? 2 : 1;
          if (n > 1) return;
        }
      };
      walk(g);
      return n > 1;
    }

    /** Device-space bounds of a subtree (for a small layer); null = whole canvas. */
    deviceBox(el, m) {
      const b = [Infinity, Infinity, -Infinity, -Infinity];
      let ok = true;
      const visit = (e, mm, self) => {
        if (!ok || hidden(e)) return;
        const t = !self && transformOf(e);
        if (t) mm = mul(mm, t);
        if (e.localName === "g") { for (let c = e.firstElementChild; c; c = c.nextElementSibling) visit(c, mm, false); return; }
        const lb = boxOf(e);
        if (!lb) { ok = false; return; }
        for (const [x, y] of [[lb[0], lb[1]], [lb[2], lb[1]], [lb[0], lb[3]], [lb[2], lb[3]]]) {
          const X = mm[0] * x + mm[2] * y + mm[4], Y = mm[1] * x + mm[3] * y + mm[5];
          b[0] = Math.min(b[0], X); b[1] = Math.min(b[1], Y); b[2] = Math.max(b[2], X); b[3] = Math.max(b[3], Y);
        }
      };
      visit(el, m, true);
      if (!ok || b[0] === Infinity) return null;
      const W = this.canvas.width, H = this.canvas.height;
      const x0 = Math.max(0, Math.floor(b[0]) - 2), y0 = Math.max(0, Math.floor(b[1]) - 2);
      const x1 = Math.min(W, Math.ceil(b[2]) + 2), y1 = Math.min(H, Math.ceil(b[3]) + 2);
      return x1 > x0 && y1 > y0 ? [x0, y0, x1 - x0, y1 - y0] : [0, 0, 0, 0];
    }

    drawLayer(ctx, el, m, alpha, op, depth, leaf = false) {
      const box = this.deviceBox(el, m) || [0, 0, this.canvas.width, this.canvas.height];
      if (!box[2] || !box[3]) return;
      let L = this.layers[depth];
      if (!L) {
        const cv = document.createElement("canvas");
        L = this.layers[depth] = { cv, ctx: cv.getContext("2d") };
      }
      if (L.cv.width !== this.canvas.width || L.cv.height !== this.canvas.height) { L.cv.width = this.canvas.width; L.cv.height = this.canvas.height; }
      const lc = L.ctx;
      lc.setTransform(1, 0, 0, 1, 0, 0);
      lc.clearRect(box[0], box[1], box[2], box[3]);
      lc.save();
      lc.beginPath(); lc.rect(box[0], box[1], box[2], box[3]); lc.clip();
      if (leaf) this.drawLeaf(lc, el, el.localName, m, 1);
      else this.drawChildren(lc, el, m, 1, depth + 1);
      lc.restore();
      ctx.save();
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.globalAlpha = alpha * op;
      ctx.drawImage(L.cv, box[0], box[1], box[2], box[3], box[0], box[1], box[2], box[3]);
      ctx.restore();
    }

    drawLeaf(ctx, el, tag, m, alpha) {
      if (alpha <= 0.001) return;
      ctx.setTransform(m[0], m[1], m[2], m[3], m[4], m[5]);
      if (tag === "image") {
        const href = el.getAttribute("href") || el.getAttribute("xlink:href");
        if (!href) return;
        const w = num(el, "width"), h = num(el, "height");
        const s = scaleOf(m);
        const bmp = bitmapFor(href, w * s, h * s);
        if (!bmp) { this.missing = true; return; }
        ctx.globalAlpha = alpha;
        ctx.imageSmoothingEnabled = true;
        ctx.imageSmoothingQuality = SMOOTH;
        ctx.drawImage(bmp, num(el, "x"), num(el, "y"), w, h);
        return;
      }
      let path;
      if (tag === "path") path = pathFor(el.getAttribute("d") || "").p2;
      else {
        path = new Path2D();
        if (tag === "rect") {
          const x = num(el, "x"), y = num(el, "y"), w = num(el, "width"), h = num(el, "height");
          let rx = num(el, "rx", NaN), ry = num(el, "ry", NaN);
          if (isNaN(rx)) rx = isNaN(ry) ? 0 : ry;
          if (isNaN(ry)) ry = rx;
          rx = Math.min(rx, w / 2); ry = Math.min(ry, h / 2);
          if (rx > 0 && ry > 0) roundRect(path, x, y, w, h, rx, ry);
          else path.rect(x, y, w, h);
        } else if (tag === "circle") path.arc(num(el, "cx"), num(el, "cy"), Math.max(0, num(el, "r")), 0, Math.PI * 2);
        else if (tag === "ellipse") path.ellipse(num(el, "cx"), num(el, "cy"), Math.max(0, num(el, "rx")), Math.max(0, num(el, "ry")), 0, 0, Math.PI * 2);
        else return;
      }
      const fill = el.getAttribute("fill");
      if (fill !== "none") {
        ctx.globalAlpha = alpha;
        ctx.fillStyle = fill || "#000";
        ctx.fill(path);
      }
      const stroke = el.getAttribute("stroke");
      if (stroke && stroke !== "none") {
        const sw = num(el, "stroke-width", 1);
        if (sw <= 0) return;
        ctx.globalAlpha = alpha * num(el, "stroke-opacity", 1);
        ctx.strokeStyle = stroke;
        ctx.lineWidth = sw;
        ctx.lineCap = el.getAttribute("stroke-linecap") || "butt";
        ctx.lineJoin = el.getAttribute("stroke-linejoin") || "miter";
        const da = el.getAttribute("stroke-dasharray");
        ctx.setLineDash(da && da !== "none" ? da.split(/[\s,]+/).map(Number) : []);
        ctx.stroke(path);
        ctx.setLineDash([]);
      }
    }
  }

  /** SVG rounded rect (rx, ry) as a path, like the SVG spec draws it. */
  function roundRect(p, x, y, w, h, rx, ry) {
    p.moveTo(x + rx, y);
    p.lineTo(x + w - rx, y);
    p.ellipse(x + w - rx, y + ry, rx, ry, 0, -Math.PI / 2, 0);
    p.lineTo(x + w, y + h - ry);
    p.ellipse(x + w - rx, y + h - ry, rx, ry, 0, 0, Math.PI / 2);
    p.lineTo(x + rx, y + h);
    p.ellipse(x + rx, y + h - ry, rx, ry, 0, Math.PI / 2, Math.PI);
    p.lineTo(x, y + ry);
    p.ellipse(x + rx, y + ry, rx, ry, 0, Math.PI, Math.PI * 1.5);
    p.closePath();
  }

  window.CanvasPainter = CanvasPainter;
})();
