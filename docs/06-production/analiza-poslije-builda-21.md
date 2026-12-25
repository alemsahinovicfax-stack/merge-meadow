---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, analiza, backlog, ideje, poslije-launcha]
povezano:
  - CHECKPOINT
  - plan-fix-tel-10
  - verzije-nakon-launcha
  - scope-i-granice
  - ideje-kad-predloziti
  - trziste-analiza-2026-12
ai_sažetak: "Duboka analiza 2026-12-18: šta ostaje poslije builda 21 (FIX-TEL-10 nije uključen). Pet hitnih tehničkih nalaza (aplikacija prijavljena Androidu kao 'accessibility' umjesto igre, rupa u snimanju savea, dev skripte u Play paketu, nema simbola za rušenja, nema backupa napretka), rokovi (DG-01 ~7.1., Featuring ~sredina januara, Indie Corner ~25.2., API 37 do avgusta 2027), zarada, rast, analitika, tehničko zdravlje, 86 ideja koje čekaju (provjereno u kodu) i 17 namjerno odbačenih, zastarjeli dokumenti i odluke za vlasnika."
---

# Šta ostaje poslije builda 21 — duboka analiza (2026-12-18)

> Igra je **live na Google Playu od 2026-12-17** (build 20, v1.0.1). Ovdje je **sve što ostaje izvan builda 21**: FIX-TEL-10 (10a–10e), filter reklama G → PG i sitnice koje su već urađene za build 21 namjerno nisu uključene.

**Kako je rađeno:** četiri odvojene analize su pregledale:
- posao: zarada, Play Store, rast, analitika, pravno, iOS;
- svu produkcijsku i dizajn dokumentaciju;
- kod i tehničko zdravlje, uključujući paket koji je stvarno otišao na Play;
- sve zapisane ideje, s provjerom za svaku je li već u kodu.

Najvažnije nalaze sam zatim lično provjerio u kodu i u AAB-u builda 20. Oni su označeni s ✔.

**Oznake:**
- **Veličina:** S = sati, M = 1–3 dana, L = sedmica ili više.
- **P2:** usklađenost s Pillar 2 (Fair F2P).
- **Ko:** 👤 vlasnik, 🤖 agent.

---

## Ukratko

1. **Pet hitnih tehničkih stvari koje nisu u planu builda 21** (§0). Najvažnija: build 20 se Androidu predstavlja kao **aplikacija za pristupačnost, a ne kao igra** ✔. Popravka je jedna postavka.
2. **Rokovi se bliže:**
   - Daily Goals (DG-01) do ~7. januara;
   - prijava za Featuring do ~sredine januara;
   - Indie Games Corner do ~15. januara (ispravka 2026-12-24: ranije je pisalo ~25. februara);
   - novi target SDK (API 37) do avgusta 2027.
3. **Zarada je tanka po dizajnu:** samo 2 rewarded dugmeta, oba na ekranu plijena, plus rijetki interstitial. Kupovine pravim novcem su blokirane jer BiH nije merchant zemlja.
4. **Rast:**
   - nema traženja ocjene u igri ni dugmeta „Rate“ ✔, a ocjena ≥ 3.8 je uslov za Featuring i Indie Corner;
   - screenshotovi na Playu su iz oktobra;
   - nema videa.
5. **Sadržaj:** angažovan igrač potroši sadržaj za ~3–4 sedmice. Ember Fen (8. sezona) je ~90 % gotov i čeka ✔.
6. **Ideje:** 86 ideja čeka da se pozovu, a 17 je namjerno odbačeno (samo nabrojane). Tri zanimljiva otkrića:
   - **Mochi** se više ne može izabrati ✔;
   - **Pipove reakcije na tap** su spremne, ali nisu uvezane ✔;
   - **svi zvukovi su još privremeni**, generisani (83/83) ✔.

---

## 0. Hitno, a nije bilo u planu builda 21

> **Odlučeno 2026-12-18:** sve iz § 0, Auto Backup i brze dorade idu u build 21 → [[plan-fix-tel-10]] 10f i 10g. Sve ostalo je u [[plan-build-22]].

