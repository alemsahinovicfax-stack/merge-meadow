---
type: produkcija
status: draft
milestone: M8
tags: [sljedeci-build, release, play, uputa, privatnost, store]
povezano: [upload-build-22, play-uploads, review-bug-security, analitika-v2, featuring-store-paket, featuring-prijava, play-opis-1-1, store-listing-en, integracija]
ai_sažetak: "Uputa za vlasnika: upload builda 1.1 (code 23), ažurirana 2027-01-02 na integraciju 292922b, dopuna na c16ec3e (verzija 1.1 / 23, release pack, popravke bine N-75–N-77). Unutra: sve do d370cae plus Garderoba (varijanta A), brža bina Looksa i Garderobe (PriorityLoad, N-73, N-74), UZ (0 zvukova pending, Journal Collect N), #522, hardening testova v3, popravke bine N-75, N-76, N-77 (#527–#531). release-check.ps1 → RELEASE OK (9cca649, 2027-01-02): AAB 86,5 MB, SHA-256 A2A8F364…C427. Prije updatea na telefonu izabrati Mochija i zapisati coine; proba ~2 h 50 min (96 stavki); politika privatnosti (N-29) bez novih događaja; release notes 491 znak; opis na Playu: verzija A (Nibbs) odmah, B na dan objave (play-opis-1-1); Featuring prema featuring-prijava."
---

# Upload sljedećeg builda (1.1, code 23) — uputa

> Za vlasnika. Pripremljeno **2026-12-29**, ažurirano **2027-01-02** na stanje integracije **`292922b`**, dopuna na **`c16ec3e`** (verzija, release pack, popravke bine N-75–N-77; § Stanje). Prethodno: [[upload-build-22]] · dnevnik: [[play-uploads]] · review: [[review-bug-security]] § N-29 do N-33 · store i Featuring: [[featuring-store-paket]], [[featuring-prijava]] (grana `claude/featuring-next-build` @ `5852e35` dok se ne spoji) · opis na Playu: [[play-opis-1-1]] · [[06-production/_index|← Produkcija]]
>
> **Stanje:** **`RELEASE OK`** (2027-01-02 u 21:01, commit `9cca649`). AAB 1.1 / code 23 je napravljen, 86,5 MB, podaci u § 0. Sljedeći korak je tvoj: politika privatnosti (§ 1), pa upload na interni test (§ 3). Svi dijelovi builda su spojeni, pa oznaka **[ako uđe]** više nigdje ne stoji.

## Stanje na `292922b` (2027-01-02)

**Unutra** (provjereno u kodu `292922b`, detalji u [[06-production/sljedeci-build/integracija|integracija]]):

- **Sve što je bilo na `bd2049a`:**
  - buildovi 23 i 24 (Ember Fen, Daily Goals, poklon kroz 7 dana, trofej, Calm / Brisk, ljevaci, korpa, motivi tema, podsjetnici);
  - talas 1 i 2 redizajna (U0a, U0b, U5, U1 Seasons, U3a Boosters i Support, U3b Boosts, U4 Journal);
  - prilagodljiva težina: Second wind od 2 pada zaredom, na svakom levelu;
  - FPS krug 8, popravke reviewa i QA, kapija izdanja.
- **Popravke U3a i U0b:** U3a N-51, N-52; U0b #362.
- **U2 Looks:**
  - meni kategorija Pip · Meadow · Album · Trail umjesto duge liste;
  - nijedan mrtav tap (tvoj bag od 31. 12.);
  - kupljena kartica ostaje na mjestu pod filterom (N-63);
  - popravke N-64 do N-72.
- **Ukrasi uz stazu v2 (Trail):**
  - više ukrasa odjednom, svaki s prekidačem On / Off;
  - run ih vrti nasumično, nikad isti dvaput zaredom;
  - 8 sezonskih ukrasa, po 2 000 coina, svaki se vidi samo u svojoj sezoni;
  - zaključan sezonski ukras pokazuje „Unlock *sezona* first.";
  - Mushroom Rings i Bunting Flags su izbačeni, uz povrat 2 500 coina po komadu (jednom) i poruku na Homeu.
