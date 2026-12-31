---
type: tehnicko
status: draft
milestone: M8
tags: [ui-redesign, art, svg, png, import, astc, velicina-paketa, vram, shop, journal]
povezano:
  - _index
  - plan-ugradnje
  - fps-budzet-godot
  - vizuelni-jezik
  - shop-seasons
  - shop-looks
  - shop-boosters
  - journal
  - greske-katalog
ai_sažetak: "U5 · Art: alat redesign_bake.gd + redesign-bake.ps1 peče SVG art redizajna (ThorVG) u PNG po manifestu i upiše parametre uvoza; zajednički art (UI, fx, scena sezone za Shop i Journal, 157 slika) uvezen; ThorVG = pretraživač za svih 8 grupa; mjerenje svih grupa (662 slike, 161 Mpx, potvrđeno pravim uvozom ±4 %) pokazuje da AAB .ctex čuva deflate-om pa je i najgori slučaj 20,6 MB, a preporuka po grupi (ASTC 4×4 za velike scene, Lossless za UI i flower_bg jer Lossy briše zrake) je 13,7 MB od budžeta +25 MB — sve grupe mogu u talas 2; VRAM ekrana 1,9–8,8 MB, mali RAM pola. Review N-34–N-36 popravljen: nepoznat format obori pečenje, smoke poredi .import s manifestom i tabelom po grupi, zastarjele slike obore pečenje ili ih --prune briše, nečitljiv state.json čuvara = čekaj. N-43: jedan manifest = jedan out folder; pečenje se odbije kad se folderi preklapaju, a --prune briše samo slike svog manifesta."
---

# U5 · Art: pečenje i uvoz (izvještaj)

> Paket U5 iz [[04-experience/ui-redesign/plan-ugradnje|plana ugradnje]] § 6.3. Grana
> `claude/redesign-u5-32e2d8` (od integracije `6b9a851`). Datum 2026-12-29.

**Ukratko:** alat radi (manifest → PNG → `.import` → uvoz, headless), zajednički art je uvezen i učitljiv, ThorVG
crta kao pretraživač u svih 8 grupa. **Veličina nije problem:** AAB čuva `.ctex` deflate-om, pa je i najgori slučaj
(sve grupe i varijante u ASTC 4×4) 20,6 MB, a preporučeni izbor **13,7 MB od budžeta +25 MB** — sve grupe mogu u
talas 2. Format se bira po VRAM-u i kvalitetu: ASTC 4×4 HQ za velike scene (scena sezone, bina, pejzaž, stranica),
Lossless za UI, fx, Boosters i `flower_bg` (Lossy briše zrake). VRAM otvorenog ekrana 1,9–8,8 MB; mali RAM pola.

## Urađeno

### Alat

| Fajl | Šta radi |
|---|---|
| `game/scripts/dev/redesign_bake.gd` | headless peć: SVG (ThorVG, `Image.load_svg_from_string`, isto kao bench) → PNG po manifestu. Kadar u tačnoj veličini (root `<svg>` dobije cijele px + `viewBox` = kadar), spaja slojeve, izbacuje (`cut`) ili izvlači (`extract`, jedna slika po id-u) imenovane elemente, `crop`, `scale` / `width` / `height`, `trim` na vidljivi dio, `mask` (proziran dio iza kadra), stranice višekratnik `align`. Ne prepisuje PNG koji se nije promijenio (git ostaje čist). `--measure` mjeri svaku sliku u 5 formata, `--report` piše JSON, `--list` samo ispiše poslove |
| `scripts/redesign-bake.ps1` | peče (Godot headless, `--audio-driver Dummy`, privremeni APPDATA, čeka čuvara `ok_godot`), upiše parametre uvoza iz `_bake.json` u `.import` (novi fajl: kratak `.import`, postojeći: zakrpi `[params]` i obriše `.md5`, inače Godot ne uvozi ponovo), pa `--import` (do 2 prolaza, provjeri parametre i `.ctex`). Ne gasi tuđe Godote. `-RevertEolNoise` vrati `.import` fajlove kojima se promijenio samo kraj reda |
| `design/ui-redesign/bake/README.md` | format manifesta, `_bake.json`, pravila |
| `design/ui-redesign/bake/common.json` | zajednički art (dolje) |
| `design/ui-redesign/bake/_probe/*.json` | probni manifesti za mjerenje svih grupa (`"out": "-"`: peku se samo uz `-Out` u privremeni folder, nikad u igru) |
| `design/ui-redesign/bake/_probe/size_table.py`, `budget.py`, `thorvg_check.py` | tabela veličine iz izvještaja; preporuka → AAB po paketu i VRAM ekrana; poređenje Godot ↔ pretraživač |
| `game/scripts/dev/redesign_common_art_smoke.gd`, `game/test/unit/test_redesign_bake.gd` | smoke zajedničkog arta i GUT čistih funkcija alata (§ Testovi) |

Upotreba (paket peče svoju grupu svojim manifestom):

```powershell
.\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/seasons.json
```

```powershell
.\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/_probe/looks.json -Out $env:TEMP\probe -Measure -Report $env:TEMP\probe\m.json
```

### Popravke reviewa (N-34–N-36, N-43, 2026-12-29)

Review faze 1e (`review-bug-security.md` § 2e, `claude/review-bug-sec-e13111` @ `4078e2a`) je našao tri sitne
stvari u alatu. Popravljene su prije nego što paketi talasa 2 peku svoje manifeste:

