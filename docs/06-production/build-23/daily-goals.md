---
type: produkcija
status: aktivan
milestone: M8
tags: [build-23, daily-goals, dg-01, g1, retention, home]
povezano: [plan-build-22, analiza-poslije-builda-21, merge-arena-v1.1, ekonomija-brojevi, scope-i-granice, design-pillars, P12-automerge-tekst-tacke]
ai_sažetak: "Build 23 · G1 Daily Goals (DG-01, vlasnik 2026-12-24): 3 dnevna zadatka iz radnji koje igra već ima (run, level, Endless, plijen u runu, berba na polju, spajanje / cvijet / combo u Areni, prodaja viška u Campu) + bonus kad su sva tri gotova. Pločica „Goals“ na Home polju ispod Gifta otvara modal; claim po zadatku (20 coina) i bonus (40 coina + 3 sjemenke aktivne sezone) sa zvukom i rasipanjem kao berba; tačka na pločici i na tabu Home (HomeNews). Reset u lokalnu ponoć, bez odbrojavanja, bez niza i bez kazne: nepokupljena nagrada se ne gubi (doda se sama u novi dan i pokaže u modalu). Analitika goals_open / goal_done / goals_bonus. Domena economy/daily_goals.gd (save ključ daily_goals, SAVE_VERSION isti)."
---

# G1 — Daily Goals (DG-01)

> Vlasnik 2026-12-24: paralelne sesije za backlog [[plan-build-22]]; ova radi **G1 Daily Goals**. Ide u **build 23+** (build 22 čeka upload). Šifre: [[analiza-poslije-builda-21]] § 7. Original dizajna: [[02-design/merge-arena-v1.1|merge-arena-v1.1]] § Daily Goals.

## Šta

Svaki dan (lokalna ponoć) igrač dobije **3 mala zadatka** iz radnji koje igra već ima. Svaki gotov zadatak se pokupi tapom (**+20 coina**). Kad su **sva tri gotova**, otvori se **bonus** (**+40 coina + 3 sjemenke aktivne sezone**). Sve se vidi na **pločici „Goals“** na Home polju (lijevo, ispod Gifta), a tap otvara modal sa zadacima.

## Zašto

- Rok iz [[analiza-poslije-builda-21]] § 1: DG-01 do ~2027-01-07 (sedmica 3 od launcha), jer igrači koji igraju 25+ min dnevno završe sadržaj za ~3–4 sedmice ([[procjena-igraca]] § 7). Dnevni cilj daje razlog za povratak i uz Featuring prijavu je „nova stvar“.
- Pola backenda je postojalo: skriveni Arena dnevni zadatak (`economy/arena.gd`: `daily_*`, jedan zadatak + niz). Iz njega je uzet obrazac (ključ dana, `ensure`, `note_event`, `claim`) i iste tačke u kodu gdje se broji spajanje (`merge_arena_controller` → `GameState.note_arena_daily_event`).

## Pravila (Pillar 2 — Fair F2P)

- **Bez odbrojavanja.** Nigdje sat do ponoći. Kad je sve pokupljeno, piše samo „New goals tomorrow“.
- **Bez niza (streak) i bez kazne.** Propušten dan ne briše ništa i ne smanjuje nagradu. Stari Arena niz ostaje skriven.
- **Nepokupljena nagrada se ne gubi:** kad dođe novi dan, gotov a nepokupljen zadatak (i bonus ako su sva tri bila gotova) se sam doda u novčanik / korpu, a modal sljedeći put pokaže red „Added from yesterday: +N“.
- **Bez reklama i bez kupovine.** Nema „×2 uz reklamu“, nema preskakanja za coine.
- **Zadaci su dostižni u jednoj normalnoj sesiji** (~15–20 min) i biraju se samo od onoga što igrač već može: Arena zadaci tek poslije prvog spoja, Endless tek kad je otključan, berba tek kad polje ima izraslo cvijeće, prodaja tek kad ima viška.
- Tek **poslije tutorijala** (prvi run). Do tada pločice nema.

## Zadaci