| # | Šta | Zašto je bitno | Dokaz | Vel. | Ko |
|---|---|---|---|---|---|
| 0.1 | **Kategorija aplikacije: „Accessibility“ → „Game“** | Postavka `package/app_category=0` u sva tri Android preseta znači *Accessibility* (Game je `2`). Zato manifest na Playu kaže `appCategory="accessibility"`. Android 16 na tabletima i preklopnim telefonima ignoriše zaključanu orijentaciju za aplikacije s target SDK 36, osim za **igre**, a igra se prepoznaje upravo po ovoj kategoriji. Bez popravke se igra na tabletu može okrenuti i rastegnuti. Utiče i na Game Mode i na način kako sistem vodi aplikaciju. | ✔ `game/export_presets.cfg:52,553,787`; ✔ manifest u `export/android/merge_meadow.aab` | S (5 min) | 🤖 |
| 0.2 | **Rupa u snimanju savea** | Pri snimanju igra prvo **obriše** stari fajl, pa tek onda stavi novi na njegovo mjesto. Ako Android ugasi igru tačno između ta dva koraka (rijetko, npr. pri izlasku iz igre), sljedeći start ne nađe save, ne pogleda `.tmp` ni `.bak` i krene **kao nova igra**. Nakon dva snimanja nestaje i dobar `.bak`, pa je napredak trajno izgubljen. | ✔ `game_state.gd:371-373` (nema savea = nova igra), ✔ `:645-650` (brisanje pa preimenovanje) | S | 🤖 |
| 0.3 | **Pokvaren save šuti** | Ako su i save i `.bak` nečitljivi, igra radi na praznom stanju i **više nikad ne snima**: nema poruke ni analitike. Bolje je loš fajl skloniti sa strane (`player_save.corrupt-<vrijeme>.json`), krenuti iznova, jednom obavijestiti igrača i poslati analitički event. | ✔ `game_state.gd:397-400, 581-583` | S | 🤖 |
| 0.4 | **Dev skripte i alati idu u Play paket** | Build 20 nosi 340 fajlova iz `scripts/dev/` (~1 MB) i 32 iz `tools/` (npr. `grant_test_seeds`). Nisu dostupni iz igre, ali su višak veličine i poklon svakom ko dekompajlira igru. Rješenje: dodati `scripts/dev/*, tools/*` u filter izuzetaka **samo za AAB preset**. APK preset ih mora zadržati jer `phone-like-run.ps1` iz njega pokreće testove. | ✔ prebrojano u AAB-u builda 20; `export_presets.cfg:515` | S | 🤖 |
| 0.5 | **Simboli za rušenja (native debug symbols)** | Play prikazuje žuto upozorenje: bez simbola se rušenja u Android vitals ne mogu pročitati. Godot uz svaku verziju daje zip sa simbolima za Android template. Za build 20 se može uploadovati **odmah, bez novog builda** (Play Console → App bundle explorer → Downloads → Native debug symbols). Dodati to i kao korak u `release-check.ps1`. | `play-uploads.md:24`; `game/android/build/build.gradle:127` (`debugSymbolLevel 'NONE'`) | S | 👤 upload, 🤖 checklista |

**Odluka za vlasnika, uz §0 — napredak na novi telefon:** Googleov automatski backup je isključen (`user_data_backup/allow=false` ✔ u sva tri preseta). Zato igrač koji promijeni telefon ili reinstalira igru **gubi sav napredak**, a to je među najčešćim žalbama u ovom žanru (`trziste-analiza-2026-12.md:129,412`).
- `allow=true` uključuje besplatni Android Auto Backup na igračev Google Drive, oko jednom dnevno. Cloud save s računom je v2 i velik posao.
- Preporuka: uključiti u buildu 21 ili 22, uz popravku 0.2.

---

## 1. Rokovi (od launcha 2026-12-17)

| Kad | Šta | Napomena |
|---|---|---|
| **ova sedmica** 👤 | Backup keystorea i lozinke **van laptopa**, ne samo u Grok chatu | Gubitak upload ključa znači spor reset preko Googlea (`launch-prep-plan.md:64`) |
| **ova sedmica** 👤 | Simboli za build 20 (0.5); email upozorenja za Android vitals; prvu sedmicu vitals gledati svaki dan | `aso-google-play.md:95` |
| ~2026-12-24 | Prvi D7 podaci za grupu igrača s launcha | samo za informaciju; prvi D30 je ~2027-01-16 |
| **~2027-01-07** (sedmica 3) | **DG-01 Daily Goals** i novi dugoročni cilj (Ember Fen ili Endless cilj) | `verzije-nakon-launcha.md:46,53`; `procjena-igraca.md:141` |
| **~sredina januara 2027** | **Featuring Nomination** za mart; zadnja šansa je ~sredina februara (za april), a datum mora biti ≤ 120 dana od launcha (~2027-04-16) | Forma traži D1/D7/D30, ARPDAU, UA plan i pitch deck; ocjena ≥ 3.8 (`trziste-analiza-2026-12.md:357`). **Ispravka 2026-12-24:** forma ne prima ažuriranja, pa se prijavljujemo kao **nova igra**, a Major update je samo argument u tekstu. Preporuka: poslati 2027-01-18 sa željenim datumom 2027-03-18 ([[06-production/build-23/featuring-store-paket\|featuring-store-paket]] § 1) |
| prije featuringa | **BAL-01:** zid za casual igrače na L15–20, provjeriti u Aptabaseu (`level_10 → level_15`) | `trziste-analiza-2026-12.md:408` |
| **~2027-01-15** | **Indie Games Corner**: poslati čim je ocjena ≥ 3.8. *Ispravka 2026-12-24:* forma kaže da se nove igre ističu „1-2 months after the release date", dakle ~17.1.–17.2.2027. Ranije je ovdje pisalo ~2027-02-25 („prozor od 10 sedmica"), ali 10 sedmica se u formi odnosi na igre koje tek izlaze | ocjena ≥ 3.8 (`aso-google-play.md:99`); [[06-production/build-23/featuring-store-paket\|featuring-store-paket]] § 2 |
| proljeće 2027 | Godot 4.7.x zakrpa i nadogradnja templatea za **API 37** | Google svake godine diže target SDK; API 37 se očekuje do avgusta 2027 i ukida izuzetak za velike ekrane |

---

## 2. Sadržaj i zadržavanje igrača (retention)

- **DG-01 Daily Goals** (M · P2 OK): 3 dnevna zadatka i bonus. **Pola backenda već postoji**: Arena ima skriveni jedan dnevni zadatak s nizom (streak), ali mu je UI namjerno sklonjen (`economy/arena.gd:20-157`, ARENA-04 / HOME-15). Odobreno za v1.1.1; zapisano u 5+ dokumenata.
- **Ember Fen, 8. sezona — ~90 % gotova** ✔ (S–M):
  - kit, 18 cvjetova, 3 muzičke teme i kartica „Coming soon“ postoje;
  - zaključava je `TEST_LOCK_PAID_ID := "ember_fen"` (`seasons.gd:28-29`) i `"soon": true` (`seasons_kit.json:15271`);
  - treba joj cijena, redoslijed i playtest.
  - Najjeftiniji „Major update“: daje novu potrošnju za coine (10000), povod za karticu u Play promotivnom sadržaju i za post na Redditu.
