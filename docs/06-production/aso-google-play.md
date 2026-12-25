---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, aso, store, launch, marketing, google-play]
povezano:
  - store-listing-en
  - produkcija-prijava
  - play-console-sutra
  - store-screenshots
  - procjena-igraca
  - design-pillars
  - trziste-analiza-2026-12
  - CHECKPOINT
ai_sažetak: "ASO plan za Google Play (istraženo 2026-12-10): kako Play rangira i preporučuje, prioritetna lista (prije izdanja / prva sedmica / 30 dana / kasnije), prijedlog novog EN naslova (preporuka „Merge Meadow: Cozy Flower Run") i opisa, ključne riječi iz Play autocompletea, In-App Review i ostale izmjene u igri; VAŽNO: na Playu već postoji 5 malih igara s imenom Merge Meadow ili sličnim, plus Bunny Bloom (zec, livada, staze)."
---

# ASO za Google Play — plan za Merge Meadow

> Roditelj: [[_index|06-production]] · trenutni listing: [[store-listing-en|store-listing-en]] · objava: [[produkcija-prijava|produkcija-prijava]] · Play forme: [[play-console-sutra|play-console-sutra]] · tržište i konkurencija: [[../01-vision/trziste-analiza-2026-12|trziste-analiza-2026-12]]
>
> Istraženo 2026-12-10 (Googleova dokumentacija + Play pretraga u US/EN). 2026-12-11: vlasnik tražio tekst → **paket B** upisan u `store-listing-en.md` i `play-listing-paste.txt` — **uživo na Playu od 2026-12-17** (P2, P3 riješeni u tekstu; P1 screenshot 05 i P4 oznake radi vlasnik u Play Consoleu). Ništa ovdje ne krši Pillar 2: bez plaćenih ili nagrađivanih ocjena, bez lažnih recenzija, bez „limited" ponuda.

## ⚠️ Prvo pročitaj — ime „Merge Meadow" nije jedinstveno

Play pretraga „merge meadow" (2026-12-10) već vraća **pet drugih igara** s tim ili skoro istim imenom. Sve su sitne, pa ih brzo prestižemo, ali pretraga po imenu nije samo naša:

| Naslov na Playu | Paket | Instalacije | Šta je |
|---|---|---|---|
| **Merge Meadow** | `com.tinyplay.mergemeadow` | 10+ | 2048 s brojevima (ažurirano 2026-12-10) |
| Merge Meadow: Garden Makeover | `com.sainilabs.wandermend` | 10+ | merge cvijeća, „cozy & offline" — **ista tema** |
| Mergelings: Merge Meadow | `com.realgamesrealfun.mergelings` | 50+ | merge stvorenja |
| Meadow Merge | `com.studioharicot.meadowmerge` | 50+ | drop & merge životinja |
| Merge Meadows | `com.msp.mergemeadows` | 1+ | — |

Uz to postoje igre koje se preklapaju temom ili tekstom (provjereno na US Playu 2026-12-10, dio je našla sesija za [[../01-vision/trziste-analiza-2026-12|analizu tržišta]]):

| Naslov | Paket | Instalacije | Preklapanje |
|---|---|---|---|
| **Bunny Bloom: Bunny Run 3D** | `com.svtech.bunnybloom` | 100+ (izašla 2026-10-30) | zec koji „makes everything bloom", svijet „Sunny Meadow", swipe po stazama, 1000+ levela + Endless; **nema merge**. Kratki opis: „Cute 3D running game! … offline endless runner" |
| Bunny Bloom: Carrot Chase | `com.kartega.bunnybloom` | 10+ | zec trči kroz vrtove |
| Meadow Dash | `us.mustservices.meadowdash` | 1+ | zec trči kroz sunčanu livadu, preko balvana |
| Bunny Meadow Merge | `com.merge.cloverhop.bunnymerge` | 1+ | merge, zečja livada |
| Tile Bloom | `com.tilebloom.app` | 10+ | kratki opis „Merge seeds into flowers on a cosy garden plot." — skoro isti kao naš stari prijedlog |

Niko od njih ne spaja **trčanje po stazama + merge + cvjetni vrt** — to je naša praznina na tržištu, i naslov treba da je pokaže (§ 3.1).

**Preporuka:** zadrži ime (preimenovanje bi značilo novu ikonu u igri, grafiku i tekst, a konkurenti imaju 1–50 instalacija), ali **naslov na Playu proširi opisom** (§ 3), da se igra razlikuje u rezultatima i nosi ključne riječi. Ljudima uvijek daj **direktan link**, ne „potraži Merge Meadow". Žig nisam provjeravao. Odluka je tvoja.

---

## 1. Kako Play otkriva igre (kratko)

