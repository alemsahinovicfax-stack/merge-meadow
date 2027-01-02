---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, odluke, vlasnik, build-23, build-24, featuring]
povezano:
  - dizajn-sljedeci-talas
  - daily-goals
  - G2-G4-dnevni-pokloni
  - ember-fen-trofej
  - K1-ocjena-i-tehnika
  - analitika-v2
  - male-stavke
  - featuring-store-paket
  - arena
  - journal-sezona
  - CHECKPOINT
ai_sažetak: "Sve odluke za vlasnika iz pod-planova builda 23 i 24, Featuring paketa i dizajna sljedećeg talasa (stanje 2026-12-25), na jednom mjestu i jednostavnim jezikom: za svaku pitanje, šta je sesija uradila, preporuka i koliko posla traži drugačiji izbor; grupisano po hitnosti (prije builda 23, prije Featuring prijave, build 24, može čekati), s listom 10 najvažnijih na vrhu."
---

# Odluke za vlasnika — sve na jednom mjestu

> **Stanje 2026-12-25.** Skupljeno iz planova svih sesija koje sada rade. Nijedna sesija nije čekala tvoj odgovor: svaka je uradila ono što je preporučila. Ako se slažeš s preporukom, ne radiš ništa.
>
> **Kako čitati:** svaka odluka ima četiri dijela:
> - **pitanje**;
> - **šta je urađeno** (šta je sesija izabrala i šta je sada u igri ili u planu);
> - **preporuka**;
> - **ako kažeš drugačije** (koliko posla to traži).
>
> **Koliko posla:**
> - **sitno**: jedan broj ili tekst, s provjerom manje od sata;
> - **malo**: par sati;
> - **srednje**: oko dan;
> - **veće**: više dana.

---

## 0. Deset najvažnijih

| # | Odluka | Kad | Preporuka ukratko |
|---|---|---|---|
| 1 | **Politika privatnosti** prije builda 23 (A1) | prije uploada builda 23 | Odobri novi tekst i objavi ga prije uploada. |
| 2 | **Broj verzije i šta ulazi u build 23** (A2), i upravljano objavljivanje (A3) | prije uploada builda 23 | Verzija 1.1; uključi upravljano objavljivanje. |
| 3 | **Koliko coina daju novi dnevni pokloni** (zadaci, niz dana, Pipov poklon) zajedno (A4) | prije uploada builda 23 | Ostaviti, pa poslije 2 sedmice pogledati statistiku: casual igrač s njima otključa sve besplatne sezone ~19 % brže, a uz build 24 ~27 % brže. |
| 4 | **Niz dana:** propušten dan ne kažnjava, a poslije 7. dana kreće ispočetka (A9, A10) | prije uploada builda 23 | Ostaviti. |
| 5 | **Featuring forma:** pošteno „Android-First“ i samo engleski (B1) | prije ~18. 1. 2027 | Pošalji tako. |
| 6 | **Kako opisati upotrebu AI alata** (press kit, Reddit) (B3) | prije ~15. 1. 2027 | Kratko i pošteno; jedna rečenica je predložena. |
| 7 | **Email za Google forme i željeni datum isticanja** (B4, B5) | prije ~15. 1. 2027 | Adresa podrške igre; datum 18. 3. 2027. |
| 8 | **Video za Play:** pravi ga agent ili ga ti snimiš telefonom (B7) | do ~10. 1. 2027 | Agent, kad je Ember Fen u igri. |
| 9 | **Build 24:** odobriti top 10 i to da novi izvori coina zajedno ubrzaju igru do 12 % (C1, C6) | prije builda 24 | Top 10 da; ubrzanje potvrdi tek kad vidiš statistiku builda 23. |
| 10 | **48 rečenica o cvijeću** za Journal treba pročitati (C11) | prije builda 24 | Pročitaj i ispravi šta ti ne zvuči dobro. |

**Rok koji nije odluka:** Indie Games Corner forma ide čim prosječna ocjena na Playu dođe do 3,8, najbolje do **15. 1. 2027**, jer Google ističe nove igre samo 1–2 mjeseca poslije izlaska ([[featuring-store-paket]] § 2).

---

## A. Treba prije builda 23

### Objava i verzija

**A1 · Politika privatnosti i Data safety** — iz [[analitika-v2]] § 8 (1)
- **Pitanje:** Objaviti novi tekst politike privatnosti prije uploada builda 23?
- **Urađeno:** Tekst je napisan ([[analitika-v2]] § 5 i § 6), ali nije objavljen. Izvještaji o greškama u igri su ugašeni dok se tekst ne objavi; ostala statistika radi.
- **Preporuka:** Da. Pregledaj tekst; glavna sesija ga objavi prije uploada. U Play Consoleu (Data safety) dodaj „Crash logs“, pa se izvještaji o greškama upale u istom buildu.
- **Ako kažeš drugačije:** Build 23 ide bez izvještaja o greškama. Stari tekst politike i tada treba malo ispraviti, jer nova statistika (coini, prelaz levela) nije u njemu. Posao: sitno.