- **Kad nestane sadržaja:** prosječan igrač je gotov za ~27 dana (25 min/dan), vješt za ~21. Coini nemaju dugoročnu svrhu kad se kupe sve tri teme (~dan 41–50; `coin-ponude-simulacija.md`). **Simulacija je zastarjela:** računa s 20 levela, prije 25-levelskih sezona i berbe s polja (`sadrzaj-trajanje-simulacija.md:20`).
- **Endless cilj** (S–M): danas postoji samo rekord i „New best!“ (`level_path.gd:149-158`), bez nagrada. To je cilj za igrače koji su prešli sve.
- **Niz dana i poklon za povratak** (T1 + T3, S–M · P2 OK bez kazne za propušten dan): dnevni poklon je danas ravnih 75 coina + 5 sjemenki (`game_state.gd:40-41`).
- **Lokalne notifikacije**, samo uz pristanak, max 1 dnevno („Tvoje polje je procvjetalo“) (M): ne postoje ✔ (`post_notifications=false`, `export_presets.cfg:163`).
- **Generator levela** („mjesec 2“): vjerovatno zastario jer sada ima 25 levela po sezoni i Endless (`scope-i-granice.md:70`), ali to niko nije odlučio. **Odluka:** zatvoriti ga ili ostaviti.

## 3. Zarada (reklame i kupovine)

**Danas u igri ✔:**
- rewarded samo `double_loot` i `revive`, oba na ekranu plijena, i tek poslije tutorijala (`ad_manager.gd:161`);
- interstitial samo na Retry: max 1 na 3 ponavljanja, ≥ 3 min razmaka, nikad u prvoj sesiji (`ad_manager.gd:40-62`);
- nema bannera, app-open reklame ni remote configa.

**Šta se može dodati, a da Pillar 2 ostane netaknut** (sve opciono i s limitom):
- **Nova rewarded mjesta** (S–M svako): ×2 dnevni poklon, ×2 škrinje na Level Pathu, ×2 berba ili „izrasti odmah“ na polju, dnevni „free coins“ u Shopu s limitom, „kreni s boostom“. Pillar 2 dozvoljava rewarded u prirodnim pauzama (`design-pillars.md:38-42`). Ovo je direktan odgovor na „više reklama i više zarade“.
- **Remote config** (S): mali JSON na GitHub Pages za učestalost interstitiala, bez novog builda.
- **Medijacija** (M): **17 adaptera je već u projektu** ✔ (applovin, meta, unity_ads, mintegral, pangle, …; `game/addons/admob/android/bin/`), ali nijedan nije uključen. Diže popunjenost (fill) u zemljama sa slabom potražnjom, što je upravo uzrok „No ad now“. Svaka mreža traži svoj račun, red u `app-ads.txt`, listu partnera u UMP-u i izmjenu politike privatnosti i Data safety. **Raditi tek kad 10d `ad_fail` pokaže koliki je udio no-filla.**
- **A/B test interstitiala i dnevni limit** (S): kao zaštita za Pillar 2 (`design-pillars.md:81`).
- **Interstitial pri izlasku iz Arene** (S · ⚠): samo uz A/B test (`merge-arena-v1.1.md:239`).
- **Filter T** (S · ⚠): samo ako `ad_fail` i s PG pokaže puno no-filla. Rizik za brend; odluka vlasnika.

**Kupovine pravim novcem (IAP):**
- Kod je kompletan, ali isključen (`IAP_ENABLED := false` ✔). Blokada je pravna: BiH nije merchant zemlja, pa treba firma ili prebivalište u podržanoj zemlji (`play-console-sutra.md:21-37`).
- **Prije uključivanja moraju se donijeti dvije dizajn odluke** ✔:
  - s uključenim IAP-om teme se **više ne prodaju za coine** (`sells_for_coins` traži da je IAP isključen; `monetization_config.gd:39-41`), što bi izdalo igrače koji štede 10000 coina. Treba odluka o dvojnoj cijeni;
  - Starter Pack ima tajmer od 7 dana (`:104`), a tajmeri krše Pillar 2.
- **Nikad provjereno na uređaju:** prava Play kupovina, interstitial, Double Loot do kraja (zbog no-filla) i FPS/baterija s AdMob SDK-om (`launch-prep-izvjestaj.md:53-57`).
- **Realna očekivanja:** ARPDAU $0.01–0.03, a eCPM pada 20–40 % iz decembra u januar. Decembarske brojke ne treba produžavati na ostatak godine (`trziste-analiza-2026-12.md:309,404`).

## 4. Rast i Play Store

- **Traženje ocjene u igri (In-App Review) i dugme „Rate“ u Settings** (S–M): ✔ nema ih u kodu. Ocjena ≥ 3.8 je ulaznica za Featuring i Indie Corner, pa ih treba **prije prijave za Featuring**. Treba odluka o scopeu (`aso-google-play.md:106-107,249-251`).
- **Prijave za Featuring / Indie Corner** (M): treba pitch deck i press kit stranica; 🤖 piše nacrte, 👤 predaje.
- **Store paket:**
  - novi screenshotovi iz trenutnog builda: današnjih 7 je iz oktobra, sa starim Home ekranom i ★, i nema „25 levels“ snimka (`aso:208-212`);
  - video od 15–30 s: neke Play površine bez videa ne prikazuju igru;
  - potvrditi tagove (Casual/Merge/Runner, P4);
  - pregled pre-launch reporta (P6);
  - provjera rada bez interneta (P7), da bi se smjela koristiti riječ „offline“.
