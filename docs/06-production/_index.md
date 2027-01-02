---
status: koncept
tags: [hub, produkcija]
---

# Produkcija

> Odgovara na: **KADA** i **koliko** gradimo?

## Dokumenti

- [[CHECKPOINT|CHECKPOINT]] — **dnevni operativni vodič** (otvori prvo); jedini izvor istine za fazu/milestone
- [[stanje-sesija|stanje-sesija]] — gdje su stale paralelne sesije (build 23–25, redizajn): grane, commiti, šta je gotovo, šta ostaje
- [[06-production/sljedeci-build/integracija|sljedeći build — integracija]] — grana `claude/next-build-integration-88396f` (bez redizajna): spojene grane build 23–24 i optimizacija, 13 popravki pregleda builda 24, testovi, šta provjeriti na telefonu
- [[06-production/sljedeci-build/qa-kriticar|sljedeći build — QA kritičar]] — strogi QA integracije `6b9a851` prije telefona: matrica ekrana, probe dodirom, kill / Back / ponoć, smoke petlja; nalazi Q-01 … Q-15 s težinom i prijedlogom popravke, lista za telefon
- [[plan-telefon-playtest-1111|plan-telefon-playtest-1111]] — FIX-TEL: ispravke poslije prvog playtesta na telefonu (2026-11-11)
- [[telefon-playtest-1111-izvjestaj|telefon-playtest-1111-izvjestaj]] — FIX-TEL izvještaj: šta je popravljeno, šta nije potvrđeno, lista za telefon
- [[plan-telefon-playtest-1112|plan-telefon-playtest-1112]] — FIX-TEL-2: drugi krug prijava s telefona (2026-11-12)
- [[telefon-playtest-1112-izvjestaj|telefon-playtest-1112-izvjestaj]] — FIX-TEL-2 izvještaj: šta je urađeno, mjerenja, šta provjeriti na telefonu
- [[plan-telefon-playtest-1112b|plan-telefon-playtest-1112b]] — FIX-TEL-3: treći krug prijava s telefona (2026-11-12)
- [[telefon-playtest-1112b-izvjestaj|telefon-playtest-1112b-izvjestaj]] — FIX-TEL-3 izvještaj: Arena štekanje, Level Path, Journal, Muncher, cijene
- [[plan-telefon-playtest-1114|plan-telefon-playtest-1114]] — FIX-TEL-4: balans i 25 levela (2026-11-14)
- [[telefon-playtest-1114-izvjestaj|telefon-playtest-1114-izvjestaj]] — FIX-TEL-4 izvještaj: 25 levela, sanduci, pragovi, Endless, Boost dugme
- [[plan-fix-tel-6|plan-fix-tel-6]] — FIX-TEL-6 glavni plan + 6a zvuk, 6b Reduce motion, 6c Camp štekanje, 6d kamera, 6e tutorijal (2026-12-08)
- [[telefon-playtest-1208-izvjestaj|telefon-playtest-1208-izvjestaj]] — FIX-TEL-6 izvještaj: mjerenja, lekcije vodiča, šta provjeriti na telefonu
- [[produkcija-prijava|produkcija-prijava]] — od završenog closed testa do objave: koraci + nacrt EN odgovora za „Apply for production" (2026-12-10)
- [[aso-google-play|aso-google-play]] — ASO za Google Play: kako Play rangira, lista prije izdanja / prva sedmica / 30 dana, prijedlog naslova i opisa, ključne riječi, In-App Review (2026-12-10)
- [[plan-fix-tel-9|plan-fix-tel-9]] — FIX-TEL-9: 9a grm s pravom nagradom, 9b brže staze, 9c polje bez stropova + Pip hoda, 9d fali resurs → Camp, 9e Camp čuva za boostove, 9f sitnice (2026-12-10) · izvještaj [[telefon-playtest-1210-izvjestaj|1210]]
- [[plan-fix-tel-10|plan-fix-tel-10]] — FIX-TEL-10 (plan za build 21, 2026-12-17/18): 10a polje samo od pređenog levela / 2+ min Endlessa, 10b Camp Recommended / Not recommended to sell + crvena tačka, 10c run druga staza uz malo povlačenja, 10d reklame ponovni pokušaj + dijagnostika, 10e glatka berba na polju, 10f hitno tehničko (kategorija Game, sigurniji save, Auto Backup), 10g brze dorade (Mochi, Pip tap, Rate, Sell all)
- [[analiza-poslije-builda-21|analiza-poslije-builda-21]] — duboka analiza 2026-12-18: šta ostaje poslije builda 21 (hitni tehnički nalazi, rokovi, zarada, rast, analitika, 86 ideja koje čekaju, odluke za vlasnika)
- [[plan-build-21|plan-build-21]] — **glavni plan builda 21 (v1.0.2)**: P0–P13, svaki korak dobije pod-plan u `build-21/`; odluke vlasnika 2026-12-21, tutorijal, bez Practice runova, težina 1–15
- [[analiza-reklame-2026-12-21|analiza-reklame-2026-12-21]] — zašto build 20 nema reklama: AdMob jedinice s „Partnersko licitiranje“ → HTTP 403, 0 zahtjeva; popravka u buildu 21 (nove jedinice + provjera na emulatoru)
- [[plan-build-22|plan-build-22]] — sve što ne ide u build 21 (2026-12-18), poredano po vremenu: build 22 zadržavanje i ocjena, build 23 Ember Fen + Featuring, februar po podacima, kasnije, v2, tehnika, posao vlasnika
- [[plan-fix-tel-8|plan-fix-tel-8]] — FIX-TEL-8: 8a rasipanje u runu, 8b polje (bug sivila, sjeme uz berbu), 8c dnevni sanduk, 8d raritet samo bojom, 8e boostovi + korpa (2026-12-09) · izvještaj [[telefon-playtest-1209b-izvjestaj|1209b]]
- [[plan-fix-tel-7|plan-fix-tel-7]] — FIX-TEL-7 Home redizajn: 7a prostor ispod kartica, 7b dugme Back, 7c berba cvijeća na polju, 7d dnevni sanduk (2026-12-09)
- [[telefon-playtest-1209-izvjestaj|telefon-playtest-1209-izvjestaj]] — FIX-TEL-7 izvještaj: analiza polja, simulacija berbe, šta provjeriti na telefonu
- [[play-uploads|play-uploads]] — dnevnik uploada na Play (version code); čita ga kapija `release-check.ps1`
- [[plan-arhitektura-refaktor|plan-arhitektura-refaktor]] — kod arhitektura refaktor (nakon CAMP-06)
- [[_archive/d0-prelaunch-checklist|d0-prelaunch-checklist]] — Faza 1 checklist (prije Play $25), arhiviran 2026-12-25
- [[troskovi-launcha|troskovi-launcha]] — naknade store + faze objave (Android → iOS)
- [[procjena-igraca|procjena-igraca]] — koliko će ljudi igrati: retencija, DAU, brojač u igri, kalkulator, odluka o analitici (RET-01)
- [[testiranje|testiranje]] — playtest prvog iskustva + protokol closed testa
- [[scope-i-granice|scope-i-granice]] — što JE i što NIJE u v1
- [[ads-only-coini-izvjestaj|ads-only-coini-izvjestaj]] — v1 samo s reklamama: IAP stvari za coine, cijene, šta nije testirano (2026-10-27)
- [[verzije-nakon-launcha|verzije-nakon-launcha]] — v1.1+ parking (ne planirati detaljno sada)
- [[ideje-roadmap-implementacije|ideje-roadmap-implementacije]] — build order F0–F9 (staro, vidi CHECKPOINT za trenutno stanje)
- [[rizici|rizici]] — što može poći po zlu
- [[store-listing-en|store-listing-en]] — EN Play / App Store copy (D4)
- [[store-screenshots|store-screenshots]] — screenshot plan + capture
- [[_archive/_index|_archive/]] — arhivirani workflow dokumenti (RADIONICA-razvoj, milestone-i, roadmap)

## Povezano

- [[../05-technical/_index|← Tehničko]]
- [[../00-home|Home]]
- [[../07-meta/_index|Meta →]]
