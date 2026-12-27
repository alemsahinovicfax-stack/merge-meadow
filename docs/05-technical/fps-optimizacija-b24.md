---
type: tehnicko
status: aktivan
milestone: —
tags: [tehnicko, performanse, fps, build-24]
povezano:
  - performanse
  - greske-katalog
ai_sažetak: "FPS b24: kraći frejm bez vizuelne promjene — Home polje 5,2 → 2,0 ms glavnog threada (slojevi umjesto ponovnog crtanja: oblačić, kartica poklona, cvjetovi; ambijent −34 %), otvaranje polja ~20 ms kraće (save odgođen, cvijeće se ne gradi dvaput); A/B pod punim CPU-om, alati, otvoreno."
---

# FPS optimizacija — build 24 (2026-12-27)

Cilj: kraće vrijeme frejma, **bez ikakve vizuelne ili gameplay promjene**. Grana `claude/game-fps-opt-b656cb` (iz `claude/build24-integration`, `a483b75`). Roditelj: [[05-technical/_index|Tehničko]] · pravila: [[performanse]] · lekcija: [[05-technical/godot/greske-katalog|greske-katalog]] #132.

## Sažetak

| # | Izmjena | Commit | Dobitak (A/B, glavni thread, CPU 100 %) |
|---|---|---|---|
| 1 | Oblačić s poklonom: crtež u slojeve, njihanje = transform | `b4e7ebf` | Home polje −1,34 ms po frejmu |
| 2 | Kartica dnevnog poklona: sanduk i natpis u slojeve | `b53ac1b` | −0,75 ms |
| 3 | Ambijent sezone: zapamćeni indeksi, tipizirana petlja boja | `f1df108` | −34 % CPU-a ambijenta (≈ −0,2 ms; Home i run) |
| 4 | Cvjetovi polja: crtež u sloj „Art", njihanje bez crtanja | `b35a138` | puno polje −1,81 ms |
| 5 | Otvaranje polja: save odgođen kad je sezona već aktivna | `919c279` | −10 ms na tapu |
| 6 | Otvaranje polja: bez druge iste gradnje cvijeća | `f3ae575` | prvi frejm −5…−14 ms |

Ukupno: Home polje u mirovanju **5,2 → 2,0 ms** glavnog threada; otvaranje polja (tap → prvi frejm) **~70–88 → ~50–60 ms** s punim poljem. Izgled: sve slike piksel po piksel iste (24 + 14 + 40), ambijent bajt po bajt isti (MD5). GUT 555 / 555 poslije svake izmjene; povezani smokeovi OK.

## Uslovi mjerenja (važno za čitanje brojeva)

- HP laptop, AMD iGPU, GL Compatibility. **CPU je cijelo vrijeme bio 100 %**: vlasnik je igrao pregled igre (`--main-pack`) u prozoru, a radilo je još ~9 sesija; slobodno 1–2 GB RAM-a.
- Zato se cijeli frejm (ms) i kasni frejmovi ne mogu porediti preko dana. Za A/B je uvedena mjera **„main"**: ms glavnog threada od početka frejma do `RenderingServer.frame_pre_draw` (skripte, tweenovi, `_draw`). Ne uključuje GPU (koji dijelimo s vlasnikovom igrom), pa je stabilnija. A/B: stari ↔ novi fajl naizmjenično (krug 1 stari→novi, krug 2 novi→stari…), 3 kruga, medijan 5 blokova po 120 frejmova.
- Svi Godot procesi: van ekrana (`--position -12000,-12000`), `--audio-driver Dummy`, `APPDATA` na kopiji savea (Reduce motion isključen — inače se ništa ne njiše).
- Šum pod ovim opterećenjem: ~0,25–0,4 ms glavnog threada.

## Novi alati

