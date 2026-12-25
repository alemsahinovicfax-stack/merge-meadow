---
type: dizajn
status: draft
milestone: M8
tags: [dizajn, kozmetika, shop, ormar, run, claude-design, e2, build-25]
povezano:
  - dizajn-sljedeci-talas
  - cd-brief-kozmetika-3
  - cd-brief-kozmetika-2
  - odluke-za-vlasnika
  - design-pillars
ai_sažetak: "Detaljan spec za kozmetiku paket 3 (E2, stavka 12 iz dizajn-sljedeci-talas § 12): novi slot `trail` — ukrasi pored staze u runu (6 stvari, 14 500 C), uvijek na desnom rubu, najviše jedan na ekranu, razmak po pređenom putu, bez sudara i nagrade; podaci u cosmetics.json + trail_decor.json, novi pregled `trail` u Shopu i Ormaru, testovi, FPS budžet i simulacija (uz build 23 i 24 prosječan igrač ga kupi za ~12 dana)."
---

# Kozmetika paket 3: ukrasi pored staze (E2)

> Spec za stavku 12 iz [[dizajn-sljedeci-talas]] § 12 (mini-spec § 12.2). Pitanje za vlasnika je Q15 ([[odluke-za-vlasnika]] D4), a preporuka je: dizajn sada, kod poslije paketa 2.
> Brief za Claude Design: [[cd-brief-kozmetika-3]].
> Bez koda dok vlasnik ne odobri. Prije koda: red u [[scope-i-granice]].
> **Kod (2026-12-25, vlasnik):** urađen na grani `claude/b24-cosmetics-3` — podplan, odstupanja i rezultati u [[kozmetika-3]].

## 0. Ukratko

| | |
|---|---|
| **Šta** | Novi slot **Trail**: mali ukras koji povremeno prođe pored staze u runu (luk od cvijeća, lampioni, vjetrenjača…). Samo izgled. |
| **Koliko** | 6 stvari, ukupno **14 500 C** |
| **Kad** | Dizajn sada (CD brief). Kod kad paket 2 izađe (build 25 ili kasnije). |
| **Pillar 2** | OK: samo coini, samo izgled, bez snage, tajmera ili „limited“. |
| **Veličina** | Kod: M (1–2 dana) · Art: CD paket (6 ukrasa, ikona slota, pregledi) |

## 1. Zašto

Simulacija ([[dizajn-sljedeci-talas]] § 11.7) računa s buildom 23 (dnevni zadaci, niz dana, Pipov poklon, Ember Fen kao 4. tema) i s preporučenim paketom build 24. Igrač tim redom kupi 4 teme, Sir Pipa i Merge Hint, paket 2, pa paket 3:

| | casual · 15 min dnevno | prosječan · 25 min | vješt · 40 min |
|---|---|---|---|
| paket 2 počinje → gotov (dan) | 170 → 201 (**30 dana**) | 94 → 112 (**18 dana**) | 36 → 40 (**5 dana**) |
| paket 3 počinje → gotov (dan) | 203 → 221 (**18 dana**) | 113 → 125 (**12 dana**) | 41 → 44 (**3 dana**) |

Simulacija: 12 putovanja po profilu, varijanta `b23_rec_one_p3` u `scripts/analytics/b24_economy_sim.py`.

- Poslije paketa 2 coini opet nemaju svrhu. Paket 3 je sljedeća stvar za kupiti, a trajaće još ~1,5–2,5 sedmice (casual i prosječan igrač).
- **Cijena ostaje 14 500 C**, niža po stvari od paketa 2. Ukras se vidi rjeđe od Pip skina (jednom u ~9 s, sa strane), pa vrijedi manje.
- Vješt igrač sve kupi za dane. To nijedna cijena ne rješava: dugoročno treba novi paket svakih par sedmica, a to je odluka za kasnije.

## 2. Šta igrač vidi

