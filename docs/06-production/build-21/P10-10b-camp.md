---
type: produkcija
status: aktivan
milestone: M8
tags: [build-21, camp, prodaja, notifikacija, dizajn, tutorijal]
povezano: [plan-build-21, plan-fix-tel-10, camp-sell-cd-brief, analiza-tutorijala, P12-10h-tutorijal-camp]
ai_sažetak: "Build 21 P10 (10b + g4 + T13): Camp Flowers podijeljen na Recommended to sell (višak) i Not recommended to sell (rezerva za boostove svih otključanih sezona i sljedeću sezonu), podjela po komadima, skok izbora, Seeds s jednim zaglavljem, crvena tačka sa svjetlucanjem na tabu Flowers i tačka na Campu u footeru (samo novi višak), Sell all extra s potvrdom; dizajn bez Claude Design paketa (agent odlučio, § Odlučeno)."
---

# P10 — Camp: Recommended to sell, crvena tačka, Sell all extra (10b + g4 + T13)

> Claude Design zip nije stigao (CD ima problema). Vlasnik 2026-12-22: „probaj sam od sebe to srediti da vidimo kako izgleda.“ Agent je dizajner po [[camp-sell-cd-brief]]: §2 fiksno, §3.1–3.5 novo, §4–§5 ograničenja. Sve što bi CD birao je u § Odlučeno. Slike idu vlasniku prije P13.

## Cilj

Igrač u Campu odmah vidi koje cvijeće smije prodati:
- **Flowers** je podijeljen na **Recommended to sell** (višak) gore i **Not recommended to sell** (rezerva) dole. Ista vrsta može biti u obje sekcije: gore „×10“, dole „40 / 40 · Frost Orchard“.
- **Seeds** ima jedno zaglavlje **Not recommended to sell**.
- Kad se pojavi **novi višak**, tab Flowers ima crvenu tačku i svjetluca, a Camp u donjem meniju ima crvenu tačku (vidi se i s Home ekrana).
- Dugme **Sell all extra** proda sav višak odjednom, uz potvrdu. Nikad ne dira rezervu ni sjeme.
- Lekcije vodiča za Camp opisuju novi izgled (T13).

## Stanje u kodu (istraženo 2026-12-22)

- `camp_controller.gd`:
  - `_reserve_map()` / `_reserve_entry()` / `_reserve_info()` računa rezervu privatno u Campu: ★3 za sljedeću besplatnu sezonu + **sljedeći nivo boostova samo sezone sheeta** (`upgrade_sheet_season_id()`).
  - `_crystal_entries()` stavlja rezervisane vrste na kraj liste. Jedan `CrystalGrid` (2 kolone), bez zaglavlja.
  - Prodaja: `_crystal_step()` po jedan komad; `_can_repeat_trade()` zaustavlja držanje na granici rezerve; tap prodaje i ispod, s rozim upozorenjem (`TRADE_WARN`, `TRADE_HOLD_STOP`).
