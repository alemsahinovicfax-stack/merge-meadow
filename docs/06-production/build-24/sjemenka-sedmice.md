---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-24, ekonomija, sjemenka-sedmice, home, journal, arena]
povezano: [dizajn-sljedeci-talas, scope-i-granice, design-pillars, CHECKPOINT]
ai_sažetak: "Build 24 · #4 Sjemenka sedmice (E3): po sezoni jedna ★2/★3 vrsta (ISO sedmica) pada ×1,5 u runu (×1,8 s korpom, grm isto); prvi T3 te vrste u Areni → +150 C jednom sedmično ukupno; naljepnica „This week“ na Homeu, bedževi u Journalu i korpi, odsjaj u runu; bez odbrojavanja."
---

# Build 24 · Sjemenka sedmice (E3)

> Pod-plan za korak **P5 / #4** iz [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 8.4 (brojke § 11.5–11.6).
> Vlasnik je rad tražio 2026-12-25 (glavna sesija „Plan popravki bagova igre“). Grana `claude/b24-arena-c9892b`; u master spaja glavna sesija kad vlasnik kaže.
> Roditelj: [[06-production/_index|produkcija]] · scope: [[06-production/scope-i-granice|scope-i-granice]] (red „Build 24 · Sjemenka sedmice + rijetkost oblikom“).

## 1. Šta igrač vidi

| Mjesto | Šta |
|---|---|
| **Home polje** | Ispod dugmeta korpe naljepnica `This week` s crtežom sjemenke sedmice te sezone. Tap → oblačić u tri reda: `Seed of the week: Harvest Pumpkin.` / `It drops more often this week.` / `Merge one to T3 for 150 coins.` (4 s). Poslije nagrade: mint kvačica i `Weekly bloom done!` / `New seeds next week.` |
| **Run** | Pickup sjemenke sedmice ima mali statičan zlatni odsjaj (iskra iz atlasa pickupa, gore desno). Ta vrsta pada češće: težina ×1,5, s istom vrstom u korpi ×1,8. Grm bira vrstu istim pravilom. |
| **Arena** | Prvi T3 sjemenke sedmice ove sedmice (ručni spoj ili Auto Merge, bilo koja sezona): naljepnica `Weekly bloom! +150` (y 328, ispod obje pilule kraja runde) i let coina u header. Drugi T3 iste sedmice ništa ne daje. |
| **Journal** | Red sjemenke sedmice ima bedž `This week` odmah iza imena (ime se skrati ako treba). |
| **Korpa** | Pločica sjemenke sedmice ima bedž `Week` u donjem lijevom uglu ploče (gornji lijevi je za znak rijetkosti K10, gornji desni za ✓). |

Bez odbrojavanja, bez „ends in“, bez reklame i kupovine. Propuštena sedmica ništa ne oduzima (Pillar 2).

## 2. Pravila (kod: `game/scripts/economy/weekly_seed.gd`, `GameState.weekly_seed`)

1. Sedmica = ISO sedmica lokalnog datuma, ključ `2027-W06`. Sedmica pripada godini svog četvrtka: 31.12.2026 i 1.1.2027 su `2026-W53`, 4.1.2027 je `2027-W01`.
2. Kandidati sezone = otključane vrste sezone rijetkosti ★2 / ★3, redom iz `seasons.json`. Indeks = `(iso_year * 53 + iso_week + season_order) % broj_kandidata`. Nema kandidata → sezona nema sjemenku sedmice (naljepnica se ne prikazuje).
3. Run (`GameState.pick_run_seed_type` s `use_basket`): težina vrste × `WEEKLY_SEED_MULT` 1,5, pa × korpa 1,2 kad je ista vrsta u korpi (1,8). Loot Burst van runa: bez sjemenke sedmice (kao korpa).
4. Šansa da nagrada bude sjeme (`loadout_seed_chance`) se **ne** mijenja: sjemenka sedmice mijenja samo koja vrsta padne.
5. Weekly bloom: `GameState.try_weekly_bloom(type_id)` iz T3 bloka `MergeArenaController._apply_merge` → +`WEEKLY_BLOOM_COINS` 150 jednom po ISO sedmici, ukupno za sve sezone.
6. Save `weekly_seed` {`week`, `bloomed`}; stari save bez ključa = ništa pokupljeno. `SAVE_VERSION` bez izmjene.
7. Dev sat: `GameState.weekly_seed.debug_date = "YYYY-MM-DD"` (testovi, smoke); `active = false` gasi sistem (testovi tačnih formula korpe).

