# Shop › Seasons — specifikacija mockupa

Prijedlog redizajna taba **Seasons** u Shopu i pop-upa sezone. Samo mockup: u `game/` nema koda.
Kratki pregled za vlasnika: `docs/04-experience/ui-redesign/shop-seasons.md`.

- `index.html` — klikabilan prototip (Edge/Chrome, direktno `file://`). Treba UI kit v1 u `../kit/`
  (grana `claude/ui-kit-f5144a`, 73715d1).
- `png/` — 37 slika: 30 na 1080×2400, 7 na 1080×1920. `png/opis.json` = kratak opis svake slike i videa.
- `video/` — `shop_seasons_demo.mp4` (18 s: lista → pop-up → Pip → kupovina) i
  `shop_seasons_list_tour.mp4` (14 s: svih 9 kartica s animacijama), oba s GIF-om i posterom.
- `tools/capture.py` pravi sve slike i video; `tools/build_data.py` pravi `data.js`, `art_data.js` (kartice) i
  `flower_bg_data.js` (pozadine cvijeta, 144 SVG-a, 2 MB).

Mjere su u CSS px telefona širine 405 (1 CSS px ≈ 1 dp). U igri: × 2,667 (405 → 1080).

## 1. Izvori

| Šta | Odakle |
|-----|--------|
| Sezone, cijene, uslovi, roster | `game/data/seasons/seasons.json`, `game/scripts/economy/seasons.gd` |
| Polje sezone u pop-upu (recept, 13 mjesta, ambijent) | `game/data/seasons/seasons_kit.json` (isti renderer kao Home: `SeasonBackdrop`) |
| Kartice sezona (6 slojeva, motivi) | ui-art: `design/ui-redesign/art/season_cards/<id>/` |
| Boje cvijeća (pozadina prati cvijet) | ui-art `palettes.json` (48 cvjetova) |
| Bina cvijeta u ladici (pozadina po cvijetu i tieru) | ui-art `design/ui-redesign/art/flower_bg/<sezona>/<cvijet>_t1–3.svg` (74b7e8a) |
| Cvijeće T1–T3, Pip (rig + klipovi), ikone | UI kit (`gen/*.js` iz `game/assets` i `game/data/pip`) |
| Stanja dugmeta, tekstovi | `UiCoinPrice` (`ui_coin_price.gd`), `UiShopV2` |
| 9. sezona Rainpetal Hollow | prijedlog iz `docs/06-production/build-25/sezona-9.md` (grana `cloud/season-9`) |

## 2. Lista (tab Seasons)

### Raspored
- Zaglavlje igre (coini, sjeme, cvijeće, zupčanik) i donja navigacija ostaju kao danas.
- Tenda: 60 px, pruge mint/krem 22 px, čipka 8 px. Tri taba: **Seasons** (aktivan, breskva), Looks, Boosters.
- Lista ispod tende: rub gore 16, dolje 12, razmak 9.
- **Tri kartice uvijek pune cijeli tab:** `visina kartice = floor((visina liste − 16 − 12 − 2·9) / 3)`.
  Visina liste se čita iz stvarnog prostora, nikad konstanta.
  - 1080×2400: kartica 222 px (592 u igri). 1080×1920: 162 px (432 u igri). Viši telefon = viša kartica.
- Kartica: lijevo 12, širina 381, radijus 20, obrub 2,5 ink, tvrda sjena 6 px. Aktivna sezona: zlatni prsten.
- Traka skrola desno (4 px): pokazuje 3 od 9. Vidi se dok se skrola + 1,2 s, pa izblijedi (0,3 s).

### Redoslijed
Fiksni katalog, isti kao Home i Journal: Country Bloom, Frost Orchard, Lantern Meadow, Amber Canopy,
Moonlit Warren, Coral Tide, Starfall Glade, Ember Fen, pa **Coming soon** (Rainpetal Hollow) na kraju.
Besplatne sezone prvi put su u Shopu (danas su samo plaćene). Pitanje za vlasnika: § 11.