| Nalaz | Šta je bilo | Sad |
|---|---|---|
| N-34 | nepoznat predložak (`"loseless"`) tiho je postajao ASTC; smoke je `.import` poredio samo sa `_bake.json`, koji piše isti alat | `import_error()`: nepoznato ime, `base` ili parametar (lista `KNOWN_PARAMS` uvoznika Godota 4.7) obori pečenje prije crtanja, jedna poruka po stavci. `import_params()` za nepoznato daje prazno, nikad ASTC. Smoke `.import` poredi i s vlastitom tabelom `POLICY` po tagu (§ Preporuka po grupi) i s predloškom koji manifest daje tagu (`PRESET_MEANS`, napisano u smokeu, ne uzeto iz alata). Nepoznat predložak u manifestu je pad |
| N-35 | puno pečenje dopunjavalo je stari `_bake.json`; PNG preimenovanog ili izbačenog arta ostajao je u AAB-u | puno pečenje (bez `--only`) pravi `_bake.json` iznova. PNG (ili `.png.import`) u `out` bez reda obori pečenje s listom slika; `--prune` (ps1 `-Prune`) ga obriše s `.import`, uvezenim fajlovima iz `.godot/imported` i praznim folderima. Ako je ijedna slika pala, `_bake.json` se ne piše i ništa se ne briše. Djelimično pečenje (`--only`) dopuni stari `_bake.json`. Smoke pada na svaki PNG u folderu koji nije u `_bake.json` |
| N-36 | greška pri čitanju `state.json` računala se kao dozvola | Godot samo uz izričito `ok_godot: true`. Nečitljiv, prazan ili upravo zamijenjen fajl znači „čekaj 15 s pa opet"; ispis kaže zašto se čeka (i `reserved_for`). Bez foldera čuvara (drugi računar): jedan red i bez čekanja. Privremeni APPDATA se briše u `finally`, i kad istekne `TimeoutSec` |
| N-43 (nastavak § 2e, poslije `db79c49`) | puno pečenje je zastarjelim proglašavalo svaki PNG ispod `out` koji nije u njegovom `_bake.json`. Kad je `out` jednog manifesta iznad foldera drugog paketa (npr. `game/assets/ui/redesign`), `-Prune` bi obrisao tuđe slike | dvije brave. **(1) Pečenje se odbije prije crtanja** (`overlap_errors()`; ništa se ne peče ni briše) kad je `out` isti kao, unutar ili iznad `out`-a drugog manifesta (isti folder manifesta ili isti poziv, uz `--out` je to `<out>/<group>`), kad je u samom `out`-u `_bake.json` drugog postojećeg manifesta, ili kad u podfolderu ili iznad `out`-a postoji bilo koji `_bake.json`. Nečitljiv `_bake.json` je greška (ne zna se čiji je); `_bake.json` manifesta kojeg više nema (preimenovan manifest) je u redu. **(2) Vlasnik slike:** `stale_pngs()` ne ulazi u podfolder sa svojim `_bake.json`, a `prune_pngs()` odbije sliku iza tuđeg `_bake.json` ili van foldera (`..`), pa `-Prune` tuđe ne briše ni kad bi (1) bila zaobiđena. Smoke `common` pada na tuđe pečenje unutar `common/`. README: „jedan manifest = jedan `out` folder; folderi ne idu jedan u drugi" |

Paket talasa 2 koji pravi svoj smoke po uzoru na `redesign_common_art_smoke` pravi i svoju tabelu `POLICY` (tag →
očekivani `compress/mode` / `high_quality`). `out` paketa je njegov folder pored `common/`
(`game/assets/ui/redesign/<grupa>`), nikad `game/assets/ui/redesign` sam (N-43).

### Zajednički art (`game/assets/ui/redesign/common/`)

Pečeno iz `common.json` (157 slika, 16,5 Mpx, 3,5 MB PNG na disku), uvezeno s `.import` (parametri iz manifesta):

| Dio | Slike | Veličina | Uvoz | Ko koristi |
|---|---|---|---|---|
| `ui/<vrsta>/<ime>.png` (trake, okviri kartica, uglovi, bedževi, pozadine kartica) | 46 | 1× (viewBox UI SVG-a je već u px igre), npr. okvir kartice 370 × 460 | Lossless (9-slice ostaje tačan) | svi paketi |
| `fx/<vrsta>/<ime>.png` (praskovi, konfete, iskre) | 54 | kao SVG, najveći `confetti_purchase` 720 × 720 | Lossless | svi paketi |
| `season_scene/<sezona>/back.png` (nebo + daleko + sredina + blizu, bez dijelova koji se miču) | 8 | 1016 × 680 | VRAM Compressed + HQ (ASTC 4×4 / BPTC) | U1 kartica sezone, U4 scena stranice i hero detalja |
| `season_scene/<sezona>/front.png` (rub, isječen na vidljivi dio) | 8 | ≤ 1016 × 680 | isto | U1, U4 |
| `season_scene/<sezona>/parts/<id>.png` (oblaci, lampioni, zrake, mjesec, …: svaki isječen, pomak u `_bake.json`) | 41 | po dijelu, najveći 848 × 680 | isto | U1 (`PartMotion`, animira samo kartica u fokusu), U4 |

Scena sezone je jedna za listu sezona (kartica 381 dp → 1016 px) i Journal (scena stranice 104 dp i hero
238 dp crtaju istu sliku umanjenu, bench k = 0,941), pa se ne peče dvaput. Kadar je `crop [2, 0, 1076, 720]`
SVG-a kartice (1080 × 720) na visinu 680: stranice višekratnik 4 bez razvlačenja. Dijelovi koji se miču su
izbačeni iz `back` / `front` (`cut`) i pečeni posebno (`extract`, s precima i `<defs>`, pa transform i gradijent
ostaju tačni); čestice sloja `fx` se ne peku (`SeasonAmbient` ih crta, ≤ 24).

`_bake.json` (jedan red po slici): `size`, `offset` (gornji lijevi ugao u kadru 1016 × 680), `canvas`, `scale`,
`import`, `params`, `tag`. Dio se postavi na `offset` u istom kadru kao `back`.

## ThorVG (Godot) ↔ pretraživač

