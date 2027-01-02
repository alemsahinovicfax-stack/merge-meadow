---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, build-23, featuring, store, aso, marketing, reddit, press-kit]
povezano:
  - plan-build-22
  - aso-google-play
  - store-listing-en
  - upload-build-22
  - analiza-poslije-builda-21
  - trziste-analiza-2026-12
  - CHECKPOINT
ai_sažetak: "Paket za Google Play Featuring i store uz build 23 (K9, K2, K3, Major update kartica), pripremljen 2026-12-24, ništa nije poslano: tačna polja obje Google forme (provjereno uživo) i engleski tekst za svako, pitch deck slajd po slajd, press kit stranica, plan za Indie Games Corner, scenarij videa i način snimanja, 8 novih screenshotova, Major update kartica, Reddit objave. Ključno: Featuring forma ne prima ažuriranja, pa se prijavljujemo kao nova igra (rok 2027-04-16); isticanje kartice traži Premium growth tools pragove koje nemamo; Indie Corner ističe 1–2 mjeseca poslije izdanja, pa ga treba poslati čim ocjena dođe do 3,8."
---

# Featuring i store paket — build 23

> Za vlasnika. Pripremljeno **2026-12-24**. **Ništa nije poslano ni objavljeno.** Tekstovi za Google, store i Reddit su na engleskom, spremni za copy-paste. Objašnjenja su na bosanskom.
> Stavke K9, K2, K3 i „Major update" kartica iz [[plan-build-22]] § Build 23. Izvori: [[aso-google-play]], [[store-listing-en]], [[upload-build-22]], [[analiza-poslije-builda-21]], [[trziste-analiza-2026-12]]. [[06-production/_index|← Produkcija]]

**Oznake:** `[FILL]` = vlasnik upiše pravi broj ili datum prije slanja (ne izmišljati). `[potvrditi]` = zavisi od toga šta stvarno uđe u build 23.

---

## 0. Ukratko — šta sam našao provjerom 2026-12-24

Sve Google forme i stranice pomoći sam otvorio i pročitao 2026-12-24 (izvori u § 12). Pet stvari mijenja dosadašnji plan:

1. **Featuring Nomination ne prima ažuriranja.** Forma piše: *„We do not accept requests for the featuring of title updates via this featuring form."* Za ažuriranja upućuje na promotivni sadržaj. **Mi smo i dalje nova igra:** izašla je 2026-12-17, a forma prima igre izdate najviše **120 dana** prije željenog datuma isticanja, dakle do **2027-04-16**. Prijavljujemo se kao **„Yes - New launch"**, a Major update (build 22 + 23) je argument u tekstu, ne razlog prijave.
2. **Za „Major update" karticu ne možemo tražiti isticanje.** Promotivni sadržaj je dostupan svim igrama. Ali dugme za isticanje (featuring request), deep linkovi i biranje publike traže pragove „Premium growth tools", na primjer ≥ 1,6 miliona MAU ili ≥ $40 000 potrošnje mjesečno. Kartica se svakako prikazuje na našoj Play stranici. Ako prođe Googleove smjernice kvaliteta, može se pojaviti i u tabu Games i u pretrazi. Zato je kvalitet slike i teksta bitan (§ 7).
3. **Indie Games Corner ističe igru 1–2 mjeseca poslije izdanja.** Forma: *„For eligible newly released games, featuring will be 1-2 months after the release date."* Za nas je to ~**2027-01-17 do 2027-02-17**. Rok „~2027-02-25" iz plana je zato prekasan. Prijavu treba poslati **čim prosječna ocjena bude ≥ 3,8**, najbolje do **2027-01-15** (§ 2).
4. **Featuring forma traži uslove koje doslovno ne ispunjavamo:** istovremeno izdanje na više platformi i lokalizacija. Kako odgovoriti, odlučuješ ti (§ 1.2, pitanje 1 u § 10).
5. **Reddit pravila nisam mogao provjeriti na samom Redditu**, jer je reddit.com agentu blokiran. Tabela u § 8 je iz sažetaka trećih strana iz oktobra–decembra 2026. Prije svake objave otvori pravila subreddita. **Pazi na pravila o AI sadržaju** (§ 8.1).

---

## 1. K9 — Featuring Nomination

### 1.1 Gdje i kako

- Forma: <https://support.google.com/googleplay/contact/featuring_review?hl=en>. Polja su prepisana 2026-12-24; formu sam otvorio, ali ništa nisam poslao.
- Prijavi se Google nalogom developera prije popunjavanja (forma nudi prijavu).
- Formu ne možeš snimiti kao nacrt. Pripremi sve iz § 1.4 i § 1.6, pa je popuni u jednom dahu.

### 1.2 Minimalni uslovi iz forme i naše stanje

Forma nabroji uslove i pita *„Does your game meet all of the above minimum requirements?"* (Yes / No). Na **No** forma kaže da nismo kvalifikovani i ne nastavlja.

| Uslov (citat iz forme, skraćeno) | Naše stanje | Šta uraditi |
|---|---|---|
| Policy, Launch Checklist, Design i core Quality Guidelines | ✅ igra je prošla pregled; target SDK 36; kategorija Game od builda 21 | prije slanja pogledati Android vitals (ispod pragova 1,09 % pad / 0,47 % ANR) |
| *„Simultaneously launch your app across key mobile platforms"* | ❌ samo Android (iOS je Faza 4) | forma kasnije sama nudi odgovor **„No: Android-First"**, pa Google očigledno prima i takve igre. Vidi pitanje 1 u § 10 |
| *„Minimum Rating Requirements for Featuring is 3.8 or higher"* | `[FILL]` — Play Console → Ocjene | ne slati dok prosjek nije ≥ 3,8 |
| *„New Games - Should be launched within 120 days of your desired featuring date"* | ✅ izašla 2026-12-17 → željeni datum najkasnije **2027-04-16** | § 1.3 |
| Optimize device support | ✅ telefon (tablet ima trake sa strane) | u formi označiti samo **Phone** |
| *„Ensure mobile platform parity"* | — (jedna platforma) | — |
| *„Localize Play listing and app content across Play's key markets"* | ❌ samo engleski | djelimično rješenje: besplatni mašinski prevod **store listinga** (DE, FR, ES, PT-BR) uz rečenicu „The game is in English." Lokalizacija je danas OUT v1, pa treba tvoja odluka (pitanje 2 u § 10) |
| Preporučeno: soft launch; AAB na pregled 3 sedmice ranije | soft launch nije bio, igra je izašla globalno | u polju „Soft Launch Countries" pošteno napisati da ga nije bilo (§ 1.4) |

### 1.3 Rokovi

Forma: *„submitted a minimum of three weeks ahead (eight weeks for newly launched apps)"*, a AAB *„must be available in Play Console"*.

| Datum | Šta |
|---|---|
| 2027-01-16 (sub) | D30 za igrače s dana izlaska (prva kohorta) |
| **2027-01-18 (pon)** | **Preporučeni dan slanja.** D1 i D7 su tada pouzdani, a D30 postoji bar za prvu kohortu. Build 23 bi trebao biti u Play Consoleu |
| 2027-03-15 | najraniji datum isticanja ako pošalješ 2027-01-18 (+ 8 sedmica) |
| **2027-03-18 (čet)** | **preporučeni „Desired feature date"** (malo iznad 8 sedmica) |
| 2027-02-19 (pet) | **zadnji dan slanja** za datum 2027-04-16 |
| 2027-04-16 | 120. dan od izlaska, najkasniji mogući datum isticanja |

Ako želiš poslati ranije (npr. 2027-01-11), najraniji datum isticanja je 2027-03-08. U polje za D30 tada napiši *„D30 not available yet (first cohort reaches day 30 on Jan 16, 2027)"*.

### 1.4 Polja forme i šta upisati

Redoslijed je isti kao u formi. Polja sa \* su obavezna.

