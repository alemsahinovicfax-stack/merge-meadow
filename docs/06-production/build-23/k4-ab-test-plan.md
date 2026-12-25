---
type: produkcija
status: draft
milestone: M8
tags: [store, aso, ab-test, k4, experiments]
povezano: [aso-google-play, featuring-store-paket, store-listing-de, trziste-analiza-2026-12]
ai_sažetak: "K4 plan (2026-12-25) za Play Store listing experiments: pravila provjerena kod Googlea, redoslijed testova (1. prvi screenshot s porukom „No energy“, 2. ikona 3D protiv 2D, 3. kratki opis), postavke (1 varijanta, 50 %, install klikovi), koliko traje uz naš promet, kad varijantu primijeniti i kad stati."
---

# K4 — A/B test store listinga (plan)

[[06-production/_index|← Produkcija]] · ASO: [[aso-google-play]] D5 i § 3.3 · pitanje 7 u [[trziste-analiza-2026-12]] („diže li fair poruka konverziju?")

---

## 1. Šta Google dozvoljava (pročitano 2026-12-25)

Iz *Run A/B tests on your store listing* (Play Console Help) i *Store listing experiments* (google.play):

- **Vrste:** u isto vrijeme ide **jedan** eksperiment na zadanim slikama **ili** do **pet** lokalizovanih eksperimenata, ne oboje.
  - *Default graphics*: ikona, feature graphic, screenshotovi. Naš listing ima samo engleski, pa ga vide **svi korisnici**. Kad neki jezik dobije svoje slike, korisnici tog jezika su isključeni iz ovog testa ([[06-production/build-23/store-listing-de|store-listing-de]] § 4).
  - *Localized*: slike **i tekst** (kratki i pun opis), do 5 jezika. Uz listing samo na engleskom, test vide samo korisnici koji gledaju engleski listing.
  - **Naslov se ne može testirati.**
- **Ciljna metrika:** *Unique user install clicks* (korisnici koji su instalirali, a igru nemaju na drugom uređaju), *Unique user open clicks* ili *pre-registration*. Google uz rezultat pokazuje i zadržavanje 1. dana za svaku varijantu.
- **Napredne postavke:**
  - do **2 varijante**;
  - procenat publike koja vidi varijantu (dijeli se jednako među varijantama);
  - *minimum detectable effect* (manja razlika od toga = neriješeno);
  - *confidence level*.

  Stranica za pravljenje eksperimenta sama procijeni koliko će trajati.
- **Rezultat:** „More data needed", preporuka da se varijanta primijeni, ili „Draw". Eksperiment staje sam poslije **6 mjeseci**.
- **Googleovi savjeti:**
  - najveći efekat imaju ikona, video i screenshotovi;
  - jedan element po testu;
  - test traje **bar sedmicu**, zbog razlike između radnih dana i vikenda;
  - testove ponavljati s vremenom.

Tačne ponuđene vrijednosti za MDE i pouzdanost nisam vidio, jer su u Play Consoleu iza prijave. Zato plan ispod kaže šta izabrati, a ne tačan broj iz menija.

## 2. Da li je test uopšte isplativ: koliko posjeta treba

Moja računica (ne Googleova): jedna varijanta protiv trenutnog listinga, publika 50/50, 90 % pouzdanosti, 80 % snage. Broj je **ukupan broj posjeta listinga** potreban da se razlika pouzdano vidi.

| Konverzija listinga (posjeta → instalacija) | razlika +10 % | razlika +20 % | razlika +30 % |
|---|---|---|---|
| 20 % | ~10 300 | ~2 650 | ~1 200 |
| 30 % | ~5 900 | ~1 500 | ~700 |
| 40 % | ~3 800 | ~950 | ~420 |

„+20 %" znači relativno: npr. 30 % → 36 %.

**Pri ~100 posjeta dnevno i konverziji ~30 %:**
- razlika od 20 % se vidi za **~15 dana**;
- razlika od 10 % tek za **~2 mjeseca**.

Zato je prag iz [[aso-google-play]] D5 (~100 posjeta dnevno) razuman. Ispod ~50 dnevno test od jedne varijante traje 4–8 sedmica i hvata samo velike razlike.

**Prvo pogledaj stvarne brojke:** Play Console → *Statistics* / akvizicija → posjete store listinga i konverzija za zadnjih 28 dana. Ako je posjeta < 30 dnevno, ne pokreći test. Prvo rast (Featuring, Reddit, video), pa test.

## 3. Redoslijed testova

### Test 1 — prvi screenshot: poruka „No energy. No timers." naprijed

- **Vrsta:** default graphics → screenshotovi.
- **Kontrola:** novi K3 set, redom iz paketa § 6.2 (1 Run, 2 Merge, 3 Bloom, 4 No energy …).
- **Varijanta B:** isti set, a kadar „No energy. No timers." je **prvi**, pa redom ostali.
- **Zašto prvi test:**
  - slike već postoje (K3), pa test ne košta ništa;
  - prva 2–3 slike odlučuju o instalaciji ([[aso-google-play]] § 1);
  - odgovor je koristan i van Playa. Ako fair poruka diže instalacije, ide naprijed i u video, Reddit i reklame (pitanje 7 u [[trziste-analiza-2026-12]]).
- **Rizik:** mali. Varijanta ne mijenja ikonu ni tekst.

### Test 2 — ikona: 3D Pip (sadašnja) protiv 2D ikone iz CD runde 3

- **Vrsta:** default graphics → ikona.
- **Kontrola:** `marketing/store/app-icon-512.png` (3D, od 2026-12-17).
- **Varijanta B:** stara 2D ikona `marketing/store/design/source/icon/` (već postoji, nije potreban novi crtež).
- **Zašto drugi:**
  - ikona ima najveći efekat (Google), jer se vidi i u pretrazi, ne samo na listingu;
  - 3D ikona je uvedena odlukom, bez mjerenja, pa test pokaže je li odluka bila dobra.
- **Zašto ne prvi:** ikona u igri (launcher) je 3D. Ako 2D pobijedi, treba novi build da se ikone poklope, a to je veći posao nego zamjena slike. Zato prvo jeftin test.

### Test 3 — kratki opis

- **Vrsta:** localized → engleski → kratki opis.
- **Kontrola:** `Run with Pip the bunny, merge seeds into crystal flowers. No energy, no timers.` (79)
- **Varijanta B:** prijedlog s riječima za pretragu iz izvještaja W6, ako W6 pokaže riječ koja donosi posjete ([[aso-google-play]] § 3.1). Bez W6 podataka varijanta je nagađanje, pa test 3 čeka W6.
- **Ograničenje:** test vide samo korisnici na engleskom listingu.

### Kasnije, ako ima prometa

- feature graphic svijetla protiv tamne (bitno tek kad postoji video, jer je tada feature graphic naslovna slika videa);
- video sa i bez.

**Isključeni:**
- naslov (Google ga ne testira; mijenja se ručno, rijetko, i čeka 2–4 sedmice);
- dvije varijante odjednom (dijele promet, pa test traje duže).

## 4. Postavke (za svaki test)

| Postavka | Izbor | Zašto |
|---|---|---|
| Ciljna metrika | **Unique user install clicks** | to je cilj; poslije toga pogledati i zadržavanje 1. dana |
| Broj varijanti | **1** | najbrži rezultat uz malo prometa |
| Publika | **50 %** | najbrže; igra je mala, pa nema velikog rizika |
| MDE | ono što Play predloži. Ako procjena kaže > 8 sedmica, **povećaj MDE** (hvataj samo veće razlike) | bolje znati da razlika nije velika nego čekati 3 mjeseca |
| Pouzdanost | ono što Play predloži (90 % ako je ponuđeno) | ne spuštati da bi bilo brže: tada raste šansa za lažnog pobjednika |
| Trajanje | **najmanje 14 dana** (2 cijele sedmice), najviše **8 sedmica** | Google traži bar 7 dana; pri našem prometu 7 nije dovoljno |

## 5. Kad varijantu primijeniti, a kad stati

- **Primijeni varijantu** kad Play kaže da je bolja **i** njeno zadržavanje 1. dana nije primjetno niže od kontrole. Više instalacija koje odmah odu šteti rangiranju.
- **„Draw" ili 8 sedmica „More data needed"** → zadrži trenutni listing i zapiši rezultat. I „nema razlike" je odgovor.
- **Kontrola bolja** → *Keep current listing*.
- **Ne mijenjaj listing dok test traje** (slike, tekst, video). Svaka izmjena kvari poređenje. Sljedeći test ide tek kad se prethodni završi.

## 6. Kada (kalendar)

| Kad | Šta |
|---|---|
| poslije objave builda 23 i novih K3 slika (~kraj januara 2027) | provjeri posjete (§ 2). Ako je ≥ ~50 dnevno → **test 1** |
| do 2027-03-18 (željeni datum Featuringa) | test 1 završen ili prekinut, da Featuring dočeka listing bez pola-pola stanja. Promet iz Featuringa je kratak i drugačiji (urednička publika) |
| poslije Featuringa | **test 2** (ikona) |
| kad W6 pokaže riječ | **test 3** (kratki opis) |

Svaki rezultat se upisuje u [[aso-google-play]] § 2, uz datum, posjete, varijantu, rezultat i odluku.

## 7. Izvori (pročitano 2026-12-25)

- Run A/B tests on your store listing — Play Console Help: <https://support.google.com/googleplay/android-developer/answer/12053285?hl=en>
- Store listing experiments (best practices) — Google Play: <https://google.play/business/store-listing-experiments/> (stari link developer.android.com/distribute/best-practices/grow/store-listing-experiments preusmjerava ovdje)
- Računica u § 2: standardna formula za dvije proporcije (z 1,645 za 90 %, z 0,842 za 80 % snage), skripta u scratch folderu sesije.
