---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, dizajn, build-25, top-10, festival, liveops, simulacija]
povezano:
  - dizajn-sljedeci-talas
  - odluke-za-vlasnika
  - istrazivanje-eventi-liveops
  - kozmetika-paket-3
  - play-games-dostignuca
  - plan-zvuka
  - sezona-9
  - scope-i-granice
  - design-pillars
ai_sažetak: "Dizajn builda 25 (2026-12-25, bez koda): 22 kandidata provjerena u kodu builda 24 (ffaa4a7), top 10 s mini-specovima (fajl:linija), simulacija u Pythonu (b24_economy_sim.py + b25_sim_report.py): Bloom festival 18. 3. – 7. 4. 2027 je ekonomski neutralan (sjemenka na 40 s pa svakih 50–70 s, blaga sreća za cvijet koji fali → prosječan igrač završi za ~4,5 dana igre, casual 15 min za ~11, 100 % za 21 dan); korpa s 3 vrste ne mijenja tempo sezona (−2…+2 %); paket 3 traje prosječnom igraču ~11 dana; 15 pitanja za vlasnika."
---

# Dizajn builda 25

> **2026-12-25, oblak, sesija „dizajn builda 25“.** Bez koda igre. Laptop vlasnika je ugašen, pa sesija radi sama.
> Izvori: [[dizajn-sljedeci-talas]] (§ 0.1 i § 8 top 10 builda 24, § 12 stavke 11–20, § 4 veće stvari, § 11 simulacija), [[odluke-za-vlasnika]], [[istrazivanje-eventi-liveops]] (grana `claude/liveops-research-762262`).
> Kod je čitan na grani `claude/build24-integration`, commit `ffaa4a7` (build 24 spojen). Sve linije u specovima su s tog commita.
> Nije u scopeu dok vlasnik ne odobri build 25. Prije koda: red u [[scope-i-granice]], plan builda s pod-planovima i testovima.

**Oznake** (iste kao u [[dizajn-sljedeci-talas]]):
- **Veličina:** S = sati, M = 1–3 dana, L = sedmica ili više.
- **Vrijednost:** **Z** = zadržavanje, **M** = monetizacija, **D** = dojam, **R** = rast (novi igrači).
- **P2** = Pillar 2 (Fair F2P). Provjera za svaku stavku.

---

## 0. Ukratko

### 0.1 Top 10 za build 25

| # | Šifre | Šta | Vel. | Vrijednost | Jedna rečenica |
|---|---|---|---|---|---|
| 1 | E5 | **Bloom festival** (18. 3. – 7. 4. 2027) | L + art | Z, D, R | 21 dan festivalske sjemenke u svakom runu, strana Journala sa 6 cvjetova, nagrade samo izgled, datumi kao običan tekst, ništa se ne gubi. |
| 2 | G9 + P3 | **Kartica za dijeljenje** | M | R | „Share“ na detalju cvijeta i na punoj livadi napravi sliku 1080 × 1350 i otvori Androidov prozor za dijeljenje; bez nagrade. |
| 3 | G7 | **Brojači sada, Play Games dostignuća poslije** | S + L | Z, D | Brojači u saveu odmah (spajanja, runovi, ★3…); 22 dostignuća bez ljestvice kroz Play Games u buildu 26 ([[play-games-dostignuca]]). |
| 4 | B7 + B8 | **Korpa s tri pregrade, na Pipovim leđima** | M + art S | Z, D | Druga pregrada se otvori s Frost Orchardom, treća s Lantern Meadowom; svaka vrsta +20 %; u runu Pip nosi korpu. |
| 5 | E2 | **Kozmetika paket 3: ukrasi staze** | M + art | Z | 6 ukrasa pored staze za 14 500 C; spec je gotov ([[kozmetika-paket-3]]). |
| 6 | I1 + I2 | **Pravi zvuk i ambijent Homea** | M | D | Najčešći zvukovi iz CC0 izvora, a na Homeu tihi ambijent sezone koji jača kako se polje puni ([[plan-zvuka]]). |
| 7 | B6 | **Formacije prepreka** | M | Z, D | Autorski obrasci („kapija“, „cik-cak“, „stepenice“) umjesto čistog slučaja, isti broj redova u minuti, svaki obrazac provjereno prolazan. |
| 8 | D7 | **Pip drži najbolji plijen** | S–M | D | Poslije runa Pip na polju 20 s drži najrjeđe sjeme koje je donio; tap kaže šta je. |
| 9 | I5 | **Motivi plaćenih tema** | S | D, M | Polumjesec, školjka, zvijezda padalica i žar na kartici teme, u Journalu i na plijenu. |
| 10 | P1 (novo) | **Pipov sedmični dnevnik** | S | Z, D | Prvi ulazak u sedmici: jedna mala kartica „Last week in the meadow“; bez nagrade, bez niza, ništa ako prošle sedmice nisi igrao. |

Mini-specovi su u § 4, simulacija u § 7, red rada u § 6. Kandidati koji nisu ušli (B3 vrijeme, B4 krtica, H1 lisica, K6 prevod i drugi) su u § 2 i § 5.

### 0.2 Pitanja za vlasnika

| # | Pitanje | Preporuka |
|---|---|---|
| Q1 | Odobravaš li top 10 (§ 0.1) kao build 25? | Da. Festival ima fiksan datum, pa build 25 mora biti u produkciji do ~8. 3. 2027 (§ 0.3). |
| Q2 | Festival: 21 dan, 18. 3. – 7. 4. 2027, svake godine iste sedmice? | Da (istraživanje § 5.1). Ime bez „Spring“, jer je na jugu jesen. |
| Q3 | Nagrade festivala: 3 izgleda na 2 / 4 / 6 uzgojenih festivalskih cvjetova (okvir Albuma, nijansa livade, Pip s vijencem cvijeća)? | Da. Imena i izgled bira CD. |
| Q4 | Poslije festivala: izgled koji igrač nije dobio ide u Shop za coine (1200 / 1500 / 2500 C), uz oznaku „Festival“, bez „limited“? | Da. Tako ništa nije ekskluzivno (Pillar 2). |
| Q5 | Festivalski cvjetovi se ne prodaju u Campu i ne daju coine? | Da. Tako je festival ekonomski neutralan (§ 7.2). |
| Q6 | „Blaga sreća“: vrsta koju igrač već ima (T3 ili 4 sjemenke) pada 4× rjeđe, pa zadnji cvijet stigne brže? | Da. Bez nje casual igrač (15 min) završi za 21 dan u 83 % slučajeva, s njom u 100 % (§ 7.1). |
| Q7 | Play kartica eventa (Time-limited event → Special): šalješ je ti oko 4. 3. 2027? | Da. Treba slika 1920 × 1080 bez teksta i kvadratna slika (istraživanje § 6). |
| Q8 | Dijeljenje slike (G9): dodati metodu u naš plugin `MeadowNotify` umjesto novog plugina? | Da. Jedan AAR manje; ime plugina ostaje (preimenovanje lomi export). |
| Q9 | Play Games dostignuća (G7): uvesti plugin u build 25 ili samo brojače, a plugin u buildu 26? | Brojači u buildu 25, da spajanja počnu da se broje. Plugin `MeadowGames`, Play Console, 22 ikone i Data safety u buildu 26 ([[play-games-dostignuca]] § 9). |
| Q10 | Korpa: druga pregrada s Frost Orchardom, treća s Lantern Meadowom, svaka vrsta +20 %? | Da. Tempo sezona se ne mijenja (§ 7.3). |
| Q11 | Pipov sedmični dnevnik: jednom sedmično, samo ako je igrač prošle sedmice igrao? | Da. Bez nagrade i bez poređenja sa sedmicom prije. |
| Q12 | 9. sezona ([[sezona-9]]): build 25 ili 26? | Build 26 (april). Festival zauzima art i Play karticu do 7. 4.; Major update kartica sezone ne smije se preklopiti s festivalom. |
| Q13 | K6 prevod: prvo njemački listing, a prevod igre tek kad listing pokaže interes? | Da (plan u § 5.4). |
| Q14 | B3 vrijeme, B4 krtica, H1 lisica: odgoditi na build 26+? | Da (razlozi u § 5). |
| Q15 | J2 dva rewarded mjesta (iz builda 24, nije spojeno): uključiti u build 25 ako `ad_fail` pokaže ≥ 70 % popunjenosti? | Da, kao i do sada: samo uz podatke. |

### 0.3 Rok: festival počinje 18. 3. 2027

