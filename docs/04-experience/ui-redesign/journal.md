---
type: dizajn
status: draft
milestone: M8
tags: [ui-redesign, journal, mockup]
povezano: [_index, collection_journal, journal-sezona, dizajn-build-25, sezona-9]
ai_sažetak: "Novi Journal (mockup 2026-12-26, čeka odobrenje): knjiga sa stranicom po sezoni + sadržaj + indeks cvjetova; detalj cvijeta, nagrada s letom coina, listanje stranica, čestice po sezoni, okvir mijenja samo papir i ukrase. Pokret i zvuk usklađeni s igrom (faza 2, 2026-12-27). 4 pitanja o dizajnu + 4 o pokretu (O4, O5 iz kruga 6)."
---

# Novi Journal — mockup

Roditelj: [[04-experience/_index|Iskustvo]] · Spec: `design/ui-redesign/journal/spec.md` · Prototip: `design/ui-redesign/journal/index.html`

## Kako pogledati
- **Prototip:** otvori `design/ui-redesign/journal/index.html` u Edgeu ili Chromeu. Lijevo je panel: igrač (New / Mid / Full), okvir, faza festivala, 20:9 / 16:9, Reduce motion i spisak svih stanja. Na telefonu sve radi tapom i prevlačenjem.
- **Slike:** `design/ui-redesign/journal/png/20x9/` (1080×2400) i `png/16x9/` (1080×1920). Sve na jednoj slici: `png/_pregled_20x9.png`.
- **Video:** `design/ui-redesign/journal/video/` — `detalj-cvijeta`, `uzimanje-nagrade`, `prijelaz-sezona` (MP4 sa zvukom igre + GIF bez zvuka; spisak zvukova po kadru u `<ime>_sfx.json`).
- **Zvuk u prototipu:** pravi zvukovi igre, sviraju poslije prvog dodira (`?mute=1` bez zvuka).

## Šta je novo
1. **Journal je knjiga.** Svaka sezona ima svoju stranicu. Na vrhu su jezičci sezona (boja + ★3 cvijet). Prevuci prstom ili tapni jezičak — stranica se okrene oko hrpta.
2. **Stranica sezone:** mala scena sezone s česticama (latice, snijeg, svici …), „Chapter N" i rečenica sezone. Ispod je traka s imenom, napretkom i dugmetom **Collect** kad nagrade čekaju. Traka se zalijepi pri skrolu.
3. **Cvijeće 3 u redu**, velike kartice. Kad ★3 nagrada čeka, na kartici je zlatno dugme „+60". Neotkriveno = silueta i „???".
4. **Detalj cvijeta:** tap na karticu — detalj klizi odozdo, kao sheet detalja u igri. Tu su T1 / T2 / T3, Pipova bilješka, koliko si uzgojio, gdje se nalazi i dugme za nagradu. Strelicama ideš na sljedeći cvijet.
5. **Nagrada:** kao u igri — prsten i iskre oko kartice, coini lete u brojač gore, broj se odbroji. Coini su tvoji odmah (animacija je samo prikaz).
6. **Seasons** (sadržaj): sve sezone u listi, s napretkom. **Blooms** (indeks): svi cvjetovi, filteri All · Rewards · New · Missing.
7. **Zaključane sezone** pokazuju uslove (★3 i coini). **Teme koje nemaš** imaju samo „See in the Shop".
8. **Festival** ima svoju stranicu: traka nagrada 2 / 4 / 6, datumi kao tekst, „Nothing is lost". Bez odbrojavanja.
9. **Okvir Journala** (Shop) mijenja samo papir, traku oko knjige, pločicu naslova, traku-oznaku i ukrase u uglovima. Scene i cvijeće ostaju iste. Art je iz ui-capture (medaljoni sezona, papir, uglovi, tačkice, okviri detalja). Pressed Petals i Night Sky su gotovi; Golden Album je prvi prijedlog, konačni se radi poslije.
10. **Reduce motion** (kao `UiMotion` igre): okret stranice je kraći (× 0,55), čestice i sjaj stoje, detalj se otvara bez animacije, nagrada je jedan coin bez prstena i iskri.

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

