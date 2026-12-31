---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, analitika, aptabase, admob, privatnost, build-23]
povezano:
  - plan-build-22
  - procjena-igraca
  - analiza-tutorijala
  - privacy-policy-draft
  - play-console-sutra
  - scope-i-granice
ai_sažetak: "Analitika v2 za build 23 (zahtjev vlasnika 2026-12-24): zbir `summary` (coini po izvoru, Camp prodaja, pad / prelaz L10–L25, prihod reklama po mjestu i državi iz AdMob paid eventa), `boost_up`, `season_unlock`, tutorijal T16 (`first_fail`, `guide_skip`, `consent`), događaji o greškama iza ERROR_EVENTS_ENABLED = false, popravka 24 h odbacivanja na Aptabaseu, čitač Aptabase CSV-a u retention_forecast.py, tačan prijedlog politike privatnosti i Data safety."
---

# Analitika v2 (build 23)

> **Zahtjev vlasnika 2026-12-24** (paralelne sesije za backlog [[plan-build-22]] § Tehnika). Build 22 je gotov i čeka upload, pa je ovo za **build 23**. Postojeća analitika: [[procjena-igraca]] § 8 (Aptabase, bez ID-a, red na disku).
>
> Roditelj: [[../_index|06-production]] · Povezano: [[../procjena-igraca|procjena-igraca]], [[../build-21/analiza-tutorijala|analiza-tutorijala]] (T16), [[../../05-technical/privacy-policy-draft|privacy-policy-draft]], [[../play-console-sutra|play-console-sutra]] § 4.

## 1. Cilj

Da se iz podataka vidi:

1. **koliko donosi reklama** po državi i po mjestu u igri (Double, Revive, Retry);
2. **ekonomija**: odakle coini dolaze i gdje odlaze, prodaja u Campu, upgradeovi boostova, otključavanje sezona;
3. **leveli 10–25**: koliko puta se pada, a koliko prelazi (za BAL-01 i `economy_sim --calibrate`);
4. **novi igrač (T16)**: prvi pad, Skip u lekcijama vodiča, ishod Googleovog prozora za pristanak;
5. **greške** (jednom dnevno): prošla sesija završila nečisto, save vraćen iz backupa, save nečitljiv;
6. sve to **pročitati iz Aptabase CSV exporta** jednom komandom (`retention_forecast.py aptabase`).

Bez ličnih podataka i bez slobodnog teksta: svojstva su male brojke i kategorije iz fiksnih lista u kodu.

## 2. Šta je nađeno prije koda

### 2.1 AdMob paid event — addon ga IMA

- Poing AdMob 5.1.0: GDScript API ima `on_ad_paid: Callable` na `RewardedAd` i `InterstitialAd` (`game/addons/admob/gdscript/src/api/*.gd`), vrijednost je `AdValue` (`value_micros`, `currency_code`, `precision`).
- Android AAR (`poing-godot-admob-ads-release.aar`, van gita) zaista šalje signale `on_rewarded_ad_paid` / `on_interstitial_ad_paid` (provjereno u `classes.jar`; listener se postavlja u `onAdLoaded`, ključevi `value_micros`, `precision_type`, `currency_code`).
- **Ne treba mijenjati addon.** `admob_backend.gd` postavi `on_ad_paid` kad se reklama učita; AdManager zna mjesto (placement) prikazane reklame.

### 2.2 Aptabase tiho odbacuje događaje starije od 24 h (postojeći bug)

Iz izvora Aptabasea (`src/Features/Ingestion/EventBody.cs`, `EventsController.cs`, grana `main`):

- događaj s `timestamp` starijim od **1 dan** je nevažeći, a sesija čiji broj (`sessionId` = unix · 10⁸ + slučajno) je starija od **7 dana** takođe;
- nevažeći događaji se **izbace, a server ipak vrati 200** — naš klijent misli da je poslano.

