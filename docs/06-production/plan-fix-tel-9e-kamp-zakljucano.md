---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, kamp, boostovi, trade, ux]
povezano:
  - plan-fix-tel-9
  - plan-fix-tel-8e-boostovi-korpa
  - plan-fix-tel-9d-fali-resurs
ai_sažetak: "FIX-TEL-9e: Camp čuva i cvijeće potrebno za SLJEDEĆI nivo boostova (Magnet, Loot Boost, Twin Seeds sezone sheeta) kao što čuva zlatni ★3 za sljedeću sezonu — katanac + „Kept · N / M“ na čipu, držanje Trade staje na granici, ispod granice roza traka „Magnet needs N more of these“; sezona + boost se sabiraju i imenuju zajedno."
---

# FIX-TEL-9e — Camp zaključava cvijeće potrebno za boostove

> Roditelj: [[plan-fix-tel-9|FIX-TEL-9]] · prethodi: [[plan-fix-tel-9d-fali-resurs|9d]] · sheet boostova: [[plan-fix-tel-8e-boostovi-korpa|8e]] · 2026-12-10

## Zahtjev vlasnika

„U Campu želim da su određena sjemena zaključana, kao što je zlatni treći zaključan jer treba za sljedeću sezonu — ali i ostali drugi i treći potrebni za boostove trebaju biti zaključani zbog tih boostova; testeri su prodali sve treće pa su im trebali za boostove. Mora ih upozoriti da ne prodaju, kao kad tapneš Harvest Pumpkin i hoćeš trejdati: upozori te, ima katanac i piše ‚Frost Orchard needs 39 more of these‘. Isti tekst hoću za boostove s Home sekcije.“

## Nalazi iz koda (stanje prije)

- Rezerva postoji samo za sezonu: `camp_controller._reserve_info()` → ★3 prethodne besplatne sezone (`star3_type_id_for_season(previous_free_id_for(next))`), `need = SeasonDef.t3_flowers_required` (Frost Orchard = 40 Harvest Pumpkin). Isto računa `GameState.upgrade_flower_reserve(type_id)` (za KeptNote na sheetu boostova).
- Ponašanje rezerve (`camp_hold_floor_smoke`): iznad granice — samo badge „Kept · N / M“ (katanac `icon_reserved`), Trade normalan; na granici — držanje staje, stanje `holdstop`, traka „Hold stopped · Frost Orchard keeps 40“, dugme „Sell 1“; ispod granice — stanje `warn`: roza dugme s katancem, roza traka **„Frost Orchard needs N more of these“**, tap i dalje prodaje po 1 (držanje ne).
- Rezervisani tip ide na kraj liste (`_crystal_entries`, 2026-10-16: prvo ono što se slobodno prodaje).
- **Bug (vidi `9e_prije_*`):** na čipu se vidi samo katanac u maloj pilulici — labela „Kept · 6 / 40“ je skupljena na 1 px (`clip_text` + `custom_minimum_size.x = 1` u badgeu koji je `SIZE_SHRINK_BEGIN`). Test čita tekst, pa nije pao.
- Boostovi: sljedeći level `L` staze plaća `UP_FLOWER_COSTS[L]` cvijeća vrste `upgrade_flower_type(season, L)` (L0 = 5 × prvi ★2, L1 = 10 × drugi ★2, L2 = 2 × ★3, L3 = 5 × ★3); sezona = `upgrade_sheet_season_id()`; nivo po sezoni `get_upgrade_level(track, season)`. Kupovina smije potrošiti sve (i Kept sezone — samo KeptNote upozori).

## Pravilo (odluka)

