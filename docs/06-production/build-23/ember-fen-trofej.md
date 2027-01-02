---
type: produkcija
status: aktivan
milestone: M8
tags: [build-23, ember-fen, sezona, trofej, polje, ekonomija]
povezano: [plan-build-22, analiza-poslije-builda-21, scope-i-granice, ekonomija-brojevi, greske-katalog, store-listing-en]
ai_sažetak: "Build 23 E1 + D3 (vlasnik 2026-12-24): Ember Fen izlazi kao 8. sezona (tema za 10000 coina, osma po redu, lokot i „soon“ skinuti, cijeli put provjeren testom ember_fen_smoke) i sezonski trofej — kad svih 13 mjesta na polju sezone izraste, ispod imena sezone na polju se pojavi vijenac; jedan tap = 300 coina jednom po sezoni, vijenac ostaje zauvijek; bez tajmera i pritiska."
---

# Build 23 · E1 Ember Fen + D3 sezonski trofej

> Iz [[plan-build-22]] § Build 23 (stavke E1 i D3, šifre u [[analiza-poslije-builda-21]] § 7). Vlasnik je rad tražio 2026-12-24. Radi sesija `ember-fen-trophy` na grani `claude/ember-fen-trophy-34fbdf`; u master spaja glavna sesija kad vlasnik kaže.

## Cilj

1. **E1:** Ember Fen se može kupiti za coine i igrati od početka do kraja, kao ostale tri teme.
2. **D3:** kad igrač uzgoji sve na polju jedne sezone, dobije trofej. To je mali, miran trenutak bez pritiska.

## E1 — Ember Fen

### Stanje prije (2026-12-24)

Sezona je bila ~90 % gotova:
- kit, 18 cvjetova, polje, run, Arena, Level Path i 3 muzičke teme postoje;
- zaključavaju je dvije stvari:
  - `SeasonsDomain.LOCK_UNRELEASED_SEASONS = true` + `UNRELEASED_SEASON_ID = "ember_fen"` (`game/scripts/economy/seasons.gd`);
  - `"soon": true` u kitu (`game/data/seasons/seasons_kit.json`).

Kod svuda pita `GameState.is_test_locked_season()`, pa skidanje lokota pusti sezonu u Shop, Home (tab Themes) i Camp. Testovi koji su čuvali lokot već imaju granu „Ember je u igri“.

### Šta se mijenja

| Šta | Gdje | Izmjena |
|---|---|---|
| Lokot | `seasons.gd` | `LOCK_UNRELEASED_SEASONS = false`. Mehanizam ostaje za sljedeću sezonu: dovoljno je vratiti `true` i upisati njen ID |
| Kit | `seasons_kit.json` | `ember_fen.soon = false`. Stanje kartice „Coming soon“ ostaje u kodu, ali ga više nijedna sezona ne koristi |
| Opis proizvoda | `monetization_config.gd` | ostaje „Unlock the Ember Fen theme…“, kao kod ostalih tema |
| Cijena | `monetization_config.gd` | **10000 coina** (`PREMIUM_SEASON_COINS`), bez izmjene |
| Redoslijed | `seasons.json` | **osma** (četvrta tema, poslije Starfall Glade), bez izmjene |

### Put koji test prolazi (`ember_fen_smoke`)

Prazan save, tutorijal završen, igrač ima sve 4 besplatne sezone i 3 teme. Onda:

1. **Camp kartica:** sljedeća ponuda u Campu je Ember Fen s cijenom 10000.
2. **Kupovina pravim dodirom:**
   - u Shopu tab Seasons, kartica `SeasonCard_ember_fen`, dva tapa (`InputEventScreenTouch`);
   - premalo coina pokaže „Need N more coins“ i ništa ne skine;
   - s 10000 coina sezona je tvoja, a novčanik je tačno 10000 manji.
3. **Aktivna sezona:**
   - `active_season_id = ember_fen`;
   - Home tab Themes ima Ember karticu u stanju active, bez isprekidanog ruba.
4. **Home polje:**
   - otvara se s kitom Embera (13 mjesta);
   - izraslo mjesto se bere tapom (coini u novčanik).
