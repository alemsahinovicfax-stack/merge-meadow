---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, android, safe-area, notch, ui]
povezano:
  - plan-fix-tel-6
ai_sažetak: "FIX-TEL-6d: prednja kamera prekriva brojač sjemena — SafeAreaHelper zove Window.get_window_safe_area koja u Godotu 4.7 ne postoji, pa je safe area uvijek bila 0. Rješenje: DisplayServer.get_display_safe_area + get_display_cutouts, samo na mobilnom, dev simulacija izreza za testove i slike."
---

# 6d — prednja kamera / izrez ekrana (safe area)

> Roditelj: [[plan-fix-tel-6|plan-fix-tel-6]]
> **Status: URAĐENO** (2026-12-08) — izvještaj [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]].

## Uzrok (potvrđen probom)

`scripts/ui/safe_area_helper.gd`:

```gdscript
var window := viewport.get_window()
if window == null or not window.has_method("get_window_safe_area"):
    return Vector4.ZERO
```

Proba u Godotu 4.7 (2026-12-08): `Window.has_method("get_window_safe_area") == false`. Funkcija ne postoji, pa `get_insets()` **uvijek vraća nulu**. Sav kod koji računa na safe area (gornja traka huba, footer, HUD runa, Shop, Camp) nikad nije dobio pravi pomak. Igra se crta ispod kamere (edge-to-edge, immersive), a kamera u sredini gore pada tačno na srednji brojač — sjeme.

## Rješenje

1. **`get_insets()`** iz `DisplayServer.get_display_safe_area()` (piksele ekrana, Android uzima u obzir izrez kamere) i `DisplayServer.get_display_cutouts()` (pravougaonici izreza; gornji pomak = najmanje do dna izreza koji dira vrh ekrana), preračunato u piksele viewporta kao i do sada.
2. **Samo na mobilnom** (Android / iOS). Na laptopu je „safe area" radna površina Windowsa i ne smije pomjerati raspored ni testove.
3. **Simulacija za testove i slike**: `SafeAreaHelper.debug_override` (Vector4) i env `MM_SAFE_INSETS="top,right,bottom,left"` — da se svaki ekran slika s izrezom od npr. 110 px gore.
4. **Provjera svih ekrana s izrezom**: hub (gornja traka raste, stranice dobiju manje visine), Home sezone i polje, Level Path, Camp (oba taba), Arena, Journal, Shop, Settings, run HUD, pauza, loot ekran, pop-upovi. Sve što je sidreno na „vrh" mora biti ispod izreza.
5. **Emulator** (ako RAM dozvoli): Android emulator, Developer options → Display cutout → Punch hole, APK iz ovog builda — potvrda da Android stvarno javlja izrez.

## Test

- `safe_area_smoke`: s `debug_override` gornjeg izreza 110 px gornja traka huba počinje ≥ 110 px, brojač sjemena je cijeli ispod; HUD runa isto; bez override-a (laptop) raspored je isti kao prije (pikselski isti položaji).
- `screen-matrix.ps1` s i bez simuliranog izreza.

## Gotovo kad

- Slike pokazuju brojače ispod izreza na svim ekranima.
- Vlasnik potvrdi na telefonu s kamerom u sredini.
