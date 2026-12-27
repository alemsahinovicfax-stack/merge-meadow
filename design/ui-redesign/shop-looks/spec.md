---
type: iskustvo
status: draft
milestone: M8
tags: [ui-redesign, shop, looks, mockup, kozmetika]
povezano:
  - shop-looks
  - kozmetika-paket-3
  - vizuelni-jezik
ai_sažetak: "Spec mockupa Shop · Looks v3: sticky traka sekcija + filter, mreža 2 kolone s izlozima, pop-up za svaku stavku (Pip na bini iz ui-art reaguje na tap i hoda; Meadow tint i Trail kao „snimak runa": kadar kao ekran kamere usred pejzaža sezone, kamera prati Pipa, swish pri promjeni trake), kupovina i dalje direktno s kartice; mjere iz prototipa."
---

# Shop · Looks v3 — spec mockupa

> Mockup za odobrenje. U `game/` se ništa ne mijenja dok vlasnik ne odobri.
> Prototip: `design/ui-redesign/shop-looks/index.html` (otvori u Edge/Chrome; sve radi na dodir/klik).
> Slike: `png/` (65). Video: `video/` (2 MP4 + 2 GIF + posteri).
> Mjere su u **CSS px** telefona 405 × 900 (= 1080 × 2400). U Godot: `px = css × 2,667`. 1 CSS px ≈ 1 dp.
> Provjereno i na 405 × 720 (= 1080 × 1920): sve PNG s `_16x9`.
> **v2 (2026-12-26):** Meadow tint i Trail (kartice i pop-upi) su sada „snimak runa" iz ui-art — §2.3, §2.4, §5.4a. Pip skinovi su isti kao v1.

## 0. Šta se mijenja (ukratko)

| Danas | Novo |
|---|---|
| Jedna kolona, isti zeleni pregled za sve | **Mreža 2 kolone** s „izlozima": svaka stavka ima svoju ukrašenu scenu |
| Tap radi samo na dugmetu cijene | **Tap na karticu otvara pop-up**; dugme cijene i dalje kupuje direktno |
| Naslov slota | **Sticky traka sekcija** (skok, filter) + zaglavlje sekcije s napretkom |
| Meadow = tamna staza, nijansa se jedva vidi | Meadow kartica = **mali snimak runa** u svojoj sezoni (pejzaž + kadar sa stazom u nijansi); pop-up = **snimak runa kroz 8 sezona**: kadar kao ekran kamere, kamera prati Pipa, swish pri promjeni trake + Compare |
| Trail (paket 3) = statičan pregled | Trail = isti snimak, ukras uz desni rub staze **prolazi pored Pipa**, tap ga pokrene |
| Kupljeno = „Yours", oblačenje samo u Ormaru | Kupljeno = **„Wear"** na kartici i u pop-upu; nošeno = „✓ Wearing" + „Take off" u pop-upu |
| Pip skin pregled = Pip na ravnoj pozadini | **Bina skina** (ui-art): dvorac, snijeg, lampioni… Pip na tap radi potpis, skok, mahanje; tap na tlo = hoda |

