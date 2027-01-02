---
type: produkcija
status: zatvoreno
milestone: M8
tags: [ui-redesign, ugradnja, garderoba, wardrobe, trail, plan-koda]
povezano:
  - plan-ugradnje
  - garderoba
  - shop-looks
  - u4-journal
ai_sažetak: "Plan koda za redizajn Garderobe (varijanta A iz mockupa): WardrobeSheet preko cijelog ekrana, meni kategorija iz U2 (LooksRail bez filtera), bina LookStagePip / mini-run / stranica Journala, mreža samo tvojih stvari s tap = obuci odmah, Trail kao redovi s prekidačem (šav set_worn iz U2 + GameState.set_trail_enabled iz trail-decor-v2); kreće tek kad U2, Mochi i trail-decor-v2 uđu u integraciju."
---

# Garderoba — plan koda

> **Urađeno 2027-01-01** (grana `claude/wardrobe-redesign`) — izvještaj, odstupanja od ovog plana i rezultati testova su u
> [[04-experience/ui-redesign/ugradnja/garderoba|ugradnja/garderoba]]. Koordinator je izabrao
> varijantu A, bez dugmeta Close, bez „All off" i bez ulaza iz Campa. Ovaj plan ostaje kao zapis namjere.

Roditelj: [[04-experience/ui-redesign/plan-ugradnje|plan ugradnje]] · dizajn: [[04-experience/ui-redesign/garderoba|garderoba]] · mockup: `design/ui-redesign/wardrobe/`.

Ovaj plan važi za **varijantu A** ([[garderoba]] § 2). Ako vlasnik izabere B, mijenja se samo § 3.4
(mreža → traka sličica + dugme Wear); ostalo ostaje.

## 0. Preduslovi (redom)

| Grana | Šta Garderoba treba iz nje |
|---|---|
| `claude/remove-mochi` (`a0ae7af`, `d4e0040`) | Ormar bez pilula Pip/Mochi, `guide_hub` bez `wardrobe_mochi`, novi `wardrobe_shop_link_smoke` |
| `claude/u2-looks-finish` (`6091236`) | `LooksRail` (pilule po slotu, tačka NEW, stiskanje), `UiShopLooks` (boje slotova, `section_title`, `is_worn`, `MULTI_WEAR_SLOTS`), `LookStagePip`, `ShopLookCard` / `ShopLookWindow`, `ShopPageLooks.select_category()` i `set_worn()` |
| `claude/trail-decor-v2` (još nema commitova na `ff0b5d7`) | `GameState.set_trail_enabled(id, on)`, lista uključenih ukrasa u saveu + migracija iz jednog `trail` slota, nasumično postavljanje u runu, ukras koji je izašao iz Shopa i dalje „tvoj" |

Garderoba se gradi tek kad su sve tri u integraciji: inače bi dirala iste fajlove kao one
(`wardrobe_sheet.gd`, `ui_wardrobe.gd`, `item_preview.gd`, `guide_hub.gd`).

## 1. Šta se ne mijenja

- Ulazi: dugme na polju sezone (`FieldWardrobeButton`, `main_menu._open_wardrobe()`) i link
  „Wardrobe" iz Shop Looksa (`shop_page_looks._on_wardrobe_link` → `main_menu.open_wardrobe_from_shop()`).
- `cosmetics.json`: slotovi, stavke, `new_since`. `Cosmetics.wardrobe_seen` / `mark_wardrobe_seen()` (NEW).
- Signal `shop_requested(slot_id, item_id)` prema Shopu.

## 2. Fajlovi

