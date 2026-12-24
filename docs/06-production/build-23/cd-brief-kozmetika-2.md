---
type: dizajn
status: draft
milestone: M8
tags: [dizajn, kozmetika, shop, ormar, pip, claude-design, build-24, h3]
povezano:
  - dizajn-sljedeci-talas
  - plan-build-22
  - muncher-premium-pip-cd-brief
  - wardrobe-cd-brief
ai_sažetak: "Claude Design brief za H3 (build 24): drugi paket izgleda za coine — 4 sezonska Pip skina (boje + 2 dodatka + potpis animacija, kao Blossom i Sky), Pip Gardener s vlastitim dijelovima (kao Sir Pip), 3 nijanse livade, 2 okvira Albuma; pregled u Shopu (H4) već postoji i samo se puni novim stvarima. Cilj je dugoročna svrha coina poslije tema (~dan 41–50), samo kozmetika, bez pravog novca."
---

# Kozmetika paket 2 (H3) — Claude Design brief

> Dio [[dizajn-sljedeci-talas]] § 8.2. Brief mora biti na `master` grani (push) prije slanja CD-u.

## 0. Kako koristiti ovaj fajl

| Ko | Šta čita | Zašto |
|---|---|---|
| **Claude Design** | cijeli fajl + fajlovi iz § 6 | šta se crta, šta je fiksno, isporuka |
| **Vlasnik** | § 1, § 3.1 (cijene) i § 8 | odobrenje imena i cijena, prompt |
| **Agent (build 24)** | § 3, § 7 | mapa „CD sloj → JSON + SVG“ |

## 1. Zašto

- Coini danas **nemaju dugoročnu svrhu**: prosječan igrač kupi sve tri teme oko 41.–50. dana (`docs/02-design/coin-ponude-simulacija.md`). Poslije toga coini rastu bez cilja.
- Katalog izgleda ima **6 stvari** (Pip Blossom 2500, Pip Sky 2000, Sir Pip 3000, Sunset Meadow 1000, Lavender Meadow 1200, Golden Album 800).
- Kozmetika je jedina potrošnja koja **nikad ne krši Pillar 2**: ne daje snagu, kupuje se samo coinima.
- Sistem je spreman za proširenje: nova stvar je jedan zapis u `game/data/cosmetics/cosmetics.json`, a novi skin jedan zapis u `game/data/pip/skins.json` (boje + dodaci + potpis animacija).

## 2. Pravila koja ostaju FIKSNA

| Pravilo | Vrijednost |
|---|---|
| Valuta | samo coini; nema pravog novca, paketa coina, popusta, tajmera ni „limited“ oznaka |
| Slotovi | postojeća tri: `pip_skin`, `meadow_bg`, `journal_frame` (bez novog slota u ovom paketu) |
| Pip rig | dijelovi u `game/assets/pip/parts/` crtani u klasičnim bojama; skin = 7 boja (`fur`, `fur_sh`, `fur_lt`, `ear_in`, `cheek`, `nose`, `iris`) + `overlays` + `signature_anim` |
| Sir Pip | ostaje jedini „premium“ skin s potpuno vlastitim dijelovima iz prvog paketa; Gardener je drugi |
| Shop | tab **Looks** (ulaz iz menija otvara Looks, build 22); kartica, cijena (`UiCoinPrice`), dva tapa, oblačić „Need N more coins“ |
| Ormar | pilule Pip / Mochi, pozornica 1032 × 300, kartice slotova; nekupljen skin pod velom vodi u Shop (build 21) |

## 3. Šta je novo

### 3.1 Stvari (prijedlog imena i cijena — vlasnik odobrava)