**Faza 1** (2026-12-27, `71b776c`): popis svakog pokreta, isti tip u kodu igre, zvuk iz `game/data/audio/sounds.json`, FPS mjerenje i ubrzanja.
**Krug 6** (2026-12-28): usklađeno sa zajedničkim pravilima 4 mockupa (`design/ui-redesign/_konzistentnost.md` na grani `claude/mock-shop-seasons-d6f2bf`): kit `54677d6`, „Got it" svira `ui_tap`, Esc / Android back zatvara gornji sheet, povratak sheeta uz Reduce motion je odmah, skrol bez gume, izbačene neiskorištene krive.
**Faza 2** (2026-12-27): pravilo vlasnika „igra je uzor, ne smije se odstupati". Svaka interakcija koju igra ima radi kao u igri: trajanja, krive i Reduce motion iz kita (`design/ui-redesign/kit/motion.js` = `UiMotion`), zvukovi su pravi WAV-ovi igre (`kit/audio.js`, pravila `AudioManager`-a). Ono što je vlasnik tražio a igra nema (knjiga sa stranicama, tabovi, detalj cvijeta) ostaje, napravljeno tokenima igre. Ukrasi koje igra nema i niko ih nije tražio su izbačeni. Izvor za svaku vrijednost: `docs/04-experience/ui-redesign/pokret-i-zvuk.md`.

### Inventar pokreta

Trajanja su u sekundama. „Igra" = isti tip interakcije u kodu igre. Kolona **Faza 2**: „usklađeno" ili zašto nije.