Posljedica u buildovima 20–22: telefon koji je bio bez mreže duže od dana gubi sve događaje iz reda (i `day` i lijevak) — upravo ono zbog čega je red na disku napravljen. **Popravka (ovaj build):** pri slanju događaj stariji od 20 h dobije vrijeme slanja i trenutnu sesiju, a pravo kašnjenje ide u svojstvo `late` (sati). Za retenciju se ionako koriste `d` i `c`, ne datum događaja. Katalog grešaka #109.

### 2.3 Aptabase CSV export (za čitač)

`src/Features/Export/ExportController.cs`: jedan CSV fajl (ClickHouse `CSVWithNames`), kolone:
`timestamp, user_id, session_id, event_name, string_props, numeric_props, os_name, os_version, locale, app_version, app_build_number, engine_name, engine_version, country_code, country_name, region_name`.
Svojstva su dvije JSON kolone (tekst i brojevi odvojeno); u `string_props` su navodnici zamijenjeni apostrofom — čitač to podnosi. Nema ograničenja broja svojstava; ključ ≤ 40 znakova, tekst ≤ 180, najviše 25 događaja po zahtjevu.

## 3. Događaji

### 3.1 Budžet

Aptabase besplatno: 20 000 događaja mjesečno. Danas: ~1 `day` po aktivnom danu + lijevak. v2 dodaje uglavnom **jedan zbirni događaj po sesiji** (najviše 2 dnevno + ostatak na prelazu dana), ostalo su rijetki jednokratni događaji. Procjena: ~3–4 događaja po aktivnom igraču dnevno → besplatno do **~150–200 DAU**; preko toga Aptabase plan $10 / mj (200 000). Kočnica: `SUMMARY_MAX_PER_DAY` (2 → 1 prepolovi zbir).

### 3.2 `summary` — zbir od zadnjeg slanja (novo)

Šalje se na **pauzi aplikacije** (igrač izađe / zaključa telefon) ako ima nešto novo, najviše `SUMMARY_MAX_PER_DAY = 2` puta dnevno, i ostatak na **prelazu dana**. Svaki događaj nosi **razliku** od prethodnog (nikad ukupno), pa se zbrajanjem svih dobija tačan ukupan broj — i zadnja sesija igrača koji ode ostaje vidljiva (to `day` ne vidi).

| Svojstvo | Značenje |
|---|---|
| `d` | dan od instalacije kad je zbir počeo |
| `e_run`, `e_ad`, `e_field`, `e_chest`, `e_path`, `e_camp`, `e_arena`, `e_journal`, `e_other` | coini **zarađeni** po izvoru (run plijen; ×2 iz reklame; berba na polju; dnevni sanduk; nagrade Level Patha; prodaja u Campu; Arena; ★3 u Journalu; ostalo). Revive vraća pola plijena koji je pad već dao → umanji `e_run`. Integracija build 23 (2026-12-25): `e_goals` = Daily Goals (G1, zadaci + bonus + prenos), `e_chest` = sanduk niza od 7 dana (G2), `e_streak` = Pipov poklon (G4 dnevni, G3 povratak), `e_path` uključuje Endless ciljeve (B15), `e_field` uključuje vijenac pune livade (D3). Integracija build 24 (2026-12-25): `e_week` = Weekly bloom sjemenke sedmice (E3, 150 C jednom sedmično); zlatni grm i kombo grmova ulaze u `e_run` (plijen runa), kombo u Areni u `e_arena` |
| `s_season`, `s_upgrade`, `s_look`, `s_shop`, `s_seed`, `s_other` | coini **potrošeni** po namjeni (sezona; upgrade boosta; izgled; Shop: boosteri / teme / Sir Pip; rano otključano sjeme; ostalo) |
| `cf`, `cx` | prodano u Campu: cvjetova / sjemenki |
| `gb` | zlatnih grmova uzeto u runovima (build 24 § 8.1; i u Endlessu). Kraj poslije Revivea javi samo grmove od pada |
| `bal` | coina u novčaniku u trenutku slanja |
| `f10` … `f25`, `p10` … `p25` | pokušaji levela 10–25 na **čelu puta** (level na kojem Pip stoji; ponavljanje pređenog levela se ne broji): `f` pad, `p` prelaz. Revive = pad se broji, a nastavak runa je isti pokušaj (prelaz se broji, drugi pad ne) |
| `r_double_loot`, `r_revive`, `r_loot_retry` | procijenjena zarada reklama na tom mjestu, u **mikro jedinicama** valute (1 000 000 = 1 USD / EUR) — AdMob paid event |
| `n_double_loot`, `n_revive`, `n_loot_retry` | broj plaćenih prikaza po mjestu |
| `rc`, `rp` | valuta (`USD` …; `MIX` ako ih je bilo više) i najslabija preciznost (0 nepoznato, 1 procjena, 2 izdavač, 3 tačno) |

