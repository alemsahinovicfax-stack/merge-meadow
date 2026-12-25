---
type: sadrzaj
status: draft
milestone: M8
tags: [sezona, sezona-9, sadrzaj, ekonomija, cd-brief, build-26]
povezano:
  - ember-fen-trofej
  - dizajn-build-25
  - scope-i-granice
  - ekonomija-brojevi
  - design-pillars
ai_sažetak: "Prijedlog 9. sezone (2026-12-25, bez koda i bez izmjene pravog JSON-a): tri teme (Rainpetal Hollow — kiša poslije jeseni; Thistle Heights — vjetrovita visoravan; Willow Brook — potok pod vrbama), svaka sa 6 cvjetova (3× ★1, 2× ★2, 1× ★3), bilješkama za Journal i Pipovim klipovima. Preporuka: Rainpetal Hollow kao 5. besplatna sezona (8500 C + 55 Amber Magnolia), u buildu 26 poslije festivala. JSON prijedlog, spisak fajlova po uzoru na Ember Fen, CD brief i 8 pitanja za vlasnika."
---

# 9. sezona — prijedlog

> **2026-12-25, oblak.** Samo dokument. Pravi `seasons.json` i kit se ne mijenjaju.
> Kod je čitan na grani `claude/build23-integration` (`37c6ab9`), gdje je Ember Fen pušten kao 8. sezona.
> Prije rada: red u [[scope-i-granice]] i odluka vlasnika (§ 8).

## 0. Ukratko

- **Preporuka:** tema **Rainpetal Hollow** (kišna udolina), kao **5. besplatna sezona** poslije Amber Canopy.
  - Otključava se za **8500 C + 55 Amber Magnolia** (niz 2500/40 → 4500/45 → 6500/50 → 8500/55).
  - Prosječan igrač je otvori oko **47. dana**, casual oko 60., vješt oko 27. (§ 1).
- **Druga opcija:** ista sezona kao 5. tema za 10 000 C. Prosječan igrač do nje stigne tek oko 98. dana.
- **Kad:** build 26 (april 2027), poslije festivala (18. 3. – 7. 4.). Play kartica Major update ide poslije 8. 4., da se ne preklopi s karticom festivala ([[dizajn-build-25]] § 0.3).
- **Šta treba:** CD paket (18 cvjetova, polje, run, Arena, Level Path, 2 prepreke, grm, Pip klipovi), 3 muzičke teme i ambijent. Kod skoro ne treba: sezone su podaci (§ 6).

---

## 1. Brojke (simulacija iz zadatka, decembar 2026)

| Varijanta | Prosječan | Casual | Vješt | Novi sadržaj |
|---|---|---|---|---|
| **5. besplatna sezona** (8500 C + 55 ★3 Amber Magnolia) | ~47. dan | ~60. dan | ~27. dan | +13–17 dana |
| 5. tema za coine (10 000 C) | ~98. dan | — | — | +13–17 dana |

**Zašto besplatna:**
- Poslije Amber Canopy igrač danas nema sljedeći besplatni cilj. Ostaju teme za coine i kozmetika. Besplatna sezona zatvara tu rupu.
- Camp kartica „Next free season“ opet ima šta pokazati. Amber Magnolia dobija svrhu (`Kept · N / 55`).
- Kao tema za coine, većina igrača je ne bi vidjela prije 3. mjeseca igre.
- Pillar 2: oba načina su fer (coini se zarađuju igrom). Besplatna je velikodušnija.

**Šta nije u simulaciji:** stari igrači koji su već prodali Amber Magnolije moraju uzgojiti 55 novih. To je novi sadržaj, ne gubitak.

---

## 2. Tri teme

Pravilo izbora: tema se ne smije poklopiti s postojećih 8 po boji ni po mjestu. Postojeće su:
- pašnjak (Country Bloom), zimski voćnjak (Frost Orchard), sumrak s fenjerima (Lantern Meadow), jesenja šuma (Amber Canopy);
- noć i mjesec (Moonlit Warren), more (Coral Tide), zvjezdano nebo (Starfall Glade), močvara s vatrom (Ember Fen).

Ime sezone ima najviše 17 znakova (kao „Coral Tide Garden“). Ime cvijeta najviše 17 znakova: sa oznakom rijetkosti (build 24) red Journala ima 440 px za ime, a „Golden Oak Bloom“ (16 znakova) je 403 px.

### 2.1 A — Rainpetal Hollow (preporuka)

