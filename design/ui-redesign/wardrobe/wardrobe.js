/* Merge Meadow · Garderoba (Wardrobe) redizajn · wardrobe.js
 *
 * Dvije varijante, isti podaci igre (cosmetics.json preko ../shop-looks/gen/looks_data.js):
 *   A „Sve tvoje odjednom" (preporuka): meni kategorija (pilule kao Shop Looks, U2) · velika bina s onim što se
 *     nosi · ispod mreža SAMO tvojih izgleda (3 kolone) · tap = obuci odmah · kartica „More in the Shop".
 *     Trail: red po ukrasu s prekidačem On/Off, broj uključenih na bini, u zaglavlju i na pilulici.
 *   B „Probna kabina": ista pilula i bina, ali bina je preko većine ekrana: ‹ › listaju tvoje izglede,
 *     traka sličica ispod, dugme Wear (proba prije oblačenja). Trail: sličice s kvačicom (tap = uključi/isključi).
 * Nema Mochija (izlazi iz igre). Nema zaključanih stavki u Garderobi: nekupljeno se samo broji („N more")
 * i vodi u Shop Looks na istu kategoriju.
 * Vrijeme: sve po MM.now (kit), pa ?t= daje tačan kadar za PNG.
 */
(function () {
  "use strict";
  const MM = window.MM;
  const D = window.MM_LOOKS;
  const CAT = D.catalog;
  const el = MM.el;
  const WD = (window.WD = {});
  const sfx = (id, at) => (window.Sfx && id ? window.Sfx.play(id, { at }) : false);

  /* ================= podaci ================= */
  /** Aktivna sezona igrača: polje iza zastora i staza u Meadow/Trail bini. */
  const SEASON = MM.param("season", "country_bloom");
  const SLOTS = CAT.slots.slice().sort((a, b) => a.order - b.order);   // Pip · Meadow · Album · Trail (cosmetics.json)
  const slotDef = (id) => CAT.slots.find((s) => s.id === id);
  const itemById = (id) => CAT.items.find((i) => i.id === id);
  /** Ukrasi koji izlaze iz Shopa (scope b1a4519): ko ih je kupio, zadržava ih (Pillar 2). */
  const RETIRED = new Set(["trail_mushroom_ring"]);
  const TXT = {
    pip_skin: { pill: "Pip", head: "Your Pip looks", sub: "One at a time · Home, Arena, Runs, Camp", shop: "Pip looks" },
    meadow_bg: { pill: "Meadow", head: "Your meadow tints", sub: "One at a time · colors the run lanes", shop: "meadow tints" },
    journal_frame: { pill: "Album", head: "Your album frames", sub: "One at a time · frames your Bloom Album", shop: "album frames" },
    trail: { pill: "Trail", head: "Your trail decor", sub: "Turn on as many as you like", shop: "trail decor" },
  };
  const DEF = { pip_skin: "Classic Pip", meadow_bg: "Season colors", journal_frame: "Plain Album", trail: "No decor" };
  const titleOf = (slot, id) => (id ? itemById(id).title : (slotDef(slot).default_title || DEF[slot]));
  const skinKey = (id) => MM.Rig.resolveSkin(id || "classic");
  /** Nijansa kao u U2 (cosmetics.json na claude/u2-looks-finish: odstupanje × 2). */
  const tintOf = (id) => {
    const it = id && itemById(id);
    const t = it && it.look && it.look.tint;
    return t ? t.map((v) => +(1 + (v - 1) * 2).toFixed(3)) : null;
  };
  const FRAME = { journal_gold: "gold", journal_pressed: "pressed", journal_night: "night" };
  const frameKey = (id) => FRAME[id] || "base";
  const decorKey = (id) => itemById(id).look.decor;
  const LEAF = `<svg viewBox="0 0 16 16" width="14" height="14"><path d="M8 14C3 12 2 7 4 3c4 0 9 2 9 7 0 2-2 4-5 4z" fill="#A8E6CF" stroke="#2D3436" stroke-width="1.5"/></svg>`;
  const CHECK = `<svg viewBox="0 0 16 16" width="14" height="14"><path d="M3.5 8.5l3 3 6-7" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
  const slotIconUrl = (slot) => { const r = slotDef(slot).icon; const t = MM.svgText(r) || D.icons[r]; return t ? MM.svgUrl(t) : ""; };
  const checkUrl = () => MM.iconUrl("ui/chrome/check_ink");
  const shopIconUrl = () => MM.iconUrl("res://assets/ui/wardrobe/icon_shop_ink.svg");

  /* ---------- ukrasi staze: slike za canvas (čeka ih MM.ready) i za <img> ---------- */
  const DECOR_IMG = {};
  const decorUrl = (path) => MM.svgUrl(D.trail_svg[path]);
  Object.keys(D.trail.decor).forEach((key) => {
    const tr = D.trail.decor[key];
    [tr.base, tr.part].filter(Boolean).forEach((p) => {
      MM.wait(MM.preload(decorUrl(p)).then((im) => { DECOR_IMG[p] = im; }));
    });
  });
  /** <img> ukrasa (osnova + pokretni dio, ista kutija) u roditelju. */
  function decorImgs(parent, key, cls = "") {
    const tr = D.trail.decor[key];
    [tr.base, tr.part].filter(Boolean).forEach((p) => {
      const im = el("img", cls, parent);
      im.alt = "";
      im.src = decorUrl(p);
    });
  }

  /* ================= igrač ================= */
  const PRESETS = {
    // ima 4 skina (Honey upravo kupljen u Shopu → NEW u Garderobi), 2 nijanse, 2 okvira i 5 ukrasa (3 uključena)
    full: {
      owned: ["pip_blossom", "pip_sky", "pip_frost", "pip_honey", "meadow_sunset", "meadow_moon", "journal_gold", "journal_pressed",
        "trail_flower_arch", "trail_paper_lanterns", "trail_windmill", "trail_bunting", "trail_mushroom_ring"],
      worn: { pip_skin: "pip_frost", meadow_bg: "meadow_moon", journal_frame: "journal_pressed" },
      on: ["trail_flower_arch", "trail_paper_lanterns", "trail_windmill"],
      fresh: ["pip_honey"],
    },
    // novi igrač: ništa kupljeno
    empty: { owned: [], worn: {}, on: [], fresh: [] },
  };
  const P = (WD.P = { owned: new Set(), worn: {}, on: new Set(), fresh: new Set() });
  WD.setPlayer = (k) => {
    const pr = PRESETS[k] || PRESETS.full;
    P.kind = k;
    P.owned = new Set(pr.owned);
    P.worn = Object.assign({}, pr.worn);
    P.on = new Set(pr.on);
    P.fresh = new Set(pr.fresh);
  };
  /** Stavke kategorije koje igrač ima (redom kataloga; izbačene iz Shopa na kraju). */
  const ownedIn = (slot) => CAT.items.filter((i) => i.slot === slot && P.owned.has(i.id))
    .sort((a, b) => (RETIRED.has(a.id) - RETIRED.has(b.id)) || a.order - b.order).map((i) => i.id);
  /** U Shopu (kategorija): sve što se prodaje (bez izbačenih). */
  const soldIn = (slot) => CAT.items.filter((i) => i.slot === slot && !RETIRED.has(i.id));
  const moreIn = (slot) => soldIn(slot).filter((i) => !P.owned.has(i.id)).length;
  const hasFresh = (slot) => ownedIn(slot).some((id) => P.fresh.has(id));
  /** Prva kategorija (kao meni Looksa, U2): ona s NEW, inače Pip. */
  const firstCat = () => (SLOTS.find((s) => hasFresh(s.id)) || SLOTS[0]).id;

  /* ================= dodir ================= */
  const GPX = MM.motion.GPX;
  /** Tap na puštanje; pomak > 12 px igre = skrol (drag_scroll.gd:7). */
  function onTap(node, fn, opt = {}) {
    let sx = 0, sy = 0, pid = null, moved = false;
    node.addEventListener("pointerdown", (e) => { if (opt.stop) e.stopPropagation(); sx = e.clientX; sy = e.clientY; pid = e.pointerId; moved = false; node.classList.add("is-press"); });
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

  /* ================= izlozi (bina, kartica, sličica) ================= */
  const live = [];          // RunClip-ovi i Pipovi koje treba ugasiti pri ponovnoj gradnji
  const thumbs = [];        // mirni snimci runa: crtaju se kad su slike spremne (afterReady)

  /** Pip na bini svog skina (ui-art bine iz Shop Looksa). */
  function pipScene(box, id, W, H, o = {}) {
    const key = skinKey(id);
    const g = MM.Stage.mount(box, key, W, H, { zoom: o.zoom || 1 });
    const size = MM.Stage.PIP_BOX * g.k;
    const pip = new MM.Pip({ parent: box, size, skin: key, view: "three_q", loop: o.loop || `pose_${key}`, sfx: false });
    pip.el.style.position = "absolute";
    pip.el.style.zIndex = "2";
    pip.el.style.left = (g.ox + MM.Stage.FEET.x * g.k - size / 2).toFixed(1) + "px";
    pip.el.style.top = (g.oy + MM.Stage.FEET.y * g.k - size * (240 / 256)).toFixed(1) + "px";
    pip.tick(MM.now());
    if (!o.live && pip._unsub) { pip._unsub(); pip._unsub = null; }
    return pip;
  }

  /** Više ukrasa odjednom: igra ih postavlja nasumičnim redom uz stazu (isti x i skok kao jedan ukras). */
  function multiDecor(run, keys) {
    const n = keys.length;
    const order = (b) => {
      const rnd = MM.rng(7919 * (b + 101));
      const a = keys.slice();
      for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
      return a;
    };
    const pick = (i) => {
      const b = Math.floor(i / n), r = ((i % n) + n) % n;
      const a = order(b);
      if (n > 1) { const prev = order(b - 1)[n - 1]; if (a[0] === prev) [a[0], a[1]] = [a[1], a[0]]; }   // nikad dva ista zaredom
      return a[r];
    };
    run._drawDecor = function (ctx, S, now) {
      const gap = this.o.decorGap, wy0 = this.decorBase();
      const k0 = Math.floor((S - (this.H - this.pipY) - 300) / gap), k1 = Math.ceil((S + this.pipY + 300) / gap);
      const rm = MM.reduceMotion;
      for (let i = k0; i <= k1; i++) {
        const tr = D.trail.decor[pick(i)];
        const y = this.pipY - (i * gap + wy0 - S);
        const [w, h] = tr.size, [, fy] = tr.foot;
        const left = 995 - w / 2, top = y - fy;
        const base = DECOR_IMG[tr.base], part = tr.part ? DECOR_IMG[tr.part] : null;
        ctx.save();
        if (base) ctx.drawImage(base, left, top, w, h);
        if (part) {
          const [px, py] = tr.part_pivot;
          let ang = 0, alpha = 1;
          const tt = rm ? 0 : now, per = tr.period || 2;
          if (tr.anim === "spin") ang = rm ? 45 : (tt / per) * 360;
          else if (tr.anim === "sway" || tr.anim === "flutter") ang = rm ? 0 : (tr.amp || 4) * Math.sin((Math.PI * 2 * tt) / per);
          else if (tr.anim === "glint") { const gg = ((tt % per) + per) % per; alpha = rm ? 0 : gg < tr.glint_sec ? Math.sin((Math.PI * gg) / tr.glint_sec) : 0; }
          ctx.globalAlpha = alpha;
          ctx.translate(left + px, top + py);
          ctx.rotate((ang * Math.PI) / 180);
          ctx.translate(-(left + px), -(top + py));
          if (alpha > 0.01) ctx.drawImage(part, left, top, w, h);
        }
        ctx.restore();
      }
    };
  }

  /** Snimak runa (staza odozgo usred pejzaža sezone) — Meadow (nijansa) i Trail (ukrasi). */
  function runScene(box, W, H, o) {
    const small = !!o.small;
    const tr = o.decors && o.decors.length;
    const clip = new MM.RunClip({
      parent: box, width: W, height: H, small, live: !small,
      tv: o.tv || (small ? { l: 12, t: 14, r: 12, b: 16, bw: 3, rad: 9 } : { l: 40, t: 30, r: 40, b: 64, bw: 5, rad: 20 }),
      run: {
        season: o.season || SEASON, tint: o.tint || null, decor: tr ? o.decors[0] : "", skin: skinKey(P.worn.pip_skin),
        coins: true, obstacles: !o.trail, ambient: !small, label: false,
        cam: o.trail ? { w: 600, x: 480 } : (small ? { w: 380, follow: 0.6 } : { w: 500, follow: 0.6 }),
        laneMap: o.trail ? [1, 2, 2] : null, decorGap: 1400,
      },
    });
    const run = clip.run;
    if (o.trail) run.o.decorGap = Math.round(run.H * (small ? 0.9 : 0.46));   // 2–3 ukrasa u kadru
    if (tr) multiDecor(run, o.decors);
    if (!small) { run.t0 = MM.now() - 2.2; live.push(clip); }
    else thumbs.push(() => clip.drawStatic(o.trail ? 2600 - run.pipY + run.H * 0.88 : 1700));
    return clip;
  }

  /** Stranica Albuma (Journal) s okvirom: papir, traka okvira, uglovi, pločica s trakom, cvijeće. */
  const BOOK_ART = "../journal/art/journal/";
  function albumPage(parent, id, o = {}) {
    const fk = frameKey(id);
    const book = el("div", "wd-book", parent);
    book.dataset.frame = fk;
    book.style.setProperty("--jf-grain", `url("${BOOK_ART}paper/grain_${fk}_tile.svg")`);
    el("div", "wd-book-frame", book);
    if (fk !== "base") ["tl", "tr", "bl", "br"].forEach((c) => {
      const im = el("img", "wd-orn " + c, book);
      im.alt = "";
      im.src = `${BOOK_ART}book/corner_${fk}.svg`;
    });
    const inn = el("div", "wd-book-in", book);
    const head = el("div", "wd-book-head", inn);
    const pl = el("div", "wd-book-plaque", head);
    el("i", "", pl);
    el("span", "", pl, "Bloom Album");
    el("span", "wd-book-n", head, "14 / 40");
    const grid = el("div", "wd-book-grid", inn);
    const roster = (MM.Flower.list(o.season || SEASON) || []).slice(0, 5);
    const cells = o.cells || 9;
    for (let i = 0; i < cells; i++) {
      const c = el("div", "wd-book-cell" + (i < roster.length + 2 && i < 7 ? "" : " is-empty"), grid);
      const f = roster[i % Math.max(1, roster.length)];
      if (f && !c.classList.contains("is-empty")) {
        const im = el("img", "", c);
        im.alt = "";
        im.src = MM.Flower.url(f.id, 1 + (i % 3));
      }
    }
    return book;
  }
  function albumScene(box, id) {
    el("div", "wd-desk", box);
    const W = box.clientWidth, H = box.clientHeight;
    const top = 52, bot = V.variant === "b" ? 80 : 14;
    const bh = H - top - bot, bw = Math.min(W - 44, bh * 0.86);
    const book = albumPage(box, id);
    Object.assign(book.style, { left: ((W - bw) / 2).toFixed(1) + "px", top: top + "px", width: bw.toFixed(1) + "px", height: bh.toFixed(1) + "px" });
  }
  function albumMini(box, id) {
    const m = el("div", "wd-mini", box);
    albumPage(m, id, { cells: 6 });
  }

  /** Izlog jedne stavke (kartica A, sličica B). */
  function itemArt(box, slot, id, W, H) {
    if (slot === "pip_skin") pipScene(el("div", "lk-scene", box), id, W, H, { zoom: 1.6 });
    else if (slot === "meadow_bg") {
      runScene(el("div", "lk-scene", box), W, H, { small: true, tint: tintOf(id),
        tv: W < 90 ? { l: 7, t: 7, r: 7, b: 9, bw: 2.5, rad: 7 } : null });
      el("span", "lk-swatch wd-sw", box).style.background = MM.tintCss("#C3DDA8", tintOf(id));
    }
    else if (slot === "journal_frame") albumMini(box, id);
  }

  /* ================= ekran ================= */
  const V = (WD.V = { variant: "a", cat: "pip_skin", sel: null });

  WD.mount = (variant, cat) => {
    V.variant = variant;
    const ph = MM.phone.mount({ tab: "home", coins: 4820, seeds: 70, flowers: 12, season: SEASON });
    V.ph = ph;
    // Home: polje sezone iza zastora (Garderoba se otvara s polja ili iz Shop Looksa)
    const home = el("div", "wd-home", ph.page);
    MM.ui.scene(home, SEASON, { particles: false });
    el("div", "wd-veil", ph.layer);
    const sh = (V.sh = el("div", "wd-sheet wd-" + variant, ph.layer));
    const top = el("div", "wd-top", sh);
    el("div", "lk-handle", top);
    const tt = el("div", "wd-title", top);
    el("b", "", tt, "Wardrobe");
    el("span", "", tt, LEAF + "Looks only — no effect on play");
    const x = el("button", "lk-close wd-close", top);
    x.innerHTML = `<svg viewBox="0 0 24 24" width="20" height="20"><path d="M6 6l12 12M18 6L6 18" stroke="#2D3436" stroke-width="3" stroke-linecap="round"/></svg>`;
    x.setAttribute("aria-label", "Close");
    onTap(x, (e, at) => sfx("ui_back", at));
    // meni kategorija
    const pills = el("div", "wd-pills", sh);
    V.pills = {};
    SLOTS.forEach((sd) => {
      const b = el("button", "lk-pill", pills);
      b.dataset.slot = sd.id;
      const ic = el("img", "lk-pill-ic", b);
      ic.alt = "";
      ic.src = slotIconUrl(sd.id);
      el("span", "", b, TXT[sd.id].pill);
      onTap(b, (e, at) => { sfx("ui_tab", at); WD.setCat(sd.id, at); });
      V.pills[sd.id] = b;
    });
    V.stageWrap = el("div", "wd-stage-wrap", sh);
    V.body = el("div", "wd-body", sh);
    V.body.style.cssText = "display:contents";
    WD.setCat(cat || firstCat());
  };

  /** Stanje pilula: aktivna, NEW tačka, broj uključenih ukrasa na Trail pilulici. */
  function syncPills() {
    SLOTS.forEach((sd) => {
      const b = V.pills[sd.id];
      b.classList.toggle("is-on", sd.id === V.cat);
      b.querySelectorAll(".wd-dot, .wd-count").forEach((n) => n.remove());
      if (sd.id === "trail" && P.on.size) el("span", "wd-count", b, String(P.on.size));
      if (hasFresh(sd.id)) el("i", "wd-dot", b);
    });
  }

  WD.setCat = (slot) => {
    V.cat = slot;
    V.sel = P.worn[slot] || "";
    render();
  };

  function clearLive() {
    while (live.length) { const c = live.pop(); try { c.destroy(); } catch (e) { /* ignore */ } }
    thumbs.length = 0;
  }

  function render() {
    clearLive();
    V.pip = null;
    syncPills();
    V.stageWrap.innerHTML = "";
    V.body.innerHTML = "";
    const sh = V.sh;
    // bina: A = 40 % sheeta, ali mreža ispod uvijek pokaže 1,5 red kartica (16:9 → niža bina); B = sve što ostane
    if (V.variant === "a") {
      const shH = sh.clientHeight, used = 66 + 56 + 10;
      V.stageWrap.style.height = Math.round(Math.max(210, Math.min(0.4 * shH, shH - used - 64 - 1.55 * 182))) + "px";
    }
    if (V.variant === "b") buildB(); else buildA();
  }

  /* ---------- bina (ista u A i B; B dobija strelice i natpis u sredini) ---------- */
  function buildStage(id, o = {}) {
    const slot = V.cat;
    const stage = el("div", "wd-stage", V.stageWrap);
    const over = el("div", "wd-over", V.stageWrap);
    const W = stage.clientWidth, H = stage.clientHeight;
    V.stage = stage; V.over = over;
    if (slot === "pip_skin") {
      V.pip = pipScene(stage, id, W, H, { zoom: V.variant === "b" || H < 300 ? 1.0 : 1.08, loop: "stage_idle", live: true });
      live.push({ destroy: () => { if (V.pip && V.pip._unsub) V.pip._unsub(); } });
    } else if (slot === "meadow_bg") {
      const clip = runScene(stage, W, H, { tint: tintOf(id) });
      V.run = clip.run;
      if (V.variant !== "b") {
        const tn = el("div", "lk-tintname", over);
        const sw = el("span", "lk-swatch", tn);
        sw.style.background = MM.tintCss("#C3DDA8", tintOf(id));
        el("span", "", tn, titleOf(slot, id));
      }
      if (id) {
        const cmp = el("button", "lk-compare" + (V.variant === "b" ? " is-top" : ""), over, `<svg viewBox="0 0 24 24" width="22" height="22"><circle cx="12" cy="12" r="9" fill="#FFF8F0" stroke="#2D3436" stroke-width="2.5"/><path d="M12 3a9 9 0 0 1 0 18z" fill="#FFB88C" stroke="#2D3436" stroke-width="2.5"/></svg><span>Hold to compare</span>`);
        const set = (on) => { sfx(on ? "ui_toggle_off" : "ui_toggle_on", MM.now()); clip.run.setCompare(on); cmp.classList.toggle("is-hold", on); };
        cmp.addEventListener("pointerdown", (e) => { e.stopPropagation(); set(true); });
        ["pointerup", "pointerleave", "pointercancel"].forEach((ev) => cmp.addEventListener(ev, () => { if (cmp.classList.contains("is-hold")) set(false); }));
      }
    } else if (slot === "journal_frame") {
      albumScene(stage, id);
    } else if (slot === "trail") {
      const keys = [...P.on].sort((a, b) => itemById(a).order - itemById(b).order).map(decorKey);
      const clip = runScene(stage, W, H, { trail: true, decors: keys });
      V.run = clip.run;
      if (keys.length) {
        const c = el("div", "wd-chip wd-chip-on", over);
        el("span", "wd-on-n", c, String(keys.length));
        el("span", "", c, "on");
        keys.forEach((k) => decorImgs(el("span", "wd-on-ic", c), k));
      } else el("div", "wd-chip wd-chip-off", over, "No decor on");
      return { stage, over };
    }
    // oznaka gore lijevo: šta je ovo (nosi se / proba) + NEW
    const worn = (P.worn[slot] || "") === (id || "");
    const chip = el("div", "wd-chip " + (worn ? "wd-chip-wear" : "wd-chip-try"), over, worn ? CHECK + "Wearing" : "Trying on");
    if (P.fresh.has(id)) { const n = el("div", "wd-chip wd-chip-new", over, "NEW"); n.style.left = chip.offsetWidth + 18 + "px"; n.style.top = "12px"; }
    if (!o.noPlaque && slot !== "meadow_bg") {
      const pl = el("div", "wd-plaque" + (slot === "journal_frame" ? " is-tr" : ""), over);
      el("span", "", pl, titleOf(slot, id));
    }
    return { stage, over };
  }

  /* ---------- A: sve tvoje odjednom ---------- */
  function buildA() {
    const slot = V.cat;
    buildStage(P.worn[slot] || "");
    const own = ownedIn(slot);
    const sold = soldIn(slot).length, more = moreIn(slot);
    const head = el("div", "wd-head", V.body);
    const ht = el("div", "wd-head-t", head);
    el("b", "", ht, TXT[slot].head);
    if (slot === "trail") {
      el("span", "", ht, own.length ? "Turn on as many as you like · runs mix them at random" : "Decor stands beside the run lane");
      el("div", "wd-n" + (P.on.size ? " is-on" : ""), head, own.length ? `${P.on.size} of ${own.length} on` : "0 on");
    } else {
      el("span", "", ht, TXT[slot].sub);
      el("div", "wd-n", head, `${own.filter((i) => !RETIRED.has(i)).length} / ${sold}`);
    }
    const scroll = el("div", "wd-scroll", V.body);
    if (slot === "trail") return buildTrailRows(scroll, own, more);
    const grid = el("div", "wd-grid", scroll);
    ["", ...own].forEach((id) => grid.appendChild(card(slot, id)));
    if (more) grid.appendChild(moreCard(slot, more, !own.length));
  }

  function card(slot, id) {
    const c = el("div", "wd-card");
    c.dataset.slot = slot;
    c.dataset.id = id || "default";
    const worn = (P.worn[slot] || "") === id;
    c.classList.toggle("is-worn", worn);
    const win = el("div", "wd-win", c);
    // izlog se crta kad kartica ima mjeru (u mreži)
    c._art = () => itemArt(win, slot, id, win.clientWidth, win.clientHeight);
    el("div", "lk-win-frame", win);
    if (P.fresh.has(id)) { const tg = el("div", "wd-tags", win); el("span", "lk-tag lk-tag-new", tg, "NEW"); }
    if (worn) { const b = el("div", "wd-badge", win); const im = el("img", "", b); im.alt = ""; im.src = checkUrl(); }
    el("div", "wd-name", c, titleOf(slot, id));
    el("div", "wd-state", c, worn ? CHECK + "Wearing" : "Wear");
    onTap(c, (e, at) => WD.wear(id, at, { toast: true }));
    pendingArt.push(c);
    return c;
  }
  const pendingArt = [];
  function flushArt() { while (pendingArt.length) { const c = pendingArt.shift(); if (c.isConnected) c._art(); } }

  /** Put u Shop (ista kategorija u Shop Looksu): broj onoga što još nemaš; prazna kategorija = široka kartica. */
  function moreCard(slot, n, wide) {
    const m = el("div", "wd-more" + (wide ? " is-wide" : ""));
    if (wide) {
      const peek = el("div", "wd-peek", m);
      soldIn(slot).slice(0, 3).forEach((it, i) => {
        const p = el("div", "", peek);
        if (slot === "pip_skin") {
          const pip = new MM.Pip({ parent: p, size: 52, skin: skinKey(it.id), view: "three_q", loop: `pose_${skinKey(it.id)}`, sfx: false });
          pip.tick(MM.now()); if (pip._unsub) { pip._unsub(); pip._unsub = null; }
          pip.el.style.cssText += ";position:absolute;left:-9px;top:0";
        } else if (slot === "trail") decorImgs(p, decorKey(it.id));
        else { p.style.cssText = `width:30px;height:46px;margin-left:${i ? -6 : 0}px;border-radius:8px;border:2px solid #2D3436;background:${slot === "meadow_bg" ? MM.tintCss("#C3DDA8", tintOf(it.id)) : ({ gold: "#E8C44A", pressed: "#F2B8C6", night: "#3B5292" })[frameKey(it.id)]}`; }
        p.querySelectorAll("img").forEach((im) => { im.style.cssText = "position:absolute;inset:0;width:100%;height:100%;object-fit:contain"; });
      });
      const t = el("div", "wd-more-t", m);
      el("b", "", t, `${n} ${TXT[slot].shop} in the Shop`);
      el("span", "", t, "Looks you get there show up here.");
      el("em", "", t, "See them ›");
    } else {
      const ic = el("div", "wd-more-ic", m);
      const im = el("img", "", ic); im.alt = ""; im.src = shopIconUrl();
      el("b", "", m, "+" + n);
      el("span", "", m, `more in<br>the Shop`);
    }
    onTap(m, (e, at) => sfx("ui_tap", at));
    return m;
  }

  /** Trail (A): red po ukrasu — slika, ime, stanje, prekidač On/Off. */
  function buildTrailRows(scroll, own, more) {
    const rows = el("div", "wd-rows", scroll);
    if (!own.length) {
      const m = moreCard("trail", more, true);
      m.style.minHeight = "120px";
      rows.appendChild(m);
      return;
    }
    own.forEach((id) => {
      const on = P.on.has(id);
      const r = el("div", "wd-row" + (on ? " is-on" : ""), rows);
      r.dataset.id = id;
      decorImgs(el("div", "wd-thumb", r), decorKey(id));
      const t = el("div", "wd-row-t", r);
      el("b", "", t, itemById(id).title);
      el("span", "", t, (on ? "On · shows in runs" : "Off") + (RETIRED.has(id) ? " · no longer sold, still yours" : ""));
      const tg = el("button", "wd-toggle" + (on ? " is-on" : ""), r);
      tg.setAttribute("aria-label", (on ? "Turn off " : "Turn on ") + itemById(id).title);
      const knob = el("i", "", tg);
      const im = el("img", "", knob); im.alt = ""; im.src = checkUrl();
      onTap(r, (e, at) => WD.toggle(id, at, { toast: true }));
    });
    if (more) {
      const m = el("div", "wd-row wd-more", rows);
      m.style.cssText = "flex-direction:row;justify-content:flex-start;min-height:62px;gap:11px;padding:6px 12px";
      const ic = el("div", "wd-more-ic", m);
      const im = el("img", "", ic); im.alt = ""; im.src = shopIconUrl();
      const t = el("div", "wd-row-t", m);
      el("b", "", t, `${more} more in the Shop`);
      el("span", "", t, "New decor arrives with the seasons");
      el("em", "", m, "See ›").style.marginLeft = "auto";
      onTap(m, (e, at) => sfx("ui_tap", at));
    }
    el("div", "wd-note", scroll, LEAF + "<span>Runs show the ones that are on, in random order beside the lane. Looks only — no effect on play.</span>");
  }

  /* ---------- B: probna kabina ---------- */
  function buildB() {
    const slot = V.cat;
    const own = ["", ...ownedIn(slot)];
    const more = moreIn(slot);
    if (slot === "trail") return buildBTrail(own.slice(1), more);
    const id = V.sel != null ? V.sel : (P.worn[slot] || "");
    buildBBody(slot, own, more, id);
    const { over } = buildStage(id, { noPlaque: true });
    // ‹ › kroz tvoje izglede (bez nekupljenih)
    const idx = own.indexOf(id);
    if (own.length > 1) {
      const l = el("button", "lk-arrow wd-arrow-l", over, "‹");
      const r = el("button", "lk-arrow wd-arrow-r", over, "›");
      onTap(l, (e, at) => WD.pick(own[(idx - 1 + own.length) % own.length], at));
      onTap(r, (e, at) => WD.pick(own[(idx + 1) % own.length], at));
    }
    const pl = el("div", "wd-plaque", over);
    el("span", "", pl, titleOf(slot, id));
    const dots = el("div", "lk-pdots", pl);
    own.forEach((x) => el("span", "lk-pdot" + (x === id ? " is-on" : ""), dots));
    if (own.length === 1 && more) el("div", "wd-msg", over, "Looks you get in the Shop show up here").style.top = "52px";
  }
  function buildBBody(slot, own, more, id) {
    // dugme: proba → Wear; ono što se nosi → ✓ Wearing
    const bar = el("div", "wd-bbar", V.body);
    const worn = (P.worn[slot] || "") === id;
    const btn = el("button", "wd-wear" + (worn ? " is-worn" : ""), bar, worn ? CHECK + " Wearing" : "Wear " + titleOf(slot, id));
    onTap(btn, (e, at) => { if (!worn) WD.wear(id, at, { toast: true }); });
    const head = el("div", "wd-bhead", V.body);
    el("b", "", head, TXT[slot].head);
    el("span", "", head, `${own.length - 1} / ${soldIn(slot).length}`);
    const strip = el("div", "wd-strip", V.body);
    own.forEach((x) => {
      const th = el("div", "wd-th" + (x === id ? " is-sel" : ""), strip);
      th._art = () => itemArt(th, slot, x, th.clientWidth, th.clientHeight);
      pendingArt.push(th);
      if ((P.worn[slot] || "") === x) { const b = el("div", "wd-badge", th); const im = el("img", "", b); im.alt = ""; im.src = checkUrl(); }
      else if (P.fresh.has(x)) el("i", "wd-dot", th);
      onTap(th, (e, at) => WD.pick(x, at));
    });
    if (more) moreThumb(strip, slot, more, own.length === 1);
  }

  function moreThumb(strip, slot, n, wide) {
    const m = el("div", "wd-th is-more", strip);
    const im = el("img", "", m); im.alt = ""; im.src = shopIconUrl();
    el("b", "", m, "+" + n);
    el("span", "", m, wide ? `${TXT[slot].shop} in the Shop ›` : "in the Shop");
    onTap(m, (e, at) => sfx("ui_tap", at));
  }

  function buildBTrail(own, more) {
    const head = el("div", "wd-bhead", V.body);
    head.style.paddingTop = "14px";
    el("b", "", head, TXT.trail.head);
    el("span", "", head, own.length ? `${P.on.size} of ${own.length} on · tap to turn on or off` : "Nothing yet");
    const strip = el("div", "wd-strip", V.body);
    own.forEach((id) => {
      const on = P.on.has(id);
      const th = el("div", "wd-th is-trail" + (on ? " is-on" : ""), strip);
      decorImgs(th, decorKey(id), "wd-dec");
      const c = el("div", "wd-check", th);
      const im = el("img", "", c); im.alt = ""; im.src = checkUrl();
      onTap(th, (e, at) => WD.toggle(id, at, { toast: true }));
    });
    if (more) moreThumb(strip, "trail", more, !own.length);
    el("div", "wd-note", V.body, LEAF + "<span>Runs show the ones that are on, in random order beside the lane.</span>");
    buildStage("");
  }

  /* ================= radnje ================= */
  function toast(text, at) {
    MM.ui.toast(V.ph, text, { at, bottom: 26 });
  }
  /** Obuci (A: tap na karticu; B: Wear). Zvuk wear, Pip na bini skoči (UiWardrobe stage_hop), toast iz cosmetics.json. */
  WD.wear = (id, at = MM.now(), o = {}) => {
    const slot = V.cat;
    if ((P.worn[slot] || "") === id) { if (V.pip && V.pip.anims.stage_hop) V.pip.play("stage_hop", { at }); return; }
    if (id) P.worn[slot] = id; else delete P.worn[slot];
    P.fresh.delete(id);
    V.sel = id;
    sfx("wear", at);
    render();
    if (V.pip && V.pip.anims.stage_hop) V.pip.play("stage_hop", { at });
    if (o.toast) toast((slotDef(slot).toast || "Wearing {title}").replace("{title}", titleOf(slot, id)), at);
    paint();
  };
  /** B: proba (bina pokaže izgled, ništa se ne snima dok ne tapneš Wear). */
  WD.pick = (id, at = MM.now()) => {
    V.sel = id;
    sfx("wear", at);   // look_try = wear (Shop Looks, faza 2)
    render();
    paint();
  };
  /** Trail: uključi / isključi ukras (prekidač kao u Settingsu: ui_toggle_on / ui_toggle_off). */
  WD.toggle = (id, at = MM.now(), o = {}) => {
    const on = !P.on.has(id);
    if (on) P.on.add(id); else P.on.delete(id);
    sfx(on ? "ui_toggle_on" : "ui_toggle_off", at);
    render();
    if (o.toast) toast(`${itemById(id).title} ${on ? "on" : "off"} · ${P.on.size} on`, at);
    paint();
  };

  function paint() { flushArt(); thumbs.forEach((f) => f()); }
  WD.afterReady = paint;
  // izlozi kartica se crtaju odmah poslije gradnje (mjere su poznate: telefon ima stalnu veličinu)
  const _setCat = WD.setCat;
  WD.setCat = (slot, at) => { _setCat(slot, at); paint(); };
})();