| Alat | Šta daje |
|---|---|
| `perf_suite_bench.gd` · kolona `main` | prosjek / p99 / najviše ms glavnog threada po frejmu (bez GPU-a) |
| `perf_suite_bench.gd` · kolona `step` | ukupno / najviše ms sinhronog dijela akcije (otvaranje Ormara, tap, merge…) |
| `perf_suite_bench.gd` · `MM_DIAG=1` | ko se crta iznova po frejmu (signal `draw`), ko vrti `_process`, najviše tweenova |
| `fps_attrib_bench.gd` | gasi podstablo po podstablo (`process_mode`) i mjeri koliko ms glavnog threada nosi; `MM_STATE=home_field / home_idle / arena_field / run`, `MM_MAIN_ONLY=1` za brzi A/B, `MM_FULL_FIELD=1` (sva mjesta polja izrasla) |
| `fps_component_capture.gd` | slike oblačića, kartice poklona i cvjetova polja u zadanoj fazi animacije; `MM_COMPARE` poredi piksel po piksel, `MM_PARTS` bira dijelove |
| `ambient_cpu_bench.gd` | µs po kadru ambijenta (8 sezona, polje i run) + kontrolni zbir izlaza |
| `fps_spike_probe.gd` | sinhrono vrijeme i prvi frejm akcija sa skokom: polje (korak po korak), Ormar, karte sezona, stranice; `MM_PART`, `MM_FULL_FIELD=1` |

## Polazno stanje (perf_suite_bench, prije izmjena)

SubViewport 1080 × 1920, vsync isključen, CPU 100 %. `main` = ms glavnog threada (prosjek / p99 / najviše), `step` = sinhroni dio akcije (ukupno / najviše ms).

| Scenarij | frejm prosjek | p99 | najgori | main prosjek / p99 / max | step ukupno / max |
|---|---|---|---|---|---|
| hub_home_idle | 11,70 | 258,4 | 328,2 | 3,04 / 9,68 / 266,8 | — |
| swipe_pages | 6,92 | 24,5 | 160,4 | 0,90 / 13,8 / 63,9 | 160,7 / 23,0 |
| home_open_close | 13,34 | 93,9 | 829,6 | 6,06 / 45,7 / 824,7 | 126,3 / 50,1 |
| home_season_cards | 10,62 | 74,4 | 138,3 | 5,10 / 25,6 / 107,9 | 119,4 / 19,1 |
| home_field_idle | 12,71 | 89,4 | 232,5 | **5,16** / 7,32 / 132,4 | — |
| home_upgrades_sheet | 14,06 | 117,9 | 242,2 | 5,74 / 28,4 / 142,1 | 22,6 / 6,2 |
| home_wardrobe | 17,74 | 142,5 | 194,4 | 5,36 / 30,2 / 67,6 | 116,7 / **87,2** |
| journal_scroll | 11,47 | 62,3 | 299,3 | 5,97 / 20,8 / 295,6 | 139,8 / 9,4 |
| settings_open_close | 9,49 | 26,4 | 199,3 | 0,95 / 14,4 / 149,7 | 37,9 / 6,1 |
| arena_merges | 6,72 | 59,8 | 143,8 | 0,96 / 6,4 / 76,3 | 98,5 / 5,9 |
| run_play | 5,19 | 7,3 | 181,1 | 1,75 / 4,1 / 178,3 | 28,6 / 2,3 |
| run_play_starfall | 5,04 | 7,2 | 146,1 | 1,39 / 3,7 / 27,1 | — |
| ostale stranice (Camp, Arena, Journal, Shop, loot) | 4,3–8,4 | — | — | 0,3–1,1 | — |

`save_player_save()` pod ovim opterećenjem: prosjek 16 ms, najviše 93 ms. Najgori pojedinačni frejmovi (100–800 ms) su većinom zastoji cijelog laptopa (isti skokovi i na stranicama koje ništa ne rade), zato se porede `main` prosjek i `step`.

**Najveći trošak u mirovanju je Home polje** (5,2 ms glavnog threada dok se ništa ne dešava; ostale stranice 0,3–0,8 ms). `MM_DIAG=1`: 6,7 ponovnih crtanja po frejmu — oblačić s poklonom, kartica poklona, ambijent, cvjetovi (njihanje), Panel.

Atribucija Home polja (`fps_attrib_bench`, ukupno 4,16 ms): PipGiftBubble **1,40**, MeadowAmbient **0,93**, GiftChest **0,56**, Pip (Actor) 0,20; ostalo u šumu (~0,3).

## Izmjene (jedna po jedna, svaka svoj commit)

### 1. Oblačić s poklonom iznad Pipa (`pip_gift_bubble.gd`)