### Skrol
- Lijepi se po kartici: puštanje → najbliža kartica, 0,36 s ease-out (kubni). Brz potez → najviše ±1 kartica.
- Povlačenje prstom 1:1, preko ruba gumeno (35 %). Točkić miša = jedna kartica.
- **Tap na puštanje** (kao `TouchScroller`): pomak > 6 px = skrol, nije tap.
- Prvi ulazak: lista se jednom lagano pomjeri 24 px (0,9 s) — znak da ima još sezona. Reduce motion: nema.
- Pozadina stranice iza kartica prati srednju karticu (`palette.page`), pretapanje 0,5 s.

## 3. Kartica sezone

Slojevi (ui-art, 1080×720, `xMidYMax slice` — dno uvijek vidljivo, vrh se reže na nižim karticama):
`sky · far · mid · near · rim · fx`. Paralaksa pri skrolu: sky 30, far 18, mid 8, fx 4 px umjetnosti
(po visini liste pomaka od sredine). near i rim stoje.

Elementi:
1. **Ime** (21 px, 900) i **tagline** (13 px) gore lijevo, u mirnoj zoni umjetnosti (x 180–900, y 90–400).
   Tamne kartice: krem tekst + tamni sjaj; svijetle: tamni tekst + krem sjaj (čitljivo preko bilo čega).
2. **Oznaka** gore desno: `Playing now` (breskva + zelena tačka), `Yours` (mint), `Free` (krem),
   `Coming soon` (isprekidana). Plaćena nekupljena: bez oznake (cijena je na dugmetu).
3. **Šest pravih cvjetova** (T3) u redu iznad dna: Common, Common, Rare, **Epic** (×1,24), Rare, Common.
   Njišu se ±3° (kao Home). Coming soon: siluete.
4. **Info naljepnica** dolje lijevo (krem, obrub 2): sadržaj ili napredak (vidi stanja).
5. **Dugme** dolje desno, 46 px (min 112 širina) — cijela kartica je tap zona za pop-up, dugme je zasebna.

### Stanja kartice

| Stanje | Oznaka | Info naljepnica | Dugme | Tap na dugme |
|--------|--------|-----------------|-------|--------------|
| Plaćena, ima coina | — | „6 flowers · 1 Epic" | zlatno „🪙 10,000" | → potvrda |
| Potvrda (3 s) | — | „Tap again to buy · One-time · yours to keep" | ink, zlatna kvačica + „10,000", traka se skuplja 3 s | → kupuje |
| Kupuje (0,6 s) | — | „Planting…" | mint, kvačica + prsten | — |
| Nema dovoljno coina | — | „**3,550** more coins" + traka do cijene | ravno sivo „🪙 10,000" | tresenje 0,32 s + oblačić „Need 3,550 more coins" 2,2 s |
| Kupljena | Yours | „6 flowers · 1 Epic" | breskva „🏠 Open on Home" | postavi aktivnu, ide na Home |
| Aktivna | Playing now | „🏠 On your Home now" | breskva „Open on Home" | ide na Home |
| Besplatna, napredak | Free | dva reda: 🪙 4,500/4,500 ✓ i 🌸 31/45 s trakama | ravno „🔒 Unlock" | tresenje + „Grow 14 more Crystal Peony" |
| Besplatna, spremna | Free | oba reda ✓ | mint „Unlock" | → potvrda → otključa (troši coine + T3 cvijeće, postaje aktivna) |
| Besplatna, lanac | Free | „🔒 After Lantern Meadow · Free · unlocks with progress" | nema | tap na karticu = pop-up |
| Coming soon | Coming soon | „Free season · Arrives in a later update" | nema | pop-up s „?" cvijećem |