Država dolazi od Aptabasea iz IP-a (kolona `country_code`), pa se prihod vidi po **državi × mjestu**. Ključ postoji samo ako nije nula.

### 3.3 Rijetki događaji

| Događaj | Kad | Svojstva |
|---|---|---|
| `boost_up` | kupljen nivo staze boosta | `b` staza (`magnet` / `loot` / `twin` / `automerge`), `lv` novi nivo, `se` sezona, `d` |
| `season_unlock` | nova igriva sezona (besplatna ili za coine) | `se`, `paid` 0/1, `n` igrivih sezona sada, `d`, `m` minuta igre ukupno. Prva sezona i sezone od prije ovog builda se ne šalju |
| `first_fail` (T16) | prvi pad u levelu, jednom po instalaciji | `l` level, `r` runova do tada, `d`, `m`. Instalacija koja je već prošla tutorijal prije builda 23 ga ne šalje |
| `guide_skip` (T16) | Skip u lekciji vodiča, jednom po lekciji | `g` lekcija (id iz koda), `st` korak (1…), `n` koraka u lekciji, `d` |
| `weekly_bloom` (build 24, E3) | ★ sjemenke sedmice spojen u Areni — Weekly bloom, najviše jednom sedmično | `s` sezona te vrste, `d` |
| `look_buy` (build 24, kozmetika 2) | izgled kupljen za coine (zbir `s_look` ide i bez ovoga) | `it` id izgleda iz kataloga, `c` cijena, `d` |
| `consent` (T16) | ishod Googleovog UMP-a, kad se razlikuje od zadnjeg poslanog | `o` `not_required` / `obtained` / `required` / `unknown`, `f` prozor je bio prikazan 0/1, `ok` smiju se tražiti reklame 0/1, `d` |

### 3.4 Događaji o greškama — ISKLJUČENI (`AnalyticsEvents.ERROR_EVENTS_ENABLED = false`)

Rade tek kad vlasnik objavi novu politiku i promijeni Data safety (§ 5–6), pa jedan red u kodu postane `true`. Do tada se ne piše ni marker sesije.

