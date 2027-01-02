---
type: vision
status: aktivan
milestone: M8
tags: [vizija, trziste, konkurencija, marketing, benchmarki]
povezano:
  - konkurencija-i-inspiracija
  - pitch
  - ciljana-publika
  - design-pillars
  - procjena-igraca
  - store-listing-en
  - aso-google-play
  - troskovi-launcha
ai_sažetak: "Merge Meadow ulazi na zreo Google Play s padom preuzimanja i stvarnom, ali nedokazanom prazninom (runner + merge + vrt, bez energije i kupovina); realno je očekivati stotine do par hiljada organskih instalacija, 25–60 DAU i $8–90 od reklama u prvom mjesecu, pa je glavna preporuka organski rast: ocjena ≥ 3.8 i retencija u prve 4 sedmice, zatim Google Play featuring (februar–april 2027), kratki klipovi i zajednice, a €50–100 samo kao proba retencije."
---

# Merge Meadow na Google Playu: gdje stojimo i šta realno očekivati

> Roditelj: [[01-vision/_index|01-vision]] · Nadograđuje [[01-vision/konkurencija-i-inspiracija|konkurencija-i-inspiracija]] (starija analiza) · Brojke igrača: [[06-production/procjena-igraca|procjena-igraca]] · ASO (ključne riječi): [[06-production/aso-google-play|aso-google-play]]
> Datum istraživanja: **2026-12-10** (Play stranice provjerene tog dana, US store). Povezano: [[01-vision/pitch|pitch]] · [[01-vision/ciljana-publika|ciljana-publika]] · [[01-vision/design-pillars|design-pillars]] · [[06-production/store-listing-en|store-listing-en]] · [[06-production/troskovi-launcha|troskovi-launcha]]
> Brojevi: decimalna tačka kao u izvorima ($0.56, 25.6%), hiljade s razmakom (1 500). [n] = izvor u § 10. **Procjena** = naša računica ili sinteza, ne izmjeren podatak.

## 1. Sažetak

Merge Meadow izlazi na zreo i zasićen Google Play: preuzimanja igara padaju (**−7.2% u 2025, −12% u H1 2026**), a nove igre drže samo **2% top-300 liste po instalacijama** [1][2][9]. Rast postoji u hybrid-casual i merge segmentu, ali merge novac (IAP, energija, live-ops) drže veliki izdavači, runneri stagniraju, a „cozy" se mjeri samo posredno [1][6][9]. U Play pretragama nismo našli **nijednu igru koja spaja lane runner, merge i vrt/cvijeće**, a nijedna veća merge/vrt igra nije bez IAP-a i energije ili sličnog ograničenja: to je stvarna praznina, ali nije dokaz potražnje [18–26][41]. Slabiji smo u svemu što donosi instalacije: nemamo priču ni misteriju kao merge lideri, nemamo brend, UA budžet, medijaciju, live-ops tim, iOS ni lokalizaciju. Realno za prvi mjesec (**procjena**): **300–3 000 organskih instalacija** uz redovan marketing (50–300 bez njega), **25–60 DAU**, ARPDAU **$0.01–0.03** i **$8–90 od reklama**. Prvih ~100 USD neto je realnije za **4–8 mjeseci** nego za 2–4: v1 nema IAP koji je stari plan računao, a eCPM u januaru pada 20–40% u odnosu na decembar [83]. Plaćeni UA se u tier-1 ne isplati (CPI $1.5–4.8 prema ~$0.55 prihoda od reklama po igraču za 90 dana) [76][88], pa €50–100 služi samo kao proba retencije. **Glavna preporuka:** u prve 4 sedmice dovesti ocjenu na ≥ 3.8 i izmjeriti D1/D7 po zemljama, pa predati **Indie Games Corner** (do ~sredine januara; isticanje 1–2 mjeseca poslije izdanja) i **Featuring Nomination** kao nova igra (isticanje mart–april 2027; forma ne prima ažuriranja, pa je update samo argument) [55][56] (ispravka 2026-12-24, [[06-production/build-23/featuring-store-paket|featuring-store-paket]]), uz 3–5 kratkih klipova sedmično i Reddit/Godot zajednice (ukupno 5–8 h sedmično). Marketing ide na US/UK/CA/AU te nordijske zemlje, NL i DE, a igra ostaje dostupna u svim zemljama. Najveći unutrašnji rizici su **zid na levelima 15–20** za casual igrače i **sadržaj koji angažovanim igračima traje 3–4 sedmice**: to direktno ruši D7 i D30, a time i šanse za featuring.

## 2. Tržište 2025–2026 — igrača je sve manje, novac ide postojećim igrama

### Ukupno

| Pokazatelj | Vrijednost | Izvor |
|---|---|---|
| Preuzimanja igara 2025 (sve trgovine) | 50.41 mlrd, **−7.2%** | Sensor Tower [1] |
| IAP prihod igara 2025 | $81.75 mlrd, **+1.3%** (vjerovatno minus poslije inflacije) | Sensor Tower [1] |
| Google Play 2025 | 42.4 mlrd instalacija (−7.3%), $30 mlrd IAP (+2.8%); **81% svih instalacija igara** | [1] |
| App Store 2025 | 7.8 mlrd (−5.7%), $52.5 mlrd IAP (+0.6%) | [1] |
| H1 2026 | 24 mlrd preuzimanja (**−12%**), $40 mlrd IAP (−2%); potrošnja na oglašavanje $7 mlrd (+8%); preuzimanja pala u svim žanrovima | Sensor Tower [2] |
| H1 2026 po regijama (IAP) | US −7%, JP −10%, KR −10%; Evropa ~+10% (DE, UK, FR) | [2] |
| Newzoo 2025 (druga metoda) | mobilne igre **$113.3 mlrd (+10.7%)**; prognoza 2026 $121.1 mlrd | [3] |
| Globalni CPI 2025 (Adjust) | $0.56, +30% | [3] |

**Sensor Tower i Newzoo se ne slažu:** Sensor Tower mjeri samo IAP (bez reklama), Newzoo daje širi zbir čija metoda nije provjerena. Nijedan članak ne objašnjava razliku od 1.3% prema 10.7%. Oba se slažu da **preuzimanja padaju** [1][3]. Play nosi 81% instalacija igara, ali samo **~36% IAP-a iz trgovina** ($30 od $82.5 mlrd; naša računica iz [1]).

### Segmenti