Bez tajmera, bez „ograničeno", bez popusta (Pillar 2). Traka od 3 s u potvrdi je samo zaštita od
slučajnog dvostrukog tapa (danas isto u `UiCoinPrice`, `T_CONFIRM_TIMEOUT`).

### Kupovina — proslava
Poslije kupovine (kartica ili pop-up):
- coini u zaglavlju se smanje + iskoči pilula „−10,000" ispod coin čipa (1,0 s, gore-dolje 26 px);
- 24 čestice iz dugmeta (latice u boji Epic cvijeta + oblik sezone: pahulja, list, žar, školjka…), 1,25 s, gravitacija
  (24 = najviše živih komada praska u igri, `ScatterBurst`);
- šest cvjetova procvjeta talasom (+24 %, 0,5 s, 0,06 s razmak);
- oznaka „Yours" udari kao pečat (1,45 → 1, 0,28 s, back-out);
- tost „Coral Tide Garden is yours" (1,9 s).
- Reduce motion: samo broj, oznaka i tost (bez čestica, talasa i pokreta).

## 4. Animacije kartica po sezoni

Sve je blago i sporo; ništa ne prelazi preko imena i cijene (mirna zona). Van ekrana: ne crta se i ne računa.

**Budžet ekrana (vizuelni-jezik § 9):** kreće se samo **kartica u fokusu** (najbliža sredini liste).
Ostale vidljive kartice stoje kao pečena slika, tačno u kadru u kojem su izgubile fokus (bez skoka kad se vrate).
Na kartici u fokusu: najviše 24 stvari koje se kreću (čestice + oblaci, fenjeri, mjesec…) = 1 petlja ambijenta,
plus njihanje cvijeća = 2. petlja. Gdje ui-art kartica ima više, višak čestica se ne crta (ni na slici):
višak se uzima od najbrojnije vrste, rijetke (leptiri, padalica, varnice) ostaju: Country latice 14 → 12,
Frost pahulje 16 → 15, Lantern krijesnice 16 → 12, Amber listovi 12 → 11 i trunčice 14 → 11,
Moonlit zvijezde 15 → 11, Coral mjehurići 14 → 12, Ember žar 18 → 16; Starfall i Rainpetal bez promjene.
Dok je pop-up otvoren, lista ispod se ne crta.

| Sezona | Šta se kreće (elementi iz ui-art) | Trajanje |
|--------|-----------------------------------|----------|
| Country Bloom | 14 latica plovi; 2 leptira lete osmicu i mašu krilima; 5 oblaka plovi ±26 px | latice 10 s · leptiri 9 s / 4,5 s, krila 2,6 Hz · oblaci 40 s |
| Frost Orchard | 16 pahulja pada s njihanjem; inje iskri na 5 ledenica; odsjaj na zaleđenom jezeru; oblaci | pahulje 11 s · iskre 2,8 s · odsjaj 4 s |
| Lantern Meadow | 12 fenjera se njiše ±4° oko kačenja, sjaj diše; 16 krijesnica lebdi i trepće | njihanje 3,4 s · sjaj 2,1 s · krijesnice 5,5 s / 2,4 s |
| Amber Canopy | 12 listova pada i vrti se; snopovi svjetla i mrlje svjetla dišu; 14 trunčica lebdi | listovi 10 s · snopovi 8 s · mrlje 5 s |
| Moonlit Warren | **8 faza mjeseca** (ui-art motivi), od pune; zvijezde, rosa i trunčice trepću | faza 2,4 s, pretapanje 0,6 s · zvijezde 3,4 s |
| Coral Tide | pjena i talasići **blagi talasi** (±14 / ±22 px); 14 mjehurića se diže; odsjaji | pjena 5 s · talasići 7 s · mjehurići 6 s |
| Starfall Glade | **zvijezde padalice** (2 + 1, svaka u svom ritmu); Mliječni put diše; 18 zvijezda trepće | padalica 5,5 s (vidi se 1,3 s) · 7,5 s |
| Ember Fen | 18 **žara** se diže i treperi; varnice; trake dima klize | žar 6,5 s, treperenje 3 Hz · dim 18 s |
| Rainpetal (soon) | kiša i krugovi u lokvama (ambijent iz prijedloga kita) | kapi 1,6 s |

