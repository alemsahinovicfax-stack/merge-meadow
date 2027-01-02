---
type: tehnicko
status: aktivan
milestone: —
tags: [tehnicko, performanse, fps, build-24]
povezano:
  - performanse
  - greske-katalog
ai_sažetak: "FPS b24: kraći frejm bez vizuelne promjene — Home polje 5,2 → 2,0 ms glavnog threada (slojevi umjesto ponovnog crtanja), otvaranje polja ~20 ms kraće; krug 2: Pip atlas bez rastera na glavnom threadu (start), prvo otvaranje polja 240 → ~110 ms, 6 smokeova bez fiksnog čekanja; krug 3: pečenje Arene van boot frejma (najgori 79–173 → 55–69 ms), postepena gradnja staze i livade (korak ≤ ~3–4 ms) za redizajn, shaderi provjereni; krug 4: skriveni oblačić i Pip rigovi stoje (Home main 0,36 → 0,27 ms), prva debela linija nije skupa (nije reprodukovano); krug 5: Pip rig čuva sagrađen pogled (prelaz hod ↔ stajanje 5–7 → ~2 ms, release_pip 9,4 → 5,4 ms, slike iste i za Pipa polja), arena_redesign_smoke sam postavlja sezonu, F3 na zasebnoj grani (vlasnik odobrio), review N-09 / N-10 popravljene; krug 6: perf_suite p99 s prozorom (cijela grana: Home main p99 13 → 3 ms), prvi frejm poslije release_pip nije sporiji; krug 7 (spojeni sljedeći build): pogled za hod Pipa unaprijed (prvi release_pip 7,8–10,6 → 4,5–7,0 ms), otvaranje polja bez osvježavanja skrivenog sheeta (sync_content 15,9 → 9,9 ms), livada susjednih karata unaprijed (swipe 15,4 → 4,9 ms), nove stavke b24 bez nalaza.; krug 8: Home i susjedi u threadu od _init autoloada (prvi frejm 9 → 1–2 s, Home 1,4–4,2 s ranije), sivi shader pod splashom; nalazi: Ormar 0,5–0,75 s na otvaranju polja, start runa 0,29 s, povratak u hub 0,25 s"
---

# FPS optimizacija — build 24 (2026-12-27)

Cilj: kraće vrijeme frejma, **bez ikakve vizuelne ili gameplay promjene**. Grana `claude/game-fps-opt-b656cb` (iz `claude/build24-integration`, `a483b75`). Roditelj: [[05-technical/_index|Tehničko]] · pravila: [[performanse]] · lekcije: [[05-technical/godot/greske-katalog|greske-katalog]] #132, #145–#149, #190–#194, #200–#203. Krugovi 2–5 (2026-12-27/28): [[#Krug 2 (2026-12-27)]], [[#Krug 3 — nalazi drugih sesija (2026-12-28)]], [[#Krug 4 — skriveni posao i prva debela linija (2026-12-28)]], [[#Krug 5 — stavke iz „Otvoreno" (2026-12-28)]], [[#Krug 6 — A/B s prozorom, prije spajanja (2026-12-28 navečer)]], [[#Krug 7 — spojeni sljedeći build (2026-12-29)]].

## Sažetak

| # | Izmjena | Commit | Dobitak (A/B, glavni thread, CPU 100 %) |
|---|---|---|---|
| 1 | Oblačić s poklonom: crtež u slojeve, njihanje = transform | `b4e7ebf` | Home polje −1,34 ms po frejmu |
| 2 | Kartica dnevnog poklona: sanduk i natpis u slojeve | `b53ac1b` | −0,75 ms |
| 3 | Ambijent sezone: zapamćeni indeksi, tipizirana petlja boja | `f1df108` | −34 % CPU-a ambijenta (≈ −0,2 ms; Home i run) |
| 4 | Cvjetovi polja: crtež u sloj „Art", njihanje bez crtanja | `b35a138` | puno polje −1,81 ms |
| 5 | Otvaranje polja: save odgođen kad je sezona već aktivna | `919c279` | −10 ms na tapu |
| 6 | Otvaranje polja: bez druge iste gradnje cvijeća | `f3ae575` | prvi frejm −5…−14 ms |
| 7 | Pip atlas kao posao visokog prioriteta (krug 2) | `407c6e5` | start: rasteri na glavnom threadu 3–4 → 0, najgori frejm 284–331 → 102–199 ms |
| 8 | Prvo otvaranje polja: sadnice i sivi shader unaprijed (krug 2) | `a879c31` | tap → kraj F2 236–241 → 99–124 ms (shader: frejm 42–106 ms u mirnom trenutku poslije starta) |
| 9 | Arena: pečenje sjemenki van boot frejma (krug 3) | `ff49105` | najgori frejm učitavanja Arene 79–173 → 55–69 ms |
| 10 | Postepena gradnja staze i livade Arene — API za redizajn (krug 3) | `956901b` | korak p95 2,7–3,0 ms umjesto jednog komada od 18–29 ms; igra još ide starim putem |
| 11 | Oblačić s poklonom: `_process` ugašen i na `READY` (krug 4) | `48862c6` | Home (polje zatvoreno) main 0,36 → 0,31 ms |
| 12 | Skriveni Pip rigovi: AnimationPlayeri i IdleDetail stoje (krug 4) | `b82e57c` | Home main 0,31 → 0,27 ms (ukupno −23 %) |
| 13 | Pip rig čuva sagrađen pogled (krug 5) | `4ac74f2` | `release_pip` 9,4 → 5,4 ms; prelaz hod ↔ stajanje 5–7 → ~2 ms |
| 14 | Pogled za hod Pipa polja unaprijed (krug 7) | `71542c0` | prvi `release_pip` 7,8–10,6 → 4,5–7,0 ms; gradnja 8 ms u mirnom frejmu |
| 15 | Otvaranje polja: skriven Boosts sheet i isti stilovi se ne diraju (krug 7) | `c2eafbd` | `sync_content` 15,9 → 9,9 ms; `home_open_close` p99 51,6 → 28,6 ms |
| 16 | Karte sezona: livada susjeda unaprijed (krug 7) | `b5544b3` | swipe na novu sezonu 15,4 → 4,9 ms |
| 17 | Hladan start: Home i susjedi u threadu od `_init` autoloada (krug 8) | `79c963d` | prvi frejm 8,9–9,0 → 0,9–2,0 s; do prvog frejma Homea −1,4…−4,2 s (vlasnik, čist, D4) |
| 18 | Sivi shader polja u prvom frejmu, pod splashom (krug 8) | `355f470` | frejm 41–86 ms na ~1,3 s poslije Homea: 6 / 6 → 0 / 6 startova; prvi frejm +48–73 ms crtanja |

Testovi i alati (krug 2): smokeovi bez fiksnog čekanja `ae40b64`, `run_perf_bench` `e38856b`, `restore_save` čeka pozadinski save `aca1e5f`.

Ukupno (krug 1): Home polje u mirovanju **5,2 → 2,0 ms** glavnog threada; otvaranje polja (tap → prvi frejm) **~70–88 → ~50–60 ms** s punim poljem. Izgled: sve slike piksel po piksel iste (24 + 14 + 40), ambijent bajt po bajt isti (MD5). GUT 555 / 555 poslije svake izmjene; povezani smokeovi OK.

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
| Otvori polje, prvi put u sesiji | `set_u` 68–84 ms → ~2 | 104–317 → tap…F2 99–124 ukupno | ispravljeno (krug 2, izmjena 11) |
| Kraj otvaranja polja (`release_pip`) | 9,4 → 5,4 (medijan; prvi put u procesu gradnja, 9–15) | 17 → 20 (v. izmjena 19) | ispravljeno (krug 5, izmjena 19); prvi put u sesiji otvoreno |
| Učitavanje Arene u hubu (`Page_4` → pečenje) | — | najgori 79–173 → 55–69 | ispravljeno (krug 3, izmjena 12) |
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

## Krug 2 (2026-12-27)

Zadaci koordinatora: nestabilni smokeovi, greška u `run_perf_bench`, `release_pip`, prvo otvaranje polja, p99 ostalih scenarija.

### 7. Pip atlas: posao visokog prioriteta (`ui_pip.gd`, #147)

`boot_timeline_probe` je pokazao da 3–4 frejma od 265–330 ms u prvih ~25 s na Homeu nisu „upload atlasa" nego `_raster_on_main`: cijeli SVG raster skina na glavnom threadu. `WorkerThreadPool.add_task(fn)` je po defaultu niski prioritet, a to je jedan thread na 4 jezgre. Taj thread dijele sva `BackgroundLoad` učitavanja, pa Pip posao čeka duže od `ATLAS_WAIT_MSEC` i rezerva ga uradi na glavnom threadu. Pip raster sad ide kao `add_task(fn, true, "pip atlas")`. Atlasi su isti (MD5 piksela svih 6).

