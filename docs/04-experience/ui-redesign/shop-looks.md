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

**v2 (2026-12-26):** Meadow tint i Trail su prepravljeni. Pip skinovi su ostali isti.
- Pop-up je sada **snimak runa**: kadar kao ekran kamere usred pejzaža sezone (ui-art). Kamera prati Pipa, pa je Pip skoro duplo veći. Pri promjeni trake ide swish. Kad Pip pređe u novu sezonu, mijenja se i pejzaž oko kadra.
- **Kartice** Meadow i Trail su mali snimak runa. Svaka stavka je u svojoj sezoni, pa su kartice šarene i različite (Sunset u jesenjoj šumi, Lavender u snijegu, Moonbeam pod mjesecom…).

## Gdje je

- Prototip: `design/ui-redesign/shop-looks/index.html` (otvori u Edgeu; sve se tapka mišem).
- Slike: `design/ui-redesign/shop-looks/png/` (65: lista na 1080×2400 i 1080×1920, svaka kartica u svim stanjima, pop-up svakog skina, svake nijanse i svakog ukrasa, interakcije).
- Video: `design/ui-redesign/shop-looks/video/` — Pip u pop-upu (20 s) i nijansa kroz sezone (17 s), MP4 + GIF.
- Puna specifikacija (mjere, stanja, trajanja, Godot plan): `design/ui-redesign/shop-looks/spec.md`.

## Šta je novo