Reduce motion: sve stoji na mjestu iz umjetnosti (čestice vidljive, mirne), mjesec pun, bez paralakse.

## 5. Pop-up sezone

### Ulaz i izlaz
- Tap na karticu: pop-up **raste iz kartice** — isječak se širi od pravougaonika kartice do cijelog ekrana,
  radijus 20 → 0, **0,38 s ease-out**. Zaglavlje igre i navigacija ostaju ispod.
- Ladica ulazi odozdo od +0,10 s (0,42 s). Naslov ulazi od +0,14 s (0,28 s, 12 px).
- **Polje raste:** svih 13 mjesta Home polja niče talasom (0,42 s + 0,055 s po mjestu):
  T1 → T2 → T3, svaki korak 0,5 s s „pop" rastom (0,42 s, vrh 1,12 — isti kao Home).
- Pip uskače s lijeva (od +0,55 s) i mahne (`greet`).
- Zatvaranje: X (48 px) gore desno ili sistemski back → 0,26 s ease-in nazad u karticu.
- Reduce motion: pretapanje 0,15 s, cvijeće odmah T3, Pip odmah na mjestu.

### Raspored (odozgo)
1. Gore lijevo: coini (ista vrijednost kao zaglavlje). Gore desno: zatvori.
2. Oznaka vrste: `Premium season` (lavanda), `Free season`, `Yours`, `Playing now`, `Coming soon · Free`.
3. Ime sezone (30 px, 1000) + tagline.
4. **Polje sezone** kao na Homeu: isti recept, isto 13 mjesta, isti ambijent (latice, pahulje, krijesnice…).
   Visina polja = ekran − ladica + 26 (ladica malo preklapa).
5. **Ladica** (krem, radijus 26 gore):
   - 6 čipova cvijeća (48 px diskovi, boja rijetkosti + znak: Common krug, Rare romb, Epic šesterougao).
     Izabrani: debeli ink obrub. Na početku izabran Epic.
   - **Bina cvijeta** (kvadrat 116 px, ink rub 2,5, tvrda sjena): ui-art pozadina baš tog cvijeta
     i tiera (zrake, oreol, mini cvjetovi; T3 dobija prsten sa zvjezdicama i konfete latica).
     Veliki cvijet (76 % bine) stoji na postolju. Pored: ime, rijetkost (znak + riječ u boji),
     T1 → T2 → T3 dugmad, „Grows in 3 tiers".
   - Tierovi se sami nižu T1 → T2 → T3 (korak 0,45 s) kad ladica uđe i kad izabereš cvijet:
     pozadina se pretapa (0,3 s), cvijet izraste (0,42 s). Izabrani tier ima ink obrub.
     Tap na T1 / T2 / T3 pokaže taj tier (dodirna zona 48 px).
   - Bina se blago kreće: zrake se vrte (4 °/s i −2,6 °/s), prsten zvjezdica 2,4 °/s,
     iskrice trepere (2,2 s), latice lebde (3,6–5 s).
   - Sadržaj: „6 flowers · Home meadow · Run path · Pip moments".
   - Napomena + veliko dugme (54 px, cijela širina): ista stanja kao kartica (§ 3).
     Besplatna sezona: dva reda uslova (ikona, naziv, traka, broj, ✓).
6. Niži telefon (< 800 px visine, npr. 1080×1920): zbijena ladica (čipovi 44, bina 84, tierovi 34,
   dugme 50) da polje ostane veliko.

