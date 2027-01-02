---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, plan, backlog, ideje, build-22, poslije-launcha]
povezano:
  - plan-fix-tel-10
  - analiza-poslije-builda-21
  - verzije-nakon-launcha
  - scope-i-granice
  - CHECKPOINT
ai_sažetak: "Sve što NE ide u build 21, zabilježeno 2026-12-18 po zahtjevu vlasnika, poredano po vremenu: build 22 (~početak januara: Daily Goals, prozor za ocjenu, niz dana, poklon za povratak, analitika v2), build 23 (~sredina januara: Ember Fen Major update + store + prijava za Featuring), februar (po podacima: medijacija, notifikacije, Zlatni grm, pravi zvukovi), kasnije (34 male dorade), veće stvari / v2 (23), plus tehnika, posao vlasnika, dokumentacija i iOS. Nije implementirano."
---

# Build 22 i dalje — sve što ne ide u build 21

> **2026-12-22:** build 22 (1.0.3) su vlasnikove izmjene poslije probe builda 21 na telefonu → [[plan-build-22a]]. Ovaj spisak (Daily Goals, ocjena, niz dana…) ostaje **backlog za build 23 i dalje**.

> Vlasnik 2026-12-18: „Daj hitne stvari odmah da planiramo za build 21, kao i stvari koje ti ne bi uzele puno vremena … **ostalo sve zabilježi za sljedeći build**.“
> Build 21 = [[plan-fix-tel-10]] (10a–10g). Ovdje je **sve ostalo**, poredano po vremenu i vrijednosti. Detalji i dokazi: [[analiza-poslije-builda-21]].
> Nije implementirano. Prije svakog builda: scope red u [[scope-i-granice]], plan sa testovima, odluke vlasnika.

**Oznake:**
- Veličina: S = sati, M = 1–3 dana, L = sedmica ili više.
- Šifre (G1, K1 …) su iz [[analiza-poslije-builda-21]] § 7.

---

## Build 22 — ~početak januara 2027 (v1.1.1: zadržavanje i ocjena)

**Cilj:** igrači se vraćaju i ostavljaju ocjenu prije prijave za Featuring. Rok za Daily Goals je ~2027-01-07 (sedmica 3 od launcha).

### Ideje
- [x] **G1 Daily Goals (DG-01)** (M): 3 dnevna zadatka i bonus. Polovina backenda već postoji (skriveni Arena dnevni zadatak, `economy/arena.gd`). — 2026-12-25, build 23, grana `claude/daily-goals-7795df`, [[daily-goals]]
- [x] **K1 Prozor za ocjenu unutar igre (In-App Review)** (M): poslije lijepog trenutka (npr. pređena sezona). Treba Android plugin. Dugme „Rate“ već ide u build 21 (g3). → urađeno 2026-12-25, grana `claude/in-app-review-tech-1e71f2`, [[K1-ocjena-i-tehnika]] (prozor na telefonu tek s internal testa).
- [x] **G2 Niz dana** (S–M): dnevni poklon raste kroz 7 dana. Propušten dan ne kažnjava. — 2026-12-24, build 23, grana `claude/daily-streak-b30d57`, [[G2-G4-dnevni-pokloni]] (čeka merge)
- [x] **G3 „Pip te čeka“** (S): poklon kad se igrač vrati poslije pauze. — isto, [[G2-G4-dnevni-pokloni]]
- [x] **G4 Mali dnevni poklon na tap Pipa** (S): nastavak g2 iz builda 21. — isto, [[G2-G4-dnevni-pokloni]]
- [ ] **B15 Endless cilj** (S–M): nagrade za rekorde, cilj kad se pređu svi leveli.
- [ ] **J2 Nova rewarded mjesta** (S–M svako): ×2 dnevni poklon, ×2 škrinje na Level Pathu, ×2 berba ili „izrasti odmah“, dnevni „free coins“ u Shopu. Sve opciono i s limitom. **Samo ako 10d `ad_fail` pokaže da reklame stvarno stižu**; inače prvo medijacija (februar).
- [ ] **C3 Tačka na Arena tabu** (S): kad ima ≥ 50 sjemenki za spajanje. Isti sistem tačaka kao 10b.
- [ ] **B9 „New seed!“** (S): poruka kad u runu prvi put nađeš novu sjemenku.
- [ ] **F4 Brojanje coina u headeru** (S): broj se odbroji gore umjesto skoka.

