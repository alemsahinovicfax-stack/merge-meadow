---
type: dizajn
status: draft
milestone: M8
tags: [dizajn, kozmetika, shop, ormar, run, claude-design, e2, build-25]
povezano:
  - kozmetika-paket-3
  - dizajn-sljedeci-talas
  - cd-brief-kozmetika-2
  - wardrobe-cd-brief
ai_sažetak: "Claude Design brief za kozmetiku paket 3 (E2): novi slot Trail — 6 ukrasa pored staze u runu (Flower Arches 1500, Paper Lanterns 2000, Little Windmills 2000, Mushroom Rings 2500, Bunting Flags 2500, Crystal Posts 4000; 14 500 C), uvijek na desnom rubu, najviše jedan na ekranu, jedan crtež za svih 8 sezona, najviše jedan pokretni dio; plus ikona slota, pregled `trail` u Shopu i Ormaru; isporuka design_handoff_cosmetics_3/."
---

# Kozmetika paket 3: ukrasi pored staze (E2) — Claude Design brief

> Spec: [[kozmetika-paket-3]]. Pitanje vlasniku: Q15 ([[odluke-za-vlasnika]] D4). Brief mora biti na `master` grani (push) prije slanja CD-u.

## 0. Kako koristiti ovaj fajl

| Ko | Šta čita | Zašto |
|---|---|---|
| **Claude Design** | cijeli fajl + fajlovi iz § 6 | šta se crta, gdje stoji, šta je fiksno, isporuka |
| **Vlasnik** | § 1, § 3.1 (imena i cijene) i § 8 | odobrenje, prompt |
| **Agent (build 25+)** | § 3, § 7 | mapa „CD sloj → JSON + SVG“ |

## 1. Zašto

- Poslije paketa 2 coini opet nemaju svrhu. Simulacija kaže da prosječan igrač paket 2 završi oko 112. dana, a paket 3 bi mu trajao još ~12 dana ([[kozmetika-paket-3]] § 1).
- Pip, livada i Album već imaju svoje izglede. **Staza je jedino mjesto koje igrač gleda najviše, a ne može ga ukrasiti.**
- Samo izgled, samo coini: nikad ne krši Pillar 2.

## 2. Pravila koja ostaju FIKSNA

| Pravilo | Vrijednost |
|---|---|
| Valuta | samo coini; bez pravog novca, popusta, tajmera i „limited“ |
| Novi slot | **jedan**: `trail` (Ormar dobija 4. tab) |
| Gdje se vidi | samo u runu (level i Endless) i u pregledu u Shopu i Ormaru |
| Strana | **samo desni rub ekrana**; lijevo je traka napretka (`RAIL_RECT` x 24–140) |
| Okvir ukrasa | najviše **150 × 220 px** (baza 1080 × 1920), stopa dolje u sredini; cijeli okvir u x 918–1072 (staza 2 završava na x 910) |
| Na ekranu | najviše **jedan** ukras; prolazi otprilike svakih 7–11 s, brzinom tla |
| Sloj | iznad tla, staza i dekora sezone (ograda, busenje), **ispod** prepreka, pickupa, grma i Pipa |
| Pokret | najviše **jedan pokretni dio** po ukrasu (rotacija ili skala jednog sloja), petlja ≤ 3 s; bez čestica |
| Sezone | **jedan crtež po ukrasu za svih 8 sezona**; mora se vidjeti na tlu svake sezone |

## 3. Šta je novo

### 3.1 Stvari (prijedlog imena i cijena — vlasnik odobrava)

| id | Ime | Cijena | Opis (EN, ≤ 40) | Ideja crteža | Pokret |
|---|---|---|---|---|---|
| `trail_flower_arch` | Flower Arches | 1500 | Little flower arches along the lane. | mali luk od pruća obrastao cvjetićima | nema |
| `trail_paper_lanterns` | Paper Lanterns | 2000 | Paper lanterns sway beside the run. | drveni stub, 2 papirna lampiona na kuki | lampioni se njišu ±4°, 2 s |
| `trail_windmill` | Little Windmills | 2000 | Tiny windmills spin as you pass. | mala drvena vjetrenjača | krila: 1 krug u 3 s |
| `trail_mushroom_ring` | Mushroom Rings | 2500 | Fairy rings of spotted mushrooms. | krug od 5–6 tačkastih gljiva | nema |
| `trail_bunting` | Bunting Flags | 2500 | Festive flags cheer you along. | dva niska stupa i konopac sa 5 zastavica | zastavice ±6°, 1,2 s |
| `trail_crystal_post` | Crystal Posts | 4000 | Glowing crystals mark the way. | kameni stubić s 2–3 kristala | odsjaj (zvjezdica 0 → 1 → 0) svake 2 s |

