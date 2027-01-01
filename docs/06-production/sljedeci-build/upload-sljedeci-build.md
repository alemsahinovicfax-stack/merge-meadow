---
type: produkcija
status: draft
milestone: M8
tags: [sljedeci-build, release, play, uputa, privatnost, store]
povezano: [upload-build-22, play-uploads, review-bug-security, analitika-v2, featuring-store-paket, featuring-prijava, store-listing-en, integracija]
ai_sažetak: "Uputa za vlasnika: upload builda 1.1 (code 23), ažurirana 2026-12-31 na stanje integracije bd2049a. Šta je unutra (talas 1 i 2 redizajna, prilagodljiva težina, buildovi 23 i 24, FPS krug 8) i šta još fali (U2 Looks, UZ, popravke U3a i U0b, tap po defaultu, N-46 do N-48). Redoslijed: spajanje, review faza 2, verzija 1.1 / 23, release-check.ps1, interni test i proba na telefonu (~90 min), produkcija. Politika privatnosti (N-29, nema novih događaja), Data safety bez izmjena, release notes 491 / 478 znakova (2027-01-01) (igra nema ekran What's new), store listing, screenshotovi i Featuring prema featuring-prijava."
---

# Upload sljedećeg builda (1.1, code 23) — uputa

> Za vlasnika. Pripremljeno **2026-12-29**, ažurirano **2026-12-31** na stanje integracije **`bd2049a`**. Prethodno: [[upload-build-22]] · dnevnik: [[play-uploads]] · review: [[review-bug-security]] § N-29 do N-33 · store i Featuring: [[featuring-store-paket]], [[featuring-prijava]] (grana `claude/featuring-next-build` @ `5852e35` dok se ne spoji) · [[06-production/_index|← Produkcija]]
>
> **Stanje:** AAB još nije napravljen. Tabelu u § 0 popuni agent kad kapija kaže `RELEASE OK`. Ono što zavisi od dijela koji još nije spojen označeno je **[ako uđe]**.

## Stanje na `bd2049a` (2026-12-31)

**Unutra** (provjereno u kodu `bd2049a`, detalji u [[06-production/sljedeci-build/integracija|integracija]]):

- **Buildovi 23 i 24:**
  - Ember Fen (otvoren, 10 000 coina);
  - Daily Goals (3 + bonus), dnevni poklon kroz 7 dana i Pipov poklon;
  - trofej livade, Calm / Brisk, mod za ljevake, korpa na runu, nagib sjemenki;
  - motivi plaćenih tema, podsjetnici od Pipa i prozor za ocjenu.
- **Talas 1 redizajna:** U0a (kostur Shopa), U0b (zajednički dijelovi), U5 (art).
- **Talas 2 redizajna:**
  - U4 Journal: knjiga, Collect N, detalj cvijeta;
  - U3a Boosters i Support;
  - U3b Boosts: 4 trake, u Shopu i na Homeu;
  - U1 Seasons: pop-up sezone.