Po jedan uzorak iz svake grupe, Godot 4.7 (ThorVG) protiv prve sličice iz `_sheet` PNG-a iste grupe (resvg,
isti izvor kao snimci mockupa), na istoj pozadini i u istoj veličini (`_probe/thorvg.json`,
`_probe/thorvg_check.py`).

| Grupa | uzorak | PSNR | pikseli razlike > 24 |
|---|---|---|---|
| `season_cards` | country_bloom, kartica 540 px | 42,2 dB | ≤ 2,5 % |
| `skin_stages` | classic, bina 240 px | 40,4 dB | ≤ 2,5 % |
| `flower_bg` | country_bloom `_season_t1`, 200 px | 46,1 dB | ≤ 2,5 % |
| `meadow_tint` | season_colors, scena 180 px | 44,7 dB | ≤ 2,5 % |
| `boosters` | merge_hint scena, 340 px | 32,7 dB | ≤ 2,5 % |
| `fx` | confetti_purchase, 170 px | 41,1 dB | ≤ 2,5 % |
| `ui` | badge_check, 210 px | 36,9 dB | ≤ 2,5 % |
| `journal` | book/corner_base, 190 px | 43,4 dB | ≤ 2,5 % |

![ThorVG ↔ pretraživač](u5-art-ref/thorvg.jpg)

Lijevo Godot, u sredini pretraživač, desno razlika (pojačana). **Sve grupe prolaze**: razlika je samo na
ivicama (antialiasing), nijedan oblik, gradijent ni boja ne nedostaje. Boosters ima najniži PSNR jer je
sličica visoka 226,7 px (pola piksela pomaka po visini), ne zbog crteža. SVG-ove i `_tools` nije trebalo
mijenjati.

## Veličina

### Kako je mjereno

- **Sve grupe talasa 2** su probno pečene u privremeni folder (ne commita se): `common.json` + `_probe/seasons.json`,
  `looks.json`, `boosters.json`, `journal.json` — 662 slike, 161 Mpx, s varijantama A (kako plan / spec
  predviđaju) i B / C (predloženo). Veličina pečenja = veličina prikaza (npr. kartica 381 dp → 1016 px, bina
  20:9 → 1008 × 1412, krilo pejzaža 534 × 1412, `flower_bg` 320 px).
- Svaka slika je izmjerena u 5 formata (`redesign-bake.ps1 -Measure`): **AAB** = deflate sadržaja `.ctex` (AAB sve
  fajlove čuva deflate-om; u današnjem AAB-u je 556 `.ctex` tako spremljeno), **VRAM** = w × h × bajtova po pikselu
  bez mipmapa (ASTC 4×4 i ETC2 RGBA 1 B/px, ETC2 RGB 0,5, ASTC 8×8 0,25, Lossless / Lossy se u memoriji raspakuju u
  RGBA8 = 4 B/px).
