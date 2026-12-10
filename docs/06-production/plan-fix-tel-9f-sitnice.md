---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, korpa, settings, album]
povezano:
  - plan-fix-tel-9
  - plan-fix-tel-8e-boostovi-korpa
ai_sažetak: "FIX-TEL-9f: korpa +10 % šanse za sjeme (×2 za izabranu vrstu ostaje), slider zvuka u Settings hvata dodir prije GUI-ja (tap bilo gdje postavi vrijednost), album bez natpisa „T3“."
---

# FIX-TEL-9f — sitnice

> Dio [[plan-fix-tel-9|FIX-TEL-9]]. Radio glavni agent (2026-12-10).

## 1. Korpa +10 %
- `GameState.LOADOUT_SPAWN_BONUS` 0,05 → **0,10**; `UiHomeField.LOADOUT_SPAWN_BONUS_PCT` 5 → 10. Izabrana vrsta i dalje pada ×2 (`LOADOUT_TYPE_WEIGHT`, 8f).
- Podnaslov korpe se puni iz konstanti → sad „… every seed is +10% more likely“. Pločica na polju i dalje „×2“.
- Testovi: `loot_logic_smoke` (0,10 i +0,10 šanse), `basket_picker_v2_smoke` („+10%“). Sim: zajedno sa 9c (polje) u završnom simu.

## 2. Slider zvuka na tap
- Simptom (telefon): tap na bar ne postavi vrijednost, mora se prevlačiti.
- Nalaz: na kompjuteru tap radi na sve načine (push_input dodir, `Input.parse_input_event` dodir + emulirani miš, klik mišem) — `settings_slider_touch_smoke` prolazi i na starom kodu. Razlika je samo na uređaju s dodirom: tamo Godotov `ScrollContainer` skrola na dodir (`DisplayServer.is_touchscreen_available()`, katalog #65), a i swipe huba (`SwipePager`, `_input`) gleda isti dodir; ko god preuzme gestu, slider ostane bez pritiska / puštanja.
- Ispravka: `_Slider` hvata dodir u **`_input`** (prije GUI-ja, ScrollContainera i swipea — isti obrazac kao `TouchScroller` / `SwipePager`): pritisak na baru (cijela visina reda 120 px + 28 px lijevo/desno) **odmah** postavi vrijednost i označi event obrađenim; gesta ostaje sliderova do puštanja (povlačenje radi kao i prije); emulirani miš s telefona se proguta (#60), pravi miš na kompjuteru radi kao prst; slider skrolan ispod TopBara ne prima dodir.
- Test: novi `settings_slider_touch_smoke` — tap na 20 / 50 / 80 %, tap iznad / ispod staze, tap s drhtajem prsta, povlačenje 10 → 90 % (hub iza ostane na istoj stranici), `Input.parse_input_event` dodir i klik mišem. `settings_screen_smoke` prolazi.
- **Provjeriti na telefonu** (headless ne može imati touchscreen).

## 3. Album bez „T3“
- Natpis „T3“ preko trećeg (kristalnog) slota je izbačen (`collection_journal_row.gd`, `UiJournal.TIER_TAG_*` + `tier_tag_style` obrisani). Tier se vidi po crtežu i redoslijedu slotova, raritet po boji reda.
- `rarity_colors_home_smoke` sad traži da `TierTag` i natpis „T3“ ne postoje. Slika: `fix-tel-9-slike/9f_album_bez_t3.png`.
