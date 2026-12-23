---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, journal, vodic, tutorijal, sezone, camp, arena, touch]
povezano: [plan-build-22a, P06-journal, scope-i-granice, greske-katalog]
ai_sažetak: "Build 22 P11 (vlasnik 2026-12-23, poslije probe na laptopu): A — ★3 claim u Journalu ima zvuk i isto rasipanje coina kao berba na Homeu (claim je bio nijem: pogrešna putanja /root/Sfx); B — u vodiču tap na ono na šta reflektor pokazuje završi korak (bez Next / Got it na koracima s jednim ciljem; područja primaju tap i zadrže Next; lekcija se skloni kad igrač ode na drugu stranicu i nastavi kasnije); C — svaka sezona ima svoj plijen: Camp, Arena, header, tačke, Sell all, Trade i dnevni poklon vide samo aktivnu sezonu, bez migracije savea."
---

# P11 — Journal claim · vodič na tap · plijen po sezoni

> Vlasnik 2026-12-23, poslije probe builda 22 na laptopu (prije uploada, ostaje code 22 / 1.0.3). Dio [[plan-build-22a]].

## Cilj (riječi vlasnika, kratko)

- **A.** Claim ★3 cvijeta u Journalu treba zvuk i animaciju kao ostatak igre (npr. berba cvijeća na Homeu).
- **B.** U tutorijalu, kad tekst i reflektor pokazuju nešto klikabilno, **tap na to** završi taj dio. Ne „OK“ pa onda to. U svim tutorijalima.
- **C.** Svaka izabrana sezona ima svoj inventar: u Campu samo sjeme i cvijeće sezone koja se igra, loot se ne miješa.

## A — Journal ★3 claim