- **A/B test listinga** (S): tek kad bude ~100 posjeta dnevno.
- **Prevedeni listinzi**, prvo njemački (S–M), i kasnije prava lokalizacija igre (L). Igra nema nikakav sistem za prevode (0 poziva `tr()`, ~119 tekst-konstanti, ~277 tekstova u `data/*.json`). Lokalizacija je OUT v1 (`scope-i-granice.md:81`). **Odluka.**
- **Marketing** (`trziste-analiza-2026-12.md:343-372`):
  - Reddit (prvo učestvovati, pa objaviti), 3–5 kratkih klipova sedmično, Godot showcase, pitch za Pocket Gamer;
  - Discord tek na ~50–100 DAU;
  - CPI test od €50–100 samo kad tier-1 D1 ≥ 25 % i D7 ≥ 5 %.
- **Ime:** postoji 6+ drugih igara „Merge Meadow“. Provjera zaštitnog znaka nije urađena; pratiti.
- **Odgovori na recenzije:** šabloni su spremni (`aso:125-132`), treba samo rutina 👤.

## 5. Analitika

**Postoji:** Aptabase šalje `day`, `return_d1…d30` i lijevak (`tutorial_done`, `first_merge`, `level_5/10/15/25`, `season_2`). Ciljevi su zapisani:
- D1 ≥ 28 %, D7 ≥ 7 %, D30 ≥ 2 %;
- stop-signal: D1 < 20 % ili D7 < 3 %, gledano na tier-1 grupi (`procjena-igraca.md:43-51`).

**Fali:**
- **prihod po igraču, državi i mjestu reklame**: nema AdMob paid-event praćenja, AdMob se čita ručno;
- **ekonomija**: nema događaja za zarađene i potrošene coine, kupovine tema, Sir Pipa i boosta, prodaju u Campu i upgradeove;
- **padovi po levelu** L10–L25: upravo to je potrebno za BAL-01;
- **greške i rušenja**: nema crash reportinga ✔. Prijedlog: Aptabase eventi jednom dnevno za „prošla sesija završila nečisto“, „save vraćen iz backupa“ i „save nečitljiv“. **Prvo** izmijeniti politiku privatnosti i Data safety (`privacy-policy-draft.md:58`);
- čitač Aptabase CSV-a za `retention_forecast.py` (`procjena-igraca.md:127`).

**Rutina 👤:** sedmično 15 min (instalacije, D1/D7, AdMob prikazi, recenzije), mjesečno D30 i prognoza. Besplatni Aptabase pokriva ~500 DAU, poslije toga $10 mjesečno.

## 6. Tehničko zdravlje

**U redu ✔:**
- target SDK 36 (Play zahtjev od avgusta 2026);
- poravnanje na stranice od 16 KB za arm64;
- AdMob plugin 5.1.0 i UMP 4.0.0 su aktuelni;
- dev alati su svuda zaključani iza `OS.is_debug_build()`;
- snimanje ima `.bak`, migracije i snimanje u pozadini.

**Za popraviti ili isplanirati:**
- **`game_state.gd` je opet narastao:** 2860 redova ✔, a poslije refaktora u septembru imao je 1898. Prijedlog je „Faza 8“ izvlačenja koda **poslije builda 21**, jer 10a i 10b mijenjaju upravo taj fajl. Ukupno je 11 skripti preko 1000 redova.
- **Nema CI-ja:** svi testovi su lokalni (~20 min po kapiji). Prijedlog: GitHub Actions s headless GUT testovima i smoke testovima na čistom saveu pri svakom pushu. `ios-xcode-export.yml:26` koristi `secrets` u `if:`, što GitHub ne dozvoljava.
- **Testovi ovise o saveu programera:** ranije je zapisano da ih 8 pada sa stvarnim saveom (`telefon-playtest-1210-izvjestaj.md:76`), a #91 je popravio samo stranu čistog savea. → *Provjereno danas: i dalje 8, vidi §6a.*
- **Vremenski osjetljivi testovi:** njih ~8 mjeri vrijeme (audio, field_grey, field_harvest, field_pip_walk, field_ready_cue, fix_tel6, home_layout, run_lane_swipe) i povremeno padne pod opterećenjem. Bolje je da čekaju stanje nego vrijeme.
- **Performanse nikad mjerene na pravom telefonu:**
  - nema definisanog minimalnog uređaja; cilj RAM < 150 MB nikad izmjeren (`performanse.md:17,228,236`);
  - paket i dalje uključuje 32-bitne telefone i Android 7 (1–2 GB RAM), a niko ih nije testirao;
  - prijedlog: jedan prolaz na jeftinom telefonu (FPS i RAM u runu, Areni i hubu) i pregled pre-launch reporta i vitals.
