---
type: produkcija
status: draft
milestone: M8
tags: [build-24, wip, pip, plijen, motivi, sezone]
povezano: [pip-plijen-motivi, pip-polje, dizajn-sljedeci-talas, journal-sezona]
ai_sažetak: "Stanje grane claude/b24-journal-season-a60a0c (2026-12-28): #15 Pip drži najbolji plijen i #16 motivi plaćenih tema su gotovi i testirani; probno spajanje s G4 urađeno (kod čist, 3 docs konflikta); otvorena je samo sitna dorada držanja sjemena."
---

# WIP — b24-journal: šta je još otvoreno

> Grana `claude/b24-journal-season-a60a0c`. Pod-plan: [[06-production/build-24/pip-plijen-motivi|pip-plijen-motivi]] (§ 12.5, § 12.6, probno spajanje s G4).

## Gotovo

- **#15 Pip drži najbolji plijen** — commit `3b0d348`, testovi i FPS u pod-planu.
- **#16 Motivi plaćenih tema** — patch iz `f21b450` primijenjen, testovi, FPS i slike u pod-planu (§ 12.6). Camp kartica: motiv iza imena (kartica reže sve van okvira).
- **Probno spajanje s G4** (`claude/daily-streak-b30d57`): kod bez konflikta; `greske-katalog.md`, `scope-i-granice.md`, `changelog.md` — „oba dodala na isto mjesto“, zadržati oba dijela. Nije spojeno u ovu granu.

## Otvoreno (nije traženo u ovom krugu)

1. **Držanje sjemena (#15):** šape pokrivaju veći dio sjemena. Prijedlog: `HOLD_SEED_POS` y **−42 → −52** (`game/scripts/ui/season_field_pip.gd`) i `BOX` **60 → 64** (`game/scripts/ui/pip_held_seed.gd`), pa slike (`pip_best_find_capture.gd`) i GUT `test_pip_`.
2. Na integracijskoj grani: `field_pip_holds_loot_smoke` sa stvarnim G4 poklonom.

## Komande

Uvijek: najviše jedan Godot proces, slobodno ≥ 1 GB RAM-a, `--audio-driver Dummy`, prozor van ekrana, `APPDATA` na kopiji.

```powershell
.\scripts\smoke-all.ps1 -CleanSave -Workers 1 -Filter "^(field_pip_holds_loot|premium_motif|text_clip_audit)_smoke"
```

FPS i slike: `docs/06-production/wip/b24-journal/bench_find.ps1`, `bench_motif.ps1` i `capture_pip.ps1 -Script pip_best_find_capture.gd` / `-Script premium_motif_capture.gd` (scratch putanje u njima promijeni na svoje).
