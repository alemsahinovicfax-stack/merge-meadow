---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, tutorijal, camp, pregled, push]
povezano: [plan-build-21, analiza-tutorijala, P05-10h-tutorijal-analiza, P11-10g-dorade, P10-10b-camp]
ai_sažetak: "Build 21 P12 (10h-b): ostatak popravki tutorijala iz P5 (T14 i T15 urađeni u P11; T13 lekcije novog Campa čeka P10 / CD zip) + završni pregled builda bez novog Campa: GUT, cijeli smoke-all, testovi iz exportovanog paketa, screen-matrix 6 omjera, FPS bench; push (objavljuje i politiku privatnosti)."
---

# P12 — tutorijal uz Camp + završni pregled (10h-b)

## Cilj

- Vlasnik: „Tutorijal treba da se prilagodi novom prikazu kampa i novim opcijama.“
- Plan: ostatak popravki iz P5 (T13–T15) i završni pregled builda prije P13 (version code 21, AAB).

## Stanje

| # | Popravka ([[analiza-tutorijala]] § 8) | Stanje |
|---|---|---|
| T13 | Lekcije Campa iznova za sekcije Recommended / Not recommended to sell, crvenu tačku i Sell all extra | ✅ urađeno u P10 (2026-12-22, bez CD zipa): `camp_sell` + novi tekst `camp_seeds` — [[P10-10b-camp]] |
| T14 | Korak „Arena“ u `camp_seeds` samo kad su vrata otvorena | ✅ urađeno uz P11 (`guide_hub.gd`; `guide_smoke` broji 4 ili 5 koraka) |
| T15 | Kratka lekcija u Ormaru za Mochija | ✅ urađeno uz P11 (`wardrobe_mochi`, test u `companion_picker_smoke`) |

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | **Odluka agenta:** P12 se zatvara bez T13. T13 ide u P10: novi Camp i njegove lekcije se rade i testiraju zajedno, po CD paketu. | Lekcija opisuje izgled koji još ne postoji. Pisati je sad znači pisati je dvaput. |
| 2 | Završni pregled ide **sad, na kodu bez novog Campa**. Kad stigne P10, ponavlja se samo dio koji Camp dira (Camp / guide / tutorial smokeovi, screen-matrix Campa, FPS Campa). | Sve ostalo je gotovo i treba ga provjeriti prije P13. |
| 3 | Push poslije pregleda, prema poruci roditeljske sesije: „ako P12 završi prije zipa, pushaj (politika privatnosti tada ide uživo)“. | Politika s imenom, državom i PG rečenicom (P7) mora biti uživo prije novog builda. |

## Koraci

1. GUT (čist save).
2. Cijeli `smoke-all.ps1 -CleanSave`. Poznati nestabilni testovi pod opterećenjem se ponove sami.
3. Testovi iz exportovanog paketa: `phone-like-run.ps1 -Smoke <ime>` za `svg_source_smoke` i još nekoliko.
4. `screen-matrix.ps1` (6 omjera, kratki prozori) i `wardrobe_capture.gd` (pilule Pip / Mochi). Slike se pregledaju.
5. FPS bench (`perf_suite_bench`) prema zadnjem zapisu.
6. Docs: changelog, plan (P12 ✅ uz „T13 čeka P10“), CHECKPOINT `sljedeci_korak`.
7. Commit, pa `git push origin master`.

## Save i migracija

Nema promjena.

## Testovi

Pregled iz § Koraci; rezultat u § Rezultat.

## Rizici

- Mašina je opterećena, pa testovi s mjerenjem vremena znaju pasti. Takav test se ponovi sam; tek ako padne i sam, to je pravi pad.
- `screen-matrix` kopira vlasnikov save u privremeni folder (samo čita).

## Kriterij „gotovo“

- GUT i smoke-all zeleni (pad pod opterećenjem prolazi kad se test pokrene sam).
- Testovi iz paketa OK.
- Slike pregledane.
- Push urađen.

## Rezultat

**Pregled 2026-12-22 (kod do P11 + ispravka ispod):**

| Provjera | Rezultat |
|---|---|
| GUT (čist save) | **184 / 184** |
| Cijeli `smoke-all -CleanSave` (126 testova, 3 radnika) | **125 / 126**; jedini pad `level_path_smoke` („hop should start from stone 7“, poznato nestabilan pod opterećenjem) **prolazi sam** |
| Testovi iz exportovanog paketa (`phone-like-run -Smoke`, kopija vlasnikovog savea) | `svg_source`, `touch_scroll`, `shop_open`, `companion_picker`, `field_pip_tap`, `run_revive_resume`: **6 / 6 OK** |
| `screen-matrix` (6 omjera, 66 slika, novi snimak `wardrobe`) | pregledano: Ormar, polje, run, Settings (red Rate), Level Path. **Nađen bug:** „Mochi“ je izlazio iz pilule (fiksna širina 196). **Ispravljeno:** širina po dužem imenu (`RunnerPill.width_for`), obje iste; nova provjera u `companion_picker_smoke`. Snimak 20:9 i 4:3 poslije ispravke OK |
| FPS (`perf_suite_bench`, `MM_ROOT=1 MM_VSYNC=1`, svih 35 scenarija) | svaki scenarij ~50 ms po frejmu, i plijen (24 draw, CPU 0,6 ms). Frejm drži nešto izvan igre (prozor u pozadini / opterećena mašina), pa se FPS iz ovog prolaza ne može čitati. CPU i GPU rendera su 1–6 ms; draw: run 52, Ormar 235, Arena 109–141 |
| A/B bez vsynca, stari (prije P11) / novi kod, 2 kruga naizmjenično | `arena_drag_hold` 3,67 / 3,90 → 4,42 / 3,76 ms; `arena_merges` 5,52 / 5,82 → 5,97 / 5,73; `home_wardrobe` 8,18 / 8,97 → 9,15 / 8,40 ms (draw 222–224 → 232–237: pilule). U okviru šuma. P8 berba ima svoj A/B u [[P08-10e-berba]] |

**Tutorijal:**
- T14 i T15: urađeni uz P11.
- **T13 čeka P10** (lekcije novog Campa uz CD paket).

**Push:** 2026-12-22 `8bc4375..8f7847c` (P2–P12). Politika privatnosti je uživo, provjereno na stranici (alemsahinovicfax-stack.github.io/merge-meadow): ime, „Bosnia and Herzegovina“.

## Povezano

- [[plan-build-21]] · [[analiza-tutorijala]] · [[P05-10h-tutorijal-analiza]] · [[P11-10g-dorade]] · [[_index|← Produkcija]]