### Pozadina prati cvijet
Izbor cvijeta (čip ili cvijet na polju) za 0,45 s pretopi: sjaj neba (radijalni, boja cvijeta),
boju ladice (krem + 55 % meke boje cvijeta), binu (ui-art pozadina tog cvijeta) i do 9 latica u boji cvijeta koje plove poljem (9 s).
Latice su dio ambijenta: s česticama sezone najviše 24 (npr. Coral 16 + 8, Starfall 22 + 2).
Boje: ui-art `palettes.json` (glavna = kristal, akcent = latica).
Na polju se ispod svih mjesta tog cvijeta pojavi prsten (0,3 s) i stoji — bez pulsa (petlje ekrana su ambijent + njihanje).
Bina poslije izbora ili tiera „udahne": zraci i zvjezdice se dovrte do mjesta, iskre trepnu, latice slete (1,1 s, ease-out), pa stoji.

### Pip (igra se s njim)
- **Tap na Pipa:** giggle → hop → huff → flop (kao igra; brojač se vraća poslije 3 s mira).
- **Tap na tlo:** Pip hopka do te tačke (~320 px igre / s, `side` pogled + `hop` petlja), pa stane.
- **Tap na cvijet ili čip:** Pip hopka do najbližeg takvog cvijeta, stane pored njega i
  njuši (`sniff`) ili se divi (`admire`, za Epic); cvijet se zaljulja (±10°, 0,8 s).
- Sam od sebe: sezonski klip na +2,9 s pa svakih 13 s (npr. Coral: `ct_bubble` / `ct_shell`,
  Frost: `fo_snowflake` / `fo_shake`), mirni klipovi svakih 5,5 s (`idle_look`, `ear_twitch`, `groom`,
  `periscope`, `sniff`).
- Poslije kupovine: `binky` pa `greet`.
- Pip ostaje u zoni polja (od 40 % do 78 % visine polja, 26 px od rubova). Z-red po dubini (iza / ispred cvijeća).
- Reduce motion: samo izraz lica (kao `reduce_motion "expr"`), bez hodanja i klipova.

### Coming soon (Rainpetal Hollow)
Polje iz prijedloga kita s kišom, Pip, šest „?" čipova, tekst „Six rain-loving flowers — Revealed when the
season arrives. No dates, no rush — it will be free for everyone." Napomena: „Free · 8,500 coins + 55 Amber
Magnolia". Dugme „Coming soon" ugašeno. Bez datuma i odbrojavanja.

## 6. Tapovi — sažetak

| Gdje | Tap |
|------|-----|
| Kartica (bilo gdje osim dugmeta) | pop-up te sezone |
| Dugme na kartici | kupovina / otključavanje / Open on Home (isto kao pop-up) |
| Povlačenje liste | skrol, lijepi se po kartici |
| Pop-up: X / back | zatvori |
| Pop-up: Pip | reakcija |
| Pop-up: tlo | Pip hoda tamo |
| Pop-up: cvijet na polju ili čip | izbor cvijeta + Pip ide do njega |
| Pop-up: T1 / T2 / T3 pored bine | bina pokaže taj tier |
| Pop-up: veliko dugme | isti tok kupovine kao kartica |

Sve dodirne zone ≥ 48 px (dugme kartice 46 visine + 8 razmaka dna; čipovi 48; X 48).

## 7. Reduce motion (cijeli ekran)

| Element | Puno | Reduce motion |
|---------|------|---------------|
| Skrol | lijepljenje 0,36 s | odmah |
| Ulazni pomak liste | 24 px, 0,9 s | nema |
| Paralaksa | 4 sloja | nema |
| Čestice i animirani detalji kartica | kreću se | stoje (vidljive) |
| Mjesec | 8 faza | pun |
| Pop-up ulaz/izlaz | raste iz kartice 0,38 s | pretapanje 0,15 s |
| Polje u pop-upu | raste T1 → T3 | odmah T3 |
| Pip | hoda, klipovi, tap reakcije | samo izraz lica |
| Kupovina | čestice, talas, pečat, pilula leti | broj + oznaka + tost |
| Tresenje dugmeta | 0,32 s | nema (oblačić ostaje) |
| Boja po cvijetu | pretapanje 0,45 s | ostaje (nije pokret) |
| Bina cvijeta | tier T1 → T3, zrake i iskrice se smire za 1,1 s | odmah T3, mirna; pretapanje 0,15 s |