- **Veličina:** AAB 73 MB, instalacija 46 MB (ispod cilja od 80 MB). Može se smanjiti: R8 za Java dio (dex 19 MB), izbacivanje dev skripti (0.4) ili vlastiti Godot template bez 3D modula.
- **Sitnice (S):**
  - dev „test vreća“ je po defaultu **uključena** (izazvala greške #84 i #91) → isključiti po defaultu;
  - `TEST_LOCK_*` u `seasons.gd` je zapravo pravi produkcijski lokot → preimenovati;
  - mrtva varijabla `skip_debug_season_unlock`;
  - zastarjeli TODO u `monetization_config.gd:48`;
  - AdMob Android binarni fajlovi su u `.gitignore` → arhivirati kopiju.
- **Godot 4.7.0 → 4.7.x zakrpa** (M): novi templatei, nova provjera u `android-export.ps1:76` i novi zip sa simbolima.

### 6a. Testovi sa stvarnim saveom (provjera 2026-12-18)
Puni krug smoke testova s **kopijom vlasnikovog savea** (`smoke-all.ps1 -Workers 3`, stvarni save nije diran): **109/117 OK** za 11.8 min. Pada istih 8 kao 2026-12-10: `camp_boost_reserve`, `camp_crystal_select`, `camp_hold_floor`, `camp_layout`, `camp_trade_hold`, `camp_section_fixed` i `camp_trade_select` (timeout), te `home_layout`. Na čistom saveu prolaze (osim povremenog vremenskog pada `camp_hold_floor`), pa **nije greška u igri, nego testovi pretpostavljaju početno stanje**:
- Camp testovi s pravim saveom ne nađu očekivani ekran ili čvorove („Trade nodes missing“, „wrong scene“) ili pozivaju funkciju na pogrešnom kontroleru (`set_meta_hub_mode`, `_refresh_garden_card` na `meta_hub_controller.gd`) — ruta pri pokretanju sa saveom je drugačija nego bez njega;
- `home_layout` očekuje prazno Frost Orchard polje („Meadow 0 /“), a save ima „Meadow 3 / 13“.

Kapija `release-check.ps1` ih zato ponovi na čistom saveu i prođe. **Popravka (S–M, 🤖):** svaki od ovih 8 testova na početku postavi svoje stanje (kao #91 za čist save) ili se pokreće s izolovanim praznim saveom — onda kapija ne treba drugi krug i pad sa stvarnim saveom opet znači pravu grešku.

## 7. Ideje koje čekaju da se pozovu (86)

**Šta je uključeno:** samo ideje koje su zapisane i **nisu namjerno odbačene**. Svaka je provjerena u kodu. Izostavljeno je sve iz FIX-TEL-10.

**Izvori:**
- svi `ideje-*.md`, `verzije-nakon-launcha`, `scope-i-granice`, playtest izvještaji i planovi;
- design-draft brifovi i izvještaji;
- 18 odjeljaka „Ideje van zadatka“ u README-ovima CD paketa (`design_handoff_*`).

**Šest otkrića vrijednih pažnje:**
1. **Mochi se više ne može izabrati** ✔. Otključava se na Camp Lv 2, ali `try_set_active_companion` nema nijednog pozivaoca u igri. Picker je nestao u redizajnu Campa, i to **ne namjerno**: changelog ga vodi kao urađenog, a odluke o uklanjanju nema. Novi igrači ga nikad ne mogu dobiti.
2. **Pipove reakcije na tap (giggle → hop → huff → flop) i 16 sezonskih interakcija s rekvizitima postoje u podacima, ali nisu uvezane** ✔. `UiPip.behaviors()` nema pozivaoca (`data/pip/behaviors.json`).
3. **Dnevni zadatak u Areni se prati, ali se ne prikazuje.** To je polovina backenda za DG-01.
4. **Ember Fen je ~90 % gotov** ✔ (§2).
5. **Svi zvukovi su privremeni:** 83/83 su generisani ✔ (`data/audio/sounds.json`).
6. **Pristupačnost se kosi s dizajnom:** od FIX-TEL-8 se rijetkost razlikuje **samo bojom** (plava/ljubičasta/zlatna), a `pristupacnost.md:15-17` i CD brifovi traže da se rijetkost vidi i u sivoj slici. Uklanjanje ★ je bila namjerna odluka, pa ovdje treba **nova odluka** (npr. oblik okvira umjesto zvjezdica).

### A. Prvo iskustvo (3)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| Ilustrovana ruka i kartice za tutorijal | nacrtana ruka umjesto strelice | ne (`guide_overlay.gd` crta strelicu) | S–M · OK |
| Uvod od jedne rečenice / Pipova želja | „Help Pip bring color back…“ | ne | S · OK |
| „Bush bonus!“ savjet za prvi grm | samo ako playtest pokaže da igrači ignorišu grmove | ne | S · OK |

### B. Run (16)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| R3 Zlatni grm | jednom po runu, sigurna rijetka sjemenka | ne | S–M · OK |
| R1 Kombo grmova | 2–3 zaredom = ×1.5 coina | ne | S · OK |
| R2 Vrijeme | sunce = više coina, kiša = više rijetkih | ne | M · OK |
| R-P2 Krtica | prepreka s najavom od 1 s | ne | M–L · OK |
| Bala sijena | treća prepreka: crtež postoji (`ui_run.gd:379-384`), nikad se ne pojavi | djelimično | S · OK |
| Formacije prepreka („D“) | obrasci po težini | ne | M · OK |
| Korpa s 3 mjesta (R5/K6) | 3 vrste sjemenki | ne | M · OK (balans) |
| Korpa vidljiva na Pipu | na leđima u runu | ne | S–M · OK |
| R-P3 „New seed!“ | poruka pri prvom otkriću | ne (samo NEW u Journalu) | S · OK |
| Sjaj pri tijesnom izbjegavanju | ogrlica zasvijetli na < 40 px od prepreke | ne | S · OK |
| Puls niza korpe | 3× ista vrsta | ne | S · OK |
| Dvostruki „+2“ za blizance | umjesto pilule | ne | S · OK |
| Generator / više od 25 levela | „mjesec 2“ | ne | L · OK |
| Izbor težine za Endless | | ne | S–M · OK |
| Endless prekretnice / cilj | nagrade za rekorde | djelimično (rekord postoji) | S–M · OK |
| Privremeni boostovi (štit / 2× sjemenke) | ideja #9 | ne | M · ⚠ CD savjetovao protiv; samo preko rewarded je OK |

### C. Merge Arena (9)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| Dugi pritisak na sjemenku | istakne sve iste | ne | S · OK |
| Muncher nosi sjemenku 0.3 s | prozor za spas | ne | S–M · OK |
| Tačka na Arena tabu kad ima ≥ 50 za spajanje | | ne | S · OK |
| Vibracija na prsten partnera | | djelimično (samo pri spajanju) | S · OK |
| Pip gleda vučenu sjemenku | funkcija postoji, niko je ne zove | djelimično | S · OK |
| „Dew Pair“ (CD) | mehanika za višak | ne, kosi se s ARENA-03 | M · OK |
| „Pogled“ istih vrsta | | ne | S · OK |
| Tooltip na brojaču zaliha | | ne | S · OK |
| Sezonska boja na NavLockPill | | ne | S · OK |

### D. Home / polje (10)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| **Pipove reakcije na tap** | giggle → hop → huff → flop | djelimično: podaci i animacije spremni ✔ | S · OK |
| 16 sezonskih Pip interakcija | s rekvizitima | djelimično ✔ | M · OK |
| **Sezonski trofej / set bonus** | nagrada ili vijenac kad svih 13 mjesta izraste | ne (puno polje je samo vizuelno) | S–M · OK |
| +1 % za vrstu izraslog cvijeta | pasivni bonus | ne | M · OK (balans) |
| Red za poređenje upgradea | šta sljedeći nivo znači po runu | ne | S · OK |
| Cvijet leti od cijene do trake nivoa | | ne | S · OK |
| Pip drži plijen iz zadnjeg runa | | ne | S–M · OK |
| Puls diska pri prvoj berbi | | ne | S · OK |
| Breskvasta tačka kad se može otključati sezona | | djelimično | S · OK |
| Ormar: link na Shop, Pip hoda do ormara | | ne | S · OK |

### E. Progresija i sezone (5)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| **Ember Fen** | 8. sezona | ~90 % ✔ | S–M · OK |
| Ukrasi staza / zanatski dekor (#6, K10) | | ne | M–L · OK |
| T2 „Sjemenka sedmice“ | | ne | S–M · OK (bez tajmera) |
| Više zona u Campu | v2 | ne | L · OK |
| Eventi / sezonski eventi | v2 | ne | L · ⚠ bez popusta i odbrojavanja |

### F. Ekonomija / UI nagrada (4)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| **„Sell all extra“** | jednim potezom prodaj višak | ne | S · OK, prirodan nastavak 10b |
| Kvačica po ispunjenom uslovu sezone + sezonska boja na „Kept“ | | ne | S · OK |
| „Kept half“: izgubljeni čipovi izblijede | | ne (precrtani brojevi) | S · OK |
| Animacija brojanja coina u headeru | traženo u 3 CD paketa | ne | S · OK |

### G. Zadržavanje / društveno (9)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| **DG-01 Daily Goals** | 3 zadatka i bonus | djelimično (skriveni backend u Areni) | M · OK |
| T1 Niz od 7 dana | | ne (ravan poklon) | S–M · OK bez kazne |
| T3 „Pip te čeka“ poklon za povratak | | ne | S · OK |
| C5 Mali dnevni poklon na tap Pipa | | ne | S · OK |
| Lokalne notifikacije uz pristanak | max 1 dnevno | ne ✔ | M · OK |
| „Daily challenge run“ | | ne | M · OK |
| Play Games dostignuća / ljestvica | | ne | L · OK |
| Cloud save i račun | v2 | ne | L · OK (politika) |
| L2 kartica otkrića za dijeljenje | | ne | M · OK |

### H. Kozmetika / likovi / priča (7)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| Bramble, lisica, treći ljubimac | | ne | M–L · OK |
| **Vratiti Mochi picker** | | djelimično ✔ (sve osim izbora) | S · OK |
| Veći katalog kozmetike | +10 predmeta, setovi, sezonski skinovi | djelimično (6 predmeta) | M po paketu · OK |
| „Probaj“ u Shopu | | ne | S–M · OK |
| Journal: detalji, lightbox, ljepljivo zaglavlje | | ne | S–M · OK |
| Zabrinuto Pipovo lice u HUD-u | | ne | S · OK |
| Lagani tekstovi o svijetu (lore) | v1.1+ | ne | S–M · OK |

### I. Zvuk i vizuelni polish (5)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| **Pravi zvukovi (Kenney CC0) i prava muzika** | | ne, sve je generisano ✔ | M · OK |
| A2 ambijent jača kako se vrt puni | | ne | S–M · OK |
| Dekorativne strane za tablet | | ne | M · OK |
| Kremaste linijske ikone umjesto Kenney ikona | | ne | S–M · OK |
| Mali PNG motiv po plaćenoj sezoni | | ne | S · OK |

### J. Zarada (7)
| Ideja | Šta | U kodu | Vel. · P2 |
|---|---|---|---|
| Vratiti IAP | Remove Ads, Starter Pack, teme za €, Sir Pip | djelimično (kod isključen) | S kod / pravno · OK |
| Dodatna rewarded mjesta | §3 | ne | S–M · OK uz limit |
| Interstitial pri izlasku iz Arene | | ne | S · ⚠ A/B i limit |
| A/B interstitiala i dnevni limit | | djelimično (pacer postoji) | S · OK |
| Medijacija / bidding | | ne (adapteri leže u projektu) | M · OK |
| Filter T | ako PG i dalje bez popune | ne | S · ⚠ odluka |
| Kozmetički battle pass lite (M6) | | ne | L · OK samo kozmetika, treba IAP |

### K. Store / platforme / pristupačnost (11)
| Ideja | U kodu | Vel. |
|---|---|---|
| In-App Review i dugme „Rate“ | ne ✔ | S–M |
| Video za listing (15–30 s) | — | S–M |
| Novi screenshotovi | — | M |
| A/B test listinga | — | S |
| Mašinski prevedeni / prilagođeni listinzi | — | S–M |
| Prava lokalizacija igre (DE → JA → PT-BR…) | ne | L |
| Manji paket | — | M |
| iOS izdanje (Faza 4) | djelimično | L |
| Featuring, Indie Corner, press kit, Reddit, Discord | — | S svako |
| Mod za daltoniste | ne (OUT v1, ali vidi otkriće 6) | S–M |
| Mod za ljevake | ne | S |

**Već urađeno ili zamijenjeno novijim dizajnom** (nije brojano):
- urađeno: UX-02, UX-04, R-P1 paralaksa, R-P4/R-P5, SEZ-01, L1/L3 (Journal), K4 (Camp Trade), dnevna škrinja, y-sort Pipa na polju, R4 Pipove reakcije, zvuk sjemenke po rijetkosti, svih 48 cvjetova × 3 nivoa, MA-01 / MA-01b;
- više ne odgovara dizajnu: staklenik K3/L5, gredice i zalijevanje C1, Pipova kućica K2, `speed_merge_24h` i M1 „instant plant“ (nema čekanja na spajanje), Bloom inbox, setovi kao poseban sistem (postali su sezone), tap na cvijet otvara Journal (sad tap bere).

**Namjerno odbačeno (17, nije analizirano):**
1. energija ili stamina koja blokira runove;
2. plaćanje za nastavak runa;
3. gacha / loot box;
4. paketi coina, popusti, tajmeri i „limited“ ponude;
5. dijamanti / gemovi;
6. ★ oznake rijetkosti;
7. interstitial usred runa ili prije prvog spajanja;
8. puna priča, cutscene i dijalozi;
9. pixel-art UI;
10. dark mode, 3D, web build, multiplayer;
11. dnevni limiti na polju i omekšavanje ekonomije polja;
12. dnevni zadatak i niz Arene na Home ekranu i u HUD-u;
13. „Claim“ pilula na Level Pathu;
14. sjemenka lubenice;
15. „keep N“ po vrsti i sortiranje u Campu;
16. Arena „Sort by type“, 4. traka i boss, čip u headeru koji vodi u Shop, tačke za pregled trake;
17. pred-registracija za v1.

**Top 10 ideja po vrijednosti za uloženi trud** (živa igra, prvi mjeseci):
1. DG-01 Daily Goals;
2. Ember Fen;
3. In-App Review i Rate;
4. niz dana i poklon za povratak;
5. nova rewarded mjesta;
6. medijacija (po `ad_fail` podacima);
7. Endless cilj;
8. notifikacije uz pristanak;
9. Pipove reakcije na tap i sezonske interakcije (skoro besplatno, sve je spremno);
10. paket sitnih povratnih informacija: tačka na Arena tabu, „New seed!“ i brojanje coina.

Odmah iza njih: vraćanje Mochi pickera (S), „Sell all extra“ (S, uz 10b), Zlatni grm, paket kozmetike.

## 8. Posao, pravno, računi (👤 vlasnik)

| Šta | Stanje | Dokaz |
|---|---|---|
| **Backup keystorea i lozinke van laptopa** | otvoreno; trenutno je samo u Grok chatu | `launch-prep-plan.md:64` |
| **W-8BEN (US porez) u AdMobu** | nigdje nije zabilježeno; provjeriti, inače porez po odbitku | — |
| Porez u BiH na prihod od reklama, obrt ili d.o.o. | otvoreno, pitati računovođu | `troskovi-launcha.md:71-72` |
| **Politika privatnosti: ime i država odgovorne osobe** (GDPR) | piše samo „independent developer“ ✔ | `privacy/index.html:118` |
| `app-ads.txt` | objavljen i tačan; README je zastario, a AdMob status verifikacije nije zabilježen | `app-ads/README.md:12` |
| Commit rada za build 21 | ~30 fajlova postoji samo na laptopu | `git status` |
| Hotfix-evi | postepeno puštanje 20 → 50 → 100 % | `aso:98` |
| Email podrške | `mergemeadow.support@…` treba redovno provjeravati | — |
| IAP strategija | firma u podržanoj zemlji? Strateška odluka, na čekanju | §3 |

## 9. iOS (Faza 4), kratko

- **Prvo, prije bilo čega:** van Androida reklame i kupovine idu u „stub“ režim i u release buildu ✔ (`ad_manager.gd:28-34`; `iap_manager.gd:38-45`). Na iOS-u bi rewarded dao **nagradu nakon lažne reklame od 1.2 s**, a kupovine bi bile besplatne. Mora se zatvoriti prije ijednog iOS builda.
- **Fali:**
  - Team ID, verzija i ikone u presetu;
  - privacy manifest koji kaže „ne prikupljamo ništa“, a to je netačno;
  - ATT poruka i SKAdNetwork;
  - AdMob iOS app ID;
  - StoreKit;
  - Mac ili potpisivanje na CI-ju;
  - $99 godišnje.
- Realno je ~4–8 mjeseci do $100 zarade (`trziste:24`).

## 10. Zastarjeli dokumenti za čišćenje (S, 🤖)

- **CHECKPOINT:**
  - `:332` (ID-evi reklama), `:337` (App Key), `:344-345` (internal i production launch), `:364` (RET-01) su urađeni, a nisu označeni;
  - `:12` „AdMob limited serving“ je sada „Spremno“;
  - `:351-357` „sljedeća akcija“ je iz septembra;
  - nema sekcije za period poslije launcha; ~20 stavki „čeka playtest“ je prevaziđeno.
- **Tehnički dokumenti** opisuju stari sistem:
  - `arhitektura.md`, `resursi-save.md`, `sigurnost.md` i `signali-komunikacija.md` (SaveManager, `save.json`, „bez savea u M6“);
  - `input-touch.md` (dio ide uz 10c);
  - `platforme.md` (iOS „✅ v1“, Billing, fale dozvole koje dodaje SDK);
  - `iap-billing-setup.md` (kontradiktoran status);
  - `admob-setup.md` (prazni ID-evi, filter G).
- **`scope-i-granice.md`:** `:69` kaže „20 levela“, a `:32` kaže „25“; OUT tabela `:86-87` navodi sezone kao „v1.1“, iako su izašle.
- **`verzije-nakon-launcha.md`** i **`ideje-kad-predloziti.md`:** MA-01, MA-01b, UX-02, UX-04, R-P4 i R-P5 su izašli; MA-01b je upisan dvaput.
- **Ostalo:**
  - `ekonomija.md` (gemovi) i `monetizacija.md` (IAP kao P0);
  - `troskovi-launcha.md` (projekcija s IAP-om, $0.03–0.15 ARPDAU);
  - `otvorena-pitanja.md` (datum launcha, „Android i iOS od starta“);
  - `play-uploads.md:30-34` (kodovi 16–19);
  - `store-listing-en.md:168`;
  - `d0-*` checkliste.

## 11. Odluke koje čekaju vlasnika

1. ~~**Dodati §0 (0.1–0.4) u build 21?**~~ **Odlučeno 2026-12-18: da** (10f).
2. ~~**Uključiti Auto Backup**?~~ **U buildu 21** po preporuci (10f4); vlasnik može reći ne.
3. **Šta ide u v1.1.1 / build 22?** Preporuka: DG-01, In-App Review i Rate, niz dana i poklon za povratak, vraćanje Mochi pickera, analitika v2.
4. **Ember Fen kao „Major update“ prije prijave za Featuring?** Preporuka: da.
5. **Koja nova rewarded mjesta** (§3)? I treba li remote config?
6. **Lokalne notifikacije** (max 1 dnevno)?
7. **Njemački listing** kao prvi korak lokalizacije? Lokalizacija je danas OUT v1.
8. **Rijetkost samo bojom:** dodati oblik okvira ili ostaviti?
9. **Generator levela:** zatvoriti ideju?
10. **Male odluke iz playtestova:**
    - coini iz grma 3–5 ili 1–4;
    - meki ili tvrdi pod u Campu i tekst „Magnet needs…“;
    - hoda li Pip s Reduce motion;
    - tumačenje „sjemenka s polja jednom dnevno“.
11. **IAP strategija** (firma u podržanoj zemlji, dvojna cijena €/coini): dugoročno, nije hitno.

## 12. Prijedlog redoslijeda

| Kad | Šta |
|---|---|
| **ova sedmica** 👤 | keystore van Groka; W-8BEN; simboli za build 20; email upozorenja za vitals |
| **build 21** (od 2026-12-21) | FIX-TEL-10 (10a → 10f → 10d → 10e → 10c → 10b → 10g): uz §0 i Auto Backup (10f) i brze dorade (10g: Mochi, Pip tap, Rate, Sell all, Pip gleda sjemenku, Ormar → Shop, politika) — odlučeno 2026-12-18; ostalo u [[plan-build-22]] |
| **build 22** (~početak januara, v1.1.1) | DG-01; In-App Review i Rate; niz dana i poklon za povratak; Mochi picker; analitika v2 (prihod, ekonomija, leveli, greške, uz izmjenu politike privatnosti) |
| **build 23** (~sredina januara) | Ember Fen „Major update“; novi screenshotovi i video → **prijava za Featuring** |
| **februar** | nova rewarded mjesta i medijacija (po `ad_fail` podacima); notifikacije; BAL-01 po pravim podacima i nova simulacija (Indie Corner je pomjeren na januar, vidi § 1) |
| **mart i dalje** | Faza 8 (izvlačenje koda iz GameState); CI; performanse na jeftinom telefonu; pravi zvukovi; njemački listing; Bramble; Godot 4.7.x i API 37 |
| **kasnije** | iOS (prvo zatvoriti „stub“); IAP (ako se riješi merchant) |

## Povezano
- [[CHECKPOINT]] · [[plan-fix-tel-10]] · [[verzije-nakon-launcha]] · [[scope-i-granice]] · [[ideje-kad-predloziti]] · [[trziste-analiza-2026-12]] · [[procjena-igraca]] · [[aso-google-play]]
- [[_index|← Produkcija]]
