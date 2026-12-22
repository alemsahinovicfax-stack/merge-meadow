---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, run, hud, animacija]
povezano: [plan-build-22a, P01-hud-smjerovi]
ai_sažetak: "Build 22 P8 (izmjena 14): Run HUD po smjeru D — naljepnice u headeru (level mint, coini zlatni, sjeme zelenkasto, pauza roza) i nova traka napretka: 9 kamenova, mali Pip cijelim tijelom u nošenom skinu skače s kamena na kamen (luk, squash/stretch, kamen propadne, prašina), diše između skokova, na vrhu se pred kraj otvori breskvast cvijet; Reduce motion = meki fade. Varijante b (staza, trčanje) i c (maslačak) samo kao slike. Čeka odobrenje vlasnika prije AAB-a."
---

# P8 — Run HUD: naljepnice + Pip skače po kamenovima

## Cilj

- Vlasnik je izabrao **smjer D** iz P1: naljepnice su odobrene, a header ostaje kao na slikama D.
- Traku napretka treba doraditi. Vlasnik: „Ne sviđa mi se portret.“ (okrugla glava Pipa na kamenčićima). Predložio je da Pip skače s kruga na krug, da trči ili potpun redizajn trake.
- Glavni smjer (preporuka roditeljske sesije, vlasnik je pitao za mišljenje): Pip **cijelim tijelom** u skinu koji nosi skače s kamena na kamen. Za poređenje idu još dvije varijante, samo kao slike.
- AAB tek kad vlasnik odobri izgled.

## Stanje u kodu (prije)