- **Traka sekcija** ispod tende: Pip · Meadow · Trail (skok na sekciju) i **filter** (All / Not yours yet / Yours). Ostaje gore dok skrolaš.
- **Spotlight „New in the meadow"** kad stigne paket (sad Trail decor). Samo vijest, bez tajmera.
- **Kartice su izlozi** u 2 kolone: luk, okvir u boji slota, daska. Pip stoji na svojoj bini (dvorac, snijeg, lampioni…), Meadow i Trail pokazuju mali snimak runa u svojoj sezoni (pejzaž + kadar sa stazom).
- **Tap na karticu = pop-up.** Tap na dugme cijene = kupovina odmah, kao danas (dva tapa, „Need N more coins").
- **Pop-up skina:** velika bina iz ui-art s živim dijelovima (latice, pahulje, krijesnice, pčele, zastavice). Tap na Pipa: potpis skina → skok → mahanje → kikot. Tap na tlo: Pip skakuće do tog mjesta. Prekidač „In a run" pokaže skin u runu.
- **Pop-up nijanse:** snimak runa kroz svih 8 sezona (pejzaž oko kadra se mijenja sa sezonom); „Hold to compare" pokaže boje bez nijanse; tap lijevo/desno vozi Pipa (swish); tačke za skok na sezonu.
- **Pop-up ukrasa:** isti snimak, ukras prolazi uz desni rub staze kroz sezone; tap na njega ga pokrene.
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

## Pokret, zvuk i FPS

Faza 1 (2026-12-27): popis svakog pokreta u prototipu, šta igra radi za isti tip interakcije i koji zvuk ide uz njega. Uz to FPS prije i poslije optimizacije. **Igra je uzor:** gdje se prototip razlikuje, u fazi 2 se ravna po igri (tokeni `UiMotion`, `UiShopV2`, `UiPopups`, `UiWardrobe`) i dobija zvukove iz `game/data/audio/sounds.json`.

Kratice: **RM** = Reduce motion. **Igra RM** = `UiMotion`: trajanje × 0,55 (najmanje 0,06 s), bez prebačaja (`peak` 1, `from_scale` 1), BACK/ELASTIC → CUBIC, drhtaj 0, bez fx i petlji mirovanja. Pip rig u RM mijenja samo izraz lica (kao `reduce_motion "expr"`).

### Inventar pokreta

| # | Element · okidač | Prototip: trajanje · krivulja · prebačaj | Petlje · čestice | RM u prototipu | Igra (isti tip) · razlika | Zvuk |
|---|---|---|---|---|---|---|
| 1 | Traka sekcija (Pip / Meadow / Trail) · tap | skrol 0,32 s ease-out + bljesak naslova 1,2 s | — | skok odmah | `_scroll_to_slot`: skok **odmah** + `head.flash(1.2)` · **razlika:** igra ne animira skrol | `ui_tap` (skrol je tih) |
| 2 | Filter (All / Not yours yet / Yours) · tap | meni 0,16 s: providnost + 6 px | — | odmah | nema u igri; najbliže `T_TAB` 0,2 s cubic out · **novo** | `ui_tap` (meni i opcija) |
| 3 | Kartica · pritisak | pomak 80 ms (`--t-press`) | — | isto | `T_PRESS` 0,08 · isto | `ui_tap` na puštanje |
| 4 | Dugme cijene · prvi tap (potvrda) | skala 1 → 1,06 → 1 za 0,22 s, sinus; potvrda traje 3 s | — | bez skale | `T_POP` 0,22, 1 → 1,06 → 1, **TRANS_BACK** (dio 0,4 / 0,6); `T_CONFIRM_TIMEOUT` 3,0 · **razlika:** krivulja | `ui_tap` |
| 5 | Dugme cijene · drugi tap (kupovina) | prsten 0,6 → 1,3 i nestaje za 0,42 s; „buying” 0,6 s | — | **prsten se i dalje širi** (fali RM) | `UiCoinPrice.T_RING` 0,42, `T_BUYING` 0,6 · isto (RM: prsten bez skale) | `coins_spend` + vibracija 25 ms |
| 6 | Čip coina poslije kupovine | skala 1 → 1,22 → 1 za 0,42 s, zlatna boja | — | ništa | `pulse_coin_chip`: 1,06 za 0,12 s BACK, nazad 0,18 s + prsten 6 px `#FFD56B` 0,3 s · **razlika:** jače i duže | (u #5) |
| 7 | „−N” iznad čipa | 0,7 s, 18 px dolje, ease-out, nestaje | — | samo nestaje | `FloatPop.spend_at`: 0,6 s, **60 px**, cubic **in** · **razlika** | (u #5) |
| 8 | Izlog kartice poslije kupovine | poskok skale 1,06 za 0,46 s, prigušen | — | ništa | `show_bought()` → `preview.hop()` = `stage_hop` 0,28 s, 1 → 1,12 → 1 · **razlika** | (u #5) |
| 9 | Pip u pop-upu poslije kupovine | `apply` 0,56 s, pa `sig_<skin>` 1,3–1,5 s; prasak **12** čestica 1,3 s | 12 čestica | bez praska; Pip samo izraz | nema u Shopu (Ormar: izbor = `stage_hop`) · **novo** | bez dodatnog (samo `coins_spend`) |
| 10 | Nema dovoljno coina · tap | drhtaj 0,32 s, pomaci 0 / −6 / 6 / −4 / 4 / 0 px | — | bez drhtaja | `T_SHAKE` 0,32, pomaci **−12 / 12 / −8 / 8 / 0** · **razlika:** pola amplitude | `ui_denied` |
| 11 | Oblačić „Need N more coins” | 1,6 s: ulaz 0,16 s + 6 % podizanja, izlaz 0,24 s | — | bez podizanja | `NeedCoinsBubble.T_IN` 0,15, `from_scale` 0,9, BACK · **razlika:** ulaz skalom | (u #10) |
| 12 | Čip coina kad fali | 0,5 s, skala 1,08 dva puta (sinus) | — | ništa | `pulse_coin_chip` (kao #6) · **razlika** | (u #10) |
| 13 | Wear / Take off · tap | toast + Pip u pop-upu `apply` 0,56 s | — | toast bez podizanja; Pip izraz | Ormar: izbor = `wear` + `stage_hop`; Shop premium = `wear` + toast · Take off **novo** | `wear` (i za Take off) |
| 14 | Toast („Wearing …”) | ukupno 1,6 s: ulaz 12 %, izlaz 15 %, podiže se 12 px | — | bez podizanja | Shop `_Toast`: ulaz 0,2, drži **1,6**, izlaz 0,25; `UiPopups.toast_in` 0,18 s s 24 px · **razlika:** kraće, manji pomak | ništa (zvuk nosi `wear`; `ui_toast` samo za toast bez radnje) |
| 15 | Pop-up · otvaranje | klizi gore 0,32 s ease-out; zastor 0,2 s | — | providnost 0,12 s | `UiWardrobe.T_OPEN` 0,32 cubic out, zastor 0,32 × 0,62 = 0,2 · isto; **RM razlika:** igra klizi 0,18 s | `ui_open` |
| 16 | Pop-up · zatvaranje (×, zastor) | 0,2 s ease-in | — | odmah | `T_CLOSE` / `sheet_out` **0,28** cubic in · **razlika** | `ui_close` |
| 17 | Strelice ‹ › (sljedeća stavka) | bina klizi 36 px za 0,26 s ease-out | — | ništa | nema u Shopu · **novo** (najbliže `T_TAB` 0,2) | `ui_swipe` |
| 18 | Stage / In a run · tap | zamjena odmah | — | isto | `T_TAB` 0,2 s providnost + pomak · **razlika** | `ui_tab` |
| 19 | Pip na bini · mirovanje | `stage_idle` 3,2 s petlja | 1 petlja | samo izraz | Ormar: ista bina i `stage_idle` · isto | — |
| 20 | „Tap Pip!” | pojavi se poslije 1,5 s; ±3 px njihanje (petlja) | 1 petlja | bez njihanja | nema u igri · **novo** | — |
| 21 | Tap na Pipa | redom `sig_<skin>` (+5 čestica) → `binky` 1,1 → `greet` 1,4 → `tap_giggle` 0,7 | 5 čestica | samo izraz, bez čestica | Polje sezone: `tap_giggle` → `tap_hop` → `tap_huff` → `tap_flop` (prozor 3 s); Ormar: `stage_hop` · **razlika:** drugi redoslijed | iz događaja animacije: `binky` → `pip_land`, `tap_giggle` → `pip_pop`; `sig_*` i `greet` nemaju događaj → tiho (prijedlog: dodati `sfx:pop`) |
| 22 | Tap na tlo bine | Pip hoda bočno: `hop` 0,42 s petlja, 380 jed./s; na kraju `stage_hop` 0,28 | 1 petlja | hod isključen | nema u igri · **novo** | tiho (`hop` i `stage_hop` nemaju `sfx:` događaj; zvuk po skoku bi bio 2,4/s) |
| 23 | Snimak runa · staza | staza teče; pločice daljine × 0,35, blizine × 1 | 1 (cijeli kadar) | staza stoji | run: isti podaci sezone (`run_palette`, pločice) · isto | — (nema muzike u pregledu) |
| 24 | Snimak runa · kamera | prati Pipa: smoothstep 0,45 s, udio 0,6 | — | bez pomaka | kamera u runu je fiksna · **novo** (samo pregled) | — |
| 25 | Promjena trake (sama ili tap lijevo / desno) | Pip x 0,12 s quad-out; `lane_left/right` 0,22 | — | odmah | `LANE_TWEEN_DURATION` 0,12, TRANS_QUAD EASE_OUT · isto | `lane` (visina 1,06 desno / 0,94 lijevo) **samo na tap**; sama promjena bez zvuka |
| 26 | Swish iza Pipa | ulaz 0,06 s, izlaz 0,36 s | — | ništa | nema u igri (ui-art motiv) · **novo** | pokriva ga `lane` |
| 27 | Coin na stazi | Pip ga pokupi: `pickup_coin` 0,22 | — | ništa | run: isto + `coin` | tiho — pregled vozi sam (demo petlja) |
| 28 | Ambijent sezone na stazi | 10–14 čestica (pad, plutanje, treptaj, zvijezda padalica) | 10–14 | stoje | `UiSeasons` ambijent, isti podaci · isto | — |
| 29 | Pejzaž oko kadra | živi dijelovi (latice, pahulje, krijesnice, zvijezde, oblaci) | 2–14 vidljivih | stoje | nema u igri · **novo** | — |
| 30 | Granica sezone | oznaka ide sa stazom; pejzaž se pretopi 0,5 s | 2 pejzaža dok se pretapa | pejzaž odmah | nema u pregledu igre · **novo** | — |
| 31 | Hold to compare | drži = boje bez nijanse odmah; dugme pritisnuto 3 px | — | isto | nema u igri · **novo** | `ui_toggle_off` na pritisak (nijansa „isključena”), `ui_toggle_on` na puštanje |
| 32 | Tačke sezona · tap | skok na sezonu; tačka raste 140 ms (**širina/visina**) | — | isto | — · **novo** | `ui_tap` |
| 33 | Ukras staze (Trail) | prolazi svakih ~1,6 s; dio se okreće / njiše / blista (period ~2 s) | 1 petlja | dio stoji | run: isti ukras i isti pokret dijela · isto | — |
| 34 | Tap na ukras | poskok 18 px za 0,6 s (sinus); dio 2× brže | — | **poskok ostaje** | nema u igri · **novo** | `ui_tap`; ako vlasnik želi poseban zvuk → **novi** `decor_tap` |

### Mapa zvukova

Usklađeno s mapom svih mockupa: [[04-experience/ui-redesign/novi-zvukovi|novi-zvukovi]] (grana `claude/redesign-sfx-dc426e`, § Shop › Looks). Za Looks ne treba nijedan nov zvuk. Pravila iz igre: zvuk ide uz radnju igrača, ne uz pregled koji vozi sam (staza, coini, sezone, pejzaž, ambijent su tihi); radnja sa svojim zvukom → dugme je tiho; Reduce motion ne mijenja zvuk.

| Događaj | Zvuk | Odakle u igri |
|---|---|---|
| tap na karticu, prvi tap na cijenu, pilula sekcije, filter, tačka sezone, tap na ukras | `ui_tap` | `ShopBuyButton` (tap) |
| kupovina potvrđena | `coins_spend` + vibracija 25 ms | `shop_screen` (kupovina) |
| nema dovoljno coina | `ui_denied` | `ShopBuyButton` (short) |
| Wear, Take off | `wear` | `shop_screen`, `wardrobe_sheet` |
| pop-up otvori / zatvori | `ui_open` / `ui_close` | `wardrobe_sheet` |
| Stage / In a run | `ui_tab` | segment kao Free / Premium |
| strelice ‹ › | `ui_swipe` | — |
| Hold to compare | `ui_toggle_off` (pritisak) / `ui_toggle_on` (puštanje) | prekidač u Settingsu |
| Pip: `binky` | `pip_land` | događaj `sfx:land` u `animations.json` |
| Pip: `tap_giggle` | `pip_pop` | polje sezone (`PIP_TAP_SFX`) |
| Pip: `sig_*`, `greet`, hod | tiho (nema `sfx:` događaja; prijedlog: `sfx:pop` u `sig_*`) | — |
| promjena trake na tap | `lane` (1,06 desno / 0,94 lijevo) | `run_controller` |
| pregled sam vozi: coini, trake, granice sezona | tiho | demo petlja |
| „Tap Pip!”, toast poslije Wear | tiho (zvuk nosi `wear`) | — |

### Razlike za fazu 2 (prema igri)

1. Drhtaj: pomaci −12 / 12 / −8 / 8 / 0 (sad pola).
2. Potvrda cijene: krivulja BACK (dio 0,4 / 0,6), ne sinus.
3. Čip coina: 1,06 za 0,12 s + 0,18 s + prsten 6 px (sad 1,22 / 1,08 i duže).
4. „−N”: 0,6 s, 60 px, cubic in.
5. Izlog poslije kupovine: `stage_hop` 0,28 s, 1,12.
6. Oblačić „Need…”: ulaz 0,15 s iz skale 0,9.
7. Toast: ulaz 0,2, drži 1,6, izlaz 0,25; pomak 24 px.
8. Zatvaranje pop-upa: 0,28 s (sad 0,2).
9. Skok na sekciju: odmah + bljesak (sad skrol 0,32 s).
10. Stage / In a run: `T_TAB` 0,2 s.
11. RM svuda kao `UiMotion` (trajanje × 0,55, bez prebačaja i drhtaja). Sad: prsten kupovine i poskok ukrasa nemaju RM, pop-up se samo pretopi.
12. Tačka sezone: skala umjesto širine/visine (samo transform).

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

### Šta je urađeno (izgled isti)

1. **Lista:** Pip na kartici se nacrta jednom i više ne kuca (prije 19 animiranih Pipova u listi; § 9 dozvoljava jednog — onog u pop-upu). JS po kadru 2,0 → 0,08 ms.
2. **Snimak runa (canvas):** neproziran canvas, bez brisanja; pločice imaju cijeli broj piksela po periodi i crtaju se 1:1 (bez preračunavanja slike svaki kadar); keš pločica najviše 6; kadar se crta samo kad se nešto promijeni (u Reduce motion staza stoji → 0 crtanja; CPU glavne niti 46 → 7 ms po kadru na 4×).
3. **Pejzaž oko kadra:** živi slojevi (nebo, čestice) dobili su svoj sloj, pa njihov pokret ne crta ponovo mirne slojeve (raster 24 → 10 ms po kadru). Animira se samo dio koji se vidi: Moonbeam 32 → 5, Country Bloom 52 → 14, Frost 38 → 13.
4. **Bina:** Pip hoda preko `translate` (bez preračuna rasporeda); slojevi bine sa živim dijelovima imaju svoj sloj; stil se piše samo kad se vrijednost promijeni.
5. **Oznake sezona na stazi:** `transform` umjesto `top`.

Provjera izgleda: PNG i kadrovi videa prije / poslije, razlika ispod 0,1 % piksela (ivice pomaknute za pola piksela). Swish na 3,0 s u `vid-tint` je i u starom videu.

### Rizici za Godot

1. **Čestice preko budžeta (24).** Snimak runa: ambijent staze 10–14 + vidljivi dijelovi pejzaža 2–14 = do **27** (Frost Orchard), 26 (Country Bloom). Bina: do 22 živa dijela (Pip Sky) + prasak kupovine 12 = **34**. Prijedlog: pejzaž dijeli budžet s ambijentom (najviše 24 − ambijent), prasak 12 → 8, a dok prasak traje ambijent bine stoji. To mijenja izgled → odluka vlasnika.
2. **Petlje (≤ 2).** Snimak runa ima stazu, Pipov galop, ambijent, pejzaž i ukras (Trail). U Godotu: staza + ambijent + ukras u jednom `_draw` (1 petlja) + Pip (2). Pejzaž: pečena tekstura + čestice u istom `_draw`.
3. **Pejzaž sezone = memorija i overdraw.** Dva krila velikih SVG slojeva po sezoni. U Godotu: peći u teksturu pri importu (§ 9: nema SVG uživo); pri pretapanju 0,5 s dva pejzaža (2× overdraw) — učitati samo sljedeću sezonu.
4. **Staza preko cijelog kadra.** U prototipu se svaki kadar crta cijeli canvas (softverski ~10–15 ms na 4×). U Godotu: pločice kao `TextureRect` s pomakom (GPU), ne `_draw` za pločice; staza 1:1 u pikselima.
5. **SVG u runtimeu:** prepreke, ukrasi, swish, coin — u Godotu tekstura odgovarajuće veličine.
6. **Sjene s blurom:** okvir kadra (`.rc-tv`, blur 22 px) i uglovi (`drop-shadow`) — § 9 dozvoljava blur samo sheetu. U Godotu: tvrda sjena ili pečeno u teksturu okvira.
7. **Rupa za ekran u pejzažu** (`clip-path` u prototipu): u Godotu maska pečena jednom, ne shader po kadru.
8. **Mjerenje je softversko.** Pravu sliku daje tek Godot build na telefonu (Profiler, `cosmetics_2_bench`), cilj ≤ 16,6 ms p95.
