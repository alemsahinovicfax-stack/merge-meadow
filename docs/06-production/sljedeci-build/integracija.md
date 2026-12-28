---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, sljedeci-build, integracija, merge, testovi, build-24]
povezano:
  - CHECKPOINT
  - stanje-sesija
  - build-24/integracija
  - build-24/pregled-koda-oblak
  - greske-katalog
  - fps-optimizacija-b24
  - optimizacija-memorija-start-paket
ai_sažetak: "Integraciona grana sljedećeg builda bez redizajna (claude/next-build-integration-88396f, lokalna, nije pushana): build 23 pregled, memorija + D4, FPS + F3, Reduce motion, zvuk Z3/Z4 i novi zvukovi spojeni; 13 popravki iz pregleda builda 24, svaka sa testom; rezultati testova i šta ostaje za telefon."
---

# Sljedeći build — integraciona grana (bez redizajna)

> **Grana:** `claude/next-build-integration-88396f` (worktree `.claude/worktrees/next-build-integration-88396f`). Napravljena od `claude/build24-integration` (`a483b75`) 2026-12-28. **Lokalna, nije pushana, master nije diran.** Version code / name nisu dirani, `release-check.ps1` nije pokrenut, AAB nije pravljen. Redizajn Shopa i Journala ide na ovu granu kasnije, iz drugih sesija.
>
> Odluka vlasnika 2026-12-28: sve (build 23 + 24, optimizacije, odobreni redizajn) ide u **jedan** sljedeći build. Vlasnik ga testira na telefonu, šalje popravke, pa ide public. Ova grana je taj build bez redizajna.

## Ukratko

