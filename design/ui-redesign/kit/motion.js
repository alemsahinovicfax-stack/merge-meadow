/* =====================================================================================
   Merge Meadow · UI kit · motion.js — pokret kao u igri (Godot Tween + UiMotion).

   1) MM.ease(trans, ease)(x)  — iste jednačine kao Godot 4 (scene/animation/easing_equations.h):
      trans: LINEAR SINE QUINT QUART QUAD EXPO ELASTIC CUBIC CIRC BOUNCE BACK SPRING
      ease:  IN OUT IN_OUT OUT_IN.  create_tween() bez set_trans/set_ease = LINEAR, IN_OUT.
      BACK ima pravi prebačaj (s = 1.70158), ELASTIC/BOUNCE/SPRING kao u Godotu.
   2) MM.motion  — UiMotion (game/scripts/visual/ui_motion.gd), uključen s ?rm=1 / MM.reduceMotion:
      dur(s) = max(0.06, s × 0.55) · from_scale(s) = 1 · peak(p) = 1 · trans(BACK|ELASTIC|BOUNCE|SPRING) = CUBIC
      shake(v) = 0 · fx() = false · idle_loops() = false · count(n) = min(n, 1)
   3) MM.tween({at})  — Godot-ov Tween kao čista funkcija vremena (MM.now()): isti kadar u renderu
      (?t=, MM.seek) i uživo. Koraci su redom kao tween_property; .parallel() kao set_parallel za
      sljedeći korak; .interval(s); .callback(fn) (jednom, kad vrijeme pređe).
        MM.tween({ at: 0.4 })
          .prop(el, "scale", 0.85, 1.0, 0.22, "BACK", "OUT")
          .parallel().prop(el, "opacity", 0, 1, 0.16)
          .interval(0.1).callback(() => Sfx.play("ui_toast"));
      Svojstva: scale, sx, sy, x, y (px), rot (stepeni), opacity, ili funkcija (v) => {...}.
      Trajanja NE prolaze automatski kroz UiMotion — kao u igri, pozovi MM.motion.dur() gdje i igra.
   4) MM.motion.T  — tokeni trajanja/krivulja iz igre (s fajl:linija), vidi motion.css i
      docs/04-experience/ui-redesign/pokret-i-zvuk.md. Pikseli su px IGRE; u kitu × MM.motion.GPX.
   5) MM.anim  — gotovi pokreti igre: pop, shake, bump, claim, grow, modalIn/Out, sheetIn/Out,
      toast, tabSwitch, page, rewardChips, spend, scatter (ScatterBurst + reward_tick), countDur/Value.
   ===================================================================================== */