**Ideja.** Topla, svijetla kiša u udolini. Sunce probija kroz kišu. Lokve, veliko lišće, paprat. Poslije jeseni (Amber) dolazi kiša koja budi proljeće: godina se zatvara u krug.

- **Tagline (EN):** `Soft rain wakes the hollow.`
- **Mjesto (kit `place`, bs):** „Udolina poslije proljetne kiše: svijetlo zelena trava, lokve s krugovima, veliko lišće, paprat uz rub, sunce kroz rijetke kapi.“
- **Paleta:** svijetla sezona (tamni tekst `ink_field #1A1A14`). Nebo hladno sivo-plavo, tlo svježe zeleno, lokve plavo-zelene. Mora se jasno razlikovati od Frost Orcharda (srebrno-plavo, bijelo) i Country Blooma (toplo zeleno).
- **Motivi polja:** `puddles` (lokve s krugovima, postojeći `puddle` + `ripple`), `leaf_umbrellas` (veliko lišće, postojeći `pad`), `fern_edge` (paprat uz rub, postojeći `fern`).
- **Ambijent:** `rain` — kapi padaju (`motion: fall`, kao snijeg i lišće; novi oblik `drop`), krugovi u lokvama (`twinkle` + `ripple`). Najviše 18 čestica, kao Ember Fen.
- **Run:** materijal `rut` (mokra zemljana staza s tragovima točkova), daleko `puddles`, blizu `fern_edge`.
- **Prepreke:** `rain_barrel` (bure za kišnicu), `snail_stone` (kamen s pužem).
- **Pip na polju (2 klipa):** `rh_puddle` — Pip skoči u lokvu i prsne voda (novi fx `splash`); `rh_shake` — Pip se otrese od kapi (novi fx `raindrop`).

| Id | Ime (EN) | ★ | Bilješka za Journal (EN, ≤ 60 znakova) |
|---|---|---|---|
| `puddle_cress` | Puddle Cress | 1 | Grows wherever a puddle stays long enough to make friends. |
| `cloud_bluet` | Cloud Bluet | 1 | Tiny and blue, like a piece of sky that fell after the rain. |
| `drip_fern` | Drip Fern | 1 | Every frond ends in a drop that never quite falls. |
| `rain_lily` | Rain Lily | 2 | Waits all summer, then opens the day after the first rain. |
| `parasol_poppy` | Parasol Poppy | 2 | Pip hides under its petals when the shower gets heavy. |
| `prism_hydrangea` | Prism Hydrangea | 3 | Catches the sun after rain and spills a tiny rainbow. |

### 2.2 B — Thistle Heights

**Ideja.** Vjetrovita visoravan iznad oblaka. Vrijes, suhozid, kamene gomile koje pokazuju put. Sjemenke čička lete kao zmajevi.

- **Tagline (EN):** `Wind and heather on the high hills.`
- **Mjesto (bs):** „Visoravan u vjetru: ljubičasti vrijes, suhozid, kamene gomile uz stazu, sjene oblaka klize preko brda.“
- **Paleta:** svijetla. Ljubičasti vrijes, sivo-zeleno brdo, bijeli oblaci. Rizik: ljubičasta je blizu Lantern Meadowa (ali Lantern je tamna).
- **Motivi:** `heather_slopes`, `drystone_wall` (novi oblik), `cloud_shadows` (postojeći `cloud`).
- **Ambijent:** `thistledown` — paperje leti (`drift`, oblik kao Pipov `seedfluff`), velike sjene oblaka (`drift`, `cloud`).
- **Run:** `rut` (ovčija staza), daleko `cloud_shadows`, blizu `heather_edge`.
- **Prepreke:** `stone_cairn` (kamena gomila), `drystone_wall` (komad suhozida).
- **Pip na polju:** `th_wind` — vjetar podigne Pipove uši (fx `seedfluff`, postoji); `th_kite` — Pip drži sjemenku čička kao zmaja (novi fx `thistledown`).

| Id | Ime (EN) | ★ | Bilješka za Journal (EN) |
|---|---|---|---|
| `heather_sprig` | Heather Sprig | 1 | Paints the whole hill purple, one tiny bell at a time. |
| `cotton_grass` | Cotton Grass | 1 | Its fluffy tops wave at every cloud that passes by. |
| `gorse_bud` | Gorse Bud | 1 | Smells a little like coconut when the sun warms it. |
| `kite_thistle` | Kite Thistle | 2 | Lets its seeds fly off like kites on the hilltop wind. |
| `cloudberry_bloom` | Cloudberry Bloom | 2 | Grows so high up that clouds stop by for a rest. |
| `summit_edelweiss` | Summit Edelweiss | 3 | Pip climbed all morning just to say hello to it. |

