---
type: dizajn
status: draft
milestone: M8
tags: [ui-redesign, journal, mockup]
povezano: [_index, collection_journal, journal-sezona, dizajn-build-25, sezona-9]
ai_sažetak: "Novi Journal (mockup 2026-12-26, čeka odobrenje): knjiga sa stranicom po sezoni + sadržaj + indeks cvjetova; detalj cvijeta, nagrada s letom coina, listanje stranica, čestice po sezoni, okvir mijenja samo papir i ukrase. 4 pitanja za vlasnika."
---

# Novi Journal — mockup

Roditelj: [[04-experience/_index|Iskustvo]] · Spec: `design/ui-redesign/journal/spec.md` · Prototip: `design/ui-redesign/journal/index.html`

## Kako pogledati
- **Prototip:** otvori `design/ui-redesign/journal/index.html` u Edgeu ili Chromeu. Lijevo je panel: igrač (New / Mid / Full), okvir, faza festivala, 20:9 / 16:9, Reduce motion i spisak svih stanja. Na telefonu sve radi tapom i prevlačenjem.
- **Slike:** `design/ui-redesign/journal/png/20x9/` (1080×2400) i `png/16x9/` (1080×1920). Sve na jednoj slici: `png/_pregled_20x9.png`.
- **Video:** `design/ui-redesign/journal/video/` — `detalj-cvijeta`, `uzimanje-nagrade`, `prijelaz-sezona` (MP4 + GIF).

## Šta je novo
1. **Journal je knjiga.** Svaka sezona ima svoju stranicu. Na vrhu su jezičci sezona (boja + ★3 cvijet). Prevuci prstom ili tapni jezičak — stranica se okrene oko hrpta.
2. **Stranica sezone:** mala scena sezone s česticama (latice, snijeg, svici …), „Chapter N" i rečenica sezone. Ispod je traka s imenom, napretkom i dugmetom **Collect** kad nagrade čekaju. Traka se zalijepi pri skrolu.
3. **Cvijeće 3 u redu**, velike kartice. Kad ★3 nagrada čeka, na kartici je zlatno dugme „+60". Neotkriveno = silueta i „???".
4. **Detalj cvijeta:** tap na karticu — cvijet „uleti" u veliki prikaz. Tu su T1 / T2 / T3, Pipova bilješka, koliko si uzgojio, gdje se nalazi i dugme za nagradu. Strelicama ideš na sljedeći cvijet.
5. **Nagrada:** bljesak, coini lete lukom u brojač gore, broj naraste. Coini su tvoji odmah (animacija je samo prikaz).
6. **Seasons** (sadržaj): sve sezone u listi, s napretkom. **Blooms** (indeks): svi cvjetovi, filteri All · Rewards · New · Missing.
7. **Zaključane sezone** pokazuju uslove (★3 i coini). **Teme koje nemaš** imaju samo „See in the Shop".
8. **Festival** ima svoju stranicu: traka nagrada 2 / 4 / 6, datumi kao tekst, „Nothing is lost". Bez odbrojavanja.
9. **Okvir Journala** (Shop) mijenja samo papir, traku oko knjige, pločicu naslova, traku-oznaku i ukrase u uglovima. Scene i cvijeće ostaju iste. Art je iz ui-capture (medaljoni sezona, papir, uglovi, tačkice, okviri detalja). Pressed Petals i Night Sky su gotovi; Golden Album je prvi prijedlog, konačni se radi poslije.
10. **Reduce motion:** stranice se ne okreću (kratko pretapanje), čestice stoje, nagrada je jedan coin kod brojača.

## Popravke iz pregleda builda 24
- **#2** tap na zalijepljeno zaglavlje više ne otvara red ispod — zaglavlje je pravo dugme („Open ›").
- **#6** oznaka sedmice („Week") je na slici cvijeta, ime se ne skraćuje.
- **#7** traka i zaglavlja imaju boju papira okvira.
- **#11b** slike T1–T3 se učitaju kad se detalj otvori, ne na tap.
- **#13** detalj pokriva samo Journal; gornji brojači i donji meni ostaju.

## Skaliranje
Nova sezona = novi jezičak, novi red u sadržaju, novi blok u indeksu. Više cvjetova = još jedan red kartica. Novi event = nova stranica s trakom nagrada. Ništa se ne crta ispočetka.