| # | id | Slot | Ime (EN) | Ideja | Cijena |
|---|---|---|---|---|---|
| 1 | `pip_frost` | pip_skin | Frost Pip | ledeno plavo-bijelo krzno, pleteni šal (dodatak 1), pahuljica na repu (dodatak 2); potpis: drhtaj pa „dah“ oblačić | 2500 |
| 2 | `pip_lantern` | pip_skin | Lantern Pip | toplo narandžasto-sumračno, svitac na vrhu uha, papirni lampion-rep; potpis: svitac oblijeće i sleti na nos | 2500 |
| 3 | `pip_acorn` | pip_skin | Acorn Pip | kesten-smeđe, list javora na glavi, rep žir; potpis: list padne, Pip ga uhvati | 2500 |
| 4 | `pip_honey` | pip_skin | Honey Pip | medeno-žuto, mala pčela na uhu, prugast rep; potpis: pčela kruži, Pip zuji (hop-hop) | 3000 |
| 5 | `pip_gardener` | pip_skin | Gardener Pip | **vlastiti dijelovi** kao Sir Pip: slamnati šešir s cvijetom, kecelja s džepom, kanta za zalijevanje u ruci; potpis: zalije cvijet koji iznikne | 6000 |
| 6 | `meadow_moon` | meadow_bg | Moonbeam Meadow | hladna plava nijansa runa | 1500 |
| 7 | `meadow_peach` | meadow_bg | Peach Haze | topla breskvasta | 1200 |
| 8 | `meadow_mint` | meadow_bg | Mint Morning | svijetla mint | 1200 |
| 9 | `journal_pressed` | journal_frame | Pressed Petals | okvir od prešanih latica na kremastom papiru | 1200 |
| 10 | `journal_night` | journal_frame | Night Sky | tamnoplavi okvir sa zvjezdanim tačkama (ne ★) | 1500 |

Zbir: **22 300 coina** — oko 20 dana prosječnog igrača poslije tema (~1100 coina dnevno na 25 min igre).

Skinovi 1–3 prate besplatne sezone (Frost Orchard, Lantern Meadow, Amber Canopy); Country Bloom već ima Blossom. Kupuju se bilo kad (bez uslova sezone).

### 3.2 Pregled u Shopu (H4 — već postoji, ne crta se novi)

- Kartica u Looks već ima pozornicu `ItemPreview` 984 × 300: skin na Pipu, nijansa livade na kadru runa, okvir na Album kartici (`game/scripts/ui/shop_cosmetic_card.gd`).
- Tap na Pipa na pozornici već pušta potpis animaciju skina pa pozu (`game/scripts/ui/item_preview.gd`, `_gui_input`). Novo dugme „Try“ ni sheet **ne trebaju**.
- Za ovaj paket to znači: svaki skin mora imati potpis animaciju koja izgleda dobro na toj pozornici (lik ~80 % visine, bez čestica preko ruba kartice), a svaka livada i okvir moraju se čitati na postojećem pregledu.

### 3.3 Oznaka NEW

`new_since` u katalogu već postoji. Stvari iz paketa 2 dobiju oznaku **NEW** na kartici u Shopu dok ih igrač prvi put ne vidi (postojeća `NotifyDot` na tabu Looks, build 22).

## 4. MORA / SMIJE / NE

**MORA:**
- svaki skin čitljiv u runu (pogled odozgo, ~96 px) i na traci napretka (mali Pip na kamenovima);
- dodaci (`overlays`) u istih 5 pogleda kao Blossom / Sky (front, three-quarter, side, back, top), samo gdje se vide;
- potpis animacija ≤ 1,5 s, isti format kao `sig_classic` u `game/data/pip/animations.json`;
- Gardener: dijelovi u svih 5 pogleda kao `game/assets/pip/parts_knight/`;
- svaki skin razlikovan od Classic Pipa u sivoj slici (krzno svjetlije / tamnije bar 15 %).

**SMIJE:** predložiti druga imena i boje u istoj temi; predložiti zamjenu jednog skina boljom idejom; predložiti statusni red u Ormaru („6 / 11 looks“).

**NE:** novi slot; stvari koje daju snagu; pravi novac; tajmeri, „limited“, popusti; zvjezdice; čestice koje stalno lete oko Pipa u runu.

## 5. Tehnička ograničenja

Godot 4.7, GL Compatibility, slab Android. SVG dijelovi u klasičnim bojama (recolor radi `UiPip.recolor_svg`). Nijanse livade su množitelji boje `[r, g, b]` (kao `meadow_sunset` `[1.08, 0.94, 0.86]`). Okvir Albuma = `frame`, `paper`, `title_modulate` (vidi `preview_kinds.album`). Animacije = ključevi u `animations.json` (rig tween), bez novih shadera.

## 6. Fajlovi za čitanje (puna putanja u repou, grana `master`)

