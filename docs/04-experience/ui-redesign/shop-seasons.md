---
type: iskustvo
status: draft
milestone: M8
tags: [ui-redesign, shop, sezone, mockup]
povezano:
  - _index
  - art-direction
  - pristupacnost
  - design-pillars
  - audio-direction
ai_sažetak: "Mockup novog Shop taba Seasons (3 kartice pune tab, animira samo kartica u fokusu) i pop-upa sezone (polje kao Home, Pip, ladica cvijeća, kupovina); faza 2: pokret i zvuk usklađeni s igrom (kit motion/audio), tabela po redovima, FPS A/B — čeka odobrenje vlasnika, bez koda u igri."
---

# Shop › Seasons — redizajn (mockup)

Roditelj: [[04-experience/_index|Iskustvo]] · Vizuelni smjer: [[04-experience/art-direction|art-direction]] ·
Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2), [[04-experience/pristupacnost|pristupacnost]]

Status: **čeka tvoje odobrenje**. Kod u `game/` nije diran.

## Gdje je

- Prototip: `design/ui-redesign/shop-seasons/index.html` (otvori u Edgeu; treba UI kit v1.2 u `design/ui-redesign/kit/`).
  Zvuk kreće poslije prvog tapa; `?mute=1` bez zvuka.
- Slike: `design/ui-redesign/shop-seasons/png/` (39: 32 na 1080×2400, 7 na 1080×1920; opisi u `png/opis.json`).
- Video: `design/ui-redesign/shop-seasons/video/` — demo 18 s i tura kroz listu 14 s (MP4 **sa zvukom** + GIF).
  Spisak zvukova po videu: `video/*_sfx.json`.
- Puna specifikacija: `design/ui-redesign/shop-seasons/spec.md`.

## Šta je novo

- **Tri sezone pune cijeli tab.** Kartica = trećina visine liste, na svakom telefonu.
  Lista skrola slobodno, s inercijom kao svaka lista u igri (`TouchScroller`), bez lijepljenja po kartici.
- **Kartice su male scene** (ui-art slojevi); kreće se samo kartica u sredini (budžet § 9), s blagim animacijama: talasi (Coral), padalice (Starfall),
  faze mjeseca (Moonlit), žar (Ember), fenjeri (Lantern), pahulje i inje (Frost), lišće (Amber), latice (Country).
  Ime i cijena su uvijek u mirnom dijelu.
- **Sve sezone u Shopu:** i besplatne (s uslovima i trakama napretka) i „Coming soon" (Rainpetal Hollow, bez datuma).
- **Pop-up raste iz kartice.** Polje sezone kao na Homeu niče T1 → T3. Pip uskače; tap na Pipa, tlo ili cvijet
  — on reaguje, hoda, njuši. Ladica: 6 cvjetova, rijetkost, tri tiera, sadržaj sezone, kupovina.
- **Pozadina prati cvijet** koji gledaš: nebo polja, ladica i **bina cvijeta** — ui-art pozadina baš tog
  cvijeta. Tierovi se sami nižu T1 → T3 (pozadina sve bogatija); tap na T1 / T2 / T3 pokaže taj tier.
