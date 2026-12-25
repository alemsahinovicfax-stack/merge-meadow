---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, retencija, dau, analitika, launch]
povezano:
  - testiranje
  - play-console-sutra
  - troskovi-launcha
  - verzije-nakon-launcha
  - sadrzaj-trajanje-simulacija
  - sigurnost
ai_sažetak: "RET-01: kako procijeniti i mjeriti koliko ljudi igra (D1/D7/D30, DAU) — formula, benchmarki, ciljevi i stop signali, faze 0–3, lokalni brojač + ekran statistike, kalkulator, trajanje sadržaja, analitika Aptabase (odluka 2026-12-10, build 20: day / return_dN / lijevak bez ID-a), rutina poslije launcha."
---

# Procjena igrača — retencija i DAU (RET-01)

> Roditelj: [[06-production/_index|06-production]] · Protokoli: [[testiranje|testiranje]] · Closed test: [[play-console-sutra|play-console-sutra]] § 7 · Prihod: [[troskovi-launcha|troskovi-launcha]]

## Sažetak

Tačan broj igrača se ne zna prije launcha — sužava se u koracima: izmjeri retenciju na malom uzorku, ubaci u formulu, uporedi s benchmarkom. Od 2026-10-26 igra **sama broji** dane igranja, sesije, vrijeme i napredak (lokalno, ništa ne šalje); tester to pokaže na skrivenom ekranu i pošalje jedan red teksta. Kalkulator iz tog reda (ili iz bilo kojih D1/D7) računa krivu retencije i DAU. Za javni launch treba i analitika — odluka je u § 8.

## 1. Formula

**DAU ≈ instalacije po danu × prosječan broj dana koje jedan igrač odigra**

Tačnije: `DAU(T) = Σ instalacije(dan i) × R(T − i)`, gdje je `R(t)` udio igrača koji igraju t-ti dan poslije instalacije (`R(0) = 1`).

Kriva iz D1 i D7: `R(t) ≈ D1 · t^(−b)`, `b = ln(D1 / D7) / ln 7`. Iz nje se dobiju D30 i D90. Ovakva kriva obično **precijeni D30** (igre gube igrače brže kad im ponestane sadržaja) — kad stignu pravi D14 / D30, kalkulator ih uzme u obzir (najmanji kvadrati u log-log).

## 2. Benchmarki (GameAnalytics, svi žanrovi)

| Metrika | Slabija četvrtina | Medijan | Najboljih 25 % |
|---|---|---|---|
| D1 | ~10–11 % | — | ~27–30 % |
| D7 | — | ~3,5–4 % | ~6–8 % |
| D30 | — | ~0,7–0,8 % | ~1,6–1,8 % |
| Sesija | — | 5–6 min | 8–9 min |