## Performanse
Sve što se stalno miče (njihanje, sjaj, iskre) ide u shader, kao ★3 sjaj u buildu 22. Procjena za slab telefon: 60 fps na stranici, 50–60 fps tokom okreta stranice (pola sekunde). Detalji i plan po fajlovima: spec § 9–11.

## Pitanja za vlasnika (idem s preporukom ako ne kažeš drugačije)
1. **Tri taba (Album / Seasons / Blooms) ili samo Album + Seasons?** Preporuka: **tri**. Blooms je najbrži put do „koji cvijet mi fali" i do svih nagrada odjednom.
2. **„Collect N" na traci sezone (sve nagrade sezone jednim tapom)?** Preporuka: **da**. Pojedinačni „+60" na kartici ostaje.
3. **Tema koju nemaš: cijena na stranici ili samo „See in the Shop"?** Preporuka: **samo „See in the Shop"** (bez pritiska, Pillar 2). Cijena je u Shopu.
4. **U knjizi prevlačenje lista stranice, ne mijenja tab huba — u redu?** Preporuka: **da**. Tab huba se mijenja donjim menijem; prevlačenje van knjige radi kao danas.

## Pokret, zvuk i FPS

Faza 1 usklađivanja s igrom (2026-12-27): popis svakog pokreta u prototipu, isti tip u kodu igre, zvuk iz `game/data/audio/sounds.json`, FPS mjerenje i ubrzanja. Igra je uzor: tamo gdje se razlikuje, u fazi 2 prototip ide na vrijednost igre (kit `motion.js` / `audio.js`).

### Inventar pokreta

Trajanja su u sekundama. „Igra" = isti tip interakcije u kodu igre.

