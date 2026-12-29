---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, build-25, festival, liveops, E5, plan]
povezano:
  - dizajn-build-25
  - journal
  - plan-ugradnje
  - fps-budzet-godot
  - design-pillars
  - scope-i-granice
  - CHECKPOINT
ai_sažetak: "Plan Bloom festivala (E5) za build 25 (2026-12-29, bez koda igre): ugradnja po fajlovima na novi Journal (U4) i Shop · Looks (U2), podaci u game/data/festival (kalendar 18. 3. – 7. 4., spawn 40 s pa 50–70 s, sreća ×0,25, nagrade 2/4/6), 25 SVG-ova (6 cvjetova × T1–T3, vijenac, 3 ikone nagrada, medaljon, ukras, scena strane) uvezeno i provjereno u Godotu, testovi, FPS pravila, koraci po danima do 18. 3., rizici, Pillar 2 OK; 15 pitanja iz § 0.2 s odlukama (Q1 i Q7 čekaju vlasnika) i 5 novih."
---

# Bloom festival (E5) — plan za build 25

> **2026-12-29, sesija „festival E5“.** Pripremljeno unaprijed za build **poslije** sljedećeg. Kod igre
> nije diran, jer se Journal i Shop sada redizajniraju na drugim granama. Na ovoj grani su plan,
> podaci i grafika.
>
> **Izvori:** [[dizajn-build-25]] § 0.2, § 0.3, § 4.1, § 7 (grana `origin/cloud/design-b25`, `f0ad5a6`) ·
> novi Journal [[journal]] i `design/ui-redesign/journal/spec.md` (grana `claude/mock-journal-b1da3d`) ·
> `vizuelni-jezik.md` i `pokret-i-zvuk.md` (`claude/ui-kit-f5144a`) · [[plan-ugradnje]]
> (`claude/redesign-port-plan-cdd1d0`) · [[fps-budzet-godot]] § 9 (`claude/redesign-godot-perf-15636b`) ·
> art pravila `design/ui-redesign/art/README.md` (`claude/ui-art-0421fe`) i dijelovi Journala
> (`claude/ui-capture-b98683`).
>
> **Linije u kodu** su s grane `claude/next-build-integration-88396f`, commit `95330e1` (build 24 +
> talas 0 redizajna). Poslije redizajna se pomjere; imena funkcija ostaju.

---

## 0. Ukratko

| Šta | Gdje | Stanje |
|---|---|---|
| Plan (ovaj dokument) | `docs/06-production/build-25/festival-plan.md` | gotovo |
| Podaci festivala (kalendar, pravila, nagrade, tekstovi EN) | `game/data/festival/festival.json` | prijedlog, igra ga još ne čita |
| Red sezone, kit i bilješke za 6 cvjetova | `game/data/festival/season.json` | prijedlog; u koraku P2 ide u `seasons.json`, `seasons_kit.json`, `flower_notes.json` |
| 3 izgleda nagrade (stavke za katalog) | `game/data/festival/cosmetics.json` | prijedlog; u koraku P2 ide u `data/cosmetics/cosmetics.json` |
| 6 cvjetova × T1 / T2 / T3 | `game/assets/sprites/flowers/fest_*_t{1,2,3}.svg` + `.import` | gotovo, uvezeno, provjereno u Godotu |
| Vijenac latica, 3 ikone nagrada, medaljon, ukras zaglavlja, scena strane | `game/assets/festival/*.svg` + `.import` | gotovo, uvezeno, provjereno u Godotu |
| Generator grafike | `scripts/art/festival_gen.py` | gotovo |
| Pregledna slika | `docs/06-production/build-25/festival-slike/pregled.png` | gotovo |

**Najvažnije za onog ko kodira:**
- Festival je **sezona vrste `event`**. Danas `SeasonDef.from_dict` svaku nepoznatu vrstu pretvori u `free`
  (`scripts/seasons/season_def.gd:39`). Zato red sezone **ne ide** u `seasons.json` prije koda za
  `KIND_EVENT`. Do tada stoji u `data/festival/season.json`, koji igra ne čita.
- Vreća, Arena i stash rade samo s vrstama **aktivne sezone** (`in_active_season`,
  `scripts/autoload/game_state.gd:1954`). Festivalska sjemenka se skuplja u bilo kojoj sezoni, pa
  `in_active_season` mora pustiti festivalske vrste. To je najrizičnija izmjena (§ 3.3).
- Strana festivala ide na **novi Journal** (paket U4). Plan ugradnje već kaže da se stranica festivala
  pojavi „samo ako postoje podaci“ ([[plan-ugradnje]] § 9). Ovaj plan daje te podatke i ugovor (§ 3.6).
- Nagrade su samo izgled. Igrač ništa ne gubi: napredak ostaje, propušten izgled se poslije kupi za
  coine, cvjetovi se vrate iduće godine (§ 9).

---

## 1. Pitanja za vlasnika (§ 0.2 dizajna) i odluke

Gdje je preporuka jasna, ovdje je zapisana kao **odluka**, a podaci na ovoj grani je već prate. Dvije
stavke traže tvoj odgovor ili tvoj korak.