- **Boost rezerva** vrste X = zbir cijena **sljedećeg** levela svake staze (Magnet, Loot Boost, Twin Seeds) **sezone sheeta** čiji sljedeći level plaća baš X. Staza na max ne traži ništa. Primjer Country Bloom, nivoi 0 / 1 / 0: Barn Tulip 5 (Magnet) + 5 (Twin Seeds) = **10**, Sunfence **10** (Loot Boost), Harvest Pumpkin 0 za boostove.
- **Ukupna granica** = rezerva sezone + boost rezerva (zbir — oba potrošača traže svoje). Pumpkin kad su Magnet i Loot na L2: 40 (Frost Orchard) + 2 + 2 = 44.
- Ponašanje je **isto kao kod sezone** (vlasnik: „isti tekst, katanac, upozori“): badge s katancem, držanje staje na granici, ispod granice roza traka + katanac na dugmetu, tap i dalje prodaje po 1 (svjestan izbor igrača).
- Kupovina boosta i dalje troši te cvjetove (rezerva je baš za njih) — `spendable_upgrade_flowers` se ne mijenja.

## UX / tekstovi

| Ko čuva | Traka ispod granice | Traka na granici (držanje stalo) |
|---|---|---|
| sezona (kao prije) | „Frost Orchard needs 3 more of these“ | „Hold stopped · Frost Orchard keeps 40“ |
| jedan boost | „Magnet needs 2 more of these“ | „Hold stopped · Magnet keeps 5“ |
| dva boosta | „Magnet & Twin Seeds need 6 more of these“ | „Hold stopped · Magnet & Twin Seeds keep 10“ |
| sva tri | „Boosts need 12 more of these“ | „Hold stopped · Boosts keep 15“ |
| sezona + boost | „Frost Orchard & Magnet need 3 more of these“ | „Hold stopped · Frost Orchard & Magnet keep 42“ |
| sezona + 2–3 boosta | „Frost Orchard & Boosts need … more of these“ | „… & Boosts keep …“ |

- Ako tekst ne stane u traku (dugo ime sezone), font trake se smanjuje 36 → najmanje 28 px; tek onda „…“.
- Čip: badge **katanac + „Kept · have / need“** (popravljen da se tekst vidi). Boja badgea: sezona → tint sljedeće sezone (kao prije); samo boost → tint sezone sheeta (ista pilula kao naslov sheeta boostova); na granici amber (kao prije).
- Redoslijed liste: slobodni, pa boost-rezervisani, pa sezonom rezervisani zadnji.

## Arhitektura

- `game_state.gd` (`upgrade_*`): `UPGRADE_TRACKS`, `upgrade_boost_needs(type_id, season_id = "") -> Array[Dictionary]` (`{track, level, cost}`), `upgrade_boost_reserve(type_id, season_id = "") -> int`, `upgrade_shortfall(track, season_id = "")` (za 9d).
- `ui_camp.gd`: `BOOST_NAMES`, `reserve_who_text(season_name, tracks)`, `warn_strip_text(stop, who, need, left, plural = false)` (stari pozivi rade), `reserved_badge_style(season_id, at_floor, boost = false)`.
- `camp_controller.gd`: `_reserve_info()` ostaje (sezona); novo `_reserve_for(type_id)` sabira sezonu + boostove i vraća `{need, season_*, boosts, who, plural}`; `_crystal_entries` (redoslijed), `_apply_reserve_to_chip`, potpis grida uključuje boost rezervu (rebuild kad se nivo ili sezona sheeta promijeni).
- `camp_trade_bar.gd`: tekst iz `who` / `plural`, skupljanje fonta trake.
- `camp_stash_chip.gd`: popravka labela badgea (širina po tekstu), `set_reserved(..., boost := false)`.
- `upgrade_card.gd`: `NAMES` = `UiCamp.BOOST_NAMES` (jedno mjesto za imena).

## Rubni slučajevi

- Sezona bez dva ★2 (pad na ★3) → boostovi L0 / L1 traže ★3 → sabira se sa sezonom.
- Igrač otvori polje druge sezone → sezona sheeta se mijenja → Camp pri sljedećem ulasku računa za nju (potpis grida).
- Kupljen level → granica se pomjeri na sljedeći level (ili nestane na max).
- Bez sljedeće besplatne sezone → ostaje samo boost rezerva.
- Sjeme (Seeds tab) se nikad ne zaključava.
- Postojeći testovi: `camp_hold_floor_smoke` / `camp_crystal_select_smoke` / `fixes_1016_smoke` / `camp_layout_smoke` koriste čist save (nivoi 0 → tulip rezervisan 15); provjeriti da im se ništa ne mijenja (pumpkin i dalje zadnji, tekstovi sezone isti).

