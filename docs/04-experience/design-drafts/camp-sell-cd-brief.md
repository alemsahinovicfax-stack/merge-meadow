---
type: dizajn
status: aktivan
milestone: M8
tags: [dizajn, ui, camp, claude-design, build-21, prodaja, notifikacija]
povezano:
  - camp-v3-cd-brief
  - plan-fix-tel-10
  - plan-build-21
  - P01-10b-cd-brief
  - _index
ai_sažetak: "Kratki Claude Design brief (build 21, 10b + g4): Camp Flowers podijeljen na Recommended / Not recommended to sell, Seeds s jednim zaglavljem, crvena tačka + svjetlucanje na tabu Flowers i na Campu u donjem meniju, dugme Sell all extra s potvrdom."
---

# Camp — „Recommended to sell“, crvena tačka, „Sell all extra“ — Claude Design brief

> **Stanje 2026-12-22:** CD paket nije stigao (vlasnik: „mislim da ima problema sa Claude Design pa probaj sam“). Agent je u P10 sam napravio dizajn po ovom briefu; sve odluke koje je trebao donijeti CD su u [[P10-10b-camp]] § Odlučeno, a slike stanja iz §7 u `docs/06-production/build-21/P10-slike/` (nisu u gitu). Brief ostaje kao specifikacija.

> Četvrta runda Campa. Prethodne: [[camp-cd-brief]], [[camp-v2-cd-brief]], [[camp-v3-cd-brief]] (paket `design_handoff_camp_v3/`). **Sve što ovdje nije spomenuto ostaje kako je u camp v3 i u igri danas.** Kratak zadatak: tri nova elementa na postojećem ekranu, bez novog rasporeda.

## 0. Kako koristiti ovaj fajl

| Ko | Šta čita | Zašto |
|---|---|---|
| **Claude Design** | cijeli fajl + fajlovi iz §6 | šta je novo, šta je fiksno, mjere, isporuka |
| **Vlasnik** | §8 | gotov prompt za copy-paste u CD chat |
| **Agent (P10 builda 21)** | §3, §7 | pravila i mapa „CD sloj → Godot“ |

## 1. Zašto

Igrač u Campu ne zna koje cvijeće smije prodati. Dio cvijeća mu treba za **sljedeći nivo boostova** (Magnet / Loot Boost / Twin Seeds) i za **otključavanje sljedeće sezone** (npr. 40 Harvest Pumpkin za Frost Orchard). Danas su takve vrste samo na kraju liste s bedžom „Kept · 12 / 40“. Vlasnik traži (riječi vlasnika): Flowers podijeljen na dva dijela — **gore Recommended to sell, dole Not recommended to sell**; Seeds jedna lista s natpisom **Not recommended to sell** (svako sjeme treba Areni); kad ima šta za prodati, **tab Flowers svjetluca i ima crvenu tačku**, i **Camp u donjem meniju ima crvenu tačku** (vidi se i s Home ekrana). „Puni dizajn, ne bezveze nešto.“ Uz to jedno dugme **„Sell all extra“**.

## 2. Pravila koja ostaju FIKSNA

| Pravilo | Vrijednost |
|---|---|
| Stranica | 1080 × 1633 između headera 143 i footera 144 (`#2A2233`); pozadina `#4E3F5A` (dusk heather) |
| Raspored | kartica sezone gore (318), sekcija sa tabovima Seeds / Flowers (120), lista skrola, Trade bar na dnu (152 / 224 sa stripom) |
| Čip | 489 × 176, 2 kolone, razmak 14; art okvir 128; bedž „Kept · N / M“ u redu pipsa |
| Trade | tap = 1 komad, držanje = 10 / s; na rezervisanom cvijetu držanje **staje na granici**, tap i dalje proda uz rozo upozorenje (meka granica, ništa se ne zaključava tvrdo) |
| Cijene | sjeme ★1/★2/★3 = 1 / 2 / 4 coina; cvijet = 5 / 10 / 20 coina po komadu |
| Mergeable oznaka sjemena | mint pilula 64 × 42 (camp v3) — ostaje |
| Bez pravog novca | nema IAP-a, energy-ja ni pay-to-continue (Pillar 2) |

## 3. Šta je novo

### 3.1 Pravilo „Recommended to sell“ (već odlučeno, ne mijenjati)

Po vrsti cvijeta: `višak = imaš − čuvaš`.
- `čuvaš` = cvijeće za **sljedeći nivo svakog boosta u svakoj otključanoj sezoni** + ★3 za **sljedeću besplatnu sezonu** (40 / 45 / 50).
- `višak > 0` → taj dio je **Recommended to sell**; ostatak (do `čuvaš`) je **Not recommended to sell**.
- Vrsta koja ničemu ne treba (većina plavih / ljubičastih) → sve u Recommended.
- **Podjela po komadima, ne po vrsti:** vrsta s viškom stoji **u obje sekcije** — gore čip „Harvest Pumpkin ×10“ (višak), dole čip „Harvest Pumpkin 40 / 40 · Frost Orchard“ (rezerva). Igrač vidi tačno koliko smije prodati.
- Prodaja uvijek prvo troši višak. Tap na donji čip dok gore postoji višak iste vrste **prebaci izbor na gornji čip** (blagi skok + kratki bljesak) — da se rezerva ne proda greškom.

