/* Merge Meadow · UI kit · kit.js — jezgro: parametri, sat, petlja, zamrzavanje, SVG pomoćnici.
 *
 * URL parametri (svaka stranica kita ih razumije):
 *   state=ime      koje stanje stranica crta (stranica sama registruje stanja: MM.state(...))
 *   t=1.25         zaustavi SVE animacije na vremenu 1.25 s (Pip, čestice, CSS) — za PNG/frejmove
 *   rm=1           Reduce motion (petlje stoje, čestice mirne, ulazi bez pokreta)
 *   ratio=20x9     visina telefona: 20x9 (900, default) · 16x9 (720) · 21x9 (945) · 19.5x9 (877)
 *   season=id      tema sezone (data-season)  · skin=key  Pip skin
 *   chrome=0       bez hub zaglavlja i donje navigacije
 *   bare=1         samo telefon, bez pozadine stola (render to uvijek uključi)
 */
(function () {
  "use strict";
  const MM = (window.MM = window.MM || {});
  const q = new URLSearchParams(location.search);

  MM.params = q;
  MM.param = (k, d) => (q.has(k) ? q.get(k) : d);
  MM.num = (k, d) => (q.has(k) ? parseFloat(q.get(k)) : d);
  MM.frozen = q.has("t");
  MM.frozenT = MM.num("t", 0);
  MM.reduceMotion = q.get("rm") === "1" ||
    (!q.has("rm") && window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches && !MM.frozen);
  MM.rendering = q.get("render") === "1";

  /* ---------- Sat ---------- */
  const t0 = performance.now();
  MM.now = () => (MM.frozen ? MM.frozenT : (performance.now() - t0) / 1000);

  /* ---------- Petlja: svaka komponenta registruje fn(now, dt) ---------- */
  const tickers = new Set();
  MM.onFrame = (fn) => { tickers.add(fn); return () => tickers.delete(fn); };
  let last = MM.now();
  function loop() {
    const now = MM.now();
    const dt = Math.min(0.05, Math.max(0, now - last));
    last = now;
    tickers.forEach((fn) => { try { fn(now, dt); } catch (e) { console.error(e); } });
    if (!MM.frozen) requestAnimationFrame(loop);
  }
  MM.startLoop = () => requestAnimationFrame(loop);
  // Dva prolaza: kontroleri (npr. "ponovi play svakih N s") mogu biti registrovani poslije
  // rig-a koji kontrolišu; drugi prolaz crta njihov učinak u ISTOM kadru (sve je funkcija od t).
  MM.tickOnce = () => { const now = MM.now(); for (let i = 0; i < 2; i++) tickers.forEach((fn) => fn(now, 0)); };

  /* ---------- Zamrzavanje CSS animacija / tranzicija na t ---------- */
  MM.freezeCss = (t) => {
    if (!document.getAnimations) return;
    document.getAnimations().forEach((a) => {
      try { a.pause(); a.currentTime = t * 1000; } catch (e) { /* ignore */ }
    });
  };

  /* ---------- Spremnost (render čeka window.__mmReady) ---------- */
  const pending = [];
  MM.wait = (p) => { pending.push(p); return p; };
  MM.ready = async () => {
    if (document.fonts && document.fonts.ready) await document.fonts.ready;
    await Promise.all(pending);
    // slike u <image> / <img> moraju biti dekodirane
    const imgs = [...document.querySelectorAll("img")].filter((i) => !i.complete);
    await Promise.all(imgs.map((i) => new Promise((r) => { i.onload = i.onerror = r; })));
    await MM.svgImagesReady();
  };

  /* ---------- SVG pomoćnici ---------- */
  const SVGNS = "http://www.w3.org/2000/svg";
  MM.SVGNS = SVGNS;
  MM.svgEl = (tag, attrs = {}, parent) => {
    const el = document.createElementNS(SVGNS, tag);
    for (const k in attrs) el.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(el);
    return el;
  };
  MM.el = (tag, cls, parent, html) => {
    const el = document.createElement(tag);
    if (cls) el.className = cls;
    if (html != null) el.innerHTML = html;
    if (parent) parent.appendChild(el);
    return el;
  };

  /** Zamjena boja u SVG tekstu (kao UiPip.recolor_svg: case-insensitive hex). */
  MM.recolor = (svg, map) => {
    if (!map) return svg;
    let out = svg;
    for (const from in map) {
      const to = map[from];
      out = out.split(from.toUpperCase()).join(to).split(from.toLowerCase()).join(to);
    }
    return out;
  };

  const urlCache = new Map();
  /** data: URL za SVG tekst (keširano). */
  MM.svgUrl = (svg) => {
    let u = urlCache.get(svg);
    if (!u) {
      if (!/xmlns=/.test(svg)) svg = svg.replace("<svg", '<svg xmlns="http://www.w3.org/2000/svg"');
      u = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg);
      urlCache.set(svg, u);
    }
    return u;
  };

  /** Predučitaj data URL-ove (da prvi kadar nije prazan). */
  const preloaded = new Map();
  MM.preload = (url) => {
    if (preloaded.has(url)) return preloaded.get(url);
    const p = new Promise((res) => {
      const im = new Image();
      im.onload = im.onerror = () => res(im);
      im.src = url;
    });
    preloaded.set(url, p);
    return p;
  };
  MM.svgImagesReady = () => Promise.all([...preloaded.values()]);

  /** SVG iz podataka igre po res:// putanji (pip, flowers, ui). */
  MM.svgText = (res) => {
    const banks = [window.MM_DATA_PIP, window.MM_DATA_FLOWERS, window.MM_DATA_UI];
    for (const b of banks) if (b && b.svg && b.svg[res]) return b.svg[res];
    return null;
  };
  /** <img> ikone iz igre: MM.icon("ui/chrome/icon_coin") */
  MM.iconUrl = (short, recolor) => {
    const res = short.startsWith("res://") ? short : "res://assets/" + short + ".svg";
    const svg = MM.svgText(res);
    if (!svg) { console.warn("nema ikone", res); return ""; }
    const url = MM.svgUrl(MM.recolor(svg, recolor));
    MM.preload(url);
    return url;
  };
  MM.icon = (short, cls = "mm-icon", recolor) => {
    const img = document.createElement("img");
    img.className = cls;
    img.alt = "";
    img.src = MM.iconUrl(short, recolor);
    return img;
  };

  /* ---------- Godot ease() (key transition iz animations.json) ---------- */
  MM.godotEase = (x, c) => {
    x = Math.min(1, Math.max(0, x));
    if (c > 0) return c < 1 ? 1 - Math.pow(1 - x, 1 / c) : Math.pow(x, c);
    if (c < 0) {
      return x < 0.5 ? Math.pow(x * 2, -c) * 0.5 : (1 - Math.pow(1 - (x - 0.5) * 2, -c)) * 0.5 + 0.5;
    }
    return 0;
  };

  /* ---------- Deterministički slučajni brojevi (isti kadar = isti PNG) ---------- */
  MM.rng = (seed = 1) => {
    let s = seed >>> 0 || 1;
    return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; };
  };

  /* ---------- Formati ---------- */
  MM.fmt = (n) => Number(n).toLocaleString("en-US");

  /** Vremenska linija za demo tokove: [[t, fn(t)], ...] — svaki fn jednom, kad sat pređe t.
   *  Isti kadar za ?t= i za MM.seek niz (fn dobija svoje t pa sve što napravi ima `at: t`). */
  /** Događaji u vremenu: [[t, fn(t)], ...] — svaki jednom, kad vrijeme pređe t (i uživo i u renderu).
   *  Za vrijeme poziva MM.eventT = t, pa zvuk (audio.js) i tweenovi (motion.js) počinju tačno u t,
   *  a ne na kadru u kojem je seek prešao t (24 fps = do 42 ms kasnije). */
  MM.eventT = null;
  MM.timeline = (events) => {
    const done = new Set();
    const un = MM.onFrame((now) => {
      events.forEach(([t, fn], i) => {
        if (!done.has(i) && now >= t) {
          done.add(i);
          const prev = MM.eventT;
          MM.eventT = t;
          try { fn(t); } finally { MM.eventT = prev; }
        }
      });
      if (done.size === events.length) un();       // sve odigrano: odjava (bez rada po kadru)
    });
    return un;                                      // poziv = otkaži preostale događaje
  };
  /** Vrijeme „sada" za nešto što počinje: vrijeme događaja ako smo u MM.timeline, inače MM.now(). */
  MM.startT = (at) => (at != null ? at : MM.eventT != null ? MM.eventT : MM.now());

  /** Render (cdp.py): pomjeri zamrznuto vrijeme na t i nacrtaj kadar. */
  MM.seek = (t) => {
    MM.frozen = true;
    MM.frozenT = t;
    MM.tickOnce();
    MM.freezeCss(t);
    return MM.afterPaint();
  };
  /** Dva rAF-a (stil i slike naslikani); ako je tab skriven i rAF stoji, nastavi poslije 120 ms. */
  MM.afterPaint = () => new Promise((r) => {
    let done = false;
    const fin = () => { if (!done) { done = true; r(true); } };
    requestAnimationFrame(() => requestAnimationFrame(fin));
    setTimeout(fin, 120);
  });
  addEventListener("error", (e) => { window.__mmError = (e && e.message) || "error"; });
  addEventListener("unhandledrejection", (e) => { window.__mmError = "unhandledrejection: " + ((e.reason && (e.reason.stack || e.reason.message)) || e.reason); });

  /* ---------- Stanja stranice ---------- */
  const states = {};
  MM.state = (name, fn) => { states[name] = fn; };
  MM.states = () => Object.keys(states);
  /** Pokreni stranicu: nacrtaj stanje iz ?state=, sačekaj resurse, zamrzni ako ?t=. */
  MM.boot = async (defaultState) => {
    if (MM.param("list") === "1") { window.__mmReady = true; return; }
    const name = MM.param("state", defaultState || Object.keys(states)[0]);
    const fn = states[name];
    if (!fn) {
      window.__mmError = "Nepoznato stanje: " + name;
      document.body.innerHTML = "<pre>Nepoznato stanje: " + name + "\nPostoje: " + Object.keys(states).join(", ") + "</pre>";
      return;
    }
    document.documentElement.dataset.state = name;
    if (MM.reduceMotion) document.documentElement.classList.add("mm-rm");
    if (MM.frozen) document.documentElement.classList.add("mm-frozen");
    try {
      await fn();
      await MM.ready();
    } catch (e) {   // greška u stanju → render.py je odmah ispiše (inače čeka __mmReady do isteka)
      window.__mmError = (e && (e.stack || e.message)) || String(e);
      console.error(e);
      return;
    }
    if (MM.frozen) {
      MM.tickOnce();
      MM.freezeCss(MM.frozenT);
    } else {
      MM.startLoop();
    }
    // dva rAF-a: stil i slike su naslikani prije screenshota
    MM.booted = true;
    MM.afterPaint().then(() => { window.__mmReady = true; document.title = "READY " + name; });
  };
})();
