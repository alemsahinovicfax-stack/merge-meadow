/* Shop · Looks v3 mockup · looks.js — lista, kartice, kupovina, pop-up (sheet) sa binom.
 *
 * Igrač (početno stanje mockupa): 4,820 coina · ima Pip Blossom (nosi) i Pip Sky · ima Sunset Meadow
 * (nosi) · zadnji viđeni katalog = 2 → paket 3 (Trail) je NEW.
 * Vrijeme: sve animacije idu po MM.now (kit), pa ?t= / MM.seek daju tačan kadar za PNG i video.
 * Scenarij: LK.at(t, fn) izvršava radnju u trenutku t (video i stanja „usred animacije").
 */
(function () {
  "use strict";
  const MM = window.MM;
  const D = window.MM_LOOKS;
  const CAT = D.catalog;
  const LK = (window.LK = {});

  /* ================= pokret i zvuk iz igre (kit v1.2 (54677d6)) =================
   * Igra je uzor: trajanja, krivulje i Reduce motion idu kroz MM.motion (= UiMotion) i MM.motion.T
   * (tokeni s izvorom u igri); zvuk samo kroz Sfx.play (= AudioManager). Nijedan vlastiti ms. */
  const M = MM.motion;
  const T = MM.motion.T;
  const GPX = MM.motion.GPX;          // px igre (1080) → CSS px
  /** Zvuk radnje u trenutku `at` (video ga bilježi u Sfx.log → audio traka). */
  const sfx = (id, at, o = {}) => (window.Sfx && id ? window.Sfx.play(id, Object.assign({ at }, o)) : false);
  LK.sfx = sfx;
  /** Tween na funkciju: mijenja samo svoje svojstvo (CSS translate / scale ostatka elementa ostaje). */
  const tw = (at) => MM.tween({ at });
  /** UiWardrobe.T_STAGE_HOP / STAGE_HOP_SCALE (ui_wardrobe.gd:93, item_preview.gd:100): skok na pozornici. */
  const STAGE_HOP = 0.28, STAGE_HOP_SCALE = 1.12;
  LK.STAGE_HOP = STAGE_HOP; LK.STAGE_HOP_SCALE = STAGE_HOP_SCALE;
  /** UiShopV2 SLOT_FLASH_SEC (shop_screen.gd:19): bljesak naslova sekcije poslije skoka. */
  const SLOT_FLASH = 1.2;
  /** UiSeasons.AMBIENT_MAX (ui_seasons.gd:15): najviše 24 čestice na ekranu, ambijent uključen. */
  LK.AMBIENT_MAX = 24;

  /* ================= podaci ================= */
  const SLOT_ORDER = CAT.slots.slice().sort((a, b) => a.order - b.order);
  const SLOTS = SLOT_ORDER.slice().sort((a, b) => (a.id === "journal_frame") - (b.id === "journal_frame") || a.order - b.order);
  const slotDef = (id) => CAT.slots.find((s) => s.id === id);
  const ITEMS = CAT.items;
  const itemById = (id) => ITEMS.find((i) => i.id === id);
  const itemsIn = (slot) => ITEMS.filter((i) => i.slot === slot).sort((a, b) => a.order - b.order);
  const priceOf = (it) => (it.source === "iap" ? 3000 : it.coin_cost);
  const skinKey = (it) => MM.Rig.resolveSkin(it.id);
  const SEEN_VERSION = 2;
  const isNew = (it) => it.new_since != null && it.new_since > SEEN_VERSION && !P.owned.has(it.id);
  const showsIn = (it) => [...new Set((slotDef(it.slot).applies_to || []).filter((s) => s !== "shop").map((s) => CAT.surfaces[s]))];
  const SEC = {
    pip_skin: { title: "Pip looks", sub: "One look at a time, everywhere Pip goes", pill: "Pip", color: "#A8E6CF" },
    meadow_bg: { title: "Meadow tints", sub: "Tints the run lanes · every season", pill: "Meadow", color: "#FFE3CF" },
    trail: { title: "Trail decor", sub: "Decor beside the run lane", pill: "Trail", color: "#B8D4F0" },
    journal_frame: { title: "Album frames", sub: "Frames for your Bloom Album", pill: "Album", color: "#FFE8B8" },
  };
  /** Domaća sezona stavke (v2): pejzaž i staza u izlogu kartice; pop-up kreće odatle pa ide kroz svih 8.
   *  Svaka nijansa/ukras u drugoj sezoni → kartice su različite i šarene; nijansa boji stazu svake sezone. */
  const HOME = {
    meadow_sunset: "amber_canopy", meadow_lavender: "frost_orchard", meadow_moon: "moonlit_warren",
    meadow_peach: "coral_tide", meadow_mint: "country_bloom",
    trail_flower_arch: "country_bloom", trail_paper_lanterns: "lantern_meadow", trail_windmill: "coral_tide",
    trail_mushroom_ring: "amber_canopy", trail_bunting: "frost_orchard", trail_crystal_post: "starfall_glade",
  };
  LK.HOME = HOME;
  /** Nijansa: „today" = vrijednost iz cosmetics.json; „strong" (prijedlog) = odstupanje × tintK (2). */
  LK.tintMode = MM.param("tintv", "strong");
  LK.tintK = MM.num("tintk", 2.0);
  const tintOf = (it) => {
    const t = it && it.look && it.look.tint;
    if (!t) return null;
    return LK.tintMode === "today" ? t : t.map((v) => +(1 + (v - 1) * LK.tintK).toFixed(3));
  };
  LK.tintOf = tintOf;

  /* ================= igrač ================= */
  const P = (LK.P = {
    coins: MM.num("coins", 4820),
    owned: new Set(["pip_blossom", "pip_sky", "meadow_sunset"]),
    equipped: { pip_skin: "pip_blossom", meadow_bg: "meadow_sunset", trail: "", journal_frame: "" },
    confirm: null, confirmAt: 0, buying: {}, filter: "all",
  });

  /* ================= vrijeme: scenarij + tweenovi ================= */
  const ACTS = [], FX = [];
  LK.at = (t, fn) => { ACTS.push({ t, fn }); ACTS.sort((a, b) => a.t - b.t); };
  LK.fx = (t0, dur, fn, end) => { FX.push({ t0, dur, fn, end }); };
  /** Radnje redom po vremenu; prije svake se tweenovi dovedu na njeno vrijeme (raspored je tačan i u PNG-u). */
  function pump(now) {
    let guard = 0;
    while (ACTS.length && ACTS[0].t <= now + 1e-6 && guard++ < 500) { const a = ACTS.shift(); runFx(a.t); a.fn(a.t); }
    runFx(now);
  }
  function runFx(now) {
    for (let i = FX.length - 1; i >= 0; i--) {
      const f = FX[i];
      const p = (now - f.t0) / f.dur;
      if (p < 0) continue;
      if (p >= 1) { f.fn(1); FX.splice(i, 1); f.end && f.end(); } else f.fn(p);
    }
  }
  /* ================= male pomoćne ================= */
  const el = MM.el;
  const icon = (short, cls = "lk-ic") => MM.icon(short, cls);
  const slotIconUrl = (slot) => {
    const res = slotDef(slot).icon;
    const txt = MM.svgText(res) || D.icons[res];
    return txt ? MM.svgUrl(txt) : "";
  };
  /** Tap na puštanje; pomak > TAP_SLOP 12 px igre = skrol (drag_scroll.gd:7). Zvuk svira radnja (u `fn`);
   *  opt.down(at) = zvuk dugmeta na pritisak (dugme van skrol liste, npr. × = ui_back kao CloseButton). */
  function onTap(node, fn, opt = {}) {
    let sx = 0, sy = 0, pid = null, moved = false;
    node.addEventListener("pointerdown", (e) => { if (opt.stop) e.stopPropagation(); sx = e.clientX; sy = e.clientY; pid = e.pointerId; moved = false; node.classList.add("is-press"); if (opt.down) opt.down(MM.now()); });
    node.addEventListener("pointermove", (e) => { if (pid === e.pointerId && Math.hypot(e.clientX - sx, e.clientY - sy) > 12 * GPX) { moved = true; node.classList.remove("is-press"); } });
    node.addEventListener("pointerup", (e) => {
      if (pid !== e.pointerId) return;
      node.classList.remove("is-press"); pid = null;
      if (opt.stop) e.stopPropagation();
      if (!moved) fn(e, MM.now());
    });
    node.addEventListener("pointercancel", () => { pid = null; node.classList.remove("is-press"); });
    node.addEventListener("pointerleave", () => node.classList.remove("is-press"));
  }
  LK.onTap = onTap;
  const coinImg = () => icon("ui/chrome/icon_coin", "lk-coin");

  /* ================= stanje kartice / dugmeta ================= */
  function stateOf(it) {
    if (P.buying[it.id] != null) return "buying";
    if (P.owned.has(it.id)) return P.equipped[it.slot] === it.id ? "wearing" : "owned";
    if (P.confirm === it.id) return "confirm";
    return P.coins >= priceOf(it) ? "buy" : "short";
  }
  LK.stateOf = stateOf;

  function makeBtn(it, size = "m", getS = () => stateOf(it)) {
    const b = el("button", "lk-btn lk-btn-" + size);
    const face = el("span", "lk-btn-face", b);
    const ring = el("span", "lk-btn-ring", b);
    b.bar = el("i", "lk-btn-bar", b);   // traka potvrde (vidi se samo u confirm)
    b.render = () => {
      const s = getS();
      b.dataset.s = s;
      face.innerHTML = "";
      const price = MM.fmt(priceOf(it));
      if (s === "buy" || s === "short") { face.appendChild(coinImg()); el("b", "", face, price); }
      else if (s === "confirm") { face.appendChild(icon("ui/chrome/check_confirm", "lk-coin")); el("b", "", face, size === "l" ? "Buy · " + price : price); }
      else if (s === "buying") { el("b", "", face, "✓ Yours"); }
      else if (s === "owned") { el("b", "", face, "Wear"); }
      else if (s === "wearing") { el("b", "", face, "✓ Wearing"); }
      b.setAttribute("aria-label", s === "buy" ? `Buy for ${price} coins` : s);
    };
    b.ring = ring;
    b.render();
    return b;
  }

  /* ================= akcije (kupovina) ================= */
  const listeners = new Set();
  const refresh = () => listeners.forEach((fn) => fn());
  LK.refresh = refresh;

  /** Tap na dugme (kartica ili sheet) — tok shop_buy_button.gd + shop_screen.gd, igra je uzor:
   *   buy     → ui_tap · potvrda + traka 3 s · pop (bez drugog tapa → nazad na cijenu, pop)
   *   confirm → coins_spend (+ vibracija 25 ms) · broj odmah pada · „−N" ispod čipa · „✓ Yours" + prsten · pop
   *             → poslije T_BUYING 0,6 s „Wear" (bez popa) · izlog skoči (show_bought)
   *   short   → ui_denied · drhtaj · oblačić „Need N more coins" 1,6 s · coin čip pulsira
   *   owned   → wear (zvuk) · toast · izlog skoči
   *  `btn` = dugme koje je tapnuto (pop, traka, prsten, drhtaj, oblačić idu na njega). */
  function press(it, btn, at = MM.now()) {
    const s = stateOf(it);
    if (s === "buy") {
      sfx("ui_tap", at);
      P.confirm = it.id; P.confirmAt = at;
      const my = at;
      LK.at(at + T.confirm.sec, (t) => { if (P.confirm === it.id && P.confirmAt === my) { P.confirm = null; refresh(); pop(btn, t); } });
      refresh();
      pop(btn, at);
      confirmBar(btn, at);
    } else if (s === "confirm") {
      sfx("coins_spend", at);                     // shop_screen.gd:550 (+ Sfx.haptic(25) na telefonu)
      P.confirm = null;
      P.coins -= priceOf(it);
      P.owned.add(it.id);
      P.buying[it.id] = at;
      LK.ph.coinChip.setValue(P.coins);           // potrošnja: broj odmah pada, čip se ne animira
      // „−N" ispod vidljivog čipa: u pop-upu je to čip sheeta (onaj u zaglavlju je iza zastora)
      const host = S.open && S.coinChip ? Object.assign(Object.create(LK.ph), { coinChip: S.coinChip }) : LK.ph;
      MM.ui.spendPop(host, MM.fmt(priceOf(it)), { at });
      ring(btn, at);
      LK.at(at + T.buying.sec, () => { delete P.buying[it.id]; refresh(); });
      refresh();
      pop(btn, at);
      LK.onBought && LK.onBought(it, at);
    } else if (s === "short") {
      sfx("ui_denied", at);                       // shop_buy_button.gd:169
      shake(btn, at);
      needBubble(btn, priceOf(it) - P.coins, at);
      pulseCoins(at);                             // meta_hub pulse_coin_chip (shop_screen.gd:579); u pop-upu čip sheeta
    } else if (s === "owned") {
      wear(it, at);
    }
  }
  LK.press = press;

  /** Wear (shop_screen.gd:567 _on_premium_wear): zvuk wear · toast · izlog skoči. Take off = izbor
   *  „Default" u Ormaru (wardrobe_sheet.gd:255): isti zvuk i skok. */
  function wear(it, at = MM.now()) {
    sfx("wear", at);
    P.equipped[it.slot] = it.id;
    refresh();
    toast(slotDef(it.slot).toast.replace("{title}", it.title), at);
    LK.onWear && LK.onWear(it, at);
  }
  function takeOff(it, at = MM.now()) {
    sfx("wear", at);
    P.equipped[it.slot] = "";
    refresh();
    toast(slotDef(it.slot).toast.replace("{title}", slotDef(it.slot).default_title), at);
    LK.onWear && LK.onWear(null, at);
  }
  LK.wear = wear; LK.takeOff = takeOff;

  /** Pop promjene stanja (shop_buy_button.gd:195 _pop): 1 → 1,06 → 1, BACK OUT 0,088 + 0,132 s.
   *  RM: UiMotion.peak → 1, pa pop nema. */
  function pop(btn, at) {
    if (!btn) return;
    const pk = M.peak(T.pop.peak);
    if (pk === 1) return;
    const tr = M.trans(T.pop.trans), set = (v) => (btn.style.scale = v.toFixed(4));
    if (btn._pop) btn._pop.kill();
    btn._pop = tw(at).prop(null, set, 1, pk, T.pop.up, tr, "OUT").prop(null, set, pk, 1, T.pop.down, tr, "OUT");
  }
  /** Traka potvrde (ui_coin_price.gd:137): zlatna, 1 → 0 linear za T_CONFIRM_TIMEOUT 3 s. Otkazni tajmer
   *  drugog tapa (igra ga ima) — nije odbrojavanje ponude (Pillar 2). Ista i u RM. */
  function confirmBar(btn, at) {
    if (!btn || !btn.bar) return;
    const bar = btn.bar;
    if (btn._bar) btn._bar.kill();
    btn._bar = tw(at).prop(null, (v) => (bar.style.scale = `${v.toFixed(4)} 1`), 1, 0, T.confirm.sec);
  }
  /** Prsten kupovine (shop_buy_button.gd:93, ui_coin_price.gd:160): krug r = visina × 0,3 → 1,6, rub 12 px
   *  igre #FFF5D1, alpha 1 − k, CUBIC OUT 0,42 s. RM: UiMotion.fx() = false → bez prstena (pravilo kita;
   *  igra ga danas crta i u RM — vidi shop-looks.md § Pokret). */
  function ring(btn, at) {
    if (!btn || !btn.ring || !M.fx()) return;
    const r = btn.ring, h = btn.offsetHeight || 48;
    if (btn._ring) btn._ring.kill();
    btn._ring = tw(at).prop(null, (k) => {
      const d = 2 * h * (T.ring.from + (T.ring.to - T.ring.from) * k);
      r.style.width = r.style.height = d.toFixed(1) + "px";
      r.style.opacity = k >= 1 ? "0" : (1 - k).toFixed(3);
    }, 0, 1, T.ring.sec, T.ring.trans, T.ring.ease);
  }
  /** Drhtaj „nema dovoljno" (shop_buy_button.gd:147): x −12 · 12 · −8 · 8 · 0 px igre, 5 × 0,064 s linear.
   *  RM: UiMotion.fx() = false → bez drhtaja (zvuk, oblačić i čip ostaju). */
  function shake(btn, at) {
    if (!btn || !M.fx()) return;
    if (btn._shake) btn._shake.kill();
    const t = tw(at), set = (v) => (btn.style.translate = Math.abs(v) < 0.005 ? "" : `${v.toFixed(2)}px 0`);
    let x = 0;
    T.shake.xs.forEach((v) => { t.prop(null, set, x, v * GPX, T.shake.step); x = v * GPX; });
    btn._shake = t;
  }
  /** Oblačić „Need N more coins" (need_coins_bubble.gd, shop_screen.gd _show_need): iznad dugmeta, desni rub
   *  uz desni rub dugmeta (najmanje 24 px igre od ruba ekrana), rep na sredini dugmeta. Skala 0,9 → 1
   *  BACK OUT T_IN 0,15 s od repa, stoji LIFE 1,6 s pa nestaje (bez pretapanja). Jedan oblačić u isto vrijeme.
   *  RM: from_scale 1, BACK → CUBIC. */
  function needBubble(btn, n, at) {
    if (!btn) return;
    if (LK._need) { LK._need.remove(); LK._need = null; }
    const ph = LK.ph, pr = ph.phone.getBoundingClientRect(), sc = pr.width / ph.phone.offsetWidth;
    const r = btn.getBoundingClientRect();
    const b = el("div", "lk-need", ph.layer, `Need ${MM.fmt(n)} more coins`);
    const W = ph.phone.offsetWidth, w = b.offsetWidth, m = 24 * GPX;
    const right = (r.right - pr.left) / sc, cx = (r.left + r.width / 2 - pr.left) / sc;
    const x = Math.max(m, Math.min(W - m - w, right - w));
    const tail = Math.max(12, Math.min(w - 12, cx - x));
    b.style.left = x.toFixed(1) + "px";
    b.style.top = ((r.top - pr.top) / sc - 6 * GPX - 6).toFixed(1) + "px";   // GAP 6 px igre + rep (6 px) iznad lica
    b.style.setProperty("--tail", tail.toFixed(1) + "px");
    b.style.transformOrigin = `${tail.toFixed(1)}px calc(100% + 6px)`;
    LK._need = b;
    const set = (v) => (b.style.scale = v.toFixed(4));
    set(M.from_scale(T.need.from));
    tw(at).prop(null, set, M.from_scale(T.need.from), 1, T.need.in, M.trans("BACK"), "OUT")
      .interval(T.need.life - T.need.in)
      .callback(() => { b.remove(); if (LK._need === b) LK._need = null; });
  }
  /** Toast Shopa (shop_screen.gd:984 _Toast → PopupToast pilula s mint ✓): kit ui.toast({shop: true}) — tih
   *  (zvuk nosi wear), samo alpha 0,2 / 1,6 / 0,25 s, isto i u RM. Igra ima jedan čvor: nova poruka odmah
   *  zamijeni staru i kreće od alpha 0 (show_text, shop_screen.gd:989). */
  function toast(text, at) {
    if (LK._toast) LK._toast.remove();
    const t = (LK._toast = MM.ui.toast(LK.ph, text, { shop: true, at }));
    const d = el("span", "lk-tdisc");
    d.appendChild(icon("ui/chrome/check_ink", "lk-tdisc-ic"));
    t.prepend(d);   // metvica s kvačicom (PopupToast „check")
    if (S.open && S.stage) {
      // sheet otvoren: toast pri dnu bine (ne preko dugmeta i opisa); kit ga stavlja iznad donje navigacije
      const r = S.stage.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect(), sc = pr.width / LK.ph.phone.offsetWidth;
      t.style.bottom = ((pr.bottom - r.bottom) / sc + 16).toFixed(1) + "px";
    }
  }
  LK.toast = toast;
  LK.needBubble = needBubble;
  /** Coin čip pulsira kad fali coina (meta_hub_controller.gd:870, T.chipPulse): 1 → 1,06 BACK OUT 0,12, → 1 0,18;
   *  prsten 6 px igre #FFD56B 0,3 s. U pop-upu pulsira čip sheeta (zaglavlje je iza zastora) — kao Seasons pulseCoins. */
  function pulseCoins(at) {
    if (!(S.open && S.coinChip)) { if (LK.ph.coinChip) LK.ph.coinChip.pulse({ at }); return; }
    const Q = T.chipPulse, c = S.coinChip, pk = M.peak(Q.peak);
    tw(at).prop(c, "scale", 1, pk, Q.up, M.trans("BACK"), "OUT").prop(c, "scale", pk, 1, Q.down);
    const ring = el("i", "mm-chip-ring", c);
    tw(at).prop(ring, "opacity", 1, 0, Q.ring).callback(() => { if (!MM.frozen) ring.remove(); });
  }
  LK.confirmBar = confirmBar;

  /* ================= kartica ================= */
  /* Izlog kartice: 2 kolone → kartica 185.5, prozor 171 × 150 (CSS px). */
  const WIN_W = 161, WIN_H = 145; // unutrašnjost prozora (bez obruba 2.5)
  /** Pip na bini kartice (stages.js): stopala na FEET, veličina kao u ui-art (rig ×1.8). Poza je jedan
   *  kadar: nacrta se jednom i ne kuca svaki frejm (§ 9: jedan animiran Pip po ekranu — onaj u pop-upu). */
  function pipOnStage(box, key, loop, g) {
    const size = MM.Stage.PIP_BOX * g.k;
    // tih kao poza u Shop listi (ui_pip.gd:745: zvuk svira samo „živ" Pip)
    const pip = new MM.Pip({ parent: box, size, skin: key, view: "three_q", loop, sfx: false });
    pip.el.style.position = "absolute";
    pip.el.style.zIndex = "2";
    pip.el.style.left = (g.ox + MM.Stage.FEET.x * g.k - size / 2).toFixed(1) + "px";
    pip.el.style.top = (g.oy + MM.Stage.FEET.y * g.k - size * (240 / 256)).toFixed(1) + "px";
    pip.tick(MM.now());
    if (pip._unsub) { pip._unsub(); pip._unsub = null; }
    return pip;
  }
  /** show_bought() → preview.hop() (item_preview.gd:101): Pip u izlogu odigra `stage_hop` i vrati se u pozu.
   *  Kuca samo dok skok traje (mirna poza se ne crta svaki kadar). */
  function hopStill(pip, at) {
    if (!pip || !pip.anims.stage_hop) return;
    pip.play("stage_hop", { at });
    const end = at + pip.anims.stage_hop.length;
    if (pip._hopUn) pip._hopUn();
    const un = (pip._hopUn = MM.onFrame((now) => {
      if (now < at) return;
      pip.tick(now);
      if (now >= end && !MM.frozen) { un(); pip._hopUn = null; }
    }));
  }
  const wornSkin = () => skinKey(itemById(P.equipped.pip_skin) || { id: "classic" });
  function windowArt(it, win) {
    const sd = slotDef(it.slot);
    if (sd.preview === "companion") {
      const key = skinKey(it);
      const box = el("div", "lk-scene", win);
      const g = MM.Stage.mount(box, key, WIN_W, WIN_H, { zoom: 1.15 });
      win.pip = pipOnStage(box, key, `pose_${key}`, g);
    } else if (sd.preview === "meadow" || sd.preview === "trail") {
      // izlog (v2): mali „snimak runa" — pejzaž domaće sezone oko kadra, u kadru staza te sezone
      const tr = sd.preview === "trail";
      const clip = new MM.RunClip({
        parent: win, width: WIN_W, height: WIN_H, small: true, live: false,
        tv: { l: 22, t: 24, r: 22, b: 30, bw: 3, rad: 11 },
        run: tr
          ? { season: HOME[it.id] || "country_bloom", decor: it.look.decor, cam: { w: 360, x: 720 }, laneMap: [2, 2, 2],
              coins: true, obstacles: false, ambient: false, label: false, skin: wornSkin(), decorGap: 2000 }
          : { season: HOME[it.id] || "country_bloom", tint: tintOf(it), cam: { w: 380, follow: 0.6 },
              coins: true, obstacles: true, ambient: false, label: false, skin: wornSkin() },
      });
      clip.el.classList.add("lk-runthumb");
      const r = clip.run;
      LK.thumbs.push(() => clip.drawStatic(tr ? 2600 - r.pipY + r.H * 0.88 : 1700));
    }
  }

  function makeCard(it, getS = () => stateOf(it)) {
    const card = el("div", "lk-card");
    card.dataset.id = it.id;
    card.dataset.slot = it.slot;
    const win = el("div", "lk-win", card);
    el("div", "lk-win-frame", win);
    windowArt(it, win);
    const tags = el("div", "lk-tags", win);
    const badge = el("div", "lk-worn", win);
    badge.appendChild(icon("ui/chrome/check_ink", "lk-worn-ic"));
    el("div", "lk-sill", card);
    // show_bought(): skin → Pip skoči; nijansa i ukras se u igri ne pomjeraju (hop crta samo lik)
    card.hop = (at) => hopStill(win.pip, at);
    el("div", "lk-name", card, it.title);
    el("div", "lk-desc", card, it.description);
    const btn = makeBtn(it, "m", getS);
    card.appendChild(btn);
    onTap(btn, (e, at) => press(it, btn, at), { stop: true });
    onTap(card, (e, at) => LK.openSheet(it.id, at));
    card.render = () => {
      const s = getS();
      card.dataset.s = s;
      card.classList.toggle("is-yours", s === "owned" || s === "wearing" || s === "buying");
      tags.innerHTML = "";
      if (it.source === "iap") { const t = el("span", "lk-tag lk-tag-special", tags); t.appendChild(icon("ui/chrome/icon_special", "lk-tag-ic")); el("span", "", t, "Special"); }
      if (isNew(it)) el("span", "lk-tag lk-tag-new", tags, "NEW");
      badge.style.display = s === "wearing" ? "" : "none";
      btn.render();
      const hidden = (P.filter === "notyours" && P.owned.has(it.id) && P.buying[it.id] == null) || (P.filter === "yours" && !P.owned.has(it.id));
      card.style.display = hidden ? "none" : "";
    };
    card.btn = btn;
    listeners.add(card.render);
    card.render();
    return card;
  }
  LK.makeCard = makeCard;

  /* ================= ekran ================= */
  /* ---------- Tabovi Shopa (shop_tab_bar.gd, shop_screen.gd:339) ----------
     Bijeli slotovi i jedan breskvin palac koji klizi T_TAB 0,2 s CUBIC OUT. Tap: ui_tab na dodir, i na aktivnom
     tabu (ShopTabButton.tap_sfx, hub_pressable.gd:119); labela se skupi na 0,97 dok je prst na njoj
     (shop_tab_bar.gd:146). Sadržaj: kit MM.anim.tabSwitch (staro alpha → 0, novo alpha 0 → 1 i x ±48 px igre,
     CUBIC OUT 0,2 s; RM bez pomaka). Potvrda kupovine se gasi (_cancel_confirm, shop_screen.gd:346). Tri taba:
     dok je IAP ugašen, igra nema Support (ui_shop_v2.gd:145). Seasons i Boosters su svoji mockupi: napomena. */
  const TABS = [["seasons", "Seasons"], ["looks", "Looks"], ["boosters", "Boosters"]];
  const TB = { id: "looks", pages: {}, bar: null, row: null, tw: null, pos: 1 };
  const tabIdx = (id) => TABS.findIndex((x) => x[0] === id);
  function setThumb(v) { TB.pos = v; TB.bar.style.setProperty("--pos", v.toFixed(4)); }
  function awning(page) {
    const a = el("div", "lk-awning", page);
    const bar = (TB.bar = el("div", "lk-tabbar", a));
    const slots = el("div", "lk-tabs", bar);
    TABS.forEach(() => el("span", "lk-tab", slots));
    el("i", "lk-thumb", bar);
    TB.row = el("div", "lk-tabs lk-tabrow", bar);
    TABS.forEach(([id, label]) => {
      const b = el("button", "lk-tablbl" + (id === TB.id ? " is-on" : ""), TB.row, label);
      b.dataset.tab = id;
      if (id === "looks" && ITEMS.some(isNew)) el("span", "lk-dot", b);
      // ui_tab na pritisak (dugme van skrol liste), radnja na puštanje — kao × sheeta (onTap down)
      onTap(b, (e, at) => tabTap(id, at, true), { down: (t) => sfx("ui_tab", t) });
    });
    setThumb(tabIdx(TB.id));
    return a;
  }
  function buildTabPages(page) {
    TB.pages.looks = SCROLLER;
    ["seasons", "boosters"].forEach((id) => {
      const p = el("div", "lk-tabpage", page);
      el("div", "lk-tabnote", p, `<span class="i">i</span><span>The ${TABS[tabIdx(id)][1]} tab is in its own mockup (mock-shop-${id}).</span>`);
      TB.pages[id] = p;
    });
  }
  // „inherit": stranica prati Shop; CSS je inače drži skrivenom ("" bi vratio CSS hidden)
  const showPage = (p, on) => (p.style.visibility = on ? "inherit" : "hidden");
  /** Tap na tab. `pre` = ui_tab je već svirao na pritisak (živi dodir); scenarij (video) zove bez toga. */
  function tabTap(id, at = MM.now(), pre = false) {
    if (!pre) sfx("ui_tab", at);
    if (id === TB.id) return;
    const old = TB.id, dir = tabIdx(id) > tabIdx(old) ? 1 : -1;
    TB.id = id;
    TB.row.querySelectorAll("button").forEach((b) => b.classList.toggle("is-on", b.dataset.tab === id));
    if (TB.tw) TB.tw.kill();
    TB.tw = tw(at).prop(null, setThumb, TB.pos, tabIdx(id), T.tab.sec, T.tab.trans, T.tab.ease);
    const pIn = TB.pages[id], pOut = TB.pages[old];
    Object.keys(TB.pages).forEach((k) => { if (k !== id && k !== old) showPage(TB.pages[k], false); });
    showPage(pIn, true);
    MM.anim.tabSwitch(pOut, pIn, dir, { at });
    LK.at(at + T.tab.sec, () => { if (TB.id !== old) showPage(pOut, false); });
    if (MENU) { MENU.remove(); MENU = null; }        // filter meni pripada listi Looks
    if (P.confirm) { P.confirm = null; refresh(); }   // _cancel_confirm (shop_screen.gd:346)
  }
  LK.tabTap = tabTap;

  function rail(scroller) {
    const r = el("div", "lk-rail", scroller);
    const pills = el("div", "lk-pills", r);
    r.pills = {};
    SLOTS.forEach((sd) => {
      const p = el("button", "lk-pill", pills);
      const im = el("img", "lk-pill-ic", p); im.src = slotIconUrl(sd.id); im.alt = "";
      el("span", "", p, SEC[sd.id].pill);
      if (itemsIn(sd.id).some(isNew)) el("span", "lk-dot", p);
      onTap(p, (e, at) => { sfx("ui_tap", at); scrollToSlot(sd.id, at); });
      r.pills[sd.id] = p;
    });
    const f = el("button", "lk-filter", r);
    f.innerHTML = `<svg viewBox="0 0 24 24" width="22" height="22"><path d="M3 5h18l-7 8v6l-4 2v-8z" fill="#FFF8F0" stroke="#2D3436" stroke-width="2" stroke-linejoin="round"/></svg>`;
    f.setAttribute("aria-label", "Filter");
    onTap(f, (e, at) => toggleFilter(at));
    r.filterBtn = f;
    return r;
  }

  function sectionHead(sec, sd) {
    const h = el("div", "lk-sec-head", sec);
    const m = el("div", "lk-medal", h);
    m.style.background = SEC[sd.id].color;
    const im = el("img", "", m); im.src = slotIconUrl(sd.id); im.alt = "";
    const t = el("div", "lk-sec-t", h);
    el("div", "lk-sec-title", t, SEC[sd.id].title);
    el("div", "lk-sec-sub", t, SEC[sd.id].sub);
    const prog = el("div", "lk-prog", h);
    h.render = () => {
      const all = itemsIn(sd.id), mine = all.filter((i) => P.owned.has(i.id)).length;
      prog.textContent = mine === all.length ? "All yours" : `${mine} / ${all.length}`;
      prog.classList.toggle("is-all", mine === all.length);
    };
    if (sd.id !== "journal_frame") { listeners.add(h.render); h.render(); } else prog.textContent = "Soon";
    return h;
  }

  function spotlight(scroller) {
    const news = ITEMS.filter(isNew);
    if (!news.length) return;
    const slot = news[0].slot;
    const s = el("button", "lk-spot", scroller);
    const art = el("div", "lk-spot-art", s);
    ["windmill", "paper_lanterns", "bunting"].forEach((d, i) => {
      const tr = D.trail.decor[d];
      const g = el("div", "lk-spot-decor", art);
      g.style.left = [6, 44, 82][i] + "px";
      g.style.width = "54px"; g.style.height = (54 * tr.size[1] / tr.size[0]) + "px";
      [tr.base, tr.part].filter(Boolean).forEach((f) => { const im = el("img", "", g); im.src = MM.svgUrl(D.trail_svg[f]); MM.preload(im.src); });
    });
    const t = el("div", "lk-spot-t", s);
    el("div", "lk-spot-cap", t, "New in the meadow");
    el("div", "lk-spot-title", t, SEC[slot].title);
    el("div", "lk-spot-sub", t, `${news.length} new looks beside the run lane`);
    el("span", "lk-spot-go", t, "Take a look ›");
    onTap(s, (e, at) => { sfx("ui_tap", at); scrollToSlot(slot, at); });
  }

  function albumReserved(sec) {
    const g = el("div", "lk-grid", sec);
    itemsIn("journal_frame").forEach((it) => {
      const c = el("div", "lk-card lk-ghost", g);
      const gw = el("div", "lk-win lk-win-ghost", c);
      const gi = el("div", "", gw); const im = el("img", "", gi); im.src = slotIconUrl("journal_frame"); im.alt = "";
      el("span", "", gi, "Later");
      el("div", "lk-name", c, it.title);
      el("div", "lk-desc", c, "Comes after the Journal");
    });
    const n = el("div", "lk-note", sec, "<b>Mockup:</b> Album okviri (Golden Album, Pressed Petals, Night Sky) mijenjaju izgled Journala — dizajn tek poslije Journal mockupa. Mjesto u listi je rezervisano.");
    void n;
  }

  let SCROLLER = null, RAIL = null;
  function buildList(ph) {
    const page = ph.page;
    page.classList.add("lk-page");
    awning(page);
    const sc = el("div", "lk-scroll", page);
    SCROLLER = sc;
    buildTabPages(page);
    RAIL = rail(sc);
    spotlight(sc);
    LK.sections = {};
    SLOTS.forEach((sd) => {
      const sec = el("section", "lk-sec", sc);
      sec.id = "sec-" + sd.id;
      LK.sections[sd.id] = sec;
      sec.head = sectionHead(sec, sd);
      if (sd.id === "journal_frame") { albumReserved(sec); return; }
      const g = el("div", "lk-grid", sec);
      itemsIn(sd.id).forEach((it) => g.appendChild(makeCard(it)));
      const empty = el("div", "lk-empty", sec, "Nothing here yet");
      listeners.add(() => { empty.style.display = [...g.children].some((c) => c.style.display !== "none") ? "none" : ""; });
    });
    const end = el("div", "lk-end", sc);
    const w = el("button", "lk-wardrobe", end);
    w.appendChild(icon("ui/wardrobe/icon_wardrobe", "lk-ic"));
    el("span", "", w, "Wardrobe");
    el("div", "lk-end-line", end, "New looks arrive with updates.");
    sc.addEventListener("scroll", spy);
    refresh();
    spy();
  }

  function spy() {
    if (!SCROLLER) return;
    const top = SCROLLER.getBoundingClientRect().top + RAIL.offsetHeight;
    const lim = top + SCROLLER.clientHeight * 0.3;
    let act = SLOTS[0].id;
    for (const sd of SLOTS) if (LK.sections[sd.id].getBoundingClientRect().top <= lim) act = sd.id;
    if (SCROLLER.scrollTop + SCROLLER.clientHeight >= SCROLLER.scrollHeight - 4) act = SLOTS[SLOTS.length - 1].id;
    for (const id in RAIL.pills) RAIL.pills[id].classList.toggle("is-on", id === act);
    RAIL.classList.toggle("is-stuck", SCROLLER.scrollTop > 4);
  }
  LK.spy = spy;

  /** Skok na sekciju kao shop_screen.gd _scroll_to_slot: skrol odmah (igra ga ne animira), pa naslov
   *  sekcije zasvijetli SLOT_FLASH_SEC 1,2 s (head.flash — boja se upali i ugasi odmah). Isto u RM. */
  function scrollToSlot(slot, at = MM.now()) {
    const sec = LK.sections[slot];
    SCROLLER.scrollTop = Math.min(SCROLLER.scrollHeight - SCROLLER.clientHeight, sec.offsetTop - RAIL.offsetHeight - 4);
    spy();
    const h = sec.head;
    h.classList.add("is-flash");
    h._flashUntil = at + SLOT_FLASH;
    LK.at(at + SLOT_FLASH, (t) => { if (t >= h._flashUntil - 1e-6) h.classList.remove("is-flash"); });
  }
  LK.scrollToSlot = scrollToSlot;
  LK.scrollTo = (y) => { SCROLLER.scrollTop = y; spy(); };
  LK.scrollToCard = (id, off = 0) => { const c = SCROLLER.querySelector(`.lk-card[data-id="${id}"]`); SCROLLER.scrollTop = c.offsetTop - RAIL.offsetHeight - 8 + off; spy(); };

  /* ---------- filter ---------- */
  let MENU = null;
  /** Filter (nema ga u igri): mali meni se pojavi i nestane odmah, bez animacije; tap = ui_tap. */
  function toggleFilter(at = MM.now()) {
    sfx("ui_tap", at);
    if (MENU) { MENU.remove(); MENU = null; return; }
    const r = RAIL.filterBtn.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect();
    const sc = pr.width / LK.ph.phone.offsetWidth;
    MENU = el("div", "lk-menu", LK.ph.layer);
    MENU.style.top = ((r.bottom - pr.top) / sc + 6) + "px";
    MENU.style.right = ((pr.right - r.right) / sc) + "px";
    el("div", "lk-menu-cap", MENU, "Show");
    [["all", "All looks"], ["notyours", "Not yours yet"], ["yours", "Yours"]].forEach(([k, t]) => {
      const o = el("button", "lk-opt" + (P.filter === k ? " is-on" : ""), MENU);
      el("span", "lk-radio", o);
      el("span", "", o, t);
      onTap(o, (e, at2) => { sfx("ui_tap", at2); setFilter(k); MENU.remove(); MENU = null; });
    });
  }
  function setFilter(k) {
    P.filter = k;
    RAIL.filterBtn.classList.toggle("is-on", k !== "all");
    refresh();
    spy();
  }
  LK.toggleFilter = toggleFilter; LK.setFilter = setFilter;

  /* ================= SHEET (pop-up) ================= */
  const S = (LK.S = { open: false });

  function buildSheet(ph) {
    const veil = el("div", "lk-veil", ph.layer);
    const sh = el("div", "lk-sheet", ph.layer);
    const top = el("div", "lk-sh-top", sh);
    const chip = (S.coinChip = el("div", "lk-sh-coins", top));
    chip.appendChild(coinImg());
    S.coinText = el("b", "", chip, MM.fmt(P.coins));
    el("div", "lk-handle", top);
    const x = el("button", "lk-close", top);
    x.innerHTML = `<svg viewBox="0 0 24 24" width="20" height="20"><path d="M6 6l12 12M18 6L6 18" stroke="#2D3436" stroke-width="3" stroke-linecap="round"/></svg>`;
    x.setAttribute("aria-label", "Close");
    onTap(x, (e, at) => closeSheet(at), { down: (t) => sfx("ui_back", t) });   // CloseButton: ui_back na pritisak
    onTap(veil, (e, at) => closeSheet(at));
    S.stageWrap = el("div", "lk-stage-wrap", sh);
    S.stage = el("div", "lk-stage", S.stageWrap);
    S.over = el("div", "lk-stage-over", S.stageWrap);
    // tap na stazu: ukras = poskoči; inače Pip prelazi traku prema tapu
    S.stage.addEventListener("pointerup", (e) => {
      if (!S.run) return;
      const at = MM.now();
      const r = S.stage.getBoundingClientRect(), sc = r.width / S.stage.offsetWidth;
      const off = S.clip ? S.clip.runOffset() : { x: 0, y: 0 };
      const cx = (e.clientX - r.left) / sc - 2.5 - off.x, cy = (e.clientY - r.top) / sc - 2.5 - off.y;
      if (S.run.o.decor && S.run.hitDecor(cx, cy)) { LK.tapDecor(at); return; }
      LK.steer(cx < (S.run.pipCx || 0) ? -1 : 1, at);
    });
    S.ctrl = el("div", "lk-ctrl", sh);
    S.info = el("div", "lk-info", sh);
    const head = el("div", "lk-sh-head", S.info);
    S.name = el("div", "lk-sh-name", head);
    S.prev = el("button", "lk-arrow lk-prev", head, "‹");
    S.next = el("button", "lk-arrow lk-next", head, "›");
    S.prev.setAttribute("aria-label", "Previous look");
    S.next.setAttribute("aria-label", "Next look");
    onTap(S.prev, (e, at) => step(-1, at), { stop: true });
    onTap(S.next, (e, at) => step(1, at), { stop: true });
    S.infoBody = el("div", "lk-info-body", S.info);
    S.buyRow = el("div", "lk-buyrow", sh);
    S.veil = veil; S.sh = sh;
    listeners.add(() => { if (S.coinText) S.coinText.textContent = MM.fmt(P.coins); });
  }

  /** Strelice ‹ › (nema ih u igri). Skin: zvuk nosi samo proba (`wear`), kao izbor u Ormaru (wardrobe_pressable.gd:14
   *  ItemCard gasi ui_tap); odluka vlasnika O6, krug 6. › iz snimka runa vraća na binu (fillSheet: mode "stage"), pa i
   *  tamo svira proba. Livada i staza nemaju probu → ui_swipe. Bina ulazi kao sadržaj Shop taba (T_TAB 0,2 s, vidi fillSheet). */
  function step(dir, at = MM.now()) {
    if (slotDef(itemById(S.id).slot).preview !== "companion") sfx("ui_swipe", at);   // skin: zvuk nosi proba (wear)
    const list = itemsIn(itemById(S.id).slot).filter((i) => i.source !== "none");
    const i = list.findIndex((x) => x.id === S.id);
    const n = list[(i + dir + list.length) % list.length];
    fillSheet(n.id, at, dir);
  }
  /** Igrač mijenja traku u snimku runa: zvuk lane samo kad se traka stvarno promijeni (run_controller.gd:227,
   *  visina 1,06 desno / 0,94 lijevo). Sama staza (demo petlja) je tiha. */
  LK.steer = (dir, at = MM.now()) => {
    if (!S.run) return;
    if (S.run.steer(dir, at)) sfx("lane", at, { pitch: dir > 0 ? 1.06 : 0.94 });
  };
  /** Tap na ukras (Trail): ui_tap + skok ukrasa kao lik na pozornici (runlane.js tapDecor). */
  LK.tapDecor = (at = MM.now()) => {
    if (!S.run) return;
    sfx("ui_tap", at);
    S.run.tapDecor(at);
    const h = S.taphint;   // hint izlazi kao CoachBubble (alpha 0,14 s)
    if (h && !h._gone) { h._gone = true; tw(at).prop(null, (v) => (h.style.opacity = v.toFixed(3)), 1, 0, T.coach.out); }
  };

  const setSheetY = (v) => (S.sh.style.translate = v < 0.05 ? "" : `0 ${v.toFixed(2)}px`);
  const setVeil = (v) => (S.veil.style.opacity = v.toFixed(3));
  /** Otvaranje kao Ormar (wardrobe_sheet.gd:124 → SheetSlide): ui_open · sheet odozdo CUBIC OUT T_OPEN 0,32 s,
   *  zastor linear T_OPEN × 0,62. RM: UiMotion.dur (× 0,55) — sheet i dalje klizi, kao u igri. */
  function openSheet(id, at = MM.now(), opt = {}) {
    if (!S.sh) buildSheet(LK.ph);
    S.open = true;
    S.sh.style.display = ""; S.veil.style.display = "";
    if (S.slide) { S.slide.kill(); S.slide = null; }
    S.opening = !opt.instant;
    if (opt.instant) { setSheetY(0); setVeil(1); }
    else {
      sfx("ui_open", at);
      const h = S.sh.offsetHeight || 700;
      setSheetY(h); setVeil(0);
      S.slide = MM.tween({ at, parallel: true })
        .prop(null, setVeil, 0, 1, M.dur(T.sheet.in * 0.62))
        .prop(null, setSheetY, h, 0, M.dur(T.sheet.in), "CUBIC", "OUT");
    }
    fillSheet(id, at, 0, opt);
    S.opening = false;
  }
  LK.openSheet = openSheet;
  LK.step = (dir, at) => step(dir, at);

  /** Zatvaranje kao Ormar (wardrobe_sheet.gd:140–152): ui_close · sheet dolje CUBIC IN T_CLOSE 0,28 s, zastor
   *  linear 0,28 s; RM: UiMotion.dur (kit sheetOut; Ormar bez dur je stavka za igru, pz.md § 3). `how` = "x" → prije toga ui_back (dugme ×). */
  function closeSheet(at = MM.now(), how = "") {
    if (!S.open) return;
    S.open = false;
    if (how === "x") sfx("ui_back", at);   // u živom radu ui_back svira već na pritisak (onTap down)
    sfx("ui_close", at);
    if (S.slide) S.slide.kill();
    const h = S.sh.offsetHeight || 700;
    S.slide = MM.tween({ at, parallel: true })
      .prop(null, setVeil, 1, 0, M.dur(T.sheet.out))
      .prop(null, setSheetY, 0, h, M.dur(T.sheet.out), "CUBIC", "IN");
    LK.at(at + M.dur(T.sheet.out), () => { if (S.open) return; S.sh.style.display = "none"; S.veil.style.display = "none"; teardownStage(); });
  }
  LK.closeSheet = closeSheet;

  function teardownStage() {
    if (S.pipStage) { S.pipStage.destroy(); S.pipStage = null; }
    if (S.clip) { S.clip.destroy(); S.clip = null; S.run = null; }
    if (S.run) { S.run.destroy(); S.run = null; }
    if (S.unsub) { S.unsub(); S.unsub = null; }
    if (S.sync) { listeners.delete(S.sync); S.sync = null; }
    S.stage.innerHTML = "";
    S.over.innerHTML = "";
    S.stageWrap.classList.remove("is-compare");
  }

  function fillSheet(id, at, dir = 0, opt = {}) {
    const it = itemById(id);
    S.id = id;
    const sd = slotDef(it.slot);
    teardownStage();
    S.sh.dataset.kind = sd.preview;
    const prevMode = S.mode;
    S.mode = opt.mode || "stage";
    S.cmpOn = false;
    // nova stavka / prikaz ulazi kao sadržaj Shop taba (shop_screen.gd:340 T_TAB): alpha 0 → 1 i x ±48 px igre
    // → 0, CUBIC OUT 0,2 s (RM: bez pomaka, samo alpha — kit MM.anim.tabSwitch)
    if (dir) MM.anim.tabSwitch(null, S.stage, dir, { at });
    /* ---- oznake preko bine ---- */
    const tags = el("div", "lk-tags", S.over);
    if (it.source === "iap") { const t = el("span", "lk-tag lk-tag-special", tags); t.appendChild(icon("ui/chrome/icon_special", "lk-tag-ic")); el("span", "", t, "Special"); }
    if (isNew(it)) el("span", "lk-tag lk-tag-new", tags, "NEW");
    if (sd.preview === "meadow") {
      const tn = el("div", "lk-tintname", S.over);
      const sw = el("span", "lk-swatch", tn);
      sw.style.background = MM.tintCss("#C3DDA8", tintOf(it));
      el("span", "lk-tn-on", tn, it.title);
      el("span", "lk-tn-off", tn, "Season colors");
      const cmp = el("button", "lk-compare", S.over, `<svg viewBox="0 0 24 24" width="22" height="22"><circle cx="12" cy="12" r="9" fill="#FFF8F0" stroke="#2D3436" stroke-width="2.5"/><path d="M12 3a9 9 0 0 1 0 18z" fill="#FFB88C" stroke="#2D3436" stroke-width="2.5"/></svg><span>Hold to compare</span>`);
      // drži = boje bez nijanse (nijansa „isključena": ui_toggle_off), pusti = nijansa nazad (ui_toggle_on) — kao
      // prekidač u Settingsu; promjena je odmah, dugme pritisnuto kao svako dugme igre (lice 4 px igre dolje)
      const set = (on, t = MM.now()) => {
        if (!S.run || on === S.cmpOn) return;
        S.cmpOn = on;
        sfx(on ? "ui_toggle_off" : "ui_toggle_on", t);
        S.run.setCompare(on); cmp.classList.toggle("is-hold", on); S.stageWrap.classList.toggle("is-compare", on);
      };
      cmp.addEventListener("pointerdown", (e) => { e.stopPropagation(); set(true); });
      ["pointerup", "pointerleave", "pointercancel"].forEach((ev) => cmp.addEventListener(ev, (e) => { e.stopPropagation(); set(false); }));
      S.compare = set;
    } else S.compare = null;
    if (sd.preview === "trail") S.taphint = el("div", "lk-taphint", S.over, "Tap the decor!");
    else S.taphint = null;
    /* ---- kontrole ispod bine ---- */
    S.ctrl.innerHTML = "";
    const row = el("div", "lk-ctrl-row", S.ctrl);
    S.sdots = null;
    if (sd.preview === "companion") {
      // segment kao tabovi Shopa (shop_tab_bar.gd): ui_tab, palac klizi T_TAB 0,2 s CUBIC OUT
      const seg = el("div", "lk-seg", row);
      const thumb = el("i", "lk-seg-thumb", seg);
      const btns = {};
      [["stage", "Stage"], ["run", "In a run"]].forEach(([k, t]) => {
        const b = (btns[k] = el("button", "lk-seg-b" + (S.mode === k ? " is-on" : ""), seg, t));
        onTap(b, (e, at2) => {
          sfx("ui_tab", at2);
          if (S.mode === k) return;
          fillSheet(id, at2, k === "run" ? 1 : -1, { mode: k, entrance: false });
        });
      });
      const place = (b) => ({ x: b.offsetLeft, w: b.offsetWidth });
      const to = place(btns[S.mode]);
      thumb.style.left = to.x + "px"; thumb.style.width = to.w + "px";
      if (dir && prevMode && btns[prevMode] && prevMode !== S.mode) {
        const from = place(btns[prevMode]);
        const set = (v) => { thumb.style.translate = `${v.toFixed(2)}px 0`; thumb.style.width = (to.w + (from.w - to.w) * (v / (from.x - to.x || 1))).toFixed(2) + "px"; };
        set(from.x - to.x);
        tw(at).prop(null, set, from.x - to.x, 0, T.tab.sec, T.tab.trans, T.tab.ease);
      }
    } else {
      const sdots = el("div", "lk-sdots", row);
      S.sdots = MM.LOOKS_SEASONS().map((sid) => {
        const sea = D.seasons.find((x) => x.id === sid);
        const d = el("button", "lk-sdot", sdots);
        d.style.setProperty("--c", sea.run.ground);
        d.setAttribute("aria-label", sea.name);
        onTap(d, (e, at2) => { sfx("ui_tap", at2); if (S.run) S.run.setSeason(sid); });
        return [sid, d];
      });
    }
    if (S.run) S.unsub = MM.onFrame(() => {
      if (!S.run || !S.sdots) return;
      S.sdots.forEach(([sid, d]) => d.classList.toggle("is-on", sid === S.run.curSeason));
    });
    /* ---- opis ---- */
    S.infoBody.innerHTML = "";
    const list = itemsIn(it.slot);
    S.name.innerHTML = "";
    el("div", "", S.name, it.title);
    const dots = el("div", "lk-pdots", S.name);
    list.forEach((x) => el("span", "lk-pdot" + (x.id === id ? " is-on" : ""), dots));
    el("div", "lk-sh-desc", S.infoBody, it.description + (sd.preview === "trail" ? " Shows beside the run lane." : ""));
    const chips = el("div", "lk-shows", S.infoBody);
    el("span", "lk-shows-cap", chips, "Shows in");
    showsIn(it).forEach((x) => el("span", "lk-chip", chips, x));
    el("div", "lk-only", S.infoBody, `<svg viewBox="0 0 16 16" width="15" height="15"><path d="M8 14C3 12 2 7 4 3c4 0 9 2 9 7 0 2-2 4-5 4z" fill="#A8E6CF" stroke="#2D3436" stroke-width="1.5"/></svg> Looks only — no effect on play`);
    /* ---- dugme ---- */
    S.buyRow.innerHTML = "";
    const btn = makeBtn(it, "l");
    S.buyRow.appendChild(btn);
    S.btn = btn;
    onTap(btn, (e, at2) => press(it, btn, at2));
    const off = el("button", "lk-takeoff", S.buyRow, "Take off");
    onTap(off, (e, at2) => takeOff(it, at2));
    S.off = off;
    S.sync = () => { if (S.id !== id) return; btn.render(); off.style.display = stateOf(it) === "wearing" ? "" : "none"; };
    listeners.add(S.sync);
    S.sync();
    /* ---- bina: mjeri se tek kad je sve ostalo na mjestu (visina = ostatak sheeta) ---- */
    const w = S.stage.clientWidth || 376, h = S.stage.clientHeight || 380;
    /* ---- bina ---- */
    if (sd.preview === "companion" && S.mode === "stage") {
      // proba izgleda počinje kad sheet stane (T_OPEN kroz UiMotion), a kod ‹ › odmah
      const tryAt = at + (S.opening ? M.dur(T.sheet.in) : 0);
      S.pipStage = new PipStage({ parent: S.stage, skin: skinKey(it), w, h, at, tryAt, entrance: opt.entrance !== false });
    } else {
      const meadow = sd.preview === "meadow", tr = sd.preview === "trail";
      const eqTint = P.equipped.meadow_bg ? tintOf(itemById(P.equipped.meadow_bg)) : null;
      const eqDecor = P.equipped.trail ? itemById(P.equipped.trail).look.decor : "";
      // „snimak runa" (v2): kadar kao ekran kamere, oko njega pejzaž sezone u kojoj je Pip
      const tall = h > 440;
      S.clip = new MM.RunClip({
        parent: S.stage, width: w, height: h,
        tv: tall ? { l: 44, t: 40, r: 44, b: 78, bw: 5, rad: 22 } : { l: 44, t: 26, r: 44, b: 66, bw: 5, rad: 20 },
        run: {
          cycle: true, season: opt.season || HOME[it.id] || "country_bloom",
          tint: meadow ? tintOf(it) : tr ? null : eqTint,
          decor: tr ? it.look.decor : eqDecor,
          skin: sd.preview === "companion" ? skinKey(it) : wornSkin(),
          decorGap: tr ? "screen" : 3400, decorAt: tr ? 2.4 : null, seasonLen: opt.seasonLen || 3.2,
          // kamera prati Pipa istim tweenom kao traka (LANE_TWEEN 0,12 QUAD OUT); bez swisha (igra ga nema)
          cam: tr ? { w: 620, x: 460 } : { w: 500, follow: 0.6 }, laneMap: tr ? [1, 2, 2] : null,
        },
      });
      S.run = S.clip.run;
      S.run.t0 = at;
    }
  }

  /** show_bought() → preview.hop() (shop_screen.gd:552, :567): poslije kupovine i Wear izlog skoči. U pop-upu
   *  skače Pip na bini (Ormar: izbor = stage_hop, wardrobe_sheet.gd:258); kartica iza zastora se ne animira
   *  (ne vidi se). Prasak čestica igra nema → nema ga. */
  LK.onBought = (it, at) => {
    if (S.open) { if (S.id === it.id && S.pipStage) S.pipStage.hop(at); return; }
    for (const c of document.querySelectorAll(`.lk-card[data-id="${it.id}"]`)) c.hop && c.hop(at);
  };
  LK.onWear = (it, at) => {
    if (S.open) { if (S.pipStage && (!it || it.id === S.id)) S.pipStage.hop(at); return; }
    if (it) for (const c of document.querySelectorAll(`.lk-card[data-id="${it.id}"]`)) c.hop && c.hop(at);
  };

  /* ================= Pip bina u sheetu ================= */
  /* Hod do tapa na tlu — kao Pip na polju sezone (season_field.gd _walk_to / _pip_visit): PIP_VISIT_SPEED 280
   * (jedinica bine ≈ px igre), trajanje 0,35–2,8 s, meko kretanje i kočenje (WALK_RAMP 0,15), bočni pogled,
   * petlja `hop`; RM: petlja `idle` — Pip klizi bez odskoka (season_field_pip.gd:76), ali hod ostaje jer je to
   * radnja igrača. Bliže od PIP_SNIFF_NEAR 72 → ne hoda. Na cilju mahne (`greet`): vlasnik je tražio „hoda, maše". */
  const WALK = { speed: 280, min: 0.35, max: 2.8, ramp: 0.15, near: 72 };
  /** season_field.gd _walk_ease: brzina raste po (1 − cos) u prvih i zadnjih WALK_RAMP, sredina stalna. */
  function walkEase(t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    if (t > 0.5) return 1 - walkEase(1 - t);
    const r = WALK.ramp, v = 1 / (1 - r);
    return t < r ? v * (t - (r / Math.PI) * Math.sin((Math.PI * t) / r)) * 0.5 : v * (r * 0.5 + (t - r));
  }
  LK.walkEase = walkEase;

  class PipStage {
    constructor(o) {
      this.o = o;
      const box = (this.box = el("div", "lk-scene lk-scene-big", o.parent));
      const g = (this.g = MM.Stage.mount(box, o.skin, o.w, o.h, { inline: true }));
      this.k = g.k; this.ox = g.ox; this.oy = g.oy;
      this.anim = new MM.StageAnim(g);
      // perf: animira se samo dio bine koji može ući u kutiju (bokovi bine su odrezani na visokom ekranu)
      const br = box.getBoundingClientRect(), bsc = br.width / (box.offsetWidth || 1) || 1;
      if (br.width > 0) this.anim.cull((it, r, [mx, my]) => !(it.kind === "fall" ? r.right + mx * bsc < br.left || r.left - mx * bsc > br.right
        : r.right + mx * bsc < br.left || r.left - mx * bsc > br.right || r.bottom + my * bsc < br.top || r.top - my * bsc > br.bottom));
      // budžet (vizuelni-jezik § 9): najviše AMBIENT_MAX živih dijelova na ekranu (najviše ima Pip Sky: 22)
      if (this.anim.items.length > LK.AMBIENT_MAX) this.anim.items = this.anim.items.slice(0, LK.AMBIENT_MAX);
      this.size = MM.Stage.PIP_BOX * this.k;
      // „živ" Pip: zvuk iz događaja animacije (sfx:land → pip_land …), kao ui_pip.gd:745
      this.pip = new MM.Pip({ parent: box, size: this.size, skin: o.skin, view: "three_q", loop: "stage_idle" });
      this.pip.el.style.position = "absolute";
      this.pip.el.style.zIndex = "2";
      // perf: Pip u svom kompozitnom sloju, hod = translate (bina iza i ispred se ne crta ponovo svaki kadar)
      this.pip.el.style.willChange = "transform";
      this.pip.el.style.left = (this.ox - this.size / 2).toFixed(1) + "px";
      this.pip.el.style.top = (this.oy + MM.Stage.FEET.y * this.k - this.size * (240 / 256)).toFixed(1) + "px";
      this.x = MM.Stage.FEET.x;
      this.walk = null;
      this.tapped = false;
      // perf: slojevi bine sa živim dijelovima u svom sloju; mirni slojevi se iscrtaju jednom
      for (const n in g.layers) if (this.anim.items.some((it) => g.layers[n].contains(it.w))) g.layers[n].style.willChange = "transform";
      this.t0 = o.at;
      const tryAt = o.tryAt != null ? o.tryAt : o.at;
      if (o.entrance) {
        // proba izgleda: Pip „obuče" izgled (`apply`, kao season_field_pip.gd:108 play_apply) uz `wear` punom
        // jačinom — Ormar za isti korak (izgled na Pipu na bini prije oblačenja) svira wear (wardrobe_sheet.gd:245–258
        // pick; redesign-sfx 7a2a80a: look_try = wear, bez novog zvuka i bez −6 dB)
        this.pip.play("apply", { at: tryAt });
        LK.at(tryAt, (t) => { if (!this.dead) sfx("wear", t); });
      }
      // „Tap Pip!" kao CoachBubble igre (ui_popups.gd:280 tween_coach_in): skala 0,85 → 1 BACK OUT + alpha,
      // UiMotion.dur(0,18) od repa; izlazi na prvi tap (alpha 0,14 s). Bez petlje — jednom se pojavi.
      this.hint = el("div", "lk-hint", box, "Tap Pip!");
      this.hint.style.left = this.ox.toFixed(1) + "px";
      this.hint.style.top = (this.oy + (MM.Stage.FEET.y - 570) * this.k).toFixed(1) + "px";
      this.hint.style.translate = `calc(-50% + ${(this.x * this.k).toFixed(1)}px) 0px`;
      this.hint.style.opacity = "0";
      this.hintAt = o.entrance && this.pip.anims.apply ? tryAt + this.pip.anims.apply.length : o.at;
      const C = T.coach, setS = (v) => (this.hint.style.scale = v.toFixed(4)), setA = (v) => (this.hint.style.opacity = v.toFixed(3));
      setS(M.from_scale(C.from));
      this._hintIn = MM.tween({ at: this.hintAt, parallel: true })
        .prop(null, setS, M.from_scale(C.from), 1, M.dur(C.in), M.trans("BACK"), "OUT")
        .prop(null, setA, 0, 1, M.dur(C.in));
      onTap(box, (e, at) => this.onTap(e, at));
      this._unsub = MM.onFrame((now) => this.tick(now));
    }
    toLocal(e) {
      const r = this.box.getBoundingClientRect(), sc = r.width / this.box.offsetWidth;
      return [((e.clientX - r.left) / sc - this.ox) / this.k, ((e.clientY - r.top) / sc - this.oy) / this.k];
    }
    onTap(e, at) {
      const [x, y] = this.toLocal(e);
      const px = this.curX(at);
      // jedinice bine (960 × 1080): Pip ~410 visok, tlo ispod y 700
      if (Math.abs(x - px) < 150 && y > MM.Stage.FEET.y - 470 && y < MM.Stage.FEET.y + 40) this.tapPip(at);
      else if (y > 700) this.walkTo(x, at);
      else this.tapPip(at);
    }
    /** Prvi tap sakrije hint (CoachBubble pop_out: alpha → 0 za 0,14 s; igra tu ne zove UiMotion). */
    hideHint(at) {
      if (this.tapped) return;
      this.tapped = true;
      if (this._hintIn) this._hintIn.kill();
      const a0 = Math.max(0, Math.min(1, (at - this.hintAt) / M.dur(T.coach.in)));
      this.hint.style.opacity = a0.toFixed(3);
      if (a0 > 0) tw(at).prop(null, (v) => (this.hint.style.opacity = v.toFixed(3)), a0, 0, T.coach.out);
    }
    /** Tap na Pipa — kao izlog skina u Shopu (item_preview.gd:263 play_then_pose): potpis skina `sig_<skin>`,
     *  pa nazad u mirovanje bine (bina je živa kao u Ormaru). Hod se prekine (Pip stane). Tiho kao u igri:
     *  sig_* nema sfx događaj (pitanje vlasniku: dodati zvuk?). */
    tapPip(at = MM.now()) {
      this.hideHint(at);
      if (this.walk) this.stopWalk(at, false);
      const id = `sig_${this.o.skin}`;
      this.pip.play(this.pip.anims[id] ? id : "stage_hop", { at });
    }
    walkTo(x, at = MM.now()) {
      this.hideHint(at);
      const tx = Math.max(MM.Stage.FEET.x0, Math.min(MM.Stage.FEET.x1, x));
      const from = this.curX(at);
      if (Math.abs(tx - from) < WALK.near) {   // već je tu: samo mahne
        if (this.walk) this.stopWalk(at, false);
        this.pip.play("greet", { at });
        return;
      }
      const dur = Math.max(WALK.min, Math.min(WALK.max, Math.abs(tx - from) / WALK.speed));
      this.walk = { from, to: tx, t0: at, dur };
      this.pip.setView("side");
      this.pip.setLoop(MM.reduceMotion ? "idle" : "hop");
      this.pip.inner.style.transform = tx < from ? "scaleX(-1)" : "";
      const w = this.walk;
      LK.at(at + dur, (t) => { if (this.walk === w && !this.dead) this.stopWalk(t, true); });
    }
    stopWalk(at, arrived) {
      this.x = this.curX(at);
      this.walk = null;
      this.pip.inner.style.transform = "";
      this.pip.setView("three_q");
      this.pip.setLoop("stage_idle");
      if (arrived) this.pip.play("greet", { at });
    }
    curX(now) {
      const w = this.walk;
      if (!w) return this.x;
      return w.from + (w.to - w.from) * walkEase((now - w.t0) / Math.max(0.01, w.dur));
    }
    /** show_bought() / izbor u Ormaru → preview.hop(): `stage_hop` (1 → 1,12 → 1, 0,28 s). */
    hop(at = MM.now()) {
      if (this.walk) this.stopWalk(at, false);
      this.pip.play("stage_hop", { at });
    }
    tick(now) {
      // perf: samo translate (bez left/top → bez layouta), i samo kad se promijeni
      const v = `${(this.curX(now) * this.k).toFixed(1)}px 0px`;
      if (v !== this._pipT) { this._pipT = v; this.pip.el.style.translate = v; }
    }
    destroy() { this.dead = true; this._unsub(); if (this._hintIn) this._hintIn.kill(); this.anim.destroy(); this.pip.destroy(); this.box.remove(); }
  }
  LK.PipStage = PipStage;

  /* ================= oznaka dodira (video) ================= */
  LK.tapMark = (x, y, at) => {
    const m = el("div", "lk-finger", LK.ph.layer);
    m.style.left = x + "px"; m.style.top = y + "px";
    LK.fx(at - 0.18, 0.62, (p) => {
      const down = p < 0.3 ? p / 0.3 : 1;
      m.style.opacity = (p < 0.7 ? 0.85 * down : 0.85 * (1 - (p - 0.7) / 0.3)).toFixed(3);
      m.style.scale = (1.25 - 0.25 * down + (p > 0.3 ? (p - 0.3) * 0.6 : 0)).toFixed(3);
    }, () => m.remove());
  };
  /** Tap u scenariju: oznaka prsta + radnja. Koordinate u CSS px telefona. */
  LK.tapAt = (t, x, y, fn) => { LK.at(t, (tt) => { LK.tapMark(x, y, tt); fn(tt); }); };
  /** Sredina elementa u koordinatama telefona. */
  LK.center = (node) => {
    const r = node.getBoundingClientRect(), pr = LK.ph.phone.getBoundingClientRect(), sc = pr.width / LK.ph.phone.offsetWidth;
    return [(r.left + r.width / 2 - pr.left) / sc, (r.top + r.height / 2 - pr.top) / sc];
  };

  /* ================= montaža ================= */
  LK.thumbs = [];
  LK.mount = (opts = {}) => {
    const ph = MM.phone.mount(Object.assign({ tab: "shop", coins: P.coins }, opts));
    LK.ph = ph;
    MM.onFrame((now) => pump(now));
    if (opts.board) return ph;
    buildList(ph);
    buildSheet(ph);
    S.sh.style.display = "none"; S.veil.style.display = "none";
    return ph;
  };
  LK.afterReady = () => { LK.thumbs.forEach((f) => f()); };
  LK.pump = pump;
  LK.itemById = itemById; LK.itemsIn = itemsIn; LK.skinKey = skinKey; LK.priceOf = priceOf; LK.SLOTS = SLOTS;
  LK.slotDef = slotDef; LK.SEC = SEC; LK.isNew = isNew;
})();