| Interakcija | Okidač | Prototip (faza 2) | Reduce motion | Zvuk | Igra | Faza 2 |
|---|---|---|---|---|---|---|
| Listanje stranice | prevlačenje > 50 px po knjizi | 0,52 · cubic in-out; stara stranica se suzi oko hrpta (scaleX 1 → 0), sjena 0,9 → 0, svijetao rub; nova 10 px → 0 | isti okret × 0,55 (0,29) | `journal_page` | `SwipePager` (hub): 0,28 · cubic out, RM × 0,55 | **usklađeno**: kriva, RM i zvuk iz igre; 0,52 i okret oko hrpta su traženi (knjiga), igra ih nema |
| Kraj knjige | prevlačenje na prvoj / zadnjoj | list ide za prstom × 0,35, povratak 0,28 · cubic out | povratak × 0,55 | tiho | `SwipePager`: gumica × 0,35, `_snap_to_page` | **usklađeno** (odskok 14 px izbačen) |
| Jezičak susjedne sezone | tap | okret 0,52; traka jezičaka se centrira 0,28 · cubic out | × 0,55 | `journal_page`; tap tih | — | **usklađeno** s mapom zvukova (J4) |
| Skok na sezonu | jezičak 2+ stranice dalje; red u Seasons; „Open ›" u Blooms | jedan okret 0,52 (bez listanja kroz sve) | × 0,55 | `journal_season` (bez `ui_tab`) | — | **usklađeno** (J4, J26, J29) |
| Tabovi Album / Seasons / Blooms | tap | palac klizi 0,2 · cubic out; staro alpha → 0, novo alpha 0 → 1 i 48 px igre → 0 iz smjera taba, 0,2 · cubic out | isto trajanje, bez pomaka | `ui_tab` na pritisak (i na aktivnom) | tab ekrana Shopa: `shop_tab_bar.gd:72`, `shop_screen.gd:339` (igra tu ne zove `UiMotion.dur`) | **usklađeno** |
| Filteri (All · Rewards · New · Missing) | tap na čip | pločice se odmah sakriju / pokažu | isto | `ui_tap` | Journal igre nema filtere; lista igre se ne animira | **usklađeno**: pritisak i zvuk kao dugme igre, bez animacije liste |
| Otvaranje detalja | tap na karticu | sheet 2 kadra ispod ekrana, pa odozdo 0,32 · cubic out; zastor 0,2 linear | odmah | `ui_open`; tap na karticu tih | `flower_detail_sheet.gd:132` (`SheetSlide`, `T_OPEN`) | **usklađeno** (FLIP slike, dizanje kartice i ulaz blokova jedan po jedan izbačeni) |
| Zatvaranje detalja | „⌄", zastor, povlačenje dolje, Esc / Android back | 0,28 · u · cubic in, zastor linear; povlačenje > 160 px igre zatvara, kraće se vrati 0,18 · cubic out | odmah (i povratak poslije kratkog povlačenja) | `ui_back` („⌄") + `ui_close`; zastor, povlačenje i Esc samo `ui_close` | `flower_detail_sheet.gd:159, 201, 416, 441` (`T_CLOSE`, `T_SNAP`, `DRAG_CLOSE_PX`) | **usklađeno** (krug 6: Esc i RM povratak) |
| T1 / T2 / T3 u detalju | tap na krug | crtež se zamijeni odmah i „popne" 1 → 1,06 → 1 (0,088 + 0,132 · back) | bez popa | `ui_tap` | krugovi tiera u igri nisu dugmad; pop = promjena stanja dugmeta (`shop_buy_button.gd:195`) | **nov element** (traženi detalj), tokeni igre; fade 0,12 izbačen |
| Sljedeći / prethodni cvijet | strelica | klizanje 0,28 · cubic out, širina kartice + 12 px | × 0,55 | `ui_swipe`; neotkriven: toast + `ui_toast` | nema; stranica huba 0,28 · cubic out | **nov element** (traženi detalj), tokeni stranice huba |
| Nagrada na kartici (+30) | tap na zlatnu pilulu | pilula → tačkice odmah; prsten 46 px igre + 8 iskri 80 px igre, 0,45 · ease-out cubic; crtež 1,18 (0,12 quad out → 0,2 back); 6 coina: lepeza 0,16 (razmak 0,045), let 0,35 · sine in; čip 1,08; broj se odbroji kad stigne zadnji | 1 coin, let × 0,55, bez prstena, iskri i popa; broj skoči | `seed_pick` + `gift`; `reward_tick` po coinu (lanac) | `collection_journal_row.gd:362`, `JournalClaimFx.play_burst`, `ScatterBurst`, `CoinCountUp` | **usklađeno** (coini `reward_tick` kao igra: `collection_journal_row.gd:390`, `scatter_burst.gd:145`) |
| Collect N (sve nagrade sezone) | dugme na traci sezone | svaki cvijet kao nagrada, razmak 0,09 (razmak nagrada iz modala igre); ≤ 24 coina u zraku | 1 coin po cvijetu | `collect_all` jednom; po cvijetu bez `seed_pick` / `gift`; `reward_tick` po coinu | nema (svaki red posebno) | **usklađeno** s mapom zvukova (J14) i tokenima (`T.chips.stagger`, `ScatterBurst` 24) |
| Nagrada iz detalja | „Collect N coins" | kao nagrada; krug je portret cvijeta u heroju | kao gore | kao gore | kao gore | **usklađeno** |
| Nagrada čeka | stanje kartice | sjaj 1,2 s (alpha 0,35–0,75), tamnozlatna ivica 0,8–1, 4 iskre na uglovima 1,6 s (pomak 0,27 po uglu), crtež zatitra svakih 2,4 s (5°, 0,5); faza po cvijetu, jedna petlja za stranicu | mirna ivica, bez sjaja, iskri i titranja | — | `journal_claim_fx.gd` (shader), faza `collection_journal_row.gd:303` | **usklađeno**; igra na krugu piše „Tap!", redizajn ima zlatnu pilulu „+60" (traženi izgled kartice) |
| Čestice sezone | stalno | baner 12, detalj 16; 10 vrsta | stoje, prozirnost 0,6 | — | `SeasonAmbient` ≤ 24, RM `set_still` (samo na polju sezone) | **usklađeno** u baneru; u heroju detalja igra nema čestica (pitanje 1) |
| Njihanje kartica i cvijeta u baneru | — | izbačeno u fazi 1, ostaje izbačeno | — | — | red u igri stoji | **usklađeno** |
| Cvijet u detalju (njihanje, disanje, iskre) | — | izbačeno | — | — | sheet detalja nema stalnih animacija | **usklađeno** |
| Toast | strelica na neotkriven cvijet; dugmad „Opens …" | ulaz 0,18 (24 px igre · cubic out + alpha), do 1,6, izlaz 0,16 | ulaz / izlaz × 0,55 | `ui_toast` samo za „Not found yet"; „Opens …" tih (zamjenjuje prelaz koji u igri ima svoj zvuk) | `popup_toast.gd:35` | **usklađeno** |
| Neotkriven cvijet (???) | tap | sheet odozdo 0,32 · cubic out, zastor 0,22; zatvaranje 0,28 · cubic in | odmah, kao sheet detalja | `ui_open`; „Got it" `ui_tap` na pritisak + `ui_close`; zastor i Esc samo `ui_close` | sheet tokeni (`UiWardrobe`), `hub_pressable.gd:11` | **usklađeno** (krug 6: zvuk „Got it", Esc) |
| Pritisak dugmeta | dodir | trenutan: lice 1,5 px dolje (4 px igre), sjena kraća; tab, čip, jezičak, tier skala 0,97 | isto | na pritisak; u skrol listi na puštanje | `hub_pressable.gd`, `ui_coin_price.gd:120`, `shop_tab_bar.gd:144` | **usklađeno** (bilo: nema) |
| NEW oznaka | cvijet nov od prošle posjete | ružičasta oznaka, mirna; ulazak u Journal svira `discover` | isto | `discover` jednom po posjeti | `NEW_PINK`, `collection_journal.gd:268` | **usklađeno** |
| Zalijepljeno zaglavlje | skrol | traka sezone i zaglavlje u Blooms se zalijepe, sjenka 4 px; bez animacije | isto | tiho | `collection_journal._update_sticky` | **usklađeno** |
| Skrol liste | prevlačenje gore / dolje | skrol preglednika, bez gume na krajevima (`overscroll-behavior: none`) | isto | tiho | `TouchScroller`: bez gume, prag 12 px igre, inercija | **djelimično**: guma izbačena (krug 6); prag i inercija čekaju zajednički port u kitu (K2) |

