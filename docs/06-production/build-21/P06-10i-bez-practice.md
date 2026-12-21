---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, tutorijal, practice, arena, muncher, vodic, 10i, 10h]
povezano: [plan-build-21, analiza-tutorijala, P05-10h-tutorijal-analiza, P04-10j-tezina, plan-fix-tel-6e-tutorijal]
ai_sažetak: "P6 builda 21 (10i + popravke T1–T12 iz analize tutorijala): bez Practice runova — prvi run je Level 1 (s mirnim početkom), tutorijal se završi poslije prvog runa; Muncher spava do prvog spoja; redoslijed Arena lekcija; tap na osvijetljeni cilj radi; prva runda Arene 8 sjemenki; kraća Home lekcija; jedno ime Nibbs; čišćenje; prekretnica level_1."
---

# P06 — 10i: bez Practice runova (+ popravke tutorijala bez Campa)

## Cilj

Vlasnik: „Želim u potpunosti da izbacim dva practice levela na početku i odmah da tutorijal kreće od prvog levela.“ + iz 10h: „… muncher se u tom momentu kreće i jede a ne bi trebao dok se ne spoji prvo sjeme.“ Lista popravki: [[analiza-tutorijala]] § 7 (T1–T12).

## Stanje u kodu (2026-12-21)

| Gdje | Danas |
|---|---|
| `economy/tutorial.gd` | `RUN1 → RUN2 → FREE`; `advance_after_run` iz `finish_run` (i pad i izlazak); `notify_merge_completed` završi tutorijal ako nije |
| `game_state.gd` ~l.93–95, 1925–1983 | `TUTORIAL_RUN1/2_DURATION`, `uses_run_level_config() = tutorial_complete`, `get_run_duration` (45 / 60 s), `obstacles_enabled_for_run` (RUN2+), `is_tutorial_run1/2`, mrtvi `should_highlight_first_bed`, `notify_camp_play` (CAMP1) |
| `game_state.gd` `finish_run` | tutorijalski run: `played_level = 0`, rani izlaz — Level Path se ne pomjera |
| `run/run_controller.gd` l.427–447 | guide-off oblačić „Coins for the shop!“, RUN1 zagarantovano sjeme na 30 s, RUN2 scenarijska prepreka na 25 s; l.1003 `_apply_run_level_config` rani izlaz bez level konfiguracije; l.1365 RUN1 bez grmova |
| `visual/ui_run.gd:230` | `mode_text` → „Practice“ |
| `ui/loot_screen.gd:125` | „Continue“ dok tutorijal nije gotov |
| `ui/main_menu.gd` | korpa „Unlocks after your first 2 runs“; zaključan poklon = samo zvuk |
| `camp/merge_arena_controller.gd` | `_pour_available_seeds` → `_pest.on_seeds_poured(true)` (l.~1286); `_process` → `_pest.tick` (l.~739); poruka o Muncheru pri prvom sipanju (l.~866) |
| `ui/guide/guide_hub.gd` | `arena_muncher` provjeren prije `arena_merge` / `arena_tiers`; `home_field` 7 kartica |
| `ui/guide/guide_overlay.gd:130` | korak s dugmetom = `MOUSE_FILTER_STOP` preko cijelog ekrana → tap na osvijetljeni cilj se proguta |
| `visual/ui_camp.gd` | `GATE_MIN := 50` |
| `analytics/analytics_events.gd` | prekretnice `tutorial_done`, `first_merge`, `level_5` … |

## Dizajn i odluke

> **Vlasnik, 2026-12-21 (usred P6):** „tutorijal treba da ostane, onaj iz practice, samo ga prebaci da se dodaje na prvi level, dakle izbaci practice, ostavi tutorijal na prvom lvlu.“ → Sve lekcije iz Practice runova ostaju i idu u **Level 1** (prvi run): „Swipe to move“, „Dodge!“, „Grab coins“, „Collect seeds“, **„Bushes“** i „Reach the gate“, plus **zagarantovano sjeme** na 30 s. Zato T4 (Bushes tek od drugog runa) **otpada**, a zagarantovano sjeme **ostaje** (u t. 1 ispod precrtano).

