---
type: mehanika
status: aktivan
milestone: M8
tags: [kozmetika, trail, run, sezone, save, sljedeci-build]
povezano:
  - scope-i-granice
  - kozmetika-paket-3
  - design-pillars
  - CHECKPOINT
ai_sažetak: "Trail v2 (vlasnik, 31. 12.): igrač uključuje više ukrasa uz stazu odjednom, a run ih vrti nasumično iz vreće (bez ponavljanja, nikad isti dvaput zaredom); 8 sezonskih ukrasa (po jedan za svaku sezonu, vide se samo u runu svoje sezone, 2 000 coina, kupuju se kad je sezona otključana); izlaze Mushroom Rings i Bunting Flags uz pun povrat coina jednom i kratku poruku na Homeu; API za Looks i Garderobu: GameState.set_trail_enabled / get_enabled_trail_ids / trail_enabled_changed."
---

# Ukrasi uz stazu v2 (Trail)

> **Zahtjev vlasnika (31. 12.):** „U trailu da se svi mogu postaviti, i neki algoritam koji će ih po randomiziranom redoslijedu postavljati.“ · „Neke izbaci (ovaj mushroom), dodaj neke prilagođene sezonama, npr. ledena sezona → santa leda.“
> **Scope:** master `b1a4519` ([[scope-i-granice]], sljedeći build). Grana `claude/trail-decor-v2` od `ff0b5d7`.
> **Stari spec:** [[kozmetika-paket-3]] (build 24, § 4 pravila ekrana). Pravila ekrana se ne mijenjaju.

## 1. Ukratko

- Igrač može **uključiti više ukrasa** odjednom (svaki ima svoj prekidač On / Off).
- Run ih postavlja **nasumičnim redom iz vreće**: svaki dođe jednom dok se ne prođu svi, pa nova vreća. Isti ukras nikad ne dolazi dvaput zaredom, ni preko granice vreće.
- **Razmak i ekran su isti kao danas:** najviše jedan ukras na ekranu; prvi poslije 1 600–2 400 px puta, pa svakih 2 800–4 400 px; uz desni rub (kod ljevaka uz lijevi).
- **8 sezonskih ukrasa**, po jedan za svaku sezonu. Sezonski se vidi samo u runu svoje sezone. Opšti se vide svugdje.
- **Izlaze 2 ukrasa:** Mushroom Rings i Bunting Flags. Ko ih je kupio dobija **pun povrat coina** (jednom) i kratku poruku na Homeu.
- Samo izgled: bez sudara, bez nagrade, bez bonusa (Pillar 2).

## 2. Odluke

| # | Odluka | Zašto |
|---|---|---|
| T1 | Izlaze **Mushroom Rings** (vlasnik) i **Bunting Flags** | Bunting je najtanji crtež: tanki stubovi i sitne zastavice. Na 4 tamne sezone (Lantern Meadow, Moonlit Warren, Starfall Glade, Ember Fen) zastavice se gube, a pored trake napretka izgleda kao prazan okvir. Motiv je i najopštiji („zabava“), bez veze sa sezonom. Ostala 4 (luk, fenjeri, vjetrenjača, kristal) imaju jasan obris na svakom tlu. |
| T2 | Sezonski ukras košta **2 000 coina** i kupuje se u Shopu kao i ostali | Ista ekonomija kao paket 3 (1 500–4 000). Bez reklame, bez pravog novca. |
| T3 | Sezonski ukras se kupuje tek kad je **sezona otključana** (`is_season_playable`) | Niko ne plaća stvar koju ne može vidjeti. Za plaćene sezone (Moonlit, Coral, Starfall, Ember) ukras kupuje samo vlasnik sezone. |
| T4 | **Kupovina uključi** novi ukras uz ostale | Igrač odmah vidi šta je kupio, a ništa mu se ne gasi. |
| T5 | Stara Garderoba (jedan izbor po slotu) **zamjenjuje** sve uključene jednim | Dok se Garderoba ne redizajnira, prikaz i stanje se slažu. Looks i nova Garderoba koriste prekidač. |
| T6 | Povrat ide jednom, u istom snimanju savea kao brisanje stvari | Fajl nikad nema i coine i stvar. |
| T7 | Izbačeni uključeni ukras se samo skine | Ostali uključeni ostaju. Ako drugih nema, run je bez ukrasa (kao „No decor“). |

## 3. Save i migracija

