---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, dizajn, backlog, ideje, build-24, poslije-launcha, top-10]
povezano:
  - plan-build-22
  - analiza-poslije-builda-21
  - plan-build-22a
  - scope-i-granice
  - design-pillars
  - ekonomija-brojevi
  - CHECKPOINT
ai_sažetak: "Dizajn sljedećeg talasa (2026-12-24, bez koda): svih 35 malih dorada i 23 veće stvari iz plan-build-22 provjereno u kodu (prijedlog, veličina, rizik, Pillar 2, ovisnosti, vrijednost), 12 stavki zastarjelo ili već urađeno, ideje iz ideje-*.md mapirane na šifre, 4 male odluke kao pitanja vlasniku, top 10 za build 24 s mini-specovima (ekrani, EN tekstovi, brojevi, testovi, art) i 4 Claude Design briefa pored. Dopuna 2026-12-25: simulacija brojki u Pythonu (§ 11: zlatni grm sigurno jednom po levelu, kombo ×1,5, Weekly bloom 150 C jednom sedmično, paket 2 traje ~3 sedmice prosječnom igraču, zid levela 15–25) i mini-specovi za stavke 11–20 (§ 12)."
---

# Dizajn sljedećeg talasa — build 24 i dalje

> **2026-12-24, sesija „dizajn sljedećeg talasa“.** Bez koda igre. Vlasnik je tražio da se paralelno pokrene što više posla: prvo planirano, pa dalja razrada dizajna i ideja s liste.
> Izvori: [[plan-build-22]] (§ Kasnije, § Veće stvari / v2, § Male odluke), šifre iz [[analiza-poslije-builda-21]] § 7, `docs/03-content/ideje-*.md`, [[ideje-kad-predloziti]]. Za svaku stavku je **provjereno u kodu** (commit `6ebfd5f`, build 22) šta već postoji.
> Nije u scopeu dok vlasnik ne odobri build 24. Prije koda: red u [[scope-i-granice]], plan builda s pod-planovima i testovima.

**Oznake:**
- **Veličina:** S = sati, M = 1–3 dana, L = sedmica ili više.
- **Vrijednost:** **Z** = zadržavanje, **M** = monetizacija, **D** = dojam (osjećaj, izgled, ocjena na Playu).
- **P2** = Pillar 2 (Fair F2P), provjera za svaku stavku.
- **Preporuka:** **B24** (top 10 za build 24), **B25** (sljedeći kandidat), **Kasnije**, **Podaci** (čeka analitiku), **Zatvoriti**, **Urađeno**.

---

## 0. Ukratko

### 0.1 Top 10 za build 24

| # | Šifre | Šta | Vel. | Vrijednost | Jedna rečenica |
|---|---|---|---|---|---|
| 1 | B1 + B2 | **Zlatni grm i kombo grmova** | M | D, Z | Jedan zlatni grm po levelu daje sigurno najrjeđe otključano sjeme sezone, a grmovi pokupljeni zaredom daju ×1,5 coina. |
| 2 | H3 | **Kozmetika paket 2** | M + art | Z, D | 10 novih izgleda za coine (4 sezonska Pip skina, Gardener Pip, 3 livade, 2 okvira Albuma, ukupno 22 300 C) daju coinima svrhu poslije tema. |
| 3 | J2 | **Dva nova rewarded mjesta** | S–M | M | „Free coins“ u Shopu (3 × 40 C dnevno) i „×2 coins“ na sanducima Level Patha, uvijek opciono i s limitom, tek kad analitika pokaže da reklame stižu. |
| 4 | E3 | **Sjemenka sedmice** | S–M | Z | Svake sedmice jedna rijetka sjemenka po sezoni pada 50 % češće, a prvi T3 od nje (jednom sedmično) donese 150 C, bez odbrojavanja. |
| 5 | D2 | **Pip živi na polju** | S–M | D | Uvezati 16 gotovih sezonskih interakcija s rekvizitima i neiskorištene idle / kihanje / divljenje iz `behaviors.json`. |
| 6 | H5 + H7 + A2 | **Journal detalji i tekstovi svijeta** | M | D, Z | Tap na cvijet u Journalu otvori detalj s jednom rečenicom o cvijetu, a taglinovi sezona (danas nigdje prikazani) dođu na Home i u Journal. |
| 7 | B10 + H6 + B11 | **Tijesno izbjegavanje i niz korpe** | S | D | „Close!“ s brigom na licu malog Pipa kad za dlaku izbjegneš prepreku, i puls čipa kad korpa pogodi 3× zaredom. |
| 8 | D9 + F2 | **Sezona spremna** | S | Z | Kad se sljedeća sezona može otključati: tačka na tabu Home i kartici, kvačice na ispunjenim uslovima, jedna poruka. |
| 9 | C2 + C4 + C8 | **Arena: spas od Nibbsa, vibracija, objašnjenje** | S | D | Sjemenka uhvaćena dok je Nibbs jede je spašena (danas nestane), kratka vibracija kad sjemenka dođe do para, i tap na brojač objasni limit 200. |
| 10 | K10 | **Rijetkost i oblikom** | S–M + art | D | Mali znak (tačka / romb / kristal) uz boju rijetkosti, jer su plava i ljubičasta pozadina u sivoj slici iste (kontrast 1,04 : 1). |

Mini-specovi su u § 8, a Claude Design briefovi u § 10. Brojke za #1, #2 i #4 su provjerene simulacijom (§ 11, 2026-12-25), a sljedećih 10 stavki (11–20) ima mini-specove u § 12. Sve odluke za vlasnika iz svih sesija (build 23, Featuring, build 24) skupljene su u [[odluke-za-vlasnika]].

### 0.2 Pitanja za vlasnika

**Male odluke iz playtestova** (detalji i obrazloženje u § 6):

| # | Pitanje | Preporuka |
|---|---|---|
| Q1 | Coini iz grma: 3–5 (danas) ili 1–4? | **Ostaje 3–5.** |
| Q2 | Camp: meki ili tvrdi pod? Tekst „Magnet needs…“ ili „Magnet Lv 3 needs…“? | **Ostaje kako je:** držanje staje (tvrdo), tap proda uz upozorenje (meko); tekst bez „Lv“. |
| Q3 | Hoda li Pip do cvijeta s Reduce motion? | **Da, hoda** (odgovor na tap igrača), bez skakutanja; lutanje ostaje isključeno. |
| Q4 | Kako tumačiti „sjemenka s polja jednom dnevno“? | **Ostaje današnje:** svaka berba baca 60 %, mjesto koje je danas dalo sjeme ne daje do sutra; tekst u oblačiću to kaže. |

**Odluke za build 24:**

