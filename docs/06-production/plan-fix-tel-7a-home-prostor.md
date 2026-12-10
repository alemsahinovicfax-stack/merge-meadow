---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, home, layout, ux]
povezano:
  - plan-fix-tel-7
ai_sažetak: "FIX-TEL-7a: na visokim telefonima kartica sezone raste do tačkica (umjesto ~480 px praznog), a dodatna visina nosi traku stanja sezone (level / livada / Endless rekord ili uslov otključavanja / cijena teme)."
---

# 7a — prazan prostor ispod kartica sezona

> Roditelj: [[plan-fix-tel-7|plan-fix-tel-7]]

## Stanje

`UiHomeV3.CARD_RECT = Rect2(24, 172, 1032, 1160)` je u koordinatama stranice 1080 × 1633. `season_stage.gd` na višoj stranici spušta Play i tačkice za `extra_y = page.y − 1633`, a kartica ostaje 1160 visoka → na 20:9 (stranica ~2113) ispod kartice ostane ~480 px prazno, na 16:9 ništa.

## Odluka

Ne samo povećati sve (cvijeće bi postalo preveliko i nejednako po ekranima), nego:

1. **Kartica raste za `extra_y`** (vrh ostaje, dno prati tačkice). Prelaz kartica → polje (`card_rect_at`) koristi novu visinu.
2. **Sadržaj se rasporedi**: naslov ostaje gore; mreža cvijeća i Pip / katanac se spuste proporcionalno (centrirani u gornjem dijelu); cvijeće smije porasti najviše ~12 % ako ima mjesta.
3. **Traka stanja sezone** na dnu kartice kad je `extra_y ≥ 140` (na 16:9 je nema — tamo nema mjesta ni praznine):
   - Journey, otključana: „Level 7 / 25" · „Meadow 9 / 13" · Endless rekord ako postoji.
   - Journey, zaključana: šta treba za otključavanje (★3 cvijet prethodne sezone N / prag, coini).
   - Themes: „6 new flowers · Theme" i stanje kupovine (cijena je već na kartici — ne dupliraj je).
   - Stil: krem pilule s ink obrubom kao ostali chipovi na Homeu (UiStage / UiHomeV3), 900 / 34 px.

## Test

- `home_layout_smoke`: na 1080 × 1920 kartica i Play su na istim mjestima kao prije (± 1 px); na 1080 × 2400 između dna kartice i tačkica ≤ 40 px; traka postoji samo na visokoj stranici; prelaz u polje i nazad radi bez skoka (rect kartice na u = 0 i u = 1).
- Slike: Journey aktivna / tuđa / zaključana, Themes — 16:9 i 20:9.
