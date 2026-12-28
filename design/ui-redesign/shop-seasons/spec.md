# Shop › Seasons — specifikacija mockupa

Prijedlog redizajna taba **Seasons** u Shopu i pop-upa sezone. Samo mockup: u `game/` nema koda.
Kratki pregled za vlasnika: `docs/04-experience/ui-redesign/shop-seasons.md`.

- `index.html` — klikabilan prototip (Edge/Chrome, direktno `file://`). Treba UI kit v1.2 u `../kit/`
  (`motion.js`, `audio.js`, `components.js`; grana `claude/ui-kit-f5144a`, b58d5a1) i zvukove iz
  `claude/redesign-sfx-dc426e` (7a2a80a: `bloom_step`).
- `png/` — 39 slika: 32 na 1080×2400, 7 na 1080×1920. `png/opis.json` = kratak opis svake slike i videa.
- `video/` — `shop_seasons_demo.mp4` (18 s: lista → pop-up → Pip → kupovina) i
  `shop_seasons_list_tour.mp4` (14 s: svih 9 kartica s animacijama), oba **sa zvukom**, GIF-om i posterom;
  `*_sfx.json` = koji zvuk kad.
- **Faza 2:** pokret i zvuk su po igri (pravilo vlasnika „igra je uzor"). Varijante za poređenje:
  `?snap=1` (lista s lijepljenjem), `?amb=1` (ambijent Shopa), `?parallax=1` (paralaksa), `?mute=1`.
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
  Tabovi su živi kao `shop_tab_bar.gd`: bijeli slotovi, breskvin palac klizi 0,2 s CUBIC OUT, `ui_tab` na dodir.
  Looks i Boosters pokažu napomenu da su svoji mockupi (krug 5, `../_konzistentnost.md`).
- Lista ispod tende: rub gore 16, dolje 12, razmak 9.
- **Tri kartice uvijek pune cijeli tab:** `visina kartice = floor((visina liste − 16 − 12 − 2·9) / 3)`.
  Visina liste se čita iz stvarnog prostora, nikad konstanta.
  - 1080×2400: kartica 222 px (592 u igri). 1080×1920: 162 px (432 u igri). Viši telefon = viša kartica.
- Kartica: lijevo 12, širina 381, radijus 20, obrub 2,5 ink, tvrda sjena 6 px. Aktivna sezona: zlatni prsten.
- Bez trake skrola (igra je nema).

### Redoslijed
Fiksni katalog, isti kao Home i Journal: Country Bloom, Frost Orchard, Lantern Meadow, Amber Canopy,
Moonlit Warren, Coral Tide, Starfall Glade, Ember Fen, pa **Coming soon** (Rainpetal Hollow) na kraju.
Besplatne sezone prvi put su u Shopu (danas su samo plaćene). Pitanje za vlasnika: § 11.

### Skrol
- Kao `TouchScroller` u igri: povlačenje 1:1; skrol kreće poslije 12 px igre (4,5 dp) i ako je potez
  1,2× više uspravan nego vodoravan; brzina se glatko prati (lerp 0,6).
- Puštanje: inercija v·e^(−4,5t), najmanje 240, najviše 6000 px igre/s; staje ispod 30 px/s i na rubu.
  Prst stajao > 0,08 s prije puštanja → bez inercije. Novi dodir zaustavi inerciju. Bez gume i bez lijepljenja.
- **Tap na puštanje**; čim skrol krene, pritisnuto dugme se otpusti bez klika (`cancel_press`).
- Točkić miša: 1/8 visine liste po zarezu (samo prototip).
- Stranica iza kartica je mirna (`#FBEDD7`). Nema ulaznog pomaka liste.
- `?snap=1`: stara verzija (lijepljenje po kartici 0,36 s, guma, `ui_swipe`), samo za poređenje.

## 3. Kartica sezone

Slojevi (ui-art, 1080×720, `xMidYMax slice` — dno uvijek vidljivo, vrh se reže na nižim karticama):
`sky · far · mid · near · rim · fx`. Panorama je mirna kao u igri. Paralaksa (sky 30, far 18, mid 8, fx 4 px)
je samo varijanta `?parallax=1`.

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
| Nema dovoljno coina | — | „**3,550** more coins" + traka do cijene | ravno sivo „🪙 10,000" | tresenje 0,32 s + `ui_denied` + puls coin čipa + oblačić „Need 3,550 more coins" 1,6 s |
| Kupljena | Yours | „6 flowers · 1 Epic" | breskva „🏠 Open on Home" | postavi aktivnu, ide na Home |
| Aktivna | Playing now | „🏠 On your Home now" | breskva „Open on Home" | ide na Home |
| Besplatna, napredak | Free | dva reda: 🪙 4,500/4,500 ✓ i 🌸 31/45 s trakama | ravno „🔒 Unlock" | tresenje + „Grow 14 more Crystal Peony" |
| Besplatna, spremna | Free | oba reda ✓ | mint „Unlock" | → potvrda → otključa (troši coine + T3 cvijeće, postaje aktivna) |
| Besplatna, lanac | Free | „🔒 After Lantern Meadow · Free · unlocks with progress" | nema | tap na karticu = pop-up |
| Coming soon | Coming soon | „Free season · Arrives in a later update" | nema | pop-up s „?" cvijećem |

Bez tajmera, bez „ograničeno", bez popusta (Pillar 2). Traka od 3 s u potvrdi je samo zaštita od
slučajnog dvostrukog tapa (danas isto u `UiCoinPrice`, `T_CONFIRM_TIMEOUT`).

### Kupovina — kao u igri
Dugme (kit, `UiCoinPrice` / `ShopBuyButton`):
- pritisak: lice odmah 4 px igre dolje; tap na puštanje;
- svaka promjena stanja: pop 1,06 (0,088 s gore + 0,132 s BACK); Reduce motion bez popa;
- potvrda: traka se skuplja 3 s linearno, pa dugme vrati cijenu;
- kupljeno: „✓ Yours" 0,6 s + prsten 0,42 s CUBIC OUT (0,3 → 1,6 visine, 12 px igre, `#FFF5D1`); RM bez prstena;
- nema coina: koraci −12 / +12 / −8 / +8 / 0 px igre po 0,064 s; oblačić `NeedCoinsBubble` (0,9 → 1, 0,15 s BACK, 1,6 s).

Poslije kupovine (kartica ili pop-up): `coins_spend`, broj u zaglavlju skoči (bez popa), „−10,000" pada
60 px za 0,6 s (kit `spendPop`). Besplatna sezona: `unlock` + tihi toast „X unlocked".
Nema praska, talasa cvijeća, pečata ni toasta za plaćenu sezonu (igra ih nema).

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

Reduce motion: sve stoji na mjestu iz umjetnosti (čestice vidljive, mirne), mjesec pun.

## 5. Pop-up sezone

### Ulaz i izlaz
Kao prelaz Home kartica → polje u igri (`season_stage._run_field_tween`):
- Tap na karticu (`field_open`): isječak se širi od pravougaonika kartice do cijelog ekrana,
  radijus 20 → 0, **0,56 s CUBIC IN-OUT**. Zaglavlje igre i navigacija ostaju ispod.
- Vrh (coini, X) i ladica ulaze u 60–92 % prelaza: alpha + 16 px igre, ease out.
- Cvijeće ulazi po formuli igre (početak 0,2, korak 12/560, alpha 100/560, skala 200/560) u T1.
  Poslije otvaranja polje raste T2 pa T3: talas 0,42 s BACK, razmak 0,08 s po mjestu (`GROW_STAGGER`). Tiho.
- Ambijent sezone se pojavi (0,3 s) tek kad je pop-up otvoren.
- Pip stoji na svom mjestu i mahne (`greet`) kad se pop-up otvori.
- Zatvaranje: X (`ui_back` + `field_close`) ili sistemski back (`field_close`) → ista putanja nazad,
  0,44 s × koliko je pop-up otvoren.
- Reduce motion: trajanja × 0,55, cvijeće odmah T3, bez rasta i bez `bloom_step`.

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
   - Tierovi se sami nižu T1 → T2 → T3 (korak 0,45 s) kad se pop-up otvori i kad izabereš cvijet:
     pozadina se pretapa (0,22 s CUBIC IN-OUT), cvijet izraste (0,42 s BACK). Izabrani tier ima ink obrub.
     Zvuk `bloom_step`: T1 tih, T2 `step 1`, T3 `step 2`.
     Tap na T1 / T2 / T3 pokaže taj tier (`ui_tab`, bez `bloom_step`; dodirna zona 48 px).
   - Bina je mirna (pozadina ui-art tog tiera); nema vrtnje zraka ni iskrica (to bi bila treća petlja).
   - Sadržaj: „6 flowers · Home meadow · Run path · Pip moments".
   - Napomena + veliko dugme (54 px, cijela širina): ista stanja kao kartica (§ 3).
     Besplatna sezona: dva reda uslova (ikona, naziv, traka, broj, ✓).
6. Niži telefon (< 800 px visine, npr. 1080×1920): zbijena ladica (čipovi 44, bina 84, tierovi 34,
   dugme 50) da polje ostane veliko.

### Pozadina prati cvijet
Izbor cvijeta (čip ili cvijet na polju, `ui_tap`) za 0,22 s CUBIC IN-OUT (`homeCard.swap`) pretopi: sjaj neba
(radijalni, boja cvijeta), boju ladice (krem + 55 % meke boje cvijeta) i binu (ui-art pozadina tog cvijeta).
Detalj (ime, rijetkost) ulazi 0,2 s CUBIC OUT (`tab`). Boje: ui-art `palettes.json` (glavna = kristal, akcent = latica).
Na polju se ispod svih mjesta tog cvijeta pojavi prsten (0,2 s) i stoji — bez pulsa (petlje ekrana su ambijent + njihanje).
Reduce motion: samo boja, bez pokreta.

### Pip (igra se s njim)
- **Tap na Pipa:** reaguje odmah, niz giggle → hop → huff → flop (`_tap_pip`: korak ide dalje ako je
  tap u roku 3 s, inače ispočetka; poslije klipa + 0,3 s odmora Pip nastavi). Zvuk `PIP_TAP_SFX`
  (`pip_pop` / `pip_thump` / `pip_bonk`), 0 dB.
- **Tap na tlo** (`ui_tap`): Pip hopka do te tačke, 280 px igre/s (`PIP_VISIT_SPEED`), 0,35–2,8 s,
  ubrzanje 0,15 s, pa stane.
- **Tap na cvijet ili čip** (`ui_tap`): cvijet klimne 6°·sin(2π·2t)·(1−t), 0,36 s (`play_nudge`);
  Pip hopka do najbližeg takvog cvijeta, stane pored njega i njuši (`sniff`) ili se divi (`admire`, za Epic).
- Sam od sebe: sezonski klip na +2,9 s pa svakih 13 s (npr. Coral: `ct_bubble` / `ct_shell`,
  Frost: `fo_snowflake` / `fo_shake`), mirni klipovi svakih 5,5 s (`idle_look`, `ear_twitch`, `groom`,
  `periscope`, `sniff`).
- Poslije kupovine: `binky` pa `greet`.
- Pip ostaje u zoni polja (od 40 % do 78 % visine polja, 26 px od rubova). Z-red po dubini (iza / ispred cvijeća).
- Klipovi života su −6 dB (kao u igri).
- Reduce motion: Pip klizi do cilja bez skoka; bez samostalnih klipova.

### Coming soon (Rainpetal Hollow)
Polje iz prijedloga kita s kišom, Pip, šest „?" čipova, tekst „Six rain-loving flowers — Revealed when the
season arrives. No dates, no rush — it will be free for everyone." Napomena: „Free · 8,500 coins + 55 Amber
Magnolia". Dugme „Coming soon" ugašeno. Bez datuma i odbrojavanja.

## 6. Tapovi — sažetak

| Gdje | Tap |
|------|-----|
| Kartica (bilo gdje osim dugmeta) | pop-up te sezone |
| Dugme na kartici | kupovina / otključavanje / Open on Home (isto kao pop-up) |
| Povlačenje liste | skrol s inercijom (`TouchScroller`), bez lijepljenja |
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
| Skrol | inercija | inercija (skrol nije animacija, kao u igri) |
| Čestice i animirani detalji kartica | kreću se | stoje (vidljive) |
| Mjesec | 8 faza | pun |
| Pop-up ulaz/izlaz | iz kartice 0,56 / 0,44 s | isto, × 0,55 |
| Polje u pop-upu | raste T1 → T3 | odmah T3, tiho |
| Pip | hoda, klipovi, tap reakcije | klizi bez skoka, tap reakcije |
| Dugme (pop, prsten) | pop 1,06, prsten 0,42 s | bez popa i prstena; „✓ Yours" ostaje |
| Tresenje dugmeta | 0,32 s | nema (oblačić ostaje, bez rasta) |
| „−N" i broj coina | pad 60 px, 0,6 s | kit `spendPop` |
| Boja po cvijetu | pretapanje 0,22 s | ostaje (nije pokret) |
| Bina cvijeta | tier T1 → T3 | odmah T3, tiho |

## 8. Skalabilnost

- **Nova sezona = podaci:** red u `seasons.json` + recept u `seasons_kit.json` + kartica iz ui-art
  pipelinea (6 slojeva + motivi) + red animacija u `season_card_motions.json` (§ 9) + 18 pozadina cvijeća iz
  `gen_flower_bg.py` (6 cvjetova × 3 tiera). Lista sama raste.
- Sezona bez ui-art kartice (kao Rainpetal sada): kartica se crta iz recepta kita (`card`) + ambijent.
- Visina: tri kartice iz stvarne visine liste; provjereno na 1080×2400 i 1080×1920.
  Viši (21:9) = više umjetnosti na vrhu kartice. Tablet (širi): kartica ostaje 381 dp, centrirana.
- Dugi nazivi: ime ide u jedan red, lijevo od oznake (~250 px; najduži danas „Coral Tide Garden" ≈ 190 px). Duže ime → 19 px pa dva reda. Tagline se reže s „…".
- 20+ sezona: lista ostaje ista (inercija); ništa se ne crta van ekrana.

## 9. Godot plan (kad vlasnik odobri)

| Fajl | Šta |
|------|-----|
| `game/scripts/ui/shop_screen.gd` | `_queue_seasons()`: sve sezone (besplatne + plaćene) iz `SeasonCatalog` u katalog redu + Coming soon red; umjesto VBox-a nova lista |
| **novo** `game/scripts/ui/season_shop_list.gd` | `ScrollContainer` + `TouchScroller` (kao ostale liste); visina kartice iz `size.y` (tri u ekranu); tap na puštanje; crta samo vidljive ±1 |
| **novo** `game/scripts/ui/season_shop_card.gd` (+ `.tscn`) | zamjena za `season_pack_card.gd`: slojevi, ime, oznaka, 6 cvjetova (`SeasonFieldFlower`/sprite), info naljepnica, `UiCoinPrice` dugme; stanja iz `Seasons.can_unlock_free` / `owned` / `active` |
| **novo** `game/scripts/visual/season_card_art.gd` | 3 pečene teksture po kartici (sky+far, mid+near, rim) kao `TextureRect` (mirne); animirani spriteovi (fenjeri, mjesec, padalice, pjena…) i čestice **samo na kartici u fokusu** — jedan `SeasonAmbient` koji se premješta na tu karticu (≤ 24), ostale kartice mirne |
| **novo** `game/data/seasons/season_card_motions.json` | po sezoni: koji element, kako (drift / fall / rise / float / twinkle / streak / swing / phases), period, amplituda — isto kao tabela § 4 |
| **novo** `game/assets/ui/season_cards/<id>/*.png` + `motifs/*.svg` | pečeni slojevi iz ui-art SVG-ova (alat u `tools/`, 1016×677 ili 0,75 za slabe telefone) + `.import` |
| **novo** `game/scripts/ui/season_sheet.gd` (+ `.tscn`) | pop-up: rast iz rect-a kartice kao `season_stage._run_field_tween` (Tween na `clip` kontejner), `SeasonBackdropView` + spotovi iz `SeasonField` logike, `SeasonAmbient`, `season_field_flower.gd` (rast T1→T3), Pip preko `UiPip` + hod iz `season_field_pip.gd`; ladica (čipovi, bina + detalj kao `flower_detail_sheet.gd`, tier dugmad, `UiCoinPrice` L) |
| **novo** `game/assets/ui/flower_bg/<sezona>/<cvijet>_t<n>.png` (+ `.import`) | bina: ui-art pozadine pečene na 320 px (116 dp × 2,667), 144 × ~40 KB ≈ 6 MB; zrake i prsten kao zaseban sprite koji se vrti (ili `_draw` port `gen_flower_bg.py`) |
| `game/scripts/visual/ui_shop_v2.gd` | novi tokeni (rubovi liste, ladica, oznake, boje po cvijetu) |
| `game/scripts/economy/seasons.gd` | bez promjene (`unlock_free`, kupovina za coine postoje) |
| testovi | `season_shop_list_smoke` (3 kartice pune visinu na 1080×1920 / 2340 / 2400, nikad 1920 konstanta), `touch_scroll_smoke` proširenje (tap na puštanje, skrol ne kupuje), `season_sheet_smoke` (otvori/zatvori, kupovina dva tapa, Need more, besplatna spremna), Reduce motion provjera, `screen-matrix.ps1` slike |

## 10. Performanse (procjena)

Lista (3 vidljive kartice):
- Po kartici 3 teksture + ~10–25 animiranih spriteova + 6 cvjetova + tekst/dugme ≈ 35–45 crtanja;
  ukupno ~110–140 s zaglavljem i navigacijom (danas Shop ~80–100).
- CPU: ≤ 24 stvari u pokretu (samo kartica u fokusu) + 6 cvjetova koji se njišu. Panorame su mirne.
- Memorija: pečena kartica 1016×592 × 3 sloja ≈ 7 MB; drže se vidljive ±1 (5 kartica) ≈ 35 MB.
  Slab telefon: slojevi na 0,75 (~20 MB) ili 2 sloja.
- Off-screen kartice se ne crtaju i ne računaju (mockup radi isto).

Pop-up:
- Isti dijelovi kao Home polje (`SeasonBackdropView` mreža, `SeasonAmbient` ≤ budžet, 13 cvjetova, Pip rig)
  + ladica (~25 crtanja) + bina (2 teksture u pretapanju, mirne).
  Lista ispod je `visible = false` dok pop-up pokriva ekran.
  Cijena ≈ Home ekran, koji već radi na telefonima.
- Rast iz kartice: jedan `clip` pravougaonik (Tween), bez ponovnog crtanja sadržaja.

Lite način (frejm > 20 ms dvije sekunde zaredom): pola čestica, mjesec bez pretapanja.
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
6. Pitanja poslije faze 2 (lista, ambijent, `bloom_step`, „Open on Home", besplatna sezona, Pip poslije kupovine,
   paralaksa, Reduce motion): `docs/04-experience/ui-redesign/shop-seasons.md` § Pitanja poslije faze 2.

## 12. Zvuk (faza 2)

Kit `audio.js` pušta zvukove iz `game/data/audio/sounds.json` (glasnoća, visina, cooldown, nizovi kao u igri).
Puna mapa: `docs/04-experience/ui-redesign/shop-seasons.md` § Mapa zvukova.
Ukratko: `field_open` / `field_close` (pop-up), `ui_tap` (Buy, čip, cvijet, tlo), `coins_spend` / `unlock`,
`ui_denied`, `ui_play`, `ui_tab` (ručni tier), `bloom_step` (bina sama, T2 i T3), Pip `PIP_TAP_SFX` i klipovi.
Ambijent `amb_shop_seasons` je tih po defaultu; `?amb=1` ga pali dok se gleda lista.
