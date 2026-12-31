---
type: tehnicko
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, shop, boosters, support, u3a, fps]
povezano:
  - _index
  - shop-boosters
  - fps-budzet-godot
  - u0a-shop-shell
  - greske-katalog
ai_sažetak: U3a · Shop Boosters + Support — katalog boostera (3 sekcije, ugovor za kartice U3b), Merge Hint kartica s vinjetom i sheet sa živim pregledom Arene (pravi čipovi, oznaka, Muncher, Pip; tiho; RM 3 slike), Loot Burst kartica, Support i bez IAP-a („Not available" + napomena, čuvar u sondi u oba smjera); priprema sheeta na ulazu u Shop ispod pokrova huba.
---

# U3a · Shop Boosters + Support — izvještaj

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · plan: `plan-ugradnje.md` § 6.6a · spec:
`design/ui-redesign/shop-boosters/spec.md` (krug 7, odobren 29. 12.) i [[shop-boosters]] · FPS pravila:
[[fps-budzet-godot]] § 9 · školjka: [[u0a-shop-shell]].

Grana `claude/redesign-u3a-boosters` (od integracije `2bd8bff`: U0a, U0b, U5), nije pushana.
Commitovi: vidi kraj („Commitovi"). Pillar 2 netaknut: ništa se ne prodaje za pravi novac dok je IAP
ugašen (čuvar u sondi, test u oba smjera), Free coins (J2) ostaje ugašen, Loot Burst je potrošni
booster za coine (§ Loot Burst niže).

## Urađeno

### Katalog (`economy/booster_catalog.gd`, novo)

- Tri sekcije, redoslijed iz mockupa: **Arena helpers** (Merge Hint, Auto Merge) → **Run boosts**
  (Magnet, Loot Boost, Twin Seeds) → **Season boosts** (Loot Burst). Svaka sekcija ima naslov i ikonu.
- Red: `id`, `kind` (`once` · `levels` · `repeat`), za boostere `booster` (id iz MonetizationConfig),
  za trake `track` (`automerge`, `magnet`, `loot`, `twin`). Pomoćne: `section_ids()`, `rows_in()`,
  `row()`, `row_for_booster()`, `row_for_track()`, `has_preview()`.
- Primjer boostera iz zalihe ostaje vani (pitanje 4). Katalog ne zna za IAP ni cijene.

### Stranica Boosters (`shop_page_boosters.gd`)

- Gradi se iz kataloga, jedan korak po kartici (školjka, U0a): naslov sekcije
  (`UiShopBoosters.SectionHead`, disk 72 + naslov 46) → kartice → kraj („All set here").
- **Prazna sekcija se ne crta:** Loot Burst nestaje kad su sve besplatne sezone otvorene
  (`can_buy_loot_burst`), a trake se preskoče dok U3b fajl ne postoji — tada „Run boosts" nema
  kartica i nema naslova.
- **Ugovor s U3b (po putanji):** za red `kind: levels` stranica provjeri
  `ResourceLoader.exists("res://scripts/ui/boosts/boost_track_card.gd")`; skriptu traži u pozadinskom
  threadu (`BackgroundLoad.request`, pouka #302 — bez `load()` na main threadu u hubu), u koraku
  gradnje zove statičnu `make_shop_card(track) -> Control` i karticu pamti pod id-om reda
  (`auto_merge`, `magnet`, `loot_boost`, `twin_seeds`). `get_card(id)` / `booster_card(id)` je vraćaju;
  `refresh()` stranice zove `refresh()` kartice ako ga ima. Naslove, redoslijed i razmake crta samo U3a.
- API za testove: `layout_order()` („section:<id>" + id-ovi redova), `section_visible(id)`,
  `is_all_set_visible()`, `hint_sheet()`, `is_sheet_ready()`, `ensure_sheet()`, `open_hint_sheet()`.

### Merge Hint kartica (`shop_booster_card.gd`)

- Vinjeta 984 × 300 (radius 34, ivica 6): livada Arene Country Bloom kao **pečen isječak polja**
  (`merge_hint/vignette_meadow.png`, iz slojeva `field-ground` + `field-scatter` mockupa, prozor
  984 × 300 na (48, 636) kao u mockupu), 5 sjemenki (prva u ruci pod uglom i skalom vučenja, krem
  puls na paru), MergeHintMark na najbližoj, pečen prst (`hand_press`, vrh prsta na sjemenci). Mirna:
  nema petlje na listi; slike se učitaju u pozadinskom threadu (`prewarm_step`).
  - Zašto pečeno: prva verzija je imala živu `ArenaMeadowBg` 1080 × 1633 — jedan korak rasutih
    elemenata je trajao 4–36 ms (6× više elemenata nego pozornica 984 × 880), a `arena_meadow_bg.gd`
    se ne dira. Vinjeta je mirna, pa slika daje isti izgled bez ijednog koraka pripreme.
- „✓ Yours" gore lijevo kad je kupljen, „▶ Preview" gore desno; opis „Marks the closest match" /
  kupljen „On in every Arena".
- Tap van dugmeta (pritisak 0,97, okida na puštanje) otvara sheet; dugme M kupuje coinima u dva tapa.

### Merge Hint sheet (`shop_booster_sheet.gd` + `merge_hint_stage.gd`, novo)

- `ShopBoosterSheet` na `ShopSheet` (U0a): glava (ikona 124, „Merge Hint" 64, podnaslov 38) →
  pozornica 984 × 880 (okvir s maskiranim uglovima, pill „Country Bloom · Arena", pill
  „Reduce motion" kad je uključen) → 3 koraka („Hold a seed" · „Closest match is marked" ·
  „Drop to merge", aktivni prati petlju) → rečenica „Only you see the mark…" → dugme → sitni tekst.
- Dugme sheeta je `SheetBuyCard` (ShopCard): tok kupovine ga vidi kao karticu — isto stanje kao na
  kartici (potvrda, „Need N more coins" oblačić iznad njega, „✓ Yours"). Kupljen: sitni tekst
  „On automatically whenever you hold a seed." (P11: bez toasta).
- Na niskom ekranu pozornica se smanji (min 600, krajnje 420) da iznad sheeta ostane veo.
- **Pozornica (`MergeHintStage`)** — tihi port mockupa (`arena.js`) s pravim čvorovima Arene:
  `ArenaMeadowBg`, `ArenaSeedChip` (3 glavna + 10 slobodnih), `MergeHintMark`, `MuncherRig`, UiPip
  (classic, `sfx_budget = 0`), `ArenaVacuumFly`. Petlja 10 s: prst uzme sjemenku A (T1) → oznaka na B
  → spoj u T2 (Pip `merge_t2`) → prst uzme B → oznaka na D → spoj u T3 (prsten 260, kristal leti,
  Pip `merge_t3`, Muncher `m_freeze` 1 s). Muncher hoda i jede slobodne sjemenke (vraćaju se za 2 s
  usipanjem odozdo). Šav petlje: 0,9 s prije kraja sjemenke se usisaju (0,38 s, razmak 0,05, skala
  → 0,34), Muncher izblijedi 0,3 s (B2 A), na početku se usipaju (0,42 s back-out, razmak 0,04).
- **Tiho (B1 A):** nijedan zvuk Arene u petlji; sviraju samo igračevi tapovi (`ui_open`, kupovina).
- **P5:** bez iskri, bljeska, opruge, leta cvijeta i vela.
- `_process` i svijet pozornice (`PROCESS_MODE_DISABLED`) rade **samo dok je sheet otvoren**
  (`set_process` u `_ready`: Godot ga sam upali na ulazu u stablo — #350).
- **Redovi liste pod panelom se ne crtaju** (pravilo 5): `ShopSheet.under` je prazan čvor-posrednik;
  kad ga sheet sakrije (otvoren do kraja) stranica stavi `modulate.a = 0` redovima koji su cijeli
  ispod panela, kad ga pokaže (povlačenje, zatvaranje) vrati im alfu. Cijela stranica ne smije u
  `under` (veo je providan, vrh liste se vidi), a `visible = false` bi pomjerio VBox i skrol.
  `shop_page_boosters.gd` je jedini dirnut fajl; ShopSheet (U0a) ostaje isti.
- **Reduce motion:** 3 mirne slike (drži / označeno / spojeno), `Timer` 2,4 s, `_process` ugašen,
  svijet ugašen između smjena (jedno crtanje po smjeni, pravilo 10), bez zvuka i pretapanja.
  Promjena u Settingsu dok je sheet otvoren odmah prebaci (`on_reduce_motion_changed`).

### Priprema na ulazu u Shop (pravila 14–16)

- Sheet se **ne gradi** dok igrač ne uđe u Shop (pravilo 15): na Homeu postoji samo objekat.
- Kad igrač uđe (`on_visit_begin` / `on_enter`), `hub_prewarm_step` školjke vodi stranicu:
  smjesti sheet (`add_sheet`), gradi ga u 16 komada (okvir, pa pozornica: svijet, livada u komadima od
  1 ms, sjemenke ×2, oznaka + talas, prst kad su slike stigle iz threada, traka + Timer, atlas
  Munchera, Muncher, njegov prvi klip, atlas Pipa, Pip, njegov prvi klip, kraj), pa ga **prvi put nacrta ispod
  pokrova huba** (`draw_under_cover`), dio po dio, jedan dio po frejmu: okvir sheeta, livada, čipovi,
  Muncher + Pip, oznaka (alfa 1), čip u ruci, puls, T3 prsten, kristal + usisana sjemenka, prst +
  talas, prst pritisnut. Na kraju sve nazad (sheet zatvoren, sakriven, z vraćen, petlja stoji).
- Dodir prekine pokrov (hub sakrije sheet); sljedeći komad ga vrati. Tap na karticu prije kraja
  pripreme dovrši gradnju odmah (`ensure_sheet`, rezerva). Izlazak iz Shopa zatvori sheet i prekine
  pripremu (sljedeća posjeta je ponovi).

### Loot Burst (`shop/shop_loot_card.gd`, novo)

- Medaljon (pečen `art/boosters/loot_burst/<sezona>/icon.svg` za Country Bloom, Frost Orchard,
  Lantern Meadow; bez arta krug s ★3 cvijetom i „+5") → katanac + sezona + „have / need" → traka (have
  mint, „+5" isprekidano) → siv medaljon sljedeće sezone → „★3 <Cvijet> needed to open <Sezona>".
- Opis: „+5 ★3 <Cvijet>, right away" / zeleno „Enough to open <S>" / zeleno „<S> is ready to open".
- Crtani tekstovi (opis cilja, podnaslov) staju: font se smanji do 26 / 28 px, tek onda elipsa
  (`UiShopBoosters.fit_px` / `fit_text`). Na 20:9 je „…needed to open Frost Orchard" izlazio iz
  kartice — `text_clip_audit` crtani tekst ne vidi, pa `test_loot_card_text.gd` provjerava sve
  stvarne parove sezona / ★3 cvijet.
- Cilj dostignut → dugme „Open on Home" (B3 B, `home_pressed` → stranica vodi na Home); ništa se ne
  troši, Shop ne otključava. Bez leta (P10), bez stanja „Kupljeno" (potrošno, kao u igri).
- **Cijena i Pillar 2:** 1 000 coina (MonetizationConfig, nepromijenjeno). Potrošni booster za
  zarađene coine (Pillar 2 ✅ „consumable boosteri"); sezone se i dalje otvaraju igrom, Burst samo
  zatvori manjak ★3 (komentar u konfigu: od 1 000 C casual ne dobija 0 % ranije). Za pravi novac
  (€0,99) samo dok je IAP uključen — sada nije. Nema pay-to-win množitelja ni zaključanog sadržaja.

### Support (`shop_page_support.gd`, `shop_support_card.gd`) — O1 = da

- Tab Support se vidi i bez IAP-a (4 taba). Glava „Store" (ikona special) + napomena
  „Store purchases aren’t available yet. Everything else in the game can be earned by playing."
  (samo kad je IAP ugašen; bez „in your country" — review N-51, § Popravke reviewa).
- Kartice Remove Ads (disk s precrtanom ikonom videa) i Starter Pack (pločice coini / izgled / sjeme,
  „Coins, a look for Pip and seeds"). Bez IAP-a dugme je „Not available" (stanje `na`, sivo, bez
  cijene); tap → trese se, `ui_denied`, oblačić „Not available yet" iznad dugmeta
  (1,6 s). Kupljeno ostaje „Yours" i bez IAP-a.
- Starter Pack kojem je istekao rok se **ne nudi** (kartica skrivena, bez odbrojavanja i vela);
  rok i dalje vodi GameState / IAPManager (N-26).
- Restore Purchases se gradi i vidi **samo** kad je IAP uključen (i nije stub).
- **Free coins (J2) se seli u Support** (odluka koordinatora 31. 12.; spec § 3: Free → Store):
  naslov „Free" + `ShopFreeCoinsRow` + cijela logika (zahtjev reklame, nagrada na
  `rewarded_completed`, „No ad · Retry", dnevni limit, let novčića u hubu) premještena 1:1 iz Looksa.
  Ponuda (`ad_offer` / `free_coins`) se bilježi kad se **Support** prikaže, jednom po posjeti.
  Dok je prekidač isključen (v1), nema ni reda ni naslova i ne ostaje prazno mjesto (Store je prvi).
  **Vlasnik reda je jedan** (ugovor `UiShopV2.FREE_COINS_PAGE`, review N-52): do U2 je to Looks,
  pa Support ne gradi red; U2 prebaci vlasnika na `"support"`. U Shopu nikad dva reda ni dvije
  nagrade za jednu reklamu (GUT `test_free_coins_owner`, `shop_support_free_coins_smoke`).
- **Čuvar „ništa za pravi novac dok je IAP ugašen"** (`shop_probes/support_probe.gd`):
  `sells_for_money(shop)` = vidljiva Support kartica sa stanjem `money.*` ili cijenom u €/$, ili
  izgrađen i vidljiv Restore. Testirano u oba smjera (`test_support_guard.gd`, `shop_support_smoke`):
  IAP ugašen → false; IAP uključen → true; € cijena se hvata; Restore se broji samo kad se vidi.

### Art i bake

- `design/ui-redesign/bake/boosters.json` (U5 alat): ruka `hand_point` / `hand_press` (skala 0,8 →
  256 px), mirna vinjeta Merge Hinta (`vignette_meadow`, 984 × 300, iz novog
  `art/boosters/merge_hint/vignette_meadow.svg` = slojevi `field-ground` + `field-scatter` mockupa u
  prozoru kartice) i medaljon Loot Bursta za 3 sezone (širina 304) →
  `game/assets/ui/redesign/boosters/` (6 slika, 0,70 Mpx).
- `UiShopBoosters` (tokeni, tekstovi, crtanje pillova, tagova, diskova, naslov sekcije) +
  `request_tex` / `tex_ready` / `take_tex`: slike Boosters / Support stranice (vinjeta, prst, ikone
  sekcija i Storea) se učitaju u pozadinskom threadu (`BackgroundLoad`) kad se stranica zakaže, a
  komad gradnje ih samo uzme. `ResourceLoader.exists` se pamti (za uvezenu sliku čita `.import`).

## Testovi

Sve na čistom saveu (`smoke-all.ps1 -CleanSave -Workers 1`, APPDATA kopija), headless, kroz kapiju.

**Novi smokeovi (U3a):**

| Smoke | Šta provjerava |
|-------|----------------|
| `shop_booster_sheet_smoke` | redoslijed sekcija/kartica iz kataloga; sheet izgrađen i prvi put nacrtan na ulazu u Shop (pokrov vraćen, sheet zatvoren i sakriven, z vraćen, petlja stoji — pravilo 10); komadi pripreme po imenu (granica smokea 8 ms, tačno u benchu); `get_booster_card` za Merge Hint i Loot (≠ null); otvaranje / zatvaranje; RM: 3 slike, smjena 2,4 s, bez `_process` |
| `shop_booster_guard_smoke` | bez IAP-a ništa za pravi novac na Boosters (cijene u coinima, nema €) |
| `shop_support_smoke` | Support bez IAP-a: 4 taba, Store + napomena, „Not available" (tap → oblačić, bez kupovine), bez Restorea; s IAP-om: cijene i Restore; čuvar `sells_for_money` u oba smjera; Free coins se ne gradi dok je J2 ugašen |
| `shop_support_free_coins_smoke` | J2 ugašen: nijedan red, nema praznine (Store prvi), 0 ponuda; J2 uključen: tačno jedan red u Shopu (Looks dok ga ima, inače Support); prisilni test: Free › red › Store, ponuda jednom po prikazu Supporta, stanja reklame (no fill → „none", ready → „ready"), pravi tapovi daju nagradu do dnevnog limita, pa ništa |
| `touch_scroll_boosters_smoke` | pravi dodir (TouchDrive): prevlačenje s vinjete / dugmeta / Loot kartice skrola bez klika i bez otvaranja; tap otvori sheet; prevlačenje po sheetu ne skrola listu; telefonski put (Input + emulirani miš): veo zatvori ×2, tap na vinjetu otvori tačno jednom |

**Miješani Shop smokeovi** (tuđi, dirnuti posredno): `iap_off`, `shop_shell`, `fixes_1016`,
`coin_offers`, `text_clip_audit`, `shop`, `shop_open`, `shop_nav`, `field_harvest_fast_tap`,
`reduce_motion`, `touch_scroll`, `rewarded_spots`, `hub_prewarm`.

**Zadnji run (sve gore, kod iz commita): 18 / 18 OK** (31. 12. 01:43–01:53, 10 min, 1 radnik).
Iz njega: komadi pripreme Boosters ≤ 2,8 ms osim rigova (hub: 35 komada, max 2,74, 1 preko 2,5);
pod otvorenim sheetom 4 reda se ne crtaju, poslije zatvaranja 0; telefonski put (veo ×2, vinjeta)
provjeren; Free coins: „Looks still owns the row (before U2) — Support waits" (dok U2 ne uđe).

**GUT** (pun, čist APPDATA, 31. 12. 01:58): **764 / 764** (asserta 11 615). Prije toga (01:53)
762 / 764: padala su samo dva stara asserta koja tvrde suprotno od O1 — okrenuta uz odobrenje
koordinatora (Za UZ 3). Novi:
`test_booster_catalog.gd` (katalog, ugovor U3b), `test_support_guard.gd` (čuvar, 8 / 8),
`test_loot_card_text.gd` (tekstovi Loot kartice staju za sve parove; pomoćnici fit).

Usput uhvaćeno i ispravljeno (detalji u Za katalog): petlja pozornice radila dok je sheet zatvoren
(#350); veo kroz viewport-dodir (#351, test); 25 ms `exists` (#352); 36 ms živa livada vinjete
(#353); 1,8 s čekanja thread učitavanja ikone sekcije na glavnom threadu (vraćeno na sinhrono
~0,2 ms — zbog toga su `hub_prewarm_smoke` / `text_clip_audit_smoke` u jednom runu pali: gradnja
Shopa je trajala duže nego što smoke čeka).

## FPS

**Metoda.** `scripts/dev/redesign_real_boosters_bench.gd` kroz `redesign-bench.ps1 -Script` (kapija,
izolovan APPDATA): SubViewport 1080 × 2400, vsync isključen, OpenGL3 (AMD integrisana, HP laptop),
pravi Shop u modu huba s lažnim hubom (pokrov iza neprozirne pozadine, kao `MetaHubController`).
Varijante se smjenjuju po ponavljanju (A B, B A …); medijane. Laptop je bio pod opterećenjem
(2–3 druga Godota drugih sesija, util 85–107 %), pa su apsolutne brojke više nego na mirnom laptopu
— A/B parovi su u istom runu.

| Slučaj | GPU ms | CPU ms | main ms (max) | draw | Napomena |
|---|---|---|---|---|---|
| lista Boosters (miruje 3 s) | 3,97 | 3,23 | 0,11 (2,15) | 168 | vinjeta je pečena slika — 0 posla po frejmu |
| petlja, `nocover` (A) | 6,61 | 3,76 | 0,59 (5,41) | 280 | lista ispod panela se crta |
| petlja, **`cover`** (B, ugrađeno) | **6,19** | **3,40** | 0,62 (6,63) | **259** | red pod panelom se ne crta; niže u 3 / 4 para |
| Reduce motion (`cover`) | 6,02 | 3,31 | **0,11** (9,9) | 278 | pravilo 10 ✅ (main ~0,1); max = frejm smjene slike (svakih 2,4 s) |

- **Petlja main 0,6 ms** = prototip iz FPS kruga (0,61) ✅. GPU je viši od prototipa (3,63, 58 draw
  poziva — sama pozornica): ovdje se crta cijeli Shop iza poluprovidnog vela + okvir sheeta. Razlika
  lista → petlja je ~+2,2–2,6 ms GPU-a, što odgovara prototipu. Pravilo 11 (GPU ≤ 5,5 na ovom laptopu)
  pod opterećenjem nije potvrđeno — **mjerenje na telefonu (pravila 11, 18) ostaje UZ-u**.
- **Pokriveni redovi (pravilo 5 kroz posrednika `under`)**: na 1080 × 2400 se pod panelom nađe samo
  Loot kartica (−21 draw, −0,4 ms GPU, −0,36 CPU); sa U3b karticama ispod biće ih više.

**Tap Merge Hinta (A/B, 3 para):**

| | poziv `open_hint_sheet` | main frejma tapa |
|---|---|---|
| `cold` (bez pripreme: gradnja + prvo crtanje na tap) | 30–107 ms (med. 32) | 41–134 ms (med. 44) |
| **`warm`** (U3a: priprema na ulazu u Shop) | **3,6–5,8 ms** (med. 5,7) | **10,5–17,3** (med. **10,5**) |

- Cilj „≤ 10 ms, poželjno 6": poziv je 5,7 ms ✅; cijeli frejm tapa 10,5 ms (granica, laptop pod
  opterećenjem; prototip 9,8). U pozivu: `open` (ShopSheet: klizanje, zvuk, gašenje lista — U0a)
  2,2–4,4 ms, `start_stage` 1,1, `apply` 0,1–0,2, kraj predrawa 0,02. Ostatak frejma je prvo crtanje
  vidljivog sheeta + swap (FPS krug 4, § 13.1: drajver).
- Priprema skida 30–120 ms sa frejma tapa.

**Priprema na ulazu u Shop (3 ponavljanja):** 37–39 frejmova; komadi ≤ 1,8 ms osim gradnje riga:
`_b_pip` 3,1–6,1 ms i `_b_muncher` 3,8–6,9 ms (jedan poziv `build()` u `_ready` njihovih fajlova — Za
UZ 10); main max 7,6–12,7 ms. Prije ispravki ovog kruga: vinjeta 25–36 ms u jednom komadu (živa
livada), ikona sekcije 1 797 ms (čekanje threada), `_b_fx` 14 ms (sinhroni load prsta).

## Za katalog (rezervisani brojevi #350–359, #465–469)

Ne upisujem u `greske-katalog.md` (zajednički fajl) — UZ prepisuje:

- **#350 · Godot sam upali `_process` na ulazu u stablo.** Skripta koja ima `_process` dobije
  `set_process(true)` kod NOTIFICATION_READY; `set_process(false)` u `_init` se poništi. Simptom:
  petlja pozornice Merge Hinta je radila dok je sheet zatvoren (pravilo 10) i pucala na praznom
  nizu (`_tick`, „Out of bounds get index 0"). Ispravka: `set_process(...)` u `_ready` + rana
  provjera u `_process` (`not _built or not _running` → ugasi se). Pravilo: stanje procesiranja se
  postavlja u `_ready`, nikad samo u `_init`.
- **#351 · TouchDrive kroz viewport ne šalje emulirani miš.** `push_input` s
  `InputEventScreenTouch` ne doda miš (to radi samo `Input.parse_input_event`), pa kontrola koja u
  `gui_input` sluša samo `InputEventMouseButton` (veo ShopSheeta) ne dobije tap — lažan pad smokea,
  a na telefonu radi. Pravilo: tap na takvu kontrolu ide telefonskim putem (`TouchDrive.phone =
  true` kad je `phone_supported`), kao `touch_rail_smoke` § 9; usput se provjeri da dodir + miš ne
  daju dva klika.
- **#352 · `ResourceLoader.exists` na uvezenoj slici nije besplatan.** Za uvezen resurs čita i
  parsira `.import`; u provjeri „je li slika stigla" koja se zove svaki frejm pripreme, dok se igra
  tek diže (disk zauzet), jedan poziv je trajao 25 ms. Ispravka: rezultat se pamti
  (`UiShopBoosters._missing` / `_tex`), u frejmu ostaje samo `load_threaded_get_status`.
- **#353 · Živa `ArenaMeadowBg` za mali mirni prozor.** Vinjeta kartice (984 × 300) je imala pravu
  livadu polja 1080 × 1633: korak rasutih elemenata (jedna vrsta odjednom, ne dijeli se) 4–36 ms —
  6× više elemenata nego pozornica 984 × 880. Za mirnu sliku: peći isječak (`redesign-bake`), ne
  graditi livadu.
- **#359 · Ugovor između stranica po imenu funkcije (review N-52).** Support je odlučivao da li gradi
  red Free coins tako što je u `get_script_method_list()` Looksa tražio `_add_free_coins_row`.
  Preimenovanje te funkcije (U2) ne bi srušilo ni jedan test, a u Shopu bi bila dva reda koja oba
  plate istu reklamu. Pravilo: ko gradi zajednički element kaže jedna konstanta (vlasnik), a test
  broji element u pravom ekranu (ne gleda imena) — i zna pasti (drugi smjer).
- **#465 · `xargs` u Git Bashu probije limit komandne linije Windowsa.** Vraćanje EOL šuma poslije
  `--import` (`git diff --name-only -z | xargs -0 git checkout --`) za 1 113 fajlova nije uradilo
  ništa: GNU `xargs` računa limit po POSIX-u, a Windows pušta najviše 32 767 znakova, pa `git.exe`
  nije ni pokrenut — greška je bila sakrivena s `2>/dev/null`. Ispravno: `xargs -0 -n 100` (ili
  petlja kao `redesign-bake.ps1 -RevertEolNoise`), pa provjera `git status` da je stablo čisto.
- **#466 · Čvor napravljen unaprijed, a u stablo tek kasnije, curi ako roditelj ode prije.** Sheet
  Merge Hinta (i njegovo dugme i pozornica) se prave pri gradnji, a `add_child` dolazi tek u
  pripremi / otvaranju; Shop ugašen prije toga ostavi ih kao orphane (GUT ispis „8 Orphans" po
  Shopu). Pravilo: ko drži čvor van stabla, briše ga u `NOTIFICATION_PREDELETE`
  (`if is_instance_valid(n) and n.get_parent() == null: n.free()`); GUT ispis orphana je vrijedan —
  test koji pravi pravi ekran ga pokaže.
- **#354 · Bake na zatvorenoj kapiji pukne poslije pečenja, prije importa.** `redesign-bake.ps1`
  (29. 12.) je ispekao PNG-ove pa 3 600 s čekao kapiju (rezervisana „pauza-vlasnik") i stao: slike
  bez `.import` → `load()` vrati null. Oporavak: ponovo samo import (ili cijeli bake), pa revert
  EOL šuma. U svježem worktreeju `--import` dira ~915 fajlova samo u kraju reda (i `project.godot`,
  `default_bus_layout.tres`) — `-RevertEolNoise` ih vrati.

## Za UZ

1. **`shop_screen.gd` (U0a):** `get_booster_card(id)` sada vraća `Control` (`as Control`), jer su
   kartice Boosters različitih klasa (Merge Hint `ShopBoosterCard`, Loot `ShopLootCard`, trake U3b).
   Odobrio koordinator 31. 12.; ništa drugo u fajlu se ne mijenja. Pozivi u
   `ui_redesign_capture.gd:367-368` već tipiziraju kao `Control`.
2. **Free coins prelaz (U2) — ugovor vlasnika reda (N-52, § Popravke reviewa):** red gradi samo
   stranica `UiShopV2.FREE_COINS_PAGE` (danas `"looks"`). U2 u istom commitu: Looks prestane graditi
   red (ili ga gradi samo kroz `UiShopV2.builds_free_coins_row("looks")`), izbaci bilježenje ponude
   (`on_shown`) i u `ui_shop_v2.gd` stavi `FREE_COINS_PAGE := "support"`. GUT `test_free_coins_owner`
   i `shop_support_free_coins_smoke` dio 2 to provjere pri spajanju (ispis „row owner = support").
3. **Izmjene tuđih testova (O1), odobrio koordinator 31. 12.** — po jedan assert, ništa drugo:
   - `test_iap_switch.gd:39`: tabovi bez IAP-a `["seasons", "looks", "boosters"]` → `UiShopV2.TABS`
     („O1: Support tab stays without IAP").
   - `test_coin_offers.gd:209`: `assert_false(…has("support"))` → `assert_true(…has("support"))`
     („O1: Support tab stays (Not available, no Restore)").
   Razlog: O1 je odobren dizajn, a Support postoji i bez IAP-a (u njega prelazi Free coins iz U2).
   Pillar 2 i dalje čuvaju `test_support_guard.gd` (oba smjera) i `shop_support_smoke` — okretanje
   asserta ne skida zaštitu. Poslije izmjene GUT 764 / 764.
4. **Komentar `UiShopV2.visible_tabs` (U0a)** još kaže da se Support bez IAP-a skriva — zastario
   poslije O1.
5. **Dugme u sheetu:** `UiCoinPrice.L` (kao druge kartice), ne puna širina iz mockupa —
   `UiCoinPrice` je U0a-ov; puna širina je odluka školjke.
6. **Izgled kartice:** ShopCard školjke (ivica 4, radius 36), ne kit 6 / 52 / 11 — odluka školjke
   za sve stranice odjednom.
7. **N-26 (Starter Pack rok):** U3a samo ne nudi istekao paket; rok i dalje vode GameState /
   IAPManager.
8. **Loot Burst cijena:** 1 000 C (bez promjene), € 0,99 samo s IAP-om — Pillar 2 ✅.
9. **`shop_screen._build_next_step` (U0a) van stabla:** gradnja visi na `process_frame`; kad se
   Shop skine iz stabla usred gradnje (`hub_prewarm_smoke` § setup mijenja Page_0 lažnom), koraci
   idu dalje, a na kraju `get_tree()` je null → greška svaki frejm (481 u jednom runu, kad je moja
   gradnja privremeno trajala 1,8 s duže). Sada prolazi jer gradnja završi na vrijeme, ali zaštita
   fali: prijedlog `if not is_inside_tree(): return` na početku + odspajanje u `_exit_tree`.
10. **Muncher i Pip u pripremi:** gradnja riga (`build()` u `_ready`) je jedan komad 2,5–6 ms na
   laptopu (zavisno od opterećenja); prvi klip je odvojen u svoj komad. Dalje dijeljenje traži izmjenu
   `muncher_rig.gd` / `ui_pip.gd` (niko ne dira) — npr. `build_step()` po pogledu. Brojke u § FPS.
11. **Stari tekst „in your country" (N-51) van mog koda:** `design/ui-redesign/shop-boosters/spec.md`
   § 3 (napomena i oblačić) i `docs/04-experience/ui-redesign/novi-zvukovi.md` SP6 — prepisati na
   „Store purchases aren’t available yet. Everything else in the game can be earned by playing." i
   „Not available yet".
12. **`ui_shop_v2.gd` (U0a):** dodati su `FREE_COINS_PAGE` i `builds_free_coins_row()` (N-52), ništa
   drugo; U2 mijenja samo vrijednost konstante (Za UZ 2).
13. **`item_preview._wait_for_atlas` (stari pregled Looksa, nije moj):** kad se Shop obriše dok
   pregledi čekaju atlas (`await process_frame` u petlji), korutina se nastavi na obrisanoj instanci —
   „ERROR: Resumed function '_wait_for_atlas()' after await, but class instance is gone"
   (`item_preview.gd:247`). U hubu se Shop ne briše, pa je to samo kod samostalnog Shopa / testova.
   GUT `test_free_coins_owner` zato Shop prvo skine iz stabla, pa obriše (`_close_shop`). Ako U2
   zadrži `item_preview`, isto vrijedi i za njegove testove.

## Popravke reviewa (31. 12., `review-bug-security.md` N-51, N-52)

Grana `claude/fix-u3a-review` od vrha integracije `2be1d5d` (koordinator; U3a je u njemu); poslije
prelaska `--import`, EOL šum vraćen (#465).

- **N-51 · tekst bez IAP-a (Pillar 2 iskrenost).** Kupovine pravim novcem su u v1 isključene svugdje
  (`MonetizationConfig.IAP_ENABLED = false`), a tekst je govorio „not available in your country
  yet". Sada (`ui_shop_boosters.gd`):
  - napomena: „Store purchases aren’t available yet. Everything else in the game can be earned by
    playing." — „else", jer Remove Ads i izgled iz Starter Packa nisu nešto što se zaslužuje igrom;
  - oblačić na „Not available": „Not available yet".
  `shop_support_smoke` provjerava novi oblačić i da napomena ne spominje zemlju. Spec
  (`design/ui-redesign/shop-boosters/spec.md` § 3) i `novi-zvukovi.md` SP6 i dalje imaju stari tekst —
  nisu moji (Za UZ 11).
- **N-52 · Free coins red po imenu funkcije → ugovor vlasnika.** U `UiShopV2` (`ui_shop_v2.gd`, U0a,
  samo dodato): `FREE_COINS_PAGE := "looks"` (jedan vlasnik reda) i
  `builds_free_coins_row(tab)` = prekidač uključen i `tab == FREE_COINS_PAGE`. Support pita samo to
  (`builds_free_coins_row()` → `UiShopV2.builds_free_coins_row("support")`), nikad skriptu Looksa;
  `LOOKS_ROW_BUILDER` i čitanje `get_script_method_list()` su izbačeni. Stari Looks gradi red bez
  pitanja, pa je vlasnik do U2 `"looks"` — u Shopu je danas tačno jedan red (u Looksu), kao i prije.
  - **Ugovor za U2** (Looks još nije commitan, pa ga U2 prati odavde): u istom commitu (1) Looks ne
    gradi red, ili ga gradi samo kad `UiShopV2.builds_free_coins_row("looks")`; (2) bilježenje ponude
    i slušanje `rewarded_completed` idu samo uz red; (3) `FREE_COINS_PAGE := "support"`. Imena
    funkcija u Looksu više nisu bitna.
  - **GUT `test_free_coins_owner.gd` (novo):** vlasnik je jedan tab; uz uključen prekidač
    `builds_free_coins_row` kaže „da" tačno za jedan tab; Support pita samo ugovor; u PRAVOM Shopu
    (`shop_screen.tscn`, sve stranice) ugašen prekidač = 0 redova i 0 nagrade, uključen = tačno 1 red,
    na stranici vlasnika, i jedna reklama plati jednom. Drugi smjer: Support mimo ugovora (`force`)
    → isto brojanje nađe 2 reda i duplu nagradu. Test ne gleda imena funkcija, pa ga preimenovanje
    u U2 ne zavara; pada i kad U2 zaboravi prebaciti vlasnika (2 reda) ili izbaci red bez
    prebacivanja (0 redova).
  - `shop_support_free_coins_smoke` dio 2: red je na stranici vlasnika, Support ga ima samo kad je
    vlasnik (ispis „row owner = looks (before U2)"); dio 3 simulira U2 samo dok vlasnik nije Support.
  - Usput: Support više ne učitava skriptu Looksa (`load` + lista metoda) pri gradnji.
- **Usput, našao novi GUT test (#466): Merge Hint sheet je curio kad se Shop ugasi prije pripreme.**
  Sheet nastaje pri gradnji stranice Boosters, a u stablo ide tek u pripremi huba ili pri otvaranju;
  dugme i pozornica nastaju u `_init` sheeta, a u njega ulaze tek u gradnji. Samostalan Shop
  (`shop_screen.tscn`) ugašen prije toga je ostavljao 8 orphana (sheet, pozornica, dugme…), a u hubu
  isto pri izlazu iz igre bez posjete Shopu. Ispravka: `shop_page_boosters.gd` i
  `shop_booster_sheet.gd` u `NOTIFICATION_PREDELETE` obrišu svoje dijelove koji nisu u stablu
  (hostovan sheet ide s domaćinom). Poslije: 0 orphana iz testa (pun GUT: 3, svi tuđi i od ranije).

**Testovi (čist save, kapija, headless):** GUT **846 / 846** (asserta 12 481; novi `test_free_coins_owner.gd` 4 / 4, bez orphana i bez ERROR ispisa; ukupno 3 orphana, svi tuđi i od ranije). Smokeovi Support i Shop
(`-CleanSave -Workers 1`): **25 / 25** — u krugu 07:14–07:26 24 / 25: `shop_booster_sheet_smoke` je pao samo na vremenu komada pripreme (`_b_meadow` 12,7 ms, `_b_muncher` 37 ms, `_b_finish` 13,8 ms; laptop pod opterećenjem, dva tuđa Godota); ponovljen sam dvaput prolazi (`_b_meadow` 1,1–1,4 ms, `_b_muncher` 3–5 ms, `_b_finish` 1,5–2,6 ms). Te korake ova popravka ne dira. Smokeovi: `coin_offers`, `field_harvest_fast_tap`, `fixes_1016`, `hub_prewarm`, `iap_off`, `reduce_motion`, `rewarded_spots`, `season_shop_list`, `shop_boost_tracks`, `shop_booster_guard`, `shop_booster_sheet`, `shop_cosmetic_buy`, `shop_looks_v2`, `shop_nav`, `shop_open`, `shop_shell`, `shop`, `shop_support_free_coins` (ispis „row owner = looks (before U2)"), `shop_support`, `text_clip_audit`, `touch_scroll` ×5 (boosters, boosts, journal, seasons, osnovni).

## Slike (6 omjera)

`boosters_matrix_capture.gd` kroz `screen-matrix.ps1 -Offscreen` na 16:9, 19,5:9, 20:9, 21:9,
tablet 16:10 i 4:3 — 9 kadrova po omjeru (lista, kraj liste, sheet, sheet T3, sheet kupljen, sheet RM,
Support bez IAP-a, „Not available" oblačić, Support s IAP-om). Slike nisu u repou (scratch sesije);
pregledane: na 20:9 je pao opis cilja Loot kartice (ispravljeno, gore), ostalo bez sječenja i
preklapanja; sheet na 16:9 ostavlja veo iznad (pozornica se ne smanjuje ispod 880 na telefonima).

## Commitovi

- `5df5f69` — U3a: Boosters + Support (kod, art, testovi, bench, ovaj izvještaj).
- `fcc1fb5` — Docs: hash u ovoj sekciji i slike.
- `fb5cd4a` — O1 asserti u `test_iap_switch` / `test_coin_offers` (Za UZ 3), GUT 764 / 764.
- `7b440d1` — smoke-all folder kruga s PID-om iz integracije (c22bd40, #241).

Grana `claude/redesign-u3a-boosters`, nije pushana. Popravke reviewa (N-51, N-52): grana
`claude/fix-u3a-review` od `2be1d5d`, jedan commit, nije pushana.
