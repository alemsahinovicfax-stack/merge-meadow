---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, launch, troškovi, monetizacija, platforme]
povezano:
  - CHECKPOINT
  - scope-i-granice
  - play-internal-test
  - ../05-technical/platforme
  - trziste-analiza-2026-12
ai_sažetak: "Sve naknade i troškovi objave — Android objavljen 2026-12-17 (samo reklame, bez IAP-a); iOS kad se prikupi ~99 USD; tablica + faze. Projekcija prihoda (ažurirano 2026-12-22, ads-only): realno 4–8 mjeseci do prvih ~100 USD."
---

# Troškovi launcha i plan objave

> **Strategija (2026-07-11):** Prvo **maksimalni polish + sve v1 ideje**. Tek onda **25 USD** i **Android-only** objava. **iOS** i **99 USD/god** Apple Developer — **tek kad prihod s Androida (ili štednje) pokrije ~99 USD**. Do tada: updates, polish, sadržaj.
>
> *Ažurirano 2026-12-25:* Faza 1 i 2 su gotove — Android launch **2026-12-17** (build 20, 1.0.1), **samo s reklamama**, bez kupovina pravim novcem (BiH nije Google Play merchant zemlja, odluka 2026-10-26). Sada je **Faza 3**. Sve o IAP-u ispod važi tek ako se kupovine vrate.

## Tablica svih troškova

### A — Store developer računi (kad dođe red)

| # | Stavka | Iznos | Kada platiti | Obavezno? | Napomena |
|---|--------|-------|--------------|-----------|----------|
| A1 | **Google Play Console** — developer registracija | **25 USD** | **Faza 2** — kad je igra spremna za objavu | Da (za Android store) | Jednokratno; **nema refunda** ako identitet ne prođe |
| A2 | **Apple Developer Program** | **99 USD/god** | **Faza 4** — kad imaš ~99 USD | Da (za App Store / TestFlight) | Godišnja obnova dok držiš app na storeu |
| | **Subtotal store računi (godina 1, samo Android)** | **25 USD** | | | |
| | **Subtotal store računi (godina 1, Android + iOS)** | **124 USD** | | | Prva godina; sljedeće **+99 USD/god** samo Apple |

### B — Obavezno oko builda i storea (0 USD naknade platformi)