### 2.3 C — Willow Brook

**Ideja.** Potok pod vrbama. Kamenje za prelaz, vretenca, grane koje vise do vode.

- **Tagline (EN):** `Willows lean over a quiet brook.`
- **Mjesto (bs):** „Potok pod vrbama: grane vise do vode, kamenje za prelaz, vretenca iznad trske, sunce treperi na vodi.“
- **Paleta:** svijetla. Zeleno-tirkizna voda, srebrno-zelene vrbe. Rizik: voda je već u Coral Tide i Ember Fen.
- **Motivi:** `willow_curtain` (novi oblik), `brook` (postojeći `ripple`, `glint`), `stepping_stones` (postojeći `pebble`).
- **Ambijent:** `dragonflies` — vretenca prelete (`streak`, novi oblik), lišće vrbe pada (`fall`, `leaf`).
- **Run:** `pebble` (kamenje za prelaz), daleko `brook`, blizu `willow_edge`.
- **Prepreke:** `willow_stump` (panj vrbe), `river_boulder` (oblutak).
- **Pip na polju:** `wb_dragonfly` — vretence sleti Pipu na nos (novi fx `dragonfly`); `wb_skip` — Pip baci kamenčić preko vode (fx `ring`, postoji).

| Id | Ime (EN) | ★ | Bilješka za Journal (EN) |
|---|---|---|---|
| `brook_cress` | Brook Cress | 1 | Keeps its roots in the stream and its leaves in the sun. |
| `water_mint` | Water Mint | 1 | Step on it by the water and the air smells fresh for hours. |
| `willowherb` | Willowherb | 1 | Its pink spires lean over the brook to watch the fish. |
| `kingcup` | Kingcup | 2 | Shines like a little gold cup left on the riverbank. |
| `meadowsweet` | Meadowsweet | 2 | Smells like honey and almonds when the evening is still. |
| `glasswing_orchid` | Glasswing Orchid | 3 | Dragonflies land on it and nobody can tell which is which. |

### 2.4 Poređenje

| | A Rainpetal Hollow | B Thistle Heights | C Willow Brook |
|---|---|---|---|
| Razlika od postojećih 8 | jasna (kiša, proljeće) | srednja (ljubičasta kao Lantern) | slaba (voda kao Coral i Ember) |
| Priča poslije Ambera | **jesen → kiša → proljeće** | nema veze | nema veze |
| Novi oblici u kitu | 1 (`drop`) | 2 (`drystone_wall`, `heather`) | 2 (`willow_curtain`, `dragonfly`) |
| Novi Pip fx | 2 (`splash`, `raindrop`) | 1 (`thistledown`) | 1 (`dragonfly`) |
| Ambijent zvuka (I2) | kiša — najlakši CC0 zvuk | vjetar — lako, ali može biti hladan | potok — lako |
| FPS rizik | kao snijeg u Frostu (`fall`, ≤ 18) | nizak | nizak |
| Rizik tona | kiša može djelovati tužno → zato sunce kroz kišu i duga na ★3 | — | — |

---

## 3. Izbor

**Preporuka: A — Rainpetal Hollow.**
1. Najjasnije se razlikuje od postojećih sezona.
2. Ima priču: Amber Magnolia „čuva zadnje toplo svjetlo godine“, a kiša budi novo proljeće. Camp cvijet za otključavanje je baš Amber Magnolia.
3. Najjeftinija je za art i kod: koristi postojeći `fall` (kao snijeg i lišće) i postojeće oblike `puddle`, `ripple`, `fern`, `pad`. Nov je samo oblik kapi.
4. Kiša je najlakši CC0 ambijent za I2 ([[plan-zvuka]]).

B i C ostaju kao kandidati za 10. sezonu ili temu za coine.

---

## 4. Puni sadržaj za Rainpetal Hollow

### 4.1 Tekstovi

