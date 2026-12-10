---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, pristupacnost, reduce-motion, animacije]
povezano:
  - plan-fix-tel-6
  - plan-fix-tel-6e-tutorijal
ai_sažetak: "FIX-TEL-6b: jači Reduce motion — zajednički UiMotion helper i pravila (bez odskakanja, tresenja, konfeta, iskri i petlji u mirovanju; prelazi kraći ili fade), primijenjeno na sve ekrane; test broji čvorove koji se animiraju u mirovanju."
---

# 6b — jači Reduce motion

> Roditelj: [[plan-fix-tel-6|plan-fix-tel-6]]
> **Status: URAĐENO** (2026-12-08) — izvještaj [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]].

## Stanje

- Prekidač je u Settings („Fewer bounces and sparkles…"), vlasnik ga ima uključenog.
- 19 skripti ga pita (Pip, Muncher, Level Path, ambijent sezone, Journal „Loading", par stvari u runu).
- Ne pita ga ~40 skripti s animacijama, među njima: pop-upovi i oblačići (`ui_popups.gd`, `popup_modal`, `coach_bubble`, `popup_toast`, `float_pop`), prelaz stranica huba (`swipe_pager`), sezone i polje (`season_stage`, `home_v3_card_content`, `season_field_flower`), Arena (`merge_arena_controller` — combo prstenovi, iskre, poskakivanje čipova; `arena_seed_chip`, `merge_hint_mark`, `arena_seed_bag`, `arena_meadow_bg`), let coina i cvijeća (`coin_stream_fx`, nagrada puta), run (`run_controller` trzaj, `run_bush_fx`, `run_finish_gate` konfete, `run_banner`), Shop (`shop_buy_button` — 14 mjesta tresenja / odskoka), privlačenje pažnje (`ui_attention` — korpa i poklon se stalno tresu i trepću), Camp (`season_link_card`, `camp_stash_chip`, `camp_button`), Ormar.

## Pravila (šta Reduce motion znači od sada)

| Vrsta pokreta | Bez Reduce motion | S Reduce motion |
|---|---|---|
| Odskok / prebačaj (back easing, scale 1 → 1,12 → 1) | kao do sada | bez odskoka: direktno na kraj ili kratak fade |
| Tresenje, klimanje, trzaj ekrana | kao do sada | isključeno |
| Konfete, iskre, zrake, prstenovi koji se šire | kao do sada | isključeno (statični znak ostaje gdje nosi informaciju) |
| Petlje u mirovanju (trepćuće dugme, korpa koja se trese, lebdenje) | kao do sada | isključene; umjesto treptanja stalna oznaka (tačka / obrub) |
| Prelazi ekrana i sheetova | slide | kraći slide (≈ 55 % vremena), bez prebačaja |
| Letovi (coin / cvijet / sjeme do brojača) | 4–10 komada luk | 1 komad, kraće, ili samo brojač |
| Igra (run traka, padanje i vučenje čipova u Areni, sipanje) | — | ostaje: to je igra, ne ukras |

## Rješenje

1. **`scripts/visual/ui_motion.gd` (`UiMotion`)**: `on()`, `dur(sec)`, `pop(peak)`, `shake(px)`, `count(n)`, `allow_fx()`, `tween_pop(...)` — jedno mjesto za pravila iz tabele.
2. **Prolaz kroz sve skripte s animacijama** (lista u § Stanje + sve što audit nađe), svaka pita `UiMotion`.
3. **Audit u mirovanju**: `redraw_audit.gd` proširen — s uključenim Reduce motion na Homeu (sezone i polje), Campu (oba taba), Areni (mirno polje), Journalu i Shopu broji čvorove koji se crtaju ili mijenjaju transform svaki frejm. Cilj: 0 osim onoga što je igra ili stvarni napredak (npr. tačke „učitavam").

## Test

- `reduce_motion_smoke`: za svaki ekran iz audita broj animiranih čvorova u 2 s mirovanja = 0 (dozvoljena lista je eksplicitna u testu); popup otvoren s Reduce motion nema scale ≠ 1 ni u jednom frejmu; let coina pravi ≤ 1 sprite.
- Slike: isti ekrani s uključenim i isključenim prekidačem.

## Gotovo kad

- Audit prolazi, slike pokazuju da ništa ne odskače ni ne trepće, a igra (run, Arena) radi isto.