Igrači do igre dolaze na tri načina (Play Console ih tako i dijeli u izvještaju o akviziciji): **pretraga na Playu**, **„explore"** (početna strana, preporuke, „slične igre", top liste) i **vanjski linkovi**. Za novu igru bez reklame ostaju pretraga i preporuke.

**Šta Google zvanično kaže:**
- Rang zavisi od „kombinacije ocjena, recenzija, preuzimanja i drugih faktora". Težine se ne objavljuju. Savjet: redovno ažuriraj igru i odgovaraj na povratne informacije.
- **Android vitals** utiču na vidljivost. Iznad praga Play može smanjiti vidljivost i staviti upozorenje na listing. Pragovi (prosjek 28 dana): pad koji igrač primijeti **1,09 %**, ANR **0,47 %**; po modelu telefona **8 %** (tada Play skreće igrače s tim telefonom na druge igre).
- **Osnovna vrijednost:** Play Console pomoć (2026) navodi da DAU/MAU ispod **8 %** ili gubitak korisnika iznad **5 %** može donijeti upozorenje na listingu i isključiti igru s nekih površina Playa. Retencija je dakle i uslov vidljivosti, ne samo zarade.
- **Ocjena** koju igrač vidi računa se **iz novijih ocjena** (ne prosjek svih vremena) i **po zemlji** igrača (od 2021).
- **Kategorija i do 5 tagova** „mogu uticati na to gdje se igra prikazuje i s kojim igrama se upoređuje".
- Za preporuke koje koriste slike igre trebaju bar **3 portretna screenshota 1080×1920** (imamo 8). **Video** je za igre „toplo preporučen", a neka mjesta na Playu igru bez videa ne prikazuju.

**Šta tvrde ASO alati (nije zvanično, ali se slažu):**
- Za pretragu najviše vrijedi **naslov (30 znakova)**, zatim **kratki opis (80)**, pa **pun opis (4000)**. Play nema polje za ključne riječi: riječi se uzimaju iz teksta. Ime developera se isto indeksira.
- Nabijanje riječi šteti (Googleova pravila o metapodacima to zabranjuju). Riječ 2–4 puta prirodno u opisu je dovoljno.
- „Slične igre" i preporuke prate brzinu instalacija, konverziju listinga (posjeta → instalacija), retenciju i deinstalacije. Igra koju ljudi brzo obrišu tone, ma kakav bio tekst.
- **Konverzija** zavisi od ikone, prva 3 screenshota, videa i ocjene. Tekst dovede igrača do listinga, a slike odluče hoće li instalirati.

**Za nas to znači:** (1) naslov i kratki opis s riječima koje ljudi stvarno kucaju, (2) vitals ispod praga od prvog dana, (3) što bolja retencija i ocjena u prvih 30 dana, (4) video i tačni screenshotovi.

---

## 2. Prioritetna lista

Ko: **V** = vlasnik (Play Console, telefon), **A** = agent (kod, tekst, slike). Napor: **S** do 2 h, **M** pola dana do 2 dana, **L** više.

### Prije prvog izdanja (prije slanja builda 20 na pregled)

| # | Šta | Zašto | Ko | Napor |
|---|---|---|---|---|
| P1 | **Ukloni ili popravi screenshot 05** („140 levels", na slici „9 / 20"). Brzo rješenje: privremeno ga ne uploaduj (ostaje 7). Pravo rješenje: novi kadar puta s 25 levela i naslov „175 levels to bloom" | Opis kaže 175, slika 140. Google traži da slike odgovaraju igri, a igrač vidi kontradikciju | V (ukloni) · A (novi kadar, `store_capture.gd` + izvor `Store Assets v3.dc.html`) | S / M |
| P2 | **Novi naslov, kratki i pun opis** (§ 3, izaberi paket A/B/C) | Najjači signal za pretragu; trenutni naslov nosi samo brend koji dijelimo s još 5 igara | V odluči i zalijepi · A ažurira `store-listing-en` | S |
| P3 | **Izbaci zvjezdice (★1/★2/★3) iz opisa** — igra ih od FIX-TEL-8 ne prikazuje (raritet samo bojom) | Opis mora odgovarati igri | A (u prijedlogu § 3 je već izbačeno) | S |
| P4 | **Kategorija Casual + tagovi** (do 5): *Casual*, *Merge puzzle*, *Runner*, po želji *Arcade*. Ne stavljaj tagove koji ne odgovaraju (npr. Match 3, Farming) | Tagovi određuju gdje se igra prikazuje i s kim se poredi | V (Rast → Prisutnost u trgovini → Postavke trgovine → Upravljaj oznakama) | S |
| P5 | **Uključi upravljano objavljivanje** (Managed publishing) | **Prvo izdanje nema postepeno uvođenje**: „Start rollout" objavi igru svima u izabranim zemljama. Sa upravljanim objavljivanjem ti biraš trenutak (npr. kad si spreman odgovarati na recenzije) | V | S |
| P6 | **Pogledaj izvještaj prije objave** (Pre-launch report) za build 20 | Google ga sam pravi na pravim uređajima za svaki build u testnoj traci: padovi, ANR, problemi s ekranom. Najjeftiniji način da vitals budu ispod praga od prvog dana | V gleda · A popravlja | S |
| P7 | **Provjeri radi li igra bez interneta** (avionski mod: start, run, Arena, Home, poslije restarta) | Ako da, „offline" je jaka riječ za pretragu (vidi § 3.4). Ako ne radi, ne smijemo je pisati | V na telefonu | S |
| P8 | **Odluka o imenu** (vidi ⚠️ gore) | Naslov iz P2 zavisi od toga | V | S |

