---
type: produkcija
status: draft
milestone: M8
tags: [sljedeci-build, featuring, indie-corner, store, aso, promotivni-sadrzaj, kalendar]
povezano: [featuring-store-paket, upload-sljedeci-build, integracija, store-listing-en, aso-google-play, k4-ab-test-plan]
ai_sažetak: "Featuring paket za build 1.1 (code 23), pripremljen 2026-12-31. Sadrži tekstove za Indie Games Corner i Featuring Nomination po poljima forme, Major update karticu, izmjene opisa na Playu, plan 8 screenshotova i kalendar do 18. 1. 2027. Sve tvrdnje su provjerene u kodu integracije 11f2f39. Tap lijevo/desno po defaultu tamo nije uključen, pa se ne spominje. Second wind važi na svakom levelu, ne samo od L15. Nibbs zamjenjuje stari naziv Muncher."
---

# Featuring paket za build 1.1 (code 23)

> Za vlasnika. Pripremljeno **2026-12-31**. **Ništa nije poslano.** Tekstovi za Google su na engleskom, spremni za copy-paste. Objašnjenja su na bosanskom.
> Osnova je [[featuring-store-paket]] (2026-12-24): uslovi formi, izvori i Reddit su tamo i ovdje se ne ponavljaju. Upload: [[upload-sljedeci-build]] · integracija: [[06-production/sljedeci-build/integracija|integracija]] · [[06-production/_index|← Produkcija]]

**Oznake:** `[FILL]` znači da pravi broj ili datum upisuješ ti; ne izmišljati. `[ako uđe]` znači da tekst zavisi od nečega što još nije spojeno.

## 0. Ukratko

- **Rokovi:**
  - **Indie Games Corner** šalješ čim je prosječna ocjena ≥ 3,8, u prozoru **5.–15. 1. 2027**;
  - **Featuring Nomination** šalješ **18. 1. 2027**, sa željenim datumom isticanja **18. 3. 2027**; zadnji dan za slanje je 19. 2. 2027;
  - **Major update kartica** ide najmanje 4 dana prije objave builda 1.1.
- **Provjereno u kodu `11f2f39`:**
  - **Ember Fen:**
    - otvoren (`LOCK_UNRELEASED_SEASONS := false`);
    - 8 sezona, 25 levela u svakoj;
    - 6 vrsta cvijeća;
    - košta 10 000 coina (`PREMIUM_SEASON_COINS`).
  - **Kupovine i reklame:**
    - nema kupovina pravim novcem (`IAP_ENABLED := false`);
    - interstitial najviše 1 na 3 Retryja, najmanje 3 min razmaka, nikad u prvoj sesiji;
    - rewarded samo Double Loot i Revive; nova mjesta J2 su isključena.
  - **Dnevno:**
    - Daily Goals: 3 zadatka + bonus;
    - nepokupljen zadatak se isplati sam sljedeći dan;
    - poklon raste 7 dana, a propušten dan ne kažnjava (`MISSED_STEP_BACK := 0`);
    - Pipov dnevni poklon.
  - **Sezone i Endless:**
    - trofej za svih 13 mjesta na polju (300 coina);
    - Endless od levela 15;
    - Calm / Brisk (Brisk kreće od 2:00; izbor se pojavi kad je rekord sezone ≥ 4:00).
  - **Ostalo:**
    - mod za ljevake;
    - opcija Tap to move;
    - motivi plaćenih tema;
    - redizajn Shopa (U0a, U1, U3a, U3b) i Journala (U4).
- **Tri razlike prema dosadašnjim tekstovima:**
  1. **Tap lijevo/desno nije uključen po defaultu** (`tap_to_move: false` u `ui_settings.gd`). Tekstovi kažu samo da opcija postoji. Ako se default promijeni prije kapije, ništa ne treba mijenjati.
  2. **Second wind važi na svakom levelu**, ne samo od L15. Pomoć kreće poslije 2 pada zaredom na kamenu na kojem Pip stoji, u 4 stepenice (`second_wind_steps`). Na L15–25 se najviše osjeti. U Endlessu i na ponavljanju pređenog levela ga nema. Tekstovi zato kažu *„levels ease off after two failed tries in a row"*.
  3. **„Updates every 1–3 weeks since launch" više ne stoji.** Od 17. 12. u produkciji nije bilo nijednog updatea: build 21 je samo na internom testu, a build 22 nije uploadan. Novi tekstovi kažu da je 1.1 prvi update i da poslije njega dolaze manji svakih nekoliko sedmica.
