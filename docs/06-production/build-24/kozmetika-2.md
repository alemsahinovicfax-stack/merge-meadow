---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, kozmetika, shop, ormar, pip, h3]
povezano:
  - dizajn-sljedeci-talas
  - cd-brief-kozmetika-2
  - plan-build-22
ai_sažetak: "Build 24 · H3: drugi paket izgleda za coine (5 Pip skinova, 3 nijanse livade, 2 okvira Albuma, 23 100 C). Prva verzija arta je SVG u stilu igre (generator scripts/art/pip_cosmetics_2_gen.py); Claude Design je kasnije može zamijeniti po tabeli putanja. Shop dobija oznaku NEW, tačku na tabu Looks i tačku na Shop tabu huba dok Looks nije viđen."
---

# Kozmetika paket 2 (H3) — podplan

> Spec: [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 8.2 i § 11.7. Art brief: [[06-production/build-23/cd-brief-kozmetika-2|cd-brief-kozmetika-2]]. Grana `claude/b24-cosmetics`.

## 1. Šta igrač dobija

| # | id | Slot | Ime | Opis (≤ 40) | Cijena |
|---|---|---|---|---|---|
| 1 | `pip_frost` | Pip | Frost Pip | A knitted scarf for frosty runs. | 2500 |
| 2 | `pip_lantern` | Pip | Lantern Pip | A firefly rides on Pip's ear. | 2500 |
| 3 | `pip_acorn` | Pip | Acorn Pip | Acorn tail, maple leaf hat. | 2500 |
| 4 | `pip_honey` | Pip | Honey Pip | A busy bee keeps Pip company. | 3000 |
| 5 | `pip_gardener` | Pip | Gardener Pip | Straw hat, apron and a watering can. | 6000 |
| 6 | `meadow_moon` | Meadow | Moonbeam Meadow | Cool moonlight over every lane. | 1500 |
| 7 | `meadow_peach` | Meadow | Peach Haze | Soft peach light on the run. | 1200 |
| 8 | `meadow_mint` | Meadow | Mint Morning | Fresh mint morning colors. | 1200 |
| 9 | `journal_pressed` | Album | Pressed Petals | Pressed petals around your album. | 1200 |
| 10 | `journal_night` | Album | Night Sky | A starry night around your album. | 1500 |

Zbir **23 100 C**: cijene po stvari su iz brifa (§ 3.1), a zbir 22 300 u spec-u i brifu je pogrešno sabran (razlika 800 C, 3,5 %; simulacija § 11.7 je računala sa 22 300, zaključak „cijene ostaju" ne mijenja se). Samo coini, ništa ne mijenja igru (Pillar 2).

## 2. Izgled stvari

### 2.1 Četiri sezonska skina (7 boja + 2 dodatka + potpis)

| Skin | Krzno (svjetlina vs Classic 0,84) | Dodatak 1 | Dodatak 2 | Potpis (tap, ≤ 1,5 s) | Poza u Shopu |
|---|---|---|---|---|---|
| Frost | ledeno plavo `#8AB2DE` (0,68) | pleteni šal (krem, bobičasto crvene pruge) | pahuljica na repu | drhti, udahne, izdahne oblačić pare; dvije pahuljice padaju | grli se šapama |
| Lantern | sumračna kajsija `#E9A46C` (0,68) | svitac na vrhu uha | rep papirni lampion | svitac odleti s uha, obleti glavu, sleti na nos (boop), vrati se | gleda gore u svica |
| Acorn | kesten `#C08A5B` (0,57) | javorov list kao šešir | rep žir | list pada cik-cak, Pip ga uhvati šapama i stisne uz prsa | šape na bokovima |
| Honey | med / ćilibar `#E0A83A` (0,67) | pčelica na uhu | prugasti rep | pčela kruži oko glave, Pip zuji i dva puta skoči | namiguje |

Pravilo iz brifa: svaki skin se razlikuje od Classic Pipa u sivoj slici — razlika svjetline krzna (`Color.get_luminance`) ≥ 0,15 (GUT). Blossom i Sky su stariji i ovo ne ispunjavaju (0,02); pravilo važi za paket 2.

### 2.2 Gardener Pip (vlastiti dijelovi, kao Sir Pip)

Krzno toplo sivo `#B5ADA3` (0,68). Vlastiti čvorovi riga (`"skin": "gardener"`), u pogledima gdje se vide:

| Čvor | Roditelj | front | three_q | side | back | top |
|---|---|---|---|---|---|---|
| `g_hat` slamnati šešir s cvijetom | head | `g_hat_f` | `g_hat_f` | `g_hat_s` | `g_hat_f` (zrcalno) | `g_hat_t` |
| `g_apron` kecelja s džepom | body | `g_apron_f` | `g_apron_f` | `g_apron_s` | `g_apron_b` (mašna) | — |
| `g_can` kanta za zalijevanje | arm_R | `g_can_f` | `g_can_f` | `g_can_f` | — (iza tijela) | `g_can_t` |

Potpis: nagne kantu, tri kapi padnu, iz zemlje iznikne cvijet, Pip poskoči od radosti. Poza: drži kantu ispred sebe, ponosan.

### 2.3 Nijanse livade (množitelj boje staze, kao Sunset / Lavender)

| id | tint `[r, g, b]` |
|---|---|
| `meadow_moon` | `[0.86, 0.93, 1.08]` — hladna plava |
| `meadow_peach` | `[1.07, 0.95, 0.93]` — topla breskva (Sunset je zlatniji: `[1.08, 0.94, 0.86]`) |
| `meadow_mint` | `[0.92, 1.06, 0.98]` — svijetla mint |

### 2.4 Okviri Albuma

Okvir je do sada znao samo zlatnu boju (svaki opremljen okvir = zlatni stil). `look.frame` dobija opcione boje; bez njih ostaje zlatni (Golden Album se ne mijenja):

| Ključ | Značenje | Pressed Petals | Night Sky |
|---|---|---|---|
| `frame.color` | traka okvira (i rub u pregledu) | `#F2B8C6` | `#3B5292` |
| `frame.edge` | vanjski rub okvira i prozora | `#B8607A` | `#1B2650` |
| `frame.plaque` / `plaque_ink` | pločica s naslovom / slova | `#F7C9D4` / tinta | `#2F4277` / `#FFF3C4` |
| `frame.ornament` | ukrasi po okviru (SVG pločice) | `petals` — prešani cvjetići u uglovima i na sredini stranica | `stars` — svijetle tačke (ne ★) po traci |
| `paper` | papir u pregledu | `#FFF7EE` | `#F7F4FF` |

## 3. Shop, Ormar, save, analitika

- **Shop · Looks:** nove kartice u postojećim sekcijama (Pip, Meadow, Album), iza starih (`order`). Kartica, cijena, dva tapa, „Need N more coins" — kao danas.
- **Oznaka NEW** na kartici stvari s `new_since` > zadnje viđene verzije Looksa, dok je igrač nema. **Tačka** (zajednička `NotifyDot`) na tabu Looks dok u toj posjeti ima novih nekupljenih stvari. Ulaskom na Looks se sve upiše viđenim; NEW i tačka na tabu ostanu do kraja posjete (snimak pri ulasku u Shop). Shop se otvara na Looks, pa je tačka „novo" vidljiva prije ulaska samo na **Shop tabu donjeg menija** (huba): gori dok ima novih stvari koje igrač nije vidio u Looks, ne za vrijeme tutorijala, i ugasi se čim se Shop otvori.
- **Save:** jedan novi opcioni ključ `looks_seen` (int, kao `wardrobe_seen`); stari save bez njega = 0. Spec je rekao „ništa novo" — ali `new_since` je do sada značio samo „novo u Ormaru za stvar koju imaš", pa za NEW u Shopu treba zapamtiti šta je igrač vidio. `SAVE_VERSION` bez izmjene.
- **Katalog:** `catalog_version` 1 → 2, nove stvari `new_since: 2`. Kupljena nova stvar zato dobija i postojeću tačku Ormara (kao do sada).
- **Ormar:** bez izmjene koda — stvari dolaze iz kataloga, nekupljene pod velom vode u Shop.
- **`skins.json`:** cijena (`coin_cost` 250 / 200 za Blossom / Sky) uklonjena iz svih skinova; izvor cijene je samo `cosmetics.json` (GUT pazi).
- **Analitika:** postojeći obrazac je analitika v2 (grana `claude/analytics-v2-a41dcb`, još nije spojena): svaka kupovina izgleda ide kroz `Cosmetics.buy_with_coins` → `_try_spend_coins(cost, "look")` → zbir `s_look`, pa paket 2 tu ulazi bez novog koda. Dodatno, poslije kupovine `Cosmetics` zove `note_analytics("look_buy", {"it": id, "c": cijena})` ako GameState to ima (analitika v2). Bez analitike v2 to ne radi ništa; ako se poslije spajanja želi i rijetki događaj `look_buy`, vidi § 8.

## 4. Art — prva verzija i zamjena Claude Design artom

Sav art pravi `scripts/art/pip_cosmetics_2_gen.py` (Python, bez Godota): SVG dijelovi, HUD portreti (glava skina iz `rig.json`, kao postojeći `pip_hud_*.svg`) i zapisi u `rig.json` / `animations.json` / `skins.json`. Ponovno pokretanje je sigurno (zamijeni samo svoje zapise).

CD paket (`design_handoff_cosmetics_2/`) može zamijeniti bilo koji fajl **istog imena, istog viewBoxa** (= `offset` + `size` u `rig.json`); dijelovi su crtani u finalnim bojama, a klasične boje krzna (`#A8E6CF` …) se ne koriste, pa ih recolor ne dira. Ako CD promijeni viewBox, uskladiti `offset` / `size` u `rig.json` (i `file` u `skins.json`).

| Fajl (`game/assets/pip/…`) | viewBox (x y w h) | Čemu služi |
|---|---|---|
| `overlays/ov_scarf.svg` | -46 -16 92 52 | Frost šal (front, three_q) |
| `overlays/ov_scarf_s.svg` | -22 -14 46 44 | Frost šal (side) |
| `overlays/ov_scarf_b.svg` | -44 -14 88 52 | Frost šal (back) |
| `overlays/ov_scarf_t.svg` | -30 -10 60 34 | Frost šal (top, run) |
| `overlays/ov_snowtail.svg` | -13 -13 26 26 | Frost pahuljica na repu |
| `overlays/ov_firefly.svg` | -14 -14 28 28 | Lantern svitac na uhu (i fx u potpisu) |
| `overlays/ov_lantern_tail.svg` | -20 -23 40 46 | Lantern rep lampion |
| `overlays/ov_maple.svg` | -25 -24 50 46 | Acorn javorov list na glavi |
| `overlays/ov_acorn_tail.svg` | -18 -21 36 42 | Acorn rep žir |
| `overlays/ov_bee.svg` | -15 -13 30 26 | Honey pčelica (i fx u potpisu) |
| `overlays/ov_stripe_tail.svg` | -21 -21 40 41 | Honey prugasti rep |
| `parts_gardener/g_hat_f.svg` | -44 -32 88 44 | šešir (front, three_q, back) |
| `parts_gardener/g_hat_s.svg` | -44 -30 88 40 | šešir (side) |
| `parts_gardener/g_hat_t.svg` | -32 -32 64 64 | šešir odozgo (run) |
| `parts_gardener/g_apron_f.svg` | -40 -66 80 74 | kecelja (front, three_q) |
| `parts_gardener/g_apron_s.svg` | 18 -62 36 68 | kecelja (side) |
| `parts_gardener/g_apron_b.svg` | -34 -66 68 44 | mašna i trake (back) |
| `parts_gardener/g_can_f.svg` | -18 -16 52 38 | kanta (front, three_q, side) |
| `parts_gardener/g_can_t.svg` | -14 -12 34 26 | kanta odozgo (run) |
| `fx/drop.svg` | -7 -9 14 18 | kap vode (Gardener potpis) |
| `fx/sprout.svg` | -15 -34 30 36 | cvijet koji iznikne (Gardener potpis) |
| `hud/pip_hud_<skin>.svg` | 40 40 176 176 (88 px) | glava skina: traka napretka u runu, sličice. Svitac i pčelica su u HUD-u kod korijena uha (`HUD_SPOT` u generatoru), jer vrh uha izlazi iz izreza |
| `game/assets/ui/album/orn_petals.svg` | 0 0 48 48 | ukras okvira Pressed Petals |
| `game/assets/ui/album/orn_stars.svg` | 0 0 48 48 | ukras okvira Night Sky |

**Budžet atlasa:** svaki skin ima svoj atlas 1024 px širok; visina se zaokruži na stepen dvojke. Spakovano danas: Frost 990, Lantern 944, Acorn 954, Honey 944, Gardener **1022** px — svi 1024 × 1024 (4 MB). Ako CD dijelovi Gardenera budu i malo veći, atlas skoči na 1024 × 2048 (8 MB): tad smanjiti viewBox dijelova ili prihvatiti 4 MB više. Provjera: red `BENCH MEM` u `cosmetics_2_bench` (MM_PART=hub).

Poslije zamjene: `scripts/sync-svg-src.ps1` (Pip SVG-ovi se čitaju kao tekst), `scripts/godot-import.ps1`, pa testovi iz § 6.

## 5. Tehnički plan

| Fajl | Izmjena |
|---|---|
| `data/cosmetics/cosmetics.json` | 10 stvari, `catalog_version` 2 |
| `data/pip/skins.json` | 5 skinova (tokens, recolor, overlays + attach, potpis, poza); bez `coin_cost` |
| `data/pip/rig.json` | čvorovi dodataka u 5 pogleda, čvorovi Gardenera (`skin`), fx `drop` / `sprout` / `bee` (samo za svoj skin) |
| `data/pip/animations.json` | `sig_*` i `pose_*` za 5 skinova |
| `economy/cosmetics.gd` | `looks_seen`, `is_new_in_shop`, `has_new_in_shop`, `mark_looks_seen`; bilješka `look_buy` |
| `monetization/cosmetic_catalog.gd` | `get_album_paper`, `get_album_ornament` (papir i ukras okvira, s rezervom) |
| `ui/shop_screen.gd`, `ui/shop_cosmetic_card.gd`, `ui/shop_tab_bar.gd` | NEW na kartici, tačka na tabu Looks (snimak po posjeti), viđeno pri ulasku na Looks |
| `meta/meta_hub_controller.gd` | tačka na Shop tabu huba (`has_new_in_shop`, ne za vrijeme tutorijala) |
| `visual/ui_journal.gd`, `ui/collection_journal.gd` | `album_colors` + stilovi okvira / pločice / obruba u bojama okvira (bez `edge` = zlatni kao prije); papir; ukrasi |
| `ui/item_preview.gd` | ukrasi okvira u pregledu Albuma; async pregled (Shop) traži atlas skina tek kad je kartica vertikalno blizu vidljivog dijela skrola |
| `visual/ui_pip.gd` | pakovanje atlasa: dio ide u prvi red u koji stane (FFDH), ne samo u zadnji — Frost i Gardener ostaju 1024 × 1024 |
| `ui/album_ornaments.gd` (novo) | crta SVG pločice ukrasa po okviru (jednom, bez animacije) |

## 6. Testovi

- GUT `test_cosmetics_catalog` (novo): svaki novi id ima slot, cijenu > 0, opis ≤ 40; svaki `pip_skin` (osim Classic / premium) ima zapis u `skins.json` sa 7 boja i recolorom; razlika svjetline krzna ≥ 0,15 za paket 2; svaki dodatak skina ima čvor u `rig.json` i fajl; potpis ≤ 1,5 s; `skins.json` bez cijene; zbir paketa 23 100.
- GUT `test_game_state_cosmetics`: `looks_seen` (save, NEW, tačka), bilješka `look_buy`.
- Smoke `shop_looks_v2_smoke` (pravi touch): NEW i tačka na Looks; tap na pregled pušta potpis (ne kupuje); kupovina dva tapa (oblači skin); „Need N more coins" bez coina; atlas svakog novog skina; ponovni ulazak bez NEW; tačka na Shop tabu huba (gasi se ulaskom u Shop, ne gori u tutorijalu). Boje i ukrase okvira Albuma provjerava GUT, izgled slike u § 9.
- Postojeći: `wardrobe_smoke`, `premium_pip_smoke`, `svg_source_smoke`, `pip_rig_smoke`, `run_progress_stones_smoke`, `shop_cosmetic_buy_smoke`, `shop_smoke`, `text_clip_audit_smoke` — samo `-Workers 1`.
- FPS: `cosmetics_2_bench` — run sa svakim skinom naspram Classic (A/B), pregled potpisa u Shopu, nijanse, Album; `MM_PART=hub` mjeri hub (trzanje i memoriju) s paketom 2 i bez njega (`MM_PACK2=0`).
- Izmijenjeni postojeći smokeovi (broje katalog): `pip_rig` (94 animacije, 9 skinova), `shop_open` i `meta_hub_flow` (15 kartica), `wardrobe` (16 stvari, 19 kartica, 8 pod velom), `economy_balance` (pravilo cijena, § 7 tačka 7), `home_tab_news` (Journal brojač čeka do 3 s, katalog #126).

### 6.1 Rezultati (2026-12-25, HP laptop, AMD iGPU, opengl3, prozor 540 × 960 van ekrana, bez vsynca)

**GUT:** 295 / 295 (novo: `test_cosmetics_catalog` 12, `test_game_state_cosmetics` +5).

**Smokeovi** (`-Workers 1 -CleanSave`, jedan po jedan): 20 / 20 — `album_window`, `collection_journal`, `companion_picker`, `economy_balance`, `home_tab_news`, `iap_off`, `meta_hub_flow`, `notify_dots`, `pip_rig`, `premium_pip`, `run_progress_stones`, `shop_cosmetic_buy`, **`shop_looks_v2`** (novi, pravi dodir), `shop_nav`, `shop_open`, `shop`, `svg_source`, **`text_clip_audit`**, `touch_scroll`, `wardrobe`.

**FPS A/B** (6 s po mjerenju; prosjek frejma, u zagradi draw pozivi):

| Mjesto | Referenca | Paket 2 | Zaključak |
|---|---|---|---|
| Run (Country Bloom, level 6) | Classic 3,76 / 3,68 ms (43 / 48), Blossom 3,80 (49) | Frost 3,92 (53) · Lantern 3,80 (53) · Acorn 3,46 (44) · Honey 3,67 (48) · Gardener 3,65 (45) | u šumu (dva Classic mjerenja se razlikuju koliko i skinovi); dodatak = 1 sprite |
| Run s nijansom livade | bez nijanse 3,82 / 3,56 ms | Moonbeam 3,85 · Peach 3,73 · Mint 3,85 | bez razlike (samo `modulate`) |
| Shop · Looks, potpis svakih 1,5 s | Blossom 5,38 / 5,33 ms (173) | Frost 5,80 (200) · Lantern 5,84 (198) · Acorn 5,60 (186) · Honey 6,05 (214) · Gardener 6,36 (241) | +0,2 … +1,0 ms; dio razlike su druge kartice na ekranu (pregled livade ispod Gardenera). Potpis traje 1,5 s i samo na tap |
| Album (Journal) | Golden 2,94 / 2,98 ms (65) | Pressed 2,90 (66) · Night 3,01 (66) | ukrasi se crtaju jednom: bez razlike |

**Hub (memorija i trzanje, `MM_PART=hub`)** — Shop se gradi dok je igrač na Homeu:

| | Baza (bez paketa 2) | Paket 2, prva verzija | Paket 2, konačno |
|---|---|---|---|
| Pip atlasi na Homeu | 4 = 20 MB | 9 = 48 MB | 6 = 28 MB |
| Teksture na Homeu | 61 MB | 98 MB | 72 MB |
| Pip atlasi / teksture poslije skrola kroz Looks | 20 / 68 MB | 48 / 105 MB | 40 / 95 MB |
| Skrol kroz Looks: frejmovi > 50 ms | 0–4 | 1–2 | 0 (najgori 15 ms) |
| Gradnja stranica na Homeu (10 s), vrijeme preko 16,7 ms | 473–1158 ms | 1284–1305 ms | 828–1075 ms |

Konačno = lijeno učitavanje atlasa u pregledu Shopa + pakovanje FFDH (§ 5, katalog #126). Gradnja huba šumi ±400 ms između pokretanja; konačna verzija je u rasponu baze.

**Slike** (`docs/06-production/build-24/kozmetika-slike/`, nisu u gitu): vidi § 9.

## 7. Odluke za vlasnika

1. **Imena i cijene** kao u brifu, po stvari. Zbir je **23 100 C**, ne 22 300 kako piše u spec-u (greška u sabiranju). Kupuju se bilo kad, bez uslova sezone.
2. **Gardener je jedini skin s vlastitim dijelovima** u ovom paketu (šešir, kecelja, kanta) — bez vlastitih čizama; može se dodati kad stigne CD art.
3. **Tačka i na Shop tabu donjeg menija.** Shop se od builda 22 otvara na Looks, pa bi tačka samo na tabu Looks bila ugašena prije nego je igrač vidi. Zato gori i na Shop tabu huba dok nove stvari nisu viđene (kao tačka na Upgrades „može se kupiti" iz P07), ne za vrijeme tutorijala; ugasi se prvim otvaranjem Shopa. Ako je vlasnik ne želi: jedan red u `meta_hub_controller._refresh_tab_badges`.
4. **Novi save ključ `looks_seen`** (opcion) — potreban za NEW; bez njega bi oznaka stajala zauvijek ili nikad.
5. **Novi igrač** isto vidi NEW na paketu 2 pri prvom ulasku u Shop (jednom).
6. **Prva verzija arta je naša** (SVG u stilu igre); CD brief ostaje kao opcija za ljepši art, putanje u § 4.
7. **Gardener Pip (6000 C) je skuplji od Sir Pipa (3000 C).** `economy_balance_smoke` je tražio da premium SKU (Sir Pip, teme) ne bude jeftiniji od najskupljeg izgleda za coine. Cijene su ostale iz spec-a (simulacija § 11.7), a pravilo sad važi prema izgledima iz lansiranja (najskuplji Blossom, 2500) i dodatno traži da nijedan izgled ne košta koliko tema (10 000). Ako vlasnik želi da Sir Pip ostane najskuplji Pip: Sir Pip na 6000 ili Gardener na 3000 — jedna cijena u `monetization_config.gd` / `cosmetics.json`.

## 8. Šta ostaje

- Po spajanju s analitikom v2 (ako vlasnik želi pregled po stvari): u `Analytics._on_game_note` dodati granu `"look_buy"` i u `AnalyticsEvents` rijetki događaj `look_buy` {`it`, `c`, `d`}. Zbir `s_look` radi i bez toga.

## 9. Slike (`docs/06-production/build-24/kozmetika-slike/`, nisu u gitu)

Pravi ih `scripts/dev/cosmetics_2_capture.gd` (prozor van ekrana, `MM_PART` = rig | sig | run | shop | album, `MM_OUT` = folder).

| Fajl | Šta pokazuje |
|---|---|
| `k2_1_rig_svi_skinovi.png` | 9 skinova × 5 pogleda + poza u Shopu + HUD glava (atlas s novim pakovanjem) |
| `k2_2_potpisi.png` | potpis svakog novog skina u 4 trenutka (0 / 0,35 / 0,75 / 1,1 s) |
| `k2_3_run_skin_*.png` | run odozgo sa svakim novim skinom i Pip na traci napretka |
| `k2_3_run_meadow_*.png`, `k2_3_run_bez_nijanse.png` | tri nove nijanse na Country Bloom i Frost Orchard, i bez nijanse |
| `k2_4_shop_a…d_*.png` | Shop · Looks: NEW, tačka na tabu Looks, kartice skinova, livada i okvira (2600 C: Honey i Gardener sivi) |
| `k2_4_shop_e_need_coins.png` | tap na Gardener bez dovoljno coina |
| `k2_6_album_journal_*.png` | Journal s Golden, Pressed Petals i Night Sky okvirom |

## Povezano

- [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] · [[06-production/build-23/cd-brief-kozmetika-2|cd-brief-kozmetika-2]]
- [[06-production/_index|← Produkcija]]