| # | Stavka | Iznos | Kada | Obavezno? | Napomena |
|---|--------|-------|------|-----------|----------|
| B1 | Godot 4 | **0** | Sada | Da (alat) | Open source |
| B2 | Android Studio + emulator | **0** | Sada | Da (Android test) | SDK besplatan |
| B3 | Privacy policy hosting | **0** | ✅ | Da (Play/App Store URL) | GitHub Pages — [live URL](https://alemsahinovicfax-stack.github.io/merge-meadow/) |
| B4 | GitHub (public repo) | **0** | ✅ | Ne (Pages zahtijeva public ili paid) | Solo dev workflow |
| B5 | Store listing copy + screenshotovi | **0** | ✅ pripremljeno | Da (sadržaj) | `store-listing-en.md`, 8× PNG |
| B6 | Google Play / App Store forme | **0** | Faza 2 / 4 | Da (vrijeme) | Content rating, data safety, app content — bez dodatne naknade |
| B7 | AdMob integracija | **0** | Prije launcha | Da (monetizacija v1) | Nema upfront fee |
| B8 | Google Play Billing / IAP setup | **0** | Kasnije (nije v1) | Ne u v1 — IAP isključen (BiH nije merchant zemlja), shop prodaje za coine | Nema upfront fee |

### C — iOS specifično (odgođeno — Faza 4)

| # | Stavka | Iznos | Kada | Obavezno za iOS? | Napomena |
|---|--------|-------|------|------------------|----------|
| C1 | Apple Developer (A2) | **99 USD/god** | Kad prikupiš kapital | Da | Trigger: ~**99 USD** prihoda ili štednja |
| C2 | **Mac** za lokalni iOS export | **0–?** | Faza 4 | Ne ako imaš CI | Posuditi Mac, cloud Mac, ili **GitHub Actions** (GHA besplatan tier — ograničen) |
| C3 | iOS prilagođavanje + TestFlight test | **0** (rad) | Faza 4 | Da (kvaliteta) | Safe area, touch, performanse na iPhoneu — **pipeline već u repo** |
| C4 | D-U-N-S broj | **0** | Samo org. račun | Ne (osoba) | Solo **Individual** račun — ne treba |

### D — Marketing i vizual (opcionalno, ne blocker)

| # | Stavka | Iznos | Kada | Obavezno? | Napomena |
|---|--------|-------|------|-----------|----------|
| D1 | CPI test kampanja | **50–100 €** | **Nakon** Android launcha | Ne | CHECKPOINT D — validacija ASO/ikonice |
| D2 | Profesionalni app icon / feature graphic | **0–50 €** | Prije ili poslije launcha | Ne | Može placeholder dok ne zaradi |
| D3 | Vlastita domena (npr. mergemeadow.com) | **~10–15 €/god** | Opcionalno | Ne | GitHub Pages URL je dovoljan za policy |

### E — Prihod — nije trošak objave, ali “cijena” prodaje

| # | Stavka | Iznos | Napomena |
|---|--------|-------|----------|
| E1 | Google Play provizija na IAP | **~15%** (Small Business / prvi $1M) ili 30% | Odbija se od prodaje; u v1 nema IAP-a |
| E2 | Apple provizija na IAP | **~15%** (Small Business) ili 30% | Isto |
| E3 | AdMob | Dio prihoda reklama ide Googleu | Nema upfront |

### F — Lokalno / porez (varijabilno, nije Google/Apple cjenik)

| # | Stavka | Iznos | Napomena |
|---|--------|-------|----------|
| F1 | Porez na prihod od igre | Ovisi o državi | Provjeri lokalno (BiH/HR solo dev) |
| F2 | Obrt / d.o.o. | Varijabilno | Nije obavezno za sam upload; često za legalno fakturiranje |

---

## Ukupni minimumi po scenariju

| Scenarij | Unaprijed (prije prihoda) | Godišnje nakon objave |
|----------|---------------------------|------------------------|
| **Samo razvoj (sada)** | **0 USD** | — |
| **Android launch (Faza 2)** | **25 USD** jednom | 0 USD (Play nema godišnju naknadu) |
| **Android + marketing test** | **25 USD + 50–100 €** | — |
| **Android + iOS (Faza 4, godina 1)** | **25 + 99 = 124 USD** + eventualno Mac | **+99 USD/god** Apple |

---

## Plan faza (ažurirano)

> *Ažurirano 2026-12-25:* Faza 1 i 2 su završene (launch 2026-12-17, bez IAP production ID-eva — IAP je u v1 isključen). Aktivna je Faza 3.

```
┌─────────────────────────────────────────────────────────────────┐
│ FAZA 1 — Pre-launch polish (SADA)                    Trošak: 0 │
│ • Implementirati sve v1 IN ideje do kraja                        │
│ • Max polish, updates, playtest, bugfix                          │
│ • NE plaćati Play Console                                      │
│ • NE objavljivati na storeu                                    │
└───────────────────────────────┬─────────────────────────────────┘
                                │ igra = spremna za vanjski svijet
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│ FAZA 2 — Android launch                              Trošak: 25 USD │
│ • Platiti Google Play developer račun                          │
│ • Internal test → closed/open → production                     │
│ • AdMob + IAP production ID-evi                                │
└───────────────────────────────┬─────────────────────────────────┘
                                │ prihod / štednja
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│ FAZA 3 — Post-Android rast (međuvremeno)             Trošak: 0 store │
│ • Updates, polish, sadržaj, balans                             │
│ • CPI test 50–100 € (opcionalno)                               │
│ • Cilj: prikupiti ~99 USD za Apple                             │
└───────────────────────────────┬─────────────────────────────────┘
                                │ ~99 USD prikupljeno
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│ FAZA 4 — iOS                                         Trošak: 99 USD/god │
│ • Apple Developer Program                                      │
│ • iOS prilagođavanje + build (Mac/GHA)                         │
│ • TestFlight → App Store submit                                │
└─────────────────────────────────────────────────────────────────┘
```

### Trigger uvjeti (kada platiti)

| Faza | Platiti kada | Iznos |
|------|--------------|-------|
| **Faza 2** | v1 scope + ideje implementirane; igra maksimalno ispolirana; spreman release APK/AAB | **25 USD** |
| **Faza 3** | Odmah nakon Android objave — kontinuirano | **0** (rad na igri) |
| **Faza 4** | Stanje / prihod ≥ **~99 USD** (Apple fee) + iOS build testiran | **99 USD** |

---

## Projekcija: koliko do prvih ~100 USD? (procjena)

> **Ažurirano 2026-12-22** prema [[../01-vision/trziste-analiza-2026-12|trziste-analiza-2026-12]] (§ 5.5–5.7). Stara projekcija (ARPDAU $0.03–0.15, 3–8 kupovina mjesečno, 2–4 mjeseca do 100 $) bila je **preoptimistična**:
> - **v1 nema kupovina** (BiH nije merchant zemlja; sve se zarađuje coinima), pa je sav prihod od reklama;
> - ads-only casual igre zarađuju oko **$0.01–0.03 po aktivnom igraču dnevno** (gornja granica $0.05 uz puno igrača iz US/UK/CA/AU).
>
> **Nije garancija** — solo debut na Playu bez budžeta jako varira. Prave brojke dolaze iz AdMoba (prihod, eCPM) i Aptabasea (DAU, zemlje, `pa`/`pi`) poslije builda 21, prvog s ispravnim reklamama ([[analiza-reklame-2026-12-21]]).
>
> *Ažurirano 2026-12-25:* stara projekcija s IAP-om (ARPDAU $0.03–0.15) je zastarjela — ne koristiti je. Kako mjeriti igrače (DAU, D1/D7/D30): [[procjena-igraca|procjena-igraca]].

### Model (pojednostavljeno)

```
Neto prihod / dan ≈ DAU × ARPDAU

DAU     = aktivni igrači dnevno (organski; plaćene instalacije se ne isplate — vidi niže)
ARPDAU  = prihod od reklama po aktivnom igraču dnevno (rewarded ×2 / revive + interstitial između runova)
          US $0.02–0.06 · UK/CA/AU $0.015–0.04 · IN/ID/PH $0.003–0.01
          → organski miks iz cijelog svijeta $0.01–0.02, s puno tier-1 igrača $0.02–0.05
```

**Zašto je sporo na startu:**
- prva igra, nema brenda, algoritam te ne poznaje;
- preuzimanja igara na Playu padaju (−7 % u 2025, −12 % u prvoj polovini 2026);
- **od januara je eCPM 20–40 % niži nego u decembru**, pa decembarske brojke ne treba prenositi na dalje mjesece;
- AdMob isplaćuje tek od praga (~100 USD), pa između „zaradio sam 100 $“ i novca na računu prođe još 2–4 sedmice.

### Tri scenarija (Android, ads-only)

| Scenarij | Instalacije (mjesec 1) | Prosj. DAU (mj. 1–2) | ARPDAU | Prihod / mjesec | **Vrijeme do ~100 USD neto** |
|----------|------------------------|----------------------|--------|-----------------|------------------------------|
| **Pesimistični** (bez marketinga) | 50–300 | 5–20 | $0.01–0.02 | ~$2–12 | **8+ mjeseci, vjerovatno više od godinu dana** |
| **Realistični** (redovan rad: ASO, Reddit, kratki klipovi) | 300–3 000 (najčešće 400–800) | 25–60 | $0.01–0.03 | ~$8–55 | **4–8 mjeseci** |
| **Optimistični** (Google Play featuring ili viralan klip) | 10 000+ | 100–300+ | $0.02–0.05 | ~$60–450 | **1–2 mjeseca** |

**Centar težine:** **4–8 mjeseci** do prvih **100 USD neto**, uz redovan rad na igri i marketingu (5–8 sati sedmično). Ispod 4 mjeseca samo uz **≥ 60–80 DAU s puno igrača iz US/UK/CA/AU** ili uz featuring. Najveća besplatna šansa je featuring: ocjena ≥ 3.8 i izmjerena retencija u prve 4 sedmice, pa Featuring Nomination (≥ 8 sedmica unaprijed) i Indie Games Corner ([[../01-vision/trziste-analiza-2026-12|trziste-analiza]] § 7).

### Što u tvojoj igri pomaže / usporava

| Pomaže | Usporava |
|--------|----------|
| Jedinstven spoj runner + merge + vrt; nijedna igra na Playu to nema | Prvi naslov, nema publike ni brenda |
| Fair F2P (bez energije, tajmera, kupovina) — dobar za retenciju i ocjene | Bez kupovina: sav prihod zavisi od broja igrača i reklama |
| Rewarded na ×2 / revive (igrač bira, više gledanja) | Rewarded ≠ svaki run; interstitial samo na Retry, najviše 1 na 3 Retry-ja i ≥ 3 min razmaka, nikad u prvoj sesiji → manje prikaza od prosjeka |
| Featuring, Reddit / Godot zajednice, kratki klipovi (€0–115 za 6 mjeseci) | Od januara eCPM −20–40 % |
| Igrači iz US/UK/CA/AU (najveći eCPM) | Casual igrači zapinju oko levela 15–20; sadržaj angažovanima traje 3–4 sedmice |

### Plaćene instalacije

- **Ne isplate se kao kanal rasta:** instalacija u US košta $1.5–4.8, a igrač za 90 dana donese oko **$0.55** od reklama.
- **Test od 50–100 €** ima smisla samo kao **provjera retencije**, u jeftinim zemljama s engleskim (Filipini, Malezija). Pokrenuti ga tek kad organski D1 bude ≥ ~25 % i D7 ≥ ~5 %.
- Ponovo razmotriti tek kad izmjereni prihod po igraču (LTV) pređe cijenu instalacije.

### Koliko DAU treba? (brza formula, samo reklame)

| Avg ARPDAU | DAU za ~100 USD u **60 dana** | DAU za ~100 USD u **90 dana** |
|------------|-------------------------------|-------------------------------|
| $0.01 | ~167 | ~111 |
| $0.02 | ~83 | ~56 |
| $0.03 | ~56 | ~37 |
| $0.05 | ~33 | ~22 |

### Praktičan zaključak za iOS trigger (~99 USD)

1. **Planiraj 4–8 mjeseci** Android-only rada (updates, marketing bez budžeta, featuring prijava), ne pasivno čekanje.
2. **Ne računaj** da će plaćene instalacije donijeti 100 $ — trošak je veći od prihoda po igraču.
3. **Prvi payout** na AdMobu ima **prag ~100 USD**; kad prvi put stigneš do 99 $, računaj **+2–4 sedmice** do isplate.
4. **Alternativa:** ako želiš iOS u fiksnom roku (npr. 6 mjeseci), **odvoji 99 USD iz štednje** i iOS tretiraj kao investiciju; prihod s Androida neka bude bonus.

---

## Što je već spremno (ne troši novac)

- [x] Privacy policy URL (GitHub Pages)
- [x] EN store listing + 8 screenshotova
- [x] Android debug APK + export pipeline
- [x] iOS export pipeline (GHA) — **aktivira se u Fazi 4, ne sada**
- [x] AdMob u kodu s pravim jedinicama (standardne jedinice od builda 21, 2026-12-21); IAP hookovi postoje, ali je IAP u v1 isključen (BiH nije merchant zemlja)

## Sljedeći korak (operativno)

> *Ažurirano 2026-12-25:* koraci ispod su urađeni (Play nalog plaćen, launch 2026-12-17). Trenutni koraci: [[CHECKPOINT|CHECKPOINT]].

1. ~~**Faza 1** — [[d0-prelaunch-checklist|d0-prelaunch-checklist]] (Blok A→E)~~ (arhivirano)
2. ~~**Ne** otvarati Play Console dok Faza 1 nije gotova~~
3. ~~Kad D0 ✅ → **25 USD** → [[play-internal-test|D5 internal test]]~~

## Povezano

- [[CHECKPOINT|CHECKPOINT]] — aktivna sekcija D
- [[play-internal-test|play-internal-test]] — runbook (Faza 2)
- [[scope-i-granice|scope-i-granice]] — što mora biti gotovo prije launcha
- [[../05-technical/platforme|platforme]] — Android-first, iOS kasnije