| Interakcija | Okidač | Prototip: trajanje · krivulja · prebačaj | Petlje / čestice | Reduce motion | Igra | Razlika |
|---|---|---|---|---|---|---|
| Listanje stranice | prevlačenje > 50 px po knjizi | 0,52 · in-out cubic · bez prebačaja; stara stranica se suzi oko hrpta (scaleX 1 → 0), sjena 0,9 → 0, svijetao rub; nova 10 px → 0 | — | pretapanje 0,16 | `SwipePager` (hub): 0,28 · cubic out; RM `UiMotion.dur` → 0,15 | duže i in-out; igra nema okret oko hrpta |
| Kraj knjige | prevlačenje na prvoj / zadnjoj | odskok 14 px, 0,32 (sinus) | — | ništa | `SwipePager`: nema odskoka | igra ne odskače |
| Prelaz sezone (jezičak) | tap na jezičak | traka jezičaka se centrira 0,36 in-out + okret 0,52 | — | pretapanje 0,16, traka skoči | Home: izbor sezone; hub tab | — |
| Tabovi Album / Seasons / Blooms | tap | panel 0,18 · out (quart) · opacity + 6 px | — | odmah | Shop tab `UiShopV2.T_TAB` 0,2 · quint out | RM: igra 55 % trajanja, prototip 0 |
| Filteri (All · Rewards · New · Missing) | tap na čip | pločice se odmah sakriju / pokažu (lista se ne gradi ponovo) | — | isto | Journal igre nema filtere | — |
| Otvaranje detalja | tap na karticu (na puštanje) | zastor 0,22 out; kartica 46 px gore + fade 0,32 · out (quart); slika leti iz kartice 0,34 out; 7 blokova ulaze s razmakom 0,04 (0,24, 10 px) | ambijent 16 čestica, njihanje ±2,6° (3,4 s) + disanje 1,8 % | fade 0,15 | `flower_detail_sheet`: cijeli sheet odozdo 0,32 · cubic out (`UiWardrobe.T_OPEN`), zastor 0,2, `SheetSlide` 2 kadra zagrijavanja; RM bez animacije | igra klizi sheet, prototip diže karticu + let slike; quart vs cubic |
| Zatvaranje detalja | X, zastor, povlačenje dolje > 70 px | slika leti nazad 0,26 in-out; kartica 60 px dolje + fade 0,22 · cubic in | — | fade 0,12 | sheet dolje 0,28 · cubic in (`T_CLOSE`); kratko povlačenje se vrati 0,18 (`T_SNAP`) | prototip nema vraćanje |
| T1 / T2 / T3 u detalju | tap na krug | cvijet nestane 0,12 · cubic in, pa pop 0,28 · back (0,82 → 1, prebačaj ~5 %); nije uzgojen = blijeda silueta | iskre samo kad je T3 uzgojen | zamjena odmah | krugovi tiera u igri nisu dugmad; pop igre `T_POP` 0,22 · back | nov tip |
| Sljedeći / prethodni cvijet | strelica | klizanje 0,3 · in-out, 105 % | — | odmah | nema; najbliže swipe huba 0,28 · cubic out | nov tip |
| Nagrada na kartici (+30) | tap na zlatno dugme | dugme 0,08 (0,93); bljesak 0,26; kartica 1 → 1,06 → 1 (0,34 back); prsten 0,42 (0,5 → 1,6) + 8 iskri 0,46; „+30" se digne 30 px (0,8); 6 coina: lepeza 0,18 (razmak 0,05) pa luk do brojača 0,56 · in-out; brojač 1,22 (0,36); broj skače u 6 koraka; dugme → tačkice (0,16 + 0,3 back) | ≤ 6 coina + 8 iskri | jedan coin kod brojača 0,3; broj odmah | red Journala: krug kristala 1,18 (0,12 quad out → 0,2 back); `JournalClaimFx` prsten + 8 iskri 0,45; `ScatterBurst` ≤ 6 coina: raspršenje 0,16, razmak 0,045, let 0,35 · sine in, luk 140 px, kraj 0,7; čip 1,08 za 0,18; broj se odbroji (`CoinCountUp` 0,25 + 0,1 po desetici, cubic out) | let 0,56 vs 0,35; čip 1,22 vs 1,08; broj skače, u igri se odbroji |
| Collect N (sve nagrade sezone) | dugme na traci sezone | kao nagrada, za svaku karticu s razmakom 0,14; ukupno ≤ 12 coina | ≤ 12 coina | jedan coin po kartici | nema (svaki red posebno) | nov tip |
| Nagrada iz detalja | „Collect N coins" | kao nagrada; prsten i iskre na dugmetu | kao gore | kao gore | kao gore | — |
| NEW oznaka | cvijet nov od prošle posjete | ružičasta oznaka, mirna | — | isto | `NEW_PINK`, mirna | isto |
| Zalijepljeno zaglavlje | skrol | traka sezone (Album) i zaglavlje sezone (Blooms) se zalijepe, traka dobije sjenku 4 px; bez animacije | — | isto | `collection_journal._update_sticky`, bez animacije | isto |
| Nagrada čeka | stanje kartice | sjaj diše 1,6 s (0,45–0,9) + iskre | 1 petlja po kartici | mirna zlatna ivica | `JournalClaimFx` shader: sjaj 1,2 s, iskre 1,6 s, cvijet zatitra svakih 2,4 s (5°, 0,5), oznaka „Tap!" | period 1,6 vs 1,2; nema titranja ni „Tap!" |
| Čestice sezone | stalno | baner 12, detalj 16; 10 vrsta (latice, snijeg, lišće, svici …) | ≤ 16 po platnu | stoje, prozirnost 0,6 | `SeasonAmbient` ≤ 24, jedan draw; RM `set_still` | isto |
| Njihanje kartica i cvijeta u baneru | stalno | kartice ±1,8° (3–3,8 s), baner ±2,6° (3,4 s) | 6–9 petlji na ekranu | stoje | red u igri stoji | preko budžeta § 9 → uklonjeno (vidi FPS) |
| Toast „Not found yet" | strelica na cvijet koji nije nađen | 1,8 (ulaz 0,18, izlaz 0,36) | — | isto | `UiShopV2.T_TOAST` 1,6, ulaz 0,18 | 1,8 vs 1,6 |
| Neotkriven cvijet (???) | tap | sheet odozdo 0,3 out, zastor 0,2; zatvaranje 0,18 in | — | fade 0,15 / odmah | sheet `T_OPEN` 0,32 / `T_CLOSE` 0,28 | malo kraće |
| Pritisak dugmeta | dodir | **nema** (dugmad Journala nemaju pritisak) | — | — | `HubPressable` / `UiShopV2.T_PRESS` 0,08 · linear, 3 px dolje | nedostaje → faza 2 |

### Mapa zvukova

Svaki zvuk već postoji u igri. Nijedan novi nije obavezan.

