---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, play, upload, verzije]
povezano:
  - CHECKPOINT
  - play-internal-test
  - plan-telefon-playtest-1111
ai_sažetak: "Dnevnik uploada na Google Play: jedan red po AAB-u (datum, version code, traka, šta je u njemu, rezultat kapije). scripts/release-check.ps1 čita zadnji code odavde i ne da build s istim ili manjim."
---

# Play uploadi

> Roditelj: [[06-production/_index|06-production]] · Kapija: `scripts/release-check.ps1` (mora završiti s `RELEASE OK`) · Pravila: [[plan-telefon-playtest-1111|plan-telefon-playtest-1111]] § 3a

**Kako se koristi:** poslije svakog uploada dodaj red na dno tablice. Kapija čita najveći `Code` iz tablice i odbija build čiji `version/code` nije veći — zato red upiši **tek kad je AAB stvarno uploadan**.

*Od 2026-12-29 (review N-31, N-32):*

- Kapija na `RELEASE OK` sama upiše AAB u `release-history.json` (code, verzija, veličina, SHA-256, commit). Commitaj ga uz red ovdje.
- Code koji je već dobio AAB iz drugog commita kapija ne pušta, jer je taj AAB možda na Playu. Ime verzije mora biti veće od prethodnog builda.
- Veličina AAB-a se poredi s prethodnim buildom: upozorenje kod rasta, pad iznad granice. Granice su u `scripts/release/release-limits.json`.
- Build 21 i 22 su u istoriju upisani naknadno, iz uputa za upload.