**A2 · Broj verzije builda 23** — iz [[featuring-store-paket]] § 10 (9)
- **Pitanje:** Da li je build 23 verzija 1.1 ili 1.0.4, i šta tačno ulazi u njega?
- **Urađeno:** Nije odlučeno. Bilješke uz izdanje, Play kartica i tekstovi čekaju ovu odluku.
- **Preporuka:** **1.1.** Ember Fen, dnevni zadaci, niz dana i trofej sezone su veliko ažuriranje, a Play kartica „Major update“ to i kaže.
- **Ako kažeš drugačije:** Broj se promijeni za par minuta, ali tekstovi kartice i bilješki se prepišu. Posao: sitno.

**A3 · Upravljano objavljivanje** — iz [[featuring-store-paket]] § 10 (8)
- **Pitanje:** Uključiti „Managed publishing“ u Play Consoleu za build 23, da ažuriranje i kartica izađu istog dana?
- **Urađeno:** Ništa (to se uključuje u Play Consoleu).
- **Preporuka:** Da.
- **Ako kažeš drugačije:** Ažuriranje izađe čim ga Google odobri, a kartica možda dan-dva kasnije. Posla nema.

### Ekonomija novih dnevnih poklona

**A4 · Koliko novi dnevni pokloni ubrzaju igru** — iz [[daily-goals]], [[G2-G4-dnevni-pokloni]], [[dizajn-sljedeci-talas]] § 11.9
- **Pitanje:** Da li su dnevni zadaci (100 C + 3 sjemenke), niz dana (75–150 C) i Pipov poklon (20 C + 1 sjeme) zajedno previše?
- **Urađeno:** Svaka sesija je provjerila samo svoj dio. Simulacija sva tri dijela zajedno, kad igrač svaki dan uzme sve:

  Model: igrač igra 25 minuta dnevno.

  | | casual | prosječan | vješt |
  |---|---|---|---|
  | coini dnevno u prve 2 sedmice, danas | 568 | 861 | 1744 |
  | isto, s buildom 23 | 748 (+32 %) | 1045 (+21 %) | 1873 (+7 %) |
  | dan kad otključa zadnju besplatnu sezonu (Amber), danas | 61 | 45 | 22 |
  | s buildom 23 | 50 (−19 %) | 38 (−16 %) | 21 (−4 %) |
  | s buildom 23, a igrač uradi samo pola zadataka | 53 (−13 %) | 40 (−11 %) | 22 (−3 %) |
  | s buildom 23 i paketom build 24 (C6) | 45 (−27 %) | 35 (−23 %) | 20 (−9 %) |

  Najviše dobija casual igrač, kome je poklon veći dio zarade; to je i bio cilj ovih poklona. Teme se mogu kupiti i coinima i pravim novcem, pa brži coini mogu malo smanjiti kupovine tema novcem.

- **Preporuka:** Ostaviti brojke u buildu 23, jer je cilj ovih poklona da se igrači vraćaju. Statistika v2 broji coine po izvoru, pa ~2 sedmice poslije izlaska vidiš stvarnu zaradu. Ako igrači otključavaju sezone mnogo brže od plana, build 24 dobije manje coina (C6).
- **Ako kažeš drugačije:** Svaka nagrada je jedan broj: npr. zadatak 20 → 15 C, Pipov poklon 20 → 10 C, 7. dan 150 → 120 C. Posao: sitno.

### Dnevni zadaci (G1) — iz [[daily-goals]] § Odluke

**A5 · Gdje se vide zadaci**
- **Pitanje:** Gdje igrač vidi dnevne zadatke?
- **Urađeno:** Pločica „Goals“ na polju, ispod poklona; tap otvori prozor sa tri zadatka.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Zadaci mogu ići u prozor dnevnog poklona (manje vidljivi) ili na poseban tab (previše za tri zadatka). Posao: srednje.

**A6 · Nagrade za zadatke**
- **Pitanje:** Koliko coina daju zadaci?
- **Urađeno:** 20 C po zadatku i bonus 40 C + 3 sjemenke kad su sva tri gotova, ukupno 100 C dnevno.
- **Preporuka:** Ostaviti (vidi A4).
- **Ako kažeš drugačije:** Na primjer samo bonus 75 C + 5 sjemenki, kao dnevni sanduk. Posao: sitno.

**A7 · Nagrada koju igrač nije pokupio do ponoći**
- **Pitanje:** Šta biva s nagradom koju igrač nije pokupio do ponoći?
- **Urađeno:** Sutra se sama doda, uz red „Added from yesterday“.
- **Preporuka:** Ostaviti. Da propadne, to bi bila kazna, a to nije u duhu poštene igre (Pillar 2).
- **Ako kažeš drugačije:** Posao: sitno.

