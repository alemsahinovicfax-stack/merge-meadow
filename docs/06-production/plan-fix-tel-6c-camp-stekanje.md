---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, performanse, camp, hub]
povezano:
  - plan-fix-tel-6
ai_sažetak: "FIX-TEL-6c: štekanje u Campu prvih sekundi poslije runa — prvo bench (povratak iz runa na Camp + skrol 6 s, frejm po frejm s oznakom šta je radilo), pa ispravka: pozadinski posao huba ne smije u frejmove dok prst skrola; uzroci po mjerenju."
---

# 6c — štekanje Campa poslije runa

> Roditelj: [[plan-fix-tel-6|plan-fix-tel-6]]
> **Status: URAĐENO** (2026-12-08) — izvještaj [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]].

## Stanje (iz koda, prije mjerenja)

Poslije runa: Loot → `go_to_camp()` → hub se gradi ispočetka s Campom kao početnom stranicom. Onda u prvih nekoliko sekundi, dok igrač već skrola:

- ostale stranice (Shop, Journal, Home, Arena) stižu iz pozadinskog učitavanja i **instanciraju se na glavnoj niti, jedna po frejmu**;
- `FlowerAssets.prefetch_rosters()` — teksture cvijeća svih sezona (thread + upload na grafičku);
- `_prewarm_journal_soon()` — Journal;
- kad su sve stranice tu, **Settings se gradi skriven, dio po frejm**;
- Camp sam: nova sjemena iz runa promijene potpis grida → `_rebuild_seed_bag_grid` pravi sve čipove ispočetka; crteži čipova se prave kad se prvi put pojave pri skrolu.

`_poll_background_pages` čeka samo da **pager** stoji — ne zna da prst skrola listu u Campu.

## Korak 1 — mjerenje (prije ijedne izmjene)

`camp_return_bench.gd`: pravi tok kao poslije runa (sjeme u vreći kao poslije runa, `go_to_camp()` scena), od prvog frejma skrol liste u Campu 6 s (gore-dolje, prstom), vsync isključen. Po frejmu: vrijeme, i oznaka šta se u tom frejmu desilo (stranica instancirana, Settings dio, Journal, grid izgrađen, tekstura učitana). Izlaz: prosjek, p95, najgori, broj frejmova > 16,7 / 33 ms, i top 10 najgorih frejmova s oznakama.

## Korak 2 — ispravka (po mjerenju)

Plan po hipotezama, potvrditi ili odbaciti mjerenjem:

1. **„Ne smetaj dok prst radi"**: hub zna kad je u toku skrol / dodir na bilo kojoj stranici (globalni signal iz `DragScroll` i pagera). Pozadinske stranice, Settings i Journal se tada ne grade; nastavljaju kad prst pusti + 0,3 s mira.
2. **Teži posao u manje komade** ako jedna stranica (npr. Arena) i dalje pravi frejm > 33 ms i u mirovanju.
3. **Camp grid**: ako je rebuild skup — ažurirati postojeće čipove (broj) i dodati samo nove umjesto brisanja svih.
4. **Crteži čipova**: ako se prave pri prvom prikazu u skrolu — praviti ih unaprijed dok je ekran miran.

## Test

- Bench prije / poslije u izvještaju (ista mašina, isti scenarij).
- `camp_return_smoke`: dok je skrol u toku, nijedna pozadinska stranica se ne instancira; poslije puštanja sve stranice stignu u ≤ 3 s.

## Gotovo kad

- Na laptopu nema frejma > 33 ms za vrijeme skrola u prvih 6 s (ili je tačno objašnjeno koji ostaje i zašto).
- Vlasnik na telefonu potvrdi (lista u izvještaju).