| Zvuk | Gdje u Journalu | Isto u igri |
|---|---|---|
| `ui_tab` | tabovi Album / Seasons / Blooms; jezičak sezone (preduhitri `ui_swipe`, grupa `nav`) | hub, Shop, Ormar tabovi |
| `ui_swipe` | listanje prstom; sljedeći / prethodni cvijet | swipe huba; izbor sezone na Homeu |
| `ui_tap` | filteri; T1–T3; red u Seasons; „Open" u Blooms; „See in the Shop"; „Unlock on Home" | podrazumijevani zvuk dugmeta |
| — (tiho) | tap na karticu: zvuk daje `ui_open` | red Journala ima `tap_sfx = ""` |
| `ui_open` / `ui_close` | detalj cvijeta; sheet neotkrivenog cvijeta | detalj cvijeta (b24), sheetovi |
| `ui_denied` | strelica na cvijet koji nije nađen (uz toast) | zaključano / nema |
| `seed_pick` + `gift` + vibracija 18 ms | nagrada (+N na kartici, Collect u detalju) | ★3 claim u redu Journala |
| `reward_tick` (lanac) | svaki coin koji uleti u brojač | `ScatterBurst` (berba, claim) |
| `gift` jednom + `reward_tick` po coinu | Collect N (lanac do 12 koraka; `gift` ima cooldown 0,4 s pa se ne ponavlja) | — |
| `discover` | ulazak u Journal kad ima NEW (jednom po posjeti) | isto |
| bez zvuka | zalijepljeno zaglavlje, kraj knjige, skrol, čestice | isto |

Prijedlog, nije obavezno: novi `page_turn` (šuš papira, kategorija `ui`, ~0,3 s) samo ako vlasnik želi da knjiga zvuči kao papir. Preporuka: **ne** — `ui_swipe` je već zvuk izbora sezone na Homeu.

### FPS: kako je mjereno

- Alat: `design/ui-redesign/journal/bench_journal.py`, rezultati u `design/ui-redesign/journal/bench/*.json`. Dijeljeni headless Edge iz kita (lease), ekran 405 × 900 pri DPR 2,667, **živi sat**: URL bez `t`. Kit sa `t` zamrzne sat, pa je prvo mjerenje bilo bez ijedne animacije i bačeno. 10 scena, svaka po 4–4,5 s.
- Po sceni: rAF delte (prosjek, p95, udio kadrova preko 16,7 ms) i posao glavne niti po kadru (JS, stil, layout i lista crtanja).
- **Upareno A/B**: dvije verzije prototipa mjere se naizmjenično u istim minutama (A, B, pa B, A), 3 para po sceni. Laptop je tokom mjerenja bio 100 % zauzet (igra vlasnika, druge sesije), pa je samo upareno poređenje pošteno. Apsolutni brojevi su gori nego na mirnom laptopu.
- Edge radi bez GPU-a: raster (crtanje piksela) ide na CPU. Glavni trošak prototipa nije bio JS (3–15 ms po kadru), nego **ponovno crtanje** svega što se miče, zajedno sa SVG-ovima ispod.
- CPU throttling 4× / 6× (`Emulation.setCPUThrottlingRate`): na ovom laptopu i prazna stranica tada ima p95 100–256 ms, pa sirovi brojevi slabo razdvajaju scene (tabela niže). Zato je dat i **model**: posao glavne niti na 1× puta 4 (6), zaokružen na vsync. Model ne uključuje raster, pa pokazuje samo smjer.
- Zastoj (rAF stane > 1 s, a glavna nit miruje; Edge čeka raster) se ponovi do 2 puta. Ako ostane, piše uz scenu.

### FPS: prije i poslije

**Pravi kadrovi na 1×.** Prosjek / p95 ms · udio kadrova preko 16,7 ms. Omjer = medijana tri para. Glavna nit: prosjek / najduži kadar u ms.

