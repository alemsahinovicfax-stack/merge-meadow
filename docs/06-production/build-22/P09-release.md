---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, release, play, aab]
povezano: [plan-build-22a, play-uploads, upload-build-22, P08-hud, P13-release]
ai_sažetak: "Build 22 P9: verzija 22 / 1.0.3 na svih pet mjesta, GUT i cijeli smoke-all na čistom saveu, slike van ekrana na 16:9 i 20:9 (HUD, tačke), FPS svih novih animacija na jednom mjestu, uputa za upload. release-check (AAB) čeka da vlasnik odobri izgled Run HUD-a (P8)."
---

# P9 — izdavanje builda 22 (1.0.3)

## Cilj

- Sve iz [[plan-build-22a]] § P9: verzija, testovi, slike na više omjera, FPS, kapija, uputa za upload.
- **AAB tek kad vlasnik odobri izgled Run HUD-a** ([[P08-hud]]); brief: „AAB tek kad vlasnik odobri izgled“.

## Urađeno prije odobrenja

| Korak | Stanje |
|---|---|
| Verzija **22 / 1.0.3** | `game/export_presets.cfg` (tri Android preseta: `version/code`, `version/name`) i `game/project.godot` (`config/version`, `config/version_code`) |
| GUT | 196 / 196 |
| Cijeli smoke-all, čist save | 129 / 131 u prvom prolazu (2 radnika, 15 min). Oba pala su popravljena i ponovo prošla: (1) `plant_frame_fit_smoke` — stvarna regresija iz P6, red Journala je imenom zvao `HubPressable` / `GameState` / `Sfx`, pa se nije kompajlirao u testu bez autoloada ([[greske-katalog]] #46, dopuna); (2) `level_path_smoke` — tajming pod opterećenjem: provjera „skok kreće s kamena 7" je čekala 2 frejma, a pauza prije skoka je kraća od 2 spora frejma (#95); provjera sada ide odmah, kad je stanje već postavljeno. Ponovo: Journal / hub / Level Path set 15 / 15 i 4 / 4 |
| Slike van ekrana | Run HUD: 5 stanja × 16:9 i 20:9 ([[P08-hud]]); tačke na Homeu, poruka, Camp, Ormar: 16:9 i 20:9 ([[P07-home-tacke]]); Journal ([[P06-journal]]). Prozor igre nije bio na ekranu (64 × 64 na −12000, `--audio-driver Dummy`). `screen-matrix.ps1` se ne koristi, jer pali vidljiv prozor |
| Uputa za upload | [[upload-build-22]] (popunjava se poslije kapije) |

## FPS svih novih animacija (laptop, AMD iGPU, OpenGL)

| Izmjena | Animacija | Trošak | Gdje |
|---|---|---|---|
| 16 | ★3 claim u Journalu (sjaj, iskrice, titranje) | +0,7 ms za 6 redova koji čekaju claim | [[P06-journal]] |
| 14 | Traka napretka, ciklus 2: Pip skače (prašina, kamen se zanjiše), diše, trepće, mrda ušima, sjaj kamena, cvijet se njiše i raste, finale s laticama | ≤ +0,15 ms (medijan) naspram stare trake u dva mjerenja; jeftinije od ciklusa 1 (atlas) | [[P08-hud]] |
| 12 | Tačke: disanje + pojas (7 na ekranu) | u šumu (+0,04 ms prosjek) | [[P07-home-tacke]] |
| 2 | Panel zvuka u pauzi | nema stalne animacije | [[P04-pauza-zvuk]] |

Sve stalne animacije su `canvas_item` shaderi s `TIME` ili jedan tween po događaju; nijedna nema `_process` u mirovanju ([[greske-katalog]] #92, #96). Uz Reduce motion sve stoje.

## Poslije odobrenja HUD-a (redoslijed)

1. Ako vlasnik izabere varijantu b ili c: implementacija u `run_progress_rail.gd`, pa `run_progress_stones_smoke` / `run_hud_v2_smoke`, FPS i slike.
2. `scripts/release-check.ps1` → mora završiti s `RELEASE OK`. AAB: `game/export/android/merge_meadow.aab`.
3. U [[upload-build-22]] § 0 upisati veličinu i vrijeme; ako treba, prilagoditi release notes (§ 6).
4. Red za code 22 ide u [[play-uploads]] **tek kad vlasnik javi da je AAB uploadan** (kapija čita zadnji code iz tablice).
5. Reklame na emulatoru (`ads-emulator-check.ps1`) se ne pokreću dok vlasnik radi (prozor emulatora); AdMob jedinice i kod reklama se u buildu 22 nisu mijenjali.

## Povezano

- [[plan-build-22a]] · [[upload-build-22]] · [[P13-release]] (build 21) · [[_index|← Produkcija]]
