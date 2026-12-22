---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, dorade, ormar, mochi, pip, settings, arena]
povezano: [plan-build-21, plan-fix-tel-10, analiza-poslije-builda-21, muncher-premium-pip-izvjestaj]
ai_sažetak: "Build 21 P11 (10g bez g4 i g7): Mochi se bira u Ormaru (Pip | Mochi u zaglavlju), Pip na polju reaguje na tap (giggle → hop → huff → flop, budi se), red Rate Merge Meadow u Settings, Pip u Areni gleda sjemenku koju vučeš, nekupljeni skinovi u Ormaru vode u Shop."
---

# P11 — brze dorade (10g: g1, g2, g3, g5, g6)

> g4 (Sell all extra) ide uz Camp redizajn (P10, CD zip); g7 (politika privatnosti) je urađen u P7.

## Cilj

Pet malih stvari koje su većinom već napravljene, a nisu uvezane:

| # | Igrač vidi |
|---|---|
| g1 | U **Ormaru** bira ko trči: **Pip** ili **Mochi** (Mochi se otključa na Camp Lv 2) |
| g2 | Tap na **Pipa na polju** → Pip reaguje (hihot → skok → duri se → padne u nesvijest); spava → probudi se |
| g3 | **Settings → Privacy & help → „Rate Merge Meadow“** otvara stranicu igre na Playu |
| g5 | U **Areni** Pip gleda sjemenku koju vučeš |
| g6 | Nekupljen skin u Ormaru (Blossom, Sky) → tap vodi u **Shop** na tu karticu (do sada samo Sir Pip) |

## Stanje u kodu (istraženo 2026-12-22)

- **g1:**
  - `GameState.try_set_active_companion(id)` (vraća poruku), `is_companion_unlocked`, `get_active_companion_id`, `format_mochi_unlock_hint()`: sve postoji, **niko ih ne zove** iz UI-ja (stari Camp birač je nestao s redizajnom).
  - Run, rail i Arena već crtaju aktivnog (`pip_visual.gd`, `run_progress_rail.gd`, `pip_placeholder_control.gd`).
  - `poll_mochi_unlock_toast()` („Mochi joined the meadow! Pick a companion below.“) niko ne zove.
  - `ui/companion_slot.gd`: stari portret s fallback fontom, ne odgovara stilu Ormara.
  - Ormar (`ui/wardrobe_sheet.gd`): naslov Y57 (56 px), podnaslov Y125 (40 px), pozornica Y193; desna strana reda naslova je prazna.
- **g2:**
  - `data/pip/behaviors.json` → `field.tap` = prozor 3 s, koraci `tap_giggle` (0,7 s) → `tap_hop` (1,0) → `tap_huff` (1,4) → `tap_flop` (2,6); `sleep.wake_on` sadrži `tap`, izlaz `wake` (1,0 s). Sve animacije su u `animations.json` (front, base, reduce_motion `expr`).
  - `season_field.gd` `tap_at` gleda samo cvijeće i prazna mjesta.
  - FSM Pipa: `_PipState {NONE, WALK, SNIFF, SLEEP}`, `_wander_tween` + `_on_pip_idle_finished` → `_pick_next_pip_state`.
  - Host je `season_field_pip.gd` (`actor: UiPip`, `set_pose`, `play_apply`), `mouse_filter` IGNORE, pa tap stiže do polja.
