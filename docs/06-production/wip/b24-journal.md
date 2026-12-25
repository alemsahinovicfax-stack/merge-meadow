---
type: produkcija
status: draft
milestone: M8
tags: [build-24, wip, pip, plijen, motivi, sezone]
povezano: [pip-plijen-motivi, pip-polje, dizajn-sljedeci-talas, journal-sezona]
ai_sažetak: "Sačuvan nedovršen rad grane claude/b24-journal-season-a60a0c (2026-12-25): #15 Pip drži najbolji plijen je gotov i testiran (commit 3b0d348), #16 motivi plaćenih tema su napisani ali neprimijenjeni i netestirani (patch + novi fajlovi u wip/b24-journal/); ostaje probno spajanje s G4 granom."
---

# WIP — b24-journal: Pip drži plijen (#15) i motivi tema (#16)

> Sačuvano 2026-12-25 na zahtjev vlasnika, prije kraja. Grana `claude/b24-journal-season-a60a0c`. Spec: [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 12.5 i § 12.6. Pod-plan: [[06-production/build-24/pip-plijen-motivi|pip-plijen-motivi]].

## Gotovo i testirano — #15 Pip drži najbolji plijen (commit `3b0d348`)

- Poslije runa Pip na Home polju 20 s drži najrjeđe sjeme iz plijena; tap → „Best find: … ×N“. G4 poklon ima prednost.
- GUT `-gselect=test_pip_` **20 / 20** (8 novih + 12 iz § 8.5).
- **11 smokeova** zelenih (`-Workers 1`): `field_pip_holds_loot` (novi), `field_pip_life`, `field_pip_tap`, `field_pip_walk`, `field_harvest`, `season_home`, `loot_logic`, `loot_boost_twin`, `tutorial_flow`, `economy_balance`, `fixes_1016`; plus `text_clip_audit_smoke`.
- FPS A/B: p95 **14,48 ms** sa sjemenom i bez njega (prosjek u šumu, −0,65 ms).
- Slike: `docs/06-production/build-24/pip-polje-slike/*_find_*` (nisu u gitu).

## Napisano, a netestirano — #16 Motivi plaćenih tema

Ništa od ovoga nije pokrenuto ni prevedeno u Godotu.

| Šta | Gdje je sada | Kamo ide |
|---|---|---|
| polumjesec (SVG, `.import`, kopija za export) | `game/assets/pip/fx/moon.svg`, `moon.svg.import`, `game/data/svg_src/assets/pip/fx/moon.svgsrc` | već na mjestu (niko ga još ne koristi) |
| pomoćna skripta (koje teme imaju motiv, crtež, medaljon) | `wip/b24-journal/b24-16-new-files/ui_theme_motif.gd` | `game/scripts/visual/` |
| čvor medaljona | `…/theme_motif_badge.gd` | `game/scripts/ui/` |
| GUT | `…/test_theme_motif.gd` | `game/test/unit/` |
| smoke (motiv na 4 mjesta, ne na besplatnim) | `…/premium_motif_smoke.gd` | `game/scripts/dev/` |
| skripta za slike | `…/premium_motif_capture.gd` | `game/scripts/dev/` |
| izmjene 5 postojećih fajlova (Home kartica, Camp kartica, Journal zaglavlje, ploča naslova + ekran plijena) | `wip/b24-journal/b24-16-motifs-existing-files.patch` | `git apply` |

Skripte su u `docs/`, a ne u `game/`, jer bi `premium_motif_smoke` bez patcha pao i srušio pun smoke-all, a netestiran GUT bi mogao srušiti testove na kapiji.

**Izbori u kodu (za odluke vlasnika):** motiv se vidi na svakoj plaćenoj temi, kupljenoj ili ne (Camp kartica nudi samo nekupljenu); medaljon = ink obrub, plava traka „Special" (#C2E2FA), noćno plava sredina; veličine Home 84, Camp 64 (viri preko gornjeg desnog ugla, ne dira cijenu), Journal 48 (odmah iza imena), plijen 72 (desno od naslova); Ember Fen dobije žar sam kad nije test-zaključana.

## Neprimijenjena ideja (#15)

Šape pokrivaju veći dio sjemena. Prijedlog: `HOLD_SEED_POS` y **−42 → −52** (`game/scripts/ui/season_field_pip.gd`) i `BOX` **60 → 64** (`game/scripts/ui/pip_held_seed.gd`), pa ponoviti slike i GUT.

## Šta ostaje, redom

1. **Probno spajanje #15 s G4 granom** (`claude/daily-streak-b30d57`): `git merge-tree --write-tree --name-only HEAD claude/daily-streak-b30d57`. Očekivano: kod bez konflikta (`_tap_pip`, `_pip_hit`, `sync_pip_gift` nisu dirnuti), docs možda. Pa `field_pip_holds_loot_smoke` na spojenom kodu (provjera G4 prednosti ide preko pravog `pip_gift_kind`).
2. Ideja sa sjemenom (gore) → slike → GUT `test_pip_`.
3. #16: kopiraj 5 skripti na mjesta iz tabele, `git apply docs/06-production/wip/b24-journal/b24-16-motifs-existing-files.patch`, jedan headless `--import` (napravi `.uid`), vrati `.import` LF šum.
4. #16 testovi: GUT `test_theme_motif`, `premium_motif_smoke`, povezani (`camp_paid_card`, `camp_season_link`, `season_home`, `collection_journal`, `journal_detail`, `loot_camp_nav`, `levels_endless`, `svg_source`), `text_clip_audit_smoke`.
5. #16 FPS A/B (Home kartica s motivom / bez), slike (`premium_motif_capture.gd`, sve teme + zoom), screen-matrix.
6. #16 docs: § 12.6 u `pip-plijen-motivi.md`, red u `scope-i-granice.md`, changelog; commit; obriši ovaj WIP (fajl i folder).

## Komande za provjeru

Uvijek: najviše jedan Godot proces, slobodno ≥ 1 GB RAM-a, `--audio-driver Dummy`, `APPDATA` na kopiji.

```powershell
. .\scripts\godot-lib.ps1; $godot = Get-GodotConsoleExecutable
$env:APPDATA = "$env:TEMP\mm_gut_appdata"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
& $godot --headless --audio-driver Dummy --path game -s res://addons/gut/gut_cmdln.gd -gexit -gselect=test_pip_
```

```powershell
.\scripts\smoke-all.ps1 -CleanSave -Workers 1 -Filter "^(field_pip_holds_loot|field_pip_life|field_pip_tap|field_harvest|season_home|text_clip_audit)_smoke"
```

FPS i slike (#15): `wip/b24-journal/bench_find.ps1` i `wip/b24-journal/capture_pip.ps1 -Script pip_best_find_capture.gd` (u oba promijeni scratch putanje na svoje).
