---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-24, arena, feel, animacija, performanse]
povezano: [dizajn-sljedeci-talas, arena, boost-auto-merge, scope-i-granice, CHECKPOINT]
ai_sažetak: "Build 24 · #20 Iste sjemenke se „pogledaju“ (C7): dok igrač drži sjemenku, do 8 najbližih iste vrste i tiera nagne CRTEŽ do ±6° prema njoj za 0,2 s, na puštanje se vrate; par Auto Mergea, sjemenka koju Nibbs jede i sjemenka u letu iz vreće ne; Reduce motion isključuje. FPS uslov prošao 2026-12-29 (200 sjemenki: medijan Δ −0,02 ms, susjedni blokovi +0,23 ms) kad se crtež okreće kroz Node2D „Tilt“ umjesto Controla — rotacija Controla ga svaki frejm ponovo iscrta (+0,75 ms)."
---

# Build 24 · Iste sjemenke se „pogledaju“ (C7)

> Pod-plan za stavku **#20** iz [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 12.10.
> Vlasnik je rad tražio 2026-12-25 (glavna sesija „Plan popravki bagova igre“). Grana `claude/b24-arena-c9892b`; u master spaja glavna sesija kad vlasnik kaže.
> Roditelj: [[06-production/_index|produkcija]] · Arena: [[06-production/build-24/arena|arena]] · scope: [[06-production/scope-i-granice|scope-i-granice]].

## 1. Šta igrač vidi

Kad podigne sjemenku, do **8 najbližih sjemenki iste vrste i istog tiera** okrene „glavu“ prema njoj: crtež se nagne do **±6°** za **0,2 s**. Dok prst vuče, skup i smjer prate prst (novih 8 najbližih, ostale se polako vrate). Na puštanje se sve vrate uspravno za 0,2 s.

Ovo je dodatak na puls istih (C1, `pulse_highlight`): puls kaže „ove idu zajedno“, nagib kaže „ove su ti najbliže“.

| Pravilo | Kako |
|---|---|
| Koje se naginju | iste vrste i tiera kao sjemenka u ruci, 8 najbližih po centru |
| Smjer | vrh crteža prema ruci; ugao = 6° × (vodoravni razmak / 60 px), najviše 6° — sjemenka tačno ispod / iznad ruke stoji uspravno |
| Brzina | 6° za 0,2 s (linearno, i naprijed i nazad) |
| Ne naginju se | sjemenka u ruci (čvor nosi svoj nagib vučenja −3°), par Auto Mergea dok nišani i leti (ako ga Auto Merge izabere dok se naginje, odmah uspravno), sjemenka koju Nibbs jede, sjemenka koja još leti iz vreće |
| Reduce motion | ništa se ne naginje (`UiMotion.fx()`) |

## 2. Kod

- `scripts/camp/arena_seed_lean.gd` (`ArenaSeedLean`, RefCounted): `begin(held, chips)` / `end()` / `reset()` / `tick(delta, chips)`. `may_lean()` je jedno mjesto za izuzetke. Performanse (Arena do 200 sjemenki):
  - kandidati (ista vrsta i tier) se izdvoje **jednom pri hvatanju**, i ponovo samo kad se broj sjemenki na polju promijeni (spoj, sipanje, Nibbs);
  - 8 najbližih se računa **jednim prolazom** kroz kandidate (umetanje u listu od 8, bez sortiranja i lambdi), najviše svakih **0,15 s** (`REFRESH_SEC`) i samo kad se prst pomjerio **≥ 12 px** (`MOVE_PX`);
  - svaki frejm se pomjeri ugao samo crteža koji još nisu na cilju (do 8 + one koje se vraćaju).
- `ArenaSeedChip.set_lean / get_lean`: rotira **samo crtež** — kroz `Node2D` „Tilt“ u centru sjemenke, roditelja Controla `Art` (rotacija samog Controla ga svaki frejm ponovo iscrta, § 5). Čvor sjemenke se ne okreće — dodir, magnet, razmicanje, Auto Merge, wobble i pop vide isto što i prije.
- `MergeArenaController`: `_seed_lean` se pravi u `_ready`, `begin` u `_on_chip_drag_started` (s `enabled = UiMotion.fx()`), `tick` u `_process` samo dok ima posla, `end` u `_on_chip_released`, `reset` u `_clear_field_chips`. `get_seed_lean()` za smoke i bench.

## 3. Auto Merge i držanje (zahtjev glavne sesije)

- Let Auto Mergea pomjera čvor, a nagib samo crtež sjemenki koje NISU u letu — let i spoj se ne mijenjaju (smoke korak 5: par leti, igrač uhvati treću djetelinu, par sleti i spoji se).
- Sjemenka u ruci ostaje pod prstom u pozi vučenja (−3° na čvoru, crtež uspravan).

## 4. Testovi