**A8 · Zadaci za novog igrača**
- **Pitanje:** Koje zadatke dobija igrač koji još nije spajao u Areni?
- **Urađeno:** Dok igrač prvi put ne spoji cvijeće u Areni, zadaci su samo run, plijen i berba.
- **Preporuka:** Ostaviti, jer novi igrač još ne zna gdje je Arena.
- **Ako kažeš drugačije:** Arena od prvog dana. Posao: sitno.

**Još tri iz istog plana, sve „ostaviti“:**
- Lekcija u vodiču za zadatke se ne dodaje, jer su pločica i tačka dovoljno jasne (lekcija: malo posla).
- Politika privatnosti se zbog zadataka ne mijenja, jer je već pokriva rečenica o napretku u igri (može se dodati u A1: sitno).
- Stari skriveni Arena zadatak: D9.

### Niz dana i Pipovi pokloni (G2–G4) — iz [[G2-G4-dnevni-pokloni]] § Odluke

**A9 · Propušten dan**
- **Pitanje:** Šta se desi s nizom kad igrač propusti dan?
- **Urađeno:** Niz **stane** i čeka: broje se dani kad je poklon uzet, a ne kalendarski dani.
- **Preporuka:** Ostaviti. Niko ništa ne gubi, pa nema straha da će nešto propustiti.
- **Ako kažeš drugačije:** Niz padne jedan korak. Posao: sitno.

**A10 · Poslije 7. dana**
- **Pitanje:** Šta biva poslije 7. dana niza?
- **Urađeno:** Niz kreće opet od 1. dana, pa svake sedmice stiže veliki 7. dan.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Niz ostane na 7. danu zauvijek, a to je trajno ~60 % veći dnevni poklon. Posao: sitno.

**A11 · Brojke niza**
- **Pitanje:** Koliko daje svaki dan niza?
- **Urađeno:** 75 / 80 / 85 / 90 / 100 / 110 / 150 C i 5 / 5 / 6 / 6 / 7 / 7 / 8 sjemenki (7. dan rijetke). 1. dan je isti kao današnji poklon, pa niko ne dobije manje nego danas.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

**A12 · Bez odbrojavanja na poklonu**
- **Pitanje:** Smije li dnevni poklon imati odbrojavanje?
- **Urađeno:** „Back in 5h“ postaje „Tomorrow: Day N“. To je bilo jedino odbrojavanje u poklonu.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

**A13 · „Pip te čeka“**
- **Pitanje:** Šta dobija igrač koji se vrati poslije pauze od nekoliko dana?
- **Urađeno:** Kad se igrač vrati poslije 3 ili više dana, Pip mu da 150 C + 6 rijetkih sjemenki. Poklon ne raste s dužinom pauze, pa se odsustvo ne isplati.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Drugi prag (npr. 5 dana) ili drugi iznos. Posao: sitno.

**A14 · Pipov mali dnevni poklon**
- **Pitanje:** Koliki je Pipov mali dnevni poklon?
- **Urađeno:** Tap na Pipa jednom dnevno daje 20 C + 1 sjeme. Iznad Pipa je kutija, da se zna da poklon čeka.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Npr. 10 C. Posao: sitno.

### Ember Fen i trofej sezone (E1 + D3) — iz [[ember-fen-trofej]] § Odluke

**A15 · Cijena Ember Fena**
- **Pitanje:** Koliko košta Ember Fen?
- **Urađeno:** 10 000 C, kao sve ostale teme (tvoja odluka od 27. 10. 2026).
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

**A16 · Mjesto Ember Fena**
- **Pitanje:** Na kojem je mjestu Ember Fen među sezonama?
- **Urađeno:** 8. sezona, posljednja tema (poslije Starfall Glade).
- **Preporuka:** Ostaviti. Igračima koji su usred puta red se ne mijenja.
- **Ako kažeš drugačije:** Posao: sitno, ali igračima bi se promijenio red tema.

**A17 · Oznaka „New“ na Ember Fenu u Shopu i na Homeu**
- **Pitanje:** Treba li Ember Fenu oznaka „New“?
- **Urađeno:** Nema je.
- **Preporuka:** Ostaviti bez nje. Ember Fen najavljuju Play kartica i bilješke uz izdanje.
- **Ako kažeš drugačije:** Mala oznaka „New“ dok igrač prvi put ne otvori temu. Posao: malo.

**A18 · Nagrada trofeja**
- **Pitanje:** Kolika je nagrada za trofej sezone i ko ga dobija?
- **Urađeno:** Kad igrač napuni svih 13 mjesta na polju sezone, dobije vijenac; jedan tap daje 300 C, jednom po sezoni. Igrači koji već imaju puna polja dobiju ga uz ažuriranje.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Drugi iznos, ili trofej samo za nova puna polja. Posao: sitno.

**A19 · Tačka dok trofej nije pokupljen**
- **Pitanje:** Gdje se vidi da trofej čeka?
- **Urađeno:** Tačka je na kartici sezone i na tabu Home, kao za nagrade Level Patha.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