Izbačeno u fazi 2 (igra nema, niko nije tražio): FLIP slike i ulaz blokova u detalju, njihanje / disanje / iskre cvijeta u detalju, odskok na kraju knjige, „+N" iznad kartice, bljesak i poskok kartice, fade tiera, pretapanje umjesto okreta u Reduce motion, tab bez palca. Zlatni okvir (Golden Album) nije diran.

### Mapa zvukova

Svi zvukovi su iz `game/data/audio/sounds.json` (s grane `redesign-sfx`: `journal_page`, `journal_season`, `collect_all`). Šifre J… su iz `docs/04-experience/ui-redesign/novi-zvukovi.md`. Smoke faze 2 provjerava svaki red kroz `Sfx.log`.

| Zvuk | Gdje u Journalu | Isto u igri |
|---|---|---|
| `ui_tab` | tabovi Album / Seasons / Blooms, na pritisak (J1) | `ShopTabButton.tap_sfx` |
| `journal_page` | listanje prstom; jezičak susjedne sezone (J4–J7) | novi zvuk redizajna |
| `journal_season` | jezičak 2+ stranice dalje; red poglavlja u Seasons; „Open ›" u Blooms (J4, J26, J29) | novi zvuk redizajna |
| `ui_tap` | filteri (J27); T1–T3 (J34); traka sezone (na vrh); „Show"; „See it on Home", „See in the Shop", vijenac (J12–J25); „Got it" u sheetu „???" | `HubPressable`: na pritisak, u skrol listi na puštanje |
| `ui_open` / `ui_close` | detalj cvijeta (J22, J36); sheet „???" (J23, J37); Esc / Android back zatvara gornji sheet samo s `ui_close` | sheet detalja (b24), `flower_detail_sheet.gd:201` |
| `ui_back` | „⌄" u detalju, pa `ui_close` | `CloseButton.tap_sfx` |
| `ui_swipe` | sljedeći / prethodni cvijet (J35) | swipe huba |
| `ui_toast` | „Not found yet" (strelica na neotkriven) | `PopupToast` |
| `seed_pick` + `gift` | nagrada (+N na kartici, Collect u detalju) (J24, J38); u igri uz to vibracija 18 ms | ★3 claim u redu Journala |
| `reward_tick` (lanac) | svaki coin koji stigne do brojača | `ScatterBurst` (berba, claim) |
| `collect_all` | Collect N, jednom; po cvijetu ništa (J14) | novi zvuk redizajna |
| `discover` | ulazak u Journal kad ima NEW (jednom po posjeti) | `collection_journal.gd:268` |
| tiho | tap na jezičak i karticu (zvuk daje okret / `ui_open`), kraj knjige (J8), skrol, zalijepljeno zaglavlje, žig (J19), prazan filter (J31), dugmad „Opens …" | isto |