Album (slot `journal_frame`) **nije u ovom mockupu**: sekcija stoji na kraju liste kao rezervisano mjesto (3 prazne kartice „Comes after the Journal"). Radi se poslije Journal mockupa.

Sve je usklađeno s UI kitom v1 (`design/ui-redesign/kit/`, `docs/04-experience/ui-redesign/vizuelni-jezik.md`): NEW = roza pilula, potvrda = mint, „Wear" = breskva, „Wearing" = breskva blijeda, toast = tamna pilula 1,6 s, zastor plum 48 %.

## 1. Ekran Looks

### 1.1 Raspored (od vrha)

1. Hub zaglavlje (kit `phone.js`): coini, sjemenke, cvijeće, postavke.
2. **Tenda** (prugasta breskva/krem, rub s valovima) s tabovima Seasons · **Looks** · Boosters. Tab 44 visok (+2 + 2 nevidljivo = 48 dodir), aktivan breskva. Tačka NEW na tabu kad ima novih stavki.
3. **Traka sekcija** (sticky, 64 s razmakom) — §1.2.
4. **Spotlight** „New in the meadow" (108 visok) — §1.3.
5. Sekcije po slotu, redom iz `cosmetics.json` (`order`): **Pip looks · Meadow tints · Trail decor · Album frames** (rezervisano).
6. Kraj: dugme „Wardrobe" (48) + red „New looks arrive with updates."

Rub stranice 12. Pozadina: papir `--paper` s tačkastom teksturom. Mreža: 2 kolone, razmak 10 (vodoravno) i 12 (okomito) → kartica **185,5** široka. Između sekcija 16 + zaglavlje.

### 1.2 Traka sekcija (sticky)

- Pilule: ikona slota (32, u krem krugu) + ime. Visina 44, dodir 48 (`::before`). Ime 15/800.
- Aktivna pilula = **ink** pozadina, krem tekst (ikona ostaje u krem krugu da se vidi). Ostale krem s blagim obrubom.
- Ružičasta tačka (`--new-dot`) na pilulici sekcije koja ima NEW stavke.
- **Tap** na pilulu: skrol do zaglavlja sekcije 0,32 s ease-out; zaglavlje bljesne zlatno 1,2 s (kao danas `SLOT_FLASH_SEC`).
- Desno: dugme **Filter** 48 × 44 (ikona lijevka). Tap otvara meni (214 široko, opcije 48):
  `All looks` (default) · `Not yours yet` · `Yours`. Kad filter nije All: dugme zlatno + tačka.
- Prazna sekcija pod filterom ostaje (zaglavlje + red „Nothing here yet"), da skok i brojač rade.
- Kad slotova bude više: pilule se skrolaju vodoravno, filter ostaje desno, rub pilula blijedi (maska).
- Traka se zalijepi ispod tende; tada dobije tvrdu sjenu (0 3 0, 10 %).
- Scroll-spy: aktivna je sekcija čije zaglavlje je prošlo traku.

### 1.3 Spotlight „New in the meadow"

- Kartica 381 × 108, radius 20, gradijent roza → breskva (porodica „New").
- Lijevo mini scena 140 široka: nebo + trava + pravi ukras paketa (vjetrenjača + zastavice). Desno: „NEW IN THE MEADOW" (13, velika slova), naslov paketa „Trail decor" (22/900), „6 new looks beside the run lane" (13), pilula „Take a look ›".
- Pokazuje se samo kad ima stavki s `new_since > seen_catalog` koje igrač nema. **Tap** (cijela kartica) = skok na tu sekciju.
- Bez odbrojavanja, bez „limited", bez cijene. Samo vijest (Pillar 2).

### 1.4 Zaglavlje sekcije

- Medaljon 46 (krug, ink obrub, boja slota) s ikonom slota 32; naslov 21/900; podnaslov 13/700:
  Pip: „One look at a time, everywhere Pip goes" · Meadow: „Tints the run lanes · every season" · Trail: „Decor beside the run lane" · Album: rezervisano.
- Desno čip napretka „2 / 8" (kupljeno / ukupno); kad je sve kupljeno: mint „All yours".

## 2. Kartice (izlozi)

### 2.1 Zajedničko

| Dio | Mjera | Opis |
|---|---|---|
| Kartica | 185,5 × ~293, radius 22, obrub 2,5 ink, sjena kartice | krem; kupljena `--yours` #FFF6D6 |
| Izlog | 171,5 × 150 (unutra 161,5 × 145), luk gore (70/44), 12 dolje | scena stavke; okvir 5 px u boji slota + tanka ink linija + odsjaj stakla |
| Boja slota | Pip mint · Meadow breskva · Trail nebo (`--r1-bg`) | okvir izloga i „daska" (8) ispod |
| Oznake | gore u sredini luka | NEW (roza pilula), Special (nebo, Sir Pip) |
| Značka nošenja | krug, breskva, kvačica, gore desno | samo nošena stavka |
| Ime | 16/900, jedan red, „…" | |
| Opis | 13/650, do 2 reda (min 34) | iz `description` |
| Dugme | puna širina × 48, radius 14 | §3 |

### 2.2 Pip skin

- Izlog = **bina skina iz ui-art** (§4), mirna (`<img>` slojevi, bez animacije), zum 1,15, Pip u pozi `pose_<skin>` (three_q) na postolju, ~72 visok.
- Sir Pip ima oznaku Special (u v1 kupuje se coinima 3,000; kad se IAP vrati: €3.99, lavanda samo tada).

### 2.3 Meadow tint (v2: mali snimak runa)

- Izlog = **pejzaž domaće sezone** stavke (ui-art `season_cards`, mirni `<img>` slojevi) i u sredini **mali kadar** (ekran kamere): okvir 3 krem + 2 tinta, radijus 11, od ruba izloga 22 lijevo/desno, 24 gore, 30 dole → ekran ≈ 111 × 85.
- U kadru: prava run staza **te sezone** s nijansom, coini, prepreka, Pip odozgo (nošeni skin); kamera 380 px igre široka, prati Pipa.
- **Domaća sezona** (svaka nijansa drugačija i šarena): Sunset → Amber Canopy · Lavender → Frost Orchard · Moonbeam → Moonlit Warren · Peach Haze → Coral Tide Garden · Mint Morning → Country Bloom. Nijansa boji stazu svake sezone, pa je ovo pošten primjer.
- Nijansa je **pojačana ×2** (prijedlog, §5.4). Pejzaž se ne boji (igra boji samo stazu).
- Zašto ne ui-art `meadow_tint/<nijansa>/card.svg` direktno: to je Country Bloom staza s današnjom nijansom — svih 5 kartica izgleda skoro isto (tamnozeleno). Iste ravni staze (`ground, far, lanes, stripes, edges, near, fx`) crta `runlane.js` iz istog `seasons_kit.json`, za svih 8 sezona i s ×2.

### 2.4 Trail (v2: mali snimak runa)

- Isti mali kadar u pejzažu domaće sezone; kamera mirna na desnom rubu staze (360 px igre od x 720): Pip trči u desnoj traci, ukras stoji uz rub cijeli (stopa na 88 % visine ekrana) (pravi SVG iz `game/assets/run/trail/`, paket 3), coin ispred Pipa.
- Domaća sezona: Flower Arches → Country Bloom · Paper Lanterns → Lantern Meadow · Little Windmills → Coral Tide Garden · Mushroom Rings → Amber Canopy · Bunting Flags → Frost Orchard · Crystal Posts → Starfall Glade.
- NEW na svih 6 (paket 3 je nov za igrača sa katalogom 2).

### 2.5 Album — rezervisano

- Zaglavlje + 3 kartice s isprekidanim obrubom, prugastim izlogom, ikonom i „LATER"; ime „Album frames", opis „Comes after the Journal". Žuta napomena (samo u mockupu).

### 2.6 Dodir kartice

- **Tap na karticu** (bilo gdje osim dugmeta) → pop-up te stavke (§5). Kartica se spusti 2 px dok je prst na njoj.
- **Tap na dugme** → kupovina direktno (§3); pop-up se ne otvara.
- Okida na **puštanje**; pomak > 10 px = skrol, nije tap. Dugi pritisak: ništa.

## 3. Dugme i stanja kupovine (kartica i pop-up isto)

Tok kao danas (`ShopBuyButton`), boje i ponašanje po kitu v1. Kartica 48, pop-up 52.

| Stanje | Izgled | Tap |
|---|---|---|
| `buy` | zlatno, coin + „2,500" | → `confirm`; dugme blago poskoči (0,22 s) |
| `confirm` | **mint**, kvačica + „2,500" (pop-up: „Buy · 2,500") | → kupovina. Bez tapa 3 s → **tiho** nazad na `buy` (nema trake ni odbrojavanja) |
| `buying` | mint blijedo, „✓ Yours" + prsten oko dugmeta (0,42 s), ukupno 0,6 s | — |
| `short` | blijedo `#F1EAE0`, siv coin | drhtaj 0,32 s + puls coin čipa 0,5 s + oblačić „Need 1,180 more coins" 1,6 s. Nema ponude IAP-a |
| `owned` | **breskva**, „Wear" | → obuci; toast „Pip wears Pip Sky" (1,6 s) |
| `wearing` | breskva blijeda, „✓ Wearing", bez sjene | ništa; u pop-upu desno dugme „Take off" (52) |

- Kupovina: coin čip u zaglavlju skoči (0,42 s, zlatni broj), „−2,500" ispod čipa se podigne i nestane (0,7 s). Izlog kartice poskoči (0,46 s).
- U pop-upu poslije kupovine: Pip uradi `apply`, pa potpis skina (+0,6 s) i prasak 12 čestica skina. Dugme postaje „Wear" — namjerno jedan tap više, igrač bira kad obući.
- „Take off" vraća default slota (Classic Pip / Season colors / No decor). Toast tog slota.
- Pillar 2: nigdje odbrojavanja, popusta, „samo danas". Svaki pop-up ima red „Looks only — no effect on play".

## 4. Bine za Pip skinove (ui-art)

Izvor: `design/ui-redesign/art/skin_stages/` (grana `claude/ui-art-0421fe`, 9b9cc17) → `gen/stage_art.js` (`build_data.py`). Bina 960 × 1080; slojevi `sky · back · ground · side · [Pip] · front · fx`, svaki 1080 × 1080 (60 preklopa lijevo/desno). Pip stopala (480, 880), rig ×1,8 (Pip ~410 jedinica visok).

| Skin | Bina | Živi dijelovi u pop-upu |
|---|---|---|
| Classic Pip | livada, jazbina s mint vratima, poštansko sanduče, zrake | zrake sijaju, oblaci plove, latice padaju |
| Pip Blossom | bijeli luk pun cvijeta, grane trešnje, roza drveće | latice padaju (18) |
| Pip Sky | na oblaku, duga, baloni, zmaj | oblaci plove, duga svjetluca, ptice klize, iskre |
| Sir Pip | dvorac s dvije kule, zastavice, barjaci, kameni put | zastavice na kulama vijore, iskre |
| Frost Pip | snježne jele, snjegović, sanke, ledenice | pahulje padaju (14) |
| Lantern Pip | sumrak, dva niza lampiona, stubovi, visoka trava | krijesnice lebde i trepere (12) |
| Acorn Pip | veliki hrast s vratima, krošnja, gljive, žirevi | listovi padaju, zrake svjetla |
| Honey Pip | zid saća, med kaplje, košnica, suncokreti | pčele zuje (5), zrake |
| Gardener Pip | ograda sa zastavicama, alat, šupa, gredice | leptiri (3), kapi vode, sunce, oblaci |

**Kako bina stane u kutiju:** uvijek je pokrije, `k = max(W / 1060, H / 1080)`, Pip u sredini, dno poravnato.
- Pop-up 20:9 (bina ~376 × 515): k 0,48 → bokovi se odrežu ~9 % (vidi se x 86–874). Pip **~197 visok**.
- Pop-up 16:9 (bina ~376 × 330): k 0,36 → odreže se vrh neba (~58). Pip ~146 visok.
- Kartica (161,5 × 145, zum 1,15): k 0,175, Pip ~72 visok.

## 5. Pop-up (sheet) stavke

Jedan komponent za sve slotove; mijenja se samo bina.

### 5.1 Okvir

- Sheet odozdo, vrh 28 od vrha ekrana (20:9 i 16:9), radius 28 gore, papir, obrub 2,5, sjena `--sh-sheet`. Zastor plum 48 %.
- Ulaz: sheet klizi gore 0,32 s ease-out, zastor 0,2 s. Izlaz: 0,2 s ease-in. Reduce motion: fade 0,12 s.
- Zatvaranje: X (48) gore desno, tap na zastor, sistemsko „nazad". (U Godotu i povlačenje drške > 120 px.)
- Gornja traka 60: lijevo coin čip (38 visok, isti broj kao u zaglavlju), u sredini drška 44 × 5, desno X.

### 5.2 Sadržaj (odozgo)

1. **Bina** — ostatak visine (20:9 ≈ 381 × 520, 16:9 ≈ 381 × 334), radius 24, obrub 2,5. Gore lijevo oznake (NEW / Special).
2. **Kontrole** (48): skin → prekidač `Stage | In a run` (segmenti 44 + dodir 48); Meadow/Trail → 8 tačaka sezona (42 × 48 svaka, krug 20 u boji tla te sezone; aktivna 28 sa zlatnim prstenom).
3. **Ime** 26/900 + strelice ‹ › (48) desno od imena: prethodna/sljedeća stavka iste sekcije (bina klizne 36 px, 0,26 s). Ispod imena tačke stranica (aktivna 18 × 7 ink).
4. **Opis** 15/650, do 2 reda (Trail dodaje „Shows beside the run lane.").
5. **Shows in** + čipovi površina iz `surfaces` (Home · Arena · Runs · Camp).
6. „Looks only — no effect on play" (13, ikona listića).
7. **Dugme** 52 puna širina (§3); kad je nošeno: „✓ Wearing" + „Take off".

### 5.3 Pip skin — bina

- Ulaz: `apply` (0,56 s) na +0,12 s → poza `pose_<skin>` 1,0 s → `stage_idle` (petlja 3,2 s).
- **Tap na Pipa** — krug: potpis `sig_<skin>` (1,3–1,5 s, + 5 čestica) → `binky` (1,1 s) → `greet` mahanje (1,4 s) → `tap_giggle` (0,7 s). Novi tap u prvoj polovini animacije se ignoriše (da se ne trza).
- **Tap na tlo** (ispod y 700 bine): Pip se okrene i skakuće (`hop` 0,42 s, pogled `side`, okrenut u smjeru) do tačke, 380 jedinica/s (~0,4 širine bine u sekundi). Stigne → `three_q` + `stage_hop`. Granice x 220–740. Tap na nebo = tap na Pipa.
- Oblačić „Tap Pip!" iznad glave 1,5 s poslije otvaranja, lagano poskakuje, nestaje na prvi tap.
- `In a run`: Pip u ovom skinu u mini runu (§5.4, s nijansom koju igrač nosi), tap lijevo/desno mijenja traku.

### 5.4 Meadow tint — bina „run kroz sezone"

- Pravi `LaneBackground` iz Season Kita (`seasons_kit.json` → `kits.*.run`, oblici, prepreke sezone), nijansa = množenje boja staze (kao `modulate`). Pip, coini i prepreke se ne boje (kao u igri).
- Staza teče 520 px/s (baza 400 × 1,3, kao run poslije ubrzanja). Pip galopira (`run_gallop`, `top`), sam mijenja trake, uzima coine, zaobilazi prepreke.
- **Sezone se smjenjuju** svakih 3,2 s (video 2,0 s), počevši od domaće sezone stavke, redom: Country Bloom → Frost Orchard → Lantern Meadow → Amber Canopy → Moonlit Warren → Coral Tide Garden → Starfall Glade → Ember Fen. Granica dolazi odozgo sa stazom (Pip je pretrči); pilula s imenom sezone na granici, čip trenutne sezone gore u sredini kadra.
- **Tačke sezona**: tap = skok na sezonu, auto-smjena pauzira 6 s.
- **Tap lijevo/desno** od Pipa = promijeni traku (igrač „vozi" 2,2 s, pa auto). Promjena trake 0,12 s (kao `player.gd`).
- **„Hold to compare"** (48, dole desno): dok se drži, nijansa je isključena; čip lijevo pokaže „Season colors" umjesto imena nijanse.
- **Jačina nijanse (prijedlog):** odstupanje od 1 × 2, npr. Sunset [1.08, .94, .86] → [1.16, .88, .72]. ×2,5 je bilo previše (Moonbeam pretvori stazu u plavu rijeku). Na svijetlim sezonama (Frost, Coral) ×2 je jako, na tamnoj Country Bloom blago. Za poređenje: `6-12` (×2) i `6-13` (danas), oba na Frost Orchardu; `4-tint_*` pokazuju svaku nijansu u njenoj domaćoj sezoni s narednom sezonom na vrhu kadra. URL `tintk=` mijenja faktor uživo.

### 5.4a Snimak runa (v2) — okvir, kamera, pejzaž

Vrijedi za Meadow, Trail i „In a run" skina (`clip.js` + `runlane.js`).

- **Pejzaž sezone** (ui-art `season_cards/<sezona>/layers`: sky · far · mid · near · rim · fx, 1240 × 720 s 80 px preklopa) puni binu po visini. Bina je uska, pejzaž širok: lijevo se vidi **lijevi rub** umjetnine, desno **desni rub** (tu je detalj: cvijeće u uglovima, drveće, lampioni, ledenice, krošnja); mirna sredina je ispod kadra, šav se ne vidi.
- Red: sky · far · mid · near · **kadar** · rim · fx. Rim i fx prelaze preko okvira kadra (dubina), nikad preko ekrana sa stazom.
- **Kadar** (ekran kamere): krem okvir 5 + tinta 2,5, radijus 22, sjena 9 px; četiri bijela ugla tražila (18, linija 3, 10 od ruba); blaga vinjeta.
  - 20:9 (bina ≈ 377 × 529): od ruba 44 lijevo/desno, 40 gore, 78 dole → ekran ≈ 279 × 401.
  - 16:9 (bina ≈ 377 × 349): 44 / 26 gore / 66 dole → ekran ≈ 279 × 247.
  - Dole ispod kadra (na pejzažu) stoje čip nijanse i „Hold to compare"; gore u kadru čip trenutne sezone (sredina).
- **Kamera** prati Pipa: pogled 500 px igre (Meadow, skin; k = 0,558) → Pip ≈ 84 dp (v1: ≈ 47, ×1,8). Centar = 540 + (x Pipa − 540) × 0,6, glatko 0,45 s (smoothstep); kad Pip pređe traku brže od kamere, kamera ga „gura" (Pip uvijek ≥ 105 px igre od ruba). Trail: mirna kamera, 620 px od x 460 (srednja + desna traka + ukras).
- **Parallax:** kad kamera krene, pejzaž se pomjeri suprotno (rim/fx 1 · near 0,8 · mid 0,55 · far 0,3 · nebo 0,12; najviše ±11 dp). U kadru: daljina 0,35× brzine, blizina i staza 1× (kao igra).
- **Swish** pri promjeni trake: ui-art `meadow_tint/motifs/lane_swish.svg` (300 × 160 px igre) iza Pipa, za pomak ulijevo okrenut; pojava 0,06 s, nestaje 0,36 s.
- **Smjena sezone:** pejzaž prati Pipovu zonu; novi se pretopi 0,5 s. Nova sezona se prvo vidi u gornjoj trećini kadra (pilula na granici), pa je Pip pretrči.
- Živi dijelovi pejzaža (samo pop-up): latice/lišće/pahulje padaju, mjehurići i žar se penju, zvijezde trepere, oblaci plove, zrake svjetla dišu.

### 5.5 Trail — bina

- Isti snimak runa (§5.4a), bez nijanse, mirna kamera na desnom dijelu staze da ukras bude blizu. Pip trči u srednjoj i desnoj traci.
- Ukras uz **desni rub** (x 995/1080, ≤ 150 × 220, kao u igri). U pregledu svakih 820 px (~1,6 s; na niskom 16:9 ekranu 0,95 visine kadra, da je uvijek bar jedan u kadru); u igri 2800–4400 px — u pregledu češće, da se vidi.
- Pokret ukrasa iz `trail_decor.json` (njihanje, okret, vijorenje, odsjaj). **Tap na ukras**: pokret jednom (≤ 1,5 s). Oblačić „Tap the decor!".
- Sezone se smjenjuju kao u §5.4 — isti ukras u svih 8 sezona.

## 6. Animacije i trajanja

| Šta | Trajanje | Krivulja | Reduce motion |
|---|---|---|---|
| Pritisak kartice / dugmeta | dok je prst dolje, 2–3 px | — | bez pomaka |
| Buy → confirm poskok | 0,22 s | sin | — |
| Confirm → nazad | 3 s tiho | — | isto |
| Kupovina: prsten / ukupno | 0,42 / 0,6 s | ease-out | prsten bez skale |
| Coin čip skok / „−N" | 0,42 / 0,7 s | ease-out | bez pomaka, samo fade |
| Short: drhtaj / puls čipa / oblačić | 0,32 / 0,5 / 1,6 s | — | bez drhtaja, oblačić ostaje |
| Toast | 1,6 s (ulaz 0,2, izlaz 0,24) | ease-out | bez pomaka |
| Izlog poskoči (kupljeno) | 0,46 s | sin | isključeno |
| Skok na sekciju / bljesak | 0,32 s / 1,2 s | ease-out | skok odmah; bljesak ostaje (boja) |
| Filter meni | 0,16 s | ease-out | odmah |
| Sheet ulaz / izlaz | 0,32 / 0,2 s | ease-out / ease-in | fade 0,12 s |
| Stavka ‹ › | 0,26 s, 36 px | ease-out | odmah |
| Pip ulaz | 0,56 + 1,0 s | iz klipa | poza, bez skoka |
| Pip idle | 3,2 s petlja | iz klipa | mirna poza `pose_<skin>` |
| Tap na Pipa | 0,7–1,5 s | iz klipa | ostaje (odgovor na radnju), bez čestica |
| Hod do tapa | 380 jed./s, hop 0,42 s | linear | isključen |
| Živi dijelovi bine | petlje 1,6–52 s | sin | stoje (bina kako je nacrtana) |
| Run staza | 520 px/s | linear | stoji; Pip u pozi galopa |
| Smjena sezone | 3,2 s | — | bez auto-smjene; tačke rade |
| Promjena trake | 0,12 s | quad-out | odmah |
| Kamera prati Pipa | 0,45 s | smoothstep | odmah, bez parallaxa |
| Swish trake | 0,06 + 0,36 s | linear | nema |
| Pejzaž nove sezone | pretapanje 0,5 s | linear | odmah |
| Ukras uz stazu | iz `trail_decor.json` | — | miran; tap pusti pokret jednom |
| Oznaka „Tap Pip!" | poslije 1,5 s, poskok 3 px | sin | bez poskoka |

## 7. Reduce motion

- Ništa se ne kreće samo od sebe: bina mirna, staza stoji, nema čestica, nema auto-smjene sezona. Snimak runa: Pip stoji usred svoje sezone, pejzaž miran, bez swisha i parallaxa; tap na traku pomjeri Pipa i kameru odmah.
- Odgovor na dodir ostaje: tap na Pipa i dalje pusti animaciju (to je radnja igrača), tačke sezona i Compare rade, kupovina mijenja stanje dugmeta.
- Ulazi su fade 0,12 s umjesto klizanja. PNG: `1-08`, `6-16`, `6-17`.

## 8. Skalabilnost

- Sekcije, pilule, kartice i Spotlight dolaze iz `cosmetics.json` (`slots`, `items`, `order`, `new_since`, `catalog_version`). Novi slot = nova sekcija i pilula, bez koda za listu.
- Mreža 2 kolone raste u redove; sve kartice iste visine (izlog 150 + 2 reda opisa).
- Pilule se skrolaju vodoravno kad ih je više; filter ostaje.
- NEW: oznaka na kartici, tačka na pilulici i tabu, Spotlight — iz `new_since` (kao paket 2).
- Redoslijed se ne mijenja kad igrač kupi (nema preslagivanja). `Not yours yet` sakrije kupljeno.
- Kad sekcija pređe ~16 stavki: prvih 8 + kartica „Show all" (tek tada, ne sad).
- Pop-up radi za svaku `preview` vrstu slota: `companion` (bina skina), `meadow` (run + nijansa), `trail` (run + ukras), `album` (kasnije). Novi skin = nova bina u ui-art + red u `look_stages.json`.

## 9. Pristupačnost i dodir

- Dodir ≥ 48: dugmad 48/52, pilule i tabovi 44 + nevidljivo 48, filter 48, X 48, strelice 48, tačke sezona 42 × 48, segmenti 44 + 48, Compare 48, opcije menija 48.
- Dugmad u skrol listi okidaju na puštanje; pomak > 10 px = skrol (`touch_scroll_smoke`).
- Tekst ≥ 13. Stanja se ne razlikuju samo bojom: buy ima coin, confirm kvačicu, wearing kvačicu + riječ, short oblačić s brojem.

## 10. Performanse (procjena za slabije telefone)

| Dio | Cijena | Kako |
|---|---|---|
| Lista (kartice) | ~0 ms po frejmu | izlog = jedna tekstura pečena jednom (bina + Pip poza / staza), lijeno blizu vidljivog dijela |
| Traka sekcija | ~0,05 ms | scroll-spy samo na događaj skrola |
| Pop-up Pip | +1,2–2,0 ms CPU | jedan `UiPip` (~30 spriteova) + 6 tekstura bine + ≤ 20 živih dijelova (transform, bez novih tekstura) |
| Pop-up run | +1,5–2,5 ms | `LaneBackground` slojevi se crtaju jednom, skrol pomjera; jedan `UiPip` top; ≤ 4 coina, ≤ 2 prepreke, 1 ukras |
| Pejzaž oko kadra (v2) | +0,4–0,9 ms | 6 tekstura po sezoni (pečeno jednom, 2 krila = isti tekstur, dva `TextureRect` s pomakom); parallax = samo pozicija; žive čestice **dijele budžet 24 s ambijentom staze** (danas do 27 — vidi rizike u `docs/04-experience/ui-redesign/shop-looks.md` § Pokret, zvuk i FPS); pri smjeni 2 pejzaža 0,5 s. Kadar = `Panel` + `clip_contents` |
| Izlog Meadow/Trail (v2) | ~0 ms po frejmu | pejzaž + kadar pečeni u jednu teksturu kao i bina skina |
| Smjena sezone | jednokratno 5–15 ms | `apply_theme()` gradi kit; alternativa 8 pečenih traka (+6 MB) |
| Memorija | +3–5 MB | bina samo za otvoreni pop-up (6 slojeva 1080², ili jedan atlas); izlozi ~0,9 MB po vidljivoj kartici |

Cilj: pop-up ≤ 16,6 ms p95 na emulatoru Pixel 4 API 33; mjeriti kao `cosmetics_2_bench`. Najteža bina: Pip Blossom (latice 18 + luk ~2 000 čvorova → peći slojeve u teksture, ne crtati SVG uživo).

**Prototip (v3, 2026-12-27) — kako je optimizovan, bez promjene izgleda** (mjerenje: dokument, § Pokret, zvuk i FPS):
- Lista: Pip na kartici je nacrtan jednom i ne kuca svaki kadar (§ 9: jedan animiran Pip po ekranu — onaj u pop-upu).
- Snimak runa (`runlane.js`): canvas je neproziran (bez `clearRect`); pločice imaju cijeli broj piksela po periodi i crtaju se 1:1 na cijelom pikselu; keš pločica najviše 6 (sezona × nijansa); kadar se crta samo kad se promijeni (u RM staza stoji, pa se ne crta); Pip i oznake sezona se pomjeraju preko `translate`/`transform`.
- Pejzaž oko kadra (`clip.js`): animirani slojevi (sky, fx) imaju svoj kompozitni sloj; animira se samo dio koji se vidi (u svom krilu, ne iza kadra). Npr. Moonbeam 32 → 5 dijelova, Country Bloom 52 → 14.
- Bina (`looks.js`): Pip hoda preko `translate`; slojevi bine sa živim dijelovima imaju svoj sloj; dijelovi van kutije se ne animiraju.

## 11. Plan za Godot (poslije odobrenja)

| Fajl | Šta |
|---|---|
| `game/scripts/ui/shop_screen.gd` | `_queue_looks`: traka sekcija, Spotlight, `GridContainer` 2 kolone po slotu; `_on_card_open(item_id)` otvara sheet |
| `game/scripts/ui/shop_look_card.gd` (novo) | zamjena za `ShopCosmeticCard` + `ShopPremiumLookCard`: izlog, ime, opis, dugme, oznake; signal `open_requested`; tap na puštanje |
| `game/scripts/ui/shop_look_window.gd` (novo) | peče bina + Pip poza / staza u teksturu (SubViewport jednom), lijeno |
| `game/scripts/ui/look_sheet.gd` (novo) | pop-up: okvir, ‹ ›, info, dugme (`ShopBuyButton` + stanja Wear/Wearing), „Take off" |
| `game/scripts/ui/look_stage_pip.gd` (novo) | bina skina (6 slojeva) + `UiPip` + tap logika (krug animacija, hod do tačke) + živi dijelovi |
| `game/scripts/ui/look_stage_run.gd` (novo) | snimak runa: pejzaž sezone (2 krila, parallax, pretapanje), kadar (okvir, uglovi, `clip_contents`), u njemu `LaneBackground`, `RunTrailDecor`, `UiPip` top, kamera prati Pipa, swish, smjena sezona, Compare, tap = traka |
| `game/assets/ui/shop/seasons/<sezona>/*.svg` (novo) | slojevi pejzaža iz `design/ui-redesign/art/season_cards/` + `lane_swish.svg` iz `meadow_tint/motifs/` |
| `game/scripts/ui/looks_rail.gd`, `looks_filter_menu.gd` (novo) | sticky traka, scroll-spy, filter |
| `game/scripts/visual/ui_shop_v2.gd` | tokeni v3 (mjere iz ovog speca × 2,667) |
| `game/data/cosmetics/look_stages.json` (novo) | po skinu: slojevi bine, živi dijelovi (id → pokret), čestice praska; po nijansi: nebo raspoloženja |
| `game/assets/ui/shop/stages/<skin>/*.svg` (novo) | slojevi bina iz `design/ui-redesign/art/skin_stages/` |
| `game/data/cosmetics/cosmetics.json` | (ako se odobri) jače nijanse `look.tint` ×2 |
| Testovi | `shop_looks_v3_smoke` (tap otvara, kupovina s kartice i iz pop-upa, Wear, Take off, short, filter), `touch_scroll_smoke` za mrežu, `screen-matrix` 6 omjera |

Analitika: ništa novo obavezno. Opcija: rijedak događaj `look_view` (otvoren pop-up) — odluka vlasnika.

## 12. Fajlovi i kako renderovati

| Fajl | Šta |
|---|---|
| `index.html` | prototip; stanja preko URL-a (dolje) |
| `looks.js`, `looks.css` | lista, kartice, sheet, kupovina, vremenska linija za PNG/video |
| `stages.js` | bina skina iz ui-art slojeva + živi dijelovi + prasak |
| `runlane.js` | mini run (`LaneBackground` iz Season Kita, nijansa, ukras, Pip top, kamera, swish) |
| `clip.js` | snimak runa: pejzaž sezone oko kadra (krila, parallax, pretapanje), okvir kadra |
| `build_data.py` | `gen/looks_data.js` (katalog paketa 3, sezone, prepreke, ukrasi) + `gen/stage_art.js` (bine) + `gen/season_land.js` (pejzaži sezona + swish iz ui-art) |
| `render_all.py` | svih 65 PNG (`png/`) i 2 videa (`--video` → `video/`); dijeljeni Edge iz kita |
| `dev_run.html` | test stranica za `runlane.js` (sezone, smjena, bine) |

URL parametri `index.html`: `?state=live|list|sheet|cards|vid-pip|vid-tint`, `item=pip_frost`, `mode=stage|run`, `scroll=meadow_bg|end|<item>`, `filter=notyours|yours`, `menu=1`, `act=confirm|short|bought|wear|tap1|tap2|tap3|walk|compare|decor|season`, `season=<id>`, `tintv=today`, `tintk=2`, `rm=1` (Reduce motion), `ratio=16x9`, `t=<s>` (zamrznut kadar).

PNG (65): `1-*` lista (8 stanja × 2 omjera + 4 kupovine s kartice), `2-*` ploče stanja kartica (3 slota × 2), `3-*` pop-up svih 8 skinova, `4-*` svih 5 nijansi, `5-*` svih 6 ukrasa, `*_16x9` pop-upi na 1080 × 1920, `6-*` interakcije (tap 1–3, hod, run, confirm, short, kupljeno, Wear, Wearing, Compare, ×2 vs danas, tačka sezone, tap na ukras, Reduce motion).

Video: `vid-pip` (Pip u pop-upu: otvaranje, potpis, binky, hod lijevo/desno, mahanje, › Lantern, kupovina, Wear, zatvaranje) i `vid-tint` (v2: snimak runa Moonbeam od Moonlit Warrena kroz 8 sezona, pejzaž se mijenja sa sezonom, Compare, upravljanje trakama sa swishom).

## 13. Pitanja za vlasnika

Vidi `docs/04-experience/ui-redesign/shop-looks.md` § Pitanja.