- **Prilagodljiva težina (#411):** Second wind je uključen (`"second_wind": true` u `levels.json`).
  - Važi na svakom levelu na čelu puta.
  - Kreće od 2 pada zaredom, u 4 stepenice (2 / 3 / 5 / 7 padova). Zadnja stepenica skoro skida prepreke.
  - Nema ga u Endlessu ni na ponavljanju pređenog levela.
- **FPS krug 8** i popravke:
  - reviewa (N-12 do N-28, te popravke za U1, U3b i U4);
  - QA (Q-01 do Q-14).
- **Kapija izdanja** (N-07, N-30 do N-33) i lista za telefon.
- Verzija je još **1.0.3 / 22**. Zvukova s `"pending"` ima 5.

**Još fali** (spaja se prije kapije):

| Šta | Gdje je | Stanje |
|---|---|---|
| U2 Looks | `claude/redesign-u2-looks` @ `2ed172b` | kod gotov. Godot provjere (pečenje, import, GUT, smoke, FPS) čekaju |
| Popravke U3a (N-51, N-52) | `claude/fix-u3a-review` @ `e3a55ae` | gotovo. Ulazi zajedno s U2, jer ga U2 grana već sadrži |
| Popravke U0b (#362, brojač coina na hubu) | `claude/redesign-u0b-fixes` @ `d2c664c` | gotovo, nije spojeno |
| UZ (završni korak redizajna) | — | skida `"pending"` sa zvukova i čisti stare capture skripte |
| Tap lijevo/desno po defaultu | sesija small-polish | `tap_to_move: false`. Čeka tvoju odluku |
| N-46: poslije skoka sata unaprijed dnevne nagrade stoje | [[review-bug-security]] | otvoreno, tvoja odluka |
| N-47: smoke pokrenut ručno piše pravi save | [[review-bug-security]] | otvoreno. Tiče se samo testova, ne ide u igru |
| N-48: tap na splashu može pogoditi dugme Homea | [[review-bug-security]] | otvoreno, vjerovatno. Lista za telefon ga provjerava |

Kalendar u [[featuring-prijava]] § 5 računa da kapija prođe do **7. 1. 2027**.

## Redoslijed na jednom mjestu

| # | Ko | Šta | § |
|---|---|---|---|
| 1 | 🤖 | **Spajanje** onoga što fali: U2 (s popravkama U3a), popravke U0b, UZ. Tap i N-46 tek kad odlučiš | Stanje |
| 2 | 🤖 | **Review faza 2** spojenog koda, pa njegove popravke | — |
| 3 | 🤖 | **Verzija 1.1 / 23**: tri Android preseta i `project.godot` | 0 |
| 4 | 🤖 | `scripts\release-check.ps1` → **`RELEASE OK`** | 0 |
| 5 | 👤 | Odobri tekst politike privatnosti. Agent ga objavi **prije uploada** | 1 |
| 6 | 👤 | Data safety: ništa ne mijenjaš (osim uz izvještaje o greškama) | 2 |
| 7 | 👤 | Upload na **interni test**, pa update na telefonu | 3 |
| 8 | 👤 | **Proba na telefonu** po listi kapije (~90 min) | 4 |
| 9 | 🤖 | Popravke s telefona, ako ih ima. Onda nazad na korak 4, s code **24**, jer je 23 već na Playu | — |
| 10 | 👤 | **Promote → Production**, s upravljanim objavljivanjem | 5 |
| 11 | 👤 | Simboli (po želji) | 6 |
| 12 | 👤 + 🤖 | Red u `play-uploads.md` + commit `release-history.json` | 7 |
| 13 | 👤 | Store listing: tekst i screenshotovi, **na dan objave** | 9 |
| 14 | 👤 | Major update kartica i Featuring | 10 |

## 0. Šta mora biti gotovo prije uploada

Agent to radi prije nego što ti išta uploaduješ:

- Sve iz tabele „Još fali" (gore) je spojeno ili svjesno ostavljeno za sljedeći build.
- Review faza 2 je gotov, a njegove popravke su spojene.
- Verzija je podignuta na **1.1 / code 23** u `export_presets.cfg` (sva tri Android preseta) i `project.godot`. Na `bd2049a` još piše 1.0.3 / 22. Kapija više ne pušta 22 / 1.0.3, jer je code 22 već dobio AAB iz `985565b` (`release-history.json`).
- Zvukovi redizajna nemaju `"pending"` (korak UZ; na `bd2049a` ih je 5). Kapija sa zastavicom `-AllowPendingSounds` daje samo **PROBNI** build (žuti `RELEASE OK`). Takav AAB smije na interni test, ali **nikad u produkciju**.
- `scripts\release-check.ps1` → **`RELEASE OK`**. Bez toga nema uploada.

| | (popunjava agent poslije kapije) |
|---|---|
| **AAB** | `C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab` |
| Verzija | **1.1**, version code **23**, paket `com.mergemeadow.game` |
| Veličina | ___ MB (___ bajtova). Granica kapije je 103 MB, a build 22 je imao 72,8 MB |
| SHA-256 | `___` |
| Napravljen | ___, iz commita `___` |
| Kapija | `RELEASE OK` (___ min). Upozorenja: ___ |
| Redizajn | Seasons (U1), Boosters i Support (U3a), Boosts (U3b), Journal (U4) su na `bd2049a`. Looks (U2): ___ |

Uploaduj **samo** ovaj fajl. `merge_meadow_UNCHECKED.aab` nikad ne ide na Play.

**Build 21 (1.0.2) je na internom testu, a nije u produkciji. Build 22 nije uploadan.** Ne šalji ih u produkciju. Ovaj build ih oba zamjenjuje, pa Google pregleda samo jedan.

## 1. Politika privatnosti (N-29) — prije uploada

**Zašto:** build šalje analitici podatke koje objavljena politika (21. 12. 2026) ne spominje:

- coine zarađene i potrošene po izvoru;
- zaradu reklama po mjestu;
- ishod Googleovog prozora za pristanak;
- dnevne ciljeve;
- kupljene izgleda;
- prozore za ocjenu i ažuriranje.

Play traži da politika opiše sve što igra skuplja ([[review-bug-security]] N-29).

**Provjereno na `bd2049a`:** od 29. 12. nije dodan nijedan novi događaj analitike. Prilagodljiva težina šalje postojeći događaj `second_wind` (sa stepenicom), a njega § 1.3 već pokriva (*„how often a level is failed several times in a row and whether the game then made it easier"*). Tekst ispod ostaje isti.

**Gdje:**

- Izvor je `privacy/index.html` u repou. Stranica je https://alemsahinovicfax-stack.github.io/merge-meadow/.
- Push u `master` koji dira `privacy/**` stranicu **odmah objavi** (GitHub Pages). Zato je agent ne mijenja bez tvog „ok".
- Kad odobriš tekst, agent ga upiše i pushne. Ti otvoriš stranicu i provjeriš datum.
- Objavi je **prije uploada na interni test**, a najkasnije prije produkcije.

Tekst ispod opisuje build kakav jeste: izvještaji o greškama su isključeni (`ERROR_EVENTS_ENABLED = false`). Ako ih želiš uključiti, vidi § 1.7.

### 1.1 Datum

```
Last updated: January 12, 2027
```

(stvarni datum objave)

### 1.2 „The short version", treća stavka

Zamijeni cijelu stavku sa:

```
The game sends anonymous usage statistics (for example how many days after installing you play, how far you got, and how many coins you earn and spend) to Aptabase, an analytics service in the EU. They contain no advertising ID, device ID, name or account, and your IP address is not stored.
```

### 1.3 § 2, red „Anonymous usage statistics", prva kolona

```
Anonymous usage statistics: install date and which day after installing you play; levels reached, runs, minutes played and ads watched per day; how often levels 10–25 are passed or failed, how often a level is failed several times in a row and whether the game then made it easier; coins earned and spent by source (for example runs, harvests, Camp sales, daily goals, boosts, seasons and looks); boosts upgraded, seasons unlocked and looks bought with coins; daily goals completed; tutorial lessons you skip; whether Google's consent form was shown and what was chosen, and whether the rating and update prompts were shown; how often ads were requested and shown, where in the game, and their estimated revenue; if an ad could not be loaded, the reason (for example no ad available); game milestones (for example finishing the tutorial or merging the seed of the week); app version, operating system and version, device model, language setting, and a random session number that changes each time you open the game. Your IP address is used only to estimate your country and is not stored.
```

### 1.4 Isti red, kolona „Why"

```
To learn how many players come back, where the game is too hard or boring and whether its economy is fair, so we can improve it.
```

### 1.5 § 5 „What we do not collect", nova stavka na kraju

```
We do not see whether or how you rate the game in Google Play's rating window.
```

### 1.6 Ostalo ostaje

- Kolone „Where it goes" ostaju (Aptabase, EU).
- § 6 „Legitimate interests" već kaže *anonymous usage statistics to improve the game*.
- § 7 (Aptabase čuva do 5 godina), § 10 (EU) i § 11 (šifrovanje) već pokrivaju nove podatke.
- Podsjetnici od Pipa su lokalni: zakazuje ih telefon i ništa ne ide na mrežu. U politici ih ne treba spominjati.

### 1.7 Samo ako uključuješ izvještaje o greškama

Izvještaji o greškama su opcija iz [[analitika-v2]] § 8. To mijenja kod, pa ide **prije kapije**: agent postavi `ERROR_EVENTS_ENABLED := true` u `game/scripts/analytics/analytics_events.gd`. Uz to:

- **u § 1.3**, prije „app version", dodaj:
  ```
  technical error reports: whether the previous session ended unexpectedly, and whether your saved game had to be restored from its backup copy or could not be read;
  ```
- **u § 1.4**, na kraju: `…so we can improve it` → `…, and to find and fix crashes and lost saves, so we can improve it.`
- **u § 5**, dodaj stavku:
  ```
  Our error reports do not contain crash logs with your data, the contents of your saved game, or any text you typed.
  ```
- **u § 6**, u „Legitimate interests" zamijeni `anonymous usage statistics to improve the game` sa `anonymous usage statistics and error reports to improve the game and keep it working`.
- **u Data safety** dodaj *Crash logs* (§ 2).

Preporuka: **ne za ovaj build.** Build je velik i bez toga, a ova opcija dodaje izmjenu koda, Data safety i politike odjednom. Uključi je u sljedećem malom buildu.

## 2. Data safety — piše li se išta novo?

**Ne**, dok su izvještaji o greškama isključeni. Sve novo spada u tipove koji su već prijavljeni ([[play-console-sutra]] § 4):

| Novo u buildu | Tip u Data safety | Promjena |
|---|---|---|
| Coini po izvoru, leveli 10–25, Second wind, dnevni ciljevi, `look_buy`, `weekly_bloom`, ishod pristanka, prozori za ocjenu i ažuriranje, zarada reklama po mjestu | App activity → **App interactions** (Analytics) | nema |
| Verzija, OS i model (kao prije) | App info and performance → **Diagnostics** | nema |
| *Financial info* | — | **ne označavaj**: zarada reklame je podatak o reklami, a ne o igračevom novcu |

- **Samo uz § 1.7:** App info and performance → **Crash logs**: Collected **Yes**, Shared **No**, Processed ephemerally **No**, **Required**, svrha **Analytics**.
- **Nova Android dozvola:** `POST_NOTIFICATIONS`, za podsjetnike od Pipa. Play za nju ne traži deklaraciju, a Data safety se odnosi na podatke, ne na dozvole. Igra ne koristi tačne alarme (WorkManager), pa ni ta deklaracija ne treba.
- **Prozor za ocjenu (In-App Review):** obrađuje ga Google, a mi ništa ne dobijamo. Ne treba ništa prijaviti.

## 3. Upload na interni test (Play Console)

1. **play.google.com/console** → **Merge Meadow**.
2. Lijevo: **Test and release → Testing → Internal testing** → **Create new release**.
3. Pod *App bundles* prevuci `merge_meadow.aab`. Sačekaj da piše **23 (1.1)**.
4. **Release name** ostavi `23 (1.1)`.
5. **Release notes**: zalijepi tekst iz § 8.
6. **Next**. Žuta upozorenja za datoteku za demaskiranje i nativne simbole su očekivana.
   - Ako Play traži nešto novo (npr. deklaraciju), **stani i javi**.
7. **Save and publish** (ili **Start rollout to Internal testing**).
8. Na telefonu: Play Store → Merge Meadow → **Update**.
   - Prozor za ažuriranje iz igre (build 22 P15) ovdje još ne vidiš: na telefonu je build 21, a on ga nema.
   - Prvi put ga vidiš kad na interni test dođe build poslije 23 ([[P15-azuriranje]] § Kako vlasnik testira).

## 4. Proba na telefonu (~90 min)

Lista je u kapiji. Kapija je ispiše na kraju (korak 6/6), a možeš je dobiti i sam:

```powershell
. .\scripts\release\phone-checklist.ps1; Get-PhoneChecklist .\game | ForEach-Object { ""; "-- $($_.Title) --"; $_.Items | ForEach-Object { "[ ] $_" } }
```

Na `bd2049a` lista ima **71 stavku**. Svaka kaže šta tapnuti i šta mora biti. Nove stavke za 1.1 kažu i koliko traju (~N min).

- **Novo u ovom buildu (23 + 24): 23 stavke.**
  - Obavještenja na Androidu 13+ i ocjena.
  - Pristanak (UMP) i dnevni ciljevi preko ponoći.
  - Pipov poklon i niz dana.
  - Calm / Brisk (s N-12), ljevaci, nagib sjemenki, motivi tema, korpa i let cvijeta.
  - Mali RAM.
  - Back na svakom ekranu (Q-02), uz „Press back again to exit" na Homeu.
  - Splash (N-48).
  - Tekst na telefonu koji nije širok 1080 px (Q-01).
  - **Lakši level / Second wind:** 2 pada zaredom daju pilulu *„A gentle breeze helps you"*, a 3 / 5 / 7 padova još lakši level (~10 min). Stavka se pokaže sama, jer je Second wind uključen u `levels.json`.
- **Redizajn:** dio za svaki paket se pokaže sam kad je paket u buildu.
  - **Seasons, 3 stavke:** pop-up i kupovina tek na puštanje prsta (N-58).
  - **Boosters i Support, 3 stavke:** kartice traka stižu ~2 s kasnije, namjerno (N-54).
  - **Boosts, 4 stavke:** iste trake u Shopu i na Homeu; brzi tapovi kupe tačno jedan nivo (N-49).
  - **Journal, 8 stavki:**
    - Collect N;
    - prvi ulazak odmah poslije pokretanja;
    - prvo otvaranje detalja cvijeta, s česticama;
    - tap odmah poslije okreta stranice.
  - **Redizajn svuda, 3 stavke:** skrol, Back na svim novim prozorima, Reduce motion.
  - **Looks:** piše „nije u ovom buildu, preskoči" dok U2 ne uđe. Tada se dodaju 2 stavke.
- **Stare stavke** iz buildova 14–22: 27 kratkih provjera.

Prije probe:

- Tvoj save ostaje.
- Reduce motion je kod tebe uključen. Nove animacije probaj **s njim i bez njega** (stavka „Redizajn, Reduce motion").
- Za mali RAM treba telefon sa ≤ 4 GB. Ako ga nemaš, preskoči i javi.
- Stavke „preko ponoći" i „sutra u 18:00" traju danima, ali tebi uzmu po minutu. Probu možeš podijeliti na dva dijela.

## 5. Produkcija (kad je proba u redu)

**Upravljano objavljivanje** (*Publishing overview → Managed publishing*) uključi **prije** slanja. Tako ti biraš dan kad update izlazi, a od toga zavisi Major update kartica (§ 10). Za prvo objavljivanje nije radilo, a za update radi.

1. **Internal testing** → release **23 (1.1)** → **Promote release → Production**.
2. Release notes se prenesu sami. Provjeri da nema oznake `[ako uđe]`, pa **Next**.
3. **Rollout**: 100 %.
4. **Save** → **Publishing overview → Send changes for review**.
5. Googleov pregled traje od par sati do ~7 dana.
6. Kad Google odobri, izaberi dan objave (§ 10), pa tog dana **Publish changes**.

## 6. Simboli za rušenja (po želji, ~10 min)

Isti zip kao za build 20–22 (Godot 4.7-stable). Koraci su u [[upload-build-21]] § 6:

```powershell
.\scripts\symbols-trim.ps1 -Zip "$env:USERPROFILE\Downloads\Godot_native_debug_symbols.4.7.stable.template_release.android.zip"
```

Play Console → **App bundle explorer** → verzija **23** → **Downloads** → **Native debug symbols** → **Upload** `game\export\android\native_debug_symbols_4.7_arm.zip`.

## 7. Poslije uploada: dnevnik i istorija

Javi agentu „build 23 uploadan na interni test" i datum. Agent tada:

1. Upiše red u [[play-uploads]]:
   ```
   | 2027-01-__ | 23 | 1.1 | internal | Sljedeći build: build 23 + 24, optimizacije, redizajn Shopa i Journala, prilagodljiva težina; … | RELEASE OK |
   ```
   Kad pošalješ u produkciju i kad izađe, isti red dobije traku i datum.
2. Commita `docs/06-production/release-history.json`. Kapija je na `RELEASE OK` sama upisala AAB: code, verziju, bajtove, SHA-256 i commit.
   - Bez tog fajla sljedeća kapija ne zna da je code 23 zauzet, a ni s čim da uporedi veličinu.

Red ide u tabelu **tek kad je AAB stvarno uploadan**, jer kapija čita zadnji code iz tabele.

## 8. Release notes (copy-paste, engleski)

- Play prima ≤ 500 znakova.
- Igra **nema** ekran „What's new" (u kodu nema ni teksta ni pamćenja viđene verzije). Zato kraća verzija za igru ne treba.
- Ažurirano **2027-01-01** na integraciju `d370cae` (U2 Looks, Trail v2, tap po defaultu, Mochi izbačen) i Garderobu (`claude/wardrobe-redesign`).

**S Garderobom (491 znak; i kad bi Play brojao CRLF, 500):**

```
What's new in 1.1:
• Ember Fen, an eighth meadow of firelit blooms.
• A new Shop and Wardrobe, and a Bloom Album you leaf through like a book.
• Trail looks: wear several at once, one for every meadow too.
• Three Daily Goals and a daily gift that grows all week.
• A trophy wreath for every meadow you grow in full.
• Levels ease off after two failed tries in a row.
• Tap left or right to move, or swipe.
• Endless: start Calm, or Brisk to skip ahead.
• Left-handed mode and smoother play.
```

**[ako Garderoba ne uđe] (478 znakova):** drugi red postaje `• A new Shop, and a Bloom Album you leaf through like a book.`

Provjereno u kodu (`d370cae`, Garderoba na `6cf438e`):

- **Ember Fen:** otvoren (`LOCK_UNRELEASED_SEASONS := false`), osma sezona.
- **Novi Shop:** Seasons (U1), Boosters (U3a), Boosts trake (U3b) i Looks s menijem kategorija (U2).
- **Nova Garderoba:** varijanta A, `scripts/ui/wardrobe/`. Za sada samo na grani Garderobe, zato postoji **[ako ne uđe]**.
- **Bloom Album kao knjiga (U4):** naslov „Bloom Album" ostaje.
- **„Trail looks: wear several at once, one for every meadow too":**
  - Trail je `"multi": true` i ima prekidač On / Off;
  - 8 sezonskih ukrasa s poljem `season` u `cosmetics.json`;
  - „trail looks" je i riječ iz same igre (poruka povrata).
- **Daily Goals i poklon:** Daily Goals (`SLOTS := 3`), a poklon raste 7 dana (`daily_gift.gd`).
- **Trofej livade:** `meadow_trophy.gd`.
- **„Levels ease off…":** `"second_wind": true`, prva stepenica `fails: 2`.
- **„Tap left or right to move, or swipe":** `var tap_to_move: bool = true` (spojeno u `6919e85`).
- **Calm / Brisk i ljevaci:** Calm / Brisk (#18), mod za ljevake (K11).
- **Glatkija igra:** FPS krugovi 1–8 i D4.

Namjerno izostavljeno:

- **Mochi izbačen:** odluka je da igrač ne dobije poruku, pa ga ni tekst ne spominje.
- **Povrat za Mushroom Rings i Bunting Flags:** igra ga sama javi na Homeu.
- **Motivi plaćenih tema i korpa na leđima:** tačno je, ali ne staje.

## 9. Store listing

### 9.1 Tekst (`store-listing-en.md`, `play-listing-paste.txt`)

Tabela izmjena opisa je u [[featuring-prijava]] § 3 i zamjenjuje raniju tabelu iz ovog vodiča:

- Nibbs umjesto Munchera;
- „daily gift" umjesto „daily chest";
- 8 livada i 25 levela po livadi;
- Endless s Brisk startom;
- Daily Goals, trofej i „Play your way".

Ostalo:

- Naslov (*Merge Meadow: Cozy Flower Run*) i kratki opis ostaju.
- **Ne dodavati:**
  - „Plays offline";
  - tap po defaultu;
  - „gentler levels" (Second wind je pomoć u pozadini; u release notes je, u listingu nije).
- Kad odobriš, agent ažurira oba fajla. Ti zalijepiš u Play Console → **Main store listing** na **dan objave** (ne ranije, jer Ember Fen tada mora biti u igri).

### 9.2 Screenshotovi

Plan je u [[featuring-prijava]] § 4:

- novih 8 slika, a svih 7 starih se briše;
- Shop nije ni na jednoj novoj slici;
- slika 8 je novi Bloom Album (knjiga).

Snimaju se **tek kad su U2 i UZ spojeni** i kapija kaže `RELEASE OK`, da slike pokazuju build koji igrači dobiju. Stara 08 (stari Shop) mora otići u svakom slučaju.

**Feature graphic** (Country Bloom) i ikona ostaju.

## 10. Major update kartica i Featuring — rokovi

Tekstovi i koraci su u [[featuring-prijava]] (§ 1 forme, § 2 kartica, § 5 kalendar). Ništa još nije poslano.

| Kad | Šta |
|---|---|
| **5. – 15. 1. 2027** | **Indie Games Corner**, čim je prosječna ocjena ≥ 3,8 |
| Kad Google odobri build, **≥ 4 dana prije objave** | **Major update kartica** (*Promotional content → Create event → Major update → New content*), start = dan objave. Prijedlog: objava **pet 15. 1. 2027**, kartica najkasnije **pon 11. 1.** Traje fiksno 28 dana i poslije slanja se ne mijenja |
| Dan objave | **Publish changes**, novi tekst i screenshotovi (§ 9) |
| **18. 1. 2027** | **Featuring Nomination** kao „Yes – New launch", željeni datum 18. 3. 2027. Zadnji dan slanja je **19. 2. 2027** |

Za karticu:

- **Tagline:** *Ember Fen: an eighth meadow of firelit blooms* (45 znakova).
- **Opis:** onaj od 426 znakova iz [[featuring-prijava]] § 2.
  - Kaže *„unlock Ember Fen with 10,000 coins earned in play, no purchases needed"* i ne imenuje Shop.
  - Zamjenjuje raniji opis od 448 znakova.
- **Slika** 1920×1080 bez teksta. Pravi je agent.
- Ako Google ne odobri build do 11. 1., dan objave je dan odobrenja + 4.

## 11. Šta javiti poslije

- „Build 23 uploadan na interni test" i datum (§ 7).
- Šta si našao na telefonu: broj stavke i šta se desilo.
- Kad pošalješ u produkciju, kad Google odobri i koji dan biraš za objavu (§ 10).