### Ocjena u igri i zaštita napretka (K1) — iz [[K1-ocjena-i-tehnika]] § Odluke

**A20 · Kada igra pita za ocjenu**
- **Pitanje:** Kada igra pita igrača za ocjenu?
- **Urađeno:** Samo poslije nagrade na Level Pathu (leveli 5, 10, 15, 20, 25), nikad prvi dan i nikad poslije poraza, najviše jednom u 60 dana. „Prvi dan“ znači kalendarski dan.
- **Preporuka:** Ostaviti. Rjeđe pitanje daje bolje ocjene.
- **Ako kažeš drugačije:** Npr. i poslije novog rekorda u Endlessu, ili drugi razmak. Posao: sitno.

**A21 · Napredak iz novije verzije igre**
- **Pitanje:** Šta igra radi s napretkom iz novije verzije?
- **Kad se ovo desi:** Igrač vrati napredak s drugog telefona, a tamo je imao noviju verziju igre.
- **Urađeno:** Starija igra pokaže njegov napredak, ali ništa ne snima i kaže mu „Update the game“ s dugmetom za Play. Tako se napredak ne izgubi.
- **Preporuka:** Ostaviti. Niko ne ostane zaključan.
- **Ako kažeš drugačije:** Igra se zaključa dok igrač ne ažurira. Posao: malo.

**A22 · Probna vreća sjemenki u editoru**
- **Pitanje:** Da li je probna vreća sjemenki uključena kad igraš iz editora?
- **Urađeno:** Isključena je i kad ti igraš iz Godot editora; uključuje se u Settings → Developer → „Test seeds“.
- **Preporuka:** Ostaviti. Ovo važi samo za tebe; igrači to nikad ne vide.
- **Ako kažeš drugačije:** Posao: sitno.

### Male dorade (B9, F4, C3, B15) — iz [[male-stavke]] § Odluke

**A23 · Tačka na tabu Arena**
- **Pitanje:** Kada gori tačka na tabu Arena?
- **Urađeno:** Tačka gori dok aktivna sezona ima bar 50 sjemenki za spajanje, i kad igrač samo pogleda Arenu.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Tačka se gasi čim igrač otvori Arenu i pali se kad run donese novo sjeme. Posao: malo.

**A24 · Ciljevi u Endlessu**
- **Pitanje:** Koji su ciljevi u Endlessu i šta se računa?
- **Urađeno:** Preživi 1:00 / 2:00 / 3:00 / 4:00 / 5:00 za 50 / 100 / 150 / 250 / 400 C, svaki cilj jednom po sezoni.
  - Vrijeme poslije Revivea se računa, isto kao za rekord.
  - Igrači koji već imaju stari rekord dobiju nagradu na sljedećem Endless runu.
- **Preporuka:** Ostaviti dok se ne provjeri težina levela (D3). Ako igrači redovno prelaze 5:00, dodati 6:00 i 8:00.
- **Ako kažeš drugačije:** Npr. ciljevi samo bez Revivea. Posao: sitno.

**A25 · Brojač coina u headeru**
- **Pitanje:** Kako brojač coina pokazuje zaradu i potrošnju?
- **Urađeno:** Zarada se odbroji naviše, a potrošnja skoči odmah (roze „−N“ već pokazuje šta je potrošeno).
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: malo.

**A26 · Tačka Arene za novog igrača**
- **Pitanje:** Od koliko sjemenki se pali tačka Arene za novog igrača?
- **Urađeno:** Tačka gleda 50 sjemenki, iako se Arena novom igraču otvara već na 8. Prvi spoj ionako vodi vodič.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

**A27 · Gdje se na Level Pathu vidi cilj Endlessa**
- **Pitanje:** Gdje se na Level Pathu vidi cilj Endlessa?
- **Urađeno:** Mala pilula ispod sanduka 25, jer ispod natpisa „Meadow complete!“ nema mjesta.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Smanjiti natpis i pomjeriti Pipa, što mijenja gotov dizajn. Posao: srednje.

### Statistika — iz [[analitika-v2]] § 8 (4)

**A28 · Teški leveli: sve sezone zajedno**
- **Pitanje:** Prelaz levela 10–25 brojati za sve sezone zajedno ili samo za prvu?
- **Urađeno:** Zajedno.
- **Preporuka:** Ostaviti. Uzorak je veći, a level N je jednako težak u svim sezonama.
- **Ako kažeš drugačije:** Posao: sitno.

---

## B. Treba prije Featuring prijave (Indie Corner do ~15. 1., Featuring ~18. 1. 2027)

Sve iz [[featuring-store-paket]] § 10. Ništa nije poslano.

