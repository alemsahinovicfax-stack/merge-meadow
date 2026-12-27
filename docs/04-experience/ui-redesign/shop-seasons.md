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
ai_sažetak: "Mockup novog Shop taba Seasons (3 kartice pune tab, animira samo kartica u fokusu) i pop-upa sezone (polje kao Home, Pip, ladica cvijeća, kupovina) + inventar pokreta prema igri, mapa zvukova i FPS prije/poslije — čeka odobrenje vlasnika, bez koda u igri."
---

# Shop › Seasons — redizajn (mockup)

Roditelj: [[04-experience/_index|Iskustvo]] · Vizuelni smjer: [[04-experience/art-direction|art-direction]] ·
Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2), [[04-experience/pristupacnost|pristupacnost]]

Status: **čeka tvoje odobrenje**. Kod u `game/` nije diran.

## Gdje je

- Prototip: `design/ui-redesign/shop-seasons/index.html` (otvori u Edgeu; treba UI kit v1 u `design/ui-redesign/kit/`).
- Slike: `design/ui-redesign/shop-seasons/png/` (37: 30 na 1080×2400, 7 na 1080×1920; opisi u `png/opis.json`).
- Video: `design/ui-redesign/shop-seasons/video/` — demo 18 s i tura kroz listu 14 s (MP4 + GIF).
- Puna specifikacija: `design/ui-redesign/shop-seasons/spec.md`.

## Šta je novo

- **Tri sezone pune cijeli tab.** Kartica = trećina visine liste, na svakom telefonu. Lista se lijepi po kartici.
- **Kartice su male scene** (ui-art slojevi); kreće se samo kartica u sredini (budžet § 9), s blagim animacijama: talasi (Coral), padalice (Starfall),
  faze mjeseca (Moonlit), žar (Ember), fenjeri (Lantern), pahulje i inje (Frost), lišće (Amber), latice (Country).
  Ime i cijena su uvijek u mirnom dijelu.
- **Sve sezone u Shopu:** i besplatne (s uslovima i trakama napretka) i „Coming soon" (Rainpetal Hollow, bez datuma).
- **Pop-up raste iz kartice.** Polje sezone kao na Homeu niče T1 → T3. Pip uskače; tap na Pipa, tlo ili cvijet
  — on reaguje, hoda, njuši. Ladica: 6 cvjetova, rijetkost, tri tiera, sadržaj sezone, kupovina.
- **Pozadina prati cvijet** koji gledaš: nebo polja, ladica i **bina cvijeta** — ui-art pozadina baš tog
  cvijeta. Tierovi se sami nižu T1 → T3 (pozadina sve bogatija); tap na T1 / T2 / T3 pokaže taj tier.
