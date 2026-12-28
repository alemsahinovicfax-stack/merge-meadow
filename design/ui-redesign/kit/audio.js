/* =====================================================================================
   Merge Meadow · UI kit · audio.js — efekti igre u mockupu, po pravilima AudioManagera.

   Izvor istine: game/scripts/autoload/audio_manager.gd + game/data/audio/sounds.json
   (gen/audio_data.js, build_data.py). Fajlovi se puštaju direktno iz game/assets/audio/sfx/.

     Sfx.play("ui_tap")                       // kao Sfx.play u igri: (id, step=-1, pitch=1, volume_db=0)
     Sfx.play("coin", { step: 3 })            // korak lanca zadat izvana
     Sfx.play("journal_page")                 // novi zvuk redizajna („pending" u katalogu) — svira svoj fajl
     Sfx.play("bloom_step", { step: 1 })      // bina: T2 = step 1, T3 = step 2 (T1, ručni tap i RM tihi)
     Sfx.play("look_try")                     // alias: proba izgleda = wear punom jačinom (kao Ormar)
     Sfx.ambient("amb_shop_seasons")          // petlja ambijenta — SAMO uz ?amb=1 (igra u Shopu nema ambijent)
     Sfx.ambientStop("amb_shop_seasons")      // odlazak s liste: pretapanje 0,5 s
     Sfx.log                                  // [{t_ms, id, file, gain, rate, ...}] — render.py pravi audio traku

   Pravila iz AudioManagera (audio_manager.gd):
     · cooldown po grupi: group ili id (l. 228–231)       · varijanta: slučajan fajl iz "files" (l. 235)
     · pitch = pitch × rand(pitch[0], pitch[1]) × 2^(semis/12) (l. 242)
     · glasnoća = db iz kataloga + volume_db (l. 243); SFX bus 0 dB; master limiter −1 dB
     · lanac: step ≥ 0 → min(step, max_steps); inače k+1 ako je prošlo ≤ window_ms, max max_steps (l. 253–266)
     · glasovi: pool 12; isti zvuk najviše "max" (default 2) — krade se onaj koji najduže svira;
       bez slobodnog glasa krade se najstariji (l. 270–293)
   Slučajnost je deterministička (seed = id + vrijeme), pa render daje isti zvuk u svakom pokušaju.
   Duck (catalog "duck": [dB, hold]) utiša Music bus: u kitu je to samo ambijent (muzike nema) —
   0,06 s dolje, hold/2 drži, hold/2 nazad (audio_manager.gd:426–432).

   Zvučnici: u renderu (render=1) i s ?mute=1 kit je NIJEM — samo vodi log. Uživo svira tek
   poslije prvog dodira (pravilo preglednika). Nikad ne svira ništa sam od sebe pri učitavanju.
   ===================================================================================== */
