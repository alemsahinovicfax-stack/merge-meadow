---
type: produkcija
status: draft
milestone: M8
tags: [sljedeci-build, release, play, uputa, privatnost, store]
povezano: [upload-build-22, play-uploads, review-bug-security, analitika-v2, featuring-store-paket, store-listing-en, integracija]
ai_sažetak: "Uputa za vlasnika: upload sljedećeg builda (plan 1.1, code 23; build 23 + 24 + optimizacije + redizajn ako uđe) od politike privatnosti do produkcije. Redom: nova politika privatnosti (N-29, tačan tekst i gdje ide), Data safety (ništa novo dok su izvještaji o greškama isključeni), interni test, proba po phone-checklist.ps1, produkcija s upravljanim objavljivanjem, simboli, red u play-uploads.md i commit release-history.json. Release notes 356 / 422 znaka ([ako uđe] za redizajn), šta zamijeniti u store listingu (screenshot 08 je stari Shop, 03 / 04 / 01 zastarjeli; 7 → 8 livada), podsjetnik za Major update karticu i Featuring (sredina januara)."
---

# Upload sljedećeg builda (1.1, code 23) — uputa

> Za vlasnika. Pripremljeno **2026-12-29**, prije nego što AAB postoji. Prethodno: [[upload-build-22]] · dnevnik: [[play-uploads]] · review: [[review-bug-security]] § N-29 do N-33 · store i Featuring: [[featuring-store-paket]] · [[06-production/_index|← Produkcija]]
>
> **Stanje:** AAB još nije napravljen. Tabelu u § 0 popuni agent kad kapija kaže `RELEASE OK`. Sve što ovdje zavisi od redizajna Shopa i Journala označeno je **[ako uđe]**.

## Redoslijed na jednom mjestu

| # | Ko | Šta | § |
|---|---|---|---|
| 1 | 🤖 | Kapija `RELEASE OK` na buildu 1.1 / 23 | 0 |
| 2 | 👤 | Odobri tekst politike privatnosti. Agent ga upiše i objavi **prije uploada** | 1 |
| 3 | 👤 | Data safety: ništa ne mijenjaš (osim uz izvještaje o greškama) | 2 |
| 4 | 👤 | Upload na **interni test** | 3 |
| 5 | 👤 | Proba na telefonu po listi kapije (~45 min) | 4 |
| 6 | 👤 | **Promote → Production**, s upravljanim objavljivanjem | 5 |
| 7 | 👤 | Simboli (po želji) | 6 |
| 8 | 👤 + 🤖 | Red u `play-uploads.md` + commit `release-history.json` | 7 |
| 9 | 👤 | Store listing: tekst i screenshotovi | 9 |
| 10 | 👤 | Major update kartica i Featuring, rok **sredina januara** | 10 |

## 0. Šta mora biti gotovo prije uploada

Agent to radi prije nego što ti išta uploaduješ:

- Sve grane su spojene na integracionu granu: build 23, build 24, optimizacije i redizajn ako uđe.
- Verzija je podignuta na **1.1 / code 23** u `export_presets.cfg` (sva tri Android preseta) i `project.godot`. Kapija više ne pušta 22 / 1.0.3, jer je code 22 već dobio AAB iz `985565b` (`release-history.json`).
- Zvukovi redizajna nemaju `"pending"` (korak UZ). Kapija sa zastavicom `-AllowPendingSounds` daje samo **PROBNI** build (žuti `RELEASE OK`). Takav AAB smije na interni test, ali **nikad u produkciju**.
- `scripts\release-check.ps1` → **`RELEASE OK`**. Bez toga nema uploada.

| | (popunjava agent poslije kapije) |
|---|---|
| **AAB** | `C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab` |
| Verzija | **1.1**, version code **23**, paket `com.mergemeadow.game` |
| Veličina | ___ MB (___ bajtova). Granica kapije je 103 MB, a build 22 je imao 72,8 MB |
| SHA-256 | `___` |
| Napravljen | ___, iz commita `___` |
| Kapija | `RELEASE OK` (___ min). Upozorenja: ___ |
| Redizajn | Shop: ___ · Journal: ___ · Boosts: ___ |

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

## 4. Proba na telefonu (~45 min)

Lista je u kapiji. Kapija je ispiše na kraju (korak 6/6), a možeš je dobiti i sam:

```powershell
. .\scripts\release\phone-checklist.ps1; Get-PhoneChecklist .\game | ForEach-Object { ""; "-- $($_.Title) --"; $_.Items | ForEach-Object { "[ ] $_" } }
```

- **Novo u ovom buildu (23 + 24):** 21 stavka:
  - obavještenja na Androidu 13+ i ocjena;
  - pristanak (UMP) i dnevni ciljevi preko ponoći;
  - Pipov poklon i niz dana;
  - Calm / Brisk (s N-12), ljevaci, nagib sjemenki, motivi tema, korpa i let cvijeta;
  - mali RAM, Back na svakom ekranu (Q-02) i tekst na telefonu koji nije širok 1080 px (Q-01).
- **Redizajn:** dio za Seasons, Looks, Boosters i Support, Boosts i Journal se pokaže sam kad je taj paket u buildu. Inače piše „nije u ovom buildu, preskoči".
- **Stare stavke** iz buildova 14–22: 27 kratkih provjera.

Prije probe:

- Tvoj save ostaje.
- Reduce motion je kod tebe uključen. Nove animacije probaj **s njim i bez njega**.
- Za mali RAM treba telefon sa ≤ 4 GB. Ako ga nemaš, preskoči i javi.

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
   | 2027-01-__ | 23 | 1.1 | internal | Sljedeći build: build 23 + 24, optimizacije, [redizajn Shop / Journal]; … | RELEASE OK |
   ```
   Kad pošalješ u produkciju i kad izađe, isti red dobije traku i datum.
2. Commita `docs/06-production/release-history.json`. Kapija je na `RELEASE OK` sama upisala AAB: code, verziju, bajtove, SHA-256 i commit.
   - Bez tog fajla sljedeća kapija ne zna da je code 23 zauzet, a ni s čim da uporedi veličinu.

Red ide u tabelu **tek kad je AAB stvarno uploadan**, jer kapija čita zadnji code iz tabele.

## 8. Release notes (copy-paste, engleski)

Play prima ≤ 500 znakova. Red s oznakom **[ako uđe]** ostaje samo ako je redizajn u buildu (§ 0, red „Redizajn"). Oznaku obriši prije lijepljenja.

**Sa redizajnom (422 znaka):**

```
What's new in 1.1:
• Ember Fen, an eighth meadow of firelit blooms.
• A new Shop, and a Bloom Album you can leaf through like a book.
• Three Daily Goals and a small gift from Pip every day.
• Endless: start Calm, or Brisk to skip the easy part.
• Left-handed mode, and your basket now rides along on runs.
• Paid themes show their own little motif.
• Smoother play and less memory use on older phones.
• Many small fixes.
```

**Bez redizajna (356 znakova):** isti tekst bez drugog reda (*A new Shop…*).

Ako uđe samo dio redizajna, drugi red zamijeni jednim od ovih:

- `[ako uđe samo Shop]` `• A new Shop, with a closer look at every meadow and look.`
- `[ako uđe samo Journal]` `• The Bloom Album is now a book you can leaf through.`

Provjerena je svaka tvrdnja u buildu bez redizajna:

- Ember Fen je otvoren (`LOCK_UNRELEASED_SEASONS = false`);
- dnevni ciljevi i Pipov poklon (G1, G4);
- Calm / Brisk (#18), mod za ljevake (K11), korpa na runu (#14), motivi tema (#16, merge `9ccd8c1`);
- glatkija igra i manje memorije (FPS optimizacije build 24, D4).

Ne obećavaj Second wind: u `levels.json` je isključen.

## 9. Store listing

### 9.1 Tekst (`store-listing-en.md`, `play-listing-paste.txt`)

Opis ne spominje Shop ni Journal po imenu. Bloom Album ostaje isto ime i u redizajnu. Zastarjelo je ovo:

| Danas | Zamijeni sa | Zašto |
|---|---|---|
| `• 7 meadows, from Country Bloom to Starfall Glade, each its own little world` | `• 8 meadows, from Country Bloom to Ember Fen, each its own little world` | Ember Fen je otvoren |
| `• 175 levels with rewards along the way` | `• 25 levels in every meadow, with rewards along the way` | 8 × 25 = 200. „25 po livadi" ne zastari s novom sezonom ([[featuring-store-paket]] § 6) |
| `• An endless runner mode in every season: beat your best` | `• An endless runner mode in every meadow: start Calm or Brisk and beat your best` | po želji |
| (nema) | `• Three small Daily Goals and a gift from Pip every day` | po želji, ispod „LOTS TO EXPLORE" |

- Naslov (*Merge Meadow: Cozy Flower Run*) i kratki opis ostaju.
- Kad odobriš, agent ažurira oba fajla. Ti zalijepiš u Play Console → **Main store listing** na **dan objave** (ne ranije, jer Ember Fen tada mora biti u igri).

### 9.2 Screenshotovi

Na Playu je 7 screenshotova iz oktobra. 05 je skinut 2026-12-17.

| Na Playu | Šta je na slici | Šta uraditi |
|---|---|---|
| 01 `run_merge_bloom` | stari ekran runa (prije P13) | zamijeni sa `01_run` iz novog seta |
| 02 `merge_two_of_a_kind` | Arena | može ostati; novi `02_merge` pokazuje i Auto Merge |
| 03 `watch_your_meadow_grow` | stari Home (dugmad „Seasons", „Choose"), podnaslov „Every ★3 flower blooms at home" (zvjezdica nema u igri) | zamijeni sa `03_bloom` |
| 04 `seven_meadows` | „7 meadows" — sad ih je 8 | zamijeni sa `05_meadows` („8 meadows to explore", s Ember Fenom) |
| 06 `beat_your_best` | Endless | može ostati; novi `07_endless` |
| 07 `loot_every_run` | ekran plijena | može ostati; plaćena tema sad ima motiv uz naslov |
| 08 `no_energy_no_timers` | **stari Shop** (tab Seasons, kartice Moonlit Warren / Coral Tide / Starfall) | **[ako uđe] U1:** zamijeni, jer bi slika pokazivala Shop koji više ne postoji. Novi `04_no_energy` (Home + Play + sanduk) uopšte nema Shop, pa to rješava i bez redizajna |

Novi set od 8 kadrova, s natpisima i alt tekstom, je u [[featuring-store-paket]] § 6.2. Uz ovaj build:

- **`08_album` (Journal):** snimiti **iz novog Journala (knjiga) [ako uđe] U4**; inače iz sadašnjeg.
- **Shop** nije ni na jednom kadru novog seta, pa redizajn ne blokira screenshotove.
- Kadar 4 može biti Daily Goals (*„Three small goals a day"*).

Agent snima kadrove kad je build gotov (`store_capture.gd`, kopija savea), a ti biraš. Nove slike idu u listing **na dan objave**.

**Feature graphic** (Country Bloom) i ikona ostaju.

## 10. Major update kartica i Featuring — podsjetnik (rok sredina januara)

Sve je pripremljeno u [[featuring-store-paket]]. Ništa još nije poslano.

| Kad | Šta | Gdje |
|---|---|---|
| **2027-01-05 → 01-15** | **Indie Games Corner** forma, čim je prosječna ocjena ≥ 3,8. Igru ističe 1–2 mjeseca poslije izlaska | § 2 |
| Kad Google odobri build, **≥ 4 dana prije objave** | **Major update kartica** (*Promotional content → Create event → Major update → New content*), start = dan objave. Traje fiksno 28 dana i ne mijenja se poslije slanja | § 7 |
| Dan objave | objavi build, novi tekst i screenshotovi (§ 9), release notes | § 9 |
| **2027-01-18** (preporuka) | **Featuring Nomination** kao „Yes – New launch", željeni datum 03/18/2027. Zadnji dan slanja je **2027-02-19** | § 1 |

Za karticu provjeri prije slanja:

- **Tagline:** *Ember Fen: an eighth meadow of firelit blooms* (45 znakova) i dalje važi.
- **Opis:**
  - *„Update the game, then unlock Ember Fen in the Shop for 10,000 coins"* — cijena je u kodu 10 000 (`PREMIUM_SEASON_COINS`);
  - **[ako uđe] U1:** Ember Fen se kupuje u novom Shopu, tab Seasons. Tekst „in the Shop" važi u oba slučaja;
  - trofej (13 mjesta) i Daily Goals su u buildu, pa može ići **puni** opis (448 znakova).
- **Slika** 1920×1080, bez teksta (brief u § 7.3). Pravi je agent.

## 11. Šta javiti poslije

- „Build 23 uploadan na interni test" i datum (§ 7).
- Šta si našao na telefonu: broj stavke i šta se desilo.
- Kad pošalješ u produkciju, kad Google odobri i koji dan biraš za objavu (§ 10).