- `camp_stash_chip.gd`: bedž „Kept · have / need“ ispod imena (umjesto reda mergeable), pilule count + cijena.
- `camp_stash_tab.gd`: ikona, naslov, broj vrsta. Nema tačke ni shadera.
- `hub_tab.gd`: samo roza pilula s brojem (Journal, `UiChrome.badge_style`, 44 px, pomak (6, −8)). `meta_hub_controller._refresh_tab_badges()` se zove iz `refresh_top_bar()` (~10× u sekundi dok se drži Trade).
- Modal: `PopupModal` + `PopupButton` (decision ploča, primary peach / secondary bijelo, h 132).
- Let novčića: `CoinStreamFx.on(hub, tex).launch(from, coin_chip)`.
- Vodič: `guide_hub._camp()` — lekcije `camp_seeds` (4–5 kartica) i `camp_flowers` (3 kartice, stari tekst „Kept for later“).
- Shader s `TIME` bez CPU-a po frejmu: obrazac iz znaka „spreman“ na polju (`season_field_flower.gd`, [[greske-katalog]] #92).

## Dizajn i odluke

### Pravilo viška (brief §3.1, ne mijenja se)

- `čuvaš` po vrsti = **sljedeći nivo svakog boosta (Magnet / Loot Boost / Twin Seeds) u svakoj otključanoj sezoni** (`list_playable_season_ids()`, odluka vlasnika 2026-12-21) + ★3 prethodne besplatne sezone za **sljedeću besplatnu sezonu** (40 / 45 / 50).
- `višak = max(0, imaš − čuvaš)`; `rezerva = min(imaš, čuvaš)`.
- Logika se seli iz Campa u novi domen `scripts/economy/flower_extra_domain.gd` (GameState fasada), jer tačka u footeru mora raditi i kad Camp stranica nije učitana.
- Keš mape rezerve po potpisu (sezone, nivoi boostova, aktivna sezona), jer se `refresh_top_bar` zove ~10× u sekundi dok igrač drži Trade.

### Odlučeno (umjesto CD-a)

| # | Odluka | Zašto |
|---|---|---|
| 1 | **Crvena** `NOTIFY_RED = #E8504A`, ravna, rub 4 px `#2D3436` (kao tačke na Home polju). | Topla crvena uz peach / pink paletu; čita se kao „novo“, ne kao greška (`#E5484D` je hladniji). |
| 2 | Tačka na tabu Flowers **36 px**, gornji desni ugao, viri **10 px** van taba (gore i desno). Samo dok tab **nije** aktivan. | Brief §3.4. |
| 3 | Tačka na Campu u footeru **30 px**, centar na istom mjestu kao centar Journal pilule (44 px, pomak 6, −8). Bez broja, bez animacije. | Razlikuje se od roze pilule bojom, veličinom i time što nema broj. NE: „stalno pulsiranje više elemenata“ → footer miruje. |
| 4 | **Svjetlucanje** taba Flowers: dijagonalni pojas (nagib ~20°, širina 22 % taba) u **breskvastoj boji aktivnog taba** (`#FFB88C`, 55 %) pređe preko taba za **0,6 s** (ease in-out), pa pauza; ciklus **3,0 s**. Tačka **diše** 1 → 1,12 → 1, ciklus **1,6 s** (sinus). Oboje u jednom `canvas_item` shaderu po čvoru (TIME), nula CPU-a po frejmu. | Brief §3.4, §5. Prva verzija je imala bijeli pojas 35 %: na kremastom tabu se na slikama jedva vidio i izbjeljivao je tekst. |
| 5 | **Reduce motion**: tačka stoji (bez disanja), bez pojasa. | Brief §3.4. |
| 6 | **Zaglavlje sekcije** (zajednički `CampSectionHeader`): puna širina liste 992, panel radius 28, rub 2 px, ravna boja, **bez sjene** (da ne liči na dugme ili čip). Disk ikone 72 px (rub 3 px INK), naslov 40 / 900, podnaslov 34 / 800. Visina 120 (= dodir dugmeta). | Brief traži ~72; 120 jer dugme u zaglavlju mora imati dodir ≥ 120 (§4 MORA). |
| 7 | **Recommended to sell**: blaga mint podloga (`#DCF1E3`, rub `MINT_EDGE`), zlatni disk s novčićem. Podnaslov skraćen: `Extra flowers — sell for coins.` (puni tekst je širi od mjesta pored dugmeta). | Mint = „slobodno / gotovo“ u paleti igre; zlatna bi se tukla sa zlatnim čipovima. |
| 8 | **„+N coins“ je na dugmetu**, kao drugi red: `Sell all extra` (38) / `+1,240 coins` (34). Dugme peach (isti stil kao Trade), 288 × 120. | Brief §4 SMIJE. Jedan element pokazuje i radnju i rezultat. |
| 9 | **Recommended prazan**: zaglavlje ostaje, **dugme se ne crta**, ispod sivi red `Nothing extra right now.` (36 px). | Ugašeno dugme koje nikad ne radi izgleda pokvareno. |
| 10 | **Not recommended to sell**: podloga = blaga tinta **sljedeće sezone** (kao bedž rezerve), samo boostovi → tinta sezone boosta. Disk s katancem (`icon_reserved`). Podnaslov `Kept for boosts and the next season.` Iznad: razmak 28 px + linija 2 px (INK 15 %). | Brief §3.2. |
| 11 | **Čip rezerve**: ime / bedž `Kept · 12 / 40` (postojeći) / red cilja `for Frost Orchard` (34 px). **Bez pilula broja i cijene.** Cilj: ime sezone kad je čuva sezona, inače ime boosta, a za 2+ boosta `Boosts`. | U 315 px tijela čipa ne staju bedž, cilj i dvije pilule. Broj je već u bedžu, a cijena se vidi u Trade baru kad se čip izabere. Čip bez cijene i izgleda „ne za prodaju“. |
| 12 | **Čip viška** = današnji čip cvijeta: broj = višak, cijena po komadu. Sortiranje: vrijednost (zlatne prve), pa ime. | Brief §3.2. |
| 13 | **Skok izbora**: tap na donji čip dok gore ima viška iste vrste → izbor ide na gornji čip. Lista se pomakne do njega (0,18 s), čip skoči 1 → 1,06 → 1 (0,24 s, sinus) uz bijeli bljesak 45 % → 0 (0,24 s). Reduce motion: samo izbor i pomak liste. | Brief §3.1, ≤ 0,3 s. |
| 14 | **Prodaja**: prvo troši višak. Kad višak padne na 0, gornji čip nestane, a izbor prelazi na čip rezerve iste vrste: Trade pokaže „Kept“ granicu (postojeće stanje `holdstop`), tap prodaje dalje uz rozo upozorenje. | Brief §2 (meka granica). |
| 15 | **Seeds zaglavlje**: neutralna krem podloga (kao neaktivan tab), mint disk s oznakom „mergeable“, naslov `Not recommended to sell`, podnaslov `Seeds merge into flowers in the Arena — sell only when the bag is full.` (2 reda). | Brief §3.3; mint oznaka već znači „spoji u Areni“. |
| 16 | **Potvrda Sell all extra** (PopupModal, decision): naslov `Sell all extra?`, red `12 flowers · 3 kinds`, velik red `+1,240` s novčićem, napomena `Kept flowers and seeds stay.`, dugmad `Cancel` (secondary) i `Sell` (primary, novčić). Tap van modala = Cancel. | Brief §3.5; napomena smiruje igrača da rezerva ostaje. |
| 17 | **Poslije prodaje**: do 6 novčića leti od dugmeta do coin chipa (razmak 0,06 s), zvuk `coin`; gornja sekcija prelazi u prazno stanje; izbor ide na prvi čip rezerve. | Brief §3.5. |
| 18 | **Kad tačka gori** („samo novi višak“, odluka vlasnika): save pamti `camp_flowers_seen = {vrsta: višak kad je viđen}`. Tačka gori kad neka vrsta ima više viška nego što je viđeno. Otvaranje taba Flowers (ili Camp s već otvorenim Flowers, ili Sell all) upiše trenutni višak. Kad višak padne (prodaja, boost), zapamćeni broj se spusti, pa sljedeći rast opet upali tačku. | Brief §3.4. |
| 19 | Duh čip (cvijeta nema, boost ga traži) stoji na vrhu sekcije **Not recommended to sell**, jer to cvijeće boost čuva. | Ranije je stajao na vrhu liste. |
| 20 | Lekcije: `camp_flowers` → nova lekcija **`camp_sell`** (2–3 kartice), pa je vide i igrači koji su vidjeli staru; `camp_seeds` dobija novi tekst o čuvanju sjemena i o tački. | T13; stari tekst opisuje stari Camp. |
| 21 | Broj na tabu Flowers = broj **vrsta** (vrsta u obje sekcije se broji jednom). | Isti broj kao prije podjele; igrač broji cvijeće, ne čipove. |
| 22 | Zadani izbor pri otvaranju Flowers = prvi čip viška; bez viška prvi čip rezerve. | Trade bar odmah nudi ono što se smije prodati. |
| 23 | Rezerva boostova važi za **sve otključane sezone**, bez obzira na otvoreno polje (ranije: samo sezona sheeta). `camp_boost_reserve_smoke` § 8 provjerava novo pravilo. | Brief §3.1 (odluka vlasnika 2026-12-21). |
| 24 | Dno liste dobija razmak 12 px (`ListBottomPad`), da zadnji red čipova ne dodiruje Trade bar. | Sitnica viđena na slikama. |
| 25 | Slike za vlasnika: hub u **SubViewport** (1080 × 1920 i 1080 × 2400), a prozor igre je samo nosač: skripta ga sama pomjeri **van ekrana** (`window_set_position(-12000, -12000)`, 64 × 64, bez fokusa), jer `--position` s negativnim brojem Windows vrati na (0, 0) (vidi Rezultat). Svjetlucanje se za slike zamrzne na 3 trenutka pojasa (`CampTabNotify.freeze_at`). | Vlasnik nije tražio prozor igre; slike moraju pokazati stvarno crtanje (shader, fontovi). |

### Tekstovi (EN, u igri)

| Ključ | Tekst |
|---|---|
| Zaglavlje gore | `Recommended to sell` · `Extra flowers — sell for coins.` |
| Dugme | `Sell all extra` · `+N coins` |
| Prazno gore | `Nothing extra right now.` |
| Zaglavlje dole | `Not recommended to sell` · `Kept for boosts and the next season.` |
| Seeds | `Not recommended to sell` · `Seeds merge into flowers in the Arena — sell only when the bag is full.` |
| Cilj čipa | `for Frost Orchard` · `for Magnet` · `for Boosts` |
| Modal | `Sell all extra?` · `N flowers · K kinds` · `+N` · `Kept flowers and seeds stay.` · `Cancel` · `Sell` |
| `camp_sell` | 1 `Sell these` — `Extra flowers sit on top. Sell them for coins.` · 2 `Kept safe` — `Flowers below are kept for Boosts and the next season.` · 3 `Sell all` — `Sell every extra flower in one tap. Kept ones stay.` |
| `camp_seeds` | 1 `Your seeds` — `Seeds from your runs land here. Keep them for the Arena.` · 3 `Flowers tab` — `A red dot means new extra flowers to sell.` (kad tačka gori), inače `Crystal flowers you make are on the Flowers tab.` |

## Koraci implementacije

1. `scripts/economy/flower_extra_domain.gd` (novo) + GameState: `flower_reserve_map()`, `flower_extra(type)`, `flower_kept(type)`, `flower_extra_entries()`, `flower_kept_entries()`, `flower_extra_totals()`, `sell_all_flower_extra()`, `has_new_flower_extra()`, `mark_flower_extra_seen()`; save ključ `camp_flowers_seen`.
2. `UiCamp`: tokeni (boje, mjere, tajming, tekstovi) i stilovi zaglavlja, tačke, dugmeta.
3. `camp_section_header.gd` (novo), `camp_tab_notify.gd` (novo, shader tačke i pojasa).
4. `camp_stash_chip.gd`: režim rezerve (red cilja, bez pilula), `play_jump()`.
5. `camp_stash_tab.gd`: tačka + svjetlucanje; `camp_controller.gd`: sekcije, dva grida, izbor po sekciji, skok, Sell all + modal + let novčića, tačka, označavanje viđenog.
6. `hub_tab.gd`: `set_badge_dot()`; `meta_hub_controller._refresh_tab_badges()`.
7. `guide_hub.gd`: `camp_sell`, novi tekst `camp_seeds`.
8. Testovi, slike, FPS, dokumentacija.

## Save i migracija

- Novi opcioni ključ `camp_flowers_seen: {type_id: int}` (bez `SAVE_VERSION`). Stari save ga nema → sav sadašnji višak je „nov“, tačka se upali jednom.
- Rezerva se ne snima (računa se iz stasha, sezona i nivoa boostova).

## Testovi

- **GUT** `test/unit/test_flower_extra.gd`: pravilo viška (sezona, boostovi svih otključanih sezona, zbir za istu vrstu), Sell all extra (zbir coina, rezerva i Seeds netaknuti, prazno = 0), pravilo tačke (nov višak, viđen, rast, pad pa rast, save krug).
- **Smoke** `camp_sell_sections_smoke.gd`: sva stanja iz brief §7 (split, jump, reserve_sell, nothing_extra, no_reserve, seeds_header, seeds_active_dot, sell_all_confirm, sell_all_done), footer tačka, Reduce motion, 16:9 i 20:9 bez preklapanja.
- Postojeći: svi `camp_*`, `boost_missing_to_camp`, `guide_smoke`, `guide_tap_through`, `fixes_1016`, `rarity_colors_camp`, `loot_camp_nav`, `hub_*`.
- FPS: `perf_suite_bench` Camp / hub / home, staro (HEAD) prema novom; posebno svjetlucanje (tačka upaljena) prema Reduce motion; `camp_trade_bench` (trošak `refresh_top_bar` po trejdu).
- Slike: `camp_sell_capture.gd` (SubViewport, prozor van ekrana) → `docs/06-production/build-21/P10-slike/` (ne commitati); screen-matrix 16:9 i 20:9.

## Rizici

- Rezerva svih sezona zaključa više cvijeća nego ranije → Recommended manji. Ublažava: samo **sljedeći** nivo po boostu.
- Dva čipa iste vrste: izbor mora pamtiti sekciju; testovi koji čitaju `_selected_crystal_type` ostaju (vrsta), dodaje se `_selected_crystal_kept`.
- `refresh_top_bar` 10× u sekundi: keš mape; mjeri se benchom.

## Kriterij „gotovo“

- Sva stanja iz §7 rade i imaju sliku; GUT i smokeovi zeleni; FPS bez regresije; slike u `P10-slike/`; commit. P13 tek kad vlasnik vidi slike.

## Rezultat

**2026-12-22 — urađeno bez CD paketa, čeka da vlasnik pogleda slike (P13 tek poslije toga).**

**Kod**
- Novo: `scripts/economy/flower_extra_domain.gd` (pravilo viška, Sell all, tačka „samo novi višak", save `camp_flowers_seen`), `scripts/camp/camp_section_header.gd`, `scripts/camp/camp_tab_notify.gd` (shader tačke + pojasa, `freeze_at` za slike).
- Izmijenjeno: `game_state.gd` (fasade), `crystal_stash.gd` (`take_many`), `ui_camp.gd` (tokeni, tekstovi, stilovi), `camp_controller.gd` (sekcije, dva grida, izbor po sekciji, skok, Sell all + modal + novčići, tačka, rezerva iz GameState), `camp_stash_chip.gd` (čip rezerve „for X", skok), `camp_stash_tab.gd` (tačka), `hub_tab.gd` + `meta_hub_controller.gd` (tačka u footeru), `guide_hub.gd` (T13: `camp_sell`, novi `camp_seeds`).

**Testovi**
- GUT 196 / 196 (12 novih u `test_flower_extra.gd`: sezona, boostovi svih otključanih sezona, zbir sezona + boost, redoslijed, Sell all nikad ne dira rezervu ni Seeds, prazan Sell all, tačka nov / viđen / rast / pad, save krug, stari save).
- Novi `camp_sell_sections_smoke` — sva stanja iz brief §7, footer tačka (i s Home ekrana, poravnata s Journal pilulom), Reduce motion, potvrda / Cancel / scrim / Sell.
- Prilagođeni stari testovi (provjeravali su jednu listu): `camp_crystal_select`, `camp_boost_reserve` (§ 8 sad provjerava rezervu svih otključanih sezona), `camp_hold_floor`, `camp_layout`, `boost_missing_to_camp`, `fixes_1016`, `rarity_colors_camp`, `guide_smoke` (`camp_sell`), `CampSmokeUtil.chip_error` (čip rezerve bez pilula).
- Cijeli smoke-all (čist save, 3 radnika): **127 / 127 OK** (11,3 min).

**FPS** (`perf_suite_bench`, SubViewport 1080 × 1920, bez vsynca, 2 kruga, staro = HEAD fajlovi, isti novi scenariji na oba; prosjek ms po frejmu)

| Scenarij | Staro | Novo | Napomena |
|---|---|---|---|
| `camp_dot_idle` (Seeds, Flowers tačka + pojas) | 5,35 | 5,60 | shader: +0,1–0,25 ms, GPU +0,1 ms |
| `camp_dot_idle_rm` (Reduce motion) | 5,39 | 5,48 | tačka bez pokreta |
| `camp_flowers_scroll` (2 sekcije, skrol) | 9,51 | 9,84 | 3 zaglavlja + drugi grid; p95 isti (11,1) |
| `camp_flower_trade_hold` (držanje Trade na cvijetu) | 10,54 | **7,53** | brže: mapa rezerve se kešira (ranije se gradila na svaki trejd) |
| `camp_chip_taps`, `hub_*`, `home_*` | — | — | u šumu (±0,3 ms) |

Svjetlucanje se ne vidi u FPS-u (manje od razlike između dva kruga istog builda).

**Slike** — `docs/06-production/build-21/P10-slike/` (nisu u gitu): `flowers_split`, `flowers_jump_0_before` / `_1_pop` / `_2_end`, `flowers_reserve_sell`, `flowers_nothing_extra`, `flowers_no_reserve`, `seeds_header`, `seeds_active_dot_1` / `_2` / `_3` (3 kadra pojasa), `seeds_active_dot_rm`, `sell_all_confirm`, `sell_all_done_1_coins` / `_2`, `footer_camp_dot` (Home, Journal „3" + tačka na Campu) — sve 1080 × 1920; `flowers_split`, `seeds_header`, `seeds_active_dot_1–3` i na 1080 × 2400. Sva stanja su snimljena i na 1080 × 2400 (provjera 20:9 bez preklapanja), u owner folder su kopirane samo tražene.

**Prozor igre:** `--position -4000,-4000` Windows vrati na (0, 0), pa je mali prozor (270 × 480) kratko stajao u gornjem lijevom uglu tokom prvog snimanja, a prozor bencha tokom A/B mjerenja (~10 min). Popravka: skripta slika sama pomjeri prozor (`window_set_position(-12000, -12000)`, 64 × 64, bez fokusa) — ostala snimanja su van ekrana. Puni `screen-matrix.ps1` (otvara prozor na ekranu) nije pokretan; 16:9 i 20:9 za Camp i footer su iz SubViewporta.

**Ostaje:** vlasnik gleda slike → P13 (AAB) ili izmjene.

## Povezano

- [[plan-build-21]] · [[camp-sell-cd-brief]] · [[plan-fix-tel-10]] § 10b, g4 · [[analiza-tutorijala]] T13 · [[_index|← Produkcija]]