1. **Shop · Looks:** nova sekcija **Trail** ispod postojećih (sekcije dolaze iz slotova u `cosmetics.json`, pa je novi kod ovdje mali). Kartica je kao danas: pregled, cijena, kupovina u dva tapa, `Need N more coins`. Oznaka NEW dok igrač ne vidi karticu (`new_since`).
2. **Pregled (kartica i pozornica):** nova vrsta pregleda `trail`.
   - Staza runa aktivne sezone (isto kao pregled `meadow`), a desno ukras.
   - Na pozornici (1032 × 300) su dva ukrasa na razmaku, kao u runu.
   - Tap na pregled pusti animaciju ukrasa jednom (najviše 1,5 s), kao potpis skina. Ne kupuje i ne oprema.
3. **Ormar:** četvrti tab **Trail**, sa svojom ikonom.
   - Kad ništa nije izabrano, piše `No decor`.
   - Poruka poslije izbora: `Runs show Paper Lanterns`.
   - Nekupljene stvari su pod velom i vode u Shop, kao danas.
   - Četiri taba staju u širinu pozornice: ~957 px od 1032 (`UiWardrobe.tabs_fill`), ali to treba provjeriti stvarnim tekstom.
4. **Run:** povremeno, uz desni rub ekrana, prođe izabrani ukras (§ 4).
5. **Reduce motion:** ukras se i dalje pojavi (to je dio scene), ali stoji mirno, bez animacije. U pregledu tap i dalje pusti animaciju, jer je to odgovor na radnju igrača (isto pravilo kao Q3 i paket 2).

## 3. Stvari

| id | Ime (EN) | Cijena | Opis (EN, ≤ 40) | Animacija u runu | Reduce motion |
|---|---|---|---|---|---|
| `trail_flower_arch` | Flower Arches | 1500 | `Little flower arches along the lane.` | nema (najjeftinija) | isto |
| `trail_paper_lanterns` | Paper Lanterns | 2000 | `Paper lanterns sway beside the run.` | njihanje ±4°, 2 s, petlja | mirno |
| `trail_windmill` | Little Windmills | 2000 | `Tiny windmills spin as you pass.` | krila: 1 krug u 3 s | krila stoje |
| `trail_mushroom_ring` | Mushroom Rings | 2500 | `Fairy rings of spotted mushrooms.` | nema | isto |
| `trail_bunting` | Bunting Flags | 2500 | `Festive flags cheer you along.` | zastavice ±6°, 1,2 s, svaka s pomakom faze | mirno |
| `trail_crystal_post` | Crystal Posts | 4000 | `Glowing crystals mark the way.` | odsjaj (zvjezdica 0 → 1 → 0) svake 2 s | odsjaj stoji ugašen |

- Zbir je **14 500 C**. CD smije predložiti druga imena i sitne zamjene ideje (vlasnik odobrava).
- **Jedan crtež po ukrasu, za svih 8 sezona.** Ukras nosi svoje boje (to je ono što igrač kupuje) i mora se vidjeti na tlu svih 8 sezona. Nema 8 nijansi po ukrasu, pa ima 6 crteža umjesto 48.

## 4. Pravila u runu

| Pravilo | Vrijednost | Zašto |
|---|---|---|
| Strana | **samo desni rub**, centar x = 995 (baza 1080) | lijevo je traka napretka (`UiRun.RAIL_RECT` x 24–140). Ako dođe mod za ljevake (K11), ukras ide na suprotnu stranu od trake |
| Okvir | najviše **150 × 220 px**, stopa na dnu; cijeli okvir u x 918–1072 | staza 2 završava na x 910 (`UiRun.lane_rect(2)`) |
| Razmak | po pređenom putu: prvi poslije **1600–2400 px** skrola, pa svakih **2800–4400 px** (na 400 px/s to je ~4–6 s, pa ~7–11 s) | razmak vezan za put izgleda kao da ukras stoji na tlu; u bržem Endlessu prolazi brže, kao i ograda |
| Na ekranu | **najviše jedan** | dekor, ne gužva |
| Kretanje | isto kao sloj „Near“ sezone (brzina 1,0 s tlom) | stoji na tlu |
| Sloj | iznad `Background` (tlo, staze, ograda sezone), ispod `World` (prepreke, pickupi, grm) i Pipa | nikad ne prekriva ništa što se skuplja ili izbjegava |
| Sudar i nagrada | **nema** (bez `Area2D`, bez kolizije, ne broji se nigdje) | samo izgled |
| Sjena | mala elipsa ispod stope (iz crteža, ne shader) | da ne lebdi |
| Pauza, Revive, kraj runa | staje sa skrolom; ne pojavljuje se na loot ekranu | isto kao tlo |
| Prvi run tutorijala | da (ako je opremljen; novi igrač ga ionako nema) | bez izuzetaka u kodu |
| Ništa izabrano | ništa se ne crta (default) | |

