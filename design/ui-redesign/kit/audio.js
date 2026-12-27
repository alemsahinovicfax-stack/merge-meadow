/* =====================================================================================
   Merge Meadow · UI kit · audio.js — efekti igre u mockupu, po pravilima AudioManagera.

   Izvor istine: game/scripts/autoload/audio_manager.gd + game/data/audio/sounds.json
   (gen/audio_data.js, build_data.py). Fajlovi se puštaju direktno iz game/assets/audio/sfx/.

     Sfx.play("ui_tap")                       // kao Sfx.play u igri: (id, step=-1, pitch=1, volume_db=0)
     Sfx.play("coin", { step: 3 })            // korak lanca zadat izvana
     Sfx.play("shop_confirm")                 // planirani novi zvuk → svira rezervu dok fajl ne postoji
     Sfx.log                                  // [{t_ms, id, file, gain, rate, ...}] — render.py pravi audio traku

   Pravila iz AudioManagera (audio_manager.gd):
     · cooldown po grupi: group ili id (l. 228–231)       · varijanta: slučajan fajl iz "files" (l. 235)
     · pitch = pitch × rand(pitch[0], pitch[1]) × 2^(semis/12) (l. 242)
     · glasnoća = db iz kataloga + volume_db (l. 243); SFX bus 0 dB; master limiter −1 dB
     · lanac: step ≥ 0 → min(step, max_steps); inače k+1 ako je prošlo ≤ window_ms, max max_steps (l. 253–266)
     · glasovi: pool 12; isti zvuk najviše "max" (default 2) — krade se onaj koji najduže svira;
       bez slobodnog glasa krade se najstariji (l. 270–293)
   Slučajnost je deterministička (seed = id + vrijeme), pa render daje isti zvuk u svakom pokušaju.

   Zvučnici: u renderu (render=1) i s ?mute=1 kit je NIJEM — samo vodi log. Uživo svira tek
   poslije prvog dodira (pravilo preglednika). Nikad ne svira ništa sam od sebe pri učitavanju.
   ===================================================================================== */
(() => {
  const MM = window.MM;
  const A = window.MM_DATA_AUDIO;
  if (!A) { console.warn("audio.js: nema gen/audio_data.js (python build_data.py --only audio)"); }
  const SFX = (A && A.sfx) || {};
  const FILES = (A && A.files) || {};
  const MIX = Object.assign({ pool_size: 12, default_max: 2, chain_window_ms: 600, chain_max_steps: 6,
    sfx_bus_db: 0, master_limiter_db: -1 }, (A && A.mix) || {});

  const KIT_BASE = (document.currentScript && document.currentScript.src) ? new URL(".", document.currentScript.src).href : "";
  // kit je u design/ui-redesign/kit/ → igra je tri nivoa gore (radi i u worktreeu mockup sesije)
  const GAME_BASE = KIT_BASE ? new URL("../../../game/", KIT_BASE).href : "";
  const urlFor = (res) => (GAME_BASE ? new URL(res.replace("res://", ""), GAME_BASE).href : res);

  /* ---------- Planirani novi zvukovi redizajna (pravi ih sesija „redesign-sfx")
     Dok id nije u sounds.json, svira `fallback` (najbliži postojeći) s `db` pomakom. ---------- */
  const PLANNED = {
    // docs/04-experience/ui-redesign/pokret-i-zvuk.md § Novi zvukovi — ostalo redizajna ima zvuk u igri
    look_try: { fallback: "wear", db: -6, cat: "soft",
      desc: "Shop Looks: proba izgleda na Pipu u pregledu (nije obučen) — kratko šuškanje tkanine bez zvona; tiše od wear" },
    journal_page: { fallback: "ui_swipe", db: 0, cat: "ui",
      desc: "Journal: okret stranice / sezone u albumu — mekani papirni šuš; grupa nav kao ui_tab/ui_swipe" },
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
    catalog: SFX,
    mix: MIX,
    has: (id) => !!SFX[id],
    ids: () => Object.keys(SFX),
    setMuted(b) { this.muted = !!b; if (b) this.stopAll(); },
    stopAll() { state.voices.forEach((v) => { if (v.el) { try { v.el.pause(); } catch (e) { /* */ } } v.end = -1e9; }); },
    /** Planirani zvuk: Sfx.plan("shop_confirm", {fallback: "ui_tap", db: 0, desc: "..."}) */
    plan(id, def) { PLANNED[id] = def; },
  };

  function resolve(id) {
    if (SFX[id]) return { def: SFX[id], played: id, planned: null };
    const p = PLANNED[id];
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
    const d = r.def;
    const t = MM ? MM.startT(o.at) : performance.now() / 1000;
    const nowMs = Math.round(t * 1000);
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
    if (d.duck) entry.duck = d.duck;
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
        el.volume = Math.min(1, Math.pow(10, (gain + MIX.sfx_bus_db) / 20));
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

  // Preglednik pušta zvuk tek poslije dodira korisnika — do tada se samo vodi log.
  const unlock = () => { state.unlocked = true; };
  addEventListener("pointerdown", unlock, { once: true, capture: true });
  addEventListener("keydown", unlock, { once: true, capture: true });

  window.Sfx = Sfx;
  if (MM) MM.sfx = Sfx;
})();
