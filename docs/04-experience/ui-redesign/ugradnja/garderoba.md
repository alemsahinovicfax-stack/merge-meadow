---
type: tehnicko
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, garderoba, wardrobe, trail, fps, testovi]
povezano:
  - garderoba-plan
  - garderoba
  - u2-looks
  - u0a-shop-shell
  - fps-budzet-godot
  - greske-katalog
ai_sažetak: "Garderoba (Ormar) redizajn, varijanta A, ugrađena 1. 1. 2027 na grani claude/wardrobe-redesign (spojeni U2 Looks, izbacivanje Mochija i Trail v2): ShopSheet do vrha stranice, meni kategorija LooksRail bez filtera, velika bina (Pip / staza / stranica Albuma / Trail koji smjenjuje uključene ukrase), samo tvoje stvari u 3 kolone, tap = obuci odmah, Trail redovi s prekidačem (pravi Trail v2 API, isti kao Looks; izbačeni ukrasi se ne vide), bez Close, bez All off, bez ulaza iz Campa; testovi, pravi dodir, Reduce motion i A/B FPS."
---

# Garderoba (Ormar) — izvještaj ugradnje

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · dizajn: [[04-experience/ui-redesign/garderoba|garderoba]] ·
plan koda: [[garderoba-plan]] · isti dijelovi kao [[u2-looks]] · sheet: [[u0a-shop-shell]].

Grana `claude/wardrobe-redesign`. U nju su spojeni:

- `claude/u2-looks-finish` @ `78a7434` (`f77d8ea`), pa @ `a9e79f6` (`51750fa`, popravke reviewa N-63 do N-68);
- `claude/remove-mochi` @ `0e9cecc` (`c698f77`);
- `claude/trail-decor-v2` @ `fcadea8` (`6cf438e`, Trail v2: više ukrasa, sezonski ukrasi, povrat izbačenih).
  Jedini konflikt je bio u katalogu, a zadržana su oba dijela;
- integracija sljedećeg builda @ `d370cae` (`ed192fd`: U2 s Trail v2 prekidačem u Looksu, run tap po defaultu, review N-46 do N-48), da spajanje u build bude bez iznenađenja. Konflikt je opet bio samo u katalogu.

Commitovi su u § Commitovi. Nije pushano.

## Odluke koordinatora (vlasnik je dao punu autonomiju)

1. **Varijanta A.**
2. **Nema dugmeta Close / Done.** Zatvaraju X, povlačenje nadolje, tap na veo i Back, jer se izbor snima odmah.
3. **Nema „All off" u Trailu.**
4. **Nema ulaza iz Campa.** Ulazi su pločica „Looks" na polju sezone (Home) i link „Wardrobe" iz Shop › Looks.

## Šta je urađeno