| Vrsta (`kind`) | Tekst (EN: naslov · drugi red) | Cilj | Kad se nudi | Broji se kad |
|---|---|---|---|---|
| `runs` | Play 3 runs · Levels or Endless | 2–3 | uvijek | kraj runa (level ili Endless, i pad); Revive = isti run, broji se jednom |
| `levels` | Clear a level / Clear 2 levels · Any season | 1–2 | uvijek (pređena sezona ponavlja Level 25) | pređen level (ne Endless); Revive → pobjeda se broji |
| `endless` | Last 2 min · In one Endless run | 1 | Endless aktivne sezone otključan | Endless run ≥ 120 s (isti prag kao polje, `FIELD_ENDLESS_MIN_SEC`) |
| `run_coins` | Collect 80 coins · In runs | 60–100 | uvijek | coini pokupljeni u runu (sirovo, kao HUD); Revive: samo razlika |
| `run_seeds` | Pick up 12 seeds · In runs | 10–15 | uvijek | sjemenke pokupljene u runu (sirovo); Revive: samo razlika |
| `harvest` | Pick 3 blooms / Pick a bloom · On your field | 1–3 (≤ izraslih mjesta) | aktivna sezona ima izraslih mjesta | berba na polju (bilo koja sezona) |
| `merge` | Merge 8 times · In the Arena | 6–10 | poslije prvog spoja | svaki spoj (T2 i cvijet; i Auto Merge) |
| `bloom` | Make a flower / Make 2 flowers · In the Arena | 1–2 | poslije prvog spoja | spoj u cvijet (T3) |
| `combo` | Make a 5x combo · In the Arena | 1 | poslije prvog spoja | combo od 5 (ručni spojevi, kao combo coini) |
| `sell` | Sell 3 flowers · In the Camp | 3 | aktivna sezona ima ≥ 3 viška („Recommended to sell“) | Trade jednog cvijeta ili Sell all |

**Tri mjesta (slot):** 0 = run (`runs` / `levels` / `endless`), 1 = plijen (`run_coins` / `run_seeds` / `harvest`), 2 = vrt (`merge` / `bloom` / `combo` / `sell` / `harvest`); bez Arene mjesto 2 uzima berbu ili drugi zadatak plijena. Vrste se ne ponavljaju u istom danu. Izbor je **deterministički po danu** (RNG sjeme = hash ključa dana), pa test i ponovno pokretanje istog dana daju isto.

**Journal** nije zadatak: ★3 nagrade u Journalu su jednokratne i ne mogu biti svaki dan. Spajanje u Areni ga ionako puni.

## Nagrade (ekonomija)

| | Iznos | Gdje |
|---|---|---|
| Zadatak | **20 coina** | `daily_goals.gd` `GOAL_COINS` |
| Bonus (3/3) | **40 coina + 3 sjemenke** nasumične vrste aktivne sezone (kao dnevni poklon) | `BONUS_COINS`, `BONUS_SEEDS` |
| Ukupno dnevno | 100 coina + 3 sjemenke | — |

- Omjer kao u originalnom dizajnu (merge-arena-v1.1: zadaci ≈ 1,75× coina sanduka): sanduk je danas 75 coina + 5 sjemenki, zadaci 100 + 3.
- Utjecaj (procjena, `economy_sim` nije ponovo pušten): average igrač zaradi ~1000 coina dnevno (Sir Pip 3000 za ~2,9 dana), casual ~570 → +10 % / +17 % ako uradi sva tri. Sezone čekaju i ★3, pa tempo otključavanja raste manje od toga. Ako je previše: jedna konstanta.

## UI

- **Pločica „Goals“** 180 × 180 u `TopChrome` (ista porodica kao Gift / Boosts / Basket: krem naljepnica, rub, tvrda sjena), na `(24, 220)` — lijevo ispod Gifta, gdje je bilo prazno nebo. Znak: peach disk s tri reda (kvačica + crta), ispod tri tačkice napretka (puna mint = zadatak gotov). Natpis „Goals“. **Tačka** (`NotifyDot`, ista kao svuda) dok ima nagrade za pokupiti. Prati prelaz polja i Level Patha kao Gift (dio `TopChrome`). Keepout polja proširen za pločicu.
- **Modal „Daily goals“** (`PopupModal`, ton reward, tap van zatvara): tri reda (ikona vrste na disku, tekst, traka napretka „1 / 3“, desno nagrada „+20“ s coinom ili dugme **Claim**, pokupljen = mint kvačica), pa red bonusa (sanduk, „All 3 goals“, +40 i 3 sjemenke; Claim kad su sva tri gotova) i dugme Close. Ispod: „New goals tomorrow“ kad je sve pokupljeno (bez sata).
- **Claim:** zvuk `seed_pick` + `gift` i vibracija, red poskoči, coini (i sjemenke za bonus) se raspu i odlete do čipova u headeru — isti `show_harvest_from` kao berba i Journal ★3 (P11-A). Reduce motion: jedan komad ravno, bez skoka.
- **Tab Home:** `HomeNews` dobija razlog `goals` → tačka na tabu dok ima nagrade (isto pravilo „tačka na tabu = nešto s tačkom čeka iza njega“, [[P12-automerge-tekst-tacke]] § 4).
- Tekstovi na engleskom, bez odsječenih slova (`text_clip_audit_smoke` dobija modal i pločicu).

