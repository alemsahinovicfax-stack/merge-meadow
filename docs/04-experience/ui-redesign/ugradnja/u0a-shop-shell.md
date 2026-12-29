---
type: tehnicko
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, shop, u0a, sonde, fps]
povezano:
  - _index
  - fps-budzet-godot
  - shop-seasons
  - shop-looks
  - shop-boosters
  - greske-katalog
ai_sažetak: U0a · Shop školjka — shop_screen.gd podijeljen na školjku, 4 stranice (ShopPage), zajednički tok kupovine (ShopPurchaseFlow), ShopSheet, ShopToast, nova stanja dugmeta, tokeni i sonde; ponašanje isto, zastoj #302 (preload stranica) i review N-37–N-39 ispravljeni, GUT 707/707 i Shop/hub smokeovi zeleni, FPS A/B u budžetu; ugovor za U1, U2, U3a, U3b i U4.
---

# U0a · Shop školjka — izvještaj

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · plan: `plan-ugradnje.md` § 6.1 (grana
`claude/redesign-port-plan-cdd1d0`) · FPS pravila: [[fps-budzet-godot]] § 9.

> Ime fajla: plan ga zove `ugradnja/u0a-shop-skoljka.md`, zadatak `ugradnja/u0a-shop-shell.md`.
> Ovo je taj izvještaj (ime iz zadatka); drugo ime ne postoji.

