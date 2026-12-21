---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, polje, ekonomija, exploit, 10a]
povezano: [plan-build-21, plan-fix-tel-10, field-harvest, ekonomija-brojevi, greske-katalog]
ai_sažetak: "P3 builda 21 (10a): Home polje raste samo od pređenog levela ili 2+ min Endlessa (najviše jednom po runu, i kroz Revive), sat (2 h po koraku) ostaje; novi tekstovi mjehurića i vodiča; linija „Fields grow only from cleared levels“ na plijenu poslije pada kad izdanak čeka; field_run_gate_smoke + GUT."
---

# P03 — 10a: polje raste samo od pravih runova

## Cilj

Vlasnik: „Igrač pokrene level i namjerno pogine na prvoj prepreci; igra to broji kao cijeli run i cvijeće na Home polju izraste.“ Exploit: pad → Retry → pad = cvijet spreman za par sekundi. Odluke 2026-12-21: rast po vremenu ostaje (pitanje 1), tutorijalski leveli se broje (2), linija na plijenu poslije pada samo kad izdanak čeka (3).

## Stanje u kodu (2026-12-21)

| Gdje | Danas |
|---|---|
| `game_state.gd` `finish_run` ~l.1814 | `already_counted := revive_used_this_run`; `if not already_counted: field_harvest.note_run()` — **bez uslova** na `failed` / `elapsed` / Endless. Pad, „Quit to Camp“ (`run_controller._on_quit_to_camp` → `_end_run(true)`) i tutorijal se broje |
| `run_controller.gd:307` `_resume_run` | `elapsed = GameState.carry_elapsed` → vrijeme se sabira kroz Revive (kraj poslije Revivea javlja ukupno vrijeme runa) |
| `field_harvest.gd` | `READY := 2`, `STEP_SEC := 7200`; `steps = runs_since_pick + secs / STEP_SEC`; `note_run()` = `runs_total += 1`; komentar „Svi završeni runovi (i pad, i tutorijal)“ |
| `game_state.gd` `field_regrow_text` ~l.2187 | „Blooms after %d run%s · or %s“ |
| `guide_hub.gd:160` `home_pick` | „… It blooms again after 2 runs.“ |
| `loot_screen.gd` `_build` | nema reda o polju |
| `field_harvest_smoke.gd:381` | očekuje `begins_with("Blooms after 2 runs")` |
| `test_levels_endless.gd:71` / `:93` | `test_revive_counts_the_level_run_once` očekuje da **prvi pad** broji (+1) |
| `economy_sim.gd` `_field_run` ~l.779 | polje raste po svakom simuliranom runu |

## Dizajn i odluke

1. **Pravilo:** run vrijedi za polje ako je (a) pređen level (`not failed`, nije Endless) ili (b) Endless s `elapsed >= 120 s` (Endless uvijek završi padom ili izlaskom → gleda se samo vrijeme). Čista statička funkcija `GameState.run_counts_for_field(failed, elapsed, endless)` + konstanta `FIELD_ENDLESS_MIN_SEC := 120.0`.
2. **Najviše jednom po runu, kad run prvi put ispuni uslov:** novi flag u memoriji `field_counted_this_run` (reset u `begin_fresh_run`). `already_counted` (Revive) ostaje za statistiku i Endless brojač. Pad na 30 s → Revive → pobjeda = +1; Endless pad 90 s → Revive → kraj 140 s = +1; Endless pad 130 s (+1) → Revive → kraj 200 s = ništa više.
   - **Odluka agenta:** flag se **ne snima** u save. Revive je u istoj sesiji (loot ekran → reklama → run); ako Android ugasi igru između, `resume_pending` se ionako ne nastavlja (novi run kreće svježe).
3. **Tutorijal:** tutorijalski runovi koji se završe pobjedom broje se (pitanje 2) — isto pravilo, bez izuzetka. (P6 ionako briše Practice runove.)
4. **Sat ostaje** (pitanje 1): 2 h po koraku, ne dira se.
5. **Tekstovi (EN):**
   - mjehurić: `Blooms after 2 cleared levels · or 1h 40m`, jednina `after 1 cleared level`;
   - vodič `home_pick`: `It blooms again after 2 cleared levels or 2 min in Endless.` (`guide_smoke` zabranjuje „full“);
   - plijen poslije **pada u levelu** (ne Endless): mala linija ispod nagrada `Fields grow only from cleared levels`, **samo kad u aktivnoj sezoni postoji izdanak koji raste** (ubrano mjesto, stage < READY). **Odluka agenta:** gleda se aktivna sezona (polje koje igrač vidi na Homeu), ne sve sezone; linija se ne pokazuje u tutorijalu (`tutorial_complete` false) jer tada polja na Homeu još nema u fokusu.
6. **Bez migracije:** ključ `"runs"` u `field_harvest` ostaje; zapisi `[pick_unix, runs_at_pick]` ostaju tačni, samo se `runs_total` rjeđe diže.

## Koraci implementacije

1. `game_state.gd`: konstanta, `run_counts_for_field`, `field_counted_this_run`, uslov u `finish_run`, reset u `begin_fresh_run`; `field_regrow_text` novi tekst; `field_has_growing_sprout(season_id)`.
2. `field_harvest.gd`: `has_growing(season_id, now)`; komentar o `runs_total`.
3. `guide_hub.gd` `home_pick` tekst.
4. `loot_screen.gd`: linija `FieldGrowNote` (Label, mali font, boja kao ostali sporedni tekst) ispod RewardTraya.
5. Testovi (dolje), `economy_sim` + `ekonomija-brojevi.md`.

## Save i migracija