5. **Level Path:** put Embera, 25 levela, start na levelu 1.
6. **Run:**
   - scena runa s pozadinom i preprekama Embera;
   - muzika `ember_fen_run`;
   - kraj runa vraća plijen Embera.
7. **Arena:** sjeme Embera se sipa, a muzika je `ember_fen_arena`.
8. **Journal:** sezona Ember sa svojih 6 cvjetova.
9. **Boostovi:**
   - sve 4 trake (Magnet, Loot, Basket, Auto Merge) imaju cijenu u cvijeću Embera;
   - jedna se kupi.
10. **Tačke na tabovima:**
    - Home tab gori kad na polju Embera čeka berba;
    - kad nema berbe, tačka se gasi.

Postojeći testovi koji već idu kroz sve sezone (`season_kit_all`, `boost_price`, `camp_paid_card`, `audio`, `iap_off`, `season_home`, `season_unlock`, `season_sync`, `level_path`, `levels25`, `run_bush_v2`, GUT `test_coin_offers`) sada pokrivaju i Ember.

### Tekst za store (samo prijedlog — store se ne dira)

Za [[store-listing-en]] i [[aso-google-play]] § 3.2, kad build 23 bude na Playu:

```
✨ LOTS TO EXPLORE
• 8 meadows, from Country Bloom to Ember Fen, each its own little world
• 200 levels with rewards along the way
• An endless runner mode in every season: beat your best
• A Bloom Album to fill and new looks for Pip
• Grow every spot of a meadow to earn its wreath
```

- 8 sezona × 25 levela = **200** (sada piše 175).
- Kratki opis (iOS / promo, `store-listing-en` § App Store): „8 meadows, 200 levels and Endless runs.“
- „What's new“ za build 23 (≤ 500 znakova):

```
New meadow: Ember Fen! Low firelight over a quiet marsh, six new flowers, its own music and 25 new levels. Unlock it with coins from playing.
Meadow wreaths: grow every spot of a meadow and a wreath appears in your field, with a little coin gift.
```

Slika „7 meadows“ u store paketu (`store-assets-izvjestaj` § 4) treba novi export s „8 meadows“; to radi K3 (novi screenshotovi).

## D3 — sezonski trofej (vijenac livade)

### Kad se dobije

- Mjesto na polju izraste kad je igrač ikad uzgojio dovoljno ★3 cvjetova te vrste (`GameState.star3_grown_count ≥ prag mjesta`). Sva mjesta svih sezona danas imaju prag 1.
- **Polje je puno** kad je svih 13 mjesta izraslo. To znači da je svaka od 6 vrsta sezone bar jednom stigla do ★3.
- Uzgojeno se ne gubi (prodaja u Campu i otključavanje ga ne smanjuju), pa je trofej **trajan**.
- Isto pravilo već koriste polje (`SeasonField`), kartica („Meadow N / 13“) i `HomeNews`. Sada je u jednoj funkciji: `GameState.meadow_grown(season_id)`.
- Berba ne mijenja ništa: ubrano mjesto je i dalje izraslo, samo ponovo raste.

### Šta igrač vidi

1. **Na polju sezone**, ispod imena sezone (gore u sredini, između Gift i Boosts):
   - vijenac od dvije lovorove grane;
   - u sredini je potpisni ★3 cvijet sezone (npr. Harvest Pumpkin, Fenfire Crown).
2. **Dok nagrada nije uzeta**, ispod vijenca je pilula „Claim 300“ s ikonom coina, u boji Play dugmeta.
   - Tap bilo gdje na vijenac ili pilulu: coini lete u bar (isto rasipanje kao berba), uz zvuk nagrade.
   - Pilula nestane, a vijenac ostaje.
3. **Prvi put kad igrač vidi puno polje** u toj sesiji, vijenac uđe animacijom:
   - čeka da cvijeće izraste (rast mjesta 0,08 s razmaka);
   - pa skala 0,6 → 1 i alpha 0 → 1 za 0,45 s.
   - S Reduce motion vijenac se samo pojavi.
