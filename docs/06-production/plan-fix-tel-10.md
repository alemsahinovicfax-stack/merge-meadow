---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, plan, polje, kamp, run, reklame, save, build-21]
povezano:
  - CHECKPOINT
  - plan-fix-tel-9
  - plan-fix-tel-9b-staze
  - plan-fix-tel-9e-kamp-zakljucano
  - scope-i-granice
  - analiza-poslije-builda-21
  - plan-build-22
ai_sažetak: "FIX-TEL-10 (plan 2026-12-17/18, za build 21, još NE implementirano; rad kreće u ponedjeljak 2026-12-21): 10a polje raste samo od pređenog levela ili 2+ min Endlessa (2 takva runa = cvijet), 10b Camp — Flowers podijeljen na Recommended / Not recommended to sell, Seeds jedna lista „Not recommended to sell“, crvena tačka + svjetlucanje na tabu Flowers i na Campu u donjem meniju, 10c run — druga staza u istom smjeru uz malo povlačenja, i dalje staza po stazu, 10d reklame — ponovni pokušaj pristanka i učitavanja, živo dugme, dijagnostika i Aptabase razlog, 10e berba na polju glatko i odmah (siv izdanak odmah, bez trzanja kod brzog tapkanja); dodano 2026-12-18 iz analize: 10f hitne tehničke popravke (kategorija Game, rupa u snimanju savea, pokvaren save, Auto Backup, dev skripte van AAB-a, simboli, testovi neovisni o saveu), 10g brze dorade (Mochi izbor, Pip reaguje na tap, dugme Rate, Sell all extra, Pip gleda sjemenku u Areni, Ormar → Shop, politika privatnosti ime i država)."
---

# FIX-TEL-10 — plan za build 21