### 3.2 Tab Flowers — dvije sekcije

Odozgo, unutar postojeće liste (skrola zajedno s čipovima):
1. **Zaglavlje „Recommended to sell“** — puna širina liste (992), ~72 px. Ikona novčića, naslov, desno zbir „+N coins“ (koliko donese prodaja cijelog viška) i dugme **Sell all extra** (§3.5). Jedan red podnaslova: `Extra flowers — sell them for coins.`
2. Grid čipova viška (2 kolone), sortiran po vrijednosti (zlatne prve), pa ime.
3. **Zaglavlje „Not recommended to sell“** — ikona katanca (postojeći `icon_lock`), naslov, red ispod: `Kept for boosts and the next season.` Vizuelno odvojeno od gornje sekcije (npr. blaga tinta sljedeće sezone, kao bedž rezerve).
4. Grid rezerve: postojeći bedž `Kept · 12 / 40` + ime cilja (Frost Orchard / Magnet / Loot Boost / Twin Seeds).

Prazna stanja: Recommended bez ičega → zaglavlje ostaje, ispod jedan sivi red `Nothing extra right now.` (dugme Sell all extra se ne crta ili je ugašeno — CD bira). Not recommended prazna → sekcija se ne crta. Oba prazna → postojeće prazno stanje „No flowers yet“.

### 3.3 Tab Seeds — jedno zaglavlje

Jedno zaglavlje **„Not recommended to sell“** + red `Seeds merge into flowers in the Arena — sell only when the bag is full.` Ispod isti grid kao danas (s mint oznakom). Prodaja sjemena radi kao danas, bez upozorenja.

### 3.4 Crvena tačka + svjetlucanje

- Nova boja za obavještenje: crvena (prijedlog `#E5484D`, puna, ivica 4 px tinta `#2D3436`) — kao tačke na Home polju. CD smije predložiti nijansu koja sjedi uz paletu, ali mora čitati kao „novo, pogledaj“, ne kao greška.
- **Tab Flowers:** tačka u gornjem desnom uglu taba (prijedlog 36 px, offset −10, −10), dok tab **nije** aktivan.
- **Svjetlucanje taba Flowers** (dok tačka gori i tab nije aktivan): dijagonalni svijetli pojas preko taba svakih ~3 s (prelaz ~0,6 s, pa pauza) + tačka lagano „diše“ (1 → 1,12 → 1). U igri je to shader bez CPU troška; CD crta izgled i tajming.
- **Camp u donjem meniju** (`HubTab`, pločica 184 px): crvena tačka (prijedlog 30 px) u gornjem desnom uglu pločice — na istom mjestu gdje Journal ima rozu pilulu s brojem. Tačka **bez broja**. Mora se razlikovati od roze pilule Journala.
- **Kada gori:** postoji višak koji igrač **još nije vidio**. Otvaranje taba Flowers je gasi; ponovo se pali tek kad višak **poraste** (nova vrsta ili više komada). (Odluka vlasnika: „samo novi višak“.)
- **Reduce motion:** bez pojasa i disanja — samo tačka.

### 3.5 „Sell all extra“ (g4)

- Dugme u zaglavlju „Recommended to sell“. Proda **sav višak** svih vrsta odjednom.
- Prije prodaje: **potvrda** (postojeći modal iz `design_handoff_popups`): naslov npr. `Sell all extra?`, red sa zbirom `+N coins`, koliko cvjetova / vrsta, dugmad `Sell` / `Cancel`. Bez reklame, bez pravog novca.
- Poslije: postojeći let novčića u header (CoinStreamFx) + gornja sekcija prelazi u prazno stanje.
- **Nikad ne dira rezervu (donju sekciju) ni Seeds.**

## 4. MORA / SMIJE

**MORA:** sve iz §3; pravila iz §2; tekst ≥ 34 px (osim brojača ≥ 26); sve interaktivno ≥ 120 px dodira; EN tekst u igri; 20:9 (1080 × 2400, stranica viša — lista ide do dna) i 16:9 (1080 × 1920) bez preklapanja; crvena tačka čitljiva i na Home ekranu (footer na tamnom `#2A2233`).

**SMIJE:** izabrati tačnu crvenu i oblik zaglavlja; skratiti podnaslove; odlučiti da li je „+N coins“ u zaglavlju ili na dugmetu; predložiti animaciju „skoka“ izbora (§3.1) — kratko (≤ 0,3 s).

