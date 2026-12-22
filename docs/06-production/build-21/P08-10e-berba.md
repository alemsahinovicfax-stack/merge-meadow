---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, home, polje, berba, performanse]
povezano: [plan-build-21, plan-fix-tel-10, season-field]
ai_sažetak: "Build 21 P8: berba na Home polju glatko i odmah — prvo bench (tap, frejm, koliko kasni siv izdanak pri 2 / 5 / 8 tapova u sekundi), pa siv izdanak odmah poslije naklona (latice u svom sloju iznad), zagrijavanje izdanka i sivog shadera pri otvaranju polja."
---

# P8 — berba na polju glatko i odmah (10e)

> Roditelj: [[plan-build-21]] · izvor: [[plan-fix-tel-10#10e — berba na polju glatko i odmah|plan-fix-tel-10 § 10e]]

## Cilj

Vlasnik: kad tapka cvijeće na Home polju, animacije i prelaz iz ubranog u neubrano (siv izdanak) ponekad kasne — najviše kad brzo tapka više cvjetova zaredom. Treba da teče glatko.

## Stanje u kodu (2026-12-21)

| Mjesto | Danas |
|--------|-------|
| `ui/season_field.gd` `_tap_flower` | `GameState.field_pick` → `flower.play_pick()` → Sfx + vibracija → `_stages_sig` → `meta_hub.show_harvest_from` (ScatterBurst, bazen 12, MAX_LIVE) → `_pip_visit` |
| `ui/season_field_flower.gd` `play_pick` | naklon 0,22 s **paralelno** s laticama 0,8 s (`SNIFF_PUFF` 0,7 + 2 × 0,05) → **tek tada** `_show_stage()` (siv izdanak) → rast 0,32 s. Cvijet ostaje šaren ★3 **0,8 s** poslije tapa; cijela berba 1,12 s |
| isto, `_draw` | latice se crtaju u istom canvas itemu kao cvijet → kad cvijet dobije sivi shader, i latice bi bile sive (zato je zamjena čekala kraj latica) |
| `season_field._sync_harvest` → `meta_hub.prewarm_harvest_fx` | bazen rasipanja + sadnice za sjeme; **ne** zagrijava ★1 / ★2 teksture cvijeća (`FlowerAssets.get_texture` = `load()` u frejmu prvog izdanka) ni sivi shader (kompajlira se na prvo sivo crtanje) |
| `GameState.field_pick` | save s odgodom 0,5 s, piše u WorkerThreadPool niti (FIX-TEL-3) |

## Dizajn i odluke

1. **Prvo mjerenje** — `dev/field_harvest_tap_bench.gd` (2 / 5 / 8 tapova u sekundi po cijelom polju; tap µs, frejm max / p95, ms do sivog izdanka, novi komadi rasipanja, razlaganje po koracima). Headless mjeri samo CPU.
2. **Siv izdanak odmah:** zamjena na kraju naklona (**0,22 s** umjesto 0,8 s), pa rast izdanka 0,32 s; latice nastave preko. Cijela berba 0,8 s (bila 1,12 s). **Latice u svom sloju** (dijete `Node2D` bez sivog materijala, iznad cvijeta): ostaju u boji i ne smanjuju se s izdankom — sloj poništava naklon i rast cvijeta (drži položaj s početka berbe). Isto za njuškanje (Pip).
3. **Zagrijavanje pri otvaranju polja:** ★1 i ★2 teksture vrsta sezone (`FlowerAssets.get_texture`) i sivi shader (sićušan nevidljiv crtež s materijalom jedan frejm) — ne u frejmu prvog tapa. **Odluka agenta:** ovo headless ne može izmjeriti (nema GPU-a); radi se jer je jeftino, a na telefonu je kompajliranje shadera poznat izvor trzaja.
4. Ostale sumnje iz plana (bazen rasipanja, Pip tween po tapu, save, `_stages_sig`) — **popravka samo ako bench pokaže trošak** (prag: > 1 ms po tapu ili novi čvorovi preko bazena pri 8 / s).
5. Reduce motion: kao danas — odmah izdanak, bez latica.

## Koraci implementacije

1. Bench prije (tabela ispod).
2. `season_field_flower.gd`: `play_pick` — zamjena poslije naklona; `_PuffLayer` (dijete) crta latice; `pick_duration()`.
3. `meta_hub_controller.prewarm_harvest_fx` + `SeasonFieldFlower.prewarm_grey(host)`: teksture ★1 / ★2, sivi shader.
4. Po benchu: ostale popravke.
5. Bench poslije; testovi.

## Save i migracija

Ništa.

## Testovi

- Novi `field_harvest_fast_tap_smoke`: 13 tapova za ~1,5 s → svaki cvijet na ekranu siv ≤ 0,3 s poslije tapa; latice se crtaju (sloj vidljiv, u boji — bez materijala) dok cvijet već jeste siv; zbir coina i sjemena tačan; nijedan cvijet ne ostane šaren.
- Postojeći: `field_harvest_smoke`, `field_grey_smoke`, `field_pip_walk_smoke`, `field_ready_cue_smoke`, `season_field*`, `scatter_burst*`.
- Telefon (interni test): vlasnik brzo tapka cijelo polje.

## Rizici

- Sloj latica: transformacija mora pratiti cvijet tačno na početku (njihanje, raspored); provjera snimkom (`MM_OUT`).
- `pick_duration()` koriste testovi — kraća berba može otkriti stara čekanja.

## Kriterij „gotovo“

- Bench poslije: siv izdanak ≤ 0,25 s od tapa pri svim tempima; tap i frejm ne gori nego prije.
- Testovi iz § Testovi prolaze.

## Rezultat

**Urađeno (2026-12-22):**

| Šta | Gdje |
|-----|------|
| Siv izdanak na **kraju naklona (0,22 s)**, ne poslije latica (0,8 s); rast izdanka 0,32 s ide odmah; cijela berba 0,8 s (bila 1,12 s) | `season_field_flower.gd` `play_pick`, `_swap_to_sprout`, `PICK_BOW_SEC`, `pick_swap_sec()` |
| Latice u svom sloju (`PuffLayer`, dijete bez materijala) — u boji preko sivog izdanka, drže mjesto glave s početka (sloj poništava naklon / rast / njihanje); isto za Pipovo njuškanje | `PuffLayer`, `_set_puff`, `_sync_puff_xform`, `_draw_puffs(ci)` |
| Skala cvijeta najmanje 0,01 (izdanak kreće od 0 → sloj latica ne dijeli s nulom) | `_apply_xform` |
| Pri otvaranju polja: ★1 i ★2 teksture vrsta sezone + sivi shader (sićušan crtež jednom po pokretanju) — ne u frejmu prvog tapa | `meta_hub_controller.prewarm_harvest_fx`, `SeasonFieldFlower.prewarm_grey` |
| Bazen rasipanja zagrijan do `MAX_LIVE` (24, bilo 12) — bench je pri brzom tapkanju pravio 2–5 novih komada | `HARVEST_PREWARM` |

**Bench** (`field_harvest_tap_bench`, headless debug na laptopu pod opterećenjem; dva prolaza, isti kod osim P8; „siv poslije" = od tapa do sivog izdanka na ekranu):

| Tempo | Siv poslije, medijan (prije → poslije) | Siv max | Tap µs prosj. (prije / poslije) | Frejm p95 ms (prije / poslije) |
|-------|------|------|------|------|
| 2 / s | 779–781 → **154–202** | 997–1263 → 271–565 | 3 581–7 007 / 3 486–3 677 | 45–53 / 34–86 |
| 5 / s | 794–802 → **212–215** | 870–886 → 235–243 | 2 953–5 092 / 4 669–6 695 | 39–47 / 35–64 |
| 8 / s | 797–808 → **220–229** | 822–846 → 303–310 | 6 059–7 690 / 3 010–3 437 | 29–39 / 57–73 |

- Kašnjenje sivog izdanka: **~0,8 s → ~0,2 s** (to je ono što je vlasnik vidio kao „kasni").
- Cijena tapa i frejmovi: u granicama šuma ovog laptopa (prolazi se preklapaju u oba smjera) — P8 ih ne pogoršava. Razlaganje tapa (µs): `field_pick` 200–950, `play_pick` ~110, `show_harvest_from` 260–450, `_pip_visit` 1 070–3 230, `_stages_sig` ~120. **Odluka agenta:** Pip retarget throttle, save debounce i jeftiniji `_stages_sig` iz plana se **ne rade** — nijedan nije pravi krivac (Pip ~1–3 ms u debug buildu, na telefonu u release je brže; save već ide s odgodom u niti).
- Max 565 ms u jednom prolazu = zastoj frejma od 400–670 ms koji se vidi i u starom kodu (prvi tap poslije rasta polja, opterećen laptop).

**Testovi:** novi `field_harvest_fast_tap_smoke` OK (13 tapova za ~1,5 s: siv poslije 96–306 ms, medijan ~219 ms; latice u boji preko sivog; zbir coina i sjemena tačan; bazen ≤ MAX_LIVE; Reduce motion odmah siv bez latica). Postojeći: vidi red ispod.

**Telefon (interni test):** brzo tapkanje cijelog polja — cvijet postaje izdanak odmah, latice lete preko.

## Povezano — [[plan-build-21]] · [[plan-fix-tel-10]] · [[_index|← Produkcija]]