| # | Pitanje | Preporuka | Status |
|---|---|---|---|
| Q1 | Odobravaš li top 10 kao build 25? | Da. Festival ima fiksan datum, pa build 25 mora biti u produkciji do ~8. 3. 2027. | **Treba tvoj odgovor** (odobrenje cijelog builda) |
| Q2 | Festival 21 dan, 18. 3. – 7. 4., svake godine iste sedmice, ime bez „Spring“? | Da. Na jugu je tada jesen, pa nigdje „Spring“, ni u bilješkama cvjetova. | **Odluka: da** (`festival.json` → `calendar`; bilješka Crown Bloom kaže „every year“, ne „every spring“) |
| Q3 | Nagrade: 3 izgleda na 2 / 4 / 6 uzgojenih festivalskih cvjetova? | Da: Festival Album (okvir Albuma), Petal Meadow (nijansa livade), Flower Crown (Pip skin). Imena su iz mockupa Journala. | **Odluka: da** (`festival.json` → `rewards`, `cosmetics.json`) |
| Q4 | Poslije festivala: propušten izgled u Shopu za 1200 / 1500 / 2500 C, oznaka „Festival“, bez „limited“? | Da. Cijene su iste kao slični izgledi danas (Pressed Petals 1200, Moonbeam 1500, skinovi 2500). | **Odluka: da** (`shop.visible_from = 2027-04-08`) |
| Q5 | Festivalski cvjetovi se ne prodaju u Campu i ne daju coine? | Da. Dopuna: ni nagrada Journala za novi ★3 (30 / 60 / 120 C) ne važi za festivalske cvjetove; na kartici piše „Counts toward festival looks“. | **Odluka: da** (`festival.json` → `economy`) |
| Q6 | Blaga sreća: vrsta koju igrač već ima pada 4× rjeđe? | Da. Bez nje casual igrač (15 min) završi u 83 % slučajeva, s njom u 100 % ([[dizajn-build-25]] § 7.2). | **Odluka: da** (`luck_owned_mult = 0.25`) |
| Q7 | Play kartica eventa (Time-limited event): šalješ je ti oko 4. 3.? | Da. Najranije 17. 1. (60 dana prije), preporuka 4. 3. (≥ 4 dana prije, a poslije slanja nema izmjena). Treba slika 1920 × 1080 bez teksta i kvadratna slika (CD). Kartica Major update za sljedeći build ne smije trajati preko 17. 3. (jedna kartica u isto vrijeme). | **Treba tvoj korak** (Play Console je tvoj nalog) |
| Q8 | Dijeljenje slike kroz naš `MeadowNotify` plugin? | Da. Jedan AAR manje; ime plugina ostaje. | **Odluka: da** (nije festival, stavka #2) |
| Q9 | Play Games: brojači u buildu 25, plugin u buildu 26? | Da. | **Odluka: da** |
| Q10 | Korpa s 3 pregrade (Frost Orchard, Lantern Meadow), +20 % po vrsti? | Da. Simulacija: tempo sezona −2…+2 %. Festivalske vrste **ne idu** u korpu (`basket_candidate: false`). | **Odluka: da** |
| Q11 | Pipov sedmični dnevnik samo ako je igrač prošle sedmice igrao? | Da, bez nagrade i bez poređenja. | **Odluka: da** |
| Q12 | 9. sezona u buildu 26? | Da. Festival drži art i Play karticu do 7. 4. | **Odluka: da** |
| Q13 | Prevod: prvo njemački listing? | Da. Festivalski tekstovi su zato svi u `festival.json` (lako za prevod kasnije). | **Odluka: da** |
| Q14 | B3 vrijeme, B4 krtica, H1 lisica na build 26+? | Da. | **Odluka: da** |
| Q15 | J2 dva rewarded mjesta samo uz ≥ 70 % popunjenosti? | Da, samo uz podatke. Festival nema nijednu reklamu. | **Odluka: da** |

**Nova pitanja (nastala pri pripremi festivala):**

| # | Pitanje | Preporuka | Status |
|---|---|---|---|
| F1 | Imena 6 cvjetova: Ribbon Bell, Confetti Daisy, Lantern Tuft, Garland Rose, Parade Tulip, Crown Bloom (iz mockupa Journala)? | Zadržati. `display_name` se može mijenjati bilo kad; mijenja se samo `id`, a on mora ostati isti zbog savea. „Lantern Tuft“ zvuči slično kao Lantern Meadow; ako smeta, „Pompom Tuft“. | **Odluka: zadržati** |
| F2 | ★3 napravljen **poslije** 7. 4. od sjemenki koje su ostale u vreći: broji li se za nagrade? | Da. Sjemenke ostaju, spajaju se bilo kad, i nagrada stiže. To je još jedan način da se ništa ne izgubi. | **Odluka: da** |
| F3 | Flower Crown je Pip **skin** (kao Lantern Pip), a ne dodatak preko drugog skina? | Da. Slot za dodatke ne postoji; to bi bio novi sistem. | **Odluka: da** |
| F4 | Grafika s ove grane je konačna, a CD crta samo ono što fali (Pip s vijencem na rigu, dijelovi okvira, Play slike)? | Da. Štedi oko 2 sedmice CD rada. CD može nacrtati cvjetove ponovo ako želiš drugi izgled. | **Treba tvoj odgovor** (izgled je tvoja odluka) |
| F5 | Test festivala na telefonu: mijenjaš datum na telefonu (npr. na 18. 3.) umjesto skrivenog menija? | Da. Festival se namjerno ne brani od pomjerenog sata (samo izgled), pa je to najlakši test bez dodatnog koda. | **Odluka: da** |

---

## 2. Pravila festivala (brojevi su u podacima)

Sve konstante su u `game/data/festival/festival.json`, ne u UI ni u domeni.

| Pravilo | Vrijednost | Ključ |
|---|---|---|
| Prozor | 18. 3. – 7. 4., lokalni datum, oba dana uključena, svake godine od 2027. | `calendar.start`, `end`, `every_year`, `first_year` |
| Najava | 7 dana prije: red `Bloom Festival — from Mar 18` u Seasons (sadržaj Journala), ništa više | `calendar.announce_days`, `texts.announce_row` |
| Faze | `off` → `before` (11. – 17. 3.) → `active` (18. 3. – 7. 4.) → `after` (od 8. 4. do najave iduće godine, samo za igrača koji ima bar jedan festivalski cvijet) | `phases`, `calendar.after_until`, `after_needs_festival_bloom` |
| Prva sjemenka | 40 s vremena runa | `spawn.first_sec` |
| Sljedeće | svakih 50–70 s (slučajno) | `spawn.gap_sec` |
| Sjemenka je | **dodatna**: ne zamjenjuje pickup i ne mijenja šansu ostalih | `spawn.extra_seed` |
| Težine | ★1 × 1,0 · ★2 × 0,8 · ★3 × 0,6 (3 + 2 + 1 vrste) | `spawn.rarity_weight` |
| Blaga sreća | vrsta koju igrač „ima“ (★3 ili ≥ 4 sjemenke u vreći) × 0,25 | `spawn.luck_owned_mult`, `owned_if_*` |
| Gdje | sve sezone (i plaćene teme), leveli i Endless; ne u prva 2 runa (tutorijal) | `spawn.all_seasons`, `modes`, `skip_first_runs` |
| Staza | slobodna staza, bez grma i prepreke u blizini (kao garantovano sjeme prvog runa) | `spawn.lane_rule` |
| Kraj | kad igrač ima 6 / 6, sjemenke mu više ne padaju | `spawn.stop_when_page_complete` |
| Nagrade | 2 → Festival Album · 4 → Petal Meadow · 6 → Flower Crown, svaka tačno jednom | `rewards` |
| Ekonomija | 0 coina po sjemenci, ne prodaje se u Campu, Journal ★3 daje 0 C, nije sjemenka sedmice, nije u korpi | `economy` |
| Shop | izgled koji igrač nema: od 8. 4. 2027 za coine, oznaka `Festival` | `shop` + `cosmetics.json` |
| Pomjeren sat | ne branimo se (samo izgled) | `calendar.clock_rollback_guard: false` |

**Ako build 25 kasni**, datumi u podacima se ne pomjeraju. Festival tada traje kraće, a igrač i dalje
ništa ne gubi: ostale sjemenke se spajaju i poslije, a izgled je u Shopu.

---

## 3. Plan ugradnje po fajlovima

**Redoslijed.** Build 25 kreće od sljedećeg builda (b23 + b24 + optimizacije + redizajn). Dijelovi
3.1–3.5 i 3.9–3.11 ne zavise od redizajna. Dio 3.6 (Journal) čeka da paket **U4** bude spojen, a 3.8
(Shop · Looks) paket **U2**. Mapa vlasništva fajlova iz [[plan-ugradnje]] § 5 važi i ovdje: festival
dira fajlove redizajna tek kad je njihov paket spojen na master.

### 3.1 Domena festivala

**Novo:** `scripts/economy/festival.gd`, `class_name FestivalDomain`, u vlasništvu GameStatea kao
`festival`. Obrazac je `WeeklySeedDomain` (`scripts/economy/weekly_seed.gd:1-70`): `SAVE_KEY`,
`apply_from_save`, `to_save_dict`, `today()` s `debug_date`, `active` za testove.

| Šta | Kako |
|---|---|
| Učitavanje podataka | `res://data/festival/festival.json` kroz `FileAccess` + `JSON.parse_string`, kao `SeasonCatalog._ensure_loaded` (`scripts/seasons/season_catalog.gd:55-75`). Jednom, statički keš. |
| Spajanje u GameState | `festival = FestivalDomain.new(self)` pored `weekly_seed` (`game_state.gd:414`), `data.merge(festival.to_save_dict())` pored `:788`, `festival.apply_from_save(data)` u `_apply_save_dict` (`:1109`). |
| API | `phase() -> String`, `is_active()`, `day_index() -> int` (1–21), `window(year) -> Dictionary`, `date_text(which) -> String` („Mar 18“), `grown_count() -> int`, `is_grown(type_id)`, `reward_rows() -> Array` (at, id, title, icon, owned), `page_complete()`, `pick_seed_type(rng) -> String`, `on_t3(type_id) -> Dictionary` ({first, gift_id}), `shop_visible(item_id) -> bool`, `consume_seen(flag) -> bool`. |
| Uzgojeno | **Ne čuva se posebno.** Izvodi se iz postojećeg `collection_kept_tiers[type] >= 3` (jedan izvor istine, ne može se razići). |
| Nagrade | `on_t3` i provjera pri učitavanju: za svaki red `rewards` gdje je `grown_count() >= at` a `id` nije u `gifts` → `cosmetics.grant_gift(id, "festival")`, upiši u `gifts`. Tako i stari ★3 (npr. poslije restore-a) daju nagradu tačno jednom. |
| Izbor vrste | težina = `rarity_weight[rarity]` × (`luck_owned_mult` ako igrač vrstu „ima“). Vrste koje već imaju ★3 i dalje mogu pasti (×0,25), da sjemenke ne prestanu dok strana nije puna. |

### 3.2 Kalendar

- Datum: `today()` vraća lokalni `YYYY-MM-DD` (isto kao `weekly_seed.gd:62-66`). Dev sat: `debug_date`, a smoke ga
  postavlja i kroz okruženje `MM_FEST_DATE`.
- `window(year)` = `{start: year-03-18, end: year-04-07}`; faza za datum `d`:
  - `active` ako je `start ≤ d ≤ end`;
  - `before` ako je `start − 7 ≤ d < start`;
  - `after` ako je `d` poslije kraja zadnjeg festivala (ove ili prošle godine) i prije sljedeće najave,
    a igrač ima bar jedan festivalski cvijet u `discovered_blooms`. Tako stranica i cvjetovi igrača ostaju
    vidljivi cijelu godinu („Your collection stays“), a igrač koji je počeo igrati u junu ne vidi praznu
    festivalsku stranicu;
  - `off` sve ostalo. Prije 11. 3. 2027 (`first_year`) je uvijek `off`.
- Poređenje kao string `YYYY-MM-DD` (leksikografski = hronološki), bez vremenskih zona i bez Unix vremena.
- Prelaz godine: `after` traje i preko 1. 1. (gleda se kraj prošlogodišnjeg festivala) do 10. 3.; test to pokriva.

### 3.3 Sezona vrste `event` i katalog

| Fajl | Izmjena |
|---|---|
| `scripts/seasons/season_def.gd:6-7, 39` | `const KIND_EVENT := "event"`, `is_event()`; `from_dict`: `event` ostaje `event` (danas sve što nije `paid` postaje `free`). `order` za event se ne koristi u nizu besplatnih. |
| `scripts/seasons/season_catalog.gd:19-42` | `event_defs()`; `free_defs_sorted()` i `paid_defs()` već filtriraju po vrsti, ostaju 4 + 4. |
| `scripts/seasons/seed_catalog.gd:31-95` | `is_event_type(type_id)` (keš pri gradnji). |
| `data/seasons/seasons.json`, `seasons_kit.json`, `data/journal/flower_notes.json` | sadržaj iz `data/festival/season.json` (`seasons_row`, `kit`, `notes`); zatim se `season.json` briše. |
| `scripts/autoload/game_state.gd:1544-1553` (`is_seed_type_unlocked`) | festivalska vrsta je „otključana“ dok traje festival ili ako je igrač već otkrio (`discovered_blooms`). Danas bi išla na `is_season_playable("bloom_festival")` = false. |
| `scripts/autoload/game_state.gd:1954-1955` (`in_active_season`) | **`return season_of_type(t) == active_season_id or SeedCatalog.is_event_type(t)`**. Time festivalske sjemenke idu u Arenu, stash i vreću u svakoj sezoni. Ovo dira `active_season_bag` (`:1959`), sipanje Arene (`scripts/economy/arena.gd:223-225`), `:1518`, `:1971`, `:1979`, `:2905`, `:3393`, `:3555` i `flower_extra_domain.gd:266`. Svako mjesto dobija test (§ 5). |
| `scripts/economy/weekly_seed.gd:104-114, 138-142` | `candidates` i `week_seeds` preskaču event sezone i vrste. |
| `scripts/ui/season_stage.gd:1193` (`_detect_fresh`) | preskače event (inače bi festival izgledao kao „nova sezona“ s karticom i toastom). |
| `scripts/visual/flower_assets.gd:44-45` (`prefetch_rosters`) | festivalske teksture samo kad je faza `active` (pravilo 16 FPS-a: prvo crtanje unaprijed). |
| Home polje (13 mjesta), trofej sezone, livada u Journalu | koriste roster aktivne sezone; event sezona nema polje, livadu ni pečat „Complete“. `get_collection_journal_entries` (`game_state.gd:2080-2085`): festivalski ★3 ulaze u „blooms kept“ zaglavlja Journala samo u fazi `active` i `after` (spec Journala § 2.1). |
| Korpa (`get_unlocked_loadout_types_for_season`, `:1481`) | festivalske vrste se ne nude u korpi. |

### 3.4 Sjemenke u runu

| Fajl | Izmjena |
|---|---|
| `scripts/run/run_controller.gd:156, 373, 398` | novo stanje: `_fest_next_sec: float`, `_fest_rng`; postavi se pri startu runa ako `GameState.festival.is_active()`, strana nije puna i igrač je prošao prva 2 runa. |
| `scripts/run/run_controller.gd:526` (`_reset_common`) | reset tajmera (i poslije Revivea: nastavlja, ne kreće od 40 s). |
| `scripts/run/run_controller.gd:669-671` | pored garantovanog sjemena: kad `elapsed >= _fest_next_sec` → `_spawn_festival_seed(GameState.festival.pick_seed_type(_fest_rng))`, sljedeće za `randf_range(50, 70)`. |
| `scripts/run/run_controller.gd:1224` | `_spawn_festival_seed(type_id)` = isti izbor staze kao `_spawn_guaranteed_seed`, pa `seed.set_festival(true)`. |
| scena sjemenke (`setup`) | `set_festival(true)` doda **jedan statičan `Sprite2D`** s `res://assets/festival/seed_wreath.svg` ispod sadnice (dijete čvora sjemenke: ide s njim, nema svoj `_process`). Veličina: vijenac ~1,45× halo sjemenke. |
| `scripts/run/pickup_art.gd` / `data/run/pickup_fx.json` | **Za sada ništa.** Ako FPS A/B pokaže trošak drugog batcha, vijenac ide u atlas `pickup_fx_atlas.png` kao region `fest_wreath` (to traži novo pečenje atlasa). |
| skupljanje | postojeći `_on_seed_collected` → vreća. Magnet, Twin i Loot Boost važe; pad na levelu = pola (postojeće pravilo). Vreća nema limit (`seed_bag_domain.gd:37`), pa se sjemenka ne može izgubiti. |
| `GameState.finish_run` (`game_state.gd:2177`) | broji festivalske sjemenke ovog runa za analitiku (`fs`). |

### 3.5 Arena i Camp

| Fajl | Izmjena |
|---|---|
| `scripts/economy/arena.gd:223-225` | sipanje radi samo kroz `in_active_season` (§ 3.3), bez druge izmjene. |
| `scripts/camp/arena_chip_draw.gd` | chip festivalske vrste dobija mali vijenac (ista tekstura, ~0,5 veličine chipa), statičan. Tako se u Areni vidi koje su festivalske. |
| `scripts/camp/merge_arena_controller.gd:1817-1819` | poslije `_try_weekly_bloom` → `_try_festival_bloom(keep.type_id, merged_center)`. |
| `scripts/camp/merge_arena_controller.gd:711-735` | `_try_festival_bloom` po obrascu `_try_weekly_bloom`: prvi ★3 vrste → toast `Festival bloom!`; ako je to 2. / 4. / 6. → toast `New look: {name}!` s ikonom nagrade (`PopupToast.show_text(text, icon)`). Bez leta ikone u header (nova animacija nije potrebna); najviše 2 toasta (O5). |
| `scripts/economy/flower_extra_domain.gd:172-185, 266` | festivalski ★3 se ne nudi za prodaju (`camp_sell: false`). |
| `scripts/autoload/game_state.gd:2060-2070` (`journal_t3_reward`, `claim_journal_t3`) | za festivalsku vrstu nagrada je 0 i nema „čeka nagrada“ stanja. |
| dnevni zadaci, kombo | festivalska spajanja se broje kao i ostala (simulacija: ekonomija ±1 %). |

### 3.6 Journal strana (na novom Journalu, paket U4)

Spec Journala već predviđa festival: kartica festivala, red „Events“, faze before / active / after / off,
`kind: event` + traka nagrada iz podataka (`design/ui-redesign/journal/spec.md` § 3.1, § 3.3, § 4, § 6).
Spec ima `journal_page.gd` u `scripts/ui/`; [[plan-ugradnje]] § 5.2 (noviji) ga stavlja u `scripts/ui/journal/`.
Ovdje važi plan ugradnje.

| Fajl (U4) | Šta festival dodaje |
|---|---|
| `scripts/ui/journal/journal_season_rail.gd` | jezičak festivala: **prvi** dok traje, **zadnji** u fazi `after`, nema ga u `before` i `off`. Emblem: `res://assets/festival/journal_emblem.svg`, boja `#F2899F` (`season.json` → `kit.palette`). |
| `scripts/ui/journal/journal_page.gd` | stranica festivala: scena `journal_header.svg` (veo lijevo, tekst „Festival“ + `page_tagline`, desno T3 Crown Bloom koji crta UI), traka s mjeračem `{n} / 6 grown` (roza), **kartica nagrada** iz `festival.rewards` (ikona, naslov, `Yours` / `{n} grown`, kvačica), ispod `rewards_note`, pa mreža 6 cvjetova. Bez pečata „Complete“ i bez livade (spec § 3.3). Ukras naslova „Festival rewards“: `journal_ornament.svg`. |
| `scripts/ui/journal/journal_contents.gd` | sekcija **Events**: u `before` samo red `Bloom Festival — from Mar 18`; u `active` red s `contents_row` i roza mjeračem; u `after` `Rests until next year`. |
| `scripts/ui/journal/journal_index.gd` (Blooms) | blok festivala kad je faza `active` ili `after`. |
| `scripts/ui/journal/journal_flower_card.gd` | festivalska kartica nema „+60“ pilulu (Journal coini 0); tačkice T1–T3 kao i ostale. |
| `scripts/ui/flower_detail_sheet.gd` | dno: `Counts toward festival looks · {n} / 6`; „gdje se nalazi“: `Found in festival runs, any season`. |
| `scripts/visual/ui_journal.gd` | samo konstante rasporeda; **tekstovi i datumi dolaze iz `festival.json`** (`texts`), ne iz konstanti. |
| `data/journal/flower_notes.json` | 6 bilješki (≤ 70 znakova) iz `season.json` → `notes`. |

**Plan B (ako U4 kasni preko ~12. 2.):** festival kao grupa u starom Journalu. `ui_journal.gd:393`
(`order_seasons`) stavi grupu prvu dok traje i zadnju poslije, a `collection_journal.gd:478`
(`_season_header`) pokaže `page_tagline` i 3 ikone nagrada u jednom redu. To radi bez novog ekrana
([[dizajn-build-25]] § 1.4).

### 3.7 Nagrade (kozmetika)

| Fajl | Izmjena |
|---|---|
| `scripts/economy/cosmetics.gd:79` | nova `grant_gift(cosmetic_id, source)` pored `grant_iap`: `owned[id] = true`, **ne obuče** (igrač bira u Ormaru), označi kao novo, snimi, analitika `look_gift` {id, src}. Ne troši coine. |
| `scripts/monetization/cosmetic_catalog.gd:111-128` | `source: "festival"`: `is_festival_item`, `festival_at`, `tag`; Shop ga vidi tek od `shop.visible_from`. |
| `scripts/economy/cosmetics.gd:157, 173` (`has_new`, `has_new_in_shop`) | festivalska stavka koju Shop još ne pokazuje **ne pali** tačku „new“. Inače bi `catalog_version 4` upalio tačku na Homeu prije festivala. |
| `data/cosmetics/cosmetics.json` | 3 stavke iz `data/festival/cosmetics.json`, `catalog_version` 3 → 4. |
| **Festival Album** (`journal_frame`) | boje okvira su u `look`; `JournalFrameStyle` (U4) treba dijelove okvira `festival` (ugao, traka-oznaka, hrbat, pločica, jezičci) po receptu `gen_journal.py` (ui-capture). `ornament: "bunting"` traži mali dodatak u `album_ornaments.gd`; ako nema vremena, `petals` (postoji). |
| **Petal Meadow** (`meadow_bg`) | samo podaci: `tint [1.06, 0.93, 1.02]` (ruža; razlikuje se od Peach Haze po plavom kanalu). Nema koda. |
| **Flower Crown** (`pip_skin`, `look.skin = "flower_crown"`) | vijenac na Pipovom rigu: `data/pip/skins.json` + overlay u `assets/pip/overlays/`, pa `scripts/sync-svg-src.ps1` i commit `data/svg_src/` (pravilo builda: katalog #63–#65). Ikona nagrade je gotova; overlay na rigu crta CD ili agent (§ 4.2). |

### 3.8 Shop · Looks (redizajn, paket U2)

| Fajl (U2) | Šta festival dodaje |
|---|---|
| `scripts/ui/shop/shop_look_card.gd` | oznaka `Festival` (čip kao „New“, mirna), cijena iz kataloga; ako igrač ima izgled → `Yours`. Nikad „limited“, nikad datum kraja. |
| `scripts/ui/shop/shop_page_looks.gd` / `looks_rail.gd` | festivalske stavke u svojim slotovima (okvir / livada / Pip), po `order`; nevidljive prije `visible_from`. |
| `scripts/ui/shop/look_sheet.gd` | ista pozornica kao ostali izgledi tog slota (Pip bina, snimak runa za nijansu, Album). |

U fazi `active` stavke **nisu** u Shopu (dobijaju se igrom). Od 8. 4. su u Shopu i ostaju zauvijek.

### 3.9 Home vijesti i toastovi

| Fajl | Izmjena |
|---|---|
| `scripts/ui/home_news.gd:16-29` | `const FESTIVAL := "festival"`. |
| `scripts/ui/home_news.gd:37-61` (`reasons`) | `FESTIVAL` dok je faza `active`, tutorijal gotov i igrač nije otvorio stranu festivala ove godine (`seen.page`). |
| Home (prvi ulazak u fazi `active`) | jednom: toast `start_toast` (postojeći PopupToast Homea), `consume_seen("start")`. |
| Home (prvi ulazak u fazi `after`) | jednom: `after_note`, `consume_seen("end")`. |
| zadnji dan, kraj | **ništa**: nema „Last chance“, crvene tačke ni obavijesti (`reminders.gd` / G5 se ne dira). |

### 3.10 Save

Ključ `festival` (opcion, `SAVE_VERSION` ostaje 12, `game_state.gd:120`):

```json
"festival": {"v": 1, "gifts": ["journal_festival"], "seen": {"2027": ["announce", "start", "page"]}}
```

- Stari save bez ključa = ništa viđeno, nijedan poklon. Na prvom učitavanju u fazi `active` / `after`
  provjera nagrada (§ 3.1) da poklone koje igrač „zaslužuje“ iz već uzgojenih ★3.
- Uzgojeno se ne čuva (izvodi se iz `collection_kept_tiers`). Sjemenke i ★3 su u postojećoj vreći i stashu.
- `seen` je po godini, da se 2028. poruke pokažu ponovo.
- Restore s Google backupa (Auto Backup) vrati i `gifts`; `cosmetics.owned` je izvor istine za vlasništvo.

### 3.11 Analitika (v2)

| Fajl | Izmjena |
|---|---|
| `scripts/analytics/analytics_events.gd:141-160` (`check_day`) | u `day` sažetku `fs` (festivalskih sjemenki uzeto taj dan), samo dok je faza `active`. |
| isti fajl | događaj `fest_page` {n: 2 / 4 / 6, d: dan festivala 1–21}. |
| `cosmetics.gd` | `look_gift` {id, src: "festival"}. |
| `scripts/analytics/*` izvještaj | tabela: koliko aktivnih igrača ima 2 / 4 / 6 po danu festivala, medijan `fs` po danu. |

Data safety se ne mijenja (App interactions je već prijavljen).

---

## 4. Grafika

### 4.1 Šta je gotovo (ova grana)

Sve je nacrtano generatorom `scripts/art/festival_gen.py`, **istim receptom kao cvjetovi Country Blooma**
(`scripts/art/flowers_gen.py`; primitivi se učitavaju iz tog fajla, ne kopiraju): debela tamna kontura,
tanke unutrašnje linije, T1 = sadnica, T2 = cvijet, T3 = kristal s facetama i iskrama; složenost raste s
rijetkošću. Pravila art grane važe: `viewBox`, bez rastera, filtera, maski, `<text>`, `<style>` i
`<use>`, gradijenti samo `userSpaceOnUse`, slojevi `<g id="layer-…">`. Generator to provjerava pri
svakom pisanju.

| Fajl | Veličina | Čvorova | Uvoz |
|---|---|---|---|
| `sprites/flowers/fest_ribbon_bell_t1–3.svg` (★1) | 5–10 KB | 27–62 | `svg/scale=2.0` (256 px), kao svi cvjetovi |
| `sprites/flowers/fest_confetti_daisy_t1–3.svg` (★1) | 3–12 KB | 19–78 | isto |
| `sprites/flowers/fest_lantern_tuft_t1–3.svg` (★1) | 3–11 KB | 19–89 | isto |
| `sprites/flowers/fest_garland_rose_t1–3.svg` (★2) | 3–22 KB | 19–141 | isto |
| `sprites/flowers/fest_parade_tulip_t1–3.svg` (★2) | 2–9 KB | 14–48 | isto |
| `sprites/flowers/fest_crown_bloom_t1–3.svg` (★3) | 3–24 KB | 24–159 | isto |
| `festival/seed_wreath.svg` — vijenac latica (sjemenka u runu, chip u Areni); sredina r 64 slobodna | 17 KB | 112 | 2.0 (256 px) |
| `festival/reward_album.svg` — Festival Album | 14 KB | 92 | 2.0 |
| `festival/reward_meadow.svg` — Petal Meadow (nijansa primijenjena kao `modulate`) | 11 KB | 73 | 2.0 |
| `festival/reward_crown.svg` — Flower Crown (pravi Pip iz `pip_hud_classic.svg` + vijenac) | 29 KB | 200 | 2.0 |
| `festival/journal_emblem.svg` — medaljon jezička (recept `headers/<sezona>/emblem.svg`) | 20 KB | 130 | 2.0 (360 px) |
| `festival/journal_ornament.svg` — ukras naslova, mirna sredina x 260–772 | 15 KB | 105 | 1.0 (1032 × 200) |
| `festival/journal_header.svg` — scena strane, 1080 × 312 (104 px u specu); slojevi sky, far, mid, near, rim, fx; desno x 780–1060 slobodno za T3 cvijet koji crta UI; 16:9 reže y 0–72 | 63 KB | 404 | 1.0 |

**Provjera u Godotu (2026-12-29):** headless import, pa skripta koja za svih 25 provjeri
`ResourceLoader.exists`, `load()` ≠ null i da slika nije prazna: `FEST_CHECK bad=0 n=25`. Pregledna slika
`festival-slike/pregled.png` je napravljena iz Godot (ThorVG) rendera, znači tačno kako ih igra crta.
Uvezene teksture zajedno: ~0,6 MB u paketu (SVG izvor se ne pakuje).

![[06-production/build-25/festival-slike/pregled.png]]

Ponovo generisati: `python scripts/art/festival_gen.py`, pa headless import (vidi
[[godot-dev-setup]]) i `svg/scale` kao u tabeli.

### 4.2 Šta još fali (CD paket ili agent, do ~10. 2.)

| Šta | Za | Napomena |
|---|---|---|
| Vijenac na Pipovom rigu (overlay `flower_crown` u svim pogledima: front, back, HUD) | Flower Crown | `assets/pip/overlays`, `data/pip/skins.json`, `sync-svg-src.ps1` + `data/svg_src/` |
| Dijelovi okvira „festival“: ugao, traka-oznaka, hrbat, pločica, jezičci (active / idle / locked) | Festival Album | recept `design/ui-redesign/art/_tools/gen_journal.py` (grana ui-capture); boje u `cosmetics.json` |
| Play slike: 1920 × 1080 bez teksta i kvadratna | Play kartica (Q7) | scena iz `journal_header.svg` je dobra osnova (isti bunting i cvjetovi) |
| (po želji) ukras `bunting` u `album_ornaments.gd` | Festival Album | inače `petals` |

Pravilo projekta za svaki CD paket važi: poslije raspakivanja izmjeriti FPS svake animacije i napisati
izvještaj na bosanskom.

---

## 5. Testovi

**GUT (novi):**
- `test_festival`: faze po datumu (10. 3. `off`, 11. 3. `before`, 17. 3. `before`, 18. 3. `active`,
  7. 4. `active`, 8. 4. `after` s festivalskim cvijetom a `off` bez njega, 1. 1. 2028 i 10. 3. 2028
  `after`, 11. 3. 2028 `before`, 2026 uvijek `off`); `date_text`; izbor vrste
  (težine 1 / 0,8 / 0,6 i sreća ×0,25, 10 000 izvlačenja u ±3 %); nagrade na 2 / 4 / 6 tačno jednom,
  i poslije ponovnog učitavanja; `grant_gift` ne troši coine i ne obuče; F2 (★3 poslije 7. 4. daje
  nagradu); `page_complete` gasi sjemenke; stari save bez ključa; `seen` po godini.
- `test_season_kinds`: `event` nije ni `free` ni `paid`; `free_defs_sorted` i dalje 4, `paid_defs` 4;
  sjemenka sedmice nikad festivalska; korpa nikad festivalska.
- `test_festival_bag`: `in_active_season` pušta festivalsku vrstu u svakoj od 8 sezona; Arena je sipa;
  Camp je ne nudi za prodaju; `journal_t3_reward` = 0; ostale vrste se ponašaju kao prije (isti
  rezultat kao bez festivala za Country Bloom i Ember Fen).
- `test_festival_shop`: prije `visible_from` stavka nije u Shopu i ne pali „new“; poslije je za
  `coin_cost`; ako je igrač ima → „Yours“.

**Smoke (novi, pravi dodir kroz `touch_drive.gd`):**
- `festival_smoke`: dev sat 18. 3.; pravi run (Country Bloom, pa Ember Fen): sjemenka na ~40 s u
  slobodnoj stazi, s vijencem; skupi se → vreća; Arena: sipanje, T3 → `Festival bloom!`; 2 / 6 →
  `New look`, stavka u Ormaru; Journal: jezičak prvi, kartica nagrada; dev sat 8. 4. → poruka jednom,
  jezičak zadnji, izgled u Shopu s oznakom `Festival`.
- `festival_journal_phases_smoke`: 4 faze × stranica / Seasons / Blooms (dio Journal smokeova U4).
- `festival_assets_smoke`: svih 25 asseta `ResourceLoader.exists` + `load` (isti kod kao provjera s ove
  grane); radi i iz exportovanog paketa.

**Postojeći koji moraju ostati zeleni:** `weekly_seed_smoke`, `journal_detail_smoke`,
`season_home_smoke`, `season_ready_smoke`, `camp_*` smokeovi, `ember_fen_smoke`, Journal smokeovi U4,
Shop Looks smokeovi U2, `audio_smoke`, `reduce_motion_smoke`.

**Tekst, dodir, ekran:** `text_clip_audit_smoke` za sve tekstove iz `festival.json` → `texts` (najduži:
`The festival flowers rest until next year. Your collection stays.`); `touch_scroll_journal_smoke` s
festivalskom stranicom (kartica nagrada u skrolu okida na puštanje); `scripts/screen-matrix.ps1` (6
omjera) za stranicu festivala i Shop · Looks; `scripts/phone-like-run.ps1` za run sa sjemenkom.

**Prije uploada:** `scripts/release-check.ps1` → `RELEASE OK` (testovi iz exportovanog paketa hvataju
festivalske teksture i JSON u paketu).

---

## 6. FPS pravila ([[fps-budzet-godot]] § 9)

| Pravilo § 9 | Kako ga festival poštuje |
|---|---|
| 1, 2 — pokret je shader, ne GDScript po frejmu | vijenac je statičan `Sprite2D`, dijete sjemenke (ide s njenim postojećim bobom). Kartice nagrada ne animiraju. Nema novih petlji. |
| 3 — čestice se ne peku u novi sloj | scena strane se peče u **jedan** neprozirni sloj (svih 6 slojeva SVG-a u jednu teksturu). Žive čestice, ako ih Journal hoće, idu kroz `SeasonAmbient` (≤ 12 u baneru, kao druge sezone). |
| 4 — bez `clip_children` | kartica nagrada: zaobljenje kao druge kartice (maske ili `Panel` s `clip_contents`). |
| 5 — ekran ispod je sakriven | detalj festivalskog cvijeta: stranica ispod `visible = false` (kao i ostale). |
| 6, 12 — ništa u frejmu tapa, gradnja po komadima | stranica festivala se gradi kao druge stranice knjige (sljedeća stranica unaprijed, komadi ≤ 2,5 ms). |
| 7 — teksture po ekranu | scena 1080 × 312 i ikone 256 px: Lossless (male); učitane samo dok je Journal / Shop otvoren. |
| 9 — kratki praskovi iz bazena | „New look“ je postojeći PopupToast; let ikone nije uveden. Ako se poslije doda, kroz postojeći `ScatterBurst` bazen. |
| 10 — Reduce motion zaustavlja petlju | festival ne dodaje petlje; toastovi idu kroz `UiMotion` kao i ostali. |
| 11 — mjerenje na telefonu | bench `MM_ONLY=journal_page` sa stranicom festivala i run sa festivalskom sjemenkom; cilj: run **≤ +0,3 ms medijan** prema runu bez festivala ([[dizajn-build-25]] § 1.3), stranica u budžetu U4 (GPU ≤ 5,5 ms, main + CPU rendera ≤ 6 ms na laptopu). |
| 13 — shader je resurs | festival ne pravi shader. |
| 14, 16 — prvo crtanje unaprijed | `seed_wreath` i T1 festivalskih vrsta se učitaju pri startu runa dok je festival aktivan (ne u frejmu kad padne prva sjemenka na 40 s); T3 festivalskih vrsta kroz `FlowerAssets.prefetch` kad Arena krene. |

---

## 7. Koraci po danima do 18. 3. 2027

Festival je stavka #1 builda 25 (koraci P0, P2, P9 i P11 iz [[dizajn-build-25]] § 6). Ostale stavke
builda idu između. Sesije agenata rade i vikendom; vlasnikovi koraci su označeni.

| Datum | Šta | Ko |
|---|---|---|
| **uto 29. 12.** | plan, podaci, grafika (ova grana) | agent ✓ |
| 30. 12. – 8. 1. | odgovori na Q1, Q7, F4 | **vlasnik** |
| do **pet 15. 1.** | CD brief (ili agentski zadatak) za ono što fali (§ 4.2): Pip vijenac na rigu, dijelovi okvira, Play slike | agent → CD |
| ned 17. 1. | najraniji dan za slanje Play kartice (60 dana prije); **ne slati još** | — |
| do ~**9. 2.** | sljedeći build (b23 + b24 + redizajn) u produkciji; U4 i U2 spojeni na master | integracija |
| sri 10. 2. | build 25 počinje: P1 brojači (G7 faza 1) | agent |
| čet 11. 2. | § 3.1 + 3.2 + 3.10: `FestivalDomain`, kalendar, save; GUT `test_festival` (faze, nagrade) | agent |
| pet 12. 2. | § 3.3: `KIND_EVENT`, katalozi, `in_active_season`, filteri; podaci iz `data/festival` premješteni; GUT `test_season_kinds`, `test_festival_bag` | agent |
| sub 13. 2. | § 3.4: spawn u runu, vijenac, preskakanje tutorijala, `fs`; prvi dio `festival_smoke` | agent |
| ned 14. 2. | § 3.5 + 3.7: Arena, Camp, Journal coini 0, `grant_gift`, katalog; GUT `test_festival_shop` | agent |
| pon 15. 2. | § 3.6: stranica festivala na U4 (jezičak, kartica nagrada, Events, Blooms, detalj) | agent |
| uto 16. 2. | § 3.8 + 3.9 + 3.11: Shop · Looks, Home vijest i toastovi, analitika | agent |
| sri 17. 2. | `festival_smoke` do kraja (dev sat 18. 3. i 8. 4.), `festival_journal_phases_smoke`, `text_clip_audit`, `touch_scroll_journal` | agent |
| čet 18. 2. | FPS A/B (run sa sjemenkom, stranica festivala), Reduce motion, `screen-matrix` 6 omjera, `phone-like-run` | agent |
| pet 19. 2. – sub 20. 2. | P9: CD paket (Pip vijenac, okvir) → import, `sync-svg-src`, FPS svake CD animacije + izvještaj | agent |
| ned 21. 2. – čet 25. 2. | ostale stavke builda 25; dan rezerve za festival | agent |
| pet 26. 2. – pon 1. 3. | `release-check.ps1` → `RELEASE OK`, upload na interni test, red u `play-uploads.md` | agent |
| 1. 3. – 2. 3. | test na telefonu: datum telefona na 18. 3. (F5), run, Arena, Journal, Shop; pa na 8. 4. | **vlasnik** |
| uto 2. 3. | prijava za produkciju (pregled zna trajati do 6 dana, kao build 20) | **vlasnik** |
| **čet 4. 3.** | Play kartica eventa poslata (18. 3. – 7. 4.) | **vlasnik** |
| **pon 8. 3.** | build 25 u produkciji (rok) | — |
| čet 11. 3. | najava u Journalu (sama iz podataka) | igra |
| **čet 18. 3.** | **festival počinje** | igra |
| 19. 3. – 20. 3. | prvi podaci `fs` i `fest_page`; Play Console: padovi i ANR | agent |
| čet 25. 3. | sedmični pregled: udio igrača na 2 / 4 / 6 | agent |
| sri 7. 4. | zadnji dan (ništa posebno u igri) | igra |
| čet 8. 4. | izgledi u Shopu, poruka „rest until next year“ | igra |
| ~15. 4. | izvještaj festivala i prijedlog za 2028 (1–2 nova cvijeta, nova strana) | agent |

**Ako kasni:**
- Sljedeći build kasni (U4 nije spojen do ~12. 2.) → plan B za Journal (§ 3.6), ostalo isto.
- Build 25 nije u produkciji do ~15. 3. → festival kraće traje; datumi u podacima se ne mijenjaju.
- Build 25 nije u produkciji do 7. 4. → festival 2027 se ne vidi; isti build pokaže 2028. Izgledi idu
  u Shop od 8. 4. 2027 kao i inače (nikome ništa ne fali, jer niko nije mogao dobiti nagradu).

---

## 8. Rizici

| Rizik | Vjerovatnoća | Posljedica | Šta radimo |
|---|---|---|---|
| Redizajn (U4 / U2) kasni | srednja | strana festivala nema gdje sjesti | plan B u starom Journalu (§ 3.6); Shop stavke tek od 8. 4., ima vremena |
| `event` sezona procuri u niz besplatnih | niska | festival bi bio 5. besplatna sezona | podaci ostaju u `data/festival/` dok `KIND_EVENT` + `test_season_kinds` nisu zeleni |
| `in_active_season` promjena ima nuspojave (vreća, stash, berba, Camp) | srednja | pogrešna sjemenka u Areni ili prodaji | jedan GUT po mjestu poziva (§ 3.3), `camp_*` i Arena smokeovi |
| Pregled na Playu traje duže | srednja | festival počne kasnije | prijava 2. 3., rok 8. 3.; datumi se ne pomjeraju |
| Play kartica Major update za sljedeći build se preklopi | srednja | kartica festivala odbijena | Major update kartica mora završiti do 17. 3. ili se ne koristi |
| Pip vijenac na rigu (overlay) nije u paketu (kao #63–#65) | niska | Flower Crown izgleda kao Classic Pip | `sync-svg-src.ps1`, `release-check` iz paketa, `festival_assets_smoke` |
| Prvi pad sjemenke na 40 s napravi zastoj | niska | trzaj u runu | tekstura vijenca i T1 učitane pri startu runa (pravila 14, 16) |
| Prebrz ili prespor festival | niska | dosada ili frustracija | brojevi iz simulacije (§ 2); `fest_page` po danu; 2028. se podešava samo u podacima |
| Igrač promijeni datum telefona | sigurno (rijetko) | dobije izgled ranije | prihvaćeno: samo izgled, izgled je ionako u Shopu poslije |
| Novi tekst ne stane | niska | odsječen tekst | `text_clip_audit_smoke`, 6 omjera |
| Nove festivalske teksture u buildu prije festivala | — | +0,6 MB u paketu | prihvaćeno; grafika ulazi tek s buildom 25 |

---

## 9. Pillar 2 provjera ([[design-pillars]])

| Pravilo | Festival | OK |
|---|---|---|
| Bez FOMO-a | datumi kao običan tekst; nema odbrojavanja, „ostalo X dana“, „Last chance“, crvene tačke ni push obavijesti za kraj | ✓ |
| Ništa se ne gubi | napredak ostaje; sjemenke se spajaju i poslije 7. 4. i daju nagradu (F2); propušten izgled je u Shopu za coine od 8. 4.; cvjetovi se vrate 2028. | ✓ |
| Ništa ekskluzivno | sva 3 izgleda se poslije mogu kupiti za coine (cijene kao slični izgledi); nijedan nije „limited“ | ✓ |
| Bez plaćanja i reklama | nema IAP-a, ponude, popusta ni reklame vezane za festival; nema ubrzanja za reklamu | ✓ |
| Napredak po runu, ne po danu | nema dnevne prijave, niza dana ni dnevnog limita; ko igra rjeđe, igra kad stigne (21 dan, pa Shop) | ✓ |
| Isto za sve | sve sezone, i besplatne; plaćena tema nije potrebna; ne u tutorijalu (samo prva 2 runa) | ✓ |
| Ekonomija ostaje ista | 0 coina po sjemenci, ne prodaje se u Campu, Journal ★3 = 0 C; simulacija ±1 % | ✓ |
| Pillar 1 (run nije prazniji) | sjemenka je dodatna; ne zamjenjuje pickup ni šansu ostalih | ✓ |

**Zaključak: Pillar 2 OK.**

---

## 10. Red za `scope-i-granice` (upisati tek kad vlasnik odobri build 25, Q1)

Već predložen u [[dizajn-build-25]] § 6. Festival dio: „Bloom festival 18. 3. – 7. 4. svake godine
(festivalske sjemenke u runovima, strana Journala, 3 izgleda kao nagrada na 2 / 4 / 6, poslije u Shopu
za coine; bez odbrojavanja i FOMO poruka) — Pillar 2 OK.“

---

## Povezano

- [[dizajn-build-25]] · [[journal]] · [[plan-ugradnje]] · [[fps-budzet-godot]] · [[design-pillars]]
- [[scope-i-granice]] · [[CHECKPOINT]]
- [[06-production/_index|← Produkcija]]