(() => {
  const MM = window.MM;
  const A = window.MM_DATA_AUDIO;
  if (!A) { console.warn("audio.js: nema gen/audio_data.js (python build_data.py --only audio)"); }
  const SFX = (A && A.sfx) || {};
  const FILES = (A && A.files) || {};
  const AMB = (A && A.ambience) || {};
  const MIX = Object.assign({ pool_size: 12, default_max: 2, chain_window_ms: 600, chain_max_steps: 6,
    sfx_bus_db: 0, music_bus_db: -3.88, master_limiter_db: -1 }, (A && A.mix) || {});
  const lin = (db) => Math.min(1, Math.pow(10, db / 20));

  const KIT_BASE = (document.currentScript && document.currentScript.src) ? new URL(".", document.currentScript.src).href : "";
  // kit je u design/ui-redesign/kit/ → igra je tri nivoa gore (radi i u worktreeu mockup sesije)
  const GAME_BASE = KIT_BASE ? new URL("../../../game/", KIT_BASE).href : "";
  const urlFor = (res) => (GAME_BASE ? new URL(res.replace("res://", ""), GAME_BASE).href : res);

  /* ---------- Novi zvukovi redizajna (docs/04-experience/ui-redesign/pokret-i-zvuk.md § 4.3) — lista je
     zatvorena (redesign-sfx 7a2a80a). Svi su u sounds.json („pending": "ui-redesign") i sviraju SVOJ fajl.
     `fallback` svira samo ako fajla nema u ovom worktreeu (mockup grana bez game/assets), uživo i u
     renderu; `fallback: null` = tada tiho. Id koji nije u katalogu: Sfx.plan(id, {fallback, db}). ---------- */
  const PLANNED = {
    journal_page:   { fallback: "ui_swipe",   desc: "Journal: okret stranice (swipe, tab sezone u traci); grupa nav" },
    journal_season: { fallback: "field_open", desc: "Journal: otvaranje poglavlja sezone (iz Seasons / Blooms liste, skok 2+ stranice)" },
    collect_all:    { fallback: "gift",       desc: "Journal: „Collect N“ — sve nagrade sezone odjednom (duck −6 dB / 1 s)" },
    // bez rezerve: dok fajla nema, bina je tiha (kao rast na Home polju)
    bloom_step:     { fallback: null,         desc: "Shop Seasons bina: tier se sam niže — T2 {step: 1}, T3 {step: 2}; T1, ručni tap i Reduce motion tihi" },
  };
  /* Alias: id mockupa koji je u igri postojeći zvuk — svira njega, punom jačinom, s njegovim cooldownom. */
  const ALIAS = {
    look_try: "wear",   // proba izgleda na Pipu = Ormar (wardrobe_sheet.gd:245–258); isti izgled ponovo: ui_tap
  };

  const hash = (str) => { let h = 2166136261; for (let i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; };

  const state = {
    lastMs: {},        // grupa → ms (cooldown)
    chain: {},         // id → {at, k}
    voices: [],        // virtualni pool (isti broj kao igra)
    unlocked: false,   // preglednik pušta zvuk tek poslije dodira
    n: 0,
  };
  for (let i = 0; i < MIX.pool_size; i++) state.voices.push({ id: "", start: -1e9, end: -1e9, rate: 1, entry: null, el: null });

  const Sfx = {
    muted: !!(MM && (MM.rendering || MM.param("mute") === "1" || MM.param("sound") === "0")),
    enabled: true,
    log: [],
    PLANNED,
    ALIAS,
    catalog: SFX,
    mix: MIX,
    ambience: AMB,
    has: (id) => !!SFX[id],
    ids: () => Object.keys(SFX),
    setMuted(b) { this.muted = !!b; if (b) this.stopAll(); },
    stopAll() {
      state.voices.forEach((v) => { if (v.el) { try { v.el.pause(); } catch (e) { /* */ } } v.end = -1e9; });
      Object.values(amb).forEach((a) => { if (a.el) { try { a.el.pause(); } catch (e) { /* */ } a.el = null; } });
    },
    /** Planirani zvuk: Sfx.plan("shop_confirm", {fallback: "ui_tap", db: 0, desc: "..."}) */
    plan(id, def) { PLANNED[id] = def; },
  };

  function resolve(id) {
    if (ALIAS[id] && SFX[ALIAS[id]]) return { def: SFX[ALIAS[id]], played: ALIAS[id], planned: null, alias: true };
    const p = PLANNED[id];
    if (SFX[id]) return { def: SFX[id], played: id, planned: null, alt: p && p.fallback && SFX[p.fallback] ? p : null };
    if (p && p.fallback === null) return { silent: true, played: null, planned: p };
    if (p && SFX[p.fallback]) return { def: SFX[p.fallback], played: p.fallback, planned: p };
    return null;
  }

  function chainSemis(id, d, nowMs, step) {
    const ch = d.chain;
    if (!ch) return 0;
    const maxSteps = ch.max_steps != null ? ch.max_steps : MIX.chain_max_steps;
    let k;
    if (step >= 0) k = Math.min(step, maxSteps);
    else {
      const st = state.chain[id] || { at: -100000, k: -1 };
      k = nowMs - st.at <= (ch.window_ms != null ? ch.window_ms : MIX.chain_window_ms) ? st.k + 1 : 0;
      k = Math.min(k, maxSteps);
      state.chain[id] = { at: nowMs, k };
    }
    return k * (ch.step != null ? ch.step : 1);
  }

  // audio_manager.gd _voice_for: pozicija = (sada − start) × rate (sekunde u streamu)
  function voiceFor(id, maxVoices, nowMs) {
    const playing = (v) => nowMs < v.end;
    const pos = (v) => (nowMs - v.start) / 1000 * v.rate;
    const same = [];
    let free = null, oldest = null, oldestPos = -1;
    for (const v of state.voices) {
      if (playing(v)) {
        if (v.id === id) same.push(v);
        const p = pos(v);
        if (p > oldestPos) { oldestPos = p; oldest = v; }
      } else if (!free) free = v;
    }
    if (same.length >= Math.max(1, maxVoices)) {
      let steal = same[0];
      for (const v of same) if (pos(v) > pos(steal)) steal = v;
      return steal;
    }
    return free || oldest || state.voices[0];
  }

  /** Sfx.play(id, {step, pitch, volume_db, at}) — vraća true ako je zvuk krenuo (kao igra). */
  Sfx.play = function (id, o = {}) {
    if (!Sfx.enabled) return false;
    const r = resolve(id);
    if (!r) {
      if (!Sfx._warned) Sfx._warned = {};
      if (!Sfx._warned[id]) { Sfx._warned[id] = true; console.warn("Sfx: nepoznat zvuk", id); }
      return false;
    }
    const t = MM ? MM.startT(o.at) : performance.now() / 1000;
    const nowMs = Math.round(t * 1000);
    if (r.silent) {   // planiran bez rezerve: tiho, ali u logu (mockup vidi gdje bi zvuk bio)
      const entry = { t_ms: nowMs, id, played: null, planned: true, silent: true, gain: 0, rate: 1 };
      Sfx.log.push(entry);
      (Sfx._listeners || []).forEach((fn) => fn(entry));
      return false;
    }
    const d = r.def;
    const key = String(d.group || r.played);
    if (nowMs - (state.lastMs[key] != null ? state.lastMs[key] : -100000) < (d.cooldown_ms || 0)) return false;
    state.lastMs[key] = nowMs;
    const files = d.files || [];
    if (!files.length) return false;
    const rnd = MM ? MM.rng(hash(id + "@" + nowMs + "#" + (state.n++))) : Math.random;
    const file = files[Math.floor(rnd() * files.length) % files.length];
    const step = o.step != null ? o.step : -1;
    const pr = d.pitch || [1, 1];
    const semis = chainSemis(r.played, d, nowMs, step);
    const rate = (o.pitch || 1) * (pr[0] + (pr[1] - pr[0]) * rnd()) * Math.pow(2, semis / 12);
    const gain = (d.db || 0) + (o.volume_db || 0) + (r.planned && r.planned.db ? r.planned.db : 0);
    const v = voiceFor(r.played, d.max != null ? d.max : MIX.default_max, nowMs);
    if (v.entry && nowMs < v.end) v.entry.cut_ms = nowMs;      // ukraden glas: prethodni zvuk staje
    const dur = (FILES[file] && FILES[file].dur) || d.sec || 0.5;
    const entry = { t_ms: nowMs, id, played: r.played, file, gain: +gain.toFixed(2), rate: +rate.toFixed(4),
      semis, voice: state.voices.indexOf(v) };
    if (r.planned) entry.planned = true;
    if (r.alias) entry.alias = true;
    if (d.pending) entry.pending = d.pending;
    if (r.alt) {      // pending zvuk: rezerva ako fajla nema (render.py i el.onerror)
      const fd = SFX[r.alt.fallback];
      const ff = (fd.files || [])[0];
      if (ff) entry.alt = { id: r.alt.fallback, file: ff, gain: +((fd.db || 0) + (o.volume_db || 0)).toFixed(2) };
    }
    if (d.duck) { entry.duck = d.duck; duckLive(d.duck[0], d.duck[1]); }
    Object.assign(v, { id: r.played, start: nowMs, end: nowMs + (dur / rate) * 1000, rate, entry });
    Sfx.log.push(entry);
    if (!Sfx.muted && state.unlocked && !MM.frozen) {
      try {
        if (!v.el) v.el = new Audio();
        const el = v.el;
        el.pause();
        el.src = urlFor(file);
        el.preservesPitch = false; el.mozPreservesPitch = false; el.webkitPreservesPitch = false;
        el.playbackRate = rate;
        el.volume = lin(gain + MIX.sfx_bus_db);
        el.onerror = entry.alt ? () => {   // fajl novog zvuka nije u ovom worktreeu → rezerva
          el.onerror = null; el.src = urlFor(entry.alt.file); el.volume = lin(entry.alt.gain + MIX.sfx_bus_db);
          const p2 = el.play(); if (p2 && p2.catch) p2.catch(() => {});
        } : null;
        el.currentTime = 0;
        const pp = el.play();
        if (pp && pp.catch) pp.catch(() => {});
      } catch (e) { /* zvuk nije bitan za mockup */ }
    }
    (Sfx._listeners || []).forEach((fn) => fn(entry));
    return true;
  };
  Sfx.on = (fn) => { (Sfx._listeners = Sfx._listeners || []).push(fn); };
  Sfx.url = urlFor;

  /* ---------- Ambijent (catalog "ambience", Music bus, petlja) ----------
     Igra ambijent nema (amb_shop_seasons je „pending" + „optional"), pa ga kit pušta SAMO kad je
     tražen: ?amb=1 (varijanta mockupa) ili {force: true}. Glasnoća = db + Music bus (80 → −3,88 dB)
     ≈ 0,053 linearno — ispod muzike, skoro nečujno bez nje. Ulaz/izlaz: pretapanje 0,5 s (izbor kita;
     igra još nema kod za ambijent). U renderu nijem, a log nosi {loop, stop_ms} za audio traku. */
  const AMB_FADE = 0.5;
  const amb = {};
  Sfx.ambientWanted = () => !!(MM && MM.param("amb") === "1");
  function ambLive(a) {
    if (Sfx.muted || !state.unlocked || (MM && MM.frozen) || a.el || !a.on) return;
    try {
      const el = new Audio(urlFor(a.entry.file));
      el.loop = true;
      el.volume = 0;
      a.el = el; a.base = lin(a.entry.gain);
      const pp = el.play(); if (pp && pp.catch) pp.catch(() => {});
      fadeTo(a, a.base, AMB_FADE);
    } catch (e) { /* */ }
  }
  // glasnoća petlje se pretapa tajmerom (HTMLAudio nema rampu; Web Audio ne smije na file:// zvuk)
  function fadeTo(a, vol, sec, done) {
    const el = a.el;
    if (!el) return;
    clearInterval(a.fadeId);
    const v0 = el.volume, t0 = performance.now();
    a.fadeId = setInterval(() => {
      const k = Math.min(1, (performance.now() - t0) / (sec * 1000));
      el.volume = Math.max(0, Math.min(1, v0 + (vol - v0) * k));
      if (k >= 1) { clearInterval(a.fadeId); if (done) done(); }
    }, 30);
  }
  function duckLive(db, hold) {     // audio_manager.gd:426 — 0,06 s dolje, hold/2 drži, hold/2 nazad
    Object.values(amb).forEach((a) => {
      if (!a.el || !a.on) return;
      const low = a.base * Math.pow(10, db / 20);
      fadeTo(a, low, 0.06, () => setTimeout(() => a.on && fadeTo(a, a.base, hold * 0.5), hold * 500));
    });
  }
  Sfx.ambient = function (id, o = {}) {
    if (!o.force && !Sfx.ambientWanted()) return false;
    const d = AMB[id];
    if (!d || !d.file) { console.warn("Sfx: nema ambijenta", id); return false; }
    if (amb[id] && amb[id].on) return true;
    const t = MM ? MM.startT(o.at) : performance.now() / 1000;
    const bus = d.bus || "Music";
    const gain = +((d.db || 0) + (o.volume_db || 0) + (bus === "Music" ? MIX.music_bus_db : MIX.sfx_bus_db)).toFixed(2);
    const entry = { t_ms: Math.round(t * 1000), id, played: id, file: d.file, gain, rate: 1, loop: true, bus,
      fade_ms: AMB_FADE * 1000 };
    if (d.pending) entry.pending = d.pending;
    Sfx.log.push(entry);
    amb[id] = { entry, el: null, on: true, base: lin(gain) };
    ambLive(amb[id]);
    (Sfx._listeners || []).forEach((fn) => fn(entry));
    return true;
  };
  Sfx.ambientStop = function (id, o = {}) {
    const a = amb[id];
    if (!a || !a.on) return false;
    const t = MM ? MM.startT(o.at) : performance.now() / 1000;
    a.on = false;
    a.entry.stop_ms = Math.round(t * 1000);
    if (a.el) { const el = a.el; fadeTo(a, 0, AMB_FADE, () => el.pause()); a.el = null; }
    return true;
  };
  Sfx.ambientOn = (id) => !!(amb[id] && amb[id].on);

  // Preglednik pušta zvuk tek poslije dodira korisnika — do tada se samo vodi log.
  const unlock = () => { state.unlocked = true; Object.values(amb).forEach(ambLive); };
  addEventListener("pointerdown", unlock, { once: true, capture: true });
  addEventListener("keydown", unlock, { once: true, capture: true });

  window.Sfx = Sfx;
  if (MM) MM.sfx = Sfx;
})();