| Polje (tačan naziv) | Odgovor |
|---|---|
| App, Game, or Family? \* | **Game** |
| Does your game meet all of the above minimum requirements? \* | tvoja odluka (§ 1.2, pitanje 1 u § 10) |
| Please confirm that this is a new launch. \* | **Yes - New launch** (na „No - Title update" forma kaže da nismo kvalifikovani) |
| **Company Info** | |
| Company Name \* | `Alem Šahinović` (isto kao ime developera na Playu; firme nema) |
| Contact Name \* | `Alem Šahinović` |
| Contact email \* | `mergemeadow.support@gmail.com`, ili adresa koju svakodnevno čitaš. Google tu potvrđuje detalje |
| Other contacts (emails) | prazno |
| Google point of contact | prazno |
| Preferred Language | **English** |
| **Title Info** | |
| Game Name \* | `Merge Meadow: Cozy Flower Run` |
| Package ID \* | `com.mergemeadow.game` |
| Channel for review \* | **Production** ako je build 23 već u produkciji. Ako je samo na zatvorenom testu, **Alpha** (naš zatvoreni test se zove „Alpha"). Interni test nije ponuđen |
| Version Code \* | `23` (ako build 23 još nije uploadan: `22` + update opisan u tekstu) |
| **Featuring Request Info** | |
| Desired feature date \* | `03/18/2027` (format MM/DD/YYYY; pravilo u § 1.3) |
| Devices \* | samo **Phone** |
| Regions \* | **All regions listed below** (*„Your title will only show in markets you have targeted"*; igra je dostupna u 177 zemalja) |
| Languages your Game supports \* | samo **English** |
| **New Launch Details** | |
| Launch Date and time \* | `12/17/2026, CET (global production release on Google Play)` |
| Will you launch on all major platforms simultaneously? \* | **No: Android-First** |
| Why featuring is important for you at this time \* | tekst A ispod |
| Prioritized markets \* | tekst B ispod |
| Would you like to provide more info? \* | **Yes**. Tek tada se otvore polja ispod, a u njima su pitch deck i brojke |
| Pitch materials \* | link na pitch deck PDF na Google Driveu (*„Google Drive preferred"*). Preko „Add additional field" dodaj i YouTube video i press kit stranicu |
| **Soft Launch Metrics** | |
| Retention D1, D7, and D30 \* | tekst C ispod, s pravim brojevima |
| ARPDAU \* | tekst D ispod |
| Soft Launch Countries \* | tekst E ispod (*„Please list using 2-Letter Country Code"*) |
| **Launch Details** | |
| What is your marketing/user acquisition plan? \* | tekst F ispod (*„Please include marketing budget and plans."*) |
| What is your main monetization model? \* | **Ads** |
| Please tell us more why your launch could succeed. \* | tekst G ispod |

Dužine tekstova forma ne navodi. Tekstovi ispod imaju 500–960 znakova, a to je za ovakva polja uobičajeno. Ako forma odreže tekst, skrati listu.

**A — Why featuring is important for you at this time** (564 znaka)

```
Merge Meadow is made by one person and launched on Google Play on December 17, 2026 with no marketing budget, so Google Play is the main way new players can find it. In mid-January we ship our biggest update so far: Ember Fen, an eighth meadow with six new flower families, a seasonal trophy for a fully grown meadow, Daily Goals, and a gentle daily gift streak. Featuring in March would bring new players in when the game has more content than ever, and help a fair, ad-light game with no energy, no timers and no purchases reach the cozy players it was made for.
```

**B — Of the targeted markets, are there any being prioritized…** (504 znaka)

```
Our marketing is organic and in English: Reddit, short gameplay clips and the Godot community. It mainly reaches the US, the UK, Canada, Australia, New Zealand and Ireland, plus English-friendly European markets (Sweden, Denmark, Norway, Finland, the Netherlands, Germany, Austria, Switzerland). We focus there because the game is English-only for now and industry benchmarks show the strongest casual-game retention in these regions. We run no paid campaigns yet, and the game stays available worldwide.
```

**C — Retention D1, D7, and D30**

```
Launch cohort (Dec 17, 2026 – [FILL end date]), all countries: D1 [FILL]%, D7 [FILL]%, D30 [FILL]% (D30 = first cohort only).
Tier-1 countries (US, GB, CA, AU): D1 [FILL]%, D7 [FILL]%.
Source: in-game return-day events in Aptabase (privacy-friendly analytics, no user IDs); [FILL] installs in the period.
```

Brojke ne procjenjuj. Uzmi ih iz Aptabasea (`return_d1`, `return_d7`, `return_d30` podijeljeno s brojem instalacija u istom periodu, kao u [[procjena-igraca]] § 9). Ako je tier-1 uzorak premali (< ~50 instalacija), izbaci drugi red.

**D — ARPDAU**

```
USD [FILL] (AdMob estimated earnings ÷ daily active users, [FILL period]). Ads only: rewarded ads (optional) and a capped interstitial; no in-app purchases.
```

**E — Soft Launch Countries**

```
No separate soft launch: global release on Dec 17, 2026 in 177 countries. Top countries by installs so far: [FILL e.g. US, IN, BA, GB, DE].
```

**F — Marketing/user acquisition plan** (824 znaka)

```
Budget: EUR 0–100 for the first six months; growth is organic.
- Store: new screenshots and a 25-second gameplay video with the January update; store listing experiments once traffic allows.
- Community: launch and update posts on Reddit (r/AndroidGaming, r/godot, r/playmygame, r/CozyGamers), following each community's self-promotion rules.
- Short video: 3–5 gameplay clips a week on YouTube Shorts, TikTok and Instagram Reels (merges, crystal blooms, a meadow before and after).
- Press: a press kit page, pitches to mobile game sites (e.g. Pocket Gamer) and a submission to the Godot showcase.
- Live game: an update every 1–3 weeks, and a Play promotional content card for each major update.
- Paid test: one Google Ads app campaign of EUR 50–100, only after organic D1 reaches 25% and D7 reaches 5% in tier-1 markets.
```

Piši samo ono što ćeš stvarno raditi. Ako nećeš snimati klipove, izbaci taj red.

**G — Please tell us more why your launch could succeed** (959 znakova)

```
1. A real gap on Google Play: in our December 2026 research we found no other game that combines a lane runner, merging and a growing flower garden. Short runs of one to two minutes feed a calm merge board, and every crystal flower blooms in the player's own meadow.
2. Fair by design: no energy, no timers and no real-money purchases. Every meadow, look and booster is earned with coins from play. Rewarded ads are optional (double loot or a second chance), and the occasional break ad never appears during a run or in the first session.
3. A clear character and look: Pip the bunny and eight meadows, each with its own colors, flowers and music, in a soft pastel style that reads well on a small screen.
4. Depth for a casual game: 25 levels in every meadow, an Endless mode in each one, a Bloom Album to fill, boosters and looks for Pip.
5. A fast, listening developer: updates every 1–3 weeks since launch, shaped by reviews, play data and Android vitals.
```

Provjereno u kodu i dokumentima 2026-12-24: leveli traju 60–120 s (`levels.json`); 25 levela po sezoni; Endless se otključava poslije levela 15; nema IAP-a (`IAP_ENABLED := false`); interstitial je samo na Retry, najviše 1 na 3 ponavljanja, najmanje 3 min razmaka i nikad u prvoj sesiji; plaćene sezone koštaju 10 000 coina (`PREMIUM_SEASON_COINS`). **„Eight meadows" piši tek kad je Ember Fen uživo**, inače „seven meadows".

### 1.5 Šta je novo u Major updateu (build 22 + 23)

| Novo | Build | Stanje 2026-12-24 | Rečenica za igrače (EN) |
|---|---|---|---|
| Boost **Auto Merge** | 22 (1.0.3) | ✅ u AAB-u koji čeka upload | New Auto Merge boost: matching Arena seeds merge on their own. |
| Novi ekran runa (Pip skače po kamenovima, cvijet raste) | 22 | ✅ | A new run screen: Pip hops along stones while a flower grows. |
| Svaka sezona čuva svoje sjeme i cvijeće | 22 | ✅ | Each meadow keeps its own seeds and flowers. |
| Tap na kristalni cvijet u Journalu daje coine | 22 | ✅ | Tap crystal flowers in the Journal for bonus coins. |
| Tap to move, mirniji swipe, zvuk u pauzi | 22 | ✅ | Tap to move option, a calmer swipe and sound controls in the pause menu. |
| Ažuriranje s Playa u igri | 22 | ✅ | — (tehnika, ne reklamirati) |
| **Ember Fen**, 8. sezona (25 levela, 6 vrsta cvijeća: Marsh Rush, Peat Violet, Cinder Buttercup, Flame Iris, Smoke Lotus, Fenfire Crown) | 23 | u izradi (sesija „ember-fen") | Ember Fen: an eighth meadow with 25 levels and six new flowers. |
| **Sezonski trofej** kad svih 13 mjesta na polju izraste | 23 | u izradi (ista sesija) `[potvrditi ime i nagradu]` | A seasonal trophy when every spot in a meadow blooms. |
| **Daily Goals** (3 dnevna cilja + bonus) | 23 | u izradi (sesija „daily-goals") | Daily Goals: three small goals a day for bonus rewards. |
| **Niz dana** (poklon raste 7 dana, propušten dan ne kažnjava) | 23 | u izradi (sesija „daily-streak") `[potvrditi šta se desi kad se dan propusti]` | A daily gift that grows for 7 days. A missed day costs you nothing. |
| Prozor za ocjenu u igri | 23 | u izradi (sesija „in-app-review") | — (ne reklamirati; Google zabranjuje nagradu ili mamac za ocjenu) |
| Analitika v2, sitne dorade | 23 | u izradi | „Many small fixes and polish." |

**Release notes za build 23 — nacrt** (299 / 500 znakova; prije uploada provjeriti s onim što je stvarno ušlo):

```
What's new in 1.1:
• Ember Fen: an eighth meadow with 25 levels and six new flowers.
• A seasonal trophy when every spot in a meadow blooms.
• Daily Goals: three small goals a day for bonus rewards.
• A daily gift that grows for 7 days. A missed day costs you nothing.
• Many small fixes and polish.
```

Broj verzije (1.1 ili 1.0.4) odluči kad se build 23 zaključa. Ako neka stavka ne uđe, izbriši njen red.

### 1.6 Šta pripremiti prije slanja (vlasnik)

- [ ] Prosječna ocjena ≥ 3,8 (Play Console → Ocjene); zapisati broj ocjena.
- [ ] D1 / D7 / D30 iz Aptabasea i ARPDAU iz AdMoba za isti period (§ 1.4 C, D).
- [ ] Top 5 zemalja po instalacijama (Play Console → Statistika).
- [ ] Android vitals ispod pragova (pad 1,09 %, ANR 0,47 %).
- [ ] Pitch deck kao PDF na Google Driveu, dijeljenje „Anyone with the link → Viewer" (§ 3). Link otvori u privatnom prozoru da provjeriš da radi.
- [ ] YouTube video (§ 5) i press kit stranica (§ 4), ako su gotovi. Nisu obavezni, ali pomažu.
- [ ] Build 23 uploadan (bar na zatvoreni test „Alpha") i poznat mu je version code.
- [ ] Poslije slanja zapiši datum i željeni datum u ovaj fajl (§ 9). Google ne obećava odgovor.

---

## 2. Indie Games Corner

### 2.1 Forma i odgovori

Forma: <https://support.google.com/googleplay/contact/indie_corners?hl=en> (pročitano 2026-12-24, ništa poslano).

Uslovi iz forme: *„Indie game developer: team size 1-15 people"* i *„Quality: user average rating should be 3.8 or higher"*. Uslova o regiji nema.

| Polje (tačan naziv) | Odgovor |
|---|---|
| Does your game meet all of the above minimum requirements? \* | **Yes** (tek kad je ocjena ≥ 3,8) |
| Developer (company) name \* | `Alem Šahinović` |
| Team size \* | `1` |
| Contact e-mail \* | `mergemeadow.support@gmail.com` (ili adresa koju čitaš svaki dan) |
| Contact name \* | `Alem Šahinović` |
| Game name \* | `Merge Meadow: Cozy Flower Run` |
| Package ID \* | `com.mergemeadow.game` |
| Current development stage \* | **Released** |
| What is your business model? \* | **Free to Play, Ads-Supported** |
| Planned (full) launch date \* | `12/17/2026` (*„If already released, please select the actual launch date"*) |
| Which of the following devices is your game optimized for? \* | **Phone** |
| If you have other significant update coming up, please tell us more | tekst ispod |

**Other significant update** (436 znakova; prilagodi onome što stvarno uđe u build 23):

```
Our first big content update arrives in mid-January 2027: Ember Fen, an eighth meadow with 25 new levels and six new flower families, a seasonal trophy for a fully grown meadow, Daily Goals, and a gentle 7-day gift streak that never punishes a missed day. Version 1.0.3 (December 2026) already added the Auto Merge boost, a new run screen and in-app updates. We ship updates every 1–3 weeks, guided by player reviews and Android vitals.
```

### 2.2 Koraci i rokovi

| Kad | Ko | Šta |
|---|---|---|
| odmah – 2027-01-04 | 👤 | Build 22 na interni test, pa u produkciju ([[upload-build-22]]). Testerima i poznanicima pošalji link s UTM-om ([[aso-google-play]] § 2.2) i zamoli ih za **iskrenu** ocjenu. **Bez nagrade**, bez „daj 5 zvjezdica", ne ocjenjuj sam ni s porodičnih naloga: Google takve ocjene briše, a nalog rizikuje |
| svaki dan | 👤 | Odgovori na recenzije u roku 1–2 dana (šabloni u [[aso-google-play]] § 2.1). Rano odgovaranje najviše pomaže ocjeni |
| čim je prosjek ≥ 3,8 | 👤 | **Pošalji formu** (§ 2.1). Cilj: **2027-01-05 → 2027-01-15** |
| ako ocjena do 2027-01-15 nije ≥ 3,8 | 👤 + 🤖 | Pročitaj zašto (recenzije, vitals, zid na L15–20), popravi u buildu 23 i pošalji čim pređe 3,8 |
| 2027-02-17 | — | 2 mjeseca od izdanja: kraj prozora iz forme (*„1-2 months after the release date"*) |
| 2027-02-25 | — | krajnji rok iz internog plana (10 sedmica). Poslije ~17. 2. šansa je mala (**nije provjereno**: Google to ne piše eksplicitno) |
| poslije slanja | 👤 | Upiši datum u § 9. Prati Play Console → Statistika (nagli skok instalacija iz „Explore" znači isticanje) |

Indie Corner i Featuring Nomination su **dvije odvojene forme**. Pošalji obje, jer jedna ne isključuje drugu.

---

## 3. Pitch deck — slajd po slajd

**Format:** 16:9, 12 slajdova, engleski, izvoz u **PDF** na Google Drive („Anyone with the link → Viewer"). Malo teksta, velike slike iz igre. Ton: iskren, bez „#1" i „best". Boje i font iz CD paketa (`marketing/store/design/CD-README.md`).

| # | Naslov | Tekst na slajdu | Slika |
|---|---|---|---|
| 1 | **Merge Meadow: Cozy Flower Run** | Run. Merge. Bloom. · A cozy bunny runner with a merge garden · Android · Released Dec 17, 2026 · by Alem Šahinović | `marketing/store/feature-graphic.png` preko cijelog slajda, ikona `app-icon-512.png` u uglu |
| 2 | **One-line pitch** | Pip the bunny runs for seeds, you merge them into crystal flowers, and your meadow blooms. No energy, no timers, nothing to buy. | 3 kadra jedan do drugog: run, Arena, polje (novi screenshotovi 1–3 iz § 6) |
| 3 | **The loop** | 1. Run (1–2 min): swipe across three lanes, grab seeds and coins. 2. Merge: two seeds make a flower, two flowers a crystal bloom. 3. Bloom: every crystal flower grows in your meadow and opens the next season. | dijagram s tri strelice; sirovi kadrovi `s01_run_country_bloom`, `s12_arena_merge_drag`, `s09_field_country_bloom` iz `docs/04-experience/design-drafts/store-assets-ref/` (novi snimci iz builda 23) |
| 4 | **Why it's different** | No game on Google Play combines a lane runner, merging and a flower garden (our research, Dec 2026). Merge games usually sell energy and timers; we have neither. | screenshot „No energy. No timers." (§ 6, #4) |
| 5 | **Content** | 8 meadows · 25 levels in each · Endless mode in every meadow · Bloom Album · looks for Pip · meadow boosts like Auto Merge | mreža 8 sezona (Home / Shop Seasons) ili kolaž runova u 4 sezone |
| 6 | **The January update** | Ember Fen, the eighth meadow · seasonal trophy · Daily Goals · daily gift streak · Auto Merge (1.0.3) · new run screen | Ember Fen ključna slika (ista kao za karticu, § 7.3) + screenshot Ember Fen runa |
| 7 | **Fair free-to-play** | Ads only, no in-app purchases. Two optional rewarded ads (double loot, second chance). Break ad: at most 1 per 3 retries, at least 3 min apart, never in a run or in the first session. | ekran plijena s Double Loot dugmetom (`s06_loot_country_bloom`, nov snimak) |
| 8 | **Early numbers** | Rating [FILL] ([FILL] ratings) · Installs [FILL] · D1 [FILL]% · D7 [FILL]% · D30 [FILL]% · ARPDAU $[FILL] · Crash rate [FILL]% · ANR [FILL]% | četiri velika broja; bez grafikona ako je uzorak mali |
| 9 | **Quality** | Built in Godot 4.7 · target SDK 36 · ~70 MB download · Reduce motion and tap-to-move options · release gate: every build is tested on a clean save and from the exported package | screenshot Settings ekrana (Gameplay) |
| 10 | **Roadmap (next 3 months)** | Golden bush in runs · Pip's seasonal interactions · new sound and music · opt-in daily reminder (max 1/day) · German store listing | vremenska linija jan–apr; sve označeno „planned" |
| 11 | **Marketing plan** | Organic, EUR 0–100: Reddit, 3–5 short clips a week, press kit, Godot showcase, promotional content card per major update | ikone kanala (bez tuđih logotipa ako nisu dozvoljeni: samo tekst) |
| 12 | **Thank you** | Alem Šahinović — solo developer, Bosnia and Herzegovina · mergemeadow.support@gmail.com · Play: play.google.com/store/apps/details?id=com.mergemeadow.game · Press kit: [link] · Video: [link] | hero Pip (`marketing/store/design/source/hero_pip/hero_pip_crystal_peony.png`) |

Pravila za deck:
- Slajd 8 ne smije imati procjene. Ako broj nemaš, izbriši ga.
- Slajd 10: samo stvari iz [[plan-build-22]] § Februar koje igrač vidi. Ništa što nije planirano.
- „8 meadows" i slajd 6 tek kad je build 23 sigurno u produkciji do željenog datuma. Inače „7 meadows" i „coming in [mjesec]".

**Ko pravi:** agent može napraviti PDF iz ove tabele (pptx skill ili HTML → PDF) kad budu nove slike iz § 6. Brojke ti upišeš.

---

## 4. Press kit stranica

**Stranica je napravljena 2026-12-25 u `marketing/press/`** (`index.html` + `style.css`, slike, lokalni font). Nema skripti ni trackera, a kontakt i ostala otvorena mjesta su `[FILL]`. **Nije objavljena.** Šta popuniti i kako je objaviti: `marketing/press/README.md`.

**Gdje bi bila objavljena:** isti GitHub Pages sajt kao politika privatnosti. Workflow `privacy-pages.yml` objavljuje samo folder `privacy/`, pa se `marketing/press/` kopira u `privacy/press/` → **`https://alemsahinovicfax-stack.github.io/merge-meadow/press/`**. Objavljuje se pushom na `master`, i to je tvoja odluka (pitanje 6 u § 10).

**Struktura** (po uzoru na uobičajeni „presskit()" format: novinari traže iste stvari na istim mjestima):

1. Zaglavlje: ikona, naslov, jedna rečenica, dugme za Google Play
2. Factsheet
3. Description
4. History
5. Features
6. Video
7. Images (screenshotovi, feature graphic, ključna slika Ember Fen) + „Download all (.zip)"
8. Logo & icon
9. What's new (zadnja verzija)
10. About the developer
11. Credits
12. Contact

**Tekst (EN):**

```
MERGE MEADOW: COZY FLOWER RUN
Run. Merge. Bloom. A cozy bunny runner with a merge garden.

FACTSHEET
Developer: Alem Šahinović (solo developer)
Based in: Bosnia and Herzegovina
Release date: December 17, 2026 (Google Play, worldwide)
Platform: Android
Price: Free. Ads only, no in-app purchases
Languages: English
Engine: Godot 4
Google Play: https://play.google.com/store/apps/details?id=com.mergemeadow.game
Press contact: mergemeadow.support@gmail.com

DESCRIPTION
Merge Meadow is a cozy mobile game about Pip, a bunny who brings color back to the meadows. Short lane runs bring you seeds; on the merge board, two seeds make a flower and two flowers make a glowing crystal flower; and every crystal flower blooms in your own meadow. There is no energy and there are no timers: play as long as you like, and earn every meadow, look and booster with coins from play.

HISTORY
Merge Meadow started as a small idea: what if a runner fed a merge garden instead of a score? One developer built it in Godot, tested it with friends on real phones over several rounds, and released it worldwide in December 2026. The January 2027 update adds the eighth meadow, Ember Fen, and Daily Goals.

FEATURES
- Short, relaxing runs of one to two minutes across three lanes
- A calm merge board: seeds become flowers, flowers become crystal blooms
- A home meadow that grows with every crystal flower you make
- 8 meadows, each with its own flowers, colors and music
- 25 levels in every meadow, plus an Endless mode to beat your best
- A Bloom Album to fill, boosters like Auto Merge, and looks for Pip
- Fair by design: no energy, no timers, no purchases; ads are optional or capped

WHAT'S NEW (version [FILL])
[paste the release notes from section 1.5]

ABOUT THE DEVELOPER
Alem Šahinović is an independent developer from Bosnia and Herzegovina. Merge Meadow is Alem's first game.

CREDITS
Game design, development and testing: Alem Šahinović
[AI disclosure line, if you decide to include one: see section 8.1]

CONTACT
Press and support: mergemeadow.support@gmail.com
```

Napomene:
- „Pip, a bunny who brings color back to the meadows" je ideja A2 iz backloga, a igra je danas ne govori. Ako ti ne odgovara, izbaci pola rečenice.
- „Merge Meadow is Alem's first game": provjeri da je tačno.
- HTML verzija (`marketing/press/`) je ovaj tekst uz par razlika. Pipa ne opisuje kao zeca koji „vraća boju livadama", nego kao „a mint-green bunny". Piše „Seven meadows … and an eighth, Ember Fen, in the next update", dok Ember Fen nije uživo. Kontakt je `[FILL]`.
- Za AI rečenicu vidi § 8.1 i pitanje 3 u § 10.
- Nema citata iz recenzija ni nagrada. Dodaj ih tek kad postoje.

---

## 5. K2 — video za store (15–30 s)

### 5.1 Šta Google traži (provjereno 2026-12-24)

- Jedan **YouTube URL** u polju *Preview video* (Main store listing → Graphics). Bez playliste i bez timecodea.
- Video mora biti **javni ili nenavedeni (unlisted)**, bez reklama (monetizacija isključena), bez dobnog ograničenja i s dozvoljenim ugrađivanjem.
- Pušta se sam **do 30 s, bez zvuka**. Prava igra treba da se vidi **u prvih 10 s**, a bar **80 %** videa da je igranje.
- Portret je dozvoljen (*„both orientations are supported"*), ali **bez crnih traka** sa strane.
- Bez prstiju na ekranu i bez riječi „Best", „#1", „Top", „New", „Sale". Bez poziva tipa „Download now" / „Play now".
- Kad video postoji, feature graphic postaje njegova naslovna slika s ▶ u sredini. Pipovo lice je desno od sredine, pa vjerovatno nije pokriveno.
- *„Your game requires a preview video to be shown in certain parts of Google Play."*

### 5.2 Scenarij (portret 1080×1920, 27 s)

| # | Vrijeme | Kadar (iz igre) | Tekst preko slike (EN) |
|---|---|---|---|
| 1 | 0:00–0:04 | Run, Country Bloom, level 8: Pip prelazi staze lijevo-desno, pokupi 3 sjemenke i niz coina, grm se rasprsne u plijen | **Run for seeds** |
| 2 | 0:04–0:06 | Run: Pip tijesno izbjegne balvan; na traci lijevo skoči na sljedeći kamen, cvijet na vrhu pupi | — |
| 3 | 0:06–0:07,5 | Kraj levela: Pip skoči do cvijeta, cvijet procvjeta, latice se rasprše | — |
| 4 | 0:07,5–0:12 | Arena: sjemenke se sipaju, dvije djeteline se spoje u cvijet, dva cvijeta u kristalni cvijet, combo | **Merge two of a kind** |
| 5 | 0:12–0:14 | Arena: Auto Merge — par s mint prstenom sam doleti i spoji se | — |
| 6 | 0:14–0:18 | Home polje: kristalni cvijet nikne, tap berba, coini lete u novčanik; kamera vidi puno polje | **Watch your meadow bloom** |
| 7 | 0:18–0:22 | Montaža po 1 s: run u Frost Orchard, Lantern Meadow, Starfall Glade, pa 1,5 s **Ember Fen** | **8 meadows to explore** (do Ember Fena: „7") |
| 8 | 0:22–0:25 | Endless: trenutak „New best!" (to je UI igre, ne naš tekst) | **Beat your best** |
| 9 | 0:25–0:27 | Završni kadar: hero Pip + logo Merge Meadow + „No energy. No timers." | — |

- Igranje čini ~93 % videa, a završni kadar je 2 s.
- Zvuk: muzika i efekti iz igre. Generisani su u projektu, pa nema tuđih autorskih prava i Content ID ne bi trebao smetati.
- Tekst preko slike: font i pilula iz CD paketa. Natpis neka stoji najmanje 1,5 s, u gornjoj trećini, da ne pokrije Pipa.
- **Reduce motion mora biti isključen** dok se snima (kod tebe je uključen).
- Varijanta 15 s za Shorts / TikTok: kadrovi 1, 4, 6, 7 i 9.

**Pejzažna verzija za Major update karticu** (po želji, § 7): 1920×1080, 15–20 s, **samo Ember Fen** (run, novo cvijeće, polje u cvatu). Google za karticu traži pejzaž i *„specific to the promotional content"*, pa ne smije biti isti video kao na listingu. Portret kadar stavi u sredinu, a strane popuni Ember Fen pozadinom iz igre (ne crnim trakama).

### 5.3 Kako snimiti

**A — preporuka: Godot Movie Maker, uradi agent.** Čist, savršeno ravan video bez notifikacija. Laptop nije prespor, jer Movie Maker ne snima u realnom vremenu: *„The output video will always have perfect frame pacing"*. Zvuk se snima u fajl, a tokom snimanja se ne čuje (*„you won't be able to hear it while the video is recording"*).
1. Agent napravi dev skriptu `game/scripts/dev/store_video.gd` po uzoru na `store_capture.gd`:
   - bogat save samo u kopiji APPDATA;
   - Pip neranjiv;
   - unaprijed zadani swipeovi i potezi u Areni;
   - po jedan kadar iz § 5.2 u svakom pokretanju.

   Dev skripte ne idu u AAB (10f).
2. Rezolucija: projekat ima `stretch/mode="canvas_items"` i prozor 540×960, a kod tog moda veličina prozora određuje veličinu videa. Za snimanje se zato privremeno uključi *viewport* stretch (fajl `game/override.cfg`, obriše se odmah poslije): tada vrijedi viewport 1080×1920, i to na ekranu laptopa nižem od 1920 px.
3. Pokretanje po kadru: prozor van ekrana, `--audio-driver Dummy`, console exe, iz kopije APPDATA, najviše 2 Godot procesa.
4. Montaža preko **ffmpeg** (već instaliran preko wingeta): rezanje, spajanje, PNG pločice s tekstom, izvoz MP4 H.264 1080×1920, 30 fps, CRF ~18.
5. Ti pregledaš MP4 i uploadaš ga na YouTube (§ 5.4).

**Tačne komande, kadrovi, prekidač za rezoluciju i ffmpeg rez:** [[06-production/build-23/k2-video-movie-maker|k2-video-movie-maker]] (2026-12-25). Probni snimak nije napravljen, jer je radilo 5 Godot procesa. Prvi korak sesije koja snima je proba rezolucije od 2 s.

**B — brže, ali manje čisto: snimanje ekrana na telefonu (vlasnik).**
- Android → brzi meni → *Screen recorder*. Prije toga uključi Do Not Disturb, a Reduce motion isključi.
- Telefon je izduženiji od 9:16, pa se snimak reže na 1080×1920 i dio slike se izgubi; vidi se i statusna traka.
- Montaža: Clipchamp (Windows) ili agent ffmpegom iz tvog snimka.

### 5.4 YouTube i Play Console

- **Naslov:** `Merge Meadow: Cozy Flower Run — gameplay trailer (Android)`
- **Opis:** `Run with Pip the bunny, merge seeds into crystal flowers and watch your meadow bloom. No energy, no timers. Google Play: https://play.google.com/store/apps/details?id=com.mergemeadow.game`
- **Postavke:**
  - *Unlisted* ili *Public*;
  - monetizacija isključena;
  - publika *„No, it's not made for kids"* (igra cilja 13+, [[play-console-sutra]]);
  - *Allow embedding* uključeno;
  - bez dobnog ograničenja.
- **Play Console:** Rast → Prisutnost u trgovini → Glavni store listing → Grafika → *Preview video* → zalijepi URL bez `&t=`.

---

## 6. K3 — novi screenshotovi

### 6.1 Šta Google traži (provjereno 2026-12-24)

- Telefon: **2–8** screenshotova, PNG ili JPEG bez alfe, ≤ 8 MB. Za velike formate preporuka **bar 3 portreta 1080×1920**, i to iz prave igre.
- Natpis zauzima **najviše 20 %** slike.
- Zabranjeno: „Best", „#1", „Top", **„New"**, „Sale", poziv na akciju, okvir telefona i natpisi koji brzo zastare.
- **Alt tekst** do 140 znakova za svaku sliku (za čitače ekrana; Google ga preporučuje).
- Prva 3 screenshota nose UI igre što više.

### 6.2 Lista kadrova (zamjenjuje svih 8 iz oktobra)

Svi kadrovi iz builda 23:
- bez ★ i bez starog Home ekrana;
- novi ekran runa (P13);
- Reduce motion isključen.

Okvir, font i pilule su isti kao u CD v3. Natpis = naslov + jedan red podnaslova.

| # | Fajl | Kadar | Naslov | Podnaslov | Alt tekst (EN, ≤ 140) |
|---|---|---|---|---|---|
| 1 | `01_run.png` | Run, Country Bloom, usred akcije: Pip između staza, sjemenke i coini, traka s Pipom na kamenu lijevo, cvijet raste gore | Run. Merge. Bloom. | A cozy bunny runner with a merge garden | Pip the bunny runs across three lanes in a sunny meadow, collecting seeds and coins. |
| 2 | `02_merge.png` | Arena puna: jedna sjemenka u potezu ka paru, combo; drugi par s mint prstenom Auto Mergea | Merge two of a kind | Seeds become flowers, flowers become crystal blooms | Seeds on a merge board: one seed moves onto its twin while another pair merges by itself. |
| 3 | `03_bloom.png` | Home polje, svih 13 mjesta u cvatu, coini od berbe u letu | Watch your meadow bloom | Every crystal flower grows in your garden | A meadow full of glowing crystal flowers, with coins flying up from a fresh harvest. |
| 4 | `04_no_energy.png` | Pip na Homeu uz Play dugme i dnevni sanduk (ili kolaž run + polje kao CD 08) | No energy. No timers. | Play as long as you like — nothing to buy | Pip stands next to the Play button and a wooden daily chest on the home screen. |
| 5 | `05_meadows.png` | Kolaž 4 runa: Frost Orchard, Lantern Meadow, Starfall Glade, **Ember Fen** (najveći) | 8 meadows to explore | From sunny fields to a firelit fen | Four meadows side by side: frosty orchard, lantern-lit grass, starry glade and a glowing marsh. |
| 6 | `06_levels.png` | Level Path s 25 kamenova, Pip na kamenu, sanduci uz put (zamjenjuje zastarjeli „140 levels") | 25 levels in every meadow | Chests and rewards along the way | A winding path of 25 stones with Pip on one of them and reward chests along the way. |
| 7 | `07_endless.png` | Endless, trenutak rekorda (Amber Canopy) | Beat your best | An Endless run in every meadow | Pip runs an endless track while the counter shows a new personal record. |
| 8 | `08_album.png` | Journal: kristalni cvjetovi svjetlucaju uz „Tap!" | Fill your Bloom Album | Find every flower in every meadow | The Bloom Album with rows of discovered flowers, one crystal flower sparkling. |

**Pravila:**
- Kadar 5 i „8 meadows" tek kad je Ember Fen uživo. Do tada naslov „7 meadows to explore", bez Ember Fena.
- Kadar 4: ako Daily Goals budu uživo, može biti ekran Daily Goals s naslovom *„Three small goals a day"* i podnaslovom *„And no pressure if you skip one"*. To je dobar kandidat za A/B test protiv „No energy" ([[aso-google-play]] D5).
- Ne pisati broj sveukupnih levela („200 levels"). „25 levels in every meadow" ne zastari kad dođe nova sezona.

### 6.3 Kako napraviti

1. **🤖 agent:** dopuni `game/scripts/dev/store_capture.gd`:
   - novi run ekran;
   - Ember Fen run i polje;
   - Auto Merge prsten;
   - Journal „Tap!";
   - Level Path 25;
   - Home s dnevnim sanducima;
   - po želji Daily Goals.

   Sirovi kadrovi idu u `docs/04-experience/design-drafts/store-assets-ref/`. Godot radi jednom, prozor van ekrana, save samo u kopiji.
2. **Kompozicija:**
   - isti okviri kao CD v3 (`marketing/store/design/source/Store Assets v3.dc.html`) — agent zamijeni slike i natpise pa izveze PNG;
   - ili novi krug s Claude Designom: brief = ova tabela + [[04-experience/design-drafts/store-assets-cd-brief|store-assets-cd-brief]].
3. **👤 vlasnik:**
   - zamijeni svih 8 u Play Consoleu, redom po broju;
   - upiši alt tekst za svaku sliku;
   - stari 05 („140 levels") više ne koristi.

---

## 7. Play kartica „Major update" (promotivni sadržaj)

### 7.1 Šta smijemo (provjereno 2026-12-24)

| | Za nas |
|---|---|
| Pristup promotivnom sadržaju | ✅ *„available for all games"* |
| Zahtjev za isticanje (featuring request), deep link, publika po izboru | ❌ samo za naslove iznad pragova Premium growth tools (npr. ≥ 1,6 M MAU, ≥ $40 000 mjesečno) |
| Gdje se kartica vidi | uvijek na našoj Play stranici. Ako prođe smjernice kvaliteta, *„eligible to be shown across various Google Play surfaces"*: Games tab, pretraga, tab Events (US, UK, CA, AU, DE, FR i druge) |
| Trajanje | Major update: **fiksno 28 dana** |
| Slanje | najranije **60 dana** prije početka; pregled traje do 4 dana → poslati **≥ 4 dana** prije. Poslije slanja se **ne može mijenjati** |
| Sadržaj u igri | mora biti uživo u igri **od prvog dana kartice** i lako se naći odmah po otvaranju |
| Jezik | kartica se prikazuje samo uređajima s jezikom za koji postoji tekst. Samo engleski = samo uređaji na engleskom. Loš prevod pada na provjeri kvaliteta, pa ostajemo na engleskom |

### 7.2 Polja i tekst

Play Console → Rast → Prisutnost u trgovini → **Promotional content** → *Create event*.

| Polje | Vrijednost |
|---|---|
| Event name (interno) | `1.1 Ember Fen update` |
| Event type | **Major update** → podtip **New content** |
| Countries/regions | sve zemlje u kojima je igra dostupna |
| Start date and time | dan i sat kad je build 23 uživo za 100 % igrača (vidi korak 3 u § 7.4) |
| End | automatski 28 dana |
| Preview event | **Off**, osim ako je datum potpuno siguran (upravljano objavljivanje). Tada **7 dana** (igrači mogu tražiti obavijest) |
| Audience | **Everyone** |
| Featuring request | nije dostupno (§ 7.1) |
| Tagline (≤ 80) | jedan od tri ispod |
| Description (≤ 500, bez bullet tačaka, ≥ 100 preporuka) | puni ili kraći tekst ispod |
| Primary image | 1920×1080, 16:9 (§ 7.3) |
| Square image | obavezna; tačne dimenzije nisam našao u pomoći. Play Console ih pokaže pri uploadu (vjerovatno 1080×1080, **provjeriti**) |
| Video | po želji: pejzažna Ember Fen verzija (§ 5.2), javna ili unlisted, bez reklama |

**Tagline** (bira se jedan):

```
Ember Fen: an eighth meadow of firelit blooms
```
(45 znakova; preporuka)

```
Ember Fen opens: six new flowers glowing by firelight
```
(53)

```
Ember Fen: a new meadow, Daily Goals and a daily gift
```
(53; samo ako Daily Goals i niz dana sigurno uđu u build 23)

**Description — puni** (448 / 500; ako trofej i Daily Goals uđu u build 23):

```
Ember Fen is a marsh at dusk, where embers drift over dark pools and tall cattails. Run its 25 levels with Pip, discover six new flower families from Marsh Rush to Fenfire Crown, and merge them into glowing crystal blooms for your meadow. Grow all 13 spots of a meadow to earn its seasonal trophy, and check in for three Daily Goals each day. Update the game, then unlock Ember Fen in the Shop for 10,000 coins earned in play — no purchases needed.
```

**Description — kraći** (362 / 500; samo Ember Fen):

```
Ember Fen is a marsh at dusk, where embers drift over dark pools and tall cattails. Run its 25 levels with Pip, discover six new flower families from Marsh Rush to Fenfire Crown, and merge them into glowing crystal blooms that light up your meadow at home. Update the game, then unlock Ember Fen in the Shop for 10,000 coins earned in play — no purchases needed.
```

Prije slanja provjeri u buildu 23:
- cijenu: danas 10 000 coina za sve plaćene sezone (`PREMIUM_SEASON_COINS`), ali cijena za Ember Fen je otvorena stavka E1;
- da se Ember Fen kupuje u **Shopu** (tab Seasons);
- ime trofeja i broj Daily Goals.

Google traži da opis kaže kako se do sadržaja dolazi i šta je uslov. Zato su cijena i mjesto kupovine u tekstu.

### 7.3 Slika za karticu — brief (za Claude Design ili agenta)

- **Scena:** Pip stoji na stazi od treseta u Ember Fenu u sumrak, pored velikog kristalnog **Fenfire Crown** cvijeta koji svijetli. Žeravica se diže, tamne lokve odsijavaju narandžasto, rogoz je uz rubove. Paleta iz `seasons_kit.json` (`ember_fen.palette`).
- **Jedan fokus** (Pip + cvijet), u sigurnoj zoni: gore 15 %, strane 10 %, dolje 20 % prazno od bitnih elemenata.
- **Bez ikakvog teksta**: bez logotipa, naslova i UI-ja. Bez zaobljenih uglova i okvira.
- Ne smije ličiti na feature graphic ni na običan screenshot. Ne smije dominirati čisto bijela ni tamno siva, pa narandžasti i magenta sjaj nosi sliku.
- **1920×1080 PNG/JPG, ≤ 1 MB.** Kvadratna verzija ima istu scenu, Pip i cvijet u sredini.
- Ista slika ide na slajd 6 pitch decka i u press kit.

### 7.4 Koraci i rokovi

1. 🤖 slika (§ 7.3) i, po želji, pejzažni video (§ 5.2).
2. 👤 Build 23 na pregled uz **upravljano objavljivanje** (Managed publishing) uključeno. Kad Google odobri, ti biraš trenutak objave, pa kartica i update krenu istog dana.
3. 👤 Kad je build odobren, izaberi datum objave (D). Karticu pošalji **najmanje 4 dana prije D**, sa startom D. Tek na dan D objavi build (*Publish changes*).
4. Kartica traje 28 dana. Poslije nje sljedeća kartica tek uz sljedeću pravu novost (nova sezona, veći sistem). Google traži da sadržaj bude *„new, noteworthy"*, ne rutinski.

Ako ne želiš upravljano objavljivanje: pošalji karticu sa startom **5–7 dana poslije slanja builda na pregled** i nadaj se da je update tada uživo. To je rizično, jer sadržaj mora biti u igri od prvog dana kartice.

---

## 8. Reddit objave

### 8.1 Prvo: AI i pravila

**⚠️ Pravila nisu provjerena na samom Redditu** (reddit.com je agentu blokiran). Izvori su sažeci trećih strana: subriff.com (2026-10-12), oneup.today (2026-12-12), okara.ai (2026-10-06), replyhey.com (avg–sep 2026). Prije svake objave otvori `reddit.com/r/<sub>/about/rules` i zakačene postove.

**AI:**
- Dio koda i velik dio UI-ja i arta igre napravljen je uz AI alate (Claude, Claude Design).
- Muzika i zvukovi su generisani skriptama u projektu.
- Neki subredditi to zabranjuju ili traže oznaku.

Odluči kako ćeš to opisati (pitanje 3 u § 10). Prijedlog rečenice, ako je tačna:

```
Disclosure: I used AI tools while making this game (coding help and UI/art drafts). Design, tuning and testing are my own.
```

| Subreddit | Članova (cca) | Samopromocija (iz sažetaka) | AI pravilo | Preporuka |
|---|---|---|---|---|
| **r/AndroidGaming** | 431k | dozvoljena; tag **`[DEV]`** na početku naslova; Play link; nalog ≥ 30 dana i ≥ 50 karme; svoju igru najviše 1× mjesečno; „pravilo 10 %" | nije navedeno | **glavna publika**; počni skupljati karmu odmah |
| **r/godot** | 378k | flair **Promotion** obavezan za predstavljanje igre | AI sadržaj samo s modela treniranog uz pristanak; na zahtjev treba dokaz, inače brisanje | dobar za priču o razvoju, **ali** AI pravilo je rizično za art → tvoja odluka |
| **r/playmygame** | 147k | igra mora biti besplatna za igrati; direktan link; flair (ima „Mobile"); 1× mjesečno | nije navedeno | siguran, mala publika |
| **r/CozyGamers** | 449k | developeri smiju, s flairom **Game Developer**; **1× u 30 dana, samo srijedom (UTC)**; linkovi samo u sedmičnoj temi za samopromociju | nije navedeno | dobra publika; post bez linka u srijedu + link u sedmičnoj temi |
| **r/IndieGaming** | 532k | nalog ≥ 1 sedmica s historijom; 1 post u 2 sedmice; zabranjeni „mobile links" (nejasno) | **AI upotreba se mora navesti** | tek poslije provjere šta znači „mobile links" |
| **r/indiegames** | 343k | obavezan gameplay (slika, GIF, video); bez linkova na store; max 2 posta sedmično; bez crosspostova | **generativni AI zabranjen** | **preskočiti** ako je art AI |
| **r/IndieDev** | 459k | pravila nejasna, izvori se ne slažu | nepoznato | samo priča o razvoju, bez linka |
| **r/MobileGaming** | 131k | prvo zatražiti flair „Game Developer"; jedan izvor kaže da promocija nije dozvoljena | nije navedeno | kasnije |
| r/gamedev | 2,07M | *„not for self-promotion"* | — | **ne** |

**Opšta pravila:**
- Svaki post napiši posebno; ne crosspostaj.
- Između postova ostavi 2–3 dana i odgovaraj na komentare prvih nekoliko sati.
- Link s UTM-om po subredditu: `https://play.google.com/store/apps/details?id=com.mergemeadow.game&referrer=utm_source%3Dreddit%26utm_medium%3Dsocial%26utm_campaign%3D<sub>`.
- Najbolji trenutak je kad je build 23 uživo, jer Ember Fen daje razlog za post.

### 8.2 r/AndroidGaming (link post na Play ili self-post s linkom)

**Naslov** (112):
```
[DEV] Merge Meadow: a cozy bunny runner where you merge seeds into crystal flowers. No energy, no timers, no IAP
```

**Tekst:**
```
Hi r/AndroidGaming! I'm a solo dev from Bosnia and Herzegovina, and this is my first game.

How it plays:
- Short lane runs (1–2 min) with Pip the bunny to collect seeds
- Pour the seeds onto a merge board: two seeds make a flower, two flowers make a crystal flower
- Every crystal flower blooms in your home meadow, and full meadows open the next season

What I wanted to avoid: there's no energy, no timers and no real-money purchases at all. Meadows, looks and boosters are all bought with coins you earn by playing. Ads: two optional rewarded buttons (double loot, second chance) and an occasional short ad between retries, never during a run and never in your first session.

The January update adds an eighth meadow (Ember Fen), Daily Goals and a daily gift streak that doesn't punish missed days.

Google Play: [link with utm_campaign=androidgaming]

I'd love honest feedback, especially on the difficulty around levels 15–20 and on the ad pacing.
```

### 8.3 r/godot (flair Promotion; priča o razvoju + GIF)

**Naslov** (121):
```
I shipped my first Godot 4 game to Google Play: a cozy runner + merge garden. Five Android lessons I learned the hard way
```

**Tekst:**
```
Merge Meadow is a cozy mobile game: Pip the bunny runs for seeds, you merge them into crystal flowers, and your meadow blooms. It's made in Godot 4.7 and has been on Google Play since December 17. Five things I wish I'd known before my first Android release:

1. Imported assets aren't raw files in an export. Reading an SVG with FileAccess from res:// worked in the editor and silently failed on the phone (invisible skins on the first test build). Now raw text copies live in a data folder and a test checks them from the exported package.
2. On an AMD integrated GPU laptop, Godot 4 only opened projects with --rendering-driver opengl3, so every script I use passes that flag.
3. In the Android export preset, package/app_category=0 means "Accessibility", not "Game". Android 16 only honors locked orientation on large screens for apps marked as games, so that one number mattered.
4. Buttons inside scroll lists should fire on release, and touch behavior needs tests with real InputEventScreenTouch, not mouse events.
5. A release gate script saved me: tests on a clean save, tests run from the exported package, a version code check and an AAB contents check. Nothing goes to Play without "RELEASE OK".

Happy to answer questions about AdMob, Play Console or the merge board. Google Play: [link with utm_campaign=godot]
```

Činjenice su iz [[greske-katalog]] #63 (SVG u exportu) i #65 (dodir u skrol listi), iz `CLAUDE.md` (OpenGL, kapija) i iz [[analiza-poslije-builda-21]] § 0.1 (`app_category`). Dodaj GIF Arene ili runa (5–8 s) kao prvu sliku.

### 8.4 r/playmygame (flair Mobile)

**Naslov** (83):
```
[Android] Merge Meadow — cozy lane runner + merge garden, free, no energy or timers
```

**Tekst:**
```
Free on Google Play: [link with utm_campaign=playmygame]

Run short levels with Pip the bunny to collect seeds, merge them into crystal flowers, and grow your meadow. 8 meadows, 25 levels each, plus an Endless mode. No energy, no timers, no purchases; ads are optional or capped.

I'm the solo developer. Feedback I'm looking for: does the first 10 minutes make sense without reading anything, and where (if anywhere) did it feel too hard or too slow?
```

### 8.5 r/CozyGamers (srijeda UTC, flair Game Developer, slika ili GIF, bez linka)

**Naslov** (125):
```
Pip runs for seeds, you merge them into crystal flowers, and your meadow blooms. My cozy Android game just got its 8th meadow
```

**Tekst:**
```
Hi cozy folks! I'm the solo developer of Merge Meadow. It's a gentle mix of short bunny runs, a calm merge board and a meadow that fills with glowing flowers. There's no energy and no timers, so you can play for five minutes or an hour.

The new meadow, Ember Fen, is a marsh at dusk with ember-lit flowers (picture above). I'd love to hear what makes a mobile game feel cozy to you, and what usually breaks that feeling.

(Store link is in the weekly self-promotion thread, per the rules.)
```

Isti dan ostavi link u sedmičnoj temi za samopromociju, ako ta tema postoji (provjeri).

### 8.6 r/IndieGaming (samo poslije provjere pravila; obavezna AI rečenica)

Uzmi tekst iz § 8.2 bez `[DEV]` u naslovu, dodaj rečenicu iz § 8.1 i kratak video (§ 5). Ako pravilo „mobile links" zabranjuje Play linkove, link stavi u komentar ili ga izostavi.

---

## 9. Raspored — sve na jednom mjestu

| Kad | Ko | Šta | Gotovo |
|---|---|---|---|
| **odmah** | 👤 | Reddit nalog: učestvuj normalno (komentari u r/AndroidGaming, r/godot, r/CozyGamers), da do kraja januara imaš ≥ 30 dana i ≥ 50 karme | [ ] |
| do 2027-01-04 | 👤 | build 22 u produkciju; molba testerima i poznanicima za iskrene ocjene | [ ] |
| svaki dan | 👤 | odgovori na recenzije; prati ocjenu i vitals | [ ] |
| 2027-01-05 → 01-15 | 👤 | **Indie Games Corner** forma, čim je ocjena ≥ 3,8 (§ 2) | [ ] poslano: ____ |
| do ~2027-01-10 | 🤖 | novi screenshotovi (§ 6), Ember Fen slika (§ 7.3), video (§ 5, koraci u [[06-production/build-23/k2-video-movie-maker\|k2-video-movie-maker]]), PDF pitch decka bez brojki (§ 3) — sve kad je Ember Fen u igri. Press kit HTML (§ 4) je gotov 2026-12-25 u `marketing/press/`; dodati mu nove slike | [ ] |
| ~2027-01-12 | 👤 | pregled svega iz reda iznad; brojke u deck; video na YouTube; press kit objavljen (push) | [ ] |
| ~sredina jan. | 👤 + 🤖 | build 23: release-check → interni test → telefon → produkcija s **upravljanim objavljivanjem** | [ ] |
| build odobren, ≥ 4 dana prije objave | 👤 | **Major update kartica** (§ 7), start = dan objave builda 23 | [ ] poslano: ____ |
| dan objave builda 23 | 👤 | objava builda; novi screenshotovi i video u listing; release notes (§ 1.5); store tekst „8 meadows" | [ ] |
| **2027-01-18** | 👤 | **Featuring Nomination** (§ 1), željeni datum **03/18/2027** | [ ] poslano: ____ |
| 2–3 dana poslije objave builda 23 | 👤 | Reddit: r/AndroidGaming → (3 dana) r/godot → (srijeda) r/CozyGamers → r/playmygame | [ ] |
| **2027-02-19** | 👤 | zadnji dan za Featuring Nomination (za 2027-04-16) | — |
| 2027-03-18 | — | željeni datum isticanja; build mora biti stabilan, vitals čisti | — |

---

## 10. Otvorena pitanja za vlasnika

1. **„Does your game meet all of the above minimum requirements?"** Doslovno ne ispunjavamo „simultaneous launch" ni lokalizaciju. Forma ipak sama nudi „No: Android-First" i biranje samo engleskog jezika, pa izgleda da Google takve igre prima. **Preporuka:** pošalji, ali pošteno: u formi Android-First i samo English, bez ikakvih tvrdnji o drugim platformama ili jezicima. Ako se ne slažeš, forma se ne može poslati.
2. **Mašinski prevod store listinga** (besplatan u Play Consoleu) za DE, FR, ES i PT-BR, uz „The game is in English."? Djelimično pokriva uslov lokalizacije i pomaže pretrazi. Lokalizacija je danas OUT v1, pa bi trebao red u [[scope-i-granice]].
3. **AI:** kako opisuješ upotrebu AI alata, u press kitu i na Redditu? Od toga zavise r/indiegames (zabrana), r/godot (dokaz) i r/IndieGaming (oznaka).
4. **Email za Google forme:** `mergemeadow.support@gmail.com` ili lični? Google odgovara samo na tu adresu.
5. **Željeni datum isticanja:** 2027-03-18 ili neki drugi do 2027-04-16?
6. **Press kit na GitHub Pages** (`/merge-meadow/press/`): stranica je gotova u `marketing/press/` (2026-12-25). Ostaje odluka da li je objaviti: kopija u `privacy/press/` + push na `master`, ili izmjena workflowa. Prije objave popuni `[FILL]` (lista u `marketing/press/README.md`).
7. **Video:** varijanta A (agent pravi `store_video.gd` + Movie Maker + ffmpeg) ili B (ti snimaš telefonom)?
8. **Upravljano objavljivanje za build 23**, da kartica i update krenu istog dana?
9. **Broj verzije builda 23** (1.1 ili 1.0.4) i konačan sadržaj: release notes, kartica i tekstovi zavise od toga šta uđe.

---

## 11. Ispravke u postojećim dokumentima

**Urađeno 2026-12-25** (ista grana), s datumom ispravke u samom tekstu:

| Dokument | Mjesto | Šta je pisalo | Sada |
|---|---|---|---|
| [[analiza-poslije-builda-21]] | § 0 (sažetak), § 1 (red Featuring, red Indie), § 12 (februar) | Indie Corner „prozor od 10 sedmica" / **~2027-02-25**; Featuring vezan za update | Indie **do ~2027-01-15** (forma: *„1-2 months after the release date"*; 10 sedmica važi samo za igre koje tek izlaze). Featuring kao **nova igra**: poslati 2027-01-18, željeni datum 2027-03-18 |
| [[trziste-analiza-2026-12]] | § 1 (preporuka), § 7.2 (redovi Featuring i Indie), § 7.3 (promotivni sadržaj), izvori 55–57 | „Vezati za update", „prozor od 10 sedmica", featuring zahtjevi za kartice | Forma **ne prima ažuriranja**. Zadnji dan za april je 2027-02-19. Zahtjev za isticanje kartice ide **samo iznad Premium growth tools pragova**, pa za nas ne; kartica traje 28 dana |
| [[aso-google-play]] | W5, D7, 4.7 | W5 je već imao „1–2 mjeseca", bez datuma; D7 „$5M prometa" | W5 dobio rok ~2027-01-15 i vezu na § 2. D7 i 4.7 imaju današnje pragove: ≥ 1,6 M MAU + 1,6 M instalacija, ili ≥ $40 000 mjesečno, ili smanjeni pragovi za naloge s ≥ $5 M godišnje. Kartica se prikazuje na listingu bez traženja isticanja |

*Ispravka moje greške iz 2026-12-24:* ovdje je ranije pisalo da „10 sedmica" stoji u [[aso-google-play]] W5. Nije: W5 je imao tačan „1–2 mjeseca", a „10 sedmica" je bilo u [[analiza-poslije-builda-21]] § 1 i [[trziste-analiza-2026-12]] § 7.2.

**Nije dirano:** [[plan-build-22]] § Build 23 i dalje kaže „Major update za Featuring" i „Indie Games Corner (do ~2027-02-25)". To nije bilo u ovom zadatku, a plan vodi glavna sesija.

---

## 12. Izvori (svi pročitani 2026-12-24, osim gdje piše drugačije)

**Google — forme (otvorene, ništa nije poslano)**
- Featuring Nomination: <https://support.google.com/googleplay/contact/featuring_review?hl=en>
- Indie Corner Featuring Request: <https://support.google.com/googleplay/contact/indie_corners?hl=en>

**Google — promotivni sadržaj i premium alati**
- Create promotional content: <https://support.google.com/googleplay/android-developer/answer/12932541?hl=en>
- Understand promotional content (vrste, tab Events): <https://support.google.com/googleplay/android-developer/answer/12929029?hl=en>
- Content quality guidelines (tagline 80, opis 500, slika 1920×1080, video): <https://support.google.com/googleplay/android-developer/answer/12929944?hl=en>
- Track and fix submissions (pregled < 24 h, poslati ≥ 4 dana ranije): <https://support.google.com/googleplay/android-developer/answer/12932123?hl=en>
- Premium growth tools (pragovi): <https://google.play/business/guides/premium-growth-tools/> (stari URL `play.google.com/console/about/guides/premium-growth-tools/` preusmjerava)

**Google — store listing**
- Add preview assets (screenshotovi, alt tekst, preview video): <https://support.google.com/googleplay/android-developer/answer/9866151?hl=en>

**Godot**
- Creating movies (Movie Maker, ffmpeg): <https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html> (stranica je za 4.8; Movie Maker radi isto u 4.7)

**Reddit (iz druge ruke, reddit.com nije bio dostupan)**
- <https://subriff.com/subreddit/AndroidGaming> (isti obrazac za IndieDev, indiegames, IndieGaming, godot, CozyGamers, playmygame, MobileGaming, gamedev), sažetak od 2026-10-12
- <https://oneup.today/blog/best-subreddits-to-promote-your-indie-game> (2026-12-12)
- <https://okara.ai/blog/subreddits-that-allow-self-promotion> (2026-10-06)
- <https://www.replyhey.com/subreddits/indiedev> · <https://www.replyhey.com/subreddits/androidgaming> (avg–sep 2026)

**Iz repoa (provjereno u kodu 2026-12-24)**
- `game/data/seasons/seasons.json` i `seasons_kit.json` (8 sezona, Ember Fen „soon", 6 vrsta cvijeća, 13 mjesta na polju)
- `game/data/run_levels/levels.json` (25 levela)
- `game/scripts/monetization/monetization_config.gd` (`PREMIUM_SEASON_COINS := 10000`)
- `game/scripts/economy/seasons.gd` (`UNRELEASED_SEASON_ID := "ember_fen"`)
- `game/project.godot` (stretch `canvas_items`, viewport 1080×1920, prozor 540×960)
- `.github/workflows/privacy-pages.yml` (objavljuje samo `privacy/`)

## Povezano

- [[plan-build-22]] § Build 23 · [[upload-build-22]] · [[aso-google-play]] · [[store-listing-en]] · [[analiza-poslije-builda-21]] · [[trziste-analiza-2026-12]] · [[procjena-igraca]] · [[CHECKPOINT]]
- [[06-production/_index|← Produkcija]]
