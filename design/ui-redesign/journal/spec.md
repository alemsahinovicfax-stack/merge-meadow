---
type: dizajn
status: draft
milestone: M8
tags: [ui-redesign, journal, mockup, spec]
povezano: [collection_journal, journal-sezona, pregled-koda-oblak, dizajn-build-25, sezona-9, journal]
ai_sažetak: "Spec novog Journala (mockup 2026-12-26): tri taba Album (knjiga sa stranicom po sezoni) / Seasons (sadržaj) / Blooms (indeks), kartice 3 u redu, detalj cvijeta preko stranice Journala, claim kao u igri (ScatterBurst), listanje oko hrpta, pokret i zvuk po tokenima igre (faza 2), čestice po sezoni, Reduce motion, okvir kroz --jf-* tačke, plan za Godot po fajlovima i FPS procjena."
---

# Journal — spec mockupa

Mockup za odobrenje prije kodiranja. Sve je u ovom folderu:

| Šta | Gdje |
|-----|------|
| Klikabilni prototip | `index.html` (otvori u Edgeu / Chromeu; lijevo je panel sa svim stanjima) |
| PNG svakog stanja | `png/20x9/*.png` (1080×2400) i `png/16x9/*.png` (1080×1920), pregled svih: `png/_pregled_20x9.png`, `png/_pregled_16x9.png`; opis svake slike i videa za vlasnika: `png/opis.json` |
| Video | `video/detalj-cvijeta.mp4`, `video/uzimanje-nagrade.mp4`, `video/prijelaz-sezona.mp4` (+ `.gif` i `_poster.png`) |
| Podaci za prototip | `data.js` (pravi podaci igre iz kita + 9. sezona + festival + tri igrača) |
| Izgled / ponašanje | `journal.css`, `journal.js` |
| Render | `render_journal.py` (`png`, `video`, `sheet`) na kitu (`../kit/render.py`, jedan headless Edge) |
| Kratko za vlasnika | `docs/04-experience/ui-redesign/journal.md` |

Mjere su u CSS px telefona širine 405. **U igri: × 2,667** (1080 px). 1 CSS px ≈ 1 dp.

---

## 1. Ulazi

- Kod: `collection_journal.gd` (lista po 3 sezone, kostur, zalijepljeno zaglavlje kao kopija), `collection_journal_row.gd` (red 1032×200), `journal_claim_fx.gd`, `flower_detail_sheet.gd` (b24 H5/H7), `album_ornaments.gd`, `ui_journal.gd`, `season_ambient.gd`, `scatter_burst.gd`, `sheet_slide.gd`.
- Pravila igre: ★3 nagrada 30 / 60 / 120 coina po rijetkosti (`JOURNAL_T3_COINS_BY_RARITY`). Livada 13 mjesta, vijenac 300 coina se uzima na Homeu. „Kept" = T2 ili T3. Uslovi besplatnih sezona (★3 iz prethodne + coini).
- Okviri (`cosmetics.json`, slot `journal_frame`): Golden Album, Pressed Petals, Night Sky; boje iz `frames.json` arta.
- Pregled b24 (`origin/cloud/b24-review`): #2 tap kroz zalijepljeno zaglavlje, #6 „This week" uvijek skrati ime, #7 zaglavlje ne prati papir okvira, #11b T2 tekstura se učita sinhrono, #13 detalj klizi preko trake tabova.
- 9. sezona Rainpetal Hollow (`origin/cloud/season-9`): 5. besplatna, 8500 C + 55 ★3. Arta nema → u mockupu je zaključana (siluete, generisana scena).
- Festival E5 (`origin/cloud/design-b25` § 4.1): 6 cvjetova, nagrade izgleda na 2 / 4 / 6, datumi kao tekst, bez odbrojavanja. Art festivala u mockupu je **privremen** (generisan).
- Scene sezona: karte iz `claude/ui-art-0421fe` (`design/ui-redesign/art/season_cards/<id>/card.svg`, kopirane u `art/seasons/`).
- Kit v1 (`claude/ui-kit-f5144a`, 73715d1): tokeni, telefon, hub, cvijeće, Pip, render (Edge sa zakupom).
- Art Journala (`claude/ui-capture-b98683`, 49bb679): papir, uglovi, traka-oznaka, medaljoni i ukrasi zaglavlja za 8 sezona, tačkice tiera, okviri detalja, razdjelnici, `frames.json` (§ 8).

---

## 2. Struktura

```
Hub zaglavlje (coini · sjeme · kristali · Settings)        ← kit, ne mijenja se
┌ Journal ─────────────────────────────────────────────┐
│ Naslov „Bloom Album" (pločica + traka-oznaka) · 13 / 60 blooms kept │
│ [ Album 3 ] [ Seasons ] [ Blooms ]   ← segment, 50 px            │
│ ── Album ── jezičci sezona (rail) ── knjiga (jedna stranica) ── │
│ ── Seasons ── sadržaj: Events / Seasons / Theme packs           │
│ ── Blooms ── filteri + indeks svih cvjetova                    │
└───────────────────────────────────────────────────────┘
Donji meni huba                                              ← kit
```