| Događaj | Kad (pri pokretanju igre) | Svojstva |
|---|---|---|
| `err_unclean` | prošla sesija je završila dok je igra bila **na ekranu** (pad, ANR, ubijena u prvom planu). Izlazak u pozadinu, gašenje iz recents i Android koji ubije igru u pozadini se **ne** broje | `d`, `n` koliko puta od zadnjeg slanja, `sb` 1 = isti build kao sada |
| `err_save_restored` | save učitan iz `.tmp` ili `.bak` (živi fajl nedostaje ili je nečitljiv) | `d`, `n`, `src` `tmp` / `bak` |
| `err_save_unreadable` | nijedan fajl savea nije čitljiv: sklonjen u `corrupt-*` (nova igra) ili blokiran | `d`, `n`, `q` 1 sklonjen / 0 blokiran |
| `err_clock` | sat uređaja je bio više od 2 dana ispred i vraćen je; dan igre se vratio na današnji (review N-46, katalog #414). Šalje se kad hub prvi put pita dan igre, ne pri startu | `d`, `n`, `a` koliko je sat bio ispred: 3 (3–6 dana) / 7 (7–29) / 30 (30+), `f` 1 = današnji dan je svjež (nagrade odmah) |

**Jednom dnevno po vrsti:** prvi slučaj u danu se šalje odmah; sljedeći istog dana se samo broje i idu u `n` sljedećeg slanja. Marker sesije: `user://session_state.cfg` (`fg` na startu i povratku, `bg` na pauzi i zatvaranju).

## 4. Arhitektura

- **`AnalyticsEvents`** (bez mreže i sata, GUT) — novo stanje u `analytics.json`: `tally` (zbir), `tally_day`, `summary_day` / `summary_sent`, `fails` (padovi na čelu puta po sezoni), `seasons_known`, `guide_skips`, `consent_last`, `errors` (dan + broj na čekanju), marke `first_fail`. Stari fajl (build 20–22) se čita bez greške; `first_fail` se označi ako je `tutorial_done` već poslan; sezone se prvi put samo upišu.
- **`GameState`**: `signal analytics_note(kind, data)` i `note_analytics()`. `_add_coins(amount, source)` / `_try_spend_coins(amount, sink)` dobiju izvor (podrazumijevano `other`, pa stari pozivi rade). Kraj runa (`finish_run`), upgrade boosta i prodaja u Campu šalju bilješku. `save_load_report` kaže kako je save učitan (za greške).
- **`AdManager`**: `signal ad_paid(placement, micros, currency, precision)` (iz `admob_backend.set_paid_listener`) i `signal consent_result(outcome, form_shown, can_request)`.
- **`GuideOverlay`**: Skip → `Analytics.note_guide_skip(id, korak, koraka)`.
- **`Analytics`** (autoload): spaja signale, šalje zbir na pauzi, sezone provjerava uz `_check`, greške pri startu, pa stari događaji dobiju `late`.
- **`SessionMarker`** (`scripts/analytics/session_marker.gd`): čitanje / pisanje markera sesije.
- **`retention_forecast.py aptabase --csv export.csv`**: čita Aptabase CSV → retencija po kohorti (D1 / D3 / D7 / D14 / D30 s intervalom), lijevak, prihod po državi × mjestu (+ eCPM), ekonomija, leveli 10–25 (prolaz po pokušaju), T16, greške, `ad_fail`, `update_*`; `--forecast --installs N` pušta izmjerenu retenciju kroz postojeći model.

Pillar 2: ništa ne mijenja igru, cijene ni reklame — samo broji. Ne krši ga.

## 5. Prijedlog izmjene politike privatnosti (tačan tekst)

> Izvor je `privacy/index.html`; push u `master` koji dira `privacy/**` ga **odmah objavi** (GitHub Pages). Zato ga ova sesija **ne mijenja** — vlasnik odobri tekst, pa se zamijeni u jednom commitu prije uploada builda 23.

**a) „Last updated"** → datum objave (npr. `January 10, 2027`).

**b) Kratka verzija, treća stavka** — zamijeniti sa:

> The game sends anonymous usage statistics (for example how many days after installing you play, how far you got, how many coins you earn and spend, and whether the game closed unexpectedly) to Aptabase, an analytics service in the EU. They contain no advertising ID, device ID, name or account, and your IP address is not stored.

**c) § 2, red „Anonymous usage statistics", prva kolona** — zamijeniti sa:

> Anonymous usage statistics: install date and which day after installing you play; levels reached, runs, minutes played and ads watched per day; how often levels 10–25 are passed or failed; coins earned and spent by source (for example runs, harvests, Camp sales, boosts, seasons); boosts upgraded and seasons unlocked; tutorial lessons you skip, and whether Google's consent form was shown and answered; the estimated revenue of ads shown and where in the game they were shown; if an ad could not be loaded, the reason (for example no ad available); game milestones (for example finishing the tutorial); technical error reports: whether the previous session ended unexpectedly, and whether your saved game had to be restored from its backup copy or could not be read; app version, operating system and version, device model, language setting, and a random session number that changes each time you open the game. Your IP address is used only to estimate your country and is not stored.