**B1 · Uslovi u Featuring formi**
- **Pitanje:** Forma pita da li ispunjavamo sve uslove. Doslovno ne ispunjavamo dva: istovremeno izdanje na više platformi i prevod na više jezika. Kako odgovoriti?
- **Urađeno:** Ništa nije poslano. Forma sama nudi odgovor „No: Android-First“ i izbor samo engleskog, pa izgleda da Google prima i takve igre.
- **Preporuka:** Pošalji pošteno: „Android-First“ i samo engleski, bez tvrdnji o drugim platformama ili jezicima.
- **Ako kažeš drugačije:** Na pitanje „Ne“ forma se ne može poslati. Posla nema.

**B2 · Mašinski prevod opisa na Playu**
- **Pitanje:** Dodati besplatni Googleov prevod opisa igre (samo opis na Playu, ne igru) na njemački, francuski, španski i brazilski portugalski, uz rečenicu „The game is in English.“?
- **Urađeno:** Nije urađeno. Prevod je danas van plana za v1.
- **Preporuka:** Da, samo opis na Playu. Djelimično pokriva uslov o jezicima i pomaže da igru nađu u pretrazi. Treba dodati red u [[scope-i-granice]].
- **Ako kažeš drugačije:** Ostaje samo engleski. Posla nema.

**B3 · Kako opisati upotrebu AI alata**
- **Pitanje:** Kako u press kitu i na Redditu reći da su AI alati korišteni (dio koda, velik dio izgleda i crteža)?
- **Urađeno:** Predložena je rečenica u [[featuring-store-paket]] § 8.1. Neki subredditi zabranjuju AI crteže (r/indiegames) ili traže oznaku (r/IndieGaming, r/godot).
- **Preporuka:** Kratko i pošteno, predloženom rečenicom ako je tačna. r/indiegames preskočiti.
- **Ako kažeš drugačije:** Druga rečenica, ili samo subredditi bez AI pravila. Posao: sitno, ali mijenja listu subreddita.

**B4 · Email za Google forme**
- **Pitanje:** Koja adresa ide u forme? Google odgovara samo na nju.
- **Urađeno:** Ništa.
- **Preporuka:** Adresa podrške igre (`mergemeadow.support@gmail.com`), da lični email ostane privatan.
- **Ako kažeš drugačije:** Lični email. Posla nema.

**B5 · Željeni datum isticanja**
- **Pitanje:** Koji datum isticanja tražiti od Googlea?
- **Urađeno:** U planu je 18. 3. 2027. Najkasnije može 16. 4. 2027, jer forma prima igre do 120 dana poslije izlaska.
- **Preporuka:** 18. 3. 2027 (8 sedmica poslije slanja forme 18. 1.).
- **Ako kažeš drugačije:** Bilo koji datum do 16. 4. 2027. Posla nema.

**B6 · Press kit stranica**
- **Pitanje:** Objaviti press kit stranicu na internetu?
- **Urađeno:** Stranica je gotova (`marketing/press/`), ali nije objavljena.
- **Preporuka:** Da, kad popuniš polja označena `[FILL]` (lista u `marketing/press/README.md`). Agent je objavi uz politiku privatnosti.
- **Ako kažeš drugačije:** Forme se mogu poslati i bez nje. Posla nema.

**B7 · Video za Play**
- **Pitanje:** Video od 27 sekundi: da li ga pravi agent iz same igre (varijanta A) ili ga ti snimaš telefonom (varijanta B)?
- **Urađeno:** Plan za A je gotov ([[k2-video-movie-maker]]).
- **Preporuka:** **A**, kad Ember Fen bude u igri: slika je uvijek čista, a ti ne trošiš vrijeme. Ti samo pogledaš video i staviš ga na YouTube.
- **Ako kažeš drugačije:** B: tvoje vrijeme (snimanje i rezanje), a slika zavisi od telefona. Posao za agenta: nema.

---

## C. Build 24

### Dizajn sljedećeg talasa — iz [[dizajn-sljedeci-talas]] § 0.2