Detalj cvijeta i „Not found yet" pokrivaju **samo stranicu Journala**. Hub zaglavlje i donji meni ostaju vidljivi i rade (popravka #13). Coini iz nagrade lete u pravi brojač.

### 2.1 Zaglavlje Journala (52 px)
- Pločica: traka-oznaka (zlatna, 16×34) + „Bloom Album" (25 px, 900).
- Desno: ikona kristala + „13 / 60" i „blooms kept". Broji kept u svim sezonama koje igrač vidi (festival samo dok traje i poslije).
- Okvir mijenja pločicu (boja, tinta, rub) i traku-oznaku (§ 8).

### 2.2 Segment (50 px, 3 kolone)
- Album · Seasons · Blooms, ikona + tekst. Aktivan = papir s ivicom i sjenom (palac koji klizi ispod labela, kao tab ekrana Shopa).
- Na „Album" zlatna značka = broj ★3 nagrada koje čekaju (ista brojka je na donjem meniju).
- Tap: `ui_tab` na pritisak, skala 0,97 dok je prst dolje. Palac klizi na novi tab (200 ms, cubic out); stari panel nestaje, novi uđe s 48 px igre (18 px) iz smjera taba, oboje 200 ms cubic out (`shop_tab_bar.gd:72`, `shop_screen.gd:339`). Reduce motion: isto trajanje, bez pomaka (igra tu ne skraćuje).

---

## 3. Album (knjiga)

### 3.1 Jezičci sezona (rail, 50 px)
- Jedan jezičak po sezoni, u stalnom redoslijedu knjige:
  **festival (prvi dok traje) → besplatne po redu (Country, Frost, Lantern, Amber, Rainpetal) → teme (Moonlit, Coral, Starfall, Ember) → festival (zadnji poslije).**
- Jezičak = boja sezone (`--dt-bg`), medaljon sezone iz arta (`headers/<sezona>/emblem.svg`). Zaključana: medaljon siv + mali katanac. Sezona bez arta (9., festival): krug s ★3 cvijetom.
- Aktivan: viši (48 px), pokazuje ime. Ostali 40 px, samo emblem. Meta dodira 50 px visine (cijeli rail).
- Tačke: zlatna s brojem = nagrade u toj sezoni; roza = nešto novo (NEW).
- Tap = skok na stranicu (jedan okret, bez listanja kroz sve). Rail se centrira na aktivni (280 ms, cubic out, kao stranica huba; Reduce motion × 0,55). Tap je tih: zvuk daje okret (`journal_page` za susjednu stranicu, `journal_season` za skok preko 2+).
- Skalira: 10, 12, 20 sezona → rail skrola vodoravno. Ništa se ne redizajnira.

### 3.2 Koja stranica se otvori
1. aktivna sezona ako ima NEW;
2. inače prva stranica s NEW;
3. inače prva s nagradom;
4. inače aktivna sezona.
Igrač koji se vrati u Journal tokom iste sesije dobije stranicu na kojoj je bio.

### 3.3 Stranica sezone
Odozgo prema dolje (skrola se cijela stranica):

