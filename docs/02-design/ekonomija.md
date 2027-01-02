---
type: dizajn
status: aktivan
milestone: M6
tags: [dizajn, ekonomija]
povezano:
  - ekonomija-brojevi
  - core-loop
  - progresija
ai_sažetak: "Prvi nacrt (M6) s Orbs, Gems i IAP-om. Danas (2026-12-25): coini, sjemenke i cvijeće, bez gemova i bez kupovina pravim novcem u v1. Konkretne brojke → ekonomija-brojevi.md."
---

# Ekonomija

## Sažetak

~~Jedna soft valuta (**Orbs**) s tierovima kroz merge; IAP daje burst, ne paywall.~~

> *Ažurirano 2026-12-25:* Orbs i Gems nisu ušli u igru u ovom obliku. Danas igra ima **coine** (`wallet_coins`), **sjemenke** (`seed_bag`, skupljaju se u runu) i **cvijeće** (spoj sjemenki u Areni). Druge valute nema (dijamanti su dodani pa izbačeni 2026-10-09, nigdje se nisu trošili). Kupovine pravim novcem su u v1 isključene (`MonetizationConfig.IAP_ENABLED := false`), pa se sve kupuje coinima iz igre, npr. premium sezona 10 000 coina (`PREMIUM_SEASON_COINS`). Brojke i cijene: [[ekonomija-brojevi|ekonomija-brojevi]]. Tabele ispod su prvi nacrt iz M6.

## Valute / resursi

| Resurs | Tip | Source | Sink |
|--------|-----|--------|------|
| **Orbs T1** | soft | Lane run pickup | Merge → T2 |
| **Orbs T2** | soft | Merge 2×T1 | Merge → T3, upgrade bar |
| **Orbs T3** | soft | Merge 2×T2 | High-tier upgrade, ljubimac unlock |
| **Stars** (opcionalno) | meta | Daily, milestone runovi | Cosmetic unlock |
| ~~**Gems**~~ | ~~hard (IAP)~~ | ~~IAP starter, rijetki daily~~ | ~~Speed-up, boosteri~~ |

~~**v1 launch:** fokus na Orbs T1–T3; Gems minimalno (starter pack only).~~ *Ažurirano 2026-12-25:* v1 nema gemove ni drugu hard valutu.

## Ekonomski loop

```
Run (earn T1) → Kamp merge (T1→T2→T3) → Upgrade sink → Jači run → više T1
```

## Početne vrijednosti (draft — balans u spreadsheetu Faza 6)

| Parametar | Vrijednost |
|-----------|------------|
| Prosječan T1 po runu (rani leveli) | 15–25 |
| Fail loot | 50% T1 |
| Rewarded ×2 | 100% T1 |
| T1→T2 merge | 2:1 |
| T2→T3 merge | 2:1 |
| Magnet Lv.1 cost | 20 T2 |
| Daily chest | 10 T1 + 2 T2 |

## Balans principi

- **Inflacija:** endless mode ima blago smanjen drop rate; upgrade cost raste eksponencijalno blago
- **Grind:** D1 magnet Lv.2 dostupan u 2–3 sesije bez IAP
- **Pay-to-win:** IAP daje burst resursa, ne ekskluzivnu snagu; free igrač može sve unlockati grindom
- **Pillar 2:** nikad sink koji blokira run (nema “nemaš orbs = ne možeš igrati”)

## IAP ↔ ekonomija

> *Ažurirano 2026-12-25:* važi tek ako se kupovine pravim novcem vrate (v1 ih nema — BiH nije Google Play merchant zemlja). Remove Ads i Starter Pack se u v1 ne nude. Starter Pack u kodu danas daje 1000 coina, Pip Blossom i po 10 sjemenki prvih 5 vrsta (`STARTER_PACK_*`). Speed merge nije napravljen. Pravi katalog: `IAP_PRODUCTS` u `game/scripts/monetization/monetization_config.gd`.

| IAP | Efekt na ekonomiju |
|-----|-------------------|
| Starter pack | +30 T2, +1 booster — skraćuje grind 1 dan |
| Speed merge | Preskače čekanje u redu — cosmetic QoL |
| Remove ads | Ne mijenja ekonomiju |

## Daily caps

- Nema hard capa na runove (v1)
- Daily chest: 1× dnevno
- Rewarded revive: max 1 po runu

## Otvorena pitanja

- [x] ~~Spreadsheet simulacija D1/D7 orb flow~~ — *zatvoreno 2026-12-25:* zamijenjeno simulacijom `economy_sim.gd` i [[balans-ciklus-1-izvjestaj|balans-ciklus-1-izvjestaj]] (2026-10-21)
- [x] ~~Uvesti Gems u v1 ili samo post-launch?~~ — *zatvoreno 2026-12-25:* v1 bez gemova; dijamanti izbačeni 2026-10-09

## Povezano

- [[monetizacija|monetizacija]]
- [[progresija|progresija]]
- [[merge-arena-v1.1|merge-arena-v1.1]] (kanon; stari mehanike/merge-kamp arhiviran)
