---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, play, launch, closed-test]
povezano:
  - play-console-sutra
  - testiranje
  - telefon-playtest-1210-izvjestaj
  - CHECKPOINT
ai_sažetak: "Koraci od završenog closed testa (14 dana) do objave na Google Playu + nacrt EN odgovora za formu „Apply for production"; [u zagradama] upisuje vlasnik."
---

# Prijava za produkciju — koraci i nacrt odgovora (2026-12-10)

> **2026-12-10: pristup produkciji je ODOBREN** (Nadzorna ploča: „Čestitamo! Vaša je igra dobila produkcijski pristup"). Koraci A1–A7 i forma (B) su iza nas; ostaje A8–A9 — vidi § C.

> Roditelj: [[_index|06-production]] · forme i poruke testerima: [[play-console-sutra|play-console-sutra]] § 7 · protokol mjerenja: [[testiranje|testiranje]] § Closed test · Googleova pravila: [Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465)

## A. Koraci (redom)

1. **Dashboard → provjeri da je „Apply for production" otključan.** Google ga otključa tek kad je bar 12 testera bilo prijavljeno **neprekidno 14 dana** (tester koji se odjavi i ponovo prijavi broji ispočetka). Ako nije otključan — piše šta fali; ne prijavljuj dok ne bude.
2. **Ne gasi closed test i ne briši testere** dok aplikacija ne bude objavljena. Google može tražiti da test traje duže (premalo aktivnih testera).
3. **Uploaduj build 19 u closed test** (`game/export/android/merge_meadow.aab`, RELEASE OK). Google savjetuje ažuriranje u closed testu prije produkcije, a formu lakše popuniš kad posljednji build pokazuje popravke s testa.
4. **Poruka za kraj testa + anketa** (sad je 15. dan ili kasnije): tekst je u play-console-sutra § 7, pitanja u testiranje § Closed test. Redove statistike ubaci u `testeri.csv` i pusti `python scripts/analytics/retention_forecast.py cohort --csv testeri.csv` (ili mi pošalji redove). Brojke idu u odgovor o angažmanu (B1). Ne čekaj sve — 1–2 dana pa prijava.
5. **App content mora biti sav zelen:** Ads (da), Advertising ID, Data safety, Content rating (IARC), Target audience 13+, Privacy policy URL radi. Odgovori: play-console-sutra § 2–5.
6. **Store listing popunjen:** short/full description ([[store-listing-en|store-listing-en]]), ikona 512, feature graphic 1024×500, bar 2 screenshota (imaš 8 u `marketing/store/`), kategorija Games → Casual, kontakt email, **Developer website** (zbog app-ads.txt).
7. **Popuni formu „Apply for production"** — nacrt ispod (B). Google kaže da pregled obično traje **do 7 dana**.
8. **Poslije odobrenja:** Test and release → Production → Create new release → isti AAB (ili „Promote release" iz closed testa) → release notes → zemlje → Send for review. **Prvo izdanje nema postepeno uvođenje** (Google: samo za ažuriranja) — umjesto toga **upravljano objavljivanje**, pa ti biraš trenutak objave (§ C). Prvi produkcijski pregled može trajati par dana.
9. **Odmah poslije objave:** u AdMobu poveži aplikaciju sa Play Store listingom (App settings → app store details) i provjeri status app-ads.txt.

**Prije produkcijskog builda — tvoje odluke / poslovi:**
- **Analitika (RET-01):** mora biti u **prvom produkcijskom buildu** — kasnije se prve sedmice ne mogu izmjeriti ([[procjena-igraca|procjena-igraca]] § 8). Preporuka: Aptabase (bez ID-a uređaja). Ako da — ubacujem dok Google pregleda prijavu, uz ažuriranje Data safety i politike privatnosti.
- **Backup keystorea i lozinke** van laptopa (`game/export_credentials/merge_meadow_upload.keystore` + `credentials.local.md`).
- **Commit / push** koda (FIX-TEL-5 do 9 postoje samo na laptopu).

## C. Prvo produkcijsko izdanje (poslije odobrenja)

Zadaci na Nadzornoj ploči: **Odaberite zemlje i regije → Izradite novo izdanje → Pregled i potvrda → Slanje Googleu na pregled → Objava**.

1. **Prije izdanja: analitika (RET-01) — odluka 2026-12-10: build 20 s Aptabaseom.** Kod je gotov ([[procjena-igraca|procjena-igraca]] § 8). Redom:
   1. ✅ 2026-12-11: App Key `A-EU-0244822697` (probni debug događaj → HTTP 200, alat `analytics_live_check.gd`). Napravi nalog na **eu.aptabase.com** (region EU — politika privatnosti kaže da statistika ostaje u EU; besplatno, bez kartice) → *Create app* „Merge Meadow" → *Instructions* → kopiraj **App Key** (`A-EU-…`) i pošalji ga agentu. Ključ nije tajna (ide u svaki build, kao AdMob ID).
   2. ✅ 2026-12-11: ključ u `game/scripts/autoload/analytics.gd`, `release-check.ps1` → **RELEASE OK, code 20** (bez ključa kapija sama staje).
   3. **Push na master** — tek tada je nova politika privatnosti (s Aptabaseom) uživo na GitHub Pagesu. Mora biti uživo prije nego build 20 ode igračima.
   4. ✅ 2026-12-11 (vlasnik). Play Console → App content → **Data safety** → *Approximate location* → dodaj svrhu **Analytics** ([[play-console-sutra|play-console-sutra]] § 4). Ostalo je već označeno.
   5. Build 20 u **interno testiranje** → igraj par minuta → u Aptabase dashboardu (release, ne debug) za minut-dva mora se vidjeti događaj `day` (zemlja, verzija 1.0.1, build 20). Tvoj telefon ima stari napredak, pa lijevak (`tutorial_done`, `first_merge` …) ne šalje — to dolazi samo od novih igrača. Tek onda dalje.
1b. **Store listing prije izdanja (ASO, [[aso-google-play|aso-google-play]] § 2 „Prije prvog izdanja"):** izaberi naslov i kratki opis (preporuka paket B: „Merge Meadow: Cozy Flower Run"; ime „Merge Meadow" na Playu ima još 5 sitnih igara), izbaci ★ iz punog opisa, ukloni ili zamijeni screenshot 05 („140 levels"), tagovi Casual / Merge puzzle / Runner, pogledaj Pre-launch report za build 20, provjeri igru u avionskom modu.
1c. ~~Uključi upravljano objavljivanje~~ — **ne radi za prvo objavljivanje** (Google: „You can't use it when publishing an app for the first time“; provjereno 2026-12-11: ostalo isključeno). Prvo izdanje izlazi samo čim ga Google odobri. Upravljano objavljivanje ima smisla tek za ažuriranja.
2. **Build prvo na telefon:** isti AAB u internal (ili closed) test, igraj dan na telefonu (slider, skakanje po stazama, grm, polje, revive), pa tek onda u produkciju — „Dodaj iz biblioteke" isti build (isti version code se ne može uploadati dvaput).
3. **Zemlje i regije:** sve (igra je na engleskom, bez kupovina; EU pristanak ide kroz UMP / AdMob GDPR poruku).
4. **Izdanje:** Produkcija → Izradi novo izdanje → AAB iz biblioteke → bilješke o izdanju (EN, ispod) → Dalje → riješi upozorenja → Spremi → Pregled izdanja → Pošalji promjene na pregled.
5. **Pregled kod Googlea** može trajati par dana; s upravljanim objavljivanjem poslije odobrenja klikneš **Objavi** kad si spreman (igra tada izlazi svima u izabranim zemljama odjednom). Postepeno uvođenje (20 % → 50 % → 100 %) postoji tek od drugog izdanja.
6. **Poslije objave:** AdMob → poveži aplikaciju sa Play listingom; red u [[play-uploads|play-uploads]]; ažuriraj ovaj fajl i CHECKPOINT. Prva sedmica i prvih 30 dana (vitals, odgovori na recenzije, Indie Games Corner, izvještaj pojmova za pretraživanje): [[aso-google-play|aso-google-play]] § 2.

**Bilješke o izdanju (EN):**
> Welcome to Merge Meadow! Run through the meadow with Pip, collect seeds, merge them into crystal flowers and grow your cozy home field. Thanks to everyone who helped test the game. 🌼

## B. Nacrt odgovora za formu (EN — prepiši, [zagrade] popuni sam)

Google ne objavljuje tačan tekst pitanja, samo teme; formu prati po redu i uzmi odgovarajući pasus.

### B1. About your closed test

**How easy was it to recruit testers?**
> I recruited [N] testers from friends, family and people I know, using a personal invitation with the opt-in link. [It was easy / it took about N days] to reach 12+ testers; [N] stayed opted in for the full 14 days.

**How engaged were testers / did they use all features?**
> Testers played the full loop: lane runs (levels and Endless), merging seeds into flowers in the Arena, the Camp (planting, trading, upgrades) and the Home field (harvesting flowers, daily chest, basket boost). The game counts play days locally, and at the end of the test testers shared that line with me: [X of N played on day 1, X on day 7, X on day 14]. Usage was close to what I expect in production — short sessions of a few minutes — except that testers who know me probably played more often than strangers will.

**Summary of feedback and how you collected it**
> Testers reported bugs and impressions directly to me in messages, I played every build on my own phone, and at the end I sent a short survey (fun 1–5, clarity 1–5, what was missing or boring, would you keep playing). Main feedback: (1) performance stutter in the Camp and Arena on some phones; (2) touch and layout issues on tall screens and notches; (3) unclear rewards — players didn't see what a bush or a flower would give, and sold flowers they later needed for upgrades; (4) lane switching felt slow; (5) a few logic bugs, e.g. a revive counted as two runs and daily caps on the home field that looked like the feature was broken.

### B2. About your app

**Intended audience**
> Casual mobile players aged 13+ who like cozy, relaxing games with short sessions — fans of merge games and light endless runners. No violence, no chat, no user-generated content.

**How does your app provide value / what makes it unique?**
> Merge Meadow combines a three-lane runner with a merge game: you collect seeds in short runs, merge them into crystal flowers in the Arena, and grow a cozy home field through several seasons, each with 25 levels and an Endless mode. It is fair free-to-play: no purchases at all in this version, ads are optional rewarded videos (plus an occasional interstitial), and everything can be earned by playing.

**Expected installs in the first year**
> [Izaberi najniži realan raspon u padajućem meniju — npr. „1K–10K" ili niže; nema plaćene reklame na startu.]

### B3. About your production readiness

**What changes did you make based on the closed test?**
> I shipped [N] test builds (version codes 10–19). Changes based on feedback: fixed missing skins in the build and added a release checklist that tests the exported package before every upload; layout for all screen ratios and the camera notch (safe area); faster Camp and Arena (no stutter after runs); instant lane switching (the move fires during the swipe, not on release); bushes in runs now show the exact reward; the Camp now protects flowers needed for upgrades and points players to what they're missing; home field harvest without hidden daily caps; reduce-motion option across all screens; fixed revive being counted twice; volume slider responds to a tap.

**How did you decide the app is ready?**
> Every build passes an automated release gate: about 150 unit tests and 110+ scenario tests, including tests run from the exported Android package, on a clean save and on a real long-term save. The last builds were tested on my phone and by testers without new blocking issues, the reported bugs are fixed, and the economy was checked with a simulation of different player types so content lasts several weeks without paying.

## Povezano

- [[play-console-sutra|play-console-sutra]] — sve forme i poruke testerima
- [[telefon-playtest-1210-izvjestaj|telefon-playtest-1210-izvjestaj]] — zadnji build (19)
- [[play-uploads|play-uploads]] — upiši svaki upload
