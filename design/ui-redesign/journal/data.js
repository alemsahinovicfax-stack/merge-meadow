/* Merge Meadow · Journal mockup · data.js
 *
 * Sezone i cvijeće dolaze iz PRAVIH podataka igre (kit/gen/ui_data.js + flower_data.js):
 * 8 sezona × 6 cvjetova, imena, rijetkost, tagline, paleta, ambijent, mjesta livade.
 * Dodano samo za mockup:
 *   · Rainpetal Hollow — 9. sezona iz prijedloga (origin/cloud/season-9, docs/06-production/build-25/sezona-9.md);
 *     arta još nema, pa se crta kao zaključana sezona sa siluetama.
 *   · Bloom Festival — E5 iz builda 25 (origin/cloud/design-b25); 6 cvjetova = PRIVREMENI art
 *     (crta ga CD), imena i bilješke su prijedlog.
 *   · Igrač: tri primjera (new / mid / full). Brojevi su izmišljeni, pravila su iz igre
 *     (★3 nagrada 30 / 60 / 120 po rijetkosti, livada 13 mjesta, uslovi besplatnih sezona).
 */
(function () {
  "use strict";
  const UI = window.MM_DATA_UI;
  const FL = window.MM_DATA_FLOWERS;
  const JR = (window.JR = window.JR || {});

  /* ------------------------------------------------------------------ bilješke (build 24) */
  // game/data/journal/flower_notes.json na grani claude/b24-journal-season-a60a0c (48 rečenica)
  JR.NOTES = {
    clover: "Pip counts its leaves twice, hoping for a lucky fourth.",
    daisy: "Opens with the sun and closes when the cows go home.",
    buttercup: "Hold it under your chin. If it glows, you like butter.",
    tulip: "Grows by the old barn door and greets everyone who passes.",
    sunflower: "Stands taller than the fence and keeps watch over the field.",
    pumpkin: "Pip naps in its shade on warm afternoons.",
    frost_snowdrop: "The first to wake while the orchard is still asleep.",
    ice_crocus: "Pushes through the snow just to see what spring looks like.",
    silver_aconite: "Its petals clink softly, like spoons in a teacup.",
    winter_camellia: "Blooms in the coldest week, as if winter forgot to tell it.",
    hoarfrost_rose: "Every morning it wears a new coat of frost lace.",
    crystal_peony: "Rings like a tiny bell when the wind passes.",
    dusk_firefly_grass: "Fireflies rest on its tips when they get tired of flying.",
    paper_lantern_bloom: "Glows a little brighter whenever someone needs the way home.",
    evening_primrose: "Opens at sunset with a tiny pop you can almost hear.",
    foxfire_lily: "Its glow flickers like a candle that refuses to go out.",
    glow_wisteria: "Hangs soft light over the path so nobody trips at night.",
    midnight_lotus: "Opens only when nobody is looking.",
    copper_leaf: "Shines like a new penny in the late afternoon sun.",
    maple_aster: "Collects falling leaves the way Pip collects seeds.",
    russet_mallow: "Smells faintly of toasted sugar on cool evenings.",
    cider_dahlia: "Smells like warm apple cider, and the bees agree.",
    golden_oak_bloom: "Grows where sunlight drips through the oak leaves.",
    amber_magnolia: "Holds the last warm light of the year inside its petals.",
    moon_moss: "Soft as a pillow. Pip has tested it many times.",
    nightshade_petal: "Folds into a tiny blanket for sleepy beetles.",
    silver_harebell: "Chimes so quietly that only rabbit ears can hear it.",
    lunar_orchid: "Turns a shade brighter every night the moon grows.",
    star_jasmine: "Its scent drifts out just as the first star appears.",
    umbral_lily: "Keeps a little moonlight for nights when the sky is cloudy.",
    sea_thrift: "Loves salt spray and never complains about the wind.",
    salt_daisy: "Tastes the sea breeze every morning and still smiles.",
    tide_anemone: "Sways with the waves even when the water is far away.",
    coral_hibiscus: "Wears the colors of a sunset over the reef.",
    pearl_waterlily: "Every dewdrop on its leaves dries into a tiny pearl.",
    reef_crown: "Hold it to your ear and you can hear the tide come in.",
    comet_sprig: "Grows wherever a shooting star brushes the grass.",
    nebula_clover: "Each leaf holds a little swirl of faraway sky.",
    meteor_daisy: "Blooms fast and bright, then wonders what the hurry was.",
    aurora_tulip: "Changes color slowly, like the sky just before morning.",
    galaxy_sunburst: "Spins its petals open like a tiny whirling galaxy.",
    nova_bloom: "Opened once with such a flash that the stars blinked back.",
    marsh_rush: "Whispers over the water when the evening mist rolls in.",
    peat_violet: "Keeps the soil warm for everything that grows nearby.",
    cinder_buttercup: "Glows like a coal that would rather be a flower.",
    flame_iris: "Flickers in the dark, but is never too hot to touch.",
    smoke_lotus: "Lets out curls of sweet smoke that smell like a campfire.",
    fenfire_crown: "Lights up the whole fen, so nobody gets lost after dark.",
    // 9. sezona (prijedlog)
    puddle_cress: "Grows wherever a puddle stays long enough to make friends.",
    cloud_bluet: "Tiny and blue, like a piece of sky that fell after the rain.",
    drip_fern: "Every frond ends in a drop that never quite falls.",
    rain_lily: "Waits all summer, then opens the day after the first rain.",
    parasol_poppy: "Pip hides under its petals when the shower gets heavy.",
    prism_hydrangea: "Catches the sun after rain and spills a tiny rainbow.",
    // Festival (prijedlog — tekst piše CD / vlasnik)
    fest_ribbon_bell: "Rings once for every friend who comes to the festival.",
    fest_confetti_daisy: "Sheds a little confetti whenever someone laughs.",
    fest_lantern_tuft: "Lights itself at dusk so the dancing can go on.",
    fest_garland_rose: "Grows in long loops, ready to hang between two posts.",
    fest_parade_tulip: "Always faces the music, wherever it is playing.",
    fest_crown_bloom: "Pip wears one for exactly one day every spring.",
  };

  /* ------------------------------------------------------------------ privremeni art */
  // Generički cvijet (viewBox 0 0 256 256) — za festival (dok CD ne nacrta) i siluete 9. sezone.
  function genFlower(o, tier) {
    const c = o.colors;
    const stem = `<path d="M128 250 C126 210 132 175 128 ${tier === 1 ? 168 : 120}" stroke="#3E6B2A" stroke-width="9" fill="none" stroke-linecap="round"/>`;
    const leaves = `<path d="M128 214 C104 206 92 190 90 176 C110 180 124 194 128 214Z" fill="#7FBF6A" stroke="#2D3436" stroke-width="5"/>
      <path d="M128 196 C150 186 162 170 166 156 C146 160 132 176 128 196Z" fill="#93C27A" stroke="#2D3436" stroke-width="5"/>`;
    if (tier === 1) {
      return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">${stem}${leaves}
        <ellipse cx="128" cy="160" rx="13" ry="18" fill="${c[0]}" stroke="#2D3436" stroke-width="5"/></svg>`;
    }
    const n = o.petals || 6;
    const R = tier === 3 ? 46 : 38;
    let petals = "";
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2 + (o.rot || 0);
      const x = 128 + Math.cos(a) * R * 0.62, y = 110 + Math.sin(a) * R * 0.62;
      petals += `<ellipse cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" rx="${(R * 0.52).toFixed(1)}" ry="${(R * 0.34).toFixed(1)}"
        transform="rotate(${((a * 180) / Math.PI).toFixed(1)} ${x.toFixed(1)} ${y.toFixed(1)})" fill="${c[0]}" stroke="#2D3436" stroke-width="5"/>`;
    }
    let inner = "";
    if (tier === 3) {
      for (let i = 0; i < n; i++) {
        const a = ((i + 0.5) / n) * Math.PI * 2 + (o.rot || 0);
        const x = 128 + Math.cos(a) * R * 0.38, y = 110 + Math.sin(a) * R * 0.38;
        inner += `<ellipse cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" rx="${(R * 0.34).toFixed(1)}" ry="${(R * 0.22).toFixed(1)}"
          transform="rotate(${((a * 180) / Math.PI).toFixed(1)} ${x.toFixed(1)} ${y.toFixed(1)})" fill="${c[1]}" stroke="#2D3436" stroke-width="4"/>`;
      }
      inner += `<path d="M196 56 l6 14 14 6 -14 6 -6 14 -6 -14 -14 -6 14 -6z" fill="#FFF3C4" stroke="#2D3436" stroke-width="3"/>`;
    }
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">${stem}${leaves}${petals}${inner}
      <circle cx="128" cy="110" r="${tier === 3 ? 15 : 12}" fill="${c[2]}" stroke="#2D3436" stroke-width="5"/></svg>`;
  }

  /* ------------------------------------------------------------------ sezone */
  const RAIN = {
    id: "rainpetal_hollow", name: "Rainpetal Hollow", tagline: "Soft rain wakes the hollow.", kind: "free",
    order: 5, coins_cost: 8500, t3_flowers_required: 55, prev: "amber_canopy", proposal: true,
    roster: [
      { id: "puddle_cress", display_name: "Puddle Cress", rarity: 1 },
      { id: "cloud_bluet", display_name: "Cloud Bluet", rarity: 1 },
      { id: "drip_fern", display_name: "Drip Fern", rarity: 1 },
      { id: "rain_lily", display_name: "Rain Lily", rarity: 2 },
      { id: "parasol_poppy", display_name: "Parasol Poppy", rarity: 2 },
      { id: "prism_hydrangea", display_name: "Prism Hydrangea", rarity: 3 },
    ],
    ambient: { id: "rain" },
  };
  const FEST = {
    id: "bloom_festival", name: "Bloom Festival", tagline: "Mar 18 – Apr 7 · Comes back every year · Nothing is lost",
    kind: "event", order: 0, placeholder: true,
    roster: [
      { id: "fest_ribbon_bell", display_name: "Ribbon Bell", rarity: 1, art: { colors: ["#FFCCD5", "#FFFFFF", "#FFD56B"], petals: 5 } },
      { id: "fest_confetti_daisy", display_name: "Confetti Daisy", rarity: 1, art: { colors: ["#FFF8F0", "#FFCCD5", "#FFB88C"], petals: 9 } },
      { id: "fest_lantern_tuft", display_name: "Lantern Tuft", rarity: 1, art: { colors: ["#FFB88C", "#FFE3B8", "#E8A374"], petals: 6 } },
      { id: "fest_garland_rose", display_name: "Garland Rose", rarity: 2, art: { colors: ["#F2899F", "#FFCCD5", "#FFD56B"], petals: 7, rot: 0.3 } },
      { id: "fest_parade_tulip", display_name: "Parade Tulip", rarity: 2, art: { colors: ["#D4A5FF", "#EAD2FF", "#FFD56B"], petals: 5, rot: 0.6 } },
      { id: "fest_crown_bloom", display_name: "Crown Bloom", rarity: 3, art: { colors: ["#FFD56B", "#FFF3C4", "#F2899F"], petals: 8, rot: 0.2 } },
    ],
    // Nagrade: izgled na 2 / 4 / 6 uzgojenih (T3) festivalskih cvjetova (dizajn-build-25 § 4.1, Q3)
    track: [
      { at: 2, title: "Festival Album", kind: "frame" },
      { at: 4, title: "Petal Meadow", kind: "meadow" },
      { at: 6, title: "Flower Crown", kind: "pip" },
    ],
    ambient: { id: "confetti" },
  };

  const kitSeasons = UI.seasons.map((s) => Object.assign({}, s));
  const byId = {};
  kitSeasons.forEach((s) => (byId[s.id] = s));
  // prev za besplatne (uslov ★3 iz prethodne besplatne sezone)
  const freeOrder = kitSeasons.filter((s) => s.kind === "free").sort((a, b) => a.order - b.order);
  freeOrder.forEach((s, i) => (s.prev = i > 0 ? freeOrder[i - 1].id : ""));

  // Knjiga: besplatne po redu (+ 9. sezona kao 5. besplatna), pa teme, pa eventi.
  JR.SEASONS = [...freeOrder, RAIN, ...kitSeasons.filter((s) => s.kind === "paid"), FEST];
  JR.SEASONS.forEach((s, i) => {
    s.index = i;
    byId[s.id] = s;
    s.roster.forEach((r, k) => (r.slot = k));
  });
  JR.season = (id) => byId[id];
  JR.FEST = FEST;

  /* ------------------------------------------------------------------ cvijeće */
  const flowerById = {};
  JR.SEASONS.forEach((s) => s.roster.forEach((r) => (flowerById[r.id] = Object.assign(r, { season: s.id }))));
  JR.flower = (id) => flowerById[id];
  JR.signature = (sid) => {
    const s = byId[sid];
    return s.roster.slice().sort((a, b) => b.rarity - a.rarity)[0];
  };
  JR.RARITY = ["", "Common", "Rare", "Epic"];
  JR.T3_COINS = { 1: 30, 2: 60, 3: 120 }; // GameState.JOURNAL_T3_COINS_BY_RARITY

  // SVG po tieru; okvir (viewBox) = unija cropova T1–T3, da T1 izgleda manji od T3 u istoj kutiji.
  const urlCache = {};
  const silCache = {};
  function boxFor(fid) {
    const crops = [1, 2, 3].map((t) => FL.flowers[`${fid}_t${t}`]).filter(Boolean).map((f) => f.crop);
    if (!crops.length) return [32, 40, 192, 214];
    let x0 = 999, y0 = 999, x1 = -1, y1 = -1;
    crops.forEach(([x, y, w, h]) => { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x + w); y1 = Math.max(y1, y + h); });
    const pad = 6;
    return [x0 - pad, y0 - pad, x1 - x0 + pad * 2, y1 - y0 + pad * 2];
  }
  function svgFor(fid, tier) {
    const f = flowerById[fid];
    if (f && f.art) return genFlower(f.art, tier);
    const key = `${fid}_t${tier}`;
    const meta = FL.flowers[key];
    if (meta) return FL.svg[meta.path];
    // 9. sezona: nema arta — generička silueta (prikazuje se samo kao silueta)
    return genFlower({ colors: ["#999", "#bbb", "#777"], petals: 6 + (fid.length % 3), rot: fid.length * 0.2 }, tier);
  }
  JR.hasArt = (fid) => !!(FL.flowers[`${fid}_t3`] || (flowerById[fid] && flowerById[fid].art));
  JR.flowerUrl = (fid, tier) => {
    tier = Math.max(1, Math.min(3, tier || 3));
    const k = fid + "|" + tier;
    if (urlCache[k]) return urlCache[k];
    let svg = svgFor(fid, tier).replace(/<metadata>[\s\S]*?<\/metadata>/g, "");
    const f = flowerById[fid];
    const box = f && f.art ? [52, 40, 152, 214] : FL.flowers[`${fid}_t3`] ? boxFor(fid) : [52, 40, 152, 214];
    svg = svg.replace(/viewBox="[^"]*"/, `viewBox="${box.join(" ")}"`)
      .replace(/\s(width|height)="[^"]*"/g, "");
    urlCache[k] = window.MM.svgUrl(svg);
    window.MM.preload(urlCache[k]);
    return urlCache[k];
  };
  // Silueta = isti crtež, crna 28 % (odluka b24: bez upitnika). Pečemo je u SVG (ne CSS filter),
  // jer filter na <img> u Godotu odgovara modulate — ovdje je samo brže za preglednik.
  JR.silhouetteUrl = (fid, tier) => {
    tier = tier || 3;
    const k = fid + "|" + tier;
    if (silCache[k]) return silCache[k];
    const base = decodeURIComponent(JR.flowerUrl(fid, tier).split(",")[1]);
    const sil = base.replace(/fill="(?!none)[^"]*"/g, 'fill="#000"').replace(/stroke="(?!none)[^"]*"/g, 'stroke="#000"')
      .replace(/fill:[^;"]+/g, "fill:#000").replace(/stroke:[^;"]+/g, "stroke:#000")
      .replace(/<linearGradient[\s\S]*?<\/linearGradient>|<radialGradient[\s\S]*?<\/radialGradient>/g, "")
      .replace(/url\(#[^)]+\)/g, "#000");
    silCache[k] = window.MM.svgUrl(sil);
    window.MM.preload(silCache[k]);
    return silCache[k];
  };

  // Livada sezone: 13 mjesta iz kita (x %, y %, veličina, indeks u rosteru, prag ★3).
  const SPOTS = {
    country_bloom: [[10, 55, 88, 3, 1], [26, 54, 88, 0, 1], [42, 55, 88, 1, 1], [58, 54, 88, 4, 1], [74, 55, 88, 2, 1], [90, 54, 88, 5, 1], [18, 40, 116, 0, 1], [50, 42, 116, 1, 1], [82, 40, 116, 2, 1], [12, 29, 136, 3, 1], [66, 28, 136, 4, 1], [88, 30, 136, 5, 1], [34, 26, 168, 5, 1]],
  };
  JR.spots = (sid) => SPOTS[sid] || SPOTS.country_bloom;

  /* ------------------------------------------------------------------ igrač (primjeri) */
  // flower: { tier 0..3, claim "ready"|"done"|"", isNew 0|tier, grown, stash, seeds, week }
  function F(tier, extra) { return Object.assign({ tier, claim: tier === 3 ? "done" : "", isNew: 0, grown: tier === 3 ? 3 : 0, stash: tier === 3 ? 1 : 0, seeds: tier ? 4 : 0, week: false }, extra || {}); }
  function fill(sid, tiers, extra) {
    const out = {};
    JR.season(sid).roster.forEach((r, i) => (out[r.id] = F(tiers[i] || 0, (extra || {})[r.id])));
    return out;
  }

  JR.PRESETS = {
    /* Nov igrač: prvi run gotov, vidio je djetelinu. */
    new: {
      label: "New player",
      coins: 120, seeds: 6, crystals: 0, active: "country_bloom",
      seasons: {
        country_bloom: { status: "active", meadow: 0, trophy: "" },
        frost_orchard: { status: "locked", req: { t3: 0, coins: 120 } },
        lantern_meadow: { status: "locked", req: { t3: 0, coins: 120 } },
        amber_canopy: { status: "locked", req: { t3: 0, coins: 120 } },
        rainpetal_hollow: { status: "locked", req: { t3: 0, coins: 120 } },
        moonlit_warren: { status: "theme" }, coral_tide: { status: "theme" },
        starfall_glade: { status: "theme" }, ember_fen: { status: "theme" },
        bloom_festival: { status: "event", phase: "off" },
      },
      flowers: Object.assign(
        fill("country_bloom", [1], { clover: { isNew: 1, seeds: 3 } }),
      ),
      festival: "off",
    },

    /* Srednji igrač: Country skoro gotova (2 kristala čekaju), Frost aktivna, Moonlit kupljen, festival traje. */
    mid: {
      label: "Mid player",
      coins: 4210, seeds: 70, crystals: 38, active: "frost_orchard",
      seasons: {
        country_bloom: { status: "open", meadow: 9, trophy: "" },
        frost_orchard: { status: "active", meadow: 2, trophy: "" },
        lantern_meadow: { status: "open", meadow: 0, trophy: "" },
        amber_canopy: { status: "locked", req: { t3: 23, coins: 4210 } },
        rainpetal_hollow: { status: "locked", req: { t3: 0, coins: 4210 } },
        moonlit_warren: { status: "owned", meadow: 4, trophy: "" },
        coral_tide: { status: "theme" }, starfall_glade: { status: "theme" }, ember_fen: { status: "theme" },
        bloom_festival: { status: "event", phase: "active" },
      },
      flowers: Object.assign({},
        fill("country_bloom", [3, 3, 3, 3, 2, 2], {
          clover: { grown: 14, stash: 3, seeds: 12 },
          daisy: { claim: "ready", grown: 1, stash: 1, isNew: 3, seeds: 9 },
          buttercup: { grown: 6, stash: 2, seeds: 7 },
          tulip: { claim: "ready", grown: 2, stash: 2, seeds: 5 },
          sunflower: { seeds: 4 },
          pumpkin: { isNew: 2, week: true, seeds: 6 },
        }),
        fill("frost_orchard", [3, 2, 1, 1, 0, 0], {
          frost_snowdrop: { claim: "ready", grown: 1, stash: 1, isNew: 3, seeds: 8 },
          ice_crocus: { seeds: 11 },
          silver_aconite: { isNew: 1, seeds: 2 },
          winter_camellia: { seeds: 1 },
        }),
        fill("lantern_meadow", [1], { dusk_firefly_grass: { seeds: 1 } }),
        fill("moonlit_warren", [3, 2, 1], { moon_moss: { grown: 4, stash: 0, seeds: 3 } }),
        fill("bloom_festival", [3, 3, 2, 1], {
          fest_ribbon_bell: { grown: 1, stash: 1 }, fest_confetti_daisy: { grown: 2, stash: 1 },
        }),
      ),
      festival: "active",
    },

    /* Pun Album: svih 8 sezona na ★3, sve nagrade uzete, livade pune; 9. sezona spremna za otključavanje. */
    full: {
      label: "Full album",
      coins: 18640, seeds: 212, crystals: 164, active: "ember_fen",
      seasons: {},
      flowers: {},
      festival: "after",
    },
  };
  // full: popuni programski
  (function () {
    const P = JR.PRESETS.full;
    JR.SEASONS.forEach((s) => {
      if (s.id === "rainpetal_hollow") { P.seasons[s.id] = { status: "ready", req: { t3: 55, coins: 18640 } }; return; }
      if (s.kind === "event") { P.seasons[s.id] = { status: "event", phase: "after" }; }
      else P.seasons[s.id] = { status: s.id === P.active ? "active" : s.kind === "paid" ? "owned" : "open", meadow: 13, trophy: "claimed" };
      s.roster.forEach((r, i) => (P.flowers[r.id] = F(3, { grown: 6 + ((i * 7) % 11), stash: (i * 3) % 5, seeds: 10 + i * 3 })));
    });
  })();

  JR.FEST_PHASES = {
    before: { label: "7 days before", row: "Bloom Festival — from Mar 18" },
    active: { label: "During festival" },
    after: { label: "After festival", note: "The festival flowers rest until next year. Your collection stays." },
    off: { label: "No festival" },
  };
})();