**C1 · Top 10 za build 24** (Q5)
- **Pitanje:** Da li build 24 radi top 10 iz dizajna sljedećeg talasa?
- **Urađeno:** Lista je u [[dizajn-sljedeci-talas]] § 0.1, uz redoslijed u § 9. Arena (#9) i Journal sa „sezona spremna“ (#6, #8) se već kodiraju na svojim granama.
- **Preporuka:** Odobri.
- **Ako kažeš drugačije:** Svaka stavka može ispasti ili se zamijeniti stavkom 11–20 (§ 12). Posla nema, osim za već kodirane.

**C2 · Zlatni grm** (Q6)
- **Pitanje:** Koliko često se javlja zlatni grm i šta daje?
- **Urađeno (prijedlog):** Jedan zlatni grm po levelu, na prvoj polovini levela; u Endlessu prvi na 45 s, pa svakih 60 s. Daje 1 najrjeđe sjeme + 5 C.
- **Zašto ovako:** U simulaciji je ranija verzija (50 % šanse po levelu) bila skoro nevidljiva: prosječan igrač bi grm vidio jednom u 13 runova. Sada ga vidi jednom u 4.
- **Preporuka:** Da.
- **Ako kažeš drugačije:** Rjeđi grm se mijenja jednim brojem. Posao: sitno.

**C3 · Nova mjesta za reklamu s nagradom** (Q7)
- **Pitanje:** „Free coins“ u Shopu (3 × 40 C dnevno) i „×2 coins“ na sanducima Level Patha?
- **Urađeno:** Opisano u [[dizajn-sljedeci-talas]] § 8.3 i u briefu za Claude Design; nije kodirano.
- **Preporuka:** Da, ali tek kad statistika pokaže da reklame stvarno stižu. Uvijek opciono, s dnevnim limitom.
- **Ako kažeš drugačije:** Bez novih reklama. Posla nema.

**C4 · Kozmetika paket 2** (Q8)
- **Pitanje:** 10 novih izgleda za ukupno 22 300 C, s imenima i cijenama iz `cd-brief-kozmetika-2.md` § 3.1?
- **Urađeno:** Imena i cijene su u briefu za Claude Design; ništa nije nacrtano ni kodirano.
- **Preporuka:** Da. Simulacija kaže da paket prosječnom igraču traje ~3 sedmice, pa cijene ne treba spuštati.
- **Ako kažeš drugačije:** Imena i cijene su jedan red po stvari. Posao: sitno.

**C5 · Znak rijetkosti oblikom** (Q9)
- **Pitanje:** Mali znak (tačka, romb, kristal) uz boju rijetkosti, jer su plava i ljubičasta u sivoj slici iste? Uključen odmah?
- **Urađeno:** Opisano u [[dizajn-sljedeci-talas]] § 8.10 i u briefu za Claude Design; nije kodirano.
- **Preporuka:** Da, uključen, s prekidačem „Rarity shapes“ u Settings.
- **Ako kažeš drugačije:** Isključen dok ga igrač ne uključi. Posao: sitno.

**C6 · Koliko build 24 smije ubrzati igru** (Q12)
- **Pitanje:** Zlatni grm, kombo grmova i sjemenka sedmice zajedno ubrzaju otključavanje sezona 10–12 %; svaka sama najviše 7 %. Prihvatiti granicu od 12 % za sve tri zajedno?
- **Urađeno:** Spec za build 24 je pisan po preporuci (§ 11.6 u [[dizajn-sljedeci-talas]]); ništa nije kodirano.
- **Preporuka:** Da, ali odluku potvrdi tek kad vidiš statistiku builda 23. Sam build 24 daje ~15 % više coina u prve dvije sedmice, a to pomaže da igrači ostanu. Kraj besplatnih sezona ionako određuje težina levela, a ne coini.
- **Pazi:** Zajedno s buildom 23 ubrzanje je 23–27 % za casual i prosječnog igrača (A4). Ako je to previše: build 24 bez coina za „Weekly bloom“ i s rjeđim zlatnim grmom.
- **Ako kažeš drugačije:** Za staru granicu od 8 % mora ispasti cijela stavka (npr. kombo grmova); manji iznosi nisu dovoljni. Posao: sitno, ali stavka nestaje.

**C7 · „Weekly bloom“ jednom sedmično** (Q13)
- **Pitanje:** Koliko daje „Weekly bloom“ i koliko često?
- **Urađeno (prijedlog):** 150 C jednom sedmično, za prvi T3 bilo koje sjemenke sedmice, umjesto po sezoni.
- **Preporuka:** Da. Ekonomija je skoro ista, a igrač ne mora svake sedmice obići sve sezone.
- **Ako kažeš drugačije:** Po sezoni, ali manje (npr. 100 C). Posao: sitno.

### Arena (#9) — iz [[arena]] § 4

Kodirano na grani `claude/b24-arena-c9892b`.

**C8 · Greška sa sjemenkom koju Nibbs jede** (Q11)
- **Pitanje:** Ispraviti grešku sa sjemenkom koju Nibbs pojede odmah ili u buildu 24?
- **Urađeno:** Popravljeno u buildu 24, ne kao hitna ispravka: sjemenka koju igrač drži u prstu se više nikad ne pojede.
- **Preporuka:** Ostaviti za build 24, osim ako stigne žalba igrača.
- **Ako kažeš drugačije:** Hitna ispravka na buildu 23. Posao: malo.

**C9 · Nibbsov ljutiti zvuk**
- **Pitanje:** Kakav zvuk pušta Nibbs kad mu igrač otme sjemenku?
- **Urađeno:** Kad mu igrač otme sjemenku, Nibbs pusti postojeći „hmph“; nema novog crteža ni zvuka.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Novi klip, uz Claude Design. Posao: srednje.

**C10 · Tap na korpu u Areni**
- **Pitanje:** Treba li tap na korpu u Areni da pokaže oblačić?
- **Urađeno:** Bez oblačića, jer je korpa dugme za sipanje. Objašnjenje limita (200 sjemenki po rundi) je na tap na brojač.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

**Još dvije iz istog plana, obje „ostaviti“:**
- „N more wait“ broji samo sjemenke spremne za Arenu, isto kao brojač.
- Kad igrač drži jedinu hranu, Nibbs čeka da je pusti i ne jede iz prsta.

### Journal i „sezona spremna“ (#6, #8) — iz [[journal-sezona]] § Odluke

Kodirano na grani `claude/b24-journal-season-a60a0c`.

**C11 · 48 rečenica o cvijeću**
- **Pitanje:** Odobriti po jednu rečenicu za svaki cvijet, za detalj u Journalu?
- **Urađeno:** Napisane su i ugrađene: 48 rečenica do 70 znakova, bez novih likova osim Pipa. Tabela je u [[journal-sezona]] § Rečenice o cvijeću.
- **Preporuka:** Pročitaj i ispravi šta ti ne zvuči dobro.
- **Ako kažeš drugačije:** Izmjena je samo tekst. Posao: sitno po rečenici.

**C12 · Kad se gasi tačka „sezona spremna“**
- **Pitanje:** Kada se gasi tačka „sezona spremna“?
- **Urađeno:** Tačka na tabu Home se gasi kad igrač na Homeu prevuče do kartice spremne sezone. Na samoj kartici tačka ostaje dok je igrač gleda.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

**C13 · Poruka „spremno“ ne mijenja karticu**
- **Pitanje:** Da li poruka „sezona spremna“ prebaci karticu na tu sezonu?
- **Urađeno:** Igrač ostaje na svojoj sezoni, pa Play radi kao prije. Do spremne sezone vode tačka i poruka.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Kartica sama skoči na spremnu sezonu, kao kod „Unlocked“. Posao: sitno.

**C14 · Poruka jednom po sezoni, zauvijek**
- **Pitanje:** Koliko puta se pokaže poruka „sezona spremna“?
- **Urađeno:** Ako sezona prestane biti spremna pa opet postane, poruke više nema, ali se tačka vrati.
- **Preporuka:** Ostaviti.
- **Ako kažeš drugačije:** Posao: sitno.

**Ostalo iz istog plana, sve „ostaviti“:**
- Znak u poruci je zlatni s katancem, kao „Unlocked“.
- U Campu je tačka na dugmetu Unlock, jer bi se u uglu kartice odsjekla.
- Bedž „Kept“ u boji sezone nije urađen; čeka UI paket od Claude Designa.
- Zaglavlje sezone u Journalu stoji gore dok se lista pomjera (ime, broj, tagline).
- Neotkriveni cvijetovi su zatamnjena silueta, bez upitnika.
- Uvod u vodiču je promijenjen samo u vodiču.
- Detalj cvijeta pokriva samo stranicu Journala; prelazak na drugi tab ga zatvori.

---

## D. Može čekati

**D1 · Male odluke iz playtestova** (Q1–Q4, [[dizajn-sljedeci-talas]] § 6)
- **Pitanje:** Mijenjati li četiri sitnice koje su se pojavile u playtestovima?
- **Urađeno:** Ništa se ne mijenja; igra radi kao danas.
- **Preporuka:** Ne, sve ostaje kako jeste:
  - grm daje 3–5 C;
  - u Campu držanje prstom ne prodaje, a tap proda uz upozorenje;
  - Pip hoda do cvijeta i kad je uključen Reduce motion;
  - sjeme s polja: svaka berba ima 60 % šanse, a isto mjesto daje sjeme najviše jednom dnevno.
- **Ako kažeš drugačije:** Posao: sitno za svaku.

**D2 · Zatvoriti stare ideje** (Q10)
- **Pitanje:** Zatvoriti stare ideje koje se neće raditi: generator levela, Dew Pair, privremeni boostovi u runu, +1 % po cvijetu, Pipov hod do ormara, spremanje napretka na Google za v1?
- **Urađeno:** Ideje su označene za zatvaranje u [[dizajn-sljedeci-talas]] § 2 i § 4, ali nisu obrisane.
- **Preporuka:** Da.
- **Ako kažeš drugačije:** Ideje ostaju na listi. Posla nema.

**D3 · Teški leveli 15–25** (Q14)
- **Pitanje:** Kada ublažiti teške levele 15–25?
- **Nalaz:** U simulaciji casual igrač skoro ne prelazi level 15+, a prosječan level 20+.
- **Urađeno:** Blaža težina i „Second wind“ (manje prepreka poslije 3 pada zaredom) su opisani u [[dizajn-sljedeci-talas]] § 12.1, ali nisu kodirani.
- **Preporuka:** Pripremiti, a uključiti tek kad statistika builda 23 pokaže stvarni prolaz (~2 sedmice podataka).
- **Ako kažeš drugačije:** Uključiti odmah, bez podataka. Posao: malo do srednje.

**D4 · Kozmetika paket 3: ukrasi pored staze** (Q15)
- **Pitanje:** Raditi li kozmetiku paket 3 (6 ukrasa pored staze, 14 500 C)?
- **Urađeno:** Detaljan plan i brief za Claude Design: [[kozmetika-paket-3]], `cd-brief-kozmetika-3.md`.
- **Preporuka:** Dizajn sada, kod poslije paketa 2.
- **Ako kažeš drugačije:** Odgoditi; ništa se ne gubi.
- **Stanje (2026-12-25):** vlasnik je tražio kod odmah; urađen na grani `claude/b24-cosmetics-3` s našom prvom verzijom arta ([[kozmetika-3]]), čeka spajanje. CD art može doći kasnije.

**D5 · Dijeljenje slike cvijeta** (Q16)
- **Pitanje:** Dugme „Share“ za sliku cvijeta i Pipa traži novi Android dodatak u igri. Prihvatiti ga?
- **Urađeno:** Opisano u [[dizajn-sljedeci-talas]] § 12.3; nije kodirano.
- **Preporuka:** Da, ali u buildu 25, uz provjeru veličine igre.
- **Ako kažeš drugačije:** Bez dijeljenja. Posla nema.

**D6 · Stari alat za simulaciju ekonomije** (Q17)
- **Pitanje:** Šta s ranijim alatom za simulaciju ekonomije u igri?
- **Urađeno:** Planiranje sada koristi novu Python simulaciju (`scripts/analytics/b24_economy_sim.py`).
- **Preporuka:** Stari alat u igri ažurirati kad se dira kod ekonomije.
- **Ako kažeš drugačije:** Ažurirati ga odmah. Posao: srednje.

**D7 · Cijena statistike (Aptabase)** — [[analitika-v2]] § 8 (2)
- **Pitanje:** Plaćati li statistiku kad igrača bude više?
- **Urađeno:** Besplatni plan važi do ~150–200 igrača dnevno.
- **Preporuka:** Ostati na besplatnom i jednom mjesečno pogledati potrošnju. Preko toga: plan od $10 mjesečno ili upola manje događaja.
- **Ako kažeš drugačije:** Posao: sitno.

**D8 · Isključivanje statistike u Settings** — [[analitika-v2]] § 8 (3)
- **Pitanje:** Treba li igraču prekidač za isključivanje statistike?
- **Urađeno:** Prekidača nema.
- **Preporuka:** Ne sada. Statistika je anonimna, bez ID-a uređaja; vratiti se na ovo ako igrač pita.
- **Ako kažeš drugačije:** Prekidač u Settings. Posao: malo.

**D9 · Stari skriveni zadatak u Areni** — [[daily-goals]] § Odluke (5)
- **Pitanje:** Obrisati li stari skriveni zadatak u Areni?
- **Urađeno:** Ostaje skriven.
- **Preporuka:** Obrisati ga kasnije, uz čišćenje koda.
- **Ako kažeš drugačije:** Obrisati odmah. Posao: malo (i testovi).

---

## Izvori

| Plan | Grana | Fajl |
|---|---|---|
| Dnevni zadaci (G1) | `claude/daily-goals-7795df` | `docs/06-production/build-23/daily-goals.md` |
| Niz dana i pokloni (G2–G4) | `claude/daily-streak-b30d57` | `docs/06-production/build-23/G2-G4-dnevni-pokloni.md` |
| Ember Fen i trofej (E1 + D3) | `claude/ember-fen-trophy-34fbdf` | `docs/06-production/build-23/ember-fen-trofej.md` |
| Ocjena u igri i tehnika (K1) | `claude/in-app-review-tech-1e71f2` | `docs/06-production/build-23/K1-ocjena-i-tehnika.md` |
| Statistika v2 | `claude/analytics-v2-a41dcb` | `docs/06-production/build-23/analitika-v2.md` |
| Male dorade (B9, F4, C3, B15) | `claude/small-polish-0d1dcf` | `docs/06-production/build-23/male-stavke.md` |
| Featuring i store | `claude/featuring-store-ad4e4d` | `docs/06-production/build-23/featuring-store-paket.md` § 10 |
| Arena (#9) | `claude/b24-arena-c9892b` | `docs/06-production/build-24/arena.md` |
| Journal i sezona spremna (#6, #8) | `claude/b24-journal-season-a60a0c` | `docs/06-production/build-24/journal-sezona.md` |
| Dizajn sljedećeg talasa (Q1–Q17) | `claude/design-next-wave-f58516` | `docs/06-production/build-23/dizajn-sljedeci-talas.md` § 0.2 |

Stanje grana: 2026-12-25. Kad se grane spoje u `master`, linkovi `[[…]]` na pod-planove proradiće u Obsidianu.

## Povezano

- [[06-production/_index|← Produkcija]] · [[CHECKPOINT]] · [[dizajn-sljedeci-talas]] · [[scope-i-granice]]