| Gdje | Tekst (EN) |
|---|---|
| ime sezone | `Rainpetal Hollow` |
| tagline (Home, Journal, Camp) | `Soft rain wakes the hollow.` |
| imena cvjetova i bilješke | § 2.1 |
| Camp kartica (postoji, generička) | `Next free season` · `8500 coins` · `55 / 55 Amber Magnolia` |
| Play opis teme (Major update kartica, ≤ 80) | `A new free season: Rainpetal Hollow. Soft rain, six new flowers.` |
| What's new (≤ 500) | `New free season: Rainpetal Hollow! Grow six rain-loving flowers, from Puddle Cress to the shimmering Prism Hydrangea. Unlock it after Amber Canopy with coins and Amber Magnolias. 25 new levels, new music and a rainy meadow for Pip.` |

**Pip (bez novih rečenica u kodu):**
- Pip nema svoj dijalog po sezoni. Glas Pipa su bilješke u Journalu (build 24, `flower_notes.json`). U § 2.1 jedna bilješka spominje Pipa (Parasol Poppy), kao i u ostalim sezonama.
- Dva klipa na polju (`behaviors.json` → `field.season.by_season`):
  - `rh_puddle` — Pip skoči u lokvu, voda prsne (prop `splash`), Pip se nasmije. Cooldown 40 s.
  - `rh_shake` — kap padne Pipu na glavu, Pip se otrese od glave do repa (prop `raindrop`). Cooldown 50 s.
  - Reduce motion: samo pogled gore i treptaj (kao ostali sezonski klipovi, `reduce_motion: expr`).

### 4.2 Muzika (3 teme, kao svaka sezona)

| Id | Nivo | Raspoloženje | BPM (orijentir) |
|---|---|---|---|
| `rainpetal_hollow_home` | home | mirna, kapi kao marimba, toplo | ~66 |
| `rainpetal_hollow_arena` | arena | vesela, pizzicato kao kiša po listu | ~140 |
| `rainpetal_hollow_run` | run | lagan ritam, bez žurbe | ~64 |

Naslov u katalogu: `"title": "Spring Shower"`. Sintetizovane teme se prave kao do sada (`scripts/audio/season_songs.py`, `music_gen.py`); prave po [[plan-zvuka]].

### 4.3 Ambijent Homea (I2)

Ako I2 uđe u build 25: tiha kiša po lišću, bez grmljavine. Jača kako polje raste (pravilo iz [[plan-zvuka]] § 4).

---

## 5. JSON prijedlog (samo u ovom dokumentu)

### 5.1 `game/data/seasons/seasons.json` — novi red (besplatna varijanta)

```json
{
	"id": "rainpetal_hollow",
	"kind": "free",
	"order": 5,
	"display_name": "Rainpetal Hollow",
	"tagline": "Soft rain wakes the hollow.",
	"coins_cost": 8500,
	"t3_flowers_required": 55,
	"iap_product_id": "",
	"seed_type_ids": ["puddle_cress", "cloud_bluet", "drip_fern", "rain_lily", "parasol_poppy", "prism_hydrangea"],
	"roster": [
		{"id": "puddle_cress", "display_name": "Puddle Cress", "rarity": 1},
		{"id": "cloud_bluet", "display_name": "Cloud Bluet", "rarity": 1},
		{"id": "drip_fern", "display_name": "Drip Fern", "rarity": 1},
		{"id": "rain_lily", "display_name": "Rain Lily", "rarity": 2},
		{"id": "parasol_poppy", "display_name": "Parasol Poppy", "rarity": 2},
		{"id": "prism_hydrangea", "display_name": "Prism Hydrangea", "rarity": 3}
	],
	"thumbnail_path": "",
	"run_bg_path": "",
	"animal_skin_id": "",
	"obstacle_theme_id": "",
	"clear_rabbit_id": ""
}
```

Red ide **poslije `amber_canopy`**, a prije plaćenih tema. Redoslijed besplatnih sezona u igri određuje `order` (`SeasonCatalog.free_defs_sorted`).

**Varijanta tema za coine:** `"kind": "paid"`, `"order": -1`, `"coins_cost": 0`, `"t3_flowers_required": 0`, `"iap_product_id": "season_pack_rainpetal_hollow"`; red ide na kraj, poslije `ember_fen`.

### 5.2 `game/data/seasons/seasons_kit.json` — kostur reda u `kits`