| Datum | Code | Verzija | Traka | Šta je u buildu | Kapija |
|-------|------|---------|-------|------------------|--------|
| 2026-11-10 | 10 | 1.0.1 | internal | Prvi build na telefonu: visok ekran bez crnih traka, zeko u runu. **Bez skinova i Nibbsa** (greske-katalog #63), raspored i dodir #64, #65 | nije postojala |
| 2026-11-17 (upisano; upload između 14. i 17.) | 14 | 1.0.1 | internal | FIX-TEL-4: 25 levela po sezoni, level najviše 2 min, pragovi sezona 40 / 45 / 50, sanduci Level Patha, Endless jači, Boost dugme u boji tiera. Vlasnik testirao na telefonu: sve u redu | RELEASE OK |
| 2026-11-21 | 15 | 1.0.1 | internal | FIX-TEL-5: roza tačka na Play dugmetu (visok telefon), Journal NEW samo za novi tier, jednokratni reset napretka (SAVE_RESET_EPOCH 1). Vlasnik potvrdio na telefonu: sve u redu | RELEASE OK |
| 2026-12-11 | 20 | 1.0.1 | **production — OBJAVLJENO 2026-12-17** (poslano 2026-12-11, pregled ~6 dana; upravljano objavljivanje isključeno — za prvo objavljivanje ne radi, izašlo samo po odobrenju) | Prvo produkcijsko izdanje: FIX-TEL-6…9 (builds 16–19) + analitika Aptabase (RET-01, EU, bez ID-a). Play: 46,4 MB za novu instalaciju; 2 žuta upozorenja (nema datoteke za demaskiranje, nema simbola za nativni kod), ne blokiraju | RELEASE OK |
| 2026-12-22 | 21 | 1.0.2 | internal (uploadao vlasnik 2026-12-22; u produkciju još nije pušten) | Build 21 (plan-build-21, P0–P13): novi Camp (Recommended / Not recommended to sell, crvena tačka, Sell all extra), tutorijal na Levelu 1 bez Practice runova, druga staza kraćim potezom, Revive s odbrojavanjem i pauza kad igra ode u pozadinu, nove AdMob jedinice (ADS OK na emulatoru; telefon „Alem telefon" upisan kao AdMob testni uređaj), glatka berba, polje raste od pređenih levela, 3D ikona, jedan ekran pri pokretanju, Next level, Mochi, kategorija Game, sigurniji save, Auto Backup. Vlasnik potvrdio na telefonu 2026-12-22: sve radi, reklame se prikazuju kao „Test Ad"; tražio nove izmjene (build 22). Preporuka: Promote release → Production | RELEASE OK |

## Sljedeći (još nije uploadan)

- **Code 22** — izmjene koje je vlasnik tražio poslije probe builda 21 na telefonu (2026-12-22); plan u [[plan-build-22|plan-build-22]]. *Ažurirano 2026-12-25:* AAB 1.0.3 / code 22 prošao kapiju 2026-12-24 (`RELEASE OK` iz `985565b`); čeka upload, uputa [[upload-build-22]].
- **Code 16 · 1.0.1 · internal / zatvoreni test** — FIX-TEL-6: zvuk swipea, jači Reduce motion, Camp bez štekanja poslije runa, safe area (kamera), novi vodič (15 lekcija). Napredak se NE briše. Izvještaj: [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]]. ~~Kad ga uploadaš, upiši red u tablicu.~~ *Ažurirano 2026-12-25:* više ne čeka — FIX-TEL-6 je ušao u build 20 (produkcija od 2026-12-17). AAB code 16 je prošao kapiju 2026-12-08; upload: nije zabilježeno.
- **Code 17, 18, 19 · 1.0.1** — *Dodano 2026-12-25 (falili su):* code 17 = FIX-TEL-7 (kapija 2026-12-09, [[telefon-playtest-1209-izvjestaj|1209]]), code 18 = FIX-TEL-8 (kapija 2026-12-09, [[telefon-playtest-1209b-izvjestaj|1209b]]), code 19 = FIX-TEL-9 (kapija 2026-12-10, [[telefon-playtest-1210-izvjestaj|1210]]). Sve je ušlo u build 20. Upload na interni ili zatvoreni test: nije zabilježeno (provjeriti u Play Console → App bundle explorer).

- **Code 13 · 1.0.1 · internal** — (ako je uploadan, upiši i njega u tablicu) FIX-TEL-3: Arena štekanje pri tapu na vreću, Level Path (swipe, gašenje pri odlasku s Homea), Journal ★T1 iz runa, Muncher jači, pragovi sezona 30 / 35 / 40, Boostovi po levelu u T3 cvjetovima. Izvještaj: [[telefon-playtest-1112b-izvjestaj|telefon-playtest-1112b-izvjestaj]]. ~~Kad ga uploadaš, upiši red u tablicu.~~ *Ažurirano 2026-12-25:* više ne čeka — ušao u build 14 i kasnije; upload: nije zabilježeno.
- **Code 12 · 1.0.1 · internal** — (ako je uploadan, upiši i njega u tablicu) FIX-TEL-2: run (kontakt glavom, vjetar ×5, odbrojavanje poslije pauze, Endless Pace 10 s), Home (Ormar, Basket desno, glatki paneli), Camp trejd bez štekanja, Journal „Loading…", Arena cap 200. Izvještaj: [[telefon-playtest-1112-izvjestaj|telefon-playtest-1112-izvjestaj]]. ~~Kad ga uploadaš, upiši red u tablicu.~~ *Ažurirano 2026-12-25:* više ne čeka — ušao u build 14 i kasnije; upload: nije zabilježeno.
- **Code 11 · 1.0.1 · internal** — (ako je uploadan 2026-11-11 / 12, upiši i njega u tablicu) FIX-TEL: skinovi / novi Pip / Nibbs u buildu, svi omjeri ekrana, Shop skrol prstom, sjeme u Areni, „Continue", kraj merge runde, Camp, Journal bez gradnje pri ulasku. Izvještaj: [[telefon-playtest-1111-izvjestaj|telefon-playtest-1111-izvjestaj]]. ~~Kad ga uploadaš, premjesti ovaj red u tablicu.~~ *Ažurirano 2026-12-25:* više ne čeka — ušao u build 14 i kasnije; upload: nije zabilježeno.

## Povezano

- [[play-internal-test|play-internal-test]]
- [[CHECKPOINT|CHECKPOINT]]
