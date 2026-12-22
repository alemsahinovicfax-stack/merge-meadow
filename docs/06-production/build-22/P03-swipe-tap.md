---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-22, run, kontrole, swipe]
povezano: [plan-build-22a, P09-10c-staze]
ai_sažetak: "Build 22 P3 (izmjene 3, 4): druga traka u istom potezu traži duži potez (CHAIN_PX 120, P3b dorada 160) i pomak prsta poslije slijetanja; Settings → Gameplay „Tap to move“ (default isključen): tap lijevo / desno = jedna traka, ne u HUD-u, vodiču ni pauzi."
---

# P3 — Swipe: druga traka teže · Tap to move

## Cilj

- **3:** vlasnik: „kad drži prst, swipe je prejak“. Druga traka u istom potezu treba duži potez, a prva traka ostaje kakva je.
- **4:** tap na lijevu ili desnu polovinu = jedna traka. Ako se bije sa swipeom, ide prekidač u Settings.

## Stanje u kodu (prije)

`player.gd`:
- `SWIPE_THRESHOLD` 50 px (prva traka, odmah u potezu);
- `CHAIN_PX` 70 px (druga traka od tačke prvog poteza);
- ako je prst taj put prešao dok Pip još skače, „korak na čekanju“ je okidao **sam u trenutku slijetanja**, i kad prst samo stoji. Zato je potez od ~3 cm uz zadržan prst davao dvije trake.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | `CHAIN_PX` 70 → **120 px** (≈ 7,8 mm). Lijeva → desna u jednom potezu ≈ 170 px. | Vlasnikov zahtjev („duži potez“). Ostaje ispod 3 praga, pa namjeran potez preko dvije trake i dalje radi jednim pokretom. |
| 2 | Druga traka okida tek kad se prst **poslije slijetanja** pomakne još **≥ 16 px** (`LAND_MOVE_PX`) u istu stranu. „Korak na čekanju“ je izbačen. | Prst koji stoji ne daje drugu traku. To je tačno „kad drži prst“. Samo duži `CHAIN_PX` to ne bi riješio, jer se put prijeđe dok Pip još skače. |
| 3 | Prva traka (50 px), cik-cak nazad, dva palca i brzi potezi jedan za drugim ostaju isti. | Ništa od toga nije tražio. |
| 4 | **Tap to move** je red u **Settings → Gameplay** (ispod Reduce motion), **po defaultu isključen**. Snima se u `settings.cfg` (`tap_to_move`), kao vibracija. | Bije se sa swipeom: kratak dodir je danas „ništa“, a s tapom bi pomjerao Pipa. Igrač ga zato mora sam uključiti. Sekcija „Controls“ ne postoji, a Gameplay je mjesto za ovakve postavke. |
| 5 | Tap = pušten prst bez poteza, pomak < **24 px**, trajanje < **0,3 s**. Lijeva polovina ekrana = traka lijevo, desna = desno. U zid ne radi ništa. | Kraće od praga swipea (50 px), pa se tap i swipe ne miješaju. |
| 6 | Tap ne radi: iznad dna headera + 40 px (pauza, čipovi, Endless), dok vodič radi, u pauzi, u odbrojavanju i poslije kraja runa (`run_controller._tap_allowed`). | Player dobija svaki dodir prije dugmadi, pa bi tap na pauzu inače i pomjerio Pipa. |

## Mjerenja (`run_lane_swipe_bench`, 60 FPS, vrijeme od pritiska)

| Potez | Build 21 | Build 22 |
|---|---|---|
| Spor potez 1 cm (150 px / 0,3 s) sa staze 0 | 2 trake | **1** |
| Spor potez 1,2 cm (180 px / 0,3 s) sa staze 0 | 2 | 2 (druga na 267 ms) |
| Povuci 130 px pa drži 150 ms | 2 | **1** |
| Swipe pa drži (250 px), sa staze 1 | 1 | 1 |
| Brz flick 2–3 cm | 1 | 1 |
| Dug potez 0 → 2 (600 px / 0,35 s) | 2 | 2 (67 / 200 ms) |
| Prva traka poslije praga | 1–16 ms | 1–16 ms (isto) |

