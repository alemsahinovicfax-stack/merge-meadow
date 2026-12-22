---
type: tehnicko
status: aktivan
milestone: M6
tags: [tehnicko, godot, input, touch]
povezano:
  - _index
  - ../../02-design/kontrole-i-input
  - greske-katalog
ai_sažetak: "Touch/swipe input u Godotu — emulacija mišem, potez tokom prevlačenja (50 px), druga staza 70 px pri slijetanju (build 21 / 10c), ignoriranje vertikale, enable/disable."
---

# Input i touch

Igra je **portrait, jednoručna** ([[../../02-design/kontrole-i-input|kontrole-i-input]]): swipe L/R u runu, drag u kampu (M7).

## Testiranje na desktopu — emulacija mišem

U `project.godot`:

```
[input_devices]
pointing/emulate_touch_from_mouse=true
```

Tako u editoru (F5) mišem simuliraš touch — ne treba emulator za svaku sitnicu. Ali obradi **oboje** u kodu jer emulacija ne pokriva sve rubne slučajeve.

## Swipe detekcija (stanje: build 21, `run/player.gd`)

> Stari primjer (potez tek kad prst digne, `_handle_swipe(start → end)`) je zamijenjen u FIX-TEL-9b (2026-12-10) i build 21 / 10c (2026-12-21). `_handle_swipe` je ostao samo za stare testove.

Potez se okida **tokom prevlačenja**, ne na puštanje:

| Pravilo | Vrijednost |
|---------|-----------|
| Prvi potez | prst pređe `SWIPE_THRESHOLD` = **50 px** (~3,3 mm) od pritiska, pretežno vodoravno → odmah |
| Okret (cik-cak) | **50 px** nazad od najdalje tačke → odmah, i usred skoka |
| Druga staza u istom smjeru | još `CHAIN_PX` = **70 px** od tačke gdje je prst prešao prag prethodnog poteza (sidro + 50 / + 70, ne uzorak prsta — brz prst ne plaća više; 10c; prije 200 od uzorka) — **tek kad Pip sleti** (tween 0,12 s). Put tokom skoka se broji; ako je prst već tu, korak čeka i okida u trenutku slijetanja (i kad prst stoji) |
| Prst dignut prije slijetanja | korak na čekanju se briše → brz flick = jedna staza |
| Svaki prst | svoje sidro (`SwipeStroke` po indexu dodira) — dva palca rade preklopljeno |
| Emulirani miš (Android uz svaki dodir) | ignoriše se (`DEVICE_ID_EMULATION`, katalog #60) |

Lijeva → desna u jednom potezu ≈ 50 + 70 = **~120 px** (~8 mm). Plan i mjerenja: [[../../06-production/plan-fix-tel-9b-staze|plan-fix-tel-9b-staze]], [[../../06-production/build-21/P09-10c-staze|P09-10c-staze]]. Testovi: `dev/run_lane_swipe_smoke.gd` (pravi `InputEventScreenTouch` / `ScreenDrag`), bench `dev/run_lane_swipe_bench.gd` (A/B sa `--old=`).

## Pravila

- **Prag** (`SWIPE_THRESHOLD`) sprječava da tap slučajno mijenja lane.
- **Ulaz isključen** (pauza, odbrojavanje, kraj runa, priprema poslije Revive) briše sve prste — prst koji je ostao na ekranu ne nastavlja potez poslije.
- **Ignoriraj vertikalu** (`absf(delta.x) < absf(delta.y)`) da scroll gore/dolje ne triggera lane promjenu.
- **Enable/disable input** kad run nije aktivan (loot ekran):

```gdscript
func set_input_enabled(enabled: bool) -> void:
    _input_enabled = enabled

func _input(event: InputEvent) -> void:
    if not _input_enabled:
        return
    ...
```

## `_input` vs `_unhandled_input`

- `_input` — hvata sve, uklj. UI. Za gameplay swipe je OK dok UI ne raste.
- Kad dodamo UI dugmad (M7) razmisli o `_unhandled_input` da UI klikovi ne triggeraju gameplay swipe.

## Otvorena pitanja (za playtest B3)

- Kalibracija `SWIPE_THRESHOLD` na stvarnom Android ekranu (DPI razlike).
- Instant snap vs tween između laneova — [[../../02-design/mehanike/lane-run|lane-run]] otvoreno pitanje.

## Povezano

- [[../../02-design/kontrole-i-input|kontrole-i-input]] — dizajn kontrola
- [[greske-katalog|greske-katalog]]
- [[_index|← Godot priručnik]]
