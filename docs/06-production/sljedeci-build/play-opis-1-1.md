---
type: produkcija
status: aktivan
milestone: M8
tags: [sljedeci-build, store, play, opis, aso]
povezano: [upload-sljedeci-build, featuring-prijava, store-listing-en, play-uploads]
ai_sažetak: "Ispravljen puni opis na Google Playu, spreman za copy-paste (vlasnik ga sam unosi). Verzija A odmah: samo Muncher → Nibbs (1 241 znak; igra ga zove Nibbs od 15. 10. 2026, i u živom buildu 20). Verzija B na dan objave 1.1: izmjene iz featuring-prijava § 3 plus tap (sada po defaultu), 1 476 znakova. Provjereno u kodu integracije d370cae."
---

# Opis na Google Playu — ispravka (Nibbs) i verzija za 1.1

> Za vlasnika. Pripremljeno **2027-01-01**. **Ništa nije uneseno na Play.** Tekst lijepiš sam: Play Console → Rast → Prisutnost u trgovini → **Main store listing** → *Full description*. Naslov i kratki opis ostaju. Plan izdanja: [[upload-sljedeci-build]] · Featuring: [[featuring-prijava]] § 3 · [[06-production/_index|← Produkcija]]

## Zašto

- Opis na Playu kaže *„keep an eye on the hungry **Muncher**"*, a igra ga zove **Nibbs** (banner „Nibbs is awake!", `arena_pest.gd`). Našla je Featuring sesija.
- Ime Nibbs je u igri od 15. 10. 2026, pa važi i za živi build 20. Zato verzija A smije odmah, ne čeka 1.1.
- Brojevi znakova su izbrojani istim načinom kao ranije (živi opis: 1 247 / 4 000).

## A. Odmah (samo Nibbs) — 1 241 / 4 000

Mijenja se samo jedna rečenica u 🌱 MERGE. Ostalo je isto kao danas na Playu:

```
Merge Meadow is a cozy merge game with a twist: short bunny runs bring you the seeds, and merging turns them into glowing crystal flowers for your garden.

🏃 RUN
Swipe across three lanes with Pip the bunny, grab coins and seeds, and dodge logs and hay. Each level is a short, relaxing run that fits a coffee break.

🌱 MERGE
Pour your seed bag into the Arena and drag two of a kind together. Two seeds make a flower, and two flowers make a glowing crystal flower. Chain merges for combos, and keep an eye on hungry Nibbs.

🌸 BLOOM
Every crystal flower blooms in your home garden. Harvest your meadow, open chests along the level path, collect the daily chest and unlock the next season.

✨ LOTS TO EXPLORE
• 7 meadows, from Country Bloom to Starfall Glade, each its own little world
• 175 levels with rewards along the way
• An endless runner mode in every season: beat your best
• A Bloom Album to fill and new looks for Pip

💛 FAIR AND RELAXED
• No energy, no timers: play as long as you like
• No purchases: meadows, looks and boosters are all earned with coins from playing
• Ads are optional (double loot or a second chance), plus an occasional short break ad that never interrupts a run
• No account needed

Run today, bloom tomorrow. 🌼
```

## B. Na dan objave 1.1 — 1 476 / 4 000

Lijepi **na dan objave** (D), ne ranije, jer Ember Fen, Daily Goals i ostalo tada moraju biti u igri ([[upload-sljedeci-build]] § 9). Sadrži i ispravku iz A.