### Pitanja vlasniku (pokret i zvuk)

Idem s preporukom ako ne kažeš drugačije.

1. **Čestice sezone u heroju detalja.** Sheet detalja u igri nema čestica; `SeasonAmbient` igra koristi samo na polju sezone. Prototip ih u heroju drži (16, isti `SeasonAmbient`, mirne u Reduce motion) kao dio scene sezone u traženom detalju. Preporuka: **zadržati**. Ako ne, hero je mirna slika scene.
2. **„Dvije nagrade dijele isti takt."** U igri svi sjajevi idu na istom satu i s istim periodom (1,2 s), ali svaki red ima svoj pomak faze iz id-a cvijeta (`collection_journal_row.gd:303`), pa dvije nagrade ne trepću zajedno. Prototip radi kao igra (jedna petlja za stranicu, faza po cvijetu). Preporuka: **kao igra**. Ako želiš da trepću zajedno, faza 0 za sve (izmjena i u igri).

3. **O4 · Prag listanja prstom** (iz kruga 6, `_konzistentnost.md`). Sada: 50 px ekrana, omjer osa 1,4, bez brzog poteza. Igra (`swipe_pager.gd:15, 320–322`): 18 % širine stranice ili 320 px/s, omjer 1,15. Prijedlog: **kao igra**. Nije mijenjano do odluke.
4. **O5 · Slaganje toastova.** Igra drži najviše 2 PopupToasta, korak 116 px igre (`popup_toast.gd:44, 96`); Journal ih stavlja jedan preko drugog. Prijedlog: **najviše 2, kao igra**; treba odlučiti smjer (toast je gore, igra slaže prema dolje). Nije mijenjano do odluke.

Riješeno u toku faze 2: coini poslije nagrade i „Collect N" sviraju `reward_tick`, ne `coin`. Igra tako radi (`collection_journal_row.gd:390–392`, `scatter_burst.gd:145`, provjerava `journal_claim_smoke.gd:265`); `coin` iz `journal_claim_fx.gd:368` svira samo bez huba (testovi). Koordinator je ispravio zadatak.

### FPS: kako je mjereno

- Alat: `design/ui-redesign/journal/bench_journal.py`, rezultati u `design/ui-redesign/journal/bench/*.json`. Dijeljeni headless Edge iz kita (lease), ekran 405 × 900 pri DPR 2,667, **živi sat**: URL bez `t`. Kit sa `t` zamrzne sat, pa je prvo mjerenje bilo bez ijedne animacije i bačeno. 10 scena, svaka po 4–4,5 s.
- Po sceni: rAF delte (prosjek, p95, udio kadrova preko 16,7 ms) i posao glavne niti po kadru (JS, stil, layout i lista crtanja).
- **Upareno A/B**: dvije verzije prototipa mjere se naizmjenično u istim minutama (A, B, pa B, A), 3 para po sceni. Laptop je tokom mjerenja bio 100 % zauzet (igra vlasnika, druge sesije), pa je samo upareno poređenje pošteno. Apsolutni brojevi su gori nego na mirnom laptopu.
- Edge radi bez GPU-a: raster (crtanje piksela) ide na CPU. Glavni trošak prototipa nije bio JS (3–15 ms po kadru), nego **ponovno crtanje** svega što se miče, zajedno sa SVG-ovima ispod.
- CPU throttling 4× / 6× (`Emulation.setCPUThrottlingRate`): na ovom laptopu i prazna stranica tada ima p95 100–256 ms, pa sirovi brojevi slabo razdvajaju scene (tabela niže). Zato je dat i **model**: posao glavne niti na 1× puta 4 (6), zaokružen na vsync. Model ne uključuje raster, pa pokazuje samo smjer.
- Zastoj (rAF stane > 1 s, a glavna nit miruje; Edge čeka raster) se ponovi do 2 puta. Ako ostane, piše uz scenu.