## 3. Testovi

| Test | Šta provjerava |
|---|---|
| GUT `test_weekly_seed` (9) | ISO ključevi preko Nove godine (2026-W53, 2027-W01, 2020-W53, 2025-W01); formula i da 53 → 1 ne ponovi vrstu; ista sedmica ista vrsta, sljedeći ponedjeljak druga; samo otključane ★2 / ★3; težina ×1,5 i ×1,8 (RunBalance) + statistika 6.000 izbora (run prati ×1,5, Loot Burst ne); šansa sjemena ista; bloom 150 jednom sedmično ukupno (druga sezona iste sedmice 0, nova sedmica opet 150); save i stari save; Journal zastavica i isključen sistem |
| Smoke `weekly_seed_smoke` (pravi hub, pravi dodir) | Home naljepnica ispod korpe i u KEEPOUT zoni, tap prstom → oblačić cijeli na ekranu, bez odbrojavanja; korpa: bedž samo na pločici sjemenke sedmice; Arena: dvije T2 spojene prstom → +150 i `Weekly bloom! +150`, naljepnica ne prelazi pilule „Round over“ (A/B: sa starim y 220 test pada), drugi T3 ništa; Home poslije: kvačica i `Weekly bloom done!`; Journal bedž samo na tom redu; dev sat → druga vrsta, kvačica nestaje |
| Prilagođeno | `test_run_balance` (korpa ×1,2 s ugašenom sjemenkom sedmice), `run_bush_v2_smoke` (očekivani udio uključuje sjemenku sedmice) |
| Povezani smokeovi (21 / 22 u seriji; `home_tab_news` pao na tajmingu pod opterećenjem — čeka 1,3 s — pa sam prošao 2 / 2) | `run_bush_v2`, `loot_logic`, `economy_balance`, `run_pickups`, `basket_picker_v2`, `home_basket_picker`, `collection_journal`, `journal_claim`, `journal_run_seed`, `journal_new_snapshot`, `home_layout`, `home_field_overlay`, `field_pip_walk`, `field_pip_tap`, `season_meadow`, `wardrobe`, `arena_auto_merge_hub`, `arena_count_tip`, `rarity_colors_home`, `home_tab_news`, `season_home` |

## 4. Odluke za vlasnika (uzete preporuke, rad nije čekao)

- **Naljepnica ispod korpe, ne pored:** desna kolona (Boosts, korpa) nema mjesta sa strane, a livada već ne crta ništa u toj koloni. KEEPOUT zona korpe produžena za 62 px (408 → 470), da cvijeće i Pip ne stanu pod naljepnicu.
- **Naljepnica prati sezonu otvorenog polja**, kvačica je zajednička (bloom je jednom sedmično ukupno).
- **Oblačić u tri reda** (postojeći `NeedCoinsBubble`, sada s više redova), 4 s umjesto 1,6 s.
- **Bedž u Journalu samo na otkrivenom redu:** zaključan red krije ime, pa bi `This week` otkrio vrstu prije vremena.
- **Šansa sjemena i Loot Burst bez izmjene** (pravila 3 i 4).
- **Art u stilu igre, crtan kodom** (krem pilula `#FFE8B8`, ink rub, font 900; odsjaj = iskra iz atlasa pickupa obojena zlatno) dok ne stigne CD paket `cd-brief-ui-paket.md` § 3.2.
- **Naljepnica u Areni na y 328, ne 220:** zadnji T3 runde je često baš sjemenka sedmice, a pilule kraja runde stoje na 96 i 212 (slika je pokazala preklapanje).
- **Analitika `weekly_bloom` {s, d} čeka analitiku v2** (radi je druga sesija). Mjesto za poziv: `MergeArenaController._try_weekly_bloom`, odmah poslije dodjele coina.

## 5. Status

| Korak | Commit | Status |
|---|---|---|
| E3 kod, GUT, smoke | vidi `git log` grane | gotovo |

Slike (ne commitaju se): `docs/06-production/build-24/arena-slike/e3_*.png` — skripta `game/scripts/dev/weekly_seed_capture.gd` (van ekrana, bez zvuka).