- **g3:** `settings_screen.gd` `_build_privacy` → `_link_row(...)` + `OS.shell_open`. Nema reda za ocjenu.
- **g5:** `UiPip.look_at_point(p)` (glava i oči prate tačku; `null` = nazad) postoji, niko ga ne zove. Arena: `merge_arena_controller.gd` `_process` + `_get_dragging_chip()`, `arena_pip` = `pip_placeholder_control.gd` (`actor: UiPip`, Mochi = crtež).
- **g6:**
  - `item_card.gd`: `enabled = state != CARD_NONE or is_premium()` → Blossom i Sky pod velom ne reaguju na tap.
  - Sir Pip ide kroz `_on_premium_locked` → `shop_requested(slot, item)` → `main_menu._on_wardrobe_shop` → `shop.show_cosmetic_slot(slot, item)`.
  - `shop_screen._scroll_to_slot` nalazi samo premium karticu (`_premium_cards`), ne i karticu za coine (`_cosmetic_cards`).
  - U ostalim slotovima se nekupljene shop stvari ne prikazuju (`UiWardrobe.item_visible`), pa se g6 tiče samo Pip skinova.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | g1: **dvije pilule „Pip“ / „Mochi“** desno u redu naslova Ormara (196 × 80, portret 60 + ime 36/900), stil kao tabovi (aktivni PEACH + rub, ostali bijeli). Zaključan Mochi: blijeda pilula + katanac. | Tamo je i izgled Pipa (odluka vlasnika 2026-12-21 #10), a mjesto je prazno — ništa se ne pomjera. Novi crtež umjesto starog `companion_slot.gd` (stil Ormara). |
| 2 | g1: izbor se **sprema odmah** (`try_set_active_companion`), ne čeka Close kao skinovi. Poruka ide u podnaslov 3 s pa se vrati. Zaključan → `format_mochi_unlock_hint()` u podnaslovu + `ui_denied`. | Ko trči nije „izgled“ koji se probava na pozornici; poruka iz postojećeg API-ja. |
| 3 | g1: dok je Mochi otključan i još ga nisi vidio (`mochi_unlock_seen` false), na njegovoj pilul je **mint tačka** (kao „new“ na tabu); tap na Mochija je gasi (`poll_mochi_unlock_toast`). | Bez ovoga igrač ne zna da je Mochi stigao; postojeći flag, bez novog save polja. |
| 4 | g2: **redoslijed pogotka**: cvijet spreman za berbu → Pip → ostalo (cvijet koji raste, prazno mjesto). | Berba ne smije trpjeti (10e), a Pip često stoji uz cvijet; inače se na Pipa ne bi moglo tapnuti. |
| 5 | g2: pogodak Pipa = tijelo (sredina okvira, bez 20 % sa strane i 10 % odozgo), uz skalu po dubini. | Okvir 190 × 190 je veći od Pipa. |
| 6 | g2: novi tap unutar **3 s** od prethodnog → sljedeći korak (zadnji, `tap_flop`, se ponavlja); poslije pauze kreće ispočetka. Pip spava → `wake` (ne broji se kao korak). Za vrijeme reakcije stoji; poslije `length + 0,3 s` FSM nastavlja (`_on_pip_idle_finished`). Novo stanje `_PipState.TAP`. | Podaci iz `behaviors.json`; FSM se ne lomi. |
| 7 | g2: **Reduce motion**: animacije imaju `expr` (lice se mijenja, tijelo ne skače), poslije Pip ostaje miran (postojeće pravilo FSM-a). | Tap je radnja igrača, kao posjeta cvijetu. |
| 8 | g2: zvuk `pip_pop` na hihot / skok, `pip_thump` na duri se, `pip_bonk` na nesvijest, ništa na buđenje. | Postojeći zvukovi Pipa. |
| 9 | g3: red **„Rate Merge Meadow“ / „Tell us what you think on Google Play“** iznad Credits. Android: `market://details?id=com.mergemeadow.game`; ako ne uspije (ili nije Android) → `https://play.google.com/store/apps/details?id=com.mergemeadow.game`. Otvaranje ide kroz `link_opener` (Callable) da test ne otvara pravi preglednik. | In-App Review je build 22 (treba plugin). |
| 10 | g5: Pip gleda sredinu sjemenke koju držiš, **najviše 10× u sekundi**; pusti → `look_at_point(null)`. Ne za Mochija (crtež) ni s **Reduce motion** (ukras). | Plan 10g. |
| 11 | g6: nekupljen skin koji se prodaje za coine (Blossom 2500, Sky 2000) → tap → `shop_requested` → Shop · Looks skrola **na tu karticu**. `_scroll_to_slot` gleda i `_cosmetic_cards`. Ostaje pod velom, bez cijene na kartici (wardrobe_smoke zabranjuje „coins / price“ u Ormaru). | Isto kao Sir Pip (`muncher-premium-pip-izvjestaj.md:184`). |

## Koraci implementacije

1. g6: `item_card.gd` `is_shop_locked()`, `enabled`; `wardrobe_sheet.gd` veže i njih na `_on_premium_locked`; `shop_screen.gd` `_scroll_to_slot` + `_cosmetic_cards`.
2. g1: `wardrobe_sheet.gd`: klasa `RunnerPill`, `_build_runner_pick()`, `_on_runner_tapped(id)`, `_flash_sub(text)`; konstante u `UiWardrobe` (`RUNNER_*`).
3. g2: `season_field.gd`: `_PipState.TAP`, `_pip_hit(global)`, `_tap_pip()`, prozor i korak; `season_field_pip.gd`: `play_reaction(id) -> float`.
4. g3: `ui_settings.gd` (`rate`, `rate_sub`, `RATE_MARKET`, `RATE_WEB`), `settings_screen.gd` red + `link_opener`.
5. g5: `merge_arena_controller.gd`: `_sync_pip_look(delta)` u `_process`, reset na puštanje.

## Save i migracija

Nema novih polja. `companions.active_id` i `mochi_unlock_seen` već postoje u saveu.

## Testovi

- Novi **`companion_picker_smoke`**:
  - Camp Lv < 2: Mochi zaključan, tap → hint u podnaslovu, aktivni ostaje Pip;
  - Lv ≥ 2: tačka na Mochiju, tap → `get_active_companion_id()` = mochi, tačka se gasi, poruka; tap na Pip → nazad;
  - podnaslov se vrati poslije 3 s.
- Novi **`field_pip_tap_smoke`**:
  - 4 tapa na Pipa u 3 s → `tap_giggle`, `tap_hop`, `tap_huff`, `tap_flop` redom; 5. tap → `tap_flop`; pauza > 3 s → opet `tap_giggle`;
  - spava → tap → `wake`;
  - spreman cvijet ispod Pipa → bere se (Pip ne reaguje);
  - poslije reakcije FSM nastavi (Pip opet živi).
- `settings_screen_smoke`: red `LinkRow_Rate` postoji; tap otvara `market://…` (Android) ili https (desktop) kroz `link_opener`.
- g5: u `companion_picker_smoke` ne; dodatak u postojeći Arena smoke (`arena_first_merge_smoke` ili novi mali dio): dok se vuče sjemenka, `actor.look_target` je Vector2; poslije puštanja `null`.
- g6: `premium_pip_smoke` / `wardrobe_smoke` prolaze; novi dio u `companion_picker_smoke`: tap na Blossom pod velom → `shop_requested("pip_skin", "pip_blossom")`.
- Postojeći: `wardrobe_smoke`, `premium_pip_smoke`, `field_pip_walk_smoke`, `field_harvest_smoke`, `settings_screen_smoke`, `touch_scroll_smoke`, Arena smokeovi, GUT.

## Rizici

- Pilule u zaglavlju: zaglavlje je ručka za povlačenje Ormara. Pilule hvataju tap (STOP), pa se Ormar ne može povući preko njih — prihvatljivo (mala površina).
- Tap na Pipa usred hoda prekida hod; FSM poslije nastavlja.
- Dugačak hint za Mochija (≈ 50 znakova na 40 px) mora stati u širinu (1032 px): provjera u smokeu.

## Kriterij „gotovo“

- Testovi iz § Testovi prolaze; slika Ormara (Pip / Mochi) i polja pregledana.

## Rezultat

**Urađeno (2026-12-22):**

- **g1** `ui/wardrobe_sheet.gd` (`RunnerPill`, `_build_runner_pick`, `_sync_runner_pick`, `_on_runner_tapped`, `_flash_sub`, `runner_pill()` / `sub_text()` za testove), `visual/ui_wardrobe.gd` (`RUNNER_*`). Stari `ui/companion_slot.gd` ostaje neiskorišten (nije obrisan — build 22 čišćenje).
- **g2**:
  - `ui/season_field.gd`: `_PipState.TAP`, `_spot_at` (izdvojen iz `tap_at`), `_pip_hit`, `_tap_pip`, `pip_tap_step()`;
  - `ui/season_field_pip.gd`: `play_reaction(id) -> float`;
  - `visual/ui_pip.gd`: `UiPip.anim_length(id)`.
- **g3** `visual/ui_settings.gd` (`rate`, `rate_sub`, `RATE_MARKET`, `RATE_WEB`), `ui/settings_screen.gd` (`link_opener`, `_on_rate`; politika i podrška idu kroz isti opener).
- **g5** `camp/merge_arena_controller.gd` (`_sync_pip_look`, `_arena_pip_actor`, `is_pip_looking()`).
- **g6**:
  - `ui/item_card.gd`: `is_shop_locked()`; `enabled` se računa u `_sync`, pa prati promjenu stanja;
  - `ui/wardrobe_sheet.gd`: kartica ide na `_on_premium_locked`;
  - `ui/shop_screen.gd` `_scroll_to_slot`: i `_cosmetic_cards`.
- **Uz P11 (iz P5, ne trebaju novi Camp):**
  - **T14**: `camp_seeds` korak „Arena“ samo kad su vrata otvorena;
  - **T15**: lekcija `wardrobe_mochi` (jedna kartica na Mochi pilulu kad je otključan);
  - obje u `ui/guide/guide_hub.gd`.

**Dodatna odluka:** `is_pip_wandering()` je true i dok traje reakcija (tajmer, kao kod njuškanja i spavanja). Test mjeri da Pip stoji (pomak ≤ 0,5 px), a ne zastavicu.

**Testovi:**
- novi `companion_picker_smoke` (g1 + T15 + g6) OK;
- novi `field_pip_tap_smoke` (niz 4 + ponavljanje flopa, novi početak poslije prozora, buđenje, berba ima prednost, Reduce motion) OK;
- `settings_screen_smoke` § 7 (Rate iznad Credits, web van Androida; politika kroz opener) OK;
- `arena_session_end_smoke` + g5 (gleda, najviše 10× u s, nazad na puštanje, ne s Reduce motion) OK;
- `guide_smoke`: `camp_seeds` 4 ili 5 koraka zavisno od vrata;
- ostali (smoke-all, filter wardrobe / premium_pip / field_ / settings / touch_scroll / arena_ / shop / companion / season_home / home_ / run_smoke / levels_endless / pip_): **52 / 52 OK**; `guide_smoke` OK; GUT **184 / 184**.

**Slika:** Ormar s pilulama ide u screen-matrix u P12.

## Povezano

- [[plan-build-21]] · [[plan-fix-tel-10]] § 10g · [[analiza-poslije-builda-21]] · [[muncher-premium-pip-izvjestaj]] · [[_index|← Produkcija]]