### Prva sedmica poslije objave

| # | Šta | Zašto | Ko | Napor |
|---|---|---|---|---|
| W1 | **Android vitals svaki dan** + uključi email upozorenja | Prag se računa na 28 dana, ali Play reaguje ranije na nagli skok na jednom telefonu. Bug u prvoj sedmici najviše košta | V gleda · A popravlja | S/dan |
| W2 | **Odgovori na svaku recenziju za 1–2 dana** (šabloni u § 2.1) | Igrač dobije email i može promijeniti ocjenu (nije obavezan). Ocjena se računa iz novijih ocjena, pa rani odgovori najviše pomažu | V | S/dan |
| W3 | **Javi testerima i poznanicima da je igra objavljena** — link s UTM oznakom (§ 2.2), molba za iskren komentar | Prve instalacije i iskrene ocjene. **Bez** nagrada, bez „daj 5 zvjezdica", **ne ocjenjuj sam** ni s naloga porodice (Google takve ocjene briše, a nalog rizikuje) | V | S |
| W4 | **Hotfix** ako vitals ili recenzije pokažu bug. Od drugog izdanja postoji postepeno uvođenje: 20 % → 50 % → 100 %, uz praćenje vitalsa | Bolje 1.0.1 za 3 dana nego 1.1 za 3 sedmice | A + V | M |
| W5 | **Prijava za Indie Games Corner** (Googleova forma) | Besplatno, jedini realni put do isticanja za solo developera. Uslov: tim 1–15, prosječna ocjena **≥ 3,8**; isticanje dolazi **1–2 mjeseca** poslije objave. Pošalji kad ocjena stigne do 3,8. *Ispravka 2026-12-24 (forma provjerena):* za nas je to ~17.1.–17.2.2027, pa poslati **do ~2027-01-15**; polja i tekst u [[06-production/build-23/featuring-store-paket\|featuring-store-paket]] § 2 | V | S |
| W6 | **Izvještaj „Pojmovi za pretraživanje"** (Akvizicija → Google Play pretraživanje) | Jedini pravi podatak o tome koje riječi donose posjete i instalacije. Na osnovu njega ide sljedeća izmjena teksta | V gleda · A predloži izmjene | S |

### Prvih 30 dana

