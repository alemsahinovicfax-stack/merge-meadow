---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-24, wip, arena, pristupacnost]
povezano: [sjemenke-se-gledaju, mod-za-ljevake, dizajn-sljedeci-talas, scope-i-granice, CHECKPOINT]
ai_sažetak: "Zatvoreno 2026-12-29: #20 C7 nagib sjemenki prošao FPS uslov (200 sjemenki medijan Δ −0,02 ms) kad crtež okreće Node2D umjesto Controla; #19 K11 mod za ljevake primijenjen i testiran (GUT 314/314, smokeovi, slike). Oba na grani claude/b24-arena-c9892b."
---

# WIP · b24-arena: #20 sjemenke se nagnu + #19 mod za ljevake: zatvoreno

> Sačuvano kao WIP 2026-12-25 (`b2445df`), završeno 2026-12-29 na grani `claude/b24-arena-c9892b`. U master / integraciju spaja glavna sesija.
> Roditelj: [[06-production/_index|produkcija]] · pod-planovi: [[06-production/build-24/sjemenke-se-gledaju|sjemenke-se-gledaju]], [[06-production/build-24/mod-za-ljevake|mod-za-ljevake]].

## #20 C7: ušlo

- FPS A/B je naizmjeničan u istom polju, 8 blokova po stanju (off, on, off …):
  - 200 sjemenki: medijan Δ **−0,02 ms**, a prema susjednim blokovima **+0,23 ms**. Uslov je ≤ +0,3 ms.
  - Draw calls su isti (849).
- Trošak od +0,75 ms je bio ponovno crtanje okrenutog Controla. Nagib sad okreće `Node2D` „Tilt“ (katalog #171).
- Brojke su u pod-planu, § 5.

## #19 K11: ušlo

- Patchevi su primijenjeni, pa folder `wip/b24-arena/k11/` više ne postoji (ostao je u historiji grane, `b2445df`).
- Testovi:
  - GUT 314 / 314;
  - `left_handed_smoke` pravim dodirom, 3 omjera × oba moda;
  - `text_clip_audit_smoke` i srodni smokeovi.
- Slike su pregledane.
- Prva ispravka `Guide.rect_of` (`.abs()`) nije bila dovoljna, jer Godot znak zrcaljenja stavlja na Y. Sad se računa `xf * Rect2` (katalog #170).

## Alati

U `wip/b24-arena/alati/` su pomoćne skripte za headless i off-screen pokretanje. Prije upotrebe promijeni putanju scratch foldera u njima. `wait_godot.ps1` u scratchpadu sesije sad čeka i `ok_godot` iz `C:\Users\Alem\mm-watchdog\state.json`. Bench:
```powershell
$env:MM_SEC="3"; $env:MM_ROUNDS="8"; $env:MM_OLD="1"; .\alati\cap.ps1 -Tag c7_bench -TimeoutSec 1200 -s res://scripts/dev/arena_seed_lean_bench.gd
```
