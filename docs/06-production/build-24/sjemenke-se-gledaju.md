---
type: produkcija
status: draft
milestone: M8
tags: [build-24, arena, feel, animacija, performanse]
povezano: [dizajn-sljedeci-talas, arena, boost-auto-merge, scope-i-granice, CHECKPOINT]
ai_sažetak: "Build 24 · #20 Iste sjemenke se „pogledaju“ (C7): dok igrač drži sjemenku, do 8 najbližih iste vrste i tiera nagne CRTEŽ do ±6° prema njoj za 0,2 s, na puštanje se vrate; par Auto Mergea, sjemenka koju Nibbs jede i sjemenka u letu iz vreće ne; Reduce motion isključuje. WIP: GUT i smoke prolaze, ali FPS uslov (200 sjemenki, ≤ +0,3 ms) NIJE potvrđen — na zauzetoj mašini Δ +0,59 ms (prvi pokušaj +1,83 ms), šum ~1 ms; ne ide u master dok mjerenje na mirnoj mašini ne prođe (§ 5, wip/b24-arena)."
---

# Build 24 · Iste sjemenke se „pogledaju“ (C7)

> Pod-plan za stavku **#20** iz [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 12.10.
> Vlasnik je rad tražio 2026-12-25 (glavna sesija „Plan popravki bagova igre“). Grana `claude/b24-arena-c9892b`; u master spaja glavna sesija kad vlasnik kaže.
> ⚠️ **WIP (2026-12-25):** sačuvano za kasnije, FPS uslov nije potvrđen — stanje i koraci u [[06-production/wip/b24-arena|wip/b24-arena]].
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
- `ArenaSeedChip.set_lean / get_lean`: rotira **samo crtež** (`_art`, pivot u centru). Čvor sjemenke se ne okreće — dodir, magnet, razmicanje, Auto Merge, wobble i pop vide isto što i prije.
- `MergeArenaController`: `_seed_lean` se pravi u `_ready`, `begin` u `_on_chip_drag_started` (s `enabled = UiMotion.fx()`), `tick` u `_process` samo dok ima posla, `end` u `_on_chip_released`, `reset` u `_clear_field_chips`. `get_seed_lean()` za smoke i bench.

## 3. Auto Merge i držanje (zahtjev glavne sesije)

- Let Auto Mergea pomjera čvor, a nagib samo crtež sjemenki koje NISU u letu — let i spoj se ne mijenjaju (smoke korak 5: par leti, igrač uhvati treću djetelinu, par sleti i spoji se).
- Sjemenka u ruci ostaje pod prstom u pozi vučenja (−3° na čvoru, crtež uspravan).

## 4. Testovi

- GUT `test/unit/test_arena_seed_lean.gd` (6): ugao i konstante; tačno 8 najbližih iste vrste i tiera, druga vrsta i tier ne; nagib samo na crtežu (pivot, čvor i pozicija isti); puštanje vrati sve; par Auto Mergea / Nibbs / let iz vreće ne, izbor Auto Mergea usred nagiba → odmah uspravno; Reduce motion i prst koji se pomjeri.
- Smoke `scripts/dev/arena_seed_lean_smoke.gd` — **pravi** `InputEventScreenTouch` / `ScreenDrag` kroz viewport: 8 najbližih u mreži 4×4, prst u drugi ugao (novi skup, svi prema prstu), puštanje, Reduce motion, Auto Merge let dok se drži treća djetelina.
- Slike: `scripts/dev/arena_seed_lean_capture.gd` → `docs/06-production/build-24/arena-slike/c7_*` (ne commitaju se).
- Rezultat (2026-12-25, konačan kod): GUT **308 / 308**, `arena_seed_lean_smoke` **OK**, slike OK (`c7_2` i `c7_3`: naginje se 8). `text_clip_audit_smoke` za C7 ne treba (nema teksta) i nije pokrenut.

## 5. FPS uslov (§ 12.10: A/B s 200 sjemenki ≤ +0,3 ms medijan)

`scripts/dev/arena_seed_lean_bench.gd`, renderer opengl3 (AMD Radeon, prozor van ekrana 360 × 640), sjemenka držana i prst kruži; nagib uključen / isključen (`_seed_lean = null`) naizmjenično po rundi. Brojka = prosjek medijana frejma po rundama. Mašina je bila zauzeta (3–5 drugih Godot procesa), pa je šum veći od uslova.

| Verzija izbora 8 najbližih | 200 sjemenki: on / off | Δ | 30 sjemenki Δ | Draw calls |
|---|---|---|---|---|
| v1 `sort_custom` s lambdom svih 199 svakih 0,15 s | samo headless (bez renderera, neupotrebljivo za FPS); CPU `tick` prosjek 3040 µs | — | — | — |
| v2 jedan prolaz kroz polje svakih 0,15 s (prvi A/B, 6 rundi) | 23,13 / 21,30 ms | **+1,83 ms** | +0,48 ms | 849 / 849 |
| v3 kandidati izdvojeni pri hvatanju, novi izbor tek kad se prst pomjeri ≥ 12 px, crteži na cilju se ne diraju (6 rundi) | 22,55 / 21,97 ms | **+0,59 ms** | +0,36 ms (5 rundi) | 849 / 849 |

- v3 po rundama (on − off): +2,24 · −0,13 · +0,43 · +0,07 · +1,37 · −0,47 ms → medijan **+0,25 ms**. Runde gdje je „on“ išao prvi: prosjek +1,35; gdje je „off“ išao prvi: −0,18 → ko ide prvi plaća ~0,8 ms (zagrijavanje / druga opterećenja). Šum je veći od uslova od +0,3 ms.
- v2 CPU samo `ArenaSeedLean.tick` (200 istih): medijan 91 µs, p90 705 µs po frejmu; frejmovi s izborom: medijan 1179 µs, p90 3188 µs. Za v3 CPU dio nije ispisan (bench je izašao s kodom −1 poslije 6. runde s 200, bez poruke o grešci).
- **Zaključak:** uslov **nije potvrđen**. Draw calls se ne mijenjaju; trošak je CPU. Prije spajanja u master: bench sam na mašini (bez drugih Godot procesa), `MM_ROUNDS=10`, i CPU red za v3 — vidi [[06-production/wip/b24-arena|wip/b24-arena]]. Ako i tada bude > +0,3 ms, stavka se zatvara bez ulaska (§ 12.10).

## 6. Odluke

- Nagib je rotacija crteža, ne čvora (dodir i fizika polja ostaju isti; ništa ne mora znati za nagib).
- Ugao zavisi od vodoravnog razmaka (puni na 60 px), pa sjemenke tačno ispod ili iznad ruke ne „vrte glavom“ lijevo-desno dok prst ide gore-dolje.
- Skup 8 najbližih se bira svakih 0,15 s, ne svaki frejm — razlika se ne vidi (nagib traje 0,2 s), a izbor od 199 sjemenki ne ide u svaki frejm.
- `sort_custom` s lambdom zamijenjen jednim prolazom (umetanje u listu od 8), kandidati se izdvajaju jednom pri hvatanju, a izbor se ponavlja tek kad se prst pomjeri ≥ 12 px — zbog FPS uslova (§ 5).