```
Merge Meadow is a cozy merge game with a twist: short bunny runs bring you the seeds, and merging turns them into glowing crystal flowers for your garden.

🏃 RUN
Swipe or tap across three lanes with Pip the bunny, grab coins and seeds, and dodge logs and hay. Each level is a short, relaxing run that fits a coffee break.

🌱 MERGE
Pour your seed bag into the Arena and drag two of a kind together. Two seeds make a flower, and two flowers make a glowing crystal flower. Chain merges for combos, and keep an eye on hungry Nibbs.

🌸 BLOOM
Every crystal flower blooms in your home garden. Harvest your meadow, open chests along the level path, collect your daily gift and unlock the next season.

✨ LOTS TO EXPLORE
• 8 meadows, from Country Bloom to Ember Fen, each its own little world
• 25 levels in every meadow, with rewards along the way
• An Endless mode in every meadow: beat your best, then try a Brisk start
• Three small Daily Goals and a daily gift that grows all week
• A trophy wreath for every meadow you grow in full
• A Bloom Album to fill and new looks for Pip

💛 FAIR AND RELAXED
• No energy, no timers: play as long as you like
• No purchases: meadows, looks and boosters are all earned with coins from playing
• Ads are optional (double loot or a second chance), plus an occasional short break ad that never interrupts a run
• No account needed
• Play your way: swipe or tap to move, a left-handed mode and a Reduce motion option

Run today, bloom tomorrow. 🌼
```

| Gdje | Danas | Novo | Provjereno u kodu `d370cae` |
|---|---|---|---|
| 🏃 RUN | `Swipe across three lanes…` | `Swipe or tap across three lanes…` | tap lijevo/desno je sada po defaultu (`tap_to_move: bool = true`) |
| 🌱 MERGE | `…keep an eye on the hungry Muncher.` | `…keep an eye on hungry Nibbs.` | `arena_pest.gd`: „Nibbs is awake!"; jede sjemenke T1/T2 |
| 🌸 BLOOM | `…collect the daily chest…` | `…collect your daily gift…` | poklon raste 7 dana (`daily_gift.gd`) |
| LOTS TO EXPLORE | `• 7 meadows, from Country Bloom to Starfall Glade…` | `• 8 meadows, from Country Bloom to Ember Fen…` | Ember Fen otvoren (`LOCK_UNRELEASED_SEASONS := false`) |
| LOTS TO EXPLORE | `• 175 levels with rewards along the way` | `• 25 levels in every meadow, with rewards along the way` | 25 levela po sezoni; broj ne zastari s novom sezonom |
| LOTS TO EXPLORE | `• An endless runner mode in every season: beat your best` | `• An Endless mode in every meadow: beat your best, then try a Brisk start` | Calm / Brisk (#18) |
| LOTS TO EXPLORE | (nema) | `• Three small Daily Goals and a daily gift that grows all week` | `daily_goals.gd` `SLOTS := 3` |
| LOTS TO EXPLORE | (nema) | `• A trophy wreath for every meadow you grow in full` | `meadow_trophy.gd` |
| 💛 FAIR AND RELAXED | (nema) | `• Play your way: swipe or tap to move, a left-handed mode and a Reduce motion option` | Settings → Gameplay: Tap to move, Left-handed, Reduce motion |

- **Jedina razlika prema [[featuring-prijava]] § 3:** red 🏃 RUN kaže i *„or tap"*. Featuring paket tap nije spominjao jer tada nije bio po defaultu. Sada jeste (integracija `6919e85`), pa je i taj red tačan.
- **Ne dodavati:** „Plays offline" (nije provjereno na telefonu), „gentler levels" (Second wind je pomoć u pozadini), Mochi (izbačen).

## Poslije unosa

Javi agentu „opis A unesen" ili „opis B unesen" i datum. Agent tada prepiše isti tekst u `play-listing-paste.txt` i `store-listing-en.md`, da fajlovi pokazuju ono što je stvarno na Playu.

**Njemački nacrt** ([[06-production/build-23/store-listing-de|store-listing-de]], K5) isto kaže *„behalte den hungrigen Muncher im Auge"*. Prije objave njemačkog listinga treba „Muncher" zamijeniti s „Nibbs".

## Povezano

- [[upload-sljedeci-build]] § 9 (store listing) · [[featuring-prijava]] § 3 · [[store-listing-en]] · [[play-uploads]]
