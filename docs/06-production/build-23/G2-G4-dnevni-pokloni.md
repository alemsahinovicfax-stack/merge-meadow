---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, build-23, retention, dnevni-poklon, pip]
povezano:
  - plan-build-22
  - analiza-poslije-builda-21
  - plan-fix-tel-7d-daily-chest
  - P11-10g-dorade
  - P12-automerge-tekst-tacke
  - ekonomija-brojevi
  - scope-i-granice
ai_sažetak: "G2 niz dana (dnevni poklon raste kroz 7 dana, propušten dan samo pauzira niz), G3 „Pip te čeka“ (poklon od Pipa poslije 3+ dana pauze) i G4 mali dnevni poklon na tap Pipa na polju; jedan domen DailyGiftDomain, tačka kroz HomeNews, bez odbrojavanja i bez FOMO-a."
---

# G2 · G3 · G4 — niz dana, „Pip te čeka“, Pipov dnevni poklon

> Vlasnik 2026-12-24: paralelne sesije za backlog iz [[plan-build-22]] (šifre iz [[analiza-poslije-builda-21]] § 7). Build 22 je gotov, ovo ide u **build 23+**. Daily Goals (G1) radi druga sesija, pa ovdje ne diram Daily Goals, a `game_state.gd` mijenjam samo uz postojeće linije dnevnog sanduka.

## Šta igrač vidi

| # | Igrač vidi |
|---|---|
| G2 | Dnevni poklon (pločica **Gift** na polju) raste kroz 7 dana: **Day 1 … Day 7**. U prozoru poklona je traka od 7 dana (uzeti dani zeleni s kvačicom, današnji zlatni, 7. dan veći poklon s rijetkim sjemenom). Propušten dan **ne kažnjava**: sljedeći put dobiješ sljedeći dan niza. Poslije 7. dana niz kreće opet od 1. Kad je poklon već uzet: „**Tomorrow: Day 4**“ umjesto „Back in 5h“ (bez odbrojavanja); u toj traci je današnji dan s kvačicom, a sutrašnji blijedo zlatan. |
| G3 | Kad se vratiš poslije **3+ dana** pauze, **Pip te čeka**: iznad glave mu je zlatni poklon. Tap na Pipa → Pip maše (`greet`, „Welcome back“ animacija koja već postoji) i otvori se prozor **„Welcome back!“ · „Pip saved this for you“** s nagradom. |
| G4 | Svaki dan Pip na polju drži **mali poklon** (lavanda kutija u oblačiću iznad glave, blago se njiše). Prvi tap na Pipa tog dana → Pip skoči od sreće (`binky`), coini i sjeme se raspu iz Pipa do brojača gore (isto rasipanje kao berba), oblačić „**A gift from Pip!**“. Ostali tapovi su stari niz reakcija (hihot → skok → duri se → nesvijest). Kad Pip priđe desnom rubu polja, oblačić pređe na lijevu stranu glave (ne izlazi s ekrana, ne pokriva Looks). |

Tačke: pločica Gift već ima svoju tačku (P7), a tab **Home** u donjem meniju gori i za Pipov poklon (novi razlog `pip_gift` u `home_news.gd`, isto pravilo kao berba: na polju se vidi šta čeka).

## Zašto

- Danas je dnevni poklon ravnih 75 coina + 5 sjemenki ([[analiza-poslije-builda-21]] § 2): nema razloga za „sutra opet“ osim same igre.
- Retention: niz od 7 dana i poklon za povratak su standard žanra; poklon na tap Pipa veže igrača za lika (Pip već reaguje na tap od builda 21, P11 g2).
- Pillar 2 ([[design-pillars]]): sve je besplatno, bez reklama, bez odbrojavanja, ništa ne ističe. Pillar 3 („daily čeka“) dobija tri razloga za povratak.

## Pravila

### G2 — niz od 7 dana

| Dan | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| Coini | 75 | 80 | 85 | 90 | 100 | 110 | **150** |
| Sjeme (aktivna sezona) | 5 | 5 | 6 | 6 | 7 | 7 | **8 rijetkih** (★2 ili ★3 vrsta) |