- Spojeno **10 grana**: master, pregled builda 23, memorija + D4, FPS (dva puta: prvi vrh i tri kasnija commita), F3 Ormar, Reduce motion, zvuk Z3/Z4 i novi zvukovi redizajna. Sukobi su bili samo u katalogu grešaka, u `docs/05-technical/_index.md` i u `sfx_gen.py`. **Sve funkcije su zadržane.**
- Dva sudara koje git nije pokazao kao sukob: brojevi u katalogu (build 23 #130–#134 → **#230–#234**) i `daily_gift_smoke` (jedna grana je obrisala `_wait`, druga je dodala pozive) — katalog **#235**, **#236**.
- **13 popravki iz pregleda builda 24** ([[06-production/build-24/pregled-koda-oblak|pregled]]): #2–#13. #1 je već bio popravljen (#127), samo provjeren. Svaka popravka ima test i svoj commit. Na starom kodu testovi padaju (A/B ispod).
- Testovi: pun GUT i pun `smoke-all -CleanSave -Workers 1` na kraju (§ 5).
- **Za vlasnika, na telefonu:** dvije odluke dizajna (#6 oznaka „This week“ u uglu reda, #8 providna naljepnica) i #10 (podsjetnici poslije izlaza na Back) — § 4.

## 1. Spajanje

Svaka grana spojena s `git merge --no-ff`, redom iz plana koordinatora. Hash grane = vrh koji je spojen.

| # | Grana | Vrh | Merge | Sukobi | Kako riješeno |
|---|---|---|---|---|---|
| 1 | `master` (kapija builda 22, dokumenti sesija) | `627b2d3` | `e7ae42c` | — | samo dokumenti |
| 2 | `claude/b23-review-fixes` (5 popravki pregleda builda 23) | `3d428b0` | `91f702f` | katalog | oba dijela zadržana; unosi grane **#130–#134 → #230–#234** u katalogu i u svim referencama (kod, testovi, `pregled-koda.md`, `wip/b23-review-fixes.md`) — #235 |
| 3 | `claude/opt-mem-decisions` (memorija, start, paket + D4 mali RAM) | `b5a2ae8` | `879e586` | katalog | oba dijela |
| 4 | `claude/game-fps-opt-b656cb` (FPS krugovi 1–5) | `dc47aac` | `1c48c75` | katalog, `05-technical/_index.md` | oba dijela |
| 5 | `claude/fps-f3-wardrobe-save` (F3: Ormar sprema izgled pri zatvaranju; vlasnik odobrio) | `f3ec60e` | `7f17d3c` | — | — |
| — | popravka integracije | — | `763eec9` | — | `daily_gift_smoke`: FPS grana je obrisala `_wait()` (#145), pregled builda 23 je dodao četiri poziva → skripta se nije parsirala. Sada čeka stanje kroz `SmokeWait` — #236 |
| 6 | `claude/reduce-motion-gaps-4ee6ea` (Reduce motion rupe, skriveni rad) | `0c1d8a0` | `9896b0a` | katalog, `05-technical/_index.md` | oba dijela |
| 7 | `claude/audio-z3-z4` (audit zvuka, Z3 = A, Z4 = C) | `cce8efa` | `3a32c74` | katalog, `05-technical/_index.md` | oba dijela |
| 8 | `claude/redesign-sfx-dc426e` (novi zvukovi redizajna u katalogu, `pending: ui-redesign`) | `0a903cf` | `323639c` | katalog, `scripts/audio/sfx_gen.py` | katalog: oba; `sfx_gen.py`: unija ključeva (`pitch, cooldown_ms, max, group, chain, duck, stack_db, pending`); `sounds.json` spojen sam, ispravan JSON |
| 9 | `claude/opt-mem-decisions` (2 nova commita: dokument 1440 px, N-04 `run_bench.ps1` vraća okruženje) | `3d436c4` | `b07ef8b` | — | — |
| 10 | `claude/game-fps-opt-b656cb` (3 nova commita: N-09 `finish_theme`, N-10 `ArenaChipBake`, dokument) | `4275809` | `4a2d87c` | katalog | oba; #201 i #202 su jedinstveni |

**Napomena za push:** `3d436c4` (opt-mem-decisions) i `20731f4`, `c74a1a1`, `4275809` (game-fps-opt) po bilješkama tih sesija još nisu pushani. Ova grana ih sadrži.

Katalog grešaka poslije svih spajanja: **182 unosa, nijedan broj dvaput** (`grep -o '^## #[0-9]*' … | sort | uniq -d` je prazno).

## 2. Popravke iz pregleda builda 24

Izvor: `git show origin/cloud/b24-review:docs/06-production/build-24/pregled-koda-oblak.md`. Redoslijed commitova: Journal, sjemenka sedmice, run, Arena, podsjetnici.

| # | Šta je bilo | Popravka | Test | Commit |
|---|---|---|---|---|
| 1 | tagline sezone preko vijenca pune livade | već popravljeno u build 24 integraciji (#127) | `meadow_trophy_smoke` prolazi | — |
| 2 | tap na zalijepljeno zaglavlje Journala otvori red skrolovan ispod njega (detalj ili kristal koji se ne vidi) | pozadina zaglavlja `MOUSE_FILTER_STOP`. Skrol radi jer `TouchScroller` i swipe huba čitaju dodir u `_input` | `journal_detail_smoke` 7b: pravi `InputEventScreenTouch` na zaglavlje iznad nađenog reda → ništa se ne otvori, coini isti; povlačenje od zaglavlja i dalje skroluje (≥ 100 px) | `de623f5` |
| 7 | pozadina zaglavlja ne prati papir albuma (krem traka na Night Sky lavandi) | `_apply_frame` boji i `_sticky_bg` | `journal_detail_smoke` 7c: Night Sky → boja papira; vrati okvir → ista kao stranica | `d219cc8` |
| 11b | prvo otvaranje detalja cvijeta viđenog samo na T1 učita T2 sinhrono u `_draw` | red takvog cvijeta zatraži T2 u pozadinskom threadu (`FlowerAssets.prefetch`) | `journal_detail_smoke`: red T1 cvijeta druge sezone zatraži `<id>_t2` | `73f2e2a` |
| 13 | detalj cvijeta klizi preko trake tabova dok se otvara / zatvara / vuče | overlay detalja `clip_contents = true` | `journal_detail_smoke`: overlay reže i ne prelazi dno stranice | `c8a8885` |
| 11a | tagline mijenja temu fonta i mjeri tekst svaki frejm prelaza polja | boja i raspored taglinea samo kad se promijeni sezona; svaki frejm samo providnost | `journal_detail_smoke` 8: 10 frejmova prelaza → 0 promjena teme | `f16910a` |
| 6 | „This week“ u redu imena (~168 px) skrati skoro svako ★2 / ★3 ime („Harvest Pu…“) | oznaka ide u **gornji desni ugao reda**, iste visine kao NEW lijevo; ime ima cijeli red | `weekly_seed_smoke` 5: ime sjemenke sedmice nije skraćeno, oznaka je na uglu reda | `e3dd1d2` |
| 3 | sjemenka sedmice skoči na drugu vrstu kad nov igrač usred sedmice otključa ★2 / ★3 vrstu | prvi izbor sedmice se pamti po sezoni (`weekly_seed.picks_week` / `picks` u saveu; stari save učita prazno) dok je vrsta kandidat; nova sedmica bira iz pune liste — #238 | GUT `test_unlock_mid_week_keeps_the_seed` (+ save/load test proširen) | `c93b5eb` |
| 5 | Pauza → Quit se broji kao pad: raste niz za Second wind, BAL-01 podaci (`f<L>`, `swr`, `first_fail`) broje izlaze | `finish_run(…, quit)`: plijen je i dalje plijen pada, ali niz padova se ne mijenja; analitika na quit preskoči `f<L>`, `swr`, `swp`, `first_fail` (`gb` se broji) | GUT `test_quit_does_not_count_as_a_fail`, `test_quit_is_not_a_fail`; `run_redesign_smoke`: pravi Quit ne mijenja niz | `325e969` |
| 4 | najava zlatnog grma i naljepnice (z 45) preko menija pauze i banera kraja, i u snimku plijena | pauza i `_end_run` ih sklone; poslije pauze najava se vrati dok je grm još iznad | `run_golden_bush_smoke` 6b + kraj runa. Usput: `run_golden_bush_smoke` i `run_near_miss_smoke` sada ispisuju `<ime> OK` (smoke-all ih je vodio kao „no OK line“) — #237 | `9c8c147` |
| 8 | naljepnica iznad Pipa može pokriti sljedeću prepreku u stazi zadnjih ~0,3 s | dok je naljepnica na ekranu, run je svaki frejm poredi s tijelima prepreka; preko prepreke je **30 % providna** (`self_modulate`), poslije opet puna. Mjesto ostaje iznad Pipa | `run_golden_bush_smoke` 6c: prepreka iza naljepnice → providna; prepreka prošla → puna | `a068d9b` |
| 12 | Second wind bi svaki frejm pravio kopiju configa levela (`get_run_duration()` u `_process`) | trajanje runa se pročita jednom na startu (`_run_duration`; Endless = INF) | `level_assist_smoke`: zapamćeno trajanje = `get_run_duration()` i s uključenim prekidačima | `d50caea` |
| 9 | sjemenka spašena od Nibbsa, puštena odmah, ostane podignuta i nagnuta | skala i nagib idu samo kroz `_pose_tween`; `_fx_tween` vodi samo providnost — #239 | GUT `test_quick_tap_rescue_lands_flat` | `9c00f07` |
| 10 | izlaz Back dugmetom s početnog ekrana možda ne zakaže podsjetnike | autoload zakaže i u `_exit_tree` (Back unutar igre i dalje ništa ne zakazuje) | GUT `test_quit_by_back_schedules_on_exit_tree` | `597d7eb` |

**A/B (test na starom kodu pada):** #2 i #7 (`journal_detail_smoke`: „a tap on the sticky header must not open the row hidden under it“, „sticky header background should follow the album paper“), #4 (`run_golden_bush_smoke`: „pause should hide the herald and stickers (herald true, 8 parts)“), #9 (skala 1,12 i nagib −3° umjesto 1,0 / 0°), #6 („the name … is not shortened (272 of 368 px)“). #8, #10, #11a, #11b, #12 i #13 testiraju novu funkciju ili svojstvo koje stari kod nema.

**Napomena za redizajn:** plan ugradnje redizajna (`claude/redesign-port-plan-cdd1d0`, `plan-ugradnje.md`) briše `collection_journal_row.gd` i već navodi popravke #2, #6, #7, #11b i #13. Kad redizajn Journala dođe na ovu granu, te popravke se moraju prenijeti u novi kod (testovi u `journal_detail_smoke` i `weekly_seed_smoke` to hvataju).

## 3. Katalog grešaka (novo)

| # | Šta |
|---|---|
| #235 | paralelne grane uzmu iste brojeve: build 23 #130–#134 → #230–#234; poslije spajanja `uniq -d` |
| #236 | spajanje bez sukoba, a smoke se ne parsira: jedna grana briše pomoćnu funkciju, druga je počne zvati |
| #237 | `ime: OK` vs `ime OK`: smoke koji prolazi se u smoke-all vodi kao pao |
| #238 | sjemenka sedmice iz liste koja raste usred sedmice |
| #239 | dva tweena na istom svojstvu: pobijedi onaj koji zadnji završi |

## 4. Za vlasnika — provjeriti na telefonu

1. **#6 „This week“ u uglu reda** (odluka dizajna). Pregled je predložio red ispod imena ili kraću oznaku „Week“. Izabran je ugao reda (kao NEW na lijevoj strani), jer red ostaje iste visine i ime je cijelo. Pogledati Journal sa sjemenkom sedmice.
2. **#8 providna naljepnica** (odluka dizajna). Pregled je predložio pomjeranje ili providnost. Izabrana je providnost (30 %) samo dok je naljepnica preko prepreke: mjesto „iznad Pipa“ iz specifikacije ostaje. Pogledati run sa zlatnim grmom i prepreku odmah iza njega.
3. **#10 podsjetnici poslije Back.** Uključiti podsjetnike, izaći Back dugmetom s Homea, pa `adb shell dumpsys jobscheduler | grep mergemeadow` (ili sutra stigne poruka).
4. **#2** tap i povlačenje po zalijepljenom zaglavlju Journala (prstom): ne otvara red ispod, skrol radi.
5. **#5** Pauza → Quit nekoliko puta na istom levelu: Second wind se ne nudi zbog izlazaka.

## 5. Testovi

Svi smokeovi i GUT idu sa `APPDATA` na scratch kopiju (pravi save vlasnika nije diran), headless, `--audio-driver Dummy`, jedan Godot proces.

| Faza | GUT | Smokeovi |
|---|---|---|
| master + build 23 | 558 / 558 | — |
| + memorija | 580 / 580 | 18 / 18 ciljanih; 4 / 4 s `MM_LOW_RAM` |
| + FPS + F3 | 603 / 603 | 35 / 36 (`daily_gift_smoke` se nije parsirao → `763eec9`, poslije 2 / 2, i 1 / 1 s `-FrameDelayMs 80`) |
| + Reduce motion | 603 / 603 | 31 / 31 ciljanih |
| + zvuk Z3/Z4 | 613 / 613 | `audio_smoke`, `hub_coin_count_smoke` 2 / 2 |
| + novi zvukovi | 613 / 613 (10459 provjera) | 12 / 14 ciljanih (dva pada su bila A/B „prije“ za #4 i format ispisa, #237) |
| popravke b24 | ciljani GUT 80 / 80 (`test_weekly_seed`, `test_level_difficulty`, `test_analytics_v2`, `test_pest_rescue`, `test_reminders`) | 15 / 15 ciljanih (Journal, run, Arena, Home, sezona) |
| **kraj: pun krug** | _upisuje se_ | _upisuje se_ |

## 6. Otvoreno

- **N1–N3 iz pregleda builda 24 nisu rađene** (napomene, ne greške): CSV zaglavlje telemetrije u starom fajlu (samo debug), komentar „nikad ID“ uz `look_buy`, `flower_notes.json` u testovima iz paketa; version code je još 22 (podiže se pri pravljenju builda, ne ovdje).
- **Ormar ima isti obrazac kao #13** (katalog #86): sheet može kliziti preko trake. Nije mijenjano — nije bilo u pregledu.
- **Redizajn** Shopa i Journala dolazi na ovu granu iz drugih sesija (§ 2, napomena).
- Prije uploada: verzija, `release-check.ps1` → `RELEASE OK`, red u [[06-production/play-uploads|play-uploads]].

## Povezano

- [[06-production/_index|Produkcija]] · [[06-production/CHECKPOINT|CHECKPOINT]] · [[06-production/stanje-sesija|stanje-sesija]]
- [[06-production/build-24/integracija|Build 24 integracija]] (osnova ove grane)
- [[05-technical/godot/greske-katalog|greske-katalog]] #230–#239