- **Kupovina kao danas** (dva tapa, „Need N more coins"), i s kartice i iz pop-upa, plus mala proslava.
- Svaka animacija ima Reduce motion verziju. Nema tajmera, popusta ni „ograničeno".

## Pitanja za tebe

1. **Redoslijed sezona:** fiksni kao Home i Journal (sada), ili tvoje / sljedeća za kupiti prve?
   **Preporuka: fiksni** — sezona je uvijek na istom mjestu, a stanje se vidi na oznaci i dugmetu.
2. Besplatne sezone prvi put u Shopu — u redu?
3. Kupovina i s kartice i iz pop-upa (preporuka) ili samo iz pop-upa?
4. „Coming soon" kartica za 9. sezonu sada (bez datuma) ili tek kad je blizu?
5. Pip u pop-upu: tvoj trenutni skin (preporuka) ili uvijek Classic?

## Pokret, zvuk i FPS

Igra je uzor. Ovdje je svaka animacija prototipa, šta igra danas radi za isti tip i koji zvuk ide.
Izvor brojeva iz igre: `UiShopV2`, `UiCoinPrice`, `UiMotion`, `UiSeasons`, `UiPopups.ANIM`, `seasons_kit.json`, `sounds.json`.
Faza 2 (kad kit donese `motion.js` / `audio.js`): trajanja i krive na tokene igre, zvukovi u prototip.

### Inventar animacija (prototip ↔ igra)

| # | Element · okidač | Prototip: trajanje, kriva | Petlja / čestice | Reduce motion | Igra danas (isti tip) | Razlika → faza 2 |
|---|---|---|---|---|---|---|
| 1 | Lista · povlačenje i pušt. | lijepljenje po kartici 0,36 s ease-out; guma 0,35; prag 6 px; ±1 kartica | — | odmah | `TouchScroller`: slobodna inercija (trenje e^−4,5t), bez lijepljenja, prag 12 px | prag → 12 px; lijepljenje = pitanje vlasniku |
| 2 | Lista · traka skrola | pojavi se, nestane za 0,3 s poslije 1,2 s | — | stoji 0,7 | nema trake | novo; prijedlog: ukloniti |
| 3 | Lista · prvi ulaz | pomak 24 px, 0,9 s, sinus | — | nema | nema | novo (znak da ima još) |
| 4 | Lista · boja stranice | pretapanje 0,5 s prema sezoni u sredini | — | isto (boja) | stranica mirna | novo, jeftino |
| 5 | Kartica · paralaksa pri skrolu | 4 sloja: 30 / 18 / 8 / 4 px | — | nema | statična panorama | novo; Godot: 2–3 pečena sloja |
| 6 | Kartica u fokusu · ambijent | čestice, oblaci, fenjeri, mjesec (8 faza × 2,4 s), padalice 5,5 s | 1 petlja, ≤ 24 stvari | sve stoji | kartica statična (§ 9) | **novo**: samo kartica u fokusu |
| 7 | Kartica u fokusu · njihanje cvijeća | ±3°, 3–5 s, pivot dno (`UiSeasons.SWAY`) | petlja 2 | stoji | portreti mirni; polje se njiše isto | isti tokeni kao polje |
| 8 | Kartice van fokusa / van ekrana | stoje / ne crtaju se | 0 | — | van ekrana ne animira | isto |
| 9 | Dugme · pritisak | nema | — | — | lice spusti 4 px dok drži; tap na puštanje | dodati pritisak (`T_PRESS` 80 ms) |
| 10 | Dugme · Buy → Confirm | traka 3 s linearno; povratak bez popa | — | traka ostaje | isto + pop 1,06 (0,22 s back) na svaku promjenu | dodati pop 1,06 |
| 11 | Dugme · nema coina | tresenje 6 px sinus (4 titraja, gasi se), 0,32 s | — | nema | koraci −12/+12/−8/+8/0 px, 0,32 s linearno | oblik na igrin niz |
| 12 | Mjehur „Need N more coins" | ulaz 0,15 s fade + 4 px; 2,2 s; izlaz 0,25 s | — | samo fade | scale 0,9 → 1 (0,15 s back), 1,6 s, nestane odmah | 2,2 → 1,6 s; ulaz scale |
| 13 | Dugme · kupuje | „Yours" 0,6 s + prsten 0,42 s cubic-out (0,3 → 1,6 h) | — | prsten ostaje | isto | isto ✓ |
| 14 | Kupovina · prasak | 24 komada, 1,25 s, gravitacija | 24, jednokratno | nema | **nema praska** (samo prsten) | pitanje: zadržati? |
| 15 | Kupovina · talas procvata | cvijeće 1 → 1,24 → 1, 0,5 s, razmak 0,06 s | — | nema | nema | novo |
| 16 | Kupovina · oznaka „pečat" | 1,45 → 1, 0,28 s back-out | — | nema | nema | novo |
| 17 | Kupovina · „−N" | pada 26 px, 1,0 s, fade ease-in | — | stoji | pada 60 px, 0,6 s cubic-in | 1,0 → 0,6 s, 60 px |
| 18 | Zaglavlje · coin čip | broj skoči + pop 1,22, 0,42 s back | — | samo broj | smanjenje skoči bez popa | ukloniti pop na trošenje |
| 19 | Toast („is yours", „Opening Home") | ulaz 0,2 s fade + 10 px; 1,9 s; izlaz 0,3 s | — | samo fade | Shop toast: fade 0,2 / 1,6 s / 0,25, bez pomaka; za sezonu nema toasta | 1,9 → 1,6 s, bez pomaka |
| 20 | Pop-up · ulaz | raste iz kartice (clip) 0,38 s ease-out; ladica 0,42 s; naslov 0,28 s −12 px | — | fade 0,15 s | sheet odozdo 0,32 s cubic-out, scrim 0,2 s; RM odmah | drugačiji ulaz (namjerno); trajanje ok |
| 21 | Pop-up · izlaz | nazad u karticu 0,26 s ease-in | — | fade 0,15 s | 0,28 s cubic-in | 0,26 → 0,28 s |
| 22 | Polje · niče | 13 cvjetova, razmak 0,055 s; T1 → T3 po 0,5 s; rast 0,42 s 0 → 1,12 → 1 | — | odmah T3 | rast 0,42 s back, razmak 0,08 s | razmak → 0,08 s |
| 23 | Polje · ambijent sezone + latice cvijeta | kit čestice + do 9 latica (9 s) | 1 petlja, ≤ 24 | stoje | `SeasonAmbient` isto | isto ✓ |
| 24 | Polje · njihanje | ±3°, 3–5 s | petlja 2 | stoji | isto | isto ✓ |
| 25 | Izbor cvijeta (čip, cvijet) | nebo i ladica 0,45 s ease-in-out; detalj 0,22 s; prsten 0,3 s pa stoji | — | boje (bez pokreta) | nema izbora u sheetu | novo |
| 26 | Bina cvijeta | pozadina 0,3 s; tier sam T1 → T3 po 0,45 s; rast 0,42 s; zraci se smire 1,1 s | jednokratno | odmah T3, mirno | Journal sheet statičan | novo |
| 27 | Tap na cvijet u polju | klimanje ±10°, 3 titraja, 0,8 s | — | nema | „nije spreman": ±6°, 2 titraja, 0,36 s | → ±6° / 0,36 s |
| 28 | Pip · ulaz, hod, njuškanje, tap niz | greet; hod ~320 px igre/s; giggle → hop → huff → flop (3 s) | 1 rig | stoji, samo izraz | isti klipovi i tap niz; hod 95–280 px/s | brzina hoda → 150 (sniff) / 280 (visit) |

Ukupno po ekranu: **lista** = ambijent kartice u fokusu + njihanje = 2 petlje, ≤ 24 stvari.
**Pop-up** = ambijent + njihanje = 2 petlje, ≤ 24 stvari, plus jedan Pip rig. Sve ostalo je jednokratno.

Igra danas nema Reduce motion na: prstenu kupovine, pulsu coin čipa, „−N" padu i Camp prasku (stari propust, nije dio ovog posla).

### Mapa zvukova

Prototip još nema zvuk (faza 2). Sve je iz `game/data/audio/sounds.json`; isto kao `audio-direction.md`.

| Interakcija | Zvuk | Napomena |
|---|---|---|
| Tap na karticu → pop-up | `ui_open` | tap kartice sam je tih (kao red u Journalu) |
| X / zatvaranje pop-upa | `ui_back` + `ui_close` | kao Wardrobe; Android back: `ui_close` |
| Skrol, lijepljenje, traka | — | igra nema zvuk skrola |
| Tab Seasons / Looks / Boosters | `ui_tab` | grupa `nav`, 120 ms |
| Buy (prvi tap) | `ui_tap` | |
| Confirm (drugi tap) | — | zvuk daje kupovina |
| Kupovina za coine gotova | `coins_spend` + vibracija 25 ms | prsten, „−N", prasak, talas su tihi |
| Besplatna sezona otključana | `unlock` + vibracija 40 ms | duck −9 dB |
| Nema coina / nema ★3 | `ui_denied` | mjehur nema svoj zvuk; nema toasta |
| Potvrda istekla (3 s) | — | |
| Play / „Open on Home" | `ui_play` (+ `ui_swipe` kad se stranica pomjeri) | kao igra |
| Toast | — | Shop toast u igri je tih |
| Čip cvijeta u ladici | `ui_tap` | |
| T1 / T2 / T3 | `ui_tab` | segmentirana kontrola |
| Bina: tierovi se sami nižu | **novi zvuk** `bloom_step` (soft, −23 dB, chain +2 polutona, 3 koraka) | prijedlog; bez njega tiho |
| Polje niče | — | rast u igri je tih; zvuk otvaranja je `ui_open` (ne `field_open`, to je Home prelaz) |
| Tap na cvijet u polju | `ui_tap` | kao „nije spreman" u igri |
| Tap na tlo (Pip hoda) | `ui_tap` | igra: tap na tlo = `ui_tap` |
| Tap na Pipa | giggle / hop `pip_pop` · huff `pip_thump` · flop `pip_bonk` | `PIP_TAP_SFX`; isti niz |
| Pip klipovi (greet, sniff, kihanje) | događaji klipa (`pip_sneeze` …), −6 dB | iz `animations.json` |
| Ambijent, njihanje, bina | — | |
| Muzika | ne mijenja se | pregled sezone ne pušta njenu temu |

### FPS prije / poslije

Mjereno u headless Edgeu (UI kit), 405×900 uz DPR 2,667 (1080×2400), CPU usporen 4× i 6× kao slab telefon.
Stara i nova stranica su se vrtile naizmjenično (3 puta, medijan), jer druge sesije dijele mašinu.
Edge ovdje crta **softverski**, pa su apsolutni FPS niski; važni su odnos prije/poslije i **glavna nit ms/frejm**
(skripta + stil + layout + crtanje), što je najbliže trošku na telefonu. Alat: `tools/bench.py`, brojevi u `bench/`.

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
   Zraci i zvjezdice = jednokratni Tween, ne `_process` petlja.
6. **Petlje:** lista 2 (ambijent + njihanje kartice u fokusu), pop-up 2 + jedan Pip rig.
   Prsten izabranog cvijeta i zraci bine ne smiju postati treća petlja.
7. **Prasak kupovine (24 komada)** igra danas nema. Ako ostane: kroz `ScatterBurst` (≤ 24 živa), bez njega u Reduce motion.
8. **Reduce motion u igri** nema na prstenu kupovine, pulsu coin čipa, „−N" padu i Camp prasku.
   Novi ekran ih treba gasiti (`UiMotion.fx()`); stare treba popraviti posebno.