| Fajl | Promjena |
|---|---|
| `game/scripts/ui/wardrobe_sheet.gd` | Prepisati (danas 1003 reda). Struktura iz § 3 |
| `game/scripts/visual/ui_wardrobe.gd` | Nove mjere (§ 4); izbaciti `SHEET_H` 1326, 4 kolone, `CARD_*` 240×272 i Close 1032×132 |
| `game/scripts/ui/item_card.gd` | Obrisati ako `ShopLookCard` pokrije karticu Ormara (§ 3.4); inače svesti na 3 kolone + dugme Wear/Wearing |
| `game/scripts/ui/item_preview.gd` | Ostaje za male izloge (Meadow / Album na kartici) dok U2-b ne da mini-run |
| `game/scripts/ui/shop/looks_rail.gd` (U2) | Dodati `show_filter := false` (Ormar nema filter) i broj na pilulici (Trail: „3"); ništa drugo |
| `game/scripts/visual/ui_shop_looks.gd` (U2) | Napuniti `MULTI_WEAR_SLOTS = ["trail"]` kad stigne trail-decor-v2 (to je posao te grane, Ormar ga samo čita) |
| `game/scripts/ui/main_menu.gd` | Ormar je modal preko cijelog ekrana: dok je otvoren, donja traka i swipe huba se ne diraju (zatvara se X / povlačenje / tap pored / Back). To zatvara Q-04 |
| `game/scripts/ui/back_nav.gd` | Back zatvara Ormar (kao do sada); provjeriti da Back na Shop linku vrati u Shop Looks |
| `game/scripts/ui/guide/guide_hub.gd` | Vodič `home_looks` ostaje; tekst „Tap one to wear it" umjesto snimanja na Close |
| `game/scripts/economy/cosmetics.gd` | Bez promjene modela, ako trail-decor-v2 već drži listu uključenih ukrasa. Ormar zove `apply_wardrobe` po tapu, ne na zatvaranju |

## 3. Novi `WardrobeSheet`

### 3.1 Okvir

- Sheet od `top_inset` (status traka + 28 CSS ≈ 75 px) do dna **vidljivog** ekrana (`get_viewport_rect().size.y`).
  Nikad konstanta 1633 / 1920.
- Ispod je veo (kao `ShopSheet` U0a). Tap na veo zatvara.
- Ulazak je klizanje odozdo, 0,28 s, pa `ui_sheet_open`. Uz reduce motion je pretapanje.
- Zaglavlje 176 px:
  - ručka;
  - „Wardrobe" 70/900;
  - list + „Looks only — no effect on play" (Pillar 2);
  - X 112×112 (dodirna zona ≥ 132).

### 3.2 Meni kategorija

- `LooksRail` s `show_filter = false`. Kategorije su redom iz `cosmetics.json` (Pip, Meadow, Album, Trail).
- Prva otvorena kategorija je ona s NEW (`Cosmetics.is_new`), inače Pip. Isto pravilo ima U2 (`select_category`).
- Trail pilula pokazuje broj uključenih (mint krug 54 px).
- Kad se otvori sa Shop linka, otvara se kategorija iz koje je link došao.

### 3.3 Bina

Visina: `clamp(0,4 × visina sheeta, 560, sheet − zaglavlje − meni − 1,55 reda kartica)`.
Ista formula je u mockupu, `wardrobe.js` `render()`.

| Kategorija | Bina |
|---|---|
| Pip | `LookStagePip` (U2) s obučenim skinom: `stage_idle`, tap na Pipa daje potpis skina. Poslije Wear: `hop()` |
| Meadow | mini-run iz U2-b (dok ga nema: `ItemPreview.SIZE_STAGE` sa sezonom igrača). Ime nijanse sa swatchom dolje lijevo; „Hold to compare" (drži = bez nijanse) dolje desno |
| Album | stranica Journala (U4): papir `grain_<okvir>`, uglovi `corner_<k>`, 3×3 ćelije s cvjetovima igrača; natpis okvira gore desno (ne preko knjige) |
| Trail | mini-run s **uključenim** ukrasima; spawn iz trail-decor-v2 s listom igrača. Gore lijevo čip „N on" + do 3 sličice; prazno: „No decor on" |

Čip „✓ Wearing" gore lijevo (breskva). NEW čip ide pored njega dok se stavka ne pogleda.

### 3.4 Mreža (Pip, Meadow, Album)

- **Samo stvari koje imaš** + uvijek default slota (Classic Pip, Season colors, Plain Album).
  Nema zaključanih kartica.
- 3 kolone, razmak 24, kartica ≈ 320 × 520.
  - Izlog u luku 277 visok.
  - Ime 37/900, do 2 reda, bez skraćivanja; visina uvijek 2 reda.
  - Dugme 75 px: „Wear" (breskva) / „✓ Wearing" (blijedo).
  - Prvo pogledati `ShopLookCard` (U2): ako već crta stanja yours/worn, koristiti ga s `wardrobe_mode` (bez cijene i opisa).
- **Tap na karticu = obuci odmah:**
  - `apply_wardrobe` sa svim slotovima, isto kao `ShopPageLooks._apply`;
  - zvuk `wear`, bina `hop()`;
  - toast iz `cosmetics.json` (`Pip wears {title}`).
  - Nema „pending" stanja ni snimanja na zatvaranju.
- Kartica „+N more in the Shop" na kraju mreže. Ako imaš samo default, kartica je široka (2 kolone) i pokazuje 3 izloga.
  - Tap → `shop_requested(slot, "")` → Shop Looks, ta kategorija.
- Dodir: na puštanje (HubPressable / TouchScroller). Pomak > TAP_SLOP poništava tap.

### 3.5 Trail — redovi s prekidačem

- Red 1032 × 176:
  - sličica ukrasa 155 na nebu i travi;
  - ime 40/900;
  - stanje 30/800: „On · shows in runs" (mint) ili „Off";
  - prekidač desno.
- Prekidač je isti kao u Settingsu (`ui_settings.gd`: `TOGGLE` 168×96, `KNOB_D` 76, ON mint `#A8E6CF`, OFF `#E3DCD3`, 0,15 s).
  - Zvuk `ui_toggle_on` / `ui_toggle_off`.
  - Zove `ShopPageLooks.set_worn(id, on)`, isti šav kao Looks, pa je logika na jednom mjestu.
- Naslov sekcije: „Your trail decor" + čip „N of M on".
  - Pilula, čip na bini i čip naslova mijenjaju se istim signalom (`flow.changed` / `cosmetics_changed`).
- ~~Ukras koji je izašao iz Shopa (npr. Mushroom Rings): red ostaje, uz „… · no longer sold, still yours".~~
  **Promijenjeno 2027-01-01 (Trail v2):** Mushroom Rings i Bunting Flags su izbačeni iz kataloga
  (`cosmetics.json` → `retired`) i vraćaju se u coine pri učitavanju savea, uz poruku na Homeu (Pillar 2:
  igrač dobije pun iznos). Ormar ih zato ne vidi, pa nema ni tog natpisa. Na kraju je red „N more in the Shop ·
  New decor arrives with the seasons". On broji i sezonske ukrase zaključane sezone, jer ih Shop › Looks
  pokazuje s „Unlock … first.".
- Napomena ispod: „Runs show the ones that are on, in random order beside the lane."

### 3.6 Prazno stanje

- Novi igrač ima samo default.
- Pip: široka kartica „8 Pip looks in the Shop · Looks you get there show up here · See them ›".
- Trail: „No decor on" na bini + ista kartica za ukrase.

## 4. Mjere (`UiWardrobe`)

Mockup je u CSS px; igra = CSS × 2,667 (telefon 405 → 1080).

| Element | CSS | Igra |
|---|---|---|
| Vrh sheeta | 28 | 75 |
| Zaglavlje | 66 | 176 |
| Pilula (visina / ikona / font) | 40 / 26 / 14 | 107 / 69 / 37 |
| Bina (min / radijus / okvir) | 210 / 24 / 3 | 560 / 64 / 8 |
| Kartica (kolone / razmak / izlog / dugme) | 3 / 9 / 104 / 28 | 3 / 24 / 277 / 75 |
| Trail red / sličica | 66 / 58 | 176 / 155 |
| Prekidač | 62 × 36 | 168 × 96 (kao Settings) |

## 5. Testovi

**GUT:**

- `test_wardrobe_tabs.gd`: zamijeniti testom pravila prve kategorije: NEW → ta kategorija, inače Pip, sa Shop linka → kategorija linka.
- `test_wardrobe_close_save.gd`: postaje `test_wardrobe_tap_wear.gd`.
  - Tap obuče odmah i snimi.
  - Zatvaranje ne mijenja ništa.
  - Prelazak taba dok je Ormar otvoren je nemoguć (modal).
- Novi `test_wardrobe_trail_toggle.gd`:
  - prekidač → `set_trail_enabled`;
  - broj „N on" je isti na pilulici, bini i naslovu;
  - ukras koji je izašao iz Shopa se može uključiti i isključiti;
  - stari save s jednim `trail` → jedan uključen (migracija je test trail-decor-v2; ovdje samo čitanje).
- `test_game_state_cosmetics.gd`: bez promjena, osim ako Ormar ne doda API.

**Smokeovi** (`-Workers 1`, izolovan APPDATA):

- `wardrobe_smoke`: svaka kategorija, tap = Wear, toast, `hop`, Trail prekidač, prazno stanje (novi save).
- `wardrobe_demo_catalog`: sve stavke vlasništvo → mreža sa 3 kolone bez reza imena (`text_clip_audit_smoke` na Ormaru).
- `wardrobe_shop_link_smoke` (Mochi grana): „+N more" → Shop Looks, ista kategorija; nazad Back.
- `looks_wardrobe_q04_smoke` (U2): Ormar više ne može ostati otvoren preko drugog taba.
- `touch_scroll_smoke`: skrol mreže i Trail redova pravim `InputEventScreenTouch`; prekidač se ne okida pri skrolu.
- Raspored: `scripts/screen-matrix.ps1` na 6 omjera. Mreža mora pokazati ≥ 1,5 reda i na 16:9.
- FPS: A/B sa starim Ormarom; `LookStagePip` i mini-run su već mjereni u U2. Ormar ne smije dodati više od 1 ms po frejmu.

## 6. Redoslijed rada

1. `UiWardrobe` mjere + okvir sheeta (modal, veo, X), bez sadržaja; smoke otvori / zatvori.
2. Meni (`LooksRail` bez filtera) + prazna bina po kategoriji.
3. Mreža + tap = Wear, toast i `hop`; GUT `test_wardrobe_tap_wear`.
4. Bine: Pip (`LookStagePip`), Album (Journal stranica), Meadow (ItemPreview → mini-run kad stigne).
5. Trail redovi + prekidači + brojač; GUT `test_wardrobe_trail_toggle`.
6. Prazno stanje + „+N more" → Shop.
7. Screen-matrix, touch, FPS A/B, `release-check.ps1` u sklopu sljedećeg builda.