### FPS faze 1: prije i poslije ubrzanja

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
5. **Sjaj nagrade.** U prototipu je to box-shadow s blurom 14 px; bez sloja se crtao u svakom kadru. U Godotu ostaje `JournalClaimFx` shader, bez blura u petlji (§ 9). Dvije kartice s nagradom daju dva sjaja na ekranu. U igri svi sjajevi dijele `TIME` i period 1,2 s, a svaki red ima svoj pomak faze (`hash(type_id)`), pa ne pulsiraju zajedno. (Faza 1 je ovdje pogrešno napisala da pulsiraju zajedno.) Prototip od faze 2 radi isto, s jednom petljom za cijelu stranicu; u Godotu je to jedan shader po kartici, bez GDScript petlje.
6. **Ovaj laptop nije telefon.** Edge radi bez GPU-a, a CPU throttling je nepouzdan, pa brojevi iz prototipa služe za poređenje prije / poslije, ne kao FPS telefona. Pravi broj daje `journal_claim_capture.gd` u Godotu i test na telefonu (`phone-like-run.ps1`, pa pravi uređaj).

### FPS: faza 2 prema 71b776c

Isto upareno A/B kao u fazi 1 (`bench_journal.py --pair`, 3 para po sceni, 1×, živi sat), 2026-12-27 14:32. A = prototip iz `71b776c` (kraj faze 1), B = faza 2, oba s istim kitom. Laptop je bio mirniji nego u fazi 1, pa su apsolutni brojevi bolji u obje kolone. Prosjek / p95 ms · udio kadrova preko 16,7 ms (prosjek parova); omjer = medijana parova; glavna nit = prosjek / najduži kadar u ms. Rezultati: `bench/pair_p1_p2.json`, ponovljene scene `bench/pair_p1_p2_rm.json`. Kit v1.2 je stigao poslije mjerenja; mijenja samo zvuk, a bench ne svira (nema dodira), pa brojevi vrijede.

| Scena | 71b776c | faza 2 | omjer | glavna nit |
|---|---|---|---|---|
| Album, mirovanje | 18 / 17 · 4 % | 18 / 17 · 2 % | ×0,98 | 4,1 / 34 → 4,4 / 36 |
| Album, skrol | 17 / 17 · 4 % | 17 / 17 · 4 % | ×1,00 | 3,5 / 48 → 3,3 / 66 |
| Listanje (4 okreta) | 21 / 33 · 15 % | 23 / 33 · 15 % | ×1,07 | 4,4 / 102 → 4,6 / 94 |
| ↳ ponovo, 4 para | 24 / 38 · 15 % | 21 / 29 · 12 % | ×0,86 | 5,6 / 292 → 4,9 / 99 |
| Prelaz sezone (jezičak) | 27 / 45 · 9 % | 24 / 33 · 10 % | ×0,94 | 5,3 / 107 → 5,2 / 83 |
| Tabovi i filteri | 26 / 28 · 9 % | 28 / 33 · 10 % | ×1,07 | 4,5 / 231 → 5,1 / 400 |
| Blooms skrol + zaglavlja | 116 / 17 · 1 % | 50 / 17 · 1 % | ×0,17 (zastoji) | 1,0 / 8 → 1,3 / 23 |
| Detalj: otvori, T1–T3, sljedeći, zatvori | 18 / 17 · 5 % | 18 / 17 · 6 % | ×1,01 | 4,4 / 121 → 3,8 / 91 |
| Detalj, mirovanje | 17 / 17 · 1 % | 17 / 17 · 0 % | ×1,00 | 3,8 / 24 → 2,6 / 27 |
| Let nagrade + Collect | 19 / 22 · 8 % | 20 / 17 · 7 % | ×1,04 | 3,3 / 33 → 2,9 / 24 |
| Reduce motion: listanje + nagrada | 19 / 22 · 5 % | 25 / 17 · 7 % | ×1,32 | 1,7 / 88 → 2,0 / 225 |
| ↳ ponovo, 4 para | 20 / 17 · 6 % | 22 / 17 · 8 % | ×1,13 | 1,8 / 94 → 1,7 / 84 |

