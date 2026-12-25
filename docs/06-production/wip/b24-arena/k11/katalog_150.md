## #150 — reflektor vodiča promaši zrcaljen čvor (negativna širina)

**Datum:** 2026-12-25 (build 24 · K11 mod za ljevake; brojeve od #150 dodjeljuje glavna sesija)
**Simptom:** traka napretka ljevaka je zrcaljena (`scale.x < 0`) i stoji desno, ali vodič „Reach the gate“ crta rupu pogrešno: `Guide.rect_of(traka)` vrati `Rect2` s negativnom širinom (ishodište na desnoj ivici), pa reflektor, tap kroz rupu i `Guide.union` računaju s izvrnutim pravougaonikom.
**Uzrok:** `rect_of` je pravio `Rect2(xf.origin, size * xf.get_scale())`. Za zrcaljen čvor `Transform2D.get_scale().x` je negativan (Godot vraća predznak determinante), a `Rect2` s negativnom veličinom `has_point` / `intersects` / `encloses` ne razumiju.
**Rješenje:** `Rect2(...).abs()` u `Guide.rect_of`; GUT `test_left_handed` (zrcaljen čvor → pravi pravougaonik), `left_handed_smoke` provjerava rupu vodiča na traci desno.
**Pravilo:** gdje se pravougaonik računa iz transforma (`get_scale()`), uvijek `.abs()` — čvor može biti zrcaljen. Ne koristi `get_global_rect()` za zrcaljen Control (ista greška).
