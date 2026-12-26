/* Merge Meadow · UI kit · components.js — MM.ui.* konstruktori (izgled je u components.css).
 *
 *  MM.ui.button({label, variant:"primary|coin|confirm|money|subtle|short|owned|wearing", icon, size:"sm"})
 *  MM.ui.price(2500, {short, sm})                 coin + broj
 *  MM.ui.tag("new"|"special"|"owned"|"wearing"|"free"|"locked", text?, {skin, at})
 *  MM.ui.rarityMark(1|2|3, size)                  krug / romb / šesterougao s fasetom (K10)
 *  MM.ui.disc({flower, tier, rarity, d, empty, mark})
 *  MM.ui.card({title, sub, media, rarity, yours, locked, corners:{tl,tr}, action})
 *  MM.ui.row({icon|iconEl, title, sub, rarity, locked, action})
 *  MM.ui.buy({price, coins, mode:"direct"|"confirm", state, phone, at, onBought})
 *       stanja: idle · confirm · busy · bought · owned · wearing · short
 *  MM.ui.tabs({items:[{id,label,badge,icon}], active, plain, onChange})
 *  MM.ui.list({sections:[{title, icon, count, items:[el], ribbon}], scroll})
 *  MM.ui.sheet(phone, {title, body:(el)=>{}, at, closeAt})    dno ekrana
 *  MM.ui.pop(phone, {title, body, at, closeAt})                sredina
 *  MM.ui.toast(phone, text, {icon, at})
 *  MM.ui.coinFly(phone, fromEl, {n, at, gain})                 coini lete u chip + broj raste
 *  MM.ui.scene(el, seasonId, {art, flowers, particles, pip})   scena sezone (art kartica ili crtež)
 *  MM.ui.orn("sprig"|"rule", {w, h})                           ukras u bojama sezone
 *
 * Sve vremenski zavisno ima `at` (s) → deterministično za ?t= i MM.seek.
 */