Izvori: [GameAnalytics benchmarks 2025](https://gamedevreports.substack.com/p/gameanalytics-mobile-gaming-benchmarks) · [GameAnalytics benchmarks 2026 (podaci 2025)](https://gamedevreports.substack.com/p/gameanalytics-mobile-and-pc-game). Brojke su za sve žanrove zajedno; hybrid casual nije posebno izdvojen.

## 3. Ciljevi i stop signali

| | Cilj (najboljih 25 %) | Stop signal |
|---|---|---|
| D1 | ≥ 28 % | < 20 % |
| D7 | ≥ 7 % | < 3 % |
| D30 | ≥ 2 % | — |

**Stop signal** = prvo popraviti prvo iskustvo (tutorijal, prvih 10 min), tek onda trošiti na plaćene instalacije ili marketing.

## 4. Šta mjerimo i čime

| Izvor | Šta daje | Šta NE daje |
|---|---|---|
| **Lokalni brojač** (`ActivityLog`, od 2026-10-26) | po igraču: dani 0–30 (igrao / nije), sesije, minute, runovi, najdalji level, dan tutorijala / Endlessa, prvi merge | ništa dok tester sam ne pošalje red |
| Ekran „Your stats" (Settings → 5 dodira na verziju) | jedan screenshot + **Copy** red `mm1` za kalkulator | — |
| Play Console | instalacije, deinstalacije, „retained installers", Compare to peers | da li se igra (retained = još instalirano, ne igrano) |
| AdMob | prikazi reklama po danu | ko igra bez reklama |
| Analitika (§ 8) | retencija po kohorti, lijevak prvog dana — za sve igrače | — dok se ne odluči i ne ugradi |

Brojač ne šalje ništa sa uređaja → politika privatnosti i Data safety ostaju isti (podaci se ne „prikupljaju" u smislu Google Playa; tester sam bira da pošalje red).

Provjereno 2026-10-26 u **release APK-u** na emulatoru (Pixel_4_API33): ekran se otvara 5 dodira na verziju (3 ne otvaraju), povratak poslije 10 min u pozadini = nova sesija, pauza se ne broji u minute, podaci prežive update APK-a, Copy pokaže „Copied". Snimak: ![[procjena-igraca-ref/your-stats-release-emulator.png|300]]

## 5. Faze

| Faza | Kada | Uzorak | Šta dobijemo | Alat |
|---|---|---|---|---|
| **0** | sada | 5–10 nepoznatih | prvo iskustvo: prvi merge < 4 min, drugi run svojevoljno | [[testiranje#Playtest prvog iskustva (5–10 nepoznatih)\|playtest]] + ekran statistike |
| **1** | closed test, 14 dana | 12–20 testera | D1 / D3 / D7 / D14 (kvalitativno; 6/15 = 20–64 %) | brojač → `cohort` |
| **2** | prve sedmice produkcije + test kampanja 50–100 € | ~300+ instalacija | D1 ±5 %, D7 ±3 % → prava prognoza | analitika (§ 8) → `forecast` |
| **3** | mjesečno | sve kohorte | D30, DAU trend, ažurirana prognoza | `forecast` + Play / AdMob |

## 6. Scenariji

Množilac = očekivani broj aktivnih dana po instalaciji u prvih 90 dana (dan instalacije = 1). DAU uz stalan priliv instalacija:

| Retencija | D1 / D7 → D30 | Množilac | 5 inst./dan | 20 inst./dan | 50 inst./dan |
|---|---|---|---|---|---|
| Slaba | 15 % / 2,5 % → ~0,7 % | ×1,9 | ~10 DAU | ~38 | ~95 |
| Prosječna | 22 % / 4 % → ~1,1 % | ×2,4 | ~12 | ~48 | ~120 |
| Dobra | 25 % / 6 % → ~2 % | ×3,3 | ~17 | ~66 | ~165 |

Brojke daje `python scripts/analytics/retention_forecast.py scenarios` (prosječna tačno ×2,45 / 49 / 123). Slaže se s „realističnim" scenarijem u [[troskovi-launcha|troskovi-launcha]] (25–60 DAU). Organske instalacije poslije launcha opadaju, pa je DAU „nakon par mjeseci" ≈ tadašnje instalacije po danu × množilac + mala jezgra vjernih igrača. Ponovi s pravim brojkama: `python scripts/analytics/retention_forecast.py scenarios --d1 … --d7 …`.

## 7. Trajanje sadržaja (simulator)

Iz [[../02-design/sadrzaj-trajanje-simulacija|sadrzaj-trajanje-simulacija]] (`economy_sim.gd -- --runs=400 --reps=10`, politika boost, medijan). Model igrača je pretpostavka — kalibrisati čim stignu redovi testera.

**Kalendarskih dana do kraja besplatnog sadržaja** (4 sezone pređene + sve nadogradnje + svi izgledi za coine):

| Profil | 10 min / dan | 15 min / dan | 25 min / dan | 40 min / dan | Minuta igre ukupno |
|---|---|---|---|---|---|
| average | ~64 | ~47 | ~27 | ~18 | ~640–700 |
| skilled | ~48 | ~34 | ~21 | ~13 | ~480–520 |
| casual | ne stigne (1–3 od 10 putovanja) | ne stigne | ne stigne | ne stigne | zapne na L15–20 |

- Dani ≈ minute igre ÷ minute dnevno — ukupno trajanje sadržaja je ~10 h za prosječnog, ~8 h za vještog igrača.
- **Igrači koji ostanu do D30 su upravo oni koji igraju 25+ min dnevno — oni završe sav besplatni sadržaj za ~3–4 sedmice** (average ~27, skilled ~21 dan). Poslije toga ostaju Endless i plaćene sezone.
- **Zid za casual igrača: leveli 15–20** — prolaz pada sa 7 % (L15) na 0,5–0,8 % (L18–20), ~480 min pokušaja po sezoni samo za te levele. Nadogradnje u modelu ne smanjuju rizik prepreka, pa se zid ne može „kupiti". Ovo je mogući izvor pada D7 / D14 kod casual igrača → BAL-01 i lijevak `level_10 → endless_unlock` (§ 8).

## 8. Analitika za javni launch — Aptabase (odluka 2026-12-10)

**Odluka vlasnika (2026-12-10): Aptabase, u prvom produkcijskom buildu (code 20).** Kod: `game/scripts/autoload/analytics.gd` (slanje, red na disku) + `game/scripts/analytics/analytics_events.gd` (koji događaji). Vlastiti GDScript klijent umjesto `aptabase-godot` addona: addon drži neposlane događaje samo u memoriji i ne šalje na pauzi — Android ubija igru u pozadini, pa bi se gubili baš događaji odlazećih igrača.

**Šta se šalje** (bez ID-a igrača / uređaja, bez advertising ID-a):

| Događaj | Kad | Svojstva |
|---|---|---|
| `day` | jednom po aktivnom danu (prvo otvaranje tog dana, i poslije ponoći) | `d` dan od instalacije, `c` datum instalacije (kohorta), `lv` pređenih levela u najdaljoj besplatnoj sezoni, `se` ta sezona; sažetak **prethodnog** aktivnog dana: `pd` koji dan, `gap` dana razmaka, `pr` runova, `pm` minuta, `ps` sesija, `pa` odgledanih rewarded, `pi` interstitiala (-1 = nepoznato, poslije dana 30) |
| `return_d1`, `_d2`, `_d3`, `_d7`, `_d14`, `_d30` | uz `day` na tim danima | `c` |
| `tutorial_done`, `first_merge`, `level_5`, `level_10`, `level_15` (Endless), `level_25`, `season_2` | jednom po instalaciji, kad se dostigne | `d` dan, `m` minuta igre ukupno |

Sistemska svojstva (svaki događaj): verzija i build (`project.godot` `config/version` + `config/version_code` — kapija provjerava da su isti kao u exportu), OS i verzija, model telefona, jezik, `isDebug`, nasumični broj sesije (novi pri pokretanju i poslije 5 min pauze). Aptabase iz IP-a računa zemlju i ne čuva IP.

**Kako radi:** samo Android s ključem `A-EU-…` / `A-US-…` u `APP_KEY` (editor, PC build iz kapije i headless testovi nikad ne šalju). Red neposlanih događaja je u `user://analytics.json` (max 200) — bez mreže čekaju; 5xx / bez mreže = ponovo za 30 s → 10 min; 4xx = odbačeno. Stari save (closed test) prvi put s analitikom samo označi već dostignute ciljeve lijevka, ne šalje ih.

**Budžet:** 1 događaj po aktivnom danu + par u prvim danima → 20 000 / mj besplatno ≈ do ~500 DAU. Preko limita Aptabase pauzira do idućeg mjeseca (ili $10 / mj za 200 000). **Od builda 23** (analitika v2, dolje) ~3–4 događaja po aktivnom danu → besplatno do ~150–200 DAU.

**Čitanje (Aptabase dashboard):**
- **D1 / D7 / D30 grubo:** broj `return_d1` u periodu ÷ broj `day` s `d = 0` dan ranije (isto za d7 / d30). Tačno po kohorti: filter / export po `c`.
- **Lijevak:** broj `tutorial_done`, `first_merge`, `level_5` … u odnosu na `day` s `d = 0`.
- **Zid:** raspodjela `lv` na `day` događajima (gdje broj stane i ne raste).
- **Minute i runovi po danu:** `pm`, `pr` (samo igrači koji su se vratili — sažetak stiže sa sljedećim danom; zadnji dan odlazećeg igrača se ne vidi, njegov napredak da).
- Retencija po svojstvu u dashboardu nije provjerena (Aptabase nema javni query API). **Čitač exporta postoji od builda 23:** Aptabase → Export → CSV, pa `python scripts/analytics/retention_forecast.py aptabase --csv export.csv --out izvjestaj.md` (retencija po kohorti `c` iz `day` s Wilson intervalom, lijevak, prihod po zemlji i mjestu, ekonomija, leveli 10–25, T16, greške, budžet; `--since` za čiste kohorte, `--forecast --installs N` za DAU).

Testovi: GUT `test_analytics_events.gd` (dani, return, lijevak, stari save, reklame, red, odgovori servera, pokvaren fajl) + `analytics_send_smoke` (pravi HTTP do lokalnog servera: zaglavlja, JSON, 500 → čeka na disku, 200 → prazan red, bez servera → čeka).

**Build 23 — analitika v2** ([[build-23/analitika-v2|analitika-v2]], na zahtjev vlasnika 2026-12-24):

| Događaj | Kad | Svojstva |
|---|---|---|
| `summary` | na pauzi / izlasku najviše 2× dnevno, ostatak na prelazu dana | zbir od zadnjeg slanja: `e_<izvor>` zarada coina (run, ad, field, chest, path, camp, arena, journal, goals, streak, other), `s_<namjena>` potrošnja (season, upgrade, look, shop, seed, other), `cf` / `cx` prodani cvjetovi / sjemenke u Campu, `f10…f25` / `p10…p25` pad / prelaz levela na kojem igrač stoji, `r_<mjesto>` procijenjeni prihod u mikro jedinicama i `n_<mjesto>` broj prikaza (double_loot, revive, loot_retry), `rc` valuta, `rp` preciznost; `d` dan, `bal` novčanik |
| `boost_up` | kupljen nivo staze boosta | `b` staza, `lv` nivo, `se` sezona, `d` |
| `season_unlock` | nova igriva sezona (ne prva, ne stari save) | `se`, `paid` 0/1, `n` igrivih, `d`, `m` minuta igre |
| `first_fail` (T16) | prvi pad u levelu, jednom po instalaciji | `l` level, `r` runova prije, `d`, `m` |
| `guide_skip` (T16) | Skip u lekciji vodiča, jednom po lekciji | `g` lekcija, `st` korak, `n` koraka, `d` |
| `consent` (T16) | ishod UMP-a kad se promijeni | `o` not_required / obtained / required / unknown, `f` forma prikazana, `ok` reklame smiju, `d` |
| `err_unclean`, `err_save_restored`, `err_save_unreadable` | **isključeno** (`ERROR_EVENTS_ENABLED`) dok vlasnik ne objavi politiku; tada najviše 1× dnevno po vrsti | `d`, `n` slučajeva; `sb` isti build / `src` tmp ili bak / `q` u karantinu |

Zemlja za prihod dolazi od Aptabasea (iz IP-a), ne od igre. Događaj stariji od 20 h dobije vrijeme slanja i `late` (sati) — Aptabase starije od 24 h tiho baca (katalog #109). Testovi: GUT `test_analytics_v2.gd`, `test_analytics_v2_hooks.gd`, `test_ad_manager.gd` (paid event, pristanak) + `analytics_v2_smoke` (pravi tok igre do lokalnog servera).

Pillar 2: analitika ne mijenja igru ni monetizaciju — ne krši ga. Politika privatnosti i Data safety ažurirani 2026-12-10 ([[../05-technical/privacy-policy-draft|privacy-policy-draft]], [[play-console-sutra|play-console-sutra]] § 4).

## 9. Rutina poslije launcha

**Sedmično (15 min):** instalacije (Play) · D1 i D7 nove kohorte (analitika) · AdMob prikazi po danu · nove recenzije.

**Mjesečno:** D30 kohorte od prije mjesec dana · `forecast` s izmjerenim D1 / D7 / D14 / D30 i trenutnim instalacijama → DAU za 3 mjeseca unaprijed · Play „Compare to peers" · ažuriraj ovaj dokument (§ 6) i [[troskovi-launcha|troskovi-launcha]].

**Okidači:**
- D1 < 20 % ili D7 < 3 % → stop plaćenim instalacijama, popravak prvog iskustva.
- Igrači koji igraju 25+ min dnevno stignu do kraja besplatnog sadržaja za ~3–4 sedmice (§ 7) → DG-01 Daily Goals i nova sezona (ili cilj u Endlessu) moraju biti spremni **do ~3. sedmice od launcha** ([[verzije-nakon-launcha|verzije-nakon-launcha]]). Kad stignu pravi podaci, ponovi `economy_sim.gd -- --parts=c` s kalibrisanim modelom (`--calibrate`).
- Lijevak: velik pad između `level_10` i `level_15` (Endless), ili mnogo `day` događaja koji stoje na `lv` 15–20 → zid (simulator ga već vidi za casual, § 7) → BAL-01.
- D7 dobar, D30 loš → nedostaje dugoročni cilj (sadržaj, kolekcija), ne prvo iskustvo.

## 10. Alati

| Alat | Fajl |
|---|---|
| Brojač aktivnosti | `game/scripts/economy/activity_log.gd` (save ključ `activity`), kuke u `game/scripts/autoload/game_state.gd` |
| Ekran „Your stats" | `game/scripts/ui/activity_stats_view.gd`, `game/scripts/ui/settings_screen.gd` (5 dodira na verziju) |
| Copy red | `mm1,version,first_day,days,sessions,minutes,runs,season,level,tut_day,end_day,merge_sec,late_days,last_day` — `days` = 31 znak (1 igrao, 0 nije, - nepoznato) |
| Kalkulator | `scripts/analytics/retention_forecast.py` (`forecast`, `scenarios`, `cohort`) |
| Simulator | `game/scripts/dev/economy_sim.gd` (`--day-min`, `--parts`, `--day-mins`) → [[../02-design/sadrzaj-trajanje-simulacija\|sadrzaj-trajanje-simulacija]] |
| Testovi | GUT `test_activity_log.gd`, `test_game_state_save_migration.gd`; smoke `activity_stats_smoke.gd`; `python -m unittest discover scripts/analytics` |

## Povezano

- [[testiranje|testiranje]] — playtest prvog iskustva, protokol closed testa
- [[play-console-sutra|play-console-sutra]] — closed test, poruke testerima
- [[troskovi-launcha|troskovi-launcha]] — DAU → prihod
- [[verzije-nakon-launcha|verzije-nakon-launcha]] — DG-01, nove sezone
- [[../05-technical/sigurnost|sigurnost]] — analitika i GDPR