Ukratko: faza 2 je u okviru šuma (×0,86–1,07) svugdje osim Reduce motion.
- **Reduce motion ×1,13–1,32.** Igra u Reduce motion ne pretapa, nego skrati okret na 55 % (`UiMotion.dur`). Zato prototip sada crta pravi okret od 0,29 s umjesto pretapanja od 0,16 s, pa ima više kadrova s poslom. Prvo mjerenje je imalo jedan kadar od 225 ms (gradnja stranice uz zastoj mašine). U ponovljenom mjerenju glavna nit je čak lakša (1,8 → 1,7 ms), a p95 isti (17 ms).
- **Tabovi i filteri ×1,07:** dok traje prelaz od 0,2 s, oba panela su vidljiva (staro nestaje, novo ulazi), kao u Shopu. Najduži kadar (400 ms) je prva gradnja Blooms liste, kao i u fazi 1 (rizik 3).
- **Detalj u mirovanju:** glavna nit 3,8 → 2,6 ms jer cvijet u heroju više nema petlje (njihanje, disanje, iskre).
- **Nagrada čeka:** jedna petlja za cijelu stranicu (sjaj, ivica, 4 iskre i titranje svih kartica s nagradom), umjesto jedne po kartici.
- **Blooms skrol ×0,17** nije stvarna razlika: zastoji kao u fazi 1 (rizik 3), u obje verzije.

**Provjera ponašanja.** Smoke faze 2, živi sat, i s punim pokretom i s Reduce motion: 33 koraka (31 iz faze 2 + 2 za Esc u krugu 6; „Got it" sada traži `ui_tap` + `ui_close`, a uz Reduce motion povratak kratkog povlačenja mora biti odmah). Provjerava stanje poslije svake radnje i redoslijed zvukova iz `Sfx.log`: listanje, jezičak (susjedni i skok), tabovi (palac), filter, „Open ›", detalj (otvori, tier, sljedeći, kratko i dugo povlačenje, „⌄"), nagrada (`seed_pick` + `gift` + 6 / 1 `reward_tick`, brojač = novčanik), Collect N (`collect_all` jednom, bez `seed_pick`), čišćenje efekata, „???", gumica na kraju knjige i toast. Svih 14 zvukova svira svoj fajl iz `game/assets/audio/sfx/`, nijedan rezervu. JS grešaka nema.

**Snimci.** Svih 53 stanja su ponovo snimljena na 20:9 i 16:9 (106 PNG-ova, ukupno 18,1 MB); kadrovi animacija 48 i 51 su pomjereni (1,3 s / 1,1 s) da pokažu prsten s coinima i sheet na pola puta. Tri videa imaju AAC audio traku iz `Sfx.log` (kit `render.py`, limiter), provjereno s `ffprobe` / `volumedetect`:

| Video | Zvukova | Vrh | Zvukovi |
|---|---|---|---|
| `detalj-cvijeta` (14,5 s) | 11 | −12,7 dBFS | `discover`, `ui_open`, 4 × `ui_tap`, 3 × `ui_swipe`, `ui_back`, `ui_close` |
| `uzimanje-nagrade` (11,7 s) | 28 | −7,3 dBFS | `discover`, 2 × (`seed_pick` + `gift`), `collect_all` jednom, 18 × `reward_tick` (3 nagrade × 6 coina), `journal_page`, `ui_open`, `ui_back`, `ui_close` |
| `prijelaz-sezona` (11,4 s) | 8 | −12,7 dBFS | `discover`, 5 × `journal_page`, `ui_tab`, `journal_season` |

Ništa nije puštano na zvučnike: kit je u renderu nijem (`MM.rendering`), a dijeljeni Edge radi s `--mute-audio`. GIF-ovi su bez zvuka.