| Kad | Šta |
|---|---|
| ~sredina januara | build 23 u produkciji (sezona Ember Fen, dnevni pokloni) |
| ~februar | build 24 u produkciji |
| do ~10. 2. | CD paket za festival (6 cvjetova × 3 tiera, 3 izgleda, slika za Play) |
| ~10. 2. – 25. 2. | kod builda 25 (§ 6) |
| ~26. 2. – 1. 3. | `release-check.ps1`, upload, interni test |
| do ~8. 3. | build 25 u produkciji (pregled zna trajati i 6 dana, kao build 20) |
| ~4. 3. | vlasnik šalje Play karticu eventa |
| 11. 3. | Journal pokaže red „Bloom Festival — from Mar 18“ |
| 18. 3. – 7. 4. | festival |

Ako build kasni, datumi u podacima se **ne pomjeraju**: festival tada traje kraće, a igrač i dalje ništa ne gubi (§ 4.1 pravila). Build 25 bez festivala je i dalje cijeli build.

---

## 1. Okvir

### 1.1 Gdje smo

| Build | Šta | Stanje 2026-12-25 |
|---|---|---|
| 22 (1.0.3) | 16 izmjena vlasnika, Auto Merge, ažuriranje s Playa | `RELEASE OK`, čeka upload |
| 23 | Ember Fen, trofej sezone, dnevni zadaci, niz dana, Pipov poklon, ocjena u igri, analitika v2 | spojeno na `claude/build23-integration` |
| 24 | zlatni grm, kombo, sjemenka sedmice, Pip na polju, Journal detalji, sezona spremna, Arena, rijetkost oblikom, kozmetika paket 2, težina 15–25 (isključena), podsjetnici G5 | spojeno na `claude/build24-integration`; J2 rewarded nije spojen |
| **25** (~mart) | **ovaj dokument** | prijedlog |

### 1.2 Šta build 25 treba da uradi

- **Prvi event.** Festival je razlog za povratak u martu i materijal za Play karticu i Featuring (željeni datum isticanja je isti, 18. 3.).
- **Rast.** Dijeljenje slike (G9) i Play Games profil (G7) su jedina dva besplatna kanala koja vode nove igrače u igru.
- **Svrha coina poslije paketa 2.** Paket 3 (E2) prosječnom igraču traje još ~11 dana (§ 7.4).
- **Osjećaj.** Pravi zvuk (I1), Pip s plijenom (D7), motivi tema (I5) i dnevnik (P1) su male stvari koje se osjete i podižu ocjenu.
- **Ekonomija ostaje ista.** Sve stavke zajedno mijenjaju tempo sezona za manje od 2 % (§ 7.5). Build 23 i 24 su već ubrzali igru 23–27 % ([[dizajn-sljedeci-talas]] § 11.9); build 25 ne dodaje coine.

### 1.3 Pravila za sve prijedloge

- **Pillar 2 se nikad ne žrtvuje:** nema energije, plaćanja za nastavak, paketa coina, popusta, tajmera ni „limited“ ponuda.
- **Pillar 1:** nijedan run ne smije biti prazniji nego danas. Festivalska sjemenka je **dodatna**, ne zamjenjuje pickup.
- **Event bez FOMO-a** (istraživanje § 2.4): datumi kao običan tekst; ništa se ne gubi zauvijek; napredak po runu, ne po danu; nema niza dana, push obavijesti za kraj, reklame za ubrzanje ni ponude „samo tokom festivala“.
- **Svaka nova animacija:** FPS A/B (≤ +0,3 ms medijan) i Reduce motion varijanta.
- **Svaki novi tekst:** `text_clip_audit_smoke`. Svaki dodir: smoke s pravim `InputEventScreenTouch`.
- **Novi save ključevi su opcioni** (stari save bez ključa = početno stanje), `SAVE_VERSION` se ne mijenja.

### 1.4 Šta znamo iz koda (važno za specove)

| Činjenica | Gdje | Posljedica |
|---|---|---|
| Nema remote configa | — | Datumi festivala idu u podatke igre (`data/events/events.json`), kao u istraživanju (opcija A). |
| Nema funkcije za poklanjanje izgleda | najbliže `grant_iap` u `scripts/economy/cosmetics.gd:73-80` | Nova `grant_gift(id, source)` pored nje (§ 4.1). |
| Nema Play Games plugina | `game/addons/` ima AdMob, Billing, `play_app_update`, `meadow_notify` | G7 traži plugin ([[play-games-dostignuca]]). |
| Nema brojača ukupnih spajanja | `try_merge_arena_chips` u `scripts/autoload/game_state.gd:3518-3522` broji samo dnevnu aktivnost (`activity.note_merge`) | Novi brojači u ključu `milestones` (§ 4.3). |
| Nepoznata vrsta sezone postaje besplatna sezona | `scripts/seasons/season_def.gd:38-39` (`kind` ≠ `paid` → `free`) | Festival kao `kind: "event"` traži novu vrstu, inače ulazi u niz besplatnih sezona (§ 4.1). |
| Journal grupiše po sezoni iz kataloga | `scripts/visual/ui_journal.gd:393` (`order_seasons`), `scripts/autoload/game_state.gd:2022` | Festivalski cvjetovi dobiju svoju grupu bez novog ekrana. |
| Plugin `MeadowNotify` je naš i ima `@UsedByGodot` metode | `android-plugins/meadow_notify/.../MeadowNotifyPlugin.java:44-188` | G9 dijeljenje ide u isti plugin (§ 4.2). |
| Korpa je jedan slot | `LOADOUT_SLOT_COUNT := 1` u `game_state.gd:95`, `loadout_type_id` `:300`, save `:748` i `:1061` | B7 mijenja save u listu, uz prenos starog ključa (§ 4.4). |

---

## 2. Kandidati

Svi kandidati iz zadatka, iz § 4 i § 12 [[dizajn-sljedeci-talas]] i četiri nove ideje (P1–P4). Provjereno u kodu builda 24.