**d) Isti red, kolona „Why"** — zamijeniti sa:

> To learn how many players come back, where the game is too hard or boring and whether its economy is fair, and to find and fix crashes and lost saves, so we can improve it.

**e) § 5 What we do not collect** — dodati stavku:

> Our error reports do not contain crash logs with your data, the contents of your saved game, or any text you typed.

**f) § 6 Legal bases, „Legitimate interests"** — zamijeniti sa:

> Legitimate interests — showing non-personalised ads to fund the free game, preventing ad fraud, anonymous usage statistics and error reports to improve the game and keep it working, and answering your support emails.

Ostale sekcije (7 čuvanje 5 godina, 10 EU, 11 šifrovanje) već pokrivaju i nove podatke.

## 6. Prijedlog za Google Play → Data safety

Promjena je **samo jedan novi tip podatka**; sve ostalo iz [[../play-console-sutra|play-console-sutra]] § 4 ostaje.

| Kategorija → tip | Collected | Shared | Ephemeral | Required / optional | Svrha |
|---|---|---|---|---|---|
| App info and performance → **Crash logs** (NOVO) | **Yes** | **No** (Aptabase je obrađivač za nas) | No | **Required** (nema isključivanja u igri) | **Analytics** |
| App info and performance → Diagnostics | već Yes | već | — | — | Analytics već označen — save vraćen / nečitljiv spada ovdje, bez promjene |
| App activity → App interactions | već Yes | već | — | — | Analytics već označen — coini, leveli, Skip, pristanak, prihod reklama spadaju ovdje, bez promjene |

- *Financial info* se **ne** označava: procijenjena zarada reklame je podatak o reklami, ne o igračevom novcu.
- Opšta pitanja (šifrovanje, brisanje) se ne mijenjaju.
- Ako se igra kasnije pošalje na Apple: *App Privacy → Diagnostics → Crash Data*, „Not linked to user", „Analytics".

## 7. Testovi

- GUT `test_analytics_v2.gd` (model): zbir — izvori, delta, ključevi samo iz fiksnih lista, limit 2 dnevno, prelaz dana, preživi restart; leveli samo 10–25 i samo čelo puta, revive; prihod reklama po mjestu, valuta, preciznost; `boost_up`, `season_unlock` (bez poplave za stare instalacije), `first_fail` jednom, `guide_skip` jednom po lekciji, `consent` samo na promjenu; greške — isključene po defaultu, jednom dnevno, `n` broji propuštene; stari događaji → `late` i nova sesija; nijedno svojstvo nije slobodan tekst ni ID (provjera tipova i dužina na svim novim događajima); stari `analytics.json` i pokvaren fajl.
- GUT `test_analytics_v2_hooks.gd`: GameState šalje bilješke s pravim izvorom (run, ×2, revive, berba, sanduk, Level Path, Camp prodaja, upgrade, sezona, izgled, Shop); `save_load_report` (`.bak`, nečitljiv); `SessionMarker`.
- GUT `test_ad_manager.gd` (+2): AdManager `ad_paid` s pravim mjestom (double_loot, loot_retry), zastavica „reklama preko ekrana“ (rewarded, neuspjeh, interstitial) i `consent_result` / `last_consent` (stari backend = unknown).
- Python `test_retention_forecast.py`: čitač CSV-a (apostrofi u JSON-u, prazna svojstva, oba formata vremena), retencija po kohorti, prihod po državi × mjestu, leveli, greške.
- Smoke `analytics_v2_smoke`: pravi HTTP do lokalnog servera kroz pravi tok GameStatea (run pad / prelaz, Camp prodaja, ×2, pauza → `summary` stigne s tačnim zbirom).
- Povezani smokei (`-CleanSave -Workers 1`): analitika, run / Revive, ×2, Camp prodaja, sanduk, berba, Level Path, upgrade, sezone, Shop, vodič, tutorijal, save. Pun `smoke-all` ide na integracionoj grani build 23.