- **Niz broji dane kad je poklon uzet, ne kalendarske dane.** Propušten dan → niz **stane** (preporuka, vidi Odluke #1). Alternativa „padne jedan korak“ je jedna konstanta (`DailyGiftDomain.MISSED_STEP_BACK`).
- Poslije 7. dana → opet Day 1 (sedmica 2). Dan 1 = današnjih 75 C + 5, pa niko ne dobija manje nego danas.
- Sjeme: kao danas jedna vrsta iz aktivne sezone (P11 build 22: inventar po sezoni), nasumično; 7. dan samo vrste ★2 / ★3 te sezone. Uvijek samo **otključane** vrste (kao i do sada): zaključana vrsta se nikad ne poklanja, pa novi igrač koji još nema ★2 / ★3 dobije 7. dana obično sjeme (coini su i dalje 150).
- Sedmično: 690 C + 44 sjemena (danas 525 C + 35) → +165 C sedmično; s Pipovim poklonom (G4) +305 C sedmično.
- Simulacija balansa (`economy_sim.gd --parts=b --reps=10`, A/B sa `MM_SIM_GIFT=flat`; igrač u simu dolazi svaki dan i uzme i sanduk i Pipov poklon, dakle najizdašniji slučaj):
  - average i skilled stignu do istih ciljeva **0–3 dana ranije** (average · boost: sve nadogradnje 24,2 → 22,1. dan, Amber 19,4 → 18,6; skilled · boost 17,4 → 17,0);
  - casual, kome je poklon veći dio prihoda, **2–13 dana ranije** (casual · rush: sve nadogradnje 82,4 → 69,0, Amber 27,3 → 24,0; casual · boost 50,4 → 46,4);
  - udio sanduka u coinima: average 4,8–5,9 % → 5,7–7,5 %, casual 7–9 % → 8–10 %; Pipov poklon još ~2 000 C po casual putovanju.
  - Najviše dobija najslabiji igrač (casual zid L15–20, [[sadrzaj-trajanje-simulacija]]) — to je i cilj. Ako je previše: Pip 20 → 10 C ili 7. dan 150 → 120 C (Odluke #3 / #6).
- „Već uzet danas“ ostaje `last_daily_chest_day` (testovi i hub ga već koriste).

### G3 — „Pip te čeka“

- Povratak = od zadnjeg dana kad je igra viđena prošla su **3+ kalendarska dana** (npr. igrao u ponedjeljak, vrati se u četvrtak ili kasnije).
- „Viđena“ = bilo koja provjera stanja poklona (Home se osvježi, hub tačke 1 × u s), pa i igrač koji nije otvorio sanduk nije „otišao“.
- Poklon: **150 coina + 6 rijetkih sjemenki** (★2 / ★3 vrsta aktivne sezone). Ne raste s brojem dana (nema nagrade za odsustvo); najviše jedan po pauzi.
- Stoji dok ga ne uzmeš (nema isteka). Daje ga Pip; taj dan **zamjenjuje** Pipov mali poklon (G4), ne sabira se.
- Stari save (prije ovog builda) nema „zadnji viđeni dan“ → uzima se dan zadnjeg otvorenog sanduka, pa i igrač koji se vrati poslije pauze odmah poslije ažuriranja dobije poklon.
- Pravičnost: igrač koji igra svaki dan dobija više (niz + Pip svaki dan ≈ 119 C/dan) od igrača koji dolazi svaka 3 dana (≈ 83 C/dan) — odsustvo se ne isplati.

### G4 — mali poklon na tap Pipa

- Jednom dnevno: **20 coina + 1 sjeme** aktivne sezone.
- Samo poslije tutorijala (kao sanduk), samo na Home polju (tamo je Pip).
- Cvijet spreman za berbu ispod prsta i dalje ima prednost (P11 odluka #4).
- Pip spava → tap ga probudi **i** da poklon (jedan tap).
- Tap na samu kutiju (iznad glave) je isto predaja; kutija se vidi samo dok polje prima tapove (otvoreno do kraja). Novi dan dok je polje otvoreno → kutija se pojavi u roku 15 s (poll polja), tačka na tabu u roku 1 s.

## Kako (kod)

| Dio | Fajl | Šta |
|---|---|---|
| Domen | `scripts/economy/daily_gift.gd` (`DailyGiftDomain`, novo) | korak niza, `last_seen_day`, `comeback_days`, `pip_day`; čista logika s `today` kao parametrom (GUT vrti dane bez čekanja); save ključ `daily_gift` |
| GameState | `scripts/autoload/game_state.gd` | **samo uz postojeće linije sanduka**: `var daily_gift`, red u save dict-u, red u load-u, `claim_daily_chest()` je omotač oko nove `claim_daily_gift()` (ljestvica); nove fasade `daily_gift_day()`, `pip_gift_kind()`, `claim_pip_gift()` uz sanduk. Bez izmjena u `_ready`, domen listi i merge listi (tu radi G1) |
| Hub tačke | `scripts/ui/home_news.gd` | razlog `pip_gift` |
| Traka 7 dana | `scripts/ui/popup/daily_streak_strip.gd` (novo) | 7 ćelija 880 px: broj dana, coini, kvačica / zlatno danas / 7. dan zlatni rub; u „Tomorrow“ (`done`) današnji dan s kvačicom, sutrašnji blijedo zlatan |
| Poklon popup | `scripts/ui/main_menu.gd` | traka u „Daily gift“ i „Tomorrow“ prozoru; novi `show_pip_welcome()`; veza na signal polja `pip_gift_given` |
| Pip na polju | `scripts/ui/season_field.gd` | `_tap_pip()` prvo daje poklon; pogodak uključuje oblačić; oblačić prati stanje |
| Oblačić poklona | `scripts/ui/pip_gift_bubble.gd` (novo) | bijeli oblačić s repom i kutijom (lavanda = dnevni, zlatna = povratak), njihanje (Reduce motion: miran), bez teksture (crtež, nema importa); uz desni rub polja prelazi lijevo od glave (histereza 0,64–0,76 širine) |
| Tekstovi | `scripts/visual/ui_popups.gd` | `S_GIFT_NEXT`, `S_PIP_WELCOME_*`, `S_PIP_GIFT` |
| Simulator | `scripts/dev/economy_sim.gd` | dnevni poklon po ljestvici + Pipov poklon (`MM_SIM_GIFT=flat` = stari ravni poklon, za A/B) |
| Slike | `scripts/dev/daily_gift_capture.gd` (novo, dev) | 11 slika po omjeru, prozor van ekrana, bez zvuka; `MM_VP` = omjer, `MM_OUT` = folder |

## Testovi

- **GUT `test/unit/test_daily_gift.gd`** (domen + GameState):
  - niz 1 → 7 pa opet 1; propušten dan ne vraća na 1 (stane); `MISSED_STEP_BACK` varijanta vraća jedan korak;
  - povratak: pauza 3 dana → `comeback`, 2 dana → ne, sat vraćen unazad → ne, novi igrač → ne, migracija iz `last_daily_chest_day`;
  - Pipov poklon jednom dnevno; povratak ga zamijeni i potroši današnji;
  - save round-trip i pokvarene vrijednosti;
  - `claim_daily_chest()` daje coine i sjeme po ljestvici, sjeme aktivne sezone, 7. dan ★2 / ★3 vrsta, nikad zaključana vrsta;
  - `claim_pip_gift()` daje 20 C + 1 sjeme; drugi put ništa.
- **GUT `test_home_news`**: razlog `pip_gift` gori dok Pip ima poklon, gasi se kad ga uzmeš, čeka tutorijal.
- **Smoke `daily_gift_smoke.gd`** (pravi hub, pravi dodir `InputEventScreenTouch`):
  - tap na pločicu Gift → prozor s trakom, Day N, coini po ljestvici; drugi tap → „Tomorrow: Day N+1“ (u traci današnji dan uzet, sutrašnji istaknut);
  - oblačić iznad Pipa vidljiv; tap na Pipa → +20 C, +1 sjeme, oblačić nestane, razlog `pip_gift` ugašen, `binky`;
  - sljedeći tap → stari niz (`tap_giggle`);
  - povratak (zadnji viđeni dan prije 5 dana) → zlatni oblačić, tap → `greet` + prozor „Welcome back!“ s nagradom, Collect zatvori.
- Postojeći koji se tiču ovoga: `field_pip_tap_smoke`, `field_pip_walk_smoke`, `daily_chest_look_smoke`, `home_tab_news_smoke`, `guide_smoke`, `field_harvest_smoke`, `popups` (testovi koji računaju na „ništa ne čeka“ moraju označiti Pipov poklon kao uzet).
- Slike na 3 omjera (16:9, 20:9, tablet 4:3): polje s oblačićem, prozor niza (dan 3 i dan 7), „Tomorrow“, „Welcome back!“ → `docs/06-production/build-23/G2-G4-dnevni-pokloni-slike/` (ne commitati).

## Rizici

- **Merge s G1 (Daily Goals):** obje sesije diraju `game_state.gd` i možda `home_news.gd` / `main_menu.gd`. Ovdje su izmjene samo uz linije sanduka; konflikt (ako ga bude) je dodavanje redova jedan pored drugog.
- **Testovi koji tapkaju Pipa** (P11 g2) na čistom saveu dobiju poklon umjesto `tap_giggle` → postavljam `pip_day` na danas u tim testovima.
- **Tačka „Home“** gori i za Pipov poklon → testovi „ništa ne čeka“ moraju ga isključiti.
- Promjena dana dok je igra otvorena: oblačić se pojavi na sljedećem osvježenju polja (najkasnije 15 s, poll faza rasta), tačka na tabu u roku 1 s.
- Oblačić iznad glave u zadnjem redu livade (Pip ~0,6×) je manji, ali i dalje vidljiv; pogodak uključuje i oblačić.

## Odluke za vlasnika

Nijedna ne blokira rad; sve je urađeno po preporuci i mijenja se jednom konstantom.

1. **Propušten dan:** preporuka **niz stane** (broje se dani kad je poklon uzet). Alternativa: padne jedan korak (`MISSED_STEP_BACK := 1`). Zašto stane: nula kazne, niko ne gubi, nema FOMO-a.
2. **Poslije 7. dana:** preporuka **opet Day 1** (svake sedmice veliki 7. dan). Alternativa: ostati na 7. danu zauvijek (+~60 % dnevnog poklona trajno).
3. **Brojevi niza:** 75 / 80 / 85 / 90 / 100 / 110 / 150 C i 5 / 5 / 6 / 6 / 7 / 7 / 8 (7. dan rijetko sjeme). Dan 1 = današnji poklon.
4. **„Back in 5h“ → „Tomorrow: Day N“:** uklanja jedino odbrojavanje u poklonu (Pillar 2, zadatak „bez odbrojavanja“).
5. **„Pip te čeka“:** prag **3 dana**, 150 C + 6 rijetkih sjemenki, ne raste s dužinom pauze.
6. **Pipov dnevni poklon:** 20 C + 1 sjeme; oblačić s kutijom iznad Pipa da se zna da ga ima (inače bi tačka na tabu gorjela bez vidljivog razloga).

## Kriterij „gotovo“

- [x] G2, G3, G4 rade na pravom hubu; svaki ima svoj commit (`0995b4a`, `2d4b430`, `5576788`; dorada poslije slika `70cfbaf`).
- [x] GUT i smoke (povezani + pun `smoke-all -CleanSave -Workers 2`) — vidi Rezultati; 3 pala testa padaju isto i na baznom kodu ili su vremenski (greske-katalog #95).
- [x] Slike na 3 omjera.
- [x] [[ekonomija-brojevi]], [[scope-i-granice]] (build 23), [[changelog]], [[greske-katalog]] (#111, bivši #109, i dopuna #95).

## Rezultati (2026-12-25)

- **GUT:** 306 / 306 (čist APPDATA); `test_daily_gift` 27 testova (niz, povratak, Pipov poklon, save, sjeme, traka „Tomorrow“, strana oblačića), `test_home_news` + razlog `pip_gift`.
- **Smoke povezani** (`-CleanSave`): `daily_gift` (sve tri stavke, pravi dodir), `field_pip_tap`, `field_pip_walk`, `field_harvest`, `field_grey`, `daily_chest_look`, `notify_dots`, `home_layout`, `guide*`, `reduce_motion` OK.
- **Pun `smoke-all -CleanSave -Workers 2`:** 131 / 141 za 70 min, uz 8–14 tuđih Godot procesa (CPU 100 %). Ponovo sami (`-Workers 1`): 7 / 10 OK. Ostala 3:
  - `field_ready_cue` (petlja 338 vs 88 µs) i `level_path` („path should be open after 0.56 s“) padaju **isto na baznom kodu 6ebfd5f** (A/B odmah poslije) — nisu od ovoga;
  - `season_home`: Pip 1,7 px od cilja (već krenuo hodati 3 frejma poslije prelaza pod opterećenjem); prolazi i pada naizmjenično i na baznom i na ovom kodu. Poruka sada ispisuje stvarni pravougaonik.
  - `home_tab_news` (Journal korak, padao i na 6ebfd5f) je u punom krugu prošao.
- **Simulacija:** vidi § G2 (A/B ravni poklon vs niz + Pip).
- **Slike** (`G2-G4-dnevni-pokloni-slike/`, ne commitaju se; `daily_gift_capture.gd`): za 16:9 (`16x9_`), 20:9 (`20x9_`) i tablet 4:3 (`tab4x3_`) po 11 — `1` polje s oblačićem, `1b` izrez, `1c` Pip uz desni rub (oblačić lijevo), `2` Pip daje poklon, `3` niz dan 3, `4` dan 7, `5` „Tomorrow: Day 4“, `6` / `6b` zlatni oblačić povratka, `7a` `greet`, `7` „Welcome back!“. Debug test-vreća sjemena isključena (`dev_flags.cfg`), brojači su pravi.
- **Poslije spajanja u master:** `scripts/godot-import.ps1` (nove `class_name`: `DailyGiftDomain`, `DailyStreakStrip`, `PipGiftBubble`); `daily_gift_capture.gd` tada dobije `.uid` — commitati ga.

## Povezano

- [[plan-build-22]] · [[analiza-poslije-builda-21]] · [[plan-fix-tel-7d-daily-chest]] · [[plan-fix-tel-8c-sanduk-ikona]] · [[P11-10g-dorade]] · [[P12-automerge-tekst-tacke]] · [[ekonomija-brojevi]]
- [[06-production/_index|← Produkcija]]