| Scena | prije | poslije | fps (prosjek) | omjer | glavna nit |
|---|---|---|---|---|---|
| Album, mirovanje | 165 / 483 · 72 % | 18 / 17 · 2 % | 6 → 56 | ×0,11 | 4,1 / 40 → 3,2 / 36 |
| Album, skrol | 130 / 600 · 38 % | 17 / 17 · 1 % | 8 → 59 | ×0,11 | 4,1 / 82 → 3,4 / 40 |
| Listanje (4 okreta) | 372 / 756 · 88 % | 27 / 56 · 9 % | 3 → 37 | ×0,07 | 15,6 / 65 → 5,1 / 93 |
| Prelaz sezone (jezičak) | 387 / 922 · 72 % | 22 / 33 · 6 % | 3 → 46 | ×0,09 (zastoj u 1 od 3) | 12,3 / 64 → 5,5 / 106 |
| Tabovi i filteri | 32 / 100 · 9 % | 25 / 22 · 5 % | 31 → 41 | ×0,79 | 2,9 / 226 → 3,4 / 224 |
| Blooms skrol + zaglavlja | 86 / 17 · 1 % | 17 / 17 · 1 % | 12 → 59 | ×0,15 (zastoj u 2 od 3) | 1,1 / 20 → 1,1 / 12 |
| Detalj: otvori, T1–T3, sljedeći, zatvori | 352 / 655 · 97 % | 25 / 33 · 5 % | 3 → 40 | ×0,05 | 12,9 / 45 → 6,4 / 372 |
| Detalj, mirovanje | 166 / 422 · 78 % | 17 / 17 · 0 % | 6 → 60 | ×0,10 | 6,8 / 25 → 4,6 / 37 |
| Let nagrade + Collect | 271 / 628 · 86 % | 29 / 39 · 8 % | 4 → 35 | ×0,11 | 6,9 / 28 → 4,6 / 78 |
| Reduce motion: listanje + nagrada | 27 / 39 · 8 % | 29 / 44 · 9 % | 36 → 35 | ×1,10 | 2,7 / 92 → 4,1 / 82 |

Ukratko: album i detalj u mirovanju idu s ~6 na 55–60 fps, listanje i prelaz sezone s ~3 na 37–46 fps, nagrada s ~4 na ~35 fps. Reduce motion je bio i ostao jeftin (nema petlji), pa je omjer ×1,10 šum; isto vrijedi za Reduce motion i tabove u modelu niže. Najduži pojedinačni kadrovi (gradnja stranice ili detalja, prvi crtež) ostaju i na listi su rizika za Godot. **Blooms skrol: ×0,15 nije pravo ubrzanje.** Zastoj od 4–8 s (Edge rasterizuje 65 složenih SVG cvjetova bez GPU-a) javlja se u obje verzije, u otprilike pola pokušaja; u „prije" su ostala dva takva pokušaja, u „poslije" nijedan. To je trošak prototipa (u Godotu su cvjetovi teksture), vidi rizik 3.

**Model sporijeg CPU-a** (samo glavna nit, p95 ms · udio kadrova preko 16,7 ms, prije → poslije):

| Scena | 4× | 6× |
|---|---|---|
| Album, mirovanje | 39 · 22 % → 33 · 8 % | 56 · 59 % → 44 · 35 % |
| Album, skrol | 33 · 22 % → 33 · 18 % | 50 · 59 % → 44 · 58 % |
| Listanje (4 okreta) | 156 · 72 % → 50 · 26 % | 228 · 81 % → 83 · 50 % |
| Prelaz sezone (jezičak) | 183 · 59 % → 44 · 45 % | 278 · 63 % → 67 · 67 % |
| Tabovi i filteri | 33 · 7 % → 39 · 10 % | 50 · 11 % → 50 · 17 % |
| Blooms skrol + zaglavlja | 17 · 1 % → 17 · 1 % | 17 · 4 % → 17 · 3 % |
| Detalj: otvori, T1–T3, sljedeći, zatvori | 133 · 94 % → 56 · 45 % | 200 · 97 % → 78 · 87 % |
| Detalj, mirovanje | 61 · 74 % → 44 · 36 % | 89 · 100 % → 61 · 91 % |
| Let nagrade + Collect | 89 · 54 % → 50 · 29 % | 133 · 85 % → 78 · 61 % |
| Reduce motion: listanje + nagrada | 44 · 11 % → 61 · 22 % | 67 · 17 % → 83 · 33 % |

**Sirovi CPU throttling, upareno** (2 para po sceni; prosjek / p95 ms · udio kadrova preko 16,7 ms, prije → poslije). Prazna stranica je pod koji pravi sam throttling na ovom laptopu.