| # | Pitanje | Preporuka |
|---|---|---|
| Q5 | Odobravaš li top 10 (§ 0.1) kao build 24? | Da; redoslijed u § 9. |
| Q6 | Zlatni grm: sigurno jedan po levelu (na 25–50 % levela; u Endlessu na 45 s, pa svakih 60 s) i nagrada 1 najrjeđe sjeme + 5 C? *Prije simulacije: 50 % po levelu.* | Da. Simulacija (§ 11.3): po starom ga prosječan igrač vidi u ~1 od 13 runova, po novom u ~1 od 4; tempo sezona 0…−3 %. |
| Q7 | Nova rewarded mjesta (Shop „Free coins“ 3 × 40 C dnevno; ×2 coini na sanducima Level Patha)? | Da, ali tek kad `ad_fail` / analitika v2 pokaže da reklame stižu; limiti kroz remote config ako postoji. |
| Q8 | Kozmetika paket 2: imena i cijene iz `cd-brief-kozmetika-2.md` § 3.1? | Da; CD može predložiti druga imena. |
| Q9 | Rijetkost oblikom (K10): znak uključen po defaultu? | Da, s prekidačem „Rarity shapes“ u Settings. |
| Q10 | Zatvoriti ideje: B13 generator levela, C6 Dew Pair, B16 privremeni boostovi u runu, D4 +1 % po cvijetu, hod Pipa do ormara (D10), G8 cloud save za v1? | Da (razlozi u § 2 i § 4). |
| Q11 | Bug iz pregleda: sjemenka koju igrač uhvati dok je Nibbs jede ipak nestane. Popraviti odmah (hotfix) ili u buildu 24 (#9)? | U buildu 24, osim ako stigne žalba igrača. |

**Nova pitanja poslije simulacije i stavki 11–20 (2026-12-25):**

| # | Pitanje | Preporuka |
|---|---|---|
| Q12 | Zlatni grm, kombo i sjemenka sedmice zajedno ubrzaju casual i average igrača 10–12 % (svaka stavka sama 0–7 %). Prihvatiti kriterij **−12 % za paket** uz −8 % po stavci? | Da, ali potvrditi kad stigne statistika builda 23. Brži coini u prve 2 sedmice (~+15 %) pomažu zadržavanju, a kraj besplatnog sadržaja ionako određuje težina levela (§ 11.6). Za −8 % ukupno morala bi ispasti cijela stavka (npr. kombo). **Pazi:** build 23 sam već ubrza 16–19 %, a oba zajedno 23–27 % (§ 11.9). |
| Q13 | „Weekly bloom“: 150 C **jednom sedmično ukupno**, umjesto jednom po sezoni? | Da: isti efekat kao 100 C po sezoni, a igrač ne mora svake sedmice obići sve sezone (§ 11.6, § 8.4). |
| Q14 | Zid levela 15–25 (stavka 11): u modelu casual igrač skoro ne prelazi level 15+, a prosječan level 20+. Pripremiti blažu krivu i „Second wind“ sada, a uključiti tek kad analitika v2 pokaže stvarni prolaz? | Da. Bez podataka ne mijenjati težinu (model nema Revive ni stvarne igrače). |
| Q15 | Kozmetika paket 3 (stavka 12): 6 ukrasa staze za ukupno 14 500 C, kao sljedeća svrha coina poslije paketa 2? | Da: dizajn sada (spec [[kozmetika-paket-3]] i `cd-brief-kozmetika-3.md` su gotovi), kod poslije paketa 2. |
| Q16 | Kartica za dijeljenje (stavka 13, G9) traži novi Android plugin za dijeljenje slike. Prihvatiti novi plugin u exportu? | Da, ali tek u buildu 25; prvo provjeriti veličinu AAB-a i `release-check`. |
| Q17 | Stari `game/scripts/dev/economy_sim.gd` i `ekonomija-brojevi.md` su još na buildu 20 (20 levela, 3 staze). Ažurirati ih, ili ubuduće koristiti Python sim `scripts/analytics/b24_economy_sim.py`? | Python sim za planiranje. `economy_sim.gd` ažurirati kad se dira kod ekonomije (mala stavka uz #1). |

### 0.3 Zastarjelo ili već urađeno (13)

A1 (ruka u vodiču postoji), A3 (savjet za grm postoji), B5 (bala sijena je već prepreka), B12 („+2“ za blizance postoji), C1 (vučenje već ističe sve iste), D5 (red sljedećeg nivoa postoji), D8 (zamijenjeno znakom „spreman“), F3 („Kept half“ postoji), H4 (kartica u Shopu već pokazuje stvar, a tap na Pipa pušta potpis animaciju), I4 (Kenney ikone se više ne vide), B13 (generator levela), C6 (Dew Pair), te iz [[ideje-kad-predloziti]] UX-01…04 / MA-01 / MA-01b. Detalji u § 2.

---

## 1. Okvir

### 1.1 Gdje smo

| Build | Šta | Stanje 2026-12-24 |
|---|---|---|
| 20 (1.0.1) | prvo izdanje | live na Playu od 2026-12-17 |
| 21 (1.0.2) | FIX-TEL-10, tutorijal od Levela 1, nove AdMob jedinice | interni test; čeka Promote u produkciju |
| 22 (1.0.3) | 16 izmjena vlasnika, Auto Merge, ažuriranje s Playa | `RELEASE OK`, čeka upload |
| 23 (~sredina januara) | Ember Fen (E1), sezonski trofej (D3), store i Featuring (K2 / K3 / K9) + paralelne sesije ispod | u radu |
| **24** (~februar) | **ovaj dokument** | prijedlog |

### 1.2 Šta build 24 treba da uradi

- **Zadržavanje poslije prve sedmice.** Daily Goals, niz dana i poklon za povratak (G1–G3) pokrivaju dnevnu petlju. Build 24 treba **sedmični i dugoročni** razlog: sjemenka sedmice (E3), kozmetika kao svrha coina (H3), Journal kao kolekcija (H5).
- **Ocjena ≥ 3.8** do Indie Games Cornera (~2027-02-25): sitnice koje se osjete (zlatni grm, Pip živi, tijesno izbjegavanje), pravednost (spas od Nibbsa) i pristupačnost (K10).
- **Zarada je tanka po dizajnu** (2 rewarded dugmeta, oba na ekranu plijena): dva nova rewarded mjesta na prirodnim pauzama (J2), samo ako reklame stvarno stižu.
- **Mala cijena.** Sve iz top 10 je S ili M; ništa ne traži novi sistem, novu valutu ni novi ekran osim jednog sheeta (detalj cvijeta).

### 1.3 Pravila za sve prijedloge

- **Pillar 2 se nikad ne žrtvuje:** nema energije, plaćanja za nastavak, paketa coina, popusta, tajmera ni „limited“ ponuda (`scope-i-granice.md` OUT tabela). Rewarded samo na prirodnoj pauzi, opciono i s limitom.
- **Pillar 1:** nijedan run ne smije biti prazniji nego danas. Nove nagrade su dodatak, ne zamjena.
- **Odbačene ideje se ne vraćaju** ([[analiza-poslije-builda-21]] § 7, 17 stavki): npr. zvjezdice rijetkosti, dnevni zadatak Arene na Homeu, čip u headeru koji vodi u Shop, „keep N“ u Campu.
- Svaka nova animacija: FPS A/B na laptopu (≤ +0,3 ms medijan), Reduce motion varijanta.

### 1.4 Ovisnosti od paralelnih sesija (ovdje se ne razrađuju)

| Šifra | Sesija | Šta nam treba od nje |
|---|---|---|
| G1 Daily Goals | daily-goals | E3 i J2 ne smiju dati istu nagradu dvaput; Daily Goals može tražiti „Collect 5 seeds of the week“ (§ 8.4). Skriveni dnevni zadatak Arene (`economy/arena.gd:18-132`) vjerovatno postaje dio G1. |
| G2 niz dana, G3 poklon za povratak, G4 poklon na tap Pipa | daily-streak | Ako G2 doda „×2 dnevni poklon“ preko reklame, J2 ga ne dodaje. G4 dira tap na Pipa na polju, D2 dira njegov FSM (§ 8.5): isti fajl `ui/season_field.gd`. |
| E1 Ember Fen | ember-fen | Zlatni grm, sjemenka sedmice i kozmetika moraju raditi i u 8. sezoni. |
| D3 sezonski trofej | (uz E1) | D9 + F2 (§ 8.8) ne smiju dati istu poruku kao trofej. |
| K1 In-App Review | in-app-review | Lijepi trenuci iz builda 24 (zlatni grm, „Weekly bloom“) su kandidati za okidač ocjene. |
| Analitika v2 | analytics-v2 | Prihod po mjestu reklame (J2), ekonomija coina (H3, E3), događaji tutorijala (T16). J2 bez ovoga ne kreće. |
| K2 / K3 / K9 | featuring-store | Zlatni grm i novi skinovi su materijal za screenshotove i video. |
| B9 „New seed!“, F4 brojanje coina, C3 tačka na Arena tabu, B15 Endless cilj | small-polish | B9 i niz korpe (B11) koriste isti sloj poruka u runu; F4 i J2 isti brojač u headeru; B15 je preduslov za B14. |

---

## 2. Zastarjelo ili već urađeno

Provjereno u kodu (build 22, commit `6ebfd5f`).

| Šifra | Stanje | Dokaz | Šta dalje |
|---|---|---|---|
| **A1** ruka u tutorijalu | **urađeno** | `ui/guide/guide_overlay.gd:565-657` crta prst i dlan kodom, s animacijom tapa, vučenja i swipea; swipe ima i strelice | zatvoriti |
| **A3** „Bush bonus!“ | **urađeno drugačije** | Level 1 ima lekciju „Bushes: Run through a bush between two lanes for bonus loot.“ (`run/run_controller.gd:631`) | zatvoriti |
| **B5** bala sijena | **urađeno drugačije** | U Country Bloomu je „kamen“ nacrtan kao `hay_bale`, a „panj“ kao `fence_gate`; svaka od 8 sezona ima 2 svoje prepreke (`seasons_kit.json:2798-2808`, `obstacle_visual.gd:35`). Stara proceduralna boja `HAY` (`ui_run.gd:52-54, 361-367`) je mrtav kod. | zatvoriti; mrtav kod obrisati uz čišćenje |
| **B12** dvostruki „+2“ | **urađeno** | pečat „×2“, dvije sadnice, „+2 Name“ (`pickup_fx.gd:308, 354-356`, `run_pickup_feed.gd:22-24`), „N twins“ na plijenu | zatvoriti |
| **C1** dugi pritisak | **urađeno drugačije** | pri vučenju sve iste sjemenke istog tiera pulsiraju (`merge_arena_controller.gd:705-754`); dugi pritisak bi uz to izjednačio plaćeni Merge Hint (1500 C) | zatvoriti |
| **D5** red za sljedeći nivo | **urađeno** | `UpgradeCard`: „Lv N / 4“ i npr. „Reach 205 → 260“ u mint pilulici (`ui/popup/upgrade_card.gd:135-220`) | zatvoriti |
| **D8** puls diska pri prvoj berbi | **zamijenjeno** | znak „spreman“ (sjaj, iskrice, igra svakih ~4 s, build 21) + lekcija „Pick blooms“ s rukom; disk iza cvijeta je izbačen u FIX-TEL-8 | zatvoriti |
| **D10** ormar | **djelimično** | Ormar → Shop · Looks urađeno (build 21 g6); hod Pipa do ormara ne postoji | ostatak zatvoriti (Q10): kašnjenje prije otvaranja sheeta je gore za UX |
| **F3** „Kept half“ | **urađeno** | precrtan stari broj uz pola + pečat „Kept half“ (`loot_screen.gd:210, 244-260`) | zatvoriti |
| **H4** „Probaj“ izgled | **urađeno** | kartica u Looks ima `ItemPreview` pozornicu: skin na Pipu, livada na kadru runa (`preview_args.scene = run`), okvir na Albumu (`shop_cosmetic_card.gd:47-72`); tap na Pipa pušta potpis animaciju pa pozu (`item_preview.gd:228-234`) | zatvoriti; novi skinovi (H3) samo moraju imati potpis |
| **I4** Kenney ikone | **praktično nestale** | 6 PNG-ova u `assets/ui/kenney/`; koriste ih samo dva dugmeta u `scenes/camp/camp_scene.tscn:72, 114`, skrivena kad je Camp u hubu (`camp_controller.gd:204-208`) | zatvoriti kao dizajn; čišćenje (S) uz Fazu 8 |
| **B13** generator levela | **zastarjelo** | 25 levela × 8 sezona = 200 levela + Endless po sezoni | zatvoriti (Q10); `scope-i-granice` „mjesec 2“ red obrisati |
| **C6** Dew Pair | **zastarjelo** | kosi se s ARENA-03 (ostatak se vraća u vreću); višak sad rješavaju Auto Merge (build 22) i Sell all | zatvoriti (Q10) |
| UX-01…04, MA-01, MA-01b, (DG-01) | **urađeno** (DG-01 radi G1) | [[ideje-kad-predloziti]] ih još vodi kao otvorene; MA-01b je upisan dvaput | doc očistiti (vidi [[plan-build-22]] § Dokumentacija) |

**Djelimično, ostatak ostaje u prijedlozima:** A2 (uvod postoji, ali bez „boje livade“), D9 (kartica dobije zlatno „Unlock“, nema tačke), F2 (uslovi pozelene, nema kvačice), H7 (taglinovi sezona postoje u podacima, ali `HomeFieldTitle` nije ni u jednoj sceni), I5 (motivi postoje kao recepti pozadine), E2 (sezonska staza postoji, nema izbora), B14 (stari enum EASY / NORMAL / HARD u `game_state.gd:96-98`, mrtav), B6 (samo pojedinačne prepreke i parovi).

---

## 3. Kasnije — male dorade (35 redova u [[plan-build-22]])

> Spisak kaže „34“, ali ima 35 redova (K10 je dodat kao odluka). Ovdje su svi.

### A. Prvo iskustvo

**A1 · Nacrtana ruka i kartice u tutorijalu** — **Urađeno** (§ 2).

**A2 · Uvod od jedne rečenice** — **B24 (#6)**
- Danas: vodič kaže „Welcome! / Run with Pip, collect seeds and grow a meadow of crystal flowers.“ (`guide_hub.gd:162`).
- Prijedlog: drugi red postaje „Help Pip bring color back to the meadow — run, collect seeds, grow crystal flowers.“ Isti oblačić, bez novog ekrana. Ista rečenica ide u Journal kao podnaslov prve strane.
- Vel. S · Vrijednost D · P2 OK · Rizik: nikakav · Ovisi o: H7 (isti glas teksta).

**A3 · „Bush bonus!“ savjet** — **Urađeno drugačije** (§ 2). Ako analitika v2 pokaže da igrači u prvih 5 runova ne pokupe nijedan grm, tada jednokratni savjet „Bushes hide coins and seeds — swipe through!“ kod sljedećeg grma (S, **Podaci**).

### B. Run

**B2 · Kombo grmova** — **B24 (#1)**, spec § 8.1.
- Grmovi pokupljeni zaredom (nijedan propušten između): 2. grm coini ×1,5, 3. i dalje ×2; sjeme se ne množi. Naljepnica „Bush ×2“.
- Vel. S · Vrijednost D, Z · P2 OK (vještina, bez reklame) · Rizik: malo više coina (grm je ~1 svakih 10 s, 60 % coini 3–5; savršen niz u levelu od 90 s ≈ +15 C) · Ovisi o: B1 (isti spawn grma).

**B5 · Bala sijena** — **Urađeno drugačije** (§ 2). Ako vlasnik želi treću prepreku po sezoni, to je novi crtež × 8 sezona (M, art) i provjera čitljivosti; preporuka: ne sada.

**B8 · Korpa vidljiva na Pipovim leđima** — **B25**
- Prijedlog: kad je korpa izabrana, Pip u runu (pogled odozgo) nosi malu pletenu korpu na leđima sa sličicom izabranog sjemena (24 px). Isti dodatak i na malom Pipu na traci. Bez korpe → ništa.
- Vel. S–M (dodatak za pogled `top` + pozicija po skinu, i Sir Pip s plaštom) · Vrijednost D, Z (veza Camp ↔ run, Pillar 3) · P2 OK · Rizik: gužva na malom Pipu, preklapanje s plaštom Sir Pipa · Ovisi o: art (CD), B11.

**B10 · Sjaj pri tijesnom izbjegavanju** — **B24 (#7)**, spec § 8.7.
- Prepreka u stazi koju je Pip upravo napustio dođe do njegove visine ≤ 0,30 s poslije početka promjene → iskrice, „Close!“, briga na licu malog Pipa (H6). Najviše jednom u 2 s, bez nagrade.
- Vel. S · Vrijednost D · P2 OK · Rizik: nagrađivanje rizika — zato bez nagrade · Ovisi o: B9 (isti sloj poruka, small-polish).

**B11 · Puls niza korpe** — **B24 (#7)**, spec § 8.7.
- Sjeme iz korpe 3× zaredom → čip sjemena pulsira, „Basket ×3!“. Pokazuje da korpa (+20 %) radi, što je danas teško vidjeti.
- Vel. S · Vrijednost D · P2 OK · Rizik: nikakav · Ovisi o: B9.

**B12 · Dvostruki „+2“ za blizance** — **Urađeno** (§ 2).

**B14 · Izbor težine za Endless** — **B25**
- Prijedlog: kad je rekord sezone ≥ 4:00, Endless dugme nudi „Start: Calm / Brisk“. Brisk kreće od stepenice 2:00 (preskače laganih 2 min), plijen isti, rekord se vodi zajedno (sat počinje od 2:00). Stari enum `EASY / NORMAL / HARD` obrisati.
- Vel. S–M · Vrijednost Z (vješti igrači ne gube 2 min na lagani dio) · P2 OK · Rizik: zbunjujući rekord; Endless polje broji runove ≥ 120 s (`game_state.gd:2016-2018`) — Brisk run mora brojati od stvarnog trajanja · Ovisi o: **B15** (small-polish).

### C. Merge Arena

**C1 · Dugi pritisak istakne iste** — **Urađeno drugačije** (§ 2).

**C2 · Muncher nosi sjemenku 0,3 s** — **B24 (#9)**, spec § 8.9.
- Danas Nibbs jede 0,5 s (`ARENA_PEST_EAT_DURATION`); igrač može uhvatiti sjemenku za to vrijeme, ali ona **ipak nestane** (`_pest_eat_chip` ne provjerava prst, `merge_arena_controller.gd:427`). To je greška pravednosti.
- Prijedlog: sjemenka uhvaćena tokom jela je spašena; Nibbs se naduri (`huff`) i 0,6 s ne bira novu metu. Nošenje 0,3 s nije potrebno: 0,5 s jela je već prozor za spas.
- Vel. S · Vrijednost D (pravednost) · P2 OK · Rizik: Nibbs postaje lakši za brze igrače — prihvatljivo · Ovisi o: Auto Merge pravila (sjemenka u letu se ne jede, build 22).

**C4 · Vibracija kad sjemenka dođe do para** — **B24 (#9)**, spec § 8.9.
- Kad vučena sjemenka uđe u magnetni krug partnera (182 px), jedna kratka vibracija 12 ms (jednom po partneru). Danas Arena vibrira samo na T3 spoj (40 ms).
- Vel. S · Vrijednost D · P2 OK · Rizik: previše vibracije u gužvi — zato jednom po partneru i najviše 4 u sekundi · Ovisi o: postavka Vibration.

**C7 · Iste sjemenke se „pogledaju“** — **Kasnije**
- Prijedlog: kad podigneš sjemenku, do 8 najbližih istih se nagne prema njoj ±6° (0,2 s), vrati se na puštanje.
- Vel. S · Vrijednost D · P2 OK · Rizik: **FPS** (Arena do 200 sjemenki; tween po čvoru) — samo uz A/B mjerenje · Ovisi o: ništa. Pulsiranje iz C1 već pokazuje iste, pa je ovo slabija vrijednost.

**C8 · Objašnjenje na tap brojača zaliha** — **B24 (#9)**, spec § 8.9.
- Tap na pilulu „N / 200“ ili na vreću → oblačić: „Up to 200 seeds per round. 1,240 more wait in your bag.“ Ispod kapije: „The Arena opens at 50 seeds. You have 32.“
- Vel. S · Vrijednost D (jasnoća) · P2 OK · Rizik: nikakav · Ovisi o: `NeedCoinsBubble` (postoji).

**C9 · Sezonska boja na oznaci zaključavanja** — **Kasnije**
- Prijedlog: pilula „Round in progress“ (`meta_hub_controller.gd:630-655`) dobije rub u boji akcenta aktivne sezone umjesto `OUTLINE`.
- Vel. S · Vrijednost D (mala) · P2 OK · Rizik: kontrast na tamnim sezonama · Ovisi o: paleta sezone.

### D. Home i polje

**D4 · Izrastao cvijet daje +1 % za svoju vrstu** — **Zatvoriti** (Q10)
- Cvijeće na polju se bere i opet raste, pa bi bonus treperio; snaga iz kolekcije mijenja balans koji BAL-01 tek treba izmjeriti. Nagradu za puno polje daje D3 (trofej).
- Vel. M · Vrijednost Z (mala) · P2 OK · Rizik: balans · Ovisi o: BAL-01, D3.

**D5 · Red sljedećeg nivoa upgradea** — **Urađeno** (§ 2).

**D6 · Cvijet leti od cijene do trake nivoa** — **B25**
- Prijedlog: pri kupovini nivoa boosta 3–5 malih cvjetova (vrsta iz cijene) i coin odlete od dugmeta cijene do tačke nivoa (0,45 s), tačka „popne“. Danas: zvuk, vibracija, bljesak kartice.
- Vel. S · Vrijednost D · P2 OK · Rizik: FPS u sheetu (mali) · Ovisi o: `ScatterBurst`.

**D7 · Pip drži plijen iz zadnjeg runa** — **B25**
- Prijedlog: poslije runa Pip na polju drži najrjeđe sjeme koje je donio (rekvizit `prop`, ikona sjemena) 20 s ili do tapa; tap → oblačić „Best find: Barn Tulip ×3“.
- Vel. S–M · Vrijednost D (Pillar 3) · P2 OK · Rizik: sukob s tapom na Pipa (G4) · Ovisi o: G4, D2 (isti FSM).

**D8 · Puls diska pri prvoj berbi** — **Zamijenjeno** (§ 2).

**D9 · Tačka kad se može otključati sezona** — **B24 (#8)**, spec § 8.8.
- Danas se kartica prebaci na zlatno „Unlock“, ali tačke nema; Home tab tačka (P12) ne zna za sezonu.
- Prijedlog: novi razlog `season_ready` u `home_news.gd` → tačka na tabu Home i na kartici sezone; jednom poruka „Frost Orchard is ready to unlock!“.
- Vel. S · Vrijednost Z · P2 OK · Rizik: previše tačaka — gasi se čim igrač otvori karticu · Ovisi o: D3 (ista kartica).

**D10 · Pip hoda do ormara** — djelimično urađeno; ostatak **Zatvoriti** (§ 2).

### E. Progresija i sezone

**E3 · Sjemenka sedmice** — **B24 (#4)**, spec § 8.4.
- Svake sedmice (ponedjeljak, lokalno vrijeme) po sezoni jedna ★2 / ★3 vrsta pada 50 % češće; prvi T3 sjemenke sedmice u sedmici → „Weekly bloom!“ +150 C (jednom sedmično, § 11.6). Bez odbrojavanja.
- Vel. S–M · Vrijednost Z (sedmični razlog, live-ops bez tima) · P2 OK (nema tajmera ni kupovine; propuštena sedmica ništa ne oduzima) · Rizik: ★3 sedmica ubrza sezonu — simulacija · Ovisi o: G1, analitika v2.

### F. Ekonomija i UI nagrada

**F2 · Kvačica po ispunjenom uslovu sezone** — **B24 (#8)**, spec § 8.8.
- Danas: čipovi coina i ★3 pozelene na Home kartici; Camp ima trake napretka. Prijedlog: mint kvačica 28 px u ispunjenom čipu i na kraju pune trake u Campu; bedž „Kept“ u boji akcenta sezone.
- Vel. S · Vrijednost Z (jasnoća) · P2 OK · Rizik: nikakav · Ovisi o: D9.

**F3 · „Kept half“: izgubljeni čipovi izblijede** — **Urađeno** (§ 2).

### H. Kozmetika, likovi, priča

**H4 · „Probaj“ izgled u Shopu** — **Urađeno** (§ 2).
- Kartica u Looks već pokazuje stvar (skin na Pipu, livadu na kadru runa, okvir na Albumu), a tap na Pipa pušta potpis animaciju. Za H3 važi samo: svaki novi skin mora imati potpis i proći isti tap test (§ 8.2).
- Sitnica za provjeru uz H3: `ItemPreview._gui_input` reaguje na pritisak (emulirani miš), pa potpis može krenuti i kad igrač samo počne skrolati preko kartice. Bezopasno; ako smeta, prebaciti na puštanje kao ostala dugmad u skrol listi.

**H5 · Detalji cvijeta u Journalu** — **B24 (#6)**, spec § 8.6.
- Tap na cvijet (ne na kristal za claim) → sheet: velika slika T1 / T2 / T3, ime, rijetkost, sezona, „Grown: 12“, jedna rečenica o cvijetu (H7). Zaglavlje sezone ostaje gore dok se skrola (sticky).
- Vel. M · Vrijednost D, Z (kolekcija) · P2 OK · Rizik: tap konflikt s claimom i skrolom (`TouchScroller`, dugme na puštanje) · Ovisi o: H7, P6 claim (build 22).

**H6 · Zabrinuto Pipovo lice u HUD-u** — **B24 (#7)**, spec § 8.7.
- Animacija `hud_worried` već postoji (`behaviors.json` „low_time“), niko je ne pušta. Prijedlog: mali Pip na traci je pusti pri tijesnom izbjegavanju (B10) i 1 s poslije Revivea.
- Vel. S · Vrijednost D · P2 OK · Rizik: nikakav · Ovisi o: B10.

**H7 · Kratki tekstovi o svijetu** — **B24 (#6)**, spec § 8.6.
- Taglinovi 8 sezona postoje (`seasons.json`), ali se nigdje ne vide (`HomeFieldTitle` nije u sceni). Prijedlog: tagline na Home polju ispod imena sezone i u Journal zaglavlju; 48 rečenica o cvjetovima (jedna po vrsti) u detalju cvijeta (H5).
- Vel. S–M (pisanje) · Vrijednost D (slabost „nema priče“ iz analize tržišta; materijal za Featuring) · P2 OK · Rizik: ton — kratko, toplo, bez priče s likovima · Ovisi o: H5.

### I. Zvuk i vizuelni polish

**I2 · Ambijent jača kako se vrt puni** — **Kasnije** (poslije I1)
- Prijedlog: sloj ambijenta na Homeu (ptice, cvrčci po sezoni) od −18 dB (0 / 13 izraslo) do −8 dB (13 / 13), prelaz 2 s.
- Vel. S–M · Vrijednost D · P2 OK · Rizik: generisani zvuk zvuči jeftino · Ovisi o: **I1 pravi zvukovi** (februar).

**I4 · Kremaste ikone umjesto Kenney** — **Zastarjelo** (§ 2).

**I5 · Mali motiv po plaćenoj sezoni** — **B25**
- Prijedlog: plaćene teme (Moonlit, Coral, Starfall, Ember) dobiju mali motiv (mjesec, školjka, zvijezda padalica, žar — `fx_frames` već imaju `shell`, `meteor`, `ember`) u uglu kartice sezone, na Journal zaglavlju i na plijenu kad se igra ta sezona.
- Vel. S · Vrijednost D (plaćena tema od 10 000 C se osjeti posebnom) · P2 OK · Rizik: nikakav · Ovisi o: E1.

### K. Pristupačnost

**K10 · Rijetkost i za daltoniste** — **B24 (#10)**, spec § 8.10, brief `cd-brief-rijetkost-oblik.md`.
- Pozadine Common `#B8D4F0` i Rare `#DCC2FB` imaju kontrast 1,04 : 1 — u sivoj slici iste. Prijedlog: znak oblika (tačka / romb / kristal) u gornjem lijevom uglu okvira, bez zvjezdica.
- Vel. S–M (+ art) · Vrijednost D (pristupačnost, recenzije) · P2 OK · Rizik: gužva na malim pločicama · Ovisi o: odluka vlasnika (Q9).

**K11 · Mod za ljevake** — **Kasnije**
- Prijedlog: Settings → Gameplay „Left-handed“: dugme pauze i traka napretka zamijene strane u runu; vreća i Pip u Areni zamijene strane.
- Vel. S · Vrijednost D (mala) · P2 OK · Rizik: dva rasporeda za testove · Ovisi o: ništa.

---

## 4. Veće stvari / v2 (23)

**B3 · Vrijeme u runu** — **Kasnije**
- Prijedlog: po runu nasumično (ili po danu) sunce (+10 % coina), kiša (★2 / ★3 težina +15 %, kapi kao overlay), vjetar (postojeći naleti). Najava na početku levela uz ime levela.
- Vel. M · Vrijednost Z, D (raznolikost) · P2 OK · Rizik: balans, FPS (kiša) · Ovisi o: BAL-01, I1.

**B4 · Krtica kao prepreka** — **Kasnije**
- Prijedlog: humka se trese u stazi ≥ 1,0 s prije (na trenutnoj brzini), pa krtica iskoči i stoji 0,8 s kao prepreka. Rig postoji (Nibbs), nova poza „iz rupe“; Moonlit ima `burrow_mound`.
- Vel. M–L · Vrijednost D · P2 OK · Rizik: pravednost na velikoj brzini (najava mora biti po vremenu, ne po pikselima) · Ovisi o: B6.

**B6 · Formacije prepreka** — **Kasnije** (uz BAL-01)
- Prijedlog: autorski obrasci po pojasu težine (npr. „kapija“, „cik-cak“, „dvostruka kapija“) umjesto čistog slučaja; danas samo pojedinačne i parovi (`run_controller.gd:1244-1261`).
- Vel. M · Vrijednost Z (težina koja se čita, zid L15–20) · P2 OK · Rizik: balans · Ovisi o: **BAL-01** i analitika padova po levelu.

**B7 · Korpa s 3 vrste** — **Kasnije**
- Prijedlog: `LOADOUT_SLOT_COUNT` 1 → 2 → 3 otključano na prvoj, drugoj i trećoj pređenoj sezoni; svaka +15 % (umjesto +20 %).
- Vel. M · Vrijednost Z · P2 OK · Rizik: balans, UI korpe · Ovisi o: BAL-01, B8.

**B13 · Generator levela** — **Zatvoriti** (§ 2, Q10).

**B16 · Privremeni boostovi (štit, 2×)** — **Zatvoriti** (Q10)
- Auto Merge (build 22) je četvrta trajna staza; CD je savjetovao protiv pickupa snage u runu. Rewarded „kreni sa štitom“ bi duplirao Revive i gurao reklamu prije runa.
- Vel. M · Rizik: Pillar 2 (snaga kroz reklamu prije runa) · Ovisi o: J2 podaci.

**C6 · „Dew Pair“** — **Zatvoriti** (§ 2, Q10).

**E2 · Ukrasi staza** — **Kasnije** (kozmetika paket 3)
- Prijedlog: novi slot `trail` u `cosmetics.json`: ukrasi uz rub staze (cvjetni lukovi, lampioni, vjetrenjače) koji se rijetko pojave u runu; 1500–3000 C.
- Vel. M–L (art × sezone, novi slot) · Vrijednost Z (svrha coina), D · P2 OK · Rizik: FPS i čitljivost staze · Ovisi o: H3.

**E4 · Više zona u Campu** — **Kasnije** (v2)
- Vel. L · Vrijednost Z · P2 OK · Rizik: veliki redizajn Campa koji je tek sređen (build 21 / 22) · Ovisi o: vlasnikova vizija Campa.

**E5 · Sezonski eventi (bez popusta i odbrojavanja)** — **Kasnije** (v2)
- Prijedlog: „Bloom festival“ 2 sedmice: posebna varijanta sjemena u svim runovima, strana Journala sa 6 cvjetova eventa, nagrada samo kozmetika. Bez odbrojavanja u UI-ju; datumi u remote configu.
- Vel. L · Vrijednost Z, D (Play promotivni sadržaj traži evente) · P2 OK samo bez FOMO poruka · Rizik: posao održavanja za jednog developera · Ovisi o: remote config, E3 (isti mehanizam „sedmice“).

**G6 · Dnevni izazov run** — **Podaci**
- Prijedlog: jedan run dnevno s istim seedom za sve; prvi prolaz 100 C. Vjerovatno ga pokriva G1 Daily Goals.
- Vel. M · Vrijednost Z · P2 OK · Rizik: duplikat G1 · Ovisi o: G1 i njegovi podaci.

**G7 · Play Games dostignuća i ljestvica** — **Kasnije** (odluka)
- Prijedlog: samo dostignuća (~20: prvi T3, sve sezone, rekord Endlessa 5 min…), bez ljestvice (OUT v1). Treba plugin i postavke u Play Consoleu.
- Vel. L · Vrijednost Z, D (Play profil) · P2 OK · Rizik: plugin, prijava na Play Games · Ovisi o: odluka vlasnika.

**G8 · Cloud save i račun** — **Zatvoriti za v1** (Q10)
- Auto Backup (build 21) vraća save na novom telefonu s istim Google računom. Pravi cloud save traži server i politiku.
- Vel. L · Rizik: privatnost, server.

**G9 · Kartica otkrića za dijeljenje** — **B25**
- Prijedlog: prvi T3 nove vrste → dugme „Share“ napravi sliku 1080 × 1350 (Pip + cvijet + „I grew a Crystal Peony in Merge Meadow!“ + link na Play).
- Vel. M (Android share intent, plugin ili postojeći mehanizam) · Vrijednost rast (organski) · P2 OK · Rizik: plugin · Ovisi o: H5 (isti crtež cvijeta).

**H1 · Bramble, lisica** — **Kasnije** (v2)
- Prijedlog: treći ljubimac, otključan na Camp Lv 4; vlastiti rig.
- Vel. L (art) · Vrijednost Z, D · P2 OK (kozmetika) · Rizik: art budžet · Ovisi o: CD.

**H3 · Veći katalog kozmetike** — **B24 (#2)**, spec § 8.2, brief `cd-brief-kozmetika-2.md`.
- 10 novih stvari za ukupno 22 300 C; sistem je spreman (jedan zapis u JSON-u po stvari).
- Vel. M (+ art) · Vrijednost Z (svrha coina poslije ~dana 41–50), D · P2 OK (samo coini, samo izgled) · Rizik: art budžet; skinovi moraju biti čitljivi u runu · Ovisi o: CD paket.

**I3 · Ukrasne strane za tablet** — **Kasnije**
- Od builda 21 je igra prijavljena kao „Game“, pa tableti poštuju orijentaciju; trake sa strane ostaju. Prijedlog: sezonska pozadina umjesto ravne boje.
- Vel. M · Vrijednost D (mala) · P2 OK · Ovisi o: podaci o tabletima.

**J1 · Kupovine pravim novcem** — **Blokirano** (BiH nije merchant zemlja). Kad se riješi: odluka o dvojnoj cijeni (teme za coine ostaju), Starter Pack bez tajmera.

**J3 · Interstitial pri izlasku iz Arene** — **Podaci**
- Samo uz A/B i remote config (J4); Arena je pauza, ali igrač tu provede vrijeme spajajući. Preporuka: ne prije J4 podataka.
- Vel. S · Vrijednost M · P2 ⚠ (granica nametljivosti) · Ovisi o: J4, remote config.

**J7 · Kozmetički battle pass** — **Zatvoriti dok nema IAP-a**
- Besplatna staza bez IAP-a je zapravo spisak dostignuća (G7). Vel. L · Ovisi o: J1.

**K6 · Prava lokalizacija igre** — **Kasnije** (odluka)
- Igra nema `tr()` sistem (~119 konstanti, ~277 tekstova u `data/*.json`). Prvo njemački listing (K5). Vel. L · Vrijednost rast · Ovisi o: K5 podaci.

**K7 · Manji paket** — **Kasnije** (tehnika)
- R8 za Java dio (dex 19 MB), template bez 3D modula. AAB 69,5 MB, instalacija ~46 MB (ispod cilja 80 MB). Vel. M · Vrijednost rast na jeftinim telefonima · Rizik: R8 može slomiti AdMob / plugin klase.

**K8 · iOS** — **Kasnije**
- Prvo zatvoriti „stub“ reklama i kupovina van Androida; $99. Vel. L.

---

## 5. Ideje iz `ideje-*.md` i `ideje-kad-predloziti`

### 5.1 Mapa na šifre

| Ideja | Izvor | Šifra / stanje |
|---|---|---|
| ★1–★3 zvjezdice | gameplay-ekonomija §1 | odbačeno (FIX-TEL-8); pristupačnost → **K10** |
| tipovi sjemena, Journal, novčići vs sjeme | §2–5 | urađeno (48 cvjetova, Journal, dvije valute) |
| shop skinovi, pozadine, lane props | §6 | **H3**, **E2** |
| grmovi između traka, grm nagrada / prepreka | §7–8 | urađeno (nagradni grm, sezonske prepreke) |
| boostovi u runu (magnet / štit / 2×) | §9 | **B16** (zatvoriti); trajne staze postoje |
| K1 gredice, K2 kućica, K3 staklenik, C1 zalijevanje, C2 staklenik slotovi, C6 sezonska gredica, L5 duplikat → staklenik, M1 instant posadi | Kamp, Kamp dopuna | zastarjelo (Merge Arena + Camp v3 + polje) |
| K4 zamjena viška | Kamp | urađeno (Trade, Sell all) |
| K5 pasivni rast | Kamp | urađeno kao berba na polju (FIX-TEL-7/9) |
| K6 loadout | Kamp | urađeno (korpa +20 %); proširenje **B7** |
| K7 meta livada | Kamp | urađeno (Home polje po sezoni) |
| K8 ljubimci u kampu | Kamp | Mochi postoji; **H1** |
| K9 mini-zadatak dana | Kamp | **G1** (druga sesija) |
| K10 radionica dekoracija | Kamp | **E2** |
| R1 combo grmova · R2 vrijeme · R3 zlatni grm · R5 koš na leđima | RUN | **B2** · **B3** · **B1** · **B8** |
| R4 Pip reakcije | RUN | urađeno (run pickupi, build 20) |
| R6 near-miss kao blaži fail u tutorijalu | RUN | zastarjelo (mirni početak Levela 1, build 21); osjećaj tijesnog izbjegavanja → **B10** |
| R7 magnet = prskalica | RUN | zatvoriti (staza se zove Magnet, igrači je znaju) |
| L1 siluete · L3 % kolekcije | LOOT | urađeno (Journal, „Meadow 3 / 13“) |
| L2 „Novo otkriće!“ + kartica za share | LOOT | **B9** (druga sesija) + **G9** |
| L4 setovi | LOOT | postali sezone; nagrada za cijeli set → **D3** (druga sesija) |
| C3 pusti cvijet u livadu | Kamp dopuna | urađeno (polje) |
| C4 pčelinjak | Kamp dopuna | zatvoriti (kao R7) |
| C5 Pip tap poklon | Kamp dopuna | **G4** (druga sesija) |
| M2 dupli loot · M3 remove ads · M4 starter pack · M5 kozmetika · M6 battle pass | MONETIZACIJA | urađeno · J1 · J1 (bez tajmera) · **H3** · **J7** |
| T1 niz 7 dana · T2 sjeme tjedna · T3 Pip čeka · T4 nedovršen merge | RETENTION | **G2** · **E3** · **G3** · urađeno (ostatak Arene, Auto Merge) |
| A1 SFX po rijetkosti · A2 ambijent · A3 zvuk grma · A4 zvuk spoja po tieru | AUDIO | urađeno (generisano) · **I2** · urađeno · urađeno; pravi zvuk → **I1** |
| S1–S4 store | STORE | **K3** / **K2** (druga sesija) |
| setovi s bonusom (+5 % coina) | Katalog | zastarjelo (sezone) |
| traka napretka umjesto tajmera | UI run progress | urađeno (kamenovi, build 22) |
| Pip želja, jedna rečenica svijeta | identitet-lore §1, §4 | **A2** + **H7** |
| prepreke: lokvica, uspavana životinjica | identitet-lore §3 | djelimično (sezonske prepreke); nova životinjica = **B4** pristup |
| faze livade | identitet-lore §5 | urađeno (polje) |
| prvih 5 minuta (callouti, loadout lekcija, 50 % objašnjenje) | prvo-iskustvo | urađeno kroz vodič s 15 lekcija i build 21 tutorijal; uvod → **A2** |
| UX-01…04, MA-01, MA-01b | ideje-kad-predloziti | urađeno; DG-01 → **G1** |

### 5.2 Iz februarske liste, a bitno za build 24

Februarska lista [[plan-build-22]] nije zadatak ovog dokumenta, ali se poklapa s vremenom builda 24:

| Šifra | Odnos prema buildu 24 |
|---|---|
| **B1 Zlatni grm** | ista ideja kao R3 iz ideja → **u top 10 (#1)** |
| **D2 16 sezonskih interakcija** | sve animacije (`cb_butterfly` … `ef_ember`) i rekviziti (`fx_frames`) postoje; nedostaje samo FSM → **u top 10 (#5)** |
| **J2 nova rewarded mjesta** | iz liste builda 22, niko ga ne radi → **u top 10 (#3)**, uslovno |
| J5 medijacija, J4 A/B interstitiala, J6 filter T | posao po podacima, ne dizajn; J2 se ravna po njima |
| G5 notifikacije | odvojeno; dobar par za E3 („Your seed of the week is Barn Tulip“) jednom sedmično, ako vlasnik odobri G5 |
| I1 pravi zvukovi | preduslov za I2 |
| BAL-01, remote config | preduslov za B6 / B7; remote config bi nosio limite J2 i datume E5 |

---

## 6. Male odluke iz playtestova (pitanja za vlasnika)

### Q1 · Coini iz grma: 3–5 ili 1–4?

- **Danas:** 60 % grmova daje 3–5 coina, 40 % daje 1–2 sjemena (`ui_run.gd:165-167, 266-275`); crtež podržava 1–5. Prvi grm na 6 s, zatim svakih 8–12 s, najviše jedan na ekranu.
- **Preporuka: ostaje 3–5.**
- **Zašto:**
  - Od builda 21 polje raste samo od pređenih levela (10a), pa je casual prihod coina već pao (sim: casual 26k → 2,5k s polja po putovanju).
  - Grm je glavni „vau“ trenutak runa (Pillar 1); 1–4 smanjuje prosjek s 4 na 2,5 coina (−37 %).
  - Kombo (B2) diže maksimum na 10, pa se razlika između 1–4 i 3–5 tu najviše osjeti.
- Ako vlasnik želi manje: 2–5 (prosjek 3,5), jedna konstanta + sim.

### Q2 · Camp: meki ili tvrdi pod? „Magnet needs…“ ili „Magnet Lv 3 needs…“?

- **Danas:** držanje Trade (10 / s) staje na rezervi (tvrdo, `camp_controller.gd:731-757`), dugme postane „Sell 1“, a pojedinačan tap i dalje proda uz rozu traku i katanac (meko). Tekst: „Frost Orchard & Magnet need 12 more of these“, na podu „Hold stopped · Magnet keeps 5“.
- **Preporuka: ostaje kombinacija** (držanje tvrdo, tap meko) **i tekst bez „Lv“.**
- **Zašto:**
  - Cvijeće je igračevo: tvrda zabrana bez objašnjenja liči na katanac koji igra nameće, a upozorenje je dovoljno (Pillar 2 duh).
  - Držanje je jedini način da se greškom proda puno; on je već zaustavljen.
  - „Frost Orchard & Magnet Lv 3 need 12 more of these“ ima ~50 znakova i ne staje u traku od 1032 px na 34 px; nivo se vidi na kartici boosta.
- Ako vlasnik želi nivo: samo kad je jedan korisnik („Magnet Lv 3 needs 2 more“), a za dva i više ostaje bez nivoa.

### Q3 · Hoda li Pip do cvijeta s Reduce motion?

- **Danas:** hoda. `_pip_visit` (`season_field.gd:395-409`) nema provjeru `UiMotion`, jer je tap radnja igrača. Po dolasku se njuškanje preskače (`:1514`), Pip ostaje tu, a samostalno lutanje je s Reduce motion isključeno (`:1329-1333`).
- **Preporuka: da, hoda, ali bez skakutanja.** Pomak ostaje (pokazuje koji je cvijet ubran), a tijelo klizi bez `hop` odskoka (Pip koristi `expr` varijantu, kao ostale animacije pod Reduce motion).
- **Zašto:** Reduce motion gasi **ukrase** (iskrice, titranje, lutanje), a ne odgovore na radnju igrača. Teleport bi bio zbunjujući (Pip nestane i pojavi se).

### Q4 · Kako tumačiti „sjemenka s polja jednom dnevno“?

- **Danas (FIX-TEL-9c):** svaka berba baca 60 %; mjesto koje je danas dalo sjeme ne daje do sutra (lokalni datum); dan se upiše samo ako sjeme stane u vreću. Uz 2 berbe dnevno to je ~0,84 sjemena po mjestu dnevno.
- **Alternativa:** samo prva berba dana baca → tačno 0,6 po mjestu.
- **Preporuka: ostaje današnje**, uz jasan tekst: u oblačiću berbe „Each flower can drop 1 seed a day.“
- **Zašto:** vlasnik je rekao „ne želim limite“ (9c); današnje pravilo je velikodušnije i lako se objasni jednom rečenicom; razlika je ~0,24 sjemena po mjestu dnevno, a sjeme s polja je < 6 % sjemena iz runova (8b sim).

---

## 7. Top 10 za build 24 — kako je biran

**Kriteriji** (redom): Pillar 2 bez kompromisa → vrijednost za zadržavanje / ocjenu / zaradu u februaru → cijena (S / M) → spremnost (podaci, art, kod već postoji) → ne dira posao paralelnih sesija.

| # | Stavka | Zašto ulazi | Spremnost |
|---|---|---|---|
| 1 | B1 + B2 grmovi | Pillar 1; najjači „vau“ za video i screenshot; kod grma postoji | generator grma postoji; art CD (`cd-brief-run-paket.md`) |
| 2 | H3 kozmetika | jedina dugoročna svrha coina koja ne krši Pillar 2 | katalog i skinovi su podaci; art CD |
| 3 | J2 rewarded | jedina stavka koja direktno diže zaradu | API reklama postoji; čeka podatke |
| 4 | E3 sjemenka sedmice | sedmični razlog za povratak, „live-ops“ bez tima | korpa ima isti mehanizam težine |
| 5 | D2 Pip živi | skoro besplatno, sve animacije postoje | samo FSM |
| 6 | H5 + H7 + A2 | slabost „nema priče“, kolekcija | taglinovi postoje; tekst pišemo mi |
| 7 | B10 + H6 + B11 | osjećaj runa, korpa postaje vidljiva | `hud_worried`, `sparkle`, `sweat` postoje |
| 8 | D9 + F2 | najveći korak progresije (nova sezona) danas nema signal | `home_news` mehanizam postoji |
| 9 | C2 + C4 + C8 | pravednost (greška!) i jasnoća | mali kod |
| 10 | K10 | pristupačnost, izmjeren problem | art CD; odluka vlasnika |

**Za dlaku van top 10:** D6 let cvijeta (B25), D7 Pip drži plijen (B25), B8 korpa na leđima (B25), G9 kartica za dijeljenje (B25), B14 težina Endlessa (čeka B15), I5 motivi plaćenih sezona (B25).

---

## 8. Mini-specovi (spremni za kodiranje)

> Za svaki: ekrani i stanja, tekstovi (EN), brojevi, save, testovi, art. Konstante idu u postojeće domene i `data/*.json`, ne u UI. Svaka nova animacija: Reduce motion varijanta i FPS A/B (≤ +0,3 ms medijan). Testovi: smoke s **pravim** `InputEventScreenTouch` gdje ima dodira, APPDATA kopija, i `text_clip_audit_smoke` za svaki novi tekst.

### 8.1 Zlatni grm i kombo grmova (B1 + B2)

**Ekrani i stanja** (run):
1. *Najava* — 1,0 s prije ulaska zlatnog grma u ekran: zlatna iskra na vrhu ekrana iznad šava.
2. *Zlatni grm na stazi* — kao obični grm, zlatni izgled + sjaj; cvijet nagrade viri.
3. *Skupljanje* — veći pop, zlatne iskrice, naljepnica „Golden bush!“, rasipanje (ScatterBurst) sjemena i coina u čipove.
4. *Propušten* — prođe bez ikakve poruke.
5. *Kombo* — naljepnica „Bush ×2“ / „Bush ×3“ (i dalje „×3“ za 4., 5. …) iznad Pipa 0,8 s. Naljepnica broji niz; coini su ×1,5 od drugog grma (§ 11.4), a sljedeći grm ima već pomnožen broj coina u crtežu.

**Pravila i brojevi:**

| Konstanta | Vrijednost | Gdje |
|---|---|---|
| `GOLDEN_BUSH_CHANCE` | **1,0** po runu levela (sigurno jedan, ako run doživi prozor); ne u prvom runu tutorijala. *Bilo 0,5; ispravljeno simulacijom, § 11.3* | `run_balance.gd` |
| `GOLDEN_BUSH_WINDOW` | **25–50 %** trajanja levela (bilo 40–70 %) | isto |
| `GOLDEN_BUSH_ENDLESS_SEC` | **prvi na 45 s, pa svakih 60 s** (bilo jedan na 120 s) | isto |
| nagrada | 1 sjeme najrjeđe vrste sezone u spawn poolu (★3 ako je otključana, inače ★2) + 5 coina; korpa ne mijenja izbor; Twin i magnet ne važe; Loot Boost važi na kraju | `run_controller._spawn_bush` |
| `BUSH_COMBO_MULT` | **2. grm i svaki sljedeći ×1,5** (nagore); samo coini. *Bilo 3.+ ×2; ispravljeno, § 11.4* | `run_balance.gd` |
| prekid niza | grm prođe ispod Pipa nepokupljen; pad; kraj runa | `run_controller` |

- Zlatni grm zamjenjuje jedan obični grm (ne dodaje se uz njega), pa je na ekranu i dalje najviše jedan grm.
- Kombo se broji i preko Revivea (isti run), ali ne preko pada bez Revivea.

**Tekstovi (EN):** `Golden bush!` · `Bush ×2` · `Bush ×3` · plijen: red `1 golden bush` u sažetku (uz „N twins“).

**Save:** ništa novo (sve u runu). RunTelemetry: `golden_bush_seen`, `golden_bush_taken`, `bush_combo_max`.

**Analitika (uz analitiku v2):** u postojećem dnevnom `day` sažetku dodati `gb` (zlatnih uzeto) — bez novog događaja.

**Ekonomija (simulirano 2026-12-25, § 11):** kriterij je −8 % dana do otključavanja besplatne sezone (isti kao 8b / 9c).
- Zlatni grm po ovim brojkama: −1…−3 % (casual, average); polje prve sezone puno ~20 % ranije. Average igrač ga vidi u ~1 od 4 runa, a po starom prijedlogu (50 %, 40–70 %, 120 s) u ~1 od 13 runova.
- Kombo ×1,5: −2…−4 %.
- Zajedno sa sjemenkom sedmice: § 11.6.
- Ako stvarna analitika pokaže više od −8 %: prvo smanjiti „Weekly bloom“ coine (§ 8.4), pa Endless interval 60 → 90 s.
- `economy_balance_smoke` dobija provjeru da zlatni grm nikad ne daje ★3 kad ★3 nije otključan.

**Testovi:**
- GUT `test_golden_bush`: svaki run levela ima tačno jedan zlatni grm u prozoru 25–50 % (ako run traje dovoljno), nagrada = najrjeđa otključana vrsta, ★2 kad ★3 nije otključan, ne u tutorijalu; Endless: prvi na 45 s, pa svakih 60 s.
- GUT `test_bush_combo`: niz 1 → 2 → 3 → 4, ×1,5 nagore od drugog grma (3 → 5, 4 → 6, 5 → 8), bez ×2; naljepnica i dalje `Bush ×3` za 3. i dalje; sjeme se ne množi, propušten grm prekida, Revive ne prekida.
- Smoke `run_golden_bush_smoke`: pravi run sa seedom koji daje zlatni grm; swipe preko šava (pravi touch) → čipovi porastu tačno za nagradu; naljepnica vidljiva; Reduce motion bez iskrica.
- `run_bush_v2_smoke` i `run_pickups_smoke` ostaju zeleni; FPS bench `run_bush_fx` (A/B).

**Art:** zlatni grm za 8 sezona, najava, naljepnice → `cd-brief-run-paket.md`. Bez CD paketa: zlatna paleta u `scripts/art/run_bush_gen.py` + statičan sjaj.

### 8.2 Kozmetika paket 2 (H3)

**Ekrani i stanja:**
1. *Shop · Looks* — 10 novih kartica u postojećim sekcijama (Pip, Meadow, Album), oznaka **NEW** dok igrač ne vidi karticu (`new_since`), tačka na tabu Looks (postojeća `NotifyDot`).
2. *Kartica* — kao danas: pregled stvari na Pipu, cijena (`UiCoinPrice`), dva tapa, oblačić „Need N more coins“.
3. *Tap na Pipa u pregledu* — kao danas (H4 je urađen): novi skin odigra svoj potpis (≤ 1,5 s) pa pozu; livada se već vidi na kadru runa, okvir na Albumu. Ne kupuje i ne oprema.
4. *Ormar* — nove stvari u postojećim slotovima; nekupljene ostaju pod velom i vode u Shop (build 21).
5. *Reduce motion* — kao danas: potpis na tap ostaje (odgovor na radnju igrača, isto pravilo kao Q3); potpis ne smije imati čestice koje lete preko kartice.

**Stvari, imena i cijene:** `cd-brief-kozmetika-2.md` § 3.1 (Frost Pip 2500, Lantern Pip 2500, Acorn Pip 2500, Honey Pip 3000, Gardener Pip 6000, Moonbeam Meadow 1500, Peach Haze 1200, Mint Morning 1200, Pressed Petals 1200, Night Sky 1500; zbir 22 300 C).

**Ekonomija (simulirano 2026-12-25, § 11.7):** cijene ostaju. Uz preporučeni paket build 24, igrač počne kupovati paket 2 poslije tema, Sir Pipa i Merge Hinta:
- prosječan igrač (25 min dnevno): oko dana 94, gotovo za ~22 dana;
- casual igrač (15 min dnevno): oko dana 193, gotovo za ~38 dana;
- vješt igrač (40 min dnevno): oko dana 31, gotovo za ~5 dana.

Zato je paket 3 (§ 12.2) sljedeća svrha coina.

**Tekstovi (EN):** imena iz tabele; opisi (≤ 40 znakova), npr. `A knitted scarf for frosty runs.`, `A firefly rides on Pip's ear.`, `Acorn tail, maple leaf hat.`, `A busy bee keeps Pip company.`, `Straw hat, apron and a watering can.`, `Cool moonlight over every lane.`, `Soft peach light on the run.`, `Fresh mint morning colors.`, `Pressed petals around your album.`, `A starry night around your album.`

**Save:** ništa novo (postojeći `cosmetics` owned / equipped).

**Napomena za kod:** `skins.json` danas ima `coin_cost` 250 / 200 za Blossom / Sky, a stvarna cijena je u `cosmetics.json` (2500 / 2000). Izvor cijene je `cosmetics.json`; u `skins.json` cijenu ukloniti ili uskladiti, da novi skinovi ne naslijede zabunu.

**Testovi:**
- GUT `test_cosmetics_catalog`: svaki novi id ima slot, cijenu > 0, opis ≤ 40 znakova; svaki `pip_skin` ima zapis u `skins.json` sa 7 boja; nijedan skin nema isto krzno kao Classic (razlika svjetline ≥ 15 %).
- Smoke `shop_looks_v2_smoke` (pravi touch): NEW i tačka na Looks, tap na pregled pokreće potpis (ne kupuje), kupovina dva tapa, `Need N more coins` bez coina.
- `wardrobe_smoke`, `premium_pip_smoke`, `svg_source_smoke` (novi SVG-ovi kroz `SvgSource`, `scripts/sync-svg-src.ps1`), `run_progress_stones_smoke` (svaki skin na traci), `screen-matrix` (6 omjera).
- FPS: run sa svakim skinom (A/B naspram Classic).

**Art:** `cd-brief-kozmetika-2.md` (5 skinova u 5 pogleda, dodaci, Gardener dijelovi, nijanse, okviri).

### 8.3 Dva nova rewarded mjesta (J2) — uslovno

**Uslov za start:** analitika v2 / `ad_fail` pokazuje da ≥ 70 % zahtjeva za rewarded dobije reklamu (inače prvo medijacija J5).

**Ekrani i stanja:**
1. *Shop · Looks, vrh liste* — tanak red „Free coins“: ikona videa, `Watch a short video`, desno `+40` s ikonom coina i `2 / 3 today`.
   - *Spremno* — dugme aktivno.
   - *Učitava* — „No ad now · Retry“ kao na plijenu (build 21 10d).
   - *Iskorišteno* — `Come back tomorrow` (siv red, bez odbrojavanja).
   - Bez tačke obavijesti (ne guramo reklamu).
2. *Level Path · popup sanduka* — ispod glavnog **Claim** sekundarno dugme `×2 coins ▶`. Claim ostaje besplatan i glavni. Poslije reklame coini se udvoje (cvijeće ne), pa ide postojeći let u header.

**Brojevi:**

| Konstanta | Vrijednost |
|---|---|
| `FREE_COINS_AMOUNT` | 40 C po reklami |
| `FREE_COINS_DAILY` | 3 dnevno (lokalni dan) |
| sanduk ×2 | samo coini sanduka (200 / 400 / 600 / 1000 / 2000), jednom po sanduku, samo u trenutku claima |
| interstitial | bez izmjene (1 na 3 Retry-ja, ≥ 3 min) |

- Procjena: 120 C dnevno = ~11 % prosječnog dnevnog prihoda (~1100 C na 25 min) i ~23 % casual (~525 C). **Sim kriterij:** besplatne sezone najviše −10 % dana za casual igrača koji gleda sve; inače 2 × 40.
- Nova mjesta u `MonetizationConfig` (`PLACEMENT_FREE_COINS`, `PLACEMENT_CHEST_DOUBLE`) i u listi dozvoljenih u `ad_manager.gd:348` (danas samo `double_loot` i `revive`).

**Tekstovi (EN):** `Free coins` · `Watch a short video` · `+40` · `2 / 3 today` · `Come back tomorrow` · `×2 coins` · `No ad now · Retry`.

**Save:** `free_coins` {day, count}; sanduk: `level_path_doubled` po sezoni i levelu (opciono, stari save bez njega).

**Analitika (v2):** `ad_reward` {p: free_coins | chest_double, d}; prihod po mjestu iz AdMob paid eventa.

**Pillar 2:** opciono, na prirodnoj pauzi (Shop, claim), s dnevnim limitom, bez odbrojavanja i bez tačke koja gura reklamu; bez reklame igra daje isto što danas.

**Testovi:**
- GUT `test_ad_placements`: nova mjesta prolaze listu dozvoljenih; limit 3 dnevno i reset sljedećeg dana; ×2 sanduka jednom; nagrada samo na `rewarded_completed` (ne na `not_earned`).
- Smoke `shop_free_coins_smoke` (pravi touch, lažni backend): 3 gledanja → +120, četvrto `Come back tomorrow`; „No ad now“ stanje.
- Smoke `level_path_chest_double_smoke`: Claim bez reklame = kao danas; ×2 → coini ×2, cvijeće ×1; reklama prekinuta → Claim i dalje radi.
- `ads-emulator-check.ps1` za nova mjesta (ADS OK).

**Art:** red i dugme iz postojećih komponenti; izgled u `cd-brief-ui-paket.md` § 3.1.

### 8.4 Sjemenka sedmice (E3)

**Pravila:**
- Sedmica = ISO sedmica po lokalnom vremenu (`GameState.today_key()` → ključ `2027-W06`).
- Po sezoni: kandidati = otključane vrste sezone (spawn pool) rijetkosti ★2 i ★3; indeks = `(iso_year * 53 + iso_week + season_order) % broj_kandidata` (godina u formuli, da prelaz 53 → 1 ne ponovi istu vrstu). Nema kandidata → nema sjemenke sedmice za tu sezonu.
- U runovima te sezone: težina vrste **×1,5** (množi se s korpom ×1,2 → 1,8 kad je ista vrsta u korpi). Grm prati isto pravilo.
- **Weekly bloom:** prvi T3 sjemenke sedmice u Areni, u bilo kojoj sezoni → +150 C i naljepnica u Areni. **Jednom sedmično ukupno**, ne po sezoni. *Bilo: jednom po sezoni; ispravljeno simulacijom, § 11.6.*
- Bez odbrojavanja, bez „ends in“, bez reklame i kupovine. Propuštena sedmica ništa ne oduzima.

**Ekrani i stanja:**
1. *Home polje* — mala naljepnica uz dugme Basket: ikona sjemena + `This week`.
   - Tap → oblačić: `Seed of the week: Barn Tulip. It drops more often this week. Merge one to T3 for 150 coins.`
   - Poslije nagrade (u bilo kojoj sezoni): kvačica na naljepnici svih sezona, oblačić `Weekly bloom done! New seeds next week.` Vrsta i dalje pada češće do kraja sedmice.
2. *Run* — pickup te vrste ima mali zlatni odsjaj (statičan, iz atlasa); bez nove poruke (B9 već kaže „New seed!“).
3. *Arena* — pri T3 te vrste: naljepnica `Weekly bloom! +150` i let coina u header.
4. *Journal* — red te vrste ima bedž `This week`.
5. *Korpa* — pločica te vrste ima mali bedž `Week`.

**Brojevi:** `WEEKLY_SEED_MULT` 1,5 · `WEEKLY_BLOOM_COINS` 150, jednom sedmično ukupno.
- Simulirano (§ 11.5–11.6): sama stavka −3…−7 % dana do sezone; uz zlatni grm i kombo paket ide −10…−12 % (casual, average).
- Kriterij za paket je Q12. Manja težina ili manji bloom ne vraćaju paket na −8 % (§ 11.6); za to bi morala ispasti cijela stavka.

**Save:** `weekly_seed` {`week`: "2027-W06", `bloomed`: true/false} — stari save bez ključa = ništa pokupljeno.

**Analitika (v2):** `weekly_bloom` {s, d}.

**Ovisnosti:** G1 može koristiti „seed of the week“ kao zadatak; G5 (ako se odobri) jednom sedmično obavijest.

**Testovi:**
- GUT `test_weekly_seed`: isti ključ sedmice daje istu vrstu; nova sedmica drugu; samo otključane ★2 / ★3; težina ×1,5 i ×1,8 s korpom; bloom jednom sedmično ukupno (drugi T3 u drugoj sezoni iste sedmice ne daje coine); prelaz 31.12. → 1.1. (ISO sedmica 53 / 1).
- Smoke `weekly_seed_smoke` (pravi hub, pravi touch): naljepnica na Homeu, oblačić, T3 u Areni → +150 i kvačica, Journal bedž; promjena datuma (dev sat) → nova vrsta.
- `economy_balance_smoke`: ★3 tip i dalje rjeđi od ★2 tipa i kad je ★3 sjemenka sedmice? **Ne** — tu pravilo namjerno popušta jednu sedmicu; test to dozvoljava samo za vrstu sedmice.

**Art:** naljepnica i bedževi → `cd-brief-ui-paket.md` § 3.2.

### 8.5 Pip živi na polju (D2)

**Šta se uvezuje** (sve iz `data/pip/behaviors.json` → `field`):

| Blok | Danas | Build 24 |
|---|---|---|
| `idle.variants` (idle_look, ear_twitch, groom, periscope, yawn, binky, flop, thump; težine i cooldown) | ne koristi se | između lutanja, razmak 3–7 s |
| `flower.sniff` → `sneeze` (30 %) | njuškanje da, kihanje ne | kihanje poslije njuškanja |
| `flower.admire` na `flower_grown` (`walk_to`) | ne | kad cvijet izraste dok je polje otvoreno, Pip ode do njega i divi se |
| `season.by_season` (2 po sezoni, razmak 14–28 s, cooldown 35–50 s) | ne | sezonska interakcija s rekvizitom (leptir, pahulja, svitac, žir, mjesec, mjehurić, želja, žar…) |

**Pravila:**
- Samo kad je Pip aktivni ljubimac (Mochi je crtež, ne rig — ostaje kao danas).
- Nikad usred tap reakcije, hoda, spavanja, berbe ni vodiča. Tap na Pipa (i G4 poklon) prekida interakciju odmah.
- Sezona = otvorena sezona polja; Ember Fen tek kad E1 izađe.
- Reduce motion: samo `expr` varijante (lice), bez rekvizita koji lete.
- Zvuk: postojeći Pip zvukovi, tiho (−6 dB), najviše jedan po interakciji.

**Testovi:**
- GUT `test_pip_field_life`: izbor iz `by_season` po otvorenoj sezoni, cooldown poštovan, nikad dvaput ista zaredom, prekid na tap.
- Smoke `field_pip_life_smoke` (seed RNG, ubrzan sat): za svaku od 8 sezona odigra se bar jedna sezonska animacija s vidljivim rekvizitom; tokom hoda / tap reakcije / spavanja ne; Reduce motion → samo `expr`.
- `field_pip_tap_smoke`, `field_pip_walk_smoke`, `field_harvest_smoke` ostaju zeleni.
- FPS: polje 60 s s interakcijama naspram bez (A/B, ≤ +0,3 ms).

**Art:** nema (sve postoji: animacije u `animations.json`, rekviziti u `rig.json` `fx_frames`).

### 8.6 Journal detalji i tekstovi svijeta (H5 + H7 + A2)

**Ekrani i stanja:**
1. *Journal lista* — zaglavlje sezone ostaje zalijepljeno na vrhu dok se skrola kroz tu sezonu; ispod imena tagline sezone (34 px, kurziv nije potreban).
2. *Tap na sliku cvijeta* (ne na kristal koji čeka claim) → sheet „Flower details“:
   - velika slika T3 (ili najviši tier koji igrač ima), ispod tri mala T1 / T2 / T3 (neotkriveni = silueta);
   - ime, rijetkost (boja + K10 znak), sezona;
   - `Grown: 12` (koliko T3 je igrač ikad napravio), `Found in Frost Orchard runs`;
   - jedna rečenica o cvijetu (H7).
   - Close; swipe dolje zatvara.
3. *Kristal koji čeka claim* — tap i dalje radi claim (build 22), ne otvara detalje.
4. *Home polje* — tagline ispod imena sezone (`HomeFieldTitle` postoji, nije uvezan).
5. *Vodič* — drugi red uvoda: `Help Pip bring color back to the meadow — run, collect seeds, grow crystal flowers.`

**Tekstovi (EN):**
- 8 taglinova postoje (`seasons.json`).
- 48 rečenica o cvjetovima (≤ 70 znakova, jedan glas: toplo, malo duhovito, bez likova osim Pipa). Primjeri:
  - `Harvest Pumpkin — Pip naps in its shade on warm afternoons.`
  - `Crystal Peony — Rings like a tiny bell when the wind passes.`
  - `Midnight Lotus — Opens only when nobody is looking.`
- Pišu se u novom `data/journal/flower_notes.json` ({type_id: text}); vlasnik ih odobri prije koda.

**Save:** ništa (`Grown` iz postojećeg `star3_grown` / Journal stanja).

**Testovi:**
- Smoke `journal_detail_smoke` (pravi touch): tap na sliku otvori detalj; tap na kristal koji čeka claim → claim, ne detalj; skrol prstom preko slike ne otvori detalj (dugme na puštanje, `touch_scroll_smoke` obrazac); Back zatvara sheet, ne Journal.
- GUT `test_flower_notes`: svaka vrsta iz `seasons_kit` ima rečenicu ≤ 70 znakova.
- `journal_claim_smoke`, `collection_journal` testovi, `text_clip_audit_smoke` (detalj na 4 veličine).
- FPS: Journal skrol sa zalijepljenim zaglavljem (A/B).

**Art:** sheet iz postojećih popup komponenti; izgled u `cd-brief-ui-paket.md` § 3.4.

### 8.7 Tijesno izbjegavanje i niz korpe (B10 + H6 + B11)

**Pravila i brojevi:**

| Konstanta | Vrijednost |
|---|---|
| `NEAR_MISS_WINDOW` | 0,30 s od početka promjene staze do trenutka kad prepreka u napuštenoj stazi dođe do visine Pipa |
| `NEAR_MISS_COOLDOWN` | 2,0 s |
| `BASKET_STREAK` | 3 sjemena iz korpe zaredom (drugo sjeme prekida; coini i grmovi ne) |

**Ekrani i stanja:**
1. *Tijesno* — krug iskrica (`fx_frames.sparkle`) oko Pipa 0,4 s; naljepnica `Close!` 0,6 s; mali Pip na traci 0,8 s `hud_worried` + kap znoja (`fx_frames.sweat`). Zvuk: kratki „whoosh“ (postojeći `lane` s višim pitchom).
2. *Revive* — mali Pip na traci 1 s `hud_worried` poslije ustajanja.
3. *Niz korpe* — čip sjemena u headeru 1 → 1,12 → 1 (0,35 s), mint odsjaj, naljepnica `Basket ×3!` 0,8 s.
4. *Reduce motion* — samo naljepnice, bez iskrica i pulsa; Pip na traci samo lice.

**Bez nagrade** za oba (namjerno).

**Testovi:**
- GUT `test_near_miss`: prozor 0,30 s (0,29 da, 0,31 ne), cooldown 2 s, ne kad Pip udari prepreku, ne pri Reviveu.
- GUT `test_basket_streak`: 3 zaredom, prekid drugim sjemenom, coini i grm ne prekidaju, bez korpe nikad.
- Smoke `run_near_miss_smoke` (pravi touch swipe uz deterministički spawn): „Close!“ vidljiv, `hud_worried` na traci.
- `run_progress_stones_smoke`, `run_hud_v2_smoke` zeleni; FPS bench (A/B).

**Art:** naljepnice i iskrice → `cd-brief-run-paket.md` § 3.3–3.4.

### 8.8 Sezona spremna (D9 + F2)

**Pravilo:** sljedeća besplatna sezona je „spremna“ kad igrač ima coine ≥ cijene i ★3 ≥ uslova (2500 / 40, 4500 / 45, 6500 / 50).

**Ekrani i stanja:**
1. *Home tab u donjem meniju* — tačka (`NotifyDot`), novi razlog `season_ready` u `home_news.gd` uz postojećih 6.
2. *Kartica sezone* (Home i Camp) — tačka; uslovi s mint kvačicom 28 px u ispunjenom čipu; nepotpun uslov ostaje kao danas.
3. *Jednom po sezoni* — poruka na Homeu (postojeći toast): `Frost Orchard is ready to unlock!`
4. *Otvaranje kartice* gasi tačku do sljedeće promjene stanja.
5. *Camp* — puna traka uslova dobije kvačicu na kraju; bedž „Kept“ za ★3 sezone u boji akcenta te sezone.

**Save:** `season_ready_seen` {season_id: true}.

**Tekstovi (EN):** `{Season} is ready to unlock!`

**Testovi:**
- GUT `test_season_ready`: spremna tek kad su oba uslova ispunjena; tačka nestane poslije otvaranja; poruka jednom; plaćene teme ne ulaze (one nisu „sljedeća besplatna“).
- Smoke `season_ready_smoke` (pravi hub): tačka na tabu Home i kartici, kvačice, toast; `home_tab_news_smoke` i `notify_dots_smoke` prošireni.

**Art:** kvačica u postojećem stilu → `cd-brief-ui-paket.md` § 3.3.

### 8.9 Arena: spas od Nibbsa, vibracija, objašnjenje (C2 + C4 + C8)

**C2 spas:**
- Sjemenka koju igrač uhvati dok je Nibbs jede (0,5 s) **ne nestaje**: jelo se prekida, sjemenka se vrati u punu veličinu, Nibbs odigra `huff` i 0,6 s ne bira metu.
- Sjemenka u prstu se ni sada ne bira kao meta (`merge_arena_controller.gd:412-418`) — ostaje.
- Zvuk: postojeći `pip_pop` na spas.

**C4 vibracija:** 12 ms kad vučena sjemenka uđe u magnetni krug partnera (182 px); jednom po partneru; najviše 4 u sekundi; poštuje postavku Vibration.

**C8 objašnjenje:**
- Tap na pilulu kapije ili na vreću → `NeedCoinsBubble` 3 s:
  - iznad kapije: `Up to 200 seeds per round. {N} more wait in your bag.`
  - ispod kapije: `The Arena opens at 50 seeds. You have {N}.`
- Pilula danas ignoriše dodir (`merge_arena_controller.gd:1172-1177`) → prima tap, ali ne pokreće ništa drugo.

**Testovi:**
- GUT `test_pest_rescue`: uhvaćena tokom jela → ostaje u `_chips`, Nibbs bez mete 0,6 s; neuhvaćena → pojedena kao danas.
- Smoke `arena_pest_rescue_smoke` (pravi touch): Nibbs krene jesti, prst uhvati sjemenku → sjemenka živa, spoji se s parom.
- Smoke dopuna `arena_round_cap` / novi `arena_count_tip_smoke`: tap na pilulu → tekst; Auto Merge testovi ostaju zeleni (`arena_auto_merge_*`).
- Vibracija: GUT preko lažnog `UiSettings.vibrate` (broj poziva).

**Art:** nema.

### 8.10 Rijetkost i oblikom (K10)

**Pravila:**
- Znak u gornjem lijevom uglu okvira rijetkosti, uvučen 10 px: Common tačka, Rare romb, Epic kristal (šesterougao s fasetom). Bez zvjezdica i brojeva.
- Veličina 30 px (čipovi, redovi), 24 px (male pločice), 40 px (popupi nagrade).
- Ispuna `RARITY_DEEP_*`, obrub 3 px `#FFF8F0`.
- Jedna funkcija `UiPalette.draw_rarity_mark(ci, center, rarity, size)`; nema tekstura.
- Mjesta: Camp, Journal (i detalj H5), Shop portret, popupi, korpa, Level Path, Home kartica. **Ne:** Arena, run.
- Settings → Gameplay `Rarity shapes` (po defaultu uključeno, Q9); podnaslov `Shows a shape next to each rarity color.`

**Testovi:**
- GUT `test_rarity_mark`: tri različita poligona; isključen prekidač → ništa se ne crta.
- Smoke `rarity_marks_smoke`: na svakom mjestu iz liste postoji znak (i nestane kad je prekidač isključen); `rarity_colors_camp_smoke` / `rarity_colors_home_smoke` zeleni.
- Slika svih mjesta kroz sivi filter (capture skripta) za vlasnika.

**Art:** `cd-brief-rijetkost-oblik.md`.

---

## 9. Redoslijed builda 24 i scope

| Korak | Šta | Zašto ovim redom |
|---|---|---|
| P0 | plan builda 24 + red u `scope-i-granice` + CD briefovi poslani (push briefova na master) | CD treba vremena |
| P1 | #5 Pip živi (D2) | bez arta, brzo, isti fajl kao G4 — poslije G4 merga |
| P2 | #9 Arena (C2 + C4 + C8) | greška pravednosti prva |
| P3 | #8 Sezona spremna (D9 + F2) | mali, bez arta (kvačica iz postojećeg stila) |
| P4 | #7 Tijesno + niz korpe | mali; čeka B9 (isti sloj poruka) |
| P5 | #4 Sjemenka sedmice | sim prije koda |
| P6 | #1 Zlatni grm + kombo | sim + CD paket |
| P7 | #6 Journal detalji + tekstovi | tekstovi prvo vlasniku |
| P8 | #2 Kozmetika 2 | kad stigne CD paket |
| P9 | #10 Rijetkost oblikom | kad stigne CD paket i odluka Q9 |
| P10 | #3 Rewarded | tek uz podatke analitike v2 |
| P11 | release-check, upload | — |

**Novi save ključevi (svi opcioni, `SAVE_VERSION` bez izmjene):** `weekly_seed`, `season_ready_seen`, `free_coins`, `level_path_doubled`; postavka `rarity_shapes` u `settings.cfg`.

**Prijedlog reda za `scope-i-granice`** (upisati tek kad vlasnik odobri): „Build 24 (na zahtjev, [[dizajn-sljedeci-talas]]): zlatni grm i kombo grmova, kozmetika paket 2 za coine, sjemenka sedmice bez odbrojavanja, Pip sezonske interakcije na polju, Journal detalji i tekstovi svijeta, tijesno izbjegavanje i niz korpe, sezona spremna (tačka i kvačice), Arena spas od Nibbsa / vibracija / objašnjenje, znak oblika za rijetkost; uslovno dva rewarded mjesta (Free coins 3 × 40 dnevno, ×2 coini sanduka Level Patha) — Pillar 2 OK.“

---

## 10. Claude Design briefovi

CD čita repo samo po tačnoj putanji, pa svaki brief ima § 6 s punim putanjama i § 8 s promptom za copy-paste. **Briefovi moraju biti na `master` grani (push) prije slanja CD-u.**

| Brief | Za stavke | Zip |
|---|---|---|
| `docs/06-production/build-23/cd-brief-run-paket.md` | #1 zlatni grm + kombo, #7 tijesno + niz korpe | `design_handoff_run_pack/` |
| `docs/06-production/build-23/cd-brief-kozmetika-2.md` | #2 kozmetika 2 | `design_handoff_cosmetics_2/` |
| `docs/06-production/build-23/cd-brief-ui-paket.md` | #3 rewarded red i dugme, #4 sjemenka sedmice, #6 detalj cvijeta, #8 kvačice | `design_handoff_ui_pack_24/` |
| `docs/06-production/build-23/cd-brief-rijetkost-oblik.md` | #10 znak rijetkosti | `design_handoff_rarity_marks/` |
| `docs/06-production/build-23/cd-brief-kozmetika-3.md` | stavka 12 (E2): kozmetika paket 3, ukrasi pored staze | `design_handoff_cosmetics_3/` |

#5 (Pip živi) i #9 (Arena) ne trebaju novi art.

Za svaki CD paket važi pravilo iz memorije projekta: poslije raspakivanja izmjeriti FPS svake animacije i napisati izvještaj na bosanskom.

---

## 11. Simulacija brojki (2026-12-25)

> Provjera brojki za § 8.1 (zlatni grm + kombo), § 8.2 (kozmetika paket 2) i § 8.4 (sjemenka sedmice). § 8.6, § 8.8 i § 8.9 kodiraju druge sesije i ovdje se ne mijenjaju.

### 11.1 Alat i model

- **`scripts/analytics/b24_economy_sim.py`** — Python port `game/scripts/dev/economy_sim.gd` (Godot nije pokretan: radilo je 7 Godot procesa). Čita prave podatke (`levels.json`, `seasons.json`, `seasons_kit.json`) i konstante iz koda; tabele pravi `scripts/analytics/b24_sim_report.py`.
- **Ažurirano na build 22** (stari `economy_sim.gd` je još na buildu 20):
  - 25 levela po sezoni, Endless od levela 15;
  - 4 staze nadogradnji (i Auto Merge), cijena nivoa u coinima **i cvijeću po slotu** (nivo 1 = prva ★2 vrsta, nivo 2 = druga ★2, nivoi 3–4 = ★3);
  - cvijeće iz sanduka Level Patha ide u vrstu slota;
  - cvijeće se prodaje samo iznad onoga što još treba (pod u Campu).
- **Kasna igra:** poslije 4 besplatne sezone, svih nadogradnji i starih izgleda (7500 C) igrač kupi 3 teme (po 10 000 C, svaka sa svojim putem i nadogradnjama), pa Sir Pipa (3000) i Merge Hint (1500), pa paket 2 (22 300 C, od najjeftinije stvari).
- **Igrač:** isti model kao u `economy_sim.gd` (casual / average / skilled; skuplja 55 / 70 / 85 % pickupa, rizik 1 / 0,5 / 0,25 % po prepreci). Dan = minuta igre (25 kao ranije; za kozmetiku i 15 / 40). Korpa drži ★3 vrstu.
- **Nije u modelu:** Revive, J2 rewarded, dnevni zadaci (G1), niz dana (G2). Svaka varijanta koristi iste seedove kao osnova, pa je razlika efekat promjene, a ne slučaja. Šum medijana uz 40 putovanja je otprilike ±2–3 %, uz 12 putovanja ±5 %.

### 11.2 Osnova: build 22 bez novih stavki

| | casual (25 min) | average (25 min) | skilled (25 min) |
|---|---|---|---|
| coini po danu, dani 1–14 | 568 | 861 | 1744 |
| coini po danu, dani 15–45 | 707 | 935 | 1898 |
| Frost / Lantern / Amber otključan (dan) | 21,8 / 42,1 / 61,0 | 16,2 / 30,6 / 44,6 | 7,1 / 15,0 / 22,1 |
| polje Country Bloom puno (dan) | 1,9 | 1,5 | 1,3 |
| 3 teme kupljene (dan) | 128 | 94 | 48 |

Medijani su iz 40 putovanja po profilu, a „3 teme“ iz 12 putovanja do kraja sadržaja.

Poređenje sa starom procjenom iz builda 20 (~525 / ~1100 / ~1500 C dnevno uz 25 min): casual se slaže, average je ~15 % niže, a skilled ~20 % više. Stari sim je imao 20 levela, 3 staze i cijene nadogradnji samo u ★3 cvijeću.
- Posljedica za § 8.3 (J2, nije mijenjan): 120 C dnevno iz reklama je ~14 % dnevnog prihoda prosječnog igrača (ne ~11 %) i ~21 % casual igrača.

**Veliki nalaz: zid levela 15–25.** U modelu casual igrač ne pređe sva 4 puta ni za 175 dana, a average ni za 130; prolaz po levelu je u § 12.1. Stari sim je brojao samo 20 levela, pa ovo nije bilo vidljivo. Model je pretpostavka; stvarne brojke daje analitika v2 (stavka 11).

### 11.3 Zlatni grm (§ 8.1, Q6)

| Varijanta | Promjena dana do Frost / Lantern / Amber | Polje CB puno | Viđeno / uzeto na 100 runova (casual · average · skilled) |
|---|---|---|---|
| Q6: 50 % po levelu, na 40–70 % levela; Endless jednom u 120 s | −1…+1 % (casual i average), −3…0 % (skilled) | −6…−7 % | 5 / 3 · 8 / 5 · 20 / 15 |
| **Novo: sigurno jednom po levelu, na 25–50 % levela; Endless prvi na 45 s, pa svakih 60 s** | 0…−1 % (casual), −2…−3 % (average), −7…+1 % (skilled, šum ±8 %) | −17…−22 % | 20 / 9 · 28 / 17 · 61 / 44 |

- Prijedlog iz Q6 je ekonomski nevidljiv, ali i **skoro nevidljiv igraču**: na težim levelima run najčešće padne prije 40 % levela, a Endless rijetko doživi 120 s. Prosječan igrač bi zlatni grm vidio jednom u ~13 runova.
- **Ispravljeno:** grm se javlja sigurno jednom po levelu, na 25–50 % levela, a u Endlessu prvi put na 45 s, pa svakih 60 s. Igrač ga vidi u ~1 od 4 runa (average). Napredak sezona se i dalje skoro ne mijenja (−1…−3 %), a polje prve sezone se napuni ~20 % ranije (bundeva ranije stigne). Nagrada ostaje **1 sjeme najrjeđe vrste + 5 coina**.

### 11.4 Kombo grmova (§ 8.1)

| Varijanta | casual | average | skilled | Coini iz grmova po runu (average) |
|---|---|---|---|---|
| ×1,5 drugi grm, ×2 treći i dalje | −2…−3 % | −4…−5 % | −3…−6 % | 4,7 → 6,4 |
| **×1,5 od drugog grma (bez ×2)** | −2 % | −4 % | +2…−4 % (šum) | 4,7 → 6,0 |

- Kombo ×1,5 diže coine iz grmova za ~20–35 %, a coine u prve dvije sedmice za ~3–7 %. Sam prolazi kriterij.
- Prosječan najduži niz je 1,0 grm (casual), 1,5 (average), 3,1 (skilled), pa ×2 od trećeg grma skoro samo vješti igrači vide.
- **Ispravljeno:** naljepnica `Bush ×2` / `Bush ×3` ostaje (broji niz), ali coini se množe **×1,5 od drugog grma**, bez ×2. Razlog: manje ubrzava cijeli paket (§ 11.6), a osjećaj niza ostaje.

### 11.5 Sjemenka sedmice (§ 8.4)

| Varijanta | casual | average | skilled |
|---|---|---|---|
| ×1,5 težina + 150 C po sezoni sedmično (spec) | −6…−7 % | −7…−8 % | 0…+8 % (šum) |
| samo ×1,5 težina, bez coina | −2…−4 % | −2…−3 % | +1…+8 % (šum) |

- Većinu ubrzanja daju **coini** „Weekly bloom“: igrač ima ~1,8–2,2 bloom sedmično (po jedan u svakoj otključanoj sezoni), dakle ~270–330 C sedmično.
- Težina ×1,5 sama skoro ne mijenja tempo: rotacija ide kroz ★2 i ★3, pa ★3 dobije više tek svake treće sedmice.

### 11.6 Sve zajedno i ispravljeni paket

Promjena dana do otključavanja Frost / Lantern / Amber, za 25 min dnevno. Brojke su prosjek razlike po istom seedu (40 putovanja po profilu); ± je 95 % interval: oko ±2 % za casual i average, oko ±7 % za skilled Frost.

| Paket build 24 | casual | average | skilled |
|---|---|---|---|
| Spec prije simulacije (grm 50 %, kombo ×2, sjemenka ×1,5 + 150 C po sezoni) | −11 % | −11…−12 % | +2…−5 % |
| Grm češće, kombo ×1,5, sjemenka ×1,5, **bez** coina za bloom | −6…−7 % | −9…−10 % | −4…−5 % |
| isto + 75 C po sezoni sedmično | −9 % | −11 % | −3…−4 % |
| isto + 100 C po sezoni sedmično | −8…−10 % | −11…−12 % | −2…−5 % |
| isto + 100 C jednom sedmično (ukupno) | −8…−10 % | −11 % | −2…−4 % |
| **isto + 150 C jednom sedmično (ukupno)** | **−10 %** | **−12 %** | **−2…−4 %** |
| isto kao podebljani red, ali sjemenka sedmice **bez** težine ×1,5 (samo zadatak za 150 C) | −6…−8 % | −9…−10 % | −3…−5 % |

**Zaključak:**
- Svaka stavka sama prolazi kriterij: zlatni grm −1…−3 %, kombo ×1,5 −2…−4 %, sjemenka sedmice −3…−7 %.
- Sve tri zajedno ubrzavaju casual i average igrača **10–12 %**, i bez coina za bloom 6–10 %. Kriterij −8 % je pisan za jednu stavku (8b / 9c), pa paket od tri stavke ide preko njega.
- U prve dvije sedmice to je ~+15 % coina dnevno za casual i average (average 861 → 987 C), a ~+6 % za skilled.
- Iznos za bloom malo mijenja ukupno: 75 C po sezoni, 100 C po sezoni i 150 C jednom sedmično daju skoro isto. Zato je izbor iznosa pitanje dizajna, a ne ekonomije.
- Ni bez težine ×1,5 ni bez coina za bloom paket ne ostaje ispod −8 % za average (−9…−10 %). Za −8 % ukupno morala bi ispasti cijela stavka, npr. kombo (−4 %, procjena zbirom).

**Preporuka:** paket kao u podebljanom redu, sa zlatnim grmom po § 11.3, kombom ×1,5 i sjemenkom sedmice ×1,5. „Weekly bloom“ daje **150 C jednom sedmično, ukupno** (prvi T3 bilo koje sjemenke sedmice), a ne po sezoni.
- Isti broj kao u prvom specu, jednostavnija poruka, i igrač ne mora svake sedmice obići sve sezone (manje obaveza, Pillar 2).
- Uz to novi kriterij za paket: **najviše −12 % za casual i average**, uz −8 % po stavci. Odluka je na vlasniku (Q12).
- Razlog: casual igrač u modelu ionako ne pređe sve levele (§ 11.2), pa kraj besplatnog sadržaja određuje težina levela, a ne coini. Brži coini u prve dvije sedmice pomažu zadržavanju igrača.

### 11.7 Kozmetika paket 2 (§ 8.2)

| | casual · 15 min | casual · 25 min | average · 25 min | skilled · 25 min | skilled · 40 min |
|---|---|---|---|---|---|
| paket 2 počinje (dan; prvo teme, pa Sir Pip i Merge Hint) | 213 | 145 | 106 | 55 | 34 |
| paket 2 završen (dan) | 256 | 173 | 131 | 64 | 40 |
| **trajanje paketa 2 (dana)** | **42** | **28** | **24** | **9** | **5,5** |
| trajanje uz preporučeni paket build 24 (§ 11.6): počinje → završen | 193 → 232 (**38**) | — | 94 → 116 (**22**) | — | 31 → 36 (**5**) |
| ako igrač kupuje paket 2 prije tema: počinje / završen (dan) | 106 / 148 | — | 51 / 75 | — | 18 / 23 |

- 22 300 C traje prosječnom igraču ~3–3,5 sedmice, casual igraču s 15 min dnevno 5,5–6 sedmica, a vješt igrač s 40 min ga kupi za ~5 dana.
- Cijene ostaju (Q8): paket ne smije biti jeftiniji, jer je jedina svrha coina poslije tema. Vješti igrači ga brzo potroše, pa je paket 3 (stavka 12, E2: ukrasi staze, 14 500 C) sljedeća svrha coina.
- Kupovina paketa 2 prije tema samo pomjeri teme za ~25 dana (average); ukupno trajanje sadržaja se ne mijenja.

### 11.8 Šta se promijenilo u specovima

| Gdje | Bilo | Sada | Zašto |
|---|---|---|---|
| § 8.1 zlatni grm | 50 % po levelu, na 40–70 % levela; Endless 1 na 120 s | **sigurno 1 po levelu, na 25–50 % levela; Endless prvi na 45 s, pa svakih 60 s** | po starom ga average vidi u ~1 od 13 runova; tempo sezona se i po novom mijenja samo −1…−3 % |
| § 8.1 kombo | ×1,5 pa ×2 | **×1,5 od drugog grma** (naljepnica i dalje broji niz) | manje ubrzava paket; ×2 su skoro samo vješti vidjeli |
| § 8.4 Weekly bloom | 150 C, jednom sedmično **po sezoni** | **150 C jednom sedmično, ukupno** (prvi T3 bilo koje sjemenke sedmice) | isti efekat kao 100 C po sezoni, a jednostavnije i bez obaveze da igrač svake sedmice obiđe sve sezone |
| kriterij | −8 % po stavci | −8 % po stavci, **−12 % za cijeli paket** (Q12) | tri stavke zajedno ubrzaju 10–12 % |
| § 8.2 paket 2 | 22 300 C | **bez izmjene** | traje 3,5 sedmice (average), 6 sedmica (casual 15 min) |

### 11.9 Build 23 i build 24 zajedno (dodano 2026-12-25)

Build 23 (druge sesije) dodaje tri dnevna poklona:
- dnevne zadatke (G1): 3 × 20 C + bonus 40 C i 3 sjemenke;
- niz dana (G2): 75 → 150 C, umjesto ravnog sanduka od 75 C;
- Pipov poklon (G4): 20 C + 1 sjeme.

Ovo je u simu varijanta `b23`: gornja granica, jer igrač svaki dan uzme sve. Sjeme 7. dana je u simu obično, a ne rijetko.

| 25 min dnevno | casual | average | skilled |
|---|---|---|---|
| coini po danu, dani 1–14: build 22 | 568 | 861 | 1744 |
| + build 23 | 748 (+32 %) | 1045 (+21 %) | 1873 (+7 %) |
| Amber otključan (dan): build 22 | 61,0 | 44,6 | 22,1 |
| + build 23 | 50,0 (−19 %) | 38,0 (−16 %) | 21,1 (−4 %) |
| + build 23, pola zadataka | 53,1 (−13 %) | 39,9 (−11 %) | 21,7 (−3 %) |
| + build 23 + paket build 24 (§ 11.6) | 45,0 (−27 %) | 34,6 (−23 %) | 19,9 (−9 %) |

Postoci su prosjek razlike po istom seedu (40 putovanja, ±1–2 % za casual i average). Frost i Lantern se pomjere isto kao Amber.

- Svaki build je provjerio samo svoj dio. Zajedno ubrzavaju igru više od bilo kog kriterija (−8 % po stavci, −12 % za paket build 24).
- **Preporuka:** build 23 ostaje kako je, jer su ti pokloni za zadržavanje i najviše pomažu najslabijem igraču. Statistika v2 broji coine po izvoru, pa paket build 24 (Q12) potvrditi tek s ~2 sedmice podataka.
- Ako je ubrzanje stvarno preveliko: paket build 24 bez coina za „Weekly bloom“ i s rjeđim zlatnim grmom.
- Za vlasnika ovo je odluka A4 u [[odluke-za-vlasnika]].

---

## 12. Stavke 11–20 — mini-specovi (rezerva, da red posla ne ostane prazan)

> Dodano 2026-12-25. Sljedećih 10 po vrijednosti, poslije top 10 iz § 0.1. Ništa od ovoga ne dira posao paralelnih sesija (G1–G4, E1, D3, K1, analitika v2, B9 / F4 / C3 / B15); gdje ovisi o njima, piše u „Ovisi o“. Isti format kao § 8.

| # | Šifra | Šta | Vel. | Vrijednost | Jedna rečenica |
|---|---|---|---|---|---|
| 11 | BAL-01 (dio) | **Zid levela 15–25: izmjeriti pa ublažiti** | S (+ podaci) | Z | Model kaže da casual igrač gotovo ne prelazi level 15+, a prosječan level 20+; analitika v2 to potvrdi ili obori, pa se uključi pripremljena blaža kriva. |
| 12 | E2 | **Kozmetika paket 3: ukrasi staze** | M + art | Z | Simulacija (§ 11.7) kaže da paket 2 prosječnom igraču traje ~3 sedmice, a vještom ~5 dana, pa treba sljedeća svrha coina. |
| 13 | G9 | **Kartica otkrića za dijeljenje** | M | rast | Prvi T3 nove vrste nudi „Share“ sa slikom cvijeta i Pipa i linkom na Play, bez nagrade. |
| 14 | B8 | **Korpa na Pipovim leđima** | S–M + art | Z, D | U runu i na traci Pip nosi malu korpu sa sličicom izabranog sjemena. |
| 15 | D7 | **Pip drži najbolji plijen** | S–M | D | Poslije runa Pip na polju 20 s drži najrjeđe sjeme koje je donio; tap kaže šta je. |
| 16 | I5 | **Motivi plaćenih tema** | S | D, M | Teme za 10 000 coina dobiju mali stalni motiv (mjesec, školjka, zvijezda padalica, žar) na kartici, u Journalu i na plijenu. |
| 17 | D6 | **Let cvijeta pri nadogradnji** | S | D | Pri kupovini nivoa cvjetići i coin odlete od cijene do tačke nivoa, koja „popne“. |
| 18 | B14 | **Endless: početak Calm / Brisk** | S–M | Z | Kad je rekord sezone ≥ 4:00, Endless može krenuti od težine 2:00, da vješti igrači ne troše 2 min na lagani dio. |
| 19 | K11 | **Mod za ljevake** | S | D | Settings prekidač zamijeni strane pauze, trake napretka i vreće u Areni. |
| 20 | C7 | **Iste sjemenke se „pogledaju“** | S | D | Kad podigneš sjemenku, do 8 najbližih istih se nagne prema njoj; samo ako FPS mjerenje prođe. |

### 12.1 Zid levela 15–25: izmjeriti pa ublažiti (BAL-01, dio)

**Nalaz iz simulacije** (`scripts/analytics/b24_economy_sim.py`, isti model igrača kao `economy_sim.gd`, 400 runova po levelu, bez Revivea):

| Level | casual | average | skilled |
|---|---|---|---|
| 1 | 78 % | 90 % | 95 % |
| 10 | 39 % | 52 % | 73 % |
| 15 | 10 % | 30 % | 55 % |
| 20 | 0 % | 4 % | 21 % |
| 25 | 0 % | 0 % | 4 % |

- Stari `economy_sim.gd` je brojao samo 20 levela, pa „kraj besplatnog sadržaja average 24,9 d“ (u [[ekonomija-brojevi]]) ne uključuje levele 21–25.
- Model je **pretpostavka** (rizik po prepreci raste s kvadratom brzine; nije kalibrisan stvarnim podacima). Revive (rewarded) nije u modelu, a jedan dodatni život diže prolaz otprilike ovako: 4 % → ~17 %, 10 % → ~33 %.
- Pravilo projekta: otključavanje sezone traži coine i ★3 cvijeće, **ne** pređen put, pa zid ne blokira sezone. Blokira sanduke 20 / 25 (1000 + 2000 coina i cvijeće) i Endless za casual igrača (otključava se na levelu 15).

**Korak 1 — mjerenje (čeka analitiku v2):**
- iz događaja runova: prolaz po levelu, broj pokušaja do prolaza, udio runova s Reviveom, za igrače u danima 1–14;
- prag za akciju: **medijan pokušaja L15 > 6** ili **udio igrača koji su stigli do L15, a nisu ga prešli za 7 dana > 50 %**.

**Korak 2 — pripremljena blaža kriva (uključuje se samo ako korak 1 pokaže zid):**
- `levels.json`: od levela 16 `obstacle_chance` i `pair_chance` rastu upola sporije (L25: 0,448 → 0,374, kao današnji L20; parovi 0,50 → 0,40); brzina i plijen isti.
- Uz to „Second wind“ (bez reklame, bez kupovine): poslije 3 pada zaredom na istom levelu, sljedeći pokušaj tog levela ima 10 % manje prepreka, poslije 6 padova 20 %, najviše 30 %; vraća se na 0 kad se level pređe. Igrač vidi pilulu `Second wind · fewer obstacles` na uvodu levela.
- Sim (isti model): ×0,8 prepreka diže L15 casual 10 → 18 %, average 30 → 42 %; na L20+ casual i average ostaju ispod 10 % — zato korak 2 ima i blažu krivu, ne samo „Second wind“.

**Pillar 2:** OK — pomoć je besplatna i automatska; Revive ostaje opciona reklama.

**Save:** `level_fail_streak` {season_id: {level, fails}}.

**Testovi:** GUT `test_second_wind` (3 / 6 / 9 padova → ×0,9 / ×0,8 / ×0,7, reset na prolaz, ne u Endlessu); `levels25_smoke` se mijenja (pravilo „korak 21–25 = korak 16–20“ postaje „21–25 blaže od 16–20“); `economy_balance_smoke` monotonost ostaje.

**Art:** nema (pilula iz postojećeg uvoda levela).

### 12.2 Kozmetika paket 3: ukrasi staze (E2)

> **Detaljan spec:** [[kozmetika-paket-3]] (2026-12-25). **CD brief:** `docs/06-production/build-23/cd-brief-kozmetika-3.md`. Ovdje je samo sažetak.

**Zašto sada:** simulacija s buildom 23 i preporučenim paketom build 24 (uz Ember Fen kao 4. temu):

| Profil | Paket 2 | Paket 3 |
|---|---|---|
| prosječan, 25 min dnevno | dan 94 → 112 | dan 113 → 125 (~12 dana) |
| casual, 15 min dnevno | dan 170 → 201 | dan 203 → 221 (~18 dana) |
| vješt, 40 min dnevno | dan 36 → 40 | ~3 dana |

**Sažetak pravila:**
- novi slot `trail`;
- ukras prolazi samo uz **desni** rub (lijevo je traka napretka), najviše jedan na ekranu, svakih ~7–11 s po pređenom putu;
- bez sudara i nagrade;
- jedan crtež za svih 8 sezona, najviše jedan pokretni dio, Reduce motion = mirno.

**Stvari:** Flower Arches 1500, Paper Lanterns 2000, Little Windmills 2000, Mushroom Rings 2500, Bunting Flags 2500, Crystal Posts 4000 — zbir **14 500 C**.

**Pillar 2:** OK (samo coini, samo izgled).

### 12.3 Kartica otkrića za dijeljenje (G9)

**Ekrani i stanja:**
1. *Prvi T3 nove vrste* — Journal red s natpisom `New crystal in Album!` (`ui_journal.gd:166-170`) dobije malo dugme `Share` dok natpis stoji.
2. *Detalj cvijeta* (H5) za uzgojen cvijet → `Share` u uglu.
3. Tap → igra nacrta sliku 1080 × 1350 (SubViewport, jednom): pozadina sezone, veliki T3 cvijet, Pip (nošeni skin) koji ga gleda, naslov `I grew a Crystal Peony!`, mali logo i `Merge Meadow on Google Play`; Android sheet za dijeljenje.

**Tehnika:** Godot nema ugrađen share na Androidu — treba mali Android plugin (`Intent.ACTION_SEND` + `FileProvider`) uz postojeće (`admob`, `play_app_update`). Slika u `user://share/`, briše se pri sljedećem dijeljenju. Tekst poruke: `I grew a Crystal Peony in Merge Meadow! https://play.google.com/store/apps/details?id=com.mergemeadow.game`.

**Pillar 2 i Play pravila:** bez nagrade za dijeljenje (nagrađeno dijeljenje se ne preporučuje).

**Analitika (v2):** `share` {type}.

**Testovi:** smoke `share_card_smoke` (slika 1080 × 1350 nastane, nije prazna, tekst stane); plugin se testira na emulatoru (APK); `release-check.ps1` provjera da je plugin u AAB-u.

**Art:** raspored kartice (CD, mali) ili kodom iz postojećih slojeva.

### 12.4 Korpa na Pipovim leđima (B8)

**Pravila:** kad je korpa izabrana, Pip u runu (pogled `top`) i mali Pip na traci napretka nose pletenu korpu (overlay `ov_basket`) sa sličicom izabranog sjemena 24 px. Bez korpe ništa. Sir Pip: korpa preko plašta. Ne u Areni ni na polju.

**Ekrani i stanja:** run (svi skinovi), traka napretka, Reduce motion isto (statično).

**Testovi:** smoke `run_basket_back_smoke` (overlay vidljiv sa korpom, nema ga bez nje; svaki skin uključujući Sir Pipa); `run_progress_stones_smoke`; FPS A/B (statičan sloj, očekivano ~0).

**Art:** jedan SVG dodatak u pogledima `top` i `front` (traka), u klasičnim bojama — može se dodati u `cd-brief-run-paket.md` kao opcija.

### 12.5 Pip drži najbolji plijen (D7)

**Pravila:** poslije runa (pređen ili pao) Pip na Home polju drži sjeme najrjeđe vrste iz plijena (pri istoj rijetkosti: najviše komada) 20 s ili do tapa. Tap → oblačić `Best find: Barn Tulip ×3`. Plijen bez sjemena → ništa.

**Ovisi o:** G4 (tap na Pipa — poklon ima prednost) i D2 (§ 8.5, isti FSM u `ui/season_field.gd`); radi se poslije njih.

**Tehnika:** držanje = sličica sjemena kao rekvizit u šapi; ako `rig.json` nema tačku šape, CD je dodaje (mala izmjena riga).

**Testovi:** GUT izbor „najboljeg“ (rijetkost, pa broj, pa ime); smoke `field_pip_holds_loot_smoke` (poslije runa rekvizit vidljiv, nestane poslije 20 s ili tapa, G4 poklon ima prednost).

**Art:** tačka šape u rigu (ako fali).

### 12.6 Motivi plaćenih tema (I5)

**Pravila:** svaka tema za coine dobije jedan mali statičan motiv: Moonlit Warren — polumjesec, Coral Tide — školjka (`fx_frames.shell`), Starfall Glade — zvijezda padalica (`fx_frames.meteor`), Ember Fen — žar (`fx_frames.ember`, kad E1 izađe). Mjesta: gornji desni ugao kartice sezone (Home i Camp), Journal zaglavlje sezone, naslov ekrana plijena kad je run bio u toj temi. Besplatne sezone bez motiva.

**Testovi:** smoke `premium_motif_smoke` (motiv na 3 mjesta za svaku kupljenu temu, nema ga na besplatnim); screen-matrix.

**Art:** polumjesec (jedan SVG, ostalo postoji u `rig.json` `fx_frames`).

### 12.7 Let cvijeta pri nadogradnji (D6)

**Pravila:** pri kupovini nivoa boosta 3–5 sličica cvijeta iz cijene (vrsta iz `UP_FLOWER_SLOT`) i jedan coin odlete od dugmeta cijene do tačke novog nivoa za 0,45 s (razmak 0,05 s), tačka „popne“ 1 → 1,2 → 1 (0,2 s). Postojeći zvuk i vibracija ostaju. Komponenta: `scripts/visual/scatter_burst.gd`.

**Reduce motion:** bez leta, tačka se samo promijeni.

**Testovi:** smoke dopuna `upgrade_card` (let pokrenut, kartica i dugme rade isto); FPS A/B u sheetu.

**Art:** nema.

### 12.8 Endless: početak Calm / Brisk (B14)

**Pravila:**
- Kad je rekord Endlessa sezone ≥ 4:00, dugme Endless dobije izbor `Start: Calm · Brisk` (pamti zadnji izbor po sezoni).
- Brisk kreće od težine 2:00 i sat pokazuje 2:00; plijen po pickupu isti; rekord se vodi zajedno.
- Polje i dnevni zadaci broje stvarno odigrano vrijeme (Brisk run od 2:00 do 3:30 = 90 s, ne vrijedi za polje).
- Stari enum `EASY / NORMAL / HARD` (`game_state.gd:96-98`) se briše.

**Ovisi o:** B15 Endless cilj (small-polish) — isti Endless ekran.

**Tekstovi (EN):** `Start: Calm` · `Start: Brisk` · podnaslov `Skip the easy first 2 minutes.`

**Testovi:** GUT `test_endless_brisk` (početni sat 120, config = `get_endless_config_at(120)`, polje broji stvarno vrijeme); smoke `endless_start_choice_smoke` (izbor se vidi tek uz rekord ≥ 240 s).

**Art:** nema.

### 12.9 Mod za ljevake (K11)

**Pravila:** Settings → Gameplay `Left-handed` (default off):
- run: pauza (danas desno u gornjem redu) ide lijevo, traka napretka (danas lijevi pojas, `run_progress_rail.gd`) ide desno;
- Arena: vreća i Pip zamijene strane.
Swipe i staze se ne mijenjaju.

**Testovi:** smoke `left_handed_smoke` (oba rasporeda na 6 omjera kroz screen-matrix; ništa se ne preklapa); `text_clip_audit_smoke`.

**Art:** nema.

### 12.10 Iste sjemenke se „pogledaju“ (C7)

**Pravila:** kad igrač podigne sjemenku, do 8 najbližih sjemenki iste vrste i tiera nagne se ±6° prema njoj za 0,2 s; na puštanje se vrate. Dodatak na postojeće pulsiranje istih (C1). Reduce motion: isključeno.

**Uslov:** FPS A/B s 200 sjemenki u Areni ≤ +0,3 ms medijan; inače se stavka zatvara.

**Testovi:** smoke dopuna `arena_v2` (nagib samo na 8 najbližih, vraćanje na puštanje); FPS bench.

**Art:** nema.

## Povezano

- [[plan-build-22]] · [[analiza-poslije-builda-21]] · [[plan-build-22a]] · [[scope-i-granice]] · [[design-pillars]] · [[ekonomija-brojevi]] · [[CHECKPOINT]]
- [[_index|← Produkcija]]