- Header: krem čipovi s rubom `#CBC2B6` (`UiRun.chip_style`).
- Traka: bijela cijev od 1400 px (`RunProgressRail`), punjenje i okrugla glava Pipa koja klizi od 1700 do 300 px, zastavica na vrhu.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | **Naljepnice:** level mint `#A8E6CF`, coini zlatni `#FFD56B`, sjeme `#CDEBC0`, pauza roza `#FFCCD5`. Rub 4 `#2D3436`, r 34, tvrda tamna sjena 6 px, bijeli sjaj pri vrhu. Mjesta i veličine čipova ostaju (`LEVEL_CHIP_RECT`, `COIN_CHIP_RECT`, `SEED_CHIP_RECT`, `PAUSE_RECT`). | Smjer D (vlasnik). Ista mjesta = isti dodir i isti testovi rasporeda; mijenja se samo izgled. Sjaj se crta u `draw` signalu čipa (ispod ikone i broja), jednom. |
| 2 | **9 kamenova** u lijevom pojasu (centri x 82 ± 10, y 1120 → 416, razmak 88). Kamen k = napredak k / 8. Pređeni su mint s rubom i sjajem, sljedeći je krem s mint rubom (cilj), ostali providni. Srednji i zadnji su veći. | Kratka putanja (~700 px umjesto 1400), isti jezik kao Level Path na Homeu. Kraj je fiksan i na visokim ekranima (ne do dna). |
| 3 | **Pip cijelim tijelom** (`PipAssets.get_texture()` = skin koji igrač nosi; Mochi se crta proceduralno), ~85 px, stopala na kamenu. Crta se jednom. | Vlasnik: bez portreta. Skin se vidi i u runu. |
| 4 | **Skok** (0,42 s, jedan `Tween` po skoku): čučanj (squash 1,12 / 0,86) → luk 60 px sa stretchom (0,92 / 1,12) → doskok (squash 1,14 / 0,84), kamen propadne 7 px i vrati se, 5 oblačića prašine se rašire i nestanu. Skače kad napredak pređe na sljedeći kamen (8 skokova po levelu, jedan svakih 7–15 s). Preskok više kamenova odjednom (Revive, test) = bez skoka. | Preporuka roditelja. Svaki trenutak skoka je čista funkcija `t` (`hop_pose`), pa se frejmovi za slike prave tačno. |
| 5 | **Između skokova Pip diše** (lagani squash, 1,7 s) i **trenutni kamen pulsira** (mint prsten, 1,4 s): oba su `canvas_item` shaderi s `TIME`. Traka nema `_process`. | Ne smije stajati mrtav. Stalna animacija ide u shader (`greske-katalog` #92, #96). |
| 6 | **Cilj = cvijet** na stabljici iznad zadnjeg kamena: pupoljak (zeleno + breskvasti vrh) se u zadnjih 17 % otvori u breskvast cvijet sa zlatnim centrom (0,45 s). Na 100 % Pip skoči na zadnji kamen, cvijet poskoči (1,18) i dobije mint prsten; odatle kreće prsten „Time!“. | Preporuka roditelja: cvijet umjesto gole zastavice, u breskvastoj „low“ boji kao sada. |
| 7 | **Reduce motion:** bez luka, squasha, prašine, disanja i pulsa. Pip nestane (0,12 s) i pojavi se na sljedećem kamenu (0,18 s); cvijet se otvori odmah. Prekidač iz pauze važi čim se run nastavi (`sync_motion`). | Pravilo igre (UiMotion). |
| 8 | Varijante **b (staza, trčanje)** i **c (maslačak)** su samo slike (`run_hud_rail_variants.gd`, van igre). | Za poređenje (roditelj). Ako vlasnik izabere b ili c, pravi se u kodu kao glavni smjer. |

## FPS (laptop, AMD iGPU, OpenGL, 1080×1920, bez vsynca, run pauziran)

`run_hud_d_capture.gd` sa `MM_PART=bench MM_OLD_RAIL=<kopija stare trake>`: A / O / B / C / D naizmjenično, 6 krugova; napredak raste svaki frejm kao u igri (level od 90 s). „O“ je stara traka (cijev + glava) iz builda 21, učitana iz kopije bez `class_name`.

| Slučaj | medijan | prosjek | naspram stare trake (O) |
|---|---|---|---|
| A — traka sakrivena | 2,69 ms | 2,82 ms | — |
| **O — stara traka (build 21)** | 3,33 ms | 3,53 ms | osnova |
| B — nova traka miruje (disanje + puls) | 3,56 ms | 3,73 ms | **+0,23 / +0,19 ms** |
| C — nova, skok svake sekunde (u igri: svakih 7–15 s) | 3,50 ms | 3,55 ms | +0,17 / +0,02 ms |
| D — nova + Reduce motion (fade) | 3,42 ms | 3,61 ms | +0,09 / +0,08 ms |

- Cilj iz plana (≤ sadašnji HUD + 0,3 ms) je ispunjen.
- I stara traka je koštala ~0,6 ms (`clip_children` na glavi je dodatni prolaz u GL Compat). Nova crta kamenove jednom, a radi samo shader i jedan tween po skoku.
- Prvo mjerenje bez stare trake (B − A +0,96 ms) poredilo je s praznim pojasom, pa nije bilo fer prema cilju.

## Testovi

- Novi `run_progress_stones_smoke`:
  - reset: Pip na kamenu 0, stanja kamenova, pupoljak zatvoren;
  - jedan kamen naprijed = jedan skok: luk iznad kamena, stretch, kamen propadne, prašina; poslije Pip stoji na kamenu, kamen se vratio, skala 1;
  - bez `_process` u traci; napredak unutar kamena ne skače; preskok više kamenova bez skoka;
  - 80 % pupoljak zatvoren, 86 % otvoren; `finish()` = prsten + Pip na zadnjem kamenu;
  - sve lijevo od staza (x < 170);
  - Reduce motion: shaderi stoje, Pip nikad iznad kamena, fade, cvijet odmah; `sync_motion`.
- `run_hud_v2_smoke` (traka: kamen po napretku, stopala, low, prsten, reset), `run_redesign_smoke`, `levels_endless_smoke`, `run_revive_resume_smoke`, `run_pause_sound_smoke` — 6/6.

## Slike (`P08-slike/`, lokalno)

- `sheet_glavni.png`: glavni smjer — početak, sredina, pred kraj, kraj, Endless; 16:9 i 20:9.
- `sheet_pokret.png`: skok u 5 frejmova, Reduce motion fade, varijanta b (trčanje), varijanta c (maslačak).
- `sheet_poredjenje.png`: glavni / b / c, sredina i pred kraj.

## Šta treba od vlasnika

- Odobrenje glavnog smjera ili izbor varijante b / c (ili izmjene). AAB tek poslije toga.

## Rezultat

- Kod glavnog smjera gotov 2026-12-22; čeka odobrenje.

## Povezano

- [[plan-build-22a]] · [[P01-hud-smjerovi]] · [[_index|← Produkcija]]
