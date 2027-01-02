---
type: tehnicko
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, shop, looks, u2, wardrobe, fps]
povezano:
  - _index
  - u0a-shop-shell
  - u5-art
  - shop-looks
  - fps-budzet-godot
  - greske-katalog
ai_sažetak: U2 · Shop › Looks v3 — odobreni mockup ugrađen (+ review N-63–N-68 i N-72 popravljen, Trail v2 uključen: prekidač On / Off, zaključani sezonski ukrasi N-70 — 1. 1. 2027; smokeovi čekaju da pop-up stane prije tapa na X, meni filtera ispod trake tabova #522 — 2. 1.) (kartice s prozorom, pop-up stavke s binom i Pipom, Wear / Wearing / Take off kroz apply_wardrobe, Q-04) + završetak 31. 12. (sesija U0a): vlasnikov „klik ne radi" (stari Looks: kupljeno = ugašeno „✓ Yours", prozor bez radnje — nije bag unosa, ima ga i master), meni kategorija umjesto duge liste, Album vidljiv, nijedan mrtav tap, pečenje 163 slike, testovi i FPS.
---

# U2 · Shop › Looks v3 — izvještaj

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · plan: `plan-ugradnje.md` § 6.5 · spec:
`design/ui-redesign/shop-looks/spec.md` · školjka: [[u0a-shop-shell]] · umjetnost: [[u5-art]] · FPS
pravila: [[fps-budzet-godot]] § 9.

> **Stanje 2026-12-31 (veče):** U2-a kod (sesija mock-shop-looks) završila je sesija U0a na grani
> `claude/u2-looks-finish`: vlasnikov bag, meni kategorija, pečenje, širina stranice u hubu, testovi i
> FPS. Commitovi u § Commitovi. Nije pushano.

Grana `claude/redesign-u2-looks` (od integracije `2bd8bff`): `8a0a38d` (#241, smoke-all folder po
PID-u, iz `ba65ddf`), `8e1e2b7` (U2-a kod), `2ed172b` (spojen `e3a55ae`, U3a review N-51 / N-52:
vlasnik reda Free coins `UiShopV2.FREE_COINS_PAGE` prebačen na `"support"`). Završetak: grana
`claude/u2-looks-finish` od `2ed172b`, spojen lokalni vrh integracije `bd2049a` (`f1e3917`, bez konflikta).

## Vlasnikov bag (31. 12. ~09:30): „kad kliknem da kupim ili na prozor skina, ništa se ne dešava"

Vlasnik je igrao kopiju integracije `bd2049a` na laptopu (`C:\Users\Alem\mm-play`, prozor 414 × 900,
mišem, kopija njegovog savea).

**Reprodukcija** (sonda `looks_click_probe.gd`, nije u repou: prava igra iz glavne scene, prozor
414 × 900 van ekrana, kopija vlasnikovog savea iz `mm-play`; pravi klik mišem kroz
`Input.parse_input_event` — kretanje, pritisak, 90 ms, puštanje, device 0 — i pravi
`InputEventScreenTouch` kroz `TouchDrive.phone`; uz svaki klik spisak kontrola ispod tačke i slika ekrana):

| Šta | Miš | Prst |
|---|---|---|
| Tab Shop, tab Looks | radi | radi |
| Pip Blossom (nije kupljen) — dugme 2 500 | 1. klik: tamna potvrda „✓ 2,500" + traka 3 s; 2. klik: kupljeno, Pip ga nosi | isto |
| Prozor kartice Pipa | samo potpis Pipa (mala animacija), ništa se ne otvara | isto |
| Trail ukras (vlasnik ima svih 6) — dugme „✓ Yours" | **ništa** (dugme ugašeno: `owned` nije tap) | **ništa** |
| Prozor Trail kartice | ukras kratko skoči (jedva se vidi) | isto |
| Okvir Albuma (vlasnik ima sva 3) — dugme i prozor | **ništa** | **ništa** |

Klik je stigao do dugmeta u svakom slučaju (ništa ga ne prekriva, `SceneRouter` nije blokiran, pokrov
pripreme huba se gasi na pritisak). **Uzrok nije unos nego stari Looks (v2):** kupljena stvar ima
ugašeno „✓ Yours" (u Shopu se ne može obući — samo u Ormaru), a tap na prozor nema radnju (nema
pop-upa; Pip odigra potpis, okvir Albuma ni to). Vlasnikov save ima svih 6 Trail ukrasa i sva 3 okvira
Albuma, a nijedan Pip skin — zato je skoro svaki njegov klik bio mrtav. **Nije regresija** U0a / U3a /
U0b: isto ponašanje ima i master (`ShopBuyButton.is_tappable`: `owned` samo uz `owned_tappable`;
`ItemPreview._gui_input`: samo potpis Pipa). U2 (v3) to rješava: tap na karticu otvara pop-up, kupljeno
dugme je „Wear", a ovaj završetak dodaje da ni „✓ Wearing" nije mrtav (§ Nijedan mrtav tap).