```json
"rainpetal_hollow": {
	"id": "rainpetal_hollow",
	"name": "Rainpetal Hollow",
	"kind": "free",
	"order": 5,
	"phase": 2,
	"soon": true,
	"place": "Udolina poslije proljetne kiše: svijetlo zelena trava, lokve s krugovima, veliko lišće, paprat uz rub, sunce kroz rijetke kapi.",
	"palette": {
		"sky": ["#DCE8EC", "#E2EDEC", "#E8F2EA", "#EEF6E8"],
		"hill_far": "#C6DFC2", "grass": "#B5D9A6", "near": "#A9D39A",
		"puddle": "#9CC6CC", "ripple": "#E9F5F4", "leaf": "#6FAE7E", "leaf_light": "#8CC79A",
		"fern": "#5E9E70", "drop": "#7FA9B8", "sun": "#FFF3C4",
		"ink_field": "#1A1A14", "page": "#EEF6F2", "flower_out": "#2E3B3A"
	},
	"motifs": [
		{"id": "puddles", "name": "Lokve s krugovima", "how": "recept: puddle + ripple (postojeći oblici)"},
		{"id": "leaf_umbrellas", "name": "Veliko lišće", "how": "recept: scatter pad u dvije bočne zone"},
		{"id": "fern_edge", "name": "Paprat uz rub", "how": "recept: scatter fern uz donji rub"}
	],
	"ambient": {
		"id": "rain", "name": "Rijetke kapi i krugovi u lokvama", "n": 18,
		"layers": [
			{"motion": "fall", "n": 14, "shape": "drop", "size": [8, 14], "pal": ["#7FA9B8", "#9CC6CC"], "zone": [0, 0, 100, 80], "sec": 2.4},
			{"motion": "twinkle", "n": 4, "shape": "ripple", "size": [40, 70], "pal": ["#E9F5F4"], "zone": [8, 40, 84, 40], "sec": 1.6}
		]
	},
	"field": {"layers": "… CD (recept kao kod ostalih sezona) …"},
	"spots": "… 13 mjesta, isti raspored redova kao Amber (6 + 3 + 3 + 1) …",
	"camp": "… CD …", "shop": "… CD …",
	"arena": {"base": ["#D8E9E4", "#D2E4DE"], "layers": "… CD …", "combo": {"light": "#FFF3C4", "ring": "#9CC6CC"}},
	"run": {
		"ground": "#B5D9A6", "lane": "#C9B79A",
		"material": {"kind": "rut", "name": "Mokra zemljana staza"},
		"far": {"id": "puddles", "name": "Lokve uz stazu"},
		"near": {"id": "fern_edge", "name": "Paprat i veliko lišće uz rub"},
		"ambient": {"id": "rain", "n": 14}
	},
	"roster": [
		{"id": "puddle_cress", "display_name": "Puddle Cress", "rarity": 1, "art": ["res://assets/sprites/flowers/puddle_cress_t1.svg", "res://assets/sprites/flowers/puddle_cress_t2.svg", "res://assets/sprites/flowers/puddle_cress_t3.svg"]},
		{"id": "cloud_bluet", "display_name": "Cloud Bluet", "rarity": 1, "art": ["…_t1.svg", "…_t2.svg", "…_t3.svg"]},
		{"id": "drip_fern", "display_name": "Drip Fern", "rarity": 1, "art": ["…"]},
		{"id": "rain_lily", "display_name": "Rain Lily", "rarity": 2, "art": ["…"]},
		{"id": "parasol_poppy", "display_name": "Parasol Poppy", "rarity": 2, "art": ["…"]},
		{"id": "prism_hydrangea", "display_name": "Prism Hydrangea", "rarity": 3, "art": ["…"]}
	],
	"card_order": ["puddle_cress", "prism_hydrangea", "rain_lily", "cloud_bluet", "drip_fern", "parasol_poppy"],
	"price": null,
	"prev_free": "amber_canopy",
	"camp_flower": "amber_magnolia",
	"path": "… Level Path recept (CD): put od mokre zemlje, kamenje kao kapi …"
}
```

- Boje su orijentir za CD. Konačne daje CD paket, uz provjeru kontrasta (`ink_contrast_min`, kao ostale sezone).
- `"soon": true` dok sezona nije puštena (vidi se, ali se ne igra). Puštanje = `false` (kao Ember u buildu 23).
- Isti kit dobija još:
  - `bands.free` → dodati `rainpetal_hollow` (za temu: `bands.premium`);
  - `obstacles` → `rain_barrel` i `snail_stone` (`svg`, `body` [176, 150], `collar` [240, 52], kao Ember);
  - `strings_en.season_names` i `strings_en.flower_names` → nova imena;
  - `flowers` → 18 redova `<id>_t1..t3` (`season`, `rarity`, `tier`, `bytes`, `crop`, `path`), generiše alat;
  - `meta.seasons` → 9.