| # | Šta | Zašto | Ko | Napor |
|---|---|---|---|---|
| D1 | **In-App Review** u 1.0.1 ili 1.0.2 (§ 4.1) — **treba odluka o scopeu** (nije na M8 IN listi) | Najveći izvor ocjena: igrač ocjenjuje bez izlaska iz igre. Ocjena ≥ 3,8 je i uslov za Indie Corner | A | M |
| D2 | **Dugme „Rate Merge Meadow" u Settings** (otvara Play stranicu; dozvoljeno i preporučeno umjesto API-ja na dugmetu) | Igrač koji hoće dati ocjenu ima gdje | A | S |
| D3 | **Video za listing** (YouTube, 15–30 s): igranje u prvih **5–10 s**, portret je OK, kraj s Arenom i polje u cvatu | „Toplo preporučeno" za igre; prvih 30 s se pušta samo, bez zvuka; bez videa igra ne ide na neka mjesta. Na YouTubeu: bez reklama (monetizacija isključena), javno ili nenavedeno (unlisted), ugrađivanje dozvoljeno, bez dobnog ograničenja | V (snimanje ekrana telefona, YouTube) · A (montaža, titlovi) | M |
| D4 | **Novi screenshotovi iz trenutnog builda** (bez zvjezdica, novi Home, polje s berbom, 25 levela) | Slike su iz oktobra; igra se od tada dosta promijenila | A + CD | M |
| D5 | **Prvi A/B test** (Store listing experiments), kad listing ima bar ~100 posjeta dnevno: redoslijed screenshotova (08 „No energy. No timers." na mjesto 2–3) **ili** kratki opis A protiv B | Besplatno. Google: jedan element po testu, bar **7 dana**, najviše 2 varijante po testu. Uz malo posjeta test ne pokaže ništa korisno | V | S |
| D6 | **Ažuriranje svake 2–3 sedmice**, iskrene bilješke o izdanju | Google savjetuje redovna ažuriranja; DG-01 ili novi dugoročni cilj treba do ~3. sedmice ([[verzije-nakon-launcha\|verzije-nakon-launcha]], [[procjena-igraca\|procjena-igraca]] § 7) | A | M–L |
| D7 | **Promotivni sadržaj (LiveOps)** samo za stvarnu veliku novost (npr. nova livada, Daily Goals): kartica „Major update" | Dostupno svim igrama, prikazuje se na listingu i u pretrazi. Google ga pregleda, pa pošalji par dana ranije. Za nas **samo „Major update"**: bez popusta i bez odbrojavanja (Pillar 2). Zahtjev za isticanje (featuring request) kartice traži pragove Premium growth tools (provjereno 2026-12-24: npr. ≥ 1,6 M MAU uz ≥ 1,6 M aktivnih instalacija ili ≥ $40 000 potrošnje mjesečno), pa za nas nije dostupan. Kartica se ipak vidi na našem listingu, a ako prođe smjernice kvaliteta, i drugdje na Playu. Kartica traje fiksno 28 dana. Tekst i rokovi: [[06-production/build-23/featuring-store-paket\|featuring-store-paket]] § 7 | V | S |

### Kasnije (poslije prvih 30 dana)

| # | Šta | Zašto | Ko | Napor |
|---|---|---|---|---|
| L1 | **Mašinski prevedeni listinzi** (besplatno u Play Consoleu: Rast → Prevodi) za 3–5 ne-engleskih zemalja s najviše posjeta; u svaki prevod rečenica „The game is in English." | Prevod listinga pomaže pretrazi u toj zemlji. **Scope:** `scope-i-granice` drži lokalizaciju OUT („ASO kasnije") — treba tvoja odluka i red u scopeu. Pazi: igrač koji ne razumije engleski brzo deinstalira, a to šteti | V | S |
| L2 | **Prilagođeni listinzi** (custom store listings): po ključnoj riječi (Play Console predloži riječi, Gemini napravi listing) ili po zemlji. Do 50 listinga | Npr. listing koji ističe cvijeće za „flower games", a trčanje za „bunny run". Ima smisla tek kad W6 pokaže riječi | V | S–M |
| L3 | **Veličina paketa** — pogledaj Play Console → Veličina aplikacije (stvarna veličina preuzimanja po uređaju) | Play sugerira „runner games offline **low mb**" i „10 mb"; velike igre ljudi rjeđe instaliraju i češće brišu. AAB je 73 MB (svi ABI-ji), pa je preuzimanje manje, ali zvuk i teksture vjerovatno mogu dalje | A | M |
| L4 | **Play Games Services: dostignuća** (≥ 10) | Vidljivost u Play Games aplikaciji. Level Up program (dostignuća do 07/2026, cloud save do 11/2026) za sada je otvoren samo za developere s ≥ $1M zarade, pa nas ne obavezuje. Leaderboard je OUT za v1 | A | L |
| L5 | **Prava lokalizacija igre** (npr. DE, PT-BR, ES, FR) | Tek kad L1 pokaže koje zemlje dolaze | A | L |
| L6 | **Pred-registracija** za buduće igre/velike sezone — **ne** za v1 | Pristup produkciji je već tu; odgađanje objave zbog pred-registracije se bez marketinga ne isplati | — | — |

### 2.1 Šabloni odgovora na recenzije (EN)

Kratko, ljudski, bez molbe za promjenu ocjene. Obećavaj samo ono što je planirano.

- **Bug:** „Thanks for telling us, and sorry about that! [Problem] is fixed in version 1.0.x — please update. If it still happens, write to mergemeadow.support@gmail.com and we'll look into it. 🌼"
- **Preteško / dosadno:** „Thanks for playing and for the honest note! Levels get tougher after 15 — [savjet, npr. upgrade the magnet in the Camp]. We're tuning difficulty based on feedback like yours."
- **Reklame:** „Thanks for the feedback. Most ads in Merge Meadow are optional (double loot or a second chance), and the short break ad never shows during a run. We keep an eye on how often it appears."
- **Pohvala:** „Thank you so much! Pip says hi 🐰 More to grow is on the way."

### 2.2 Linkovi s UTM oznakom (za W3)

Play Console broji izvore ako link ima `referrer`:

```
https://play.google.com/store/apps/details?id=com.mergemeadow.game&referrer=utm_source%3Dtesters%26utm_medium%3Dmessage
```

Za svaki kanal drugi `utm_source` (npr. `testers`, `reddit`, `tiktok`). Izvještaj: Akvizicija korisnika → izvori.

---

## 3. Prijedlog novog EN listinga (samo prijedlog)

### 3.1 Naslov (≤ 30) + kratki opis (≤ 80) — tri paketa

