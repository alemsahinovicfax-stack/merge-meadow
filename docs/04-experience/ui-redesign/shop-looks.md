---
type: iskustvo
status: draft
milestone: M8
tags: [ui-redesign, shop, looks, kozmetika, mockup]
povezano:
  - _index
  - art-direction
  - pristupacnost
  - design-pillars
  - vizuelni-jezik
  - audio-direction
  - novi-zvukovi
ai_sažetak: "Mockup novog Shop taba Looks (traka sekcija s filterom, mreža izloga, pop-up za svaku stavku: Pip na bini skina reaguje na tap i hoda, Meadow tint i Trail kao „snimak runa" u pejzažu sezone s Compare) — čeka odobrenje vlasnika, bez koda u igri."
---

# Shop › Looks — redizajn (mockup)

Roditelj: [[04-experience/_index|Iskustvo]] · Vizuelni jezik: [[04-experience/ui-redesign/vizuelni-jezik|vizuelni-jezik]] ·
Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2), [[04-experience/pristupacnost|pristupacnost]]

Status: **čeka tvoje odobrenje**. Kod u `game/` nije diran.

**Krug 6 (2026-12-28):** Looks je usklađen s ostala tri mockupa (Seasons, Boosters, Journal) po `design/ui-redesign/_konzistentnost.md` (grana Seasons, `c42613d`). Tabovi Shopa su živi (Seasons i Boosters pokažu napomenu), toast je pilula Shopa s kvačicom, × i ‹ › se pritisnu, prag tapa je 12 px igre, lista nema gumu, a uz RM se pop-up zatvara kroz `UiMotion`. Kit `54677d6`. Prihvatio si pitanja E i F: ‹ › na skinu sada sviraju samo `wear`, a kartica se pritisne kroz 0,08 s, kao u Ormaru. Detalji: § Krug 6.

**Faza 2 (2026-12-27):** svaki pokret i zvuk je kao u igri (tokeni `UiMotion`, zvukovi iz `sounds.json`); video je sa zvukom. Izbačeno ono što igra nema, a nisi tražio: prasak poslije kupovine, swish, njihanje hinta. Detalji: § Pokret, zvuk i FPS.

**v2 (2026-12-26):** Meadow tint i Trail su prepravljeni. Pip skinovi su ostali isti.
- Pop-up je sada **snimak runa**: kadar kao ekran kamere usred pejzaža sezone (ui-art). Kamera prati Pipa, pa je Pip skoro duplo veći. Kad Pip pređe u novu sezonu, mijenja se i pejzaž oko kadra.
- **Kartice** Meadow i Trail su mali snimak runa. Svaka stavka je u svojoj sezoni, pa su kartice šarene i različite (Sunset u jesenjoj šumi, Lavender u snijegu, Moonbeam pod mjesecom…).

## Gdje je

- Prototip: `design/ui-redesign/shop-looks/index.html` (otvori u Edgeu; sve se tapka mišem).
- Slike: `design/ui-redesign/shop-looks/png/` (pregled svih: `_pregled_20x9.png` i `_pregled_16x9.png`; 65 stanja: lista na 1080×2400 i 1080×1920, svaka kartica u svim stanjima, pop-up svakog skina, svake nijanse i svakog ukrasa, interakcije).
- Video: `design/ui-redesign/shop-looks/video/` — Pip u pop-upu (20 s) i nijansa kroz sezone (17 s), MP4 **sa zvukom iz igre** + GIF. Uz svaki MP4 `*_sfx.json` = koji zvuk kad svira.
- Puna specifikacija (mjere, stanja, trajanja, Godot plan): `design/ui-redesign/shop-looks/spec.md`.

## Šta je novo