Grana `claude/redesign-u0a-8a5e3f` (od integracije `6b9a851`), nije pushana. Commitovi: `e545cea`
(podjela), `979efa9` (zastoj #302 i review N-37–N-39), pa ovaj izvještaj. Ponašanje Shopa se nije promijenilo:
iste kartice, cijene, red Free coins, isti putevi kupovine i analitike, Pillar 2 netaknut (nema IAP-a
ni plaćenih prečica; sheet, toast i nova stanja dugmeta su samo alat za U1–U3b).

## Urađeno

### Podjela `shop_screen.gd` (1130 → 512 linija; 549 poslije ispravki)

| Fajl | Šta je |
|---|---|
| `scripts/ui/shop_screen.gd` | **Školjka**: tenda s tabovima, domaćin stranica, gradnja po koracima, ulaz u Shop, kuke huba, sheet domaćin, svi stari getteri i privatni delegati (testovi ih zovu) |
| `scripts/ui/shop/shop_page.gd` | `ShopPage` (ScrollContainer „TabPage_<Tab>") — osnova stranice, ugovor niže |
| `scripts/ui/shop/shop_page_seasons.gd` | Seasons (kartice sezona, Open on Home) — 1:1 iz starog koda |
| `scripts/ui/shop/shop_page_looks.gd` | Looks (Free coins red, slotovi, kozmetika, Sir Pip, NEW, link Ormara, skrol na slot) |
| `scripts/ui/shop/shop_page_boosters.gd` | Boosters (kartice, Loot Burst vidljivost, mjesto za sekciju Boosts, „All set") |
| `scripts/ui/shop/shop_page_support.gd` | Support (Remove Ads, Starter Pack, Restore) — `tab_visible()` = IAP uključen |
| `scripts/ui/shop/shop_purchase_flow.gd` | `ShopPurchaseFlow` („PurchaseFlow") — potvrda 3 s, coin putevi, oblačić „Need N more coins", pravi novac, IAP signali, toastovi |
| `scripts/ui/shop/shop_sheet.gd` | `ShopSheet` — zajednički sheet Shopa (novo) |
| `scripts/ui/shop/shop_toast.gd` | `ShopToast` („Toast") — toast Shopa (K4: dno ili iznad elementa) |

Ostalo u paketu:

- `shop_tab_bar.gd`: `tabs: Array[String]` (školjka postavi vidljive tabove prije `add_child`; prazno →
  `UiShopV2.visible_tabs()` kao prije).
- `shop_buy_button.gd`: sva nova stanja (niže), `confirm_mint`, `extra`; odbijena stanja (`coins.short`,
  `na`, `locked`) = drhtaj + `ui_denied` + `short_tapped`; zvukovi po stanju.
- `ui_coin_price.gd`: lica za nova stanja (`buy_flowers`, `confirm_mint`, `home`, `wear`, `wearing`,
  `take_off`, `yours`, `na`, `unlock`, `locked`, `progress`, `done`) + `fit_px`; stara lica netaknuta.
- `shop_card.gd`: `tappable` + signal `card_tapped` (O2 radnja na puštanje, O7 / K5 pritisak 0,08 s na
  0,97), `cancel_press()` za TouchScroller, virtualni `show_bought()`. Stare kartice: `tappable = false`
  → mouse_filter IGNORE kao prije, ponašanje isto.
- `ui_shop_v2.gd`: tokeni (NA `#EFE7DC`, CREAM, MINT, MINT_SOFT, OK_INK `#2E7A5E`, PEACH, PEACH_SOFT,
  WEAR_INK `#7A3E1C`, GOLD_SOFT, VEIL_SHEET `rgba(42,34,51,.48)`, RADIUS_SHEET 64, SHEET_EDGE 6,
  PRESS_SCALE 0,97; MONEY_SOFT `#EAD2FF` je već postojao), `PAGE_SCRIPTS`, imena novih stanja,
  `visible_tabs()` pita skriptu stranice (`tab_visible()`).
- Sonde `scripts/dev/shop_probes/*.gd` (6) i 4 mješovita smokea prebačena na njih (niže).
- Novi smoke `shop_shell_smoke`, novi GUT `test_shop_purchase_flow`, dev bench `shop_shell_bench.gd`.
- `sheet_slide.gd` nije mijenjan (ShopSheet ga koristi kakav jeste).

### Odluke vlasnika primijenjene ovdje

- **P1** potvrda ostaje traka 3 s (`ShopPurchaseFlow.request_confirm`, isti tajmer kao prije).
- **P12 / K3** sheet: CUBIC ulaz (SheetSlide, 0,32 s), izlaz CUBIC IN 0,28 s × preostali put;
  povlačenje > 160 px zatvara, manje vraća (0,18 s CUBIC OUT); Esc / Back / X / veo zatvaraju.
- **K4** toast: `show_text(t)` = dno (stari TOAST_RECT), `show_text(t, rect_elementa)` = 24 px iznad.
- **K5 / O7** pritisak kartice 0,08 s, skala 0,97 (`UiMotion.dur` → Reduce motion kraće).
- **K6** tab skalira samo labelu (već je bilo tako, nije dirano).
- **K7** uz Reduce motion prelaz taba bez pomaka 48 px (samo pretapanje), u `_show_page` školjke.
- **O1** Support bez IAP-a: **nije** uključeno (to je U3a) — školjka samo pita `tab_visible()`.
- **O2** radnja na puštanje (dugme kao i prije kroz HubPressable; kartica `tappable` isto).

### Z redoslijed (promjena)

| Sloj | Prije | Sad |
|---|---|---|
| Tenda s tabovima | 20 | 20 |
| ShopSheet (`add_sheet` / `open_sheet`) | — | 21 |
| NeedCoinsBubble | 21 | 23 |
| Toast | 22 | 24 |

Oblačić i toast su ostali iznad svega; sheet je ubačen između.

### Ulaz u Shop

- `_enter_shop` ima čuvar „jednom po frejmu" (`Engine.get_process_frames()`): hub (U0b) može zvati
  i `hub_page_entered()` i `refresh_for_meta_hub()` u istom frejmu, a ulaz (reset skrola, entry tab,
  NEW snimak, `AdManager.ensure_ready`) se desi jednom. Dva poziva u različitim frejmovima = dva ulaza,
  kao prije.

### Učitavanje stranica u threadu (ispravka #302)

- Školjka drži skripte stranica kao `preload` (`const PAGES` u `shop_screen.gd`). Hub učitava Shop u
  pozadinskom threadu (`BackgroundLoad`), pa se stranice i sve kartice koje one koriste prevedu tamo,
  zajedno sa scenom. Prva verzija ih je uzimala s `load()` po putanji u `_ready` → prevođenje na main
  threadu kad hub napravi Shop dok je igrač na Homeu → 2,5–4 s zastoja usred berbe polja
  (`field_harvest_fast_tap_smoke` pao 4 / 4; bez izmjena Shopa 2 / 2 prolazi). Ispravljeno, provjereno
  3 / 3, a `shop_shell_smoke` sad provjerava da su skripte stranica u kešu odmah poslije učitavanja
  scene u threadu (na staroj verziji pada za sve 4).
- `UiShopV2.PAGE_SCRIPTS` ostaje (putanje) za statična pitanja (`visible_tabs()` iz testova i rezervna
  tab traka); smoke provjerava da se slaže s `PAGES`. U igri se `visible_tabs()` ne zove na vrućem
  putu (školjka pita instance stranica).

## Ugovor (za U1, U2, U3a, U3b, U4)

### `ShopPage` (`scripts/ui/shop/shop_page.gd`, extends ScrollContainer)

Stranica JE ScrollContainer „TabPage_<Tab>" (`page_node(tab)` vraća nju). Školjka je pravi redom
`UiShopV2.TABS` iz `UiShopV2.PAGE_SCRIPTS`, postavi ime, `add_child`, pa `setup(flow)` (TouchScroller,
pad, VBox `content`). Sve metode su virtualne s praznim defaultom:

| Metoda | Kad je školjka zove / šta vraća |
|---|---|
| `tab_id() -> String` | id taba |
| `static tab_visible() -> bool` | vidi li igrač tab (statično: `visible_tabs()` pita skriptu bez instance). **O1: U3a mijenja samo ovo u `shop_page_support.gd`** |
| `is_tab_visible()` | instanca → `tab_visible()` |
| `content_separation() -> int` | razmak VBoxa (Looks: LOOKS_SLOT_GAP) |
| `queue_build(steps: Array[Callable])` | doda svoje korake gradnje; jedan Callable ≤ ~2,5 ms (pravilo 12). Školjka u hubu radi jedan po frejmu dok `UiActivity` miruje, na ulazu / getteru sve odmah |
| `refresh()` | stanje kartica (iz `GameState`, `IAPManager`, `flow.confirm_id`, `flow.iap_busy_sku()`) |
| `tab_dot() -> bool` | tačka na tabu; zove se poslije svakog `refresh()` i na ulazu |
| `prewarm_step() -> bool` | priprema poslije gradnje (pred-crtanje, pečenje), ≤ 2,5 ms po pozivu; `true` = gotovo. Zove ga `hub_prewarm_step()` |
| `on_visit_begin()` | igrač je stvarno u Shopu (snimak NEW) |
| `on_enter()` | ulaz u Shop, poslije gradnje |
| `on_shown()` / `on_hidden()` | tab postao vidljiv / sakriven (poslije pretapanja). `on_shown` stiže i kad se isti tab pokaže ponovo (ulaz u Shop — Looks tad bilježi ponudu Free coins, kao prije); `on_hidden` tačno jednom kad tab prestane biti vidljiv, i kad igrač usred prelaza tapne treći tab (N-38). Školjka poslije poziva šalje `page_shown(tab)` / `page_hidden(tab)` |
| `on_left()` | Shop više nije stranica huba (`hub_page_left`) — ugasi petlje |
| `get_card(id) -> Control`, `card_for_sku(sku) -> ShopCard` | kartice za školjku, tok kupovine, getteri |
| signal `chrome_changed` | školjka osvježi header huba (`refresh_top_bar`) |

Pomoćnici: `static offers(sku)` (ponuda se gradi: IAP uključen ili coin ponuda ili tvoja),
`add_end_row()` (CenterContainer „TabEnd").

Stranica **ne kupuje sama**: zove `flow`. Kartica koja prodaje za coine: `flow.connect_coin_card(card)`.

**Potvrda prijedloga iz plana § 6.1 i odstupanja:**

- `build()` → **`queue_build(steps)`**: gradnja ostaje u komadima kao prije (hub gradi Shop jednu
  karticu po frejmu dok miruje, ulaz i getteri dovrše odmah). Jedan `build()` bi opet bio jedan frejm
  od ~140 ms (perf 2026-10-10). Komad koji je teži od ~2,5 ms podijeli na više Callable-a.
- `is_tab_visible()` ostaje, a stvarnu odluku nosi **statični** `tab_visible()`: `UiShopV2.visible_tabs()`
  se zove bez instance stranice (GUT `test_iap_switch`, `test_coin_offers`, `iap_off_smoke`).
- Dodano: `tab_dot()`, `on_visit_begin()`, `on_enter()`, `on_left()`, `content_separation()`,
  `card_for_sku()`, signal `chrome_changed` — bez njih Looks (NEW, Free coins, `looks_seen`) ne bi
  mogao otići iz školjke 1:1.
- `refresh()`, `prewarm_step()`, `on_shown()`, `on_hidden()`, `get_card(id)` — kako je predloženo.

### `ShopPurchaseFlow` (`flow`, dijete školjke „PurchaseFlow")

| API | Šta radi |
|---|---|
| `confirm_id` | id u potvrdi („" = nijedan) |
| `request_confirm(id)` / `cancel_confirm()` | prvi tap → potvrda s trakom 3 s; istek / tab / pravi novac / Wear poništi |
| `buy_cosmetic(item_id, card_of: Callable)` | `GameState.buy_cosmetic_with_coins` → analitika `look_buy` + sink `look` (isti put kao prije); `card_of` vrati karticu **poslije** osvježavanja |
| `coin_buy_confirmed(sku)` | `IAPManager.buy_with_coins` → sezona sink `season`, booster sink `shop` |
| `coin_short(sku)` / `short_feedback(card, price)` | coin čip pulsira + oblačić „Need N more coins" iznad dugmeta |
| `show_need`, `sync_need(card)`, `clear_need()`, `need_text()` | oblačić (jedan po ekranu) |
| `spend_pop(n)` | „−N" ispod coin čipa huba |
| `money_buy(sku)`, `restore()`, `restoring()`, `iap_busy_sku()` | pravi novac (čuvari kao prije: busy, owned, test sezona) |
| `season_locked(season_id)` | čuvar test sezone (`GameState.is_test_locked_season`) — posebna funkcija da test može zaključati sezonu podklasom (N-39) |
| `card_for(sku)` | kartica preko svih stranica (prvo dovrši gradnju) |
| signali `changed` (→ `refresh_shop`), `build_needed` (→ `_finish_build`) | |
| `toast`, `need_bubble`, `hub_embedded`, `busy_sku` | polja koja postavi školjka |

### `ShopSheet` (`scripts/ui/shop/shop_sheet.gd`)

- Napravi i izgradi unaprijed (pravilo 6: ništa u frejmu tapa), dodaj sa `shop.add_sheet(sheet)`,
  pokaži sa `shop.open_sheet(sheet)` (poništi potvrdu, pa `open()`).
- Polja: `sheet_h` (visina panela, dno ekrana; nikad 1633 / 1920), `veil_color`, `panel_fill`
  (CREAM), `with_close_button`, `under` (ekran ispod — dobije `visible = false` dok je sheet otvoren,
  pravilo 5); čvorovi `panel`, `head` (zona povlačenja 120 px + ručka), `body` (tvoj sadržaj),
  `close_button` (X, `ui_back`).
- `open(animated)`: `ui_open`, SheetSlide (2 topla frejma), grupe `block_hub_swipe` i
  `shop_sheet_open`; signal `opened`. `close(animated)`: `ui_close`, `closing` → `closed`.
- Povlačenje glave > 160 px zatvara (samo `ui_close`), manje vraća; Reduce motion: vraćanje odmah.
  `simulate_drag(dy)` za testove. Esc / `ui_cancel` / Android Back (osim kad su Settings otvoreni) /
  veo / X zatvaraju. `hub_page_left()` zatvara otvoren sheet bez animacije.
- `is_open()`, `is_closing()`, `is_under_hidden()`, `paused_scroller_count()`.
- **Liste ispod ne skrolaju (N-37):** `TouchScroller` čita dodir u `_input`, prije veoa. Sheet od
  `open()` do kraja zatvaranja ugasi `_input` (i inerciju) svakom `TouchScrolleru` u `scroll_root`
  (podrazumijevano roditelj sheeta: školjka / ekran) osim onih u samom sheetu — lista u `body` radi.
  Vrati ih u `_finish_close` i kad se sheet obriše dok je otvoren. Obilazak stabla je samo pri
  `open()` (Shop: stotine čvorova), ne po frejmu. Sheet koji se doda negdje drugo (Home, U3b) a
  pokriva i liste van roditelja: postavi `scroll_root`. `touch_scroller.gd` (U0b) nije mijenjan.
- **`open()` usred zatvaranja** okrene sheet nazad gore iz trenutnog položaja (`ui_open`, trajanje ×
  preostali put, veo nazad na 1); tap na istu karticu odmah poslije zatvaranja se ne gubi.

### `ShopToast`

`shop.get_toast()` → `show_text(t)` (dno, TOAST_RECT) ili `show_text(t, rect)` (24 px iznad
elementa, K4). Jedan toast: novi tekst zamijeni stari. Tih (bez zvuka), 0,2 s ulaz, 1,6 s, 0,25 s izlaz.

### Dugme kupovine (`ShopBuyButton`) — stanja

Nova lica se crtaju samo uz `size_key` (`"S"`, `"M"`, `"L"`); bez njega staro crtanje.

| Stanje (`UiShopV2`) | Lice | Tap | Zvuk tapa |
|---|---|---|---|
| `coins.buy` / `coins.short` / `coins.confirm` | kao prije (`confirm_mint = true` → mint ✓, Looks / Boosters; default ink, Seasons) | da | `ui_tap` / `ui_denied` / tiho |
| `coins.buy_flowers` (`COINS_BUY_FLOWERS`) | zlatno: cvijet + broj │ coin + cijena (`extra.flowers`, `extra.flower_tex`) | da | `ui_tap` |
| `home` | breskva, ikona kuće, „Open on Home" | da | `ui_play` |
| `wear` / `take_off` | „Wear" / „Take off" (krem, rub 0,3) | da | tiho (radnja pušta `wear`) |
| `unlock` | „Unlock" | da | `ui_tap` |
| `na` / `locked` | „Not available" / katanac | odbijeno: drhtaj + `ui_denied` + `short_tapped` | `ui_denied` |
| `wearing` / `yours` / `max` | mint-soft, ✓, tekst `#2E7A5E`, bez sjene („Max" za max) | ne | — |
| `progress` | tačke (`extra.done` / `extra.total`) | ne | — |
| `done` | ravno, prigušeno | ne | — |
| `play`, `owned`, `money.*` | kao prije | | |

`tap_sfx = ""` utiša tap u stanjima bez vlastitog zvuka.

### Kartica (`ShopCard`)

`tappable = true` → kartica hvata dodir van dugmeta: pritisak 0,08 s na 0,97 (pivot centar), signal
`card_tapped` na puštanje, pomak > `TAP_SLOP` ili `TouchScroller.cancel_press` poništava. Dodir na
`buy` kartica ne vidi kao svoj. `show_bought()` je virtualan (premium / kozmetika ga imaju).

### Mjesto za sekciju Boosts (U3a ↔ U3b)

`shop_page_boosters.gd` u `queue_build` (poslije kartica boostera, prije „All set"): ako
`ResourceLoader.exists("res://scripts/ui/boosts/boost_track_section.gd")`, zatraži skriptu u
pozadinskom threadu (`BackgroundLoad.request`) i zakaže korak; u koraku je uzme
(`load_threaded_get`, rezerva `load`), napravi instancu, ime „BoostsSection", pozove `setup("shop")`
**prije** `add_child`, doda u `content`. `refresh()` stranice zove `refresh()` sekcije ako ga ima.
Putanja / ime se mijenjaju samo uz dogovor U3a i U3b. Kad je fajl U3b-a stalno u buildu, U3a može
preći na `preload` (najsigurnije, #302).

### Kuke huba (U0b, § 6.2) — implementirane u školjci

- `hub_page_entered()` = `refresh_for_meta_hub()` (ulaz jednom po frejmu).
- `hub_page_left()` → `on_left()` svih stranica + zatvori otvoren ShopSheet. Potvrda se ne poništava
  (kao prije).
- `hub_prewarm_step() -> bool`: prvi poziv preuzme gradnju (isključi vlastiti `process_frame` korak),
  pa jedan korak gradnje po pozivu; kad je gradnja gotova `refresh_shop()`, pa `prewarm_step()`
  stranica redom (jedan komad po pozivu). `true` kad je sve gotovo.
- Dok hub ne zove kuke, školjka radi kao prije (vlastiti korak po frejmu, `refresh_for_meta_hub`).

### Sonde (`scripts/dev/shop_probes/`)

Statičke funkcije, samo `call` / `get` po imenu (bez autoloada i UI klasa → `preload` iz smokea
prolazi). Paket mijenja **samo svoju sondu**, nikad mješoviti smoke:

| Sonda | Vlasnik poslije | Funkcije |
|---|---|---|
| `shop_probe.gd` | U0a | `root`, `finish_build`, `refresh`, `select_tab`, `active_tab`, `tab_bar`, `tab_labels`, `page`, `need_text`, `toast_text`, `confirm_id`, `need_text_for`, `format_count`, `card_state`, `buy_control`, `price_text`, `tap`, `tap_short`, `TABS` |
| `seasons_probe.gd` | U1 | `card`, `card_for_season`, `has_season`, `offered_skus`, `state`, `buy_control`, `price_text`, `tap_buy`, `tap_short` |
| `looks_probe.gd` | U2 | `premium_card`, `cosmetic_card`, `card`, `has_coin_cosmetics`, `state`, `buy_control`, `price_text`, `tap_buy`, `tap_short`, `is_worn` |
| `boosters_probe.gd` | U3a | `card`, `is_shown`, `sku`, `state`, `buy_control`, `price_text`, `tap_buy`, `end_pip_ready` |
| `support_probe.gd` | U3a | `tab_shown_without_iap` (danas `false`; **O1 → `true`**), `expected_tabs`, `expected_labels`, `sells_for_money`, `card`, `restore_visible` |
| `journal_probe.gd` | U4 | `ordered_groups`, `group_sid`, `group_size`, `refresh`, `season_order` |

Prebačeni na sonde (provjere iste, samo put do kartice): `coin_offers_smoke` (Seasons, Looks,
Boosters), `iap_off_smoke` (tabovi, Seasons, Boosters, Looks, Support), `ember_fen_smoke` (Seasons,
Journal), `fixes_1016_smoke` (Boosters, tabovi). `text_clip_audit_smoke` se ne mijenja (plan § 5.3).
`audio_smoke`, `season_sync_smoke`, `companion_picker_smoke`, `ads_only_capture`, `ui_redesign_capture`
zovu stare privatne delegate školjke (`_on_cosmetic_buy_confirmed`, `_on_money_buy`,
`_on_coin_buy_confirmed`, `_on_open_on_home`, `_on_premium_wear`, `_cancel_confirm`, `_cosmetic_cards`)
— ostali su, nisu dirani.

## Testovi

| Test | Rezultat |
|---|---|
| GUT, cijeli suite (headless, izolovan APPDATA) | **703 / 703**, 11 245 asserta (uključuje 8 novih u `test_shop_purchase_flow`) |
| `shop_smoke`, `shop_open_smoke`, `shop_nav_smoke` | OK |
| `coin_offers_smoke`, `iap_off_smoke`, `ember_fen_smoke`, `fixes_1016_smoke` (na sondama) | OK |
| `touch_scroll_smoke` (pravi `InputEventScreenTouch`, dugme okida na puštanje) | OK |
| `reduce_motion_smoke`, `audio_smoke`, `companion_picker_smoke` | OK |
| `shop_shell_smoke` (novi) | OK |
| `smoke-all.ps1 -CleanSave -Workers 1`, 1. krug (svih 175) | 174 / 175 — pao `field_harvest_fast_tap_smoke`: pravi zastoj koji je unio U0a (#302), ispravljen |
| `field_harvest_fast_tap_smoke` poslije ispravke | 3 / 3 OK (bez izmjena Shopa 2 / 2 OK, s prvom verzijom 0 / 4) |
| `smoke-all.ps1 -CleanSave -Workers 1`, 2. krug | prekinut: review je stigao usred kruga i kod se mijenjao; integracija vrti pun krug na kontrolnoj tački (dogovor s koordinatorom), ovdje GUT + 26 Shop / hub / polje smokeova ispod |
| GUT u tom krugu (APPDATA iz ranijeg pokretanja) | 701 / 703 — pali `test_iap_billing_flow` (consumable) i `test_iap_grant` (Loot Burst token): tokeni iz prošlog GUT-a ostali u saveu (#304, nije U0a); na svježem APPDATA sve prolazi (red ispod) |
| `test_shop_purchase_flow` poslije reviewa (N-39) | **12 / 12** (4 nova); s izbačenim `show_bought` / „−N" / `cosmetics_changed` / čuvarom sezone padaju 2 testa (6 asserta) |
| `shop_shell_smoke` poslije reviewa (N-37, N-38, N-39) | OK; bez ispravki (pauza lista, `open()` usred zatvaranja, `on_hidden` prekinutog prelaza) 10 grešaka |
| Shop / hub / polje smokeovi poslije reviewa (26, `-CleanSave -Workers 1`) | **26 / 26**: 25 u prvom prolazu (audio, boost_price, coin_offers, companion_picker, ember_fen, **field_harvest_fast_tap**, fixes_1016, hub_chrome(_icons), hub_coin_count, iap_off, meta_hub(_flow), reduce_motion, season_iap, shop_booster_guard, shop_cosmetic_buy, shop_looks_v2, shop_nav, shop_open, shop_smoke, swipe_snap, touch_scroll, upgrade_sheet_v2, wardrobe); `shop_shell_smoke` je pao na novoj provjeri (povratak sheeta bez zvuka kad zatvaranje još nije krenulo — ispravljeno: tap na otvaranje uvijek pušta `ui_open`), poslije toga 5 / 5 OK |
| GUT poslije reviewa (svježi APPDATA) | **707 / 707**, 11 269 asserta |

**Review `e545cea` (faza 1e, § 2e: N-37, N-38, N-39)** — uključeno:

- **N-37:** pravi prst (emulirani miš pa `ScreenTouch` / `ScreenDrag`, kako telefon šalje uz
  `emulate_mouse_from_touch`) po otvorenom sheetu, ručki i velu ne skrola listu Looksa ispod (providan
  veo, `under` = null); tap na veo zatvara; poslije zatvaranja ista lista opet skrola; `open()` usred
  zatvaranja vrati sheet gore (zvuk, veo, grupa, lista i dalje stoji); sheet obrisan dok je otvoren
  vrati skrol.
- **N-38:** Looks → Seasons → Boosters brzo: Looks i Seasons dobiju po jedan `on_hidden`; nazad na
  tab koji upravo izlazi: `on_hidden` pa `on_shown`; na kraju vidljiv samo aktivni tab, alfa 1.
- **N-39:** GUT: kupovina ukrasa na probnoj kartici (`show_bought`, tačan „−N" kroz grupu `meta_hub`,
  tok dodaje svoj `cosmetics_changed` povrh onog iz GameStatea), oblačić „Need N more coins" na kartici
  i puls čipa, `connect_iap()` s lažnim `purchase_completed` (toast „Ads are off", „Pip wears …",
  kartica skoči) i `purchase_failed` (status „Cancelled", `already_owned` bez statusa, tuđi SKU ne dira
  busy), čuvar test sezone podklasom (`LockedFlow`) — zaključana ne stigne do IAPManagera, otključana
  stigne. Smoke: pravi dodir na dugme kupovine u kartici klikne na puštanje, kartica ne dobije tap,
  prevlačenje s dugmeta skrola bez klika. `_played()` više ne prolazi bez AudioManagera (smoke pada
  ako autoload fali).


`shop_shell_smoke` provjerava: tabove 3 / 4 (IAP 0 / 1) i Support kartice samo s IAP-om; ShopSheet
(otvaranje `ui_open`, ekran ispod sakriven i vraćen, `block_hub_swipe`, povlačenje 100 px vraća,
200 px zatvara `ui_close`, Esc, X `ui_back`, veo, `hub_page_left`); toast (jedan, K4 24 px iznad,
nazad na dno, sam se sakrije); Reduce motion (K7 bez pomaka, sheet se vraća odmah); 12 novih stanja
dugmeta (lice, dodirljivost, zvuk, odbijena → `short_tapped`), `confirm_mint`; karticu (pritisak 0,97,
tap na puštanje, pomak > TAP_SLOP poništi) i **pravi dodir u listi Looks** (tap na puštanje, prevlačenje
s kartice skrola listu bez tapa).

`test_shop_purchase_flow`: potvrda / poništavanje, istek 3 s i stari tajmer ne briše novu potvrdu,
`buy_cosmetic` (vlasništvo, cijena, `look_buy` + sink `look`), bez coina ništa, `coin_buy_confirmed`
(sezona sink `season`, booster sink `shop`), bez coina novčanik isti, tekst „Need N more coins",
čuvari kupovine pravim novcem.

Upozorenja „leaked at exit" u logovima smokeova su ista kao u ranijim pokretanjima (npr. 3 u
`coin_offers` / `iap_off` / `shop_nav` od 2026-12-21), nisu nova.

## FPS

**Metoda.** `scripts/dev/shop_shell_bench.gd`: SubViewport 1080 × 2400, vsync isključen, OpenGL3 (AMD
integrisana, HP laptop), prozor van ekrana, izolovan APPDATA, Shop u modu huba (`meta_hub_embedded`).
Varijante: **old** = kopija originalnog `shop_screen.gd` (`6b9a851`, privremeno u `game/_ab_tmp/`,
obrisana, nije commitana) i **new** = školjka; obje na istim zajedničkim klasama (tab traka, dugme,
cijena, kartica — njihove izmjene su samo nove grane i polja). Slučajevi: `build` (gradnja u hubu, korak
po frejmu), `enter` (`refresh_for_meta_hub`: trajanje poziva i main prvog frejma = trzaj prvog otvaranja),
`idle` (3 s mirovanja), `tabs` (petlja Seasons → Looks → Boosters). Redoslijed varijanti se smjenjuje po
ponavljanju; 2 × 12 ponavljanja (drugi krug obrnut redoslijed) = **24 para**, plus 5 ponavljanja i
Reduce motion (3). Odluka ide po medijani razlike u paru (new − old), jer maksimumi skaču.

| Slučaj | Mjera | old (med.) | new (med.) | Δ medijana para | new > old |
|---|---|---|---|---|---|
| idle | GPU ms | 6,04 | 6,02 | **−0,01** | 11 / 24 |
| idle | CPU ms | 5,75 | 5,80 | **+0,00** | 12 / 24 |
| idle | draw poziva | 206 | 206 | 0 | |
| tabs | GPU ms | 6,06 | 6,09 | **−0,01** | 10 / 24 |
| tabs | CPU ms | 5,58 | 5,60 | **+0,10** | 13 / 24 |
| tabs | main ms (prosjek) | 3,12 | 3,17 | −0,03 | 11 / 24 |
| tabs | main max ms | 61,6 | 63,4 | −3,2 | 11 / 24 |
| enter | poziv ms | 15,80 | 15,76 | +0,39 | 13 / 24 |
| enter | **main prvog frejma (trzaj otvaranja)** | 65,0 | 64,0 | **−0,54** | 11 / 24 |
| build | main max ms | 10,53 | 10,28 | +0,29 | 14 / 24 |
| build | main prosjek ms | 5,34 | 5,43 | +0,12 | 14 / 24 |
| build | frejmova gradnje | 34 | 34 | 0 | |

- **Cilj ≤ +0,3 ms GPU i CPU (otvaranje i promjena taba): ispunjen.** Najveća medijana razlike je
  +0,10 ms CPU na promjeni taba; GPU ±0,01 ms. Isti broj draw poziva (206 / ~239).
- **Trzaj prvog otvaranja ne raste:** −0,54 ms medijana, novi veći u 11 od 24 para. Prvi krug od 12 je
  sam pokazao +2,2 ms (8 / 12) — zbog dva neobično niska old uzorka (31 i 35 ms); obrnuti krug −1,9 ms.
  Kod ulaza je korak po korak isti kao prije (`_enter_shop` + `refresh_shop`, iste petlje).
- **Gradnja** u hubu: isti broj koraka (34), +0,12 ms prosjek po frejmu gradnje (u šumu; gradnja ide
  samo dok hub miruje).
- **Šum** (A/A, ista školjka dva puta, prije izmjena): CPU idle 5,95 / 5,60 ms, max promjene taba
  100 / 62 ms — zato maksimumi nisu kriterij.
- **Reduce motion** (3 ponavljanja, RM = 1): tabs GPU 4,83 / 4,85 (new / old), CPU 4,37 / 4,75, idle GPU
  6,04 / 6,09; K7 (bez pomaka 48 px) ne košta ništa.
- **Zastoj pri pravljenju Shopa u hubu (#302)** bench nije vidio (scenu učitava sinhrono prije
  mjerenja). Uhvatio ga je `field_harvest_fast_tap_smoke` (2,5–4,2 s na Homeu); poslije ispravke
  (`preload` stranica) cvjetovi posive za ~150–250 ms kao bez izmjena Shopa (3 / 3). Brojevi u tabeli
  su s prvom verzijom; ispravka samo seli prevođenje stranica u thread učitavanja, pa medijane ostaju.
- **ShopSheet `open()` (N-37):** pretraga lista ispod je pri otvaranju, u frejmu tapa. U GDScriptu
  (obilazak cijelog izgrađenog Shopa) cijeli `open(false)` je trajao 2,6–3,1 ms — preko 2,5 ms
  (pravilo 6). Sa `find_children` (C++) **0,9–1,0 ms** za cijeli `open(false)` (smoke ispiše, 4 liste
  uhvaćene). Prelaz taba dobio je samo jedan poziv funkcije i dva signala bez slušalaca (N-38) — nije
  ponovo mjeren benchom (stara školjka za A/B je obrisana), trošak je reda µs.
- ShopSheet, ShopToast-iznad-elementa, nova stanja dugmeta i `tappable` kartice **danas nijedna stranica
  ne koristi** → nema troška u igri. Trošak mjere U1–U3b kad ih uključe (sheet: ekran ispod
  `visible = false`, 2 topla frejma SheetSlide, sadržaj gradi unaprijed).

Sirovi CSV-ovi (A/A `bench_baseline.csv`, `bench_ab.csv`, `bench_ab_rm.csv`, `bench_ab12.csv`,
`bench_ab12b.csv`) su u zajedničkom folderu bilješki sesija, podfolder `u0a-shop-shell-fps/`; bench se
ponavlja jednom komandom (env u § Za UZ).

## Za katalog (rezervisani brojevi #300–309)

Ne upisujem u `greske-katalog.md` (zajednički fajl) — UZ prepisuje:

**#300 — Pravi dodir u smokeu promaši element koji je van ekrana**
- **Simptom:** `shop_shell_smoke` (pravi `InputEventScreenTouch` kroz `root.push_input`): kartica u
  listi Looks ne dobije tap („0 taps"), a ni prevlačenje ne skrola listu.
- **Uzrok:** test je karticu ubacio na indeks 1 u `content`, a prvo dijete Looksa je cijela grupa slota
  (~4000 px) — kartica je bila na y = 4480, ispod vidljive stranice (1920). Dodir je pao na prazno.
- **Rješenje / pravilo:** prije pravog dodira provjeri da je središte elementa u `page.get_global_rect()`
  i ispod tende (`tab_bar.get_global_rect().end.y`); ako nije, skrolaj (`ensure_control_visible`) ili
  javi jasnu grešku („not under the finger"), ne „0 taps". `get_global_rect()` je u koordinatama
  platna (1080 × visina stranice), ne `root.size` (headless prozor je 64 × 64).

**#301 — Dvostruki ulaz u Shop u istom frejmu (prevencija, U0b)**
- **Rizik:** hub (U0b) poziva novu kuku `hub_page_entered()`, a stari put `refresh_for_meta_hub()` (npr.
  poslije zatvaranja Settingsa) ostaje. Bez čuvara bi oba u istom frejmu uradila `_enter_shop` dvaput:
  dvostruki `AdManager.ensure_ready`, reset NEW snimka, skrol na vrh poslije skrola na slot iz Ormara.
- **Rješenje:** `_enter_shop` pamti `Engine.get_process_frames()`; drugi poziv u istom frejmu samo
  osvježi (`refresh_shop`). Isto pravilo vrijedi za Journal (U4) kad implementira iste kuke.

**#302 — `load()` po putanji u stranici huba: zastoj 2,5–4 s na Homeu**
- **Simptom:** `field_harvest_fast_tap_smoke`: 11 od 13 cvjetova posivi za ~200 ms, a 1–2 tek za
  2,5–4,2 s („grey sprout too late after the tap", granica 650 ms); 4 / 4 pada s U0a, 2 / 2 prolazi bez.
  Pada i sam, ne samo pod opterećenjem.
- **Uzrok:** hub učitava stranice (Shop) u pozadinskom threadu i napravi ih dok je igrač na Homeu.
  Stara školjka je sve kartice imala kao statične zavisnosti → prevedene u threadu. Nova školjka je
  skripte stranica uzimala s `load(UiShopV2.PAGE_SCRIPTS[tab])` u `_ready` → stranice i njihove
  zavisnosti su se prevodile na **main threadu**, usred berbe (vjerovatno i uz čekanje na thread koji
  još učitava druge stranice). I stara školjka s novim `visible_tabs()` (koji radi `load()`) je padala.
  A/B bench to nije vidio: scenu učitava sinhrono prije mjerenja, a medijane sakriju prvo ponavljanje.
- **Rješenje:** skripte stranica kao `preload` u školjci (`const PAGES`); skripta koja još ne postoji
  u buildu (Boosts sekcija U3b) se traži kroz `BackgroundLoad.request` čim se gradnja zakaže.
  `shop_shell_smoke` provjerava keš poslije učitavanja scene u threadu.
- **Pravilo:** u sceni koju hub učitava u pozadini nikad `load()` skripte / scene po putanji u
  `_ready` ili koraku gradnje; `preload` ili `BackgroundLoad.request` unaprijed. Bench Shopa (i U1–U4)
  treba mjeriti i prvo pravljenje stranice iz threaded loada, ne samo medijane.

**#303 — Overlay iznad liste: veo ne zaustavlja `TouchScroller` (review N-37)**
- **Simptom (uspavano, nađeno čitanjem):** prst na otvorenom ShopSheetu (ili velu, ručki) skrola listu
  taba ispod; s povlačenjem ručke lista ide zajedno sa sheetom.
- **Uzrok:** `TouchScroller` sluša dodir u `_input()`, prije GUI-ja, i gleda samo vidljivost liste i
  pravougaonik. `MOUSE_FILTER_STOP` veoa zaustavlja samo GUI događaje. Testovi su sheet vozili kroz
  `simulate_drag` / `_on_veil_input`, pa pravi dodir nikad nije prošao kroz `TouchScroller`.
- **Rješenje:** sheet od `open()` do kraja zatvaranja ugasi `_input` TouchScrollerima u `scroll_root`
  (osim svojih), vrati ih u `_finish_close` / `_exit_tree`; smoke s pravim prstom (emulirani miš +
  ScreenTouch) preko sheeta.
- **Pravilo:** svaki overlay iznad skrol liste (sheet, popup, korpa) mora ugasiti `TouchScroller` ispod;
  veo / `MOUSE_FILTER_STOP` nije dovoljan. Test overlaya uvijek i pravim dodirom, ne samo pozivom funkcije.

**#304 — GUT IAP testovi ostave tokene u saveu; drugi GUT na istom APPDATA pada (postojeće, nije U0a)**
- **Simptom:** `test_iap_billing_flow.test_consumable_consumes_and_grants_once_per_token` i
  `test_iap_grant.test_loot_burst_token_grants_once` padaju (`[] != ["tok-lb"]`, `first` false) kad
  GUT ide drugi put s istim APPDATA; na svježem prolaze (707 / 707).
- **Uzrok:** grant snimi token (`record_granted_purchase_token` + snimanje), a `after_each` baze
  učita save (`load_player_save`) — tokeni `tok-lb` / `tok-burst` ostaju u `player_save.json`
  (potvrđeno grepom u izolovanom APPDATA). Bez izolacije bi išli u pravi save.
- **Prijedlog (vlasnik IAP testova):** testovi brišu svoje tokene (ili koriste jedinstvene po
  pokretanju); GUT uvijek sa svježim APPDATA.

## Za UZ

- **Review N-37 / N-38 / N-39** je uključen u drugi commit: `shop_sheet.gd` (pauza lista ispod,
  `open()` usred zatvaranja), `shop_screen.gd` (`on_hidden` prekinutog prelaza, signali `page_shown` /
  `page_hidden`), `shop_purchase_flow.gd` (`season_locked`), testovi. U2 / U3a / U3b: sheet dodaj kroz
  `shop.add_sheet` / `open_sheet` (roditelj = školjka, pa su sve liste taba pokrivene); sheet na Homeu
  (U3b) dobije `scroll_root` ako liste nisu ispod njegovog roditelja.
- **Fajlovi U0a** (commit na `claude/redesign-u0a-8a5e3f`): školjka, `scripts/ui/shop/*`, 6 sondi,
  `shop_tab_bar.gd`, `shop_buy_button.gd`, `shop_card.gd`, `ui_coin_price.gd`, `ui_shop_v2.gd`,
  4 mješovita smokea (samo put do kartice), `shop_shell_smoke.gd`, `test_shop_purchase_flow.gd`,
  `shop_shell_bench.gd` + `.uid` fajlovi novih skripti. `shop_screen.tscn` i `sheet_slide.gd` nisu
  mijenjani. Nema novih asseta ni zvukova (`sounds.json` netaknut).
- **Sonde:** mješoviti smokeovi su na sondama; poslije spajanja U1 / U2 / U3a / U4 mijenjaju samo svoju
  sondu (tabela gore). `text_clip_audit_smoke` i `screen_matrix_capture.gd` nisu dirani.
  `audio_smoke` radi kroz stari delegat `_on_cosmetic_buy_confirmed` (ostao u školjci).
- **Z:** toast 22 → 24, oblačić 21 → 23, sheet 21 (novo). Za dodir je bitan redoslijed u stablu, ne
  z: `add_sheet` dodaje sheet poslije tende, pa je i za dodir iznad nje (katalog, pravilo uz `move_child`).
- **U0b:** kuke `hub_page_entered` / `hub_page_left` / `hub_prewarm_step` su u školjci i rade i prije nego
  ih hub zove. Kad U0b-ov `touch_drive.gd` stigne, `shop_shell_smoke` može preći na njega (sad ima svoje
  `_touch` / `_drag`, prepisane iz `touch_scroll_smoke`). ShopSheet i K7 koriste `UiMotion.on()` /
  `UiMotion.dur()` — nema vlastite RM logike.
- **Boje potvrde:** plan / kit v1 kažu mint potvrda za Looks i Boosters, a Seasons spec ink + zlatni ✓.
  Zato `confirm_mint` (default `false` = stara ink potvrda); U1 ostavlja default, U2 / U3a uključe mint.
  Ako vlasnik želi svugdje istu boju, to je jedna linija po stranici.
- **O1** (Support bez IAP-a) namjerno nije uključen: U3a mijenja `tab_visible()` u
  `shop_page_support.gd` i `tab_shown_without_iap()` u `support_probe.gd`; `iap_off_smoke` ostaje isti.
- **A/B bench:** `scripts/dev/shop_shell_bench.gd` (env `MM_SHOP_VARIANTS=ime=res://….tscn,…`,
  `MM_REPS`, `MM_RM`, `MM_OUT`, `MM_SIZE`) — U1–U3a ga mogu koristiti za svoj prije / poslije Shopa.
  Kopija stare školjke za A/B (`game/_ab_tmp/`) nije commitana.
- **Worktree:** `.import` fajlovi koje je `--import` prepisao samo zbog kraja reda su vraćeni; tuđi
  `.uid` fajlovi (`audio_burst_bench`, `build24_*_capture`, `cosmetics_3_capture`, `ui_redesign_capture`,
  `test_audio_voices`) nisu commitani.