## 8. Odluke za vlasnika

1. **Objava politike + Data safety** (§ 5–6). Preporuka: odobri tekst → glavna sesija ga upiše u `privacy/index.html` i pushne **prije uploada builda 23**; u Play Consoleu dodaj *Crash logs*; tek tada `ERROR_EVENTS_ENABLED := true` (jedan red, `game/scripts/analytics/analytics_events.gd`) u istom buildu. Bez objave događaji o greškama ostaju ugašeni, a ostatak v2 radi (spada u već prijavljene *App interactions* / *Diagnostics*) — ali tekst politike i za njih treba biti tačan, zato preporuka: objaviti prije uploada.
2. **Budžet Aptabasea** (§ 3.1). Preporuka: ostati na besplatnom; jednom mjesečno pogledati potrošnju u Aptabaseu; preko ~150 DAU ili plan $10 / mj ili `SUMMARY_MAX_PER_DAY = 1`.
3. **Isključivanje statistike u Settingsu?** Preporuka: ne sada (anonimno, legitimni interes, nema ID-a); vratiti se ako dođe pitanje igrača ili recenzija.
4. **Leveli 10–25 u svim sezonama zajedno** (ne samo prva sezona). Preporuka: zajedno — veći uzorak; težina levela N je ista u svim sezonama.

## 9. Šta ostaje (poslije ovog posla)

- Prvi pravi Aptabase CSV export → pustiti `retention_forecast.py aptabase` i provjeriti format vremena i apostrofa na pravom fajlu.
- Kad igrač izgubi save, `ActivityLog` kreće od dana 0, a `analytics.json` pamti stari `sent_day` → `day` šuti dok se dan ne prestigne (postojeće, rijetko; `err_save_unreadable` će pokazati koliko često).
- Aptabase dashboard: provjeriti da li pokazuje zbir brojčanih svojstava (izvor to nije potvrdio); ako ne, sve se čita iz CSV-a.

## Status

**U kodu (2026-12-25), grana `claude/analytics-v2-a41dcb`, čeka merge i odluke vlasnika (§ 8).** Događaji o greškama su isključeni (`ERROR_EVENTS_ENABLED = false`).

- Python `test_retention_forecast.py`: 32 / 32.
- GUT (cijela svita, prazan APPDATA): **310 / 310**. U prvom prolazu pao je samo novi test za nečitljiv save (GUT broji grešku JSON parsera kao neočekivanu) — popravljen s `assert_engine_error_count(1)`, kao postojeći test za pokvaren save; dodan test izvora sanduk / berba / Level Path.
- Smoke `analytics_v2_smoke` OK (8 događaja do lokalnog servera; zbir zarade − potrošnje = promjena novčanika).
- Povezani smokei (`-CleanSave -Workers 1`, 23 komada: analitika, run / Revive, ×2, Camp prodaja, sanduk, berba, Level Path, upgrade, sezone, Shop, vodič, tutorijal, save): **21 / 23** u prvom krugu, uz 8–15 Godot procesa drugih sesija. `field_harvest_smoke` je pao na vremenu („machine busy“, berba 10 s) i sam prolazi. `level_path_smoke` pada na provjerama s rokom (otvaranje staze za 0,56 s, banner „25 / 25“ za 2 s); A/B: isti pad i na osnovnom kodu `6ebfd5f`, a na ovoj grani jednom pao baš kao osnovni — zavisi od opterećenja, ne od ove izmjene.
- Pun `smoke-all` se ovdje ne vrti (odluka glavne sesije 2026-12-25): ide na integracionoj grani kad se build 23 grane spoje.