1. **T1 — tutorijal = prvi run, i to Level 1.** `uses_run_level_config()` uvijek `true`; trajanje iz levela; prepreke uvijek uključene. `tutorial_complete` postaje `true` na **kraju prvog runa** (pređen, pad ili izlazak) — kao danas poslije Practice 2. Prvi run je pravi Level 1: `played_level = run_level`, pređen → Level Path ide na 2. Enum `TutorialStep` ostaje (stari saveovi); `step` se više ne koristi za ponašanje.
   - **Migracija:** save u RUN1 / RUN2 (nije završio) → sljedeći run je Level 1, ništa se ne gubi (vreća, coini ostaju). Završen tutorijal — isto kao prije.
   - Natpis „Practice“, `TUTORIAL_RUN1/2_DURATION`, `POST_TUTORIAL_RUN_DURATION`, `is_tutorial_run1/2`, RUN2 scenarijska prepreka (Level 1 ima prave prepreke, s mirnim početkom), guide-off „Coins for the shop!“ (samo bez vodiča — u igri ga nije bilo) → van. ~~RUN1 zagarantovano sjeme~~ → **ostaje** u prvom runu (vlasnik), u slobodnoj stazi na 30 s.
   - „Continue“ na plijenu: nedostižno poslije izmjene (plijen se računa poslije `finish_run`) → grana i `S_CONTINUE` van; natpis je „Next level“ / „Retry“.
   - Korpa: „Unlocks after your first run“.
2. **T3 — mirni početak prvog runa** (samo dok `tutorial_complete` = false): prvi red prepreka ne prije **8 s** od starta runa (lekcija „Swipe to move“ ionako zaustavi svijet na 0,6 s); prva **3** reda bez parova. **Odluka agenta:** samo prvi run — Level 1 ostaje težak kao stari Level 5 za sve ostale runove (P4).
3. ~~**T4 — „Bushes“ lekcija tek od drugog runa**~~ — **otpalo** (vlasnik: cijeli Practice tutorijal ostaje u Levelu 1). Grm i lekcija „Bushes“ su u prvom runu kao u Practiceu.
4. **T2 — Muncher spava do prvog spoja.** Dok `tutorial.merged` = false: sipanje ne budi Munchera (ostaje u gnijezdu, ne kreće se, ne jede, bez oblačića), `tick` se ne zove. Prvi uspješan spoj → probudi ga (`on_seeds_poured(true)`). Lekcije: `arena_tiers` se provjerava **prije** `arena_muncher` → redoslijed pour → merge → tiers → muncher. **Odluka agenta:** spava i van tutorijala sve dok prvi spoj nije urađen (stari igrač s `merged = true` ne primijeti ništa).
5. **T5 — tap na osvijetljeni cilj radi.** Korak s dugmetom i gestom „tap“ + cilj: overlay vraća `false` iz `_has_point` za tačke u rupi → dodir ide do dugmeta ispod (Play, cvijet, tab); overlay u `_input` vidi pušten dodir u rupi → korak ide dalje (zadnji korak = kraj lekcije, kao „Got it“). Ostatak ekrana i dalje blokiran.
6. **T6 — plijen:** dok `tutorial.merged` = false **i** plijen ne otvara vrata Arene (`arena_gate_open_with_loot`), glavno dugme je „Next level“ / „Retry“, „To Camp“ sporedno. **Odluka agenta:** čim igrač ima dovoljno za prvi spoj, „To Camp“ (vodi u Arenu) je glavno — inače ga nikad ne bi poslali na spajanje; poslije prvog spoja sve kao danas.
7. **T7 — prva runda Arene traži 8 sjemenki** (dvije gomile po 4) dok `merged` = false; poslije 50 kao danas (`GameState.arena_gate_min()` → `UiCamp.gate_min(merged)`; UiCamp ne smije čitati autoload — kompajlira se prije njega). Pilula „N / 8“, prozor „Not enough seeds“ isti tekst s novim brojem.
8. **T8 — kraća Home lekcija:** nova lekcija `home_play` = 2 kartice (Pages, pa Play — tap na Play pokrene level). Novi id jer stari `home_field` u saveu znači „vidio 7 kartica“. Nove lekcije od 1 kartice, svaka kad stvar postane bitna: `home_boosts` (prvi put kad je Boosts tačka upaljena), `home_basket` (korpa otključana), `home_gift` (poklon spreman), `home_looks` (Ormar ima nešto novo), `home_endless` (Endless otključan). Igrač koji je već vidio stari `home_field` (u `guide_seen`) ne dobije nove (označe se kao viđene pri učitavanju, `Tutorial.HOME_LESSONS_IN_OLD_FIELD`). Bez lanca: između dvije Home lekcije najmanje 45 s (`GuideHub.HOME_EXTRA_GAP_SEC`), i berba (`home_pick`) čeka isto. Tap na cilj kartice je i otvori (poklon, korpa, Boosts, Ormar); Endless samo „Got it“.
9. **T9 — zaključan poklon** za vrijeme tutorijala → prozor poklona „Unlocks after your first run“ (isti tekst kao korpa; ranije samo zvuk).
10. **T10 — jedno ime: Nibbs** — „Nibbs is awake!“, „Nibbs is awake — a T3 freezes him 1s.“ (`ui_popups.gd`, `arena_pest.gd`, `merge_arena_controller.gd`).
11. **T11 — čišćenje:** `notify_camp_play` + pozivi, `should_highlight_first_bed`, `uses_run_level_config`, `obstacles_enabled_for_run`, `ARENA_GATE_MIN`, `S_HINT_PLAY`, `S_RUN_TUT_COINS`, `S_CONTINUE`, oblačić runa `tutorial_cue`; debug „Reset tutorial“ = `Tutorial.reset_for_dev()` (i `merged`, i `arena_pest_shown`, i lekcije). **Odluka agenta:** ArenaCue tutorijalski red ostaje — to je rezerva kad je vodič isključen (`MM_GUIDE=0`, testovi, `popups_capture`), u igri se ne vidi.
12. **T12 — analitika:** nova prekretnica `level_1` (prvi pređen Level 1) prije `level_5`; `tutorial_done` = kraj prvog runa (isti ključ, novo značenje — upisano u changelog). Pristanak (UMP): **urađeno** — `admob_backend.form_open` (true dok je Googleov prozor na ekranu), `AdManager.is_consent_form_open()`, `GuideHub.tick` čeka. Stare instalacije koje su već poslale `tutorial_done` dobiju `level_1` označen bez slanja (da ne pokvari lijevak).

