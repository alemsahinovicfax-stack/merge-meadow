---
type: produkcija
status: aktivan
milestone: M6
tags: [produkcija, scope]
povezano:
  - CHECKPOINT
  - gdd-overview
  - verzije-nakon-launcha
ai_sažetak: "v1 IN/OUT scope za solo deva; scope guard referenca za agenta."
---

# Scope i granice

## Sažetak

v1 **launch** scope za Merge Meadow — dovoljno za monetizaciju, realan za solo studenta (~5–8 h/tj., 4–6 mj.). **v1 izlazi samo s reklamama** (odluka 2026-10-26: BiH nije Google Play merchant zemlja) — ono što se planiralo za pravi novac kupuje se coinima iz igre; IAP se vraća kad se riješi merchant.

## v1 launch — IN scope ✅

### Core gameplay
- Lane run — swipe, skupljanje orbova, prepreke; **20 levela po sezoni** koji rastu do levela 20 (duži 60 → 120 s, brži, više prepreka, od levela 6 parovi prepreka, više plijena), level N iste težine u svakoj sezoni — balans ciklus 1, 2026-10-21 na zahtjev, [[../02-design/balans-ciklus-1-izvjestaj|balans-ciklus-1-izvjestaj]]
- Endless mode po sezoni — bez tajmera, kreće lagano i stepenicama (10 s od 2026-11-12, na zahtjev; ranije 20 s) postaje teži dok Pip ne padne ili igrač ne izađe; plijen ostaje cijeli; rekord po sezoni; otključava se poslije levela 15 te sezone — 2026-10-21 na zahtjev; izgled (pojasevi težine, najava, par prepreka, cilj na kraju levela, Endless HUD, zaključan / otključan, kraj) u igri 2026-10-22: [[../04-experience/design-drafts/leveli-endless-izvjestaj|leveli-endless-izvjestaj]]
- Ekonomija: sjeme po rijetkosti (★1 često, ★3 rijetko), cijene sezona / nadogradnji / izgleda za coine podignute, magnet max dohvata susjednu stazu; simulator `economy_sim.gd` + lokalna telemetrija runova (debug build) za sljedeći ciklus — 2026-10-21 na zahtjev. ★3 sjeme ×2, ali svaki ★3 tip i dalje rjeđi od svakog ★2 tipa — 2026-10-27 na zahtjev
- Merge kamp — 2→1 merge, min 3 tiera orbova
- FIX-TEL-6 (2026-12-08, na zahtjev): **novi tutorijal / vodič** (GuideOverlay, 15 lekcija: run swipe uživo i prepreka, Home i polje, Level Path, Camp Seeds i Flowers, Arena pour / merge / tiers / Muncher, Journal, Shop); jači Reduce motion (UiMotion); zvuk swipea u runu; safe area kamere; hub bez štekanja poslije runa
- FIX-TEL-7 (2026-12-09, na zahtjev): **berba cvijeća na Home polju** (tap na ★3 = 2 / 3 / 5 coina po rijetkosti, strop 60 / dan, sivi izdanak raste natrag za 1 run ili 2 h po koraku, bez reklama i kupovine — Pillar 2 OK); veća kartica sezone na visokim telefonima + traka stanja; jasnije dugme umjesto „★3 + Back"; novi izgled dnevnog sanduka (samo izgled)
- FIX-TEL-8 (2026-12-09, na zahtjev): **rasipanje nagrade** (kao grm) za svaki pickup u runu i berbu na polju, samo ilustracija bez pilule/diska; **sjeme uz berbu** (šansa + dnevni strop, poštuje korpu, bez reklama i kupovine — Pillar 2 OK); bug sivila ubranog cvijeta; nova ikona dnevnog sanduka; **raritet samo bojom** (plava / ljubičasta / zlatna, bez zvjezdica, tier se ne boji) svuda uključujući Arenu i run; puni redizajn liste boostova i izbora sjemena za korpu; korpa: izabrana vrsta pada ×2 (8f, odluka vlasnika)
- FIX-TEL-9 (2026-12-10, na zahtjev): grm u runu pokazuje stvarnu nagradu (cvijet te vrste viri, 2 cvijeta = 2 sjemena, tačan broj coina) + sezonski izgled; brže skakanje po stazama; polje **bez dnevnih stropova** (coini kad izraste, sjeme 60 % jednom dnevno po cvijetu — Pillar 2 OK) i Pip hoda do cvijeta s perspektivom; boost bez resursa vodi u Camp i pokaže šta fali (nikad u Shop); Camp zaključava cvijeće potrebno za boostove; korpa +10 %; slider zvuka na tap; album bez „T3“
- **Build 22 / 1.0.3 (2026-12-22, na zahtjev poslije probe builda 21 na telefonu, [[plan-build-22a]]):** Shop iz menija otvara Looks; dugme za zvuk u pauzi runa; druga traka u istom potezu traži duži potez; opcija „Tap to move“ (tap lijeva / desna polovina = jedna traka, prekidač u Settings); Camp: rezerva gore, višak dolje, izbor uvijek iz viška, „Sell all“ s ikonom coina; Journal bez skrola do novog cvijeta i **★3 claim tapom na cvijet** (jednokratno 30 / 60 / 120 coina); poruka zaključanog Endlessa iznad Pipa; tačka na Basketu; sve tačke obavijesti iste; pickup u trenutku skupljanja preko Pipa; Revive čisti samo donju polovicu ekrana; **puni redizajn Run HUD-a** (header + bočna traka, isti elementi; traka: Pip skače po kamenovima, cvijet raste kroz faze, ciklus 2 na zahtjev vlasnika) — Pillar 2 OK (claim i Revive bez novih reklama)
- **Build 22 · boost Auto Merge (2026-12-22, na zahtjev vlasnika, spojeno u master 2026-12-23, [[boost-auto-merge]]):** 4. staza boostova po sezoni — svakih 8 / 6 / 4 / 2 s sam spoji jedan nasumičan par istih sjemenki u Areni; cijena kao ostale staze (cvijeće + coini, bez reklama i pravog novca); nikad ne uzima sjemenku u prstu, Nibbs ne jede sjemenku u letu, ne broji combo; Camp čuva cvijeće i za 4. stazu. Pillar 2 OK. Vlasnik 2026-12-23 izabrao **build 22** („ne želim da čekam“); prihvatio da auto spoj ne broji combo i cijenu nivoa 4 (5×★3 + 800 coina). Bug-hunt: 5 grešaka ispravljeno ([[boost-auto-merge-bugovi]]).
- **Build 22 · P11 (2026-12-23, na zahtjev vlasnika poslije probe na laptopu, [[P11-journal-tutorial-sezone]]):** ★3 claim u Journalu sa zvukom i rasipanjem coina kao berba na Homeu; vodič — tap na ono na šta reflektor pokazuje završi korak (bez „OK“ prije cilja), u svim lekcijama; **plijen po sezoni** — Camp, Arena, brojači u headeru, tačke, Sell all, Trade i dnevni poklon vide samo sjeme i cvijeće aktivne sezone (spremište jedno, bez migracije; coini zajednički; otključavanje sljedeće sezone i Loot Burst bez izmjene).
- **Build 22 · P12 (2026-12-23, na zahtjev vlasnika poslije druge probe na laptopu, [[P12-automerge-tekst-tacke]]):** Auto Merge let koji je krenuo se uvijek završi spojem (igrač, Nibbs, pauza i odlazak u Camp ga ne prekidaju; sjemenka u letu se ne hvata); odsječeni repovi slova popravljeni u cijeloj igri; lekcija Basketa tek kad picker ima sjeme; tab Home u donjem meniju dobije tačku dok na Homeu nešto čeka (Basket, Boosts, Gift, berba aktivne sezone, Level Path, Looks), a Journal brojač svjetluca kao tačka. Bez novih mehanika i bez promjene ekonomije.
- **Build 22 · P13 (2026-12-24, na zahtjev vlasnika poslije probe na laptopu, [[P13-pip-automerge-reflektor]]):** Pip na traci napretka u runu i u Garderobi je novi rig u opremljenom skinu, stari jednodijelni crtež obrisan; Auto Merge nikad ne uzima sjemenku iz ruke (par kratko nišani i može se uhvatiti, tada se bira drugi); reflektor vodiča u svim lekcijama ima zaobljene uglove. Bez novih mehanika i bez promjene ekonomije.
- **Build 24 · Arena (2026-12-25, na zahtjev vlasnika — paralelni rad na poboljšanjima, [[06-production/build-24/arena|arena]], [[dizajn-sljedeci-talas]] § 8.9):** sjemenka u prstu se nikad ne jede (ispravka Q11); spas od Nibbsa — sjemenka uhvaćena usred jela ostaje igraču, Nibbs se naduri 0,6 s (C2); kratka vibracija 12 ms kad vučena sjemenka uđe u magnetni krug para, jednom po partneru, najviše 4 u sekundi, poštuje Settings → Vibration (C4); tap na pilulu zaliha `N / 200` / `N / 50` objasni limit runde ili kapiju (C8). Bez nove ekonomije; Auto Merge pravila (build 22 P12–P13) ista. Pillar 2 OK: sve besplatno, bez reklama.
- **Build 24 · Sjemenka sedmice + rijetkost oblikom (2026-12-25, na zahtjev vlasnika — paralelni rad na poboljšanjima, [[06-production/build-24/sjemenka-sedmice|sjemenka-sedmice]], [[06-production/build-24/rijetkost-oblik|rijetkost-oblik]], [[dizajn-sljedeci-talas]] § 8.4 i § 8.10):** po sezoni jedna ★2 / ★3 vrsta sedmice (ISO sedmica) pada ×1,5 u runu (×1,8 s korpom, grm isto); prvi T3 te vrste u Areni → +150 coina jednom sedmično ukupno; naljepnica „This week“ na Homeu, bedževi u Journalu i korpi, statičan odsjaj u runu; bez odbrojavanja, bez reklame i kupovine, propuštena sedmica ništa ne oduzima (E3). Uz boju rijetkosti mali znak oblika (tačka / romb / kristal) na Campu, Journalu, Shopu, popupima, korpi, Level Pathu i Home kartici — ne u Areni i runu; Settings → Gameplay „Rarity shapes“, po defaultu uključeno (K10, Q9). Pillar 2 OK.
- **Build 24 · Iste sjemenke se „pogledaju“ (2026-12-25, na zahtjev vlasnika — paralelni rad na poboljšanjima, [[06-production/build-24/sjemenke-se-gledaju|sjemenke-se-gledaju]], [[dizajn-sljedeci-talas]] § 12.10):** dok igrač drži sjemenku u Areni, do 8 najbližih iste vrste i tiera nagne crtež do ±6° prema njoj (0,2 s), na puštanje se vrate; par Auto Mergea, Nibbsov plijen i sjemenka u letu iz vreće ne; Reduce motion isključuje (C7); FPS A/B s 200 sjemenki prošao 2026-12-29 (medijan Δ −0,02 ms, uslov ≤ +0,3 ms). Pillar 2 OK (samo izgled).
- **Build 24 · Mod za ljevake (2026-12-28, na zahtjev vlasnika — paralelni rad na poboljšanjima, [[06-production/build-24/mod-za-ljevake|mod-za-ljevake]], [[dizajn-sljedeci-talas]] § 12.9):** Settings → Gameplay „Left-handed“ (default off): u runu pauza lijevo, Level · Coin · Seed pomjereni desno, traka napretka zrcalno desno; u Areni Pip i značka Auto Mergea dolje desno (korpa ostaje u sredini). Swipe, tap i staze isti (K11). Pillar 2 OK (samo raspored).
- **Sljedeći build · Tap to move po defaultu (2026-12-31, na zahtjev vlasnika, [[06-production/sljedeci-build/run-tap|run-tap]]):** tap na lijevu / desnu polovinu polja u runu = jedna staza bez uključivanja u Settings (i za postojeće igrače koji prekidač nisu dirali; ručno isključeno ostaje isključeno — zastavica u settings.cfg); dva palca naizmjenično; lekcije kretanja spominju tap i primaju ga van kartice. Swipe isti. Pillar 2 OK (samo kontrola)
- **Build 22 · P15 (2026-12-24, odluka vlasnika, [[P15-azuriranje]]):** ažuriranje s Google Playa (In-App Updates, immediate): kad Play ima noviju verziju, igra na hubu otvori Googleov ekran za ažuriranje; prva 3 dana igrač ga smije zatvoriti, od 3. dana igra je zaključana ekranom „Update needed" dok ne ažurira; bez interneta, bez Playa, sideload ili greška → igra radi normalno. Naš Android plugin (Googleova `app-update` biblioteka), ne tuđi. Pillar 2 OK: nema kupovine ni reklame, samo verzija igre.
- **Sljedeći build (2026-12-31, na zahtjev vlasnika poslije probe na laptopu):** **Mochi izbačen iz igre** (drugi pratilac: kod, podaci, art, testovi i živi dokumenti; save sa „mochi“ prelazi na Pipa); **Looks** u Shopu dobija meni s kategorijama na vrhu taba (bez dugog skrola), a tap na karticu i kupovina moraju raditi mišem i prstom; **ukrasi uz stazu (Trail)** — igrač smije uključiti više ukrasa odjednom, igra ih postavlja nasumičnim redom; neki stari ukrasi izlaze (npr. Mushroom Rings), dolaze ukrasi po sezonama (npr. santa leda u ledenoj sezoni); ko je izbačeni ukras kupio, ne gubi ništa (Pillar 2); **Garderoba** — kompletan redizajn u stilu novog Shopa i Journala (mockup prije koda).
- **Sljedeći build (2026-12-29, na zahtjev vlasnika):** run — „Tap to move“ (tap lijeva / desna polovina = jedna staza, uz swipe) **uključen po defaultu**, i za postojeće igrače koji prekidač nisu dirali; **prilagodljiva težina** — Second wind (pomoć poslije padova na istom levelu) radi od L15, kreće poslije 2–3 pada i stepenicama garantuje prolaz slabom igraču, tiho i besplatno (Pillar 2); **Home lista Boostsa** u novom izgledu Shopa (mockup krug 8 prije koda). **Build 25:** formacije prepreka (unaprijed složeni nizovi prepreka i nagrada) sa lakšim varijantama za igrača kojem ide teško — prvo spec, bez koda.
- **Build 23 · K1 + tehnika (2026-12-24, na zahtjev vlasnika, [[K1-ocjena-i-tehnika]]):** Googleov prozor za ocjenu unutar igre (In-App Review) poslije nagrade na Level Pathu — najviše jednom u 60 dana, nikad prvi dan, nikad poslije poraza, bez nagrade za ocjenu i bez pitanja prije prozora; naš Android plugin (Googleova `review` biblioteka). Save iz novije verzije igre stariji build ne prepisuje (učita, ne snima, kaže „Update"). Dev test-vreća po defaultu isključena. Testovi s mjerenjem vremena čekaju stanje. Pillar 2 OK: nema kupovine ni reklame.
- **Build 23 · G1 Daily Goals (2026-12-24, na zahtjev vlasnika, DG-01, [[daily-goals]]):** 3 dnevna zadatka iz radnji koje igra već ima (run, level, Endless 2 min, coini / sjemenke u runu, berba na polju, spajanje / cvijet / combo u Areni, prodaja viška u Campu) + bonus kad su sva tri gotova; pločica „Goals“ na Home polju ispod Gifta otvara modal; 20 coina po zadatku, bonus 40 coina + 3 sjemenke aktivne sezone (100 / dan); tačka na pločici i tabu Home. Reset u lokalnu ponoć, **bez odbrojavanja, niza i kazne**, nepokupljena nagrada se sama doda sljedeći dan; bez reklama i kupovine — Pillar 2 OK. Tek poslije tutorijala; Arena zadaci tek poslije prvog spoja.
- **Build 23 · G2 / G3 / G4 dnevni pokloni (2026-12-24, na zahtjev vlasnika, [[G2-G4-dnevni-pokloni]]):** dnevni poklon raste kroz **niz od 7 dana** (75 → 150 C, 7. dan rijetko sjeme; propušten dan niz samo zaustavi, poslije 7. dana opet dan 1; „Tomorrow: Day N“ umjesto odbrojavanja); **„Pip te čeka“** — poslije 3+ dana pauze Pip na Home polju drži zlatni poklon (150 C + 6 rijetkih sjemena, jednom po pauzi, ne ističe, prozor „Welcome back!“); **Pipov mali dnevni poklon** — prvi tap na Pipa u danu daje 20 C + 1 sjeme (oblačić s kutijom iznad Pipa, tačka na tabu Home). Sve besplatno, bez reklama, bez odbrojavanja i isteka — Pillar 2 OK; odsustvo se ne isplati više od igranja svaki dan.
- **Build 23 · male stavke (2026-12-24, na zahtjev vlasnika, [[male-stavke]]):** B9 „New seed!“ u runu kad prvi put pokupiš vrstu sjemenke; F4 coini u headeru se odbroje naviše (Reduce motion: skok); C3 tačka na tabu Arena dok aktivna sezona ima ≥ 50 sjemenki za spajanje (sistem P12); B15 Endless ciljevi 1:00–5:00 po sezoni, jednokratno 50 / 100 / 150 / 250 / 400 coina, i sljedeći cilj na završenom Level Pathu. Pillar 2 OK: bez reklama, roka i niza; Double ne udvostručuje cilj.
- **Build 23 · E1 + D3 (2026-12-24, na zahtjev vlasnika, [[ember-fen-trofej]]):** **Ember Fen** izlazi kao 8. sezona: tema za 10000 coina kao ostale tri, osma po redu, lokot i „Coming soon" skinuti. **Sezonski trofej:** kad izraste svih 13 mjesta na polju sezone, na polju se pojavi vijenac. Jedan tap daje 300 coina, jednom po sezoni, a vijenac ostaje zauvijek. Bez tajmera, reklama i pravog novca — Pillar 2 OK.
- **Build 24 · G5 Pipovi podsjetnici (2026-12-25, na zahtjev vlasnika, [[notifikacije]]):** lokalne notifikacije **samo uz pristanak** (isključene dok igrač ne kaže „Yes, please“ ili ih ne uključi u Settings); **najviše 1 dnevno**, **nikad na dan kad je igrao** (zakazuje se pri izlasku za sutra 18:00 i 3. dan 18:00; ulazak u igru sve briše); topao ton bez pritiska („Pip saved you a gift“ / „Your flowers are ready“ / „Pip is waiting for you“, bez brojeva, isteka i niza); pitanje „Little reminders?“ jednom, poslije zatvorenog dnevnog poklona, ne na dan prvog pokretanja; Android 13+ dozvola `POST_NOTIFICATIONS` samo poslije „Yes, please“, odbijanje se poštuje (igra više sama ne pita); prekidač Reminders u Settings (samo na Androidu). Naš Android plugin `MeadowNotify` (AndroidX WorkManager 2.7.0 — ista verzija koju AdMob već nosi — i NotificationCompat), ništa se ne šalje s uređaja. Pillar 2 OK: nema nagrade za dolazak na notifikaciju, nema FOMO-a.
- **Build 24 · run (2026-12-25, na zahtjev vlasnika — neprekidan rad, [[run]] u build-24):** zlatni grm (sigurno jedan po levelu na 25–50 %, Endless prvi na 45 s pa svakih 60 s; najrjeđe otključano sjeme sezone + 5 coina), kombo grmova (×1,5 coina od drugog grma zaredom, naljepnice Bush ×2 / ×3), „Close!“ za tijesno izbjegavanje sa zabrinutim malim Pipom na traci i „Basket ×3!“ kad korpa pogodi 3× zaredom. Pillar 2 OK: bez reklama i kupovine; Close! i korpa bez nagrade (ne isplati se riskirati); brojke iz simulacije (dizajn-sljedeci-talas § 11). Drugi talas (2026-12-28, ista grana): korpa na Pipovim leđima (#14, samo izgled), let cvjetića i coina pri nadogradnji boosta (#17, Reduce motion bez leta) i Endless Calm / Brisk (#18): uz rekord ≥ 4:00 izbor starta od 2:00. Pillar 2 OK: Calm je default, Brisk nije brži put do nagrade (isti plijen po pickupu, polje broji stvarno vrijeme), bez pritiska.
- **Build 24 · Journal detalj i sezona spremna (2026-12-25, na zahtjev vlasnika — top 10 #6 i #8 iz [[dizajn-sljedeci-talas]], [[journal-sezona]]):** detalj cvijeta u Journalu (slika najvišeg tiera, T1–T3, ime, rijetkost, sezona, jedna rečenica, „Grown“ i „Found in“); tagline sezone u Journalu (zalijepljeno zaglavlje) i na Home polju; nova druga rečenica uvoda vodiča; sezona spremna — tačka na tabu Home i kartici sezone (Home i Camp), mint kvačica u ispunjenom uslovu, poruka jednom po sezoni. Samo prikaz: bez nove mehanike, bez promjene ekonomije i cijena; plaćene teme ne dobijaju tačku. Pillar 2 OK.
- **Build 24 · Pip živi na polju (2026-12-25, na zahtjev vlasnika — top 10 #5 iz [[dizajn-sljedeci-talas]] § 8.5, [[pip-polje]]):** idle varijante, kihanje poslije njuškanja, divljenje cvijetu koji izraste i 2 sezonske interakcije po sezoni s rekvizitom na Home polju, sve iz postojećih podataka (`behaviors.json`, `animations.json`, `rig.json`), bez novog arta. Tap i poklon prekidaju odmah. Reduce motion: samo izraz lica, a na tap Pip klizi do cvijeta bez skakutanja (Q3). Samo prikaz: bez nagrada, bez promjene ekonomije. Pillar 2 OK.
- **Build 24 · Pip drži najbolji plijen (2026-12-25, na zahtjev vlasnika — #15 iz [[dizajn-sljedeci-talas]] § 12.5, [[pip-plijen-motivi]]):** poslije runa Pip na Home polju 20 s drži najrjeđe sjeme iz plijena u skupljenim šapama; tap pokaže „Best find: … ×N“. Isti FSM kao § 8.5, G4 poklon ima prednost. Samo prikaz: sjeme je već u vreći, ništa se ne dodaje ni ne oduzima. Pillar 2 OK.
- **Build 24 · Motivi plaćenih tema (2026-12-28, na zahtjev vlasnika — #16 iz [[dizajn-sljedeci-talas]] § 12.6, [[pip-plijen-motivi]]):** mali statičan medaljon teme (polumjesec, školjka, zvijezda padalica; žar kad Ember Fen izađe) na Home kartici, Camp kartici, u Journal zaglavlju i na naslovu ekrana plijena. Jedan novi SVG (polumjesec). Znak teme, ne nagrada: vidi se i na nekupljenoj temi, ništa ne otključava. Pillar 2 OK.
- Build 21 sitnice (2026-12-17, na zahtjev): **jedan ekran pri pokretanju** (krem + 3D značka do učitavanja, bez tamnog ekrana); **★3 cvijet spreman za berbu** na Home polju ima sjaj koji diše, iskrice i kratku igru svakih ~4 s (Reduce motion: mirna slika); dugme poslije pređenog runa **„Next level“**, poslije zadnjeg levela sezone **„Play again“** — samo izgled i tekst, Pillar 2 OK
- **Build 21 dodaci (2026-12-21, na zahtjev, [[plan-build-21]]):** detaljan pregled i kritika **tutorijala** s prepravkama (Muncher u Areni miruje dok se ne spoji prvo sjeme; tutorijal prilagođen novom Campu i novim opcijama); **izbačena 2 Practice runa** — tutorijal kreće od Levela 1; **težina Levela 1 = stari Level 5**, leveli 1–15 preraspoređeni, 16+ i Endless isti. Marketing: promotivni plakat A5 s QR kodom na Play (dva na A4), `marketing/poster/`.
- FIX-TEL-10 (2026-12-17, na zahtjev, **implementacija od 2026-12-21 kroz [[plan-build-21]]**, [[plan-fix-tel-10|plan]]): polje raste samo od **pređenog levela ili 2+ min Endlessa** (2 takva runa = cvijet; zatvara „pogini na prvoj prepreci“); Camp **Flowers podijeljen na Recommended / Not recommended to sell**, Seeds jedna lista „Not recommended to sell“, **crvena tačka + svjetlucanje** na tabu Flowers i tačka na Campu u donjem meniju; run: **druga staza u istom smjeru uz malo povlačenja**, i dalje staza po stazu; (2026-12-18) **reklame** — ponovni pokušaj pristanka i učitavanja, živo dugme „No ad now“, dijagnostika i Aptabase razlog, filter reklama `G` → `PG` (odluka vlasnika 2026-12-18, uz izmjenu politike privatnosti); **berba na polju glatko** (siv izdanak odmah, bez trzanja kod brzog tapkanja); (2026-12-18, iz [[analiza-poslije-builda-21|analize]]) **10f** hitne tehničke popravke — aplikacija se prijavljuje kao igra, rupa u snimanju savea, pokvaren save ne šuti, Auto Backup, dev skripte van Play paketa, simboli za rušenja, testovi neovisni o saveu — i **10g** brze dorade — Mochi se opet bira, Pip reaguje na tap na polju, dugme Rate, Sell all extra, Pip u Areni gleda sjemenku, Ormar → Shop, ime i država u politici privatnosti — Pillar 2 OK (rewarded ostaje izbor igrača)
- **Build 24 · H3 kozmetika paket 2 (2026-12-25, na zahtjev vlasnika, [[kozmetika-2]]):** 10 novih izgleda **samo za coine** (zbir 23 100 C): 4 sezonska Pip skina (Frost, Lantern, Acorn — 2500 C; Honey — 3000 C) i Gardener Pip s vlastitim šeširom, keceljom i kantom (6000 C), svaki s pozom i potpisnom animacijom u pregledu; 3 nijanse livade (Moonbeam, Peach Haze, Mint Morning); 2 okvira Albuma (Pressed Petals, Night Sky) s ukrasima u uglovima. Shop: oznaka NEW na novim karticama, tačka na tabu Looks i na Shop tabu huba dok nisu viđene (opcioni save ključ `looks_seen`). Prva verzija arta je naša (SVG, generator), Claude Design je može zamijeniti. Ništa ne daje prednost u igri — Pillar 2 OK
- **Build 24 · kozmetika paket 3 — slot Trail (2026-12-25, na zahtjev vlasnika, [[kozmetika-3]]):** 6 ukrasa pored staze **samo za coine** (zbir 14 500 C): Flower Arches 1500, Paper Lanterns 2000, Little Windmills 2000, Mushroom Rings 2500, Bunting Flags 2500, Crystal Posts 4000. U runu uvijek uz desni rub (lijevo je traka napretka), najviše jedan na ekranu, razmak po pređenom putu, bez sudara i nagrade, najviše jedan pokretni dio (Reduce motion = mirno). Shop · Looks sekcija Trail (NEW i tačka kao paket 2), Ormar 4. tab, pregled `trail`; save i analitika bez novog ključa. Prva verzija arta je SVG iz generatora, Claude Design je može zamijeniti. Pillar 2: samo izgled. **OUT:** ukras lijevo ili na stazi, više pokretnih dijelova, čestice, shader, zvuk, 8 sezonskih verzija, ukras koji daje ikakvu prednost.
- **Build 22 i dalje** (2026-12-18, zabilježeno na zahtjev vlasnika, **nije u scopeu dok se ne odobri po buildu**, [[plan-build-22|plan]]): build 22 Daily Goals, prozor za ocjenu, niz dana, poklon za povratak, Endless cilj, nova rewarded mjesta (ako reklame stižu), analitika v2; build 23 Ember Fen + store + Featuring; februar medijacija, notifikacije, Zlatni grm, pravi zvukovi; ostalo kasnije ili v2
- FIX-TEL-4 (2026-11-14, na zahtjev): **25 levela po sezoni** (peti pojas Blitz 21–25, level najviše 120 s); pragovi Journey sezona 40 / 45 / 50 ★3; sanduci Level Patha na 5 / 10 / 15 / 20 / 25 daju 10 × prvi ★2, 15 i 20 × drugi ★2, 5 i 10 × ★3 (T3 cvjetovi), coini 200 / 400 / 600 / 1000 / 2000; Endless: korak Pacea × 1,1, spawn × 1,2; Boost dugme u boji tiera
- FIX-TEL-3 (2026-11-12, na zahtjev): Journal upisuje ★T1 odmah iz runa, T2 / T3 spajanjem u Areni; Muncher +30 % brzine, zaleđen 1 s; pragovi sezona 30 / 35 / 40 ★3; Boostovi se plaćaju T3 cvjetovima po levelu (5 × prvi ★2, 10 × drugi ★2, 2 × ★3, 5 × ★3) + coini; odlazak s Homea gasi Level Path — [[telefon-playtest-1112b-izvjestaj|telefon-playtest-1112b-izvjestaj]]
- Merge runda (Arena): najviše **200 sjemenki po rundi**, ostatak čeka u vreći (2026-11-12, na zahtjev); run: kontakt glavom Pipa, nalet vjetra ×5 po brzini levela, odbrojavanje 3-2-1 poslije pauze — [[telefon-playtest-1112-izvjestaj|telefon-playtest-1112-izvjestaj]]
- Upgradei: magnet, množitelj (min 4 levela svaki)
- Run: header u jednom redu, vertikalna traka napretka umjesto sekundi, nagradni grm između traka (pokupi se pri promjeni trake) — dodano 2026-10-09 na zahtjev, [[../04-experience/design-drafts/run-hud-v2-cd-brief|run-hud-v2-cd-brief]]
- Run: puni redizajn pickupa (sjemenka i coin na stazi, magnet, dodir sa Pipom, Pip reakcije, let „+1") — samo vizuelno, pravila ista — dodano 2026-10-16 na zahtjev, [[../04-experience/design-drafts/run-pickups-cd-brief|run-pickups-cd-brief]]
- Home: Level Path po sezoni — Play u polju otvara krivudavi putić od 20 levela (Pip na trenutnom), napredak odvojen po sezoni, nagrade na 5/10/15/20 (2/4/6/10 ★3 cvjetova sezone + 200/400/600/1000 coina) claim tapom uz popup — dodano 2026-10-19 na zahtjev, [[../04-experience/design-drafts/level-path-cd-brief|level-path-cd-brief]]
- 2 ljubimca (Pip default + 1 unlock)

### UX / flow
- Splash → tutorial run (prvi launch) → main menu
- Loot ekran: ×2 rewarded, revive rewarded (max 1/run), retry, u kamp
- Kamp: merge, upgrade, daily chest
- Settings ekran (zupčanik u headeru): Music i Sound effects (slider + mute), Vibration, Reduce motion, Restore purchases i Remove Ads status (samo s IAP-om — u v1 ih nema), Privacy choices (pristanak za reklame), Privacy policy, Contact support, Credits, Version; Dev sekcija samo u debug buildu — dodano 2026-10-12 na zahtjev, [[../04-experience/design-drafts/ispravke-settings-cd-brief|ispravke-settings-cd-brief]]
- Classic Pip je pravi skin u Ormaru (besplatan, ne prodaje se); zlatni okvir Albuma radi sa skrolom — 2026-10-12, isti brief
- Camp link kartica: poslije svih besplatnih sezona nudi sljedeću plaćenu (samo cijena — u v1 coin cijena, dva tapa; s IAP-om €), dizajn plaćenih kartica u Season Kit stilu (CD); Home polje sezone pokazuje ukupno uzgojeno ★3; vreća sjemena bez limita; nadogradnje smiju trošiti i ★3 čuvano za sljedeću sezonu — 2026-10-16 na zahtjev, [[../04-experience/design-drafts/ispravke-1016-izvjestaj|ispravke-1016-izvjestaj]]
- Muncher u Areni: novi lik (Nibbs, krtica — u igri 2026-10-14; cutout rig + animacije svih stanja, krtičnjak); pravila ponašanja ostaju — dodano 2026-10-12 na zahtjev, [[../04-experience/design-drafts/muncher-premium-pip-cd-brief|muncher-premium-pip-cd-brief]]
- Premium Pip skin (1 komad): Sir Pip · Meadow Knight (u igri 2026-10-14, SKU `pip_knight`; v1 za coine, s IAP-om prijedlog €3.99) — potpuno drugačiji dizajn i tema, vlastiti dijelovi i animacije, Shop Looks + Ormar; samo kozmetika (Pillar 2) — 2026-10-12, isti brief
- Shop: boosteri (Merge Hint jednokratan, Loot Burst više puta) i teme — Shop v2, 2026-10-02. **v1 (2026-10-26):** tabovi Seasons · Looks · Boosters, sve za coine (dva tapa, „Need N more coins"); tab Support (Remove Ads, Starter Pack 7 dana, Restore) samo s IAP-om
- **Redizajn Shopa i Journala** (vlasnik odobrio mockupe 2026-12-28, ide u **sljedeći build** zajedno s buildom 23, buildom 24 i optimizacijama): Shop › Seasons (3 kartice pune tab, pop-up sezone s poljem, Pipom i binom cvijeta), Looks (traka, Spotlight, filter, mreža, pop-up s Pip binom i snimkom runa, Wear / Take off iz Shopa, nijanse livade ×2), Boosters (sheet sa živim pregledom, Auto Merge za coine) + **Support tab i bez IAP-a** („Not available“, O1), Journal (knjiga s tri taba, Collect N, detalj preko stranice). Pokret i zvuk kao u igri (Z1–Z4, S2 B, L1 A, J3 A, B1 A, P1–P16), FPS pravila iz `fps-budzet-godot.md` § 9. **Nije u ovom buildu:** Golden Album (radi se posljednji), stranice festivala i 9. sezone u Journalu dok nema podataka, ambijent Shopa, paralaksa u Looksu, novi analitički događaji (`look_view`: ne). Plan ugradnje u paketima: [[../04-experience/ui-redesign/plan-ugradnje|plan-ugradnje]]
- **Boosts: 4 traka u Shopu i na Homeu** (vlasnik 2026-12-28, isti build): sheet s pregledom po šablonu Auto Mergea (pozornica u petlji, nivoi 1–4, cijena) dobijaju i Magnet, Twin seeds i Loot Boost, u Shop › Boosters i u Boosts sheetu na Homeu (dugme u ćošku polja); tap na karticu otvara **isti** pop-up na oba mjesta. Kupovina na oba mjesta ide istom funkcijom (isti nivo). Kad fali cvijet ili coini, oba mjesta vode u **Camp** (FIX-TEL-9d), nikad u Shop (Pillar 2). Paket U3b u [[../04-experience/ui-redesign/plan-ugradnje|plan-ugradnje]] § 6.6b; mockup je krug 7 Boosters sesije

### Monetizacija
- AdMob rewarded video (×2 loot, revive)
- Opcionalni interstitial **samo** na loot ekranu (A/B post-launch)
- IAP (kad se vrati merchant): remove ads, starter pack, boosters, teme, premium Pip skin (samo kozmetika, od 2026-10-12)
- **Prekidač za IAP** (2026-10-23, na zahtjev): `MonetizationConfig.IAP_ENABLED`; `true` = kupovine pravim novcem kao do sada ([[play-console-sutra|play-console-sutra]] § 0)
- **v1 samo s reklamama — IAP stvari za coine** (2026-10-26, na zahtjev): `IAP_ENABLED = false`. Teme (Moonlit, Coral, Starfall; Ember tek kad izađe), Sir Pip, Merge Hint i Loot Burst kupuju se coinima kroz isti grant kao IAP (`IAPManager.buy_with_coins`) — Shop, Home · Premium, Camp kartica, Ormar; dva tapa svuda, bez coina „Need N more coins". Remove Ads i Starter Pack se ne nude; Settings bez Purchases; Billing se ne spaja i plugin je isključen (AAB bez dozvole `BILLING`). Kupljeno coinima ostaje i kad se IAP vrati. **2026-10-27 (na zahtjev):** sve plaćene teme 10000 C; ★3 sjeme ×2 u levelima, Endlessu i van runa; redizajn ekrana koje je v1 bez kupovina poremetio (Shop tenda za 3 taba, Home „Free / Premium", coin pilule) ide kroz [[../04-experience/design-drafts/ads-only-cd-brief|ads-only-cd-brief]]. Cijene: [[../02-design/ekonomija-brojevi#Coin cijene bez kupovina (v1, 2026-10-26)|ekonomija-brojevi]], izvještaj [[ads-only-coini-izvjestaj|ads-only-coini-izvjestaj]]
- Offline gameplay; IAP (kad se vrati) zahtijeva mrežu

### Tech
- Godot 4, **Android launch prvo**; iOS export kad se prikupi ~**99 USD** (Apple Developer)
- EN UI copy
- Zvuk cijele igre: SFX za svaki događaj (UI, ekonomija, Arena, muncher, Pip, run, loot) + muzika — hub, Arena i run, haptika uz velike trenutke; privremeno sintetizovano dok ne stigne pravi zvuk — prošireno 2026-10-14 na zahtjev („zvuk za cijelu igru"), [[../04-experience/audio-direction|audio-direction]]
- Muzika po sezoni: svaka od 8 sezona ima svoje tri teme (home / arena / run) u skladu sa sezonom, muzika prati aktivnu sezonu — dodano 2026-10-14 na zahtjev, [[../04-experience/muzika-sezone|muzika-sezone]]
- Flat 2D **flat cartoon** (pastel, soft outline) — bez pixel grida
- Mjerenje igrača (RET-01) — lokalni brojač aktivnosti u saveu (dani 0–30, sesije, vrijeme igre, runovi, napredak, prvi merge; ništa ne šalje, radi i u release buildu) + skriveni ekran „Your stats" (Settings → 5 dodira na verziju, Copy red za kalkulator); simulator trajanja sadržaja u danima (`economy_sim.gd --day-min`, [[../02-design/sadrzaj-trajanje-simulacija|sadrzaj-trajanje-simulacija]]); kalkulator prognoze `scripts/analytics/retention_forecast.py`. Analitika za javni launch: **Aptabase** od builda 20 (odluka vlasnika 2026-12-10; bez ID-a, `day` / `return_dN` / lijevak) — dodano 2026-10-26 na zahtjev, [[procjena-igraca|procjena-igraca]] § 8
- **Build 23 · Analitika v2** (na zahtjev vlasnika 2026-12-24) — dnevni zbir `summary` (coini po izvoru i namjeni, prodaja u Campu, pad / prelaz levela 10–25 za BAL-01, procijenjeni prihod reklama po mjestu iz AdMob paid eventa; zemlja dolazi od Aptabasea), `boost_up`, `season_unlock`, tutorijal T16 (`first_fail`, `guide_skip`, `consent`), događaji o greškama `err_*` (u kodu, **isključeni** dok vlasnik ne objavi novu politiku i Data safety *Crash logs*), čitač Aptabase CSV exporta (`retention_forecast.py aptabase`). Bez ličnih podataka i slobodnog teksta. [[build-23/analitika-v2|analitika-v2]]
- **Build 24 · Težina levela 15–25 (BAL-01, Q14)** (zahtjev 2026-12-25, rad za build 24) — blaža kriva (manje prepreka i parova na L15–25; brzina, trajanje i plijen isti) i „Second wind“ (manje prepreka poslije niza padova zaredom na kamenu na kojem Pip stoji, pilula na uvodu levela). Prekidači u `levels.json` → `"assist"`: **Second wind uključen** od review N-28 (2026-12-29, odluka koordinatora po vlasnikovoj dozvoli — bez njega lagan igrač ne pređe L20), **blaža kriva isključena** dok analitika v2 ne pokaže zid; uputstvo za uključivanje po pragu „padova po prelazu“. Analitika `sw` / `swr` / `swp`, `second_wind`. Pillar 2 OK: pomoć je besplatna i automatska, Revive ostaje opciona reklama. [[build-24/tezina-levela|tezina-levela]]
  - **Adaptivna težina (#411, vlasnik 2026-12-29: „ne želimo nikoga zarobiti … da svi pređu svih 25 levela“; urađeno 2026-12-31 za sljedeći build):** stepenice Second winda su lista u podacima (`second_wind_steps`): 2 / 3 / 5 / 7 padova zaredom → 25 / 45 / 70 / 95 % manje prepreka, od 5 padova bez parova. Zadnja stepenica je mreža: slab igrač (model) prelazi i L25. Prva dva pokušaja na svakom levelu su tabela (dobar igrač ne osjeti razliku). Pilula je tiha: „A gentle breeze helps you“. Besplatno, nikad u prodaji. Stepenica runa se čita izvana (`GameState.second_wind_step_of_run()`) — build 25 formacije. [[build-24/tezina-levela|tezina-levela]] § 10
- **Build 24 · Dva nova rewarded mjesta (J2)** (zahtjev 2026-12-25, rad za build 24; vlasnik traži više zarade od reklama) — „Free coins" u Shopu (40 C po odgledanoj reklami, dnevni limit) i „×2 coins" na sanducima Level Patha (samo coini sanduka). U kodu, **oba prekidača isključena** (`data/ads/rewarded_spots.json`) dok igračeve rewarded reklame ne stižu u ≥ 70 % zahtjeva (novi brojači `q_`/`x_`/`w_`/`o_` po mjestu u `summary`, presuda u `retention_forecast.py aptabase`). Opciono, bez pritiska i odbrojavanja (Pillar 2), isti AdMob unit, bez novih ID-eva. [[build-24/rewarded-mjesta|rewarded-mjesta]]

### Content
- ~~20~~ **25** run levela po sezoni (`levels.json`, ista težina u svakoj sezoni) + Endless rampa (2026-10-21; ranije plan 100 levela) — *Ažurirano 2026-12-25:* 25 od FIX-TEL-4 (2026-11-14), vidi red FIX-TEL-4 gore
- Level generator — **mjesec 2** (post-launch update, ne launch blocker)

## v1 — OUT of scope ❌

| OUT | Razlog |
|-----|--------|
| Multiplayer, leaderboard, cloud save | Server scope + održavanje |
| Priča, cutscene, NPC dijalog | Content pipeline |
| Dark mode, tablet layout | UX scope |
| 3+ ljubimci na launch | Art scope |
| Battle pass, gacha, klanski sustav | Ekonomija scope |
| Lokalizacija (osim EN) | ASO kasnije |
| Energy/stamina koji blokira run | Krši Pillar 2 |
| Pay-to-continue run (IAP) | Krši Pillar 2 |
| 3D grafika | Nepotrebno + teže na slabom laptopu |
| Web build | Nije revenue target |
| Level generator na launch | Mjesec 2 — launch s ~~100~~ 25 levela po sezoni + endless (*ažurirano 2026-12-25*) |
| ~~**SEZ-01 sezone / teme**~~ | ~~v1.1+ (P0 freeze) — nije launch blocker~~ *Ažurirano 2026-12-25:* nije više OUT — sezone su izašle s launchom (build 20). U `seasons.json` je 8 sezona: 7 igrivih (4 besplatne + 3 za coine), Ember Fen „Coming soon" (zaključan u `economy/seasons.gd`) |
| Dijamanti (valuta, rijetki pickup u runu, „+1” pop, ikona) | Izbačeno 2026-10-09 na zahtjev — valuta se nigdje nije trošila. Premium sezone ostaju IAP (zlatni tab / zlatna cijena bez ikone); u v1 se kupuju coinima (2026-10-26) |
| Kupovine pravim novcem u v1 (Remove Ads, Starter Pack, teme, Sir Pip, boosteri) | BiH nije Google Play merchant zemlja (2026-10-26) — vraća se kad se riješi merchant; do tada sve osim Remove Ads / Starter Packa za coine |
| Paketi coina, popusti, tajmeri, „limited" ponude | Krši Pillar 2 — coini se samo zarađuju igranjem |
| Golden Album u redizajnu Shopa / Journala (2026-12-28) | Vlasnik: radi se posljednji, poslije builda s redizajnom; Looks sekcija Album je do tada sakrivena — [[../04-experience/ui-redesign/plan-ugradnje|plan-ugradnje]] § 9 |

## v1.1+ — IN scope ✅ (SEZ-P0, 2026-08-19)

Agent **smije** kodirati SEZ-B…E kao v1.1 track (nakon P0). Nije dio v1 launch IN.

| IN | Napomena |
|----|----------|
| **SEZ-01** | Free linear sezone (coins + T3 check-only) + paid IAP packs; Home Stage + Browser; Unlock sheet na next-free teaser; run spawn/BG hook; Fair F2P (paid = tema, ne snaga) — **isporučeno** |

## Vertical slice (Faza 6–7) — prije punog launcha

Manji scope za **prvi igrivi dokaz** u `game/`:

| Slice IN | Launch IN |
|----------|-----------|
| 1 lane run + osnovni loot ekran | 100 runova |
| Placeholder art | Final **flat cartoon** |
| Kamp merge (1 tier) | Puni merge tree |
| 10 test runova | 100 + endless |
| Android APK test | Android + iOS store |

## Pravilo odlučivanja

Za svaku novu ideju:
1. Podržava li **Pillar 2 (Fair F2P)** i **zaradu** (retention ili ads/IAP)?
2. Može li solo dev završiti u **4–6 mj.**?
3. Ako NE na sva tri → **OUT** ili post-launch → zapiši u [[verzije-nakon-launcha|verzije-nakon-launcha]]
4. Je li u **trenutnom milestoneu**? — vidi tablica ispod

Agent te upozorava — `.cursor/rules/scope-guard.mdc`

## Scope po milestoneu (što smiješ kodirati)

| Milestone | CHECKPOINT | Smiješ | Ne smiješ (agent upozorava) |
|-----------|------------|--------|-----------------------------|
| **M6** | B | Lane run, placeholder loot | Merge, shop, ads, iOS, menu |
| **M7** | C | Cijeli loop, test AdMob, art slice | 100 levela, pun production shop |
| **M8** | D | Launch IN lista | OUT tablica (uklj. sezone na launch) |
| **v1.1+** | — | [[verzije-nakon-launcha|verzije-nakon-launcha]] + **SEZ-01** (B–E) | v2+, battle pass, cloud |

## Kapacitet

| Stavka | Vrijednost |
|--------|------------|
| Tim | Solo dev (student) |
| Sati/tjedno | ~5–8 (varira) |
| Marketing | €50–100 test CPI |
| Dev stroj | Slabiji laptop — Godot odabran zbog toga |

## Otvorena pitanja

- [x] Launch redoslijed — **Android kad max polish; iOS kad ~99 USD** → [[troskovi-launcha|troskovi-launcha]]
- [ ] Točan Android launch datum (TBD — ovisno o fakultetu + D0 polish)
- [ ] Je li 100 runova launch blocker ili 50 + endless za raniji launch?

## Povezano

- [[CHECKPOINT|CHECKPOINT]]
- [[../01-vision/design-pillars|design-pillars]]
- [[../05-technical/engine-odluka|engine-odluka]]
- [[verzije-nakon-launcha|verzije-nakon-launcha]]