- **Verzija:** na `11f2f39` još piše 1.0.3 / 22. Kapija je diže na **1.1 / 23** ([[upload-sljedeci-build]] § 0), pa forme koriste 23.
- **Redizajn:** U2 (Looks) i UZ (završni korak) još nisu spojeni. Tekstovi ne zavise od njih, a screenshotovi se snimaju tek poslije njih (§ 4).

---

## 1. Tekstovi prijave

### 1.1 Indie Games Corner

Forma: <https://support.google.com/googleplay/contact/indie_corners?hl=en>. Uslovi: tim 1–15 ljudi i prosječna ocjena ≥ 3,8. Igru ističu 1–2 mjeseca poslije izlaska, dakle oko 17. 1. – 17. 2. 2027. Formu je zato bolje poslati što prije u prozoru 5.–15. 1.

| Polje (tačan naziv) | Odgovor |
|---|---|
| Does your game meet all of the above minimum requirements? \* | **Yes**, tek kad je ocjena ≥ 3,8 (Play Console → Ocjene: `[FILL]`) |
| Developer (company) name \* | `Alem Šahinović` |
| Team size \* | `1` |
| Contact e-mail \* | `mergemeadow.support@gmail.com` (B4: adresa podrške; mora se čitati svaki dan) |
| Contact name \* | `Alem Šahinović` |
| Game name \* | `Merge Meadow: Cozy Flower Run` |
| Package ID \* | `com.mergemeadow.game` |
| Current development stage \* | **Released** |
| What is your business model? \* | **Free to Play, Ads-Supported** |
| Planned (full) launch date \* | `12/17/2026` (forma: *„If already released, please select the actual launch date"*) |
| Which of the following devices is your game optimized for? \* | **Phone** |
| If you have other significant update coming up, please tell us more | tekst ispod |

**Other significant update** (654 znaka):

```
Version 1.1, our first big update since launch, arrives in mid-January 2027: Ember Fen, an eighth meadow with 25 levels and six new flowers; a trophy wreath for every fully grown meadow; three small Daily Goals each day; a daily gift that grows for 7 days and never punishes a missed day; Endless runs that can start calm or brisk; a left-handed mode; refreshed menus and a Bloom Album that opens like a book; and levels that ease off a little after two failed tries in a row. It also brings the Auto Merge boost and smoother play on older phones. After 1.1 we plan smaller updates every few weeks, guided by player reviews, play data and Android vitals.
```

**Ako šalješ poslije objave 1.1** (izašao je prije 15. 1.), prva rečenica postaje: `Version 1.1, our first big update since launch, came out on January [FILL], 2027:`. Ostatak ostaje isti.

### 1.2 Featuring Nomination

Forma: <https://support.google.com/googleplay/contact/featuring_review?hl=en>. Ne može se sačuvati kao nacrt, pa sve pripremi prije otvaranja (§ 1.3). Polja su ista kao u [[featuring-store-paket]] § 1.4. Ovdje su samo polja čiji se odgovor promijenio i svi tekstovi.

| Polje | Odgovor |
|---|---|
| App, Game, or Family? \* | **Game** |
| Does your game meet all of the above minimum requirements? \* | **Yes**, uz pošten odgovor *„No: Android-First"* i samo English (B1, preporuka iz [[odluke-za-vlasnika]]) |
| Please confirm that this is a new launch. \* | **Yes - New launch** (izlazak 17. 12. 2026, forma prima do 120 dana: 16. 4. 2027) |
| Company Name / Contact Name \* | `Alem Šahinović` |
| Contact email \* | `mergemeadow.support@gmail.com` |
| Preferred Language | **English** |
| Game Name \* | `Merge Meadow: Cozy Flower Run` |
| Package ID \* | `com.mergemeadow.game` |
| Channel for review \* | **Production** ako je 1.1 objavljen do 18. 1. Inače **Alpha** (zatvoreni test). Interni test forma ne nudi, pa 1.1 mora biti bar na Alphi (§ 5, 15. 1.) |
| Version Code \* | `23` |
| Desired feature date \* | `03/18/2027` (najranije 8 sedmica od slanja: 15. 3.; B5) |
| Devices \* | **Phone** |
| Regions \* | **All regions listed below** |
| Languages your Game supports \* | **English** |
| Launch Date and time \* | `12/17/2026, CET (global production release on Google Play)` |
| Will you launch on all major platforms simultaneously? \* | **No: Android-First** |
| Why featuring is important for you at this time \* | tekst A |
| Prioritized markets \* | tekst B iz [[featuring-store-paket]] § 1.4, bez izmjena |
| Would you like to provide more info? \* | **Yes** |
| Pitch materials \* | link na PDF pitch decka (Google Drive, „Anyone with the link → Viewer"). Dodatna polja: YouTube video, press kit `[ako je objavljen]` |
| Retention D1, D7, and D30 \* | tekst C iz paketa § 1.4, s pravim brojevima. Do 18. 1. D30 postoji samo za prvu kohortu (16. 1.) |
| ARPDAU \* | tekst D |
| Soft Launch Countries \* | tekst E iz paketa § 1.4 (`[FILL]` top zemlje) |
| What is your marketing/user acquisition plan? \* | tekst F |
| What is your main monetization model? \* | **Ads** |
| Please tell us more why your launch could succeed. \* | tekst G |

**A: Why featuring is important for you at this time** (634 znaka)

```
Merge Meadow is made by one person and launched on Google Play on December 17, 2026 with no marketing budget, so Google Play is the main way new players can find it. In January we ship version 1.1, our biggest update so far: Ember Fen, an eighth meadow with six new flowers, a trophy wreath for every fully grown meadow, three Daily Goals each day, a daily gift that grows for 7 days, and levels that ease off after two failed tries in a row. Featuring in March would bring new players in when the game has more content than ever, and help a fair game with no energy, no timers and no purchases reach the cozy players it was made for.
```

**D: ARPDAU**

```
USD [FILL] (AdMob estimated earnings ÷ daily active users, [FILL period]). Ads only: optional rewarded ads (double loot or a second chance) and a break ad shown at most once every three retries; no in-app purchases.
```

**F: Marketing/user acquisition plan** (822 znaka; zadrži samo redove koje ćeš stvarno raditi)

```
Budget: EUR 0–100 for the first six months; growth is organic.
- Store: new screenshots and a 28-second gameplay video with version 1.1; store listing experiments once traffic allows.
- Community: update posts on Reddit (r/AndroidGaming, r/godot, r/playmygame, r/CozyGamers), following each community's self-promotion rules.
- Short video: 3–5 gameplay clips a week on YouTube Shorts, TikTok and Instagram Reels (merges, crystal blooms, a meadow before and after).
- Press: a press kit page, pitches to mobile game sites (e.g. Pocket Gamer) and a submission to the Godot showcase.
- Live game: smaller updates every few weeks after 1.1, and a Play promotional content card for each major update.
- Paid test: one Google Ads app campaign of EUR 50–100, only after organic D1 reaches 25% and D7 reaches 5% in tier-1 markets.
```

**G: Please tell us more why your launch could succeed** (1 176 znakova)

```
1. A real gap on Google Play: in our December 2026 research we found no other game that combines a lane runner, merging and a growing flower garden. Short runs of one to two minutes feed a calm merge board, and every crystal flower blooms in the player's own meadow.
2. Fair by design: no energy, no timers and no real-money purchases. Every meadow, look and booster is earned with coins from play. Rewarded ads are optional (double loot or a second chance), and the occasional break ad appears at most once every three retries, never during a run or in the first session.
3. A clear character and look: Pip the bunny and eight meadows, each with its own colors, flowers and music, in a soft pastel style that reads well on a small screen.
4. Depth for a casual game: 25 levels in every meadow, an Endless mode in each one, a Bloom Album to fill, three Daily Goals a day, boosts like Auto Merge, and looks for Pip.
5. Kind to every player: levels ease off after two failed tries in a row, and the game offers a left-handed mode, tap-to-move controls and a Reduce motion option. Version 1.1 was shaped by play data and phone testing, and smaller updates follow every few weeks.
```

G je duži od teksta iz paketa (959 znakova). Ako forma odreže tekst, izbaci tačku 3.

### 1.3 Šta pripremiti prije slanja (vlasnik)

- [ ] Ocjena ≥ 3,8 i broj ocjena (Play Console → Ocjene).
- [ ] D1 / D7 / D30 iz Aptabasea i ARPDAU iz AdMoba za isti period (paket § 1.4 C, D).
- [ ] Top 5 zemalja po instalacijama.
- [ ] Android vitals ispod pragova (pad 1,09 %, ANR 0,47 %).
- [ ] PDF pitch decka na Google Driveu. Agent ga pravi po paketu § 3, uz ove izmjene:
  - slajd 6 = sadržaj 1.1;
  - slajd 10 = roadmap bez zlatnog grma, koji je već u igri;
  - ti upišeš brojke.
- [ ] Video na YouTubeu (*Unlisted*): trailer iz [[k2-video-movie-maker]], ponovo snimljen iz 1.1 (§ 4).
- [ ] 1.1 bar na zatvorenom testu Alpha, version code 23.

---

## 2. Major update kartica

Play Console → Rast → Prisutnost u trgovini → **Promotional content** → *Create event*. Pravila: [[featuring-store-paket]] § 7.1.
- Kartica traje fiksno 28 dana i poslije slanja se ne mijenja.
- Pregled traje do 4 dana.
- Sadržaj mora biti u igri od prvog dana kartice.
- Isticanje kartice ne možemo tražiti, jer nemamo pragove za Premium growth tools.

| Polje | Vrijednost |
|---|---|
| Event name (interno) | `1.1 Ember Fen update` |
| Event type | **Major update** → **New content** |
| Countries/regions | sve |
| Start date and time | **dan objave 1.1 (D)**, 10:00 CET. Prijedlog: **petak 15. 1. 2027** (§ 5) |
| Kad poslati | **≥ 4 dana prije D**, i tek kad Google odobri build. Za D = 15. 1. to je **najkasnije ponedjeljak 11. 1.** |
| Preview event | **Off** |
| Audience | **Everyone** |
| Tagline (≤ 80) | ispod |
| Description (≤ 500, bez bullet tačaka) | ispod |
| Primary image | 1920×1080 bez teksta, Ember Fen (brief: paket § 7.3); pravi agent |
| Square image | ista scena; dimenzije pokaže Play Console pri uploadu |

**Tagline** (45 znakova):

```
Ember Fen: an eighth meadow of firelit blooms
```

**Description** (426 / 500):

```
Ember Fen is a marsh at dusk, where embers drift over dark pools and tall cattails. Run its 25 levels with Pip, discover six new flowers from Marsh Rush to Fenfire Crown, and merge them into glowing crystal blooms for your meadow. Grow all 13 spots of a meadow to earn its trophy wreath, and finish three small Daily Goals each day. Update the game, then unlock Ember Fen with 10,000 coins earned in play, no purchases needed.
```

- Opis ne imenuje Shop. Ipak kaže kako se do sadržaja dolazi (update + 10 000 coina), a to Google traži.
- Svaka tvrdnja je u kodu: 25 levela, 6 vrsta (Marsh Rush … Fenfire Crown), 13 mjesta i vijenac (`meadow_trophy.gd`), 3 zadatka (`daily_goals.gd`, `SLOTS := 3`), 10 000 coina.

**Ako Google ne odobri build do 11. 1.:**
- D se pomjera: D = dan odobrenja + 4.
- Kartica ide na dan odobrenja.
- Store listing i screenshotovi idu na dan D, ne ranije.

---

## 3. Listing: šta u opisu mijenjamo

Naslov (`Merge Meadow: Cozy Flower Run`) i kratki opis ostaju. Opis ne imenuje Shop ni Journal. Bloom Album ostaje isto ime i u redizajnu.

U Play Console → **Main store listing** lijepi se **na dan objave (D)**, ne ranije, jer Ember Fen tada mora biti u igri. Kad odobriš izmjene, agent ih upiše u `store-listing-en.md` i `play-listing-paste.txt`.

| Gdje | Danas | Novo | Zašto (provjereno na `11f2f39`) |
|---|---|---|---|
| 🌱 MERGE | `…and keep an eye on the hungry Muncher.` | `…and keep an eye on hungry Nibbs.` | igra ga zove Nibbs (`arena_pest.gd`: „Nibbs is awake!", Guide: „Nibbs!") |
| 🌸 BLOOM | `…collect the daily chest and unlock the next season.` | `…collect your daily gift and unlock the next season.` | Gift sada raste 7 dana (G2), a Pip ima svoj poklon (G4) |
| LOTS TO EXPLORE | `• 7 meadows, from Country Bloom to Starfall Glade, each its own little world` | `• 8 meadows, from Country Bloom to Ember Fen, each its own little world` | 8 sezona, Ember Fen otvoren |
| LOTS TO EXPLORE | `• 175 levels with rewards along the way` | `• 25 levels in every meadow, with rewards along the way` | 25 levela po sezoni; broj ne zastari s novom sezonom |
| LOTS TO EXPLORE | `• An endless runner mode in every season: beat your best` | `• An Endless mode in every meadow: beat your best, then try a Brisk start` | Calm / Brisk (#18) |
| LOTS TO EXPLORE | (nema) | `• Three small Daily Goals and a daily gift that grows all week` | G1, G2 |
| LOTS TO EXPLORE | (nema) | `• A trophy wreath for every meadow you grow in full` | D3 |
| 💛 FAIR AND RELAXED | (nema) | `• Play your way: swipe or tap to move, a left-handed mode and a Reduce motion option` | Settings: Tap to move, Left-handed, Reduce motion |

Ostaje kako jeste, jer je i dalje tačno:
- *„No energy, no timers"*;
- *„No purchases: meadows, looks and boosters are all earned with coins from playing"*;
- *„Ads are optional (double loot or a second chance), plus an occasional short break ad that never interrupts a run"*;
- *„No account needed"*.

Opis s izmjenama ima 1 469 od 4 000 znakova (danas 1 247).

**Ne dodavati:**
- „Plays offline": avionski mod još nije provjeren na telefonu (ASO P7);
- tvrdnje o tap kontroli po defaultu;
- „gentler levels": Second wind je pomoć u pozadini i ne treba ga obećavati u listingu.

---

## 4. Plan 8 novih screenshotova

Snimaju se **tek kad su U2 (Looks) i UZ spojeni** i kad je kapija `RELEASE OK`. Tako svaka slika pokazuje build koji igrači dobiju.

**Alat postoji** na grani `claude/store-media` (`23e467c`, pushana):
- `store_video.gd`;
- `record.ps1`: Godot van ekrana, kopija savea;
- `build_k3.py`: okviri u stilu CD v3;
- `edit_video.py`.

Tamošnji set je sniman iz builda 23 integracije, prije buildova 24 i redizajna. **Koristi se kao nacrt, a pravi set se snima ponovo iz 1.1.** Treba ~6 min snimanja, ~8 min za slike i ~15 min za video.

**Na Playu je sada 7 slika** iz oktobra (05 „140 levels" je skinut 17. 12.). Novi set ima 8 slika, i u Play Consoleu se svih 7 starih briše.

| Novo # | Kadar | Natpis / podnaslov | Zamjenjuje (stari) |
|---|---|---|---|
| 1 | Run, Country Bloom: Pip s korpom na leđima, sjemenke i coini, cvijet raste gore | Run. Merge. Bloom. / A cozy bunny runner with a merge garden | **01** `run_merge_bloom` (stari ekran runa, prije P13) |
| 2 | Arena: sjemenka u potezu ka paru, drugi par s mint prstenom Auto Mergea | Merge two of a kind / Seeds become flowers, flowers become crystal blooms | **02** `merge_two_of_a_kind` |
| 3 | Home polje u cvatu, vijenac trofeja, coini od berbe u letu | Watch your meadow bloom / Every crystal flower grows in your garden | **03** `watch_your_meadow_grow` (stari Home, podnaslov s ★) |
| 4 | Home: Pip, Play, Gift i Goals; u krugu uvećano dugme Play | No energy. No timers. / Play as long as you like, at your own pace | **08** `no_energy_no_timers` (pokazuje **stari Shop**) |
| 5 | Kolaž: Frost Orchard, Lantern Meadow, Starfall Glade i Ember Fen (najveći) | 8 meadows to explore / From sunny fields to a firelit fen | **04** `seven_meadows` |
| 6 | Level Path: 25 kamenova, Pip na kamenu, sanduci uz put | 25 levels in every meadow / Chests and rewards along the way | **05** (skinut 17. 12.) |
| 7 | Endless (Amber Canopy) u trenutku „New best!" | Beat your best / An Endless run in every meadow | **06** `beat_your_best` |
| 8 | **Novi Bloom Album (knjiga)**: stranica s cvjetovima, kristal svjetluca | Fill your Bloom Album / Find every flower in every meadow | **07** `loot_every_run` (ekran plijena ispada iz seta) |

**Izmjene prema setu iz paketa § 6.2:**
- **Slika 4, podnaslov:** *„Play as long as you like — nothing to buy"* postaje *„Play as long as you like, at your own pace"*. „Nothing to buy" je tačno (`IAP_ENABLED := false`), ali uz plaćene teme koje se kupuju coinima recenzent može pomisliti na kupovinu. Ako želiš poruku „bez kupovina" na slici, vrati stari podnaslov: tvrdnja stoji.
- **Slika 8:** snima se iz novog Journala (U4: knjiga sa stranicama), ne iz starog albuma. Na slici se ne piše „Journal".
- **Shop nije ni na jednoj slici.** Stara 08 je jedina koja ga pokazuje i ona se mijenja.
- **Slika 4 za A/B test** ([[k4-ab-test-plan]]): varijanta *„Three small goals a day / And no pressure if you skip one"* s otvorenim panelom Daily Goals. Snimi je odmah, da test može krenuti bez novog snimanja.

**Alt tekstovi:** isti kao u `marketing/store-media/README.md` na grani `claude/store-media`. Dvije izmjene:
- slika 4: `Pip on the home screen next to the Play button, a daily gift and three daily goals.`;
- slika 8: `The Bloom Album opened like a book, with rows of discovered flowers and one crystal flower sparkling.`.

**Uz slike, isti krug:**
- trailer od 28 s i varijanta od ~14 s (ista skripta), s Ember Fenom;
- Ember Fen slika za karticu (1920×1080 i kvadrat);
- PDF pitch decka bez brojki.

---

## 5. Kalendar do 18. 1. 2027

👤 = vlasnik, 🤖 = agent. Datumi pretpostavljaju da redizajn (U2, UZ) i kapija stignu do 7. 1. Ako kasne, sve od 8. 1. se pomjera za isti broj dana, osim Indie Cornera i Nominationa.

| Dan | Šta |
|---|---|
| **čet 31. 12. – ned 3. 1.** | 👤 Odgovori na recenzije (svaki dan, i dalje). Reddit nalog: komentariši normalno, radi karme (≥ 30 dana i ≥ 50 karme do kraja januara) |
| **pon 4. 1.** | 👤 Pogledaj ocjenu (Play Console → Ocjene). Ako je ≥ 3,8, Indie Corner ide sutra. 👤 Odluči B1–B5 ([[odluke-za-vlasnika]] § B), ako još nisu odlučene |
| **uto 5. 1.** | 👤 **Indie Games Corner** (§ 1.1), ako je ocjena ≥ 3,8. Upiši datum slanja u § 6 |
| **sri 6. 1.** | 👤 Odobri tekst politike privatnosti ([[upload-sljedeci-build]] § 1), a 🤖 ga objavi. 🤖 Spajanje U2 i UZ, pa kapija |
| **čet 7. 1.** | 🤖 Kapija `RELEASE OK` za 1.1 / 23. 👤 **Upload na interni test** (§ 3 vodiča) |
| **pet 8. 1.** | 👤 **Proba na telefonu** (~45 min, lista kapije). Javi nalaze. 🤖 Snima screenshotove, video i Ember Fen sliku za karticu (§ 4) |
| **sub 9. 1.** | 👤 Pregledaj slike, video i opis (§ 3) i izaberi. 🤖 Popravke s telefona, ako ih ima (onda nova kapija i interni test) |
| **ned 10. 1.** | 👤 Uključi **upravljano objavljivanje**. **Promote → Production** i Send for review. Isti build promoviši i na **Alpha** (zatvoreni test), zbog Nominationa |
| **pon 11. 1.** | 👤 Ako je Google odobrio: **Major update kartica** sa startom D = pet 15. 1. Ako nije, kartica ide na dan odobrenja, a D = odobrenje + 4. 👤 Video na YouTube (*Unlisted*), ali link u *Preview video* tek na dan D: video pokazuje Ember Fen i „8 meadows" |
| **uto 12. 1.** | 👤 Unesi brojke (D1/D7/D30, ARPDAU, top zemlje) i pošalji ih agentu. 🤖 Doda ih u pitch deck i napravi PDF |
| **sri 13. 1.** | 👤 PDF na Google Drive („Anyone with the link → Viewer") i provjera u privatnom prozoru. 👤 Ako Indie Corner još nije poslan, a ocjena je sada ≥ 3,8: pošalji |
| **čet 14. 1.** | 👤 Provjeri da je kartica odobrena (Promotional content → status). Zadnji pregled: slike redom i alt tekstovi pripremljeni |
| **pet 15. 1. (D)** | 👤 **Publish changes** (1.1 izlazi). Isti dan: **novi opis** (§ 3), **8 novih slika** s alt tekstom (§ 4) i link videa u *Preview video*. Release notes su već upisane pri uploadu. 👤 **Zadnji dan za Indie Corner** iz prozora |
| **sub 16. 1. – ned 17. 1.** | 👤 Prati recenzije i vitals (Play Console → Android vitals) poslije updatea. Prva kohorta stiže do D30 (16. 1.): uzmi D30 iz Aptabasea |
| **pon 18. 1.** | 👤 **Featuring Nomination** (§ 1.2): Channel **Production** (ili Alpha ako D još nije bio), version code 23, željeni datum 03/18/2027, PDF, video. Upiši datum u § 6 |

**Poslije 18. 1.:**
- **2–3 dana poslije D**, Reddit redom: r/AndroidGaming → (3 dana) r/godot → (srijeda) r/CozyGamers → r/playmygame. Tekstovi su u paketu § 8; prije objave provjeri pravila subreddita.
- **19. 2.** je zadnji dan za Nomination, ako se 18. 1. ne stigne.

---

## 6. Dnevnik slanja

| Forma | Poslano | Šta je upisano (ocjena, verzija, datum) | Odgovor |
|---|---|---|---|
| Indie Games Corner | ____ | ____ | ____ |
| Major update kartica | ____ | start ____ | ____ |
| Featuring Nomination | ____ | channel ____, željeni datum ____ | ____ |

## Povezano

- [[featuring-store-paket]] (uslovi formi, pitch deck, press kit, Reddit, izvori) · [[upload-sljedeci-build]] (upload, privatnost, release notes) · [[06-production/sljedeci-build/integracija|integracija]] · [[store-listing-en]] · [[k4-ab-test-plan]] · [[odluke-za-vlasnika]]
- [[06-production/_index|← Produkcija]]