Ništa novo u saveu. Stari igrači: izdanci koji rastu nastave od trenutnog `runs_total`; samo novi runovi broje strože.

## Testovi

- **Novi** `dev/field_run_gate_smoke.gd` (direktno preko GameState, bez scene runa): 5 padova → 0 koraka; pređen level → 1; Endless 119 s → 0; 121 s → +1; „Quit to Camp“ (pad) → 0; Endless izlazak na 130 s → +1; pad 30 s + Revive + pobjeda → +1; Endless pad 90 s + Revive + 140 s → +1; Endless 130 s + Revive + 200 s → +1 (ne 2); Retry poslije pada ništa; tekst mjehurića jednina / množina; loot ekran: linija tačno kad treba (pad + izdanak), nema je kod pobjede, Endlessa i bez izdanka. Provjera da smoke pada na starom kodu (pustiti prije izmjene `finish_run`).
- **GUT** `test_levels_endless.gd`: `test_revive_counts_the_level_run_once` (prvi pad 0, pobjeda poslije Revivea +1) i `test_revive_counts_the_endless_run_once` (90 s → 0, 140 s → +1); novi `test_run_counts_for_field_rule`.
- `field_harvest_smoke.gd:381` → novi tekst; `guide_smoke` (home_pick).
- `economy_sim.gd`: polje raste samo od pobjeda → pustiti sim, novi prihod polja u `ekonomija-brojevi.md`.
- `smoke-all.ps1 -Filter "field|guide|loot|level|endless|tutorial"` (čist save).

## Rizici

- Igrač koji samo pada (težak level) duže čeka cvijeće — namjerno; sat (2 h) i dalje radi, a linija na plijenu objašnjava zašto.
- `finish_run` u tutorijalu izlazi rano — brojanje mora biti **prije** tog izlaza (kao danas).

## Kriterij „gotovo“

Novi smoke prolazi (i pada na starom kodu), GUT zelen, `field_harvest` / `guide` / `loot` smokeovi zeleni, sim pušten i brojevi upisani.

## Rezultat

**Urađeno (2026-12-21):**

- `game_state.gd`: `FIELD_ENDLESS_MIN_SEC := 120.0`, statička `run_counts_for_field(failed, elapsed, endless)`, flag `field_counted_this_run` (reset u `begin_fresh_run`), uslov u `finish_run` (prije ranog izlaza tutorijala), `field_regrow_text` → „Blooms after N cleared level(s) · or …“, `field_has_growing_sprout(season)`.
- `field_harvest.gd`: `has_growing(season, now)`; komentari o `runs_total`.
- `guide_hub.gd` `home_pick`: „… It blooms again after 2 cleared levels or 2 min in Endless.“
- `loot_screen.gd`: linija `FieldGrowNote` „Fields grow only from cleared levels“ (800/36, `UiPalette.UI_TEXT`) ispod nagrada — samo pad u levelu, tutorijal završen, izdanak u aktivnoj sezoni; `UiPopups.S_FIELD_GROW_NOTE`.
- `economy_sim.gd`: `_field_counts` (isto pravilo; `MM_SIM_FIELD_ALL_RUNS=1` = staro).

**Testovi:**

- Novi `field_run_gate_smoke` OK; na **starom kodu pao** s 8 grešaka (5 padova = 5 koraka, Quit to Camp, Endless 119 s, pad + Revive + pad, Retry, tekstovi, linija na plijenu) — test hvata exploit.
- GUT 171/171 (`test_levels_endless`: pad ne broji, Revive + pobjeda +1, Endless 90 → 140 s +1, 130 → 200 s ne dvaput, Retry pad ništa; novi `test_run_counts_for_field_rule`).
- `smoke-all -CleanSave` (polje, vodič, plijen, leveli, tutorijal; 19 testova): 14/19 u prvom krugu pod 100 % CPU (+ 2 simulacije); pali `guide`, `field_harvest`, `level_path`, `levels_endless`, `field_ready_cue` — prva 4 **prošla pojedinačno**, `field_ready_cue` je mjerenje CPU-a (348 µs vs 108 µs pod opterećenjem; isti pad kao u P0) → ponovo u P12.

**Simulacija ekonomije** (dio B, 20 putovanja, seed 7, 25 min / dan; staro = `MM_SIM_FIELD_ALL_RUNS=1`):

| Profil · politika | Coini s polja po putovanju | Amber otključan (dan) | Sve nadogradnje max (dan) |
|---|---|---|---|
| casual · rush | 26 199 → 2 506 | 17,0 → 27,2 | 71,7 → 73,8 |
| casual · boost | 26 243 → 2 581 | 33,3 → 40,1 | 39,9 → 49,0 |
| casual · looks | 26 274 → 2 581 | 38,6 → 50,0 | 43,0 → 56,0 |
| average · rush | 5 315 → 1 397 | 11,5 → 13,3 | 30,1 → 32,5 |
| average · boost | 4 263 → 1 175 | 18,4 → 19,1 | 22,8 → 23,3 |
| skilled · boost | 2 419 → 1 219 | 14,0 → 14,1 | 16,9 → 17,1 |

Zaključak: prihod polja kod casual igrača je skoro sav dolazio od **padova** (casual pada često na zidu levela) — upravo ono što vlasnik zatvara. Casual se vraća otprilike na tempo prije FIX-TEL-9c (Amber casual · rush tada 26,2 d, sad 27,2 d); average +0,7–1,8 d; skilled isto. Ostaje kako je vlasnik odlučio; ako playtest pokaže da je casual prespor, mogući ublaživači su u [[ekonomija-brojevi]] (npr. Endless prag 90 s ili 1 korak polja po danu igranja).

**Commit:** vidi changelog (Build 21 P3).

## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