4. **Poslije claima** vijenac stoji mirno: nema petlje ni pulsa.
5. **Home kartica sezone:** u traci stanja „Meadow 13 / 13“ postaje „Meadow complete“.
6. **Tačke:**
   - dok nagrada nije uzeta, kartica sezone na Homeu ima tačku (ista tačka kao nagrada Level Patha);
   - tab Home u donjem meniju gori (novi razlog `trophy` u `HomeNews`);
   - poslije claima obje se gase.

### Bez pritiska (Pillar 2)

- Nema tajmera, roka ni odbrojavanja. Nagrada čeka koliko god treba.
- Nema reklame ni kupovine u toku trofeja.
- Nema brojača „N / 13“ na samom polju (brojač je samo na kartici, kao do sada). Polje se ne puni zbog pritiska, nego igranjem.
- Igrači koji već imaju puno polje (npr. Country Bloom) dobiju vijenac i claim kad sljedeći put otvore to polje. To je mali poklon uz update, ne obaveza.

### Ekonomija

- **300 coina jednom po sezoni**: najviše 8 × 300 = 2400 coina za cijelu igru.
- Poređenje:

  | Nagrada | Coini |
  |---|---|
  | Journal ★3 claim za istih 6 vrsta | 3 × 30 + 2 × 60 + 120 = 330 |
  | Level Path, level 5 | 200 |
  | Level Path, level 10 | 400 |
  | Dnevni poklon | 75 |

- Prosječan igrač zaradi ~1100 coina dnevno (tema 10000 = 9 dana štednje, [[coin-ponude-simulacija]]), pa je trofej ~¼ dana igre. Ne pomjera otključavanje sezona ni cijene.
- Konstanta: `MeadowTrophyDomain.COINS = 300`.

### Tehnički

| Dio | Fajl | Šta |
|---|---|---|
| Domena | `game/scripts/economy/meadow_trophy.gd` (`MeadowTrophyDomain`) | Save ključ `meadow_trophies` = `{season_id: unix claima}`. `is_claimed`, `claim(season_id, now)` vraća coine ili 0. Bez novog stanja za „dobijeno“: puno polje se računa iz uzgojenog |
| GameState | `game_state.gd` | `meadow_grown(sid) -> Vector2i` (jedno pravilo za polje, karticu i trofej), `is_meadow_complete`, `meadow_trophy_ready`, `claim_meadow_trophy` (coini + save) |
| Crtež | `game/assets/ui/home/meadow_wreath.svg` | novi SVG: dvije lovorove grane i mašnica, ink `#2D3436`, mint lišće, breskvasta mašnica (stil `icon_flower.svg`) |
| Vijenac | `game/scripts/ui/meadow_trophy_badge.gd` (`MeadowTrophyBadge`) | `HubPressable` u gornjem chromeu polja (`TopChrome`, kao Gift i Boosts pločice): vijenac + T3 cvijet + pilula. Crta se jednom (`_draw`, bez `_process`); dodir klikne na pritisak, miš na puštanje. Blokira swipe huba |
| Spajanje | `main_menu.gd` | gradi bedž, osvježava ga s poljem (`sync_field_backdrop` i signal `SeasonField.grown_changed`). Ulaz čeka da cvijeće izraste (`is_any_flower_growing`, najviše 2,5 s) i da prelaz polja završi. Claim → `show_harvest_from` (rasipanje kao berba) + zvuk `gift` + vibracija |
| Kartica | `season_stage.gd` | traka „Meadow complete“; tačka na kartici i za trofej |
| Tab Home | `home_news.gd` | razlog `TROPHY` |

### Art

Vijenac je novi SVG u stilu igre (soft outline `#2D3436`, pastelna ispuna, kao `icon_flower.svg`). Claude Design brief ne treba: crtež je jednostavan, a cvijet u sredini je postojeći T3 crtež sezone.

### FPS

A/B na otvorenom polju Country Blooma, svih 13 mjesta izraslo (`game/scripts/dev/meadow_trophy_bench.gd`). Prozor van ekrana, 540 × 960, OpenGL, AMD iGPU. 3 kruga po 5 s naizmjenično, medijan. Laptop je bio pod punim opterećenjem (8–10 Godot procesa drugih sesija), pa je vrijeme frejma bučno (±2 ms); draw callovi su pouzdani.