- `docs/06-production/build-23/cd-brief-kozmetika-2.md` — ovaj brief
- `docs/06-production/build-23/dizajn-sljedeci-talas.md` § 8.2 — mini-spec
- `game/data/cosmetics/cosmetics.json` (slotovi, `preview_kinds`, postojećih 6 stvari)
- `game/data/pip/skins.json` (pravilo skina, boje, dodaci Blossom / Sky / Sir Pip)
- `game/data/pip/rig.json`, `game/data/pip/animations.json` (`sig_classic`, `pose_blossom`, `pose_sky`)
- `game/assets/pip/overlays/ov_sprig.svg`, `game/assets/pip/overlays/ov_ctail.svg` (primjeri dodataka)
- `game/assets/pip/parts_knight/k_body_f.svg`, `game/assets/pip/parts_knight/k_cape_f.svg` (primjer vlastitih dijelova)
- `design_handoff_pip/design/Pip Character Sheet.dc.html`, `design_handoff_pip/README.md`
- `design_handoff_muncher_premium_pip/design/PremiumPip.dc.html`, `design_handoff_muncher_premium_pip/README.md`
- `design_handoff_wardrobe/design/Wardrobe.dc.html`, `design_handoff_wardrobe/design/ItemPreview.dc.html`, `design_handoff_wardrobe/README.md`
- `design_handoff_shop_v2/design/ShopScreen.dc.html`, `design_handoff_shop_v2/design/ItemPreview.dc.html`, `design_handoff_shop_v2/design/Shop Specs.dc.html`
- `game/scripts/ui/shop_screen.gd`, `game/scripts/ui/shop_cosmetic_card.gd`, `game/scripts/ui/item_preview.gd`, `game/scripts/ui/item_card.gd`, `game/scripts/visual/ui_shop_v2.gd`, `game/scripts/visual/ui_wardrobe.gd`

## 7. Isporuka

Zip `design_handoff_cosmetics_2/`:

- `design/Skins.dc.html` — 5 skinova u 5 pogleda, uz Classic radi poređenja; mali Pip u runu i na kamenovima trake.
- `design/Signatures.dc.html` — potpis animacija svakog skina (početak / sredina / kraj).
- `design/Meadows.dc.html` — 3 nijanse na kadru runa svih 8 sezona.
- `design/AlbumFrames.dc.html` — 2 okvira na Journal ekranu.
- `design/ShopLooks.dc.html` — Looks s novim karticama i oznakom NEW na postojećoj pozornici (skin, livada, okvir); stanje „Need N more coins“; 1080 × 1920 i 1080 × 2400.
- `assets/overlays/*.svg`, `assets/parts_gardener/*.svg` — u klasičnim bojama, isti viewBox kao postojeći dijelovi.
- `godot/cosmetics_2_export.json` — zapisi za `skins.json` (tokens, overlays, anim id) i `cosmetics.json` (id, slot, title, description, coin_cost, look), ključevi animacija, `strings_en`, `decisions`.
- `README.md` — § Odlučeno, § Šta se ne vraća, ideje van zadatka.

## 8. Prompt za CD (copy-paste)

```
Radimo drugi paket izgleda za Merge Meadow (Godot 4.7, mobilni, 1080×1920 baza).
Pročitaj brief: docs/06-production/build-23/cd-brief-kozmetika-2.md (repo master),
pa sve fajlove iz njegove §6 (pune putanje).
Zadatak: 4 Pip skina kao Blossom/Sky (7 boja + 2 dodatka + potpis animacija),
Gardener Pip s vlastitim dijelovima kao Sir Pip, 3 nijanse livade, 2 okvira Albuma.
Pregled u Shopu vec postoji (tap na Pipa pusta potpis) - ne crtaj novo dugme ni sheet.
Samo coini, bez snage.
Isporuka: zip design_handoff_cosmetics_2/ tačno po §7 (5 pogleda, SVG u klasičnim bojama,
JSON zapisi za skins.json i cosmetics.json, strings_en i decisions, README).
```

## Povezano

- [[dizajn-sljedeci-talas]] · [[plan-build-22]] (H3) · [[muncher-premium-pip-cd-brief]] · [[wardrobe-cd-brief]]
- [[_index|← Produkcija]]
