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
 *  MM.ui.tabs({items:[{id,label,badge,icon}], active, plain, press:"label", onChange})
 *  MM.ui.list({sections:[{title, icon, count, items:[el], ribbon}], scroll, touch})
 *  MM.ui.touchScroll(scrollEl)                                 TouchScroller igre (K2, opt-in)
 *  MM.ui.sheet(phone, {title, body:(el)=>{}, at, closeAt, drag, back})    dno ekrana
 *  MM.ui.pop(phone, {title, body, at, closeAt, back})          sredina
 *  MM.ui.back(at)                                              Esc / Android back: zatvori gornji (K3)
 *  MM.ui.toast(phone, text, {icon, at, shop, above, bottom})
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

  /* ---------------- zvuk (audio.js) ----------------
   * Kao HubPressable / UiClickButton: tap zvuk na PRITISAK; u skrol listi tek na puštanje, da
   * povlačenje liste ne svira (hub_pressable.gd:122, ui_click_button.gd:365). id može biti funkcija
   * (zvuk po stanju, kao _tap_sound() u igri); "" = tiho (akcija pušta svoj zvuk). */
  const sfx = (id, o) => (window.Sfx && id ? window.Sfx.play(id, o) : false);
  ui.sfx = sfx;
  const inScroll = (el) => !!(el.closest && el.closest(".mm-scroll, .mm-sheet-body"));
  ui.tapSound = (el, id = "ui_tap") => {
    const get = typeof id === "function" ? id : () => id;
    let down = false;
    el.addEventListener("pointerdown", () => { down = !inScroll(el); if (down) sfx(get()); });
    el.addEventListener("click", () => { if (!down) sfx(get()); down = false; });
    return el;
  };

  /* ---------------- osnovni ---------------- */
  ui.button = (o = {}) => {
    const b = MM.el("button", "mm-btn is-" + (o.variant || "primary") + (o.size === "sm" ? " is-sm" : "") + (o.wide ? " is-wide" : ""));
    if (o.icon) b.appendChild(typeof o.icon === "string" ? MM.icon(o.icon) : o.icon);
    if (o.label != null) MM.el("span", "", b, o.label);
    if (o.sfx !== "" && o.sfx !== false) ui.tapSound(b, o.sfx || "ui_tap");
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

  /* ---------------- dugme za kupovinu — tok kao shop_buy_button.gd / shop_screen.gd ----------------
   * coins (default, igra uvijek traži potvrdu za coine):
   *   idle →(tap: ui_tap) confirm „Buy · 2,500 ✓" + traka 3 s →(tap: tiho) KUPLJENO:
   *   coins_spend · „−N" ispod chipa · broj odmah pada · dugme „✓ Yours" + prsten 0.42 s · pop
   *   → poslije 0.6 s owned / wear.  Bez drugog tapa 3 s → tiho nazad na idle (pop).
   * direct (novac / IAP — u v1 isključen, IAP_ENABLED = false): idle →(ui_tap) busy (tačke)
   *   → purchase_ok · „✓ Yours" + prsten → owned.
   * short: tap → ui_denied · drhtaj · „Need N more coins" 1.6 s · coin čip pulsira (bez IAP-a).
   * wear: tap → wear (zvuk) · „Wearing".
   * wrap.tap(at) = isti tok kao pravi dodir (za MM.timeline); wrap.setState(s, at) = samo izgled.
   * Pillar 2: traka potvrde je otkazni tajmer DRUGOG tapa (igra je ima), ne odbrojavanje ponude.
   */
  ui.buy = (o = {}) => {
    const cfg = Object.assign({ price: 2500, coins: 8641, mode: "confirm", state: null, label: "Buy", wearLabel: "Wear",
      ownedLabel: "Owned", boughtLabel: "Yours", confirmBar: true, busySec: 0.5 }, o);
    const T = () => MM.motion.T;
    const wrap = MM.el("div", "mm-buy");
    wrap.style.cssText = "display:flex;flex-direction:column;align-items:flex-end;gap:4px;flex:none;position:relative";
    let btn = null, timerUn = null;
    const render = (state, at, opt = {}) => {
      const prev = wrap.dataset.state;
      wrap.innerHTML = "";
      const short = cfg.coins < cfg.price;
      state = state || (short ? "short" : "idle");
      wrap.dataset.state = state;
      let need = null;
      switch (state) {
        case "idle":
          btn = ui.button({ variant: cfg.mode === "direct" ? "money" : "coin", sfx: "" });
          if (cfg.mode === "direct") MM.el("span", "", btn, cfg.moneyLabel || cfg.label);
          else { btn.appendChild(ui.price(cfg.price)); btn.querySelector(".mm-price").style.fontSize = "inherit"; }
          break;
        case "confirm":
          btn = ui.button({ variant: "confirm", icon: "ui/chrome/check_confirm", sfx: "" });
          MM.el("span", "", btn, "Buy · " + MM.fmt(cfg.price));
          if (cfg.confirmBar) setAt(MM.el("i", "mm-btn-bar", btn), at != null ? at : MM.startT());
          break;
        case "busy":
          btn = ui.button({ variant: cfg.mode === "direct" ? "money" : "coin", sfx: "" });
          btn.classList.add("is-pressed");
          MM.el("span", "mm-busy", btn, "<i></i><i></i><i></i>");
          break;
        case "bought":
          btn = ui.button({ variant: "owned", icon: "ui/chrome/check_ink", label: cfg.boughtLabel, sfx: "" });
          btn.classList.add("is-bought");
          setAt(MM.el("i", "mm-btn-ring", btn), at != null ? at : MM.startT());
          break;
        case "owned":
          btn = ui.button({ variant: "owned", icon: "ui/chrome/check_ink", label: cfg.ownedLabel, sfx: "" });
          break;
        case "wear":
          btn = ui.button({ variant: "primary", label: cfg.wearLabel, sfx: "" });
          break;
        case "wearing":
          btn = ui.button({ variant: "wearing", label: "Wearing", sfx: "" });
          if (cfg.skin) btn.prepend(MM.Pip.headIcon(cfg.skin, "mm-icon"));
          break;
        case "short":
        case "shake":
          btn = ui.button({ variant: "short", sfx: "" });
          btn.appendChild(ui.price(cfg.price, { short: true }));
          btn.querySelector(".mm-price").style.fontSize = "inherit";
          if (state === "shake") {
            btn.classList.add("is-shake");
            need = MM.el("div", "mm-need", null, "Need " + MM.fmt(cfg.price - cfg.coins) + " more coins");
          }
          break;
      }
      wrap.appendChild(btn);
      if (need) { wrap.appendChild(need); setAt(need, at != null ? at : MM.startT()); }
      // pop na promjenu stanja (shop_buy_button.gd:195); prvo crtanje animira samo ako ima `at`
      if (opt.pop !== false && (prev ? prev !== state || state === "shake" : at != null)) setAt(btn, at != null ? at : MM.startT());
      // tap zvuk po stanju (_tap_sound): confirm / owned / wear tiho (akcija svira svoje), short → ui_denied u tap()
      ui.tapSound(btn, () => (wrap.dataset.state === "idle" ? "ui_tap" : ""));
      btn.addEventListener("click", () => tap());
    };
    const later = (t, fn) => { if (timerUn) timerUn(); timerUn = MM.timeline([[t, fn]]); };
    const tap = (at) => {
      const st = wrap.dataset.state;
      const t = MM.startT(at);
      const ev = (fn) => { const prev = MM.eventT; MM.eventT = t; try { fn(); } finally { MM.eventT = prev; } };
      if (at != null) {   // tap iz vremenske linije: zvuk dodira kao da je prst pritisnuo
        if (st === "idle") ev(() => sfx("ui_tap"));
      }
      ev(() => {
        if (st === "idle") {
          if (cfg.mode === "direct") { render("busy", t); later(t + cfg.busySec, (tt) => finish(tt)); }
          else { render("confirm", t); later(t + T().confirm.sec, (tt) => wrap.dataset.state === "confirm" && render("idle", tt)); }
        } else if (st === "confirm") { if (timerUn) timerUn(); finish(t); }
        else if (st === "short" || st === "shake") {
          sfx("ui_denied");                                   // shop_buy_button.gd:169
          render("shake", t);
          if (cfg.phone && cfg.phone.coinChip) cfg.phone.coinChip.pulse({ at: t });   // shop_screen.gd:579
          cfg.onShort && cfg.onShort(cfg, t);
        } else if (st === "wear" || (st === "owned" && cfg.wearable)) {
          sfx("wear");                                        // shop_screen.gd:567
          render("wearing", t);
          cfg.onWear && cfg.onWear(cfg, t);
        }
      });
    };
    const finish = (t) => {
      const money = cfg.mode === "direct";
      sfx(money ? "purchase_ok" : "coins_spend");             // audio_manager.gd:106–113 (+ haptika 25/35)
      if (!money) cfg.coins -= cfg.price;
      render("bought", t);
      if (!money && cfg.phone && cfg.phone.coinChip) {
        ui.spendPop(cfg.phone, cfg.price, { at: t });         // „−N" ispod čipa (shop_screen.gd:642)
        cfg.phone.coinChip.setValue(cfg.coins);               // potrošnja: broj skače odmah
      }
      cfg.onBought && cfg.onBought(cfg, t);
      later(t + T().buying.sec, (tt) => render(cfg.wearable ? "wear" : "owned", tt, { pop: false }));
    };
    render(cfg.state, cfg.at);
    wrap.setState = (s, at) => render(s, at);
    wrap.tap = tap;
    return wrap;
  };

  /* ---------------- tabovi (Shop: palac klizi 0.2 s CUBIC OUT, ui_tab) ---------------- */
  /* K6: press:"label" = kao igra — pritisak skupi samo labelu (ShopTabButton crta samo tekst; pilule i
   * palac crta traka, shop_tab_bar.gd:146). Bez opcije se skuplja cijeli slot (kit do v1.2). */
  ui.tabs = (o = {}) => {
    const bar = MM.el("div", "mm-tabs" + (o.plain ? " is-plain" : "") + (o.press === "label" ? " is-press-label" : ""));
    const track = MM.el("div", "mm-tabs-track", bar);
    const thumb = MM.el("i", "mm-tabs-thumb", track);
    const items = o.items || [];
    track.style.setProperty("--n", items.length);
    const btns = {};
    let pos = 0, tw = null;
    const idx = (id) => Math.max(0, items.findIndex((x) => x.id === id));
    const set = (id, at, animate) => {
      const prev = bar.dataset.active;
      for (const k in btns) btns[k].classList.toggle("is-active", k === id);
      bar.dataset.active = id;
      const to = idx(id);
      if (tw) { tw.kill(); tw = null; }
      if (animate && prev && prev !== id && MM.tween) {
        const from = pos;
        tw = MM.tween({ at }).prop(thumb, (v) => { pos = v; track.style.setProperty("--pos", v.toFixed(4)); }, from, to, MM.motion.T.tab.sec, "CUBIC", "OUT");
      } else { pos = to; track.style.setProperty("--pos", to); }
      return prev !== id;
    };
    /** tap(id, at): kao dodir — ui_tab, palac klizi, onChange(id, dir, at) (sadržaj: MM.anim.tabSwitch). */
    const tap = (id, at) => {
      const prev = bar.dataset.active;
      if (at != null) sfx("ui_tab", { at });
      if (set(id, at, true) && o.onChange) o.onChange(id, Math.sign(idx(id) - idx(prev)), at);
    };
    items.forEach((it) => {
      const b = MM.el("button", "mm-tabs-btn", track);
      if (it.icon) b.appendChild(MM.icon(it.icon));
      MM.el("span", "", b, it.label);
      if (it.badge) b.appendChild(ui.badge(it.badge));
      ui.tapSound(b, "ui_tab");                                // shop_tab_bar.gd:137
      b.addEventListener("click", () => tap(it.id));
      btns[it.id] = b;
    });
    set(o.active || (items[0] && items[0].id));
    bar.set = (id) => set(id);
    bar.tap = tap;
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
    if (o.touch) ui.touchScroll(sc);
    return sc;
  };

  /* ---------------- TouchScroller (K2) — touch_scroller.gd; port Seasons bindList (app.js) ----------------
   * Opt-in: ui.touchScroll(sc) ili ui.list({touch:true}). Bez toga .mm-scroll skrola nativno, kao do v1.2.
   * · pritisak → prati; pomak > 12 px igre (drag_scroll.gd:7) i |dy| ≥ 1,2·|dx| → skrol: lista prati prst
   *   1:1, bez gume (stegne na rub); dugme pod prstom dobije cancel_press (lice gore, ne klikne);
   * · pretežno vodoravno (> 24 px igre prije praga, ili os < 1,2) → gesta nije liste: ni skrol ni tap;
   * · puštanje → inercija v·e^(−4,5 t), 240…6000 px/s igre, staje ispod 30 px/s ili na rubu, bez lijepljenja;
   *   prst stajao > 0,08 s → bez inercije; novi dodir zaustavlja inerciju;
   * · tap bez pomaka → klik na PUŠTANJE (zvuk tapa tada, ui.tapSound u skrolu); skrol je tih;
   * · točkić (pregled na kompjuteru): korak 1/8 visine bez inercije; mali pomaci touchpada 1:1.
   * Inercija je funkcija MM.now() — isti kadar uživo i u renderu. Vraća
   * { stop(), fling(v0, at), swipeTo(y, at), pos(t), last, lastUp } (v0 u px igre/s; za MM.timeline i testove).
   * Pritisnuto lice: .is-pressed na `.mm-btn`, `.mm-press-card`, `[data-mm-press]` (pointer capture ga drži na listi).
   */
  const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  const PRESS_SEL = ".mm-btn, .mm-press-card, [data-mm-press]";
  const pressEl = (b, on) => { if (b) b.classList.toggle("is-pressed", !!on); };
  ui.touchScroll = (sc, o = {}) => {
    if (sc._ts) return sc._ts;
    const S = MM.motion.T.scroll, G = MM.motion.GPX, k = S.k;
    const slop = S.slop * G, vmin = S.min * G, vmax = S.max * G, vstop = S.stop * G;
    sc.classList.add("is-ts");
    let d = null, fl = null, un = null, lastSet = null, guardUntil = 0, guard = false;
    const max = () => Math.max(0, sc.scrollHeight - sc.clientHeight);
    const fit = () => { const r = sc.getBoundingClientRect(); return (sc.offsetHeight && r.height / sc.offsetHeight) || 1; };
    const set = (p) => { sc.scrollTop = p; lastSet = sc.scrollTop; };
    const stop = () => { if (un) un(); un = null; fl = null; };
    const pos = (t) => {
      if (!fl) return sc.scrollTop;
      const dt = clamp(t - fl.t0, 0, fl.dur);
      return clamp(fl.p0 + (fl.v0 / k) * (1 - Math.exp(-k * dt)), 0, max());
    };
    const startFling = (p0, v0, t0) => {
      stop();
      v0 = clamp(v0, -vmax, vmax);
      if (Math.abs(v0) <= vstop) return null;
      let dur = Math.log(Math.abs(v0) / vstop) / k;
      const bound = v0 > 0 ? max() : 0, reach = p0 + (v0 / k) * (1 - Math.exp(-k * dur));
      if ((v0 > 0 && reach > bound) || (v0 < 0 && reach < bound)) {   // kraj liste: inercija staje na rubu
        const x = 1 - ((bound - p0) * k) / v0;
        dur = x > 0 ? -Math.log(x) / k : 0;
      }
      fl = { p0, v0, t0, dur: Math.max(0, dur) };
      api.last = fl;
      lastSet = null;
      un = MM.onFrame((now) => {
        if (!fl || now < fl.t0) return;
        // neko drugi je pomjerio listu (skok, promjena taba) — inercija staje (touch_scroller.gd:151)
        if (lastSet != null && !MM.frozen && Math.abs(sc.scrollTop - lastSet) > 2) { stop(); return; }
        set(pos(now));
        if (now >= fl.t0 + fl.dur && !MM.frozen) stop();
      });
      return fl;
    };
    const api = {
      stop,
      pos: (t) => pos(t != null ? t : MM.now()),
      /** Inercija od trenutnog položaja; v0 u px igre/s (+ = lista ide naprijed / scrollTop raste). */
      fling: (v0, at) => startFling(sc.scrollTop, v0 * G, MM.startT(at)),
      /** Skriptovan potez (demo, tura): prst povuče dio puta 1:1, ostatak je prava inercija koja stane tačno na y. */
      swipeTo: (target, at) => {
        target = clamp(target, 0, max());
        const t = MM.startT(at), p0 = sc.scrollTop, D = target - p0;
        stop();
        if (Math.abs(D) < 1) return;
        const fl0 = Math.sign(D) * Math.min(Math.abs(D), ((vmax - vstop) / k) * 0.92);
        const drag = D - fl0, dragSec = drag ? clamp(Math.abs(drag) / 900, 0.12, 0.3) : 0;
        const v0 = Math.sign(fl0) * (Math.abs(fl0) * k + vstop);
        if (!dragSec) { startFling(p0, v0, t); return; }
        MM.tween({ at: t }).prop(sc, (v) => set(v), p0, p0 + drag, dragSec)
          .callback(() => startFling(p0 + drag, v0, t + dragSec));
      },
      last: null, lastUp: null,
    };
    sc.addEventListener("pointerdown", (e) => {
      if (d || (e.pointerType === "mouse" && e.button !== 0)) return;
      try { sc.setPointerCapture(e.pointerId); } catch (_) { /* sintetički događaj */ }
      stop();                                               // dodir zaustavlja inerciju prošle geste
      guard = true;
      const b = e.target.closest ? e.target.closest(PRESS_SEL) : null;
      // lice diramo samo ako ga je spustio ovaj dodir (npr. busy dugme kupovine već nosi .is-pressed)
      const own = b && sc.contains(b) && !b.disabled && !b.classList.contains("is-pressed") ? b : null;
      d = { id: e.pointerId, x0: e.clientX, y0: e.clientY, p0: sc.scrollTop, scrolling: false, active: true,
            target: e.target, btn: own, vel: 0, lastY: e.clientY, lastTs: e.timeStamp };
      pressEl(d.btn, true);
    });
    // lice gore: .is-pressed skinut; :active (Chromium ga drži i uz pointer capture) gasi .is-cancel u CSS-u
    const cancelPress = () => { pressEl(d.btn, false); sc.classList.add("is-cancel"); };
    sc.addEventListener("pointermove", (e) => {
      if (!d || e.pointerId !== d.id || !d.active) return;
      const f = fit(), dx = (e.clientX - d.x0) / f, dy = (e.clientY - d.y0) / f;
      if (!d.scrolling) {
        if (Math.abs(dy) <= slop) { if (Math.abs(dx) > slop * 2) { d.active = false; cancelPress(); } return; }
        if (Math.abs(dy) < Math.abs(dx) * S.dom) { d.active = false; cancelPress(); return; }
        d.scrolling = true;
        cancelPress();                                      // cancel_press: dugme pod prstom ne klikne
        sc.classList.add("is-dragging");
      }
      set(clamp(d.p0 - dy, 0, max()));
      // brzina po vremenu samog događaja (e.timeStamp), ne po trenutku obrade
      const dt = (e.timeStamp - d.lastTs) / 1000;
      if (dt > 0.0005) { d.vel += (((e.clientY - d.lastY) / f) / dt - d.vel) * S.lerp; d.lastY = e.clientY; d.lastTs = e.timeStamp; }
    });
    const end = (e, cancelled) => {
      if (!d || e.pointerId !== d.id) return;
      const g = d;
      d = null;
      guardUntil = performance.now() + 400;
      sc.classList.remove("is-dragging", "is-cancel");
      pressEl(g.btn, false);
      if (cancelled || !g.active) return;
      if (!g.scrolling) {                                   // dugme u skrol listi okida na PUŠTANJE
        guard = false;
        if (g.target.isConnected) g.target.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true, composed: true, view: window, clientX: e.clientX, clientY: e.clientY, detail: 1 }));
        guard = true;
        return;
      }
      api.lastUp = { vel: Math.round(g.vel / G), rest: Math.round(e.timeStamp - g.lastTs) };
      if ((e.timeStamp - g.lastTs) / 1000 > S.rest) return; // prst je stajao > 0,08 s → bez inercije
      if (Math.abs(g.vel) >= vmin) startFling(sc.scrollTop, -g.vel, MM.now());
    };
    sc.addEventListener("pointerup", (e) => end(e, false));
    sc.addEventListener("pointercancel", (e) => end(e, true));
    // pravi klik poslije geste ide na listu (capture), ne na dugme: tap je gore sintetički klik — pravi se guta
    sc.addEventListener("click", (e) => {
      if (e.isTrusted && guard && performance.now() < guardUntil) { e.stopPropagation(); e.preventDefault(); }
    }, true);
    // miš: povlačenje slike bi pokrenulo „drag & drop" pregledača (pointercancel) — telefon to nema
    sc.addEventListener("dragstart", (e) => e.preventDefault());
    if (o.wheel !== false) sc.addEventListener("wheel", (e) => {
      if (e.ctrlKey) return;                                // zum pregleda
      e.preventDefault();
      stop();
      const px = e.deltaMode === 1 ? e.deltaY * 16 : e.deltaMode === 2 ? e.deltaY * sc.clientHeight : e.deltaY;
      const step = Math.abs(px) < 40 ? px : Math.sign(px) * sc.clientHeight * S.wheel;   // touchpad 1:1, točkić 1/8
      set(clamp(sc.scrollTop + step, 0, max()));
    }, { passive: false });
    sc._ts = api;
    return api;
  };

  /* ---------------- sheet / pop-up / toast ----------------
   * Zvuk: ui_open na početku ulaza, ui_close na početku izlaza (popup_modal.gd:124/139,
   * main_menu.gd:1573/1590); X dugme prvo ui_back (wardrobe_sheet.gd:932), pa ui_close.
   * K3 (opt-in, kao igra):
   *   drag: true    → povlačenje dolje za ručicu i zaglavlje (Ormar, wardrobe_sheet.gd:622);
   *   drag: "panel" → bilo gdje na sheetu osim dugmadi i liste koja skrola (detalj cvijeta, Boosts / Basket);
   *         > 160 px igre (T.sheet.closePx) zatvara samo uz ui_close; inače nazad T.sheet.snap 0.18 s CUBIC OUT,
   *         uz Reduce motion odmah (flower_detail_sheet.gd:441); api.drag(dy, at) = simulate_drag (px igre).
   *   back: true    → Esc (Android back) zatvara GORNJI otvoreni sheet / pop-up samo uz ui_close (bez ui_back);
   *         MM.ui.back(at) radi isto iz koda / vremenske linije. */
  const OPEN = [];   // otvoreni sheet / pop-up redom otvaranja; Esc gleda samo zadnji
  let escBound = false;
  ui.back = (at) => {
    const top = OPEN[OPEN.length - 1];
    if (!top || !top.back) return false;
    top.close(at, "back");
    return true;
  };
  function sheetDrag(p, body, mode, close, api) {
    const S = MM.motion.T.sheet, G = MM.motion.GPX;
    let g = null, tw = null, y = 0;
    p.classList.add(mode === "panel" ? "is-drag-panel" : "is-drag");
    const setY = (v) => { y = v; p.style.transform = v > 0.01 ? `translateY(${v.toFixed(2)}px)` : ""; };
    const kill = () => { if (tw) tw.kill(); tw = null; };
    const fit = () => { const r = p.getBoundingClientRect(); return (p.offsetHeight && r.height / p.offsetHeight) || 1; };
    const release = (at) => {
      kill();
      if (y > S.closePx * G) { close(at, "drag"); return; }   // izlaz kreće s mjesta gdje je prst pustio
      if (y <= 0.5 || MM.reduceMotion) { setY(0); return; }
      tw = MM.tween({ at }).prop(p, (v) => setY(v), y, 0, S.snap, "CUBIC", "OUT");
    };
    p.addEventListener("pointerdown", (e) => {
      if (g || (e.pointerType === "mouse" && e.button !== 0) || p.classList.contains("is-out")) return;
      const tg = e.target;
      if (tg.closest("button, a, input, select, textarea, .mm-close, [data-no-drag], .mm-scroll")) return;
      if (mode !== "panel" && !tg.closest(".mm-sheet-head, .mm-sheet-grab")) return;
      if (mode === "panel" && body.contains(tg) && body.scrollHeight > body.clientHeight + 1) return;   // tijelo skrola
      try { p.setPointerCapture(e.pointerId); } catch (_) { /* sintetički događaj */ }
      kill();
      g = { id: e.pointerId, y0: e.clientY, from: y };
    });
    p.addEventListener("pointermove", (e) => {
      if (g && e.pointerId === g.id) setY(Math.max(0, g.from + (e.clientY - g.y0) / fit()));
    });
    const up = (e) => { if (g && e.pointerId === g.id) { g = null; release(); } };
    p.addEventListener("pointerup", up);
    p.addEventListener("pointercancel", up);
    api.drag = (dy, at) => { kill(); setY(Math.max(0, dy * G)); release(at); };
    api.dragY = () => y / G;
  }
  function overlay(phone, kind, o) {
    const veil = MM.el("div", "mm-veil" + (kind === "pop" ? " is-pop" : ""), phone.layer);
    const p = MM.el("div", kind === "sheet" ? "mm-sheet" : "mm-pop", phone.layer);
    const at0 = o.at != null ? o.at : MM.eventT;
    setAt(veil, at0); setAt(p, at0);
    if (o.sfx !== false) sfx("ui_open", { at: at0 != null ? at0 : undefined });
    if (kind === "sheet") MM.el("div", "mm-sheet-grab", p);
    const head = MM.el("div", "mm-sheet-head", p);
    MM.el("div", "mm-sheet-title", head, o.title || "");
    const x = MM.el("button", "mm-close", head);
    x.setAttribute("aria-label", "Close");
    ui.tapSound(x, "ui_back");
    const body = MM.el("div", "mm-sheet-body", p);
    if (o.body) o.body(body);
    let closed = false;
    const entry = { back: !!o.back, close: null };
    OPEN.push(entry);
    if (o.back && !escBound) {
      escBound = true;
      addEventListener("keydown", (e) => { if (e.key === "Escape" && !e.repeat && ui.back()) e.preventDefault(); });
    }
    /** how: "x" (X dugme: ui_back pa ui_close) · "drag" / "back" / veo / kod: samo ui_close */
    const close = (at, how) => {
      if (closed) return;
      closed = true;
      const i = OPEN.indexOf(entry);
      if (i >= 0) OPEN.splice(i, 1);
      const t = at != null ? at : MM.startT();
      if (how === "x" && at != null) sfx("ui_back", { at: t });
      if (o.sfx !== false) sfx("ui_close", { at: t });
      veil.classList.add("is-out"); p.classList.add("is-out");
      setAt(veil, t); setAt(p, t);
      const T = MM.motion.T, out = MM.motion.dur(kind === "sheet" ? T.sheet.out : T.modal.out);
      if (!MM.frozen) setTimeout(() => { veil.remove(); p.remove(); }, (out + Math.max(0, t - MM.now())) * 1000 + 40);
      o.onClose && o.onClose(t);
    };
    entry.close = close;
    x.addEventListener("click", () => close(null, "x"));
    veil.addEventListener("click", () => close());
    const api = { veil, panel: p, body, close };
    if (kind === "sheet" && o.drag) sheetDrag(p, body, o.drag, close, api);
    if (o.closeAt != null) MM.timeline([[o.closeAt, (t) => close(t, o.closeBy || "x")]]);
    return api;
  }
  ui.sheet = (phone, o = {}) => overlay(phone, "sheet", o);
  ui.pop = (phone, o = {}) => overlay(phone, "pop", o);

  /** Toast: PopupToast (ui_toast, ulaz 0.18 s, vidljiv 1.6 s) ili o.shop = Shop _Toast (tih, samo alpha).
   *  Položaj (K4): default iznad donje navigacije; o.above: el → 14 px iznad gornje ivice tog elementa
   *  (Looks: iznad bine sheeta; mjeri se u trenutku poziva); o.bottom: px od dna sloja. */
  ui.toast = (phone, text, o = {}) => {
    const t = MM.el("div", "mm-toast" + (o.shop ? " is-shop" : ""), phone.layer);
    // iznad donje navigacije (visina trake se mjeri — nikad fiksni piksel od dna ekrana)
    const nav = phone.nav && phone.nav.offsetHeight ? phone.nav.offsetHeight : 0;
    let bottom = nav + 14;
    if (o.bottom != null) bottom = o.bottom;
    else if (o.above && o.above.getBoundingClientRect) {
      const L = phone.layer, lr = L.getBoundingClientRect(), s = (L.offsetHeight && lr.height / L.offsetHeight) || 1;
      bottom = (lr.bottom - o.above.getBoundingClientRect().top) / s + 14;
    }
    t.style.bottom = `${bottom.toFixed(1)}px`;
    if (o.icon) t.appendChild(MM.icon(o.icon));
    MM.el("span", "", t, text);
    const at = o.at != null ? o.at : MM.startT();
    setAt(t, at);
    if (!o.shop) sfx("ui_toast", { at });                    // popup_toast.gd:36 (Shop _Toast je tih)
    const T = MM.motion.T;
    const life = o.shop ? T.shopToast.in + T.shopToast.hold + T.shopToast.out : T.toast.hold + MM.motion.dur(T.toast.out);
    if (!MM.frozen) setTimeout(() => t.remove(), (life + Math.max(0, at - MM.now())) * 1000 + 40);
    return t;
  };

  /* ---------------- coini: potrošnja „−N" i nagrada (ScatterBurst) ---------------- */
  const centerIn = (phone, el) => {
    const pr = phone.phone.getBoundingClientRect();
    const scale = pr.width / phone.phone.offsetWidth || 1;
    const r = el.getBoundingClientRect();
    return { x: (r.left + r.width / 2 - pr.left) / scale, y: (r.top + r.height / 2 - pr.top) / scale, h: r.height / scale };
  };
  /** „−N" ispod coin čipa: pada 60 px igre i nestaje (CUBIC IN 0.6 s). Tiho. */
  ui.spendPop = (phone, amount, o = {}) => {
    const chip = phone.coinChip;
    if (!chip) return null;
    const c = centerIn(phone, chip);
    const el = MM.el("div", "mm-float is-spend", phone.layer, "−" + amount);
    el.prepend(MM.icon("ui/chrome/icon_coin"));
    el.style.left = c.x + "px"; el.style.top = (c.y + c.h / 2 + 2) + "px";
    el.style.transform = "translateX(-50%)";
    const at = MM.startT(o.at);
    MM.anim.spend(el, { at });
    if (!MM.frozen) setTimeout(() => el.remove(), (MM.motion.T.spend.sec + Math.max(0, at - MM.now())) * 1000 + 40);
    return el;
  };
  /** Nagrada leti u čip (ScatterBurst): o.n komada (max 6), reward_tick po komadu, čip odskoči na
   *  zadnjem, pa se broj odbroji do o.to (count-up). o.chip: "coin" (default) | "seed" | "flower". */
  ui.reward = (phone, fromEl, o = {}) => {
    const chip = phone[(o.chip || "coin") + "Chip"];
    if (!chip || !fromEl) return null;
    const a = centerIn(phone, fromEl), b = centerIn(phone, chip.querySelector("img") || chip);
    const icon = o.icon || { coin: "ui/chrome/icon_coin", seed: "ui/chrome/icon_seed", flower: "ui/chrome/icon_flower" }[o.chip || "coin"];
    return MM.anim.scatter(phone.layer, a, { x: b.x, y: b.y, chip }, {
      n: o.n || 6, at: o.at, icon, seed: o.seed, px: o.chip === "seed" ? MM.motion.T.scatter.seedPx : MM.motion.T.scatter.coinPx,
      onDone: (t) => { if (o.to != null) chip.countTo(o.to, { at: t }); o.onDone && o.onDone(t); },
    });
  };
  /** Stari naziv (v1): potrošnja → spendPop + broj odmah; nagrada → ui.reward (ScatterBurst). */
  ui.coinFly = (phone, fromEl, o = {}) => {
    if (o.spend != null) {
      ui.spendPop(phone, o.spend, { at: o.at });
      if (o.to != null && phone.coinChip) phone.coinChip.setValue(o.to);
      return null;
    }
    return ui.reward(phone, fromEl, o);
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