**Prije:** `collection_journal_row._on_claim_tapped()` i `JournalClaimFx.fly_coins` su zvali zvuk preko `/root/Sfx`. Takav čvor ne postoji (autoload je `AudioManager`, `Sfx` je statička klasa), pa je claim bio **nijem** ([[greske-katalog]] #100). Coini su letjeli vlastitim letačima, a ne istim rasipanjem kao berba na Homeu. Vlasnikov `settings.cfg` ima **Reduce motion uključen**: tada je i ranije bio samo jedan coin i nijedan prsten.

**Sada:**
- **Zvuk:** `seed_pick` + `gift` + haptika 18 ms, kao berba.
- **Coini** idu kroz hub `show_harvest_from(at, coins)`. To je isto rasipanje (`ScatterBurst`, do 6 komada) kao berba na Homeu: `reward_tick` pri svakom dolasku, a brojač coina u headeru raste kako komadi stižu.
- Prsten (`play_burst`) i poskok okvira ostaju.
- `ClaimFx.fly_coins` je samo rezerva, kad huba nema (samostalna scena).
- `collection_journal.prewarm()` zagrije i rasipanje (`prewarm_reward_burst`), pa prvi claim ne zastane.
- **Reduce motion:** jedan komad ravno u header (isto pravilo kao berba).
- **FPS:** nova animacija ne postoji. Isti `ScatterBurst` / `HarvestBurst` kao berba na Homeu.

**Testovi:** `journal_claim_smoke` §5 i §7 (pravi touch):
- čuje se `gift` i `seed_pick`;
- rasipanje huba ima 6 komada, a Journal nema vlastitih letača;
- header raste do novčanika i čuje se `reward_tick`;
- Reduce motion: 1 komad.

Ostali Journal smokeovi prolaze.

## B — vodič: tap na cilj završi korak

**Prije (mapa svih koraka u `guide_hub.gd` i `run_controller.gd`):**
- Build 21 je imao „tap-through“ (dodir u reflektoru ide do cilja i pomjeri korak), ali samo kod koraka s gestom `tap`.
- I tamo je dugme **Next / Got it** stajalo na kartici, pa je igrač prvo tapnuo njega (to je vlasnikov „OK“), a tek onda cilj.
- Više koraka je pokazivalo na klikabilne stvari (tabovi, lista sjemena, Trade, kartica sezone, Endless, sanduk staze), a overlay je dodir blokirao.
- Swipe stranice huba je radio usred lekcije (pager sluša `_input`), pa je **overlay ostajao preko druge stranice** ([[greske-katalog]] #101).

**Pravila sada (`guide_overlay.gd`):**

| Vrsta koraka | Ključ | Dodir u reflektoru | Dugme |
|---|---|---|---|
| Jedan cilj (dugme, tab, cvijet, kartica) | `gesture: "tap"` | prolazi do cilja; pušten bez pomjeranja (≤ 36 px) = korak gotov | **nema** Next / Got it, oznaka „Your turn!“, Skip ostaje |
| Swipe cilj | `gesture: "swipe"` | prolazi; počeo u reflektoru = korak gotov | nema dugmeta |
| Područje (lista, traka tabova, kartica s više dijelova) | `through: true` | prolazi; tap = korak gotov; skrol nije tap | Next ostaje |
| Tap nešto troši (Sell all) | `"next": true` | prolazi; tap = gotovo | Got it ostaje (prodaja je izbor igrača) |
| Samo objašnjenje (bez cilja, ili cilj nije klikabilan) | — | blokiran | Next / Got it |
| „action“ (sipanje, prvi spoj, swipe u runu) | `wait: "action"` | sve prolazi | bez promjene |

- **Cilj nije na ekranu** (npr. sanduk staze odskrolan): dugme se vrati, da igrač ne zaglavi.
- **Zadnji korak** je „viđen“ već na puštanju prsta. Tap na Play ili Endless odvede u drugu scenu prije odgođenog poziva, pa se lekcija ranije nije bilježila.
- **Dupli događaj** (miš + dodir istog tapa) pomjeri samo jedan korak.
- **Odlazak sa stranice** (tab, swipe, kartica koja vodi drugdje): `GuideHub.tick` zove `leave()`.
  - Lekcija se skloni bez „viđeno“ i sljedeći put krene od istog koraka (`Guide.resume`, samo u memoriji).
  - Ako je odlazak izazvao tap na cilj, korak je odrađen: dugmad huba (`HubPressable`) okidaju na **pritisak**, pa stranica može otići prije puštanja prsta.

**Koraci po lekcijama (`guide_hub.gd`):**
- `home_seasons`:
  - „Your meadows“ → `swipe` (kartica sezone);
  - „Play“ → `tap` (bez dugmeta).
- `home_play`:
  - „Pages“ → `through` (traka tabova; tap na tab otvori stranicu, lekcija nastavi na Play kad se igrač vrati);
  - „Play“ → `tap`.
- `home_pick`, `home_gift`, `home_basket`, `home_boosts`, `home_looks`, `wardrobe_mochi` → `tap`, bez dugmeta.
- `home_endless` → `tap` (ranije samo Got it).
- `home_path` → `through`: zaključan sanduk na tap samo zatrese, pa Got it ostaje.
- `camp_seeds`:
  - „Your seeds“, „Trade“, „Next meadow“ → `through`;
  - „Flowers tab“, „Arena“ → `tap`.
- `camp_sell`:
  - „Kept safe“ ostaje objašnjenje;
  - kad je Sell all na ekranu, „Sell these“ i „Sell all“ su spojeni u jedan korak na dugme („Sell extras“, `tap` + `next`);
  - bez dugmeta ostaje „Sell these“ (objašnjenje).
- Arena (`arena_pour`, `arena_merge`) i run (`run_swipe`, `run_obstacle`) su već bili „action“. Kartice bez klikabilnog cilja (Journal, Shop, `arena_tiers`, `arena_muncher`, run coini, sjeme, grm, cilj) ostaju s Got it.

**Testovi:**
- `guide_tap_through_smoke` (prošireno):
  - tap korak nema dugme, a Skip ostaje;
  - područje ima Next, a tap ga završi;
  - pomjeren prst nije tap;
  - swipe završi swipe korak;
  - cilj van ekrana vrati dugme;
  - dupli događaj = jedan korak;
  - `leave()` + nastavak;
  - `leave()` dok prst drži cilj = viđeno.
- Novi `guide_touch_smoke` (pravi `InputEventScreenTouch`, pravi hub):
  1. `home_pick`: tap na cvijet ga ubere i završi lekciju;
  2. „Pages“: tap na tab Camp otvori Camp, lekcija se skloni i nije viđena;
  3. `camp_seeds`: tap na tab Flowers prebaci tab i ide dalje; tap na tab Arena otvori Arenu i završi lekciju;
  4. nazad na Home: `home_play` nastavi od Play; tap na Play otvori stazu nivoa i lekcija je viđena.
- Bez izmjena prolaze: `guide_smoke`, `companion_picker`, `arena_first_merge`, `arena_auto_merge_hub`, `run_lane_swipe`.

## C — plijen po sezoni

**Prije:** vreća sjemena i ★3 stash su jedna mapa „vrsta → broj“ za sve sezone. Camp, Arena (sipala je sve sezone u jednoj rundi), header, tačka viška, Sell all i Trade nisu filtrirali po sezoni. Dnevni poklon je uvijek davao Country Bloom sjeme.

**Odluke:**

| Pitanje | Odluka | Zašto |
|---|---|---|
| Model | Spremište ostaje jedno; **pogled** je po sezoni: `GameState.in_active_season(type)` (`SeedCatalog.season_id_for`) | Svaka vrsta pripada tačno jednoj sezoni (provjereno u `seasons.json` i GUT testom). Nema migracije: sve što je igrač skupio pojavi se u svojoj sezoni. |
| Koja sezona | **Aktivna** = ona čije polje igrač otvori na Homeu (`set_active`). Swipe kartica na Homeu samo gleda. | Isto pravilo kao boostovi, run i Arena pozadina. |
| Coini | Jedan novčanik za sve sezone | Vlasnik pita za sjeme i cvijeće. |
| Camp | Seeds, Flowers (višak + rezerva), brojači tabova, Trade, Sell all, tačka viška (tab i footer): samo aktivna sezona | Vlasnikov zahtjev. |
| Header | Brojač sjemena i cvijeća: samo aktivna sezona (i let nagrade iz Journala i sanduka staze) | Header mora biti isto što Camp pokazuje. |
| Arena | Sipa, broji vreću, vrata (8 / 50), pregled vreće i „To Camp“ s ekrana plijena: samo aktivna sezona | Vlasnikov zahtjev. Navigacija je zaključana dok runda traje, pa se sezona ne mijenja usred runde. |
| Dnevni poklon | Sjeme aktivne sezone (njeni otključani tipovi) | Ranije uvijek Country Bloom, pa se u drugoj sezoni nije vidio u Campu. |
| Rezerva „Kept for Boosts“ | Računa se kao prije (boostovi svake sezone + ★3 za sljedeću), a prikazuje se samo cvijeće aktivne sezone | Svaka sezona plaća boostove svojim cvijećem, pa je rezerva već po sezoni. |
| Otključavanje sljedeće sezone | Bez izmjene: Home kartica zaključane sezone troši ★3 prethodne sezone iz cijelog spremišta | Tako je dizajnirano; igrač to radi na Homeu. |
| Loot Burst (Shop) | Bez izmjene: +5 ★3 cvijeta koji otključava sljedeću sezonu (kartica ga imenuje). Pojavi se u Campu svoje sezone i na Home kartici. | To je pomoć za otključavanje; najčešće je to baš sezona koja se igra. |
| Camp kartica „Next meadow“ | Bez izmjene: napredak otključavanja (može biti cvijet druge sezone) | Informacija o otključavanju, ne inventar. |
| Basket | Bez izmjene (već po sezoni polja) | — |
| Journal | Bez izmjene: zbirka svih sezona, grupisana | Zbirka, ne inventar. |

**Kod:**
- `game_state.gd`:
  - novo: `season_of_type`, `in_active_season`, `active_season_bag`, `active_season_stash`, `sum_seed_bag_all`;
  - po sezoni: `get_seed_bag_entries`, `get_garden_crystal_entries`, `sum_seed_bag_only`, `get_garden_crystal_total`, `mergeable_seed_count`, `arena_gate_open_with_loot`, `get_bag_types_by_pour_priority`, `get_sorted_bag_types`, `first_seed_type_in_bag`, `format_shop_resources_line`, `claim_daily_chest`;
  - `t3_flower_count` = sve sezone.
- `arena.gd` `_build_pour_queue`, `flower_extra_domain.gd` `current_extras`, `camp_controller.gd` (broj vrsta cvijeća, brojač sjemena) i `merge_arena_controller.gd` `_bag_has_pourable_set`.
- Vrsta bez sezone (star ili nepoznat tip) ide u prvu sezonu, da se ništa ne sakrije zauvijek.

**Testovi:**
- GUT `test_season_inventory.gd` (10):
  - svaka vrsta u tačno jednoj sezoni;
  - Camp, header, Trade, Arena sipanje i vrata, Sell all, tačka i dnevni poklon po sezoni;
  - promjena sezone ništa ne gubi.
- Novi `season_inventory_smoke` (pravi hub):
  - polje Country Bloom → Camp Seeds/Flowers, header i vreća u Areni samo Country Bloom;
  - Home → polje Frost Orchard → sve samo Frost Orchard;
  - vreća i stash nepromijenjeni.
- Prilagođeni starom pravilu „sve sezone zajedno“: `camp_layout_smoke` (20 vrsta iz 4 sezone → Seeds broji 6), `camp_boost_reserve_smoke` § 8 (rezerva Frost Orchard se vidi u Campu Frost Orcharda), `seed_draw_pour_smoke` (sezona sipa samo svoje; redoslijed kataloga unutar sezone).
- Cijeli `smoke-all -CleanSave` (137) i GUT 223 prolaze.

## Za vlasnika (proba)

- Sjeme za probu dodaje se za **jednu sezonu**. Ta sezona mora biti otvorena na Homeu (tap na njenu karticu ili Play), pa se vidi u Campu i Areni.
- Reduce motion je uključen u vlasnikovim postavkama. Tada je svaka animacija minimalna, i claim u Journalu daje jedan coin. Za pun izgled: Settings → Reduce motion off.

## Povezano

- [[plan-build-22a]] · [[P06-journal]] · [[scope-i-granice]] · [[greske-katalog]] #100, #101