Zbir je **14 500 C**. CD smije predložiti druga imena ili zamijeniti jednu ideju boljom u istom duhu (livada, ručno pravljeno, toplo).

### 3.2 Pregled u Shopu i Ormaru (nova vrsta `trail`)

- Isti kadar kao pregled `meadow` (staza runa aktivne sezone, bez Pipa), a ukras desno.
  - **Kartica** (210 × 150): jedan ukras, statičan.
  - **Pozornica** (1032 × 300): dva ukrasa na razmaku, kao u runu.
- Tap na pregled pusti pokret ukrasa jednom (≤ 1,5 s), kao potpis skina. Ne kupuje i ne oprema.
- Ukras bez pokreta (luk, gljive) na tap samo malo poskoči, kao postojeći `hop()`.

### 3.3 Ikona slota i tab

- Nova ikona `slot_trail.svg` u stilu `slot_meadow.svg` i `slot_album.svg`.
- Tab glasi **Trail**. Četiri taba moraju stati u širinu pozornice 1032.
- Prazno stanje: `No decor`. Poruka poslije izbora: `Runs show {title}`.

## 4. MORA / SMIJE / NE

**MORA:**
- svaki ukras prikazan na tlu **svih 8 sezona** (kadar runa 1080 × 1920, desni rub), uz pravu ogradu i dekor sezone;
- ukras nikad ne liči na pickup (sjeme, coin), grm ni prepreku sezone; nema teksta ni brojeva;
- boje mirnije od pickupa; odsjaj kristala manji i rjeđi od sjaja coina;
- svaki SVG u stvarnoj veličini (viewBox = okvir ukrasa), pokretni dio kao **zaseban SVG** s tačkom okretanja;
- Reduce motion: prva poza pokreta je i mirna poza (lampion uspravan, krila u „X“, odsjaj ugašen).

**SMIJE:**
- predložiti druga imena, boje i jednu zamjensku ideju;
- predložiti malu sjenu ispod stope (dio SVG-a);
- predložiti redoslijed u Shopu.

**NE:**
- ukras na lijevoj strani ili na stazi;
- više od jednog pokretnog dijela; čestice, svjetlo preko staze ili shader;
- 8 sezonskih verzija istog ukrasa;
- nagrade, sudari, zvuk.

## 5. Tehnička ograničenja

- Godot 4.7, GL Compatibility, slab Android.
- Ukras je `Sprite2D` iz SVG-a; pokretni dio je drugi `Sprite2D` (rotacija ili skala u `_process`).
- Budžet je **≤ +0,3 ms medijan** u `run_perf_bench` (A/B bez ukrasa).
- Dekor sezone u runu je proceduralan (`seasons_kit.json` → `kits.<sezona>.run.near`: npr. Country Bloom ima stubove ograde na x 62 i 1018, svakih 240 px). Ukras stoji ispred njega.

## 6. Fajlovi za čitanje (puna putanja u repou, grana `master`)

