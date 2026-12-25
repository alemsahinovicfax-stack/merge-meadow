---
status: draft
tags: [dizajn, monetizacija]
---

# Monetizacija

## Sažetak

**F2P hybrid** — rewarded video (primarno) + lagani IAP. Core loop uvijek besplatan (Pillar 2).

> **v1 (odluka 2026-10-26): samo reklame.** BiH nije Google Play merchant zemlja, pa je `MonetizationConfig.IAP_ENABLED = false`: teme, Sir Pip, Merge Hint i Loot Burst kupuju se coinima zarađenim u igri (isti grant kao IAP), Remove Ads i Starter Pack se ne nude, coini se ne prodaju. Cijene: [[ekonomija-brojevi#Coin cijene bez kupovina (v1, 2026-10-26)|ekonomija-brojevi]]; izvještaj [[../06-production/ads-only-coini-izvjestaj|ads-only-coini-izvjestaj]]. Tabela ispod važi kad se IAP vrati.

## Model

- [ ] Premium (jednokratna kupnja)
- [x] Free-to-play + IAP
- [x] Free-to-play + ads
- [x] Hibrid — **odabrano**
- [ ] N/A

## Revenue stack (launch)

> *Ažurirano 2026-12-25:* launch (2026-12-17) je izašao **samo s reklamama**. Rewarded (Double Loot, Revive) je uvijek opcionalan. Interstitial je u igri samo na Retry na loot ekranu: nikad u tutorijalu ni u sesiji u kojoj je tutorijal završen, najviše 1 na 3 Retry-ja, najmanje 3 min razmaka (`AdManager.InterstitialPacer`). IAP redovi ispod nisu P0 — kupovine pravim novcem su blokirane dok BiH nije merchant zemlja (J1 u [[../06-production/plan-build-22|plan-build-22]]).

| Sloj | Implementacija | Prioritet |
|------|----------------|-----------|
| Rewarded video | ×2 loot, revive (max 1/run) | P0 — greybox test |
| Interstitial | Samo loot ekran, opcionalno | ~~P1 — A/B post-launch~~ u igri (Retry, pacer) |
| IAP remove ads | €3.99 | ~~P0 launch~~ ne nudi se u v1 |
| IAP starter pack | €1.99 jednokratno | ~~P0 launch~~ ne nudi se u v1 |
| IAP boosters | €0.99–1.99 consumable | ~~P1 launch~~ v1: za coine (Merge Hint 1500, Loot Burst 1000) |

## Ad plasman (Fair F2P)

| Moment | Format | Dozvoljeno |
|--------|--------|------------|
| Kraj runa — ×2 loot | Rewarded | ✅ |
| Kraj runa — revive | Rewarded | ✅ max 1/run |
| Loot ekran — prije retry | Interstitial | ~~⚠️ opcionalno, A/B~~ ✅ uz ograničenje (1 na 3 Retry-ja, ≥ 3 min) |
| Usred lane runa | Bilo što | ❌ zabranjeno |
| Prije prvog mergea (tutorial) | Bilo što | ❌ (interstitial ni u cijeloj prvoj sesiji) |

## IAP katalog (v1)

> *Ažurirano 2026-12-25:* tabela je prvi nacrt. Pravi katalog je `IAP_PRODUCTS` u `game/scripts/monetization/monetization_config.gd` (9 SKU: `remove_ads`, `starter_pack`, `booster_merge_hint`, `booster_loot_burst`, 4 premium sezone, `pip_knight`). U v1 se ništa ne prodaje za pravi novac; `speed_merge_24h` nije napravljen.

| SKU | Cijena | Sadržaj |
|-----|--------|---------|
| `remove_ads` | €3.99 | Trajno ukloni interstitiale; rewarded ostaje opcionalan |
| `starter_pack` | €1.99 | Burst T2 orbs + 1 booster (jednokratno po accountu) |
| `booster_hint` | €0.99 | Consumable — kasnije ako treba |
| `speed_merge_24h` | €1.49 | Opcionalno v1.1 |

## Etika i player trust

- Bez loot boxeva i gacha
- Transparentne cijene u shopu
- Rewarded = uvijek opcionalan
- Remove ads za igrače koji ne žele interstitiale
- Bez dark patterns (lažni X, preteški dismiss)

## Segmentacija (očekivani mix)

| Segment | ~% | Prihod |
|---------|-----|--------|
| Samo ads | ~90% | ~~ARPDAU $0.03–0.15~~ |
| Casual payer | ~5% | €2–5 lifetime |
| Whales | ~1% | Ignorirati u v1 |

> *Ažurirano 2026-12-25:* ova podjela je zastarjela — v1 nema kupovina, pa su svi igrači „samo ads“. Novija procjena (ads-only, ARPDAU oko $0.01–0.03): [[../06-production/troskovi-launcha|troskovi-launcha]] (§ Projekcija) i [[../01-vision/trziste-analiza-2026-12|trziste-analiza-2026-12]].

## Integracija (Godot)

- **Android:** AdMob plugin + Google Play Billing — *ažurirano 2026-12-25:* Billing plugin je za v1 isključen (`project.godot`), AAB nema dozvolu BILLING
- **iOS:** AdMob + StoreKit (build preko Mac/CI) — *ažurirano 2026-12-25:* iOS je Faza 4 (kasnije), nije u launchu
- Test ad uniti tijekom greyboxa

## Vertical slice vs launch

| Feature | M7 slice | Launch |
|---------|----------|--------|
| Rewarded test ads | ✅ | ✅ |
| IAP remove ads | Stub/test | ~~Production~~ ne nudi se u v1 |
| Interstitial | OUT slice | ~~Opcionalno~~ ✅ samo na Retry |
| Starter pack | OUT slice | ~~✅~~ ne nudi se u v1 |

## Otvorena pitanja

- [ ] Točan EUR pricing po regiji (store auto) — *2026-12-25:* čeka povratak IAP-a (J1, merchant)
- [x] Ad frequency cap — odluka 2026-10-23 (blago): interstitial nikad u tutorijalu ni u sesiji u kojoj je tutorijal završen, najviše 1 na 3 Retry-ja, min 3 min razmaka; Remove Ads gasi (`AdManager.InterstitialPacer`, [[../05-technical/godot/admob-setup|admob-setup]])

## Povezano

- [[ekonomija|ekonomija]]
- [[spec-vertical-slice|spec-vertical-slice]] (screen flow; stari [[../04-experience/_archive/ui-ux|ui-ux]] arhiviran)
- [[../06-production/scope-i-granice|scope-i-granice]]