| Dio | Mjere | Sadržaj |
|-----|-------|---------|
| Scena | 104 px (16:9: 80) | karta sezone (sloj neba, brda, rub), veo s lijeve strane radi čitljivosti, čestice sezone (≤ 12), „Chapter N" / „Theme · Chapter N" / „Festival", tagline, ★3 cvijet sezone desno (stoji) |
| Traka | 64 px | ime sezone (21 px), mjerač „4 / 6 kept", broj kristala; desno akcija: **Collect N** (zlatno) · **✓ Complete** · **✓ Ready** |
| Kartica uslova | samo zaključana | „To unlock X": ★3 iz prethodne sezone (mjerač) i coini (zlatni mjerač); „Ready to unlock!" kad je sve tu; dugme „See it on Home" / „Unlock on Home" |
| Kartica teme | samo tema koju igrač nema | „Theme pack" + jedna rečenica + „See in the Shop" (bez cijene i bez pritiska) |
| Kartica festivala | samo festival | traka nagrada 2 / 4 / 6 (Festival Album · Petal Meadow · Flower Crown), „Looks only. A look you miss can be bought for coins after the festival." |
| Mreža cvjetova | 3 u redu | § 3.4 |
| Livada | ukras zaglavlja sezone (naslov „Meadow · 8 / 13 grown" u sredini) + 86 px polje | 13 mjesta na tlu sezone; izraslo = mali T3 cvijet, prazno = blijeda silueta; „8 / 13" ili „Complete"; vijenac: tekst ili „Wreath ready on Home" |
| Pečat | | „Complete" kad su svi ★3 (samo sezone, ne festival) |

**Traka se lijepi** ispod rail-a kad scena izađe (CSS sticky; u Godotu poseban čvor iznad ScrollContainera, § 9). Traka je **pravi element**: hvata dodir, ništa ispod nje ne dobije tap (popravka #2). Boja trake = papir okvira (popravka #7). Tap na traku (van dugmeta) skrola na vrh stranice.

### 3.4 Kartica cvijeta (≈ 120×178 px)
- Ploča (98 px) u boji rijetkosti (r1 plava, r2 ljubičasta, r3 zlatna), zemlja, cvijet najvišeg tiera koji igrač ima. Cvijet **stoji** (kao red Journala u igri; budžet ≤ 2 petlje po ekranu, `vizuelni-jezik.md` § 9 — njihanje je uklonjeno u fazi 1 usklađivanja, vidi `journal.md` § Pokret, zvuk i FPS).
- Znak rijetkosti gore lijevo: ★1 krug, ★2 romb, ★3 šesterougao s fasetom (K10).
- „NEW" gore desno (roza). „Week" dolje lijevo na ploči (mint) — **ne u liniji imena**, ime se nikad ne skraćuje zbog njega (popravka #6).
- Ime: 14 px, do 2 reda, centrirano.
- Dno: tačkice T1 · T2 · T3 (art `tier_dots_N`: zelene za T1–T2, zlatna za T3) **ili** zlatna pilula „+60" s coinom kad ★3 nagrada čeka (31 px visoka, meta dodira 50 px).
- Kristal čeka (kao `JournalClaimFx` igre): zlatni sjaj diše 1,2 s (alpha 0,35–0,75), tamnozlatna ivica (0,8–1), 4 iskre na uglovima rastu i nestaju 1,6 s (svaka pomaknuta 0,27 perioda), crtež cvijeta zatitra svakih 2,4 s (5°, 0,5 s). Sve kartice idu na istom satu, a svaka ima svoj pomak faze iz id-a cvijeta (`hash % 997 / 997 · 1,9 s`, kao red igre), pa dvije nagrade ne trepću zajedno. Jedna petlja za cijelu stranicu. Reduce motion: mirna ivica, bez sjaja, iskri i titranja. T3 bez nagrade: 1 mirna iskra.
- Neotkriven: siva ploča, silueta (crno, 28 %), „???", prazne tačkice.
- Tap na karticu → detalj (§ 6). Tap na „???" → „Not found yet" (§ 6.6). Tap na „+60" → nagrada (§ 7), ne otvara detalj.

### 3.5 Listanje
- Prevuci lijevo = sljedeća stranica, desno = prethodna (prag 50 px, vodoravno ≥ 1,4× uspravno). Tap na jezičak = skok.
- Naprijed: stara stranica se okreće oko hrpta (lijeva ivica): `scale.x 1 → 0`, pivot lijevo, **520 ms**, cubic in-out. Zvuk na početku okreta: `journal_page`; skok preko 2+ stranice i dolazak iz Seasons / Blooms: `journal_season`. Na njenoj desnoj ivici je tamna traka (sjena savijanja, max u sredini okreta). Nova stranica je ispod: sjena 0,9 → 0 i pomak 10 → 0 px.
- Nazad: obrnuto — nova stranica se „otvori" iz hrpta (`scale.x 0 → 1`), stara ispod potamni.
- Kraj knjige: list ide za prstom × 0,35 (gumica `SwipePager`-a), na puštanje se vrati 280 ms cubic out. Tiho, bez odskoka.
- Dok traje okret, novi tap na jezičak čeka kraj okreta.
- U knjizi prevlačenje lista stranice; **swipe huba (promjena taba) tu ne radi** (pitanje 4 za vlasnika).
- Reduce motion: isti okret, trajanje × 0,55 (`UiMotion.dur`, 286 ms).

---

## 4. Seasons (sadržaj)

- Kartica „Your Album": „13 / 60 blooms kept", „31 ★3 grown", „0 full meadows", Pip (HUD glava). Ako nagrade čekaju: zlatno dugme „3 rewards waiting · Show" → Blooms s filterom Rewards.
- 7 dana prije festivala: samo red `Bloom Festival — from Mar 18` (bez odbrojavanja, bez stranice).
- Sekcije: **Events** (festival; prva dok traje, zadnja poslije), **Seasons**, **Theme packs**. Svaka sekcija ima broj.
- Red poglavlja (88 px): sličica scene + ★3 emblem, ime, tagline (1 red), napredak (mjerač + „4 / 6"), desno značka nagrada / „NEW" / ✓ / katanac, strelica.
  - Zaključana besplatna: mjerač ★3 prema uslovu.
  - Spremna: „Ready to unlock!" (zeleno).
  - Tema koju igrač nema: „Theme pack · in the Shop".
  - Festival: „Mar 18 – Apr 7 · Nothing is lost", mjerač ružičast (uzgojeni ★3 od 6). Poslije: „Rests until next year".
- Tap na red → tab Album na toj stranici (jedan okret).
- Skalira: 20 sezona = 20 redova u skrol listi.

---

## 5. Blooms (indeks)

- Filteri (čipovi, 44 px meta): **All 60 · Rewards 3 · New 4 · Missing 22**. Rewards ima zlatnu tačku kad nije prazan.
- Blok po sezoni: zaglavlje (46 px: emblem, ime, „2 / 6", „Open ›") + mreža 4 u redu (pločice 122 px: ploča rijetkosti, cvijet ili silueta, coin ako nagrada čeka, roza tačka za NEW, ime 2 reda).
- **Zaglavlje se lijepi samo dok traje njegov blok** (sljedeće ga gurne). Zaglavlje je pravi element: tap na njega otvara stranicu sezone u Albumu; **red ispod nikad ne dobije taj tap** (popravka #2).
- Tap na pločicu → detalj; na „???" → „Not found yet".
- Prazan filter: Pip (rig iz kita) + poruka: „No rewards waiting / Grow ★3 crystals in the Arena. Each new one gives coins here." · „Nothing new yet" · „Nothing missing!".
- Missing broji samo sezone koje igrač može igrati.
- Skalira: 10 cvjetova po sezoni = 3 reda u bloku; 20 sezona = 20 blokova (§ 9.4 učitavanje po komadima).

---

## 6. Detalj cvijeta

Pokriva stranicu Journala (8 px od ivica, radijus 22). Hub i donji meni ostaju.

| Dio | Mjere | Sadržaj |
|-----|-------|---------|
| Vrh | 50 px | „⌄" zatvori (48 px), „Country Bloom · 3 of 6", ručka za povlačenje |
| Hero | 238 px (16:9: 196) | scena sezone, čestice (≤ 16), meki sjaj, okrugli okvir po rijetkosti (art `portrait_*`), foto-uglovi okvira Journala, **veliki cvijet** (178 px) stoji (sheet detalja u igri nema njihanja ni iskri); znak rijetkosti; NEW / Week; strelice ‹ › (46 px, meta 52) |
| Ime | 27 px | |
| Pilule | | rijetkost (boja), sezona (emblem), „Seed of the week" |
| Tierovi | 98 px | T1 Seen · T2 Kept · T3 ✦ Crystal; imaš = cvijet, nemaš = silueta i „Not yet" (i veliki cvijet postaje blijeda silueta); odabrani ima ivicu i strelicu |
| Pipova bilješka | | traka-ljepljiva, Pip glava, jedna rečenica (b24 `flower_notes.json`), „— from Pip's notes" |
| Brojke | | Grown · In stash · Seeds |
| Gdje | | „Found in Country Bloom runs and levels" · „Merge seeds in the Arena: T1 → T2 → T3" · (sedmica) „Seed of the week: 1.5× this week" |
| Dno (stoji) | 50 px | „Collect 60 coins" (zlatno) · „✓ Crystal reward collected" · „Grow a ★3 crystal to earn 60 coins" · festival: „Counts toward festival looks · 2 / 6" |

### 6.1 Otvaranje
Kao sheet detalja cvijeta u igri (`flower_detail_sheet.gd`, `SheetSlide`):
- Tap na karticu je tih, otvaranje svira `ui_open`.
- Sheet stoji ispod ekrana 2 kadra (zagrijavanje), pa klizi odozdo 320 ms cubic out. Zastor 0 → 1 linearno, 200 ms (0,32 · 0,62).
- Reduce motion: bez animacije (zvuk ostaje), kao igra.

### 6.2 Zatvaranje
- „⌄" (`ui_back` na pritisak), tap na zastor, povlačenje sheeta dolje, Android back. Svako zatvaranje svira `ui_close`.
- Sheet pada 280 ms · u, cubic in (u = dio puta koji je ostao), zastor linearno isto toliko. Reduce motion: odmah.
- Povlačenje vrha ili heroja: sheet ide za prstom; puštanje poslije 160 px igre (60 px) zatvara, kraće se vrati za 180 ms cubic out (Reduce motion: odmah).
- Esc / Android back zatvara gornji sheet („???" pa detalj), samo `ui_close`.

### 6.3 Tier
- Tap na T1/T2/T3: `ui_tap`, skala 0,97 dok je prst dolje. Veliki cvijet se zamijeni odmah i „popne" 1 → 1,06 → 1 (88 + 132 ms, back out — promjena stanja dugmeta u igri). Reduce motion: bez popa.
- Teksture T1–T3 se učitaju **unaprijed** kad se detalj otvori (popravka #11b), ne na tap.

### 6.4 Prethodni / sljedeći
- Strelice listaju cvijeće iste sezone: `ui_swipe`, detalj klizi vodoravno 280 ms cubic out (kao stranica huba; Reduce motion × 0,55). Neotkriven → toast „Not found yet" + `ui_toast`. Prvi / zadnji: strelica blijeda.

### 6.5 Nagrada iz detalja
- „Collect 60 coins" → ista nagrada (§ 7): krug je portret cvijeta u heroju, coini idu iz njega; dno postane „✓ Crystal reward collected".

### 6.6 „Not found yet" (mali sheet)
- Velika silueta, „???", „Not found yet", uputa: „Keep playing Frost Orchard runs to discover this bloom." / „Unlock X to discover this bloom." / „Part of the X theme pack." Dugme „Got it". Otvaranje `ui_open`: sheet odozdo 320 ms cubic out, zastor 220 ms; zatvaranje `ui_close`: 280 ms cubic in (Reduce motion: odmah, kao sheet detalja).

---

## 7. Nagrada (★3 claim)

Tap na „+60" (kartica), „Collect 60 coins" (detalj) ili „Collect N" (traka sezone).

Kao ★3 claim u redu Journala igre (`collection_journal_row.gd:362`, `JournalClaimFx.play_burst`, `ScatterBurst`):

| t (ms) | Šta |
|--------|-----|
| 0 | pritisak: lice pilule 1,5 px dolje dok je prst dolje (trenutno, kao `HubPressable`); na puštanje `seed_pick` + `gift` |
| 0 | sjaj, ivica i iskre čekanja nestanu; pilula → tačkice s T3 rombom (odmah); značke se osvježe |
| 0–450 | prsten oko kartice se raširi 46 px igre i nestane, 8 iskri odleti 80 px igre van (ease-out cubic) |
| 0–320 | crtež cvijeta 1 → 1,18 (120 ms quad out) → 1 (200 ms back out) |
| 0–160 | 6 coina se raspu oko kartice (lepeza), razmak 45 ms |
| ≈ 160–750 | coini lete do coina u zaglavlju (350 ms sine in, luk); svaki pri dolasku svira `reward_tick` (lanac, ton raste) |
| zadnji dolazak | čip coina poskoči (1,08, 180 ms), broj se odbroji (250 ms + 100 ms po desetici, cubic out) |

- **Collect N** (cijela sezona): `collect_all` jednom na tap, pa svaki cvijet kao gore, ali bez `seed_pick` / `gift`, s razmakom 90 ms (razmak nagrada iz modala igre); ukupno najviše 24 coina u zraku (`min(6, 24 / broj)` po cvijetu).
- Coini se dodaju u novčanik **odmah** (save), let je samo prikaz — prekid animacije ne gubi ništa.
- Reduce motion (`UiMotion`): jedan coin, let × 0,55, bez prstena, iskri i popa cvijeta; broj skoči na novu vrijednost.
- U Godotu: `ScatterBurst` (bazen, već koristi Home berba) + `CoinCountUp`; prsten i iskre su `Node2D` (greske-katalog #96).

---

## 8. Okvir Journala (slot `journal_frame`) — tačke koje okvir mijenja

Osnovna verzija = **bez okvira iz Shopa** (`base`: krem papir, svijetla traka, listići u uglovima). Okvir mijenja samo ove tačke. U mockupu su to CSS varijable `--jf-*` + tri crteža po okviru; u Godotu jedan `JournalFrameStyle` resurs koji se puni iz `art/journal/frames.json`.

Vrijednosti su iz arta (`claude/ui-capture-b98683`, 49bb679, kopija u `art/journal/`):

| Tačka | Mockup | base | Pressed Petals | Night Sky | Golden Album* |
|-------|--------|------|----------------|-----------|---------------|
| Papir (stranica, traka sezone, zaglavlja indeksa, detalj) | `--jf-paper` | #FFF8F0 | #FFF7EE | #F7F4FF | #FFF8F0 |
| Udubljenje (segment, filteri, tierovi, brojke) | `--jf-well` (paper_shade) | #F3E6D3 | #F8E3DC | #E4E2F6 | #F6E7C6 |
| Zrnce papira | `--jf-grain` = `paper/grain_<okvir>_tile.svg` (270 px) | tačke | latice | zvjezdice | iskrice |
| Traka oko Journala | `--jf-band`, `--jf-edge`, `--jf-band-w` | #E9DCC8 / #CBC2B6 | #F2B8C6 / #B8607A | #3B5292 / #1B2650 | #E8C44A / #B8901E |
| Pločica naslova | `--jf-plaque`, `--jf-plaque-ink`, `--jf-plaque-edge` | #FBEDD7 | #F7C9D4 | #2F4277, tinta #FFF3C4 | #FFD56B |
| Traka-oznaka | `book/ribbon_<okvir>.svg` | breskva | roza | zlatna | zlatna |
| Ukrasi u 4 ugla | `book/corner_<okvir>.svg` (54 px) | listići | latice | zvijezde i mjesec | filigran |
| Aktivni segment (podvlaka) | `--jf-active` | #FFB88C | #F2B8C6 | #3B5292 | #E8C44A |
| Uglovi slike u detalju | `flower/photo_corner_<okvir>.svg` | | | | |
| Razdjelnik u sadržaju | `dividers/divider_flourish_<okvir>.svg` | | | | |

\* Golden Album: prvi prijedlog iz arta. Konačni izgled je poseban korak poslije ovog mockupa.

Okvir **ne mijenja**: scene sezona, medaljone sezona, boje rijetkosti, kartice cvijeća, zlatnu nagradu, hub. Svaka sezona ostaje prepoznatljiva u svakom okviru; okvir „preobuče" samo knjigu.

**Art koji mockup koristi** (`art/journal/`): `frames.json`, `paper/grain_*_tile.svg`, `book/corner_*`, `book/ribbon_*`, `headers/<sezona>/emblem.svg` (jezičci, zaglavlja indeksa), `headers/<sezona>/ornament.svg` (naslov „Meadow" u mirnoj sredini), `flower/tier_dots_0–3.svg`, `flower/portrait_<rijetkost>.svg` (okvir cvijeta u detalju), `flower/photo_corner_*`, `dividers/divider_flourish_*`.
**Još nije u mockupu** (ima ga u artu, za Godot): `book/spine_*` (hrbat — NinePatch), `book/plaque_*` (pločica kao NinePatch umjesto boje), `headers/strip_*` (skupljena traka sezone), `paper/page_*` i `paper/layers/*` (cijela stranica u slojevima), `book/tabs/*` (gotovi jezičci), `flower/card_*` (kartica u svim stanjima — isti raspored kao u mockupu, služi kao referenca za NinePatch).
9. sezona i festival nemaju medaljon ni ukras zaglavlja u artu → mockup crta krug s ★3 cvijetom; treba ih dodati kad dođe art sezone.

---

## 9. Plan za Godot

### 9.1 Fajlovi

| Fajl | Šta | Novo / izmjena |
|------|-----|----------------|
| `scripts/ui/collection_journal.gd` | postaje ljuska: zaglavlje, segment (3 taba), drži `JournalFrameStyle`, prebacuje panele, prosljeđuje claim i detalj | izmjena (veliki dio odlazi u nove fajlove) |
| `scripts/ui/journal_album.gd` | rail + knjiga: dvije `JournalPage` instance (trenutna i sljedeća), listanje, swipe (grupa `block_hub_swipe`), ulazna stranica | novo |
| `scripts/ui/journal_page.gd` | stranica sezone: scena, traka (van ScrollContainera, `MOUSE_FILTER_STOP`), kartice uslova / teme / festivala, mreža, livada | novo |
| `scripts/ui/journal_flower_card.gd` | kartica 3 u redu (zamjenjuje `collection_journal_row.gd`); claim pilula je `HubPressable` (okida na puštanje u skrolu) | novo; `collection_journal_row.gd` se briše na kraju |
| `scripts/ui/journal_season_rail.gd` | jezičci, tačke, centriranje | novo |
| `scripts/ui/journal_contents.gd` | tab Seasons (redovi poglavlja) | novo |
| `scripts/ui/journal_index.gd` | tab Blooms: filteri, blokovi, lijepljivo zaglavlje kao pravi čvor iznad liste | novo |
| `scripts/ui/flower_detail_sheet.gd` | b24 sheet → detalj preko stranice Journala (ne preko taba), isti `SheetSlide` ulaz / izlaz, strelice, tierovi unaprijed, CTA nagrade | izmjena |
| `scripts/ui/journal_claim_fx.gd` | sjaj „čeka" ostaje shader; poslije tapa prsten + iskre (Node2D) — već tako | mala izmjena (pilula umjesto kruga) |
| `scripts/visual/season_ambient.gd` | čestice banera / heroja: isti `SeasonAmbient`, kap 12 / 16, Reduce motion mirno | izmjena (parametar `max_particles`) |
| `scripts/visual/scatter_burst.gd` | let coina do brojača | bez izmjene |
| `scripts/visual/ui_journal.gd` | konstante: mjere, boje jezičaka, tekstovi, trajanja iz ovog speca | izmjena |
| `scripts/visual/journal_frame_style.gd` | resurs okvira: tačke iz § 8; `UiCosmetics` ga puni iz `cosmetics.json` | novo |
| `scripts/visual/album_ornaments.gd` | ukrasi u uglovima — ostaje | bez izmjene |
| `shaders/journal_page_turn.gdshader` | sjena i tamna traka okreta (gradijent po `UV.x` i progresu) | novo |
| `data/journal/flower_notes.json` | b24 bilješke + 6 za 9. sezonu + 6 za festival (prijedlog u `data.js`) | dopuna |
| `scripts/dev/journal_*_smoke.gd` | smoke: tap kroz traku / zaglavlje ne prolazi (#2), claim, detalj, listanje, festival faze | izmjena + novi |
| `scripts/dev/journal_claim_capture.gd` | bench A / B / C (bez animacija / sa / Reduce motion) za stranicu, okret i claim | izmjena |

### 9.2 Ključne odluke za kod
- **Traka i zaglavlje su pravi čvorovi** iznad ScrollContainera (ne kopija sa `MOUSE_FILTER_IGNORE`). Položaj se računa iz `scroll_vertical` (traka „ulazi" kad scena izađe). Popravlja #2 i #7.
- **Listanje = `scale.x` stare stranice** oko lijeve ivice (`pivot_offset.x = 0`) + shader sjene. Bez snimka ekrana (SubViewport) — jeftino. Nova stranica se gradi 2 frejma ranije ispod (kao `SheetSlide.WARM_FRAMES`), pa okret kreće bez trzaja.
- **Stalne animacije u shader** (sjaj nagrade s iskrama, kao danas `JournalClaimFx`): `TIME`, faza po cvijetu (`hash(type_id)`). Kartice, cvijet u baneru i cvijet u detalju stoje. GDScript dira samo promjene stanja (greske-katalog #92, #96).
- **Detalj iznad stranice Journala, ispod hub chromea** (z-red), pa coini iz detalja lete u pravi brojač (#13).
- **Dugmad u skrolu** (+60, kartica, red poglavlja, pločica) = `HubPressable`: dodir prolazi skrolu, tap na puštanje (`touch_scroll_smoke`).
- **Učitavanje po komadima** ostaje: Album gradi samo vidljivu stranicu (+ sljedeću kod okreta); Blooms gradi blokove po 3 sezone kao danas (`JournalSkeleton`).

### 9.3 Redoslijed rada
1. `JournalFrameStyle` + ljuska (zaglavlje, segment) + Seasons tab (najjednostavniji).
2. `JournalPage` + kartica + traka (statično), pa rail i skok.
3. Listanje (okret + swipe), Reduce motion.
4. Detalj (premjestiti, strelice, CTA), „Not found yet".
5. Claim iz kartice / trake / detalja (ScatterBurst), značke.
6. Blooms tab (filteri, lijepljiva zaglavlja kao pravi čvorovi).
7. Čestice (SeasonAmbient), festival faze, 9. sezona.
8. Bench A / B / C, smoke testovi, `screen-matrix.ps1`, `phone-like-run.ps1`.

### 9.4 Skaliranje (bez redizajna)
- Više sezona: novi jezičak (rail skrola), novi red u Seasons, novi blok u Blooms. Redoslijed knjige iz podataka (`order`, `kind`).
- Više cvjetova po sezoni: mreža 3 u redu raste u visinu (7–10 cvjetova = 3–4 reda); emblem sezone = cvijet najveće rijetkosti; livada ostaje 13 mjesta (indeks u rosteru se mapira).
- Novi event: `kind: event` + traka nagrada iz podataka (`track: [{at, title, kind}]`), faze before / active / after / off.
- Sezona bez arta: scena generisana iz palete (`season_tokens`), cvijeće kao siluete — kao 9. sezona u mockupu.

---

## 10. Pokreti i Reduce motion (sažetak)

| Animacija | Trajanje | Reduce motion |
|-----------|----------|---------------|
| Prelaz taba | palac 200 ms + panel 200 ms (alpha, 48 px igre), cubic out | isto, bez pomaka |
| Rail centriranje | 280 ms cubic out | × 0,55 |
| Okret stranice | 520 ms cubic in-out | × 0,55 (286 ms) |
| Kraj knjige | gumica × 0,35 pod prstom, povratak 280 ms | povratak × 0,55 |
| Sjaj nagrade | 1,2 s sjaj, 1,6 s iskre, titranje svakih 2,4 s; faza po cvijetu | mirna zlatna ivica |
| Iskre | kartica: 4 na uglovima uz nagradu (inače 1 mirna); detalj: nema | mirne |
| Čestice sezone | petlja | stoje, 60 % alpha |
| Detalj ulaz | 2 kadra + 320 ms cubic out, zastor 200 ms | odmah |
| Detalj izlaz | 280 ms · u cubic in; vraćanje povlačenja 180 ms | odmah |
| Detalj prethodni / sljedeći | 280 ms cubic out | × 0,55 |
| Tier | zamjena + pop 88 + 132 ms | zamjena, bez popa |
| Claim | ≈ 0,75 s (tabela § 7) | jedan coin, let × 0,55 |
| Collect N | + 90 ms po cvijetu | jedan coin po cvijetu |
| „Not found yet" | 320 / 280 ms, zastor 220 ms | odmah |
| Toast | ulaz 180 ms, do 1,6 s, izlaz 160 ms | ulaz / izlaz × 0,55 |
| Pritisak | trenutan: dugme 1,5 px dolje, tab / čip / tier skala 0,97 | isto |

Trajanja, krive i Reduce motion su tokeni igre iz kita (`design/ui-redesign/kit/motion.js` = `UiMotion`, `docs/04-experience/ui-redesign/pokret-i-zvuk.md`). Zvukovi su pravi WAV-ovi igre kroz kit `audio.js`; mapa po dugmetu je u `journal.md` § Mapa zvukova.

Sve animacije u prototipu idu kroz jedan JS sat (`MM.now()`), pa su PNG-ovi i video tačni kadrovi.

---

## 11. FPS procjena (slab telefon, Compatibility renderer)

Osnova: bench iz builda 22 (greske-katalog #96) — 6 redova Journala sa shaderom nagrade = **+0,7 ms** po frejmu; Home polje 13 cvjetova sa shaderom = ~0,1 ms (#92). Slab telefon ≈ 3–4× sporiji od laptopa.

| Ekran | Šta se vrti | Laptop (procjena) | Slab telefon | Rizik |
|-------|-------------|-------------------|--------------|-------|
| Stranica sezone, miruje | 1 SeasonAmbient (12, jedan draw), sjaj nagrade (shader); kartice stoje | +0,6–0,9 ms | +2–3 ms → **60 fps** | nizak |
| Skrol stranice | isto + pomjeranje | +1 ms | 55–60 fps | nizak |
| Okret stranice (520 ms) | 2 stranice + shader sjene | +1,5–2 ms | **50–60 fps** | srednji: gradnja nove stranice mora biti 2 frejma ranije |
| Claim | ≤ 12 Sprite2D (bazen) + prsten + 8 iskri (Node2D) | +0,3 ms | 60 fps | nizak (ScatterBurst već u produkciji) |
| Detalj | scena + SeasonAmbient 16, veliki cvijet stoji | +0,4 ms | 60 fps | nizak; T1–T3 teksture unaprijed (#11b) |
| Blooms, 60 pločica | statično, bez petlji | ~0 | 60 fps | gradnja po komadima kao danas |

Mjeri se `journal_claim_capture.gd` (`MM_BENCH=1`): A bez animacija / B sa / C Reduce motion, naizmjenično u istom procesu; prihvatljivo je B − A ≤ 1,5 ms na laptopu. Zabranjeno: `_process` koji svaki frejm piše `scale` / `rotation` / `modulate` na `Control` (#96).

Izmjereno na prototipu (faza 1, 2026-12-27): `docs/04-experience/ui-redesign/journal.md` § Pokret, zvuk i FPS — kadrovi prije / poslije i rizici za Godot.

---

## 12. Stanja u PNG-ovima (53 × 2 omjera)

Spisak sa opisima je u `shots.js` (isti spisak je lijevo u `index.html`). Grupe:
- Album · srednji igrač (01–11): svaka sezona — aktivna s nagradom, 2 nagrade + Collect, skrol do livade (traka zalijepljena), djelomična, zaključana besplatna, zaključana 9. sezona, kupljena tema, tri teme koje igrač nema, festival traje.
- Album · nov igrač (12–13), Album · pun (14–24): sve sezone pune, livada 13 / 13, 9. sezona spremna, festival poslije.
- Okviri (25–27): Pressed Petals, Night Sky, Golden (privremeno).
- Seasons (28–31), Blooms (32–38, uključujući lijepljivo zaglavlje i prazan filter), Detalj (39–47), kadrovi animacija (48–51), Reduce motion (52–53).

## 13. Tekstovi u igri (engleski)
`Bloom Album` · `blooms kept` · `Album` · `Seasons` · `Blooms` · `Chapter N` · `Theme · Chapter N` · `Festival` · `4 / 6 kept` · `Collect 90` · `Complete` · `Ready` · `To unlock Amber Canopy` · `★3 from Lantern Meadow` · `Coins` · `Ready to unlock!` · `See it on Home` · `Unlock on Home` · `Theme pack` · `Six new flowers, a new field and music. Play it any time once it is yours.` · `See in the Shop` · `Festival rewards` · `Festival Album` / `Petal Meadow` / `Flower Crown` · `Yours` · `4 grown` · `Looks only. A look you miss can be bought for coins after the festival.` · `Meadow` · `Every ★3 you grow fills a spot in your meadow on Home.` · `Meadow complete. The wreath is yours.` · `Wreath ready on Home` · `See you next year` · `The festival flowers rest until next year. Your collection stays.` · `Your Album` · `★3 grown` · `full meadows` · `3 rewards waiting · Show` · `Bloom Festival — from Mar 18` · `Events` · `Theme packs` · `Mar 18 – Apr 7 · Nothing is lost` · `Rests until next year` · `Theme pack · in the Shop` · `All` / `Rewards` / `New` / `Missing` · `Open` · `No rewards waiting` · `Grow ★3 crystals in the Arena. Each new one gives coins here.` · `Nothing new yet` · `Play a run to spot new blooms.` · `Nothing missing!` · `Country Bloom · 3 of 6` · `Common` / `Rare` / `Epic` · `Seed of the week` · `Seen` / `Kept` / `Crystal` / `Not yet` · `— from Pip's notes` · `Grown` / `In stash` / `Seeds` · `Found in Country Bloom runs and levels` · `Found in festival runs, any season` · `Merge seeds in the Arena: T1 → T2 → T3` · `Seed of the week: 1.5× this week` · `Collect 60 coins` · `Crystal reward collected` · `Grow a ★3 crystal to earn 60 coins` · `Counts toward festival looks` · `Not found yet` · `Keep playing X runs to discover this bloom.` · `Got it`.

## 14. Pillar 2 (Fair F2P)
- Nema odbrojavanja, „ostalo X dana", crvenih tačaka koje viču. Festival ima datume kao tekst i „Nothing is lost".
- Tema koju igrač nema: samo „See in the Shop", bez cijene na stranici Albuma (pitanje 3).
- Nagrade iz Journala se nikad ne gube; „Collect N" je samo prečica.
