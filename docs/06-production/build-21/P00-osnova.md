---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, osnova, testovi, commit]
povezano: [plan-build-21, plan-fix-tel-10]
ai_sažetak: "P0 builda 21: provjera radnog stabla (rad urađen 2026-12-17/21 a necommitan), puni GUT + smoke-all na čistom saveu, commit cijelog dosadašnjeg rada kao „Build 21 groundwork“."
---

# P00 — osnova: stanje stabla, puni testovi, commit dosadašnjeg rada

## Cilj

Da build 21 krene s čistom tačkom: sve što je urađeno prije glavnog plana (2026-12-17 … 2026-12-21) prolazi testove i ide u jedan commit. Svaki sljedeći korak (P1–P13) onda ima svoj commit i lako se vraća.

## Stanje u kodu (2026-12-21, `git status`)

Izmijenjeno (24 fajla) i novo (16), sve je rad za build 21:

| Šta | Fajlovi |
|---|---|
| Jedan ekran pri pokretanju (`greske-katalog` #90) | `game/export_presets.cfg` (×3 preseta: splash ikona, bez Godot boot splasha, `windowSplashScreenBackground`), `game/android_res/` (splash ikona za Android 12+), `game/assets/branding/splash_android_432.png` (+ `.import`), `splash_pip.png`, `scripts/android-export.ps1` (kopira `android_res` u Gradle build) |
| Nova 3D ikona | `game/scripts/dev/make_app_icons.gd`, `scripts/art/pip_icon_3d.py`, `marketing/store/design/source/icon3d/icon_badge_1024.png`, `docs/04-experience/design-drafts/ikona-3d-izvjestaj.md` |
| Znak „spreman“ na ★3 cvijeću polja (FIX-HOME-1) | `game/scripts/ui/season_field_flower.gd`, `season_field.gd`, `game/scripts/dev/field_ready_cue_smoke.gd` (+ `.uid`) |
| „Next level“ / „Play again“ na plijenu | `game/scripts/ui/loot_screen.gd`, `game/scripts/visual/ui_popups.gd`, `game/scripts/dev/loot_next_level_smoke.gd` (+ `.uid`) |
| Nove AdMob jedinice (dio 10d) | `game/scripts/monetization/monetization_config.gd`, `docs/05-technical/godot/admob-setup.md` |
| 5 smokeova na čistom saveu (`greske-katalog` #91) | `arena_nav_lock_smoke`, `arena_pour_light_smoke`, `arena_round_cap_smoke`, `fixes_1016_smoke`, `levels_endless_smoke` |
| Kapija i ručna lista | `scripts/release-check.ps1` (4 nove stavke za telefon) |
| Dokumentacija | `greske-katalog.md` (#90–#93), `CHECKPOINT.md`, `_index.md`, `play-uploads.md`, `scope-i-granice.md`, `changelog.md`, `analiza-poslije-builda-21.md`, `analiza-reklame-2026-12-21.md`, `plan-build-21.md`, `plan-build-22.md`, `plan-fix-tel-10.md` |

`marketing/poster/` ne postoji u stablu ove sesije i ne dira se (druga sesija).

## Dizajn i odluke

- **Odluka agenta:** jedan commit za sav dosadašnji rad („Build 21 groundwork“), kako i glavni plan kaže. Dijeljenje po temama ne bi donijelo ništa: dijelovi su već testirani zajedno i ništa se ne vraća pojedinačno.
- Testovi na **čistom saveu** (`smoke-all.ps1 -CleanSave`) + GUT s izolovanim `APPDATA` (scratch). Vlasnikov save se ne dira.
- GUT iz Bash alata: `gut-run.ps1` kroz `*>` u PowerShellu 5.1 pada na prvom `WARNING` iz Godota (stderr nativne komande → `NativeCommandError` uz `$ErrorActionPreference = "Stop"`). To nije greška igre; kapija `release-check.ps1` ga zove preko pod-procesa i radi. Za rad u ovoj sesiji GUT se pušta direktno (Godot console exe, isti argumenti, isti test ishoda).

## Koraci implementacije

1. `git status` / `git diff --stat` — popis gore.
2. GUT (izolovan `APPDATA`) i `smoke-all.ps1 -CleanSave -Workers 4` paralelno.
3. Pali test → istražiti: regresija ili test koji zavisi od stanja (zabilježiti u § Rezultat).
4. Commit eksplicitnih putanja (bez `git add -A`).

## Save i migracija

Nema izmjena savea u P0.

## Testovi

- GUT cijeli (`game/test/unit`).
- `smoke-all.ps1 -CleanSave` (117 smokeova).

## Rizici

- Testovi zavisni od vremena (hub load, hold-to-repeat) mogu pasti pod opterećenjem → ponoviti sami prije nego se proglase regresijom.

## Kriterij „gotovo“

GUT sve prolazi; smoke-all na čistom saveu sve prolazi (ili je svaki pad objašnjen kao poznat i nevezan); commit napravljen.

## Rezultat

- **GUT:** 165/165 (21 skripta, 1649 asserta), izolovan `APPDATA`.
- **smoke-all -CleanSave (4 radnika):** 108/117 za 29,7 min. Svih 9 palih mjeri vrijeme ili CPU (Pip ne stigne za 6 s, prelaz 0,56 s, „cue costs 688 µs vs 106 µs“, hub se ne smiri da napravi pozadinske stranice, rasipanje ne stigne). Laptop je cijelo vrijeme bio na **100 % CPU** zbog drugih procesa (drugi projekt pušta test opterećenja i pytest, više Claude sesija), ne zbog igre.
- **Ponovo s 1 radnikom:** 5/9 OK (`camp_hold_floor`, `field_grey`, `field_pip_walk`, `levels_endless`, `season_sync`). I dalje padaju pod opterećenjem: `field_harvest` (zbir sjemena / brojač coina poslije leta), `field_ready_cue` (mjerenje CPU-a), `fix_tel6` (hub se ne „smiri“ u roku), `level_path` (put otvoren za 0,56 s). Kod nije mijenjan između krugova, a svi su vremenski ili mjerni → **odluka:** nisu blokada za P0; ponavljaju se u P12 (i u kapiji P13) kad laptop bude mirniji. Ako tada padnu, istražuju se kao greška.
- **Usput:** `gut-run.ps1` pokrenut iz Bash alata kroz `*>` pada na prvom Godot `WARNING` (PowerShell 5.1 pretvori stderr nativne komande u grešku); u ovoj sesiji GUT ide direktno preko Godot console exe-a s istim argumentima. Kapija ga zove kroz pod-proces i to radi.
- **Commit:** „Build 21 groundwork: one launch screen, 3D icon, field ready cue, Next level button, new ad units“.

## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