| Šifra | Šta | Vel. | Vrijednost | P2 | Rizik | Ovisi o | Preporuka |
|---|---|---|---|---|---|---|---|
| **E5** | Bloom festival bez FOMO-a | L + art | Z, D, R | OK (samo izgled, ništa ekskluzivno) | rok, art za 6 cvjetova | CD paket, `events.json` | **B25 #1** |
| **G9** | Kartica otkrića za dijeljenje | M | R | OK (bez nagrade) | Android dio, `FileProvider` | `MeadowNotify` (build 24) | **B25 #2** |
| **G7** | Play Games dostignuća bez ljestvice | M (brojači) + L (plugin) | Z, D | OK ako nijedno ne traži reklamu, kupovinu ni niz dana | plugin, prijava na Play Games | odluka Q9 | **B25 #3** (brojači u buildu 25, plugin u buildu 26) |
| **B7** | Korpa s 2–3 vrste | M | Z | OK | UI korpe, testovi korpe | — | **B25 #4** |
| **B8** | Korpa na Pipovim leđima | S–M + art | D | OK | čitljivost u runu | B7 | **B25 #4** (zajedno) |
| **E2** | Kozmetika paket 3, ukrasi staze | M + art | Z | OK | FPS i čitljivost staze | paket 2 (build 24) | **B25 #5** |
| **I1** | Pravi zvukovi | M | D | OK | licence, miks | [[plan-zvuka]] | **B25 #6** |
| **I2** | Ambijent jača kako se vrt puni | S–M | D | OK | jeftin zvuk | I1 | **B25 #6** (zajedno) |
| **B6** | Formacije prepreka | M | Z, D | OK | balans | analitika padova (build 23) | **B25 #7** |
| **D7** | Pip drži najbolji plijen | S–M | D | OK | rig nema tačku šape | Pip na polju (build 24) | **B25 #8** |
| **I5** | Motivi plaćenih tema | S | D, M | OK | ništa | Ember Fen (build 23) | **B25 #9** |
| **P1** (novo) | Pipov sedmični dnevnik | S | Z, D | OK (bez nagrade, bez niza) | ton teksta | brojači iz G7 | **B25 #10** |
| P2 (novo) | Posjetilac pune livade | M + art | D | OK | art × 9 sezona | trofej (build 23) | Kasnije |
| P3 (novo) | Razglednica pune livade | S | R | OK | — | G9 | **uz G9 (#2)** |
| P4 (novo) | Javna stranica „Meadow stats“ | S | D | OK | — | brojači G7 | **uz G7 (#3)** |
| B3 | Vrijeme u runu | M | Z, D | OK | FPS (kiša), balans | B6, I1 | Kasnije (§ 5.1) |
| B4 | Krtica kao prepreka | M–L | D | OK | pravednost na brzini | B6 | Kasnije (§ 5.2) |
| H1 | Bramble, treći ljubimac | L (art) | Z, D | OK (izgled) | art budžet; „3+ ljubimci“ je u OUT tabeli za launch | CD | Kasnije (§ 5.3) |
| K6 | Prava lokalizacija | L | R | OK | ~277 tekstova u podacima + konstante u kodu, fontovi | K5 listing | Plan sada, kod kasnije (§ 5.4) |
| J2 | Dva rewarded mjesta | S–M | M | OK uz limit | reklame ne stižu | `ad_fail` podaci | Prenosi se iz builda 24 (Q15) |
| BAL-01 | Uključiti blažu krivu / Second wind | S (podaci) | Z | OK | — | analitika v2 | Odluka po podacima, nije stavka koda |
| D6, B14, K11, C7 | iz § 12 [[dizajn-sljedeci-talas]] | S | D | OK | — | — | Rezerva (§ 3) |

**Nove ideje (ukratko):**
- **P1 · Pipov sedmični dnevnik.** Pozitivan sažetak prošle sedmice. Ne poredi sa sedmicom prije, ne traži dolazak. Spec u § 4.10.
- **P2 · Posjetilac pune livade.** Kad igrač uzme trofej sezone (D3), na tu livadu ponekad svrati mala životinja sezone (pčela, crvendać, svitac, zec u snijegu…). Samo ugođaj. Art za 8–9 sezona je skup, pa kasnije.
- **P3 · Razglednica pune livade.** Isto dugme „Share“ kao G9, ali na Home polju kad je svih 13 mjesta puno: slika livade s Pipom. Dio stavke #2.
- **P4 · „Meadow stats“.** Danas postoji skriveni ekran „Your stats“ (5 dodira na verziju). Mala javna stranica u Journalu s brojačima iz G7: uzgojeno ★3, spajanja, runovi, najduži Endless. Dio stavke #3.

---

## 3. Top 10 — kako je biran

**Kriteriji** (redom): Pillar 2 bez kompromisa → rok (festival 18. 3.) → vrijednost za zadržavanje, rast i ocjenu → cijena → spremnost (spec, art, podaci) → ne dira tek sređene dijelove igre.

| # | Stavka | Zašto ulazi | Spremnost |
|---|---|---|---|
| 1 | E5 festival | jedini event; Play kartica; datum isticanja | istraživanje gotovo; treba CD paket |
| 2 | G9 + P3 dijeljenje | jedini besplatan kanal rasta iz same igre | plugin postoji (G5), detalj cvijeta postoji (build 24) |
| 3 | G7 brojači + dostignuća | dugoročni ciljevi bez ekonomije; Play profil | brojači su mali; plugin po istraživanju |
| 4 | B7 + B8 korpa | nagrada za napredak kroz sezone, bez coina | sim: neutralno (§ 7.3) |
| 5 | E2 paket 3 | svrha coina poslije paketa 2 | spec i CD brief gotovi |
| 6 | I1 + I2 zvuk | svih 84 zvuka (60 efekata, 24 muzike) je sintetizovano; ocjena | plan gotov ([[plan-zvuka]]) |
| 7 | B6 formacije | težina koja se čita; zid 15–25 | treba podatke padova (build 23) |
| 8 | D7 plijen | skoro besplatno, isti FSM kao build 24 | FSM postoji |
| 9 | I5 motivi | plaćena tema se osjeti posebnom | 3 od 4 motiva postoje u `rig.json` |
| 10 | P1 dnevnik | sedmični ritam bez pritiska | brojači iz #3 |

**Za dlaku van top 10 (rezerva, ovim redom):** D6 let cvijeta pri nadogradnji (S), B14 Endless Calm / Brisk (S–M, čeka B15), K11 mod za ljevake (S), C7 sjemenke se „pogledaju“ (S, samo uz FPS). Specovi su u [[dizajn-sljedeci-talas]] § 12.7–12.10.

---

## 4. Mini-specovi (spremni za kodiranje)

> Za svaki: ekrani i stanja, pravila i brojevi, tekstovi (EN), save, fajlovi i linije, testovi, art. Konstante idu u domene i `data/*.json`, ne u UI.

### 4.1 Bloom festival (E5)

**Ideja.** 21 dan svake godine. U svakom runu, u bilo kojoj sezoni, ponekad naiđe festivalska sjemenka. Spaja se u Areni kao i ostale. Festival ima svoju stranu u Journalu sa 6 cvjetova. Na 2, 4 i 6 uzgojenih cvjetova (T3) igrač dobije izgled. Ništa se ne gubi: napredak ostaje, izgled koji nije dobio kasnije kupi za coine, cvjetovi se vrate iduće godine.

**Ekrani i stanja:**
1. *7 dana prije* — Journal: red na vrhu `Bloom Festival — from Mar 18` (datum, ne odbrojavanje). Ništa drugo.
2. *Prvi ulazak za vrijeme festivala* — jednom, postojeći toast na Homeu: `The Bloom Festival is here! Festival seeds bloom in every run.` Tačka na tabu Home (novi razlog u `home_news.gd`) dok igrač ne otvori stranu festivala u Journalu.
3. *Run* — festivalska sjemenka izgleda kao obična, s malim vijencem latica (statičan sloj iz atlasa). Pickup kao i ostali (magnet, Twin i Loot Boost važe; pad na levelu = pola, kao danas).
4. *Arena* — spajanje kao i inače. Prvi T3 vrste: postojeći trenutak T3 + naljepnica `Festival bloom!`. Na 2 / 4 / 6: naljepnica `New look: {name}!` i let ikone izgleda u header.
5. *Journal* — grupa „Bloom Festival“ je prva dok traje festival. Zaglavlje: `Mar 18 – Apr 7 · Comes back every year · Nothing is lost`. Ispod: traka 3 nagrade (sličica izgleda, `2 / 6`, `4 / 6`, `6 / 6`, kvačica kad je dobijena). Detalj cvijeta (build 24) radi isto, `Found in festival runs`.
6. *Strana gotova (6 / 6)* — `Festival page complete! See you next year.` Festivalske sjemenke tada prestanu padati za tog igrača (nema viška).
7. *Zadnji dan* — ništa posebno. Nema „Last chance“, crvene tačke ni obavijesti.
8. *Poslije festivala* — jednom: `The festival flowers rest until next year. Your collection stays.` Grupa u Journalu ide na kraj. Izgled koji igrač nije dobio je u Shop · Looks za coine, s oznakom `Festival` (ne „limited“).

**Pravila i brojevi:**

| Konstanta | Vrijednost | Gdje |
|---|---|---|
| prozor | 18. 3. – 7. 4. (lokalni datum, uključivo), svake godine | `data/events/events.json` |
| najava | 7 dana prije | isto |
| `FEST_FIRST_SEC` | prva sjemenka na **40 s** vremena runa | `economy/festival.gd` |
| `FEST_GAP_SEC` | pa svakih **50–70 s** (slučajno) | isto |
| težine | ★1 × 1,0 · ★2 × 0,8 · ★3 × 0,6 (3 + 2 + 1 vrste) | isto |
| blaga sreća | vrsta koju igrač već ima (T3 ili ≥ 4 sjemenke u vreći) pada × 0,25 | isto |
| nagrade | 2 / 4 / 6 uzgojenih vrsta → 3 izgleda (Q3) | `events.json` |
| poslije festivala | izgled u Shopu: 1200 / 1500 / 2500 C | `cosmetics.json` (`source: "festival"`) |
| prodaja | festivalski ★3 se ne prodaje u Campu i ne daje coine | `flower_extra_domain.gd` |
| sat vraćen unazad | ne braniti se (samo izgled; istraživanje § 3.3) | — |

- Brojke su iz simulacije (§ 7.1): prosječan igrač (25 min dnevno) završi za ~4,5 dana igre, casual s 15 min za ~11, vješt za ~3. Svi profili završe u 21 dan; casual koji igra 3× sedmično u 17–88 % slučajeva (zavisno od minuta).
- Sjemenka se pojavi u slobodnoj stazi, po istom pravilu kao garantovano sjeme prvog runa (bez grma i prepreke u blizini).
- Festival radi u svim sezonama, levelima i Endlessu, i za plaćene teme. Ne u tutorijalu (prva 2 runa).
- Iduće godine: isti 6 cvjetova + 1–2 nova (nova strana `2028`), napredak iz 2027 ostaje.

**Tekstovi (EN):** `Bloom Festival — from Mar 18` · `The Bloom Festival is here! Festival seeds bloom in every run.` · `Mar 18 – Apr 7 · Comes back every year · Nothing is lost` · `Festival bloom!` · `New look: {name}!` · `Festival page complete! See you next year.` · `The festival flowers rest until next year. Your collection stays.` · `Found in festival runs` · oznaka `Festival`. 6 imena cvjetova i 6 rečenica za detalj (≤ 70 znakova) piše CD / vlasnik.

**Save:** `festival` {`year`: 2027, `grown`: {type_id: true}, `gifts`: [id], `seen`: {"announce": true, "start": true, "end": true}}. Stari save bez ključa = ništa. Sjemenke i ★3 su u postojećoj vreći i stashu.

**Fajlovi i linije (build 24, `ffaa4a7`):**

| Šta | Gdje |
|---|---|
| nova vrsta sezone `event` (`KIND_EVENT`, `is_event()`); danas sve što nije `paid` postaje `free` | `scripts/seasons/season_def.gd:10, 28-39` |
| `event_defs()`; `free_defs_sorted` i `paid_defs` već filtriraju po vrsti | `scripts/seasons/season_catalog.gd:19-42` |
| sezona `bloom_festival` (`kind: "event"`, 6 vrsta) + kit samo s `roster` i `art` | `data/seasons/seasons.json`, `data/seasons/seasons_kit.json` |
| izbor sezone ne smije vidjeti festival | `scripts/ui/season_stage.gd:1163` |
| sjemenka sedmice ne smije birati festivalske vrste | `scripts/economy/weekly_seed.gd:121` (`week_seeds`) i `:93-114` (`candidates`) |
| festivalska vrsta je „otključana“ dok traje festival ili kad je otkrivena (danas ide na `is_season_playable`) | `scripts/autoload/game_state.gd:1486-1495` |
| novi domen `FestivalDomain` (datum kao `WeeklySeedDomain.today()` s `debug_date`) | novi `scripts/economy/festival.gd`; obrazac `scripts/economy/weekly_seed.gd:47-60` |
| spawn u runu, pored garantovanog sjemena | `scripts/run/run_controller.gd:661-663` (poziv), `:1206-1217` (obrazac spawna), reset u `_reset_common` `:517` |
| T3 u Areni → `try_festival_bloom` | `scripts/camp/merge_arena_controller.gd:1819` (pored `_try_weekly_bloom`), obrazac `:711` |
| poklon izgleda bez kupovine: `grant_gift(id, source)` (vlasništvo, toast, save, analitika `look_gift`) | `scripts/economy/cosmetics.gd:73` (pored `grant_iap`) |
| Journal: festival prvi dok traje, zadnji poslije, sakriven prije najave | `scripts/visual/ui_journal.gd:393` (`order_seasons`), `scripts/ui/collection_journal.gd:472` (`_season_header`) |
| Journal stanje „locked“ do najave | `scripts/autoload/game_state.gd:2022-2050` |
| Camp ne nudi festivalski ★3 za prodaju | `scripts/economy/flower_extra_domain.gd:172-185` (`extra_entries`) |
| tačka na tabu Home | `scripts/ui/home_news.gd:16-60` (novi razlog `FESTIVAL`) |
| analitika: `fest` {d} jednom dnevno uz `day`, `fest_page` {n} na 2 / 4 / 6 | `scripts/analytics/analytics_events.gd` |

**Analitika (v2):** u dnevnom `day` sažetku `fs` (festivalskih sjemenki uzeto). Događaj `fest_page` {n: 2 | 4 | 6, d: dan festivala}. Data safety ostaje isti (App interactions je već prijavljen).

**Pillar 2:** besplatno, za sve; samo izgled; ništa ekskluzivno (Shop poslije, povratak iduće godine); nema reklame ni ponude vezane za festival; nema odbrojavanja ni obavijesti za kraj.

**Testovi:**
- GUT `test_festival`: prozor po datumu (17. 3. ne, 18. 3. da, 7. 4. da, 8. 4. ne; prelaz godine); najava 7 dana prije; težine i blaga sreća (vrsta koju imaš × 0,25); nagrade na 2 / 4 / 6 tačno jednom; poslije 6 / 6 nema sjemenki; `grant_gift` ne troši coine; Shop cijena poslije festivala; stari save bez ključa.
- GUT `test_season_kinds`: `event` nije ni `free` ni `paid`; `free_defs_sorted` i dalje 4 sezone; sjemenka sedmice nikad festivalska.
- Smoke `festival_smoke` (dev sat 18. 3., pravi run, pravi touch): sjemenka se pojavi na ~40 s u slobodnoj stazi; skupljena ide u vreću; Arena T3 → `Festival bloom!`; Journal grupa prva; 2 / 6 → izgled u Ormaru; dev sat 8. 4. → poruka jednom, grupa zadnja, izgled u Shopu.
- `weekly_seed_smoke`, `journal_detail_smoke`, `season_home_smoke`, `camp` smokeovi ostaju zeleni; `text_clip_audit_smoke` za nove tekstove.
- FPS: run s festivalskom sjemenkom (A/B, statičan sloj).

**Art (CD brief, treba napisati):** 6 cvjetova × T1–T3 (SVG, isti stil kao sezone), vijenac latica za sjemenku u runu, 3 izgleda (okvir Albuma s girlandom, nijansa livade „petal breeze“, Pip s vijencem cvijeća), zaglavlje strane, Play slika 1920 × 1080 bez teksta i kvadratna slika. Bez CD paketa festival ne kreće (art je ključan za Play karticu).

### 4.2 Kartica za dijeljenje (G9 + P3)

**Ekrani i stanja:**
1. *Detalj cvijeta* (build 24, `flower_detail_sheet.gd`) za cvijet koji igrač ima na T3 → malo dugme `Share` lijevo od Close.
2. *Journal* — dok stoji natpis `New crystal in Album!` (`ui_journal.gd:169`), red ima malo dugme `Share`.
3. *Home polje* — kad je svih 13 mjesta sezone puno (isti uslov kao trofej, build 23): `Share` u uglu kartice sezone (P3, razglednica).
4. Tap → igra jednom nacrta sliku 1080 × 1350 u `SubViewport`:
   - cvijet: pozadina sezone, veliki T3, Pip (nošeni skin) koji ga gleda, naslov `I grew a {flower}!`, mali logo i `Merge Meadow on Google Play`;
   - livada: polje sezone sa svih 13 cvjetova i Pipom, naslov `My {season} is in full bloom!`.
5. Androidov prozor za dijeljenje. Poslije: ništa (bez nagrade, bez poruke).
6. *Bez plugina* (desktop, stari APK) — dugme se ne vidi.

**Tehnika:**
- Nova metoda u `MeadowNotifyPlugin.java` (`@UsedByGodot share_image(String path, String text)`): `Intent.ACTION_SEND`, `image/png`, `EXTRA_STREAM` kroz `FileProvider`, `FLAG_GRANT_READ_URI_PERMISSION`, `Intent.createChooser`. Obrazac postojećih metoda: `MeadowNotifyPlugin.java:149-188`.
- `AndroidManifest.xml` plugina: `<provider androidx.core.content.FileProvider>` s authority `${applicationId}.meadow.share` i `res/xml/meadow_share_paths.xml` (`files-path` za `share/`). Paziti na katalog #119 (`androidx.core` uz WorkManager).
- Slika u `user://share/card.png`, briše se pri sljedećem dijeljenju.
- Tekst: `I grew a Crystal Peony in Merge Meadow! https://play.google.com/store/apps/details?id=com.mergemeadow.game`.
- GDScript: novi `scripts/autoload/share.gd` ili dio `reminders.gd` backenda; isti obrazac `Engine.has_singleton` kao `scripts/autoload/reminders.gd:46-47`.

**Fajlovi i linije:** `scripts/ui/flower_detail_sheet.gd:377-381` (Close dugme → pored njega Share), `scripts/visual/ui_journal.gd:166-170` (natpis „New crystal“), `scripts/ui/home_v3_card_content.gd:194` (`configure`, uslov pune livade), `android-plugins/meadow_notify/src/main/AndroidManifest.xml`, `game/addons/meadow_notify/export_plugin.gd:29-34` (zavisnost `androidx.core` ako treba).

**Analitika (v2):** `share` {k: flower | meadow}.

**Pillar 2 i Play pravila:** bez nagrade za dijeljenje (nagrađeno dijeljenje se ne preporučuje).

**Testovi:** smoke `share_card_smoke` (slika 1080 × 1350 nastane, nije prazna, tekst stane za najduže ime cvijeta i sezone); lažni backend broji poziv `share_image`; dugme se ne vidi bez plugina; `text_clip_audit_smoke`. Na emulatoru: Android sheet se otvori, slika stigne u Gmail / Drive. `release-check.ps1` provjerava da je `FileProvider` u manifestu AAB-a.

**Art:** raspored kartice kodom iz postojećih slojeva (kit pozadina, `FlowerAssets`, `UiPip`); CD po želji.

### 4.3 Brojači i Play Games dostignuća (G7 + P4)

> Puno istraživanje (plugin, Play Console koraci, Data safety, veličina, ~20 dostignuća): [[play-games-dostignuca]] (grana `cloud/g7-dostignuca`). Ovdje je dio koji ide u build 25 bez obzira na plugin.

**Faza 1 — brojači (build 25, sigurno):**

| Brojač | Gdje se broji (build 24) |
|---|---|
| `merges` (igračeva spajanja, bez Auto Mergea) | `scripts/autoload/game_state.gd:3518-3522` (`try_merge_arena_chips`, kad je `count_activity`) |
| `t3` (napravljeno ★3 u Areni) | `scripts/camp/merge_arena_controller.gd:1817` (`stash_garden_crystal`) |
| `runs`, `levels_passed` | `scripts/autoload/game_state.gd:2115` (`finish_run`; ne dvaput poslije Revivea — `already_counted`) |
| `golden_bushes` | `scripts/run/run_controller.gd:1964-1966` (`_collect_golden`) |
| `endless_best` | već postoji: `scripts/economy/level_path.gd:222-226` |
| `seeds` | već postoji: `lifetime_seeds_collected` |

- Save: jedan ključ `milestones` {merges, endless_clean, t3, levels, gb, flags}, isti kao u [[play-games-dostignuca]] § 4.3. Runovi već postoje (`activity.total_runs`). Stari save bez ključa kreće od nule, a ono što se može izračunati (★3 po vrsti, najduži Endless, otključane sezone) se izračuna pri prvom učitavanju.
- **P4 „Meadow stats“:** mala kartica na dnu Journala: `Flowers grown 128 · Merges 3 410 · Runs 412 · Longest Endless 4:12`. Bez poređenja, bez ciljeva.

- Brojač spajanja se **ne** stavlja pod `_activity_timer != null`: u headless testovima je `null`, pa ga testovi ne bi vidjeli ([[play-games-dostignuca]] § 4.3).
- Endless rekord za dostignuća broji vrijeme **do prvog pada**, jer je Revive reklama. Postojeći `record_endless` upisuje i vrijeme poslije Revivea, zato `milestones` čuva i `endless_clean` (najduži Endless do prvog pada).
- Izgledi za dostignuća broje samo stvari kupljene za coine (ne IAP ni skin iz Starter Packa).

**Faza 2 — Play Games (build 26, Q9):** 22 dostignuća (665 bodova), bez ljestvice. Preporuka agenta: naš mali plugin `MeadowGames` (jedan Java fajl, kao `PlayAppUpdate`), uz `SUPPRESS_GAME_PROFILE_CREATION`, da Google ne nudi prijavu pri pokretanju. Igrač se prijavi tek kad tapne „Achievements“ u Settings. Napredak koji igrač već ima stigne iz savea pri prvoj prijavi. Data safety dobija dvije stavke (App activity, User IDs). AAB raste ~1–3 MB (procjena). Vlasnik ima 13 koraka u Play Consoleu. Sve je u [[play-games-dostignuca]]. Nijedno dostignuće ne traži reklamu, kupovinu ni dolazak više dana zaredom.

**Testovi:** GUT `test_milestones` (spajanje igrača +1, Auto Merge 0; Revive ne broji run dvaput; stari save izračuna ★3); smoke dopuna `journal` (kartica stats stane na 6 omjera).

### 4.4 Korpa s tri pregrade, na Pipovim leđima (B7 + B8)

**Pravila:**
- Pregrade: 1 na početku, **2 kad se otključa Frost Orchard**, **3 kad se otključa Lantern Meadow**. Otključavanje je trajno.
- Svaka izabrana vrsta pada **+20 %** (isto pravilo kao danas, `RunBalance.basket_seed_chance` sa zbirom udjela). Sjemenka sedmice i dalje ×1,5 (s korpom ×1,8).
- Ista vrsta ne može u dvije pregrade. Vrste iz različitih sezona mogu (djeluje samo vrsta u poolu aktivne sezone, kao danas).
- „Basket ×3!“ (build 24) broji sjeme iz bilo koje pregrade.
- B8: kad korpa ima bar jednu vrstu, Pip u runu (pogled `top`) i mali Pip na traci napretka nose pletenu korpu sa sličicama izabranih vrsta (1–3, po 24 px). Bez korpe ništa. Sir Pip: korpa preko plašta.

**Ekrani i stanja:**
1. *Home · Basket picker* (`main_menu.gd:1404`) — gore 1–3 pregrade; tap na pregradu pa na vrstu. Zaključana pregrada: katanac i `Opens with Frost Orchard` / `Opens with Lantern Meadow`.
2. *Otključavanje sezone* — u postojećoj poruci otključavanja dodatni red `Your basket has room for one more seed!`; tačka na Basket dugmetu dok igrač ne otvori picker.
3. *Pločica korpe na Homeu* (`field_basket_button.gd`) — 1–3 sličice.
4. *Run* — korpa na leđima (B8).

**Brojevi (sim, § 7.3):** tempo sezona −2…+2 % (unutar šuma), nadogradnje prve sezone ~1 dan ranije za casual i skilled. Coini po danu isti (±2 %).

**Save:** `loadout_type_ids` [String] (najviše 3). Stari `loadout_type_id` se prenese kao prvi element; stari ključ se više ne piše.

**Fajlovi i linije:** `scripts/autoload/game_state.gd:95` (`LOADOUT_SLOT_COUNT`), `:300` (polje), `:748` / `:1061` (save / load), `:1339-1368` (`get_loadout_type`, `set_loadout`, `clear_loadout`), `:1384-1393` (`has_better_basket_seed`), `:1433-1450` (`cycle_loadout_from_bag`), `:1573-1593` (`is_loadout_in_active_season_pool`, `pick_run_seed_type`), `:1635-1646` (`loadout_boost_type`, `loadout_seed_chance` → lista), `scripts/run/run_balance.gd:93-136` (`pick_weighted` i `type_share` s listom vrsta), `scripts/ui/main_menu.gd:1380-1640` (picker), `scripts/ui/field_basket_button.gd`, `scripts/visual/ui_pip.gd:406, 475` (overlay u skinu), `scripts/run/run_progress_rail.gd:275` (mali Pip).

**Testovi:**
- GUT `test_basket_slots`: broj pregrada po sezonama; svaka vrsta tačno +20 %, ostale kao bez korpe (zbir udjela); duplikat odbijen; stari save `loadout_type_id` → lista; sjemenka sedmice ×1,8.
- Smoke `basket_picker_v2_smoke` proširen (3 pregrade, zaključana pregrada, pravi touch); `run_basket_back_smoke` (overlay sa 1–3 sličice, nema ga bez korpe, svaki skin uključujući Sir Pipa); `run_progress_stones_smoke`; FPS A/B (statičan sloj).

**Art:** korpa na leđima u pogledima `top` i `front` (jedan SVG overlay), u bojama Classic; opcija u CD paketu festivala.

### 4.5 Kozmetika paket 3: ukrasi staze (E2)

Spec i brief su gotovi: [[kozmetika-paket-3]], `docs/06-production/build-23/cd-brief-kozmetika-3.md`. Ukratko: novi slot `trail`; ukras samo uz desni rub, najviše jedan na ekranu, svakih ~7–11 s; bez sudara i nagrade; 6 stvari, zbir **14 500 C**.

**Šta je novo od builda 24:**
- Paket 2 je u buildu 24 **23 100 C** (ne 22 300), pa je sim ažuriran (§ 7.4): paket 3 počinje prosječnom igraču (25 min) oko dana 115 i traje ~11 dana; casual s 15 min ~18 dana; vješt s 40 min ~3 dana.
- Slot ide u `data/cosmetics/cosmetics.json` → `slots` (danas `pip_skin`, `meadow_bg`, `journal_frame`), s `preview: "meadow"` i `preview_args.scene = run`.
- Crtanje ukrasa u runu: novi sloj pored dalekih motiva kita (`kits[*].run.far`), ne u `run_controller.gd`.

**Testovi i art:** kao u [[kozmetika-paket-3]].

### 4.6 Pravi zvuk i ambijent Homea (I1 + I2)

> Plan, spisak zvukova, CC0 izvori s licencama i veličina paketa: [[plan-zvuka]] (grana `cloud/zvuk-plan`). Ovdje samo šta ulazi u build 25.

- **Stanje:** 60 efekata (63 WAV fajla) i 24 muzičke teme. Svih 84 ima `"source": "synth"` u `game/data/audio/sounds.json`.
- **I1:** zamijeniti 17 zvukova P1 iz plana, one koje igrač čuje najčešće: tap, back, tab, swipe, denied, coin, reward_tick, merge, seed_pick (i berba), seed_drop, seed_land, pour, lane, run_seed, run_hit, bush, loot_reveal. Svaki dobija 2–3 varijante. Izvori: Kenney paketi (CC0) i freesound samo s filtrom CC0. Zamjena ide kroz katalog, bez izmjene koda igre. Svaki fajl dobija red u dnevniku licenci.
- **I2:** jedan ambijent po sezoni, samo na Homeu. Glasnoća −18 + 10 · izraslo / 13 dB (od −18 do −8 dB), prelaz 2 s. Novi bus `Ambience` ide u `Music`, pa ga klizač muzike i mute kontrolišu bez izmjene `UiSettings.apply`. Glasnoća samo raste kako se polje puni, nikad ne pada.
- **Tri zamke iz plana:**
  - u `source` ostaje `"real"` (generatori `sfx_gen.py:621` i `music_gen.py:710` čuvaju samo `real`; sve drugo prepišu sintezom), a izvor ide u nova polja `origin` i `license`;
  - WAV mora biti 16-bitni. Za 24-bitni `--measure` upiše `db` −0,5, pa zvuk svira ~10 dB preglasno, a `audio_smoke` to ne uhvati;
  - budžet u `audio_smoke.gd:14` (`AUDIO_BUDGET_KB := 8192`) broji izvorne WAV i OGG fajlove i ima još samo ~519 KB. P1 ga probije, iako paket raste samo ~0,2 MB (Godot pakuje WAV kao QOA). Budžet treba podići ili brojati veličinu poslije importa.
- **Veličina:** zvuk u paketu raste s 5,4 na ~7,7 MB (P1 + P2 + ambijent), a AAB s 69,5 na ~71,8 MB, ispod cilja od 80 MB.

**Testovi:** `audio_smoke` (svaki id se učita i svira; novi budžet), novi `ambience_smoke` (glasnoća prati broj izraslih, samo na Homeu, mute radi), `fix_tel6_smoke` (`lane` ostaje 0,15–0,25 s i kategorija `game`), FPS i memorija A/B, veličina AAB-a u `release-check.ps1`.

### 4.7 Formacije prepreka (B6)

**Ideja.** Danas red prepreka bira slučajnu slobodnu stazu, a par slučajnu drugu (`run_controller.gd:1323-1340`). Formacija je kratak autorski niz redova. Težina se ne diže: isti broj redova u minuti, samo raspored koji se čita.

**Formacije** (staze 0 / 1 / 2, red po red, razmak = normalni razmak reda):

| Id | Redovi | Od levela | Šta igrač uči |
|---|---|---|---|
| `gate` | [0, 2] | 6 | prolaz kroz sredinu |
| `zigzag` | [0] → [2] → [0] | 8 | ritam lijevo-desno |
| `stairs` | [0] → [1] → [2] | 10 | jedan smjer |
| `double_gate` | [0, 2] → [1] → [0, 2] | 14 | sredina, pa strana, pa sredina |
| `funnel` | [0, 1] → [1, 2] | 16 | brz prelaz preko cijele staze |

**Pravila:**
- Udio formacija po levelu u `levels.json` (`formation_share`): L6–10 0,15 · L11–15 0,25 · L16–25 0,30 · Endless od 2:00 0,30. Ostalo ostaje slučajno kao danas.
- Formacija ne počinje ako u blizini spawna ima grm ili pickup (isto pravilo kao `_spawn_obstacle_row`); ako se ne može nastaviti, prekida se (nikad ne „gura“ prepreku na pickup).
- **Svaka formacija mora biti prolazna**: između dva reda Pip stigne preći do slobodne staze na najvećoj brzini levela (provjera po vremenu, ne po pikselima, isto kao B4 u [[dizajn-sljedeci-talas]] § 4).
- Ne u calm startu prvog runa, ne u Reviveovoj sigurnoj zoni.
- Second wind (build 24) smanjuje broj redova, ne formacije.

**Uslov za start:** analitika v2 (build 23) pokaže na kojim levelima igrači padaju (`f<L>`). Ako je zid samo gustina, prvo uključiti blažu krivu (BAL-01), a formacije tek poslije.

**Fajlovi i linije:** `scripts/run/run_controller.gd:1313-1321` (`_update_obstacle_stream`), `:1323-1340` (`_spawn_obstacle_row` → nastavak formacije), `:1477-1511` (`_try_spawn`, stari tok bez stream-a), `:1232-1245` (`_decorate_pair` za redove s dvije prepreke), `scripts/run/run_balance.gd:151` (`pair_lane`), novi `data/run/formations.json`, `data/run_levels/levels.json` (`formation_share`), `scripts/run/run_level_config.gd`.

**Analitika:** `RunTelemetry` broji `formations` i pad u formaciji (`f_hit` {id}).

**Testovi:**
- GUT `test_formations`: svaka formacija prolazna na najvećoj brzini svakog levela (vrijeme prelaza staze < razmak redova); udio po levelu; ne u calm startu; prekid kad je pickup u stazi.
- Smoke `run_formation_smoke` (seed s formacijom, pravi swipe): Pip prođe `zigzag` bez udarca.
- `levels25_smoke`, `level_assist_smoke`, `economy_balance_smoke` zeleni; model `b24_level_calib.py` dobija formacije kao varijantu (rizik po prepreci se ne mijenja, mijenja se klaster).

**Art:** nema.

### 4.8 Pip drži najbolji plijen (D7)

**Pravila:** poslije runa (pređen ili pao) Pip na Home polju drži sjeme najrjeđe vrste iz plijena (pri istoj rijetkosti: najviše komada, pa ime) 20 s ili do tapa. Tap → oblačić `Best find: Barn Tulip ×3`. Plijen bez sjemena → ništa. Festivalska sjemenka ima prednost pri istoj rijetkosti.

- Prednost: tap na Pipa i poklon (G4) idu prije (poklon > plijen). Ne usred hoda, berbe ni vodiča. Pip i dalje živi (build 24), ali bez sezonskih rekvizita dok drži sjeme.
- Reduce motion: drži, bez skakutanja.

**Fajlovi i linije:** izvor plijena `scripts/autoload/game_state.gd:2131-2134` (`carry_raw_seed_bag` u `finish_run`); FSM polja `scripts/ui/season_field.gd:1692-1714` (`_life_allowed`, `_life_try`) i `:1834` (`_life_still_schedule`), `scripts/ui/season_field_pip.gd:130` (`play_life`), `:152` (`visible_props`), `scripts/ui/pip_field_life.gd:109` (`pick_season` → ne dok drži); tačka šape u `data/pip/rig.json` (ako fali, CD je dodaje).

**Testovi:** GUT izbor „najboljeg“ (rijetkost, broj, ime; festival); smoke `field_pip_holds_loot_smoke` (vidljivo poslije runa, nestane poslije 20 s ili tapa, G4 poklon ima prednost); `field_pip_life_smoke` zelen.

**Art:** tačka šape u rigu (mala izmjena), ako fali.

### 4.9 Motivi plaćenih tema (I5)

**Pravila:** svaka tema za coine dobije jedan mali statičan motiv: Moonlit Warren — polumjesec (novi), Coral Tide — školjka (`fx_frames.shell`), Starfall Glade — zvijezda padalica (`fx_frames.meteor`), Ember Fen — žar (`fx_frames.ember`). Mjesta: gornji desni ugao kartice sezone (Home i Camp), Journal zaglavlje sezone, naslov ekrana plijena kad je run bio u toj temi. Besplatne sezone i festival bez motiva.

**Fajlovi i linije:** `scripts/ui/home_v3_card_content.gd:194` (`configure`), `scripts/camp/season_link_card.gd` (Camp kartica), `scripts/ui/collection_journal.gd:472-483` (`_season_header`), `scripts/ui/loot_screen.gd:136` i `:220-223` (`get_title` / `set_title`), `data/pip/rig.json` (`fx_frames`: `shell`, `meteor`, `ember` postoje), `data/seasons/seasons_kit.json` (novo polje `motif` po plaćenoj temi).

**Testovi:** smoke `premium_motif_smoke` (motiv na 3 mjesta za svaku kupljenu temu, nema ga na besplatnim); `screen-matrix`.

**Art:** polumjesec (jedan SVG).

### 4.10 Pipov sedmični dnevnik (P1, novo)

**Ideja.** Prvi ulazak u novoj ISO sedmici, ako je igrač prošle sedmice igrao bar jedan dan: jedna mala kartica s Pipom.

**Ekran:** postojeći popup (`PopupModal`), naslov `Last week in the meadow`, do 4 reda samo od onoga što nije nula:
- `12 runs · 3 levels passed`
- `9 flowers grown` (★3)
- `Best find: Crystal Peony ×2`
- `Longest Endless: 3:12`
Dugme `Lovely!` zatvara. Bez nagrade, bez poređenja sa sedmicom prije, bez „keep it up“.

**Pravila:**
- Ne prvog dana igre, ne usred vodiča, ne isti dan kad i dnevni poklon prvi put (poklon ima prednost; dnevnik čeka sljedeći ulazak u Home iste sedmice).
- Nije igrao prošle sedmice → ništa (ni „we missed you“).
- Prekidač: nema; zatvaranje je jedan tap.

**Save:** `week_log` {`week`: "2027-W11", `runs`, `levels`, `t3`, `best`: {type, n}, `endless`, `shown`: "2027-W10"}. Puni se iz istih mjesta kao brojači G7 (§ 4.3).

**Fajlovi i linije:** ISO sedmica iz `scripts/economy/weekly_seed.gd:62-87` (`iso_week`, `week_key`); brojači § 4.3; prikaz na Homeu uz `home_news.gd` redoslijed popupa (dnevni poklon prvi).

**Testovi:** GUT `test_week_log` (nova sedmica, prazna sedmica, prelaz godine 52 → 1, samo redovi > 0); smoke `week_log_smoke` (dev sat ponedjeljak → kartica jednom; dnevni poklon prvi); `text_clip_audit_smoke`.

**Art:** nema (Pip glava iz `UiPip.hud_texture`, postojeći popup).

---

## 5. Kasnije (i zašto)

### 5.1 B3 · Vrijeme u runu

- Sim (§ 7.3): sunce (+10 % coina u trećini runova) ubrza sezone −1…−2 %. Ekonomski je u redu.
- Razlog za kasnije: kiša kao overlay je FPS rizik na slabim telefonima, i kiša + formacije (B6) + festival su tri nove stvari u istom runu. Prvo B6 i podaci o padovima.
- Ako se radi: najava uz ime levela, po danu (isti za sve runove tog dana), bez uticaja na prepreke.

### 5.2 B4 · Krtica kao prepreka

- Najava mora biti po vremenu (≥ 1,0 s), ne po pikselima. Na brzini L25 to je ~2 dužine ekrana.
- Treba novu pozu Nibbsa „iz rupe“ (CD). Ide poslije B6, jer krtica je formacija s najavom.

### 5.3 H1 · Bramble, treći ljubimac

- `scope-i-granice` OUT: „3+ ljubimci na launch“ — poslije launcha je dozvoljeno, ali traži red u scopeu.
- Art: novi rig, ~16 klipova (kao Nibbs). To je najveći art posao od svih kandidata, a festival i 9. sezona su važniji za mart–april.
- Prijedlog: CD brief u buildu 26, otključavanje na Camp Lv 4, samo izgled.

### 5.4 K6 · Plan prevoda

**Stanje u kodu:** igra nema `tr()` sistem. Tekstovi su u konstantama u kodu (`S_*` u `scripts/visual/ui_*.gd`, npr. `ui_popups.gd`) i u podacima (`seasons.json` imena i taglinovi, `flower_notes.json` 48 rečenica, `cosmetics.json`, `seasons_kit.json` `strings_en`). Lokalizacija je u OUT tabeli `scope-i-granice` („ASO kasnije“).

**Faze:**

| Faza | Šta | Vel. | Kad |
|---|---|---|---|
| 0 | Njemački listing na Playu (K5): naslov, kratki i dugi opis, screenshotovi s engleskim tekstom | S | odmah (nije kod) |
| 1 | Mjerenje: posjete i instalacije iz DE / AT / CH u Play Consoleu 4 sedmice poslije listinga | — | ~mart |
| 2 | Priprema koda: svi tekstovi kroz `tr()` (konstante → ključevi), `translations/en.csv`, alat koji nađe tekst van `tr()` (smoke) | M–L | tek ako faza 1 pokaže interes |
| 3 | Njemački u igri: `de.csv`, provjera dužine (njemački je ~30 % duži → `text_clip_audit_smoke` na DE), font s umlautima | M | poslije faze 2 |
| 4 | Ostali jezici po podacima (ES, PT-BR, FR) | M po jeziku | — |

- Rizik faze 2: dira skoro svaki UI fajl → konflikti s paralelnim granama. Raditi je kao jednu sesiju, na početku builda, s alatom koji mehanički pravi ključeve.
- Play promotivni sadržaj vidi samo igrač s jezikom za koji postoji opis (istraživanje § 1.3). Njemački listing pomaže i festivalskoj kartici.

### 5.5 Ostalo

- **P2 posjetilac pune livade:** dobar uz 9. sezonu i trofej; art za 9 životinja → build 26+.
- **G6 dnevni izazov:** i dalje pokriven dnevnim zadacima (G1).
- **E4 zone u Campu, I3 tablet, K7 manji paket, K8 iOS:** bez promjene od [[dizajn-sljedeci-talas]] § 4.

---

## 6. Redoslijed builda 25 i scope

| Korak | Šta | Zašto ovim redom |
|---|---|---|
| P0 | plan builda 25 + red u `scope-i-granice`; CD brief festivala (do ~15. 1.) | CD treba ~3–4 sedmice |
| P1 | #3 brojači (faza 1) | festival, dnevnik i dostignuća ih koriste |
| P2 | #1 festival — kod s privremenim artom (krugovi u boji) | najduži posao; rok |
| P3 | #4 korpa (B7), pa B8 kad stigne overlay | mali rizik, sim gotov |
| P4 | #2 dijeljenje | Android dio na emulatoru |
| P5 | #8 Pip drži plijen, #9 motivi, #10 dnevnik | mali, bez novog arta (osim polumjeseca) |
| P6 | #6 zvuk P1 + ambijent | zamjena kroz katalog |
| P7 | #5 paket 3 | kad stigne CD paket |
| P8 | #7 formacije | tek uz podatke padova |
| P9 | #1 festival — pravi art iz CD paketa | do ~20. 2. |
| P10 | #3 faza 2 (Play Games), samo ako vlasnik u Q9 izabere build 25 | plugin + Play Console |
| P11 | `release-check.ps1`, upload, Play kartica (vlasnik) | do ~1. 3. |

**Ako zafali vremena, ovim redom ispada:** #7 formacije → #3 faza 2 → #5 paket 3 → #6 ambijent. Festival (#1) ne ispada.

**Novi save ključevi (svi opcioni, `SAVE_VERSION` bez izmjene):** `festival`, `milestones`, `week_log`, `loadout_type_ids` (zamjenjuje `loadout_type_id`).

**Prijedlog reda za `scope-i-granice`** (upisati tek kad vlasnik odobri): „Build 25 (na zahtjev, [[dizajn-build-25]]): Bloom festival 18. 3. – 7. 4. svake godine (festivalske sjemenke u runovima, strana Journala, 3 izgleda kao nagrada, poslije u Shopu za coine; bez odbrojavanja i FOMO poruka), dijeljenje slike cvijeta i livade (bez nagrade), brojači i Meadow stats (Play Games dostignuća uslovno), korpa s 3 pregrade i na Pipovim leđima, kozmetika paket 3 (ukrasi staze), pravi zvuk P1 i ambijent Homea, formacije prepreka (uz podatke), Pip drži najbolji plijen, motivi plaćenih tema, Pipov sedmični dnevnik — Pillar 2 OK.“

---

## 7. Simulacija brojki (2026-12-25)

### 7.1 Alat i model

- `scripts/analytics/b24_economy_sim.py` je proširen opcijama za build 25 (sve isključene po defaultu): `fest` (festival), `fest_w`, `fest_smart`, `fest_day`, `basket` / `basket_bonus` (korpa), `weather` (B3). Stare varijante daju **iste** brojke kao prije (provjereno istim seedovima).
- Nova osnova **`b24`** = dnevni pokloni builda 23 + paket builda 24 (§ 11.6) + Ember Fen kao 4. tema.
- Novi izvještaj `scripts/analytics/b25_sim_report.py`: dani do otključavanja s promjenom prema `b24` po istom seedu (± je 95 % interval), festival, korpa, nadogradnje, kasna igra.
- **Festival u modelu:** dodatna sjemenka na `first` s, pa svakih U(lo, hi) s vremena runa; skupi se s istom vjerovatnoćom kao pickup na toj brzini; Loot Boost i pad (pola) važe; 4 sjemenke = 1 T3; strana je gotova kad svaka od 6 vrsta ima T3. „Dan“ = dan igre (25 ili 15 minuta). Igrač koji igra 3× sedmično u 21 dan ima 9 dana igre.
- **Nije u modelu:** Revive, reklame, festivalske sjemenke u grmu, stvarni ritam igrača.

Komande (40 putovanja po profilu za tempo, 24 za festival):

```
python scripts/analytics/b24_economy_sim.py --reps=24 --day-min=15,25 --profiles=casual,average,skilled --variants=b25_f45s,b25_f60s,b25_f75s,b25_f90s --stop-day=25 --out=fest.json
python scripts/analytics/b24_economy_sim.py --reps=40 --seed0=2000 --day-min=25 --profiles=casual,average,skilled --variants=b24,b25_f60s,b25_bk_season,b25_bk_season20,b25_bk_path,b25_bk_l15,b25_weather,b25_rec --stop-at="amber_canopy otključan" --out=unlock.json
python scripts/analytics/b25_sim_report.py fest.json unlock.json
```

### 7.2 Festival (E5): koliko sjemenki

Dani igre od početka festivala (medijan) do pune strane (6 / 6) i udio igrača koji je završe. Festival počinje 2. dana igre (novi igrač, npr. iz Featuringa); početak 30. dana daje skoro isto.

| Varijanta | casual 15 min | casual 25 min | average 25 min | skilled 25 min |
|---|---|---|---|---|
| prva 12 s, pa 18–26 s, bez sreće | — | — | 2,1 dan | — |
| prva 30 s, pa 40–50 s, bez sreće | 11,7 (92 % u 21 dan, 17 % u 9) | 9,6 | 5,6 | 3,7 |
| prva 40 s, pa 50–70 s, težine 1 / 0,8 / 0,6, bez sreće | 14,6 (83 %, 8 %) | 10,7 | 6,8 | 4,1 |
| prva 30 s, pa 40–50 s, **sa srećom** | 7,0 (100 %, 79 %) | 4,9 | 3,0 | 2,3 |
| **prva 40 s, pa 50–70 s, sa srećom (preporuka)** | **10,6 (100 %, 17 %)** | **7,3 (100 %, 88 %)** | **4,2 (100 %, 100 %)** | **2,7** |
| prva 45 s, pa 65–85 s, sa srećom | 13,6 (100 %, 4 %) | 8,8 (100 %, 58 %) | 5,4 | 3,4 |
| prva 50 s, pa 80–100 s, sa srećom | 16,1 (96 %, 0 %) | 10,3 (100 %, 25 %) | 6,3 | 4,4 |

U zagradi: udio koji završi za 21 dan igre (igra svaki dan) i za 9 dana igre (3× sedmično).

- **Bez sreće** skoro svo čekanje ide na zadnji cvijet. Igrač ima 5 od 6, a sjemenke i dalje padaju za cvjetove koje već ima.
- **Sa srećom** (vrsta koju imaš pada × 0,25) svi profili koji igraju svaki dan završe za 21 dan.
- **Preporuka:** prva sjemenka na 40 s, pa svakih 50–70 s, sa srećom. Casual igrač uzme ~1 sjemenku na 6 runova, prosječan ~1 na 4, vješt ~1 na 2. Prosječan igrač završi za ~4–4,5 dana (24 i 40 ponavljanja). Festival i dalje traje 21 dan, za one koji dođu kasnije ili igraju rjeđe.
- Ako vlasnik želi da festival traje duže i prosječnom igraču (npr. 6–8 dana): 45 / 65–85 s. Cijena: casual koji igra 3× sedmično skoro nikad ne završi (4 %), ali ništa ne gubi (Shop poslije, iduća godina).

**Uticaj na ekonomiju** (Amber, isti seed kao `b24`): casual +1 % (±1), average 0 % (±1), skilled +1 % (±3). Festival ne daje coine; trošak je samo vrijeme spajanja.

### 7.3 Korpa (B7) i vrijeme (B3)

| Varijanta | casual 25 | average 25 | skilled 25 | vrsta u korpi po runu (casual · average · skilled) |
|---|---|---|---|---|
| `b24` (1 pregrada, +20 %) | Amber 45,0 d | 34,6 d | 19,9 d | 1,0 · 1,0 · 1,0 |
| 2. / 3. pregrada s Frostom / Lanternom, +15 % svaka | +0 % (±1) | −1 % (±1) | +3 % (±3) | 2,5 · 2,6 · 2,7 (do Ambera 1,9–2,0) |
| **isto, +20 % svaka (preporuka)** | **+0 % (±1)** | **−2 % (±1)** | **+2 % (±3)** | ≈ isto |
| pregrade s pređenim putem sezone (L25) | +1 % (±1) | 0 % (±1) | +1 % (±3) | 1,0 · 1,0 · 2,7 |
| pregrade s levelom 15 sezone | 0 % (±1) | −1 % (±1) | −1 % (±3) | 2,8 · 2,8 · 2,8 |
| B3: sunce / kiša / vjetar po runu | −1 % (±1) | −2 % (±1) | −1 % (±3) | — |

- Korpa s više vrsta **ne ubrzava sezone**: otključavanje drže coini i ★3 sezone, a dodatne vrste u korpi su ★2 (nadogradnje). Nadogradnje prve sezone dođu ~1 dan ranije (casual 10,4 → 9,5 dana), kasnije sezone isto.
- „Pređen put“ kao uslov ne valja: casual i average skoro nikad ne pređu level 25 (zid 15–25), pa im druga pregrada ne bi došla.
- Zato: pregrade uz otključavanje sezona (jasno i predvidivo) i **+20 % za svaku vrstu** (bez „smanjenja“ postojeće korpe).

### 7.4 Kozmetika paket 3 (E2)

Dani (medijan, 12 putovanja), osnova `b24` + paket 3 poslije paketa 2:

| Profil · min dnevno | 4 teme kupljene | paket 2 gotov | paket 3 počeo | paket 3 gotov | trajanje paketa 3 |
|---|---|---|---|---|---|
| casual · 15 | 152 | 200 | 202 | 220 | ~18 dana |
| casual · 25 | 111 | 145 | 147 | 161 | ~14 dana |
| average · 25 | 85 | 113 | 115 | 126 | ~11 dana |
| average · 40 | 60 | 79 | 80 | 88 | ~8 dana |
| skilled · 25 | 47 | 61 | 62 | 66 | ~4 dana |
| skilled · 40 | 32 | 40 | 41 | 44 | ~3 dana |

- Kao u [[kozmetika-paket-3]]: paket 3 je kratak za vješte igrače. Sljedeća svrha coina poslije njega je 9. sezona kao tema (ako vlasnik izabere temu, [[sezona-9]]) ili festivalski izgledi u Shopu.

### 7.5 Sve zajedno

Preporučeni paket (`b25_rec`: festival 40 / 50–70 s sa srećom, korpa 3 pregrade +20 %, paket 3) prema `b24`, dani do Ambera: casual 0 % (±1), average −2 % (±1), skilled +1 % (±3). Build 25 ne mijenja tempo igre.

---

## 8. Claude Design briefovi koji trebaju

| Brief (treba napisati) | Za | Kad |
|---|---|---|
| `cd-brief-festival.md` | #1: 6 cvjetova × 3 tiera, vijenac sjemenke, 3 izgleda, zaglavlje, Play slike | do ~15. 1. (paket do ~10. 2.) |
| dopuna `cd-brief-run-paket.md` | #4 B8 korpa na leđima, #9 polumjesec | uz festival |
| `cd-brief-kozmetika-3.md` | #5 (postoji) | poslati |

Pravilo projekta za svaki CD paket: poslije raspakivanja izmjeriti FPS svake animacije i napisati izvještaj na bosanskom.

---

## Povezano

- [[dizajn-sljedeci-talas]] · [[odluke-za-vlasnika]] · [[istrazivanje-eventi-liveops]] · [[kozmetika-paket-3]] · [[play-games-dostignuca]] · [[plan-zvuka]] · [[sezona-9]]
- [[scope-i-granice]] · [[design-pillars]] · [[CHECKPOINT]]
- [[06-production/_index|← Produkcija]]