### 5.3 `game/data/journal/flower_notes.json` (build 24)

```json
"puddle_cress": "Grows wherever a puddle stays long enough to make friends.",
"cloud_bluet": "Tiny and blue, like a piece of sky that fell after the rain.",
"drip_fern": "Every frond ends in a drop that never quite falls.",
"rain_lily": "Waits all summer, then opens the day after the first rain.",
"parasol_poppy": "Pip hides under its petals when the shower gets heavy.",
"prism_hydrangea": "Catches the sun after rain and spills a tiny rainbow."
```

Najduža ima 60 znakova (Cloud Bluet), kao najduža postojeća bilješka u igri. Detalj cvijeta ih prikazuje u najviše 2 reda.

### 5.4 `game/data/pip/behaviors.json` → `field.season.by_season`

```json
"rainpetal_hollow": [
	{"anim": "rh_puddle", "prop": "splash", "cooldown_s": 40},
	{"anim": "rh_shake", "prop": "raindrop", "cooldown_s": 50}
]
```

Plus dva klipa u `data/pip/animations.json` (pogled `front`, `reduce_motion: expr`) i dva `fx_frames` u `data/pip/rig.json` (`splash`, `raindrop`), sa SVG-ovima u `assets/pip/fx/` i ogledalima u `data/svg_src/assets/pip/fx/` (`scripts/sync-svg-src.ps1`).

### 5.5 `game/data/audio/sounds.json` → `music`

```json
"rainpetal_hollow_home": {"file": "res://assets/audio/music/rainpetal_hollow_home.ogg", "source": "synth", "loop": true, "season": "rainpetal_hollow", "level": "home", "title": "Spring Shower"},
"rainpetal_hollow_arena": {"file": "res://assets/audio/music/rainpetal_hollow_arena.ogg", "source": "synth", "loop": true, "season": "rainpetal_hollow", "level": "arena", "title": "Spring Shower"},
"rainpetal_hollow_run": {"file": "res://assets/audio/music/rainpetal_hollow_run.ogg", "source": "synth", "loop": true, "season": "rainpetal_hollow", "level": "run", "title": "Spring Shower"}
```

`sec`, `bpm`, `lufs` i `db` upiše generator (`music_gen.py`, `--measure`).

---

## 6. Fajlovi koje treba dirati

Po uzoru na Ember Fen. Njegov sadržaj (kit, 18 cvjetova, polje, run, Arena, Level Path, muzika) je ušao prije squasha historije (`5eebecf`, 2026-11-11). Puštanje je bilo u buildu 23: `3e19dd1` (lokot, kit, smokeovi) i `e934ab6` (dokumenti). Spisak ispod je napravljen pretragom svih mjesta koja spominju `ember_fen` ili njegove cvjetove.

### 6.1 Podaci

| Fajl | Šta |
|---|---|
| `game/data/seasons/seasons.json` | novi red (§ 5.1) |
| `game/data/seasons/seasons_kit.json` | `kits`, `bands`, `obstacles`, `strings_en`, `flowers`, `meta.seasons` (§ 5.2) |
| `game/data/level_path/states.json` | `per_season.rainpetal_hollow` (`stone`, `passed`, `contrast`) |
| `game/data/pip/behaviors.json`, `animations.json`, `rig.json` | 2 sezonska klipa i 2 fx (§ 5.4) |
| `game/data/audio/sounds.json` | 3 muzičke teme (§ 5.5) |
| `game/data/journal/flower_notes.json` | 6 bilješki (build 24, § 5.3) |
| `game/data/svg_src/…` | ogledala novih Pip fx SVG-ova (`scripts/sync-svg-src.ps1`) |

### 6.2 Art (SVG + `.import` za svaki)

| Mjesto | Fajlovi | Ember Fen ima |
|---|---|---|
| `game/assets/sprites/flowers/` | `<id>_t1..t3.svg` × 6 = 18 | 18 |
| `game/assets/sprites/seasons/rainpetal_hollow/` | `obstacle_rain_barrel.svg`, `obstacle_snail_stone.svg` | 2 |
| `game/assets/run/bush/` | `bush_rainpetal_hollow_{back,back_v1,back_v2,front,front_v1,front_v2,leaf}.svg` | 7 |
| `game/assets/level_path/path/rainpetal_hollow/` | `_arch`, `_post`, `_pair_side`, `_pair_wide` | 4 |
| `game/assets/levels_endless/finish/` | `rainpetal_hollow_arch.svg`, `_post.svg` | 2 |
| `game/assets/levels_endless/obstacles/` | `rainpetal_hollow_pair_side.svg`, `_pair_wide.svg` | 2 |
| `game/assets/pip/fx/` | `splash.svg`, `raindrop.svg` | 1 (`ember.svg`) |
| `game/assets/audio/music/` | 3 OGG | 3 |

