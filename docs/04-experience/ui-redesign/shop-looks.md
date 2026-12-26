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
