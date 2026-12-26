---
type: dizajn
status: draft
milestone: M8
tags: [ui-redesign, journal, mockup]
povezano: [_index, collection_journal, journal-sezona, dizajn-build-25, sezona-9]
ai_sažetak: "Novi Journal (mockup 2026-12-26, čeka odobrenje): knjiga sa stranicom po sezoni + sadržaj + indeks cvjetova; detalj cvijeta, nagrada s letom coina, listanje stranica, čestice po sezoni, okvir mijenja samo papir i ukrase. 4 pitanja za vlasnika."
---

# Novi Journal — mockup

Roditelj: [[04-experience/_index|Iskustvo]] · Spec: `design/ui-redesign/journal/spec.md` · Prototip: `design/ui-redesign/journal/index.html`

## Kako pogledati
- **Prototip:** otvori `design/ui-redesign/journal/index.html` u Edgeu ili Chromeu. Lijevo je panel: igrač (New / Mid / Full), okvir, faza festivala, 20:9 / 16:9, Reduce motion i spisak svih stanja. Na telefonu sve radi tapom i prevlačenjem.
- **Slike:** `design/ui-redesign/journal/png/20x9/` (1080×2400) i `png/16x9/` (1080×1920). Sve na jednoj slici: `png/_pregled_20x9.png`.
- **Video:** `design/ui-redesign/journal/video/` — `detalj-cvijeta`, `uzimanje-nagrade`, `prijelaz-sezona` (MP4 + GIF).

## Šta je novo
1. **Journal je knjiga.** Svaka sezona ima svoju stranicu. Na vrhu su jezičci sezona (boja + ★3 cvijet). Prevuci prstom ili tapni jezičak — stranica se okrene oko hrpta.
2. **Stranica sezone:** mala scena sezone s česticama (latice, snijeg, svici …), „Chapter N" i rečenica sezone. Ispod je traka s imenom, napretkom i dugmetom **Collect** kad nagrade čekaju. Traka se zalijepi pri skrolu.
3. **Cvijeće 3 u redu**, velike kartice. Kad ★3 nagrada čeka, na kartici je zlatno dugme „+60". Neotkriveno = silueta i „???".
4. **Detalj cvijeta:** tap na karticu — cvijet „uleti" u veliki prikaz. Tu su T1 / T2 / T3, Pipova bilješka, koliko si uzgojio, gdje se nalazi i dugme za nagradu. Strelicama ideš na sljedeći cvijet.
5. **Nagrada:** bljesak, coini lete lukom u brojač gore, broj naraste. Coini su tvoji odmah (animacija je samo prikaz).
6. **Seasons** (sadržaj): sve sezone u listi, s napretkom. **Blooms** (indeks): svi cvjetovi, filteri All · Rewards · New · Missing.
7. **Zaključane sezone** pokazuju uslove (★3 i coini). **Teme koje nemaš** imaju samo „See in the Shop".
8. **Festival** ima svoju stranicu: traka nagrada 2 / 4 / 6, datumi kao tekst, „Nothing is lost". Bez odbrojavanja.
9. **Okvir Journala** (Shop) mijenja samo papir, traku oko knjige, pločicu naslova, traku-oznaku i ukrase u uglovima. Scene i cvijeće ostaju iste. Art je iz ui-capture (medaljoni sezona, papir, uglovi, tačkice, okviri detalja). Pressed Petals i Night Sky su gotovi; Golden Album je prvi prijedlog, konačni se radi poslije.
10. **Reduce motion:** stranice se ne okreću (kratko pretapanje), čestice stoje, nagrada je jedan coin kod brojača.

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