(function () {
  "use strict";
  const MM = window.MM;
  const ui = (MM.ui = {});
  const KIT_BASE = (document.currentScript && document.currentScript.src) ? new URL(".", document.currentScript.src).href : "";
  MM.kitBase = KIT_BASE;

  /* Ulazne animacije (pop, potvrda, „New") se puštaju samo kad imaju vrijeme: `at` (render) ili
   * živi klik. Statično stanje na ?t=0 je zato već smireno, a ne prvi kadar ulaza. */
  const setAt = (el, at) => {
    if (!el) return;
    if (at != null) el.style.setProperty("--at", (at - (MM.frozen ? 0 : MM.now())) + "s");
    if (at != null || (!MM.frozen && MM.booted)) el.classList.add("is-anim");
  };
  // Napomena: u zamrznutom modu CSS animacija počinje na 0, pa je delay = at (freezeCss postavi currentTime = t).

  /* ---------------- osnovni ---------------- */
  ui.button = (o = {}) => {
    const b = MM.el("button", "mm-btn is-" + (o.variant || "primary") + (o.size === "sm" ? " is-sm" : "") + (o.wide ? " is-wide" : ""));
    if (o.icon) b.appendChild(typeof o.icon === "string" ? MM.icon(o.icon) : o.icon);
    if (o.label != null) MM.el("span", "", b, o.label);
    if (o.onClick) b.addEventListener("click", o.onClick);
    return b;
  };

  ui.price = (n, o = {}) => {
    const p = MM.el("span", "mm-price" + (o.short ? " is-short" : "") + (o.sm ? " is-sm" : ""));
    p.appendChild(MM.icon("ui/chrome/icon_coin"));
    MM.el("span", "", p, MM.fmt(n));
    return p;
  };

  const TAG_TEXT = { new: "New", special: "Special", owned: "Owned", wearing: "Wearing", free: "Free", locked: "Locked" };
  ui.tag = (kind, text, o = {}) => {
    const t = MM.el("span", "mm-tag is-" + kind);
    if (kind === "wearing" && o.skin) t.appendChild(MM.Pip.headIcon(o.skin, "mm-icon"));
    if (kind === "owned") t.appendChild(MM.icon("ui/chrome/check_ink"));
    if (kind === "special") t.appendChild(MM.icon("ui/chrome/icon_special"));
    if (kind === "locked") t.appendChild(MM.icon("ui/chrome/icon_lock_ink"));
    MM.el("span", "", t, text || TAG_TEXT[kind] || kind);
    setAt(t, o.at);
    return t;
  };

  ui.badge = (n) => MM.el("span", "mm-badge", null, String(n));

  /* znak rijetkosti: iste tačke kao UiPalette.rarity_mark_points (krug 24, romb, šesterougao + faseta) */
  const RCOL = { 1: "#3F86D1", 2: "#8A56D6", 3: "#E0A21C" };
  ui.rarityMark = (r = 1, size = 16) => {
    r = Math.min(3, Math.max(1, r));
    const s = MM.svgEl("svg", { width: size, height: size, viewBox: "-12 -12 24 24", class: "mm-rarity", "aria-label": ["Common", "Rare", "Epic"][r - 1] });
    const edge = "#FFF8F0";
    if (r === 1) {
      MM.svgEl("circle", { r: 10.5, fill: edge }, s);
      MM.svgEl("circle", { r: 7.6, fill: RCOL[1] }, s);
    } else if (r === 2) {
      MM.svgEl("polygon", { points: "0,-12 12,0 0,12 -12,0", fill: edge }, s);
      MM.svgEl("polygon", { points: "0,-8.2 8.2,0 0,8.2 -8.2,0", fill: RCOL[2] }, s);
    } else {
      const hex = (R) => [...Array(6)].map((_, i) => { const a = (Math.PI / 3) * i - Math.PI / 2; return `${(R * Math.cos(a)).toFixed(2)},${(R * Math.sin(a)).toFixed(2)}`; }).join(" ");
      MM.svgEl("polygon", { points: hex(11.6), fill: edge }, s);
      MM.svgEl("polygon", { points: hex(8.4), fill: RCOL[3] }, s);
      // faseta: svjetliji klin gore-lijevo (vrh, gornji lijevi ugao, centar)
      const a0 = -Math.PI / 2, a1 = -Math.PI / 2 - Math.PI / 3;
      MM.svgEl("polygon", { points: `${(8.4 * Math.cos(a0)).toFixed(2)},${(8.4 * Math.sin(a0)).toFixed(2)} ${(8.4 * Math.cos(a1)).toFixed(2)},${(8.4 * Math.sin(a1)).toFixed(2)} 0,0`, fill: "#F0CD7A" }, s);
    }
    return s;
  };

  ui.disc = (o = {}) => {
    const d = MM.el("div", "mm-disc" + (o.empty ? " is-empty" : o.rarity ? " is-r" + o.rarity : ""));
    if (o.d) d.style.setProperty("--d", o.d + "px");
    if (!o.empty && o.flower) {
      const img = MM.el("img", "", d);
      img.alt = "";
      img.src = MM.Flower.url(o.flower, o.tier || 3);
    }
    if (o.mark && o.rarity) d.appendChild(ui.rarityMark(o.rarity, Math.round((o.d || 56) * 0.34)));
    return d;
  };

  /* ---------------- kartica i red ---------------- */
  ui.card = (o = {}) => {
    const c = MM.el("div", "mm-card" + (o.yours ? " is-yours" : "") + (o.locked ? " is-locked" : "") + (o.rarity ? " is-r" + o.rarity : ""));
    if (o.media !== false) {
      const m = MM.el("div", "mm-card-media", c);
      if (o.mediaH) m.style.height = o.mediaH + "px";
      if (typeof o.media === "function") o.media(m);
      else if (o.media) m.appendChild(o.media);
      if (o.corners) for (const k in o.corners) { const w = MM.el("div", "mm-corner " + k, m); w.appendChild(o.corners[k]); }
      c.media = m;
    }
    const body = MM.el("div", "mm-card-body", c);
    if (o.lead) body.appendChild(o.lead);
    const tx = MM.el("div", "mm-card-text", body);
    MM.el("div", "mm-card-title", tx, o.title || "");
    if (o.sub) MM.el("div", "mm-card-sub", tx, o.sub);
    if (o.action) body.appendChild(o.action);
    c.body = body;
    return c;
  };

  ui.row = (o = {}) => {
    const r = MM.el("div", "mm-row" + (o.rarity ? " is-r" + o.rarity : "") + (o.locked ? " is-locked" : ""));
    if (o.iconEl) r.appendChild(o.iconEl);
    else if (o.icon) { const w = MM.el("div", "mm-row-icon", r); w.appendChild(MM.icon(o.icon)); }
    const tx = MM.el("div", "mm-card-text", r);
    MM.el("div", "mm-card-title", tx, o.title || "").style.fontSize = "17px";
    if (o.sub) MM.el("div", "mm-card-sub", tx, o.sub);
    if (o.action) r.appendChild(o.action);
    return r;
  };

  /* ---------------- dugme za kupovinu ----------------
   * direct:  idle →(tap) busy 0.5 s → bought (pop) → owned   + coini odlete, toast
   * confirm: idle →(tap) confirm „Buy · 2,500 ✓" →(tap) busy → bought → owned
   *          bez tapa 3 s → nazad na idle (TIHO: nema odbrojavanja na ekranu — Pillar 2)
   * short:   nema dovoljno coina → drhtaj + „Need N more coins" (ne gura kupovinu, nema IAP-a)
   */
  ui.buy = (o = {}) => {
    const cfg = Object.assign({ price: 2500, coins: 8641, mode: "direct", state: null, label: "Buy", wearLabel: "Wear" }, o);
    const wrap = MM.el("div", "mm-buy");
    wrap.style.cssText = "display:flex;flex-direction:column;align-items:flex-end;gap:4px;flex:none";
    let btn = null, need = null;
    const render = (state, at) => {
      wrap.innerHTML = "";
      const short = cfg.coins < cfg.price;
      state = state || (short ? "short" : "idle");
      wrap.dataset.state = state;
      switch (state) {
        case "idle":
          btn = ui.button({ variant: "coin" });
          btn.appendChild(ui.price(cfg.price));
          btn.querySelector(".mm-price").style.fontSize = "inherit";
          break;
        case "confirm":
          btn = ui.button({ variant: "confirm", icon: "ui/chrome/check_confirm" });
          MM.el("span", "", btn, "Buy · " + MM.fmt(cfg.price));
          break;
        case "busy":
          btn = ui.button({ variant: "coin" });
          btn.classList.add("is-pressed");
          MM.el("span", "mm-busy", btn, "<i></i><i></i><i></i>");
          break;
        case "bought":
        case "owned":
          btn = ui.button({ variant: "owned", icon: "ui/chrome/check_ink", label: cfg.ownedLabel || "Owned" });
          if (state === "bought") btn.classList.add("is-bought");
          break;
        case "wear":
          btn = ui.button({ variant: "primary", label: cfg.wearLabel });
          break;
        case "wearing":
          btn = ui.button({ variant: "wearing", label: "Wearing" });
          if (cfg.skin) btn.prepend(MM.Pip.headIcon(cfg.skin, "mm-icon"));
          break;
        case "short":
          btn = ui.button({ variant: "short" });
          btn.appendChild(ui.price(cfg.price, { short: true }));
          btn.querySelector(".mm-price").style.fontSize = "inherit";
          break;
        case "shake":
          btn = ui.button({ variant: "short" });
          btn.classList.add("is-shake");
          btn.appendChild(ui.price(cfg.price, { short: true }));
          need = MM.el("div", "mm-need", null, "Need " + MM.fmt(cfg.price - cfg.coins) + " more coins");
          break;
      }
      setAt(btn, at);
      wrap.appendChild(btn);
      if (need && state === "shake") { wrap.appendChild(need); need = null; }
      btn.addEventListener("click", onTap);
    };
    let timer = null;
    const onTap = () => {
      const st = wrap.dataset.state;
      if (st === "idle") {
        if (cfg.mode === "confirm") {
          render("confirm");
          clearTimeout(timer);
          timer = setTimeout(() => wrap.dataset.state === "confirm" && render("idle"), 3000);
        } else buyNow();
      } else if (st === "confirm") { clearTimeout(timer); buyNow(); }
      else if (st === "short" || st === "shake") render("shake");
      else if (st === "owned" && cfg.wearable) render("wearing");
    };
    const buyNow = () => {
      render("busy");
      setTimeout(() => {
        cfg.coins -= cfg.price;
        render("bought");
        if (cfg.phone) {
          ui.coinFly(cfg.phone, btn, { n: 6, spend: cfg.price, to: cfg.coins });
          ui.toast(cfg.phone, cfg.toast || "Added to your things", { icon: "ui/chrome/check_confirm" });
        }
        cfg.onBought && cfg.onBought(cfg);
        setTimeout(() => render(cfg.wearable ? "wear" : "owned"), 700);
      }, 500);
    };
    render(cfg.state, cfg.at);
    wrap.setState = (s, at) => render(s, at);
    return wrap;
  };

  /* ---------------- tabovi ---------------- */
  ui.tabs = (o = {}) => {
    const bar = MM.el("div", "mm-tabs" + (o.plain ? " is-plain" : ""));
    const track = MM.el("div", "mm-tabs-track", bar);
    const btns = {};
    const set = (id) => {
      for (const k in btns) btns[k].classList.toggle("is-active", k === id);
      bar.dataset.active = id;
    };
    (o.items || []).forEach((it) => {
      const b = MM.el("button", "mm-tabs-btn", track);
      if (it.icon) b.appendChild(MM.icon(it.icon));
      MM.el("span", "", b, it.label);
      if (it.badge) b.appendChild(ui.badge(it.badge));
      b.addEventListener("click", () => { set(it.id); o.onChange && o.onChange(it.id); });
      btns[it.id] = b;
    });
    set(o.active || (o.items[0] && o.items[0].id));
    bar.set = set;
    return bar;
  };

  /* ---------------- skrol lista sa sekcijama ---------------- */
  ui.sectionHead = (o = {}) => {
    const h = MM.el("div", "mm-sec-head");
    if (o.icon) h.appendChild(typeof o.icon === "string" ? MM.icon(o.icon, "mm-sec-icon") : o.icon);
    if (o.ribbon) MM.el("span", "mm-ribbon", h, o.title);
    else MM.el("span", "mm-sec-title", h, o.title || "");
    const rule = ui.orn("rule", { w: 80, h: 10 });
    rule.classList.add("mm-sec-rule");
    h.appendChild(rule);
    if (o.count != null) MM.el("span", "mm-sec-count", h, o.count);
    return h;
  };
  ui.list = (o = {}) => {
    const sc = MM.el("div", "mm-scroll");
    const inner = MM.el("div", "mm-scroll-inner", sc);
    (o.sections || []).forEach((s) => {
      const sec = MM.el("section", "mm-sec", inner);
      if (s.season) sec.dataset.season = s.season;
      sec.appendChild(ui.sectionHead(s));
      (s.items || []).forEach((it) => sec.appendChild(it));
    });
    if (o.scroll) MM.wait(new Promise((r) => requestAnimationFrame(() => { sc.scrollTop = o.scroll; r(); })));
    sc.inner = inner;
    return sc;
  };

  /* ---------------- sheet / pop-up / toast ---------------- */
  function overlay(phone, kind, o) {
    const veil = MM.el("div", "mm-veil", phone.layer);
    const p = MM.el("div", kind === "sheet" ? "mm-sheet" : "mm-pop", phone.layer);
    setAt(veil, o.at); setAt(p, o.at);
    if (kind === "sheet") MM.el("div", "mm-sheet-grab", p);
    const head = MM.el("div", "mm-sheet-head", p);
    MM.el("div", "mm-sheet-title", head, o.title || "");
    const x = MM.el("button", "mm-close", head);
    x.setAttribute("aria-label", "Close");
    const body = MM.el("div", "mm-sheet-body", p);
    if (o.body) o.body(body);
    const close = (at) => {
      veil.classList.add("is-out"); p.classList.add("is-out");
      setAt(veil, at); setAt(p, at);
      if (!MM.frozen) setTimeout(() => { veil.remove(); p.remove(); }, 260);
    };
    x.addEventListener("click", () => close());
    veil.addEventListener("click", () => close());
    if (o.closeAt != null) close(o.closeAt);
    return { veil, panel: p, body, close };
  }
  ui.sheet = (phone, o = {}) => overlay(phone, "sheet", o);
  ui.pop = (phone, o = {}) => overlay(phone, "pop", o);

  ui.toast = (phone, text, o = {}) => {
    const t = MM.el("div", "mm-toast", phone.layer);
    // iznad donje navigacije (visina trake se mjeri — nikad fiksni piksel od dna ekrana)
    const nav = phone.nav && phone.nav.offsetHeight ? phone.nav.offsetHeight : 0;
    t.style.bottom = `${nav + 14}px`;
    if (o.icon) t.appendChild(MM.icon(o.icon));
    MM.el("span", "", t, text);
    setAt(t, o.at);
    if (!MM.frozen) setTimeout(() => t.remove(), 1700 + Math.max(0, ((o.at || MM.now()) - MM.now()) * 1000));
    return t;
  };

  /* ---------------- coini lete u chip (deterministički po vremenu) ---------------- */
  ui.coinFly = (phone, fromEl, o = {}) => {
    const n = o.n || 6, at = o.at != null ? o.at : MM.now(), dur = 0.6, stag = 0.06;
    const chip = phone.coinChip;
    if (!chip || !fromEl) return;
    const scale = phone.phone.getBoundingClientRect().width / phone.phone.offsetWidth || 1;
    const pr = phone.phone.getBoundingClientRect();
    const rel = (el) => { const r = el.getBoundingClientRect(); return { x: (r.left + r.width / 2 - pr.left) / scale, y: (r.top + r.height / 2 - pr.top) / scale }; };
    const a = rel(fromEl), b = rel(chip.querySelector("img") || chip);
    const rnd = MM.rng(7);
    const coins = [...Array(n)].map(() => {
      const im = MM.icon("ui/chrome/icon_coin", "mm-fly");
      phone.layer.appendChild(im);
      return { im, dx: (rnd() - 0.5) * 70, dy: -40 - rnd() * 50 };
    });
    const from = o.from != null ? o.from : (o.to != null && o.spend != null ? o.to + o.spend : null);
    const to = o.to;
    const spend = o.spend != null; // trošak: coini lete IZ chipa u dugme
    const P0 = spend ? b : a, P1 = spend ? a : b;
    const un = MM.onFrame((now) => {
      let alive = false;
      coins.forEach((c, i) => {
        const p = (now - at - i * stag) / dur;
        if (p < 0 || p > 1 || MM.reduceMotion && i > 0) { c.im.style.display = "none"; if (p < 1) alive = true; return; }
        alive = true;
        const e = p * p * (3 - 2 * p);
        const cx = (P0.x + P1.x) / 2 + c.dx, cy = Math.min(P0.y, P1.y) + c.dy;
        const x = (1 - e) * (1 - e) * P0.x + 2 * (1 - e) * e * cx + e * e * P1.x;
        const y = (1 - e) * (1 - e) * P0.y + 2 * (1 - e) * e * cy + e * e * P1.y;
        const s = 1 - 0.35 * e;
        c.im.style.display = "";
        c.im.style.transform = `translate(${(x - 12).toFixed(1)}px, ${(y - 12).toFixed(1)}px) scale(${s.toFixed(3)})`;
      });
      if (from != null && to != null) {
        const k = Math.min(1, Math.max(0, (now - at - 0.15) / 0.55));
        chip.setValue(Math.round(from + (to - from) * k));
      }
      if (!alive && !MM.frozen) { coins.forEach((c) => c.im.remove()); un(); }
    });
  };

  /* ---------------- ukrasi u bojama sezone ---------------- */
  ui.orn = (kind, o = {}) => {
    const w = o.w || 40, h = o.h || 40;
    if (kind === "rule") {
      const s = MM.svgEl("svg", { viewBox: "0 0 80 10", width: w, height: h, preserveAspectRatio: "none", class: "mm-orn" });
      MM.svgEl("path", { d: "M2 5 H78", stroke: "var(--s-leaf)", "stroke-width": 2, "stroke-linecap": "round", opacity: 0.7, "vector-effect": "non-scaling-stroke" }, s);
      return s;
    }
    // grančica: stabljika, tri lista, mali cvijet u boji sezone (ink kontura kao naljepnice)
    const s = MM.svgEl("svg", { viewBox: "0 0 40 40", width: w, height: h, class: "mm-orn" });
    const ink = "#2D3436";
    MM.svgEl("path", { d: "M6 36 C14 28 18 20 30 10", fill: "none", stroke: ink, "stroke-width": 2.4, "stroke-linecap": "round" }, s);
    [["M14 27 C8 26 6 21 8 18 C13 19 15 23 14 27Z"], ["M20 20 C20 14 24 11 28 12 C27 17 24 20 20 20Z"], ["M11 32 C12 37 17 38 20 36 C18 32 14 31 11 32Z"]]
      .forEach(([d]) => MM.svgEl("path", { d, fill: "var(--s-leaf)", stroke: ink, "stroke-width": 1.8, "stroke-linejoin": "round" }, s));
    const g = MM.svgEl("g", { transform: "translate(31 9)" }, s);
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * Math.PI * 2;
      MM.svgEl("circle", { cx: (Math.cos(a) * 4).toFixed(2), cy: (Math.sin(a) * 4).toFixed(2), r: 3.4, fill: "var(--s-petal)", stroke: ink, "stroke-width": 1.5 }, g);
    }
    MM.svgEl("circle", { r: 2.4, fill: "var(--s-center)", stroke: ink, "stroke-width": 1.2 }, g);
    return s;
  };

  /* ---------------- scena sezone ----------------
   * art:true → design/ui-redesign/art/season_cards/<id>/card.svg (grana ui-art), ako postoji.
   * Inače crtež kita: nebo (CSS), sunce/mjesec, dva brda, tlo, cvijeće iz rostera u uglovima.
   */
  ui.scene = (el, seasonId, o = {}) => {
    const cfg = Object.assign({ art: true, flowers: true, particles: true, hills: true }, o);
    const sc = el.classList && el.classList.contains("mm-scene") ? el : MM.el("div", "mm-scene", el);
    sc.dataset.season = seasonId;
    const season = MM.Flower.season(seasonId) || {};
    const night = ["lantern_meadow", "moonlit_warren", "starfall_glade", "ember_fen"].includes(seasonId);
    const svg = MM.svgEl("svg", { viewBox: "0 0 400 240", preserveAspectRatio: "xMidYMax slice", class: "mm-scene-svg" }, sc);
    if (night) {
      MM.svgEl("circle", { cx: 320, cy: 52, r: 22, fill: "var(--s-glow)", opacity: 0.95 }, svg);
      MM.svgEl("circle", { cx: 312, cy: 46, r: 4, fill: "#000", opacity: 0.06 }, svg);
    } else {
      MM.svgEl("circle", { cx: 318, cy: 54, r: 30, fill: "#FFFFFF", opacity: 0.35 }, svg);
      MM.svgEl("circle", { cx: 318, cy: 54, r: 19, fill: "#FFF7D6", opacity: 0.9 }, svg);
    }
    if (cfg.hills) {
      MM.svgEl("path", { d: "M0 160 C60 130 120 138 180 150 C240 162 300 128 400 140 V240 H0Z", fill: "var(--s-ground)", opacity: 0.55 }, svg);
      MM.svgEl("path", { d: "M0 182 C80 166 150 174 220 180 C290 186 340 170 400 172 V240 H0Z", fill: "var(--s-ground)" }, svg);
      MM.svgEl("path", { d: "M0 206 C90 198 200 204 400 198 V240 H0Z", fill: "var(--s-ground-2)" }, svg);
    }
    // crtež kita: cvijeće iz rostera u uglovima (art kartica, kad postoji, ima svoje)
    const fc = MM.el("div", "mm-scene-flowers", sc);
    fc.style.cssText = "position:absolute;inset:0;z-index:2;";
    if (cfg.flowers) {
      const roster = (season.roster || []).slice().sort((a, b) => b.rarity - a.rarity);
      const spots = [[1, 0.9, 0], [15, 0.62, 1], [-4, 0.5, 2], [80, 0.86, 3], [68, 0.6, 4], [90, 0.5, 5]];
      spots.forEach(([x, s, i]) => {
        const f = roster[i % Math.max(1, roster.length)];
        if (!f) return;
        const fl = new MM.Flower({ parent: fc, id: f.id, tier: 3, size: 0, index: i });
        fl.el.style.cssText = `position:absolute;left:${x}%;bottom:-3%;width:${(s * 27).toFixed(1)}%;aspect-ratio:1;`;
      });
    }
    if (cfg.art && KIT_BASE) {
      const img = MM.el("img", "mm-scene-art", sc);
      img.alt = "";
      img.style.zIndex = "1";
      img.onload = () => { fc.style.display = "none"; svg.style.display = "none"; };
      img.onerror = () => img.remove();
      img.src = new URL(`../art/season_cards/${seasonId}/card.svg`, KIT_BASE).href;
    }
    if (cfg.particles && MM.Particles) {
      const preset = MM.Particles.forSeason(seasonId);
      sc._fx = new MM.Particles({ parent: sc, preset, n: cfg.n, seed: cfg.seed || 3 });
    }
    return sc;
  };
})();