| Dio | Fajl | Šta radi |
|---|---|---|
| Okvir | `scripts/ui/wardrobe_sheet.gd` | `ShopSheet` (U0a) počinje 24 px ispod vrha stranice Homea. Visina dolazi iz stranice, pa je sheet viši na visokim telefonima (nikad 1633). Zaglavlje „Wardrobe" + X, ispod „Looks only — no effect on play". Javni API je ostao (`open`, `close`, `is_open`, `pick`, `select_slot`, `close_finished`, `shop_requested`, `OPEN_GROUP`…), pa `back_nav`, `season_stage` i `guide_hub` rade bez izmjene. |
| Meni kategorija | `looks_rail.gd` (U2) | Ista traka pilula kao Shop › Looks, bez Filtera (`show_filter = false`). Roza tačka znači NEW. Pilula Trail nosi broj uključenih ukrasa (`set_count`, mjesto se drži unaprijed, pa se pilule ne pomjeraju). |
| Bina | `wardrobe_sheet.gd` | **Pip:** `LookStagePip` (U2), skin ulazi s lijeva ili desna prema redu kartica. **Meadow:** staza runa (`ItemPreview`) u boji sezone, natpis s krugom nijanse i „Hold to compare" (dok se drži, staza je bez nijanse). **Album:** nova `WardrobeAlbumStage`, stranica Journala sa zaista nađenim cvijećem i brojem „found / total". **Trail:** uključeni ukrasi se smjenjuju svake 2,4 s, nasumičnim redom kao vreća u runu, nikad isti dvaput zaredom. Čip gore lijevo kaže „✓ Wearing", „3 on" ili „No decor on". |
| Mreža | `wardrobe/wardrobe_card.gd` | 3 kolone, kartica 328 × 466. Izlog je `ShopLookWindow` (U2), pa su slike iste kao u Shopu, ime ima najviše 2 reda, dugme je „Wear" ili „✓ Wearing". U mreži su **samo tvoje stvari** + osnovna (Classic Pip, Season colors, Plain Album). Nema zaključanih kartica. |
| „+N more in the Shop" | `wardrobe/wardrobe_more_card.gd` | Jedna kartica na kraju mreže (široka kad imaš samo osnovnu, red kod Traila). Vodi u Shop › Looks na istu kategoriju. |
| Tap = obuci | `wardrobe_sheet.gd` | `apply_wardrobe` sa svim slotovima, kao Looks, i save „uskoro" (F3). Poruka se pojavi u Ormaru. Pauza ili izlaz snimaju odmah (Q-13). Izgled obučen u Shopu dok je Ormar otvoren pojavi se i u Ormaru (Q-04). Na zatvaranju: „viđeno" za NEW i skok Pipa na polju (ApplyMoment), bez druge poruke. |
| Trail | `wardrobe/wardrobe_trail_row.gd`, `wardrobe/wardrobe_trail.gd` | Red po ukrasu: sličica, ime, stanje („On · shows in runs" / „On · Frost Orchard runs" / „Off") i prekidač kao u Settingsu. Tap bilo gdje na red ga prebaci. Uključen ukras odmah izađe na binu i odigra svoj pokret. |
| Trail API (Trail v2) | `wardrobe/wardrobe_trail.gd` | Poslije spajanja `trail-decor-v2` šav je zamijenjen pravim API-jem: `GameState.set_trail_enabled` / `get_enabled_trail_ids` / `is_trail_enabled` / `trail_season_of`, bez `has_method` i bez lažnog API-ja. Isti prekidač koristi Shop › Looks. Ormar sluša samo `cosmetics_changed`, jer `trail_enabled_changed` uvijek ide odmah poslije njega, pa bi drugi slušalac samo udvostručio osvježavanje. `pick()` za druge slotove šalje `apply_wardrobe` i s trenutnim `trail` (zadnji uključeni). `apply_wardrobe` preskače slot koji je već takav, pa uključeni ukrasi ostaju (GUT). |
| Izbačeni i sezonski ukrasi | `wardrobe/wardrobe_rules.gd` | Mushroom Rings i Bunting Flags su u `cosmetics.json` → `retired`: nisu u listi slota, a učitavanje ih vrati u coine. Ormar ih ne vidi ni kad ih stari save još ima (GUT), pa nema reda „no longer sold, still yours" iz mockupa. Sezonski ukrasi (8 novih) imaju red sa „On · *sezona* runs". „+N more in the Shop" broji i zaključane sezonske, jer ih Shop › Looks pokazuje s „Unlock … first.". |
| Pravila | `wardrobe/wardrobe_rules.gd` | Prva kategorija (link iz Looksa → NEW → Pip), šta ide u mrežu, broj u Shopu, visina bine, tekstovi. Odvojeno od `UiWardrobe` (samo konstante, bez autoloada), da smokeovi smiju imenovati `UiWardrobe` (#250). |
| Ulazi | `main_menu.gd`, `shop_page_looks.gd` | Link „Wardrobe" iz Looksa otvara Ormar na kategoriji Looksa. `open_wardrobe_from_shop` čeka da polje stane (ranije fiksno 4 frejma). |
| Pip na bini | `shop/look_stage_pip.gd` (U2) | Novi način `contain`, uključen samo u Ormaru. Bina Ormara je široka i niska (16:9 ≈ 1032 × 425), a slika bine je skoro kvadratna, pa su Pip, oblaci i pahulje izlazili iznad bine preko menija. Sada Pip stane cijeli: slika se spusti, a Pip se smanji najviše ~7 % na 16:9. Dijelovi iznad vrha se ne crtaju, a pad kreće od vrha bine (#502). Ispod bine je traka u boji panela, iznad nje naslov sekcije i mreža. Priprema skina staje kad čvor izađe iz stabla (#501). |
| Brzina tapa | `shop_screen.gd`, `visual/ui_pip.gd` | Tap oblači odmah, pa svi slušaoci `cosmetics_changed` rade u frejmu tapa. Skriveni Shop više ne osvježava sve (50–65 ms), nego tek kad se uđe. Skriveni Pip rigovi (Level Path, Camp, Arena) grade novi skin tek kad se pokažu. Vidljivi (Pip na polju ispod Ormara) čekaju atlas s niti, umjesto da ga prave u frejmu tapa: to je bilo 200–300 ms pri prvom oblačenju skina (#503). |
| Poruka | `wardrobe_sheet.gd` | Nova poruka zamijeni staru, jer bi druga složena pala iza donje trake (#504). |
| Obrisano | `item_card.gd`, `wardrobe_pressable.gd`, `test_wardrobe_tabs.gd` | Stari Ormar. Iz `UiWardrobe` je izbačeno 54 mrtva simbola (tabovi, stare mjere, stari tekstovi). |

### Odstupanja od plana i mockupa

- **Donja traka ostaje vidljiva.** Ormar je sheet na stranici Homea, kao Shop sheetovi. Kad igrač ode na drugi tab, Ormar se tiho zatvori (Q-04 ponašanje od ranije), a izbor je već snimljen. Plan je tražio modal preko cijelog ekrana. Ovako Ormar radi isto kao svi ostali sheetovi.
- **Nema reda „Kept" ni natpisa „no longer sold, still yours" u Trailu.** Trail v2 Mushroom Rings i Bunting Flags vraća u coine i briše iz vlasništva, pa Ormar pokazuje samo ono što imaš. Plan i opis mockupa su označeni; slike `a04b` / `a05` pokazuju stari katalog.
- **Bina Traila je posebna bina, ne mini-run.** Uključeni ukrasi se smjenjuju na stazi iz Shopa, što liči na run (nasumično, jedan po jedan). Pravi mini-run s Pipom nije dio ovog koraka.
- **Mjere:** pilula 117 (LooksRail iz U2, ne 107). Bina je najmanje 420. Na 16:9 je ~425 px, da ispod stane 1,5 red kartica (plan § 5). Na 20:9 je ~877 px (stara je bila 300).
- **Meadow na tamnoj sezoni:** bina pokazuje pravu boju runa (boja sezone × nijansa), kako kaže spec. Na Amber Canopy je Lavender zato skoro smeđa. Kartice (pečene slike iz U2) pokazuju nijansu na njenoj „kućnoj" sezoni. „Hold to compare" pokaže razliku. Ako vlasnik želi jaču nijansu na bini, to je odluka o izgledu runa, ne o Ormaru.
- **Album na 16:9:** stranica se umanji cijela (pločica, broj i ćelije zajedno), da se natpis ne preklapa (#504).

## Reduce motion

- Sheet: trajanja idu kroz `UiMotion.dur` (ShopSheet, ~55 %). Povratak poslije kratkog povlačenja je odmah.
- Bina: stvari se mijenjaju bez pretapanja. Trail bina **ne smjenjuje ukrase sama**: stoji prvi uključeni, a redovi pokazuju sve. Prekidač skoči bez klizanja.
- Pokret ukrasa na tap ostaje, jer je to odgovor na radnju (isto pravilo kao `ItemPreview.play_decor`). Pritisak kartice (0,97 / 0,08 s) je isti kao svuda (UiMotion O7).

## Testovi

**GUT:** cijeli paket je **962 / 962** na konačnom kodu (poslije spajanja integracije `d370cae`, svjež import, bez SCRIPT ERROR). Prije spajanja integracije: 930 / 930 (Trail v2 uvezan), a prije Trail v2: 899 / 899. Četiri fajla Ormara imaju 40 testova. Novi testovi:

- `test_wardrobe_layout.gd` (12):
  - prva kategorija;
  - samo tvoje + osnovna, Trail bez osnovne;
  - broj u Shopu = ono što nemaš;
  - izbačeni ukrasi (Trail v2 `retired`) nisu u listi;
  - 3 kolone popune 1032;
  - izlog ima omjer pečene slike;
  - bina i ≥ 1,5 red na 1633 / 1840 / 2113 / 2400;
  - tekstovi;
  - meni stane bez Filtera;
  - Pip stane u nisku binu (425 / 560), a na visokoj je iste veličine kao u Looksu; pop-up Looksa je nepromijenjen.
- `test_wardrobe_tap_wear.gd` (14):
  - tap obuče odmah, a save je „uskoro";
  - zatvaranje ništa ne mijenja;
  - nema zaključanih kartica, samo link;
  - Classic skida izgled;
  - isti tap ne mijenja ništa;
  - promjena izvana (Q-04);
  - pauza snima (Q-13);
  - kategorija s linka;
  - NEW ostaje do zatvaranja;
  - raspored na 16:9 i 20:9;
  - ostaje samo zadnja poruka;
  - skriven Pip gradi novi skin tek kad se pokaže, a vidljiv ne gradi atlas u frejmu tapa.
- `test_wardrobe_trail_toggle.gd` (9), na pravom GameStateu (Trail v2):
  - red po tvom ukrasu;
  - više uključenih, a broj je isti na pilulici, bini i u zaglavlju; save „uskoro";
  - bina miješa bez ponavljanja;
  - tuđi ukras se ne uključuje;
  - promjena izvana (isti `set_trail_enabled` kao Looks);
  - tap na drugu kategoriju ne gasi uključene ukrase;
  - sezonski ukras (pravi, Frost Orchard) kaže gdje se vidi;
  - izbačeni ukras nema red ni kad ga stari save ima;
  - Reduce motion: bina miruje i pokazuje zadnji uključeni ukras.
- `test_wardrobe_close_save.gd` ostaje (F3: save na tap je „uskoro", a pauza i izlaz snimaju odmah).

**Smokeovi** (jedan po jedan, APPDATA kopija, `--audio-driver Dummy`, SCRIPT ERROR se računa kao pad).

- **Konačni kod** (grana poslije `ed192fd`, krug „g", 2. 1. 2027), 16 / 17 OK:
  - Ormar: `wardrobe_smoke`, `wardrobe_touch_smoke`, `wardrobe_shop_link_smoke`, `looks_wardrobe_q04_smoke`;
  - Trail v2: `looks_trail_switch_smoke`, `run_trail_decor_smoke`, `trail_refund_notice_smoke`;
  - Looks / Shop / Pip: `looks_review_fixes_smoke`, `shop_looks_v3_smoke`, `look_sheet_smoke`, `premium_pip_smoke`;
  - ostalo: `meta_hub_flow_smoke`, `notify_dots_smoke`, `iap_off_smoke`, `qa_fixes_smoke`;
  - **`looks_no_dead_tap_smoke` pada** („X did not close the pop-up", samo miš, samo korak „tap na prozor kartice"). To nije Ormar: pada i na U2 grani `ea1dd5e` i na integraciji `d370cae` (nalaz integracije u zajedničkim bilješkama, `looks-no-dead-tap-x-pad.md`). Smoke poslije tapa čeka fiksno 0,45 s, a pop-up Looksa pod opterećenjem (16–29 FPS, `SheetSlide` korak najviše 1/30 s) još klizi nagore, pa klik promaši X i pogodi binu. Na mirnom laptopu prolazi (krug „d", prije spajanja integracije, bio je OK). Popravka pripada U0a / U2 (čekati `is_fully_open`), ne Ormaru.
- Poslije popravki bine i tapa:
  - `wardrobe_smoke`, `wardrobe_touch_smoke`;
  - `look_sheet_smoke`, `shop_looks_v3_smoke`;
  - `premium_pip_smoke`, `pip_rig_smoke`;
  - `run_basket_back_smoke`, `hub_prewarm_smoke`.
- Krug prije toga:
  - `wardrobe_shop_link_smoke`, `qa_fixes_smoke`;
  - `looks_wardrobe_q04_smoke`, `looks_no_dead_tap_smoke`;
  - `reduce_motion_smoke`, `back_button_smoke`;
  - `iap_off_smoke`, `notify_dots_smoke`, `text_clip_audit_smoke`.

**Nizak telefon (16:9):** headless smokeovi rade na osnovnoj veličini projekta, 1080 × 1920, a to je baš 16:9, najniži telefon. Zato su `wardrobe_smoke`, `wardrobe_touch_smoke` (pravi prst) i `wardrobe_shop_link_smoke` iz kruga „g" provjera konačnog koda na 16:9: sheet od vrha stranice, meni stane, bina ~425, ≥ 1,5 red, tap, skrol, Trail red, zatvaranje. GUT `test_short_stage_keeps_pip_inside` i `test_wardrobe_tap_wear` (raspored 16:9 i 20:9) provjeravaju isto bez prozora.

**Još u redu za kapiju** (2. 1. 2027 ~02:40): kapija je rezervisana za pun `smoke-all` integracije (208 smokeova). Kad se oslobodi, automatski idu `back_button_smoke`, matrica na konačnom kodu (`matrix5`, sa sezonskim Scarecrowom na Trail bini), Reduce motion krug (`wardrobe_smoke`, `wardrobe_touch_smoke`, `reduce_motion_smoke` sa uključenim Reduce motion), sonda tapa i A/B krugovi 7 i 8. Rezultati ulaze u dopunu ovog izvještaja. Zadnji puni krugovi ovih provjera (matrica 6 omjera, `reduce_motion_smoke`, `back_button_smoke`, A/B) su na kodu `6efafcb`. Poslije toga Ormar ima samo pravi Trail API (jedan slušalac manje) i spajanja, bez izmjene puta tapa, bine ili rasporeda.

**Matrica ekrana** (`scripts/dev/wardrobe_matrix_capture.gd`, prozor van ekrana): 6 omjera (16:9, 19,5:9, 20:9, 21:9, tablet 16:10 i 4:3), po 6 slika (Pip, Pip skrolan, Meadow, Album, Trail, novi igrač). Svaka slika ima provjeru rasporeda (sheet 24 ispod vrha, mreža završava na stranici, ≥ 1,5 red): 0 problema.

Prvi krug matrice je našao 4 greške koje brojevi nisu vidjeli, i sve su ispravljene:
- Pip i snijeg iznad bine na 16:9 i 20:9 (#502);
- Album na 16:9 (#504);
- druga poruka iza donje trake (#504);
- „Tap Pip!" na ivici bine.

- `wardrobe_smoke` je prepisan:
  - mjere: sheet od vrha stranice, X, meni stane, bina, 1,5 red;
  - svaka kategorija: samo tvoje, jedna osnovna, najviše jedan link, nijedna cijena;
  - tap = obuci i Pip na polju u Blossomu;
  - X, veo, povlačenje i Back;
  - poruka u Ormaru i nijedna druga na polju;
  - Meadow „Hold to compare";
  - Album okvir;
  - Trail red s prekidačem;
  - 9 kategorija iz demo kataloga i demoN 1 / 5 / 30.
- Novi `wardrobe_touch_smoke`, pravi prst (`TouchDrive.phone`: dodir kroz `Input`, kao Android, s emuliranim mišem):
  - pločica Looks;
  - skrol preko kartice ne oblači;
  - tap obuče;
  - swipe ne mijenja stranicu huba;
  - pilula Meadow i Hold to compare;
  - Trail red uključi i isključi;
  - povlačenje zaglavlja i tap na veo zatvaraju.
- `wardrobe_shop_link_smoke`: „+N more" vodi u Shop › Looks na istu kategoriju (Pip i Meadow), a „Wardrobe" iz Looksa vraća na nju.
- Prilagođeni su `premium_pip_smoke`, `iap_off_smoke`, `notify_dots_smoke` i `qa_fixes_smoke` (Q-09 je sada meni kategorija). Snimci i sonde koji su zvali stari API su također prilagođeni: `fps_spike_probe`, `wardrobe_capture`, `notify_dots_capture`, `hidden_work_probe` i `ui_redesign_capture`.

## FPS A/B

`scripts/dev/wardrobe_ab_bench.gd` pokreće iste korake na starom (`c698f77`, kopija u scratch folderu) i novom Ormaru, samo kroz API koji imaju oba. Rezultat je headless, dakle CPU, u ms.

| Mjera (ms, prosjek 4 ponavljanja) | Stari Ormar | Novi, prije popravke tapa | Novi, konačno |
|---|---|---|---|
| Otvaranje (poziv) | 17,0 / 6,5 | 19,4 / 17,0 | 46,6 / 11,4 |
| Zatvaranje (poziv) | 93 / 53 | 1,0 / 0,9 | 1,1 / 4,2 |
| Promjena kategorije | 23,4 / 18,1 | 37,1 / 24,7 | 26,2 / 18,6 |
| Tap na karticu (poziv) | 15 / 7 | 136 / 141 | 30,1 / 21,2 |
| Tap, prvi frejm | 7 / 5,4 | 27 / 24 | 7,7 / 4,2 |
| Mirovanje, frejm | 8,5 / 7,3 | 8,1 / 7,8 | 9,5 / 6,9 |
| Skrol, frejm | 7,2 / 6,8 | 7,1 / 7,4 | 7,4 / 6,7 |

Dva kruga po stupcu. Laptop je dijelio RAM s Dockerom, pa su krugovi nemirni. Na primjer, otvaranje 46,6 u prvom krugu ima jedno ponavljanje od 99 ms, a u drugom je 11,4.

- Stari Ormar je na tap samo birao, a oblačio je na zatvaranju (53–93 ms). Novi oblači na tap. Tap plus zatvaranje je sada ~25–35 ms, a prije je bio ~65–105 ms.
- Sonda `scripts/dev/wardrobe_tap_probe.gd` mjeri svakog slušaoca `cosmetics_changed` posebno. Ona je našla odakle je tap bio 136 ms:
  - skriveni Shop je osvježavao sve (50–65 ms);
  - skriveni Pip rigovi 3–6 ms svaki;
  - vidljiv Pip na polju ispod Ormara je pri prvom oblačenju skina pravio atlas u frejmu tapa (200–300 ms).

  Poslije popravke (#503) je najsporiji slušalac ~6 ms.
- Mirovanje i skrol su isti kao kod starog: nova bina je veća, ali miruje kad se ne dira, a kartice su pečene slike iz U2.

## Za katalog

Dodano u `greske-katalog.md` (#495–#504):

- #495 `bind()` dodaje argumente **poslije** argumenata signala;
- #496 PopupToast u testu: tekst pilule je providan prvi frejm;
- #497 UiWardrobe → GameState ruši `-s` smokeove (ponovo #250): pravila sa stanjem su u `WardrobeRules`;
- #498 ShopSheet panel je 64 px viši od `sheet_h` (namjerno, zaobljenje ispod ekrana);
- #499 `FieldWardrobeButton` sluša samo miš: prst u smokeu ide kroz `TouchDrive.phone`;
- #500 link „Wardrobe" iz Looksa preko huba nije slao kategoriju;
- #501 LookStagePip priprema poslije izlaska iz stabla daje `get_tree()` null;
- #502 bina iz Looksa u širokom i niskom okviru izlazi iznad sebe;
- #503 „obuci na tap" plaća sve slušaoce u frejmu tapa;
- #504 fiksni pikseli u okviru promjenljive visine (Album, poruke).

## Commitovi

Sve je na grani `claude/wardrobe-redesign`, nije pushano:

1. `afaa16b` — redizajn (varijanta A): sheet, meni, bina, tap = obuci, Trail šav, GUT.
2. `ccbb1b0` — smokeovi, pravi dodir, A/B bench i matrica ekrana.
3. `6efafcb` — popravke iz matrice i sonde tapa: `contain` na bini, Album, jedna poruka, cijena tapa (Shop, skriveni i vidljivi Pip).
4. `dd4cc6d` — izvještaj, `garderoba-plan` zatvoren, katalog #495–#504.
5. `51750fa` — spojen U2 @ `a9e79f6`; `6cf438e` — spojen Trail v2 @ `fcadea8`.
6. `5de836b` — pravi Trail API umjesto šava, testovi na pravom GameStateu, izbačeni i sezonski ukrasi.
7. `ed192fd` — spojena integracija @ `d370cae`.
8. Ovaj izvještaj s rezultatima na konačnom kodu (GUT 962 / 962, smokeovi 16 / 17, `looks_no_dead_tap` je U2 / U0a), plan i dizajn doc usklađeni s Trail v2.