## Koraci implementacije

1. T1 + T3 + T4 (tutorial.gd, game_state.gd, run_controller.gd, ui_run.gd, loot_screen.gd, main_menu.gd, ui_popups.gd).
2. T2 + T10 + T7 (merge_arena_controller.gd, arena_pest.gd, guide_hub.gd, ui_camp.gd).
3. T5 (guide_overlay.gd), T8 + T9 (guide_hub.gd, main_menu.gd).
4. T6 (loot_screen.gd), T11, T12 (analytics_events.gd).
5. Testovi.

## Save i migracija

- Novih ključeva nema (`tutorial_complete`, `tutorial_step`, `first_arena_merge_done`, `guide_seen` ostaju).
- RUN1 / RUN2 bez `complete` → sljedeći run je Level 1; kraj tog runa završi tutorijal.
- `guide_seen` s `home_field` → dodaju se `home_boosts`, `home_basket`, `home_gift`, `home_looks`, `home_endless` (da stari igrači ne dobiju nove kartice za stvari koje znaju).
- Analitika: `level_1` za stare igrače koji su već prešli Level 1 → backfill (označi bez slanja), kao ostale prekretnice.

## Testovi

- `tutorial_flow_smoke` **prepisan** (umjesto novog `tutorial_level1_smoke`; isti fajl je bio test starog toka) (prazan save): prvi run = Level 1 (natpis „Level 1“, trajanje 60 s, uvod levela, bez „Practice“); mirni početak (nema reda prepreka prije 8 s; prva 3 reda bez parova); kraj prvog runa završi tutorijal; pređen → Level Path 2; stari save RUN2 → Level 1; korpa otključana poslije prvog runa; plijen „Next level“ primarno dok nema spoja.
- **Novi** `arena_first_merge_smoke` (**pravi Muncher** — `guide_smoke` ga gasi; vodič uključen za redoslijed lekcija): poslije sipanja Muncher u gnijezdu ≥ 5 s, ništa ne pojede, `is_active()` false; prvi spoj ga probudi; redoslijed lekcija pour → merge → tiers → muncher; prva runda vrata 8; poslije spoja 50.
- **Novi** `guide_tap_through_smoke`: tap u reflektoru (miš i `InputEventScreenTouch`) stigne do dugmeta i završi korak (zadnji = lekcija viđena; usred = sljedeći korak); tap van reflektora ne radi ništa.
- `guide_smoke`: `home_play` 2 koraka (zadnji tap), bez lanca lekcija, `home_gift` kao jedna kartica.
- Prepravljeni: `tutorial_flow_smoke`, `run_hud_v2_smoke`, `loot_next_level_smoke`, `muncher_rig_smoke`, `run_lane_swipe_smoke` (ako zavisi od RUN1), GUT `test_game_state_tutorial.gd`, `test_analytics_events.gd`.
- `smoke-all -CleanSave` filter `tutorial|guide|arena|run_|loot|muncher|home` + GUT cijeli.