## Test plan

- Novi `dev/camp_boost_reserve_smoke.gd`: (1) Barn Tulip potreban Magnetu → katanac, „Kept · 3 / 5“, sortiran iza slobodnih; (2) traka ispod granice tačno „Magnet needs 2 more of these“; (3) držanje staje na granici, „Hold stopped · Magnet keeps 5“, tap prodaje dalje; (4) dva / tri boosta → imena i zbir; (5) pumpkin: sezona + boost → „Frost Orchard & Loot Boost need …“, zbir; (6) max nivo → nije rezervisan; (7) kupovina levela pomjeri granicu; (8) Seeds nisu zaključani; (9) labela badgea ima stvarnu širinu (tekst se vidi).
- Postojeći: `camp_hold_floor_smoke`, `camp_crystal_select_smoke`, `fixes_1016_smoke`, `camp_layout_smoke`, `camp_section_fixed_smoke`, `camp_trade_*`, `rarity_colors_camp_smoke`, `upgrade_sheet_v2_smoke`, `upgrades_per_season_smoke`.
- Slike `fix-tel-9-slike/9e_*`: prije / poslije Flowers taba (tulip, sunfence, pumpkin odabran), traka s imenima.

## Rezultat (2026-12-10)

Urađeno po pravilu gore (zbir sezona + boostovi, „meka" granica kao kod sezone). Tekstovi (tačno, provjereni testom):

- „Magnet needs 2 more of these" · „Hold stopped · Magnet keeps 5"
- „Magnet & Twin Seeds need 6 more of these"
- „Boosts need 11 more of these" · „Hold stopped · Boosts keep 15"
- „Frost Orchard & Magnet need 2 more of these" · „Frost Orchard & Boosts need 4 more of these" · „Hold stopped · Frost Orchard & Boosts keep 47"
- samo sezona — nepromijenjeno: „Frost Orchard needs N more of these", „Hold stopped · Frost Orchard keeps 40"
- badge „Kept · 3 / 5" (sada se vidi tekst, ne samo katanac)

Fajlovi: `autoload/game_state.gd` (`UPGRADE_TRACKS`, `upgrade_boost_needs`, `upgrade_boost_reserve`), `visual/ui_camp.gd` (`BOOST_NAMES`, `reserve_who`, `warn_strip_text(…, plural)`, `reserved_badge_style(…, boost)`), `camp/camp_controller.gd` (`_reserve_map` / `_reserve_entry`, redoslijed, potpis grida), `camp/camp_trade_bar.gd` (množina + smanjenje fonta trake 36 → 28), `camp/camp_stash_chip.gd` (popravka labele badgea, tint boosta), `ui/popup/upgrade_card.gd` (`NAMES = UiCamp.BOOST_NAMES`).

Testovi: novi `dev/camp_boost_reserve_smoke.gd` — OK (jedan / dva / tri boosta, sezona + boost, držanje staje na zbiru, tap ispod granice prodaje 1, max nivo, „kupovina" pomjeri granicu, sjeme nikad zaključano, otvoreno polje druge sezone). `camp_hold_floor_smoke`, `camp_crystal_select_smoke`, `fixes_1016_smoke`, `camp_layout_smoke` i ostali camp smokeovi prolaze (hold_floor je i prije bio povremeno crven — vidi izvještaj).

Slike: `9e_prije_20x9_kamp_{tulip,sunflower,pumpkin}.png` (badge bez teksta, tulip bez katanca) i `9e_poslije_{20x9,16x9}_kamp_{tulip,sunflower,pumpkin,pumpkin_sezona_boost}.png`.

Otvoreno za vlasnika: (1) rezerva samo za sezonu sheeta (otvoreno polje / aktivna), ne za sve sezone; (2) meka granica (tap i dalje prodaje) kao kod sezone, ne tvrda blokada; (3) tekst „Magnet needs…" umjesto „Magnet Lv 3 needs…" (kraće, isti obrazac kao sezona); (4) lekcija vodiča za Camp još ne spominje boostove.