- **Mochi izbačen:** stari save sa Mochijem se učita kao Pip, bez poruke.
- **Tap lijevo/desno po defaultu:**
  - `tap_to_move = true`;
  - ko ga sam isključi u Settings, ostaje isključen;
  - dva palca naizmjenično rade.
- **Sitne popravke:** N-46 (sat i dnevne nagrade), N-47 (dev skripte ne pišu pravi save), N-48 (tap sa splasha ne pogodi Home).
- **Novo od `d370cae`:**
  - **Garderoba, varijanta A** (`c7a50ec`):
    - Home → pločica Looks na polju → sheet skoro do vrha;
    - meni Pip · Meadow · Album · Trail, velika bina, samo tvoje stvari;
    - tap na karticu odmah obuče.
  - **Brža bina Looksa i Garderobe** (`292922b`, grana Garderobe `9109b96`):
    - slike bine se učitavaju u niti (`PriorityLoad`), pa je bina spremna za ~0,3–0,4 s (prije do ~3 s prazna pri ranom otvaranju);
    - N-73 i N-74 popravljeni: bina više ne ostane bez oblaka i pahulja poslije Garderobe.
  - **UZ** (`043d28d` i ranije): nijedan zvuk više nema `"pending"`; Journal „Collect N" drži cijeli zbir (#374).
  - **Looks:** meni filtera ispod trake tabova Shopa (#522).
  - **Hardening testova v3** (`a871d07`): smokeovi čekaju stanje umjesto fiksnog vremena i prije izlaza sačekaju pozadinska učitavanja (#39). Samo testovi, igra je ista.
  - **Popravke bine za 1.1** (`c16ec3e`, grana `claude/wardrobe-n75-n76` `184ca1f`; review krug 11 `fbfad23`):
    - **N-75:** brzo ‹ › u pop-upu Looksa ili brzi Wear u Ormaru više ne čeka slike svih ranijih skinova — napuštena priprema se otkaže, a u poolu je najviše jedan posao (#527);
    - **N-76:** pod LowRamMode zatvorena bina stvarno pusti slike i teksture (#528);
    - **› pa ‹ nazad** na spreman skin više ne ostavi tuđu pozadinu ni tuđeg Pipa (#529, **N-77** #531);
    - headless testovi bine više ne padaju na „t is null“ (#530). Samo testovi, telefon ide istim putem kao prije.
  - **Kapija:** `smoke-all` bira broj Godota po slobodnom RAM-u (#526, `fdb5d8f`); korak 2b i lista za telefon iz release packa (`94ca27e`).
- **Verzija:** 1.1 / 23 (`7c291dd`): sva 4 Android preseta i `project.godot`.

**Još fali:**

| Šta | Gdje je | Stanje |
|---|---|---|
| `release-check.ps1` → `RELEASE OK` | — | ✅ gotovo: `9cca649`, 2027-01-02 21:01, 38,4 min, s korakom **2b** (§ 0) |
| Featuring paket (dokument) | `claude/featuring-next-build` @ `5852e35` | samo docs, nije spojen |

**Gotovo od `d370cae`:**

- Garderoba (`c7a50ec`, pa `PriorityLoad` s N-73 i N-74 u `292922b`).
- UZ: 0 zvukova s `"pending"` na `292922b`.
- Review: krug 9 (faza 2 integracije) našao je N-73 i N-74; oba su popravljena. Krug 10 (`b495d7c`, § 2s) ih je zatvorio i dodao dva sitna nalaza, **N-75** i **N-76**. Oni su ipak ušli u 1.1: popravljeni na grani Garderobe, a krug 11 (`fbfad23`) ih je zatvorio i našao **N-77**, koji je takođe popravljen (#531). Sve troje je na integraciji (`c16ec3e`). N-75 ima stavku na listi za telefon.
- Pun `smoke-all -CleanSave`: **211 / 211** i GUT 962 / 962 na `a871d07` (hardening v3, prije `PriorityLoad`). `292922b` je dodao samo put bine, a njega headless testovi ne vrte (vidi niže). Zato kapija ima korak 2b.
- Na `c16ec3e` (poslije popravki bine): cijeli GUT **979 / 979 (106 skripti, 14 096 provjera, 0 preskočenih, 0 „t is null“)**. Grana Garderobe: GUT 979 / 979 tri puta zaredom, smokeovi bine u prozoru 9 / 9.

**Novi korak kapije 2b, bina na pravom rendereru (review krug 10):**

- **Zašto:** GUT i `smoke-all` idu headless, a tamo bina ide starim putem (`BackgroundLoad`). Put s niti koji telefon koristi (`PriorityLoad`) radi samo s pravim rendererom.
- **Šta radi:** `scripts\stage-render-smokes.ps1` pusti `looks_wardrobe_stage_parts_smoke`, `wardrobe_smoke` i `wardrobe_touch_smoke`:
  - sa `--rendering-driver opengl3` i `--audio-driver Dummy`;
  - u prozoru van ekrana (`--position -12000,-12000`). Prozor se ne vidi, ali ikona Godota može kratko stajati na traci zadataka;
  - na čistom saveu (tvoj save se ne dira). Izlaz Godota ide u fajl, a proces se ubija na 50 MB ili poslije 5 min.
- **Pada na:** `Parameter "t" is null`, bini s 0 dijelova, padu Godota, grešci skripte, smokeu bez `OK`, i kad smoke dijelova ne ide putem s niti.
- **Trajanje:** ~2–3 min (3 smokea po ~30–40 s). Agent s env `MM_GODOT_GATE` prije svakog Godota čeka čuvara laptopa.
- **Dokaz** (kopija `292922b`, pravi Godot, 2027-01-02): prolazi 3 / 3 za 2,2 min, pa 6 / 6 (svaki smoke 2 puta) za 5 min. Kad se vrati N-74 (`b2a643c` unazad, samo `look_stage_pip.gd`), korak pada: pop-up Frost Pipa poslije Garderobe ima 0 dijelova (prvi put 14).

Kalendar u [[featuring-prijava]] § 5 računa da kapija prođe do **7. 1. 2027**.

## Redoslijed na jednom mjestu

| # | Ko | Šta | § |
|---|---|---|---|
| 1 | 🤖 | ✅ Garderoba, UZ i hardening v3 spojeni (`292922b`); popravke bine N-75–N-77 (`c16ec3e`) | Stanje |
| 2 | 🤖 | ✅ Review krug 9–11: N-73 do N-77 popravljeni (N-75–N-77 u `c16ec3e`) | Stanje |
| 3 | 🤖 | ✅ Pun **`smoke-all -CleanSave`** (211 / 211, `a871d07`); put bine iz `292922b` provjerava korak 2b kapije | Stanje |
| 4 | 🤖 | ✅ **Verzija 1.1 / 23**: sva 4 Android preseta i `project.godot` (`7c291dd`) | 0 |
| 5 | 🤖 | ✅ `scripts\release-check.ps1` → **`RELEASE OK`** (`9cca649`, 2027-01-02), sa korakom 2b | 0 |
| 6 | 👤 | Po želji: igraš kopiju builda na laptopu (agent je pripremi) | — |
| 7 | 👤 | Odobri tekst politike privatnosti. Agent ga objavi **prije uploada** | 1 |
| 8 | 👤 | Data safety: ništa ne mijenjaš (osim uz izvještaje o greškama) | 2 |
| 9 | 👤 | **Prije updatea** na telefonu: izaberi Mochija u Ormaru i zapiši coine | 3 |
| 10 | 👤 | Upload na **interni test**, pa update na telefonu | 3 |
| 11 | 👤 | **Proba na telefonu** po listi kapije (~2 h 50 min, može u 3 dijela) | 4 |
| 12 | 🤖 | Popravke s telefona, ako ih ima. Onda nazad na korak 5, s code **24**, jer je 23 već na Playu | — |
| 13 | 👤 | **Promote → Production**, s upravljanim objavljivanjem | 5 |
| 14 | 👤 | Simboli (po želji) | 6 |
| 15 | 👤 + 🤖 | Red u `play-uploads.md` + commit `release-history.json` | 7 |
| 16 | 👤 | Store listing: opis B, tekst i screenshotovi **na dan objave**. Opis A (Nibbs) može odmah | 9 |
| 17 | 👤 | Major update kartica i Featuring | 10 |

## 0. Šta mora biti gotovo prije uploada

Agent to radi prije nego što ti išta uploaduješ:

- Sve iz tabele „Još fali" (gore) je spojeno ili svjesno ostavljeno za sljedeći build.
- Review faza 2 je gotov, a njegove popravke su spojene.
- Verzija je podignuta na **1.1 / code 23** u `export_presets.cfg` i `project.godot`. U `export_presets.cfg` su 4 Android preseta (Debug, Release AAB, Release APK, Phone Perf) i svi dobiju 23. Kapija provjerava prva tri. Bump je na integraciji (`7c291dd`). Kapija više ne pušta 22 / 1.0.3, jer je code 22 već dobio AAB iz `985565b` (`release-history.json`).
- Zvukovi redizajna nemaju `"pending"` (korak UZ je spojen; na `292922b` ih je 0). Kapija sa zastavicom `-AllowPendingSounds` daje samo **PROBNI** build (žuti `RELEASE OK`). Takav AAB smije na interni test, ali **nikad u produkciju**.
- `scripts\release-check.ps1` → **`RELEASE OK`**. Bez toga nema uploada.

| | (popunjava agent poslije kapije) |
|---|---|
| **AAB** | `C:\Users\Alem\Desktop\Mobilna igra\game\export\android\merge_meadow.aab` |
| Verzija | **1.1**, version code **23**, paket `com.mergemeadow.game` |
| Veličina | **86,5 MB** (86 490 009 bajtova). Granica kapije je 103 MB, a build 22 je imao 72,8 MB (rast +18,8 %, ispod praga upozorenja 20 %) |
| SHA-256 | `A2A8F3646EFE73246E9FED3FF469282B88E0DA532620FF997FD8F8573241C427` |
| Napravljen | 2027-01-02 u 21:01, iz commita `9cca649` (grana `claude/next-build-integration-88396f`); red u `release-history.json` |
| Kapija | `RELEASE OK` (38,4 min, krug 7). Upozorenje o rastu AAB-a nije okinuto (+18,8 % < 20 %) |
| Redizajn | Seasons (U1), Boosters i Support (U3a), Boosts (U3b), Journal (U4), Looks (U2) i Garderoba (varijanta A, s `PriorityLoad` i popravkama N-73 do N-77) su u ovom AAB-u |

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

**Provjereno na `292922b` (2027-01-02):** od 29. 12. nije dodan nijedan novi događaj analitike koji se šalje. Od `d370cae` do `292922b` nema nijednog novog poziva analitike (ni od `292922b` do `c16ec3e`, gdje su samo popravke bine), a izvještaji o greškama su i dalje isključeni (`ERROR_EVENTS_ENABLED := false`).

- Prilagodljiva težina šalje postojeći događaj `second_wind` (sa stepenicom). Njega § 1.3 već pokriva (*„how often a level is failed several times in a row and whether the game then made it easier"*).
- Povrat coina za izbačene ukrase (Trail v2) ide u postojeći zbir coina po izvoru.
- Tap po defaultu se ne šalje.
- Popravka sata (N-46) pravi samo izvještaj o grešci `err_clock`. Izvještaji o greškama su isključeni, pa se ne šalje (§ 1.7).

Tekst ispod ostaje isti.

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
  technical error reports: whether the previous session ended unexpectedly, whether your saved game had to be restored from its backup copy or could not be read, and whether the device clock had been set ahead (roughly how many days, without any date);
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
8. **Prije updatea**, još u buildu 21 na telefonu. Ovo treba listi u § 4, a poslije updatea se ne može ponoviti:
   - Ormar → izaberi da trči **Mochi** i odigraj jedan run (stavka „Mochi izbačen");
   - zapiši coine i provjeri u Shop → Looks da imaš Mushroom Rings ili Bunting Flags (stavka „Povrat").
9. Na telefonu: Play Store → Merge Meadow → **Update**.
   - Prozor za ažuriranje iz igre (build 22 P15) ovdje još ne vidiš: na telefonu je build 21, a on ga nema.
   - Prvi put ga vidiš kad na interni test dođe build poslije 23 ([[P15-azuriranje]] § Kako vlasnik testira).

## 4. Proba na telefonu (~2 h 50 min)

Lista je u kapiji. Kapija je ispiše na kraju (korak 6/6), a možeš je dobiti i sam:

```powershell
. .\scripts\release\phone-checklist.ps1; Get-PhoneChecklist .\game | ForEach-Object { ""; "-- $($_.Title) --"; $_.Items | ForEach-Object { "[ ] $_" } }
```

- **Koliko je stavki:** na `292922b` lista ima **96 stavki**: 38 s vremenom (109 min) i 58 kratkih (~1 min).
- **Sama se slaže:** svaki dio se pokaže kad je taj kod u buildu. Inače piše „nije u ovom buildu, preskoči".
- **Vrijeme:**
  - Svaka stavka kaže šta tapnuti i šta mora biti. Nove kažu i koliko traju (~N min).
  - Ukupno je oko **2 h 50 min**. Podijeli probu na 3 dijela.
  - Stavke „preko ponoći", „sutra u 18:00" i N-46 traju danima, ali tebi uzmu po par minuta.

Dijelovi:

- **Novo u ovom buildu (23 + 24): 23 stavke.**
  - Obavještenja, ocjena i pristanak (UMP).
  - Dnevni ciljevi, Pipov poklon i niz dana.
  - Calm / Brisk, ljevaci, nagib sjemenki, motivi tema, korpa i let cvijeta.
  - Mali RAM, Back (Q-02), splash (N-48) i tekst (Q-01).
  - Lakši level / Second wind.
- **Novo u 1.1:**
  - **Mochi izbačen, 2 stavke:** stari save sa Mochijem se otvori s Pipom, bez poruke. Zato Mochija izaberi **prije updatea** (§ 3).
  - **Tap lijevo/desno po defaultu, 4 stavke:**
    - tap bez Settingsa;
    - dva palca naizmjenično;
    - tvoj izbor ostaje poslije ponovnog pokretanja;
    - lekcija.
  - **Ukrasi uz stazu v2, 4 stavke:**
    - 3 uključena ukrasa u jednom runu: svi se pojave, nijedan dvaput zaredom;
    - sezonski ukras se vidi samo u svojoj sezoni;
    - povrat za Mushroom Rings i Bunting Flags tačno jednom;
    - run bez ukrasa i Reduce motion.
  - **Sat i dnevne nagrade (N-46), 1 stavka, po želji.**
- **Redizajn:**
  - **Seasons, 3 stavke.**
  - **Looks, 6 stavki:**
    - meni kategorija;
    - nijedan mrtav tap;
    - 2 brza tapa na kupljenu karticu pod „Not yours yet" (N-63);
    - pop-up i Back;
    - Trail prekidač;
    - zaključan sezonski ukras.
  - **Boosters i Support, 3 stavke.**
  - **Boosts, 4 stavke.**
  - **Journal, 8 stavki.**
  - **Garderoba, 5 stavki:**
    - meni i bina;
    - tap odmah obuče;
    - Trail prekidači;
    - nizak telefon 16:9;
    - veza sa Shopom.
  - **Bina Looksa i Garderobe (PriorityLoad), 3 stavke** (review krug 10):
    - **N-74:** pop-up Frost Pipa → zatvori → Garderoba → zatvori → isti pop-up: bina opet ima oblake, latice i pahulje;
    - **N-75:** brzo ‹ › kroz 6–8 skinova u pop-upu (i brzi tapovi u Garderobi), pa stani: zadnji skin bez vidljivog zastoja, Pip na HUD-u ne trzne. Ako vidiš kašnjenje, zapiši koji skin i koliko;
    - **prvi run poslije Garderobe:** pokreni igru, odmah otvori Garderobu, zatvori je i odmah Play: run krene bez zastoja.
  - **Redizajn svuda, 3 stavke:** skrol, Back na svim novim prozorima, Reduce motion.
- **Stare stavke** iz buildova 14–22: 27 kratkih provjera.

Prije probe:

- Tvoj save ostaje.
- Reduce motion je kod tebe uključen. Nove animacije probaj **s njim i bez njega** (stavka „Redizajn, Reduce motion").
- Za mali RAM treba telefon sa ≤ 4 GB. Za Garderobu na niskom ekranu treba telefon 16:9 (npr. 1080 × 1920). Ako ih nemaš, javi: agent to provjeri na laptopu (`scripts\screen-matrix.ps1`).
- Ako si tap ranije sam isključio na test buildu, poslije updatea je opet uključen. To je namjerno: isključi ga još jednom ako ti ne treba.

## 5. Produkcija (kad je proba u redu)

**Upravljano objavljivanje** (*Publishing overview → Managed publishing*) uključi **prije** slanja. Tako ti biraš dan kad update izlazi, a od toga zavisi Major update kartica (§ 10). Za prvo objavljivanje nije radilo, a za update radi.

1. **Internal testing** → release **23 (1.1)** → **Promote release → Production**.
2. Release notes se prenesu sami. Provjeri da je to tekst iz § 8, pa **Next**.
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
- Ažurirano **2027-01-02** na integraciju `292922b`. Garderoba je spojena, pa je ovo jedini tekst.

**Tekst (491 znak; i kad bi Play brojao CRLF, 500):**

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

Provjereno u kodu (`292922b`):

- **Ember Fen:** otvoren (`LOCK_UNRELEASED_SEASONS := false`), osma sezona.
- **Novi Shop:** Seasons (U1), Boosters (U3a), Boosts trake (U3b) i Looks s menijem kategorija (U2).
- **Nova Garderoba:** varijanta A, `scripts/ui/wardrobe/`, spojena (`c7a50ec`, `292922b`).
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
- **Glatkija igra:** FPS krugovi 1–8 i D4. Brža bina Looksa i Garderobe (`PriorityLoad`) spada ovdje, pa nema svoj red.

Namjerno izostavljeno:

- **Mochi izbačen:** odluka je da igrač ne dobije poruku, pa ga ni tekst ne spominje.
- **Povrat za Mushroom Rings i Bunting Flags:** igra ga sama javi na Homeu.
- **Motivi plaćenih tema i korpa na leđima:** tačno je, ali ne staje.
- **Hardening testova v3:** samo testovi, igrač ga ne vidi.

## 9. Store listing

### 9.1 Tekst (`store-listing-en.md`, `play-listing-paste.txt`)

Gotov tekst za copy-paste je u [[play-opis-1-1]]:

- **Verzija A, odmah:** samo „Muncher" → **„Nibbs"**. Igra ga tako zove od 15. 10. 2026, pa to važi i za živi build 20.
- **Verzija B, na dan objave 1.1:**
  - izmjene iz [[featuring-prijava]] § 3: Nibbs, „daily gift", 8 livada, 25 levela po livadi, Brisk, Daily Goals, trofej, „Play your way";
  - plus *„Swipe or tap"* u dijelu 🏃 RUN, jer je tap sada po defaultu.

Ostalo:

- Naslov (*Merge Meadow: Cozy Flower Run*) i kratki opis ostaju.
- **Ne dodavati:**
  - „Plays offline";
  - „gentler levels" (Second wind je pomoć u pozadini; u release notes je, u listingu nije);
  - Mochi.
- Tekst lijepiš sam u Play Console → **Main store listing**. Javi kad uneseš A ili B, pa agent prepiše isti tekst u oba fajla.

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
- „Opis A unesen" (Nibbs) ili „opis B unesen" i datum ([[play-opis-1-1]]).
- Šta si našao na telefonu: broj stavke i šta se desilo.
- Kad pošalješ u produkciju, kad Google odobri i koji dan biraš za objavu (§ 10).
