---
type: iskustvo
status: draft
milestone: —
tags: [ui-redesign, shop, boosteri, support, mockup]
povezano: [_index, pristupacnost, design-pillars, boost-auto-merge]
ai_sažetak: Mockup novih Shop tabova Boosters i Support (pop-up s Arenom za Merge Hint i Auto Merge, nova Loot Burst kartica, Support kad kupovine ne rade) — čeka odobrenje vlasnika, kod se ne dira.
---

# Shop · Boosters i Support (mockup)

Roditelj: [[04-experience/_index|Iskustvo]] · Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2), [[04-experience/pristupacnost|pristupacnost]]

Mockup je u `design/ui-redesign/shop-boosters/`:

- `index.html` — klikabilni prototip (otvori u Edgeu). Desno panel sa stanjima.
- `png/` — svako stanje 1080×2400; `png/1920/` — isto na 1080×1920.
- `video/` — `merge_hint`, `auto_merge`, `loot_support` (MP4 + GIF).
- `spec.md` — svaki element, stanje, tap, animacija, Reduce motion, plan za Godot, FPS.

## Šta je novo

- **Tap na karticu = pregled.** Merge Hint i Auto Merge otvaraju sheet s pravom Arenom: livada, sjemenke, Pip i Muncher iz igre.
- **Merge Hint pregled:** prst drži sjemenku, najbliža dobije oznaku, prevuče, spoji u T2, pa u T3. Muncher za to vrijeme jede druge sjemenke i zaledi se na T3 (kao u igri). Ispod tri koraka.
- **Auto Merge pregled:** par leti jedan prema drugom i spoji se, a Muncher jede na drugoj strani polja. Tap na nivo pokaže pravu brzinu tog nivoa.
- **Dugme kupuje direktno** sa kartice i iz sheeta. Ista potvrda u dva tapa. Kad nema dovoljno: oblačić s tačnim manjkom („Need 6 more Sunflower”).
- **Loot Burst bez pop-upa.** Kartica pokazuje šta dobiješ (+5 ★3, medaljon iz novog arta) i koliko te dijeli od sljedeće sezone. Kupovina: 5 cvjetova uleti u traku. Kad se sezona otvori, kartica prelazi na sljedeću.
- **Support kad kupovine ne rade:** mirna napomena i „Not available”. Restore se ne prikazuje.
- **Free coins** (rewarded, grana `claude/b24-rewarded`) na vrhu Supporta. Tačkice umjesto odbrojavanja.
- **Skalabilno:** novi booster je jedan red u katalogu. Prazna sekcija se ne crta.
- **Reduce motion:** pregled je 3 mirne slike umjesto petlje; bez tresenja, leta i skaliranja.

## Odluke (moje preporuke)

1. **Auto Merge je i u Shopu.** Kartica + pregled + kupovina sljedećeg nivoa. Cijena i funkcija iste kao u Boosts sheetu na Home. Boosts sheet ostaje.
2. **Starter Pack bez prozora od 7 dana.** Nema „6d left”. To je odbrojavanje i FOMO (Pillar 2).
3. **Support tab se prikazuje i kad kupovine ne rade**, sa „Not available” i napomenom. Razlog: traka od 4 taba ostaje stabilna, igrač zna šta postoji, a napomena kaže da se sve može zaraditi igrom. Skriveno bi izgledalo kao greška kad kupovine prorade.
4. **Kartice su mirne, animacija je samo u sheetu.** Lista ne troši FPS.

## Pitanja za vlasnika

1. Auto Merge u Shopu: može li se kupiti i ovdje, ili samo pregled s linkom na Boosts sheet? (Preporuka: kupovina i ovdje.)
2. Starter Pack: brišemo prozor od 7 dana? (Preporuka: da.)
3. Support kad kupovine ne rade: prikazati sa „Not available” ili sakriti cijeli tab? (Preporuka: prikazati.)
4. „Example booster” sa zalihom (×3) je samo pokazni primjer skalabilnosti. Ostaje van igre?
5. Loot Burst kad su sve besplatne sezone otvorene: kartica i sekcija nestanu (kao sada). U redu?

## Status

- Mockup gotov, čeka odobrenje. U `game/` ništa nije mijenjano.
- Poslije odobrenja: plan po fajlovima je u `spec.md` § 6.