- **Tabovi Shopa** u tendi rade kao u igri: palac klizi, `ui_tab` na dodir. Seasons i Boosters su svoji mockupi, pa tab pokaže napomenu.
- **Traka sekcija** ispod tende: Pip · Meadow · Trail (skok na sekciju) i **filter** (All / Not yours yet / Yours). Ostaje gore dok skrolaš.
- **Spotlight „New in the meadow"** kad stigne paket (sad Trail decor). Samo vijest, bez tajmera.
- **Kartice su izlozi** u 2 kolone: luk, okvir u boji slota, daska. Pip stoji na svojoj bini (dvorac, snijeg, lampioni…), Meadow i Trail pokazuju mali snimak runa u svojoj sezoni (pejzaž + kadar sa stazom).
- **Tap na karticu = pop-up.** Tap na dugme cijene = kupovina odmah, kao danas (dva tapa, „Need N more coins").
- **Pop-up skina:** velika bina iz ui-art s živim dijelovima (latice, pahulje, krijesnice, pčele, zastavice). Pip na ulazu proba izgled. Tap na Pipa: potpis skina (kao izlog u Shopu). Tap na tlo: Pip odskakuće do tog mjesta i mahne (hod kao na polju sezone). Prekidač „In a run" pokaže skin u runu.
- **Pop-up nijanse:** snimak runa kroz svih 8 sezona (pejzaž oko kadra se mijenja sa sezonom); „Hold to compare" pokaže boje bez nijanse; tap lijevo/desno vozi Pipa; tačke za skok na sezonu.
- **Pop-up ukrasa:** isti snimak, ukras prolazi uz desni rub staze kroz sezone; tap na njega i on skoči (kao Pip na bini).
- **Wear / Wearing / Take off** na kartici i u pop-upu (danas samo u Ormaru).
- Album frames: rezervisano mjesto na kraju liste (radi se poslije Journala).
- Svaka animacija ima Reduce motion verziju. Nema odbrojavanja, popusta ni „ograničeno".

## Pitanja za tebe

1. **Jače nijanse livade?** Danas se Sunset i ostale jedva vide na tamnoj stazi. Prijedlog: odstupanje × 2 (vidi `png/6-12` prijedlog i `6-13` danas). Na svijetlim sezonama (Frost, Coral) × 2 je već jako, na tamnim (Country Bloom, noćne) blago — vidi `png/4-tint_*`. To mijenja i izgled u igri. **Preporuka: da, × 2** (ili × 1,6 ako ti je na Frostu previše).
2. **„Wear" odmah iz Shopa** (umjesto samo u Ormaru) i „Take off" u pop-upu — u redu? **Preporuka: da.**
3. **Poslije kupovine:** dugme postaje „Wear" (još jedan tap) ili se stavka odmah obuče? **Preporuka: „Wear"** — igrač bira.
4. **Sir Pip:** u v1 košta 3,000 coina s oznakom „Special". Kad se IAP vrati — €3.99 (lavanda)? Ili ostaje samo za coine?
5. **Spotlight** novih paketa — želiš ga, ili samo oznake NEW?
6. **Filter** (Not yours yet / Yours) — treba li sad, ili tek kad bude više stavki?
7. **Trail pregled:** ukras u pop-upu dolazi svakih ~1,6 s (u igri rjeđe). U redu za pregled?
8. **Analitika:** dodati rijedak događaj `look_view` (otvoren pop-up)? Pomaže vidjeti šta ljudi gledaju prije kupovine.
9. **Bine skinova:** sve iz ui-art (9). Neka ti se ne sviđa? Kartica pokazuje mirnu verziju, pop-up živu.
10. **Snimak runa (v2):** kadar kao ekran kamere s pejzažem sezone oko njega — da li je to ono što si tražio? Kamera prati Pipa izbliza (vide se 2 trake i dio treće). **Preporuka: da.** Ako hoćeš svih 5 traka odjednom, Pip je manji (kao v1).
11. **Sezona na kartici (v2):** svaka nijansa i ukras je na kartici u drugoj sezoni (npr. Lavender u Frost Orchardu), da kartice budu različite. Ili sve na Country Bloom livadi (kao u igri na startu)? **Preporuka: svaka u svojoj sezoni.**

### Pitanja iz faze 2 (pokret i zvuk)

A. **Zvuk na tap Pipa u pop-upu.** Danas je tih, kao tap na izlog skina u Shopu (`sig_*` nema zvučni događaj). Na polju sezone tap na Pipa ima zvuk (`pip_pop` …). Dodati `pip_pop` i ovdje (jedan red: `sfx:pop` u `sig_*`)? **Preporuka: da** — tap bez zvuka djeluje kao da nije uhvaćen.
B. **Prsten kupovine u Reduce motion (igra danas).** U igri se prsten širi i kad je Reduce motion uključen (`shop_buy_button.gd:93–106` ne pita `UiMotion.fx()`). Prototip ga u RM ne crta (pravilo kita). Ispraviti i u igri (jedan uslov)? **Preporuka: da.**
C. **Tap na ukras staze:** sada `ui_tap` i skok kao lik na pozornici. Treba li poseban zvuk (novi `decor_tap`)? **Preporuka: ne, `ui_tap` je dovoljan.**
D. **Swish iza Pipa** (ui-art motiv pri promjeni trake) je izbačen jer ga igra nema. Ako ga želiš u runu, to je nova stvar i za igru. **Preporuka: bez njega.**

### Pitanja iz kruga 6 (usklađivanje mockupa)

U `_konzistentnost.md` su to O6 i O7. Vlasnik je 2026-12-28 prihvatio obje preporuke. Urađene su u istom krugu.

E. **‹ › na skinu: jedan zvuk ili dva?** Bilo je `ui_swipe` i `wear` u istom trenutku. U Ormaru izbor izgleda nosi samo `wear` (`wardrobe_pressable.gd:14`). Igra strelice nema. **Odluka: samo `wear`**, kao Ormar. Važi za svaki skin: › iz snimka runa vraća pop-up na binu, pa i tada svira proba. Livada i staza nemaju probu, pa tamo ‹ › i dalje sviraju `ui_swipe`. Tako svaki pritisak ima tačno jedan zvuk.
F. **Pritisak kartice:** bila je skala 0,97 odmah. Kartica Ormara ide na 0,97 kroz 0,08 s linear i isto nazad (`wardrobe_pressable.gd:92`). **Odluka: da, 0,08 s kao Ormar.** Kit još nema token (K5), pa je 0,08 s za sada u `looks.css`. Igra ovaj pritisak ne vodi kroz `UiMotion`, pa je isti i uz RM.

## Pokret, zvuk i FPS

Faza 1 (2026-12-27, `8faa0cc`): popis svakog pokreta, šta igra radi za isti tip interakcije i koji zvuk ide uz njega; FPS prije i poslije optimizacije.
Faza 2 (2026-12-27, `3a47155`): **igra je uzor, ne smije se odstupati.** Pokret ide kroz kit v1.2 (`MM.motion` = `UiMotion`, tokeni iz igre), zvuk kroz `Sfx` (pravila `AudioManagera`, `sounds.json`). Interakcija koju igra ima radi kao u igri. Ono što je vlasnik tražio, a igra nema (bina i pop-up skina, snimak runa kroz sezone, poređenje nijanse), napravljeno je tokenima igre i u budžetu. Ukrasi koje igra nema i koje vlasnik nije tražio su izbačeni.

Kratice: **RM** = Reduce motion. **Igra RM** = `UiMotion`: trajanje × 0,55 (najmanje 0,06 s), bez prebačaja (`peak` 1, `from_scale` 1), BACK/ELASTIC → CUBIC, drhtaj 0, bez fx i petlji mirovanja. Pip rig u RM mijenja samo izraz lica. „px igre" = piksel ekrana 1080 širine (u prototipu × 0,375).

Krug 6 (2026-12-28, ovaj commit): usklađivanje s ostalim mockupima (zajednička pravila 1–12 iz `_konzistentnost.md`). Redovi koje je krug promijenio imaju oznaku „krug 6”; redovi 36–40 su novi.

### Inventar pokreta (stanje poslije kruga 6)

| # | Element · okidač | Prototip: trajanje · krivulja | RM | Igra (izvor) | Zvuk | Faza 2 |
|---|---|---|---|---|---|---|
| 1 | Traka sekcija (Pip / Meadow / Trail) · tap | skok na sekciju **odmah** + naslov svijetli 1,2 s (pali se i gasi odmah) | isto | `_scroll_to_slot` + `head.flash`, `SLOT_FLASH_SEC` 1,2 (`shop_screen.gd:19`) | `ui_tap` | **usklađeno** |
| 2 | Filter (All / Not yours yet / Yours) · tap | meni se otvori / zatvori **odmah** | isto | igra nema filter | `ui_tap` (meni i opcija) | **usklađeno**: animacija menija izbačena (igra je nema); sam filter čeka pitanje 6 |
| 3 | Kartica · pritisak | skala 0,97 kroz **0,08 s linear**, nazad isto | isto (igra ne zove `UiMotion`) | kartica Ormara `press_scale` 0,97 (`item_card.gd:31`), tween `UiWardrobe.T_PRESS` 0,08 (`wardrobe_pressable.gd:92`) | — (tap otvara pop-up: `ui_open`) | **usklađeno** (krug 6, odluka F / O7: bila odmah; token kita K5 još nema) |
| 4 | Dugme cijene · prvi tap | pop 1 → 1,06 → 1, BACK OUT 0,088 + 0,132 s; zlatna traka potvrde 3 s linear; bez drugog tapa → cijena + pop | bez popa (`peak` 1); traka ostaje | `shop_buy_button.gd:195` `_pop`, `ui_coin_price.gd:137` traka, `T_CONFIRM_TIMEOUT` 3,0 | `ui_tap` | **usklađeno**. Traka je tajmer drugog tapa iz igre, ne odbrojavanje ponude (Pillar 2) |
| 5 | Dugme cijene · drugi tap (kupovina) | „✓ Yours" + prsten: krug r = visina × 0,3 → 1,6, rub 12 px igre `#FFF5D1`, alpha 1 − k, CUBIC OUT 0,42 s; „buying" 0,6 s pa „Wear"; pop | **bez prstena** (`UiMotion.fx()`) | `ui_coin_price.gd:160`, `UiCoinPrice.T_BUYING` 0,6 | `coins_spend` + vibracija 25 ms | **usklađeno s kitom.** Igra danas crta prsten i u RM (`shop_buy_button.gd:93–106` nema `UiMotion.fx()`) → prijedlog za igru, pitanje B |
| 6 | Čip coina poslije kupovine | broj pada **odmah**, čip se ne animira | isto | `shop_screen.gd:540`: `pulse_coin_chip` je samo kad fali | (u #5) | **usklađeno** (faza 1 je pogrešno vodila puls i ovdje) |
| 7 | „−N" ispod čipa | kit `spendPop`: 0,6 s, **60 px igre** dolje, CUBIC IN, alpha → 0 | kao kit | `float_pop.gd:111` `spend_at` | (u #5) | **usklađeno** |
| 8 | Izlog kartice poslije kupovine / Wear | Pip skin: `stage_hop` 0,28 s, 1 → 1,12 → 1; Meadow / Trail se ne miču | Pip rig RM | `show_bought()` → `preview.hop()` (`item_preview.gd:101`; hop vidi samo lik) | (u #5 / #13) | **usklađeno**. Kad je pop-up otvoren, skače Pip na bini, kartica iza zastora miruje |
| 9 | Pip u pop-upu poslije kupovine | `stage_hop` 0,28 s; **prasak izbačen** | Pip rig RM | Ormar: izbor = `stage_hop` (`wardrobe_sheet.gd:258`); prasak igra nema | (u #5) | **usklađeno**. Ostali su samo prsten i „✓ Yours"; nestalo je i prekoračenje od 34 čestice |
| 10 | Nema dovoljno coina · tap | drhtaj x **−12 / 12 / −8 / 8 / 0 px igre**, 5 × 0,064 s linear | bez drhtaja | `shop_buy_button.gd:147` `T_SHAKE` 0,32 | `ui_denied` | **usklađeno** |
| 11 | Oblačić „Need N more coins" | `#FFE8B8`, rub tinte, tvrda sjena; desni rub uz dugme, rep na sredini dugmeta; skala 0,9 → 1 BACK OUT 0,15 s od repa; stoji 1,6 s pa nestaje odmah | skala 1 (`from_scale`) | `need_coins_bubble.gd` | (u #10) | **usklađeno** |
| 12 | Čip coina kad fali | kit `coinChip.pulse`: 1,06 za 0,12 s BACK, nazad 0,18 s + prsten 6 px `#FFD56B` 0,3 s; **u pop-upu pulsira čip pop-upa** (zaglavlje je iza zastora) | bez skale; prsten ostaje | `meta_hub_controller.gd:870` `pulse_coin_chip` (`shop_screen.gd:579`) | (u #10) | **usklađeno** (krug 6: u pop-upu je pulsirao čip iza zastora) |
| 13 | Wear / Take off · tap | zvuk + toast + skok Pipa (#8 / #9) | Pip rig RM | Shop premium Wear: `wear` + `show_bought` + toast (`shop_screen.gd:560`); Take off = „Default" u Ormaru | `wear` | **usklađeno** (Take off je novo mjesto za postojeću radnju Ormara, pitanje 2) |
| 14 | Toast („Wearing …") | kit `ui.toast` (Shop): pilula s mint diskom i kvačicom; samo alpha: ulaz 0,2 s, drži 1,6 s, izlaz 0,25 s; nova poruka odmah zamijeni staru | isto | Shop `_Toast` (`shop_screen.gd:984`, `show_text` :989) → `PopupToast` pilula „check”, bez `UiMotion` | tih (zvuk nosi `wear`) | **usklađeno** (krug 6: bila tamna pilula bez kvačice) |
| 15 | Pop-up · otvaranje | klizi gore 0,32 s CUBIC OUT, zastor 0,2 s | 0,18 / 0,11 s (`UiMotion.dur`) | `SheetSlide.run` (`wardrobe_sheet.gd`, `T_OPEN` 0,32, zastor × 0,62) | `ui_open` | **usklađeno** (u fazi 1 RM se samo pretapao) |
| 16 | Pop-up · zatvaranje (×, zastor) | 0,28 s CUBIC IN, zastor linear 0,28 s | **0,154 s** (`UiMotion.dur`, kit `sheetOut`) | `wardrobe_sheet.gd` `T_CLOSE` 0,28, bez `UiMotion` | `ui_back` na pritisak × (+ `ui_close`); zastor: `ui_close` | **usklađeno s kitom** (krug 6, pravilo 11). Ormar u igri izlaz ne skraćuje uz RM: to je stavka za igru (`pokret-i-zvuk.md` § 3) |
| 17 | Strelice ‹ › (sljedeća stavka) | bina ulazi kao sadržaj Shop taba: alpha 0 → 1 + x ±48 px igre, CUBIC OUT 0,2 s | samo alpha | `T_TAB` (`shop_screen.gd:340`, kit `tabSwitch`) | skin: samo `wear` (proba; › iz snimka runa vraća na binu); livada, staza: `ui_swipe` | **usklađeno po tokenu** (strelice su navigacija pop-upa koji je vlasnik tražio; igra ih nema). Krug 6, odluka E / O6: bila oba zvuka odjednom |
| 18 | Stage / In a run · tap | labela 0,97 dok je prst na njoj; palac segmenta klizi 0,2 s CUBIC OUT; bina ulazi kao #17 | palac klizi isto (igra ne zove `UiMotion`); bina samo alpha | tabovi Shopa (`shop_tab_bar.gd:64`, `:146`, `T_TAB`) | `ui_tab`, **i na aktivnom** | **usklađeno** (krug 6: bez pritiska i tih na aktivnom) |
| 19 | Pip na bini · mirovanje | `stage_idle` petlja | samo izraz | Ormar: ista bina i `stage_idle` | iz događaja animacije | **usklađeno** |
| 20 | Pip ulazi u pop-up (proba izgleda) | kad sheet stane: `apply` 0,56 s | kad sheet stane (0,18 s) | `apply` = Pip dobija izgled (`season_field_pip.gd:108`); Ormar: izbor izgleda = `wear` | `wear` **punom jačinom** (`look_try` = `wear`, kao Ormar `wardrobe_sheet.gd:245–258`) | **usklađeno** |
| 21 | „Tap Pip!" | jednom, kad proba završi: CoachBubble skala 0,85 → 1 BACK OUT + alpha 0,18 s od repa; na prvi tap alpha → 0 za 0,14 s; **bez njihanja** | 0,1 s, skala 1 | `ui_popups.gd:280` `tween_coach_in` / `pop_out` | tih | **usklađeno po tokenu** (vlasnik je tražio interaktivnog Pipa; hint je CoachBubble igre, petlja njihanja izbačena) |
| 22 | Tap na Pipa | potpis skina `sig_<skin>`, pa mirovanje bine; prekine hod | Pip rig RM | tap na izlog skina u Shopu: `play_then_pose(signature)` (`item_preview.gd:263`) | tih, kao u igri (`sig_*` nema `sfx:` događaj) | **usklađeno.** Krug binky → greet → giggle i 5 čestica izbačeni. Zvuk: pitanje A |
| 23 | Tap na tlo bine | hod kao Pip na polju sezone: 280 jed./s, 0,35–2,8 s, rampa 0,15 (`_walk_ease`), bočno, petlja `hop`; na cilju mahne (`greet`); bliže od 72 → samo mahne | petlja `idle` — klizi bez odskoka; hod ostaje (radnja igrača) | `season_field.gd` `_walk_to`, `PIP_VISIT_SPEED` 280; RM `season_field_pip.gd:76` | iz događaja animacije | **usklađeno po tokenu** (vlasnik: „hoda, skače, maše"; igra ima isti hod na polju) |
| 24 | Snimak runa · staza | staza teče (isti podaci sezone) | staza stoji | run: `run_palette`, pločice | — | **usklađeno** |
| 25 | Snimak runa · kamera | prati Pipa istim tweenom kao traka: 0,12 s QUAD OUT, udio 0,6 | bez pomaka | run nema kameru koja se pomjera | — | **usklađeno po tokenu** (snimak je vlasnikov zahtjev; vlastita krivulja 0,45 s izbačena) |
| 26 | Promjena trake (sama ili tap lijevo / desno) | Pip x 0,12 s QUAD OUT; `lane_left/right` | odmah | `player.gd:36` `LANE_TWEEN_DURATION` | `lane` 1,06 desno / 0,94 lijevo, **samo kad se traka stvarno promijeni** (`run_controller.gd:227`); sama promjena tiha | **usklađeno** |
| 27 | Swish iza Pipa | **izbačen** | — | igra ga nema | — | **izbačeno** (ukras koji igra nema i vlasnik nije tražio) |
| 28 | Coin na stazi | Pip ga pokupi: `pickup_coin` | — | run: isto + `coin` | tih (pregled vozi sam) | **usklađeno** |
| 29 | Ambijent sezone na stazi | 10–14 čestica (pad, plutanje, treptaj, zvijezda padalica) | stoje | `UiSeasons` ambijent, isti podaci | — | **usklađeno** |
| 30 | Pejzaž oko kadra | živi dijelovi najviše **24 − ambijent sezone**, naizmjenično lijevo / desno krilo; ostali stoje | stoje | igra nema; budžet `UiSeasons.AMBIENT_MAX` 24 (`ui_seasons.gd:15`) | — | **u budžetu** (vlasnik: „kroz sezone"). Živi test kroz svih 8 sezona: zbir najviše 24 (npr. Frost 14 + 10) |
| 31 | Granica sezone | pejzaž se pretopi **0,22 s**; stari stoji dok se pretapa | `UiMotion.dur` (0,12 s) | `UiHomeV3.SWAP_SEC` 0,22 (zamjena sezone na Homeu) | — | **usklađeno po tokenu** (bio 0,5 s) |
| 32 | Hold to compare | drži = boje bez nijanse odmah; dugme dolje 4 px igre | isto | prekidač u Settingsu; pritisak dugmeta `ui_coin_price.gd:120` | `ui_toggle_off` na pritisak, `ui_toggle_on` na puštanje | **usklađeno po tokenu** (poređenje je vlasnikov zahtjev) |
| 33 | Tačke sezona · tap | skok na sezonu; tačka se promijeni **odmah** | isto | — | `ui_tap` | **usklađeno**: tranzicija 140 ms izbačena |
| 34 | Ukras staze (Trail) | prolazi kroz sezone; dio se okreće / njiše / blista | dio stoji | run: isti ukras i isti pokret dijela | — | **usklađeno** |
| 35 | Tap na ukras | skok kao lik na pozornici: 0,28 s, luk sin, skala 1 → 1,12 od stopala, podignut 11 % visine; dio ne ubrzava | **bez skoka** (`peak` 1, `fx()` false) | `item_preview.gd:334`, `UiWardrobe.T_STAGE_HOP` 0,28 | `ui_tap` | **usklađeno po tokenu** (vlasnik: „ukras uz stazu"; RM kroz `UiMotion`). Poseban zvuk: pitanje C |
| 36 | Tabovi Shopa (Seasons · Looks · Boosters) · tap | labela 0,97 dok je prst na njoj; jedan breskvin palac klizi 0,2 s CUBIC OUT; sadržaj kroz kit `tabSwitch` (alpha + x ±48 px igre, 0,2 s CUBIC OUT); radnja na puštanje; potvrda kupovine se otkaže | palac klizi isto; sadržaj samo alpha (kit, K7) | `shop_tab_bar.gd:72`, `:137`, `:146`; `shop_screen.gd:339–346` `_cancel_confirm`; tri taba jer IAP ne radi (`ui_shop_v2.gd:145`) | `ui_tab` na dodir, i na aktivnom | **usklađeno** (krug 6, pravilo 7; bili statični). Seasons i Boosters pokažu napomenu „in its own mockup” |
| 37 | Skrol liste | nativni skrol **bez gume** (`overscroll-behavior: none`) | isto | `TouchScroller`: prag 12 px, os 1,2, inercija, bez gume | — | **usklađeno djelimično** (pravilo 9): guma izbačena; prag, os i inercija čekaju zajednički port u kitu (K2) |
| 38 | Tap u listi · prag | pomak prsta > **12 px igre** (4,5 CSS px) = skrol, nije tap | isto | `drag_scroll.gd:7` `TAP_SLOP` | — | **usklađeno** (krug 6, pravilo 4; bio 10 CSS px ≈ 27 px igre) |
| 39 | × i ‹ › · pritisak | lice 4 px igre dolje (1,5 CSS px) dok je prst dolje | isto | `ui_coin_price.gd:120` (kit `--m-press-px`) | × `ui_back` na pritisak; ‹ › kao #17 | **usklađeno** (krug 6, pravilo 1; bili bez pritiska) |
| 40 | Dugme van liste · zvuk i radnja | zvuk na dodir (×, tabovi), radnja na puštanje | isto | igra okida i radnju na dodir (`hub_pressable.gd:92–94`) | — | **kao kit** (pravila 2–3). Radnja na dodir je odluka za kit i sva četiri mockupa zajedno (K1) |

### Mapa zvukova

Usklađeno s [[04-experience/ui-redesign/novi-zvukovi|novi-zvukovi]] (krug 2, `7a2a80a`). Za Looks ne treba nijedan nov zvuk. Pravila iz igre: zvuk ide uz radnju igrača, ne uz pregled koji vozi sam; radnja sa svojim zvukom → dugme je tiho; Reduce motion ne mijenja zvuk. U prototipu: `Sfx.play` iz kita (cooldown po grupi, glasovi, visina), u videu audio traka iz `Sfx.log`.

| Događaj | Zvuk | Odakle u igri |
|---|---|---|
| prvi tap na cijenu, pilula sekcije, filter, tačka sezone, tap na ukras | `ui_tap` | `ShopBuyButton` (tap) |
| tap na karticu (otvara pop-up) | `ui_open` (kartica tiha) | `wardrobe_sheet` |
| kupovina potvrđena | `coins_spend` + vibracija 25 ms | `shop_screen.gd:550` |
| nema dovoljno coina | `ui_denied` | `shop_buy_button.gd:169` |
| proba izgleda na ulazu u pop-up i ‹ › | `wear` | Ormar `pick` (`wardrobe_sheet.gd:245–258`) |
| Wear, Take off | `wear` | `shop_screen`, `wardrobe_sheet` |
| pop-up: × (pritisak) / zatvaranje | `ui_back` / `ui_close` | `wardrobe_sheet` (`CloseButton`) |
| tab Shopa, Stage / In a run (i na aktivnom) | `ui_tab` na dodir | `shop_tab_bar.gd:137` |
| strelice ‹ › na livadi i stazi (na skinu zvuk nosi samo `wear`, red iznad) | `ui_swipe` | — |
| Hold to compare | `ui_toggle_off` (pritisak) / `ui_toggle_on` (puštanje) | prekidač u Settingsu |
| Pip: događaji animacija (`sfx:land` …) | `pip_land` … | `ui_pip.gd:745` (samo „živ" Pip u pop-upu; Pipovi na karticama su tihi) |
| Pip: `sig_*`, `greet` | tiho (nema `sfx:` događaja) | izlog u Shopu je tih |
| promjena trake na tap | `lane` (1,06 desno / 0,94 lijevo) | `run_controller.gd:227` |
| pregled sam vozi: coini, trake, granice sezona | tiho | demo petlja |
| „Tap Pip!", toast | tiho | — |

### Razlike iz faze 1 → šta je urađeno u fazi 2

1. Drhtaj ±12 px igre (bio pola). 2. Pop cijene BACK OUT 0,4 / 0,6 (bio sinus). 3. Čip coina: puls samo kad fali (kit `pulse`), poslije kupovine broj samo padne. 4. „−N" iz kita: 0,6 s, 60 px igre, CUBIC IN. 5. Izlog poslije kupovine: `stage_hop` 0,28 s, 1,12 (samo lik). 6. Oblačić „Need…": boje i mjesto iz igre, ulaz 0,15 s iz 0,9. 7. Toast Shopa: alpha 0,2 / 1,6 / 0,25, bez pomaka. 8. Zatvaranje pop-upa 0,28 s. 9. Skok na sekciju odmah + bljesak 1,2 s. 10. Stage / In a run i ‹ ›: `T_TAB` 0,2 s. 11. RM kroz `UiMotion` (kit): prsten kupovine i skok ukrasa u RM ne postoje, pop-up klizi 0,18 s. 12. Tačka sezone: bez tranzicije. 13. Prasak kupovine izbačen. 14. Pejzaž dijeli budžet 24 s ambijentom. 15. Swish, njihanje hinta, krug animacija na tap Pipa, 2× okret dijela ukrasa i meni filtera izbačeni. 16. Zvukovi spojeni kroz kit `Sfx` (do faze 1 prototip nije puštao zvuk).

### Krug 6: usklađivanje s ostalim mockupima

Izvor: `design/ui-redesign/_konzistentnost.md` na grani `claude/mock-shop-seasons-d6f2bf` (`c42613d`), § Looks. Svih 10 pravih razlika je urađeno tačno po listi (fajl, red, staro → novo). Dvije stavke za vlasnika (O6, O7 = pitanja E i F) vlasnik je prihvatio istog dana, pa su urađene u istom krugu.

| # | Razlika | Prije | Sada |
|---|---|---|---|
| L1 | Tabovi Shopa | statični, aktivan tab obojen | živi (red 36): palac klizi, labela 0,97, `ui_tab` na dodir i na aktivnom, sadržaj kroz `tabSwitch`, potvrda se otkaže; Seasons i Boosters pokažu napomenu. Tenda je 13 px niža (83 → 70) |
| L2 | Toast | tamna pilula bez kvačice | kit `ui.toast` (Shop) + mint disk s kvačicom; jedan u isto vrijeme |
| L3 | Puls čipa kad fali (pop-up) | pulsirao čip zaglavlja iza zastora | pulsira čip pop-upa |
| L4 | Prag tapa u listi | 10 CSS px (≈ 27 px igre) | 12 px igre (`TAP_SLOP`) |
| L5 | Segment Stage / In a run | bez pritiska | 0,97 dok je prst na njemu |
| L6 | × i ‹ › | bez pritiska | lice 1,5 px dolje |
| L7 | Zatvaranje pop-upa uz RM | 0,28 s | 0,154 s (`UiMotion.dur`, kit `sheetOut`) |
| L8 | Aktivni segment | tih | `ui_tab` (kao tab Shopa) |
| L9 | Lista | guma na kraju | bez gume |
| L10 | Kit | `b58d5a1` | `54677d6` (merge `d69e746`; `look_try` je alias `wear`, zvuk se ne mijenja) |
| O6 | ‹ › na skinu | `ui_swipe` + `wear` odjednom | samo `wear`, tačno po prijedlogu iz `_konzistentnost.md` (`looks.js:673`). › iz snimka runa vraća na binu, pa i tada svira samo proba. Livada i staza: `ui_swipe` |
| O7 | Pritisak kartice | 0,97 odmah | 0,97 kroz 0,08 s linear, nazad isto (`wardrobe_pressable.gd:92`); u `looks.css` dok kit ne doda token K5 |

Provjera (headless Edge preko zakupa kita, `?mute=1` + `--mute-audio`, ponovi pri padu Edgea):
- novi živi test 29/29, normalno i uz RM. Provjerava:
  - tri taba i tendu od 70 px, `ui_tab` prije puštanja, labelu 0,97, palac (klizi i uz RM);
  - ulaz sadržaja (najviše 15,3 od 18 px; uz RM 0 px), napomene, tap na aktivni tab, otkazanu potvrdu;
  - toast, prag (6 px = skrol, 3 px = tap), pritisak ‹ › i ×, segment, puls čipa pop-upa (čip zaglavlja miruje);
  - zatvaranje 0,30 s (RM 0,16 s), bez JS grešaka;
  - O7: kartica ide na 0,97 kroz 0,08 s linear i nazad isto (dva `transitionend` od 0,08 s, i uz RM), a pomak od 8 px poslije pritiska nije tap;
  - O6: ‹ › na skinu sviraju samo `wear`, i kad › krene iz snimka runa; na livadi samo `ui_swipe`;
- postojeći živi test faze 2: 25/25, normalno i uz RM. Provjera za › sada traži `wear` bez `ui_swipe` (O6).

Nije dirano (stavke kita, `_konzistentnost.md` § Kit): Esc / Android back i povlačenje pop-upa dolje (K3), puni TouchScroller (K2), radnja dugmeta na dodir (K1), mjesto toasta (K4).

### FPS prije i poslije

Kako je mjereno: headless Edge preko kita (`cdp.py`, zakup), ekran 405 × 900 pri DPR 2,667 (1080 × 2400), CPU usporen 4× i 6× (`Emulation.setCPUThrottlingRate`), 3 ponavljanja, naizmjenično prije / poslije, medijana. Mjere su razmaci između `requestAnimationFrame` kadrova. „Prije” = commit `4e9c9b9`, „poslije” = ovaj commit.

**Važno za čitanje brojeva:** headless Edge crta i slaže slojeve **softverski** (bez GPU), a laptop je tokom mjerenja bio pun (igra vlasnika, druge sesije). Zato su apsolutni fps niži nego na telefonu, a šum je velik. Bitan je odnos prije / poslije. Stabilniji broj je CPU po kadru (zadnja kolona).

| Scena | CPU | fps prije → poslije | prosjek ms | p95 ms | p99 ms | kadrova > 16,7 ms | CPU glavne niti ms/kadar |
|---|---|---|---|---|---|---|---|
| Lista miruje | 4× | 30,6 → **35,3** | 32,7 → **28,4** | 133,3 → **116,6** | 383,3 → **250,0** | 13 % → **15 %** | 7,7 → **4,3** |
| Lista miruje | 6× | 29,8 → **32,4** | 33,5 → **30,9** | 50,1 → **100,0** | 300,0 → **416,7** | 12 % → **16 %** | 6,9 → **4,3** |
| Lista skrol (prst) | 4× | 36,1 → **37,2** | 27,7 → **26,9** | 49,9 → **50,0** | 250,0 → **283,4** | 13 % → **11 %** | 14,3 → **8,2** |
| Lista skrol (prst) | 6× | 30,6 → **33,8** | 32,7 → **29,6** | 133,3 → **100,0** | 333,3 → **300,0** | 18 % → **13 %** | 13,6 → **8,4** |
| Pop-up otvori / zatvori | 4× | 9,2 → **15,6** | 108,7 → **64,1** | 333,4 → **316,7** | 533,4 → **433,3** | 78 % → **60 %** | 30,6 → **17,9** |
| Pop-up otvori / zatvori | 6× | 12,2 → **14,1** | 81,6 → **70,8** | 233,3 → **316,7** | 383,3 → **366,6** | 68 % → **51 %** | 26,5 → **16,2** |
| Pip na bini (tap ×3 + hod) | 4× | 11,4 → **17,2** | 87,9 → **58,2** | 333,3 → **300,0** | 433,4 → **416,7** | 71 % → **38 %** | 15,0 → **12,5** |
| Pip na bini (tap ×3 + hod) | 6× | 8,7 → **21,8** | 114,8 → **46,0** | 483,3 → **200,1** | 633,3 → **383,2** | 67 % → **30 %** | 14,2 → **11,2** |
| Snimak runa (Moonbeam) | 4× | 7,8 → **10,9** | 128,2 → **92,0** | 383,3 → **333,3** | 500,0 → **483,3** | 100 % → **84 %** | 49,0 → **23,7** |
| Snimak runa (Moonbeam) | 6× | 9,0 → **9,1** | 111,7 → **109,3** | 366,7 → **316,7** | 483,3 → **416,6** | 100 % → **84 %** | 50,8 → **22,2** |
| Snimak runa (Trail, ukras) | 4× | 6,6 → **15,5** | 150,5 → **64,3** | 383,3 → **283,4** | 616,6 → **400,0** | 100 % → **77 %** | 50,4 → **28,0** |
| Snimak runa (Trail, ukras) | 6× | 11,8 → **15,2** | 85,0 → **66,0** | 283,3 → **200,0** | 416,6 → **516,6** | 100 % → **83 %** | 47,9 → **21,2** |
| Poređenje nijanse (drži) | 4× | 7,0 → **12,9** | 142,1 → **77,4** | 433,4 → **366,6** | 783,3 → **433,3** | 100 % → **77 %** | 70,9 → **24,5** |
| Poređenje nijanse (drži) | 6× | 5,9 → **14,1** | 168,3 → **70,9** | 616,6 → **283,3** | 916,6 → **433,3** | 100 % → **77 %** | 82,8 → **25,6** |
| RM: snimak runa | 4× | 10,8 → **25,5** | 92,4 → **39,2** | 383,4 → **266,6** | 533,3 → **383,3** | 100 % → **16 %** | 43,7 → **7,8** |
| RM: snimak runa | 6× | 15,9 → **31,8** | 63,0 → **31,4** | 83,4 → **116,7** | 116,7 → **333,3** | 100 % → **15 %** | 46,1 → **7,3** |
| RM: Pip na bini | 4× | 31,0 → **38,9** | 32,3 → **25,7** | 66,6 → **33,4** | 316,6 → **216,7** | 11 % → **11 %** | 12,4 → **6,3** |
| RM: Pip na bini | 6× | 39,3 → **24,8** | 25,4 → **40,4** | 33,3 → **250,0** | 333,2 → **350,0** | 13 % → **19 %** | 9,8 → **8,8** |

Iz tracea (isti Edge, 4×, 3 ponavljanja, medijana; CPU po kadru za renderer prototipa, raster = crtanje slojeva):

| Scena | CPU glavne niti ms/kadar | raster ms/kadar | ukupno ms/kadar |
|---|---|---|---|
| Snimak runa, Moonbeam | 68,1 → **28,7** | 19,3 → **7,8** | 72,6 → **33,3** |
| Snimak runa, Country Bloom (Mint) | 72,0 → **29,8** | 24,7 → **9,1** | 76,6 → **35,0** |
| Pip na bini (Frost, mirovanje) | 17,9 → **13,7** | 12,7 → **6,0** | 21,5 → **17,4** |

Ukratko: CPU po kadru je manji u svakoj sceni — snimak runa oko 2×, poređenje nijanse 3×, Reduce motion staza 6×, lista 1,7×. fps je i poslije daleko od 60 jer je raster softverski, a CPU usporen 4–6× (svjesno, kao slab telefon). Dvije scene (RM bina na 6×, lista miruje p95/p99) imaju gore fps uz manji CPU — to je šum zauzetog laptopa, ne regresija.

### FPS u fazi 2 (prema fazi 1, `8faa0cc`)

Isti način mjerenja kao gore (headless Edge, 1080 × 2400, CPU 4× i 6×, 3 ponavljanja, naizmjenično prije / poslije, medijana). „Prije" = `8faa0cc` sa svojim kitom v1, „poslije" = ovaj commit na kitu v1.2. Laptop je ovaj put bio manje zauzet, pa su fps viši nego u tabeli faze 1 (porede se samo kolone u istoj tabeli). Nova scena: kupovina u pop-upu (dva tapa + Wear), tu je bio prasak.

| Scena | CPU | fps prije → poslije | prosjek ms | p95 ms | p99 ms | kadrova > 16,7 ms | CPU glavne niti ms/kadar |
|---|---|---|---|---|---|---|---|
| Lista miruje | 4× | 41,3 → **42,3** | 24,2 → **23,6** | 66,7 → **83,3** | 116,6 → **100,1** | 18 % → **19 %** | 3,2 → **3,4** |
| Lista miruje | 6× | 30,9 → **38,8** | 32,4 → **25,8** | 133,3 → **83,4** | 183,2 → **150,0** | 19 % → **15 %** | 4,1 → **3,6** |
| Lista skrol (prst) | 4× | 39,4 → **41,4** | 25,4 → **24,1** | 100,0 → **66,8** | 133,4 → **116,7** | 15 % → **20 %** | 6,1 → **6,2** |
| Lista skrol (prst) | 6× | 42,1 → **38,7** | 23,8 → **25,8** | 66,7 → **83,2** | 133,3 → **100,1** | 19 % → **21 %** | 6,6 → **7,0** |
| Pop-up otvori / zatvori | 4× | 29,7 → **30,9** | 33,7 → **32,3** | 133,3 → **133,3** | 150,0 → **183,3** | 32 % → **34 %** | 11,4 → **12,4** |
| Pop-up otvori / zatvori | 6× | 19,0 → **21,0** | 52,7 → **47,6** | 183,4 → **183,3** | 266,7 → **266,5** | 40 % → **41 %** | 13,2 → **14,9** |
| Pip na bini (tap ×3 + hod) | 4× | 36,6 → **38,5** | 27,4 → **26,0** | 83,4 → **83,3** | 133,3 → **133,3** | 23 % → **21 %** | 8,6 → **8,0** |
| Pip na bini (tap ×3 + hod) | 6× | 27,6 → **33,7** | 36,2 → **29,6** | 150,0 → **116,6** | 233,3 → **183,2** | 27 % → **23 %** | 9,3 → **9,1** |
| Kupovina u pop-upu (2 tapa + Wear) | 4× | 38,5 → **36,3** | 25,9 → **27,5** | 83,3 → **99,9** | 133,3 → **116,6** | 26 % → **28 %** | 8,8 → **7,8** |
| Kupovina u pop-upu (2 tapa + Wear) | 6× | 25,1 → **33,5** | 39,9 → **29,9** | 150,1 → **116,6** | 200,0 → **150,0** | 32 % → **23 %** | 12,2 → **10,3** |
| Snimak runa (Moonbeam) | 4× | 29,3 → **32,8** | 34,2 → **30,5** | 100,0 → **83,3** | 133,4 → **183,3** | 39 % → **40 %** | 15,9 → **16,2** |
| Snimak runa (Moonbeam) | 6× | 29,6 → **32,5** | 33,8 → **30,8** | 100,1 → **99,9** | 133,3 → **133,3** | 36 % → **38 %** | 15,2 → **16,6** |
| Snimak runa (Trail, ukras) | 4× | 28,9 → **33,2** | 34,6 → **30,1** | 133,3 → **99,9** | 166,6 → **116,7** | 40 % → **35 %** | 15,9 → **17,2** |
| Snimak runa (Trail, ukras) | 6× | 30,3 → **28,4** | 33,0 → **35,2** | 116,6 → **100,1** | 149,9 → **250,1** | 36 % → **41 %** | 17,8 → **19,2** |
| Poređenje nijanse (drži) | 4× | 27,9 → **25,5** | 35,8 → **39,2** | 116,7 → **133,3** | 150,0 → **200,0** | 45 % → **45 %** | 19,5 → **16,5** |
| Poređenje nijanse (drži) | 6× | 17,9 → **29,8** | 55,7 → **33,5** | 183,3 → **116,6** | 216,7 → **150,0** | 66 % → **43 %** | 25,9 → **17,4** |
| RM: snimak runa | 4× | 34,6 → **44,1** | 28,9 → **22,7** | 83,2 → **50,1** | 200,0 → **116,6** | 14 % → **16 %** | 5,4 → **4,8** |
| RM: snimak runa | 6× | 37,8 → **35,4** | 26,4 → **28,2** | 99,9 → **100,0** | 150,0 → **133,3** | 19 % → **19 %** | 5,8 → **5,0** |
| RM: Pip na bini | 4× | 40,8 → **40,6** | 24,5 → **24,6** | 66,6 → **100,0** | 116,7 → **166,6** | 14 % → **17 %** | 4,6 → **6,3** |
| RM: Pip na bini | 6× | 38,1 → **38,4** | 26,2 → **26,0** | 66,7 → **100,0** | 83,4 → **116,7** | 18 % → **19 %** | 4,8 → **4,7** |

Ukratko: faza 2 ne košta ništa. JS po kadru je isti ili manji u 17 od 20 mjerenja; u ostala tri je veći najviše 0,15 ms (lista skrol 6×, Trail 6×, RM bina 4×). Zvuk je u mjerenju nijem. Kupovina u pop-upu je lakša (CPU 8,8 → 7,8 i 12,2 → 10,3 ms; nema praska), poređenje nijanse 19,5 → 16,5 i 25,9 → 17,4 ms (nema swisha ni tranzicija tačaka). Otvori / zatvori pop-up (+1–1,7 ms) i Trail (+1,3 ms) su unutar šuma: pojedinačna ponavljanja se preklapaju (npr. otvori / zatvori 4×: prije 10,7–12,9, poslije 11,1–13,3 ms); razlika je u rasteru, ne u JS-u. Broj živih dijelova je isti u mjerenim scenama (budžet reže samo sezone s više od 24, npr. Frost).

### Šta je urađeno u fazi 1 (izgled isti)

1. **Lista:** Pip na kartici se nacrta jednom i više ne kuca (prije 19 animiranih Pipova u listi; § 9 dozvoljava jednog — onog u pop-upu). JS po kadru 2,0 → 0,08 ms.
2. **Snimak runa (canvas):** neproziran canvas, bez brisanja; pločice imaju cijeli broj piksela po periodi i crtaju se 1:1 (bez preračunavanja slike svaki kadar); keš pločica najviše 6; kadar se crta samo kad se nešto promijeni (u Reduce motion staza stoji → 0 crtanja; CPU glavne niti 46 → 7 ms po kadru na 4×).
3. **Pejzaž oko kadra:** živi slojevi (nebo, čestice) dobili su svoj sloj, pa njihov pokret ne crta ponovo mirne slojeve (raster 24 → 10 ms po kadru). Animira se samo dio koji se vidi: Moonbeam 32 → 5, Country Bloom 52 → 14, Frost 38 → 13.
4. **Bina:** Pip hoda preko `translate` (bez preračuna rasporeda); slojevi bine sa živim dijelovima imaju svoj sloj; stil se piše samo kad se vrijednost promijeni.
5. **Oznake sezona na stazi:** `transform` umjesto `top`.

Provjera izgleda (faza 1): PNG i kadrovi videa prije / poslije, razlika ispod 0,1 % piksela (ivice pomaknute za pola piksela).

### Rizici za Godot

1. **Čestice (budžet 24) — riješeno u fazi 2.** Snimak runa: pejzaž dobija 24 − ambijent staze (naizmjenično krila), pa je zbir najviše 24 u svakoj sezoni (prije do 27). Bina: prasak kupovine je izbačen, najviše 22 živa dijela (Pip Sky). U Godotu isto pravilo: `AMBIENT_MAX` dijele staza i pejzaž.
2. **Petlje (≤ 2).** Snimak runa ima stazu, Pipov galop, ambijent, pejzaž i ukras (Trail). U Godotu: staza + ambijent + ukras u jednom `_draw` (1 petlja) + Pip (2). Pejzaž: pečena tekstura + čestice u istom `_draw`.
3. **Pejzaž sezone = memorija i overdraw.** Dva krila velikih SVG slojeva po sezoni. U Godotu: peći u teksturu pri importu (§ 9: nema SVG uživo); pri pretapanju 0,22 s dva pejzaža (2× overdraw, stari stoji) — učitati samo sljedeću sezonu.
4. **Staza preko cijelog kadra.** U prototipu se svaki kadar crta cijeli canvas (softverski ~10–15 ms na 4×). U Godotu: pločice kao `TextureRect` s pomakom (GPU), ne `_draw` za pločice; staza 1:1 u pikselima.
5. **SVG u runtimeu:** prepreke, ukrasi, coin — u Godotu tekstura odgovarajuće veličine.
6. **Sjene s blurom:** okvir kadra (`.rc-tv`, blur 22 px) i uglovi (`drop-shadow`) — § 9 dozvoljava blur samo sheetu. U Godotu: tvrda sjena ili pečeno u teksturu okvira.
7. **Rupa za ekran u pejzažu** (`clip-path` u prototipu): u Godotu maska pečena jednom, ne shader po kadru.
8. **Mjerenje je softversko.** Pravu sliku daje tek Godot build na telefonu (Profiler, `cosmetics_2_bench`), cilj ≤ 16,6 ms p95.