| Scena | 4× | 6× |
|---|---|---|
| Prazna stranica (pod mjerenja) | 24 / 67 · 8 % → 27 / 100 · 12 % (×1,13) | 34 / 167 · 13 % → 31 / 142 · 12 % (×0,92) |
| Album, mirovanje | 85 / 250 · 73 % → 25 / 83 · 7 % (×0,29) | 81 / 258 · 58 % → 35 / 167 · 12 % (×0,45) |
| Listanje (4 okreta) | 178 / 442 · 91 % → 29 / 108 · 13 % (×0,17) | 153 / 517 · 78 % → 57 / 308 · 27 % (×0,41) |
| Detalj: otvori, T1–T3, sljedeći, zatvori | 134 / 325 · 84 % → 25 / 67 · 8 % (×0,19) | 180 / 458 · 84 % → 29 / 108 · 13 % (×0,17) |

Neuparena osnova sa svih 11 scena na 1×, 4× i 6× je u `bench/before.json` (u njoj je scena nagrade imala pogrešan id cvijeta, pa mjeri samo Collect; u uparenim mjerenjima je ispravljeno). Usko grlo je raster, ne JS, pa throttling sliku malo mijenja: album u mirovanju ima prosjek 87 / 91 / 64 ms.

### Ubrzanja

Izgled je ostao isti, osim jednog: kartice i cvijet u baneru se više ne njišu, zbog budžeta petlji. Svaki korak je izmjeren upareno s prethodnim (3 para, 1×). Omjer prosjeka kadra < 1 znači brže.

| Korak | Šta | Zašto | A/B |
|---|---|---|---|
| A | Petlje van ekrana stoje (`IntersectionObserver`); dok je detalj otvoren, petlje ispod zastora stoje. Sve animacije idu samo kroz `transform` / `opacity`: FLIP detalja (bio left / top / width / height), rub listanja (bio `width`), coini, iskre i „+N" (bili left / top). Veličina platna čestica dolazi iz `ResizeObserver`, a visina scene za zalijepljenu traku je keširana. | Igra radi isto (`paused_scroller` = PROCESS_MODE_DISABLED dok je detalj otvoren). Layout u svakom kadru je izbačen. | detalj otvori ×0,24, detalj mirovanje ×0,26, nagrada ×1,15 (bez razlike, šum) |
| B | Budžet § 9: njihanje kartica i cvijeta u baneru je uklonjeno (red u igri isto stoji). Iskra T3 je mirna, a uz sjaj nagrade diše u istoj petlji. Iskre detalja idu u petlju cvijeta. | Na stranici se animiralo 17 elemenata, u detalju 21. | album mirovanje ×0,45, skrol ×0,81, detalj ×1,09 (B ne dira detalj) |
| C1 | Seasons / Blooms se ne grade ponovo na svaki tap taba. Filter samo sakrije / pokaže pločice; lista se gradi ponovo tek kad se stanje promijeni (nagrada). | Svaki tab je gradio novu listu sa 65 SVG cvjetova. | bench scena ×0,97 (svaki tab samo jednom, prva gradnja ostaje); ponovni ulazak: JS Blooms 12,7 → 0,5 ms, Seasons ~4 → 0,3 ms; filter: JS ponekad do 10 ms duži (sakriva 60 pločica), prvi kadar kraći (44 → 31 ms) |
| C2 | Kompozitorski slojevi (`will-change`) za sve što se animira. Stalno: sjaj nagrade (blur sjene se crta jednom), iskre, cvijet detalja, platna čestica. Samo dok traje animacija: stranica pri listanju, panel taba, sheet detalja, coini, prsten. | Bez sloja se u svakom kadru ponovo crtala cijela stranica, sa scenom (SVG) ispod čestica. | album mirovanje ×0,16, listanje ×0,24, detalj otvori ×0,25, nagrada ×0,59 |

Funkcionalni smoke poslije svih koraka (živi sat) je prošao: listanje, tabovi, sva 4 filtera, detalj, T1–T3, sljedeći, zatvori, nagrada, Collect, a Blooms poslije nagrade se gradi ponovo. PNG-ovi ključnih stanja (Album, Seasons, Blooms sa svim filterima, detalj, Reduce motion, tri kadra animacija) iz nove verzije izgledaju isto kao ovi u `png/`, osim što cvijet na kartici više nije nagnut.

**Petlje po ekranu u mirovanju** (MutationObserver broji elemente kojima se mijenja stil za 1,5 s; čestice se broje posebno):