## 8. Skalabilnost

- **Nova sezona = podaci:** red u `seasons.json` + recept u `seasons_kit.json` + kartica iz ui-art
  pipelinea (6 slojeva + motivi) + red animacija u `season_card_motions.json` (§ 9) + 18 pozadina cvijeća iz
  `gen_flower_bg.py` (6 cvjetova × 3 tiera). Lista sama raste.
- Sezona bez ui-art kartice (kao Rainpetal sada): kartica se crta iz recepta kita (`card`) + ambijent.
- Visina: tri kartice iz stvarne visine liste; provjereno na 1080×2400 i 1080×1920.
  Viši (21:9) = više umjetnosti na vrhu kartice. Tablet (širi): kartica ostaje 381 dp, centrirana.
- Dugi nazivi: ime ide u jedan red, lijevo od oznake (~250 px; najduži danas „Coral Tide Garden" ≈ 190 px). Duže ime → 19 px pa dva reda. Tagline se reže s „…".
- 20+ sezona: lista ostaje ista; traka skrola se smanjuje; ništa se ne crta van ekrana.

## 9. Godot plan (kad vlasnik odobri)

| Fajl | Šta |
|------|-----|
| `game/scripts/ui/shop_screen.gd` | `_queue_seasons()`: sve sezone (besplatne + plaćene) iz `SeasonCatalog` u katalog redu + Coming soon red; umjesto VBox-a nova lista |
| **novo** `game/scripts/ui/season_shop_list.gd` | lista s lijepljenjem po kartici; visina kartice iz `size.y` (tri u ekranu); povlačenje, zamah, traka; tap na puštanje (`TouchScroller` pravila); crta samo vidljive ±1 |
| **novo** `game/scripts/ui/season_shop_card.gd` (+ `.tscn`) | zamjena za `season_pack_card.gd`: slojevi, ime, oznaka, 6 cvjetova (`SeasonFieldFlower`/sprite), info naljepnica, `UiCoinPrice` dugme; stanja iz `Seasons.can_unlock_free` / `owned` / `active` |
| **novo** `game/scripts/visual/season_card_art.gd` | 3 pečene teksture po kartici (sky+far, mid+near, rim) kao `TextureRect` s paralaksom; animirani spriteovi (fenjeri, mjesec, padalice, pjena…) i čestice **samo na kartici u fokusu** — jedan `SeasonAmbient` koji se premješta na tu karticu (≤ 24), ostale kartice mirne |
| **novo** `game/data/seasons/season_card_motions.json` | po sezoni: koji element, kako (drift / fall / rise / float / twinkle / streak / swing / phases), period, amplituda — isto kao tabela § 4 |
| **novo** `game/assets/ui/season_cards/<id>/*.png` + `motifs/*.svg` | pečeni slojevi iz ui-art SVG-ova (alat u `tools/`, 1016×677 ili 0,75 za slabe telefone) + `.import` |
| **novo** `game/scripts/ui/season_sheet.gd` (+ `.tscn`) | pop-up: rast iz rect-a kartice (Tween na `clip` kontejner), `SeasonBackdropView` + spotovi iz `SeasonField` logike, `SeasonAmbient`, `season_field_flower.gd` (rast T1→T3), Pip preko `UiPip` + hod iz `season_field_pip.gd`; ladica (čipovi, bina + detalj kao `flower_detail_sheet.gd`, tier dugmad, `UiCoinPrice` L) |
| **novo** `game/assets/ui/flower_bg/<sezona>/<cvijet>_t<n>.png` (+ `.import`) | bina: ui-art pozadine pečene na 320 px (116 dp × 2,667), 144 × ~40 KB ≈ 6 MB; zrake i prsten kao zaseban sprite koji se vrti (ili `_draw` port `gen_flower_bg.py`) |
| `game/scripts/visual/ui_shop_v2.gd` | novi tokeni (rubovi liste, ladica, oznake, boje po cvijetu) |
| `game/scripts/economy/seasons.gd` | bez promjene (`unlock_free`, kupovina za coine postoje) |
| testovi | `season_shop_list_smoke` (3 kartice pune visinu na 1080×1920 / 2340 / 2400, nikad 1920 konstanta), `touch_scroll_smoke` proširenje (tap na puštanje, skrol ne kupuje), `season_sheet_smoke` (otvori/zatvori, kupovina dva tapa, Need more, besplatna spremna), Reduce motion provjera, `screen-matrix.ps1` slike |

## 10. Performanse (procjena)

Lista (3 vidljive kartice):
- Po kartici 3 teksture + ~10–25 animiranih spriteova + 6 cvjetova + tekst/dugme ≈ 35–45 crtanja;
  ukupno ~110–140 s zaglavljem i navigacijom (danas Shop ~80–100).
- CPU: ≤ 24 stvari u pokretu (samo kartica u fokusu) + 6 cvjetova koji se njišu. Paralaksa = pomjeranje 3 teksture (besplatno).
- Memorija: pečena kartica 1016×592 × 3 sloja ≈ 7 MB; drže se vidljive ±1 (5 kartica) ≈ 35 MB.
  Slab telefon: slojevi na 0,75 (~20 MB) ili 2 sloja.
- Off-screen kartice se ne crtaju i ne računaju (mockup radi isto).

Pop-up:
- Isti dijelovi kao Home polje (`SeasonBackdropView` mreža, `SeasonAmbient` ≤ budžet, 13 cvjetova, Pip rig)
  + ladica (~25 crtanja) + bina (2 teksture u pretapanju, 2 rotirana spritea, ≤ 15 iskrica — jednokratno, ne petlja).
  Lista ispod je `visible = false` dok pop-up pokriva ekran.
  Cijena ≈ Home ekran, koji već radi na telefonima.
- Rast iz kartice: jedan `clip` pravougaonik (Tween), bez ponovnog crtanja sadržaja.

Lite način (frejm > 20 ms dvije sekunde zaredom): pola čestica, bez paralakse, mjesec bez pretapanja.
Procjena za slab telefon (Mali-G52 klasa): lista 55–60 FPS, pop-up kao Home.
Napomena: mockup u headless Edgeu (softversko crtanje) nije mjerilo za telefon — mjeriti u Godotu
(`hub_switch_bench` stil) poslije prvog prototipa.

## 11. Otvorena pitanja (za vlasnika)

1. **Redoslijed sezona.** Sada fiksni kao Home i Journal. Alternativa: kupljene/aktivna prvo ili
   „sljedeća za kupiti" prva. **Preporuka: fiksni** — igrač uvijek zna gdje je koja sezona, a stanje se
   vidi na oznaci i dugmetu; lista se otvori na aktivnoj sezoni ako nije u prve tri (bez preskakanja).
2. Besplatne sezone (Country → Amber) prvi put u Shopu — slažeš li se? (Danas se otključavaju na Homeu.)
3. Tap na karticu otvara pop-up, a dugme kupuje odmah (dva tapa). Ili sve kupovine samo kroz pop-up?
   Preporuka: oboje, kao danas.
4. Coming soon kartica za 9. sezonu: prikazati sada ili tek kad je sezona blizu? Preporuka: prikazati bez datuma.
5. Pip u pop-upu nosi tvoj trenutni skin ili uvijek Classic? Mockup: Classic. Preporuka: tvoj skin.