**Čitljivost (mora):**
- ukras nikad ne liči na pickup (sjeme, coin, grm), na prepreku sezone ni na zlatni grm iz builda 24;
- boje su mirnije od pickupa, a odsjaj kristala je manji i rjeđi od sjaja coina;
- nema teksta ni brojeva.

## 5. Podaci

**`game/data/cosmetics/cosmetics.json`:**
- `catalog_version` ide na 2;
- novi slot:

```json
{
  "id": "trail",
  "title": "Trail",
  "icon": "res://assets/ui/wardrobe/slot_trail.svg",
  "order": 40,
  "preview": "trail",
  "preview_args": {"scene": "run"},
  "applies_to": ["run", "shop"],
  "allow_default": true,
  "default_title": "No decor",
  "toast": "Runs show {title}",
  "empty_text": "Trail decor comes from the Shop."
}
```

- `preview_kinds` dobija `"trail": {"args": ["scene"], "look": ["decor"]}`;
- 6 stvari, npr. `{"id": "trail_windmill", "slot": "trail", "title": "Little Windmills", "description": "Tiny windmills spin as you pass.", "coin_cost": 2000, "source": "shop", "order": 30, "new_since": <catalog_version>, "look": {"decor": "windmill"}}`.

**Novi `game/data/cosmetics/trail_decor.json`** — crtež i pokret po ukrasu (dizajn mijenja ovaj fajl, a ne kod):

```json
{
  "windmill": {
    "base": "res://assets/run/trail/windmill_base.svg",
    "part": "res://assets/run/trail/windmill_blades.svg",
    "part_pivot": [75, 70],
    "anim": "spin", "period": 3.0,
    "size": [150, 220], "foot": [75, 214]
  }
}
```

- `anim`: `none` | `sway` (cijeli ukras oko stope) | `spin` (dio oko `part_pivot`) | `flutter` (dio, ±stepeni) | `glint` (zvjezdica, skala).
- `amp` (stepeni) i `period` (s) za pokret.
- Najviše **jedan pokretni dio** po ukrasu.

**Asseti:**
- novi folder `game/assets/run/trail/`; SVG u stvarnoj veličini (viewBox = `size`), po CLAUDE.md:
  - `godot-import.ps1` i commit `*.import`;
  - u kodu `load()` s rezervom za `null` (ukras se tada ne crta);
  - nikad `FileAccess` na `res://`.
- `game/assets/ui/wardrobe/slot_trail.svg`, ikona slota kao `slot_meadow.svg`.

## 6. Kod (za agenta, build 25+)

| Fajl | Izmjena |
|---|---|
| `game/scripts/monetization/cosmetic_catalog.gd` | `SLOT_TRAIL := "trail"`, `get_trail_decor(item_id) -> Dictionary` (čita `trail_decor.json` jednom) |
| `game/scripts/run/run_trail_decor.gd` (novo) | `Node2D`: drži 0–1 ukras; `add_scroll(distance)` iz istog mjesta kao `background.add_scroll` (`run_controller.gd:1131`); razmak iz vlastitog `RandomNumberGenerator` (test ga seeduje); `Sprite2D` za osnovu + najviše jedan `Sprite2D` za pokretni dio; pokret u `_process` samo dok je ukras na ekranu i Reduce motion je isključen |
| `game/scenes/run/run_scene.tscn` | novi čvor `TrailDecor` (Node2D) između `Background` i `World` |
| `game/scripts/run/run_controller.gd` | pri startu: `GameState.get_equipped_cosmetic("trail")` → `TrailDecor.setup(...)`; uz `background.add_scroll(speed * delta)` i `TrailDecor.add_scroll(speed * delta)` |
| `game/scripts/ui/item_preview.gd` | `kind == "trail"`: `_draw_meadow` bez Pipa + ukras desno (thumb: 1, stage: 2); tap → `hop()` pusti pokret jednom |
| `game/scripts/visual/ui_wardrobe.gd` | `PREVIEW_KINDS` dobija `"trail"` |
| Shop, Ormar | bez posebnog koda: sekcija i tab dolaze iz `CosmeticCatalog.slots()` (`shop_screen.gd:197`, `wardrobe_sheet.gd:405`) |

