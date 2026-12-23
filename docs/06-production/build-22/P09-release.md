---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, release, play, aab]
povezano: [plan-build-22a, play-uploads, upload-build-22, P08-hud, P13-release]
ai_sažetak: "Build 22 P9: verzija 22 / 1.0.3, testovi, slike van ekrana, FPS svih novih animacija i uputa za upload. Poslije odobrenja trake i spajanja Auto Mergea, kapija 2026-12-23: RELEASE OK u 5. prolazu (e3c698b), AAB 69,5 MB; usput ispravljen nagnut cvijet pod Reduce motion (#99)."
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
| boost | Auto Merge: let para, vrtlog, značka | nivo 4 (spoj svake 2 s): +0,12 ms naspram isključenog boosta | [[boost-auto-merge-bugovi]] |

Sve stalne animacije su `canvas_item` shaderi s `TIME` ili jedan tween po događaju; nijedna nema `_process` u mirovanju ([[greske-katalog]] #92, #96). Uz Reduce motion sve stoje.

## Kapija i AAB (2026-12-23)

Vlasnik je odobrio traku, ciklus 2 („Odobravam"), i tražio da boost **Auto Merge** uđe u build 22 („Neka ide odmah u sljedeći build sa svim ostalim"). Grana `claude/frosty-mayer-99740b` (boost + 5 ispravki iz bug-hunta) spojena je u master (`86c5a97`). Kapija je išla tiho: Godot samo headless (bez prozora i zvuka), proces van aplikacije, uz zahtjev da laptop ne zaspi dok radi.

| Prolaz | Kod | Ishod |
|---|---|---|
| 1 | `12a3e76` | Prekinut: laptop je zaspao u 08:34 usred smoke testova |
| 2 | `12a3e76` | Zaustavljen na zahtjev: Auto Merge ide u build 22 |
| 3 | `86c5a97` | `RELEASE BLOCKED`: `fix_tel6_smoke` (zagrijavanje run / loot > 25 s). CPU je bio stalno pun (drugi programi). A/B prije i poslije spajanja: isto vrijeme (23–26 s), spajanje nije ništa usporilo. Test sad čeka do 60 s (`e30ea4a`, [[greske-katalog]] #95) |
| 4 | `e30ea4a` | `RELEASE BLOCKED`: `field_ready_cue_smoke`. **Prava sitna greška** (od FIX-HOME-1): Reduce motion uključen usred kratke igre spremnog cvijeta ostavi cvijet nagnut do 5°. Ispravka u `SeasonFieldFlower.settle_ready_cue()` + deterministička provjera (#99). Uz to `field_harvest_smoke` čeka rast do 10 s (padao i bez izmjena, A/B). Commit `e3c698b` |
| 5 | `e3c698b` | **`RELEASE OK`** (32,6 min) |

Prolaz 5:
- GUT 213 / 213.
- Smoke na kopiji vlasnikovog savea: pala 4. Dva zavise od savea: `arena_auto_merge_bughunt` treba zaključanu besplatnu sezonu, a `journal_claim` broji ★3 iz vlasnikovog stasha. Dva mjere vrijeme: `field_harvest`, `field_harvest_fast_tap`. Sva 4 prolaze na čistom saveu s jednim radnikom.
- Testovi iz paketa 3 / 3; version code 22 > 21; data JSON 16 / 16; bez test fajlova i dev skripti; manifest: igra, Auto Backup.

| AAB | |
|---|---|
| Putanja | `game/export/android/merge_meadow.aab` |
| Veličina | 69,5 MB (72 860 611 bajtova) |
| SHA-256 | `18D92519EF12D3B787B3B3E0DA1D58C81992A93CE8BC491A9482CE378DB40008` |
| Iz manifesta AAB-a | `com.mergemeadow.game`, versionCode 22, versionName 1.0.3 |
| U AAB-u | Auto Merge: skripte, ikona, zvuk |

Dalje:
1. Upload radi vlasnik po [[upload-build-22]]: release notes s Auto Mergeom (494 znaka), proba na telefonu 1–25.
2. Red za code 22 ide u [[play-uploads]] **tek kad vlasnik javi da je AAB uploadan** (kapija čita zadnji code iz tablice).
3. Reklame na emulatoru (`ads-emulator-check.ps1`) se ne pokreću dok vlasnik radi (prozor emulatora); AdMob jedinice i kod reklama se u buildu 22 nisu mijenjali.

## Povezano

- [[plan-build-22a]] · [[upload-build-22]] · [[P13-release]] (build 21) · [[_index|← Produkcija]]
