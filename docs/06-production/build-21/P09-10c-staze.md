---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, run, staze, dodir]
povezano: [plan-build-21, plan-fix-tel-10, plan-fix-tel-9b-staze, input-touch]
ai_sažetak: "Build 21 P9: druga staza u istom smjeru uz malo povlačenja — CHAIN_PX 200 → 70 px, put tokom skoka se broji, korak čeka slijetanje i okida i kad prst stoji; prst dignut prije slijetanja = jedna staza."
---

# P9 — druga staza uz malo povlačenja (10c)

> Roditelj: [[plan-build-21]] · izvor: [[plan-fix-tel-10#10c — run: druga staza uz malo povlačenja|plan-fix-tel-10 § 10c]] · prethodnik: [[plan-fix-tel-9b-staze]]

## Cilj

Vlasnik: povlačenje lijevo-desno je odlično za brze promjene, ali za **dvije staze u istom smjeru** (lijeva → desna) prst mora skoro do ruba ekrana. Okret nazad traži malo, a nastavak u istom smjeru mnogo — **izjednačiti**. I dalje staza po stazu (ne skok preko dvije).

## Stanje u kodu (2026-12-21, `run/player.gd`, FIX-TEL-9b)

- Prvi potez 50 px (`SWIPE_THRESHOLD`), okret 50 px od najdalje tačke — odmah i usred skoka.
- Nastavak u istom smjeru: **200 px** (`CHAIN_PX`) i tek kad Pip sleti (`_landing()`, tween 0,12 s); sve što prst pređe tokom skoka se baca (sidro ide s prstom).
- Lijeva → desna u jednom potezu: 50 + (bačeno tokom skoka) + 200 ≈ 370–610 px (staze su 270 px razmaka, ekran 1080).

## Dizajn i odluke

1. `CHAIN_PX` 200 → **70 px** (≈ 4,7 mm). **Odluka agenta:** 70 — sredina raspona 60–90 iz plana; bench (ispod) pokazuje da brzi flickovi i dalje daju jednu stazu, a vlasnik probava na telefonu u internom testu (ako bude previše osjetljivo → 90 je jedna konstanta).
2. **Put tokom skoka se broji:** sidro ostaje na tački poteza.
3. **Staza po stazu:** prst je prešao 70 px dok Pip skače → korak **na čekanju** (`SwipeStroke.pending`), okida u trenutku slijetanja — na kraju tweena (`finished`), rezerva u `_physics_process` — i kad prst stoji.
4. **Prst dignut prije slijetanja** briše korak na čekanju → brz flick (kraći od ~0,12 s poslije praga) = jedna staza.
5. Okret (50 px nazad od najdalje tačke) ostaje; usred čekanja briše korak na čekanju.
6. Pri slijetanju se uslov provjeri ponovo na zadnjoj tački prsta (≥ 70 px, pretežno vodoravno) — prst koji se vratio malo nazad ili otišao vertikalno ne okida.

## Koraci implementacije

1. `player.gd`: `CHAIN_PX`, `SwipeStroke.last` / `pending`, `_chain_reached`, `_fire_pending` (tween `finished` + `_physics_process`), `_stroke_step` briše čekanje.
2. `run_lane_swipe_smoke`: uslov za `CHAIN_PX` (između praga i 2 × praga) + sekcija 11 (10c).
3. `run_lane_swipe_bench`: 4 nove geste; A/B sa `--old=` (player.gd iz HEAD-a prije izmjene).
4. Docs: `input-touch.md`, veza u `plan-fix-tel-9b-staze.md`.

## Save i migracija

Ništa.

## Testovi

- `run_lane_swipe_smoke` sekcija 11: (a) 50 + 70 + 15 px brzo pa prst stoji → `[1, 2]`, drugi korak 100–270 ms poslije prvog (pri slijetanju, ne prije); (b) isto, prst dignut prije slijetanja → `[1]`; (c) okret usred čekanja → `[1, 0]` i ništa više; (d) dva prsta → `[1, 2, 1]`; (e) sporo lijeva → desna preko ~135 px → `[1, 2]`.
- Postojeće sekcije 1–10 ostaju zelene, posebno **brz flick 460 px = jedna staza** (zaštita od preskakanja).
- `run_redesign_smoke` (`SWIPE_THRESHOLD == 50`, `LANE_TWEEN_DURATION == 0.12`), `guide_smoke`, `fix_tel6_smoke`.
- Telefon (interni test): brzi kratki potezi ne smiju slučajno dati dvije staze; lijeva ↔ desna jednim kratkim povlačenjem.

## Rizici

- Spor „jedan“ potez od ~1,5–2 cm s prstom koji ostane dolje sada daje dvije staze (to je i cilj — ali vlasnik mora probati). Jedna konstanta za podešavanje.

## Kriterij „gotovo“

- Bench: lijeva → desna ≈ 120–140 px povlačenja; flick 1 / 1,5 / 2 / 2,5 / 3 cm koji se digne prije slijetanja = jedna staza.
- Testovi iz § Testovi prolaze.

## Rezultat

**Urađeno (2026-12-22)** — `run/player.gd`: `CHAIN_PX` 70, `SwipeStroke.last` / `pending`, `_chain_reached`, `_fire_pending` (kraj tweena + `_physics_process`), `_stroke_step_forward`.

- **Dodatna odluka (nađena testom):** poslije poteza naprijed sidro ide na tačku gdje je prst **prešao prag** (sidro + 50 / + 70 px), ne na uzorak prsta. Brz prst daje rijetke uzorke (40+ px po frejmu), pa bi prvi potez okinuo na npr. 90 px i druga staza bi tražila 90 + 70. Ovako je lijeva → desna uvijek ≈ 120 px, bez obzira na brzinu. Okret ostaje mjeren od najdalje tačke, a sidro okreta je uzorak, kao prije.

**Bench** `run_lane_swipe_bench` (A/B, `--old=` = `player.gd` iz HEAD-a prije P9; staze i trenutak poteza od pritiska):

| Gesta | Prije | Poslije |
|-------|-------|---------|
| spor potez 1 cm sa staze 0 (150 px / 300 ms) | [1] | **[1, 2]** (117, 250 ms) |
| spor potez 1,2 cm (180 px / 300 ms) | [1] | **[1, 2]** (117, 250) |
| povuci 130 px pa drži 150 ms | [1] | **[1, 2]** (67, 200) |
| spor potez 2 cm (300 px / 350 ms) | [1] | **[1, 2]** (100, 233) |
| spor potez 3 cm (460 px / 400 ms) | [1, 2] (83, **350**) | [1, 2] (83, **217**) |
| dug potez 0 → 2 (600 px / 350 ms) | [1, 2] (67, **283**) | [1, 2] (67, **200**) |
| flick 1,5 / 2 / 2,5 cm sa staze 0 (110–160 ms, prst gore prije slijetanja) | [1] | **[1]** |
| flick 3 cm sa staze 0 (460 px / **180 ms**, prst još dolje kad Pip sleti na 170 ms) | [1] | **[1, 2]** ← promjena, vidi Otvoreno |
| kratki / dugi flick sa sredine, swipe pa drži, dva flicka, desno-lijevo, cik-cak | isto | isto |

- Druga staza sa ivice: **~120–150 px povlačenja** (bilo 370–610), i stiže 70–130 ms ranije.
- Prvi potez i okret: nepromijenjeni (isti ms).

**Testovi:** `run_lane_swipe_smoke` OK (sekcije 1–10 nepromijenjene, uključujući brz flick 460 px = jedna staza; nova sekcija 11: drugi korak **108 ms** poslije prvog, tj. pri slijetanju — tween je 120 ms; prst dignut prije slijetanja = jedna staza; okret usred čekanja; dva prsta; sporo lijeva → desna). Uslov za `CHAIN_PX` u smokeu: između praga i 2 × praga. Ostali (smoke-all, filter run / guide / fix_tel6 / levels_endless / loot / tutorial / touch_scroll): **23 / 23 OK**; GUT **184 / 184**.

**Otvoreno (telefon, interni test):** brz flick od ~3 cm koji traje duže od ~170 ms sada daje **dvije** staze (prst je još dolje kad Pip sleti). To je po dizajnu („prst ostane i nastavi = dvije“), ali vlasnik treba probati da li se dešava slučajno. Ako smeta: korak na čekanju može tražiti da prst još ide (brzina > 0) u trenutku slijetanja, ili `CHAIN_PX` 90. Obje su male izmjene.

## Povezano — [[plan-build-21]] · [[plan-fix-tel-10]] · [[plan-fix-tel-9b-staze]] · [[input-touch]] · [[_index|← Produkcija]]