- **Uzrok:** njihanje (gore-dolje + nagib kutije) je pisano kao `_process` → `queue_redraw()`, a `_draw` je svaki frejm crtao sve: 3 diska, 2 nova `StyleBoxFlat`, trake, mašnu s AA linijom.
- **Izmjena:** crtež u dva `Node2D` sloja nacrtana jednom — oblačić s repićem (`Body`, njihanje = `position.y`) i kutija (`Box`, nagib = `rotation` oko centra). Strana (lijevo / desno od glave) i vrsta poklona precrtaju samo svoj sloj.
- **Brojevi:** glavni thread Home polja, A/B 3 kruga: stari 3,624 / 3,658 / 3,620 ms → novi 2,184 / 2,415 / 2,280 ms (**−1,34 ms**).
- **Izgled:** 24 / 24 slike identične (`fps_component_capture`: daily / comeback × lijevo / desno × 6 faza).

### 2. Kartica dnevnog poklona (`home_gift_card.gd`)

- **Uzrok:** isti obrazac — spreman sanduk se njiše ±4°, a cijela kartica (StyleBox kartice, tekstura sanduka, natpis „Gift") crta se iznova svaki frejm.
- **Izmjena:** sanduk i natpis su `Node2D` slojevi (kartica → sanduk → natpis → tačka obavijesti, isti redoslijed crtanja); njihanje = `rotation` sloja sanduka oko istog pivota. `chest_angle()` i pravila petlje (Reduce motion, skrivena kartica) isti.
- **Brojevi:** A/B 3 kruga (oblačić već ispravljen): stari 2,632 / 2,534 / 2,797 ms → novi 1,958 / 1,962 / 1,808 ms (**−0,75 ms**).
- **Izgled:** 14 / 14 slika identične (spreman / uzet / zaključan, sa i bez sjene, 5 faza njihanja). Tačka obavijesti je skrivena u slikama (svjetluca u shaderu po TIME).

### 3. Ambijent sezone (`season_ambient.gd`)

- **Uzrok:** `SeasonAmbient.append_frame` (Home polje i ambijent runa, svaki frejm) je za svaku česticu prolazio kroz svaki indeks mreže da doda pomak (`idx.append(base + v)`, do 1 728 indeksa po kadru) i kroz svaku boju vrha netipiziranom petljom (Variant). Atribucija je ambijentu davala ~0,9 ms, a čisti CPU bench (`ambient_cpu_bench`, headless) 0,6–2,2 ms po kadru po sezoni.
- **Izmjena:** pomaknuti indeksi se pamte po čestici i po pomaku (`_idx_from`; pomak se mijenja samo kad je neka ranija čestica nevidljiva, najviše 16 zapamćenih), pa ide jedan `append_array`; petlja boja ide kroz tipizirani `PackedColorArray`. Izlaz je bajt po bajt isti.
- **Brojevi:** `ambient_cpu_bench` (zbir 16 kadrova: 8 sezona × polje i run, minimum od 5 × 300 poziva), A/B 3 kruga: stari 8 479 / 8 486 / 8 262 µs → novi 5 373 / 5 570 / 5 596 µs (**−34 %**, ≈ −0,2 ms po kadru u prosjeku sezone). Kontrolni zbir 240 kadrova + mirni kadar po sezoni isti u svih 6 pokretanja (`1174ca0a…`).
- **Izgled:** isti nizovi tačaka / boja / indeksa (MD5), dakle isti crtež.
- **Odbačeno (faza 2):** čestica „kompajlirana" u tipiziranu klasu i formula `ambient_at` bez Dictionary-ja dala je još samo −10 % (5 460 / 5 305 / 5 442 → 4 825 / 4 942 / 4 878 µs, ~0,03 ms po kadru), a duplira CD-ovu formulu (`UiSeasons.ambient_at`, test parnosti s JS-om) koju bi svaka buduća izmjena morala mijenjati na dva mjesta. Test koji je to pokrivao (`test_season_ambient_fast`, 2 / 2) i kod su sačuvani van repoa; nije commitano.

### 4. Cvjetovi polja (`season_field_flower.gd`)

- **Uzrok:** `SeasonField` njiše sve cvjetove (`rotation` svaki frejm, ±3°). Cvijet je `Control`, a u Godotu 4.7 promjena `rotation` / `scale` / `pivot_offset` na `Control`u sama pozove `_draw` (#132) — pa je svaki cvijet svaki frejm pravio nov `StyleBoxFlat` sjene i crtao biljku (teksturu ili proceduralno).
- **Izmjena:** sjena + biljka su u internom prvom djetetu „Art" (`Node2D`, `use_parent_material` — sivi shader berbe i dalje važi, `INTERNAL_MODE_FRONT` — `get_children()` isti). Crta se jednom: na postavljanje mjesta, promjenu faze / sivila i promjenu veličine. Redoslijed crtanja isti: sjaj (`show_behind_parent`) iza, latice i iskrice spremnosti ispred.
- **Brojevi:** `fps_attrib_bench MM_STATE=home_field MM_FULL_FIELD=1` (sva mjesta polja izrasla), A/B 3 kruga: stari 3,989 / 4,121 / 3,929 ms → novi 2,069 / 2,256 / 2,283 ms (**−1,81 ms**).
- **Izgled:** 40 / 40 slika identične (Country Bloom i Ember Fen: kit / proceduralno, faze 1–3, sivo, tamno, znak spremnosti; po 4 poze njihanja / rasta / naklona), `max 0/255`.

### 5. Otvaranje polja: save bez čekanja (`seasons.gd`)

- **Uzrok:** `GameState.open_home_season_field()` → `set_active(id)` je **sinhrono pisao cijeli save** u frejmu tapa (10–15 ms pod opterećenjem, do 44 ms u najgorem). `field_open` / `field_id` se uopšte ne snimaju, a polje koje se otvara je skoro uvijek polje već aktivne sezone — na disku se ništa bitno ne mijenja.
- **Izmjena:** kad je sezona polja već aktivna, `set_active(…, save_now = false)` → `save_player_save_soon()` (0,5 s kasnije, u pozadinskoj niti; isprazni se na pauzi, izlazu i promjeni scene — isti mehanizam kao Arena i swipe sezona). Promjena aktivne sezone se i dalje snima odmah. Ostali pozivi `set_active` nepromijenjeni (zadano `save_now = true`).
- **Brojevi** (proba otvaranja, medijan 4 otvaranja po krugu, A/B 3 kruga): korak `gs_open` 10,2 / 10,7 / 11,0 → 0,1 ms; puno polje 29,7 / 10,3 / 9,5 → 0,1 ms.

### 6. Otvaranje polja: cvijeće se gradilo dvaput (`season_field.gd`)

- **Uzrok:** `SeasonField.apply_season` gradi sve cvjetove i odmah zakaže **još jednu istu gradnju** (`call_deferred`, za slučaj kad polje još nema veličinu). Druga gradnja briše i ponovo pravi sve cvjetove i zemlju u prvom frejmu polja.
- **Izmjena:** odgođena gradnja se preskače kad je prva bila potpuna, s istim granicama, istim uzgojem i fazama (`_roster_stash`) i **bez novog izraslog mjesta**. S novim mjestima ostaje staro ponašanje (gradi ponovo), pa logika animacije rasta ostaje ista. Njihanje je determinističko po indeksu, a `apply_reveal` ga sam pali — isti cvjetovi, iste poze.
- **Brojevi:** proba (`double_build`) potvrđuje da ostaju iste instance cvjetova. Puno polje (`MM_FULL_FIELD=1`), A/B 3 kruga: prvi frejm poslije otvaranja 52,5 / 35,7 / 38,4 → 38,7 / 28,2 / 30,2 ms; animirano otvaranje — poziv 44,8 / 33,7 / 36,8 → 29,2 / 28,8 / 23,9 ms (zajedno s izmjenom 5), prvi frejm 42,9 / 31,3 / 32,3 → 31,1 / 25,6 / 26,4 ms. Polje bez cvijeća (save vlasnika, Amber Canopy): prvi frejm 30,9 / 30,8 / 31,1 → 27,6 / 26,1 / 22,4 ms.
- **Ukupno otvaranje polja** (tap → prvi frejm, animirano): ~70–88 ms → ~50–60 ms s punim poljem.

## Poslije — cijela igra (`perf_suite_bench`, sve izmjene)

Isti bench kao polazno stanje, ali **neupareno** (drugo vrijeme dana): CPU je ovaj put bio ~97 % umjesto 100 %, pa su i nedirnute stranice malo brže (Shop, Camp, Arena: `main` −0,05…−0,3 ms, cijeli frejm −0,5…−4 ms). Mjerodavni su A/B brojevi iz izmjena gore; ova tabela pokazuje gdje se izmjene vide u cijeloj igri. `main` = ms glavnog threada po frejmu.

| Scenarij | frejm prosjek | main prosjek | main p99 | step ukupno / max |
|---|---|---|---|---|
| **home_field_idle** | 12,71 → 7,88 | **5,16 → 2,04** | 7,32 → 4,80 | — |
| home_open_close | 13,34 → 10,23 | 6,06 → 4,46 | 45,74 → 20,04 | 126,3 / 50,1 → 91,0 / 23,0 |
| home_season_cards | 10,62 → 8,18 | 5,10 → 2,95 | 25,56 → 10,94 | 119,4 / 19,1 → 132,7 / 19,7 |
| home_upgrades_sheet (na polju) | 14,06 → 9,07 | 5,74 → 2,10 | 28,41 → 5,50 | 22,6 / 6,2 → 26,8 / 7,1 |
| home_wardrobe (na polju) | 17,74 → 12,30 | 5,36 → 2,35 | 30,22 → 5,59 | 116,7 / 87,2 → 114,1 / 87,3 |
| hub_home_idle | 11,70 → 10,07 | 3,04 → 2,78 | 9,68 → 37,80 | — |
| hub_boot_5s | 13,05 → 11,46 | 3,51 → 3,08 | 43,82 → 40,98 | — |
| swipe_pages | 6,92 → 6,41 | 0,90 → 0,84 | 13,76 → 6,27 | 160,7 / 23,0 → 162,2 / 21,3 |
| journal_scroll | 11,47 → 8,41 | 5,97 → 4,43 | 20,82 → 16,56 | 139,8 / 9,4 → 152,7 / 6,6 |
| run_play | 5,19 → 4,38 | 1,75 → 1,43 | 4,12 → 3,71 | — |
| run_play_starfall | 5,04 → 4,03 | 1,39 → 1,20 | 3,73 → 3,39 | — |
| arena_merges | 6,72 → 5,57 | 0,96 → 0,72 | 6,44 → 4,46 | 98,5 / 5,9 → 85,7 / 5,0 |
| ostale stranice (Camp, Arena, Journal, Shop, loot, Settings) | 3,7–9,5 | 0,3–1,5 (≈ isto) | — | — |

- Na Home polju glavni thread pada s ~5,2 na ~2,0 ms u mirovanju (oblačić + kartica + cvijeće + ambijent), a isto se vidi u svemu što se dešava preko polja (Upgrades, Ormar, listanje karata).
- `home_open_close` (otvori / zatvori polje 6 puta): najgori korak 50 → 23 ms, ukupno 126 → 91 ms (izmjene 5 i 6).
- `home_wardrobe` step max 87 ms je i dalje tu — to je tab Pip skin (vidi Otvoreno).
- `save_player_save()` (mjereno u benchu): prosjek 16,2 → 12,8 ms, najviše 93 → 32 ms — isti kod, razlika je opterećenje.

**Run** (`run_perf_bench`, 4 sezone, neupareno, CPU ~99 %): prosjek 4,60–4,77 → 3,78–3,93 ms. Ambijent runa je jedini dirani dio (izmjena 3), ali bench je ovaj put trajao 58 s umjesto 122 s — laptop je bio slobodniji, pa razliku ne pripisujem izmjeni. Za ambijent važi A/B iz izmjene 3.

## Skokovi (`fps_spike_probe.gd`, sinhroni dio akcije i prvi frejm, CPU 100 %)

| Akcija | Sinhrono | Prvi frejm | Stanje |
|---|---|---|---|
| Otvori polje (animirano) | 34–45 ms → 24–29 | 31–43 → 26–31 | ispravljeno (5, 6) |
| Otvori polje, prvi put u sesiji | `set_u` 68–84 ms | 104–317 | otvoreno — prva gradnja polja / Pipa (vidi niže) |
| Zatvori polje | 17–24 | ~21 | nije dirano |
| Ormar (Looks) otvori | 6–16 | 32–35 (prvi put 92) | nije dirano |
| Ormar zatvori | save 12–16 ms | ~19 | otvoreno — pitanje za vlasnika |
| Ormar, tab Pip skin | `rebuild_grid` **80–91 ms** | 42–56 | otvoreno — redizajn Looks |
| Karte sezona (strelica) | 4–20 | 22–64 | nije vrijedilo |
| Stranica Shop | 27–61 | 56–67 | otvoreno — redizajn Shopa |
| Stranice Home / Journal / Camp | 12–26 | 11–29 | u redu |

## Šta nije vrijedilo (ili nije za ovu granu)

- **Ambijent „faza 2"** (čestica kao tipizirana klasa, formula bez Dictionary-ja): −10 % uz duplu CD formulu — odbačeno (vidi izmjenu 3).
- **Karte sezona:** `season_stage._apply()` za vrijeme zamjene karte (0,3 s) precrta ivicu kartice, ime i Pipa svaki frejm jer se pomiče `ox`. To je ~0,3 crtanja po frejmu samo tokom animacije; prelazak na pomak sloja bi dirao raspored cijele kartice. Nije vrijedilo.
- **`season_field._meadow_flowers()`** pravi niz svaki frejm (~0,1 ms) — u šumu.
- **`app_update` / `in_app_review` `_process`** — trivijalno.
- **Puni ambijent bez petlje po vrhu** (svaka čestica svoj `canvas_item` s transformom i `modulate`): moguće još ~0,1–0,2 ms, ali boja bi išla kroz `modulate` umjesto kroz vrh (rizik 1/255 razlike) — nije rađeno.

## Nalazi za sesiju „Optimizacija memorije, starta i paketa" (zapisano, nije mijenjano)

- `hub_load` 12,7 s pod opterećenjem; `hub_home_idle` main 3,0 ms zbog gradnje stranica u pozadini (ta grana je već prebacila susjedne stranice u thread).
- `UiStage.box` / `UiPopups._box` / `UiShopV2.box` / `UiWardrobe._box` prave nov `StyleBoxFlat` na svaki poziv (pozivaoci ga mijenjaju, pa keš nije trivijalan); `UiSettings.box` kešira.
- Prvo otvaranje polja u sesiji: `set_u` 68–84 ms + prvi frejm 104–317 ms (gradnja polja, Pip na livadi, atlas) — vjerovatno isti uzrok kao „upload Pip atlasa na glavnom threadu" iz njihove bilješke.

## Otvoreno

1. **Ormar, tab Pip skin: 80–91 ms** po promjeni taba (gradi kartice s rigom Pipa po skinu). Rješenje bi bio keš mreže po slotu (više memorije) ili gradnja kartica kroz više frejmova — sačekati redizajn Looks (`mock-shop-looks`).
2. **Ulazak na Shop: 27–61 ms** sinhrono — sačekati redizajn Shopa.
3. **`release_pip` 10–11 ms** na kraju otvaranja polja (Pip na livadi: poza, šetnja) — pada u frejm kad se animacija otvaranja završi. Nije istraženo do kraja.
4. **Save na glavnoj niti pri zatvaranju Ormara** (12–16 ms, do 93 ms) — isto rješenje kao izmjena 5 je moguće, ali tu se mijenja nešto što igrač bira (odjeća), pa je to odluka vlasnika.
5. **Tri smokea čekaju fiksno vrijeme** (`field_pip_life`, `field_pip_tap`, `daily_gift` G3) i padaju pod punim CPU-om i sa starim kodom (#115) — trebaju `SmokeWait.until`.
6. **`run_perf_bench`**: `SCRIPT ERROR` u `_breakdown` (run se završi dok bench mjeri, čvor je oslobođen) — postojeći bug bencha; ispisuje samo 2 od 4 PART reda.
7. Katalog: unos je **#132** (grana memorije koristi #128–#131); poruka commita `b4e7ebf` još kaže #128.

## Povezano

- [[05-technical/_index|← Tehničko]]
- [[performanse]] — pravila 20–22
- [[05-technical/godot/greske-katalog|greske-katalog]] — #132
- [[optimizacija-memorija-start-paket]] — memorija, start i paket (druga grana, isti dan)