| Ključ | Tip | Značenje |
|---|---|---|
| `trail_enabled` | niz id-jeva | uključeni ukrasi, redom kako su uključeni. **Novi, opcionalan.** |
| `cosmetic_refunds` | {id: coini} | izbačene stvari koje su već vraćene (zaštita od dvostrukog povrata) |
| `cosmetic_refund_notice` | {titles, coins} | poruka koja još nije pokazana na Homeu |
| `equipped_cosmetics.trail` | id | i dalje se piše: zadnji uključeni (stari build čita samo ovo) |

- **Migracija:** save bez `trail_enabled` → jedini uključeni je stari `equipped_cosmetics.trail` (ako ga igrač ima). `SAVE_VERSION` se ne mijenja.
- **Izbacivanje** (`cosmetics.json` → `"retired"`): poslije učitavanja svaka izbačena stvar koju igrač ima:
  1. izlazi iz `owned`, `trail_enabled` i `equipped`;
  2. igrač dobija `refund` coina (izvor `refund`, u analitici `e_other`);
  3. id ide u `cosmetic_refunds`, a naslov i coini u poruku;
  4. save se snimi odmah.
- **Rezerva (.tmp / .bak):** ako je živi fajl nečitljiv, učitava se rezerva; povrat se snimi odmah, a rezerva **ne prepisuje** taj novi save (#486 — prije je originalni tekst rezerve pregazio povrat, pa bi se isplatio opet).
- **Save iz novije verzije:** ne piše se nikad, pa je povrat samo u memoriji te sesije (ni coini ni brisanje ne idu na disk).
- **Poruka:** Home (`refresh_for_meta_hub`, i otvaranje polja — `sync_field_backdrop`) pita `GameState.poll_trail_refund_notice()` i pokaže toast iznad polja jednom: „Mushroom Rings: +2,500 coins back“ (jedan ukras) ili „2 trail looks: +5,000 coins back“ (oba). Kratko jer toast pilula nema max širinu (test: `PopupToast.pill_width` ≤ 1000 px).

## 4. API (za Looks i Garderobu)

| Funkcija | Šta |
|---|---|
| `GameState.set_trail_enabled(id, on) -> bool` | prekidač jednog ukrasa; `false` = ništa se nije promijenilo (nije tvoj, nije Trail, već je tako). Snima „uskoro“ (F3). |
| `GameState.get_enabled_trail_ids() -> Array[String]` | uključeni, redom uključivanja |
| `GameState.is_trail_enabled(id) -> bool` | |
| `GameState.trail_enabled_changed(ids)` | signal poslije svake promjene; uz njega ide i stari `cosmetics_changed(["trail"])` |
| `GameState.trail_season_of(id) -> String` | sezona ukrasa (`""` = opšti) |
| `GameState.cosmetic_locked_reason(id) -> String` | `""` ili „Unlock Frost Orchard first.“ (sezona zaključana). Looks ga pokaže umjesto cijene; kupovina vrati isti tekst i ne troši coine (review N-70). |
| `GameState.is_cosmetic_for_sale(id) -> bool` | prodaje se za coine, nije tvoja, nije zaključana (coine ne gleda) |
| `GameState.get_cosmetic_shop_entries()` | svaki unos ima i `locked` (isti tekst kao gore) |
| `CosmeticCatalog.is_multi_slot(slot)` | `true` za Trail (`"multi": true` u `cosmetics.json`) |

- Looks (U2, `claude/u2-looks-finish`) već ima šav: `UiShopLooks.MULTI_WEAR_SLOTS` / `is_worn()` / `ShopPageLooks.set_worn()`. Treba samo `MULTI_WEAR_SLOTS = ["trail"]` (ili `CosmeticCatalog.is_multi_slot`).
- Stari API radi kao prije: `get_equipped_cosmetic("trail")` = zadnji uključeni, `is_cosmetic_equipped(id)` = uključen, `equip_cosmetic(id)` = uključi, `unequip_cosmetic("trail")` = ugasi sve.

## 5. Raspored u runu (vreća)

- Na startu runa: uključeni ukrasi → filter sezone (opšti + ukrasi sezone runa) → teksture se učitaju **odmah** (ništa se ne učitava za vrijeme runa).
- `TrailDecorBag`: promiješaj sve id-jeve (Fisher–Yates, svoj RNG), vadi jedan po jedan. Kad je vreća prazna, nova. Ako bi prvi iz nove vreće bio isti kao zadnji, zamijeni ga drugim.
- Jedan ukras = uvijek on. Nula = nema ukrasa.
- Sjeme RNG-a je ponovljivo (`setup(..., rng_seed)`) za testove; u igri nasumično.
- Ljevak, pauza, Reduce motion: isto kao paket 3 (mirna poza, bez `_process` kad je mirno).

## 6. Sezonski ukrasi

| Sezona | Id | Naslov | Pokret | Zašto baš to |
|---|---|---|---|---|
| Country Bloom | `trail_scarecrow` | Meadow Scarecrows | njiše se | pašnjak; ne liči na balu ni ogradu (prepreke) |
| Frost Orchard | `trail_iceberg` | Little Icebergs | odsjaj | santa leda (vlasnik); šiljati vrhovi, ne kocka kao „Blok leda“ |
| Lantern Meadow | `trail_firefly_jar` | Firefly Jars | odsjaj | svici iz motiva sezone; ne liči na stub s fenjerom |
| Amber Canopy | `trail_acorn_house` | Acorn Birdhouses | bez | šuma i žir; ne liči na deblo ni panj |
| Moonlit Warren | `trail_moon_chimes` | Moon Chimes | njiše se | mjesec iz motiva sezone |
| Coral Tide Garden | `trail_lighthouse` | Tiny Lighthouses | odsjaj | obala; ne liči na stijenu ni koralj |
| Starfall Glade | `trail_star_pinwheel` | Star Pinwheels | okreće se | zvijezde i meteori |
| Ember Fen | `trail_ember_brazier` | Ember Braziers | treperi | vatreno (koordinator); ne liči na panj koji tinja |

Svi u stilu paketa 3: okvir ≤ 150 × 220, tinta `#2D3436`, mirne boje, ništa zlatno ni žuto kao coin, jedan pokretni dio. Art pravi `scripts/art/trail_decor_gen.py`.

## 7. Testovi i mjerenje

- GUT `test_trail_decor_v2.gd` (21): migracija, povrat tačno jednom, prekidač i signal, kupovina, stara Garderoba, vreća (svaki jednom po vreći, nikad zaredom ni preko granice vreće, ponovljivo sa sjemenom, nasumičan prvi), filter sezone, ljevak, Reduce motion, širina poruke.
- GUT `test_trail_decor_refund_load.gd` (6, review N-69): pravi fajl na disku → `load_player_save`: dva učitavanja, id već u `cosmetic_refunds`, rezerva `.tmp` i `.bak` (#486), save iz novije verzije (povrat samo u memoriji), migracija s diska.
- GUT `test_trail_decor_catalog.gd` i `test_trail_decor_spawn.gd`: novi katalog (4 opšta + 8 sezonskih); svi ukrasi prolaze provjere okvira, trake i mirne poze.
- Smoke `run_trail_decor_smoke`: 5 uključenih u pravom runu Country Bloom → 8 ukrasa za 53 s runa, dvije pune vreće, bez ponavljanja, Icebergs se ne pojavi.
- Smoke `trail_refund_notice_smoke`: stari save s diska → +5 000 coina; Home sa zatvorenim poljem čeka, otvaranje polja pokaže „2 trail looks: +5,000 coins back“ jednom.
- Mutacije: bez provjere `cosmetic_refunds`, bez ispravke #486 i bez zamjene na granici vreće testovi padaju.

### FPS (headless CPU, `trail_decor_v2_bench.gd`, run Country Bloom, ukras na ekranu 99 % vremena, 3 kruga A B C)

| Slučaj | Obrada frejma, medijan krugova | `setup()` na startu runa |
|---|---|---|
| A bez ukrasa | 3,59 ms | 0,06 ms |
| B jedan (kao build 24) | 2,58 ms | 4,7–9,7 ms |
| C svih 12 uključenih (5 u runu) | 2,42 ms | 17–44 ms |

- **C − B = −0,16 ms** → bez dodatnog rada po frejmu (razlika je šum dijeljene mašine). Po frejmu radi samo trenutni ukras, kao prije.
- **Start runa:** teksture svih ukrasa runa se učitaju jednom, u frejmu učitavanja run scene (taj frejm je ovdje 39–305 ms). Za 5 ukrasa to je ~+12–35 ms, samo na startu; u toku runa se ništa ne učitava.

[[06-production/_index|← Produkcija]]