- **Provjereno pravim uvozom:** 8 uzoraka (scena, rub, zrake, okvir, konfete, pozadina cvijeta, bina, stranica) × 6
  formata uvezeno u Godot 4.7 (`.import` po formatu), `.ctex` iz `.godot/imported` deflate-ovan i upoređen s
  procjenom: **odnos 0,96–1,01 za sve**. (Prvo mjerenje je za prozirne slike bilo 1,1–2,1× premalo jer nije radilo
  `fix_alpha_edges` kao uvoz, #321; ispravljeno, sve izmjereno ponovo.) Plan je predlagao `--export-pack` prije /
  poslije; to bi tražilo uvoz svih 161 Mpx u projekt, a AAB nosi iste `.ctex` fajlove, pa je deflate `.ctex`-a ista
  mjera uz provjeru na uzorku.
- ASTC 8×8 se u uvozu ne može izabrati (#324); kolona je samo za poređenje.

### Tabela po grupi i formatu (MB, AAB / VRAM kad je sve učitano)

| Grupa / dio | n | Mpx | Lossless | Lossy 0,7 | **ASTC 4×4** | ETC2 | ASTC 8×8 |
|---|---|---|---|---|---|---|---|
| common / ui | 46 | 4,16 | **0,35** / 16,6 | 0,14 / 16,6 | 0,49 / 4,2 | 0,25 / 3,6 | 0,18 / 1,1 |
| common / fx | 54 | 1,12 | **0,18** / 4,5 | 0,09 / 4,5 | 0,17 / 1,1 | 0,13 / 1,1 | 0,06 / 0,3 |
| common / scena sezone: back | 8 | 5,53 | 0,39 / 22,1 | 0,08 / 22,1 | **0,73 / 5,5** | 0,24 / 2,8 | 0,27 / 1,4 |
| common / scena sezone: front | 8 | 3,38 | 0,69 / 13,5 | 0,26 / 13,5 | **0,52 / 3,4** | 0,36 / 3,4 | 0,18 / 0,8 |
| common / scena sezone: dijelovi | 41 | 2,29 | 0,13 / 9,2 | 0,08 / 9,2 | **0,17 / 2,3** | 0,12 / 2,3 | 0,06 / 0,6 |
| U1 / kartice A, 3 sloja (sky+far, mid+near, rim) | 24 | 19,06 | 1,37 / 76,2 | 0,46 / 76,2 | 1,55 / 19,1 | 0,85 / 19,1 | 0,56 / 4,8 |
| U1 / `flower_bg` 320 px | 168 | 17,20 | **7,05** / 68,8 | 0,87 / 68,8 | 9,00 / 17,2 | 3,18 / 8,6 | 2,59 / 4,3 |
| U1 / motivi kartica | 36 | 0,68 | 0,11 / 2,7 | 0,06 / 2,7 | **0,11 / 0,7** | 0,08 / 0,7 | 0,05 / 0,2 |
| U2 / bina B: back (vidljivi dio 1008 × 1412) | 9 | 12,81 | 0,91 / 51,2 | 0,26 / 51,2 | **1,26 / 12,8** | 0,51 / 6,4 | 0,54 / 3,2 |
| U2 / bina B: front (isječen) | 9 | 3,83 | 0,23 / 15,3 | 0,12 / 15,3 | **0,23 / 3,8** | 0,16 / 3,8 | 0,09 / 1,0 |
| U2 / pejzaž A: back + front, bez maske | 32 | 24,22 | 1,44 / 96,9 | 0,49 / 96,9 | 1,71 / 24,2 | 0,96 / 21,2 | 0,71 / 6,1 |
| U2 / pejzaž B: maska + isječen front + dijelovi posebno | 73 | 28,55 | 1,46 / 114,2 | 0,61 / 114,2 | 1,62 / 28,5 | 1,07 / 28,5 | 0,66 / 7,2 |
| U2 / **pejzaž C (L3 A)**: back maskiran iza kadra + front isječen | 32 | 18,01 | 1,17 / 72,0 | 0,43 / 72,0 | **1,21 / 18,0** | 0,77 / 18,0 | 0,50 / 4,5 |
| U3a / motivi Merge Hinta | 10 | 0,58 | **0,11** / 2,3 | 0,04 / 2,3 | 0,09 / 0,6 | 0,07 / 0,6 | 0,03 / 0,1 |
| U3a / ikone Loot Bursta 512 px | 3 | 0,79 | **0,53** / 3,1 | 0,25 / 3,1 | 0,41 / 0,8 | 0,32 / 0,8 | 0,12 / 0,2 |
| U4 / stranica A: cijela, 1 sloj po okviru | 3 | 5,30 | 0,21 / 21,2 | 0,06 / 21,2 | **0,27 / 5,3** | 0,15 / 5,3 | 0,12 / 1,3 |
| U4 / stranica B: pločica + vinjeta ¼ + komadi | 15 | 6,01 | 0,10 / 24,0 | 0,07 / 24,0 | 0,14 / 6,0 | 0,10 / 5,9 | 0,05 / 1,5 |
| U4 / zaglavlja (ornament 1032 × 200, amblem, traka) | 19 | 2,37 | 0,41 / 9,5 | 0,16 / 9,5 | **0,29 / 2,4** | 0,21 / 2,4 | 0,11 / 0,6 |
| U4 / kartice cvijeta 352 × 492 | 8 | 1,39 | 0,17 / 5,5 | 0,06 / 5,5 | **0,15 / 1,4** | 0,10 / 1,4 | 0,06 / 0,3 |
| U4 / portreti 680 px | 3 | 1,39 | 0,18 / 5,5 | 0,06 / 5,5 | **0,20 / 1,4** | 0,11 / 1,4 | 0,09 / 0,3 |
| U4 / jezičci, knjiga, razdjelnici, oznake | 61 | 2,65 | **0,32** / 10,6 | 0,15 / 10,6 | 0,28 / 2,6 | 0,19 / 2,6 | 0,13 / 0,7 |
| **Sve izmjereno (sa svim varijantama)** | 662 | 161,3 | 17,49 / 645 | 4,79 / 645 | 20,60 / 161 | 9,92 / 140 | 7,17 / 40,5 |

Podebljano = preporuka. Puni ispis po dijelu: `python design/ui-redesign/bake/_probe/size_table.py <izvještaj> --md`.

**Glavni nalaz:** i najgori slučaj (sve grupe, sve varijante, sve u ASTC 4×4) je **20,6 MB AAB-a**, ne ~77 MB kako je
procijenio plan (#323): ASTC blokovi ravnih vektorskih površina se u AAB-u jako pakuju (~0,05–0,13 B/px), a VRAM
ostaje 1 B/px. Zato format biramo po **VRAM-u i kvalitetu**, a ne po veličini paketa.

### Preporuka po grupi

| Grupa (paket) | Format | AAB MB | VRAM otvorenog | Zašto |
|---|---|---|---|---|
| UI i fx (common, svi) | Lossless | 0,53 | po komadu (okvir kartice 0,68 MB) | 9-slice tačan, oštre ivice; ASTC je u AAB-u veći (0,66) |
| Scena sezone (common: U1 kartica, U4 stranica i hero) | ASTC 4×4 HQ: back + front + dijelovi | 1,42 | **1,40 MB po sezoni** | uvijek otvorena; jedna slika za Shop i Journal. Kartice A (3 sloja) su 1,55 MB i ne dijele se s Journalom |
| Motivi kartica (U1) | ASTC 4×4 HQ | 0,11 | ~0,1 po sezoni | |
| `flower_bg` (U1) | **Lossless**, 320 px | 7,05 | 1–2 slike, 0,41 MB svaka | lijeno, na bini je jedna pozadina. Lossy briše zrake čak i na 0,95 (#322); ASTC je veći (9,0) a VRAM ovdje nije bitan; ETC2 (3,2) pravi trake na sjaju |
| Bina skina (U2) | ASTC 4×4 HQ, 2 sloja (back + isječen front), vidljivi dio 20:9 | 1,50 | 1,85 MB po skinu | |
| Pejzaž snimka runa (U2, L3 A) | ASTC 4×4 HQ, varijanta **C**: back maskiran iza kadra + front isječen, po krilu | 1,21 | 2,25 MB po sezoni | maska: dio iza kadra je proziran (AAB −0,5 MB, VRAM isti); isječen front: VRAM pola. B (dijelovi posebno) treba samo ako se dijelovi miču, a P6 kaže bez paralakse |
| Boosters (U3a) | Lossless | 0,64 | ≤ 3,1 | mali komadi; Merge Hint i Muncher su živi čvorovi (bez pečenja) |
| Stranica Journala (U4) | ASTC 4×4 HQ, 1 sloj po okviru (A), kao `NinePatchRect` (ukrasi u marginama, sredina se rasteže za više telefone) | 0,27 | 1,77 MB | B je manji u AAB-u (0,10), ali komadi uglova pokrivaju cijelu stranicu: Lossless 7,3 MB VRAM-a po okviru. Ako U4 bira B, uglove isjeći pojedinačno |
| Zaglavlja, kartice cvijeta, portreti (U4) | ASTC 4×4 HQ | 0,64 | ≤ 1,4 | veliki komadi: ×4 manje VRAM-a |
| Jezičci, knjiga, razdjelnici, oznake (U4) | Lossless | 0,32 | ≤ 1,8 | mali komadi |
| Nijanse livade (U2) | ne peče se | 0 | 0 | `LaneBackground` + modulate uživo |

### Budžet

| Paket | slika | Mpx | AAB MB |
|---|---|---|---|
| common (U5) | 157 | 16,5 | 1,95 |
| U1 Seasons | 204 | 17,9 | 7,16 |
| U2 Looks | 50 | 34,7 | 2,70 |
| U3a Boosters | 13 | 1,4 | 0,64 |
| U4 Journal | 94 | 13,1 | 1,24 |
| **Ukupno** | **518** | **83,5** | **13,7** |

**Odluka: sve grupe staju u budžet +25 MB i mogu u talas 2** (13,7 MB, AAB ~72,8 → ~86,5 MB). Ostaje ~11 MB za
art U3b (4 trake iz kruga 7, nije još mjeren), Golden okvir i nove sezone. Svaka nova sezona dodaje ~1,25 MB (scena
0,18 + `flower_bg` 0,88 + pejzaž 0,15 + sitno), svaki novi skin ~0,17 MB. Najveća stavka je `flower_bg` (52 %);
ako zatreba prostora: zrake i prsten kao jedan zajednički sprite koji se vrti (spec Seasons, red `flower_bg`) pa su
pozadine ravne, ili Basis Universal s RDO (pravi uvoz: pozadina cvijeta 39,6 KB umjesto 51,3 Lossless, −23 %;
scena −31 % prema ASTC-u; isti VRAM kao ASTC 4×4, ali transkodiranje pri učitavanju) — danas nije potrebno.

Basis Universal na pravom uvozu (KB po slici, `.ctex` je već zstd, deflate ne pomaže):

| Uzorak | ASTC 4×4 | Basis (UASTC) | Basis + RDO 1,0 | Lossless |
|---|---|---|---|---|
| scena back 1016 × 680 | 68,2 | 60,9 | 47,0 | 40,0 |
| bina 1008 × 1412 | 156,6 | 141,3 | 135,9 | 177,1 |
| stranica 1080 × 1636 | 90,3 | 74,6 | 73,7 | 74,2 |
| pozadina cvijeta 320 | 54,3 | 52,1 | 39,6 | 51,3 |

### VRAM otvorenog ekrana

Headless Godot (dummy renderer) ne broji teksture, pa `Performance.TEXTURE_MEM` ovdje nije izmjeren; VRAM je
izračunat tačno (w × h × B/px, bez mipmapa), što je i ono što `TEXTURE_MEM` zbraja za ove teksture. Mjerenje u
prozoru na telefonu ide uz F1 (`phone-perf-run.ps1`) kad ekrani postoje. Primjer: trenutna sezona Country Bloom +
sljedeća Frost Orchard (`_probe/budget.py`).

| Ekran | slika | VRAM MB (preporuka) | da je sve RGBA8 |
|---|---|---|---|
| Seasons lista (5 kartica: 3 vidljive ±1) | 67 | 7,8 | 31,1 |
| Seasons lista, mali RAM (samo 3 vidljive) | 32 | 4,0 | 15,9 |
| Pop-up sezone (scena + 2 pozadine cvijeta) | 14 | 1,9 | 5,2 |
| Looks: Pip bina (trenutni + sljedeći skin) | 4 | 3,0 | 12,2 |
| Looks: snimak runa (trenutna + sljedeća sezona) | 8 | 4,8 | 19,2 |
| Journal: stranica + scena (trenutna + sljedeća) + zaglavlja, jezičci | 44 | 8,8 | 23,6 |
| Journal: detalj cvijeta (hero + kartica + portret) | 15 | 3,5 | 14,0 |

Na desktopu je HQ uvoz BPTC (isto 1 B/px), pa laptop pokazuje iste brojeve.

**Mali RAM (D4, `LowRamMode.on()`, telefoni ≤ 3,2 GiB):**
- Seasons lista: učitane samo vidljive kartice (bez ±1), kartica koja izađe s ekrana pusti teksture (7,8 → 4,0 MB).
- Pop-up / sheet: kad sheet potpuno prekrije ekran (pravilo 5 ga sakrije), pusti i teksture ekrana ispod.
- Looks i Journal: samo trenutni skin / sezona / stranica; sljedeći se učita na početku ‹ › ili okreta stranice,
  po komadima (pravilo 12), ne unaprijed.
- `flower_bg`: samo pozadina na bini (0,41 MB).
- Pip atlasi: D1 / D2 kao do sada.

## Testovi

Sve headless, `--audio-driver Dummy`, privremeni APPDATA (pravi save nije diran), iza čuvara (`ok_godot`), jedan
Godot u isto vrijeme.

| Test | Rezultat |
|---|---|
| GUT cijeli (`res://test/unit`) uz novi `test_redesign_bake.gd` (13 testova: poravnanje na blok, `viewBox`, rezanje / izvlačenje po id-u s precima i `<defs>`, kadar u tačnoj veličini, `sub_image`, preseti uvoza, nepoznat predložak / parametar = greška (N-34), zastarjele slike i `--prune` na pravim fajlovima: `.import`, `.godot/imported`, prazni folderi, ništa van toga (N-35), `out_relation` / `manifest_out`, dva manifesta jedan iznad drugog u privremenom folderu: pečenje odbijeno iz oba smjera, zastarjele samo svoje, `--prune` na gornjem ostavi slike donjeg, `owner_dir` odbije tuđe i `..` (N-43), isti out i vlasnik `_bake.json`-a: svoj, tuđi, preimenovan manifest, nečitljiv (N-43), `re_escape`) | **747 / 747**, 11 542 asserta, 78 / 78 skripti učitano (N-43, na `2bd8bff`; poslije N-34–N-36 705 / 705, prije 703 / 703) |
| `redesign_common_art_smoke` (novi: svaka slika iz `_bake.json` postoji za `ResourceLoader`, `load()` daje teksturu tačne veličine, `.import` = `_bake.json` = `POLICY` po tagu = predložak iz manifesta, VRAM slike su višekratnik 4, nijedna slika nema mipmape, nijedan PNG u folderu bez reda u `_bake.json`, nijedno tuđe pečenje unutar `common/`) | OK, 157 slika (57 VRAM) |
| Smoke mora pasti (review N-34 / N-35): u `common` privremeno zastarjeli PNG, `"loseless"` za `fx` u manifestu i `.import` scene s `high_quality=false`, pa vraćeno | pada sa sve tri poruke (zastarjela slika, nepoznat import u manifestu, `.import` mimo `POLICY[season_scene.back]`) |
| Alat od početka do kraja u privremeni folder (7 koraka, 23 provjere): greška u kucanju u predlošku i nepoznat parametar; zastarjele slike (preimenovan i izbačen art); `--only`; pad jedne slike uz `--prune`; `--prune` | **23 / 23**: kucanje i parametar padaju prije ijednog upisa; zastarjele slike obore pečenje, a bez `--prune` se ništa ne briše; `--only` ih ne traži i čuva ostale redove; uz pad jedne slike `--prune` ne briše ništa i `_bake.json` ostaje isti; `--prune` briše PNG, `.import` i prazne foldere. Poslije N-43 isto 23 / 23; u koraku 6 sliku bez izvora sad dobije isti manifest koji je vlasnik foldera (ranije je to bio drugi manifest u isti `out`, što N-43 s pravom odbija) |
| Alat od početka do kraja za N-43 u privremeni folder (7 slučajeva, 15 provjera): dva manifesta, `out` jednog iznad `out`-a drugog; isti `out` u istom pozivu; pravi `common.json`; tuđe pečenje unutar `common/` | **15 / 15**: donji paket se ispeče; gornji uz `--prune` (manifest u drugom folderu) se odbije zbog tuđeg `_bake.json` ispod, slike donjeg su iste (veličina i vrijeme), gornji ništa ne napiše; kad su manifesti u istom folderu i donji se odbije (`out` unutar `out`-a drugog); isti `out` iz dva foldera u istom pozivu: odbijena oba, ništa pečeno; gornji premješten u svoj folder radi i `--prune` briše samo njegovu zastarjelu sliku; `common.json --list` prolazi provjeru; smoke `common` pada na privremeni podfolder sa svojim `_bake.json` (pa obrisan) |
| Čuvar (N-36): `Test-GateOnce` / `Wait-Gate` iz same skripte (AST) na lažnim `state.json` | 9 / 9: samo `ok_godot: true` (i s BOM-om) pušta; `false`, rezervacija za drugog, prazan fajl, pola JSON-a, nema polja, `"false"` kao tekst, fajl trenutno ne postoji = čekaj; `Wait-Gate` na nečitljivom fajlu čeka do isteka; bez foldera čuvara jedan red i bez čekanja |
| `svg_source_smoke`, `low_ram_atlas_smoke`, `hub_chrome_icons_smoke` (povezani: SVG izvor, mali RAM, ikone iz `assets/ui`) | OK (poruke „resources still in use at exit" su od ranije, nisu greška testa) |
| Alat od početka do kraja: `redesign-bake.ps1 -Manifest common.json` (peče, upiše `.import`, uveze, provjeri `.ctex`) | `REDESIGN BAKE OK 157 slika uvezeno`; drugi put ništa ne mijenja (PNG isti bajt po bajt, 0 `.import` izmjena). Poslije reviewa isto: puno pečenje pravi `_bake.json` iznova, a on je isti bajt po bajt; nema zastarjelih slika; skripta je pred `--import` sama sačekala čuvara (`ok_godot=False`). Poslije N-43 (na `2bd8bff`, prije toga `--import` zbog keša klasa) isto: provjera preklapanja prolazi na pravom `common.json` i `_bake.json`, a art, `.import` i `_bake.json` su isti bajt po bajt |
| Mjerenje svih grupa (`-Measure -Report`) | 662 slike, 161 Mpx, 400 s |
| Procjena ↔ pravi uvoz (8 uzoraka × 4 formata, deflate `.ctex` iz `.godot/imported`) | odnos 0,96–1,01 |
| ThorVG ↔ pretraživač (8 grupa) | 32,7–46,1 dB, razlika samo na ivicama (§ ThorVG) |

**Kvalitet pravog uvoza** (`.ctex` dekodiran, PSNR prema pečenom PNG-u preko bijele pozadine):

| Uzorak | Lossless | Lossy 0,7 | ASTC 4×4 | ETC2 |
|---|---|---|---|---|
| scena back 1016 × 680 | tačno | 43,3 | **63,9** | 34,8 |
| scena front (rub, proziran) | 83,2 | 41,5 | **53,1** | 40,8 |
| zrake svjetla (dio) | 82,1 | 64,2 | **73,9** | 47,8 |
| bina 1008 × 1412 | tačno | 38,7 | **56,1** | 34,2 |
| stranica 1080 × 1636 | tačno | 43,3 | **63,2** | 32,8 |
| pozadina cvijeta 320 | **tačno** | 34,5 (zrake nestanu) | 49,7 | 34,3 |
| konfete 720 | 86,6 | 45,7 | 54,1 | 45,0 |
| okvir kartice 370 × 460 (9-slice) | **86,3** | 40,2 | 23,1 | 36,7 |

ASTC 4×4 HQ drži 49,7–73,9 dB na svemu što je višekratnik 4; ETC2 je 32,8–47,8 dB (trake na sjaju, kao u FPS budžetu
§ 14.3). Okvir kartice (370 px, nije višekratnik 4) u ASTC-u pada na 23 dB jer ga uvoz skalira na 372 px — potvrda
pravila „VRAM slike višekratnik 4"; UI zato ostaje Lossless (`align` 1).

## Za katalog

Brojevi rezervisani za U5: #320–329. Predlog unosa za `docs/05-technical/godot/greske-katalog.md` (UZ prenosi):

**#320 — Promjena `[params]` u `.import` se ne uveze ponovo kroz `--import`**
- **Simptom:** `.import` kaže `compress/mode=2`, a `.godot/imported/*.ctex` je i dalje stari (npr. Lossless);
  `--import` ne prijavi ništa.
- **Uzrok:** headless `--import` uvozi ponovo samo kad se promijeni izvor (md5 u `.godot/imported/<ime>-<hash>.md5`)
  ili fali odredište. Editor na promjenu parametara uvozi sam; komandna linija ne gleda `[params]`.
- **Rješenje:** poslije izmjene `[params]` obriši pripadni `.md5` (to radi `scripts/redesign-bake.ps1`, i
  provjeri da `.ctex` postoji i da parametri odgovaraju, do 2 prolaza). Novi, ručno napisan kratak `.import`
  (`[remap]` importer/type + `[params]`) Godot poštuje od prvog uvoza.

**#321 — Procjena veličine prozirne teksture bez `fix_alpha_edges` je 1,1–2,1× premala**
- **Simptom:** mjerenje alata (`Image.compress` / `save_webp_to_buffer` u procesu) se slaže s pravim `.ctex` za
  neprozirne slike (odnos 1,00), a za prozirne je pravi `.ctex` veći: rim 1,2–1,4×, zrake svjetla 1,6–2,1×.
- **Uzrok:** uvoz s `process/fix_alpha_border=true` (pa i naš) oboji prozirne piksele uz ivicu bojom susjeda;
  takva slika se lošije pakuje.
- **Rješenje:** mjeri kao uvoz — `img.fix_alpha_edges()` prije kompresije (urađeno u `redesign_bake.gd`), i
  procjenu provjeri pravim uvozom na uzorku.

**#322 — WebP Lossy briše suptilne zrake i gradijente niskog kontrasta**
- **Simptom:** pozadina cvijeta (`flower_bg`, zrake na svijetlom krugu) u Lossy 0,7 izgubi zrake; ni 0,95 ih ne vrati
  (PSNR 33–36 dB na najgorim, zrake vidljivo nestanu).
- **Uzrok:** lossy WebP poduzorkuje boju (4:2:0) i izravnava blokove niskog kontrasta.
- **Rješenje:** za art sa zrakama / sjajem Lossless (mala slika, lijeno) ili VRAM Compressed + HQ (velika, uvijek
  otvorena). Lossy samo za fotografske / šumovite slike.

**#323 — AAB se ne procjenjuje po bajtovima VRAM-a**
- **Simptom:** plan je procijenio ~77 MB AAB-a za ~77 Mpx u ASTC 4×4 (1 B/px). Izmjereno: 161 Mpx svih grupa i
  varijanti u ASTC 4×4 = 20,6 MB AAB-a; preporučeni izbor 13,7 MB.
- **Uzrok:** AAB sve fajlove (i `.ctex`) čuva deflate-om, a ASTC / ETC2 blokovi ravnih vektorskih površina se jako
  ponavljaju. Za velike scene ovog arta je ASTC 4×4 u AAB-u ~0,05–0,13 B/px (pozadina cvijeta sa zrakama 0,5; VRAM
  uvijek 1 B/px), a Lossless WebP je često manji od ASTC-a.
- **Rješenje:** veličinu paketa mjeri deflate-om pravog sadržaja `.ctex` (`redesign-bake.ps1 -Measure`), VRAM
  posebno (w × h × B/px).

**#324 — ASTC 8×8 se u Godotu 4.7 ne bira po teksturi**
- **Simptom:** bench je pokazao da pejzaži podnose ASTC 8×8 (×16 manje VRAM-a), ali `.import` nema parametar
  bloka: `compress/high_quality=true` daje ASTC 4×4 (mobilni) / BPTC (desktop), `false` ETC2 / S3TC.
- **Uzrok:** veličina ASTC bloka je fiksna u uvozniku; `Image.compress(..., ASTC_FORMAT_8x8)` postoji samo u API-ju.
- **Rješenje:** ne treba — ASTC 4×4 u veličini prikaza staje u budžet (§ Veličina). Ako ikad zatreba manje
  VRAM-a: manja veličina pečenja ili Basis Universal (isti VRAM kao ASTC 4×4, ~10–25 % manji AAB).

**#325 — Alat s tihom rezervom i test koji poredi s izlazom istog alata** (review N-34)
- **Simptom:** greška u kucanju u manifestu (`"import": "loseless"`) daje ASTC umjesto Lossless; pečenje, uvoz i
  smoke prolaze.
- **Uzrok:** `PRESETS.get(ime, PRESETS["astc"])` je rezerva umjesto greške. Smoke je `.import` poredio sa
  `_bake.json`, a oba je napisao isti alat iz iste pogrešne vrijednosti.
- **Rješenje:** nepoznato ime ili parametar = pad. Test ima nezavisan izvor istine: tabelu očekivanja po grupi i
  značenje predložaka napisano u testu.

**#326 — Generator koji dopunjava stari izlaz ne briše izbačene stavke** (review N-35)
- **Simptom:** preimenovan SVG dobije novi PNG, a stari PNG, `.import` i red u `_bake.json` ostanu (i u AAB-u);
  testovi prolaze.
- **Uzrok:** puno pečenje je kretalo od starog `_bake.json`, a to treba samo djelimičnom (`--only`).
- **Rješenje:** puno pečenje iznova; PNG u folderu bez reda = pad ili `--prune`; smoke traži PNG-ove bez reda. Uz
  grešku bilo koje slike `--prune` ne briše ništa (inače bi obrisao dobar PNG stavke koja je pala).

**#327 — Provjera čuvara „otvorena na grešku"** (review N-36)
- **Simptom:** Godot krene iako čuvar kaže `ok_godot: false`, kad se `state.json` čita baš dok se piše.
- **Uzrok:** `catch { $ok = $true }`, a `Out-File` prvo isprazni fajl.
- **Rješenje:** sve što nije izričito `ok_godot: true` znači „čekaj": greška parsiranja, prazan fajl, nema polja,
  fajl trenutno ne postoji. Čuvar piše atomski (privremeni fajl, pa preimenovanje).

**#328 — Čišćenje „sve što nije moje" u dijeljenom folderu briše tuđe** (review N-43)
- **Simptom:** `-Prune` jednog paketa obriše slike drugog paketa kad je izlazni folder prvog iznad foldera drugog
  (ili su isti).
- **Uzrok:** „zastarjelo" je značilo „ispod mog foldera, a nije u mom spisku", a ne „moje, a više nije u spisku".
  Nijedno pravilo nije branilo da se izlazni folderi preklapaju.
- **Rješenje:** vlasništvo je izričito (`_bake.json` u korijenu foldera kaže čiji je), čišćenje ne ulazi u tuđi
  korijen, a alat odbije posao kad se folderi preklapaju, prije ijednog upisa. Test: dva manifesta, jedan iznad
  drugog, `--prune` na gornjem, slike donjeg ostaju.

## Za UZ

Za integraciju (UZ) i pakete talasa 2:

1. **Dijeljeni docovi** (U5 ih ne dira): `changelog.md` (red „U5 · Art: alat za pečenje SVG → PNG po manifestu,
   zajednički art Shopa / Journala, mjerenje veličine: preporuka 13,7 MB AAB-a od budžeta 25"), `CHECKPOINT.md`
   (U5 gotov; odluka o budžetu, § Veličina), `docs/04-experience/ui-redesign/_index.md` (link na ovaj izvještaj),
   `greske-katalog.md` (#320–328 iz § Za katalog), plan § 6.3 / § 8.6 (budžet: mjerenje pokazuje da je
   procjena od ~77 MB bila 5–10× previsoka).
2. **Commit nosi** samo U5 fajlove (§ Urađeno, plus `game/assets/ui/redesign/common/**` s `.import` i `_bake.json`).
   `project.godot`, `export_presets.cfg` i `redesign_bench_*.gd` nisu dirani. `.import` fajlovi kojima je uvoz u
   worktreeju promijenio samo kraj reda su vraćeni.
3. **`_bake.json` ide u paket**: `export_filter="all_resources"` izvozi i `.json` (u postojećem AAB-u su
   `data/cosmetics/cosmetics.json`, `data/seasons/seasons.json` iako nisu u `include_filter`). Čita se
   `FileAccess` / `JSON` (nema `.import`), slike samo `load()`.
4. **Paketi talasa 2** (U1, U2, U3a, U4): svaki pravi svoj manifest `design/ui-redesign/bake/<grupa>.json` (može krenuti
   od `_probe/<grupa>.json`, promijeniti `out` u svoj folder asseta i `import` po § Preporuka po grupi) i peče
   `.\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/<grupa>.json`. Scena sezone (kartica U1, scena
   stranice i hero U4) se **ne peče ponovo**: `assets/ui/redesign/common/season_scene/<sezona>/` (`back`, `front`,
   `parts/*`, pomaci u `_bake.json`).
5. **Svježi worktree:** prije prvog `--import` kopiraj `game/addons/admob/android/bin` i `ios/bin` iz glavnog
   checkouta (inače uvoz visi na preuzimanju), poslije uvoza `-RevertEolNoise` ili ručno vrati `.import` s
   promjenom samo kraja reda.
6. **Usput (nije U5):** uvoz u ovom worktreeju je napravio `.uid` za 6 skripti koje ga na integraciji nemaju
   (`scripts/dev/audio_burst_bench.gd`, `build24_home_capture.gd`, `build24_pip_gift_capture.gd`,
   `cosmetics_3_capture.gd`, `ui_redesign_capture.gd`, `test/unit/test_audio_voices.gd`). Nisu u U5 commitu; UZ
   može ih commitati uz vlasnika tih skripti, inače ih svaki uvoz pravi ponovo.
7. **Review N-34–N-36** (§ Popravke reviewa) je jedan commit na ovoj grani poslije `a0d551e`: samo alat, ps1,
   README, smoke i GUT; art, `.import` i `_bake.json` se nisu promijenili. U `review-bug-security.md` N-34–N-36
   mogu dobiti status „riješeno" s hash-om tog commita.
8. **Review N-43** (§ Popravke reviewa) je jedan commit na grani `claude/redesign-u5-n43`, napravljenoj od vrha
   integracije `2bd8bff`: opet samo alat, README, smoke, GUT i ovaj izvještaj; art, `.import` i `_bake.json` isti.
   Mora ući prije nego što paketi talasa 2 dodaju svoje manifeste.
   Prije njega je na grani zaseban commit `bcbe177`, koji iz `ba65ddf` uzima popravke integracije #241
   (`smoke-all` po krugu ima svoj folder) i `Get-GodotExecutable`. To nije U5 kod i integracija ga već ima.