| Paket | Naslov | Znakova | Kratki opis | Znakova |
|---|---|---|---|---|
| **B (preporuka)** | `Merge Meadow: Cozy Flower Run` | 29 | `Run with Pip the bunny, merge seeds into crystal flowers. No energy, no timers.` | 79 |
| A | `Merge Meadow: Cozy Bunny Run` | 28 | `Merge seeds into crystal flowers and grow a cozy garden. No energy, no timers.` | 78 |
| C (oprezan) | `Merge Meadow: Run & Bloom` | 25 | `Cozy bunny runner: dash for seeds, merge crystal flowers, grow your garden.` | 75 |

Trenutno: `Merge Meadow` (12) · `Run for seeds, merge them into crystal flowers, and grow your cozy meadow.` (74).

**Zašto B** (preporuka promijenjena 2026-12-10, kad je stigao nalaz o Bunny Bloom i Tile Bloom):
- U naslovu su **merge · cozy · flower · run** (+ meadow): pretrage *cozy merge*, *cozy runner*, *flower games*, *flower merge game*, *cozy games*, *merge games* (sve su u Play prijedlozima, § 3.4).
- „Cozy Flower Run" nema niko na Playu. Naslov odmah kaže ono čega nema kod drugih: **trčanje + cvijeće + merge**. „Bunny Run" (paket A) već nosi „Bunny Bloom: Bunny Run 3D", tematski najbliža igra, pa bismo u rezultatima izgledali kao još jedan zečji runner.
- Kratki opis donosi **bunny · run · merge · flowers · no energy**. Zec je i na ikoni, pa se ne gubi. „merge games **no energy**" je stvarna Play pretraga, a „No energy, no timers" je istina o igri i naša razlika (Pillar 2).
- Kratki opis A je skoro isti kao kod Tile Bloom („Merge seeds into flowers on a cosy garden plot."), pa bi djelovao kopirano. U B ga razlikuje trčanje sa zecom.
- Naslov na Playu smije biti duži od imena ispod ikone: u igri ostaje „Merge Meadow".

**A** ima smisla samo ako izvještaj W6 pokaže da „bunny run" donosi puno više posjeta od „flower" — i tada s drugim kratkim opisom (ne onim koji liči na Tile Bloom). **C** je najbliži sadašnjem brendu, ali nosi najmanje riječi, a i „Bloom" je već u imenu Bunny Bloom.

**Pazi (ciljna publika 13+):** zec u naslovu ili kratkom opisu sam po sebi ne pravi „dječju igru", ali u naslov i kratki opis **ne stavljaj** „cute", „kids", „for girls", „baby", iako ih Play prijedlozi nude. To bi pojačalo utisak da listing cilja djecu (play-console-sutra § 3) i moglo bi povući Families pravila.

**Promjene:** naslov ne mijenjaj često. Promijeni ga jednom prije objave, pa tek kad W6 pokaže razlog; poslije svake promjene čekaj 2–4 sedmice prije zaključka. Za kratki opis i slike koristi A/B test (D5).

### 3.2 Pun opis — prijedlog

Izmjene u odnosu na sadašnji: prva rečenica nosi „cozy merge game", „bunny" i „garden" (vidi se bez klika na „više"); izbačene zvjezdice; dodati „relaxing", „endless runner", po potrebi „offline"; zadnja rečenica bez poziva „Download". Riječi se ponavljaju 1–3 puta, bez nabijanja.

```
Merge Meadow is a cozy merge game with a twist: short bunny runs bring you the seeds, and merging turns them into glowing crystal flowers for your garden.

🏃 RUN
Swipe across three lanes with Pip the bunny, grab coins and seeds, and dodge logs and hay bales. Each level is a short, relaxing run that fits a coffee break.

🌱 MERGE
Shake your seed bag into the Arena and drag two of a kind together. Seeds grow into flowers, and flowers into rare crystal blooms. Chain merges for combos, and keep an eye on the hungry Muncher.

🌸 BLOOM
Every crystal flower blooms in your home garden. Harvest your meadow, open chests along the level path and unlock the next season.

✨ LOTS TO EXPLORE
• 7 meadows, from Country Bloom to Starfall Glade, each its own little world
• 175 levels with rewards along the way
• An endless runner mode in every season: beat your best
• A Bloom Album to fill and new looks for Pip

💛 FAIR AND RELAXED
• No energy, no timers: play as long as you like
• No purchases: themes, looks and boosters are all earned with coins from playing
• Ads are optional (double loot or a second chance), plus an occasional short break ad that never interrupts a run
• Plays offline, no account needed

Run today, bloom tomorrow. 🌼
```

(1.234 znaka od 4.000 — ima mjesta za još jedan odlomak kad dođe nova livada ili Daily Goals.) Red **„Plays offline, no account needed"** ostaje samo ako P7 potvrdi da igra radi bez interneta; inače ga obriši. Provjeri još jednom prije lijepljenja: 7 livada i 175 levela (`store-listing-en` uvod), „never interrupts a run" (interstitial je samo poslije runa — play-console-sutra / launch-prep).

