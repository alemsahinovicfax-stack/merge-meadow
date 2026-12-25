---
type: produkcija
status: draft
milestone: M8
tags: [build-23, testovi, smoke, wip, opterecenje]
povezano: [testovi-pod-opterecenjem, integracija, K1-ocjena-i-tehnika, greske-katalog]
ai_sažetak: "WIP (sačuvano 2026-12-25, nije sve testirano): grana claude/b23-test-hardening — 45 smokeova prepravljeno da čeka stanje umjesto fiksnog vremena; 13 pokrenuto i prošlo, 32 prepravljena a nikad pokrenuta. Ovdje: spisak, mjesta za prvu provjeru, koraci redom, komande."
---

# WIP — b23-test-hardening (sačuvano za kasnije)

> Rad je zaustavljen 2026-12-25 po zahtjevu vlasnika („ništa da se ne izgubi, nastavlja se kasnije"). Grana `claude/b23-test-hardening` (iz `claude/build23-integration`). Cilj i pravilo: [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]] i `greske-katalog.md` #115 — **`release-check.ps1` ne smije pasti zbog opterećenja laptopa**.

## Commitovi na grani

- `1c97f9b` — `journal_claim` i `muncher_rig` čekaju stanje (testirano, vidi niže).
- WIP commit (ovaj) — ostala 43 smokea + alati + ovaj fajl. **Nije sve testirano.**

## Pokrenuto i prošlo (headless, čist save, `-Workers 1`)

| Smoke | Normalno | `-FrameDelayMs 80` | A/B (ubačen pravi bug → mora pasti) |
|---|---|---|---|
| `journal_claim` | OK (157 s) | OK (173 s) | `wobble_flat` pada ✓; `header_jump` pada, ali na drugoj provjeri („each landing coin should tick") — provjera „header ne skače na tap" je od F4 slaba |
| `muncher_rig` | OK (42 s) | OK (56 s) | `thaw_short` pada ✓; `no_awake` pada ✓ |
| `upgrade_sheet_v2` | OK (93 s) | OK (82 s) | — |
| `wardrobe` | OK (98 s) | nije pokrenuto | — |
| `coin_offers` | OK (105 s) | nije | — |
| `premium_pip` | OK (76 s) | nije | — |
| `companion_picker` | OK | nije | — |
| `home_basket_picker` | OK (87 s) | nije | — |
| `settings_screen` | OK (106 s) | nije | — |
| `hub_chrome` | OK (140 s) | nije | — |
| `activity_stats` | OK (118 s) | nije | — |
| `settings_slider_touch` | OK (136 s) | nije | — |
| `text_clip_audit` | OK (252 s) | nije | — |

Svaki je pokrenut **jednom** zaredom (osim journal_claim / muncher_rig: normalno + FD80 + A/B). „Koliko puta zaredom prolazi" još nije izmjereno.

## Prepravljeno, a NIKAD pokrenuto (32) — ni kompajlirano

Pisali su ih pomoćni agenti, bez Godota; pregledao sam samo arena grupu (diff, ne pokretanje).

- **Run / vodič / zvuk (9):** `run_lane_swipe`, `run_pickups`, `run_revive_resume`, `run_progress_stones`, `run_bush_v2`, `levels_endless`, `tutorial_flow`, `level_path_swipe`, `audio`
- **Home / polje (14):** `home_layout`, `hub_coin_count`, `scatter_burst`, `meadow_trophy`, `field_grey`, `field_pip_tap`, `field_pip_walk`, `daily_gift`, `rarity_colors_home`, `daily_chest_look`, `season_inventory`, `daily_goals`, `reduce_motion`, `ember_fen`
- **Arena / kamp (9):** `arena_session_end`, `arena_redesign`, `arena_v2_fields`, `arena_pour_light`, `arena_auto_merge_hub`, `arena_tab_news`, `basket_picker_v2`, `camp_sell_sections`, `arena_first_merge`

(Imena fajlova: `game/scripts/dev/<ime>_smoke.gd`.)

## Prvo provjeriti (veće izmjene načina mjerenja, ne samo čekanja)

1. **`run_pickups`** — `PickupFx` vozi test ručno (`fx._process(1/60)` dok mu je vlastiti process ugašen); scatter tweenovi se koračaju ručno (`_step_scatter`, čita privatni `_tweens`); nova zaštitna provjera „coin touch never started"; provjera veličine komada tek poslije koraka do kraja lepeze.
2. **`run_revive_resume`** — **novo pravilo** za razmak na cilju: `maxf(60, puna_brzina × zadnji_delta × 1,1)`; `_check_ramp` dobio argument `ramp`. Provjeriti da ovo ne sakrije pravi bug (A/B: npr. ukloniti usporavanje u odbrojavanju).
3. **`audio`** — „duck" tween se koraka ručno (čita privatni `_duck_tween`), provjere na 0,08 s i 0,48 s; `SmokeWait.until(_background_load_idle, 60)` prima metodu kao Callable.
4. **`levels_endless`, `tutorial_flow`** — provjera uvoda pretpostavlja da poslije `change_scene_to_file` nova scena odradi `_ready` prije prvog `_process` uvoda. Za Godot 4.7 **nije potvrđeno**.
5. **`home_layout`** — provjera „skok > 600 px u frejmu" sada mjeri odstupanje od putanje prelaza (`card_rect_at(ease_t(u))`), plus nova provjera „ne napušta putanju" (2 px). Promjena značenja — pregledati.
6. **`arena_session_end`** — Arenin `_process` se zove ručno (tika i štetočinu, Auto Merge i combo, ~0,37 s igre).
7. Agenti javljaju nekorištene pomoćne funkcije (samo upozorenja): `_wait` u `scatter_burst`, `CountUp`/`_wait` u `hub_coin_count`, `_hub_page` u `daily_goals`, parametar `host` u `rarity_colors_home`.

## Koraci redom (kad se nastavi)

1. Pročitati ovaj fajl, [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]] i `greske-katalog.md` #115.
2. **Kompajliranje + prvi prolaz** svih 32 nepokrenutih, po grupama (run → home → arena), normalnom brzinom. Šta padne: odvojiti grešku u testu od greške u igri; popraviti test.
3. **`-FrameDelayMs 80`** za svih 45 promijenjenih (13 gore + 32).
4. **Ponavljanje** — ključni (`journal_claim`, `muncher_rig` + oni s liste „Prvo provjeriti") 3× zaredom, zabilježiti „X/X zaredom".
5. **A/B** za reprezentativne popravke: dodati injekcije u `wip/b23-test-hardening/ab_inject.py` (pravi bug u igri → test mora pasti).
6. **GUT** jednom (jedan proces).
7. Dokumenti: tabela rizika u `testovi-pod-opterecenjem.md` (mjesto `<!-- TABELA-REZULTATA -->`), `greske-katalog.md` #115 sekcija „Treća runda" (spori `delta`: SheetSlide 1/30 s, odbrojavanje 0,1 s, Auto Merge 0,25 s; tajmeri prije tweenova; „test vozi sat"), red u `docs/07-meta/changelog.md`.
8. Commit na granu, javiti integracijskoj sesiji da spoji.

## Pravila (ostaju)

- Najviše **jedan** Godot proces; pali se tek kad je slobodno ≥ 1 GB RAM-a; headless, `--audio-driver Dummy`; nikad `godot-run.ps1` / `godot-open.ps1`.
- Bez punog `smoke-all` — samo smokeovi koji se diraju (`-CleanSave -Workers 1`).
- Ne pisati pravi save (`%APPDATA%\Godot\app_userdata\Merge Meadow\`).
- Poslije importa vratiti `.import` LF šum: `git status --short | grep "\.import$" | sed 's/^ M //' > lista.txt; git checkout --pathspec-from-file=lista.txt --`.
- `.gd` fajlovi su CRLF u radnom stablu — ne `sed -i`; zakrpe Pythonom koji čuva CRLF ili Edit alatom.
- `release-check.ps1` i AAB **ne** iz ove grane; version code / name se ne mijenjaju.

## Komande (PowerShell, iz korijena worktreeja)

Jedan smoke (čeka ≥ 1 GB RAM-a, čist save, 1 radnik):

```powershell
.\docs\06-production\wip\b23-test-hardening\run_one.ps1 -Name run_pickups_smoke
```

Više zaredom, s frame delayem i A/B injekcijom (`ime[:delayMs[:injekcija]]`):

```powershell
.\docs\06-production\wip\b23-test-hardening\batch.ps1 -Items @("run_pickups_smoke", "run_pickups_smoke:80", "muncher_rig_smoke:0:thaw_short")
```

Direktno preko repo skripte:

```powershell
.\scripts\smoke-all.ps1 -CleanSave -Workers 1 -Filter "^(audio_smoke|levels_endless_smoke)$" -FrameDelayMs 80
```

Vratiti kod igre ako je A/B prekinut usred (injekcija ostala u `game/scripts/`):

```powershell
python .\docs\06-production\wip\b23-test-hardening\ab_inject.py restore
```

GUT (`gut-run.ps1` ne izoluje save — postaviti `APPDATA` na praznu kopiju prije poziva):

```powershell
$env:APPDATA = "$env:TEMP\mm_gut_appdata"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null; .\scripts\gut-run.ps1
```

## Povezano

- [[06-production/_index|← Produkcija]] · [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]] · [[06-production/build-23/integracija|integracija]] · [[05-technical/godot/greske-katalog|greske-katalog]] #115
