---
type: tehnicko
status: aktivan
milestone: M6
tags: [tehnicko, godot, input, touch]
povezano:
  - _index
  - ../../02-design/kontrole-i-input
  - greske-katalog
ai_sažetak: "Touch/swipe input u Godotu — miš je poseban „prst“ (emulacija isključena), potez tokom prevlačenja (50 px), druga staza 160 px + 16 px poslije slijetanja (build 22 P3/P3b), Tap to move u Settings (od 2026-12-29 default uključen, zastavica `tap_to_move_chosen`; tap radi i u lekciji kretanja van kartice), ignoriranje vertikale, enable/disable."
---

# Input i touch

Igra je **portrait, jednoručna** ([[../../02-design/kontrole-i-input|kontrole-i-input]]): swipe L/R u runu, drag u kampu (M7).

## Testiranje na desktopu — miš

~~U `project.godot`: `[input_devices]` → `pointing/emulate_touch_from_mouse=true`. Tako u editoru (F5) mišem simuliraš touch.~~

> *Ažurirano 2026-12-25:* emulacija touch mišem je **isključena** od M7 ([[greske-katalog|greške #5]]: lomila je klik na UI dugmad). U `project.godot` je nema (default `false`), a `GameState._ready()` je gasi i u kodu. Zato `run/player.gd` sam prima miš, kao „prst“ `MOUSE_POINTER` = −1. U editoru (F5) swipe mišem i dalje radi. Emulirani miš koji telefon šalje uz svaki dodir se ignoriše (`DEVICE_ID_EMULATION`, #60).

Ne treba emulator za svaku sitnicu. Ali obradi **oboje** (touch i miš) u kodu, kao `player.gd`.

## Swipe detekcija (stanje: build 22, `run/player.gd`)

> Stari primjer (potez tek kad prst digne, `_handle_swipe(start → end)`) je zamijenjen u FIX-TEL-9b (2026-12-10) i build 21 / 10c (2026-12-21). `_handle_swipe` je ostao samo za stare testove.
>
> *Ažurirano 2026-12-25:* build 22 P3 / P3b (2026-12-22) je drugu stazu učinio težom (vlasnik: „kad drži prst, swipe je prejak“). `CHAIN_PX` 70 → 120 → **160 px**, i treba pomak prsta poslije slijetanja (`LAND_MOVE_PX`). „Korak na čekanju“ (okidao sam pri slijetanju, i kad prst stoji) je izbačen. Dodan je **Tap to move** (ispod).

Potez se okida **tokom prevlačenja**, ne na puštanje:

| Pravilo | Vrijednost |
|---------|-----------|
| Prvi potez | prst pređe `SWIPE_THRESHOLD` = **50 px** (~3,3 mm) od pritiska, pretežno vodoravno → odmah |
| Okret (cik-cak) | **50 px** nazad od najdalje tačke → odmah, i usred skoka |
| Druga staza u istom smjeru | još `CHAIN_PX` = **160 px** (≈ 1 cm) od tačke gdje je prst prešao prag prethodnog poteza (sidro + 50 / + 160, ne uzorak prsta — brz prst ne plaća više; 10c). Put tokom skoka se broji, ali staza okida **tek kad Pip sleti** (tween 0,12 s) **i** kad se prst poslije slijetanja pomakne još `LAND_MOVE_PX` = **16 px** u istu stranu. Prst koji stoji ne daje drugu stazu (build 22; prije: 200 px → 10c 70 px s korakom na čekanju → 120 → 160) |
| Prst dignut prije slijetanja | druga staza nije okinula → brz flick = jedna staza |
| Svaki prst | svoje sidro (`SwipeStroke` po indexu dodira) — dva palca rade preklopljeno |
| Emulirani miš (Android uz svaki dodir) | ignoriše se (`DEVICE_ID_EMULATION`, katalog #60) |

Lijeva → desna u jednom potezu ≈ 50 + 160 = **~210 px** (~1,4 cm; build 21 je bio ~120 px). Plan i mjerenja: [[../../06-production/plan-fix-tel-9b-staze|plan-fix-tel-9b-staze]], [[../../06-production/build-21/P09-10c-staze|P09-10c-staze]], [[../../06-production/build-22/P03-swipe-tap|P03-swipe-tap]]. Testovi: `dev/run_lane_swipe_smoke.gd` (pravi `InputEventScreenTouch` / `ScreenDrag`; §11 slijetanje, §12 Tap to move), bench `dev/run_lane_swipe_bench.gd` (A/B sa `--old=`).

### Tap to move (build 22)

- Settings → Gameplay → „Tap to move“ (ispod Reduce motion). Snima se u `settings.cfg` (`tap_to_move`), u igri je `GameState.tap_to_move`.
- *Ažurirano 2026-12-29 (run tap, vlasnik: „kad kliknem na lijevu stranu … da Pip skoči lijevo"):* **po defaultu uključen**, i za postojeće igrače koji prekidač nisu dirali. `UiSettings.tap_to_move_of`: snimljena vrijednost vrijedi samo uz `tap_to_move_chosen = true`, a tu zastavicu postavlja samo dodir prekidača u Settings. Bez nje je uključeno, jer `_save` snima cijeli rječnik, pa `tap_to_move: false` iz settings.cfg builda 22–24 ne znači izbor igrača (katalog #430). Build 22 nikad nije bio na Playu, pa ručno isključen tap ima samo vlasnik na test buildu.
- Tap = pušten prst bez poteza: pomak < `TAP_MAX_PX` = 24 px i trajanje < `TAP_MAX_MS` = 300 ms (`_try_tap`). Lijeva polovina ekrana = staza lijevo, desna = desno. U zid — ništa.
- `tap_gate` = `run_controller._tap_allowed`: tap ne radi iznad dna headera + 40 px (pauza, čipovi, Endless; u modu za ljevake pauza je lijevo, pojas je isti), u pauzi, odbrojavanju, poslije kraja runa (i Revive ponude) i dok lekcija s dugmetom stoji.
- *2026-12-29:* lekcija koja čeka potez (`run_swipe`, `run_obstacle`, `wait: action`) prima tap van svoje kartice (`card_rect` + `TAP_CARD_PAD` 16 px, tu je Skip). Tekst lekcije tada kaže „or tap either side" / „Swipe or tap to a free lane" (samo kad je tap uključen). Katalog #431.
- Dva palca naizmjenično: svaki prst (index) ima svoj potez, tap se okida na puštanje, a svaki `_step` kreće tween s trenutne x — L-D-L-D svakih 60–170 ms daje korak po tapu (smoke §13, bench „tap geste").

## Pravila

- **Prag** (`SWIPE_THRESHOLD`) sprječava da kratak potez mijenja lane. Tap (pomak < 24 px, < 300 ms) mijenja lane jer je Tap to move po defaultu uključen. Pomak 24–50 px nije ni tap ni swipe.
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
- ~~Kad dodamo UI dugmad (M7) razmisli o `_unhandled_input` da UI klikovi ne triggeraju gameplay swipe.~~ *Ažurirano 2026-12-25:* `player.gd` je i dalje na `_input` i dobija svaki dodir prije dugmadi. Kratak tap na dugme ne pređe prag swipea (50 px), a Tap to move ide kroz `tap_gate`, koji odbija header (vidi gore).

## Otvorena pitanja (za playtest B3)

- ~~Kalibracija `SWIPE_THRESHOLD` na stvarnom Android ekranu (DPI razlike).~~ *Ažurirano 2026-12-25:* pragovi su podešavani po vlasnikovom igranju na telefonu (FIX-TEL-9b, build 21 10c, build 22 P3 / P3b); `SWIPE_THRESHOLD` je ostao 50 px. Baza je uvijek 1080 px široka, pa 50 px ≈ 3,3 mm na telefonu od ~70 mm.
- ~~Instant snap vs tween između laneova~~ — u kodu je tween 0,12 s (`LANE_TWEEN_DURATION`). [[../../02-design/mehanike/lane-run|lane-run]]

## Povezano

- [[../../02-design/kontrole-i-input|kontrole-i-input]] — dizajn kontrola
- [[greske-katalog|greske-katalog]]
- [[_index|← Godot priručnik]]