**NE:** nova valuta, novi tab, novi ekran; brisanje bedža „Kept“; stalno pulsiranje više elemenata odjednom; blur, gradijenti na panelima, čestice.

## 5. Tehnička ograničenja

Godot 4.7, GL Compatibility, slab Android. Artboard 1080 × 1920 (+ 1080 × 2400). Paneli = ravna boja + alpha, radius, border, jedna tvrda sjena. Animacije = tweenovi 0,08–0,42 s; svjetlucanje = jedan shader na pozadini taba. Art cvijeća crta igra.

## 6. Fajlovi za čitanje (puna putanja u repou `master`)

- `docs/04-experience/design-drafts/camp-sell-cd-brief.md` — ovaj brief
- `design_handoff_camp_v3/README.md` i `design_handoff_camp_v3/design/CampScreen.dc.html`, `design_handoff_camp_v3/design/Camp Specs.dc.html`, `design_handoff_camp_v3/design/HubScreen.dc.html`
- `design_handoff_popups/design/PopupsScreen.dc.html` i `design_handoff_popups/design/Popup Specs.dc.html` (modal za potvrdu)
- `design_handoff_hub_chrome_v2/README.md` (footer pločice, Journal pilula)
- `game/scripts/visual/ui_camp.gd` (mjere i boje Campa danas)
- `game/scripts/camp/camp_controller.gd` (funkcije `_reserve_map`, `_crystal_entries`, `_rebuild_crystal_grid`)
- `game/scripts/camp/camp_stash_chip.gd`, `game/scripts/camp/camp_stash_tab.gd`, `game/scripts/camp/camp_trade_bar.gd`
- `game/scripts/ui/hub_tab.gd`, `game/scripts/visual/ui_chrome.gd` (pločica 184, bedž 44)
- `game/scripts/visual/ui_palette.gd`

## 7. Isporuka

Zip `design_handoff_camp_sell/` (isti obrazac kao camp v3):

- `design/CampScreen.dc.html`, prop `scene`:
  1. `flowers_split` — vrsta u obje sekcije (gore ×10, dole 40 / 40 · Frost Orchard), plus vrsta samo gore i vrsta samo dole (boost: Magnet);
  2. `flowers_jump` — tap na donji čip dok gore ima viška → izbor skoči gore (početak i kraj animacije);
  3. `flowers_reserve_sell` — višak potrošen, prodaja rezerve (postojeće rozo upozorenje);
  4. `flowers_nothing_extra` — Recommended prazan, Not recommended pun;
  5. `flowers_no_reserve` — samo Recommended (kraj sezona);
  6. `seeds_header` — jedno zaglavlje „Not recommended to sell“;
  7. `seeds_active_dot` — na Seeds tabu, Flowers tab ima tačku + svjetlucanje (2–3 kadra pojasa);
  8. `sell_all_confirm` — modal potvrde; `sell_all_done` — poslije prodaje;
  9. svaki od 1, 6, 7 i na 1080 × 2400.
- `design/HubFooter.dc.html` — footer s Camp tačkom (Home aktivan), uz Journal pilulu s brojem; Reduce motion varijanta.
- `design/Specs.dc.html` — mjere, boje, tajming svjetlucanja i disanja, stanja dugmeta Sell all extra.
- `godot/camp_sell_export.json` — tokeni (boje, mjere, tajming), `strings_en` (svi tekstovi), `decisions` (§ Odlučeno, rečenicama).
- `README.md` — šta otvoriti, § Odlučeno, § Šta se ne vraća, ideje van zadatka.

## 8. Prompt za CD (copy-paste)

```
Radimo četvrtu rundu Campa za Merge Meadow (Godot 4.7, mobilni, 1080×1920 baza).
Pročitaj brief: docs/04-experience/design-drafts/camp-sell-cd-brief.md (repo master),
pa sve fajlove iz njegove §6 (pune putanje). Polazi od design_handoff_camp_v3/.
Zadatak: Flowers tab podijeljen na "Recommended to sell" / "Not recommended to sell"
(vrsta s viškom stoji u obje sekcije), Seeds s jednim zaglavljem "Not recommended to sell",
crvena tačka + svjetlucanje na tabu Flowers i crvena tačka na Campu u donjem meniju,
dugme "Sell all extra" s potvrdom. Raspored Campa se ne mijenja.
Isporuka: zip design_handoff_camp_sell/ tačno po §7 (sva stanja, 1080×2400 varijante,
JSON s tokenima, strings_en i decisions, README s § Odlučeno). Tekst u igri na engleskom.
```

## Povezano

- [[plan-fix-tel-10]] § 10b, g4 · [[plan-build-21]] (P1, P10) · [[camp-v3-cd-brief]]
- [[04-experience/_index|← Iskustvo]]
