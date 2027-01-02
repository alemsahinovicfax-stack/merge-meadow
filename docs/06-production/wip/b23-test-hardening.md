---
type: produkcija
status: aktivan
milestone: M8
tags: [build-23, testovi, smoke, opterecenje]
povezano: [testovi-pod-opterecenjem, integracija, greske-katalog]
ai_sažetak: "Grana claude/b23-test-hardening-v3 (od integracije d370cae): smokeovi čekaju stanje umjesto fiksnog vremena; svaki dirani pušten 2× normalno + 1× s --frame-delay 80, talas 2 jednom s FD80, A/B s ubačenim bugovima. Rezultati, šta je preskočeno i zašto, komande."
---

# b23-test-hardening v3 — smokeovi pod opterećenjem

> Cilj i pravilo: [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]] (tabela rizika po smokeu) i `greske-katalog.md` #115 — **`release-check.ps1` ne smije pasti zbog opterećenja laptopa.** v1 (`claude/b23-test-hardening`, 25. 12.) i v2 (`-v2`, od `2bd8bff`) su zamijenjeni ovom granom.

## Grana

`claude/b23-test-hardening-v3`, prebačena tri puta na vrh integracije: `11f2f39` (31. 12., talas 2) → `6919e85` (1. 1., tap po defaultu) → `d370cae` (2. 1., U2 Looks, Trail v2, Mochi izlazi). Nije pushana. Kod igre (izvan `game/scripts/dev/`) nije diran.

## Commitovi (na `d370cae`)

- `16b4362` Port load-proof waits to run smokes (not yet run on this base)
- `0cd9ae4` Port load-proof waits to home and field smokes (not yet run on this base)
- `195d4be` Port load-proof waits to arena and camp smokes (not yet run on this base)
- `ca00692` Port load-proof waits to hub and Settings smokes (not yet run on this base)
- `e3d7177` Hardening docs, test tools and set-aside Shop/Journal patches
- `5a97c12` Port load-proof waits to Shop and Journal smokes (not yet run on this base)
- `89702c4` Smoke runner streams Godot output to a file and waits for the watchdog gate
- `7b1979c` Docs: risk table, catalog #115 third round, changelog; five more A/B bugs
- `2a79ac3` Drop the companion_picker port (Mochi left the game); gate at 1400 MB
- `c5f2180` upgrade_sheet_v2: U3b preview waits for the sheet; read the bought face at once
- `560fc73` premium_pip: wait for the U2 Wearing state, not the old owned state
- zadnji commit: ovaj fajl, tabela rezultata, `run_smoke.ps1 -Gut`, `results_table.py`, `flight_fast`.

## Šta je preneseno

38 smokeova čeka stanje umjesto „sačekaj N s pa provjeri" (po smokeu: tabela rizika u [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]]):

- **Run / vodič / zvuk (9):** `run_lane_swipe`, `run_pickups`, `run_revive_resume`, `run_progress_stones`, `run_bush_v2`, `levels_endless`, `tutorial_flow`, `level_path_swipe`, `audio`
- **Home / polje (10):** `home_layout`, `hub_coin_count`, `scatter_burst`, `meadow_trophy`, `field_grey`, `field_pip_walk`, `daily_chest_look`, `season_inventory`, `daily_goals`, `reduce_motion`
- **Arena / kamp (8):** `arena_session_end`, `arena_redesign`, `arena_v2_fields`, `arena_pour_light`, `arena_auto_merge_hub`, `basket_picker_v2`, `camp_sell_sections`, `arena_first_merge`
- **Hub / Settings (6):** `upgrade_sheet_v2`, `home_basket_picker`, `settings_screen`, `hub_chrome`, `activity_stats`, `settings_slider_touch`
- **Shop / Journal (5):** `coin_offers`, `premium_pip`, `wardrobe`, `text_clip_audit`, `rarity_colors_home`

