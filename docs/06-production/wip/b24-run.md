---
type: produkcija
status: draft
milestone: M8
tags: [build-24, run, wip, b8, d6, b14]
povezano:
  - run
  - dizajn-sljedeci-talas
  - CHECKPOINT
ai_sažetak: "Sačuvano stanje build 24 run grane (2026-12-25): #14 korpa na leđima gotova i testirana, #17 let cvijeta napisan i djelimično testiran (GUT), #18 Endless Calm/Brisk nije počet — koraci i komande za nastavak."
---

# Build 24 run · #14 / #17 / #18 — sačuvano za kasnije

Roditelj: [[06-production/build-24/run|run]] · spec: [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 12.4, § 12.7, § 12.8.

- **Grana:** `claude/b24-run` (worktree `small-polish-0d1dcf`), WIP commit poslije merge commita `5ee6c10` (`claude/design-next-wave-f58516` je već spojen).
- **Sačuvano:** 2026-12-25, na zahtjev vlasnika („da se ništa ne izgubi"). Godot nije pokretan poslije zadnjeg kruga testova.
- **Nije commitano:** slike u `docs/06-production/build-24/run-slike/` (pravilo: `*-slike/` se ne commita, prave se ponovo skriptom niže).

## 1. #14 Korpa na Pipovim leđima (§ 12.4, B8) — gotovo i testirano

**Šta radi:** kad je za run izabrana korpa (loadout boost sjemena), Pip nosi pletenu korpu na leđima, a u njoj je cvijet te vrste.
- **Run:** pogled odozgo. Korpa je nad tijelom, a ispod glave.
- **Traka napretka:** pogled sprijeda. Korpa viri iza Pipa s desne strane.
- **Bez korpe za run:** nema ni korpe na leđima.
- **Svi skinovi:** važi za sva 4 skina. Kod Sir Pipa korpa ide preko plašta.
- **Reduce motion:** korpa ostaje i kad se rig ponovo izgradi (nema animacije, pa nema ni posebne RM verzije).

**Fajlovi:**
- `scripts/art/pip_basket_gen.py` pravi `game/assets/run/basket/pip_basket_{top,front}.svg`. Njihovi `.import` fajlovi su commitani.
- `game/scripts/visual/ui_pip.gd`: `BASKET_ATTACH`, `set_basket()`, `has_basket()`, `_attach_basket()`.
- `game/scripts/visual/pip_visual.gd`, `game/scripts/run/run_progress_rail.gd` (`set_basket`).
- `game/scripts/run/run_controller.gd` (`_apply_back_basket()` u `_reset_common`).
- Smoke `game/scripts/dev/run_basket_back_smoke.gd`, bench `b24_items_bench.gd`, slike `b24_items_capture.gd`.
- Poslije prve slike korpa na traci je podignuta na `pos (58, -46)`. Prije je bila prenisko, kod kamena.

**Testovi (zadnji krug, 2026-12-25 ~12:43, sve exit 0):**

| Test | Rezultat |
|---|---|
| `run_basket_back_smoke` (pravi swipe, 4 skina, z-red, RM, run bez korpe) | OK (67 s) |
| `run_progress_stones_smoke` | OK |
| `pip_rig_smoke` | OK |
| `run_hud_v2_smoke` | OK |
| `run_lane_swipe_smoke` | OK |
| GUT (cijeli) | **342 / 342**, 3034 asserta, 41 skripta |

**FPS A/B** (`MM_BENCH=basket`, isti run bez/sa korpom, svijet očišćen, zagrijano, 360×640 opengl3):

| Mjerenje | A (bez) | B (sa) | Δ |
|---|---|---|---|
| basket, 1. krug | 4,379 ms | 4,516 ms | +0,136 ms |
| basket, 2. krug | 4,287 ms | 4,844 ms | +0,556 ms |
| basket_rm, 1. krug | 3,742 ms | 3,893 ms | +0,151 ms |
| basket_rm, 2. krug | 4,866 ms | 3,582 ms | −1,284 ms (šum) |

Zaključak: trošak je reda šuma, ≤ +0,6 ms (2 Sprite2D po Pipu). „Worst" frejmovi (115–312 ms) su od opterećenog laptopa, a ne od korpe. Prvi, neizolovani krug je dao +2,29 ms i to se ne računa.

**Slike** (`run-slike/1080x1920_b14_*.png`): `classic`, `blossom`, `sky`, `knight`, `rm`, `none`.

**Ostaje za #14:** `text_clip_audit_smoke` (nema teksta, ali pravilo traži), red u `build-24/run.md` (pod-plan, rezultati), changelog.

## 2. #17 Let cvijeta pri nadogradnji (§ 12.7, D6) — napisano, djelimično testirano

**Šta radi:** pri kupovini nivoa boosta u sheetu nadogradnji 3–5 cvjetića plaćene vrste (T3, isječena slika) i 1 coin polete od cijene do tačke novog nivoa.
- Vrijeme: 0,45 s za prvi komad (rasip 0,12 + zastoj 0,03 + let 0,30), pa razmak 0,05 s.
- Tačka se upali tek kad stignu i „popne" 1 → 1,2 → 1 (0,2 s).
- Reduce motion: nema leta, tačka se odmah upali kao i prije.
- Rezervni tajmer upali tačku i ako se sheet zatvori usred leta.

**Fajlovi:**
- `upgrade_card.gd`: `play_buy_flight()`, `is_flying()`, `flight_time()`, konstante `FLY_*`.
- `upgrade_price_button.gd`: `flower_point()`, `coin_point()`, `_price_layout()`.
- `scatter_burst.gd`: tajming po instanci; podrazumijevani se ne mijenja, `total_time()`.
- `camp_plant_draw.gd`: `cropped_texture()`.
- `main_menu.gd`: `_play_upgrade_flight()` iz `_flash_upgrade()`.

**Testirano:** GUT `test/unit/test_upgrade_flight.gd`, 7 testova, svi prolaze (u krugu 342/342):
- tajming iz speca;
- 3–5 cvjetića + 1 coin;
- tačka čeka let pa „popne";
- Reduce motion bez leta;
- let kreće s cijene i završava na tački;
- ScatterBurst default nepromijenjen (run / grm / polje);
- `cropped_texture`.

**Napisano, a NIJE pokrenuto:**
- `upgrade_sheet_v2_smoke.gd` ima novi dio 3b. Pravim dodirom na Loot Lv2 → Lv3 provjerava:
  - 1 let i 4 komada;
  - da leti plaćeni ★3 cvijet;
  - trajanje oko `flight_time(2)`;
  - pop tačke Lv3;
  - da su komadi vraćeni;
  - `Lv 3 / 4`.

  Uz to provjerava da Magnet pod Reduce motion nema leta.
- `main_menu.gd` (`_play_upgrade_flight`) nije učitan ni u jednom testu. Kompajliranje tog fajla nije potvrđeno.

**Ostaje za #17:**
- pokrenuti `upgrade_sheet_v2_smoke`;
- `_bench_upgrade` u benchu i `_upgrade_shots` u capture skripti (obje skripte ih već zovu preko `has_method`);
- slike usred leta;
- `text_clip_audit_smoke`;
- run.md, changelog.

## 3. #18 Endless Calm / Brisk (§ 12.8, B14) — NIJE počet

Kod nije mijenjan. Pročitano je i odlučeno sljedeće.

**Pravila (spec):**
- Uz rekord sezone ≥ 4:00 dugme Endless nudi `Start: Calm` · `Start: Brisk`, uz podnaslov `Skip the easy first 2 minutes.`. Zadnji izbor se pamti po sezoni, a Calm je default (Pillar 2).
- Brisk = sat i težina od 2:00. Plijen je isti, rekord je zajednički.
- Polje broji stvarno odigrano vrijeme.

**Gdje šta ide:**
- `game_state.gd`:
  - obrisati `enum EndlessDifficulty` (red ~98), `var endless_difficulty` (~260), ključ u saveu (~669) i učitavanje (~980). Stari saveovi samo imaju višak ključa, što ne smeta.
  - `begin_endless_run(difficulty)` (~2145) → `begin_endless_run(brisk := false)`.
  - Dodati:
    - `ENDLESS_BRISK_START_SEC = 120`, `ENDLESS_BRISK_UNLOCK_SEC = 240`;
    - `var endless_start_sec` (0 / 120; Retry kroz `begin_fresh_run` ga zadržava, a `begin_campaign_run` ga vraća na 0);
    - `var endless_start_choice: Dictionary` (sezona → "brisk", ide u save);
    - `is_endless_brisk_open(season)`, `endless_choice(season)`, `set_endless_choice(season, brisk)`;
    - `run_start_clock()`.
  - `finish_run` (~2012): `run_counts_for_field(failed, elapsed - run_start_clock(), run_is_endless)`. Brisk 2:00 → 3:30 = 90 s, pa se ne broji za polje.
- **„Dnevni zadaci":** jedini dnevni zadatak je Arenin i ne mjeri vrijeme, a `activity_log.note_run` broji runove, ne sekunde. Ostaje samo polje. Zapisati pod „Odluke za vlasnika".
- `run_controller.gd`:
  - `start_run()`: `elapsed = GameState.run_start_clock()` i `_next_bush_at = elapsed + UiRun.BUSH_FIRST_AFTER`. `_reset_common` već računa `_gust_step`, Pace i `_best_at_start` iz `elapsed`.
  - `_reset_endless_goals` već preskače ciljeve koje je sat prešao, pa nema toasta 1:00/2:00 na startu.
  - Telemetrija: dodati `"start_sec"` u `_telemetry_row`.
- `run_bonus.gd` `GoldenPlan.start_endless(start_sec := 0.0)`: prvi termin `golden_bush_endless_at(k) ≥ start_sec + 45`. Za Brisk je to 165 s, tj. isti ritam kao Calm (45 s od starta). Za Calm se ništa ne mijenja.
- **UI:** `main_menu.gd` `_on_endless_play_pressed` (~496).
  - Ako je Brisk otvoren, otvara se `PopupModal` „Endless" (`decision`, `dismiss_on_scrim`) s dva `PopupButton`-a: `Start: Calm` i `Start: Brisk`, s podnaslovom ispod Brisk. Zapamćeni izbor je `primary`, red dugmadi je uvijek isti.
  - Inače Endless kreće odmah kao danas.
  - Preporuka za vlasnika: modal, a ne prekidač na samom dugmetu, jer na dugmetu 236×124 nema mjesta.
- **Testovi:**
  - GUT `test_endless_brisk`: početni sat 120, config = `get_endless_config_at(120)`, polje broji stvarno vrijeme, zlatni grm prvi na 165, izbor se pamti po sezoni, bez rekorda nema Brisk.
  - Smoke `endless_start_choice_smoke`: izbor se vidi tek uz rekord ≥ 240 s; pravi dodir na Brisk → run sa satom 2:00.
  - Bench `_bench_brisk`, slike modala i HUD-a sa satom 2:00.

## 4. Koraci redom (za nastavak)

1. Na `claude/b24-run` pročitaj ovaj fajl; `git log` mora imati WIP commit.
2. #17: pokreni `upgrade_sheet_v2_smoke`; ako `main_menu.gd` ne kompajlira, popravi. Napiši `_bench_upgrade` i `_upgrade_shots`, napravi bench i slike, pa `text_clip_audit_smoke`.
3. #14 + #17: dopuni `build-24/run.md` (pod-plan, Odluke za vlasnika, Rezultati) i changelog `## 2026-12-25`. Katalog grešaka od **#140**: „smoke koji statički referencira klasu što koristi autoload `GameState` (npr. `RewardBush`) ne kompajlira → Godot visi do timeouta; učitaj skriptu u runtimeu (`load(...).call`)".
4. #18 po § 3 iznad, u zasebnom commitu.
5. Na kraju: GUT + povezani smokei (run, upgrade sheet, endless: `levels_endless_smoke`, `endless_goals_smoke`, `field_run_gate_smoke`), `text_clip_audit_smoke`, pa izvještaj.

Pravila koja važe:
- najviše jedan Godot proces, i to samo uz ≥ 1 GB slobodnog RAM-a;
- uvijek `--audio-driver Dummy`, bez prozora (slike van ekrana);
- nikad `godot-run.ps1` / `godot-open.ps1`;
- APPDATA na scratch kopiju;
- bez punog smoke-alla;
- prije commita vrati `.import` LF šum.

## 5. Komande za provjeru

U **novom** PowerShell prozoru (APPDATA ostaje promijenjen do kraja prozora), iz korijena worktreea:

```powershell
$G = "C:\Users\Alem\Downloads\Godot_v4.7-stable_win64.exe\Godot_v4.7-stable_win64.exe"
$env:APPDATA = "$env:TEMP\mm_appdata_b24"; New-Item -ItemType Directory -Force "$env:APPDATA\Godot\app_userdata\Merge Meadow" | Out-Null
```

Smoke (headless):

```powershell
& $G --headless --audio-driver Dummy --path game -s res://scripts/dev/run_basket_back_smoke.gd
```

```powershell
& $G --headless --audio-driver Dummy --path game -s res://scripts/dev/upgrade_sheet_v2_smoke.gd
```

GUT (cijeli ili samo jedan fajl):

```powershell
& $G --headless --audio-driver Dummy --path game -s res://addons/gut/gut_cmdln.gd -gexit
```

```powershell
& $G --headless --audio-driver Dummy --path game -s res://addons/gut/gut_cmdln.gd -gexit -gselect=test_upgrade_flight
```

Bench i slike (treba renderer; prozor van ekrana, bez zvuka). `MM_BENCH` = `basket` / `upgrade` / `brisk`, `MM_PART` isto:

```powershell
$env:MM_BENCH = "basket"; & $G --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution 360x640 -s res://scripts/dev/b24_items_bench.gd
```

```powershell
$env:MM_PART = "basket"; $env:MM_OUT = "$PWD\docs\06-production\build-24\run-slike"; & $G --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution 360x640 -s res://scripts/dev/b24_items_capture.gd
```

`.import` šum poslije importa: `git diff --ignore-cr-at-eol --name-only` pokaže prave izmjene, a sve ostale `.import` vrati sa `git checkout -- <fajl>`.