## Kod

| Fajl | Šta |
|---|---|
| `game/scripts/economy/daily_goals.gd` (novo, bez `class_name`, `preload`) | stanje dana, izbor zadataka (`roll`), napredak, claim, bonus, prenos nepokupljenog, save |
| `game/scripts/autoload/game_state.gd` | vlasnik domene; kontekst za izbor (Arena, Endless, polje, višak); kuke: `finish_run`, `field_pick`, `note_arena_daily_event`, `exchange_garden_crystal`, `sell_all_flower_extra`; signal `daily_goals_event` za analitiku; save ključ `daily_goals` |
| `game/scripts/ui/field_goals_button.gd` (novo) | pločica „Goals“ |
| `game/scripts/ui/daily_goals_panel.gd` (novo) | sadržaj modala (redovi, bonus, poruka „Added from yesterday“), claim i efekti |
| `game/scripts/ui/main_menu.gd` | pločica u `TopChrome`, osvježavanje, otvaranje modala |
| `game/scripts/ui/home_news.gd` | razlog `goals` |
| `game/scripts/visual/ui_home_field.gd` | `GOALS_RECT`, keepout |
| `game/scripts/analytics/analytics_events.gd`, `autoload/analytics.gd` | `goals_open` / `goal_done` / `goals_bonus` |

Stari Arena dnevni zadatak (`ArenaDomain.daily_*`) ostaje kakav jeste (skriven, svoj test); brisanje je čišćenje za kasnije (odluka ispod).

## Analitika

Po obrascu `note_update` / `ad_fail` (AnalyticsEvents → Analytics, samo Android release):

| Događaj | Props | Koliko |
|---|---|---|
| `goals_open` | `d` dan od instalacije, `n` gotovih zadataka pri otvaranju | najviše 1 dnevno |
| `goal_done` | `k` vrsta, `s` mjesto 0–2, `d` | najviše 3 dnevno |
| `goals_bonus` | `d` | najviše 1 dnevno |

Pitanja na koja odgovara: vidi li igrač pločicu (open / day), koji zadaci se završavaju a koji ne (po `k`), koliko dana igrač završi sva tri.

**Privatnost:** napredak u igri, isto što politika već nabraja („levels reached … game milestones“); nema novog podatka ni nove kategorije u Data safety. Politika se ne mijenja (odluka ispod).

## Save

- Novi ključ `daily_goals`: `{day, goals: [{k, t, p, c}], bonus, carry: {coins, seeds, type}, opened}`. Opcionalan; stari save radi bez njega. `SAVE_VERSION` se ne mijenja.
- Napredak tekućeg runa (za Revive) je samo u memoriji (kao `field_counted_this_run`).

## Testovi