Pravilo prenosa: gdje je integracija promijenila ponašanje, ostaje njeno ponašanje — mijenja se samo čekanje. Primjeri: `audio` zadržava čekanje učitavanja po napretku (#128), moj dio je samo duck; `reduce_motion` zadržava audit jednokratnih animacija; `coin_offers` koristi Shop probe talasa 2 (`BoostersProbe`, `SeasonsProbe`, `LooksProbe`); `rarity_colors_home` čeka album Journala (U4: `open_page` ne radi ništa dok sadržaj nije učitan); `premium_pip` čeka U2 stanje `WEARING_STATE`.

## Preskočeno i zašto

- `arena_tab_news`, `field_pip_tap`, `daily_gift`, `ember_fen` — integracija ih je u međuvremenu sama ojačala (`ae40b64`, `763eec9`, #145 `until_game`); ostavljeni kako jesu.
- `journal_claim`, `muncher_rig` — moja prva runda (`1c97f9b`) je već u integraciji.
- `companion_picker` — Mochi izlazi iz igre (`claude/remove-mochi`), smoke je obrisan; njegova ne-Mochi provjera (tap na nekupljeni Blossom u Ormaru → Shop) je u `wardrobe_shop_link_smoke`, već s čekanjem stanja. Moja izmjena je odbačena.
- Novi smokeovi talasa 2 (`journal_*`, `boost_*`, `season_sheet*`, `shop_support*`, `hub_coin_hold`) i `wardrobe_shop_link` su pisani s novim čekanjem — pušteni jednom s `-FrameDelayMs 80`; mijenja se samo onaj koji padne.

## Popravke poslije prvih pokretanja

- `upgrade_sheet_v2` (pao pod FD80 na `6919e85`): sekcija 6 (U3b, integracija) je tapala karticu 0,5 s poslije otvaranja sheeta dok ga je SheetSlide još klizao → pregled trake se nije otvorio; lice „Lv N" traje bljesak od 0,4 s, a tap od 5 sporih frejmova ga je preskočio („Max"). Sad čeka da sheet stane, a cijenu tapa u istom frejmu i odmah čita natpis.
- `premium_pip` (pao na `d370cae`, normalno): moja čekalica je čekala stanje `"owned"`, koje je U2 Looks preimenovao u `WEARING_STATE` → čekanje je isteklo (5 s), a toast od 2 s je nestao. Sad čeka `WEARING_STATE`.

## Izlaz smokeova dok hub učitava u pozadini (#39, `arena_nav_lock`, 2. 1.)

Integracija (`eb5b45b`): `arena_nav_lock_smoke` 2 od 4 pokretanja ispiše `OK`, pa pri izlasku `Parse Error … seed_pickup.tscn:12` / `coin.tscn:12` (preloadi `run_controller.gd`; greška nastaje u gašenju motora, poslije zatvaranja `godot.log`).

- **Zaštita (zajednički izlaz):** `CampSmokeUtil.restore_save()` — zove se tik prije `quit` u 260 skripti — prvo zove `drain_before_quit()` → `SmokeWait.drain_background()` (vraća broj učitavanja koja su bila u toku): pozadinska učitavanja huba i poslovi Pipa / Munchera se sačekaju dok je stablo cijelo, ne u gašenju. Ispiše `smoke exit: waited for N background loads …` kad je nešto zatekao. `MM_EXIT_DRAIN=0` je gasi (A/B).
- **Dokaz na `arena_nav_lock`:** 5 / 5 s `--frame-delay 70` (u jednom je izlaz zatekao 1 učitavanje u toku i sačekao ga) i 5 / 5 kroz `smoke-all -CleanSave -Workers 1`, kao integracija.
- **Ali pad se lokalno ne ponavlja ni bez zaštite:** 0 / 11 (5× `run_smoke`, od toga 3× FD70; 6× `smoke-all`). Zato 5 / 5 sam po sebi ne dokazuje popravku.
- **Proba `exit_drain_probe_smoke`:** izađe tačno dok hub u pozadini učitava run scenu (3 učitavanja u toku): 10 / 10 bez greške — i 5 bez zaštite. Igrin `BackgroundLoad._drain` na `tree_exiting` taj slučaj već pokriva; zaštita čeka 2–3 učitavanja 2–4 s ranije, dok motor još radi. Pad iz kruga je učitavanje koje `_drain` ne vidi — izvor nije nađen. Ako se ponovi: pusti ga s `--verbose` (katalog #39, dopuna).
- **Uzorak drugih smokeova s novim izlazom:** `arena_tab_news`, `meta_hub`, `shop_shell`, `season_home`, `run_pickups`, `journal_claim`, `coin_offers`, `home_layout`, `settings_screen`, `boost_track_sheet_run` — svih 10 OK. Nijedna nova greška `load_threaded_get` u logovima (curenje 2 `DummyTexture` u `run_pickups` postoji i u logovima od 31. 12.).
- Alat: `wip/b23-test-hardening/smoke_all_repeat.ps1` — jedan smoke N puta kroz `smoke-all.ps1` (isti put kao pun krug), iza kapije.

## Rezultati

Headless, čist save (prazan APPDATA po pokretanju), jedan Godot, kroz kapiju čuvara. Ćelija = prošlo / pokrenuto (najduže trajanje). FD80 = `--frame-delay 80` (svaki frejm spava 80 ms — kao zauzet laptop). Tabelu pravi `wip/b23-test-hardening/results_table.py`.

**Sažetak (2. 1. 2027.):**

- 171 pokretanje smokeova, 168 prošlo. Sva 3 pada su stvarni nalazi u testovima i ispravljena su (vidi „Popravke“ gore); poslije ispravke oba smokea prolaze 3 / 3 zaredom (2× normalno + FD80).
- Svaki preneseni smoke: zadnja 3 pokretanja zaredom prolaze (2× normalno + 1× FD80). Run, Shop / Journal, `reduce_motion` i `upgrade_sheet_v2` su na zadnjoj bazi `d370cae`; arena / hub / Settings na `6919e85` (sve 3 / 3), a ostali home smokeovi i ključni run smokeovi su na `d370cae` još jednom potvrđeni pod FD80.
- Talas 2 + `wardrobe_shop_link`: 20 / 20 prolazi pod FD80 bez ijedne izmjene.
- GUT na `d370cae` + grana: **930 / 930**, nijedna test skripta nije preskočena (#413).
- A/B (pravi bug ubačen u igru → smoke mora pasti): `duck_flat` → `audio` „duck should lower the music“; `look_every_zero` → `arena_session_end` „look point should update at most every 0.1 s“; `ramp_none` → `run_revive_resume` „full speed after -1 ms“ i „run time should slow down during the ramp“; `settings_no_close` → `settings_screen` „X did not close Settings“; `flight_fast` → `upgrade_sheet_v2` „flight took 318 ms, want about 550“. Ranije (25. 12.): `wobble_flat`, `thaw_short`, `no_awake` padaju; `header_jump` pada na drugoj provjeri.
- **Ne hvata:** `flight_slow` (let cvjetića 0,6 s duži) — rezervni tajmer u igri (`flight_time + 0,3 s`) ugasi `is_flying` prije sporih komada, a provjera (i prije prenosa) mjeri upravo `is_flying`. Nije greška čekanja; ako treba, provjera bi mjerila stvarni `piece_arrived` zadnjeg komada (ideja za kasnije, ne u ovoj grani).
- Kod igre (izvan `game/scripts/dev/`) poslije svakog kruga netaknut (`git diff` prazan).

| Smoke | 11f2f39 normalno | 11f2f39 FD80 | 6919e85 normalno | 6919e85 FD80 | d370cae normalno | d370cae FD80 |
|---|---|---|---|---|---|---|
| `run_pickups` | 2/2 (29 s) | 1/1 (43 s) | — | — | 1/1 (29 s) | 1/1 (50 s) |
| `run_revive_resume` | 2/2 (33 s) | 1/1 (39 s) | — | — | 1/1 (33 s) | 1/1 (36 s) |
| `audio` | 2/2 (31 s) | 1/1 (30 s) | — | — | — | 1/1 (52 s) |
| `levels_endless` | 2/2 (28 s) | 1/1 (31 s) | — | — | 1/1 (36 s) | 1/1 (39 s) |
| `tutorial_flow` | 2/2 (9 s) | 1/1 (10 s) | — | — | 1/1 (12 s) | 1/1 (14 s) |
| `home_layout` | 2/2 (21 s) | 1/1 (37 s) | — | — | — | 1/1 (47 s) |
| `arena_session_end` | 2/2 (12 s) | 1/1 (22 s) | — | — | — | 1/1 (24 s) |
| `run_lane_swipe` | 2/2 (41 s) | 1/1 (54 s) | — | — | 1/1 (31 s) | 1/1 (57 s) |
| `run_progress_stones` | 2/2 (18 s) | 1/1 (22 s) | — | — | 1/1 (25 s) | 1/1 (23 s) |
| `run_bush_v2` | 2/2 (21 s) | 1/1 (55 s) | — | — | 1/1 (23 s) | 1/1 (22 s) |
| `level_path_swipe` | 2/2 (67 s) | 1/1 (47 s) | — | — | 1/1 (36 s) | 1/1 (45 s) |
| `hub_coin_count` | 2/2 (28 s) | 1/1 (52 s) | — | — | — | 1/1 (34 s) |
| `scatter_burst` | 2/2 (27 s) | 1/1 (16 s) | — | — | — | 1/1 (8 s) |
| `meadow_trophy` | 2/2 (60 s) | 1/1 (38 s) | — | — | — | 1/1 (30 s) |
| `field_grey` | 2/2 (67 s) | 1/1 (46 s) | — | — | — | 1/1 (27 s) |
| `field_pip_walk` | 2/2 (74 s) | 1/1 (63 s) | — | — | — | 1/1 (47 s) |
| `daily_chest_look` | 2/2 (52 s) | 1/1 (64 s) | — | — | — | 1/1 (45 s) |
| `season_inventory` | 2/2 (62 s) | 1/1 (45 s) | — | — | — | 1/1 (37 s) |
| `daily_goals` | 2/2 (76 s) | 1/1 (80 s) | — | — | — | 1/1 (46 s) |
| `reduce_motion` | — | — | 2/2 (59 s) | 1/1 (133 s) | 2/2 (79 s) | 1/1 (139 s) |
| `arena_redesign` | — | — | 2/2 (16 s) | 1/1 (19 s) | — | — |
| `arena_v2_fields` | — | — | 2/2 (14 s) | 1/1 (14 s) | — | — |
| `arena_pour_light` | — | — | 2/2 (13 s) | 1/1 (23 s) | — | — |
| `arena_auto_merge_hub` | — | — | 2/2 (32 s) | 1/1 (63 s) | — | — |
| `basket_picker_v2` | — | — | 2/2 (23 s) | 1/1 (28 s) | — | — |
| `camp_sell_sections` | — | — | 2/2 (47 s) | 1/1 (42 s) | — | — |
| `arena_first_merge` | — | — | 2/2 (21 s) | 1/1 (20 s) | — | — |
| `upgrade_sheet_v2` | — | — | 2/2 (22 s) | **0/1 (38 s)** | 2/2 (87 s) | 1/1 (62 s) |
| `home_basket_picker` | — | — | 2/2 (24 s) | 1/1 (26 s) | — | — |
| `settings_screen` | — | — | 2/2 (53 s) | 1/1 (46 s) | — | — |
| `hub_chrome` | — | — | 2/2 (31 s) | 1/1 (31 s) | — | — |
| `activity_stats` | — | — | 2/2 (36 s) | 1/1 (30 s) | — | — |
| `settings_slider_touch` | — | — | 2/2 (19 s) | 1/1 (25 s) | — | — |
| `coin_offers` | — | — | 1/1 (25 s) | — | 2/2 (151 s) | 1/1 (113 s) |
| `premium_pip` | — | — | — | — | **2/4 (52 s)** | 2/2 (37 s) |
| `wardrobe` | — | — | — | — | 2/2 (93 s) | 1/1 (97 s) |
| `text_clip_audit` | — | — | — | — | 2/2 (203 s) | 1/1 (244 s) |
| `rarity_colors_home` | — | — | — | — | 2/2 (53 s) | 1/1 (63 s) |
| `wardrobe_shop_link` | — | — | — | — | — | 1/1 (23 s) |
| `boost_fast_tap` | — | — | — | — | — | 1/1 (48 s) |
| `boost_missing_to_camp` | — | — | — | — | — | 1/1 (56 s) |
| `boost_price` | — | — | — | — | — | 1/1 (6 s) |
| `boost_same_level` | — | — | — | — | — | 1/1 (29 s) |
| `boost_track_sheet_arena` | — | — | — | — | — | 1/1 (22 s) |
| `boost_track_sheet_run` | — | — | — | — | — | 1/1 (87 s) |
| `boost_track_sheet` | — | — | — | — | — | 1/1 (102 s) |
| `hub_coin_hold` | — | — | — | — | — | 1/1 (33 s) |
| `journal_book` | — | — | — | — | — | 1/1 (49 s) |
| `journal_claim` | — | — | — | — | — | 1/1 (49 s) |
| `journal_collect` | — | — | — | — | — | 1/1 (47 s) |
| `journal_detail` | — | — | — | — | — | 1/1 (78 s) |
| `journal_new_snapshot` | — | — | — | — | — | 1/1 (68 s) |
| `journal_run_seed` | — | — | — | — | — | 1/1 (10 s) |
| `journal_visit` | — | — | — | — | — | 1/1 (65 s) |
| `season_sheet_review` | — | — | — | — | — | 1/1 (75 s) |
| `season_sheet` | — | — | — | — | — | 1/1 (151 s) |
| `shop_support_free_coins` | — | — | — | — | — | 1/1 (48 s) |
| `shop_support` | — | — | — | — | — | 1/1 (57 s) |

Ukupno: 168 / 171 pokretanja prošlo.

Padovi:
- `upgrade_sheet_v2` (6919e85 FD80): exit 2
- `premium_pip` (d370cae normalno): exit 1
- `premium_pip` (d370cae normalno): exit 1

A/B (ubačen bug, mora pasti):
- `upgrade_sheet_v2` + `flight_slow` (d370cae): OK 
- `audio` + `duck_flat` (d370cae): FAIL exit 1
- `arena_session_end` + `look_every_zero` (d370cae): FAIL exit 1
- `run_revive_resume` + `ramp_none` (d370cae): FAIL exit 1
- `settings_screen` + `settings_no_close` (d370cae): FAIL exit 2
- `upgrade_sheet_v2` + `flight_fast` (d370cae): FAIL exit 1

## Alati (`docs/06-production/wip/b23-test-hardening/`)

- `run_smoke.ps1` — jedan posao (smoke, `-Import` ili `-Gut`): čeka kapiju čuvara (`ok_godot`, prazan `reserved_for`, ≥ 1400 MB), ispis Godota ide direktno u fajl (`%TEMP%\mm_b23h_runs\`), posao se ubija na 50 MB ili isteku roka, svaki put prazan APPDATA. `-Gut` pada i kad se neka test skripta ne učita (#413).
- `batch.ps1` — stavke `ime[:delayMs[:injekcija]]` zaredom; svaki ishod u `%TEMP%\mm_b23h_results.txt`; na kraju provjera da je kod igre netaknut.
- `ab_inject.py` — namjerni bugovi za A/B (`apply NAME` / `restore`): `wobble_flat`, `header_jump`, `thaw_short`, `no_awake`, `flight_slow`, `duck_flat`, `look_every_zero`, `ramp_none`, `settings_no_close`.
- `results_table.py` — tabela iz rezultata.

```powershell
.\docs\06-production\wip\b23-test-hardening\run_smoke.ps1 -Name run_pickups_smoke -FrameDelayMs 80
```

```powershell
.\docs\06-production\wip\b23-test-hardening\batch.ps1 -Items @("run_pickups_smoke", "run_pickups_smoke:80", "audio_smoke:0:duck_flat")
```

```powershell
python .\docs\06-production\wip\b23-test-hardening\ab_inject.py restore
```

## Povezano

- [[06-production/_index|← Produkcija]] · [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]] · [[06-production/build-23/integracija|integracija]] · [[05-technical/godot/greske-katalog|greske-katalog]] #115