## P3b — dorada (vlasnik, 2026-12-22)

Vlasnik: druga traka i sa 120 px dolazi prelako, ali 200 px (prije build 21 P9 / 10c) je bilo predugo. Treba vrijednost između.

Mjere na telefonu: baza je uvijek 1080 px široka, a telefon je širok ~70 mm, pa je 1 px ≈ 0,065 mm (~15 px = 1 mm). Na užem telefonu (65 mm) cm su ~7 % manji, a na širem (75 mm) ~7 % veći.

| | `CHAIN_PX` (od tačke prve trake) | na telefonu | Lijeva → desna u jednom potezu (50 + `CHAIN_PX`) |
|---|---|---|---|
| Prije build 21 P9 (10c) | 200 px | ≈ 1,3 cm | 250 px ≈ 1,6 cm |
| Build 21 P9 → build 22 P3 | 70 px | ≈ 0,45 cm | 120 px ≈ 0,8 cm |
| Build 22 P3 (sadašnja) | 120 px | ≈ 0,8 cm | 170 px ≈ 1,1 cm |
| **Build 22 P3b (nova)** | **160 px** | **≈ 1,0 cm** | **210 px ≈ 1,4 cm** |

- Ostalo iz P3 ostaje: prva traka na 50 px (≈ 3 mm), druga tek kad se prst poslije slijetanja pomakne još ≥ 16 px (prst koji stoji ne daje drugu traku), cik-cak, dva palca, Tap to move.
- `run_lane_swipe_smoke` sada traži `CHAIN_PX` strogo između 120 i 200 (ranije: 2–3 praga).

Bench (`run_lane_swipe_bench -- --old=` kopija 120 px; isti laptop, isti prolaz):

| Potez (spor, prst se još miče poslije slijetanja) | 120 px | **160 px** |
|---|---|---|
| 1,2 cm (180 px / 0,3 s) sa staze 0 | 2 trake (druga na 267 ms) | **1** |
| 1,3 cm (200 px / 0,4 s) | 2 (317 ms) | **1** |
| 1,5 cm (230 px / 0,4 s) | 2 (283 ms) | 2 (333 ms) |
| 1,7 cm (260 px / 0,4 s) | 2 (267 ms) | 2 (300 ms) |
| 2 cm (300 px / 0,35 s) | 2 (233–250 ms) | 2 (250–317 ms) |
| Brzi flick 1–3 cm, swipe pa drži, cik-cak, dva flicka, dug potez 0 → 2 | isto | isto |
| Prva traka poslije praga | 1–16 ms | 1–16 ms (isto) |

## Testovi

- `run_lane_swipe_smoke` (pravi `InputEventScreenTouch` / `ScreenDrag` + emulirani miš kao na Androidu):
  - **§11:** prst prešao put tokom skoka pa stoji → 1 traka; pomak 10 px poslije slijetanja → i dalje 1; pomak ≥ 16 px → druga traka, tek tada; okret nazad; dva prsta.
  - **§12 Tap to move:**
    - isključen = ništa;
    - uključen: lijevo / desno + zid;
    - dug pritisak i pomaknut prst = ništa;
    - tap na pauzu = ništa;
    - pauza runa = ništa;
    - vodič radi = ništa;
    - swipe radi i uz uključen tap; kratak potez od 35 px nije ni tap ni swipe.
- `settings_screen_smoke`: red postoji, default isključen, prekidač stiže u GameState i u `settings.cfg`.
- Rezultat: run, Settings, vodič, tutorijal i audio **23/23** (smoke-all `-CleanSave`).

## Rezultat

- ✅ 2026-12-22.

## Povezano

- [[plan-build-22a]] · [[_index|← Produkcija]]