(() => {
  const MM = window.MM;
  const PI = Math.PI;

  /* ---------------- Godot easing_equations.h (b = 0, c = 1, d = 1) ---------------- */
  const outIn = (out, inn) => (t) => (t < 0.5 ? out(t * 2) * 0.5 : inn(t * 2 - 1) * 0.5 + 0.5);
  const inOut = (inn, out) => (t) => (t < 0.5 ? inn(t * 2) * 0.5 : out(t * 2 - 1) * 0.5 + 0.5);
  const bounceOut = (t) => {
    if (t < 1 / 2.75) return 7.5625 * t * t;
    if (t < 2 / 2.75) { t -= 1.5 / 2.75; return 7.5625 * t * t + 0.75; }
    if (t < 2.5 / 2.75) { t -= 2.25 / 2.75; return 7.5625 * t * t + 0.9375; }
    t -= 2.625 / 2.75; return 7.5625 * t * t + 0.984375;
  };
  const springOut = (t) => {
    const s = 1 - t;
    return (Math.sin(t * PI * (0.2 + 2.5 * t * t * t)) * Math.pow(s, 2.2) + t) * (1 + 1.2 * s);
  };
  const E = {
    LINEAR: { IN: (t) => t, OUT: (t) => t, IN_OUT: (t) => t, OUT_IN: (t) => t },
    SINE: {
      IN: (t) => -Math.cos(t * PI / 2) + 1,
      OUT: (t) => Math.sin(t * PI / 2),
      IN_OUT: (t) => -0.5 * (Math.cos(PI * t) - 1),
    },
    QUINT: {
      IN: (t) => Math.pow(t, 5),
      OUT: (t) => Math.pow(t - 1, 5) + 1,
      IN_OUT: (t) => { t *= 2; return t < 1 ? 0.5 * Math.pow(t, 5) : 0.5 * (Math.pow(t - 2, 5) + 2); },
    },
    QUART: {
      IN: (t) => Math.pow(t, 4),
      OUT: (t) => -(Math.pow(t - 1, 4) - 1),
      IN_OUT: (t) => { t *= 2; return t < 1 ? 0.5 * Math.pow(t, 4) : -0.5 * (Math.pow(t - 2, 4) - 2); },
    },
    QUAD: {
      IN: (t) => t * t,
      OUT: (t) => -t * (t - 2),
      IN_OUT: (t) => { t *= 2; return t < 1 ? 0.5 * t * t : -0.5 * ((t - 1) * (t - 3) - 1); },
    },
    EXPO: {
      IN: (t) => (t === 0 ? 0 : Math.pow(2, 10 * (t - 1)) - 0.001),
      OUT: (t) => (t === 1 ? 1 : 1.001 * (-Math.pow(2, -10 * t) + 1)),
      IN_OUT: (t) => {
        if (t === 0) return 0;
        if (t === 1) return 1;
        t *= 2;
        return t < 1 ? 0.5 * Math.pow(2, 10 * (t - 1)) - 0.0005 : 0.5 * 1.0005 * (-Math.pow(2, -10 * (t - 1)) + 2);
      },
    },
    ELASTIC: {
      IN: (t) => {
        if (t === 0) return 0;
        if (t === 1) return 1;
        t -= 1;
        const p = 0.3, s = p / 4;
        return -(Math.pow(2, 10 * t) * Math.sin((t - s) * (2 * PI) / p));
      },
      OUT: (t) => {
        if (t === 0) return 0;
        if (t === 1) return 1;
        const p = 0.3, s = p / 4;
        return Math.pow(2, -10 * t) * Math.sin((t - s) * (2 * PI) / p) + 1;
      },
      IN_OUT: (t) => {
        if (t === 0) return 0;
        t *= 2;
        if (t === 2) return 1;
        const p = 0.3 * 1.5, s = p / 4;
        if (t < 1) { t -= 1; return -0.5 * (Math.pow(2, 10 * t) * Math.sin((t - s) * (2 * PI) / p)); }
        t -= 1;
        return Math.pow(2, -10 * t) * Math.sin((t - s) * (2 * PI) / p) * 0.5 + 1;
      },
    },
    CUBIC: {
      IN: (t) => t * t * t,
      OUT: (t) => { t -= 1; return t * t * t + 1; },
      IN_OUT: (t) => { t *= 2; if (t < 1) return 0.5 * t * t * t; t -= 2; return 0.5 * (t * t * t + 2); },
    },
    CIRC: {
      IN: (t) => -(Math.sqrt(1 - t * t) - 1),
      OUT: (t) => { t -= 1; return Math.sqrt(1 - t * t); },
      IN_OUT: (t) => { t *= 2; if (t < 1) return -0.5 * (Math.sqrt(1 - t * t) - 1); t -= 2; return 0.5 * (Math.sqrt(1 - t * t) + 1); },
    },
    BOUNCE: {
      IN: (t) => 1 - bounceOut(1 - t),
      OUT: bounceOut,
    },
    BACK: {
      IN: (t) => { const s = 1.70158; return t * t * ((s + 1) * t - s); },
      OUT: (t) => { const s = 1.70158; t -= 1; return t * t * ((s + 1) * t + s) + 1; },
      IN_OUT: (t) => {
        const s = 1.70158 * 1.525;
        t *= 2;
        if (t < 1) return 0.5 * (t * t * ((s + 1) * t - s));
        t -= 2;
        return 0.5 * (t * t * ((s + 1) * t + s) + 2);
      },
    },
    SPRING: {
      IN: (t) => 1 - springOut(1 - t),
      OUT: springOut,
    },
  };
  for (const k of Object.keys(E)) {
    const f = E[k];
    if (!f.IN_OUT) f.IN_OUT = inOut(f.IN, f.OUT);
    if (!f.OUT_IN) f.OUT_IN = outIn(f.OUT, f.IN);
  }
  const norm = (s, d) => String(s || d).toUpperCase().replace(/^TRANS_|^EASE_/, "");
  /** Godot: ease funkcija za par (trans, ease); default kao create_tween(): LINEAR, IN_OUT. */
  MM.ease = (trans = "LINEAR", ease = "IN_OUT") => {
    const t = E[norm(trans, "LINEAR")] || E.LINEAR;
    return t[norm(ease, "IN_OUT")] || t.IN_OUT;
  };
  MM.TRANS = Object.keys(E);

  /* ---------------- UiMotion (Reduce motion) ---------------- */
  const rmOn = () => !!MM.reduceMotion;
  const motion = MM.motion = {
    DUR_FACTOR: 0.55,                 // ui_motion.gd:17
    DUR_MIN: 0.06,                    // ui_motion.gd:18
    on: rmOn,
    dur: (s) => (rmOn() ? Math.max(0.06, s * 0.55) : s),                    // ui_motion.gd:30
    from_scale: (s) => (rmOn() ? 1 : s),                                    // :37
    peak: (p) => (rmOn() ? 1 : p),                                          // :42
    trans: (t) => (rmOn() && /^(TRANS_)?(BACK|ELASTIC|BOUNCE|SPRING)$/i.test(String(t)) ? "CUBIC" : t), // :47
    shake: (v) => (rmOn() ? 0 : v),                                         // :56
    fx: () => !rmOn(),                                                      // :61
    idle_loops: () => !rmOn(),                                              // :66
    count: (n) => (rmOn() ? Math.min(n, 1) : n),                            // :71
  };

  /* ---------------- Tween kao funkcija vremena ---------------- */
  const BASE = { scale: 1, sx: 1, sy: 1, x: 0, y: 0, rot: 0, opacity: 1 };
  const xf = new WeakMap();   // el → trenutne vrijednosti transformacije
  // Pojedinačna CSS svojstva translate / rotate / scale: slažu se s `transform` iz CSS-a
  // (npr. translateX(-50%) za centriranje), pa tween ne pokvari raspored. Redoslijed je isti
  // kao Godot Control: pomak, rotacija, skala.
  function applyEl(el, prop, v) {
    if (typeof prop === "function") { prop(v); return; }
    if (prop === "opacity") { el.style.opacity = v; return; }
    const cur = xf.get(el) || Object.assign({}, BASE);
    cur[prop] = v;
    xf.set(el, cur);
    el.style.translate = `${+cur.x.toFixed(3)}px ${+cur.y.toFixed(3)}px`;
    el.style.rotate = `${+cur.rot.toFixed(3)}deg`;
    el.style.scale = `${+(cur.scale * cur.sx).toFixed(4)} ${+(cur.scale * cur.sy).toFixed(4)}`;
  }
  MM.setXf = applyEl;

  class Tw {
    constructor(o = {}) {
      this.t0 = MM.startT(o.at);
      this.steps = [];        // {start, dur, el, prop, from, to, fn, cb}
      this.cursor = 0;        // gdje počinje sljedeći sekvencijalni korak
      this.lastStart = 0;     // početak zadnjeg koraka (za parallel)
      this.par = false;
      this.allPar = !!o.parallel;
      this.loops = o.loops || 1;  // 0 = beskonačno (petlja u mirovanju — poštuj MM.motion.idle_loops())
      this.unsub = MM.onFrame((now) => this.eval(now));
    }
    _start() { return this.par || this.allPar ? this.lastStart : this.cursor; }
    _push(step) {
      const st = this._start();
      step.start = st;
      this.steps.push(step);
      this.lastStart = st;
      this.cursor = Math.max(this.cursor, st + (step.dur || 0));
      this.par = false;
      return this;
    }
    parallel() { this.par = true; return this; }
    /** tween_property(el, prop, from → to, dur, trans, ease); from = null → trenutna vrijednost */
    prop(el, prop, from, to, dur, trans, ease) {
      if (from == null) {
        // kao Godot: početak koraka = vrijednost u tom trenutku → kraj prethodnog koraka istog
        // svojstva u ovom tweenu, inače vrijednost pri pravljenju tweena (deterministički za seek)
        let prev = null;
        for (const s of this.steps) if (s.el === el && s.prop === prop) prev = s;
        if (prev) from = prev.to;
        else if (typeof prop !== "string") from = 0;
        else if (prop === "opacity") from = el.style.opacity !== "" ? parseFloat(el.style.opacity) : 1;
        else from = (xf.get(el) || BASE)[prop];
      }
      return this._push({ el, prop, from, to, dur: Math.max(0, dur), fn: MM.ease(trans, ease) });
    }
    interval(s) { this.cursor = this._start() + s; this.lastStart = this.cursor; this.par = false; return this; }
    callback(cb) { return this._push({ dur: 0, cb, done: false }); }
    get duration() { return this.cursor; }
    kill() { if (this.unsub) this.unsub(); this.unsub = null; }
    eval(now) {
      let lt = now - this.t0;
      if (lt < 0) return;
      const total = this.cursor;
      if (this.loops !== 1 && total > 0) {
        const n = Math.floor(lt / total);
        if (this.loops === 0 || n < this.loops) lt = lt - n * total;
        else lt = total;
      }
      // po (el, prop) važi zadnji korak koji je počeo
      const cur = new Map();
      for (const s of this.steps) {
        if (s.cb) {
          if (!s.done && lt >= s.start) {
            s.done = true;
            const prev = MM.eventT;
            MM.eventT = this.t0 + s.start;
            try { s.cb(); } finally { MM.eventT = prev; }
          }
          continue;
        }
        if (lt < s.start) continue;
        const key = s.el;
        let m = cur.get(key);
        if (!m) cur.set(key, (m = new Map()));
        m.set(s.prop, s);
      }
      cur.forEach((m, el) => m.forEach((s, prop) => {
        const k = s.dur > 0 ? Math.min(1, (lt - s.start) / s.dur) : 1;
        applyEl(el, prop, s.from + (s.to - s.from) * s.fn(k));
      }));
      // uživo: gotov tween se odjavi (kao Godot Tween poslije finished) — bez gomilanja po kadru
      if (!MM.frozen && this.loops === 1 && lt >= total) this.kill();
    }
  }
  MM.tween = (o) => new Tw(o);

  /* ---------------- Tokeni iz igre (izvor uz svaki) ----------------
     Trajanja u s, pikseli u px IGRE (1080 širina) — u kitu × GPX (= 1 / 2.667). */
  const GPX = 1 / 2.667;
  motion.GPX = GPX;
  const T = motion.T = {
    press:     { sec: 0, px: 4, src: "shop_buy_button.gd:185 · ui_coin_price.gd:120 (lice 4 px dolje, trenutno)" },
    pop:       { up: 0.088, down: 0.132, peak: 1.06, trans: "BACK", ease: "OUT", src: "shop_buy_button.gd:195 (T_POP 0.22 × 0.4 / × 0.6)" },
    confirm:   { sec: 3.0, src: "ui_shop_v2.gd:86 T_CONFIRM_TIMEOUT; traka 1 → 0 linear (shop_buy_button.gd:77)" },
    ring:      { sec: 0.42, from: 0.3, to: 1.6, w: 12, color: "#FFF5D1", trans: "CUBIC", ease: "OUT", src: "ui_coin_price.gd:48–55, 160" },
    buying:    { sec: 0.6, src: "UiCoinPrice.T_BUYING (shop_buy_button.gd:95)" },
    shake:     { step: 0.064, xs: [-12, 12, -8, 8, 0], src: "shop_buy_button.gd:147 (T_SHAKE 0.32 / 5, linear)" },
    busy:      { sec: 0.9, lag: 0.15, src: "shop_buy_button.gd:271 (T_BUSY_DOT, alpha 0.3 + 0.7 kosinus)" },
    spend:     { sec: 0.6, dy: 60, trans: "CUBIC", ease: "IN", src: "float_pop.gd:111 (ANIM.pop_spend)" },
    chipPulse: { up: 0.12, down: 0.18, peak: 1.06, ring: 0.3, ringW: 6, color: "#FFD56B", src: "meta_hub_controller.gd:870 pulse_coin_chip" },
    need:      { in: 0.15, from: 0.9, life: 1.6, src: "need_coins_bubble.gd:23–24, 81" },
    tab:       { sec: 0.2, slide: 48, trans: "CUBIC", ease: "OUT", src: "shop_screen.gd:340 · shop_tab_bar.gd:64 (T_TAB, TAB_SLIDE_PX)" },
    tabPress:  { hub: 0.96, seg: 0.97, src: "hub_tab.gd:106 · shop_tab_bar.gd:144 (trenutno)" },
    // K5: kartica Ormara se skuplja i vraća kroz 0.08 s linear (tween bez set_trans; T_PRESS ne ide kroz UiMotion → isto uz RM)
    cardPress: { scale: 0.97, sec: 0.08, trans: "LINEAR", src: "wardrobe_pressable.gd:16, 92 · item_card.gd:31 · ui_wardrobe.gd:88 T_PRESS" },
    // K2: TouchScroller (px igre; kit množi s GPX): prag, os, inercija v·e^(−k·t), bez gume i lijepljenja
    scroll:    { slop: 12, dom: 1.2, min: 240, max: 6000, k: 4.5, stop: 30, rest: 0.08, lerp: 0.6, wheel: 0.125,
                 src: "touch_scroller.gd:15–18, 105–147 · drag_scroll.gd:7 TAP_SLOP" },
    page:      { sec: 0.28, trans: "CUBIC", ease: "OUT", src: "swipe_pager.gd:11, 159 (SNAP_DURATION)" },
    // snap / closePx: povlačenje dolje (K3, ui.sheet({drag})) — > 160 px igre zatvara, inače nazad 0.18 CUBIC OUT, uz RM odmah
    sheet:     { in: 0.32, out: 0.28, dim: 0.22, snap: 0.18, closePx: 160, src: "sheet_slide.gd:70 · main_menu.gd:1571–1624 · flower_detail_sheet.gd:410–447 · ui_popups.gd:65" },
    modal:     { in: 0.22, out: 0.16, from: 0.9, to: 0.96, src: "popup_modal.gd:114–154" },
    coach:     { in: 0.18, out: 0.14, from: 0.85, src: "coach_bubble.gd:92 · ui_popups.gd:280" },
    toast:     { in: 0.18, hold: 1.6, out: 0.16, rise: 24, src: "popup_toast.gd:35–56 · ui_popups.gd:289" },
    shopToast: { in: 0.2, hold: 1.6, out: 0.25, src: "shop_screen.gd:984 (_Toast: samo alpha, tih)" },
    chips:     { in: 0.24, stagger: 0.09, from: 0.6, sfxAt: 0.02, src: "ui_popups.gd:299 tween_reward_reveal" },
    scatter:   { spread: 0.16, hold: 0.05, stagger: 0.045, fly: 0.35, arc: 140, endScale: 0.7, fan: [-160, -20], jitter: 9,
                 dist: [64, 112], rise: 70, tilt: 16, max: 6, live: 24, coinPx: 64, seedPx: 92, src: "scatter_burst.gd:22–37, 77–139" },
    chipBump:  { sec: 0.18, peak: 1.08, src: "scatter_burst.gd:152 bump_chip (linear)" },
    count:     { base: 0.25, perDecade: 0.1, max: 0.6, iconPeak: 1.08, iconUp: 0.08, iconDown: 0.12, src: "coin_count_up.gd · meta_hub_controller.gd:796" },
    claim:     { up: 0.12, down: 0.2, row: 1.05, slot: 1.18, src: "daily_goals_panel.gd:288 · collection_journal_row.gd:382" },
    grow:      { sec: 0.42, trans: "BACK", ease: "OUT", src: "season_field_flower.gd:336 (UiSeasons.GROW)" },
    bow:       { sniff: 0.3, harvest: 0.22, peak: 1.08, rot: -4, src: "UiSeasons.BOW · season_field_flower.gd:40, 239" },
    hintRing:  { cycle: 1.2, peak: 1.16, alpha: 0.7, grow: 0.6, src: "home_stage_hint.gd:20 · field_basket_button.gd:217" },
    badge:     { breath: 1.6, peak: 1.12, shimmer: 0.6, every: 3.0, src: "notify_dot.gd:23–31" },
    sway:      { base: 3.0, step: 0.5, deg: 3, src: "ui_seasons.gd:35–37" },
    homeCard:  { open: 0.56, close: 0.44, swap: 0.22, snap: 0.18, src: "ui_home_v3.gd:159–167" },
    levelHop:  { wait: 0.12, jump: 0.7, settle: 0.18, arc: 74, src: "level_path_view.gd:45–50" },
  };

  /* ---------------- Gotovi pokreti iz igre (MM.anim) — svi vraćaju Tw ili null ----------------
     Svaki prima {at}; Reduce motion ide kroz UiMotion tačno tamo gdje i u igri. */
  const A = MM.anim = {};
  /** Pop promjene stanja dugmeta: 1 → 1.06 → 1, BACK OUT 0.088 + 0.132 (RM: peak 1 = ništa). */
  A.pop = (el, o = {}) => {
    const p = motion.peak(o.peak || T.pop.peak), tr = motion.trans("BACK");
    return MM.tween({ at: o.at }).prop(el, "scale", 1, p, T.pop.up, tr, "OUT").prop(el, "scale", p, 1, T.pop.down, tr, "OUT");
  };
  /** Drhtaj „nema dovoljno": 5 linearnih koraka po 0.064 s (RM: fx() = false → bez drhtaja). */
  A.shake = (el, o = {}) => {
    if (!motion.fx()) return null;
    const tw = MM.tween({ at: o.at });
    let x = 0;
    (o.xs || T.shake.xs).forEach((v) => { tw.prop(el, "x", x, v * GPX, T.shake.step); x = v * GPX; });
    return tw;
  };
  /** Odskok čipa kad stigne nagrada: 1 → 1.08 → 1 linear za 0.18 s (scatter_burst.gd:152). */
  A.bump = (el, o = {}) => {
    const p = motion.peak(o.peak || T.chipBump.peak), h = (o.sec || T.chipBump.sec) / 2;
    return MM.tween({ at: o.at }).prop(el, "scale", 1, p, h).prop(el, "scale", p, 1, h);
  };
  /** Claim reda / slota: QUAD OUT do 1.05 (red) ili 1.18 (slot), pa BACK OUT nazad (RM: preskoči). */
  A.claim = (el, o = {}) => {
    const p = motion.peak(o.peak || T.claim.row);
    if (p === 1) return null;
    return MM.tween({ at: o.at }).prop(el, "scale", 1, p, T.claim.up, "QUAD", "OUT").prop(el, "scale", p, 1, T.claim.down, motion.trans("BACK"), "OUT");
  };
  /** Novo mjesto na polju raste 0 → 1 (0.42 s BACK OUT; RM: samo BACK → CUBIC, kao igra). */
  A.grow = (el, o = {}) => MM.tween({ at: o.at }).prop(el, "scale", 0, 1, T.grow.sec, motion.trans("BACK"), "OUT");
  /** Modal: kutija 0.9 → 1 BACK OUT + alpha, veo alpha (0.22 s); izlaz → 0.96 CUBIC IN (0.16 s). */
  A.modalIn = (box, scrim, o = {}) => {
    const d = motion.dur(T.modal.in);
    const tw = MM.tween({ at: o.at, parallel: true });
    if (scrim) tw.prop(scrim, "opacity", 0, 1, d);
    return tw.prop(box, "scale", motion.from_scale(T.modal.from), 1, d, motion.trans("BACK"), "OUT").prop(box, "opacity", 0, 1, d);
  };
  A.modalOut = (box, scrim, o = {}) => {
    const d = motion.dur(T.modal.out);
    const tw = MM.tween({ at: o.at, parallel: true });
    if (scrim) tw.prop(scrim, "opacity", 1, 0, d);
    return tw.prop(box, "scale", 1, motion.peak(T.modal.to), d, "CUBIC", "IN").prop(box, "opacity", 1, 0, d);
  };
  /** Sheet odozdo: cubic-out 0.32 s, veo linear 0.22 s; izlaz CUBIC IN 0.28 s (h = visina sheeta u px). */
  A.sheetIn = (panel, dim, o = {}) => {
    const h = o.h != null ? o.h : panel.offsetHeight || 600;
    const tw = MM.tween({ at: o.at, parallel: true });
    if (dim) tw.prop(dim, "opacity", 0, 1, motion.dur(T.sheet.dim));
    return tw.prop(panel, "y", h, 0, motion.dur(T.sheet.in), "CUBIC", "OUT");
  };
  A.sheetOut = (panel, dim, o = {}) => {
    const h = o.h != null ? o.h : panel.offsetHeight || 600;
    const d = motion.dur(T.sheet.out);
    const tw = MM.tween({ at: o.at, parallel: true });
    if (dim) tw.prop(dim, "opacity", 1, 0, d);
    return tw.prop(panel, "y", 0, h, d, "CUBIC", "IN");
  };
  /** Toast (PopupToast): ulaz y +24 → 0 CUBIC OUT + alpha (0.18), drži do 1.6 od početka, izlaz alpha 0.16. */
  A.toast = (el, o = {}) => {
    const d = motion.dur(T.toast.in), hold = o.hold || T.toast.hold;
    return MM.tween({ at: o.at, parallel: true })
      .prop(el, "y", motion.shake(T.toast.rise) * GPX, 0, d, "CUBIC", "OUT")
      .prop(el, "opacity", 0, 1, d)
      .interval(hold).prop(el, "opacity", 1, 0, motion.dur(T.toast.out));
  };
  /** Shop tab: stari sadržaj alpha → 0, novi alpha 0 → 1 i x ±48 px igre → 0, CUBIC OUT 0.2 s. */
  A.tabSwitch = (outEl, inEl, dir = 1, o = {}) => {
    const d = T.tab.sec;   // shop_screen.gd:365 — igra ovdje ne zove UiMotion.dur
    const tw = MM.tween({ at: o.at, parallel: true });
    if (outEl) tw.prop(outEl, "opacity", 1, 0, d, "CUBIC", "OUT");
    if (inEl) tw.prop(inEl, "opacity", 0, 1, d, "CUBIC", "OUT").prop(inEl, "x", Math.sign(dir) * motion.shake(T.tab.slide) * GPX, 0, d, "CUBIC", "OUT");
    return tw;
  };
  /** Hub stranica (swipe ili tab): x → cilj, CUBIC OUT 0.28 s (RM: dur). set(v) dobija px. */
  A.page = (set, from, to, o = {}) => MM.tween({ at: o.at }).prop(null, set, from, to, motion.dur(T.page.sec), "CUBIC", "OUT");
  /** Nagrade u modalu: čip 0.6 → 1 BACK OUT + alpha (0.24 s), stagger 0.09; zvuk loot_reveal korak i u i·0.09 + 0.02. */
  A.rewardChips = (chips, o = {}) => {
    const t0 = MM.startT(o.at);
    chips.forEach((c, i) => {
      const at = t0 + i * T.chips.stagger;
      MM.tween({ at, parallel: true })
        .prop(c, "scale", motion.from_scale(T.chips.from), 1, T.chips.in, motion.trans("BACK"), "OUT")
        .prop(c, "opacity", 0, 1, T.chips.in);
      if (o.sfx !== false && window.Sfx) MM.tween({ at: at + T.chips.sfxAt }).callback(() => window.Sfx.play("loot_reveal", { step: i }));
    });
  };
  /** Potrošnja „−N": pada 60 px igre i nestaje, CUBIC IN 0.6 s (tiho; nije gated RM-om u igri). */
  A.spend = (el, o = {}) => MM.tween({ at: o.at, parallel: true })
    .prop(el, "y", 0, T.spend.dy * GPX, T.spend.sec, "CUBIC", "IN")
    .prop(el, "opacity", 1, 0, T.spend.sec, "CUBIC", "IN");

  /** ScatterBurst (berba, Journal ★3, dnevni ciljevi): komadi se rašire u lepezu pa odlete u čip.
   *  from / to = {x, y} u px sloja; svaki komad pri dolasku: reward_tick (lanac +1 st); zadnji:
   *  čip odskoči (to.chip.bump) i o.onDone(t) — tu igra osvježi brojač (count-up).
   *  RM: jedan komad, bez lepeze, kreće od skale 1 i leti ravno 0.35 s (luk ostaje). */
  A.scatter = (layer, from, to, o = {}) => {
    const S = T.scatter;
    const t0 = MM.startT(o.at);
    const n = motion.count(Math.max(1, Math.min(S.max, o.n || 1)));
    const fx = motion.fx();
    const px = (o.px || S.coinPx) * GPX;
    const rnd = MM.rng(o.seed || 17);
    const dist = Math.hypot(to.x - from.x, to.y - from.y) / GPX;               // px igre
    const lift = S.arc * Math.min(1, Math.max(0.35, dist / 900)) * GPX;
    const pieces = [];
    for (let i = 0; i < n; i++) {
      let spot = { x: from.x, y: from.y }, tilt = 0;
      if (fx) {
        if (n === 1) spot = { x: from.x + (rnd() * 48 - 24) * GPX, y: from.y - S.rise * GPX };
        else {
          const u = (i + 0.5) / n;
          const a = (S.fan[0] + (S.fan[1] - S.fan[0]) * u + (rnd() * 2 - 1) * S.jitter) * PI / 180;
          const r = (S.dist[0] + (S.dist[1] - S.dist[0]) * rnd()) * GPX;
          spot = { x: from.x + Math.cos(a) * r, y: from.y + Math.sin(a) * r };
        }
        tilt = (rnd() * 2 - 1) * S.tilt;
      }
      const el = o.make ? o.make(i) : MM.icon(o.icon || "ui/chrome/icon_coin", "mm-fly");
      el.style.cssText += `;position:absolute;left:${-px / 2}px;top:${-px / 2}px;width:${px}px;height:${px}px;pointer-events:none;z-index:80;opacity:0`;
      layer.appendChild(el);
      const flyAt = fx ? S.spread + S.hold + S.stagger * i : 0;
      pieces.push({ el, spot, tilt, flyAt, arrive: flyAt + S.fly, done: false });
    }
    const end = pieces[pieces.length - 1].arrive;
    const sine = MM.ease("SINE", "IN"), quad = MM.ease("QUAD", "OUT"), back = MM.ease("BACK", "OUT");
    const un = MM.onFrame((now) => {
      const lt = now - t0;
      for (let i = 0; i < pieces.length; i++) {
        const P = pieces[i];
        let x, y, s, r, vis = lt >= 0 && lt < P.arrive;
        if (lt < 0) { P.el.style.opacity = 0; continue; }
        if (lt < P.flyAt) {                       // lepeza
          const k = Math.min(1, lt / S.spread);
          const e = quad(k);
          x = from.x + (P.spot.x - from.x) * e; y = from.y + (P.spot.y - from.y) * e;
          s = 0.6 + 0.4 * back(k); r = P.tilt * k;
        } else {                                  // let (SINE IN) s lukom
          const k = Math.min(1, (lt - P.flyAt) / S.fly), e = sine(k);
          x = P.spot.x + (to.x - P.spot.x) * e;
          y = P.spot.y + (to.y - P.spot.y) * e - Math.sin(e * PI) * lift;
          s = 1 + (S.endScale - 1) * e; r = P.tilt * (1 - e);
        }
        P.el.style.opacity = vis ? 1 : 0;
        if (vis) P.el.style.transform = `translate(${x.toFixed(2)}px, ${y.toFixed(2)}px) rotate(${r.toFixed(2)}deg) scale(${s.toFixed(3)})`;
        if (!P.done && lt >= P.arrive) {
          P.done = true;
          const at = t0 + P.arrive, prev = MM.eventT;
          MM.eventT = at;
          try {
            if (o.tick !== false && window.Sfx) window.Sfx.play("reward_tick");
            if (o.onArrive) o.onArrive(i, at);
            if (i === pieces.length - 1) {
              if (to.chip && to.chip.bump) to.chip.bump({ at });
              if (o.onDone) o.onDone(at);
            }
          } finally { MM.eventT = prev; }
        }
      }
      if (!MM.frozen && lt > end + 0.05) { pieces.forEach((P) => P.el.remove()); un(); }
    });
    return { n, duration: end, pieces };
  };
  /** Trajanje rasipanja (ScatterBurst.duration): 0.16 + 0.05 + 0.045·(n−1) + 0.35; RM 0.35. */
  A.scatterDuration = (n) => (motion.fx() ? T.scatter.spread + T.scatter.hold + T.scatter.stagger * Math.max(0, Math.min(6, n) - 1) + T.scatter.fly : T.scatter.fly);
  /** Count-up trajanje (coin_count_up.gd): min(0.6, 0.25 + 0.1·log10 Δ); vrijednost floor(od + Δ·(1 − (1 − k)³)). */
  A.countDur = (delta) => (delta <= 0 ? 0 : Math.min(T.count.max, T.count.base + T.count.perDecade * Math.log10(delta)));
  A.countValue = (from, to, k) => (to <= from || k >= 1 ? to : Math.min(to, from + Math.floor((to - from) * (1 - Math.pow(1 - Math.max(0, k), 3)))));

  /* ---------------- CSS varijable tokena (motion.css ih čita) ----------------
     motion.css definiše --m-* (trajanja) i --mt-* (krivulje); s .mm-rm ih prepisuje po UiMotion.
     Ovdje samo pomoćnik: MM.motion.css(el, {dur, at}) postavi --at i ukloni prethodni ulaz. */
  motion.css = (el, o = {}) => {
    if (o.at != null) el.style.setProperty("--at", (o.at - (MM.frozen ? 0 : MM.now())) + "s");
    return el;
  };
})();