| A/B 4 kruga, start → 25 s | prije | poslije |
|---|---|---|
| rasteri na glavnom threadu | 4 / 4 / 3 / 3 | 0 / 0 / 0 / 0 |
| zbir frejmova > 40 ms | 1312–1817 ms | 349–996 ms |
| najgori frejm | 284–331 ms | 102–199 ms |

### 8. Smokeovi bez fiksnog čekanja (#145, #149)

`field_pip_life`, `field_pip_tap`, `daily_gift`, `home_tab_news`, `arena_tab_news` i `ember_fen` sada čekaju uslov (`SmokeWait.until`, `until_game` za ono što ide po tweenu, `settle`). Uslovi su isti. Pored vremena su nađena još dva uzroka: Pipov poklon iz kopije vlasnikovog savea i tap držan 2 frejma.

- `smoke-all -FrameDelayMs 250`: prije padaju `field_pip_tap`, `ember_fen` i `arena_tab_news` (`field_pip_life` već na 80 ms); poslije prolazi svih 6.
- Ubačena greška u igri i dalje obara nove testove.
- Shop skrol u `ember_fen` ne pada ni na 250 ms (nije vrijeme). Poruka sad ispisuje okvire za sljedeći put.
- `arena_tab_news` je jednom visio na `quit()` poslije OK. Popravak je `SmokeWait.drain_background()` prije izlaza (#149); uzrok u Godotu nije nađen.
- `restore_save` sačeka pozadinski save prije vraćanja test-savea (`aca1e5f`).

### 9. `run_perf_bench` (#146)

Pip u benchu udari u prvu prepreku, run završi i `_breakdown` mjeri oslobođenu scenu. Bench sad odspoji `hit_obstacle` (kao `perf_suite_bench`) i prima run kao argument.

### 10. `release_pip` — istraženo, nije mijenjano

Frejm na kraju otvaranja polja (10–11 ms) je `_enter_pip_state(WALK)` → `_set_pip_pose("walk")` → `UiPip.set_view("side")` → `build()`. Rig se gradi iznova za drugi pogled i to traje 5–9 ms:

- oslobađanje starih dijelova 1–3,5 ms;
- 37–41 nova čvora 3,4–7 ms;
- AnimationPlayeri 0,4 ms.

`_pick_walk_dest` (0,02 ms) i `_plan_path` (0,1–0,3 ms) su zanemarivi, a isječci atlasa su već keširani. Ubrzanje bi bilo da rig drži oba pogleda (prednji i bočni) kao podstabla, ili da ponovo koristi čvorove. To mijenja `UiPip`, koji koriste svi ekrani s Pipom, pa je ostavljeno kao prijedlog (Otvoreno 3).

### 11. Prvo otvaranje polja u sesiji (`meta_hub_controller.gd`, #148)

Kad otvaranje dođe do kraja (`u = 1`), `_sync_harvest` zove `hub.prewarm_harvest_fx` u istom frejmu. Tu se sinhrono učitaju sadnice ★1 i ★2 (~70–80 ms) i kompajlira sivi shader na prvo crtanje (~50–60 ms).

Sada hub poslije starta traži sadnice sezone s Home karte kroz `FlowerAssets.prefetch`, u pozadini. Sivi shader se zagrije u prvom mirnom trenutku: `FIELD_PREWARM_DELAY_SEC` 1,5 s, a ne dok igrač vuče ili skrola.

| A/B | prije | poslije |
|---|---|---|
| tap 3 s poslije starta, tap → kraj F2 (3 kruga) | 236–241 ms | 99–124 ms |
| isto, 4. krug s MD5 tekstura | 194 ms | 81 ms |
| tap 1 s poslije starta | 237 ms | 170 ms (slike gotove, shader još ne) |
| prvi frejm huba (3 kruga) | — | isti |

Cijena: kompajliranje shadera je sada jedan frejm od 42–106 ms ~1,3 s poslije starta, dok igrač ništa ne dira. Trzaj nije nestao, nego je premješten s tapa u mirni trenutak (shader se kompajlira samo na glavnom threadu). MD5 svih 12 sadnica je isti.

## Krug 3 — nalazi drugih sesija (2026-12-28)

### 12. Arena: pečenje sjemenki frejm kasnije (`arena_chip_bake.gd`, #190)

Prvi frejm pozadinskog učitavanja Arene je ~90 ms (83–273), mjereno u sesiji redizajna (`fps-budzet-godot.md` § 7). U hubu je to rastavljeno ovako:

- `ArenaChipBake` u boot frejmu Arene pravi SubViewport i painter (8–18 ms) uz ostalu gradnju Arene (~22 ms torba / štetočine / kombo / Auto Merge);
- livada u tom frejmu: `set_season` 0,45, keš 4,5–5,8 i crtanje ~8 ms;
- readback svake varijante (6–20 ms) je već u svom frejmu.

`bake()` sad prvo pusti boot frejm, pa napravi viewport, pa tek u sljedećem frejmu kreće petlja varijanti. Petlja je ista.

| A/B u hubu, 3 kruga, od `Page_4` do kraja pečenja | prije | poslije |
|---|---|---|
| najgori frejm | 173 / 79 / 104 ms | 69 / 55 / 67 ms |
| zbir frejmova | 769 / 414 / 473 ms | 419 / 431 / 410 ms |
| pečenje gotovo poslije | 15 frejmova | 17 frejmova |
| MD5 12 pečenih slika | — | isti u svih 8 logova |

Odbačeno:

- **Mreža varijanti u jednom viewportu:** ±1 LSB u 2–121 bajtova po slici, nije isto bit po bit.
- **12 viewporta odjednom:** isti pikseli, ali postavka košta 67 ms.

Ostatak boot frejma Arene (~55–69 ms) je postavka same Arene, i nije dirana.

### 13. Postepena gradnja staze i livade (`lane_background.gd`, `arena_meadow_bg.gd`, #191)

Redizajn je izmjerio dva zastoja u jednom frejmu: `LaneBackground.apply_theme` 18–21 ms (smjena sezone u snimku runa) i `ArenaMeadowBg` 22–29 ms (Merge Hint sheet). Thread nije siguran, jer su `SeasonBackdrop._shape_cache` i boje `UiSeasons` lijeni statični rječnici. Zato je dodan API po pod-koracima s vremenskim budžetom (1 ms po pozivu):

- `LaneBackground.begin_theme(sezona)` → `step_theme()` po frejmu dok ne vrati `true` → `finish_theme()`. Pod-korak je jedan oblik daljine/blizine, jedna pločica staze ili jedna čestica ambijenta (`SeasonAmbient.part_jobs` / `build_part`).
- `ArenaMeadowBg.prepare_step()` po frejmu dok ne vrati `true` (`is_prepared()`). Pod-korak je triangulacija jednog sloja, osnova, jedan sloj ili 2 rasuta elementa. `set_season` više ne triangulira; to radi prvi `_draw` / `prepare_step`.
- `SeasonBackdrop.merge_into` spaja u postojeću mrežu bez COW kopije packed nizova.

Igra još uvijek ide starim putem (`apply_theme`, `_draw` → `_build_cache`). Novi API koristi redizajn (Looks, Merge Hint) umjesto svoje emulacije.

| Provjera | Rezultat |
|---|---|
| MD5 mreža `_build_kit` / `_build_cache`, 8 sezona, prije / poslije | isti |
| MD5 slike livade (SubViewport), 8 sezona | isti |
| postepeno `==` jednokratno (probe + GUT `test_stepwise_builds`) | 16 / 16 |
| jednokratna gradnja, naizmjenično u istom procesu, 8 krugova × 8 sezona | lane 165,6 / 161,8 → 170,9 / 163,6 ms; livada 65,5 / 65,4 → 67,5 / 62,7 ms (šum) |
| korak (CPU 100 %, 24 izgradnje) | p50 1,05 · p95 2,7–3,0 · najveći 3,5–3,9 ms (prije: jedan komad 18–29 ms) |

Prva verzija (fiksni korak: red pločica, 24 rasuta, cijeli ambijent) imala je korak do 6 ms. Pouke su u katalogu (#191).

### 14. Shaderi — provjereno, nema promjene

Svih 9 shadera iz koda (`run_progress_rail` ×4, `journal_claim_fx`, `notify_dot`, `season_field_flower` siva / sjaj / iskra) su `static var` i prave se jednom po procesu. Nema `.gdshader` fajlova ni `Shader` pod-resursa u scenama. `ShaderMaterial` po instanci (tačka, claim, traka) dijeli isti `Shader`, pa nema ponovnog kompajliranja. Jedini trošak je prvo kompajliranje, a za sivi shader cvijeća to je izmjena 11.

**Testovi kruga 2 i 3:**
- Poslije izmjene 11: GUT 555 / 555; 10 / 10 srodnih smokeova (`collection_journal`, `field_grey`, `field_harvest_fast_tap`, `field_harvest`, `home_field_overlay`, `home_tab_news`, `level_path_swipe`, `meta_hub_flow`, `meta_hub`, `season_meadow`).
- Poslije izmjena 12 i 13: GUT 559 / 559 (+4 testa `test_stepwise_builds`); 11 / 12 smokeova OK (`arena_feel_a`, `arena_tab_news`, `arena_v2_fields`, `merge_arena`, `meta_hub`, `rarity_colors_camp`, `run_redesign`, `run`, `season_kit_all`, `season_run`, `shop_booster_guard`). `arena_redesign` pada isto i sa starim kodom (Otvoreno 7).

## Krug 4 — skriveni posao i prva debela linija (2026-12-28)

Nalazi drugih sesija: Reduce motion (`skriveni-posao-b24.md`, nalazi 4 i 5) i FPS budžet redizajna (`fps-budzet-godot.md` § 12.3).

### 15. Oblačić s poklonom ne radi dok je polje zatvoreno (`pip_gift_bubble.gd`, #192)

`_process` je bio usklađen s vidljivošću na `ENTER_TREE`, a Godot ga sam uključi tek na `READY`. Ako je poklon čekao, a polje bilo zatvoreno, skriveni oblačić je radio svaki frejm. Sada se uslov provjerava i na `READY` (jedan red).

### 16. Skriveni Pip rigovi stoje (`ui_pip.gd`, #193)

Dok rig nije `is_visible_in_tree()`, AnimationPlayeri (Skin / Body / Overlay) i `IdleDetail` dobiju `PROCESS_MODE_DISABLED`. Kad se rig vidi, odmah idu nazad i nastave s iste faze. Na Homeu su to Pip livade (polje zatvoreno) i Pip skrivenog Level Patha; uz to i TravelPip dok je polje otvoreno, te pregled u Ormaru.

- Pauza ide na kraju frejma.
- Jednokratni klip se prije pauze odradi do kraja (`advance`). `animation_finished` dođe kao i ranije, a pri sljedećem prikazu se klip ne ponavlja.
- Klip pušten skrivenom rigu (`play`, `play_then_pose`) završi na kraju tog frejma, kao da je svirao skriven.
- Jedina razlika koja se može vidjeti: petlja mirovanja se pokaže na fazi na kojoj je stala, a ne na fazi do koje bi skrivena odsvirala. Faza je ionako slučajna.

**A/B** (`hidden_pip_probe`, Home, polje zatvoreno, main medijan, 4 bloka × 120 frejmova po pokretanju, 3 kruga naizmjenično):

| | krug 1 | krug 2 | krug 3 |
|---|---|---|---|
| prije | 0,352 | 0,360 | 0,361 ms |
| + oblačić (#192) | 0,307 | 0,303 | 0,308 ms |
| + rigovi (#193) | 0,266 | 0,274 | 0,280 ms |

Ukupno je glavni thread Homea u mirovanju 0,36 → 0,27 ms (−23 %). Ista proba u istom procesu pokazuje isto: bez skrivenog posla stari kod daje 0,268–0,276 ms, a novi kod „kako jeste" već 0,266–0,280 ms.

### 17. Prva debela linija — nije reprodukovano, nema izmjene

Redizajn je izmjerio da prvi `draw_line` sa širinom u procesu košta jednom 45–50 ms. `thick_line_probe` je to provjerio, a svaka vrsta se crta u svom frejmu:

| Gdje | Prvo crtanje (render frejma) |
|---|---|
| svjež proces, glavni prozor (3 redoslijeda) | linija 18 px AA 0,9–16,5 ms, bez AA 1,0–14,2, luk 6 px 3,1–16,2, polilinija 3 px 1,0–3,3, krug 3,0–4,8, poligon 1,0–18,4 (osnova 0,7–1,0) |
| svjež proces, SubViewport 1080 × 1920 (neprozirni i providni) | linija 1,1–3,7 ms, luk 1,0–3,1, krug 1,6–3,7 (osnova 0,7–1,0) |
| poslije starta huba (20 s) | linija 6,5, luk 6,4, polilinija 6,0, bez AA 6,5 ms (osnova 5,9) |

Nijedno prvo crtanje debele linije nije iskočilo iznad šuma ni iznad prvog kruga ili poligona. Skok od 45–50 ms se ovdje ne vidi. Vjerovatno ga u Merge Hintu daje nešto drugo u istom frejmu; to je zapisano sesiji redizajna.

Gdje igra prvi put crta debelu liniju (`first_thick_probe`, prvih 60 frejmova huba):

- Na Homeu sa zatvorenim poljem nijedan vidljiv čvor ne crta debelu liniju.
- Svi takvi čvorovi su na stranicama van ekrana (Camp `season_link_card`, Shop, Journal `collection_bloom_icon`, Arena), a njih Godot ne crta.
- Prva vidljiva debela linija dolazi tek s otvaranjem polja (dugmad polja, korpa, naljepnica, oblačić), prelaskom na drugu stranicu ili runom.
- Pošto ta linija ne košta ništa mjerljivo, prewarm ispod splasha nije dodat: nema skoka koji bi se mogao izmjeriti prije i poslije.

**Testovi kruga 4:** GUT 566 / 566 (+7 `test_hidden_pip_work`); 14 / 14 srodnih smokeova (`daily_gift`, `field_pip_life`, `field_pip_tap`, `home_field_overlay`, `home_layout`, `level_path_swipe`, `meta_hub`, `pip_rig`, `premium_pip`, `run_progress_stones`, `season_home`, `season_meadow`, `shop_looks_v2`, `wardrobe`). Otvoreno polje (1 krug, pod opterećenjem): vidljiv Pip i oblačić rade kao prije, skriveni PathPip i TravelPip stoje; main 2,20 → 1,96 → 1,80 ms.

## Krug 5 — stavke iz „Otvoreno" (2026-12-28)

### 18. `arena_redesign_smoke` sam postavlja sezonu (#194)

Smoke sipa sjemenke Country Blooma, a vreća, vrata i ostava kristala Arene gledaju aktivnu sezonu. Na kopiji vlasnikovog savea (`amber_canopy`) je pao. Postavka sad prije Arene:

- izabere Country Bloom (`set_active_season`);
- ugasi Auto Merge te sezone;
- isprazni vreću.

Provjera sipanja kaže kad su vrata zatvorena. Igra nije mijenjana.

Smoke prolazi na čistom saveu i na kopiji vlasnikovog savea, a stara verzija na istoj kopiji pada. U `smoke-all` (koji koristi kopiju vlasnikovog savea) je OK.

### 19. `UiPip.set_view` bez nove gradnje (`ui_pip.gd`, #200)

Pogled koji rig napusti čeka van stabla. Prelaz na već sagrađen pogled ga vrati umjesto da gradi 37–41 čvor i 3 AnimationPlayera.

Vraćen pogled je u svakom svojstvu kao tek sagrađen:
- dijelovi u mirovanju (ugao iz radijana iz gradnje);
- vidljivost i `modulate`;
- početni okviri sprajtova;
- playeri zaustavljeni;
- IdleDetail od početka;
- pauza skrivenog riga (#193).

Pogled važi samo za isti skin, Reduce motion, sjenu i atlas. `build()` (skin, Reduce motion) briše čuvane poglede, a `PREDELETE` ih oslobađa.

Na polju se to plaća na svakom polasku i zaustavljanju Pipa i na kraju otvaranja polja (`release_pip`). Ostali ekrani ne mijenjaju pogled.

**A/B** (pod opterećenjem CPU 100 %):

| Mjerenje | staro | novo |
|---|---|---|
| `set_view` front ↔ side, rig sam (38 prelaza, medijan / p90) | 5,4–6,6 / 7,5–7,7 ms | 1,3–1,8 / 3,9 ms |
| pravo polje, `set_pose` walk (10 puta, medijan) | 5,0 / 7,0 / 7,2 / 5,2 ms | 2,2 / 2,0 ms |
| pravo polje, `set_pose` idle (medijan) | 6,3 / 7,1 / 7,3 / 7,1 ms | 2,0 / 4,0 ms |

**A/B `release_pip`** kroz `fps_spike_probe` (`MM_PART=field`, kopija vlasnikovog savea, CPU 100 %; otvaranja 1–4 imaju pogled već sagrađen):

| Mjerenje (medijan [min–max]) | staro | novo |
|---|---|---|
| `release_pip`, prozor van ekrana, 3 kruga naizmjenično (12 otvaranja) | 9,40 [6,6–10,3] ms | 5,42 [3,7–7,3] ms |
| `release_pip`, headless, 2 kruga (16 otvaranja) | 7,38 ms | 4,28 ms |
| prvo otvaranje u procesu (pogled se gradi), prozor | 9,0 / 10,6 / 10,9 ms | 14,7 / 11,6 / 10,5 ms |
| zatvaranje polja (`close_season_field`), headless | 20,6 ms | 10,2 ms |
| prvi frejm poslije `release_pip` | 17,1 ms (prozor) · 7,7 ms (headless) | 19,8 · 8,5 ms |

S prozorom je u novim runovima sporiji bio i `sync_content` (14,7 → 18,5 ms), u sva tri kruga. Zato je otvaranje razloženo headless (`hold_pip` / `apply_season` / `notify`):
- `hold_pip` je 0,3 ms u oba, dakle ne prolazi kroz izmijenjeni kod;
- `apply_season` je 6,1 → 3,9 ms, a `notify` 10,3 → 10,5 ms.

Višak `sync_content` s prozorom je, dakle, opterećenje laptopa, a ne izmjena. Prvi frejm je u novom malo veći u oba mjerenja (+2,7 / +0,8 ms medijan), ali se opsezi preklapaju. To nije ni dokazano ni isključeno (Otvoreno 3).

Povratak pogleda razložen (medijan): skidanje starog 0,44, reset dijelova 0,32, kačenje 0,54, play 0,08 ms. Prvi prelaz na pogled koji nije sagrađen je i dalje gradnja (5–9 ms): u sesiji je to prvi hod Pipa poslije prvog otvaranja polja.

**Izgled:**
- `pip_kept_probe`: 9 skinova × 10 koraka kroz svih 5 pogleda (klip s rekvizitom, hod, nazad, three_q, njuškanje, top…), svaki korak zaustavljen na istom trenutku. 90 / 90 slika identične, a staro protiv starog takođe 0.
- `pip_screens_probe`, pravi ekrani (Home, polje, Level Path, Ormar, Shop), Pip izolovan na slici. Identični su Pipovi na Homeu, Level Pathu, sličice Ormara i Shop.
- Pip polja hoda na nasumično mjesto (podpiksel), pa se bez fiksnog mjesta razlikuje i staro protiv starog. Zato je ponovljeno s Pipom na fiksnom mjestu (`process_mode` polja ugašen, Pip na istom pikselu; prozor van ekrana, kad je vlasnik nakratko dozvolio prozor):
  - Pip izolovan: **19 / 19 slika identične**, staro protiv novog i staro protiv starog. To su Home, polje (hod, stajanje, reakcija na tap), Level Path, Ormar (Pip polja i kartice three_q) i Shop (3 Pipa).
  - S okolinom se 5 slika razlikuje i staro protiv starog (pozadinske animacije, 5–152 px), a staro protiv novog isto tih 5 (14–100 px).
  - Uslov za `4ac74f2` (slika Pipa polja) je ispunjen, popravka ne treba.
- Loot ekran nema Pipa.

**Testovi:** GUT `test_pip_kept_views`, 7 testova:
- vraćen pogled = tek sagrađen rig (Classic i Sir Pip), i poslije 0,37 s animacije;
- `nodes` / `sprites` pripadaju prikazanom pogledu;
- oslobađanje sa rigom;
- skin i Reduce motion;
- skriven rig.

Pri pisanju je test uhvatio grešku: `nodes.clear()` je praznio i rječnik čuvanog pogleda.

GUT 573 / 573; 15 smokeova s Pipom (`-Workers 1`, kopija vlasnikovog savea) OK.

### 20. `perf_suite_bench` p99 ostalih scenarija — čeka dozvolu za prozor

Pokušano 2026-12-28 oko 11:40, ali nije moglo:
- Bench treba prozor. Od 2026-12-28 11:04 vlasnik ne dozvoljava nijedan prozor, ni van ekrana (prozor uzme fokus i prekine video). Čuvar koordinatora odmah gasi svaki Godot s prozorom, pa run s prozorom završi s exit −1 za 3–4 s, bez greške u logu.
- Headless prolaz (kopija vlasnikovog savea) ne daje upotrebljive brojeve:
  - bez crtanja nema `frame_pre_draw`, pa je kolona `main` 0;
  - frejm i `step` su 4–20× veći nego u tabeli „Poslije" (npr. `save_player_save()` 61 ms prema 13–16 ms; `home_field_idle` p99 96 ms prema 4,8 ms `main`): laptop na bateriji, CPU 100 % i 7 sesija.
- Na tim brojevima ne može se odlučiti šta je vrh > 16,7 ms. Zato ništa nije mijenjano.

Kad vlasnik dozvoli prozor (i po mogućnosti s punjačem):
- `MM_ONLY=hub_camp,hub_arena,hub_journal,hub_shop,camp,journal,shop,settings,arena,run_pause,loot`;
- dopuniti red „ostale stranice" u tabeli „Poslije".

Vlasnik je 2026-12-28 popodne nakratko dozvolio prozor. Tada su urađeni slika Pipa polja na fiksnom mjestu i A/B `release_pip` (izmjena 19). `perf_suite_bench` nije stigao, jer je zabrana prozora vraćena prije njega.

**Urađeno u krugu 6** (prozor ponovo dozvoljen 2026-12-28 navečer) i na spojenom kodu u krugu 7: [[#Krug 6 — A/B s prozorom, prije spajanja (2026-12-28 navečer)]], [[#Krug 7 — spojeni sljedeći build (2026-12-29)]].

### 21. F3 — save pri zatvaranju Ormara (grana `claude/fps-f3-wardrobe-save`, za odluku vlasnika)

Grana = vrh ove grane + 1 commit. Ova grana to nema.
- `cosmetics.apply_wardrobe` i `mark_wardrobe_seen` (zovu se samo pri zatvaranju Ormara) koriste odgođeni save iz F2 (`save_player_save_soon`, 0,5 s, pozadinska nit).
- Pauza, izlaz i promjena ekrana (`go_to_scene`) ga snime odmah: isti flush kao za polje i Arenu.
- GUT `test_wardrobe_close_save` (5 testova):
  - zatvaranje ne piše u svom frejmu;
  - izlaz i pauza 0,1 s poslije zatvaranja upišu odjeću;
  - bez izlaza je odjeća na disku poslije 0,5 s;
  - bez promjene nema savea.
- Dobitak: save iz frejma zatvaranja (12–16 ms, do 93 ms pod opterećenjem) ide van tog frejma.
- Rizik: ako se igra sruši (ne pauza ni izlaz) u 0,5 s poslije zatvaranja, odjeća se ne snimi.
- Provjereno na grani: GUT 578 / 578, 7 smokeova Ormara i kozmetike OK (`wardrobe`, `shop_looks_v2`, `shop_cosmetic_buy`, `premium_pip`, `companion_picker`, `notify_dots`, `iap_off`).

### 22. Review: dvije uspavane greške u kodu ove grane (N-09 `20731f4`, N-10 `c74a1a1`)

Review sljedećeg builda (`claude/review-bug-sec-e13111`, `docs/06-production/sljedeci-build/review-bug-security.md`) našao je dvije greške u kodu iz kruga 3. Igra danas nijednu ne okida.

- **N-09, `lane_background.gd` (#201):** `finish_theme` je mogao vratiti stariju sezonu poslije novijeg `apply_theme`.
  - `apply_theme` sad poništi pripremu u toku.
  - `begin_theme()` bez sezone prati aktivnu: ako se aktivna promijeni prije `finish_theme`, gradi se nova aktivna.
  - Izričita sezona ostaje.
  - GUT `test_stepwise_builds` +3.
- **N-10, `arena_chip_bake.gd` (#202):** domaćin izađe iz stabla i vrati se usred pečenja, pa `ensure()` pokrene drugi baker i peku dva.
  - Uveden je broj bakea: stari baker poslije `await` vidi da je zamijenjen, ukloni se i ne dira zastavicu novog.
  - Novi GUT `test_arena_chip_bake` (3).

Stara verzija pada na novim testovima (4 od 10 u ta dva fajla), a nova prolazi 10 / 10.

Poslije kruga 5: GUT 579 / 579; srodni smokeovi 7 / 7 (`arena_redesign`, `arena_tab_news`, `arena_v2_fields`, `merge_arena`, `run_redesign`, `run`, `season_run`; `-Workers 1`, headless).

## Krug 6 — A/B s prozorom, prije spajanja (2026-12-28 navečer)

Vlasnik je opet dozvolio prozor van ekrana. Urađene su dvije stvari koje su čekale prozor: izmjena 20 i provjera Otvoreno 3.

**`perf_suite_bench`, cijela grana:**
- Poređenje: staro = runtime `a483b75` (12 fajlova; početak ove grane), novo = vrh grane prije spajanja.
- 3 kruga, naizmjenično, CPU 100 %, medijani.
- „Pobjede" = u koliko krugova je novo niže, po p99 frejma i po p99 `main`.

| Scenarij | Staro | Novo | Pobjede |
|---|---|---|---|
| `hub_home_idle` | `main` p99 12,96 | 3,27 | 3/3 · 3/3 |
| `hub_home_first_1s` | p99 frejma 61,5 | 10,2 | |
| `hub_boot_5s` | `main` p99 40,1 | 26,1 | |
| `home_field_idle` | `main` 5,47 / p99 7,68 | 1,97 / 4,41 | |
| `home_open_close` | `main` p99 50,0 · korak max 52,9 | 20,4 · 27,1 | |
| `home_upgrades_sheet` | `main` p99 27,3 | 5,4 | |
| `home_wardrobe` | p99 frejma 90,9 · `main` p99 28,9 | 53,8 · 12,5 | |
| `journal_scroll` | `main` p99 26,8 | 18,3 | |
| `camp_chip_taps` | `main` p99 11,6 | 4,2 | |
| `home_season_cards` | `main` p99 23,6 | 15,8 | |

Ostale stranice i Arena su u šumu. `save_player_save`: 14,3 → 11,4 ms.

**Otvoreno 3 — prvi frejm poslije `release_pip`:**
- A/B: `ui_pip.gd` prije `4ac74f2` prema vrhu grane, 21 otvaranje po strani, Mann-Whitney.

| Mjerenje (ms) | A | B | p |
|---|---|---|---|
| `release_pip` | 9,68 | 4,22 | < 0,001 |
| frame1 | 18,77 | 17,90 | 0,17 |
| f1_main | 13,10 | 12,40 | 0,43 |
| render | 5,66 | 4,11 | 0,13 |
| frame2 | 7,91 | 7,28 | 0,02 |
| zatvaranje polja | 17,1 | 12,2 | < 0,001 |

- „+0,8–2,7 ms" iz kruga 5 je bio šum: novo nije sporije ni u jednoj mjeri.
- `fps_spike_probe` sad dijeli prvi frejm na `f1_main` (do `frame_pre_draw`) i ostatak (`4f627c8`).

## Krug 7 — spojeni sljedeći build (2026-12-29)

Grana je spojila `claude/next-build-integration-88396f` (`6b9a851`): build 23, cijeli build 24, opt-mem D4, F3, Reduce motion. Merge `70812da` je prošao bez sukoba. GUT 695 / 695.

Uslovi: prozor van ekrana, `--audio-driver Dummy`, jedan Godot u isto vrijeme, svježa kopija vlasnikovog savea po runu. Pokretanje samo kad watchdog javi `ok_godot`. CPU 100 % od drugih sesija, zato se porede samo A/B parovi iz istog vremena (3 kruga, naizmjenično).

### Polazno stanje na spojenom kodu

`perf_suite_bench`, strana A (merge `70812da`), medijan 3 kruga. `run_early` / `run_mid` / `run_late` su novi scenariji: Endless od sata 0:00 / 2:00 (start Briska) / 5:00, 10 s, promjena trake svakih 0,7 s.

| Scenarij | p99 frejma | `main` prosjek / p99 | korak ukupno / max |
|---|---|---|---|
| `journal_scroll` | 20,4 | **4,71 / 18,9** | 167 / 11,0 |
| `home_open_close` | 24,5 | 4,30 / 15,9 | 81,5 / 26,9 |
| `home_season_cards` | 22,5 | 2,53 / 12,9 | 118 / 16,9 |
| `hub_shop_first_1s` | 15,9 | 0,86 / 7,87 | — |
| `shop_scroll` | 14,8 | 0,98 / 6,53 | 26,5 / 2,1 |
| `home_field_idle` | 10,0 | 1,96 / 4,13 | — |
| `hub_home_idle` | 9–41 (šum) | 0,63 / 3,21 | — |
| `camp_chip_taps` | 11,5 | 0,55 / 3,42 | 39,1 / 3,6 |
| `camp_flowers_scroll` | 9,9 | 1,03 / 3,47 | 24,4 / 2,1 |
| `arena_merges` | 9,4 | 0,73 / 4,07 | 76,0 / 5,0 |
| `arena_field_idle` | 8,5 | 0,63 / 2,71 | — |
| `run_play` | 7,1 | 1,39 / 3,65 | 41,0 / 2,1 |
| `run_early` | 6,4 | 1,38 / 3,75 | 38,1 / 2,3 |
| `run_mid` | 6,8 | 1,38 / 3,99 | 32,9 / 2,3 |
| `run_late` | 6,7 | 1,31 / 3,76 | 34,7 / 2,1 |
| `loot_screen` | 6,9 | 0,40 / 3,45 | — |

Najskuplja mjesta:
- **Skrol Journala** (`main` 4,7 ms stalno, p99 19 ms) — Journal u ovom buildu zamjenjuje U4 (§ Nalazi za pakete).
- **Otvaranje polja** (korak do 27 ms, `sync_content` ~16 ms) — izmjena 24.
- **Karte sezona** (korak do 17 ms) — izmjena 25.

### 23. Pogled za hod Pipa polja unaprijed (`ui_pip.gd`, `season_field_pip.gd`, `71542c0`) — Otvoreno 3

- `UiPip.prebuild_view(v)` sagradi pogled kroz put čuvanih pogleda (#200) i vrati prikazani. Prvi `set_view(v)` ga onda vrati umjesto da ga gradi.
- `SeasonFieldPip` ga zove 3 s poslije gradnje riga:
  - samo dok je Pip polja skriven (polje zatvoreno) i igrač ne dira ekran (`UiActivity`);
  - inače pokuša ponovo, najviše 10 puta.
- Vidljiv Pip gradi kao i prije, prvim hodom.

A/B (spojeni kod, 3 kruga, prvo otvaranje polja u runu):

| Krug | `release_pip` A → B | frame1 A → B |
|---|---|---|
| 1 | 9,29 → 6,70 | 39,5 → 33,1 |
| 2 | 10,64 → 6,98 | 38,3 → 33,4 |
| 3 | 7,77 → 4,53 | 32,3 → 35,5 |

- Pogled „side" sačuvan prije prvog otvaranja: A ne (3/3), B da (3/3).
- Cijena gradnje unaprijed: medijan 8,1 ms (5,4–9,8, n 24), jednom, u mirnom frejmu dok je polje zatvoreno.
- Otvaranja 1+ su ista. `release_pip` 3,2 prema 5,2 ms je šum: isti kod u obje strane sljedećeg A/B daje 3,9 prema 5,3 ms.
- GUT `test_pip_kept_views` +5:
  - prikazani pogled ostaje;
  - kasniji `set_view` ne gradi;
  - unaprijed sagrađen pogled je isti kao svjež (classic, knight);
  - bez posla kad ne treba;
  - skriven Pip polja gradi, a vidljiv ne.
- GUT 700 / 700; 14 smokeova Pipa i polja OK.

### 24. Otvaranje polja: skriven sheet i isti stilovi se ne postavljaju ponovo (`main_menu.gd`, `c2eafbd`, #203)

`MM_PART=backdrop` (nova proba, `148e13c`) je pokazala da `sync_field_backdrop` (Home, u `sync_content` otvaranja polja) traje 6,7–9,1 ms. Najveći dijelovi:
- `_refresh_field_upgrades` 2,4–3,2 ms (najbolji od 5): kartice Boosts sheeta, naslov i napomena. Sheet je tada skriven, a otvaranje sheeta ga ionako osvježi.
- `_style_field_bottom_row` 1,5–2,0 ms: isti stilovi, fontovi i labela donjeg reda, iznova pri svakom otvaranju.

Izmjena:
- `_refresh_field_upgrades(even_hidden := false)` ne dira skriven sheet. Dugme Boosts i gradnja kartica (`%MagnetButton`…) ostaju. `_open_upgrades_sheet` zove s `true`.
- Donji red se stilizuje samo kad se promijeni labela (Seasons ↔ Field). Stanje Endlessa ide uvijek.

A/B (3 kruga):

| Mjerenje | A | B |
|---|---|---|
| `sync_field_backdrop` (najbolji od 5) | 6,7 / 9,1 / 7,7 | 3,3 / 3,8 / 2,3 |
| `sync_content` otvaranja polja (medijan, n 15) | 15,87 | **9,89** (p < 0,001) |
| `home_open_close` p99 frejma | 51,6 | **28,6** (3/3) |
| `home_open_close` `main` p99 | 22,1 | 17,9 |
| `home_open_close` korak ukupno / max | 104,8 / 30,2 | 74,2 / 24,3 |
| `home_upgrades_sheet` p99 frejma | 18,5 | 13,7 |
| `home_upgrades_sheet` korak max | 5,9 | 8,7 |

- Korak sheeta je veći, jer se posao preselio: prvo otvaranje sheeta poslije promjene sada osvježi kartice i napravi pilulu naslova. Prije je to radilo svako otvaranje polja, i kad sheet niko ne otvori.
- `upgrade_sheet_v2_smoke` § 5: nivo i naslov postavljeni dok je sheet skriven vide se kad se sheet otvori. Ako otvaranje ne osvježi, smoke pada (provjereno: exit 13).
- 30 od 31 smokea Homea, polja i Boostsa OK. `fixes_1016_smoke` pada na kopiji vlasnikovog savea i sa starim `main_menu.gd`, a s `-CleanSave` prolazi (§ Nalazi za pakete).

### 25. Karte sezona: livada susjeda unaprijed (`season_stage.gd`, `b5544b3`)

`MM_PART=cardfirst` je pokazao da prvi prikaz sezone na kartici gradi livadu kartice (`SeasonBackdrop.field_scene`, statički keš): **5,6–10 ms** po sezoni, u frejmu swipea.

Izmjena:
- `SeasonStage._warm_neighbours` gradi livadu za susjede prikazane kartice (lijevo / desno u tabu), jednu sezonu u mirnom frejmu.
- Uslovi: polje zatvoreno, kartica miruje, igrač ne dira ekran; pokušaj svakih 0,8 s.
- Keš je isti, pa je i slika ista.
- `season_backdrop.gd` (U1) nije diran. Gradnja u niti nije sigurna, jer `_build` piše u zajednički statički `_shape_cache`.

A/B (`MM_PART=swipes`: strelica na sljedeću sezonu svake 2 s, kao igrač; 3 kruga × 3 swipea):

| | A | B |
|---|---|---|
| poziv swipea (medijan, n 9) | 15,42 (14,0–18,2) | **4,88 (2,9–7,9)** |
| prvi frejm poslije | 24,8 | 24,2 |

- Svaki B poziv je brži od svakog A poziva.
- Prvi frejm je isti: to je prvo crtanje novog sloja livade (`_Backdrop._draw`), a njega ova izmjena ne dira (§ Nalazi za pakete, U1).
- Home bench bez promjene. `home_season_cards` mijenja karticu svakih 0,6 s, brže od pauze gradnje, pa tu nema dobitka.
- `season_home_smoke` § 14: oba susjeda prikazane kartice imaju sagrađenu livadu. Na starom `SeasonStage` pada („_warmed missing").

### Nove stavke builda 24 na spojenom kodu (vlastiti A/B benchevi, isti run)

| Stavka | Bench | Rezultat | Ranije (sesija stavke) |
|---|---|---|---|
| Brisk (#18, gušća staza od 2:00) | `perf_suite` `run_early` / `run_mid` / `run_late`; `b24_items_bench` `brisk` | `main` 1,38 / 1,38 / 1,31 ms, p99 frejma 6,4 / 6,8 / 6,7; Calm → Brisk +0,49 ms prosjek | +0,37 / +0,62 |
| C7 nagib sjemenki | `arena_seed_lean_bench` (8 blokova × 3 s) | 30 sjemenki (prava Arena): frejm +0,21 ms (Δ susjeda), CPU `_process` −0,08 ms. 200 istih: +1,16 ms uz drift 10–23 ms (šum) | +0,23 (200 istih) |
| #17 let cvijeta | `b24_items_bench` `upgrade`, 3 runa | Δ +0,89 / +0,24 / −0,40 → medijan +0,24 ms; najgori frejm je šum u obje strane | +0,13 / −0,46 |
| Motivi tema | `premium_motif_bench` (3 × 10 s) | Home −0,99, Camp −0,15 ms (šum, nije mjerljivo) | šum |
| G4 / nalaz u šapama | `field_pip_life_bench` `find` i život | drži − stoji: −0,79 / +0,33 / +2,18 (šum); život +0,10 ms; `home_field_idle` `main` 1,96 ms (prije spajanja 1,97) | šum |

Nijedna stavka ne traži popravku.

### Nalazi za pakete redizajna (nije mijenjano)

- **U4 Journal:** `journal_scroll` je najskuplji stalni scenarij (`main` 4,7 ms prosjek, p99 18–19 ms, korak 167 ms za 6 s).
  - Stari Journal nije optimizovan, jer ga U4 u ovom buildu zamjenjuje.
  - Novi Journal neka se mjeri prema ovim brojevima: `perf_suite_bench` `MM_ONLY=journal`.
- **U3b Boosts:**
  - Izmjena 24 dira `_refresh_field_upgrades` / `_open_upgrades_sheet` u `main_menu.gd`. To je dio koji U3b mijenja, pa je moguć sukob pri spajanju.
  - Novi sheet neka zadrži pravilo: skriven sheet se ne osvježava u `sync_field_backdrop`, a otvaranje ga osvježi.
  - Ne postavljati iste stilove i fontove pri svakom osvježenju (#203).
- **U1 Seasons:**
  - Prvo crtanje sloja livade nove sezone na kartici ostaje u frejmu swipea: `main` 10–27 ms prvog frejma.
  - `season_backdrop.gd` je njihov. Dobitak bi dala gradnja bez zajedničkog `_shape_cache` (onda u niti) ili pečena slika kartice.
- **Integracija:** `fixes_1016_smoke` (pour mora zaključati hub) pada na kopiji vlasnikovog savea i na kodu prije izmjene 24. S `-CleanSave` prolazi. Test zavisi od savea, kao #91.

Poslije kruga 7:
- GUT 700 / 700 (11 240 asserta, 2 orphana, isto kao prije);
- smokeovi Homea, sezona, polja i Boostsa 29 / 29 (`-Workers 1`, headless);
- 14 smokeova Pipa i polja OK;
- alati za ovaj krug: `148e13c` (`run_early` / `run_mid` / `run_late`, `MM_PART` `prebuild` / `backdrop` / `cardfirst` / `swipes`).

## Krug 8 — hladan start i trzaji (2026-12-29)

Cilj: ono što igrač na telefonu najviše osjeti — koliko traje od pokretanja do Homea i koliko trzaja ima prvi put na svakom mjestu.

**Alat: `cold_start_probe.gd` (dev, `093b695`).** Oponaša start igre:
- hub se učita u `_initialize`, kao glavna scena u `Main::start`;
- bilježi vrijeme svake faze i svaki frejm (glavni thread i crtanje odvojeno, novi čvorovi po podstablu, teksture);
- pa prolazi tok kao igrač: Camp, Arena (sipanje, merge), Home, polje, Boosts sheet, Endless run, pad, loot, Revive, run, pad, loot, povratak u hub.

Uslovi mjerenja:
- prozor van ekrana, 540 × 960, OpenGL, `--audio-driver Dummy`;
- kopija savea u scratch APPDATA: vlasnikov save, čist save, D4 (`MM_LOW_RAM=1`);
- `MM_BOOT_PREFETCH=1`, jer s `-s` skriptom igra inače ne traži stranice unaprijed (§ 26).

Laptop je bio pod opterećenjem drugih sesija (CPU 35–100 % prije svakog starta), pa se apsolutni brojevi pomjeraju. Zato je svaka izmjena mjerena A/B, naizmjenično, 3 kruga po saveu.

### Polazno stanje — faze hladnog starta (vlasnikov save, dva toka)

| Faza | Vrijeme |
|---|---|
| Prozor i GL kontekst (`[Servers] Display`, `--benchmark`) | 9,7 s (5–15 s: AMD drajver pod opterećenjem, šum) |
| Rendering server | 1,2 s |
| Autoloadi: prevođenje skripti i `_init` (`Load Autoloads`) | 4,4 s |
| Učitavanje huba (`meta_hub.tscn`) | 1,6–1,9 s |
| `_ready` autoloada (GameState 35 ms, u tome i učitavanje savea) | ~40 ms |
| `_ready` huba | 121 ms |
| Hub → Home: **sinhrono učitavanje `main_menu.tscn`** u prvom frejmu | **8,3 s** |
| `_ready` Homea / Journala / Campa | 146 / 9 / ~100 ms |
| Prvi frejm (pod splashom), ukupno | 8,6–9,2 s (crtanje 190–232 ms) |
| Od pokretanja do prvog frejma Homea | 26,4–26,9 s |

- **Prvi dozvoljeni tap:** ulaz nije blokiran na startu. `SceneRouter` blokira tap samo 400 ms poslije `change_to`, a nav huba nije zaključan. Tap je dakle dozvoljen od prvog frejma Homea.
- Frejmovi preko 50 ms traju još 1,7–2,9 s poslije prvog frejma Homea (`settled` u tabelama).
- **Shaderi — prvi i drugi start:**
  - Isti tok je pokrenut po dva puta s praznim kešom shadera i s kešom (`user://shader_cache` iz prvog starta).
  - Ni na jednom mjestu nema razlike veće od šuma (tabela ispod).
  - Jedini stalan trošak prvog crtanja je sivi shader polja: 37–87 ms crtanja u svakom startu, i s kešom (§ 27).
  - Prva debela linija (pravilo 17) ni ovdje nije reprodukovana (kao § 17).
  - Drugih skokova samo crtanja (37–60 ms, bez novih čvorova) ima, ali u slučajnim trenucima i na obje strane A/B. Zato opšti „canvas warm-up" svih vrsta crtanja nije uveden: nije bilo čega dokazati.

### Trzaji po mjestu (6 tokova, vlasnikov save: 2 bez izmjene 26, 4 s njom; svi bez izmjene 27)

Najgori frejm po koraku, u ms; „>33 / >50" je medijan broja takvih frejmova.

| Mjesto | Najgori (medijan, raspon) | >33 / >50 | Uzrok | Čiji je kod |
|---|---|---|---|---|
| Prvi frejm (pod splashom) | 8 600–9 200 bez § 26; 750–1 030 s § 26 | — | `main_menu.tscn` sinhrono | **§ 26** |
| Home, prvih 8 s | 59 (57–61) | 4 / 2 | 0,7 s: HarvestBurst prewarm + lista Journala, 40–46 ms main; 1,3 s: sivi shader, 37–87 ms crtanja; 1,75 s: Shop `TabEnd` ×69, 49–60 ms; 2,6 s: Settings prebuild + Arena `ChipBake` u istom frejmu, 44–52 ms | U4 · **§ 27** · U0a · hub (U0b) |
| Prvi ulazak u Camp | 28 (18–29) | 0 / 0 | — | — |
| Prvi ulazak u Arenu | 12 (12–30) | 0 / 0 | — | — |
| Prvo sipanje u Areni | 21 (19–48) | 0 / 0 | — | — |
| Prvi merge u Areni | 6 (5–27) | 0 / 0 | — | — |
| **Prvo otvaranje polja** | **647 (526–751)** | 2 / 2 | Ormar unaprijed: `_rebuild_grid` gradi ~340 `item_card` (+749 čvorova, +16 MB tekstura) u jednom pozivu, 0,5 s poslije otvaranja | Ormar (`wardrobe_sheet.gd`, `main_menu._prewarm_wardrobe_soon`) |
| Prvi Boosts sheet | 46 (31–55) | 1 / 0 | SeasonTitle pill + KeptNote | U3b |
| **Start runa** | **289 (196–412)** | 2 / 2 | RunScene: 339 čvorova, a u `_ready` sinhrono ~20 SVG-ova grmlja, ikone, pickup atlas i muzika (`--verbose`). Drugi put (Revive) 96–125 ms | run (`scripts/run/*`, `ui_run.gd`) |
| Prvi run: pickup, žbun, rasipanje | 30 (15–42) | 0 / 0 | prva prepreka (`obstacle`), 38 ms main | run |
| Kraj runa → loot | 61 (48–138) | 2 / 1 | LootScreen + GlyphPrewarm; drugi put 34–55 | `loot_screen.gd` (malo) |
| Revive | 114 (96–126) | 1 / 1 | RunScene ponovo | run |
| Povratak u hub (To Camp) | 248 (168–262) | 2 / 2 | hub i 3 stranice (900–1 000 čvorova) u jednom frejmu; pa Shop `TabEnd` 49–60 ms | U0b · U0a |

Prvi start (prazan keš shadera) prema drugom (keš), najgori frejm po koraku, dva para:

| Korak | Prvi start | Drugi start |
|---|---|---|
| prvi frejm | 973 / 1 031 | 991 / 752 |
| Home 8 s | 57 / 58 | 57 / 61 |
| otvaranje polja | 545 / 736 | 526 / 560 |
| Boosts sheet | 31 / 43 | 49 / 34 |
| start runa | 288 / 196 | 251 / 290 |
| prvi run | 17 / 15 | 37 / 40 |
| kraj runa → loot | 59 / 60 | 61 / 48 |
| Revive | 105 / 96 | 113 / 114 |
| povratak u hub | 251 / 168 | 245 / 192 |

### 26. Home i susjedi u threadu od `_init` autoloada (`scene_router.gd`, `79c963d`)

**Problem:**
- Hub u prvom frejmu gradi početnu stranicu (Home) preko `SceneRouter.packed(main_menu.tscn)`. To je bilo **sinhrono učitavanje cijele stranice**: skripte, scene i teksture.
- Na laptopu pod opterećenjem to traje 8,3 s na glavnom threadu, dok splash stoji.
- Hub je susjede (Journal, Camp) tražio u threadu tek u svom `_ready`, pa ih je prvi frejm dočekao napola učitane.

**Izmjena:**
- `SceneRouter._init` (autoload se instancira u `Main::start`, prije huba) traži Home, Journal i Camp u threadu (`BackgroundLoad.request`).
- Oni se učitavaju dok glavni thread prevodi ostale autoloade i učitava hub.
- `packed()` preuzme učitano (`load_threaded_get`, čeka samo ostatak) i zapamti scenu kao i prije.
- `is_kept()` vraća `true` i za scenu u toku, pa hub istu scenu ne traži ponovo.
- Isti `PackedScene`, isti čvorovi, bez vizuelne promjene.
- Samo pravi start igre: s `-s` / `--script` (GUT, smokeovi, alati) je ugašeno; okolina `MM_BOOT_PREFETCH=1` / `0` ga pali ili gasi.
- Provjera na pravom startu (glavna scena, `--verbose`, vlasnikov save):
  - `main_menu.tscn` je gotov u threadu 3 s prije `meta_hub.tscn`;
  - Journal je gotov prije huba, Camp 0,5 s poslije.

**A/B** (`abcold boot`, `MM_FLOW=0`, 6 s Homea), medijan A → B, u zagradi koliko je krugova B niži:

| Mjera | Vlasnikov save | Čist save | D4 (mali RAM) |
|---|---|---|---|
| Prvi frejm | 8 953 → **2 027** ms (3/3) | 9 039 → **899** ms (3/3) | 6 893 → **1 831** ms (3/3) |
| Hub `_ready` → prvi frejm Homea | 8 835 → **1 877** ms (3/3) | 8 886 → **721** ms (3/3) | 6 746 → **1 650** ms (3/3) |
| Od pokretanja do prvog frejma Homea | 17 654 → **15 197** ms (2/3) | 19 467 → **15 295** ms (3/3) | 14 678 → **12 948** ms (2/3) |
| Od GL konteksta do prvog frejma Homea | 15 704 → 14 515 (1 krug) | 15 615 → **13 475** ms (2/3) | 12 662 → **11 250** ms (2/3) |
| Do kraja zadnjeg frejma > 50 ms (`settled`) | 19 383 → **17 091** ms (2/3) | 21 424 → **18 239** ms (3/3) | 17 417 → **15 367** ms (2/3) |
| Najgori frejm Homea, 6 s | 58 → 60 | 92 → 84 | 52 → 60 |

- Prvi frejm je 5–8 s kraći u svakom krugu.
- Ukupno do Homea igrač čeka 1,4–4,2 s kraće (medijan).
- Faza autoloada (`init`) je zato duža: 6,7 → 11,4 s na vlasnikovom saveu, 0–1/3 krugova niži.
  - Thread koji učitava stranice dijeli CPU s glavnim threadom koji prevodi autoloade. Laptop je već bio pun drugih sesija.
  - Glavni thread čeka i skripte koje thread već učitava.
  - Posao se samo preraspodijelio, a ukupno je kraće. Na telefonu sa slobodnim jezgrama dobitak bi trebao biti veći, ali to treba izmjeriti na telefonu.
- Trzaji na Homeu se ne mijenjaju: isti su, samo dođu ranije.

### 27. Sivi shader polja u prvom frejmu, pod splashom (`scene_router.gd`, `355f470`)

**Problem:**
- Sivi shader polja (`SeasonFieldFlower`) košta 40–86 ms crtanja u frejmu u kojem se prvi put nacrta. To se ponavlja u svakom startu, i s kešom shadera.
- Hub ga je grijao 1,5 s poslije starta (`_prewarm_field`, izmjena 8), u frejmu na ~1,3 s poslije prvog frejma Homea. Tada igrač već tapka.

**Izmjena:**
- Pod istim uslovom kao § 26, `SceneRouter._ready` odgodi (`call_deferred`) `SeasonFieldFlower.prewarm_grey(root)`.
- Taj poziv se izvrši u prvom frejmu, prije crtanja, dok je splash još na ekranu (pravila 14 i 17).
- Crta se isti sićušni, skoro providni `ColorRect` 2 × 2 px, alfa 0,01, 0,2 s, kao što ga je hub crtao u svom gornjem lijevom uglu.
- Hubov kasniji poziv tada ništa ne radi (jednom po procesu).

**A/B** (`abcold grey`, vlasnikov i čist save, 3 + 3 kruga):

| Mjera | A (samo § 26) | B (§ 26 + 27) |
|---|---|---|
| Frejm sivog shadera na Homeu | 6 / 6 startova: 48, 54, 46 / 41, 56, 86 ms (crtanje 40–82) na 1,27–1,33 s | **0 / 6** — nijedan frejm s crtanjem > 30 ms u 1,0–1,6 s |
| Crtanje prvog frejma | 226 / 143 ms | 274 / 216 ms (+48 / +73 ms, pod splashom) |
| Home 6 s, frejmova > 50 ms (čist save) | 3 | **1** (2/3) |
| Home 6 s, zbir frejmova > 33 ms (čist save) | 319 ms | **199 ms** (2/3) |

- Na vlasnikovom saveu najgori frejmovi Homea u B (91–127 ms) nisu od ove izmjene:
  - B1, 91 ms na 2,66 s: isti frejm Settings prebuilda i Arene kao u A (§ nalaz 6), ovaj put duži.
  - B2 i B3, 127 i 103 ms na 3,5–4,6 s: skokovi glavnog threada bez novih čvorova i tekstura. Isti takav ima i A3 (87 ms).
  - Izmjena dira samo crtanje u prvom frejmu, pa su ti skokovi opterećenje laptopa.
  - Na šum upućuje i faza `init`: ona prethodi izmjeni, a ipak se razlikuje po ±3 s između strana.
- Prvi frejm Homea u vremenu nije pomjeren mjerljivo: razlika A/B je u šumu (hub → Home ±0,5 s, zavisi od čekanja na thread Campa).

### Nalazi za druge pakete i zabranjene fajlove (zapisano, nije mijenjano)

Poredano po tome koliko igrač osjeti:

1. **Prvo otvaranje polja: 526–751 ms (Ormar).**
   - Gdje: `main_menu._prewarm_wardrobe_soon` → `wardrobe_sheet.gd` `_rebuild_grid`. Gradi ~340 `item_card` u jednom pozivu, 0,5 s poslije otvaranja polja.
   - Prijedlog: gradnja u komadima ≤ 2,5 ms po frejmu (pravilo 12), ili tek kad igrač otvori Ormar.
   - Kod Ormara je sada u popravci, pa nije diran.
2. **Start runa: 250–290 ms main, prvi put** (Revive, ista scena drugi put: 96–125 ms).
   - Razlika od ~170 ms je sinhrono učitavanje u `_ready` RunScene: ~20 SVG-ova grmlja sezone, ikone (`icon_pause`, `icon_half`, `icon_sound`), `gust_streak`, `progress_flag`, `pickup_fx_atlas`, muzika runa.
   - Prijedlog: `BackgroundLoad` te liste dok igrač stoji na Homeu, i držati ih kao `SceneRouter` scene.
   - Fajlovi: `scripts/run/*` (niko ne dira), `ui_run.gd`, `run_trail_decor.gd`.
3. **Povratak u hub: 168–262 ms** (U0b).
   - Hub i 3 stranice (900–1 000 čvorova) u jednom frejmu.
   - Susjedi bi mogli doći frejm-dva kasnije, kao Shop i Arena na startu.
4. **Shop `TabEnd` ×69: 49–60 ms** (U0a), na ~1,75 s poslije starta i ponovo poslije povratka u hub.
5. **Home, 0,7 s poslije starta: 40–46 ms** (U4 / U0b): `prewarm_reward_burst` (HarvestBurst ×25) iz Journala, u istom frejmu s listom Journala.
6. **Settings prebuild + Arena `ChipBake` u istom frejmu, 44–52 ms** (hub, U0b): `prebuild_over` sinhrono učita `settings_screen.tscn`. Razmaknuti ih za frejm ili tražiti scenu u threadu.
7. **Prvi Boosts sheet 31–55 ms** (U3b).
8. **Prvi loot 48–78 ms**, drugi 34–55 (`loot_screen.gd`): mala razlika, nije rađeno.

## Nalazi za sesiju „Optimizacija memorije, starta i paketa" (zapisano, nije mijenjano)

- `hub_load` 12,7 s pod opterećenjem; `hub_home_idle` main 3,0 ms zbog gradnje stranica u pozadini (ta grana je već prebacila susjedne stranice u thread).
- `UiStage.box` / `UiPopups._box` / `UiShopV2.box` / `UiWardrobe._box` prave nov `StyleBoxFlat` na svaki poziv (pozivaoci ga mijenjaju, pa keš nije trivijalan); `UiSettings.box` kešira.
- Prvo otvaranje polja u sesiji: uzrok nije bio Pip atlas, nego sinhrone sadnice + kompajliranje sivog shadera u frejmu kraja otvaranja (izmjena 11, #148).
- „Upload Pip atlasa na glavnom threadu" (njihova § 9) je bio `_raster_on_main` — Pip posao je čekao iza jedinog low-priority threada (izmjena 7, #147). Politika koja tekstura ostaje u memoriji (D1) nije dirana.
- Isti red (niski prioritet) i dalje koriste `GameState._save_task` (odgođeni save; `_join_save_task` čeka red učitavanja ispred sebe) i `MuncherRig` raster — kandidati za `add_task(fn, true, …)`.
- Hub na startu gradi atlase 5 Pip skinova za kartice Shopa (+26 MB, #126 / D1) — njihova odluka.
- Pozadinska učitavanja u headless procesu kasne mnogo više nego s prozorom (na kraju `arena_tab_news` ~30 još „u toku"); brojeve starta mjeriti s prozorom van ekrana.
- Ostatak boot frejma Arene (~55–69 ms poslije izmjene 12) je postavka same Arene (torba, štetočine, kombo, Auto Merge ~22 ms + livada ~13 ms).

## Otvoreno

1. **Ormar, tab Pip skin: 80–91 ms** po promjeni taba (gradi kartice s rigom Pipa po skinu). Rješenje bi bio keš mreže po slotu (više memorije) ili gradnja kartica kroz više frejmova — sačekati redizajn Looks (`mock-shop-looks`).
2. **Ulazak na Shop: 27–61 ms** sinhrono — sačekati redizajn Shopa.
3. ~~**`release_pip`, prvi put u sesiji**~~ — riješeno: A/B kruga 6 (prvi frejm poslije nije sporiji) i izmjena 23 (pogled za hod unaprijed, krug 7).
4. **Save na glavnoj niti pri zatvaranju Ormara** (12–16 ms, do 93 ms) — odluka vlasnika. Pripremljeno na grani `claude/fps-f3-wardrobe-save` (izmjena 21); ova grana to nema.
5. **Postepena gradnja nije uključena u igru** (izmjena 13): u trenutnoj igri nema smjene sezone usred runa ni Merge Hint sheeta. U Areni bi `prepare_step` skinuo ~5 ms s frejma gradnje stranice samo ako se livada ne crta u tom frejmu — nije rađeno.
6. ~~**`perf_suite_bench` p99 ostalih scenarija**~~ — urađeno u krugovima 6 i 7 (prozor van ekrana).
7. ~~`arena_redesign_smoke` pada na kopiji vlasnikovog savea~~ — riješeno u krugu 5 (izmjena 18, #194).
8. **Prva debela linija 45–50 ms (redizajn § 12.3)** — ovdje nije reprodukovana (izmjena 17); ako se u Merge Hintu ponovi, mjeriti šta je još prvo u tom frejmu.
9. **Visenje na `quit()`** poslije OK u Arena smokeu (#149) — zaobiđeno u smokeu, uzrok u Godotu nepoznat.
10. **Skrol Journala** (`main` 4,7 ms stalno, p99 19 ms) — za U4 (novi Journal), § Nalazi za pakete redizajna.
11. **Prvo crtanje livade nove sezone na kartici** (`main` 10–27 ms prvog frejma swipea) — za U1 (`season_backdrop.gd`).
12. **`fixes_1016_smoke` zavisi od savea** (pada na kopiji vlasnikovog savea, s `-CleanSave` prolazi) — za integraciju.
13. **Prvo otvaranje polja 526–751 ms** — Ormar unaprijed gradi ~340 kartica u jednom pozivu (krug 8, nalaz 1). Za kod Ormara.
14. **Prvi start runa 250–290 ms** — sinhrono učitavanje grmlja, ikona i atlasa u `_ready` RunScene (krug 8, nalaz 2). Za run fajlove.
15. **Povratak u hub 168–262 ms** — hub i 3 stranice u jednom frejmu (krug 8, nalaz 3). Za U0b.
16. **Dobitak § 26 na telefonu** — na laptopu pod opterećenjem faza autoloada je duža za 3–5 s (thread dijeli CPU); izmjeriti vrijeme do Homea na telefonu.

## Povezano

- [[05-technical/_index|← Tehničko]]
- [[performanse]] — pravila 20–22
- [[05-technical/godot/greske-katalog|greske-katalog]] — #132, #145–#149, #190–#194, #200–#203
- `skriveni-posao-b24.md` (grana `claude/reduce-motion-gaps-4ee6ea`) — skriveni posao, izvor nalaza za krug 4
- `fps-budzet-godot.md` (grana `claude/redesign-godot-perf-15636b`) — FPS budžet redizajna, izvor nalaza za krug 3
- [[optimizacija-memorija-start-paket]] — memorija, start i paket (druga grana, isti dan)