### Tehnika
- [ ] **Analitika v2** (S–M): prihod po državi i mjestu reklame (AdMob paid event), ekonomija (coini zarađeni i potrošeni, kupovine, prodaja u Campu, upgradeovi), pad i prelaz po levelu L10–L25 (za BAL-01), čitač Aptabase CSV-a za `retention_forecast.py`. → **u kodu za build 23** (grana `claude/analytics-v2-a41dcb`, 2026-12-24): [[build-23/analitika-v2|analitika-v2]]; događaji o greškama čekaju objavu politike.
  - + **tutorijal (T16 iz [[analiza-tutorijala]])**: prvi pad, Skip lekcije vodiča, ishod pristanka (UMP) — da se vidi gdje novi igrač odustane. Ide uz izmjenu politike privatnosti za događaje o greškama, zato ne u buildu 21 (build 21 dodaje samo prekretnicu `level_1`).
- [ ] **Događaji o greškama** (S): jednom dnevno „prošla sesija završila nečisto“, „save vraćen iz backupa“, „save nečitljiv“ (uz 10f3). **Prvo** izmijeniti politiku privatnosti i Data safety.
- [x] **Save iz novije verzije igre** (S, → [[K1-ocjena-i-tehnika]] (b)): ne prepisivati ga starijom verzijom. Bitno sad kad Auto Backup (10f4) vraća save s drugog telefona.
- [x] **Dev „test vreća“ po defaultu isključena** (S, → [[K1-ocjena-i-tehnika]] (c)): izazvala greške #84 i #91; uz provjeru testova koji je očekuju.
- [x] **Testovi s mjerenjem vremena otporni na opterećenje** (S, iz P13 builda 21, [[greske-katalog]] #95 → #115, [[K1-ocjena-i-tehnika]] (d)).
  - `camp_sell_sections` (skok izbora): brojač pokrenutih skokova umjesto `is_jumping()` u jednom trenutku.
  - `run_lane_swipe` (druga staza 96 ms < 120 ms) i `level_path` („hop from stone 7“): isto, ne oslanjati se na pravo vrijeme frejma.
  - `field_harvest_fast_tap`: šesti tap je ~460 ms i kad test radi sam, a ostali ~200 ms. Provjeriti šta se tad dešava (prvi komad sjemena ili bazen rasipanja?) i ima li isti zastoj na telefonu.
    - Build 23 (d): test više ne pada od zastoja (pojedinačna granica bez najdužeg frejma); **uzrok zastoja nije istražen** — ostaje otvoreno.

---

## Build 23 — ~sredina januara 2027 (Major update: Ember Fen + store)

**Cilj:** Major update s Ember Fenom, novim screenshotovima i videom. *Ispravka 2026-12-25 (forma provjerena 2026-12-24):* Featuring Nomination **ne prima ažuriranja** („We do not accept requests for the featuring of title updates“). Igra se prijavljuje kao **nova** (do 120 dana od launcha 2026-12-17): poslati **2027-01-18** sa željenim datumom **2027-03-18**, a zadnji dan slanja je 2027-02-19 (za 2027-04-16). Build 23 je argument u prijavi, a ne razlog za nju. Detalji: [[06-production/build-23/featuring-store-paket|featuring-store-paket]] § 1.

- [x] **E1 Ember Fen, 8. sezona** (S–M): ~90 % gotova. Treba cijena, redoslijed, `"soon": false`, playtest i tekst „8 meadows“ u storeu. → 2026-12-24 urađeno na grani `claude/ember-fen-trophy-34fbdf` ([[06-production/build-23/ember-fen-trofej|ember-fen-trofej]]); store tekst je samo prijedlog.
- [x] **D3 Sezonski trofej** (S–M): nagrada ili vijenac kad svih 13 mjesta na polju izraste. → 2026-12-24: vijenac na polju + 300 coina jednom po sezoni ([[06-production/build-23/ember-fen-trofej|ember-fen-trofej]]).
- [ ] **K3 Novi screenshotovi** (M): iz trenutnog builda, sa snimkom „25 levels“, bez starog Home ekrana i ★.
- [ ] **K2 Video za store** (S–M): 15–30 s.
- [ ] **K9 Prijava za Featuring**, pitch deck, press kit stranica, Indie Games Corner, Reddit. *Ispravka 2026-12-25:* Indie Games Corner **do ~2027-01-15**, čim je ocjena ≥ 3.8; nova igra se ističe „1-2 months after the release date“, a 10 sedmica važi samo za igre koje tek izlaze. Paket je gotov kao nacrt ([[06-production/build-23/featuring-store-paket|featuring-store-paket]]), press kit u `marketing/press/`, a koraci za video u [[06-production/build-23/k2-video-movie-maker|k2-video-movie-maker]].
- [ ] Play kartica „Major update“ (promotivni sadržaj).

---

## Februar 2027 — po pravim podacima

- [ ] **J5 Medijacija** (M): uključiti 2–4 od 17 adaptera koji već leže u projektu. Diže popunjenost reklama. Treba račune mreža, `app-ads.txt`, UMP listu partnera i politiku privatnosti.
- [ ] **J6 Filter T** (S, uslovno): samo ako i s PG ima puno „no fill“. Odluka vlasnika.
- [ ] **J4 A/B interstitiala i dnevni limit** (S).
- [x] **G5 Lokalne notifikacije uz pristanak** (M): max 1 dnevno („Tvoje polje je procvjetalo“). → urađeno ranije, za build 24 (vlasnik 2026-12-25, grana `claude/notifications`): [[notifikacije]].
- [ ] **B1 Zlatni grm** (S–M): jednom po runu daje sigurnu rijetku sjemenku.
- [ ] **D2 16 sezonskih Pip interakcija** (M): podaci postoje.
- [ ] **I1 Pravi zvukovi i muzika** (M): danas je svih 83 zvuka generisano.
- [ ] **K4 A/B test store listinga** (S): kad bude ~100 posjeta dnevno. Plan (2026-12-25): [[06-production/build-23/k4-ab-test-plan|k4-ab-test-plan]].
- [ ] **K5 Njemački store listing** (S–M): prvi korak lokalizacije. Lokalizacija je danas OUT v1, pa treba odluka. Nacrt teksta (2026-12-25): [[06-production/build-23/store-listing-de|store-listing-de]].
- [ ] **BAL-01** (M): zid na L15–20 po podacima iz analitike v2 i nova simulacija (25 levela, polje, 10a).
- [ ] **Remote config** (S): JSON na GitHub Pages za učestalost reklama bez novog builda.

---

## Kasnije — male dorade (34, kad bude vremena)

- [ ] **A1** Nacrtana ruka i kartice u tutorijalu, umjesto strelice
- [ ] **A2** Uvod od jedne rečenice: „Pomozi Pipu da vrati boje“
- [ ] **A3** Savjet „Bush bonus!“ (samo ako igrači ignorišu grmove)
- [ ] **B2** Kombo grmova: 2–3 zaredom daju više coina
- [ ] **B5** Bala sijena kao treća prepreka (crtež postoji)
- [ ] **B8** Korpa vidljiva na Pipovim leđima u runu
- [ ] **B10** Sjaj kad tijesno izbjegneš prepreku
- [ ] **B11** Puls kad 3× zaredom pokupiš sjemenku iz korpe
- [ ] **B12** Dvostruki „+2“ za blizance
- [ ] **B14** Izbor težine za Endless
- [ ] **C1** Dugi pritisak na sjemenku istakne sve iste
- [ ] **C2** Muncher nosi sjemenku 0.3 s, da je stigneš spasiti
- [ ] **C4** Vibracija kad sjemenka dođe do para
- [ ] **C7** Iste sjemenke se „pogledaju“
- [ ] **C8** Objašnjenje na tap brojača zaliha
- [ ] **C9** Sezonska boja na oznaci zaključavanja
- [ ] **D4** Izrastao cvijet daje +1 % za svoju vrstu
- [ ] **D5** Red koji pokazuje šta sljedeći nivo upgradea donosi
- [ ] **D6** Cvijet leti od cijene do trake nivoa
- [ ] **D7** Pip drži plijen iz zadnjeg runa
- [ ] **D8** Puls diska pri prvoj berbi
- [ ] **D9** Breskvasta tačka kad se može otključati nova sezona
- [ ] **D10** (ostatak) Pip hoda do ormara
- [ ] **E3** „Sjemenka sedmice“
- [ ] **F2** Kvačica po ispunjenom uslovu sezone
- [ ] **F3** „Kept half“: izgubljeni čipovi izblijede
- [ ] **H4** „Probaj“ izgled u Shopu prije kupovine
- [ ] **H5** Detalji cvijeta u Journalu
- [ ] **H6** Zabrinuto Pipovo lice u HUD-u
- [ ] **H7** Kratki tekstovi o svijetu igre
- [ ] **I2** Ambijent zvuk jača kako se vrt puni
- [ ] **I4** Kremaste ikone umjesto Kenney ikona
- [ ] **I5** Mali motiv po plaćenoj sezoni
- [ ] **K11** Mod za ljevake
- [ ] **K10** Rijetkost i za daltoniste: oblik okvira, ne samo boja (**odluka vlasnika**)

---

## Veće stvari / v2 (23, traže odluku ili puno vremena)

- [ ] **B3** Vrijeme u runu (sunce, kiša)
- [ ] **B4** Krtica kao prepreka
- [ ] **B6** Formacije prepreka
- [ ] **B7** Korpa s 3 vrste sjemenki
- [ ] **B13** Generator levela (vjerovatno zastario — odluka)
- [ ] **B16** Privremeni boostovi (štit, 2×)
- [ ] **C6** „Dew Pair“ mehanika
- [ ] **E2** Ukrasi staza
- [ ] **E4** Više zona u Campu
- [ ] **E5** Sezonski eventi (bez popusta i odbrojavanja)
- [ ] **G6** Dnevni izazov run
- [ ] **G7** Play Games dostignuća i ljestvica
- [ ] **G8** Cloud save i račun
- [ ] **G9** Kartica za dijeljenje otkrića
- [ ] **H1** Bramble, lisica
- [ ] **H3** Veći katalog kozmetike
- [ ] **I3** Ukrasne strane za tablet
- [ ] **J1** Kupovine pravim novcem (blokirano: BiH nije merchant zemlja)
- [ ] **J3** Interstitial pri izlasku iz Arene (samo uz A/B)
- [ ] **J7** Kozmetički battle pass (treba IAP)
- [ ] **K6** Prava lokalizacija igre
- [ ] **K7** Manji paket (R8, template bez 3D)
- [ ] **K8** iOS (vidi ispod)

---

## Tehnika (bez žurbe, redom)

- [ ] **CI** (M): GitHub Actions s headless GUT testovima i smoke testovima na čistom saveu pri svakom pushu; popraviti `if:` u `ios-xcode-export.yml`.
- [ ] **Faza 8: izvlačenje koda iz `game_state.gd`** (M–L): 2860 redova, poslije refaktora u septembru bilo je 1898. Raditi poslije 10a i 10b.
- [ ] **Performanse na jeftinom telefonu** (M): FPS i RAM u runu, Areni i hubu; definisati minimalni uređaj; pregledati pre-launch report i vitals.
- [ ] **Vremenski osjetljivi testovi** (S–M): neka čekaju stanje, a ne vrijeme.
- [ ] **Godot 4.7.x zakrpa** (M): novi templatei, provjera u `android-export.ps1:76`, novi zip sa simbolima.
- [ ] **API 37** (M): Play rok ~avgust 2027; planirati za proljeće 2027.
- [ ] **Arhivirati AdMob Android binarne fajlove** (S): danas su u `.gitignore`.
- [ ] **Mrtva varijabla `skip_debug_season_unlock`** (S): postavljaju je mnogi dev testovi; ukloniti zajedno s njima.

## Posao vlasnika (van koda)

- [ ] Backup keystorea i lozinke van laptopa (ne samo Grok chat).
- [ ] W-8BEN (US porez) u AdMobu.
- [ ] Porez u BiH, obrt ili d.o.o.: računovođa.
- [ ] Simboli za build 20 (Play Console → App bundle explorer → Downloads).
- [ ] Email upozorenja za Android vitals; prvu sedmicu vitals gledati svaki dan.
- [ ] Odgovori na recenzije (šabloni u `aso-google-play.md`).
- [ ] Sedmična rutina od 15 min (instalacije, D1/D7, AdMob, recenzije), mjesečno D30.
- [ ] Tagovi u Play Consoleu (P4), pre-launch report (P6), provjera bez interneta (P7).
- [ ] IAP strategija: firma u podržanoj zemlji i dvojna cijena €/coini. Dugoročno.

## Dokumentacija (S, kad bude vremena)

- [ ] Očistiti zastarjelo iz [[analiza-poslije-builda-21]] § 10: CHECKPOINT launch blok i sekcija za period poslije launcha, `arhitektura`, `resursi-save`, `sigurnost`, `signali-komunikacija`, `platforme`, `iap-billing-setup`, `admob-setup`, `scope-i-granice` (20 vs 25 levela), `verzije-nakon-launcha`, `ideje-kad-predloziti`, `ekonomija`, `monetizacija`, `troskovi-launcha`, `otvorena-pitanja`, `play-uploads` (kodovi 16–19), `app-ads/README`.

## iOS (Faza 4, kasnije)

- [ ] **Prvo:** van Androida reklame i kupovine u release buildu moraju se zatvoriti, a ne ići u „stub“ (danas bi iOS dao nagradu poslije lažne reklame od 1.2 s).
- [ ] Zatim:
  - Team ID, verzija i ikone u presetu;
  - tačan privacy manifest;
  - ATT poruka i SKAdNetwork;
  - AdMob iOS ID;
  - StoreKit;
  - Mac ili potpisivanje na CI-ju;
  - $99 godišnje.

## Male odluke iz playtestova (kad dođe red)

- Coini iz grma: 3–5 (danas) ili 1–4?
- Camp: meki ili tvrdi pod; tekst „Magnet needs…“ ili „Magnet Lv 3 needs…“?
- Hoda li Pip do cvijeta kad je uključen Reduce motion?
- Kako tumačiti „sjemenka s polja jednom dnevno“?

## Povezano
- [[plan-fix-tel-10]] · [[analiza-poslije-builda-21]] · [[verzije-nakon-launcha]] · [[scope-i-granice]] · [[CHECKPOINT]]
- [[_index|← Produkcija]]