- GUT `test/unit/test_arena_seed_lean.gd` (6): ugao i konstante; tačno 8 najbližih iste vrste i tiera, druga vrsta i tier ne; nagib samo na crtežu (pivot, čvor i pozicija isti); puštanje vrati sve; par Auto Mergea / Nibbs / let iz vreće ne, izbor Auto Mergea usred nagiba → odmah uspravno; Reduce motion i prst koji se pomjeri.
- Smoke `scripts/dev/arena_seed_lean_smoke.gd` — **pravi** `InputEventScreenTouch` / `ScreenDrag` kroz viewport: 8 najbližih u mreži 4×4, prst u drugi ugao (novi skup, svi prema prstu), puštanje, Reduce motion, Auto Merge let dok se drži treća djetelina.
- Slike: `scripts/dev/arena_seed_lean_capture.gd` → `docs/06-production/build-24/arena-slike/c7_*` (ne commitaju se).
- Rezultat (2026-12-25, konačan kod): GUT **308 / 308**, `arena_seed_lean_smoke` **OK**, slike OK (`c7_2` i `c7_3`: naginje se 8). `text_clip_audit_smoke` za C7 ne treba (nema teksta) i nije pokrenut.

## 5. FPS uslov (§ 12.10: A/B s 200 sjemenki ≤ +0,3 ms medijan) — prošao

`scripts/dev/arena_seed_lean_bench.gd`, renderer opengl3 (AMD Radeon, prozor van ekrana 360 × 640), sjemenka držana i prst kruži preko polja. Od 2026-12-28 A/B je naizmjeničan u **istom polju i istom držanju**: zagrijavanje (ne broji se), pa off, on, off, on … off (8 blokova po stanju, 3 s svaki). Δ bloka = njegov medijan frejma − prosjek susjednih „off“ blokova (poništi spori drift opterećenja). `MM_OLD=1` dodaje treće stanje „old“ = isti nagib, ali crtež okrenut rotacijom Controla kao prije.

**Konačno (2026-12-29, laptop manje opterećen, frejm ~20 ms):**

| 200 istih sjemenki | medijan blokova vs off | medijan Δ prema susjednim off | Draw calls |
|---|---|---|---|
| **novo** (crtež kroz `Node2D` „Tilt“) | 19,96 / 19,98 ms → **−0,02 ms** | **+0,23 ms** | 849 / 849 |
| staro (rotacija Controla `Art`) | 20,65 / 19,98 ms → +0,67 ms | +0,75 ms (7 od 8 blokova pozitivno) | 849 / 849 |

- 30 sjemenki (4 vrste): novo −0,59 / −0,09 ms, staro −0,09 / +0,15 ms (šum).
- CPU samo `ArenaSeedLean.tick` (200 istih, 1200 frejmova): medijan 78 µs, p90 307 µs, prosjek 141 µs po frejmu; frejmovi s novim izborom 8 najbližih: medijan 637 µs.
- Isto mjerenje pod jačim opterećenjem (2026-12-28, frejm 25–42 ms): novo medijan Δ prema susjednim +0,30 ms, medijan blokova −1,86 ms — šum veći od uslova, zato je ponovljeno.
- **Zaključak: uslov prolazi** (oba estimatora ≤ +0,3 ms). Trošak +0,75 ms je bio ponovno crtanje: `Control.rotation` zove `queue_redraw`, pa je svaka nagnuta sjemenka svaki frejm iznova crtala svoj crtež dok se ugao mijenja (katalog #171). `Node2D` mijenja samo transform.

**Historija (pod opterećenjem, stari A/B s novim punjenjem polja po mjerenju):**

| Verzija | 200 sjemenki on / off | Δ |
|---|---|---|
| v1 `sort_custom` s lambdom svih 199 svakih 0,15 s | samo headless; CPU `tick` prosjek 3040 µs | — |
| v2 jedan prolaz kroz polje svakih 0,15 s | 23,13 / 21,30 ms | +1,83 ms |
| v3 kandidati pri hvatanju, izbor tek kad se prst pomjeri ≥ 12 px | 22,55 / 21,97 ms | +0,59 ms |
| v3, naizmjenično u istom polju (2026-12-28) | 23,85 / 23,06 ms | +0,79 (susjedni +0,75) |
| **v4 = v3 + `Node2D` „Tilt“** | vidi gore | **−0,02 (susjedni +0,23)** |

## 6. Odluke

- Nagib je rotacija crteža, ne čvora (dodir i fizika polja ostaju isti; ništa ne mora znati za nagib).
- Ugao zavisi od vodoravnog razmaka (puni na 60 px), pa sjemenke tačno ispod ili iznad ruke ne „vrte glavom“ lijevo-desno dok prst ide gore-dolje.
- Skup 8 najbližih se bira svakih 0,15 s, ne svaki frejm — razlika se ne vidi (nagib traje 0,2 s), a izbor od 199 sjemenki ne ide u svaki frejm.
- Nagib okreće `Node2D` „Tilt“ (roditelj crteža), ne Control `Art` — rotacija Controla ga ponovo crta svaki frejm (+0,75 ms s 200 sjemenki), Node2D ne (§ 5).
- `sort_custom` s lambdom zamijenjen jednim prolazom (umetanje u listu od 8), kandidati se izdvajaju jednom pri hvatanju, a izbor se ponavlja tek kad se prst pomjeri ≥ 12 px — zbog FPS uslova (§ 5).