## Rizici

- `tutorial_complete` čita mnogo mjesta (reklame prve sesije, korpa, poklon, Endless dugme, lekcije). Značenje ostaje „prošao uvod“, samo ranije → ponašanje se pomjera za jedan run, ništa novo se ne otključava prerano.
- Tap kroz overlay: `_has_point` u CanvasLayeru — provjeriti i mišem i pravim `InputEventScreenTouch` (pravilo iz CLAUDE.md).
- Vrata 8 u prvoj rundi: prva runda je kratka; poslije spoja normalna vrata. Lako se vraća (konstanta).

## Kriterij „gotovo“

Nema „Practice“ nigdje u igri; prazan save → Level 1 kao prvi run; Muncher ne jede prije prvog spoja (test s pravim Muncherom); T1–T12 urađeni ili jasno odgođeni s razlogom; GUT + filtrirani smokeovi zeleni.

## Rezultat

**2026-12-21 — gotovo.**

| Šta | Kako sada |
|-----|-----------|
| Prvi run | Level 1 (natpis „Level 1“, 60 s, uvod levela); pređen → Level Path 2, pad → ostaje 1; oba završe tutorijal |
| Lekcije u Levelu 1 | sve iz Practicea: Swipe to move, Dodge!, Grab coins, Collect seeds, Bushes, Reach the gate + zagarantovano sjeme na 30 s (jednom, slobodna staza 1 → 0 → 2) |
| Mirni početak (samo prvi run) | prvi red prepreka ne prije 8 s, prva 3 reda bez parova (`RunController.CALM_*`) |
| Stari save u Practiceu | sljedeći run je Level 1; vreća i coini ostaju |
| Arena, prvi put | 8 sjemenki otvara vrata; Nibbs spava do prvog spoja (ne jede); prvi spoj ga probudi + oblačić; lekcije pour → merge → Grow → Nibbs; poslije 50 |
| Plijen | „Next level“ / „Retry“ glavno dok igrač nije spajao, osim kad plijen otvara Arenu |
| Home | `home_play` (Pages, Play), pa po jedna kartica kad postane bitna, najviše jedna u 45 s; stari igrači ih ne dobiju |
| Vodič | tap u reflektoru stigne do dugmeta (miš i prst); čeka dok je Googleov prozor za pristanak otvoren |
| Analitika | `tutorial_done` = kraj prvog runa; nova `level_1` (stare instalacije je ne šalju naknadno) |

**Testovi (APPDATA u scratchu, čist save):**
- GUT **175/175** (novo: prvi run = Level 1, stari Practice save, vrata 8 → 50, stari `home_field` pokriva nove kartice, dev reset, `level_1` se ne šalje kasno, prozor za pristanak).
- Novi `arena_first_merge_smoke` OK, novi `guide_tap_through_smoke` OK, prepisan `tutorial_flow_smoke` OK.
- `smoke-all -CleanSave` (73 testa: tutorial / guide / arena / run_ / loot / muncher / home / camp / level / field / …): **69/73** u paraleli na 100 % CPU; 4 pala ponovljena sama → sva OK:
  - `arena_leftover_b`, `arena_round_cap` — očekivali vrata 50 na čistom saveu; sad postave `merged = true` (igrač koji je spajao);
  - `muncher_rig` (prozor odmrzavanja 0,25 s), `season_home` (Pip na nogama), `field_harvest` (sjeme još u letu) — vremenski pod opterećenjem; `field_harvest` sad u poruci piše vreću prije / poslije.
- `guide_smoke` OK (`home_play` 2 koraka, bez lanca, `home_gift` jedna kartica).

**Nije rađeno (ostaje):** Camp lekcije T13–T15 → P12 (Camp iz CD paketa, P10). Pristanak: vodič čeka prozor — provjera na pravom telefonu u EU ide uz P7 (`ads-emulator-check`).

## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