### 3.3 Grafika — šta promijeniti

| Element | Stanje | Prijedlog | Prioritet |
|---|---|---|---|
| **Screenshot 05** | „140 levels", u kadru „9 / 20" | Novi kadar puta (x / 25) + naslov „175 levels to bloom"; do tada ga ne uploaduj | **prije izdanja** |
| Screenshot 03 | podnaslov „Every ★3 flower blooms at home" | „Every crystal flower blooms at home" (zvjezdice su izbačene iz igre) | 30 dana (D4) |
| Svi screenshotovi | snimani u oktobru (stari Home, zvjezdice na pločicama) | Ponovo snimiti iz trenutnog builda (`store_capture.gd`), isti okviri i naslovi iz CD izvora | 30 dana (D4) |
| Redoslijed | 1 run · 2 merge · 3 polje · 4 livade · 5 leveli · 6 Endless · 7 plijen · 8 No energy | A/B test: 08 („No energy. No timers.") na mjesto 3 — to traže igrači umorni od energije u merge igrama | D5 |
| Screenshot 01 | „Run. Merge. Bloom." + „Dash through the meadow for seeds" | Podnaslov sa žanrom, npr. „A cozy bunny runner with a merge garden". Prva 3 screenshota se vide u rezultatima i karticama, a žanr se odmah čita | uz D4 |
| Feature graphic | Pip + „Merge Meadow" + „Run. Merge. Bloom." | Dobra je. Kad dodaš video, postaje naslovna slika videa s dugmetom ▶ u sredini — provjeri da dugme ne pokrije Pipovo lice (lice je desno od sredine, vjerovatno OK). Tamnu varijantu probaj u A/B testu | uz D3 |
| Ikona | nova (CD round 3) | Ne diraj prije podataka; prva na redu za A/B test kad bude prometa | kasnije |
| Tekst na slikama | ≈ 16 % površine | U redu. Google: što manje teksta, bez „#1", „Best", cijena, „Download now" | — |

### 3.4 Ključne riječi

**Izvor:** prijedlozi Play pretrage (autocomplete, US/EN, 2026-12-10) i prvih 10–20 rezultata za svaki upit. Pravi broj pretraga Play ne objavljuje bez plaćenih alata; „potražnja" znači da Play riječ sam predlaže, „konkurencija" je procjena po tome ko je u rezultatima.

| Riječ / fraza | Play je predlaže? | Konkurencija | Relevantnost | Gdje |
|---|---|---|---|---|
| **cozy games**, cozy games offline | da (prvi prijedlog za „cozy") | visoka | visoka | naslov („Cozy") |
| **cozy merge**, cozy merge games | da | srednja–visoka (Soul & Soup, Nelly Jellies, Merge County…) | visoka | naslov (merge + cozy) |
| **cozy runner** | da (malo rezultata) | **niska** (sitne indie igre) | visoka | naslov („Cozy … Run") |
| **merge games** | da (vrlo jaka) | ekstremna (Merge Dragons, Merge Mansion, Travel Town) | visoka | već u imenu |
| **merge games no energy** | **da** | niska | **vrlo visoka (naša istina)** | kratki opis, opis, screenshot 08 |
| merge games offline, relaxing games offline, cozy games offline | da | srednja | visoka **ako P7 potvrdi** | opis (1 red) |
| **bunny run**, bunny runner, bunny games | da | srednja (Bunny Runner 3D 500K+, „Bunny Bloom: Bunny Run 3D" s istom temom) | visoka (Pip) | kratki opis (B), ne u naslovu |
| **flower games**, flower merge game, merge flowers | da | srednja (flower sort igre, 1M+) | srednja–visoka | naslov B („Flower"), opis |
| flower run, cozy flower run | „flower run" da (vodi na Temple Run) | **nema runnera s cvijećem** | vrlo visoka | naslov B |
| merge garden, cozy garden games, garden merge | da | visoka (Merge Gardens 10M+) | srednja (polje, ne dekor) | opis („garden") |
| relaxing games | da | visoka | srednja–visoka | opis |
| endless runner (games), runner games offline | da | visoka (Subway Surfers…) | srednja (Endless mod) | opis |
| lane runner | slabo | niska | visoka | opis, najviše 1× |
| cute games | da (uz „for girls") | visoka | srednja | **ne u naslovu** (djeca, § 3.1) |
| merge runner, run and merge | da | visoka — ali **druga namjera** (brojevi, čudovišta, hypercasual) | niska | ne ciljati |
| crystal, bloom, pastel, seed | Play vodi drugdje (Bloomberg, kristali…) | — | samo atmosfera | ne trošiti mjesto |
| merge games no ads | da | — | **ne** (imamo reklame) | nikad |

Stara lista u `store-listing-en` (*casual runner, lane runner, crystal flowers, pastel*) ima slabu potražnju. Zamijeni je ovom kad izabereš paket.

---

## 4. Šta traži izmjene u igri

| Izmjena | Opis | Napor | Napomena |
|---|---|---|---|
| **4.1 In-App Review** | Plugin `godot-mobile-plugins/godot-inapp-review` (MIT, Android + iOS, aktivan). Stari `cengiz-pz/godot-android-inapp-review-plugin` je arhiviran 2026-02 i upućuje na `godot-sdk-integrations/godot-inapp-review` — prije instalacije provjeri koji repo izdaje nove verzije. API: čvor `InappReview` → `generate_review_info()` → signal `review_info_generated` → `launch_review_flow()`. Traži custom Gradle build (već ga imamo zbog AdMoba). **Provjeriti** da release radi s Godotom 4.7 | **M** (~1 dan: plugin, okidač, čuvanje u saveu, test u internoj traci na telefonu) | Scope: nije na M8 IN listi → tvoja odluka + red u `scope-i-granice` |
| — kada pitati | Samo poslije pozitivnog trenutka: prvi kristalni cvijet procvjeta na polju, sanduk na levelu 10 ili „New best!" u Endlessu. **Nikad**: u prvoj sesiji, u tutorijalu, poslije poraza ili reklame. Naše ograničenje: najviše jednom u 60 dana i jednom po verziji (Google ima svoju kvotu i tad dijalog prosto ne prikaže) | — | Google zabranjuje pitanje prije dijaloga („Do you like the game?"), mijenjanje dijaloga, dugme koje zove API i **bilo kakvu nagradu** za ocjenu |
| — testiranje | Dijalog radi samo za igru instaliranu s Playa (interna traka: tester, primarni nalog, bez postojeće recenzije). Headless smoke test može provjeriti samo okidač i kvotu u saveu, ne dijalog | — | Igra ne saznaje je li igrač ocijenio (API to ne javlja) |
| **4.2 „Rate Merge Meadow" u Settings** | Dugme otvara `market://details?id=com.mergemeadow.game` (fallback na https link). Bez API-ja, bez nagrade | **S** (1–2 h + smoke) | Google ovo sam preporučuje umjesto dugmeta za API |
| **4.3 Offline rad** | Provjeriti (P7) da start, UMP pristanak, reklame i analitika ne blokiraju igru bez mreže. Analitika već čuva događaje i šalje ih kasnije | **S** (provjera) / M (ako nešto blokira) | Otvara riječ „offline" |
| **4.4 Analitika za ASO** | Događaj `review_prompt_shown` (Aptabase) + D1/D7 iz builda 20 | **S** | Retencija utiče na vidljivost (§ 1) |
| **4.5 Veličina paketa** | Kompresija zvuka i tekstura, nekorišteni asseti | **M** | Poslije podataka iz Play Consolea (L3) |
| **4.6 Play Games Services** | PGS v2 + 10+ dostignuća | **L** | Kasnije; ne treba za v1 |
| 4.7 Deep linkovi | Nisu potrebni za v1. Deep linkovi u promotivnom sadržaju traže pragove Premium growth tools (vidi D7), a za kampanje je dovoljan UTM link (§ 2.2) | — | — |

---

## 5. Za glavnu sesiju (nisam mijenjao — samo bilježim)

- `produkcija-prijava.md` § A8 kaže „postepeno uvođenje (npr. 20 %)". **Za prvo izdanje to ne postoji** — Google: postepeno uvođenje je samo za ažuriranja; prvo „Start rollout" objavi igru svima u izabranim zemljama. Umjesto toga: upravljano objavljivanje (P5).
- `store-listing-en.md`: opis još ima ★1/★2/★3 (igra ih ne prikazuje od FIX-TEL-8), a screenshot 05 kaže 140 levela (P1, P3).

---

## 6. Izvori

**Google — listing i pravila**
- [Best practices for your store listing](https://support.google.com/googleplay/android-developer/answer/13393723?hl=en) — 30 / 80 / 4000, bez „Free", „#1", nabijanja riječi; rang = ocjene, recenzije, preuzimanja i drugo
- [Metadata policy](https://support.google.com/googleplay/android-developer/answer/9898842?hl=en)
- [Preview assets (screenshots, feature graphic, video)](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en)
- [Choose a category and tags](https://support.google.com/googleplay/android-developer/answer/113475?hl=en)
- [Store listing experiments (A/B)](https://support.google.com/googleplay/android-developer/answer/12053285?hl=en) · [pregled alata](https://google.play/business/store-listing-experiments/)
- [Custom store listings](https://support.google.com/googleplay/android-developer/answer/9867158?hl=en) · [pregled + ciljanje po ključnoj riječi](https://google.play/business/customstorelistings/) · [Store listings / Gemini prijedlozi](https://google.play/business/storelistings/)
- [Prevodi listinga (besplatan mašinski prevod)](https://support.google.com/googleplay/android-developer/answer/9844778?hl=en) · [Translation services](https://play.google.com/console/about/translationservices/)
- [Ratings, reviews and installs policy](https://support.google.com/googleplay/android-developer/answer/9898684?hl=en)
- [Ocjene: novije ocjene i po zemlji](https://support.google.com/googleplay/android-developer/answer/138230) · [Making ratings and reviews better (2021)](https://android-developers.googleblog.com/2021/08/making-ratings-and-reviews-better-for.html)
- [Odgovori na recenzije (Android Developers Blog)](https://android-developers.googleblog.com/2013/05/all-google-play-developers-can-now.html)

**Google — kvalitet i vidljivost**
- [Android vitals za igre (pragovi, vidljivost)](https://developer.android.com/games/optimize/vitals) · [Android vitals u Play Consoleu](https://support.google.com/googleplay/android-developer/answer/9844486?hl=en) · [Raising the bar on technical quality (2022)](https://android-developers.googleblog.com/2022/10/raising-bar-on-technical-quality-on-google-play.html)
- [Google Play Games guidelines / Level Up](https://developer.android.com/games/guidelines) · [Level Up program](https://play.google.com/intl/pt-BR_ALL/console/about/levelup/) · [Upis u program](https://support.google.com/googleplay/android-developer/answer/18018581?hl=en)
- [Reduce app size](https://developer.android.com/topic/performance/reduce-apk-size)
- [Staged rollouts (nije za prvo izdanje)](https://support.google.com/googleplay/android-developer/answer/6346149?hl=en) · [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en)

**Google — isticanje i promocija**
- [Indie Games / Up-and-Coming Apps Featuring Request](https://support.google.com/googleplay/contact/indie_corners)
- [Premium growth tools (ko smije šta)](https://google.play/business/guides/premium-growth-tools/) · [Featuring](https://google.play/business/guides/featuring/)

**In-App Review**
- [Google Play In-App Review API](https://developer.android.com/guide/playcore/in-app-review) · [Testiranje](https://developer.android.com/guide/playcore/in-app-review/test)
- [godot-mobile-plugins/godot-inapp-review](https://github.com/godot-mobile-plugins/godot-inapp-review) · [cengiz-pz plugin (arhiviran 2026-02)](https://github.com/cengiz-pz/godot-android-inapp-review-plugin) · [Godot Asset Library](https://godotengine.org/asset-library/asset/2549)

**ASO alati (nezvanično)**
- [AppTweak — Google Play ASO checklist](https://www.apptweak.com/en/aso-resources/google-play-store-aso-checklist)
- [AppTweak — lista Play tagova (2024)](https://www.apptweak.com/en/aso-blog/complete-list-of-available-google-play-store-tags) · [AppTweak — kako tagovi rade](https://www.apptweak.com/en/aso-blog/google-play-store-tags-what-how-to-use-them)

**Play pretraga (vlastito istraživanje, 2026-12-10, US/EN)**
- [„merge meadow"](https://play.google.com/store/search?q=merge%20meadow&c=apps&hl=en_US&gl=US) · [„cozy merge"](https://play.google.com/store/search?q=cozy%20merge&c=apps&hl=en_US&gl=US) · [„cozy runner"](https://play.google.com/store/search?q=cozy%20runner&c=apps&hl=en_US&gl=US) · [„bunny runner"](https://play.google.com/store/search?q=bunny%20runner&c=apps&hl=en_US&gl=US) · [„flower merge"](https://play.google.com/store/search?q=flower%20merge&c=apps&hl=en_US&gl=US) · [„merge runner"](https://play.google.com/store/search?q=merge%20runner&c=apps&hl=en_US&gl=US)
- Prijedlozi pretrage (autocomplete) zabilježeni u § 3.4.
- Preklapanja: [Bunny Bloom: Bunny Run 3D](https://play.google.com/store/apps/details?id=com.svtech.bunnybloom) · [Tile Bloom](https://play.google.com/store/apps/details?id=com.tilebloom.app) · [Merge Meadow: Garden Makeover](https://play.google.com/store/apps/details?id=com.sainilabs.wandermend) · detalji o konkurentima: [[../01-vision/trziste-analiza-2026-12|trziste-analiza-2026-12]]

## Povezano

- [[store-listing-en|store-listing-en]] — trenutni tekst (mijenja se tek kad izabereš paket iz § 3)
- [[produkcija-prijava|produkcija-prijava]] — koraci objave
- [[store-screenshots|store-screenshots]] — redoslijed i snimanje kadrova
- [[procjena-igraca|procjena-igraca]] — retencija, analitika
- [[../01-vision/design-pillars|design-pillars]] — Pillar 2
