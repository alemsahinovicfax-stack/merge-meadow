---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, tutorijal, analiza, 10h]
povezano: [plan-build-21, analiza-tutorijala, P06-10i-bez-practice]
ai_sažetak: "P5 builda 21 (10h-a): pregled cijelog tutorijala iz koda (popis svih lekcija, stanja, testova) → izvještaj analiza-tutorijala s kritikom i prioritetnom listom T1–T16 (P6 / P12 / build 22)."
---

# P05 — 10h-a: analiza tutorijala

## Cilj

Vlasnik: „Želim u buildu još detaljni pregled, analizu, kritiku na tutorijal i prepravke … Tutorijal treba da se prilagodi novom prikazu kampa i novim opcijama.“ Ovaj korak samo **analizira** i pravi listu; popravke rade P6 (bez Campa) i P12 (s Campom).

## Stanje u kodu (2026-12-21)

Pregledano (samo čitanje): `economy/tutorial.gd`, tutorijalski dio `autoload/game_state.gd` (`finish_run`, `uses_run_level_config`, `obstacles_enabled_for_run`, `get_run_duration`), `run/run_controller.gd` (Practice konstante, scenarijski događaji, lekcije u runu `_guide_run_tick`), `ui/guide/guide.gd`, `guide_overlay.gd`, `guide_hub.gd` (18 lekcija), `ui/loot_screen.gd`, `ui/main_menu.gd` (StageHint, korpa, poklon), `camp/merge_arena_controller.gd` + `camp/arena_pest.gd` (Muncher), `camp/arena_cue.gd`, `monetization/ad_manager.gd` (pristanak), `autoload/analytics.gd` + `analytics/analytics_events.gd`, `ui/settings_screen.gd` (Reset tutorial) i svi testovi tutorijala / vodiča / Arene. Radni popis s linijama: scratch inventar sesije (sažet u izvještaju).

## Dizajn i odluke

1. Izvještaj na bosanskom, jednostavno: [[analiza-tutorijala]] (put igrača, kritika po dijelovima, Muncher bug s vremenskom linijom, usklađenost s buildom 21, mjere prije / cilj, lista popravki, testovi).
2. **Odluke agenta u listi** (vlasnik nije rekao, upisano s razlogom):
   - tutorijal se završi na **kraju prvog runa** (bilo kakav kraj) — isto kao danas poslije Practice 2, samo jedan run ranije;
   - **mirni početak** samo u prvom runu (prva prepreka ≥ 8 s, prva 3 reda bez parova) — Level 1 ostaje težak kao stari 5 za sve ostale;
   - **prva runda Arene 8 sjemenki** (dok nema prvog spoja) — prvi spoj za ~2 runa;
   - jedno ime lika: **Nibbs**;
   - Skip ostaje „samo ova lekcija“ (kartice su kratke);
   - događaji analitike za odustajanje → build 22 (uz izmjenu politike privatnosti), u buildu 21 samo prekretnica `level_1`.

## Koraci implementacije

1. Popis koda (lekcije, stanja, testovi, „Practice“ svuda).
2. Izvještaj + lista T1–T16.
3. T16 upisan u [[plan-build-22]] (Analitika v2).

## Save i migracija

Nema (samo dokumentacija). Migracija starih RUN1 / RUN2 saveova je u P6 (T1).

## Testovi

Nema koda u ovom koraku. Testovi za svaku popravku su u izvještaju § 8 i u P6 / P12.

## Rizici

- Neke odluke agenta (vrata 8, mirni početak) mijenjaju osjećaj igre; lako se vraćaju (konstante) ako vlasnik ne želi.

## Kriterij „gotovo“

Izvještaj pokriva sve tačke iz § 10h glavnog plana; lista popravki ima prioritet i korak (P6 / P12 / build 22).

## Rezultat

Urađeno 2026-12-21: [[analiza-tutorijala]] — 6 glavnih problema, 15 popravki za ovaj build (T1–T12 u P6, T13–T15 u P12), T16 u build 22. Commit: s P3/P4 dokumentima (vidi changelog).

## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