**Test koji ga hvata:** `scripts/dev/looks_no_dead_tap_smoke.gd` — pravi hub (glavna scena), save kao
vlasnikov (9 759 coina, 6 Trail ukrasa i 3 okvira, nosi Windmill i Gold, bez Pip skinova). Za svaku
kategoriju menija (pilula = pravi tap) i SVAKU karticu, mišem pa prstom: tap na prozor mora otvoriti
pop-up te stvari (X ga zatvori), tap na dugme mora dati vidljivu reakciju (potvrda kupovine · Wear →
nošeno · „✓ Wearing" → pop-up · premalo coina → oblačić). Kupovina se ne dovršava (coini ostaju).
Na `bd2049a` pada već na prvom prozoru (nema pop-upa) i na „✓ Yours". Rezultat u § Testovi.

## Meni kategorija (vlasnik 31. 12.: „meni unutar taba Looks … a ne da se skrola 4 km")

- Traka sekcija iz mockupa (`LooksRail`, pilula po slotu + Filter) je sada **meni**: pilula bira
  kategoriju i vidi se **samo ta sekcija** (ostale su sagrađene, ali skrivene). Nema više scroll-spyja ni
  skoka; lista jedne kategorije je kratka (Pip 9 kartica, Meadow 5, Album 3, Trail 6).
- Kategorije su slotovi iz `cosmetics.json` (redom): **Pip · Meadow · Album · Trail**. Album (okviri
  Journala) više nije skriven: Journal (U4) crta nošeni okvir (`JournalFrameStyle`), a vlasnik ih ima
  kupljene — u v2 su se vidjeli, pa bi skrivanje izgledalo kao gubitak. Album kartice i pop-up koriste
  `ItemPreview` (vrsta `album`), kao Meadow / Trail u U2-a.
- **Prva kategorija u sesiji igre:** ona s NEW stvarima (prva po redu menija), inače Pip. Poslije se
  **pamti zadnja** dok igra radi (`static var` stranice — preživi novu gradnju Shopa, npr. poslije runa);
  automatski izbor pri prvoj posjeti se isto pamti. Tačka NEW na pilulici i dalje kaže gdje ima novog.
- Spotlight („NEW IN THE MEADOW") stoji samo u kategoriji svojih stvari.
- Promjena kategorije: zvuk `ui_tap` (pilula, kao do sada), novi sadržaj se **pretopi** 0,2 s
  (`UiMotion.TAB_SEC`, K7 kao sadržaj taba Shopa; uz Reduce motion kraće i bez pomaka). Ako je meni bio
  zalijepljen (lista skrolana), nova kategorija počinje odmah ispod njega; inače se lista ne pomjera.
- Filter (All / Not yours yet / Yours) radi unutar kategorije; „Nothing here yet" kao do sada.
- Ormar · „More in Shop" (`scroll_to_slot`) prvo izabere kategoriju slota, pa skrola na stvar.
- **Back i promjena taba** rade kao drugdje: kategorija nije nivo navigacije (Back zatvori pop-up /
  meni filtera, pa ide na Home kao sa svake stranice huba); povratak na tab Looks zatekne istu kategoriju.

## Nijedan mrtav tap

- Kartica u stanju „✓ Wearing" (i svako drugo stanje dugmeta bez radnje): dugme pušta dodir kartici
  ispod, pa tap otvori pop-up (tamo je Take off). `ShopBuyButton.pass_when_idle` (Looks ga uključi):
  ugašeno dugme ima `MOUSE_FILTER_IGNORE`; `ShopCard._card_input` preskače dodir na dugmetu samo kad
  dugme samo prima dodir. Ostale kartice (Boosters, Seasons, Support) ne mijenjaju ništa.

### Smoke je tapkao X dok pop-up još klizi (2. 1. 2027, `9166e9f`)

- **Simptom (integracija, `ea1dd5e`):** `looks_no_dead_tap_smoke` u `[mouse]` režimu povremeno pada
  na „X did not close the pop-up" (3 od 3 puta), u `_check_card()` korak 1.
- **Uzrok:** smoke je poslije otvaranja pop-upa čekao fiksnih 0,45 s pa kliknuo X. `SheetSlide` prva
  2 frejma drži sheet ispod ekrana i pomjera najviše 1/30 s po frejmu, pa na ~13–16 FPS klizanje traje
  duže od `T_IN` (0,32 s). Klik padne 60–200 px ispod mjesta gdje X stane, u `SheetPreview`. Na ~22 FPS
  (40 ms) se ne vidi: ease-out do tada skoro dovede panel na mjesto.
- **Popravka:** `ShopSheet.is_fully_open()` (kao `SeasonSheet.is_fully_open`): otvoren, ne zatvara se,
  nema klizanja ni tweena vraćanja, ništa se ne vuče. Resize u `shop_sheet.gd` koristi istu provjeru,
  pa igra radi isto. Smokeovi čekaju to (najviše 4 s, pa poruka „did not settle") prije tapa na X ili
  dugme u pop-upu: `looks_no_dead_tap`, `looks_review_fixes`, `looks_trail_switch`, `shop_looks_v2`,
  `shop_looks_v3`, `look_sheet`. `back_button` već čeka `SeasonSheet.is_fully_open`; `touch_scroll`,
  `shop_shell`, `wardrobe` ne tapkaju Looks pop-up poslije fiksnog čekanja.
- **Provjera** (`smoke-all -FrameDelayMs`, jedan radnik):

  | Šta | Kašnjenje frejma | Rezultat |
  |---|---|---|
  | Stari smoke (`ea1dd5e`) | 40 ms (~22 FPS) | prolazi (ne reproducira) |
  | Stari smoke (`ea1dd5e`) | 70 ms (~13 FPS) | **pada**: 2 × „X did not close the pop-up" `[mouse]` |
  | Novi `looks_no_dead_tap` | 40 ms | 5 / 5 OK (miš + prst u svakom) |
  | Novi `looks_no_dead_tap` | 70 ms | 3 / 3 OK |
  | Ostalih 5 promijenjenih | 40 ms | 5 / 5 OK |
  | 9 Looks / Shop smokeova | 0 | 9 / 9 OK |
  | GUT | — | 898 / 898 |

- **#512 ponovo:** „X did not close" pod gušenjem (malo RAM-a) je vjerovatno isti uzrok: gušenje
  spusti FPS, a fiksno čekanje tapne pop-up u pokretu. Sad smoke čeka da pop-up stane.

## Trail v2 u Looksu (N-71, N-70; 1. 1. 2027)

Trail v2 (`claude/trail-decor-v2` @ `fcadea8`, sesija design-b25) spojen u ovu granu (`6ce9f8f`, bez
konflikata). Trail sad nosi više ukrasa odjednom, ima 8 sezonskih ukrasa (2 000 coina, vide se samo u runu
svoje sezone), a Mushroom Rings i Bunting Flags su izbačeni (povrat coina pri učitavanju). Looks je do sada
nosio jedan ukras: „Wearing" je imao samo zadnji, a Wear / Take off kroz `apply_wardrobe` gasio je sve
ostale (review N-71). Šav koji je stajao pripremljen (`MULTI_WEAR_SLOTS`) sad je uključen.

### Prekidač On / Off (N-71)

- **Koji slot:** `UiShopLooks.is_multi_wear(slot)` = `CosmeticCatalog.is_multi_slot(slot)`
  (`"multi": true` u `cosmetics.json`). Konstanta `MULTI_WEAR_SLOTS` je obrisana: slot dolazi iz kataloga.
- **Dugme:** kupljeni ukras ima prekidač u dugmetu: „Wear ○" (breskva, siva staza, kružić lijevo) /
  „Wearing ●" (blijeda breskva, mint staza, kružić desno). Oba lica imaju sjenu, oba se tapkaju.
  Kružić klizi 0,15 s (kao prekidač u Settings); uz Reduce motion skoči. Lica `SWITCH_OFF` /
  `SWITCH_ON` u `UiCoinPrice`, stanja `SWITCH_OFF_STATE` / `SWITCH_ON_STATE` u `UiShopV2`.
- **Kartica:** tap na prekidač uključi / isključi samo taj ukras (`GameState.set_trail_enabled`).
  Značka nošenja i „Wearing" su na svim uključenim karticama.
- **Pop-up:** jedan prekidač pune širine (`LW`), bez „Take off". ‹ › na drugu stvar: kružić odmah stoji
  na njenom stanju (ne klizi od prošle).
- **Kupovina (T4):** kupljeni ukras se uključi uz ostale; Shop ga više ne vraća (vraćanje kroz
  `apply_wardrobe` bi ugasilo sve ostale). Ostali slotovi kao prije (kupi → „Wear").
- **Toast:** uključi → „Runs show {title}"; isključi → „{title} left your runs" (`toast_off` iz kataloga).
- **Drugi slotovi:** Wear Pip skina ide kroz `apply_wardrobe`; Trail u pendingu je zadnji uključeni, pa
  `apply_wardrobe` Trail ne dira (isti izbor). Test to provjerava.

### Zaključan sezonski ukras (N-70)

Sezonski ukras sezone koju igrač nema prije se prodavao kao svaki drugi: cijena, pa „Didn't go through"
(kupovina vrati „Unlock … first." i ne troši coine). Sad:
- `UiShopLooks.locked_reason(id)`: "" ako je tvoj ili `GameState.is_cosmetic_for_sale(id)`; inače
  `GameState.cosmetic_locked_reason(id)` („Unlock Frost Orchard first.").
- `item_state` tada daje `LOCKED_STATE` (ravno lice bez sjene, katanac — isto lice kao „🔒 Unlock" drugdje u
  Shopu). Na kartici piše ime sezone (uska kartica: katanac + „Frost Orchard"), u pop-upu cijeli razlog.
- Tap: drhtaj + `ui_denied`, nema potvrde ni kupovine, nikad „Need N more coins". Na kartici oblačić
  iznad dugmeta kaže razlog (isti oblačić kao „Need N more coins", `ShopPurchaseFlow.locked_feedback` /
  `show_note`). U pop-upu razlog već piše na dugmetu pune širine, pa tap nema oblačić (na prvoj slici je
  oblačić prekrivao red „Looks only — no …" ispod naslova).
- Kad se sezona otključa, kartica pri sljedećem osvježenju Shopa ima cijenu.
- Ako kupovina ipak stigne do GameStatea i vrati razlog (npr. sezona se zaključala između), oblačić kaže
  taj razlog umjesto „Didn't go through".

### HOME_SEASONS i slike

- `HOME_SEASONS`: bez `trail_mushroom_ring` i `trail_bunting`; 8 sezonskih ukrasa, svaki u svojoj sezoni
  (scarecrow → Country Bloom, iceberg → Frost Orchard, firefly_jar → Lantern Meadow, acorn_house → Amber
  Canopy, moon_chimes → Moonlit Warren, lighthouse → Coral Tide, star_pinwheel → Starfall Glade,
  ember_brazier → Ember Fen). Stvar koje nema u tabeli pada na svoju sezonu iz kataloga
  (`CosmeticCatalog.get_item_season`).
- **Pečenje:** U2 pečenje (`design/ui-redesign/bake/looks.json`) peče samo skinove (izlog i bina, 9 skinova).
  Trail kartice i pop-up crtaju ukras iz SVG-ova runa (`ItemPreview` → `TrailDecorArt`,
  `data/cosmetics/trail_decor.json`), pa za 8 novih ukrasa nema šta da se peče: njihovi SVG-ovi i `.import`
  stigli su s Trail granom. Slike izbačenih ukrasa je Trail grana već obrisala; u `assets/` i `_bake.json`
  nema ostataka (`mushroom_ring` / `bunting` — 0 pogodaka).

## Red Free coins: getter školjke

`shop_screen.get_free_coins_row()` pita stranicu vlasnika (`_page(UiShopV2.FREE_COINS_PAGE)`), ne Looks.
Looks više nema `get_free_coins_row()`.

## Stranica Shopa u hubu bila je šira od ekrana (nađeno na slikama menija)

Slike menija s vlasnikovim saveom (prozor 414 × 900, pravi hub): čip „0 / 8" / „All yours" desno u
zaglavlju sekcije izlazio je iz ekrana. Mjerenje u hubu: `TabPage_Looks` 1 128 px, ostale stranice i
Shop 1 080. Uzrok u školjci (`shop_screen.gd`): prelaz taba je pomicao stranicu preko `position.x`
(klizanje 48 px). Stranica je full-rect na anchorima, a `position` na takvom Controlu preračuna
offsete iz trenutne širine — hub gradi Shop dok je on još uži od ekrana, pa je prikazana stranica
zauvijek ostala 1 080 + 48. Kartice se nisu raširile (mreža fiksne širine), zaglavlje i jest (puni red).

Popravka: `ShopScreen._set_page_x()` pomjera oba offseta jednako (i za klizanje, kroz `tween_method`),
širina uvijek prati Shop. Provjera u `looks_no_dead_tap_smoke` (`_check_widths`): sve 4 stranice široke
kao Shop, nijedna vidljiva sekcija Looksa ne izlazi iz ekrana. Bez popravke pada (rezultat u § Testovi).

## Review U2 (N-63–N-68, 1. 1. 2027)

Statički review (`review-bug-security.md` § 2i, sesija review-bug-sec, na `78a7434`) našao je 1 važan
i 5 sitnih nalaza. Novi `looks_review_fixes_smoke` (pravi hub, pravi `InputEventScreenTouch`) na kodu
prije popravki pada na svih šest; poslije popravki rezultat je u § Testovi.

| Nalaz | Šta je bilo (izmjereno smokeom prije popravke) | Popravka | Commit |
|---|---|---|---|
| **N-63** (važno) | filter „Not yours yet", 4 brza tapa na dugme kartice: kupljeni `pip_blossom` **i** `pip_sky` (20 000 → 15 500) | kartice koje su se vidjele pri izboru filtera / kategorije ostaju vidljive do sljedećeg izbora (filter, kategorija, posjeta, tab) — kupljena ne nestane ispod prsta | `42554d7` |
| N-64 | potvrda iz pop-upa ostala poslije X; jedan tap na karticu kupio `pip_frost` | `closing` pop-upa otkaže potvrdu | `930bfcb` |
| N-65 | poslije kupovine u pop-upu › na `pip_acorn`: dugme crta „✓ Yours", stanje `coins.buy` | `ShopBuyButton.reset_buying()`; `LookSheetButtons` ga zove kad se stvar promijeni | `1708fe2` |
| N-66 | Back s otvorenim menijem filtera: hub na Home (stranica 2) | meni hvata `WM_GO_BACK_REQUEST` kao ShopSheet (`note_back_handled`, `close`) | `58b58c7` |
| N-67 | meni kategorija z 0, meni filtera z 2, slike kartica do z 18 | meni z 19 (`TAG_Z + 1`), filter 20; ispod pop-upa (21). Filter na 20 bio je u ravni s trakom tabova: sad oba menija 19 (§ N-67 i traka tabova) | `3fd38de` · `46b8714` |
| N-68 | brz prelaz Meadow → Trail, pa Ormar na Meadow: alfa 0,48 | `_apply_category` prekine pretapanje i vrati alfu 1 svim grupama i Spotlightu | `5a0efcd` |

Test: `9989233` (`scripts/dev/looks_review_fixes_smoke.gd`). Prijedlog reviewa da se blokada tapa iz
N-49 premjesti iz `BoostBuyButton` (U3b) u `ShopBuyButton` nisam uradio: dugme traka nije moje, a za
Looks su dovoljne popravke iznad (kupljena kartica ostaje na mjestu, dugme ne nosi „✓" na drugu stvar).

### N-67 i traka tabova (2. 1. 2027, #522)

- **Simptom (pun krug integracije, 206 / 208):** `fixes_1016_smoke` pada svaki put: „Shop tab bar z 20
  must be above looks content (max 20)" (`fixes_1016_smoke.gd:392`, provjera iz #40: štand iznad svega na
  listi, jer GL Compat na laptopu ne reže `clip_contents`).
- **Uzrok:** N-67 (`3fd38de`) je meni filtera stavio jedan iznad domaćina trake (`z_index = 1` → 20),
  u ravni s `ShopScreen.TAB_BAR_Z` 20. Na ekranu se još ništa nije vidjelo: traka tabova je u stablu Shopa
  poslije stranice (indeks 5 prema 2), pa pobijedi izjednačenje, ali je red visio samo o redoslijedu u stablu.
- **Popravka (`46b8714`):** meni filtera nema svoj z: dijeli z 19 domaćina s trakom kategorija i crta se
  iznad nje jer je dodan poslije nje (isti roditelj, indeks 1 prema 0). Kartice 18 · oba menija 19 ·
  traka tabova 20 · pop-up 21 (integracija je isto probala A/B).
- **Test (`5eb1458`):** korak N-67 u `looks_review_fixes_smoke` sad traži i menije strogo ispod
  `TAB_BAR_Z` i meni filtera iznad trake kategorija (veći z, ili isti z i kasnije dijete). Pada na
  `d9f4f74` („menus (z 19 / 20) must stay under the Shop tab bar"), kao i `fixes_1016`.
- **Slike** (prozor van ekrana 414 × 900, pravi klik na Filter; meni za poređenje pomjeren kodom):
  otvoren meni prekriva sliku kartice Frost Pip (NEW i Pip ispod njega); pomjeren na traku kategorija
  prekriva Album / Trail / Filter; pomjeren na traku tabova je ispod Boosters / Support i tende (i prije
  popravke, zbog redoslijeda u stablu); pop-up koji klizne preko njega ga potpuno prekrije.
- **Provjera:** `fixes_1016`, `looks_review_fixes`, `looks_no_dead_tap`, `shop_looks_v3`, plus
  `shop_looks_v2`, `look_sheet`, `looks_trail_switch`, `shop_shell`: 8 / 8 OK; GUT 898 / 898.

## Review krug 4: N-72 i cijena zatvaranja (N-64), 1. 1. 2027

Review krug 4 (`afbf447`, § 2l) zatvorio je N-63–N-68 i dodao jedan sitan nalaz i jednu napomenu.

- **N-72 (sitno, UX; postojalo i na `78a7434`).** Kupovina zadnje od najnovijih stvari iz mreže skloni
  Spotlight (288 + 10 + 44 = 342 px) u frejmu tapa, pa mreža skoči gore. Tap 3 padne na prozor kartice
  ispod i otvori njen pop-up; tap 4 najviše naoruža potvrdu (coini su sigurni).
  - Izmjereno (`looks_review_fixes_smoke`, novi korak, na `a9e79f6`): kartica `trail_flower_arch` pomjerena
    −342 px, brzi tapovi otvorili pop-up `trail_windmill`.
  - Popravka (`49b94c9`): Spotlight pokazuje ono što je zapamćeno pri zadnjem izboru igrača (kategorija,
    filter, posjeta, tab) — isto pravilo kao `_filter_view` iz N-63. Do sljedećeg izbora ne mijenja ni
    visinu ni broj u tekstu („6 new looks beside the run lane"). Sljedeći izbor ga skloni ako novih nema.
  - Poslije: kartica pomjerena 0 px, ništa drugo se ne otvori ni naoruža (tap 3 i 4 pogode kupljenu
    stvar: Wear, pa njen pop-up — besplatno i povratno, kao N-63).
- **Napomena uz N-64: cijena X-a.** `flow.cancel_confirm()` pri zatvaranju pušta cijeli `refresh_shop`
  (sve 4 stranice) u frejmu tapa. Mjereno u pravom hubu, 15 puta, headless na ovom laptopu (skripta
  `looks_cancel_cost_probe.gd` u scratchpadu): **medijan 21–54 ms** (zavisi od opterećenja laptopa).
  Popravka (`7e22b34`), kao U1 na Seasons (N-59): potvrda dok je pop-up otvoren može biti samo njegova
  (id ili SKU Sir Pipa), pa se osvježe samo kartica te stvari i red pop-upa — **medijan 1,4 ms** u istom
  mjerenju. Ako je potvrda tuđa (ne bi trebalo da se desi), ide stari `cancel_confirm()`.
- Test: `272d5c5` (korak N-72 u `looks_review_fixes_smoke`; N-64 korak i dalje provjerava da se
  potvrda otkaže i da jedan tap na karticu ne kupi).

## Urađeno

### Nova stranica Looks (`scripts/ui/shop/shop_page_looks.gd`, 420 → 829 linija)

Redom odozgo: **meni kategorija** (`LooksRail`: pilula po slotu + Filter, zalijepi se ispod tende;
od završetka 31. 12. bira kategoriju, vidi § Meni kategorija) · **Spotlight** (najnovije nekupljene
stvari, bez odbrojavanja i bez „limited time" — Pillar 2; samo u svojoj kategoriji) · sekcije
`LooksSlot_<slot>` (zaglavlje s medaljonom i „2 / 8", mreža 2 kolone `ShopLookCard`; vidi se samo
izabrana) · kraj (Ormar + „New looks arrive with updates."). U2-a je Album gradio skriven; završetak ga
pokazuje kao kategoriju.

| Fajl | Šta je |
|---|---|
| `scripts/ui/shop/shop_page_looks.gd` | Stranica: gradnja po koracima, traka/Spotlight/sekcije, filter, NEW i tačke, kupovina i nošenje kroz `ShopPurchaseFlow`, skok na slot (Ormar · „More in Shop") |
| `scripts/ui/shop/shop_look_card.gd` | `ShopLookCard` — kartica mreže (prozor s bakeanom pozadinom, ime, cijena `UiCoinPrice` „LC", NEW, stanje Wear/Wearing); zamjenjuje obje stare kartice |
| `scripts/ui/shop/shop_look_window.gd` | Prozor kartice: pozadina + prednji plan iz pečenja, Pip u prozoru, `hop()` = `stage_hop` |
| `scripts/ui/shop/look_sheet.gd` | `LookSheet` (ShopSheet) — pop-up stavke: bina, ‹ › kroz slot, Wear / ✓ Wearing / Take off, oblačić „Tap Pip!", isprobavanje tek kad se sheet smiri |
| `scripts/ui/shop/look_sheet_buttons.gd` | Dugmad pop-upa (Wear / Wearing / Take off, cijena „LW/LH/LT") |
| `scripts/ui/shop/look_stage_pip.gd` | Bina: nebo/pozadina/prednji plan, dijelovi (`PartMotion`, ≤ 24), Pip šeta na mjesto, potpis skina, `pip_pop` na tap |
| `scripts/ui/shop/looks_rail.gd` | `LooksRail` — meni kategorija (pilule + Filter), tačke NEW; pilule se stisnu da sve stanu (`fit_level`: puna → zbijena → bez ikone) |
| `scripts/ui/shop/looks_filter_menu.gd` | `LooksFilterMenu` — All / Not owned / Owned |
| `scripts/visual/ui_shop_looks.gd` | `UiShopLooks` — tokeni, tekstovi, statički pomoćnici (stavke slota, redoslijed dijelova) |
| `data/cosmetics/look_stages.json` | Okvir, šetnja, crop kartice/bine, tabela pokreta, 9 redova bine (po skinu) s „about" |
| `design/ui-redesign/bake/looks.json` | Manifest pečenja (grupa „looks", 9 skinova: kartica back/front, bina sky/back/front, dijelovi sky/back/fx) |

Obrisano (`git rm`): `scripts/ui/shop_cosmetic_card.gd`, `scripts/ui/shop_premium_look_card.gd` (+ `.uid`).

### Wear / Wearing / Take off i Q-04

- Wear i Take off idu kroz `GameState.apply_wardrobe` s cijelim stanjem slotova (F3: save odgođen 0,5 s,
  kao zatvaranje Ormara), pa ih Ormar pri zatvaranju **ne vraća** (Q-04).
- **Wear poslije kupovine** (spec: „namjerno jedan tap više"): ekonomija (`buy_with_coins`) i dalje
  oblači pri kupovini, pa stranica poslije uspješne kupovine coinima vrati prethodno nošenu stvar
  (`apply_wardrobe`); dugme pokaže „Wear". Sir Pip (IAP) i dalje oblači odmah.
- Isprobavanje na bini (apply + zvuk `wear`) tek kad se pop-up smiri (`opened`), ne usred animacije.

### `item_preview.gd` (Meadow pregled)

- LowRamMode od početka (N-19, `_until_may_request`).
- `pip_pop` na tap Pipa; tap na ukras staze pušta `ui_tap` prije `hop()`.

### Red „Free coins" izbačen iz Looksa

Po odluci koordinatora (U3a ga seli u Support, J2 je isključen): izbačeni korak `_add_free_coins_row`,
stanje, signali AdManagera, `on_enter` i bilježenje ponude u `on_shown`. Ostao je samo
`get_free_coins_row() -> null`, jer školjka (`shop_screen.gd`) do spajanja s U3a pita Looks. U3a
(`7b440d1`) gradi red u Supportu kad Looks više nema `_add_free_coins_row`.

### Podaci

- `cosmetics.json`: dvije Meadow nijanse (tint) ublažene (`wardrobe_smoke`,
  `test_meadow_tints_read_but_stay_soft`).
- Dijelovi `s-sun` / `g-sun` izbačeni iz manifesta i tabele pokreta: to su id-jevi radialGradienta, ne
  crteži (pečenje 1 dalo prazne PNG-ove).

### Smokeovi i testovi

| Fajl | Šta provjerava |
|---|---|
| `scripts/dev/shop_looks_v3_smoke.gd` | Pravi ScreenTouch: raspored (4 pilule stanu pored Filtera), meni (tap = samo ta kategorija, `ui_tap`, pretapanje, kraća lista, zalijepljen meni → kategorija odmah ispod njega), kategorija u sesiji i prva s NEW, filter u kategoriji, pop-up (otvaranje, bina, potpis + `pip_pop`, šetnja, ‹ › samo Wear), kupi → ostaje staro → Wear → Wearing (F3 + toast) → Take off, kratki oblačić, Meadow pregled, RM |
| `scripts/dev/looks_no_dead_tap_smoke.gd` | Vlasnikov bag: pravi hub, save kao vlasnikov, svaka kategorija i svaka kartica, mišem pa prstom — prozor otvara pop-up, dugme reaguje (§ Vlasnikov bag); stranice Shopa široke kao Shop, Looks ne izlazi iz ekrana |
| `scripts/dev/look_sheet_smoke.gd` | Pop-up na 6 visina stranice, ‹ › petlja i brzo ‹›‹, tapovi bine (nebo = potpis, sredina = `ui_tap`), ≤ 24 dijela u pokretu, zatvaranje parkira, RM |
| `scripts/dev/looks_wardrobe_q04_smoke.gd` | Hub + Ormar: nošenje/skidanje u Shopu, kupi pa obuci, izlaz i povratak — Pip zadrži izbor iz Shopa (**treba QA fix `67733a6`**) |
| `scripts/dev/shop_looks_bench.gd` | FPS A/B: build, enter, idle, scroll, sheet_open, sheet_idle, sheet_step + VRAM |
| `test/unit/test_look_stages.gd` | GUT: okvir JSON-a, bina za svaki skin, pečene slike u `_bake.json` i ResourceLoaderu, visina kartice, poznate vrste pokreta, regexi, svaki slot je kategorija (i Album), Trail još nije „više odjednom", Pillar 2 tekstovi |

Prilagođeni postojeći: `shop_looks_v2_smoke`, `shop_cosmetic_buy_smoke`, `premium_pip_smoke`,
`touch_scroll_smoke`, `wardrobe_smoke`, `rewarded_spots_smoke` (red Free coins traži na stranici
koja ga gradi), `test_cosmetics_catalog`; u završetku još `low_ram_atlas_smoke` i `shop_open_smoke`
(izaberu kategoriju koju gledaju).

**Ispravka u završetku:** U2-a smokeovi `shop_looks_v3`, `look_sheet`, `premium_pip`,
`shop_cosmetic_buy` i `shop_looks_v2` se nisu mogli ni kompajlirati kao `-s` skripte: statički su
koristili `UiShopLooks` / `UiShopV2` / `LookStagePip` / `UiCoinPrice` / `ShopSheet`, a te klase (i preko
ovisnosti) zovu `GameState` / `IAPManager`, kojih u `-s` kompajliranju još nema (katalog, `-s` i
autoload). Sad ih učitavaju u `_run()` (`var _V2: GDScript = load(…)`), kao ostali Shop smokeovi.

## Testovi

Sve kroz kapiju čuvara (jedan Godot, `--audio-driver Dummy`, svjež APPDATA), 31. 12. uveče.

- **Pečenje:** `redesign-bake.ps1 -Manifest design/ui-redesign/bake/looks.json` — 163 slike, svaki
  `.import` pokazuje na uvezenu teksturu (provjera skriptom poslije uvoza); commit `bc5d6bd`.
- **GUT (svi):** 865 / 865, 13 148 asserta (uklj. `test_look_stages`, `test_free_coins_owner`,
  `test_cosmetics_catalog`). 3 orphana su iz `test_ad_placements` (dugmad popupa, nije Looks).
- **Shop smokeovi** (`smoke-all -CleanSave -Workers 1`, filter shop / looks / look_sheet / wardrobe /
  premium_pip / touch_scroll / rewarded_spots / low_ram_atlas / iap_off / text_clip / hub_prewarm /
  companion_picker / ads_only / coin_offers / audio / boost / meta_hub — 43 testa): 41 / 43 u prvom
  krugu. Pala su dva stara testa, oba popravljena (rezultat ponovljenog kruga ispod):
  - `ads_only_design_smoke` očekivao 3 taba u v1 (prvi handoff), a od U3a je Support uvijek vidljiv
    (pošten tekst bez kupovina, N-51) → 4 taba. Pada i na `bd2049a` (provjera ispod), nije od Looksa.
    Test sad traži onoliko tabova koliko ih `visible_tabs()` daje, s geometrijom `tab_w / tab_step`.
  - `looks_wardrobe_q04_smoke` (U2-a, nikad pokrenut) tražio je stranicu Shopa u hubu poslije 3,7 s;
    hub je učitava u pozadini, na opterećenom laptopu kasnije → `null` → timeout. Test sad čeka stranicu
    (do 20 s, pa je učita).
- **Looks smokeovi pojedinačno:** `shop_looks_v3`, `look_sheet`, `looks_no_dead_tap`, `shop_looks_v2`,
  `premium_pip`, `shop_cosmetic_buy` — OK (headless). `looks_no_dead_tap` i u pravom prozoru
  (414 × 900, van ekrana, `Input.parse_input_event`): 72 klika mišem + 70 dodira, OK.
- **Dokaz baga na starom Looksu:** isti `looks_no_dead_tap_smoke` na kopiji `bd2049a` (vlasnikova
  igra) u prozoru: pada na 21 prozoru („did nothing") i na svih 9 kupljenih „✓ Yours" dugmadi, mišem i
  prstom — tačno vlasnikov opis.
- **Pravi dodir:** `shop_looks_v3` (meni, pop-up, bina — ScreenTouch), `looks_no_dead_tap` (TouchDrive
  s emuliranim mišem kao na telefonu), `touch_scroll_smoke` (dugme u skrol listi okida na puštanje,
  povlačenje s kartice ne otvara pop-up).
- **Reduce motion:** `shop_looks_v3` § 9 (kategorija bez pomaka, bina bez klizanja, hod bez odskoka),
  `look_sheet` § 6.
- **Ponovljeni krug za `ads_only_design` i `looks_wardrobe_q04`** (poslije `0f3fe5b`): 2 / 2 OK.
  `ads_only_design` na `bd2049a`: pada isto („v1 tab should be 336 wide, got 249") — stari kvar od U3a.
- **Širina stranice u hubu (`453ff2d`), 1. 1. iza ponoći:**
  - Prije (kopija `bd2049a`, novi `looks_no_dead_tap_smoke`): pada na širini — „Shop page looks is
    1128 wide, the Shop is 1080", sve sekcije Looksa završavaju na 1 104 (ekran 1 080).
  - Poslije: slike menija u hubu s vlasnikovim saveom — sve 4 stranice 1 080, zaglavlje 1 032, čipovi
    „0 / 8" i „All yours" cijeli u ekranu.
  - Smokeovi prelaza taba (`shop_shell`, `reduce_motion`, `shop_looks_v3`, `shop_open`, `touch_scroll`,
    `hub_chrome`, `look_sheet`): 7 / 7 OK. `looks_no_dead_tap` je u tom krugu ugasio čuvar (RAM 756 MB,
    `events.log` 00:19, exit −1; sekundu prije „X did not close the pop-up" dok je laptop gušio);
    ponovljen dva puta sam: OK (101 s, 96 s).

## FPS

`shop_looks_bench.gd`, prozor 414 × 900 van ekrana (opengl3, AMD integrisana), Shop `1080 × 2400`.
A = stari Looks (`bd2049a`, vlasnikova igra), B = ovaj završetak (Looks v3 + meni, otvara Pip).
Redom A B A B, 2 ponavljanja u krugu → medijan 4 mjerenja po ćeliji. RM = Reduce motion.

| Mjera (ms, medijan) | A RM off | B RM off | A RM on | B RM on |
|---|---|---|---|---|
| Gradnja: najgori frejm | 21,2 | **8,5** | 6,6 | **4,1** |
| Gradnja: prosjek frejma | 5,2 | **2,1** | 2,2 | **0,9** |
| Ulaz u Looks: 1. frejm | 79,3 | **63,6** | 79,2 | **68,7** |
| Mirno: GPU / CPU | 5,0 / 5,6 | **3,9 / 5,0** | 5,1 / 5,5 | **4,1 / 5,3** |
| Mirno: najgori frejm (main) | 2,9 | 2,4 | 6,5 | **2,3** |
| Skrol: GPU / CPU | 5,1 / 5,4 | **4,6 / 5,3** | 5,2 / 5,1 | 4,9 / 5,5 |
| Skrol: najgori frejm (main) | 7,9 | **3,1** | 3,5 | **2,8** |
| Draw calls mirno / skrol | 212 / 235 | 328 / 352 | 211 / 233 | 328 / 353 |
| VRAM (MB) mirno | 89,8 | 85,0 | 91,0 | 85,5 |
| Pop-up: otvaranje 1. frejm | — | 20,6 | — | 21,5 |
| Pop-up ‹ ›: najgori frejm | — | 29,3 | — | 24,6 |

- Sve je ispod 16,7 ms osim ulaza (prvi frejm nove stranice, isti red veličine kao stari, manje) i
  koraka ‹ › u pop-upu (jedan frejm ~25–29 ms kad se bina mijenja; mirni pop-up 2,5 ms). Nema stalnog
  troška: mirno i skrol B ≤ A.
- Draw calls B > A (328 vs 212) jer kartice v3 crtaju pečene slike (izlog, bina) u više slojeva; GPU je
  ipak niži (3,9 vs 5,0 ms), pa to nije problem.
- Skrol B mjeri samo kategoriju Pip (meni pokazuje jednu sekciju); A skrola cijelu dugu listu. Pip je
  najduža kategorija (9 kartica), pa je to najgori slučaj za B.
- Sirovi CSV: scratchpad sesije (`bench_old_1/2.csv`, `bench_new_1/2.csv`), skripta `ab_summary.py`.

### Poslije popravki reviewa (1. 1. 2027, ~01:10)

- `looks_review_fixes_smoke`: OK — N-63 kupljena samo `pip_blossom` (20 000 → 17 500), kupljena kartica
  ostaje do promjene filtera; tap 3 i 4 pogode nju (Wear, pa pop-up) — besplatno i povratno; z: kartice
  18, meni 19, filter 20, pop-up 21. Prvi krug je pao na samom testu (pop-up iz N-63 ostao otvoren u
  koraku N-64); test ga sad zatvara (`d9faea8`), ponovljen: OK.
- Looks / Shop smokeovi (`looks_no_dead_tap`, `shop_looks_v3`, `shop_looks_v2`, `look_sheet`,
  `premium_pip`, `shop_cosmetic_buy`, `wardrobe`, `looks_wardrobe_q04`, `low_ram_atlas`, `touch_scroll`,
  `shop_open`, `shop_shell`, `back_button`, `reduce_motion`, `text_clip_audit`): 15 / 15 OK.
- GUT: 865 / 865, 13 148 asserta.

### Poslije kruga 4 (N-72, tiho zatvaranje; 1. 1. 2027, ~02:15)

- `looks_review_fixes_smoke` (sa korakom N-72): OK — kartica pomjerena 0 px do sljedećeg izbora.
- `back_button`, `look_sheet`, `looks_no_dead_tap`, `premium_pip`, `shop_cosmetic_buy`, `shop_looks_v2`,
  `shop_looks_v3`: 7 / 7 OK.
- GUT: 865 / 865, 13 148 asserta.

### Trail v2: A/B kategorije Trail (6 → 12 kartica; 1. 1. 2027, ~03:00)

Kopija `shop_looks_bench.gd` za jednu kategoriju (scratchpad `looks_trail_bench.gd`: `MM_CATEGORY=trail`,
pop-up `trail_windmill`, otvorene Country Bloom / Frost Orchard / Lantern Meadow, pa su 5 sezonskih
kartica zaključane). Prozor 414 × 900 van ekrana (opengl3), Shop 1080 × 2400. A = `5318b5f` (prije
Trail v2: 6 Trail kartica, s Mushroom Rings i Bunting Flags), B = ova grana (12 kartica: 4 opšte + 8
sezonskih, prekidač, katanac). Redom A B A B, 2 ponavljanja u krugu → medijan 4 mjerenja.

| Mjera (ms, medijan) | A RM off | B RM off | A RM on | B RM on |
|---|---|---|---|---|
| Gradnja: najgori frejm | 8,3 | 9,2 | 3,2 | 3,5 |
| Gradnja: prosjek frejma (frejmova) | 2,0 (53) | 2,3 (59) | 0,8 (53) | 0,9 (59) |
| Ulaz u Looks › Trail: 1. frejm | 66,2 | 108,1 | 48,8 | 54,5 |
| Mirno: GPU / CPU | 5,1 / 5,0 | **4,1 / 4,5** | 4,0 / 3,8 | 4,0 / 3,4 |
| Mirno: najgori frejm (main) | 2,2 | 2,2 | 1,5 | **0,7** |
| Skrol: GPU / CPU | 5,9 / 5,8 | **4,8 / 5,0** | 4,7 / 4,3 | 5,1 / 3,8 |
| Skrol: najgori frejm (main) | 2,7 | 3,0 | 2,9 | 2,8 |
| Draw calls mirno / skrol | 290 / 335 | 300 / 355 | 290 / 335 | 300 / 355 |
| VRAM (MB) mirno | 87,7 | 90,6 | 89,1 | 90,9 |
| Pop-up: otvaranje 1. frejm | 21,9 | **13,2** | 19,8 | **16,1** |
| Pop-up ‹ ›: najgori frejm | 13,9 | **10,3** | 16,1 | **12,7** |

- Mirno, skrol i pop-up: B ≤ A ili u šumu. Šest kartica više: +10 draw calls mirno, +20 u skrolu,
  +3 MB VRAM-a (8 novih ukrasa × 2 male teksture, 2–20 KB `.ctex`), gradnja 6 frejmova duže.
- **Ulaz:** prvi ulaz u Trail u procesu (hladno) je skuplji: B 145 / 145 ms, A 75 / 106 ms; drugi ulaz
  (toplo) isti: B 72 / 40, A 57 / 53 ms. Uzrok (mjereno): B sa svim sezonama otvorenim (bez katanca)
  hladno 105 / 89 ms, kao A; razliku pravi **prvo učitavanje ikone katanca** `icon_lock_ink` (34 ms hladno
  u praznom procesu) + mjerenje imena sezona (`fit_px`, 7 ms hladno, 0,2 ms toplo). Bench gradi Shop sam,
  bez Homea; u igri katanac već učitaju Home (`main_menu.gd`) i Seasons u Shopu (zaključane sezone,
  `ui_season_shop.gd`) prije Looksa. S katancem učitanim na početku bencha (kao u igri): B hladno 103 / 83,
  A 75 / 366 ms (366 = laptop pod opterećenjem), toplo B 81 / 46, A 131 / 69 — isto. Popravka ne treba.
- Sirovi CSV: scratchpad sesije (`trail_ab_A_1/2.csv`, `trail_ab_B_1/2.csv`), `ab_trail_summary.py`.

### Poslije Trail v2 (N-70, N-71; 1. 1. 2027, ~02:45)

- Looks / Shop / Trail smokeovi (`smoke-all -CleanSave -Workers 1`): `back_button`, `look_sheet`,
  `looks_no_dead_tap`, `looks_review_fixes`, `looks_trail_switch`, `looks_wardrobe_q04`, `low_ram_atlas`,
  `premium_pip`, `reduce_motion`, `run_trail_decor`, `shop_cosmetic_buy`, `shop_looks_v2`, `shop_looks_v3`,
  `shop_open`, `shop_shell`, `text_clip_audit`, `touch_scroll`, `trail_refund_notice`, `wardrobe`:
  18 / 19 u prvom krugu. `looks_no_dead_tap` je pao na zaključanoj kartici („tap did nothing"): test
  nije znao da je oblačić s razlogom reakcija. Test dopunjen (`21dadee`), ponovljen: OK.
- `looks_trail_switch_smoke`: OK — „N-70 trail_iceberg: 'Frost Orchard' on the card, 'Unlock Frost
  Orchard first.' on tap; after the unlock: coins.buy".
- `looks_review_fixes_smoke`: N-72 korak sad kupi `trail_scarecrow` (otvorena sezona), kartica pomjerena
  0 px.
- GUT: prvi krug 897 / 898 — pao moj `test_look_stages` („Trail On/Off waits for set_trail_enabled");
  ispravljen (`9fe8176`), ponovljen: **898 / 898**.
- Slike (prozor van ekrana): kartice Scarecrow (cijena 2 000), Icebergs i Acorn Birdhouses (katanac +
  ime sezone), oblačić „Unlock Frost Orchard first." iznad kartice, pop-up s razlogom na dugmetu pune
  širine. Nove kartice na slikama (Scarecrows, Icebergs, Firefly Jars, Acorn Birdhouses) i pop-up
  Icebergs crtaju svoj ukras iz SVG-a runa.

## Commitovi (završetak, grana `claude/u2-looks-finish`)

| Commit | Šta |
|---|---|
| `f1e3917` | Spojen `bd2049a` (lokalni vrh integracije) u U2 |
| `bc5d6bd` | Pečene slike Looksa: 163 PNG + `.import` + `_bake.json` |
| `9b007b4` | U2-a smokeovi se kompajliraju kao `-s` (klase s autoloadom učitane u `_run()`) |
| `09f1322` | Nema mrtvog tapa na kupljenoj / nošenoj kartici; getter Free coins pita stranicu vlasnika |
| `6091236` | Meni kategorija, Album vidljiv, pilule stanu, `sheet.under`, šav za Trail; smokeovi i GUT prilagođeni |
| `27e99eb` | `looks_no_dead_tap_smoke` |
| `0f3fe5b` | Stari smokeovi: `ads_only_design` (4 taba od U3a), `looks_wardrobe_q04` (čeka Shop u hubu) |
| `453ff2d` | Širina stranice Shopa u hubu (`_set_page_x`) + provjera u smokeu |
| `78a7434` · `57893e8` | Ovaj izvještaj; provjera širine prije / poslije |
| `9989233` · `d9faea8` | `looks_review_fixes_smoke` (N-63–N-68; pada na kodu prije popravki) |
| `42554d7` · `930bfcb` · `1708fe2` · `58b58c7` · `3fd38de` · `5a0efcd` | Popravke N-63 · N-64 · N-65 · N-66 · N-67 · N-68 |
| `a9e79f6` | Izvještaj: review N-63–N-68 |
| `272d5c5` | `looks_review_fixes_smoke`: korak N-72 (pada na `a9e79f6`) |
| `49b94c9` | N-72: Spotlight ostaje do sljedećeg izbora |
| `7e22b34` | N-64 napomena: tiho otkazivanje potvrde pri zatvaranju pop-upa (21–54 → 1,4 ms) |
| `5318b5f` | Izvještaj: review krug 4 (N-72, cijena X-a) |
| `6ce9f8f` | Spojen `claude/trail-decor-v2` @ `fcadea8` (Trail v2) u U2 |
| `461d262` | N-71: prekidač On / Off za Trail ukrase, više odjednom |
| `c0af3f0` · `228a6c2` | Smokeovi prate Trail v2; novi `looks_trail_switch_smoke` (pravi dodir) |
| `5c0ee2b` | `HOME_SEASONS`: bez izbačenih, 8 sezonskih ukrasa u svojoj sezoni |
| `9fe8176` | `test_look_stages`: Trail je sad slot s više stvari |
| `21dadee` | N-70 test: korak 7 u `looks_trail_switch_smoke`, zaključana kartica u `looks_no_dead_tap` |
| `4dc97b3` | N-70: zaključan sezonski ukras pokazuje razlog umjesto cijene |
| `ea1dd5e` | Izvještaj: Trail v2 u Looksu (N-70, N-71), FPS A/B Trail |
| `9166e9f` | Looks smokeovi čekaju da pop-up stane prije tapa na X (`ShopSheet.is_fully_open`) |
| `d9f4f74` | Izvještaj: X u pop-upu na sporom FPS-u, #521 |
| `5eb1458` | `looks_review_fixes_smoke`: meniji strogo ispod trake tabova (pada na `d9f4f74`) |
| `46b8714` | Meni filtera na z trake kategorija (19), ispod trake tabova (#522) |
| _(zadnji)_ | Izvještaj: N-67 i traka tabova, #522 |

## Za katalog (prijedlozi; brojevi koje je dao koordinator: #467–479, #505–512 za review, #513+ za krug 4 i Trail v2, #521+ za X-pad i N-67 / traku tabova)

`greske-katalog.md` je zajednički fajl: unose upisuje UZ / koordinator.

- **#467 — „Klik ne radi" u Shopu nije bio bag unosa nego ugašeno dugme.** Simptom: vlasnik (miš,
  laptop) klikne kupljenu stvar ili prozor kartice — ništa. Uzrok: stari Looks za `owned` crta ugašeno
  „✓ Yours" (`is_tappable` false), prozor nema radnju. Klik stiže do dugmeta, samo ga dugme ignoriše.
  Dijagnostika: sonda s pravim klikom (`Input.parse_input_event`, prozor van ekrana) + spisak kontrola
  ispod tačke + stanje dugmeta. Rješenje: svaka kartica ima radnju (pop-up), ugašeno dugme pušta dodir
  kartici (`ShopBuyButton.pass_when_idle`). Prevencija: `looks_no_dead_tap_smoke` (svaki tap mora dati
  reakciju), save kao igračev (kupljene stvari!), ne prazan save.
- **#468 — `-s` smokeovi napisani bez pokretanja nisu se ni kompajlirali** (dopuna postojećem unosu o
  `-s` i autoloadu): U2-a je statički koristio `UiShopLooks` / `UiShopV2` / `LookStagePip` /
  `UiCoinPrice` / `ShopSheet`. Prevencija: klase koje (i preko ovisnosti) diraju autoload učitati u
  `_run()`; brza provjera bez Godota: skripta koja za svaki `class_name` prati ovisnosti do autoloada i
  javi koje „otrovne" klase smoke koristi statički.
- **#469 — pop-up bez `under` ne sakriva listu ispod (pravilo 5) i niko to ne vidi.** `LookSheet` nije
  postavio `under`, pa se lista Looksa crtala ispod neprozirnog pop-upa. Uhvatio ga je samo
  `look_sheet_smoke` (`is_under_hidden`). Rješenje: `_sheet.under = self` kao Seasons. Prevencija: svaka
  nova `ShopSheet` podklasa postavlja `under` ili izričito kaže zašto ne.
- **#470 — meni s više pilula nego što stane: zadnja pilula ispod Filtera, tap ide u prazno.** Kad je
  Album postao kategorija (4 pilule), red je bio ~1 100 px u 888 px; Trail je bio pola sakriven i
  tap na njega nije mijenjao kategoriju. Rješenje: pilule se stisnu (`LooksRail.fit_level`), smoke
  provjerava da sve stoje lijevo od Filtera (`pills_fit`). Prevencija: kad se doda kategorija, test
  mjeri širinu, ne samo da pilula postoji.
- **#471 — zvuk s cooldownom „nestane" u testu koji tapka brže od igrača.** `wear` ima 250 ms
  (`sounds.json`); Take off odmah poslije Wear nije pustio zvuk u smokeu. Nije bag igre; test čeka
  0,3 s. Prevencija: prije provjere `_heard(x)` pogledaj `cooldown_ms` zvuka.
- **#472 — `redesign-bake.ps1 -RevertEolNoise` u svježem worktreeju vraća fajl po fajl** (972 fajla ≈
  40 min) i sudara se s drugim `git checkout` na `index.lock`. Brže: jedan `git diff
  --ignore-cr-at-eol --name-only`, pa `git checkout` u paketima (`xargs -0 -n 100`, #465).
- **#473 — `Start-Process -PassThru` bez `$p.Handle` vrati prazan `ExitCode`.** U PowerShell 5.1 treba
  `$null = $p.Handle` odmah poslije pokretanja, inače `ExitCode` poslije `WaitForExit` bude prazan.
- **#475 — `position.x = …` na Controlu s anchorima „ispeče" širinu u offsete.** Simptom: u hubu je
  Shop › Looks bio 1 128 px (ekran 1 080), desni čip zaglavlja van ekrana; u samostalnom Shopu sve
  uredu. Uzrok: prelaz taba je klizao stranicu preko `position.x`; Godot tada računa offsete iz
  trenutne širine, a hub gradi stranicu dok je roditelj uži — razlika ostane zauvijek. Dijagnostika:
  izmjeriti `size` svih stranica u pravom hubu (ne samo u samostalnoj sceni). Rješenje: pomak preko
  `offset_left` i `offset_right` zajedno. Prevencija: full-rect stranice ne pomjerati kroz `position`;
  smoke mjeri širine u hubu.
- **#505 — filter sakrije upravo kupljenu karticu, mreža pomakne sljedeću pod prst (N-63).** Brzi
  tapovi kupe stvar koju igrač nije birao. Pravilo: poslije radnje ništa se ne pomjera ispod prsta;
  kartica koja ispada iz filtera ostaje do sljedećeg izbora. Test: filter + 4 brza tapa pravim dodirom.
- **#506 — popravka u jednoj podklasi ne pokriva sestre (N-63 / N-65).** Blokada tapa iz N-49 je samo u
  `BoostBuyButton`, pa isti kvar živi u Looksu. Kad se popravlja ponašanje zajedničkog dugmeta,
  provjeriti sve stranice koje ga koriste.
- **#507 — zatvaranje pop-upa mora otkazati njegovu potvrdu (N-64, ponavlja N-59).** Svaka `ShopSheet`
  podklasa s kupovinom spaja `closing` na otkazivanje.
- **#508 — ponovo korišteno dugme nosi prolazno stanje na novu stvar (N-65).** Animacija kupovine
  (`_buying`) preživi promjenu stavke. Kad komponenta dobije drugi sadržaj, resetovati prolazna stanja.
- **#509 — novi meni / overlay bez Back koda (N-66).** Sve što se otvara iznad stranice hvata
  `WM_GO_BACK_REQUEST` i zove `SceneRouter.note_back_handled()`, inače BackNav ode korak dalje.
- **#510 — z_index overlaya u istoj listi kao slike s visokim z (N-67).** Zalijepljen meni mora imati
  z iznad najvećeg z kartica (`TAG_Z`), a ispod trake tabova i sheeta. Provjera: zbir z uz roditelje.
- **#511 — `kill()` tweena ostavi svojstvo na pola puta (N-68).** Prije `kill()` (ili pri sljedećem
  primjenjivanju stanja) vratiti krajnju vrijednost; izbor bez animacije ne smije naslijediti alfu.
- **#512 — smoke ugašen od čuvara izgleda kao bag.** `exit -1` i zadnja greška („X did not close the
  pop-up") bili su posljedica gušenja i gašenja zbog malo RAM-a (`mm-watchdog/events.log`). Prije
  traženja baga pogledati `events.log` i ponoviti smoke sam.
- **#513 — kupovina skloni blok iznad mreže (Spotlight), mreža skoči ispod prsta (N-72).** Isto pravilo
  kao #505, ali za raspored: ništa iznad kartica ne mijenja visinu u frejmu tapa. Stanje koje utiče na
  raspored (filter, Spotlight) se pamti pri izboru igrača i važi do sljedećeg izbora.
- **#514 — zajedničko „otkaži" osvježi cijeli Shop u frejmu tapa (N-64, ponavlja #461 sa Seasons).**
  `flow.cancel_confirm()` → `changed` → `refresh_shop` (4 stranice): 21–54 ms u Looksu. Kad stranica zna
  čija je potvrda, očisti je tiho i osvježi samo tu karticu i red pop-upa (1,4 ms). Kad se jedna stranica
  popravi, provjeriti i ostale (#506).
- **#515 — kupovina koju odbija nešto osim novca mora se vidjeti prije tapa (N-70).** Sezonski ukras
  zaključane sezone imao je cijenu; tap je naoružao potvrdu, a kupovina vratila „Unlock … first." i
  kartica rekla „Didn't go through". Stanje dugmeta i odbijanje kupovine moraju čitati isti izvor
  (`cosmetic_locked_reason`), a tap na takvo dugme kaže razlog, ne „Need N more coins".
- **#516 — test koji drži šav zatvorenim pao tek poslije spajanja (N-71).** `test_look_stages` je tvrdio
  `is_multi_wear("trail") == false` („čeka set_trail_enabled"). GUT nije pušten na WIP grani (Trail commit
  bez testova je lomio svoje testove), pa je test pao tek na kraju. Poslije spajanja grane s API-jem pusti
  cijeli GUT prije prenošenja UI commitova; test šava neka u poruci kaže koja grana ga otvara.
- **#521 — fiksno čekanje pa tap u sheet koji još klizi (smoke „X did not close").** `SheetSlide` ima
  warm-up frejmove i najviše 1/30 s po frejmu, pa na sporom FPS-u (gušenje, integracija) klizanje traje
  duže od `T_IN` i tap padne ispod dugmeta. Smoke čeka `is_fully_open()` sheeta (`ShopSheet`,
  `SeasonSheet`), nikad `T_IN + x`. Provjera: `smoke-all -FrameDelayMs 70` (40 ms ne reproducira, jer
  ease-out do tada skoro završi). Vjerovatno i uzrok #512.
- **#522 — „iznad X" napisano kao isti z (N-67, ponavlja #510).** Meni filtera je dobio z 20, a traka tabova
  Shopa je 20: strogo „ispod trake" postalo je izjednačenje koje rješava samo redoslijed u stablu, pa je
  `fixes_1016` (#40) pao. Za „iznad A, ispod B" izabrati z strogo između, a za dva sloja istog nivoa
  (meni iznad trake kategorija) koristiti redoslijed djece istog roditelja, ne +1. Test provjerava obje
  granice, ne samo onu koju je nalaz imenovao.
- **#474 — Gradient id u regexu pečenja** (bilo #340 u nacrtu U2-a): `s-sun` / `g-sun` su
  `radialGradient` id-jevi, pa ih `extract` „nađe", a PNG ispadne prazan. Regex dijelova mora gađati
  samo crteže (`cloud-*`).

## Za UZ

- **Izuzetak `shop_screen.gd`** (odobrio koordinator): samo getteri `get_cosmetic_card` i
  `get_premium_card` vraćaju `ShopLookCard`, plus komentar iznad `_cosmetic_cards`. Ništa drugo.
- **Izuzetak `ui_coin_price.gd`** (odobrio koordinator): u `SIZES` dodani `LC`, `LW`, `LH`, `LT` kao
  zaseban blok na kraju, s jednim redom komentara; S/M/L netaknuti.
- **Wear poslije kupovine**: kupovina coinima više ne oblači (stranica vrati prethodno); IAP i dalje
  oblači. Smokeovi koji su očekivali oblačenje pri kupovini su prilagođeni.
- **`item_preview`**: tap na ukras staze pušta `ui_tap`.
- **Red Free coins (N-52)**: Looks ga ne gradi; u spajanju `2ed172b` je `UiShopV2.FREE_COINS_PAGE :=
  "support"` (`ui_shop_v2.gd`, na zahtjev koordinatora). Getter školjke
  `shop_screen.get_free_coins_row()` od završetka pita `_page(UiShopV2.FREE_COINS_PAGE)` (`09f1322`).
- **Meni kategorija** (vlasnik 31. 12.): odstupa od odobrenog mockupa (tamo traka skače na sekciju i
  sve sekcije su jedna ispod druge). Izgled pilula i trake je iz mockupa; mijenja se samo šta tap radi.
- **Album vidljiv**: odstupa od plana § 6.5 („rezervisano"); razlog u § Meni kategorija. Album nema
  svoj mockup kartice / pop-upa — koristi `ItemPreview` (vrsta `album`) kao Meadow i Trail u U2-a.
- **Trail v2 (N-71, N-70)**: uključeno (§ Trail v2 u Looksu). Izmjene u mojim fajlovima plus
  `ui_coin_price.gd` (lica `SWITCH_OFF` / `SWITCH_ON`, `switch_rect`) i `shop_buy_button.gd` (kružić,
  `knob_k`) — oba U0a / U2-a, moja. Trail fajlove (`cosmetics.gd`, `game_state.gd`, `run/*`) nisam dirao.
- **Mochi**: završetak ga ne dira (posebna sesija ga briše).
- **Školjka U0a u završetku** (`shop_screen.gd`, `shop_buy_button.gd`, `shop_card.gd`, vlasnik ista
  sesija): getter Free coins, `pass_when_idle` (nema mrtvog tapa), `_set_page_x` (širina stranice u
  hubu, `453ff2d`). `hub_pressable.gd` (U0b) nije diran.
- **Dva stara smokea** (`0f3fe5b`): `ads_only_design_smoke` (vlasnik ads-only handoffa) sad prati
  `visible_tabs()`; `looks_wardrobe_q04_smoke` čeka Shop u hubu.
- **`low_ram_atlas_smoke` (N-19)**: kartice skinova su sad `ShopLookWindow` sa svojim Pipom, pa ih smoke
  broji uz ItemPreview; `ShopLookWindow.decor_loaded()` prosljeđuje ukras staze.
- **Q-04 smoke** prolazi tek uz QA fix `67733a6` (grana qa-fixes).
- Dijelovi sunca (`s-sun`, `g-sun`) se ne peku i ne miču (mockup je micao samo `#cloud-N`).