- **Kupovina kao danas** (dva tapa, traka potvrde 3 s, „Need N more coins", prsten i „✓ Yours", „−N"),
  i s kartice i iz pop-upa. Bez praska i dodatne proslave.
- Svaka animacija ima Reduce motion verziju. Nema tajmera, popusta ni „ograničeno".

## Pitanja za tebe

1. **Redoslijed sezona:** fiksni kao Home i Journal (sada), ili tvoje / sljedeća za kupiti prve?
   **Preporuka: fiksni** — sezona je uvijek na istom mjestu, a stanje se vidi na oznaci i dugmetu.
2. Besplatne sezone prvi put u Shopu — u redu?
3. Kupovina i s kartice i iz pop-upa (preporuka) ili samo iz pop-upa?
4. „Coming soon" kartica za 9. sezonu sada (bez datuma) ili tek kad je blizu?
5. Pip u pop-upu: tvoj trenutni skin (preporuka) ili uvijek Classic?

### Pitanja poslije faze 2 (pokret i zvuk)

Odluke su donesene po pravilu „igra je uzor". Možeš tražiti drugačije:

6. **Lista:** slobodna inercija kao u igri (sada) ili lijepljenje po kartici (`?snap=1`)?
   **Preporuka: inercija** — ista lista kao svuda u igri.
7. **Ambijent Shopa** `amb_shop_seasons`: tih kao igra (sada) ili tiho upaljen dok gledaš listu (`?amb=1`)?
8. **Bina cvijeta:** novi zvuk `bloom_step` na T2 i T3 dok se tierovi sami nižu. Zadržati?
9. **„Open on Home":** prototip ne može preći na Home, pa pokaže toast „Opening X on Home" i zatvori pop-up.
   U igri bi to bio pravi prelaz na Home (`ui_play`). U redu?
10. **Besplatna sezona:** `unlock` + toast „X unlocked". Igra besplatne sezone danas ne otvara u Shopu, pa nema uzora.
    Plaćena sezona ostaje samo `coins_spend` (bez `unlock` fanfare), kao u igri. U redu?
11. **Pip poslije kupovine** u pop-upu skoči od radosti (binky, pa greet). Igra u Shopu nema Pipa. Zadržati?
12. **Paralaksa kartica** je ugašena (igra ima mirnu panoramu). Vidi `?parallax=1`. Vratiti?
13. **Reduce motion:** polje se odmah pokaže u T3, bez rasta i bez zvuka bine. U redu?

## Pokret, zvuk i FPS

**Faza 2 (gotova):** prototip koristi kit `motion.js` / `audio.js` (tokeni i zvukovi igre).
Pravilo vlasnika: **igra je uzor**. Što igra već ima radi tačno kao u igri (trajanje, kriva, skala, zvuk, Reduce motion).
Što je vlasnik izričito tražio, a igra nema, ostaje, ali tokenima igre i u budžetu § 9.
Ukrasi koje igra nema, a niko ih nije tražio, izlaze. Neki ostaju kao varijanta u URL-u, za poređenje.
Izvor brojeva iz igre: `TouchScroller`, `UiCoinPrice`, `ShopBuyButton`, `NeedCoinsBubble`, `UiMotion`,
`season_stage._run_field_tween`, `season_field.gd`, `pip_field_wander.gd`, `sounds.json`.

Varijante (dev panel › Compare): `?snap=1` stara lista s lijepljenjem · `?amb=1` ambijent Shopa ·
`?parallax=1` paralaksa kartica · `?mute=1` bez zvuka. Zvuk kreće tek poslije prvog tapa (pravilo preglednika).

**Krug 5 (konzistentnost 4 mockupa):** sva četiri mockupa su upoređena međusobno, s kitom i s igrom.
Tabela i liste izmjena su u `design/ui-redesign/_konzistentnost.md`.
U Seasons je popravljeno pet stvari: tabovi Shopa su živi (red 29), zvuk dugmadi u pop-upu ide na dodir (red 9),
čip i tier imaju pritisak 0,97, toast je jedan u isto vrijeme (red 19), a kit je 54677d6.

### Inventar animacija (prototip ↔ igra) — stanje poslije faze 2

| # | Element · okidač | Faza 2 u prototipu (trajanje, kriva, RM) | Igra (isti tip) | Status |
|---|---|---|---|---|
| 1 | Lista · povlačenje i puštanje | `TouchScroller`: prag 12 px igre, os 1,2×, brzina lerp 0,6; inercija v·e^(−4,5t), 240–6000 px/s, staje na 30 px/s; prst stajao > 0,08 s → bez inercije; dodir zaustavlja inerciju; bez gume i lijepljenja; dugme pod prstom dobije `cancel_press` | isto | **usklađeno** (lijepljenje samo `?snap=1`) |
| 2 | Lista · traka skrola | uklonjena | nema | **usklađeno** |
| 3 | Lista · prvi ulaz (pomak 24 px) | uklonjen | nema | **usklađeno** (izašlo: ukras) |
| 4 | Lista · boja stranice prema sezoni | uklonjena; stranica mirna `#FBEDD7` | stranica mirna | **usklađeno** |
| 5 | Kartica · paralaksa pri skrolu | ugašena; samo `?parallax=1` | statična panorama | **usklađeno** (varijanta za poređenje) |
| 6 | Kartica u fokusu · ambijent (talasi, padalice, mjesec, žar, fenjeri, inje, lišće, latice) | kao faza 1: samo kartica u sredini, 1 petlja, ≤ 24 stvari; RM stoji | kartice statične (§ 9) | **ostaje — tražio vlasnik** |
| 7 | Kartica · njihanje cvijeća | ±3°, 3–5 s (`UiSeasons.SWAY`); RM stoji | isto na polju | **usklađeno** |
| 8 | Kartice van fokusa / ekrana | stoje / ne crtaju se | isto | **usklađeno** |
| 9 | Dugme · pritisak | odmah, lice 4 px igre dolje (1,5 px CSS), sjena kraća. U listi zvuk i radnja na puštanje. U pop-upu (X, dugme, čip, tier) zvuk na dodir, radnja na puštanje (kit `ui.tapSound`); čip i tier 0,97 dok je prst na njima | isto; igra van liste okida i radnju na dodir (stavka kita K1) | **usklađeno** (krug 5) |
| 10 | Dugme · Buy → Confirm | traka 3 s linearno; pop 1,06 (0,088 + 0,132 s BACK) na svaku promjenu stanja; RM bez popa | isto | **usklađeno** |
| 11 | Dugme · nema coina | koraci −12 / +12 / −8 / +8 / 0 px igre, po 0,064 s; RM bez tresenja | isto | **usklađeno** |
| 12 | Mjehur „Need N more coins" | oblik `NeedCoinsBubble` (#FFE8B8, 64 px, rep 28×14); scale 0,9 → 1, 0,15 s BACK; 1,6 s; nestane odmah; RM samo pojava | isto | **usklađeno** |
| 13 | Dugme · kupljeno | „✓ Yours" 0,6 s + prsten 0,42 s CUBIC OUT (0,3 → 1,6 h, 12 px igre, `#FFF5D1`); RM bez prstena | isto; igra prsten crta i s RM | **usklađeno** (RM po `UiMotion.fx()`; igri je to stari propust) |
| 14 | Kupovina · prasak (24 komada) | uklonjen | nema | **usklađeno** (izašlo) |
| 15 | Kupovina · talas procvata | uklonjen | nema | **usklađeno** (izašlo) |
| 16 | Kupovina · oznaka „pečat" | uklonjen | nema | **usklađeno** (izašlo) |
| 17 | Kupovina · „−N" | kit `spendPop`: pada 60 px, 0,6 s CUBIC IN | isto | **usklađeno** |
| 18 | Zaglavlje · coin čip | trošenje: broj skoči, bez popa; nema coina: puls 0,12 BACK → 1,06, 0,18 → 1 + prsten | isto | **usklađeno** |
| 19 | Toast | kit Shop toast: 0,2 s, drži 1,6 s, tih, bez pomaka; jedan u isto vrijeme (nova poruka zamijeni staru, `show_text`); plaćena kupovina **bez toasta**; samo „X unlocked" (besplatna) i „Opening X on Home" | za kupljenu sezonu nema toasta | **usklađeno** za plaćenu; 2 toasta su zamjena (pitanja 9–10) |
| 20 | Pop-up · ulaz | kao Home kartica → polje (`_run_field_tween`): isječak iz kartice 0,56 s CUBIC IN-OUT, ugao 20 → 0; dugmad i natpisi 0,60–0,92 (+16 px); RM × 0,55 | Home kartica → polje | **usklađeno** |
| 21 | Pop-up · izlaz | ista putanja nazad, 0,44 s × koliko je otvoren; X ili Android back / Esc | Home polje → kartica | **usklađeno** |
| 22 | Polje · niče | formula igre (početak 0,2, korak 12/560, alpha 100/560, skala 200/560); T2 / T3 talasi rasta 0,42 s BACK, razmak 0,08 s; RM odmah T3 | `season_field.gd` | **usklađeno** |
| 23 | Polje · ambijent sezone | `SeasonAmbient` iz kita; pojavi se 0,3 s tek kad je pop-up otvoren; latice cvijeta izbačene | isto | **usklađeno** |
| 24 | Polje · njihanje | ±3°, 3–5 s; RM stoji | isto | **usklađeno** |
| 25 | Izbor cvijeta (čip, cvijet) | boja neba, ladice i bine 0,22 s CUBIC IN-OUT (`homeCard.swap`); detalj i prsten 0,2 s CUBIC OUT (`tab`); RM samo boja | igra nema izbor u sheetu | **ostaje — tražio vlasnik** („pozadina prati cvijet"), tokeni igre |
| 26 | Bina cvijeta | pozadina 0,22 s; tier sam T1 → T2 → T3 (rast 0,42 s BACK), zvuk `bloom_step`; smirivanje zraka izbačeno; RM odmah T3, tiho | Journal sheet statičan | **ostaje — tražio vlasnik** („tierovi, rijetkosti"), tokeni igre |
| 27 | Tap na cvijet u polju | 6°·sin(2π·2t)·(1−t), 0,36 s + `ui_tap`; RM bez | `play_nudge` + `ui_tap` (cvijet nije spreman) | **usklađeno** |
| 28 | Pip · ulaz, hod, tap | hod 280 px igre/s (`PIP_VISIT_SPEED`), 0,35–2,8 s, ubrzanje 0,15 s; tap na Pipa reaguje odmah, niz giggle → hop → huff → flop u prozoru 3 s, odmor 0,3 s; klipovi života −6 dB, reakcije 0 dB; RM klizi bez skoka | `season_field.gd` `_pip_visit`, `_tap_pip` | **usklađeno** za brzinu, tap niz i zvuk. Hod na tap tla i do izabranog cvijeta **traži vlasnik** („tap → hoda, gleda cvijet"); u igri Pip ide do cvijeta tek kad ga bereš |
| 29 | Tabovi Shopa (Seasons · Looks · Boosters) | živi: `ui_tab` na dodir, i na aktivnom tabu; labela 0,97; palac 0,2 s CUBIC OUT; sadržaj kit `tabSwitch` (staro alpha → 0, novo ±48 px igre, 0,2 s CUBIC OUT; RM bez pomaka); potvrda kupovine se otkaže; Looks i Boosters pokažu napomenu (svoji mockupi) | `shop_tab_bar.gd`, `shop_screen.gd:340` | **usklađeno** (krug 5; bili statični) |

Ukupno po ekranu: **lista** = ambijent kartice u fokusu + njihanje = 2 petlje, ≤ 24 stvari.
**Pop-up** = ambijent + njihanje = 2 petlje, ≤ 24 stvari, plus jedan Pip rig. Sve ostalo je jednokratno.

Igra danas nema Reduce motion na: prstenu kupovine, pulsu coin čipa, „−N" padu i Camp prasku (stari propust, nije dio ovog posla).
Prototip ide po kitu (`UiMotion`), pa ih u RM gasi.

### Mapa zvukova (faza 2: pušta se u prototipu i u videu)

Sve je iz `game/data/audio/sounds.json` preko kit `audio.js` (glasnoća, visina, cooldown, nizovi kao u igri).

| Interakcija | Zvuk | Napomena |
|---|---|---|
| Tap na karticu → pop-up | `field_open` | tap kartice je tih; pop-up je prelaz Home kartica → polje, pa nosi njegov zvuk |
| X → zatvaranje | `ui_back` + `field_close` | |
| Android back / Esc → zatvaranje | `field_close` | |
| Skrol, inercija | — | igra nema zvuk skrola (`ui_swipe` samo u `?snap=1`) |
| Buy (prvi tap) | `ui_tap` | |
| Confirm (drugi tap) | — | zvuk daje kupovina |
| Kupovina za coine gotova | `coins_spend` | prsten, „✓ Yours", „−N" su tihi |
| Besplatna sezona otključana | `unlock` | |
| Nema coina / nema ★3 | `ui_denied` | mjehur i puls čipa su tihi |
| Potvrda istekla (3 s) | — | |
| Play / „Open on Home" | `ui_play` | |
| Toast | — | Shop toast u igri je tih |
| Čip cvijeta u ladici, tap na cvijet, tap na tlo | `ui_tap` | kao `season_field.gd` (cvijet nije spreman, tap na zemlju); čip svira na dodir, polje na puštanje (kratak tap) |
| Tab Shopa | `ui_tab` | na dodir, i na aktivnom tabu (`shop_tab_bar.gd:137`) |
| T1 / T2 / T3 (ručni tap) | `ui_tab` | bez `bloom_step` |
| Bina: tierovi se sami nižu | `bloom_step` (novi, iz `redesign-sfx`) | T1 tih (nosi ga otvaranje ili tap), T2 `step 1`, T3 `step 2`; RM nema niza → tiho |
| Polje niče | — | rast polja na Homeu je tih |
| Tap na Pipa | `pip_pop` / `pip_thump` / `pip_bonk` | `PIP_TAP_SFX`, isti niz |
| Pip klipovi (greet, sniff, kihanje …) | događaji klipa, −6 dB | iz `animations.json` |
| Ambijent Shopa `amb_shop_seasons` | — | po defaultu tih (kao igra); samo `?amb=1`, 0,5 s pretapanje, gasi se kad je pop-up otvoren |
| Muzika | ne mijenja se | pregled sezone ne pušta njenu temu |

### FPS prije / poslije

Mjereno u headless Edgeu (UI kit), 405×900 uz DPR 2,667 (1080×2400), CPU usporen 4× i 6× kao slab telefon.
Stara i nova stranica su se vrtile naizmjenično (3 puta, medijan), jer druge sesije dijele mašinu.
Edge ovdje crta **softverski**, pa su apsolutni FPS niski; važni su odnos prije/poslije i **glavna nit ms/frejm**
(skripta + stil + layout + crtanje), što je najbliže trošku na telefonu. Alat: `tools/bench.py`, brojevi u `bench/`.

#### Faza 2 prema fazi 1 (05e9609), A/B 2026-12-27

Stranica iz 05e9609 sa svojim kitom v1 (A) i faza 2 s kitom v1.2 (B), naizmjenično. Brojevi: `bench/ab2_*.json`.

| Scena | CPU | FPS faza 1 → faza 2 | p95 ms | frejmovi > 16,7 ms | glavna nit ms/frejm |
|---|---|---|---|---|---|
| Lista miruje (sredina) | 4× | 27 → **30** | 150 → 117 | 43 % → 42 % | 11,2 → 8,6 |
| Lista miruje (sredina) | 6× | 36 → **34** | 100 → 100 | 42 % → 42 % | 9,4 → 9,3 |
| Lista miruje (kraj) | 4× | 31 → **31** | 117 → 100 | 38 % → 43 % | 10,2 → 7,4 |
| Lista miruje (kraj) | 6× | 30 → **37** | 133 → 83 | 42 % → 42 % | 8,4 → 7,9 |
| Lista skrola | 4× | 25 → **34** | 117 → 100 | 55 % → 39 % | 8,7 → 7,2 |
| Lista skrola | 6× | 14 → **21** | 217 → 183 | 67 % → 49 % | 10,6 → 9,2 |
| Pop-up otvori / zatvori | 4× | 16 → **16** | 183 → 200 | 67 % → 53 % | 28,6 → 18,1 |
| Pop-up otvori / zatvori | 6× | 5 → **11** | 417 → 267 | 94 % → 87 % | 50,2 → 33,9 |
| Pop-up: livada, Pip hoda | 4× | 12 → **10** | 233 → 317 | 75 % → 77 % | 13,8 → 14,1 |
| Pop-up: livada, Pip hoda | 6× | 17 → **16** | 150 → 133 | 79 % → 86 % | 10,6 → 8,5 |
| Pop-up: izbor cvijeta, bina | 4× | 13 → **13** | 183 → 200 | 80 % → 86 % | 11,0 → 9,4 |
| Pop-up: izbor cvijeta, bina | 6× | 11 → **14** | 283 → 183 | 84 % → 82 % | 18,8 → 10,0 |
| Reduce motion: lista | 4× | 30 → **34** | 83 → 100 | 41 % → 47 % | 3,4 → 2,0 |
| Reduce motion: lista | 6× | 40 → **44** | 83 → 67 | 36 % → 35 % | 2,4 → 2,4 |
| Reduce motion: livada | 4× | 37 → **37** | 100 → 83 | 46 % → 46 % | 6,8 → 5,8 |
| Reduce motion: livada | 6× | 33 → **34** | 133 → 100 | 46 % → 46 % | 12,8 → 6,9 |

**Nema pogoršanja.** Lista i pop-up su isti ili brži (skrol 25 → 34 i 14 → 21 FPS; otvaranje na 6× 5 → 11),
glavna nit je ista ili manja u svim scenama osim livade na 4× (13,8 → 14,1 ms).
- **Pronađeno i popravljeno usput:** prvo A/B je pokazalo listu 25–45 % sporiju. Uzrok: faza 1 je slojevima kartica
  davala `translate3d` (paralaksa), pa je svaki sloj bio svoj kompozitni sloj. Bez paralakse su čestice kartice
  u fokusu preslikavale velike SVG pozadine. Sada `.ss-art { transform: translateZ(0) }` (provjereno `--css` A/B: 29 → 31 FPS).
  Za Godot ne vrijedi (tamo su slojevi pečene teksture), ali potvrđuje § 9: čestice crtati u svom sloju.
- **Livada (Pip hoda)** skače u oba smjera (12 → 10 na 4×, ali 17 → 16 na 6×; ponovljeno samo livada na mirnijoj
  mašini: 28 → 33 na 4×, 31 → 25 na 6×). Glavna nit je u ponovljenom mjerenju manja (9,1 → 8,2 i 9,2 → 8,4 ms) — šum,
  ne pogoršanje. Prijelaz kita v1 → v1.2 sam po sebi: 32 → 28 i 34 → 34 (isto šum).
- Šta je fazi 2 skinulo posao: nema paralakse, boje stranice, trake, praska, talasa, latica, smirivanja bine.
  Šta je dodalo: pravi Pip hod (280 px/s s ubrzanjem), zvuk (kit `audio.js`, bez petlje), mjehur `NeedCoinsBubble`.

#### Faza 1 (6344dd1 → 05e9609)

| Scena | CPU | FPS prije → poslije | p95 ms | p99 ms | frejmovi > 16,7 ms | glavna nit ms/frejm |
|---|---|---|---|---|---|---|
| Lista miruje (sredina) | 4× | 7 → **23** | 333 → 200 | 417 → 283 | 90 % → 52 % | 16,3 → 11,0 |
| Lista miruje (sredina) | 6× | 7 → **28** | 283 → 133 | 317 → 200 | 98 % → 45 % | 20,0 → 11,5 |
| Lista miruje (kraj) | 4× | 12 → **23** | 233 → 200 | 267 → 283 | 74 % → 44 % | 11,7 → 10,7 |
| Lista miruje (kraj) | 6× | 13 → **22** | 250 → 250 | 333 → 400 | 70 % → 45 % | 14,7 → 13,1 |
| Lista skrola | 4× | 5 → **14** | 467 → 233 | 667 → 317 | 88 % → 64 % | 27,0 → 11,5 |
| Lista skrola | 6× | 3 → **13** | 600 → 233 | 700 → 350 | 100 % → 60 % | 20,3 → 12,0 |
| Pop-up otvori / zatvori | 4× | 3 → **12** | 767 → 383 | 783 → 483 | 100 % → 57 % | 63,8 → 20,6 |
| Pop-up otvori / zatvori | 6× | 3 → **5** | 750 → 550 | 1100 → 700 | 100 % → 88 % | 83,7 → 39,5 |
| Pop-up: livada, Pip hoda | 4× | 3 → **10** | 600 → 350 | 750 → 400 | 100 % → 73 % | 29,3 → 11,4 |
| Pop-up: livada, Pip hoda | 6× | 3 → **8** | 483 → 417 | 583 → 533 | 100 % → 80 % | 34,7 → 9,4 |
| Pop-up: izbor cvijeta, bina | 4× | 2 → **8** | 683 → 367 | 833 → 433 | 100 % → 91 % | 44,1 → 11,9 |
| Pop-up: izbor cvijeta, bina | 6× | 2 → **6** | 650 → 517 | 850 → 583 | 100 % → 92 % | 52,4 → 31,7 |
| Reduce motion: lista | 4× | 40 → **36** | 100 → 117 | 183 → 233 | 41 % → 39 % | 5,2 → 1,5 |
| Reduce motion: lista | 6× | 30 → **36** | 150 → 117 | 217 → 217 | 45 % → 37 % | 5,1 → 2,9 |
| Reduce motion: livada | 4× | 38 → **32** | 117 → 150 | 200 → 333 | 38 % → 44 % | 9,4 → 6,3 |
| Reduce motion: livada | 6× | 35 → **28** | 117 → 167 | 317 → 317 | 45 % → 46 % | 11,4 → 8,0 |

Šta je donijelo dobitak:
- **Lista:** kreće se samo kartica u fokusu (≤ 24 stvari + njihanje); ostale kartice stoje i ne boje se ponovo.
  Paralaksa se piše samo kad se skrol pomjeri. Glavna nit: 12–27 → 11–13 ms; FPS 2–4× veći.
- **Pop-up:** lista ispod se ne crta dok je pop-up preko ekrana; prsten bez pulsa; bina se smiri za 1,1 s;
  latice u budžetu; stil i atributi se pišu samo kad se promijene. Glavna nit: 29–84 → 9–40 ms; FPS 2–4× veći.
- **Cvijeće kao Home:** isječak crteža (`object-view-box`, kao `FlowerCropTable`) — bez njega je bojenje bilo 2–4× skuplje.
- Probano i odbačeno: kompozitni sloj za pop-up (`will-change`) — bez dobitka.

Ostaje skupo: **otvaranje pop-upa** (jedan frejm 0,4–0,7 s ovdje: gradnja 30–90 ms + prvo crtanje cijelog ekrana).
**Reduce motion livada** je malo sporija (38 → 32 FPS): glavna nit je manja (9,4 → 6,3 ms), ali je cvijeće
sada veliko kao na Homeu (više piksela) — to je traženo.

### Rizici za Godot

1. **Kartice u listi.** U igri su danas statične (§ 9: pečena tekstura). Prototip animira samo karticu u fokusu.
   Godot: pečene teksture + jedan `SeasonAmbient` koji se premješta na karticu u fokusu; ostale mirne.
   Ako je i to skupo na slabom telefonu: sve kartice mirne, ambijent samo u pop-upu.
2. **Memorija.** Paralaksa traži 3 sloja po kartici (~2 MB po sloju na 1080). Držati samo vidljive ±1,
   ili 2 sloja / 0,75 rezolucije na slabom telefonu.
3. **Otvaranje pop-upa = jedan skup frejm.** Gradnja (13 cvjetova, ambijent, Pip rig, bina) traje 30–90 ms
   na 4× sporijem CPU-u, plus prvo crtanje cijelog ekrana. Godot: scenu pop-upa instancirati unaprijed
   (dok lista miruje, kao Shop kartice jedna po frejmu) i samo je otkriti; ulaz iz kartice =
   `clip_contents` kontejner s Tween pravougaonikom, sadržaj se ne gradi ponovo.
4. **Cvijeće veličine kao Home** traži isječak (`FlowerCropTable`). Bez njega se crta i prazni rub slike —
   u prototipu je to bojenje bilo 2–4× skuplje.
5. **Bina cvijeta:** 144 pozadine (~6 MB pečeno na 320 px). Učitavati lijeno, samo izabrani cvijet.
   Bina je mirna (faza 2): samo pretapanje dvije teksture i rast cvijeta, bez `_process` petlje.
6. **Petlje:** lista 2 (ambijent + njihanje kartice u fokusu), pop-up 2 + jedan Pip rig.
   Prsten izabranog cvijeta ne smije postati treća petlja.
7. **Kupovina** ide postojećim kodom (`UiCoinPrice` / `ShopBuyButton`, `spend_pop`, `NeedCoinsBubble`): prasak,
   talas i pečat su izbačeni u fazi 2, pa nema novog efekta za portovati.
8. **Reduce motion u igri** nema na prstenu kupovine, pulsu coin čipa, „−N" padu i Camp prasku.
   Novi ekran ih treba gasiti (`UiMotion.fx()`); stare treba popraviti posebno.