| Stanje | prosjek frejma | draw calls |
|---|---|---|
| bez vijenca | 8,23 ms | 116,6 |
| vijenac + „Claim 300“ | 6,44 ms | 123,6 (**+7**) |
| vijenac poslije claima | 5,84 ms | 118,6 (**+2**) |
| ulaz vijenca u petlji (najgori slučaj) | 6,64 ms | 123,6 |
| ulaz s Reduce motion | 6,66 ms | 123,6 |
| claim animacija u petlji | 6,66 ms | 118,6 |

**Zaključak:** vijenac nema mjerljivu cijenu u vremenu frejma (razlike su u šumu i idu u oba smjera). Košta 7 draw callova dok čeka claim (vijenac, cvijet, pilula, coin, tekst) i 2 poslije. Animacije traju 0,45 s / 0,28 s jednom po sezoni. Ništa za popraviti.

**E1, polje Embera** prema ostalim temama (isti bench, `MM_FIELDS`, bez vijenca):

| Polje | prosjek frejma | draw calls |
|---|---|---|
| Country Bloom | 8,47 ms | 117,4 |
| Moonlit Warren | 7,85 ms | 113,6 |
| Coral Tide | 8,67 ms | 111,8 |
| Starfall Glade | 8,03 ms | 110,6 |
| **Ember Fen** | 8,77 ms | 109,6 |

Ember je u rasponu ostalih tema (najmanje draw callova), bez posebnog troška.

## Testovi

| Test | Šta hvata | Rezultat |
|---|---|---|
| GUT `test_meadow_trophy.gd` (11) | 13 mjesta za svih 6 vrsta u svih 8 sezona; puno polje tek kad su sva mjesta izrasla; berba i prodaja ne kvare trofej; claim jednom (300, pa 0); svaka sezona svoj trofej; save / load, stari save, smeće u saveu; tačka na tabu Home do claima i tek poslije tutorijala; granica ekonomije | cijeli GUT **289 / 289** (2367 asserta) |
| `ember_fen_smoke.gd` | cijeli put E1 (gore): Camp ponuda, kupovina **pravim dodirom** u Shopu (short → „Need 9,990 more coins“, pa dva dodira), ▶ Play → polje Embera, berba dodirom, tačka berbe, Level Path, Boostovi (4 trake), Journal, Arena (tema + sipanje), run (tema, prepreke, grmovi, plijen u vreću) | **OK** |
| `meadow_trophy_smoke.gd` | bez vijenca dok fali jedna vrsta; vijenac čeka da cvijeće izraste pa uđe; mjesto (sredina, ispod imena, ne preklapa Gift / Boosts / Basket); tačka na kartici i tabu Home; ponovno otvaranje bez animacije; **pravi dodir** na „Claim“ = +300, pilula nestane, tačke se ugase, drugi dodir ništa; Reduce motion bez skaliranja | **OK** |
| izmijenjeni stari testovi | `season_unlock_smoke` (Ember više nije zaključan), `season_home_smoke` (Ember se nudi na tabu Themes s cijenom), `home_tab_news_smoke` (berba izolovana od vijenca: stash se broji kao izraslo cvijeće) | **OK** |
| srodni smokeovi (`-CleanSave -Workers 2`) | boost_price, audio, camp_paid_card, camp_season_link, coin_offers, field_harvest (+ fast_tap), home_layout, home_tab_news, iap_off, levels25, season_home, season_kit_all, season_unlock, shop, shop_open | **OK** |
| pun `smoke-all -CleanSave -Workers 2` (jednom, na kraju) | svih 142 | **134 / 142** za 76 min, uz 100 % CPU i 9 Godot procesa drugih sesija. Od 8 palih: `audio`, `boost_missing_to_camp`, `muncher_rig`, `run_revive_resume` prolaze kad se puste sami. `level_path`, `season_sync`, `field_ready_cue` i `fix_tel6` padaju **isto i na kodu iz mastera** (izmjene ove grane privremeno vraćene): vremenske provjere i CPU prag pod opterećenjem. Nisu od ovog rada |