- **GUT** `game/test/unit/test_daily_goals.gd`: izbor po danu (3 različite vrste, deterministički, poštuje kontekst: bez Arene nema Arena zadataka, bez polja nema berbe, bez viška nema prodaje), napredak i strop, claim (jednom, samo kad gotovo), bonus (tek kad su sva tri gotova, jednom), novi dan → nepokupljeno se prenese i pokaže jednom, save / load okruglo, Revive broji jednom, coini / sjemenke kao razlika.
- **Smoke** `game/scripts/dev/daily_goals_smoke.gd` (pravi hub, pravi dodir `InputEventScreenTouch`): pločica vidljiva tek poslije tutorijala, tačka na pločici i tabu Home dok ima nagrade; tap na pločicu otvara modal; run (`finish_run`) pomjera zadatak; tap na Claim daje coine, zvuk i rasipanje; bonus; poslije svega tačka se gasi i piše „New goals tomorrow“; ponoć (promjena dana) → novi zadaci; Reduce motion.
- Postojeći: `home_tab_news_smoke`, `notify_dots_smoke`, `text_clip_audit_smoke`, `home_layout_smoke`, `field_harvest_smoke`, `arena_daily_smoke`, GUT `test_home_news`.
- Bonus se otvori čim su sva tri zadatka **gotova** (ne tek pokupljena); pokupljeni ili ne, nagrade zadataka čekaju svoj tap.
- Slike pravi `game/scripts/dev/daily_goals_capture.gd` (prozor van ekrana, bez zvuka, save na kopiji).
- **Slike** na 3 omjera (16:9, 19.5:9, 21:9; prozor 506 / 415 / 386 × 900 kao `screen-matrix.ps1`) van ekrana: `docs/06-production/build-23/daily-goals-slike/` (ne commitaju se). 4:3 nije među njima: igra na tabletu ima bočne trake, pa je kadar isti kao 16:9.
- Slike su uhvatile grešku koju headless ne vidi: zastavica (Play runs / Last 2 min) crtala se kao bijeli pravougaonik jer `draw_texture_rect` ne drži referencu na teksturu (katalog #113). Popravljeno kešom u panelu; GUT `test_kind_icons_stay_alive_after_draw` pada bez keša.

## Rezultati testova (2026-12-25, grana `claude/daily-goals-7795df`)

- **GUT:** 302 / 302 na praznom saveu (`test_daily_goals` 23, `test_home_news` 7).
- **Smoke, pun `smoke-all -CleanSave -Workers 2`:** 134 / 141 OK. Ponovljeni sa `-Workers 1`: `daily_goals`, `field_ready_cue`, `season_sync`, `wardrobe` 4 / 4 OK.
- Tri pala testa su nestabilna i na čistom masteru 6ebfd5f (A/B u kopiji mastera), nisu od G1:
  - `level_path_smoke` („path should be open after 0.56 s“): pada i na masteru.
  - `season_home_smoke` („meadow Pip should land on the home feet“): Pip hoda 95 px/s, test dozvoljava 1,5 px poslije 3 frejma. Na masteru jednom 1,3 px (OK), jednom 9,6 px (pao).
  - `home_tab_news_smoke` (Journal brojač): hub osvježava značke 1× u sekundi, a smoke čeka 1,3 s. Pod opterećenjem značka stigne za ~1,75 s. Isto vidjela G2–G4 sesija na čistom HEAD-u; kod mene sam prošao.
- `daily_goals_smoke` Reduce motion je jednom pao pod opterećenjem (jedan novčić sletio prije provjere). Smoke sada broji sletjele komade signalom `piece_arrived` i traži zvuk `reward_tick`, pa ne zavisi od brzine mašine.

## Rizici

- **Sukob s paralelnim sesijama** (niz dana / poklon, analitika v2, male dorade) u `main_menu.gd`, `game_state.gd`, `home_news.gd`, `analytics_events.gd`: izmjene su male i na kraju fajlova / u novim fajlovima.
- **Pločica na nebu**: nebo je 0–32 % livade, pločica 220–400 px; tutorijal hint (236+) je sa strane i ionako ga nema poslije tutorijala.
- **Ponoć dok je igra otvorena**: hub osvježava tačke jednom u sekundi → novi dan se otkotrlja sam; otvoren modal se osvježi na sljedeći tap / otvaranje.
- **Sat unazad / unaprijed**: kao dnevni poklon (offline igra) — prihvaćeno.

## Odluke za vlasnika (preporuka izabrana, može se promijeniti)

| # | Pitanje | Izabrano | Alternativa |
|---|---|---|---|
| 1 | Gdje se vide zadaci | Pločica „Goals“ na polju ispod Gifta + modal | kartica u Gift popupu (sakriveno), poseban tab (previše) |
| 2 | Nagrade | 20 po zadatku + bonus 40 i 3 sjemenke (100 / dan) | samo bonus 75 + 5 (kao sanduk) |
| 3 | Nepokupljena nagrada u ponoć | sama se doda, red „Added from yesterday“ | propadne (kazna, krši duh Pillara 2) |
| 4 | Zadaci prije prvog spoja u Areni | samo run, plijen i berba | Arena od prvog dana (novi igrač ne zna gdje je) |
| 5 | Stari skriveni Arena zadatak i niz | ostaje skriven, brisanje kasnije | obrisati sada (+ migracija testova) |
| 6 | Politika privatnosti | bez izmjene (pokriva „game milestones“) | dodati „daily goals“ u rečenicu o statistici |
| 7 | Lekcija vodiča za Goals | bez (pločica je jasna, tačka vodi) | kratka lekcija kad se prvi put pojavi |

## Status

- [x] Pod-plan
- [x] Domena + GameState kuke
- [x] Pločica, modal, tačke, claim efekti
- [x] Analitika
- [x] GUT + smoke (rezultati ispod), slike na 3 omjera
- [x] scope-i-granice, ekonomija-brojevi, changelog, greske-katalog #112 i #113
- [ ] Vlasnik: proba na telefonu / laptopu, odluke iz tabele iznad
- [ ] Glavna sesija: spajanje u master (build 23)

## Povezano

- [[plan-build-22]] · [[analiza-poslije-builda-21]] · [[scope-i-granice]] · [[01-vision/design-pillars|design-pillars]] · [[P12-automerge-tekst-tacke]]
- [[06-production/_index|← Produkcija]]