- `docs/06-production/build-23/cd-brief-kozmetika-3.md` — ovaj brief
- `docs/06-production/build-23/kozmetika-paket-3.md` — spec (pravila u runu § 4, podaci § 5)
- `game/data/cosmetics/cosmetics.json` (slotovi, `preview_kinds`, postojeće stvari)
- `game/data/seasons/seasons_kit.json` (`kits.<sezona>.run`: `ground`, `lane`, `laneEdge`, `near`, `obstacles`; `surfaces.run`: staze 270 / 540 / 810, širina 200)
- `game/scripts/visual/lane_background.gd` (slojevi runa: tlo, daljina, staze, rubovi, blizina, ambijent)
- `game/scripts/visual/ui_run.gd` (`LANE_WIDTH`, `lane_rect`, `RAIL_RECT`)
- `game/scripts/ui/item_preview.gd` (`_draw_meadow` — kadar pregleda koji se ponavlja)
- `game/scripts/visual/ui_wardrobe.gd`, `game/scripts/ui/wardrobe_sheet.gd` (tabovi: `tab_width`, `tabs_fill`)
- `game/assets/ui/wardrobe/slot_meadow.svg`, `game/assets/ui/wardrobe/slot_album.svg` (stil ikone slota)
- `game/assets/run/bush/bush_amber_canopy_back.svg` (grm u runu — ukras ne smije ličiti na njega)
- `design_handoff_seasons/design/Season Specs.dc.html`, `design_handoff_seasons/design/seasons_kit.js`, `design_handoff_seasons/README.md`
- `design_handoff_run/design/RunScreen.dc.html`, `design_handoff_run/README.md`
- `design_handoff_run_pickups/design/RunPickups.dc.html`, `design_handoff_run_pickups/README.md` (pickupi — ukras ne smije ličiti na njih)
- `design_handoff_wardrobe/design/Wardrobe.dc.html`, `design_handoff_wardrobe/design/ItemPreview.dc.html`, `design_handoff_wardrobe/design/Wardrobe Specs.dc.html`, `design_handoff_wardrobe/README.md`
- `design_handoff_shop_v2/design/ShopScreen.dc.html`, `design_handoff_shop_v2/design/ItemPreview.dc.html`

## 7. Isporuka

Zip `design_handoff_cosmetics_3/`:

- `design/TrailDecor.dc.html`
  - 6 ukrasa na kadru runa svih 8 sezona (desni rub, s pravom ogradom i dekorom sezone);
  - za svaki ukras pokret (početak / sredina / kraj) i mirna poza za Reduce motion;
  - jedan kadar s preprekama i pickupima, kao dokaz da se ukras ne miješa s njima.
- `design/ShopTrail.dc.html` — Shop Looks sa sekcijom Trail (kartice, oznaka NEW, `Need N more coins`) i pozornica pregleda; 1080 × 1920 i 1080 × 2400.
- `design/WardrobeTrail.dc.html` — Ormar s 4 taba, tab Trail (prazno `No decor`, izabran ukras, veo za nekupljene).
- `assets/trail/*.svg` — osnova i pokretni dio svakog ukrasa (viewBox = okvir).
- `assets/slot_trail.svg` — ikona slota.
- `godot/cosmetics_3_export.json`
  - zapis slota i 6 stvari za `cosmetics.json`;
  - zapisi za `trail_decor.json` (`base`, `part`, `part_pivot`, `anim`, `amp`, `period`, `size`, `foot`);
  - `strings_en` i `decisions`.
- `README.md` — § Odlučeno, § Šta se ne vraća, ideje van zadatka.

## 8. Prompt za CD (copy-paste)

```
Radimo treći paket izgleda za Merge Meadow (Godot 4.7, mobilni, 1080×1920 baza).
Pročitaj brief: docs/06-production/build-23/cd-brief-kozmetika-3.md (repo master),
pa sve fajlove iz njegove §6 (pune putanje).
Zadatak: novi slot Trail - 6 ukrasa koji povremeno prođu uz DESNI rub staze u runu
(Flower Arches, Paper Lanterns, Little Windmills, Mushroom Rings, Bunting Flags, Crystal Posts),
okvir najviše 150×220, jedan crtež za svih 8 sezona, najviše jedan pokretni dio po ukrasu,
mirna poza za Reduce motion. Plus ikona slota, Shop sekcija i Ormar tab.
Ukras ne smije ličiti na pickup, grm ni prepreku. Samo coini, bez snage.
Isporuka: zip design_handoff_cosmetics_3/ tačno po §7 (8 sezona, SVG osnova + pokretni dio,
JSON za cosmetics.json i trail_decor.json, strings_en i decisions, README).
```

## Povezano

- [[kozmetika-paket-3]] · [[dizajn-sljedeci-talas]] § 12 · [[cd-brief-kozmetika-2]] · [[wardrobe-cd-brief]]
- [[06-production/_index|← Produkcija]]
