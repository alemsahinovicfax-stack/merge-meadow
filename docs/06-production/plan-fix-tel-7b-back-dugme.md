---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, home, ux, dugme]
povezano:
  - plan-fix-tel-7
  - plan-fix-tel-7a-home-prostor
ai_sažetak: "FIX-TEL-7b: umjesto „disk ★3 + ‹ Back" — na otključanoj tuđoj sezoni Play igra TU sezonu (prebaci se na nju), a samo na zaključanoj / nekupljenoj dugme jasno kaže kuda vodi: „‹ Back to Country Bloom" (dva reda, boja aktivne sezone)."
---

# 7b — dugme umjesto „★3 + Back"

> Roditelj: [[plan-fix-tel-7|plan-fix-tel-7]]

## Stanje

`season_stage.play_action()`: tuđa kartica → `"back"`. `HomeV3PlayButton` u modu back crta disk 104 s ★3 cvijetom AKTIVNE sezone + chevron + „Back" (66). Tap vraća karusel na aktivnu sezonu (`focus_playing_season`). Disk novom igraču ništa ne govori; „Back" ne kaže kamo.

## Odluka (jednostavno, bez novog pojma)

1. **Otključana / kupljena tuđa sezona** → dugme je obično **„▶ Play"** i otvara polje TE sezone (ista stvar kao tap na karticu — `open_season_field(viewed)` je fokusira). Igrač više ne mora prvo „nazad".
2. **Zaključana Journey ili nekupljena tema** → dugme kaže kamo vodi, u dva reda:
   - mali red: „Back to"
   - veliki red: ime aktivne sezone („Country Bloom"), sa chevronom ‹ lijevo
   - pozadina: blaga nijansa boje aktivne sezone (livada / `MEADOW_GROUND`), ink obrub kao ostala dugmad; bez diska s cvijetom.
   - predugo ime: font se smanji do 44 px, pa skrati s „…".
3. Zvukovi i animacija pritiska ostaju; Reduce motion poštovan (`UiMotion`).

## Test

- `home_back_button_smoke`: aktivna sezona → „Play" otvara polje; tuđa otključana → „Play" otvara polje te sezone i postaje aktivna; zaključana / nekupljena → „Back to <ime aktivne>", tap vraća karusel; tekst stane u dugme za sve sezone (najduže ime).
- Slike: sva tri stanja.
