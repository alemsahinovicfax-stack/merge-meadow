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
ai_sažetak: "Mockup novog Shop taba Seasons (3 kartice pune tab, animacije po sezoni) i pop-upa sezone (polje kao Home, Pip, ladica cvijeća, kupovina) — čeka odobrenje vlasnika, bez koda u igri."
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
- **Kartice su male scene** (ui-art slojevi) s blagim animacijama: talasi (Coral), padalice (Starfall),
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