## Slike

U `docs/06-production/build-23/ember-fen-trofej-slike/` (nisu u gitu). Snimljene van ekrana iz istih smokeova (`MM_OUT`, `MM_TAG`), svaka za 16:9 (540 × 960) i 20:9 (540 × 1200):

| Slika | Šta pokazuje |
|---|---|
| `ember_1_camp_ponuda_*` | Camp nudi Ember Fen za 10,000 |
| `ember_2_shop_cijena_*` | Shop · Seasons: tri kupljene teme (▶ Play) i Ember s cijenom |
| `ember_3_shop_potvrda_*` | prvi dodir: potvrda prije kupovine |
| `ember_4_home_polje_*` | ▶ Play → Home s otvorenim poljem Embera |
| `ember_5_berba_tacka_*` | izraslo cvijeće Embera spremno za berbu, tačka na tabu Home |
| `ember_6_journal_*` | Journal: Ember prvi, 6 cvjetova |
| `ember_7_arena_*` | Arena na Emberu poslije sipanja sjemena |
| `ember_8_run_*` | run na Emberu (staza, prepreke, rogoz) |
| `trofej_1_claim_*` | puna livada Country Blooma: vijenac s ★3 cvijetom i „Claim 300“, tačka na tabu Home |
| `trofej_2_poslije_*` | poslije claima: +300 u headeru, vijenac ostaje bez pilule, tačka ugašena |

## Odluke za vlasnika

Izabrao sam razumne preporuke i nastavio. Svaka se mijenja jednom konstantom.

| # | Pitanje | Preporuka (urađeno) | Zašto | Kako promijeniti |
|---|---|---|---|---|
| 1 | Cijena Ember Fena | **10000 coina** | Sve teme imaju istu cijenu (tvoja odluka 2026-10-27). `economy_balance_smoke` čuva granice | `PREMIUM_SEASON_COINS` ili `coin_price` za `SKU_SEASON_EMBER` u `monetization_config.gd` |
| 2 | Redoslijed | **8. sezona**, posljednja tema (poslije Starfall Glade) | Priča „8 livada“ ide redom. Igračima usred puta se ne mijenja red. Camp nudi teme redom | redoslijed tema u `seasons.json` |
| 3 | Oznaka „New“ na Emberu u Shopu i Homeu | **ne** (nije urađeno) | Nije traženo. Bila bi nova vrsta oznake | ako želiš, mali zadatak: `SpecialTag` s tekstom „New“ do prvog otvaranja |
| 4 | Nagrada trofeja | **300 coina**, jednom po sezoni | U rangu Journal claima i Level Path nagrada; ~¼ dana igre | `MeadowTrophyDomain.COINS` |
| 5 | Trofej za već puna polja | **da**, claim kad otvore polje | Poklon uz update, bez obaveze | — |
| 6 | Tačke dok nagrada nije uzeta | **da**: kartica + tab Home | Isto kao nagrade Level Patha. Gase se claimom | izbaciti `TROPHY` iz `HomeNews.reasons()` |

## Šta ostaje (nije u ovom zadatku)

- Store tekst i nove slike: K2 / K3 / K9 (sesija `featuring-store`). Prijedlog teksta je gore.
- Analitika događaja `meadow_trophy`: sesija `analytics-v2` može ga dodati poslije spajanja.
- Proba na telefonu: vijenac na visokom ekranu, tap i let coina.
- `level_path_smoke`, `season_sync_smoke`, `field_ready_cue_smoke` i `fix_tel6_smoke` padaju u ovom worktreeju i na kodu iz mastera (vremenske provjere i CPU prag pod opterećenjem laptopa). Provjeriti ih na mirnoj mašini prije kapije builda 23 (`release-check`).
- Spajanje: `greske-katalog.md` #109 (AdMob import) su možda dodale i druge sesije — pri spajanju zadržati jedan unos. Urađeno u integraciji build 23: jedan unos #111.
