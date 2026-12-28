---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, kozmetika, shop, ormar, run, trail]
povezano:
  - kozmetika-paket-3
  - cd-brief-kozmetika-3
  - kozmetika-2
  - odluke-za-vlasnika
ai_sažetak: "Build 24 · kozmetika paket 3: novi slot Trail — 6 ukrasa pored staze za coine (14 500 C), uvijek uz desni rub runa, najviše jedan na ekranu, razmak po pređenom putu, bez sudara i nagrade. Prva verzija arta je SVG iz scripts/art/trail_decor_gen.py (Claude Design je može zamijeniti po tabeli putanja); podaci u cosmetics.json + trail_decor.json; Shop, Ormar (4. tab) i pregled `trail` bez posebnog koda za slot."
---

# Kozmetika paket 3 (slot Trail) — podplan

> Spec: [[06-production/build-23/kozmetika-paket-3|kozmetika-paket-3]] (pravila u runu § 4, podaci § 5). Art brief: [[06-production/build-23/cd-brief-kozmetika-3|cd-brief-kozmetika-3]]. Grana `claude/b24-cosmetics-3` (iz `claude/b24-cosmetics` + spec iz `claude/design-next-wave-f58516`). Prethodni paket: [[kozmetika-2]].

## 1. Šta igrač dobija

| # | id | Ime | Opis (≤ 40) | Cijena | Pokret u runu | Reduce motion |
|---|---|---|---|---|---|---|
| 1 | `trail_flower_arch` | Flower Arches | Little flower arches along the lane. | 1500 | nema | isto |
| 2 | `trail_paper_lanterns` | Paper Lanterns | Paper lanterns sway beside the run. | 2000 | lampioni se njišu ±4° oko kuke, 2 s | uspravni |
| 3 | `trail_windmill` | Little Windmills | Tiny windmills spin as you pass. | 2000 | krila: krug u 3 s | krila u „X" |
| 4 | `trail_mushroom_ring` | Mushroom Rings | Fairy rings of spotted mushrooms. | 2500 | nema | isto |
| 5 | `trail_bunting` | Bunting Flags | Festive flags cheer you along. | 2500 | zastavice vijore ±6°, 1,2 s | mirne |
| 6 | `trail_crystal_post` | Crystal Posts | Glowing crystals mark the way. | 4000 | odsjaj 0 → 1 → 0 (0,6 s) svake 2 s | odsjaj ugašen |

**Zbir 14 500 C.** Samo coini, samo izgled (Pillar 2): look nosi samo `decor`, bez sudara, nagrade, brzine ili tajmera.

## 2. Pravila u runu (kako je urađeno)

