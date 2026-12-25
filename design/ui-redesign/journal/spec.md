---
type: dizajn
status: draft
milestone: M8
tags: [ui-redesign, journal, mockup, wip]
povezano: [collection_journal, journal-sezona, pregled-koda-oblak, dizajn-build-25, sezona-9]
ai_sažetak: "NACRT (WIP, 2026-12-25): odluke za novi Journal — 3 taba (Album stranice / Seasons sadržaj / Blooms indeks), kartice 3 u redu, detalj cvijeta preko cijele stranice, claim sa letom coina, listanje stranica, tačke koje okvir mijenja. Prototip, PNG i video još nisu urađeni."
---

# Journal — nacrt speca (WIP)

> **Stanje 2026-12-25:** urađeni su istraživanje, odluke ispod i `data.js` (podaci za prototip).
> **Nije urađeno:** `index.html` / `journal.css` / `journal.js`, PNG-ovi, video, puni spec, `docs/04-experience/ui-redesign/journal.md`.
> Kit (`design/ui-redesign/kit/`) u ovom worktreeu je nekomitovana kopija rada sesije ui-kit — prije commita uzeti njihov commit (`git checkout <grana> -- design/ui-redesign/kit`).

## Ulazi (pročitano)
- Kod: `collection_journal.gd` (lista po 3 sezone, kostur, zalijepljeno zaglavlje kao kopija), `collection_journal_row.gd` (red 1032×200, 3 tier kruga, ★3 claim zona, detail zona), `ui_journal.gd`, `album_ornaments.gd`, b24 `flower_detail_sheet.gd` (sheet: velika slika, T1–T3, ime, rijetkost, sezona, bilješka, Grown, Found in).
- Pravila igre: ★3 nagrada 30 / 60 / 120 coina po rijetkosti (`JOURNAL_T3_COINS_BY_RARITY`), livada 13 mjesta (`meadow_grown`, vijenac 300 coina na Homeu), „kept" = T2 ili T3.
- Okviri (`cosmetics.json`, slot `journal_frame`): Golden Album (#E8C44A), Pressed Petals (okvir #F2B8C6, rub #B8607A, pločica #F7C9D4, papir #FFF7EE, ukras `petals`), Night Sky (#3B5292, rub #1B2650, pločica #2F4277, tinta #FFF3C4, papir #F7F4FF, ukras `stars`).
- Pregled b24 (`origin/cloud/b24-review`): #2 tap kroz zalijepljeno zaglavlje, #6 „This week" uvijek skrati ime, #7 zaglavlje ne prati papir okvira, #13 detalj klizi preko trake tabova, #11b T2 tekstura se učita sinhrono.
- 9. sezona Rainpetal Hollow (`origin/cloud/season-9`): 5. besplatna, 8500 C + 55 ★3, paleta i 6 cvjetova (arta nema → siluete).
- Festival E5 (`origin/cloud/design-b25` § 4.1): 6 cvjetova, nagrade izgleda na 2 / 4 / 6, datumi kao tekst, bez odbrojavanja; 7 dana prije samo red `Bloom Festival — from Mar 18`.

## Glavne odluke
1. **Tri taba** u Journalu (segment ispod naslova): **Album** (stranice po sezonama), **Seasons** (sadržaj: sva poglavlja s napretkom, sekcije Seasons / Theme packs / Events), **Blooms** (indeks svih cvjetova, filteri All · Rewards · New · Missing).
2. **Album = knjiga.** Red „pregradnih jezičaka" (jedan po sezoni, emblem = ★3 cvijet sezone, aktivan pokazuje ime; tačke za nagrade / NEW; katanac) = brzi skok. Stalan redoslijed knjige: besplatne po redu, 9. sezona, teme, festival (prvi dok traje). Ulazak otvara stranicu s NEW, pa s nagradom, pa aktivnu sezonu.
3. **Stranica sezone:** baner (scena sezone iz palete kita + čestice, „Chapter N", tagline, ★3 cvijet) koji se pri skrolu skupi u traku (ime, „4 / 6 kept", kristali, „Meadow 9 / 13", dugme „Collect N"). Traka je **pravi element**, ne kopija — hvata tap (u Godotu `MOUSE_FILTER_STOP`, van ScrollContainera) → popravlja #2; boja = papir okvira → popravlja #7.
4. **Kartice 3 u redu** (~123×172 CSS): ploča u boji rijetkosti, cvijet (najviši tier) ili silueta (crno 28 %), znak rijetkosti (krug / romb / šesterougao), ime do 2 reda (bez skraćivanja), tačkice T1·T2·T3. „Week" je mala oznaka na ploči, ne u liniji imena → popravlja #6. Kristal čeka: zlatna pilula „+60" s coinom (meta ≥ 48 dp), blag sjaj. Ispod mreže: kartica **Meadow** (13 mjesta iz kita, izrasla = mali cvijet) i stanje vijenca (claim ostaje na Homeu, ovdje dugme „Wreath ready on Home").
5. **Zaključana sezona:** iznad mreže kartica uslova (★3 iz prethodne sezone i coini, trake, „Ready to unlock!" kad je spremna), dugme vodi na Home. **Tema koju igrač nema:** „See in Shop", bez pritiska. Festival: traka nagrada 2 / 4 / 6 umjesto livade.
6. **Detail cvijeta** pokriva stranicu Journala (header i donji meni ostaju) → popravlja #13. Ulaz: slika leti iz kartice u veliki prikaz (FLIP 320 ms). Sadržaj: scena sezone + čestice, veliki cvijet koji se njiše, strelice prethodni / sljedeći, ime, pilule rijetkosti / sezone / Week, birač T1 / T2 / T3 (neotkriven = silueta), Pipova bilješka (b24 tekst), Grown / In stash / Seeds, „Found in … runs · Merge in the Arena", dno: „Collect 60 coins" ili „✓ collected" ili „Grow a ★3 crystal to earn 60 coins". Tap na „???" otvara mali sheet „Not found yet" s uputom.
7. **Claim:** pritisak 80 ms → bljesak i prsten 420 ms → 6 coina lete lukom do brojača (stagger 50 ms, 560 ms), brojač raste, čip poskoči → pilula nestane, tačkice T3 zlatne. „Collect N" u traci uzima sve u sezoni (stagger 140 ms, najviše 12 coina u letu). Reduce motion: jedan coin se pojavi kod brojača, bez luka i iskri.
8. **Listanje:** prevuci lijevo / desno ili tap na jezičak. Stara stranica se „okreće" oko hrpta (scale.x 1 → 0, pivot lijevo, 460 ms, sjena), nova je ispod (sjena 0,35 → 0). U Godotu izvodljivo bez snimka ekrana (Control.scale + gradijent). Reduce motion: crossfade 150 ms. U knjizi swipe huba ne radi (pitanje za vlasnika).
9. **Čestice po sezoni** (latice, snijeg, svici, lišće, zvjezdice, mjehurići, zvijezde padalice, žar, kiša, konfete): ≤ 12 u baneru, ≤ 16 u detalju, formula od vremena (bez stanja). Reduce motion: mirne, slabije.
10. **Okvir Journala — tačke koje mijenja** (CSS varijable `--jf-*`): papir, zrnce papira (tačke / latice / zvjezdice), traka okvira (boja, rub, širina, radius), pločica naslova (pozadina, tinta, rub), traka-oznaka uz naslov, ukrasi u 4 ugla, boja aktivnog segmenta. Ne mijenja: scene sezona, boje rijetkosti, kartice. Osnovna verzija = bez okvira; Pressed Petals i Night Sky se prikazuju kao dokaz; Golden Album poslije, u posebnom koraku.

## Pitanja za vlasnika (do sada)
1. Tri taba (Album / Seasons / Blooms) ili samo Album + Seasons?
2. „Collect N" (sve u sezoni odjednom) — da ili samo jedan po jedan?
3. Tema koju igrač nema: pokazati cijenu ili samo „See in Shop"?
4. U knjizi prevlačenje lista stranice, a ne prebacuje tab huba — u redu?

## Preostalo (redom)
1. `index.html` + `journal.css` + `journal.js` + `ambient.js` na kitu (`MM.phone.mount`, tokens.css); animacije preko JS tween-a na `MM.now()` (CSS animacije ne prate virtualno vrijeme).
2. `tools/render.mjs` (Node 24 + Edge CDP, `Emulation.setVirtualTimePolicy` radi za rAF / setTimeout — testirano) → PNG 1080×2400 i 1080×1920, video 30 fps → ffmpeg MP4 + GIF; PNG kvantizovati (< 40 MB).
3. Puni spec (mjere u px igre = CSS × 2,667, trajanja, plan za Godot po fajlovima, FPS procjena) i `docs/04-experience/ui-redesign/journal.md`.