Poslije svakog novog SVG-a: `scripts/godot-import.ps1` i commit `.import` fajlova (CLAUDE.md, katalog #6).

### 6.3 Tabele u kodu po sezoni

| Fajl | Šta | Samo za |
|---|---|---|
| `game/scripts/visual/ui_home_field.gd:124-133` (`MEADOW_GROUND`) | boja livade | obje varijante |
| `game/scripts/ui/season_card_contrast.gd:14-33` (`mood_color`) | boja raspoloženja kartice | obje |
| `game/scripts/visual/ui_camp.gd:362-412` (`season_tint`, `sheet_season_tint`, `season_tint_edge`) | nova konstanta `SEASON_RAINPETAL` i `_EDGE`, dodati u `match` uz Frost / Lantern / Amber | besplatna |
| `game/scripts/visual/ui_arena_v2.gd:41` (`FIELDS`) | red za livadu Arene; iste vrijednosti kao `design_handoff_arena_v2/design/arena_v2_data.js` (zadnja kopija: `design_handoff_seasons/`) | obje |
| `game/scripts/visual/flower_crop_table.gd` | 18 redova; generiše `scripts/dev/flower_crop_gen.gd` | obje |
| `game/scripts/economy/seasons.gd:30-33` | lokot do puštanja: `LOCK_UNRELEASED_SEASONS = true`, `UNRELEASED_SEASON_ID = "rainpetal_hollow"` | obje (dok traje rad) |
| `game/scripts/monetization/monetization_config.gd:94, 183-190` | SKU `season_pack_rainpetal_hollow` | samo tema |
| `game/scripts/autoload/game_state_debug.gd:34-35` | debug preskok sljedeće besplatne (`DEBUG_SKIP_*`) — provjeriti da i dalje radi s 5 besplatnih | besplatna |

Logika otključavanja je već u podacima: `SeasonsDomain.can_unlock_free` (`seasons.gd:173-189`) čita `coins_cost`, `t3_flowers_required` i prethodnu besplatnu sezonu (`SeasonCatalog.previous_free_id`). Home tabovi (`season_stage.gd:182-188`) i Camp kartica idu iz `free_defs_sorted()`.

### 6.4 Generatori (repo `scripts/`)

| Alat | Šta |
|---|---|
| `scripts/art/flowers_gen.py` | 18 cvjetova (ako se crtaju generatorom, ne ručno) |
| `scripts/art/run_bush_gen.py` | 7 SVG-ova grma |
| `scripts/art/gen_season_kit_parity.mjs` + `game/test/unit/fixtures/season_kit_parity.json` | paritet kita i dizajna |
| `scripts/audio/season_songs.py`, `music_gen.py`, `music_report.py` | 3 sintetizovane teme |
| `scripts/analytics/b24_economy_sim.py:236-237` | dodati sezonu u `free_ids` (ili `paid_ids`) |

### 6.5 Testovi

| Test | Izmjena |
|---|---|
| novi `game/scripts/dev/rainpetal_hollow_smoke.gd` | kopija oblika `ember_fen_smoke.gd`: Camp ponuda, otključavanje (pravi touch), Play do polja, berba, tačka na tabu, Level Path, 4 nadogradnje, Journal, muzika Arene i runa, prepreke, plijen |
| `season_unlock_smoke.gd`, `season_home_smoke.gd` | 5 besplatnih sezona, 5 stranica u tabu Free |
| `season_kit_all_smoke.gd` | 9 kitova |
| `levels25_smoke.gd`, `levels_endless_smoke.gd`, `level_path_smoke.gd` | nova sezona u petlji |
| `audio_smoke.gd` | 3 nova id-a; budžet (`AUDIO_BUDGET_KB`) — vidi [[plan-zvuka]] |
| `game/test/unit/test_meadow_trophy.gd`, `test_analytics_v2.gd` | sezona u listi; analitika `check_seasons` |
| `test_coin_offers.gd` | samo za temu (SKU) |
| `text_clip_audit_smoke` | imena (najduže „Prism Hydrangea“, 15 znakova) i tagline |
| `screen-matrix.ps1` | polje, run, Arena, Journal na 6 omjera |
| FPS A/B | ambijent kiše na polju i u runu (≤ +0,3 ms medijan) |

### 6.6 Dokumenti

`scope-i-granice.md` (red), `changelog.md`, `docs/02-design/ekonomija-brojevi.md` (5. besplatna: 8500 / 55), pod-plan sezone (kao `build-23/ember-fen-trofej.md`), `store-listing-en.md` (Major update), `greske-katalog.md` ako nešto pukne.

---

## 7. CD brief (Claude Design)

**Paket:** „Sezona 9 — Rainpetal Hollow“. Rok: početak marta 2027 (poslije festivalskog paketa).

1. **Polje (Home)** — recept kita kao kod ostalih sezona (pojasevi neba, brda, lokve, veliko lišće, paprat). 13 mjesta za cvijeće. Svijetla stranica, tamni tekst, kontrast kao Amber.
2. **Kapi i krugovi** — novi oblik `drop` (kratka zaobljena kap, bez blura i alfe po pikselu). `ripple` postoji.
3. **18 cvjetova** (T1 pupoljak, T2 cvijet, T3 kristal bez krugova i iskrica, kao faza 1):
   - Puddle Cress — sitni bijeli cvjetići uz vodu;
   - Cloud Bluet — četiri mala plava latica;
   - Drip Fern — paprat s kapljicom na vrhu;
   - Rain Lily — bijelo-ružičast ljiljan na tankoj stabljici;
   - Parasol Poppy — mak čije latice liče na kišobran;
   - Prism Hydrangea (★3) — hortenzija čije latice prelaze u boje duge.
   - Oblik rijetkosti (build 24) se dodaje kodom, ne crta se.
4. **Run** — staza `rut` (mokra zemlja), daleke lokve, blizu paprat i lišće. Grm u 7 dijelova (kao `bush_ember_fen_*`).
5. **Prepreke** — `rain_barrel` (drveno bure s kapima na rubu), `snail_stone` (kamen s mirnim pužem). Puž je ukras, ne lik.
6. **Arena** — livada s lokvama, combo svjetlo toplo žuto (sunce kroz kišu).
7. **Level Path** — luk, stub, par prepreka (side, wide), kamenje staze; završni luk i stub za Endless.
8. **Camp i Shop** — trake 1032 × 318 i 1032 × 364 po receptu.
9. **Pip fx** — `splash` (prskanje vode) i `raindrop` (jedna kap) za klipove `rh_puddle` i `rh_shake`.
10. **Play slika** (Major update kartica) — 1920 × 1080 bez teksta: Pip pod listom-kišobranom na polju, Prism Hydrangea u prvom planu.

Pravilo projekta: poslije raspakivanja izmjeriti FPS svake animacije i napisati izvještaj na bosanskom.

---

## 8. Pitanja za vlasnika

| # | Pitanje | Preporuka |
|---|---|---|
| S1 | Tema: A Rainpetal Hollow, B Thistle Heights ili C Willow Brook? | **A.** |
| S2 | Besplatna 5. sezona (8500 C + 55 Amber Magnolia) ili 5. tema za 10 000 C? | **Besplatna.** Zatvara rupu poslije Ambera; ~47. dan umjesto ~98. |
| S3 | Cijena besplatne: 8500 / 55 (nastavak niza) ili blaže (npr. 8000 / 50)? | 8500 / 55. Simulacija je rađena za taj niz. |
| S4 | Kad: build 26 (april, poslije festivala) ili ranije? | Build 26. Festival zauzima art i Play karticu do 7. 4. |
| S5 | Imena cvjetova i bilješke (§ 2.1): odobriti ili mijenjati? | Odobriti; vlasnik može promijeniti bilo koje ime prije CD paketa. |
| S6 | Pip klipovi: lokva i otresanje? | Da. |
| S7 | Stari igrači koji su prodali Amber Magnolije: ikakav poklon? | Ne. Novih 55 je sadržaj; Camp ih od ažuriranja čuva (`Kept`). |
| S8 | B i C: čuvati za 10. sezonu / temu za coine? | Da, u ovom dokumentu. |

---

## Povezano

- [[ember-fen-trofej]] — kako je puštena 8. sezona
- [[dizajn-build-25]] — kalendar festivala i builda 26
- [[plan-zvuka]] — muzika i ambijent
- [[ekonomija-brojevi]] · [[scope-i-granice]] · [[design-pillars]]
- [[06-production/_index|← Produkcija]]