| Pravilo (spec § 4) | Kod |
|---|---|
| Samo desni rub, centar x 995 (baza 1080), okvir ≤ 150 × 220 u x 918–1072 | `RunTrailDecor.CENTER_X`; okvir je centriran na 995 → x 920–1070 |
| Prvi poslije 1600–2400 px skrola, pa svakih 2800–4400 px | `FIRST_MIN/MAX`, `GAP_MIN/MAX`, vlastiti `RandomNumberGenerator` (test ga seeduje) |
| Najviše jedan na ekranu | jedan čvor, jedan ukras; ako razmak istekne dok je prethodni još vidljiv (vrlo visok ekran), sljedeći čeka da izađe |
| Kreće se s tlom | `run_controller._shift_world` → odmah poslije `Background.add_scroll` i `TrailDecor.add_scroll` (isti put, × širina / 1080 kao sloj „Near") |
| Sloj iznad tla, ispod World i Pipa | čvor `TrailDecor` u `run_scene.tscn` između `Background` (z −10) i `World` (z 0, crta se kasnije) |
| Bez sudara i nagrade | `Node2D` bez `Area2D` / kolizije, ne broji se nigdje |
| Pauza, Revive, kraj runa | sat pokreta ide samo u frejmu u kojem je stigao skrol — kad staza stoji, stoji i ukras |
| Reduce motion | ukras se pojavi, ali bez sata (`set_process(false)`): mirna poza iz fajla |
| Prvi run tutorijala | bez izuzetka u kodu |
| Ništa izabrano | `setup("")` → čvor nevidljiv, ništa se ne učitava |

Ukras **nema nijansu livade** (Moonbeam i ostale množe samo tlo): nosi svoje boje, kao što spec traži („jedan crtež za svih 8 sezona").

## 3. Shop, Ormar, pregled, save, analitika

- **Shop · Looks:** nova sekcija **Trail** ispod Albuma — dolazi iz slota u `cosmetics.json`, bez koda u Shopu. NEW i tačka na tabu Looks rade kao u paketu 2: `catalog_version` 2 → 3, ukrasi imaju `new_since: 3`.
- **Ormar:** četvrti tab **Trail** (ikona `slot_trail.svg`, zastavice); četiri taba staju u 1032 bez skrola. Prazno: `No decor`; poruka: `Runs show {title}`. Kao kod Meadowa i Albuma, tab pokazuje kupljene ukrase i link u Shop (veo nekupljenih je samo u Pip tabu).
- **Pregled `trail`** (`ItemPreview`): desni dio staze runa aktivne sezone u stvarnom rasporedu, uvećan da ukras zauzme ~86 % visine; ukras na x 995 kao u runu; bez Pipa. Tap pusti pokret jednom (≤ 1,5 s; krila pola kruga, lampioni i zastavice se smire, odsjaj jednom), i uz Reduce motion jer je odgovor na radnju; ukras bez pokreta (luk, gljive) na tap poskoči. Ne kupuje i ne oprema. Izbor u Ormaru pusti isti pokret na pozornici.
- **Memorija u Shopu:** Shop u hubu se gradi dok je igrač na Homeu, pa pregled (async) učitava SVG ukrasa tek kad je kartica blizu vidljivog dijela skrola — isto pravilo kao atlas Pipa ([[05-technical/godot/greske-katalog|katalog grešaka]] #120). Ormar učitava odmah.
- **Save:** ništa novo — `equipped["trail"]` i `owned` već postoje po slotu; stari save bez ključa = bez ukrasa.
- **Analitika:** ništa novo — kupovina ide kroz `Cosmetics.buy_with_coins` (zbir `s_look` i bilješka `look_buy` iz paketa 2).

## 4. Art — prva verzija i zamjena Claude Design artom

Sav art pravi `scripts/art/trail_decor_gen.py` (Python, bez Godota): SVG-ovi ukrasa, ikona slota i `game/data/cosmetics/trail_decor.json`. Ponovno pokretanje daje iste fajlove.

Stil: tinta `#2D3436` (vidi se na svijetlom tlu Frost Orcharda i Coral Tidea) i svijetle, mirne boje (vide se na tamnom tlu Starfall Gladea i Ember Fena); ništa zlatno ni žuto kao coin, bez teksta. Sjena je elipsa u samom SVG-u.

**Zamjena:** CD fajl **istog imena i istog viewBoxa** zamijeni naš. Pokretni dio ima **isti viewBox kao osnova** (crta se na isto mjesto i okreće oko `part_pivot`). Ako CD promijeni veličinu, pivot ili pokret, uskladi zapis u `trail_decor.json` (`size`, `foot`, `part_pivot`, `anim`, `amp`, `period`) — kod se ne mijenja. Import: `svg/scale=1.25` (kao grm u runu, oštro i na 1440 px širine).

| Fajl (`game/assets/…`) | viewBox | Stopa | Pivot | Čemu služi |
|---|---|---|---|---|
| `run/trail/flower_arch.svg` | 0 0 150 220 | 75, 210 | — | luk od pruća s cvjetićima |
| `run/trail/paper_lanterns_base.svg` | 0 0 150 220 | 46, 208 | — | stub s krakom |
| `run/trail/paper_lanterns_part.svg` | 0 0 150 220 | — | 108, 46 | dva lampiona na kuki (sway ±4°, 2 s) |
| `run/trail/windmill_base.svg` | 0 0 150 220 | 75, 208 | — | kula s krovom i vratima |
| `run/trail/windmill_blades.svg` | 0 0 150 220 | — | 75, 86 | 4 krila u „X" (spin, 3 s) |
| `run/trail/mushroom_ring.svg` | 0 0 150 150 | 75, 140 | — | krug od 7 ljubičastih gljiva na travi |
| `run/trail/bunting_base.svg` | 0 0 150 180 | 75, 172 | — | dva stupa i konopac |
| `run/trail/bunting_flags.svg` | 0 0 150 180 | — | 75, 74 | 5 zastavica (flutter ±6°, 1,2 s: donji krajevi idu lijevo-desno) |
| `run/trail/crystal_post_base.svg` | 0 0 150 220 | 75, 208 | — | kameni stub s 4 kristala |
| `run/trail/crystal_post_glint.svg` | 0 0 150 220 | — | 90, 44 | zvjezdica odsjaja (glint, 0,6 s od 2 s) |
| `ui/wardrobe/slot_trail.svg` | 0 0 128 128 | — | — | ikona taba Trail (stil `slot_meadow`) |

Poslije zamjene: `scripts/godot-import.ps1` (provjeri da `.import` ima `svg/scale=1.25`), pa GUT `test_trail_decor_catalog` i slike iz `cosmetics_3_capture`.

## 5. Tehnički plan

| Fajl | Izmjena |
|---|---|
| `data/cosmetics/cosmetics.json` | slot `trail` (order 40, pregled `trail`), `preview_kinds.trail`, 6 stvari, `catalog_version` 3 |
| `data/cosmetics/trail_decor.json` (novo) | crtež, pokret, veličina, stopa i pivot po ukrasu |
| `monetization/cosmetic_catalog.gd` | `SLOT_TRAIL`, `get_trail_decor_key`, `get_trail_decor(_def)`, `trail_decor_defs` (JSON jednom) |
| `visual/trail_decor_art.gd` (novo) | učitavanje (null = bez ukrasa), pokret dijela (`sway` / `spin` / `flutter` / `glint`), tap jednom, crtanje osnova + dio |
| `run/run_trail_decor.gd` (novo) | ukras u runu: razmak po putu, jedan na ekranu, desni rub, sat samo dok staza teče |
| `scenes/run/run_scene.tscn` | čvor `TrailDecor` između `Background` i `World` |
| `run/run_controller.gd` | `trail_decor.setup(...)` na startu, `add_scroll` uz tlo |
| `ui/item_preview.gd` | vrsta `trail` (desni dio staze, ukras, tap → pokret), lijeno učitavanje u Shopu, zajednički čekač blizine skrola |
| `visual/ui_wardrobe.gd` | `PREVIEW_KINDS` + `trail` |
| Shop, Ormar | bez izmjene: sekcija i tab dolaze iz `CosmeticCatalog.slots()` |

## 6. Testovi

- GUT `test_trail_decor_catalog` (6): slot (pregled, applies_to, `No decor`, poruka, ikona, 4. tab); 6 stvari, `new_since` 3, zbir 14 500, opisi ≤ 40, look samo `decor`; svaki ukras ima art u okviru ≤ 150 × 220, stopa i pivot u okviru, petlja ≤ 3 s, najviše jedan pokretni dio, sve se učitava; mirna poza; tap se vrati u mirnu pozu; nepoznat ukras ne crta ništa.
- GUT `test_trail_decor_spawn` (8, seedano): prvi na 1600–2400 px, razmak 2800–4400 px; na ekranu višem od razmaka drugi čeka da prvi izađe; pojavi se iznad ekrana i izađe dolje; okvir u x 918–1072, ne siječe staze ni traku napretka; bez opreme nema ukrasa; sat ide samo dok staza teče; Reduce motion i ukras bez pokreta nemaju sat.
- Smoke `run_trail_decor_smoke` (pravi run): pojava u roku od 8 s skrola (level i Endless), okvir i x na ekranu, bez kolizije, sloj između `Background` i `World` (svi čvorovi svijeta i Pip iznad), pauza zaustavi poziciju i sat pa nastavak pokrene, najmanje 3 ukrasa u ~30 s, ništa opremljeno = ništa.
- `shop_looks_v2_smoke` (pravi dodir) dobija korak 5b: sekcija Trail, NEW na 6 ukrasa, tap na pregled vjetrenjače pusti pokret i ne kupuje, kupovina Paper Lanterns u dva tapa oprema ukras, Crystal Posts sa 600 C = „Need N more coins".
- `wardrobe_smoke` dobija korak Trail: 4 taba bez skrola, `No decor`, samo kupljeni ukras i link u Shop, pregled vrste `trail` s učitanim ukrasom, izbor pusti pokret na pozornici, Close → `Runs show Paper Lanterns`.
- Izmijenjeni postojeći (broje katalog): `shop_open` i `meta_hub_flow` (21 kartica), `wardrobe` (22 stvari, demo 9 tabova), `test_cosmetics_catalog` (verzija ≥ 2).
- FPS: `cosmetics_3_bench` (MM_PART=run) — run bez ukrasa i sa svakim od 6, ukras skoro stalno na ekranu (najgori slučaj); MM_PART=hub — hub i Shop s paketom 3 i bez njega (`MM_PACK3=0`).

### 6.1 Rezultati (2026-12-25, HP laptop, opengl3, prozor van ekrana)

- **GUT:** 309 / 309 (prije paketa 295; +14 novih), 3039 asserta.
- **Smokeovi (`-Workers 1 -CleanSave`, 16 povezanih):** `run_trail_decor` (prvi ukras poslije 3,6 s u levelu i 3,2 s u Endlessu), `shop_looks_v2` (pravi dodir), `wardrobe`, `shop_open`, `shop`, `shop_nav`, `shop_cosmetic_buy`, `meta_hub_flow`, `text_clip_audit`, `touch_scroll`, `economy_balance`, `notify_dots`, `home_tab_news`, `iap_off`, `svg_source`, `pip_rig` — svi OK. Dva pala u prvom krugu i ispravljena: `run_trail_decor` (statički tip `RunTrailDecor` u `-s` skripti, katalog #46) i `wardrobe` (test je očekivao veo, a Trail tab kao Meadow / Album pokazuje samo kupljeno + link u Shop).
- **FPS A/B u runu** (`cosmetics_3_bench`, MM_PART=run, Country Bloom level 6, ukras na ekranu 99 % vremena = najgori slučaj; ~6 s po slučaju):

| Slučaj | Medijan | Prosjek | Draw calls | Teksture |
|---|---|---|---|---|
| bez ukrasa (prvi) | 3,77 ms | 5,28 ms | 51 | 22,7 MB |
| Flower Arches | 3,48 ms | 4,90 ms | 46 | 23,5 MB |
| Paper Lanterns | 3,52 ms | 4,51 ms | 49 | 23,8 MB |
| Little Windmills | 3,82 ms | 5,57 ms | 50 | 23,8 MB |
| Mushroom Rings | 3,34 ms | 4,88 ms | 47 | 23,4 MB |
| Bunting Flags | 3,71 ms | 4,38 ms | 49 | 23,7 MB |
| Crystal Posts | 3,77 ms | 5,70 ms | 51 | 23,8 MB |
| bez ukrasa (zadnji) | 3,42 ms | 4,47 ms | 47 | 23,2 MB |

  Najveća razlika medijana je Little Windmills, +0,22 ms naspram prosjeka dva mjerenja bez ukrasa (budžet +0,3 ms); ostali su u šumu. Teksture +0,3 do +1,1 MB (osnova + pokretni dio, `svg/scale=1.25`). Najgori frejmovi (120–470 ms) su i bez ukrasa (195 / 217 ms): mašina je bila opterećena drugim Godot procesima, pa ih ne treba čitati kao trošak ukrasa.
- **Memorija huba** (`MM_PART=hub`, isti save, paket 3 uključen / `MM_PACK3=0`):

| Mjerenje | S paketom 3 | Bez paketa 3 | Razlika |
|---|---|---|---|
| teksture poslije Homea (Shop izgrađen u pozadini) | 72,1 MB | 72,0 MB | +0,1 MB |
| teksture poslije Shopa (ulazak + skrol kroz Looks) | 97,7 MB | 95,1 MB | +2,6 MB |
| static poslije Shopa | 145,1 MB | 144,5 MB | +0,6 MB |

  Lijeno učitavanje radi: dok je igrač na Homeu, ukrasi ne zauzimaju ništa; tek skrol do sekcije Trail učita SVG-ove (6 × osnova + dio). Trzanje huba (najgori frejm, broj > 50 ms) nije uporedivo: mjerenje s paketom 3 je krenulo kad je bilo slobodno samo ~750 MB RAM-a (ispod pravila od 1 GB), pa je izgradnja Homea imala jedan frejm od 1014 ms; Shop i skrol su u istom rasponu kao bez paketa (187 / 208 ms naspram 376 / 167 ms). **Ponoviti hub mjerenje na mirnoj mašini** prije uploada.

## 7. Odluke za vlasnika

Preporuka je izabrana i rad je nastavljen; svaku je lako promijeniti.

1. **`catalog_version` 3, ne 2.** Spec je pisan prije paketa 2 (tamo piše „ide na 2"); paket 2 je već uzeo 2.
2. **Pozornica pregleda ima jedan ukras, ne dva.** Spec traži dva „na razmaku, kao u runu", ali razmak u runu je ≥ 2800 px, a pozornica pokriva ~260 px visine staze: dva ukrasa bi stala samo zbijena (što u runu nikad ne izgleda tako) ili umanjena. Pozornica zato pokazuje desni dio staze uvećan, s jednim ukrasom u stvarnom položaju (x 995).
3. **Zastavice vijore zajedno.** Pravilo „najviše jedan pokretni dio" i „svaka zastavica s pomakom faze" se ne slažu bez više dijelova ili shadera; urađeno je jedno vijorenje cijelog niza (nagib oko konopca). CD može predložiti drugačije.
4. **Lampioni: `sway` njiše dio oko kuke** (spec: „cijeli ukras oko stope"). Stub koji se njiše oko stope izgleda kao da pada; ukras bez dijela bi se i dalje njihao oko stope.
5. **Ukras ne prima nijansu livade** (Moonbeam, Peach Haze, Mint Morning): nosi svoje boje, kao što spec traži.
6. **Gljive su ljubičaste**, jer Amber Canopy ima narandžaste gljive u dekoru i prepreku „Panj s gljivama"; Paper Lanterns su papirni okrugli lampioni na drvenom stubu, za razliku od prepreke „Stub s fenjerom" u Lantern Meadowu.
7. **Prva verzija arta je naša** (SVG iz generatora), kao u paketu 2; CD je može zamijeniti po § 4.

## 8. Šta ostaje

- CD paket po [[06-production/build-23/cd-brief-kozmetika-3|cd-brief-kozmetika-3]] (zamjena po § 4) i CD izvještaj s FPS mjerenjem svake animacije.
- Mod za ljevake (K11), ako dođe: strana ukrasa se veže za stranu trake napretka (`RunTrailDecor.CENTER_X` → suprotna strana).
- `scripts/screen-matrix.ps1` (6 omjera) i `release-check.ps1` prije uploada, kao i za svaki build.

## 9. Slike (`docs/06-production/build-24/kozmetika-slike/`, nisu u gitu)

**Još nisu snimljene** (rad sačuvan 2026-12-25 prije snimanja). Skripta je spremna: `game/scripts/dev/cosmetics_3_capture.gd` (MM_PART `run` / `anim` / `shop` / `wardrobe` / `all`), prefiks `k3_`:

- `k3_1_run_<sezona>_<ukras>.png` — run u svih 8 sezona, ukras uz desni rub (provjera čitljivosti na tamnom i svijetlom tlu i razlike od prepreka);
- `k3_2_pokret.png` — svaki ukras: mirna poza + 4 trenutka pokreta;
- `k3_3_shop_trail_a/b.png`, `k3_3_shop_trail_c_need_coins.png` — Shop · Looks, sekcija Trail, NEW, „Need N more coins";
- `k3_4_ormar_trail_prazno/izabrano.png` — Ormar, tab Trail.

Komanda: vidi [[06-production/wip/b24-cosmetics-3|wip/b24-cosmetics-3]].

## Povezano

- [[06-production/build-23/kozmetika-paket-3|kozmetika-paket-3]] · [[06-production/build-23/cd-brief-kozmetika-3|cd-brief-kozmetika-3]] · [[kozmetika-2]] · [[06-production/build-23/odluke-za-vlasnika|odluke-za-vlasnika]] D4
- [[06-production/_index|← Produkcija]]