| Segment | Trend | Novac | Izvor |
|---|---|---|---|
| **Hybrid-casual** | IAP **+20%** u 2025, jedini segment s ozbiljnim rastom; u H1 2026 Sensor Tower ga zove „clear growth engine"; top hybrid-casual igre prestigle top-25 casual na D7 | u velikim tržištima uglavnom IAP; lifestyle/puzzle hybrid ~59% IAP / 41% reklame (neprovjeren sažetak) | [1][2] |
| **Casual** | ~$22 mlrd IAP 2025 (−0.2%), preuzimanja **−18%**; H1 2026 ~$11 mlrd, „virtually unchanged" | reklame do 20% zarade | [5][6] |
| **Hypercasual** | < $0.5 mlrd IAP; najveći udio plaćenih instalacija (50.6%) | reklame; seli se u hybrid | [1][5] |
| **Merge** | 2025: **$1.4 mlrd (+80%)**, 507M preuzimanja (+9%); H1 2026: **$1.3 mlrd (+74%)**, 311M (+22%) | IAP i live-ops eventi; Gossip Harbor > $100M mjesečno (mart 2026); od 7 novih Merge-2 igara sa ≥ $100K/mj, 5 su od Century Games/Moon Active | [6][7] |
| **Runner / arcade** | Subway Surfers 191M preuzimanja 2025 prema 187M 2024 (#4 u svijetu); arcade „na platou, testira donju granicu" | arcade 13% prihoda od reklama u igrama, puzzle 53% (feb–apr 2026) | [8][9][10] |
| **Cozy** (samo posredni podaci) | nijedan tracker nema „cozy" seriju; Simulation 2025 $1.9 mlrd (−4.8%); H1 2026 Farming $576M (+15%, preuzimanja +33%), Life Sim $118M (+76%) | IAP; Heartopia ~$67M u H1 2026, The Cozy Florist ~$6M od 7M instalacija | [6][7] |

Merge rast se u drugim sažecima navodi kao „preko 50%" ili 61% za 2025 (neprovjereno), pa je +80% gornja procjena [7]. Za „cozy" publiku jedini podatak o motivaciji je anketa u 5 zemalja (veličina uzorka nije objavljena): 53% igra da se isključi od stresa, 52% cijeni vlastiti tempo [15].

### Reklame i ads-only

- Prihod od reklama u igrama 2025: **> $12 mlrd** (19 zemalja); udio igara s reklamama 45.1% (2021) → **55.6%** (maj 2026) [10].
- Reklame su ~13–23% neto prihoda igara (globalna procjena $16–20 mlrd). Rewarded je **30–100× skuplji** po prikazu od drugih formata. Najveći IAP-first hibridi zarađuju ~4× više od najvećih IAA-first [11].
- Ads-only radi na ogromnoj skali: Block Blast je zaradio $127M od reklama (jan–maj 2026) [10].
- U Indiji, Indoneziji i Brazilu reklame čine 55–70% zarade igara, a u US/CA/KR/JP IAP čini 77–90% [2].
- Android prihod od reklama u igrama: **US 28%** (Q3 2026); mreže: AppLovin 29%, **AdMob 22%** [12].

### Zasićenost

- Na Playu je **376 802 igre** (13.56% od 2.78M aplikacija); u zadnjem mjesecu dodano je 123 306 aplikacija (sve vrste) [13]. AppBrain broji manje: 66 hiljada novih aplikacija u maju 2026 [14].
- Udio novih naslova u top-300 po instalacijama pao je sa **8% (sredina 2023) na 2% (2026)**, a više od pola top-300 izašlo je prije 2024 [9].
- Od 120 novih match-3 igara u H1 2026, **nijedna** nije dostigla $100K mjesečno [6]. U 2025. nije bilo nijednog novog naslova od $1 mlrd [4].
- 627 od 1 000 Play aplikacija nikad ne dođe do 1 000 instalacija (metodologija neobjavljena, niska pouzdanost) [17].

**Šta to znači za nas**
- Play donosi instalacije, ne kupovine. Za ads-only igru najviše vrijedi igrač iz tier-1 zemalja: sam US donosi 28% Android prihoda od reklama [12].
- „Merge" je prepoznatljiv hook s rastućom publikom, ali merge grossing liste nisu naš teren jer mi ništa ne prodajemo.
- Runner sam po sebi ne pomaže da nas igrači nađu. Razlikuje nas merge-vrt meta te cozy i fair ton.
- Ads-only je legitiman model, ali prihod raste skoro linearno s DAU-om i udjelom tier-1 igrača. Bez skale ostaje mali (sinteza [10][11]).
- Vidljivost je rizik broj 1. Rast mora biti organski (featuring, store stranica, zajednica), ne plaćen.

## 3. Konkurencija — niko ne spaja runner, merge i vrt

### Glavna tabela (Google Play US, provjereno 2026-12-10)

Ocjene: prvi broj je zaglavlje (svi uređaji). EC = Editors' Choice. „Energija" znači da recenzije ili opis potvrđuju energiju/generatore kao ograničenje.

| Igra (izdavač, godina) | Instalacije | Ocjena / br. ocjena | Zarada | Šta ističe (naslov, kratki opis, prvi screenshotovi) | Razlika od nas |
|---|---|---|---|---|---|
| **Florescence: Merge Garden** (Game Garden, ≥ 2023) [18] | 100K+ | 4.7 / 20.4K | **samo IAP** (bez oznake „Contains ads"), nasumični predmeti; reset generatora za 200 dijamanata | spajanje cvijeća, saksije i pojačanja, „garden RPG"; misterija bakinog odlaska, naslijeđena cvjećara; „Relax & Unwind"; prvi screenshotovi: žena u cvjećari | obrnut model (IAP bez reklama); priča i likovi umjesto maskote; nema levela ni runnera |
| **Merge Gardens** (Futureplay/MTG, 2020; relaunch 2023) [19][42] | 10M+ EC | 4.3 / 166K | reklame + IAP; dijamanti; „nectar" kao energija | merge + match-3 „rooted in mystery"; screenshotovi: ROOTED IN MYSTERY, FOLLOW THE STORY, REVIVE AND RESTORE, MERGE AND EVOLVE | **najbliža struktura** (leveli → vrt), ali leveli su match-3, ne akcija; recenzija: zid na levelu 46 bez dijamanata |
| **Merge Dragons!** (Gram/Zynga, 2017) [20] | 50M+ EC | 4.4 / 1.42M | reklame + IAP (nasumični predmeti); energija | „Tap to merge", zmajevi, ukrašavanje kampa; 180 levela, 81 izazov; offline | leveli → „Camp" (ista riječ kao naš Camp); fantasy zmajevi; nema runnera |
| **Merge Magic!** (Gram, ~2019, datum neprovjeren) [21] | 10M+ EC | 4.3 / 207K | reklame + IAP; energija za levele, timed chests | mitska stvorenja, skidanje kletve s vrta; 500 objekata | leveli → vrt (naš oblik), ali fantasy i energija |
| **Merge Mansion** (Metacore/Supercell, 2020) [22][43] | 10M+ | 4.5 / 667K | reklame + IAP (nasumični); energija; **$850M+ ukupno, 70M+ preuzimanja** | obnova vile i bakine tajne, „cozy mystery"; screenshotovi: EVERY FAMILY HAS SECRETS…, MERGE THE CLUES, SAVE GRANDMA | narativni merge-2 bez levela; recenzije: eventi su „pay to win" |
| **Garden Getaway: Merge & Design** (StarBerry) [23] | 10K+ | 4.4 / 539 | reklame + IAP; energija | merge, sadnja, dekoracija + istraga ubistva na vjenčanju | misterija i ubistvo; pritužbe na malo energije; nema runnera |
| **Tulipella: Cozy Garden Merge** (Firebird, indie, ~2026) [24] | 1K+ | 4.0 / 13 | reklame + IAP; energija; reklama za energiju do 5×/dan | merge-3 usjeva, žetva, prodaja; „no lives… no countdowns"; sve se može otključati besplatno; feature graphic „Harvest what you grow" | najbliža fair poruka, ali ima energiju i IAP; farma bez akcije |
| **Subway Surfers** (SYBO, 2012) [27][8] | 1B+ EC | 4.6 / 41.3M | reklame + IAP $0.99–99.99 | bijeg Jakea i ekipe od inspektora; „DASH… DODGE"; sezone i kolaboracije (Balatro) | endless bez levela i mete; brzina i urbani stil; recenzije: previše reklama |
| **Talking Tom Gold Run** (Outfit7, 2016) [28] | 500M+ EC | 4.4 / 6.43M | reklame + IAP $0.99–249.99; grind zlata | endless jurnjava za zlatom, svjetovi, gradnja i nadogradnja „dream homes"; djeca i porodice | **najbliži loop „trči → dom"**, ali kuće umjesto mergea, endless bez levela |
| **Number Master: Run and merge** (KAYAC, 2022) [29] | 100M+ | 4.3 / 205K | reklame + IAP $4.99–6.99 | „make the numbers bigger"; toranj brojeva na feature graphicu | merge unutar runa, apstraktni brojevi, bez cozy mete; recenzije: reklama poslije svakog levela |
| **Mob Control** (Voodoo, 2021) [31][46] | 100M+ | 4.3 / 1.02M | prikazana samo oznaka IAP ($0.09–399.99), opis kaže da ima reklame; svaka kupovina gasi forsirane reklame. 2025: 81.6M preuzimanja, $22.0M IAP, ~pola prihoda od reklama | „Lead, Multiply, and Conquer", karte, liga | benchmark za prelaz hypercasual → hybrid; takmičarski, teška IAP meta; recenzije: „OBSCENE amount of ads" |
| **Alto's Odyssey** (Noodlecake, 2018) [32] | 10M+ EC | 4.5 / 288K | reklame + IAP $0.99–99.99; Play Pass | atmosfera, muzika, Zen Mode bez bodova i coina; ne prikuplja podatke | dokaz da postoji publika za „miran runner"; side-scroller bez kolekcije i mergea |

**Benchmarki izvan teme vrta:** Travel Town (50M+, 4.5 / 393K): $117M do septembra 2024, ARPDAU $0.35 prema $0.21 za Merge Mansion [25][44]. Gossip Harbor (100M+, „#1 top grossing puzzle", 4.4 / 755K): prvi put > $100M mjesečno u martu 2026, a u februaru 2026 je sa $77.7M prestigao Candy Crush [6][26][45]. Cats&Soup (Play 10M+, 60M na svim platformama, 4.6 / 1.76M): cozy benchmark, prvi screenshot pita „Feeling stressed?" [34][47].

### Indie i solo uspjesi bez plaćenog UA

| Igra | Tim, model | Kako je rasla | Brojke | Upozorenja |
|---|---|---|---|---|
| **Usagi Shima** [33][48][49][50][51][52] | solo (Jess Yu), **Godot**; F2P s IAP (gold carrots) + AdMob | razvoj od feb 2021. Trailer na **Wholesome Direct** u junu 2022 i junu 2023 (~15 mjeseci izloženosti prije objave). Vlastiti TikTok za pre-registraciju i objavu, pa videi igrača. Pocket Gamer dao perfektnu ocjenu, finalista Pocket Gamer Awards 2023. Godot showcase na dan objave (1.9.2023), Play editorial o solo developerki | Play: **1M+, 4.5 / 16.7K, EC** (2026-12-10) | ima IAP. Prihod i udio kanala nepoznati (dvije AppGoblin procjene: 353K prema 2.5M instalacija). Imala dugu pretpromociju koju mi nemamo |
| **Level Devil** [54] | solo („Unept"); **samo reklame** (interstitial između levela + rewarded za preskok levela) | viralni gameplay klipovi, „milioni impresija" na TikToku i YouTubeu; $0 UA | 35M preuzimanja, 1M DAU (Sensor Tower prema članku). Autor procjenjuje $17–20K/dan, a stvarno možda ~40% toga | izvor broja preuzimanja nije naveden; prihod je procjena autora; „troll/fail" trenutak je prirodno viralan, naš cozy loop manje |
| **Retro Bowl** [53] | mali UK indie (New Star Games; veličina tima nije navedena) | Apple feature (sept 2021) + updatei + igranje u US školama uz popularne TikTokove; $0 UA | **7M+ preuzimanja** do 29.10.2021, više od trećine u zadnjem mjesecu | iz 2021; vodio ga je iOS feature; igra se i u browseru (Poki) |

Zajedničko: igra se razumije iz kratkog klipa, a duga javna izloženost ili feature platforme sabira se s klipovima koje prave igrači. **Nijedna nije uspjela jednim pushom na dan objave.** Ovo su primjeri preživjelih: pokazuju šta je moguće, ne šta je tipično.

### Obrasci u niši

| Tip | Šta naslov, opis i screenshotovi ističu | Izvor |
|---|---|---|
| Merge lideri | formula naslova „Merge + [imenica]" ili „[Ime]: Merge & Story/Design/Adventure"; **priča prvo** (bakine tajne, nestali ujak, ubistvo na vjenčanju, razvod); obnova i renoviranje; „cozy/relax" tek kao sporedna tvrdnja; screenshotovi s likovima i naslovima priče, ne s mehanikom | [19][22][23][26][40] |
| Runneri | glagoli i brzina (DASH, DODGE), imenovani likovi, svjetovi, power-upi, leaderboardi, offline, sezone i kolaboracije | [27][28] |
| Cozy | osjećaj: opuštanje, „no time limits, no stress" (Usagi Shima), „Feeling stressed?" (Cats&Soup), Zen Mode (Alto's) | [32][33][34] |
| Fair poruka | „bez energije, tajmera i kupovina" govore **samo mikro-indie igre** (Tulipella 1K+, Tile Bloom 10+, Merge Meadows 1+, Meadow Merge 50+); nijedna veća igra | [24][36][37][38] |

**Česte pritužbe u recenzijama (Play)**

| Tema | Primjeri | Mi |
|---|---|---|
| Energija | Travel Town: besplatno se igra ~2 min na svakih 3 h 20 min (2025-09-25, 169 „korisno") [25]; Garden Getaway: malo energije (2026-11-05) [23]; Merge Mansion: potrošena energija i pop-upovi na svaki klik (2026-09-15) [22] | nema energije ni tajmera |
| Paywall i eventi | Merge Gardens: level 46 nemoguć bez dijamanata (2025-09-24, 72) [19]; Merge Mansion: eventi „pay to win" (2024-12-16, 118) [22]; Gossip Harbor: bez novca jedna narudžba traje danima (2026-09-16, 1 194) [26]; Florescence: 200 dijamanata za reset generatora (2026-10-29) [18] | nema kupovina. Naš casual zid na L15–20 može djelovati kao paywall, a da se ne može ni platiti |
| Tempo reklama | Number Master: reklama poslije svakog levela (2026-12-06) [29]; Count Masters: reklama na svaki klik, „close" vodi na Play (2025-07-13, 1 092) [30]; Mob Control: ogromna količina reklama, nagrade se gube (2025-08-04, 2 461) [31]; Subway Surfers: previše reklama (2026-09-10, 1 416) [27] | rewarded je opcion; interstitial najviše 1 na 3 pokušaja / 3 min, ne u tutorijalu ni u prvoj sesiji |
| Izgubljen napredak | Florescence (2023) [18], Merge Gardens (2026-12-08) [19], Garden Getaway: reset poslije updatea (2026-09-28) [23] | jedna takva recenzija u prvim sedmicama spušta prosjek koji featuring traži (≥ 3.8) |
| Pohvale | Usagi Shima: nema „cash grab", reklame samo za ubrzanje i duple nagrade [33]; Alto's: reklame nisu nametljive [32]; Merge Gardens: kristali se zarađuju kroz zadatke [19] | isto želimo čuti |

### Gužva oko imena i teme

| Naslov (izdavač) | Instalacije | Šta je | Preklapanje |
|---|---|---|---|
| Merge Meadow (Ilham Nurhamzah) [39] | 10+ | 2048 klon u zelenoj paleti, ažuriran 2026-12-10 | **isto ime** |
| Merge Meadows (Doomsday Omen) [37] | 1+ | plaćena $1.99; „no energy gates", bez reklama i IAP-a | ime + fair poruka |
| Meadow Merge (Studio Haricot) [38] | 50+ | drop-and-merge (Suika) sa životinjama na farmi; reklame; „No timers. No stress." | ime + poruka |
| Mergelings: Merge Meadow; Merge Meadow: Garden Makeover; Bunny Meadow Merge [40] | neprovjereno | stranice nisu otvorene | ime (i zec) |
| **Bunny Bloom: Bunny Run 3D** (SV TECH) [35] | 100+ | zec lane runner u kojem „sve procvjeta"; svjetovi Sunny Meadow i Sakura Garden; 1000+ levela + Endless; reklame + IAP $0.99 + mjesečna No Ads pretplata; izašao 2026-10-30 | **tema i riječi** (bunny, bloom, meadow, lanes, levels + endless), ali bez mergea |
| **Tile Bloom** (KARTRYDZH ONLAIN TOV) [36] | 10+ | merge sjemenki u cvijeće na 5×5 parceli, 40 levela; bez reklama i analitike | kratki opis počinje sa „Merge seeds into flowers on a cosy garden plot" |

Naš paket `com.mergemeadow.game` se ne poklapa ni sa jednim od ovih. Trenutni kratki opis („Run for seeds, merge them into crystal flowers, and grow your cozy meadow.") od Tile Blooma razlikuje uglavnom riječ **„Run"**. Zbog preklapanja s Bunny Bloomom i Tile Bloomom **ASO sesija preporučuje „Paket B"**: ime ostaje, a naslov na Playu postaje „Merge Meadow: Cozy Flower Run". ASO sesija je otvorila i ostale stranice, npr. Merge Meadow: Garden Makeover je ista tema, 10+ instalacija. Detalji su u [[06-production/aso-google-play|aso-google-play]] (§ ⚠️ i § 3.1). Pretrage „run and merge" i „merge runner" vraćaju skoro samo apstraktne runnere s brojevima i čudovištima (KAYAC, ABI, Homa, SayGames, Voodoo). „Merge flowers run" i „flower garden runner" daju samo merge zagonetke s cvijećem. Jedini Play naslov s „Cozy" u imenu runnera ima 1+ instalaciju [41]. Pretrage su personalizovane, ograničene na ~30 rezultata i rađene samo u US storeu.

## 4. Pozicioniranje — fair cozy runner je prazno mjesto, ali bez priče i brenda

### Naša praznina

| Prednost | Dokaz | Pouzdanost |
|---|---|---|
| **Lane runner → merge → vrt/cvijeće** ne postoji na Playu | 6 pretraga, nijedan pogodak; najbliži je Bunny Bloom bez mergea [35][41] | srednja: samo US, personalizovano; to je praznina, ne dokaz potražnje |
| **Fair F2P: bez energije, tajmera i kupovina** | sve veće merge/vrt igre imaju IAP i energiju ili generatore; nijedna to ne reklamira; fair poruku nose samo igre sa ≤ 1K instalacija [18–26][36–38] | visoka |
| Provjerljiva poruka umjesto „free to play" | developeri pišu da su kupovine „fully optional", a igrači opisuju zidove [19]; na Playu ćemo imati oznaku „Contains ads" bez oznake „In-app purchases", što nema nijedna veća merge/vrt igra (Florescence je obrnuto) | srednja (procjena) |
| **Tempo reklama** | runneri i hybrid igre skupljaju najviše ocijenjene pritužbe na reklame [27][29][30][31]; cozy igre s opcionim reklamama dobijaju pohvale [32][33] | visoka, ali samo ako interstitial nikad ne prekine run |
| Kratke sesije | medijan sesije je 3.1–3.5 min [74], a naši runner leveli su kratki | srednja |
| „Cozy runner" niko ne posjeduje | Alto's (10M+) pokazuje publiku za miran runner; Cats&Soup (60M) i Usagi Shima (1M+) publiku za cozy životinje; nijedna igra ne spaja ovo dvoje [32][33][47] | srednja: mi bismo definisali poziciju, ne ulazimo u postojeću |

### Gdje smo slabiji

| Slabost | Zašto je važno |
|---|---|
| Nema priče ni misterije | merge lideri prodaju priču; relaunch Merge Gardensa s pričom donio je ~10× instalacija i ~2× ARPDAU [42] |
| Nema brenda; runner giganti | runneri iz 2012–2016 imaju 500M–1B+ instalacija [27][28]; novi naslovi drže 2% top-300 [9] |
| Nema UA budžeta | 57% Android instalacija igara je plaćeno (2025) [16]; odnos plaćenih i organskih 3.33 [77] |
| AdMob bez medijacije | AdMob nosi 22% Android prihoda od reklama u igrama, AppLovin 29% [12] |
| Nema live-ops tima | live-ops je glavni pokretač zarade u merge igrama [6]; Play featuring za promotivni sadržaj traži redovne evente [57] |
| Jedan developer | sadržaj traje ~10 h prosječnom igraču ([[06-production/procjena-igraca\|procjena-igraca]] § 7); Merge Dragons ima 180 levela, Bunny Bloom reklamira 1000+ [20][35] |
| Samo Android, samo engleski | Featuring Nomination pita za istovremenu objavu na više platformi i lokalizaciju [55] |
| Pogrešna publika za „merge" | merge publika je naviknuta na IAP i starija (Merge Gardens ciljao žene od 30–50 godina [42]); runneri ciljaju djecu i tinejdžere (Everyone 10+, „kids and families") [27][28]; naša primarna publika je 13–25 |
| Gužva oko imena | 6+ mikro naslova sa „Merge Meadow"/„Meadow Merge" i Bunny Bloom s istim riječima [35][37–40]; ASO sesija preporučuje naslov „Merge Meadow: Cozy Flower Run" ([[06-production/aso-google-play\|aso-google-play]]) |

**Predložena pozicija (jedna rečenica, nije lista ključnih riječi):**
> *Merge Meadow is a cozy flower run: Pip the bunny runs for seeds, you merge them into crystal flowers and your meadow blooms — no energy, no timers, nothing to buy.*

„Flower run" je namjerno odabran: na Playu ne postoji runner s cvijećem (§ 3), pa ta dva pojma zajedno pokazuju našu prazninu. „Bunny run" bi nas stavio uz Bunny Bloom. Pozicija se slaže s **„Paketom B" iz ASO sesije**, a to je preporuka, ne odluka: naslov „Merge Meadow: Cozy Flower Run" (29 znakova) i kratki opis „Run with Pip the bunny, merge seeds into crystal flowers. No energy, no timers." (79 znakova). Hook „Run. Merge. Bloom." ostaje. Ključne riječi i konačan tekst su u [[06-production/aso-google-play|aso-google-play]] § 3.1.

## 5. Benchmarki — Android cilj D1 25–28%, ARPDAU $0.01–0.03

### 5.1 Retencija

**GameAnalytics, svi žanrovi, mobilno**

| Metrika | P25 | Medijan | P75 | P90 | Izvor |
|---|---|---|---|---|---|
| D1 (podaci 2025) | 12.45% | ~22% | nešto iznad 30% | ~40% | GA 2026 [74] |
| D7 (2025) | 1.67–1.94% | malo ispod 4% | 6–7% | 11–12% | [74] |
| D30 (2025) | < 0.5% | 0.68–0.79% | 1.6–1.8% | — | [74] |
| D1, prosjek gornje četvrtine (podaci 2024) | — | — | 26.48–27.69% (**Android 25–27%**, iOS 31–33%) | — | GA 2025 [75] |
| D7 (2024) | ~1.5% | 3.42–3.94% | 7–8% | — | [75] |

„Top 25%" u GA 2025 je prosjek gornje četvrtine, a u GA 2026 granica P75. GA 2026 nema podjelu po žanru ni platformi [74][75].

**Medijani po regijama (GA 2026, podaci 2025), D1 / D7 / D30** [74]: Okeanija 25.63 / 5.60 / 1.39% · Sjeverna Amerika 23.28 / 4.97 / 1.18% · Evropa 22.20 / 4.06 / 0.92% · Bliski istok 21.90 / 3.74 / 0.79% · Centralna Amerika 21.37 / 3.71 / 0.78% · Južna Amerika 20.09 / 3.25 / 0.65% · Afrika 18.52 / 5.60 / 0.71% · Azija 17.50 / 2.68 / 0.53%.

**AppsFlyer Q3 2026, Android, plaćene kohorte, D1 / D7 (%)** [76]

| Žanr | US | UK | AU | DE | IN | BR |
|---|---|---|---|---|---|---|
| Hypercasual | 22.67 / 5.02 | 25.27 / 5.43 | 24.72 / 5.79 | 25.82 / 5.34 | 27.83 / 4.59 | 22.64 / 3.76 |
| Puzzle | 29.20 / 11.12 | 30.95 / 11.75 | 32.47 / 14.23 | 32.16 / 11.80 | 32.55 / 11.17 | 29.19 / 9.19 |
| Action | 23.54 / 5.81 | 25.45 / 6.57 | — | 26.20 / 6.29 | 27.33 / 5.29 | 23.13 / 4.64 |
| Simulation | 23.19 / 5.91 | 24.73 / 6.36 | 24.56 / 6.93 | 23.64 / 5.62 | — | 19.76 / 3.40 |

Na iOS-u je u istoj zemlji D1 viši za ~4–8 pp: US hypercasual iOS 28.22 / 6.51 prema Android 22.67 / 5.02, US puzzle 34.08 / 14.06 prema 29.20 / 11.12 [76]. AppsFlyer nema D30 ni redove za casual, arcade, merge ili runner.

**Plafon (lideri kategorija), D1 / D7 / D30:** Sensor Tower top 25 po IAP-u 2025: hybrid-casual **40.11 / 16.08 / 5.86%**, hypercasual 38.03 / 13.25 / 4.63%, casual 31.01 / 15.20 / 7.48% [79]. Adjust (top ~5 000 aplikacija): D1 27% (2025) [77], „prosjek tržišta" za D30 5% (2024) [78]. Adjust se razilazi s GA-om jer gleda samo velike igre.

**Naš očekivani raspon (procjena):** Android D1 22–30%, D7 4–9%, D30 1–3%. Runner jezgra je bliža redovima hypercasual i action, a merge/vrt meta cilja redove puzzle i casual. Tier-1 organski igrači trebali bi biti na ili iznad medijana Sjeverne Amerike i Okeanije.

### 5.2 Dužina sesije

| Metrika (GA 2026, podaci 2025) | P50 | P75 | P90 | Izvor |
|---|---|---|---|---|
| Dužina sesije | 3.1–3.5 min | ~5.2 min | > 8 min | [74] |
| Sesija dnevno | 3.8–3.9 | 5.3–5.7 | — | [74] |
| Minuta igre dnevno | ~12 | 22–24 | 40–42 | [74] |
| Sjeverna Amerika (medijan) | 3.64 min · 4.23 sesije · 14.45 min/dan | | | [74] |

GA 2025 (podaci 2024) davao je medijan sesije od 5–6 min i 22 min dnevno. Metodologija se vjerovatno promijenila [75]. Posljedica (procjena): uz ~3.5 min po sesiji i ~4 sesije dnevno naš limit interstitiala dozvoljava najviše ~1 po sesiji, odnosno 1–4 prilike po DAU dnevno. Igrači koji po simulatoru stignu do D30 igraju 25+ min dnevno, što je **iznad P75** (22–24 min). To je mala manjina.

### 5.3 CPI po zemljama

**AppsFlyer Q3 2026, Android, plaćene instalacije** [76]

| Zemlja | Hypercasual | Puzzle | Action | Simulation |
|---|---|---|---|---|
| US | $1.55 | $4.81 | $2.60 | $2.50 |
| UK | $1.03 | $3.45 | $1.45 | $2.45 |
| Kanada | $1.19 | $3.62 | $1.93 | $1.69 |
| Australija | $1.29 | $4.54 | $2.37 | $2.83 |
| Njemačka | $0.73 | $3.10 | $1.46 | $2.05 |
| Francuska | $0.41 | $1.56 | $0.71 | $1.10 |
| Japan | $1.60 | $2.40 | $3.51 | $2.76 |
| Brazil | $0.14 | $0.49 | $0.33 | $0.12 |
| Meksiko | $0.14 | $0.44 | $0.30 | $0.14 |
| Malezija | $0.16 | $0.69 | $0.33 | $0.63 |
| Filipini | $0.09 | $0.29 | $0.10 | $0.23 |
| Indonezija | $0.06 | $0.26 | $0.11 | $0.15 |
| Indija | $0.03 | $0.10 | $0.03 | $0.03 |

Adjust (podaci 2025): globalno **$0.56 (+30%)**, Sjeverna Amerika $1.68, Evropa $0.53, LATAM $0.14 [77]. Hybrid-casual CPI bio je $0.95 u 2024 (sa $0.54) [78]. Liftoff (feb 2024 – feb 2025, globalni prosjek za casual): Android $0.14, iOS $1.41 [80]. Procjene bez objavljene metodologije za casual/puzzle na Androidu: US $1.50–3.50, UK/CA/AU $1.00–2.50, zapadna Evropa $0.60–1.50, Indija $0.08–0.30 [81]. Za nas (runner + merge) to znači **US ~$1.5–4.8 po instalaciji**.

### 5.4 eCPM (rewarded / interstitial, Android)

| Zemlja | Rewarded — Tenjin×CAS Q2 2024 (izmjereno, više mreža) | Interstitial — Tenjin Q2 2024 | Rewarded — AdMob model jun 2026 (procjena) | Interstitial — AdMob model |
|---|---|---|---|---|
| US | $30.25 | $16.15 | $20.00 | $9.00 |
| Kanada | $23.13 | $12.65 | $14.72 | $6.58 |
| UK | $21.60 | $10.40 | $13.52 | $6.03 |
| Australija | — | — | $15.44 | $6.91 |
| Japan | $14.70 | $11.35 | $12.32 | $5.48 |
| Njemačka | $14.07 | $7.30 | $9.44 | $4.16 |
| Francuska | $9.58 | $5.94 | $7.89 | $3.45 |
| „Tier 2" (NZ, IE, NL, DK, FI, NO, SE, CH) | — | — | $8.00 | $3.50 |
| Meksiko | $3.44 | $3.10 | $3.05 | $1.34 |
| Brazil | $3.08 | $2.79 | $4.37 | $1.92 |
| „Tier 3" (IN, ID, PH, VN, TR) | — | — | $2.50 | $1.10 |
| Rusija | $5.72 | $4.52 | AdMob nema vlastitu potražnju | — |

Izvori: [82] (Tenjin Q2 2024 i AdMob model, koji je izveden iz Tenjin tabele, nije izmjeren). Appodeal Q4 2024 za Android: US ~$13.2 / ~$12.3, Evropa ~$5.1 / ~$3.6, LATAM ~$1.8–1.9 / ~$1.3. Rewarded po zemljama (iOS+Android): IE $12.10, CH $12.20, UK $10.65 [83][84].

- **Podaci su uglavnom iz 2024.** Tenjinove brojke za 2025–2026 postoje samo kao slike grafikona [12].
- **Okvir za planiranje (procjena, mješavina izvora):** US rewarded $13–20 / interstitial $9–12; UK/CA/AU rewarded $10–15; DE $9–14; nordijske zemlje, NL, IE i NZ $8–12; BR/MX $2–4; IN/ID/PH $1–3.
- **Sezonalnost:** eCPM u Q4 je obično 20–40% viši nego u Q1. Primjer iz prakse: US iOS rewarded ~$18 u decembru, $11–12.50 sredinom januara [83]. Od Q3 do Q4 2025 Android rewarded je porastao u US-u +24.19%, u UK-u +23.29% [85]. Android rewarded je u H1 2025 globalno bio na trogodišnjem minimumu, ~$6.70 (sažetak pretrage) [86]. **Decembarska objava = prvi mjesec se ne smije ekstrapolirati.**
- **AdMob:** 22–25% Android prihoda od reklama u igrama (Q4 2025 – Q3 2026). AppLovin, Unity, Mintegral i Pangle zajedno nose više od pola [12]. Googleove studije slučaja za AdMob medijaciju navode +10% eCPM-a (Sonat) i +28% prihoda (Playdots), ali to su odabrane priče o uspjehu, ne kontrolisani testovi [87].

### 5.5 ARPDAU (ads-only)

| Model | ARPDAU / prihod | Izvor |
|---|---|---|
| Casual, samo reklame (IAA) | **$0.01–0.05** | [88] (metoda nije navedena) |
| Hypercasual vođen reklamama | $0.03–0.08 | [88] |
| Hybrid-casual (IAP + reklame, IAP 40–60%) | $0.15–0.50 | [88] |
| Prihod od reklama po igraču do D90 | casual **$0.55**, hypercasual $0.22 (AppsFlyer, jan 2025 – mar 2026) | [88][16] |
| **Naš model (procjena):** bez bannera, 1–2 rewarded + 1–2 interstitiala po DAU dnevno | US $0.02–0.06 · UK/CA/AU $0.015–0.04 · IN/ID/PH $0.003–0.01 → miks s puno tier-1 **$0.02–0.05**, organski miks iz cijelog svijeta **$0.01–0.02** | računica iz § 5.4 |

Za broj prikaza po DAU i udio igrača koji gledaju rewarded nema neutralnog benchmarka [88]. Mjerimo ih sami (`pa`, `pi` u Aptabase `day` događaju).

### 5.6 Organske instalacije (podaci su tanki)

| Scenarij (procjena) | Prvih 30 dana | Šta treba |
|---|---|---|
| Pesimistični | **50–300** | prijatelji, testeri, par Reddit postova |
| Realni uz redovan rad | **300–3 000** | dobra store stranica, Reddit/TikTok postovi koji umjereno prođu |
| Gornji | **10 000+** | Google Play featuring ili jedan viralni klip; mala vjerovatnoća |

Na čemu se procjena zasniva (svaki primjer je jedna igra, uglavnom stari podaci):
- Otvorena beta 2018, bez ikakve najave: ~5 400 instalacija za 3 sedmice, konverzija store stranice > 54% [69].
- Planet Lander (~2015), aktivan marketing: ~2 000 Android + 500 iOS u prvom mjesecu [70].
- Flutter igra: 700 instalacija za 4 mjeseca [72].
- Battlestation za vrijeme featuringa: ~20 000 dnevno par dana, zatim ~900 dnevno [71].
- Za 2025–2026 nema distribucije po kohortama: AppBrain je ima samo kao grafikon [14].

### 5.7 Poređenje s procjena-igraca.md

Pretpostavke su iz [[06-production/procjena-igraca|procjena-igraca]] (§ 2, 3, 5, 6) i [[06-production/troskovi-launcha|troskovi-launcha]] (projekcija prvih ~100 USD).

| Pretpostavka u planu | Šta istraživanje kaže | Ocjena | Predložena korekcija |
|---|---|---|---|
| D1 top 25% ~27–30% | GA 2025: prosjek gornje četvrtine 26.48–27.69%; GA 2026: P75 nešto iznad 30%; **Android samo 25–27%** [74][75] | tačno (miješa dvije definicije) | dodati red „Android 25–27%" |
| D7 medijan ~3.5–4%, top 25% ~6–8% | GA 2025: 3.42–3.94% / 7–8%; GA 2026: ispod 4% / P75 6–7% [74][75] | tačno | — |
| D30 medijan ~0.7–0.8% | GA 2026: 0.68–0.79%; P75 1.6–1.8% [74] | tačno | — |
| Sesija: medijan 5–6 min, top 8–9 min | GA 2026 (podaci 2025): 3.1–3.5 min, P75 ~5.2 min [74] | zastarjelo | ažurirati § 2 na GA 2026 |
| Cilj D1 ≥ 28% | iznad Android gornje četvrtine (25–27%) i tier-1 Android hypercasual/action (23–26%); u rasponu puzzle igara (29–32%) [75][76] | ambiciozno | „dobro" 25–28%, „odlično" ≥ 30%; mjeriti na tier-1 kohorti |
| Cilj D7 ≥ 7% | granica GA P75 (6–7%); runner kohorte 5–6.5%; puzzle 11–14% [74][76] | ambiciozno, ali realno | zadržati |
| Cilj D30 ≥ 2% | iznad GA P75 (1.6–1.8%); medijan Sjeverne Amerike 1.18%; lideri 5.9–7.5% [74][79]. Naš sadržaj angažovanim igračima traje 3–4 sedmice | ambiciozno | „dobro" ≥ 1.2%, „odlično" ≥ 2% |
| Stop D1 < 20% | GA medijan ~22%; Južna Amerika 20.1%, Azija 17.5% [74] | oprezno i razumno | provjeravati na **tier-1 kohorti** (Aptabase daje zemlju iz IP-a), ne na globalnom miksu, jer IN/BR mogu lažno okinuti signal |
| Stop D7 < 3% | GA P50 ispod 4%, P25 1.67–1.94%; Azija 2.68% [74] | oprezno i razumno | isto: po zemlji |
| ARPDAU $0.03–0.15 | IAA casual $0.01–0.05; naš model $0.01–0.02 globalno, $0.02–0.06 tier-1 [88]; $0.15 pripada hybrid igrama s IAP-om | **optimistično** | planirati **$0.01–0.03**, gornja granica $0.05 |
| Realni scenarij u troskovi-launcha: 3–8 IAP kupovina mjesečno (~$15–35) | v1 **nema IAP-a** (Pillar 2) | zastarjelo | izbaciti IAP iz modela |
| Mjesec 1: 400–1 500 organskih instalacija | procjena 300–3 000 uz redovan rad, 50–300 bez njega; samo pojedinačni primjeri [69][70] | nema podataka za provjeru; prihvatljivo | dodati pesimistični slučaj 50–300 ako marketing izostane |
| 25–60 DAU | power-law kriva kroz GA medijan i cilj: 400 instalacija/mj → ~23–29 prosječnih DAU; 1 500 → ~86–108 DAU (procjena) | dosljedno za 400–800 instalacija; **oprezno** na gornjem kraju | 25–60 DAU ≈ 400–800 instalacija; 1 500 instalacija ≈ 90–110 DAU |
| Prihod u mjesecu 1 (posljedica) | 25–60 DAU × $0.01–0.05 ≈ $0.25–3/dan ≈ **$8–90/mj**; s ARPDAU iz plana bilo bi $23–270 (procjena) | — | računati sa $8–90 |
| Prvih ~100 USD neto za 2–4 mjeseca | 25–60 DAU × $0.01–0.03 = $0.25–1.80/dan → 55–400 dana; od januara eCPM −20–40% [83]; AdMob isplata tek od praga (~100 USD po troskovi-launcha) | **optimistično** | **4–8 mjeseci** (procjena); 2–4 samo uz ≥ 60–80 DAU s puno tier-1 igrača |
| Test kampanja €50–100 u fazi 2, ~300+ instalacija, D1 ±5%, D7 ±3% | Google traži dnevni budžet ≥ 50× ciljanog CPI-ja, ~100 konverzija i 7–14 dana učenja [60][61][62]. U jeftinim zemljama (€0.10–0.30) to je 300–1 000 instalacija, u tier-1 samo 20–30 (procjena). Na 300 instalacija: D1 ±5 pp, D7 ±2.5 pp (95%, naša računica) | tačno kao **proba retencije**, ne za rast ni za provjeru ASO-a | pokrenuti tek uz organski D1 ≥ ~25% i D7 ≥ ~5%; zemlje s engleskim i niskim CPI-jem (PH, MY; procjena) |
| Plaćeni UA kao kanal rasta | US CPI $1.5–4.8 [76] prema ~$0.55 prihoda od reklama po igraču za 90 dana [88], a naše opterećenje reklamama je manje od prosjeka | ne isplati se | samo organski rast; plaćeni UA ponovo razmotriti tek kad izmjerena LTV pređe CPI |

## 6. Zemlje — marketing za engleski tier-1 i sjever Evrope, dostupnost svugdje

Igra je u Play Consoleu dostupna u **svim zemljama** i tako treba ostati, jer organske instalacije ništa ne koštaju. Marketing, klipove, screenshotove i eventualni test treba usmjeriti po prioritetu:

| Prioritet | Zemlje | Zašto | Šta raditi |
|---|---|---|---|
| **A — prvo** | US, UK, CA, AU, NZ, IE | US donosi 28–32% Android prihoda od reklama u igrama, a ~7% Play preuzimanja (sve aplikacije) [12][90]; najviši eCPM [82]; najbolja retencija (D1 u Sjevernoj Americi 23.3%, u Okeaniji 25.6%) [74] | engleski Reddit/TikTok ionako cilja ovdje; tier-1 kohorta je glavni signal retencije |
| **B — uz A, bez lokalizacije** | SE, DK, NO, FI, NL, DE, AT, CH, BE | EF EPI 2026: SE 615 (#1), AT 613, DK 612, DE 611, NL 609, NO 603, BE 597, FI 586 [89]; DE rewarded ~$9–14, tier 2 ~$8 (model) [82] | bez dodatnog troška; prvi lokalizovani store listing je njemački (DE/AT/CH). EF mjeri odrasle, a 13–17-godišnjaci mogu slabije znati engleski |
| C — kasnije, uz lokalizaciju | JP, KR, FR | JP 5% Android prihoda od reklama, rewarded $14.70; KR $22.01; FR $9.58 [12][82] | lokalizacija |
| D — volumen, nizak eCPM, engleski OK | PH, ZA, NG, KE, MY, IN | EF: ZA #14, KE #20, NG #21, MY #23, PH #25 [89][92]; CPI PH $0.09–0.29, IN $0.03–0.10 [76]; eCPM ~$2.50 / $1.10 (model) [82]; D1 medijan u Aziji 17.5% [74] | ostaviti, ne optimizovati. **Jedina korisna namjena:** €50–100 proba retencije (PH/MY, procjena) |
| E — volumen, nizak eCPM, treba lokalizacija | BR, MX, ID, TR, VN | BR 5% i MX 4% Android prihoda od reklama, rewarded ~$3–4 [12][82]; u IN/ID/BR reklame čine 55–70% zarade [2] | PT-BR i ES kasnije |
| — | Rusija | 8–13% Android prihoda od reklama, ali **AdMob nema vlastitu potražnju** [12][82] | irelevantno za igru samo s AdMobom |

**Redoslijed lokalizacije (zaključak iz udjela u prihodu i eCPM-a, nije objavljena ROI studija):** DE → JA → PT-BR → ES → KO → FR → TR [12][82]. Za ads-only igru udio tier-1 igrača je važniji od ukupnog broja instalacija. Organski globalni miks bez fokusa će se nagnuti ka IN/ID/BR, jer Indija donosi 22.1% svih Play preuzimanja [90].

## 7. Plan marketinga — organski, 5–8 sati sedmično, €0–115 za 6 mjeseci

Redoslijed, sati i očekivani rezultati su **naša sinteza** iz pravila platformi i studija slučaja. Nijedan izvor ne mjeri doprinos pojedinih kanala za cozy F2P mobilnu igru bez budžeta. Pravila platformi (rokovi, uslovi) su iz izvora.

**Pre-registracija više nije relevantna:** produkcijski pristup je odobren 2026-12-10 i build 20 izlazi sada. Uz to, nagrada za pre-registraciju traži jednokratni IAP proizvod, a mi ga nemamo [59].

### 7.1 Prije objave / sedmica objave (sada → kraj decembra 2026)

| Aktivnost | Kanal | h/sed. | Novac | Očekivani rezultat (procjena) | Okidač / uslov | Osnova |
|---|---|---|---|---|---|---|
| Završna provjera store stranice: ikona, prva 3 screenshota pokazuju run → merge → cvjetanje i Pipa, video 15–30 s | Play | 1–2 dana jednokratno | €0 | bolja konverzija posjeta u instalacije; tačna brojka nepoznata | prije produkcijskog izdanja; naslov i kratki opis po „Paketu B", tekst i ključne riječi u [[06-production/aso-google-play\|aso-google-play]] | sinteza; konverzija > 54% u primjeru iz 2018 [69] |
| Press kit stranica + pitch u jednom pasusu | GitHub Pages | ~0.5 dana | €0 | preduslov za pitch novinarima i featuring forme | prije prvih pitcheva | sinteza |
| Reddit: normalno učešće prije promocije | Reddit | ~1 | €0 | karma i starost naloga | odmah; r/Android traži nalog star ≥ 3 mjeseca s historijom i detaljan self-post [64] | [63][64] |
| Postovi na dan objave: r/IndieGaming, r/indiegames, r/godot (priča o mobilnoj igri u Godotu), r/AndroidGaming i r/CozyGamers samo ako pravila dozvole | Reddit | 2–3 | €0 | desetine do par stotina instalacija po postu koji prođe; **nema pouzdanog podatka** | pročitati pravila svakog subreddita (tabela 7.4) | [63], sinteza |
| Prijava na Godot showcase | godotengine.org | ~1 | €0 | dugoročna vidljivost (Usagi Shima je dobila članak na dan objave) | poslije objave | [49] |
| Pitch Pocket Gameru; provjeriti jesu li Droid Gamers, Android Police (indie) i YouTube recenzenti mobilnih igara još aktivni | email | ~2 | €0 | 0–1 recenzija; TouchArcade je zatvoren od 2024 | poslije objave | [52][65] |
| Prijatelji i testeri ostave iskrene recenzije, **bez nagrade** | Play | — | €0 | prvih 10–30 ocjena; cilj prosjek ≥ 3.8 | odmah po objavi; nagrađivanje ocjena i recenzija Play politika zabranjuje | prag 3.8 iz featuring formi [55][56] |
| 3–5 kratkih klipova oko objave (merge i kristalno cvijeće, livada prije/poslije, Pip izbjegava prepreke, „solo dev iz BiH, Godot") | TikTok, Shorts, Reels | 3–5 | €0 | stotine do par hiljada pregleda po klipu; konverzija u instalacije **nije objavljena nigdje** | nalozi otvoreni, link na Play u biu | sinteza [53][54][73] |

### 7.2 Prvi mjesec (sedmice 1–4)

| Aktivnost | Kanal | h/sed. | Novac | Očekivani rezultat (procjena) | Okidač / uslov | Osnova |
|---|---|---|---|---|---|---|
| Sedmična rutina (15 min) + popravak lijevka (prva sesija, L10 → L15, tempo reklama) | Play Console, Aptabase, AdMob | 0.5 + razvoj | €0 | D1/D7 po zemlji, ARPDAU, mjesto gdje igrači zapnu | od dana 1 | [[06-production/procjena-igraca\|procjena-igraca]] § 9 |
| **Featuring Nomination** | Play forma | ~3 jednokratno | €0 | šansa za featuring u **februaru – početkom aprila 2027**, bez garancije | ocjena ≥ 3.8; predati **≥ 8 sedmica** prije željenog datuma, a datum mora biti **≤ 120 dana od objave** → predati do ~sredine januara za mart. Forma traži D1/D7/D30, ARPDAU, UA plan, model zarade i pitch deck. ~~Vezati za update (nova sezona / Daily Goals).~~ **Ispravka 2026-12-24:** forma ne prima ažuriranja (*„We do not accept requests for the featuring of title updates via this featuring form"*), pa se prijavljujemo kao **nova igra**, a update (nova sezona / Daily Goals) je samo argument u tekstu. Krajnji rok za april: 2027-02-19 | [55] |
| **Indie Games Corner** | Play forma | ~1 | €0 | featuring 1–2 mjeseca poslije objave ako prođe | tim od 1–15 ljudi, ocjena ≥ 3.8; **za igre nema uslova o regiji**. *Ispravka 2026-12-24:* „10 sedmica" se u formi odnosi na igre koje tek izlaze. Za izdatu igru isticanje dolazi 1–2 mjeseca poslije izdanja (za nas ~17.1.–17.2.2027), pa formu poslati čim je ocjena ≥ 3.8, do ~2027-01-15 | [56] |
| 3–5 klipova sedmično, isti klip na sve tri mreže | TikTok, Shorts, Reels | 3–5 | €0 | lutrija: većina klipova ima malo pregleda; suditi tek poslije 6–8 sedmica | — | sinteza [53][54] |
| Jedan store listing eksperiment (prvo ikona) | Play Console | 0.5 | €0 | spor rezultat zbog malo prometa | kad ima bar par stotina posjeta sedmično (procjena) | sinteza |
| **Google Ads App kampanja €50–100** (proba retencije) | Google Ads | 1–2 | €50–100 | 300–1 000 instalacija u jeftinim zemljama; D1 ±5 pp, D7 ±2.5 pp | **organski D1 ≥ ~25% i D7 ≥ ~5%** (tier-1 kohorta); sedmice 3–6, inače mjesec 2–3; €5–15 dnevno; 7–14 dana ništa ne mijenjati; optimizovati na instalacije, ne na ROAS/CPA | [60][61][62]; procjena |

**Pravila Google Ads za App kampanje (Googleova pravila):** dnevni budžet ≥ 50× ciljanog CPI-ja (Googleov primjer: CPI £2 → £100 dnevno) [60]; ocjenjivati tek poslije ~100 konverzija [61]; učenje traje 7–14 dana, a budžet se mijenja najviše 20% odjednom [62]. Zato je €50–100 **proba, ne kanal rasta**. U tier-1 €100 kupuje 20–30 instalacija, što nije upotrebljiv uzorak (procjena). Igrači iz jeftinih zemalja imaju drugačiju retenciju i eCPM, pa se rezultati ne prenose direktno na tier-1 [74].

### 7.3 Poslije (mjeseci 2–6)

| Aktivnost | Kanal | h/sed. | Novac | Očekivani rezultat (procjena) | Okidač / uslov | Osnova |
|---|---|---|---|---|---|---|
| Promotional content eventi za sezone i livade | Play Console | 1–2 po eventu | €0 | vidljivost na tabovima Games/Offers ako sadržaj prođe ocjenu kvaliteta | 4 široka + 2 ciljana featuring zahtjeva po kvartalu, ali **samo za igre iznad pragova Premium growth tools** (≥ 1,6 M MAU, ≥ $40 000 mjesečno i sl.), pa **mi ne možemo tražiti isticanje** (ispravka 2026-12-24). Kartica se svakako vidi na našem listingu, a uz dobar kvalitet i drugdje. Major update traje fiksno 28 dana; pregled < 24 h, predati ≥ 4 dana prije starta | [57][58] |
| Featuring prozor (ako prođe nominacija ili Indie Corner) | Play | — | €0 | primjer: ~20 000 dnevno par dana, pa ~900 dnevno (jedna igra, stari podatak) | update spreman do datuma; Daily Goals i nova sezona do ~3. sedmice ([[06-production/procjena-igraca\|procjena-igraca]] § 9) | [71] |
| Reddit post uz svaki update ili sezonu | Reddit | ~1 | €0 | mali skokovi | r/IndieGaming najviše 1 post u 2 sedmice | [63] |
| Vlastiti Discord server | Discord | 1–2 | €0 | mjesto za povratne informacije i jezgru igrača | **tek kad postoji publika** (procjena: ≥ ~50–100 DAU ili ponovljeni zahtjevi u recenzijama); do tada Reddit i email | sinteza (mjerljivih podataka nema) |
| Lokalizacija store listinga, prvo DE | Play | 2–4 jednokratno | €0 | bolja vidljivost u DE/AT/CH pretrazi | kad Play pokaže udio zemalja | sinteza [12][89] |
| Cozy showcase (tipa Wholesome Direct) za kasniju iOS/PC verziju | showcase | — | €0 | glavni pokretač Usagi Shime prije objave | rokovi prijave nisu istraženi | [48] |
| Ponoviti Ads test samo ako se retencija popravi; nikad ne skalirati u tier-1 | Google Ads | — | €0–100 | — | izmjerena LTV > CPI | [76][88] |

**Vrijeme i novac ukupno (procjena):**

| Faza | Sati sedmično | Novac |
|---|---|---|
| Prije objave / sedmica objave | 6–10 (jednokratni poslovi + klipovi) | €0 (ikona, feature graphic i screenshotovi su gotovi u `marketing/store/`) |
| Prvi mjesec | 5–8 | €0–100 (Ads test samo ako se ispuni okidač) |
| Mjeseci 2–6 | 4–6 | €0, opcionalno domena ~€10–15/god |
| **6 mjeseci ukupno** | **~5–8 h sedmično (~130–210 h)** | **€0–115, realno €50–100** (Ads proba + eventualno domena) |

### 7.4 Reddit pravila (provjeriti sidebar prije svakog posta)

| Subreddit | Pravilo | Status |
|---|---|---|
| r/IndieGaming | 1 promotivni post u 2 sedmice; po nekim sažecima obavezna oznaka ako je korištena generativna AI | sažeci trećih strana 2026 [63] |
| r/indiegames | obavezan gameplay (slika, GIF, video) i tačan flair; goli linkovi se brišu | treće strane [63] |
| r/playmygame | igra mora biti igriva (trailer se briše); direktan link | treće strane [63] |
| r/Android | samo detaljan self-post, nalog ≥ 3 mjeseca s historijom, obavezno odgovarati u komentarima | wiki preko mirrora, datum nepoznat [64] |
| r/AndroidGaming, r/CozyGamers, r/godot | trenutna pravila **nisu provjerena** (reddit.com se nije mogao učitati) | neprovjereno |
| Cijeli Reddit | „pravilo 10%": promocija najviše ~10% aktivnosti | komentar iz 2016, nije sigurno da važi |

Podataka o tome koliko instalacija donese jedan Reddit post za mobilnu igru **nema**.

## 8. Rizici

| Rizik | Vjerovatnoća | Uticaj | Šta raditi |
|---|---|---|---|
| Niko nas ne nađe (zasićenost: 2% novih u top-300, 377K igara) [9][13] | visoka | visok | featuring forme na vrijeme, klipovi, update za svaku sezonu; ne čekati dan objave |
| ARPDAU niži od plana ($0.01–0.02 umjesto $0.03–0.15) [88] | visoka | srednji | planirati sa $0.01–0.03; fokus na tier-1; kasnije razmotriti AdMob bidding medijaciju |
| Pad eCPM-a od Q4 do Q1 poslije decembarske objave (−20–40%) [83][85] | sigurno | srednji | ne ekstrapolirati decembar; porediti januar s januarom |
| Zabuna oko imena (6+ „Merge Meadow" naslova, Bunny Bloom, Tile Bloom) [35][36][37–40] | srednja | srednji | ime zadržati, ali naslov proširiti po **„Paketu B" iz ASO sesije** („Merge Meadow: Cozy Flower Run", [[06-production/aso-google-play\|aso-google-play]] § ⚠️, § 3.1); prepoznatljiva ikona s Pipom; ljudima uvijek davati direktan link |
| Recenzije o reklamama spuste ocjenu ispod 3.8 (uslov za featuring) [27][29–31] | srednja | visok | interstitial nikad usred runa ni u prvoj sesiji; pratiti recenzije sedmično; ako se pritužbe pojave, ublažiti limit |
| Casual zid na L15–20 ruši D7 ([[06-production/procjena-igraca\|procjena-igraca]] § 7) | visoka | visok | BAL-01 prije featuring prozora; pratiti lijevak `level_10 → level_15` i raspodjelu `lv` |
| Sadržaj angažovanim igračima traje ~3–4 sedmice → D30 | visoka | visok | Daily Goals i nova sezona spremni do ~3. sedmice; Endless cilj |
| AdMob bez medijacije: slabiji fill i eCPM (AdMob 22% tržišta) [12] | srednja | srednji | kad DAU poraste, testirati AdMob bidding s drugim mrežama |
| Merge publika očekuje IAP dubinu i priču [42] | srednja | srednji | ne ciljati merge-2 publiku; pozicija „cozy runner", Bloom Album kao kolekcija |
| Prve recenzije o izgubljenom napretku (česta pritužba u niši) [18][19][23] | niska–srednja | visok | release-check na čistom saveu; brzo odgovarati na recenzije |
| Iscrpljenost solo developera | srednja | visok | ograničiti marketing na 5–8 h sedmično; snimati klipove u serijama |
| BiH nije na listama za Google indie programe (festival Europe 2020 bez BiH; Accelerator bez 2025–2026 kohorte; Fund Africa samo za Subsaharsku Afriku) [66][67][68] | visoka | nizak–srednji | koristiti Featuring Nomination i Indie Corner, koji za igre nemaju uslov o regiji [55][56] |
| Plaćeni UA se ne isplati [76][88] | sigurno | nizak (ako se ne troši) | ne skalirati; €50–100 samo za probu |
| Kopije teme (Bunny Bloom već koristi isti rječnik) [35] | srednja | nizak | brzina updatea, Pip kao zaštitni znak |

## 9. Otvorena pitanja / šta izmjeriti

Šta prve 2–6 sedmice stvarnih podataka (Aptabase u buildu 20, Play Console, AdMob) trebaju potvrditi ili oboriti:

1. **D1 / D7 / D30 po zemlji:** tier-1 kohorta odvojeno od globalnog miksa. Prijatelji i testeri iz regije čine posebnu kohortu i ne treba ih miješati.
2. **Udio tier-1 instalacija** (Play Console po zemljama). On je važniji za prihod od ukupnog broja instalacija.
3. **Stvarni ARPDAU po zemlji** (AdMob) i koliko je decembar iznad januara.
4. **Rewarded po DAU (`pa`) i interstitiali po DAU (`pi`)**: da li je opterećenje reklamama blizu pretpostavke 1–2 + 1–2.
5. **Lijevak:** `tutorial_done` → `first_merge` → `level_10` → `level_15`. Da li casual zid na L15–20 postoji i kod stvarnih igrača?
6. **Minute dnevno (`pm`):** koliki dio igrača igra 25+ min (simulator kaže da su to oni koji ostaju do D30)?
7. **Konverzija store stranice** (posjete → instalacije) i iz kojih pretraga igrači dolaze. Da li fair poruka (bez energije i kupovina) diže konverziju? Odgovor daje store listing eksperiment.
8. **Teme recenzija i prosjek ocjene:** da li smo na ≥ 3.8 do sredine januara (nominacija za mart; krajnji rok ~sredina februara za april)?
9. **Play „Compare to peers":** naša retencija prema peer grupi (casual/arcade, US/UK) zamjenjuje generičke GA brojke u roku od 4–8 sedmica [91].
10. **Da li klipovi i Reddit postovi daju vidljive skokove instalacija** (Play Console po izvoru), ili je vrijeme bolje uložiti u sadržaj.

## 10. Izvori

Play stranice su pročitane 2026-12-10 (US store, bez prijave). Kod „sažetka pretrage" stranica nije otvorena, pa je brojka manje pouzdana.

**Tržište**
1. GameDev Reports — sažetak Sensor Tower „State of Gaming 2026" (2026-03-19): https://gamedevreports.substack.com/p/sensor-tower-state-of-gaming-2026
2. PocketGamer.biz — Sensor Tower H1 2026 (2026-07-30): https://www.pocketgamer.biz/mobile-gaming-iap-dipped-2-as-ad-spend-climbed-in-h1-2026/
3. PocketGamer.biz — Newzoo 2025, CPI po Adjustu (2026-06-19): https://www.pocketgamer.biz/global-games-revenue-surpasses-200bn-for-the-first-time-mobile-generates-113bn/
4. Deconstructor of Fun — State of Mobile 2026 (2026-02-02): https://www.deconstructoroffun.com/blog/2026/2/2/state-of-mobile-2026
5. PocketGamer.biz (Azur Games) — What happened to hypercasual (2026-04-28): https://www.pocketgamer.biz/what-happened-to-hypercasual-the-markets-evolution-over-the-past-year/
6. AppMagic — Casual Games Report H1 2026 (2026-07-23): https://appmagic.rocks/research/casual-report-H12026
7. Mobidictum — sažetak AppMagic casual izvještaja 2025 (2026-02-24): https://mobidictum.com/appmagic-casual-games-report-2025-summary/
8. mobilegamer.biz — najpreuzimanije igre 2025 (2026-01-13): https://mobilegamer.biz/the-top-mobile-game-downloads-of-2025/
9. PocketGamer.biz (Azur Games) — puzzle games rise in 2026 (2026-08-25): https://www.pocketgamer.biz/puzzle-games-rise-as-mobile-genres-compete-for-attention-in-2026/
10. Game World Observer — Sensor Tower, prihod od reklama 2025 (2026-07-06): https://gameworldobserver.com/2026/07/06/in-2025-mobile-game-advertising-revenue-exceeded-12-billion-analytics
11. Deconstructor of Fun — 5 brojki iz Sensor Tower izvještaja o reklamama (2026-08-03): https://www.deconstructoroffun.com/blog/5-numbers-hiding-in-plain-sight-sensor-towers-ad-monetization-report
12. Tenjin — Ad Monetization in Mobile Games 2026 (2026-06-04, ažurirano 2026-10-21): https://tenjin.com/blog/ad-mon-gaming-2026/
13. 42matters — Google Play statistics (ažurirano 2026-12-10): https://42matters.com/google-play-statistics-and-trends
14. AppBrain — broj Android aplikacija i preuzimanja (2026; sažetak pretrage): https://www.appbrain.com/stats/number-of-android-apps
15. Sago — The rise of cozy gaming across borders (2025-09-12): https://sago.com/en/resources/insights/the-rise-of-cozy-gaming-across-borders/
16. GameDev Reports — AppsFlyer State of Mobile Gaming for Marketers 2026 (2026; dijelom sažetak pretrage): https://gamedevreports.substack.com/p/appsflyer-the-state-of-the-mobile
17. Testers Community — average app installs (2026; metodologija neobjavljena): https://www.testerscommunity.com/research/average-app-installs

**Konkurencija (Google Play, provjereno 2026-12-10)**
18. Florescence: Merge Garden: https://play.google.com/store/apps/details?id=com.gamegarden.florescence&hl=en&gl=US
19. Merge Gardens: https://play.google.com/store/apps/details?id=com.futureplay.mergematch&hl=en&gl=US
20. Merge Dragons!: https://play.google.com/store/apps/details?id=com.gramgames.mergedragons&hl=en&gl=US
21. Merge Magic!: https://play.google.com/store/apps/details?id=com.gramgames.mergemagic&hl=en&gl=US
22. Merge Mansion: https://play.google.com/store/apps/details?id=com.everywear.game5&hl=en&gl=US
23. Garden Getaway: https://play.google.com/store/apps/details?id=games.starberry.game4&hl=en&gl=US
24. Tulipella: https://play.google.com/store/apps/details?id=com.firebirdgames.tulipella&hl=en&gl=US
25. Travel Town: https://play.google.com/store/apps/details?id=io.randomco.travel&hl=en&gl=US
26. Gossip Harbor: https://play.google.com/store/apps/details?id=com.mergegames.gossipharbor&hl=en&gl=US
27. Subway Surfers: https://play.google.com/store/apps/details?id=com.kiloo.subwaysurf
28. Talking Tom Gold Run: https://play.google.com/store/apps/details?id=com.outfit7.talkingtomgoldrun
29. Number Master: Run and merge: https://play.google.com/store/apps/details?id=com.kayac.level_up_number
30. Count Masters: https://play.google.com/store/apps/details?id=freeplay.crowdrun.com
31. Mob Control: https://play.google.com/store/apps/details?id=com.vincentb.MobControl
32. Alto's Odyssey: https://play.google.com/store/apps/details?id=com.noodlecake.altosodyssey
33. Usagi Shima: https://play.google.com/store/apps/details?id=com.pank0.usagishima
34. Cats&Soup: https://play.google.com/store/apps/details?id=com.hidea.cat
35. Bunny Bloom: Bunny Run 3D: https://play.google.com/store/apps/details?id=com.svtech.bunnybloom
36. Tile Bloom: https://play.google.com/store/apps/details?id=com.tilebloom.app&hl=en&gl=US
37. Merge Meadows (Doomsday Omen): https://play.google.com/store/apps/details?id=com.msp.mergemeadows&hl=en&gl=US
38. Meadow Merge (Studio Haricot): https://play.google.com/store/apps/details?id=com.studioharicot.meadowmerge&hl=en&gl=US
39. Merge Meadow (Ilham Nurhamzah): https://play.google.com/store/apps/details?id=com.tinyplay.mergemeadow&hl=en&gl=US
40. Play pretrage „merge meadow" i „cozy merge garden" (2026-12-10): https://play.google.com/store/search?q=merge%20meadow&c=apps&hl=en&gl=US · https://play.google.com/store/search?q=cozy%20merge%20garden&c=apps&hl=en&gl=US
41. Play pretrage runner + merge (2026-12-10): https://play.google.com/store/search?q=run%20and%20merge&c=apps&hl=en_US&gl=US · https://play.google.com/store/search?q=merge%20runner&c=apps&hl=en_US&gl=US · https://play.google.com/store/search?q=merge%20flowers%20run&c=apps&hl=en_US&gl=US · https://play.google.com/store/search?q=flower%20garden%20runner&c=apps&hl=en_US&gl=US · https://play.google.com/store/search?q=cozy%20endless%20runner&c=apps&hl=en_US&gl=US · https://play.google.com/store/search?q=bunny%20runner%20cozy&c=apps&hl=en_US&gl=US
42. PocketGamer.biz — relaunch Merge Gardensa (2024-01-10): http://www.pocketgamer.biz/behind-the-scenes-how-our-relaunch-reboot-reignited-merge-gardens/
43. Metacore — Merge Mansion, 5 godina (pročitano 2026-12-10): https://metacoregames.com/press-release/metacore-and-merge-mansion-celebrate-their-5-year-journey/
44. Naavik — Why Travel Town is dominating mobile merge (2024-09-22): https://naavik.co/digest/why-travel-town-is-dominating-mobile-merge/
45. Deconstructor of Fun — Does merge-2 monetize better than match-3 (2026): https://www.deconstructoroffun.com/blog/does-merge-2-monetize-better-than-match-3
46. Udonis — Mob Control, AppMagic podaci (2026-07-02): https://www.blog.udonis.co/mobile-marketing/mobile-games/mob-control
47. Pocket Gamer — Cats & Soup 60M preuzimanja (2024-09-13): https://www.pocketgamer.com/cats-soup/60m-downloads/

**Indie studije slučaja**
48. Wikipedia — Usagi Shima (pročitano 2026-12): https://en.wikipedia.org/wiki/Usagi_Shima
49. Godot showcase — Usagi Shima (2023-09-01): https://godotengine.org/article/godot-showcase-usagi-shima/
50. Google Play editorial — Jess Yu, studio rabbiko: https://play.google.com/store/apps/editorial?id=mc_games_editorialevergreen_indiedev_interviewseries_jessyu_studiorabbiko_fcp
51. TikTok @__pank0 — pre-registracija (2023-08): https://www.tiktok.com/@__pank0/video/7270859143567772960
52. Pocket Gamer — Usagi Shima recenzija (2023): https://www.pocketgamer.com/usagi-shima/review/
53. PocketGamer.biz — Retro Bowl (2021-10): https://www.pocketgamer.biz/news/77425/uk-based-new-star-games-takes-us-by-storm-with-retro-bowl/
54. Gamigion — Level Devil, 35M bez UA (2025-11-20 po listingu; godina nije na stranici): https://www.gamigion.com/solo-dev-game-level-devil-reaches-35m-downloads-with-no-ua/

**Marketing i Google Play programi**
55. Google Play — Featuring Nomination forma (pročitano 2026-12-10, ponovo 2026-12-24): https://support.google.com/googleplay/contact/featuring_review?hl=en
56. Google Play — Indie Games Corner zahtjev (pročitano 2026-12-10, ponovo 2026-12-24): https://support.google.com/googleplay/contact/indie_corners?hl=en
57. Play Console Help — featuring za promotional content (pročitano 2026-12-10, ponovo 2026-12-24): https://support.google.com/googleplay/android-developer/answer/12932541 · pragovi: https://google.play/business/guides/premium-growth-tools/
58. Play Console Help — promotional content (2026): https://support.google.com/googleplay/android-developer/answer/12932123
59. Play Console Help — pre-registracija (pročitano 2026-12-10): https://support.google.com/googleplay/android-developer/answer/9084187
60. Google Ads Help — best practices za App kampanje (sažetak pretrage): https://support.google.com/google-ads/answer/14104492?hl=en
61. Google Ads Help — ocjena učinka, 100 konverzija (sažetak pretrage): https://support.google.com/google-ads/answer/7130502?hl=en
62. Google — App campaign for installs checklist, PDF (sažetak pretrage): https://services.google.com/fh/files/misc/app_campaign_for_installs_checklist.pdf
63. Reddit pravila, sažeci trećih strana (2026): https://subriff.com/guides/best-subreddits-for-indie-game-promotion · https://www.threadotter.com/subreddit-rules/indiegames · https://www.steampageanalyzer.com/blog/reddit-indie-game-marketing
64. r/Android wiki preko mirrora (datum nepoznat): https://axebps-redlib.hf.space/r/Android/wiki/rulesandregs
65. TouchArcade — zatvaranje (2024-09): https://toucharcade.com/2024/09/24/toucharcade-is-shutting-down/
66. Android Developers Blog — finalisti Indie Games Festivala 2020 (lista zemalja): https://android-developers.googleblog.com/2020/03/meet-finalists-of-google-play-indie.html?hl=en
67. Android Developers Blog — Indie Games Accelerator, generacija 2024 (2024-03): https://android-developers.googleblog.com/2024/03/meet-class-of-2024-for-google-play-indie-games-accelerator.html?hl=es_VE
68. Android Developers — Indie Games Fund Africa (2026-07): https://developer.android.com/blog/posts/google-play-launches-the-first-indie-games-fund-in-africa
69. Game Developer — Google Play open beta, Cats vs Pigs (2018): https://gamedeveloper.com/business/google-play-open-beta-a-way-for-a-mobile-indie-to-get-thousands-of-organic-installs
70. Game Developer — postmortem marketinga Planet Landera (~2015, godina neprovjerena): https://www.gamedeveloper.com/business/marketing-my-latest-mobile-game-postmortem-of-the-first-month
71. Game Developer — Battlestation: First Contact na featuringu (godina neprovjerena; sažetak pretrage): https://gamedeveloper.com/business/google-featured-our-indie-android-game-how-battlestation-first-contact-got-a-nice-boost-of-downloads-
72. DEV Community — Flutter igra, 700 preuzimanja (datum neprovjeren): https://dev.to/iamvaar/here-is-how-i-scaled-my-flutter-game-to-700-downloads-in-4-months-purely-with-organic-marketing-pjo
73. Trapster — TikTok for game developers (PC primjeri; sažetak pretrage): https://www.trapster.gg/blog/tiktok-for-game-developers

**Benchmarki i zemlje**
74. GameAnalytics — 2026 Mobile & PC Gaming Benchmarks (podaci 2025): https://www.gameanalytics.com/reports/2026-mobile-pc-gaming-benchmarks
75. GameDev Reports — sažetak GameAnalytics benchmarka 2025 (2025-02; podaci 2024): https://gamedevreports.substack.com/p/gameanalytics-mobile-gaming-benchmarks
76. AppsFlyer — Gaming App Benchmarks Q3 2026 (2026-11-05): https://www.appsflyer.com/?p=549948
77. GameDev Reports — Adjust Gaming App Insights 2026: https://gamedevreports.substack.com/p/adjust-gaming-app-insights-report
78. GameDev Reports — Adjust Mobile Games Insights 2025: https://gamedevreports.substack.com/p/adjust-mobile-games-insights-report
79. Innovecs Games — retention benchmarks 2026 (Sensor Tower top 25): https://www.innovecsgames.com/blog/mobile-game-retention-benchmarks/
80. Liftoff — 2025 Casual Gaming Apps Report: https://liftoff.ai/2025-casual-gaming-apps-report/
81. Playio — Mobile Game CPI Benchmarks 2026: https://blog.playio.co/mobile-game-cpi-benchmarks-2026
82. AppAdRevenue — eCPM po zemljama (Tenjin/CAS Q2 2024 + AdMob model, jun 2026): https://www.appadrevenue.com/guides/mobile-ad-ecpm-by-country
83. Playio — eCPM benchmarks 2026 (Appodeal Q4 2024, sezonalnost): https://blog.playio.co/mobile-game-ecpm-benchmarks-2026
84. Mistplay (ex-MAF.ad) — Mobile ads eCPM (Appodeal Q4 2024): https://business.mistplay.com/resources/mobile-ads-ecpm/
85. Bidlogic — eCPM u Q4 2025 (2026-01-30): https://bidlogic.io/2026/01/30/what-happened-to-mobile-app-ecpms-in-q4-2025/
86. TopOn — Global Mobile Games Monetization Report H1 2025 (sažetak pretrage): https://mores.toponad.com/reports/TopOn%20Global%20Mobile%20Games%20Monetization%20Report%20_%202025%20H1.pdf
87. AdMob studije slučaja — Sonat; Playdots: https://admob.google.com/home/resources/sonat-boosts-user-experience-and-ecpm-with-admob-mediation/ · https://admob.google.co.in/home/resources/playdots-inc-sees-28-percent-ad-revenue-uplift-with-admob-mediation/
88. Playio — ARPDAU benchmarks (Game Growth Advisor; AppsFlyer D90; 2026-09): https://blog.playio.co/arpdau-benchmarks-mobile-games
89. EF EPI 2026 (2026-11-18): https://www.ef.com/wwen/epi/
90. AppTweak — preuzimanja aplikacija po zemljama 2025 (sve aplikacije): https://www.apptweak.com/en/reports/app-downloads-by-country
91. Play Console Help — poređenje s peer grupom: https://support.google.com/googleplay/android-developer/answer/10771707
92. EF EPI 2026 — Filipini (fact sheet): https://www.ef.com/assetscdn/cefcom-epi-site/fact-sheets/2026/ef-epi-fact-sheet-philippines-english.pdf

**Interni dokumenti (samo čitani):** [[06-production/procjena-igraca|procjena-igraca]] (benchmarki, ciljevi, stop signali, simulator sadržaja, Aptabase) · [[06-production/troskovi-launcha|troskovi-launcha]] (ARPDAU $0.03–0.15, scenariji, ~100 USD, €50–100 test).