| Ekran | prije | poslije | budžet § 9 (≤ 2 petlje, ≤ 24 čestice) |
|---|---|---|---|
| Album, Country Bloom (2 nagrade čekaju) | 18 (17 elemenata + čestice) | 3 (2 sjaja s iskrama + čestice) | 1 preko: dvije kartice s nagradom = dva sjaja (vidi rizik 5) |
| Album, Frost Orchard (1 nagrada) | 10 | 2 | ✓ |
| Detalj cvijeta | 23 (album ispod se i dalje micao, 2 platna) | 2 (cvijet s iskrama + čestice) | ✓ |
| Blooms | 0 | 0 | ✓ |

Čestice: baner 12, detalj 16, u budžetu.

### Rizici za Godot

Ovo prototip ne rješava sam, ili u Godotu radi drugačije. Uz svaki rizik: kako ga igra već rješava i šta treba izmjeriti (`journal_claim_capture.gd`, A / B / C).

1. **Gradnja nove stranice na početku okreta.** U prototipu prvi kadar okreta nosi gradnju cijele stranice: JS 8–13 ms, pa crtanje 20–24 ms; uz opterećenje, pojedinačni kadar ide do 100 ms. U Godotu: nova stranica se gradi 2 frejma ranije ispod stare (kao `SheetSlide.WARM_FRAMES`), a susjedne se pripreme u miru (kao `_load_neighbors` huba). Mjeriti: najduži frejm okreta ≤ 33 ms na slabom telefonu.
2. **Okret = `scale.x` velike stranice.** U prototipu je pomogao tek sloj (stranica se nacrta jednom, pa se samo sužava): ×0,24. U Godotu `Control.set_scale` svaki frejm ponovo crta cijelo podstablo (greske-katalog #96). Zato: shader sjene + `scale` na omotaču koji se ne precrtava (CanvasGroup / Node2D), ili tekstura stranice; nikad `_process` koji piše `scale` na Control.
3. **Prvi ulazak u Blooms: 60+ cvjetova odjednom.** U prototipu je prvi kadar Blooms taba 145–340 ms, a skrol povremeno stane 4–8 s dok Edge rasterizuje SVG. U Godotu su cvjetovi uvezene teksture (§ 9), ali gradnja 60 pločica i dalje ide po komadima (`JournalSkeleton`, blokovi po 3 sezone, kao danas).
4. **Prvo otvaranje detalja.** Gradnja je jednokratni skok: JS 70–95 ms prvi put, 15–30 ms poslije. U Godotu: `SheetSlide` WARM_FRAMES 2 (animacija kreće tek kad je sheet izgrađen) i teksture T1–T3 unaprijed (#11b). Lista ispod zastora stoji (`paused_scroller`), a prototip sada radi isto.
5. **Sjaj nagrade.** U prototipu je to box-shadow s blurom 14 px; bez sloja se crtao u svakom kadru. U Godotu ostaje `JournalClaimFx` shader, bez blura u petlji (§ 9). Dvije kartice s nagradom daju dva sjaja na ekranu, tj. jednu petlju preko budžeta. U igri svi sjajevi dijele `TIME` i pulsiraju zajedno, pa ih oko čita kao jedan. Prototip im pomjera fazu; faza 2 prelazi na takt igre (1,2 s).
6. **Ovaj laptop nije telefon.** Edge radi bez GPU-a, a CPU throttling je nepouzdan, pa brojevi iz prototipa služe za poređenje prije / poslije, ne kao FPS telefona. Pravi broj daje `journal_claim_capture.gd` u Godotu i test na telefonu (`phone-like-run.ps1`, pa pravi uređaj).

### Za fazu 2 (iz inventara)

- Trajanja i krivulje na tokene igre: tab 0,18 → 0,2 (`T_TAB`); toast 1,8 → 1,6; sjaj nagrade 1,6 → 1,2, s istim taktom za sve kartice; detalj s WARM 2 frejma kao `SheetSlide`; pritisak dugmeta 0,08 (`T_PRESS`); sheet neotkrivenog cvijeta 0,32 / 0,28.
- Zvukovi po mapi iznad (`kit/audio.js`).
- Reduce motion kao `UiMotion`: trajanje ×0,55 umjesto 0, bez prebačaja.
- PNG-ovi u `png/` i tri videa još pokazuju njihanje kartica (na slikama je nagib jedva vidljiv). Ponovo se snimaju u fazi 2, zajedno sa zvukom.