**Save:** ništa novo. `cosmetics.equipped["trail"]` i `owned` već postoje po slotu; stari save bez ključa = ništa izabrano.

**Analitika:** ništa novo. Kupovina izgleda ide kroz postojeći put kupovine kozmetike; u v2 `summary` coini potrošeni u Shopu već se broje.

## 7. Testovi

- **GUT `test_trail_decor_catalog`:**
  - slot `trail` ima pregled `trail` i `applies_to` [run, shop];
  - 6 stvari, zbir cijena 14 500, opisi ≤ 40 znakova;
  - svaki `look.decor` postoji u `trail_decor.json`;
  - svaki asset prolazi `ResourceLoader.exists`;
  - `anim` je iz dozvoljene liste.
- **GUT `test_trail_decor_spawn`** (seedano):
  - prvi ukras na 1600–2400 px, pa razmak 2800–4400 px;
  - nikad dva na ekranu;
  - okvir nikad ne siječe `UiRun.lane_rect(0..2)` ni `UiRun.RAIL_RECT`;
  - ništa izabrano → nijedan ukras;
  - Reduce motion → pokretni dio stoji.
- **Smoke `run_trail_decor_smoke`** (pravi run, APPDATA kopija):
  - s izabranim ukrasom ukras se pojavi u roku od 8 s skrola;
  - desno je, ispod svih čvorova u `World`;
  - pauza ga zaustavi;
  - Endless i level oba rade.
- **Postojeći, moraju ostati zeleni:**
  - `wardrobe_smoke` (4 taba, tab Trail, `No decor`, poruka);
  - Shop Looks smoke (sekcija Trail, kupovina u dva tapa, `Need N more coins`);
  - `text_clip_audit_smoke` (novi tekstovi);
  - `scripts/screen-matrix.ps1` (6 omjera);
  - `scripts/release-check.ps1` (asseti u exportu).
- **FPS:** `game/scripts/dev/run_perf_bench.gd` A/B (bez ukrasa / sa svakim od 6), granica **≤ +0,3 ms medijan**. Pokretni dio je jedan `Sprite2D`, pa se očekuje ~0.

## 8. Rizici

| Rizik | Šta radimo |
|---|---|
| Gužva uz desni rub (ograda, busenje i cvijeće sezone u sloju „Near“) | CD pokaže svih 6 ukrasa na svih 8 sezona. Ako je gužva, pravilo je „ukras stoji ispred ograde, a ne između stubova“, bez brisanja dekora sezone |
| Ukras odvlači pažnju od prepreka | samo desni rub, mirnije boje, najviše jedan na ekranu; provjera na playtestu |
| Tablet (trake sa strane) | ukras je u bazi 1080 kao i sve ostalo, pa se vidi isto |
| Mod za ljevake (K11) | strana se veže za stranu trake, ne za „desno“ |

## 9. Redoslijed

1. Vlasnik odobri Q15 i imena / cijene iz § 3.
2. CD paket po [[cd-brief-kozmetika-3]] (može odmah, paralelno s paketom 2).
3. Kod i testovi (M), kad paket 2 izađe. Prije koda: red u [[scope-i-granice]] i CD izvještaj s FPS mjerenjem svake animacije (pravilo projekta za CD pakete).

## Povezano

- [[dizajn-sljedeci-talas]] § 11.7, § 12 · [[cd-brief-kozmetika-3]] · [[cd-brief-kozmetika-2]] · [[odluke-za-vlasnika]] · [[design-pillars]]
- [[06-production/_index|← Produkcija]]