> Zahtjev vlasnika 2026-12-17 i 2026-12-18 (10d, 10e), poslije puštanja u produkciju (build 20). **Samo plan — implementacija kreće u ponedjeljak 2026-12-21** („ne radi sada ništa, od ponedeljka počinjemo s radom“).
> Svi zahtjevi su **eksplicitni** → scope odluka vlasnika (bez ⚠️ SCOPE bloka; red u [[scope-i-granice]]). Pillar 2: ništa ne uvodi plaćanje ni reklame — OK.
> **Dodano 2026-12-18** (vlasnik: „Daj hitne stvari odmah da planiramo za build 21, kao i stvari koje ti ne bi uzele puno vremena … ostalo sve zabilježi za sljedeći build“): [10f](#10f--hitne-tehničke-popravke) i [10g](#10g--brze-dorade) iz [[analiza-poslije-builda-21]]; sve ostalo je u [[plan-build-22]].
> Uz build 21 već idu (urađeno, nije commitano): jedan ekran pri pokretanju (`greske-katalog` #90), znak „spreman“ na ★3 cvijeću polja (FIX-HOME-1), dugme „Next level“ / „Play again“.

| Dio | Šta | Glavni fajlovi | Effort |
|---|---|---|---|
| [10a](#10a--polje-raste-samo-od-pravih-runova) | Polje: cvijet raste samo od **pređenog levela** ili **2+ min Endlessa** | `autoload/game_state.gd` (`finish_run`), `economy/field_harvest.gd`, tekstovi | S |
| [10b](#10b--camp-preporuka-za-prodaju--crvena-tačka) | Camp: Flowers na **Recommended / Not recommended to sell**, Seeds jedna lista „Not recommended to sell“, **crvena tačka + svjetlucanje** | `camp/camp_controller.gd`, `camp/camp_stash_tab.gd`, `ui/hub_tab.gd`, `meta/meta_hub_controller.gd`, `autoload/game_state.gd`, `visual/ui_camp.gd` | L |
| [10c](#10c--run-druga-staza-uz-malo-povlačenja) | Run: druga staza u istom smjeru uz **malo povlačenja**, i dalje staza po stazu | `run/player.gd` | M |
| [10d](#10d--reklame-ponovni-pokušaj-i-dijagnostika) | Reklame: **nove AdMob jedinice bez „Partnersko licitiranje“ (uzrok 0 reklama, HTTP 403)** + provjera na emulatoru, ponovni pokušaj pristanka i učitavanja, dugme „No ad now“ pokušava ponovo, dijagnostika na telefonu, Aptabase razlog | `monetization/ad_manager.gd`, `monetization/admob_backend.gd`, `ui/loot_screen.gd`, `analytics/*` | S |
| [10e](#10e--berba-na-polju-glatko-i-odmah) | Berba na polju: siv izdanak **odmah** poslije tapa, bez trzanja kad se brzo tapka | `ui/season_field_flower.gd`, `ui/season_field.gd`, `meta/meta_hub_controller.gd` (rasipanje) | M |
| [10f](#10f--hitne-tehničke-popravke) | Hitno tehničko: aplikacija se Androidu prijavljuje kao **igra**, **rupa u snimanju savea**, pokvaren save ne šuti, **Auto Backup** (napredak na novi telefon), dev skripte van Play paketa, simboli za rušenja, 8 testova neovisnih o saveu | `export_presets.cfg`, `autoload/game_state.gd` (save), `scripts/release-check.ps1`, 8 smokeova | S–M |
| [10g](#10g--brze-dorade) | Brze dorade: **Mochi** se opet bira, **Pip reaguje na tap** na polju, dugme **Rate**, **Sell all extra** (uz 10b), Pip u Areni gleda sjemenku, Ormar → Shop, politika privatnosti ime i država | `ui/wardrobe_sheet.gd`, `ui/season_field.gd`, `ui/settings_screen.gd`, `camp/merge_arena_controller.gd`, `privacy/index.html` | S svako |

Redoslijed: 10a (mali, zatvara exploit) → **10f** (mali, štiti napredak igrača; kategorija Game) → 10d (mali, reklame = prihod; uz nju g7 politika) → 10e (berba, mjerenje pa popravka) → 10c (mali kod, dosta testiranja na telefonu) → 10b (najveći, dizajn; uz nju g4 Sell all) → ostatak **10g** (g1, g2, g3, g5, g6 — svaki zaseban i mali). Delovi ne dijele fajlove osim `game_state.gd` (10a `finish_run` / 10b nova funkcija rezerve) i `season_field*.gd` (10e; 10a mijenja samo tekst mjehurića u `game_state.gd`) → mogu paralelno.

---

## 10a — polje raste samo od pravih runova

> ✅ **Urađeno 2026-12-21 (build 21, P3)** — pravilo, tekstovi, linija na plijenu, testovi i simulacija: [[P03-10a-polje]].

### Problem (riječi vlasnika)
Igrač pokrene level i namjerno pogine na prvoj prepreci; igra to broji kao cijeli run i cvijeće na Home polju izraste. Tako se resursi iz cvijeća „farmaju“ za par sekundi.

### Kako je danas (kod)
- Cvijet poslije berbe treba **2 koraka** do ★3 (`FieldHarvestDomain.READY := 2`); korak = 1 run **ili** 2 h (`STEP_SEC := 7200`), sabiraju se.
- Jedino mjesto brojanja: `GameState.finish_run(…, failed, elapsed, …)` → `if not already_counted: field_harvest.note_run()` (`game_state.gd` ~l.1804). **Nema uslova** na `failed` ni `elapsed` — pad, izlazak iz pauze („Quit to Camp“) i tutorijal se broje.
- Exploit: pad → `finish_run` → `note_run` → Retry → ponovo. Dva pada = cvijet spreman.

### Novo pravilo
**Run vrijedi za polje** ako je:
1. **pređen level** (kampanja, `not failed`, nije Endless), ili
2. **Endless od najmanje 2 minute** (`elapsed >= 120 s`; Endless uvijek završi padom ili izlaskom, pa se gleda samo vrijeme — i izlazak iz pauze poslije 2 min se broji).

Cvijet i dalje treba **2 koraka** → igrač mora **2 puta** preći level ili odigrati 2 min Endlessa (bilo koja kombinacija), kako je vlasnik tražio. Sat (2 h po koraku) ostaje kao danas — ne može se zloupotrijebiti runovima (otvoreno pitanje 1).

### Implementacija
- `game_state.gd`:
  - nova konstanta `FIELD_ENDLESS_MIN_SEC := 120.0`;
  - `func run_counts_for_field(failed: bool, elapsed: float, endless: bool) -> bool` — čista funkcija (lako za GUT);
  - novi flag u memoriji `field_counted_this_run: bool` (reset u `begin_fresh_run`, kao `revive_used_this_run`);
  - u `finish_run`: `if not field_counted_this_run and run_counts_for_field(failed, elapsed, run_is_endless): field_harvest.note_run(); field_counted_this_run = true`.
  - **Zašto poseban flag, ne `already_counted`:** sada `already_counted = revive_used_this_run` preskače polje na kraju poslije Revivea (FIX-TEL-9h, `greske-katalog` #89). Po novom pravilu to bi bila greška: pad na 30 s (ne vrijedi) → Revive → pobjeda (vrijedi) se ne bi brojala. Novi flag broji **najviše jednom po runu, i to kad run prvi put ispuni uslov**. `already_counted` ostaje za statistiku i Endless brojač.
  - Endless + Revive: `carry_elapsed` se sabira kroz Revive, pa pad na 90 s → Revive → kraj na 140 s se broji jednom (na kraju).
- `field_harvest.gd`: `note_run()` ostaje bez argumenata (testovi ga zovu direktno); ključ `"runs"` u saveu ostaje i samo se rjeđe diže → **bez migracije** (zapisi `[unix, runs_at_pick]` ostaju tačni). Komentar na vrhu fajla ažurirati.
- Tutorijal: tutorijalski leveli (45 / 60 s) se završe pobjedom → **broje se** (pravi pređeni leveli; otvoreno pitanje 2).

### Tekstovi (EN u igri)
- Mjehurić na tap izdanka (`field_regrow_text`, `game_state.gd` ~l.2136): `Blooms after 2 runs · or 1h 40m` → **`Blooms after 2 cleared levels · or 1h 40m`** (1: `after 1 cleared level`). Endless se ne spominje u mjehuriću (premalo mjesta) — spominje ga vodič.
- Vodič `home_pick` (`guide_hub.gd` ~l.158): `It blooms again after 2 runs.` → **`It blooms again after 2 cleared levels or 2 min in Endless.`** (`guide_smoke` zabranjuje riječ „full“ — ne koristiti „full level“).
- Ekran plijena poslije pada u levelu (nova sitnica, preporuka): mala linija ispod rezultata **`Fields grow only from cleared levels`** — samo ako igrač ima izdanak koji čeka (inače šum). Otvoreno pitanje 3.

### Testovi
- **Novi** `dev/field_run_gate_smoke.gd`: 5 padova na prepreci → 0 koraka; pređen level → 1; Endless 119 s → 0; Endless 121 s → +1; „Quit to Camp“ u levelu → 0; Endless izlazak iz pauze na 130 s → +1; pad 30 s + Revive + pobjeda → +1 (ne 0, ne 2); Endless pad 90 s + Revive + kraj 140 s → +1; Endless pad 130 s + Revive + kraj 200 s → +1 (ne 2); Retry poslije pada ne mijenja ništa; tekst mjehurića.
- **GUT** `test/unit/test_levels_endless.gd`: `test_revive_counts_the_level_run_once` (l.81 očekuje da prvi pad broji → po novom 0) i `test_revive_counts_the_endless_run_once` — prepraviti očekivanja.
- `dev/field_harvest_smoke.gd` l.381 (`begins_with("Blooms after 2 runs")`) → novi tekst. `guide_smoke` l.202–209 provjerava `home_pick`.
- `dev/economy_sim.gd`: polje raste samo od pobjeda (`_field_run`, ~l.674 / 773–782) → ponovo pustiti sim i zapisati novi prihod polja u `ekonomija-brojevi.md` (l.148).
- Na starom kodu novi smoke mora pasti (provjera da test hvata exploit).

---

## 10b — Camp: preporuka za prodaju + crvena tačka

> **Urađeno 2026-12-22 u build 21 P10** (zajedno s g4 Sell all extra), bez CD paketa — [[P10-10b-camp]]. Čeka da vlasnik pogleda slike prije P13.

### Zahtjev (riječi vlasnika)
- **Flowers** podijeljen na dva dijela: gore **Recommended to sell**, dole **Not recommended to sell** (cvijeće potrebno za upgrade boostova i za otključavanje nove sezone). Igrač tako zna šta smije, a šta ne smije prodati.
- **Seeds**: svako sjeme treba za spajanje u Areni (skuplji cvijet) → **jedna lista**, na vrhu piše **Not recommended to sell**.
- Kad Flowers ima nešto „recommended to sell“: **tab Flowers svjetluca i ima crvenu tačku**, i **Camp u donjem meniju ima crvenu tačku** (vidi se i s Home ekrana).
- „Puni dizajn, ne bezveze nešto.“

### Kako je danas (kod)
- `camp_controller.gd`: tabovi `SeedsTab` / `FlowersTab` (`CampStashTab`), u `StashScroll/StashLists` dva grida (`SeedBagGrid`, `CrystalGrid`, 2 kolone, čip 489×176). **Nema zaglavlja sekcija.**
- „Flowers“ = T3 cvijet svake vrste; „T1/T2/T3“ izgled je zapravo **boja rijetkosti** (plava / ljubičasta / zlatna).
- Rezerva (FIX-TEL-9e, `_reserve_map` / `_reserve_entry`, **privatno u Campu**): sezona = ★3 prethodne besplatne sezone za `next_locked_free_id()` (40 / 45 / 50); boost = **samo sljedeći nivo** svakog boosta, **samo sezona sheeta** (otvoreno polje / aktivna). Rezervisane vrste idu na kraj liste s bedžom „Kept · have / need“; prodaja je **meka** (držanje staje na granici, tap i dalje proda uz rozo upozorenje).
- Donji meni: `HubTab` ima samo **rozu pilulu s brojem** (Journal); crvene boje u paleti nema; svjetlucanja tabova nema.

### Dizajn

**Pravilo „recommended to sell“** (po vrsti cvijeta): `višak = imaš − čuvaš`, gdje je `čuvaš` = rezerva sezone + rezerva boostova.
- `višak > 0` → taj višak je **Recommended to sell**.
- dio do `čuvaš` → **Not recommended to sell**.
- Vrsta koja ne treba ničemu (većina plavih / ljubičastih) → sve je u Recommended.

**Podjela po komadima, ne po vrsti** (preporuka): vrsta s viškom pojavljuje se **u obje sekcije** — gore čip „Harvest Pumpkin ×10“ (višak, prodaj slobodno), dole čip „Harvest Pumpkin 40 / 40 · Frost Orchard“. Igrač tačno vidi koliko smije prodati. Prodaja uvijek prvo troši višak (gornji čip); tap na donji čip dok gore postoji višak iste vrste **prebaci izbor na gornji čip** (blagi skok + kratki bljesak), da se ne proda rezerva greškom. Kad višak nestane, donji čip se prodaje kao danas (rozo upozorenje, meka granica) — ništa se ne zaključava tvrdo.

**Raspored taba Flowers** (odozgo):
1. **Zaglavlje sekcije „Recommended to sell“** — puna širina, visina ~72: mala ikona novčića u krugu (mint), naslov 40 px INK, desno siva pilula „+N coins“ (koliko donese prodaja cijelog viška). Ispod jedan red 30 px: `Extra flowers — sell them for coins.`
2. Grid čipova viška (2 kolone, isti `CampStashChip`), sortiran po **vrijednosti** (zlatne prve — više coina), pa ime.
3. **Zaglavlje „Not recommended to sell“** — ikona katanca (postojeći `icon_reserved`), naslov 40 px, red ispod: `Kept for boosts and the next season.` Pozadina zaglavlja: blaga boja sljedeće sezone (kao bedž rezerve), da se vizuelno odvoji.
4. Grid čipova rezerve s postojećim bedžom (`Kept · 12 / 40`) i imenom cilja (Frost Orchard / Magnet / Loot / Twin).
- Prazna sekcija: Recommended bez ičega → zaglavlje ostaje, ispod jedan red `Nothing extra right now.` (sivo); Not recommended prazna → sekcija se ne crta.
- Prelaz između sekcija: razmak 28 px + tanka linija (2 px, OUTLINE 15 %).

**Tab Seeds**: jedno zaglavlje **„Not recommended to sell“** + red `Seeds merge into flowers in the Arena — sell only when the bag is full.` Ispod isti grid kao danas. Prodaja sjemena radi kao danas (bez upozorenja — to je stvar izbora; postojeća linija za merge „Arena takes all 4…“ ostaje).

**Crvena tačka**
- Nova boja `UiPalette.NOTIFY_RED := #E5484D` (puna, bez gradijenta), ivica 4 px INK (`#2D3436`), kao postojeće tačke na Home polju (`UiHomeField.corner_dot`).
- **Tab Flowers** (`CampStashTab`): tačka 36 px u gornjem desnom uglu taba (offset −10, −10), crta se u `_draw` / `NOTIFICATION_SORT_CHILDREN` (PanelContainer).
- **Camp u donjem meniju** (`HubTab`): novi „dot mode“ uz postojeću pilulu s brojem — tačka 30 px (postoji neiskorišten stil `UiJournal.tab_dot_style`, 30 px), crvena, na istom mjestu kao Journal pilula (desni gornji ugao pločice).
- **Kada se pali**: postoji višak (Recommended nije prazan) **i** igrač ga još nije vidio. Kad igrač otvori tab Flowers, tačka se gasi; ponovo se pali tek kad višak **poraste** (nova vrsta ili više komada nego pri zadnjem pogledu) — kao „nove stavke“ u Journalu. Razlog: plavih / ljubičastih viškova ima skoro uvijek, pa bi tačka koja stalno gori izgubila značenje. (Otvoreno pitanje 4 — doslovno „uvijek dok ima viška“ je jednostavnija varijanta.)
- Save: novi opcioni ključ `camp_flowers_seen` = `{vrsta: višak_pri_pogledu}` (bez `SAVE_VERSION`).

**Svjetlucanje taba Flowers** (dok tačka gori)
- Shader `canvas_item` s `TIME` na pozadini taba: dijagonalni svijetli pojas (širina ~18 % taba, bijela 35 %) prelazi preko taba svakih **3 s** (prelaz 0,6 s, pa pauza) + tačka lagano „diše“ (1 → 1,12 → 1, 1,6 s). Isti pristup kao znak „spreman“ na polju (`greske-katalog` #92): nula CPU-a po frejmu, materijal statičan.
- Reduce motion: bez pojasa i disanja, samo tačka.
- Kad je tab Flowers aktivan → nema svjetlucanja (igrač je već tu).

**Logika na jednom mjestu**
- Rezerva se seli iz `camp_controller.gd` u `GameState` (Camp stranica se učitava lijeno, a tačka u meniju mora raditi bez nje): `flower_reserve_map() -> Dictionary` (isto što današnji `_reserve_map`), `flower_extra(type) -> int`, `flower_extra_total() -> int`, `has_new_flower_extra() -> bool`, `mark_flower_extra_seen()`.
- Keš po potpisu (stash + nivoi boostova + sezone), jer se `refresh_top_bar` zove ~10× u sekundi dok igrač drži „Sell“ (`camp_trade_bench` cilj < 0,5 ms po trejdu).
- `meta_hub_controller._refresh_tab_badges()`: dodati `_tabs[MetaHubPages.CAMP].set_badge_dot(GameState.has_new_flower_extra())`.

**Obim rezerve** (preporuka, otvoreno pitanje 5): rezerva boostova za **sljedeći nivo svakog boosta u svakoj otključanoj sezoni** (danas samo sezona sheeta) + ★3 za sljedeću sezonu. Tako „Not recommended“ zaista pokriva sve što će igraču trebati uskoro, a ne previše (svi nivoi = 15 + 30 + 21 cvijeta po sezoni bi zaključali skoro sve).

**Vodič**: lekcija `camp_flowers` (`guide_hub.gd` ~l.171) — novi tekst: `Extra flowers sit on top — sell them for coins. The ones below are kept for boosts and the next season.`; `camp_seeds`: `Seeds merge into flowers in the Arena. Keep them unless the bag is full.`

**CD paket (preporuka)**: zbog „punog dizajna“ prvo kratki CD brief (zaglavlja sekcija, tačka, svjetlucanje, prazna stanja; 20:9 i 16:9) → izbor → implementacija. Bez CD-a: gornji opis je dovoljan za direktnu implementaciju u postojećem stilu (ravne boje, jedna tvrda sjena).

### Testovi
- **Novi** `dev/camp_sell_sections_smoke.gd`: dvije sekcije i zaglavlja; vrsta s viškom u obje sekcije s tačnim brojevima; tap na donji čip dok gore ima viška → izbor gore; prodaja troši višak pa tek onda rezervu (rozo upozorenje); Seeds: jedno zaglavlje „Not recommended to sell“; prazna stanja; 20:9 i 16:9 bez preklapanja.
- **Novi** `dev/camp_notify_dot_smoke.gd`: tačka na tabu Flowers i na Campu u meniju kad ima novog viška; gasi se kad se otvori Flowers; pali se ponovo kad višak poraste; ne pali se kad višak padne; preživi restart (save); Reduce motion = bez shadera; trošak `refresh_top_bar` u benchu.
- Ažurirati: `camp_boost_reserve_smoke` (redoslijed free → boost → season), `fixes_1016_smoke` l.170–191 (rezervisani ★3 = zadnje dijete grida), `camp_crystal_select_smoke`, `camp_layout_smoke` (lista čvorova, brojevi u tabovima), `boost_missing_to_camp_smoke` (iterira `%CrystalGrid`), `hub_chrome_smoke` (bedž), `camp_trade_bench`, `hub_switch_bench`.

---

## 10c — run: druga staza uz malo povlačenja

### Zahtjev (riječi vlasnika)
Držanje prsta i povlačenje lijevo-desno je odlično za brzo mijenjanje smjera (i do ~10 promjena u sekundi). Ali kad treba preći **dvije staze u istom smjeru** (lijeva → srednja → desna), prst mora skoro do kraja ekrana. Vraćanje prema srednjoj stazi traži malo povlačenja, a nastavak dalje u istom smjeru mnogo više — **to treba izjednačiti**. I dalje se ide **staza po stazu**, jedna po jedna (ne skok preko dvije).

### Kako je danas (kod, `run/player.gd`, FIX-TEL-9b)
- Mapiranje je relativno (ne „prst x → staza“): svaki prst ima sidro (`SwipeStroke.anchor`), najdalju tačku (`peak`) i smjer (`dir`).
- Prvi potez: **50 px** (`SWIPE_THRESHOLD`, ~3,3 mm). Okret nazad: **50 px** od najdalje tačke, odmah, i tokom skoka.
- Nastavak u istom smjeru: **200 px** (`CHAIN_PX`, ~1,3 cm), **tek kad Pip sleti** (`_landing()` = skok 0,12 s), a sve što prst pređe tokom skoka se **odbaci** (sidro se pomjera s prstom).
- Ukupno za lijeva → desna u jednom potezu: 50 + (put tokom skoka, bačen) + 200 ≈ **370–610 px** zavisno od brzine prsta (staze su 270 px razmaka, ekran 1080) → prst skoro do ruba. Tačno ono što vlasnik opisuje.
- Zašto je tako napravljeno (9b): da brzi kratki potez od 2–3 cm sa krajnje staze **ne preskoči** dvije staze (u prepreku).

### Novo ponašanje
1. **Nastavak u istom smjeru traži isto malo kao okret**: `CHAIN_PX` 200 → **~70 px** (~4,7 mm; tačna vrijednost iz bencha, raspon 60–90).
2. **Put tokom skoka se ne baca**: mjeri se od tačke gdje je prethodni korak okinuo (sidro se ne vuče s prstom tokom skoka).
3. **I dalje staza po stazu**: drugi korak ne kreće prije nego Pip sleti na prvu stazu (0,12 s). Ako je prst već prešao ~70 px dok Pip još skače, drugi korak je **na čekanju** i okida **u trenutku slijetanja** (provjera u `_physics_process`, ne samo na događaj prevlačenja — prst može stajati).
4. **Brzi kratki potez ostaje jedna staza**: ako se prst digne prije slijetanja, korak na čekanju se **briše**. Brzi „flick“ (kraći od ~0,12 s) tako i dalje daje jednu stazu, a prst koji ostaje na ekranu i nastavlja dobija drugu.
5. Okret (50 px nazad od najdalje tačke) ostaje kakav jeste — to vlasnik hvali.

Rezultat (procjena): lijeva → desna ≈ 50 + 70 = **~120 px** povlačenja (~8 mm) umjesto 370–610 px; srednja → strana i nazad isto kao danas.

### Testovi i mjerenje
- `dev/run_lane_swipe_smoke.gd`: l.203–209 (uslov `CHAIN_PX >= 3 × threshold` → novi uslov, npr. `CHAIN_PX <= 2 × threshold`), l.271–277 (držanje + lanac), l.296–301 (nastavak poslije slijetanja); **l.279–293 (brzi potez od 460 px = jedna staza) mora ostati zelen** — to je zaštita od preskakanja.
- Novi slučajevi: držanje 50 + 70 px → `[1, 2]`, drugi korak tačno pri slijetanju (ne prije 0,12 s); prst stoji poslije 120 px → drugi korak ipak okine pri slijetanju; dizanje prsta prije slijetanja → samo `[1]`; okret tokom čekanja briše korak na čekanju i ide nazad; dva prsta.
- `dev/run_lane_swipe_bench.gd` A/B sa `--old=<stari player.gd>`: potezi 1 / 2 / 2,5 / 3 cm brzi i spori, držanje 0 → 2, cik-cak → tabela u planu prije / poslije.
- `run_redesign_smoke` (`SWIPE_THRESHOLD == 50`, `LANE_TWEEN_DURATION == 0.12`) ostaje.
- **Telefon obavezno** (`phone-like-run.ps1` pa pravi telefon): brzi kratki potezi ne smiju dati dvije staze slučajno; vlasnik probava lijeva ↔ desna.
- Docs: `docs/05-technical/godot/input-touch.md` je zastario (opisuje stari swipe na puštanje) → ažurirati; `plan-fix-tel-9b-staze.md` dopisati vezu.

---

## 10d — reklame: ponovni pokušaj i dijagnostika

### Stanje (provjereno 2026-12-18)
- AdMob: aplikacija **„Spremno“, posluživanje oglasa omogućeno**, 2 aktivne jedinice; `app-ads.txt` objavljen na GitHub user siteu s tačnim `pub-5130939300662754`; GDPR poruka objavljena 2026-11-03.
- Build 20 (AAB) sadrži Google Mobile Ads SDK, UMP, Poing plugin, ID aplikacije u manifestu i `AD_ID` dozvolu; prave jedinice su u kodu od 2026-11-03 (`3791d7d`), release build ih koristi (`pick_ad_unit`).
- Vlasnik na telefonu: **„No ad now“ poslije tapa** → put `_request_admob_rewarded` → učitavanje 8 s bez reklame = **Google nije poslao reklamu (no fill)**. Očekivano prvih 1–2 dana poslije odobrenja, uz malo oglašivača u BiH i filter samo „G“ reklama.
- ~~no fill~~ **ISPRAVKA 2026-12-21 — pravi uzrok ([[analiza-reklame-2026-12-21]], `greske-katalog` #93):** obje jedinice imaju označeno **„Partnersko licitiranje“** → Google svaki zahtjev odbije s **HTTP 403** i ne broji ga (AdMob: 0 zahtjeva za cijelo vrijeme). Dokazano logcatom build 20 na emulatoru (`mads/gma` → 403) i u AdMobu (kvačica sivo označena na obje jedinice). Kod igre radi.

### Popravka uzroka (prije svega ostalog u 10d)
- ✅ **AdMob (2026-12-21):** 2 nove *standardne* jedinice, bez „Partnersko licitiranje“: Rewarded direct `ca-app-pub-5130939300662754/7206790065`, Interstitial direct `ca-app-pub-5130939300662754/7733403673`. Stare ostaviti dok build 21 ne bude na Playu.
- ✅ **Kod (2026-12-21, nije commitano):** `monetization_config.gd` → nova `ADMOB_REWARDED_ANDROID_PROD` / `ADMOB_INTERSTITIAL_ANDROID_PROD`.
- **Provjera prije uploada:** nova skripta `scripts/ads-emulator-check.ps1` — release APK na emulatoru, logcat, `mads/gma` za obje jedinice mora vratiti **200 s reklamom u odgovoru** → `ADS OK`; `ADS 403` / `ADS EMPTY` = ne uploadati (ne čekati `onAdLoaded`: stari WebView 109 na emulatoru ne učita do kraja ni Googleovu testnu reklamu; kontrolni test 2026-12-21: testne jedinice 200 + reklama, naše 403). Ručni korak u release procesu (emulator traje ~15 min na ovom laptopu, pa nije u `release-check.ps1` automatski).
- **Ponovni pokušaj s razmakom:** danas svakih 30 s zauvijek → 30 s, 1, 2, 5 min (granica); ispočetka na povratku u igru.
- **Telefon vlasnika kao testni uređaj** (AdMob → Postavke → Testni uređaji) → „Test Ad“ na pravim jedinicama u internom testu builda 21.

### Slabe tačke u kodu
1. `admob_backend.start`: ako UMP provjera pristanka ne uspije pri pokretanju (slab internet), status ostaje `UNKNOWN` → `can_request_ads() = false` → **reklame ugašene do restarta igre** (nema ponovnog pokušaja).
2. Loot ekran: stanje `"none"` → dugme „No ad now“ je mrtvo; ne pokušava ponovo i ne upali se samo kad reklama stigne (`ads_ready_changed` nije spojen na ekran).
3. Ne vidi se razlog: `push_warning` s porukom greške ide samo u logcat — vlasnik bez kompjutera ne zna da li je no fill, mreža ili pristanak.
4. Analitika ne zna koliko igrača ostaje bez reklame (broje se samo odgledane, `note_ad`).

### Popravke
- **Ponovni pokušaj pristanka**: ako start nije dao `can_request`, ponovi UMP + `MobileAds.initialize` na povratku u igru (`NOTIFICATION_APPLICATION_RESUMED`) i pri otvaranju ekrana poslije runa — najviše jednom u 60 s. EU igrač bez pristanka i dalje bez reklama (pravilo Googlea).
- **Živo dugme**: tap na „No ad now“ pokuša ponovo (spinner, isti 8 s timeout); kad unaprijed učitana reklama stigne (`rewarded_loaded` signal iz `AdManager`), dugme se samo vrati u „Double“ / „Revive“.
- **Kod greške**: `admob_backend` pamti zadnju grešku (`LoadAdError.code` + poruka; 3 = no fill, 2 = mreža, 1 = neispravan zahtjev, 0 = interna) i stanje pristanka; `AdManager.get_diag() -> Dictionary`.
- **Dijagnostika na telefonu**: skriveni ekran „Your stats“ (Settings → 5 tapova na verziju) dobija red `Ads: consent OK · rewarded no fill (3) · 2 min ago` + dugme `Copy`. Bez novog menija za igrače.
- **Aptabase**: događaj `ad_fail` najviše jednom dnevno po razlogu (`r` = `http_403` (i drugi HTTP kodovi) / `no_fill` / `network` / `timeout` / `no_consent` / `show_failed`, `p` = placement) → u dashboardu se vidi koliko igrača ostaje bez reklame i zašto.
- **Filter sadržaja reklama `G` → `PG` — ODLUKA VLASNIKA 2026-12-18** („želim više reklama i više zarade“). Ide zajedno:
  - kod: `admob_backend.gd` ~l.64 `MAX_AD_CONTENT_RATING_G` → `MAX_AD_CONTENT_RATING_PG` (+ komentar s odlukom);
  - **politika privatnosti** `privacy/index.html` § 3 danas obećava „Ads are limited to content suitable for all ages“ → nova rečenica npr. „Ads are limited to content suitable for general audiences with parental guidance (no mature content).“ + datum izmjene; objava preko workflowa *Privacy policy Pages* (javna stranica → potvrda vlasnika prije objave);
  - `docs/05-technical/privacy-policy-draft.md` (l.45) i `play-console-sutra.md` (l.66, odgovor „appeal to children“ spominje `G`) ažurirati;
  - ciljna publika ostaje 13–15 / 16–17 / 18+ (ništa ispod 13 — Families pravila).
  - `T` (tinejdžeri) daje još više reklama, ali je veći rizik za igru u crtanom stilu koja može privući djecu → tek ako `ad_fail` u Aptabaseu pokaže da i s `PG` ima mnogo „no fill“, i opet uz odluku vlasnika.

### Testovi
- GUT / lažni backend (`test_ad_manager.gd`): UMP greška pa uspjeh na resume → `can_request` true; tap na „No ad now“ → novi pokušaj; reklama stigne dok je ekran otvoren → dugme aktivno; `ad_fail` jednom dnevno po razlogu.
- Telefon: testni uređaj u AdMobu (Postavke → Testni uređaji) → „Test Ad“ reklame na pravim jedinicama; ekran „Your stats“ pokazuje stanje.

---

## 10e — berba na polju glatko i odmah

### Zahtjev (riječi vlasnika)
Kad tapka cvijeće na Home polju da pokupi coine i sjeme, animacije i prelaz iz ubranog u neubrano (siv izdanak) ponekad kasne — najviše kad brzo tapka više cvjetova zaredom, možda i kad tapka sporo. Treba da teče glatko.

### Kako je danas (kod)
- `season_field._tap_flower` → `GameState.field_pick` (save s odgodom 0,5 s) → `flower.play_pick()` → `Sfx` + vibracija → `meta_hub.show_harvest_from` (rasipanje coina i sjemena, `ScatterBurst`, bazen 12 komada) → `_pip_visit` (Pip krene do cvijeta, novi tween na svaki tap).
- `play_pick` (`season_field_flower.gd` ~l.220): naklon 0,22 s **paralelno** s laticama 0,8 s (`SNIFF_PUFF`: 0,7 + 2 × 0,05) → **tek tada** `_show_stage()` (siv izdanak) → rast 0,32 s. Ubrani cvijet ostaje šaren **0,8 s** poslije tapa — kod brzog tapkanja izgleda kao da igra kasni.

### Plan
1. **Prvo mjerenje** (prije popravke): novi bench `dev/field_harvest_tap_bench.gd` — 13 spremnih cvjetova, tapkanje 2 / 5 / 8 tapova u sekundi, mjeri frejm (max, p95) i trošak po koraku (`field_pick`, `play_pick`, `show_harvest_from`, `_pip_visit`, save). Isto u `phone-like-run.ps1` (igra iz paketa). Rezultat u tabelu ovdje.
2. **Siv izdanak odmah**: zamjena na siv izdanak na kraju naklona (~0,12–0,2 s, ispod latica), latice i rast idu preko — tap odmah daje vidljiv rezultat.
3. **Sumnjivi za trzanje** (potvrditi benchom, popraviti samo stvarne):
   - prvo crtanje sivog izdanka / druge faze (tekstura se pravi u frejmu tapa?) → prewarm pri otvaranju polja, kao `prewarm_harvest_fx`;
   - bazen rasipanja (12 komada) se potroši kod brzog tapkanja (coini + sjeme po tapu) → novi čvorovi usred animacije → veći bazen ili ponovno korištenje najstarijeg komada;
   - Pip pri svakom tapu dobija novi tween i preračun puta → kod brzog tapkanja samo zadnji cilj (otkucaj ~0,15 s);
   - save poslije 0,5 s na glavnoj niti (ako je sinhron na telefonu) → produžiti odgodu dok igrač tapka / async;
   - `_stages_sig` i ostali preračuni po tapu → jeftinije ili odgođeno.
4. Reduce motion: zamjena odmah, bez latica (kao danas).

### Testovi
- Novi `dev/field_harvest_fast_tap_smoke.gd`: 13 tapova u 1,5 s → svaki cvijet siv ≤ 0,25 s poslije tapa, svi coini i sjeme stignu (zbir tačan), nema novih čvorova rasipanja preko bazena, frejm ispod praga iz bencha.
- Postojeći: `field_harvest_smoke`, `field_grey_smoke`, `field_pip_walk_smoke`, `field_ready_cue_smoke`, `run_scatter`/rasipanje smokeovi.
- Telefon: vlasnik brzo tapka cijelo polje.

---

## 10f — hitne tehničke popravke

> ✅ **Urađeno 2026-12-21 (build 21, P2)** — tačke 1–8; detalji, testovi i uputa za simbole build 20: [[P02-10f-hitno]]. Ostaje vlasniku: simboli za build 20 u Play Consoleu; provjera Auto Backupa na telefonu ide u P13.

> Iz [[analiza-poslije-builda-21]] § 0 (provjereno u kodu i u AAB-u builda 20). Igrač ništa ne primijeti osim tačke 4 (napredak preživi novi telefon).

1. **Aplikacija se prijavljuje kao igra.** `export_presets.cfg` l.52 / 553 / 787: `package/app_category=0` (to je *Accessibility*) → `2` (*Game*). Build 20 na Playu ima `appCategory="accessibility"`. Zašto je bitno: Android 16 na tabletima i preklopnim telefonima (najmanja širina ≥ 600 dp) ignoriše zaključanu orijentaciju za aplikacije s target SDK 36 — **osim igara**, a igra se prepoznaje po ovoj kategoriji. Bez popravke igra na tabletu može leći i rastegnuti se; utiče i na Game Mode.
2. **Rupa u snimanju savea** (`game_state.gd` `_write_save_atomic` ~l.627–659, `load_player_save` ~l.370–400). Danas: pisanje prvo **obriše** živi fajl pa preimenuje `.tmp`; učitavanje bez živog fajla krene **kao nova igra** i ne gleda `.tmp` ni `.bak`; dva snimanja kasnije i dobar `.bak` je pregažen → napredak trajno izgubljen (rijetko: Android ugasi igru tačno između dva koraka, npr. pri izlasku).
   - pisanje: van Windowsa `rename` direktno preko postojećeg fajla (POSIX rename je atomičan), bez brisanja prije; brisanje + rename ostaje samo za Windows (tamo rename preko postojećeg ne radi);
   - učitavanje: kad živi fajl **ne postoji**, probati `.tmp` (ako je ispravan JSON), pa `.bak`, tek onda nova igra; ista provjera `_save_needs_reset`.
3. **Pokvaren save ne šuti.** Kad su i živi fajl i `.bak` (i `.tmp`) nečitljivi, danas igra radi na praznom stanju i **više nikad ne snima** (`_save_unreadable`, ~l.581–583). Novo: nečitljive fajlove preimenovati u `player_save.corrupt-<unix>.json` (ništa se ne briše), krenuti iznova i **jednom** pokazati poruku (tekst: pitanje 11). Analitički događaj za ovo ide u build 22, zajedno s ostalim događajima o greškama i izmjenom politike privatnosti ([[plan-build-22]]).
4. **Auto Backup.** `user_data_backup/allow=false` → `true` u sva tri Android preseta (l.77 / 578 / 812) → Android sam čuva `user://` (save, postavke) na igračev Google Drive (~jednom dnevno, do 25 MB) i vraća ga pri instalaciji na novom telefonu s istim Google računom. Danas igrač koji promijeni telefon ili reinstalira igru gubi sve. Prije uploada provjeriti upitnik Data safety (backup ide na igračev račun, ne nama — vjerovatno bez izmjene).
5. **Dev skripte i alati van Play paketa.** U `exclude_filter` **samo AAB preseta** (l.515) dodati `scripts/dev/*, tools/*` (build 20 nosi 340 + 32 takva fajla, ~1 MB; nedostupni iz igre, ali višak i poklon za dekompajliranje). APK preset ih zadržava: `phone-like-run.ps1` i paket-testovi u `release-check.ps1` rade iz APK-a.
6. **Simboli za rušenja.** U listu koraka poslije uploada (`release-check.ps1`, korak 6) dodati: „Upload native debug symbols“ — Godotov zip `…native_debug_symbols…template_release.android.zip` za **tačno 4.7-stable** → Play Console → App bundle explorer → Downloads. Vlasnik isto za build 20 odmah (bez novog builda). Prije toga provjeriti da Godot 4.7 release ima taj zip.
7. **8 testova neovisnih o saveu** ([[analiza-poslije-builda-21]] § 6a): `camp_boost_reserve`, `camp_crystal_select`, `camp_hold_floor`, `camp_layout`, `camp_trade_hold`, `camp_section_fixed`, `camp_trade_select`, `home_layout` padaju samo s vlasnikovim saveom (drugačiji početni ekran; `home_layout` očekuje prazno Frost Orchard polje). Svaki na početku postavi stanje koje mu treba → `smoke-all.ps1` s kopijom vlasnikovog savea 117/117. Većinu Camp testova 10b ionako mijenja — raditi zajedno.
8. **Higijena (sitno):** obrisati zastarjeli `TODO Alem` (`monetization_config.gd:48`, ID-evi su upisani); preimenovati `TEST_LOCK_LAST_SEASONS` / `TEST_LOCK_PAID_ID` (`seasons.gd:28-29` — to je pravi produkcijski lokot za Ember Fen) u npr. `LOCK_UNRELEASED_SEASONS` / `UNRELEASED_SEASON_ID`, sa svim pozivima.

### Testovi (10f)
- GUT `test_game_state_save_atomic.gd`: (a) živi fajl fali, `.tmp` ispravan → učita `.tmp`; (b) fale živi i `.tmp`, `.bak` ispravan → učita `.bak`; (c) sve nečitljivo → fajlovi preimenovani u `corrupt-*`, igra opet snima, zastavica za poruku postavljena; (d) put pisanja bez brisanja (odluka Windows / ostalo u statičkoj funkciji da se može testirati).
- `release-check.ps1`, nova provjera AAB-a: `appCategory` = game, `allowBackup` = true, nema `scripts/dev/` ni `tools/`.
- Telefon / emulator: `adb shell bmgr backupnow com.mergemeadow.game` → deinstalacija → instalacija → napredak je tu.

---

## 10g — brze dorade

> Male stvari, većinom već napravljene pa samo nisu uvezane ([[analiza-poslije-builda-21]] § 7). Svaka S.

| # | Šta | Kako | Fajlovi |
|---|---|---|---|
| g1 | **Mochi se opet bira** | Mochi se otključava na Camp Lv 2, ali od redizajna Campa nema mjesta gdje se bira (`GameState.try_set_active_companion` nema nijednog pozivaoca; nije namjerno uklonjeno). Dva portreta Pip / Mochi (postojeći `ui/companion_slot.gd`) u Ormaru; zaključan Mochi pokazuje `format_mochi_unlock_hint()`. | `ui/wardrobe_sheet.gd`, `ui/companion_slot.gd` |
| g2 | **Pip reaguje na tap na polju** | Podaci postoje (`data/pip/behaviors.json` → `field.tap`: prozor 3 s, `tap_giggle → tap_hop → tap_huff → tap_flop`), i sve 4 animacije su u `animations.json`; samo nisu uvezani (`UiPip.behaviors()` nema pozivaoca). Tap na Pipa → sljedeći korak niza; budi ga ako spava. Cvijet ispod prsta ima prednost; ne smije usporiti berbu (10e). | `ui/season_field.gd` `_gui_input`, `visual/ui_pip.gd` |
| g3 | **Dugme „Rate Merge Meadow“** | Red u Settings → „Privacy & help“ (`_link_row`) → `market://details?id=com.mergemeadow.game`, rezerva https Play link. Prozor za ocjenu unutar igre (In-App Review) ide u build 22 (treba Android plugin). | `ui/settings_screen.gd`, `visual/ui_settings.gd` |
| g4 | **„Sell all extra“** (uz 10b) | Dugme u zaglavlju „Recommended to sell“: proda sav višak odjednom, uz potvrdu sa zbirom coina; nikad ne dira rezervu ni Seeds. Ide u CD brief za 10b. | 10b fajlovi |
| g5 | **Pip u Areni gleda sjemenku koju vučeš** | `UiPip.look_at_point` postoji, niko ga ne zove → zvati tokom vučenja (najviše ~10× u sekundi), pogled nazad na puštanje. | `camp/merge_arena_controller.gd` |
| g6 | **Ormar → Shop za nekupljene skinove** | Danas samo Sir Pip vodi u Shop; isto za ostale nekupljene (`muncher-premium-pip-izvjestaj.md:184`). | `ui/wardrobe_sheet.gd` |
| g7 | **Politika privatnosti: ime i država** | GDPR traži identitet odgovorne osobe; danas piše samo „independent developer“. Ide u istu izmjenu i objavu kao PG rečenica (10d). Tačan tekst bira vlasnik (pitanje 9). | `privacy/index.html`, `docs/05-technical/privacy-policy-draft.md` |

### Testovi (10g)
- g1: novi `companion_picker_smoke`: Camp Lv < 2 → Mochi zaključan s hintom; Lv 2 → tap → `get_active_companion_id()` = mochi, run crta mačku; `wardrobe_smoke` prolazi.
- g2: proširiti `field_pip_walk_smoke`: 4 tapa na Pipa u 3 s → 4 animacije redom; tap na cvijet iza Pipa i dalje bere.
- g3: `settings_screen_smoke` — red postoji i otvara link.
- g4: u 10b testovima — zbir coina tačan, rezerva netaknuta, Seeds netaknut.
- g5 / g6: postojeći Arena i Ormar smokeovi + ručno na telefonu.

---

## Otvorena pitanja (za vlasnika, prije implementacije)

> ✅ **Odgovoreno 2026-12-21:** vlasnik je prihvatio **sve preporuke** („Prihvatam preporuke“). Odluke i novi dodaci builda 21 (pregled tutorijala, bez Practice runova, težina 1–15) su u [[plan-build-21]], koji vodi cijeli build.

1. **10a:** ostaje li i rast po vremenu (2 h po koraku → cvijet za 4 h bez igranja)? Preporuka: da (nagrada za povratak, ne može se zloupotrijebiti runovima).
2. **10a:** broje li se tutorijalski leveli? Preporuka: da (pravi pređeni leveli).
3. **10a:** linija „Fields grow only from cleared levels“ na ekranu plijena poslije pada? Preporuka: da, samo kad izdanak čeka.
4. **10b:** tačka „dok ima novog viška“ (gasi se kad otvoriš Flowers) ili „uvijek dok ima viška“? Preporuka: novi višak.
5. **10b:** rezerva boostova za sve otključane sezone (sljedeći nivo) umjesto samo trenutne? Preporuka: da.
6. **10b:** CD paket za dizajn sekcija i tačke, ili direktno u postojećem stilu? Preporuka: kratki CD brief (dizajn je vidljiv na svakom otvaranju Campa).
7. ~~**10d:** filter reklama `G` → `PG`?~~ **Odlučeno 2026-12-18: `PG`** (vlasnik: „želim više reklama i više zarade“) — uz izmjenu politike privatnosti (vidi 10d).
8. **10f:** Auto Backup (napredak na novi telefon) — uključen po preporuci iz analize; reci ako ga ne želiš.
9. **10g7:** šta tačno piše kao odgovorna osoba u politici privatnosti? Preporuka: tvoje ime i prezime + država + postojeći email podrške (GDPR traži identitet i kontakt; firma ako je jednom bude).
10. **10g1:** izbor Mochija u Ormaru ili nazad u Campu kao prije? Preporuka: Ormar (tamo je i izgled Pipa).
11. **10f3:** poruka kad se save ne može pročitati. Prijedlog: „Your saved progress couldn't be read, so a new game was started. Sorry about that!“

## Povezano
- [[plan-build-21]] (glavni plan builda 21) · [[CHECKPOINT]] · [[scope-i-granice]] · [[analiza-poslije-builda-21]] · [[plan-build-22]] · [[plan-fix-tel-9]] · [[plan-fix-tel-9b-staze]] · [[plan-fix-tel-9e-kamp-zakljucano]] · [[play-uploads]]
- [[_index|← Produkcija]]
