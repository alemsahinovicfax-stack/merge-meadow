---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, boostovi, kamp, ux, hub]
povezano:
  - plan-fix-tel-9
  - plan-fix-tel-8e-boostovi-korpa
  - plan-fix-tel-9e-kamp-zakljucano
ai_sažetak: "FIX-TEL-9d: tap na boost bez resursa — shake dugmeta do kraja, pa hub prebaci u Camp na pravi tab, čip cvijeta koji fali se trese, okvir blinka i oblačić kaže „Need N more <ime>“; fale coini → coin čip gore blinka + „Need N more coins“; cvijeta nema u Campu → privremeni „duh“ čip (silueta, 0 / N) i uputa kako se dobija. Nikad u Shop."
---

# FIX-TEL-9d — Boost bez resursa → Camp pokaže šta fali

> Roditelj: [[plan-fix-tel-9|FIX-TEL-9]] · gradi na [[plan-fix-tel-8e-boostovi-korpa|8e]] (sheet boostova) · nastavak: [[plan-fix-tel-9e-kamp-zakljucano|9e]] · 2026-12-10

## Zahtjev vlasnika

„Kad na boostovima tapne da uzme boost, a nema dovoljno resursa, neka se taj shake završi pa ga igra prebaci u Camp. U Campu, ako postoji bar jedno od sjemena koje mu fali, to sjeme se označi, trese i poruka kaže koliko još fali. Isto za coine: pošalji u Camp, označi sjeme i coine gore koji fale — tresi, blinkaj okvir, nekako pokaži da fali. Ako tog sjemena nema u Campu, izmisli kako da mu pokažeš da fali.“

Pillar 2 (Fair F2P): igrač se šalje tamo **gdje se resurs pravi / prodaje** (Camp), **nikad u Shop** i bez ikakve ponude za plaćanje.

## Nalazi iz koda (stanje prije)

- Sheet boostova je na Homeu (`ui/main_menu.gd`). Tap na dugme cijene → `_on_upgrade_buy(kind)` → `_on_field_magnet/loot_boost/twin_pressed` → `GameState.try_upgrade_*`. Ako ne može: `_deny_upgrade(kind)` = `Sfx.play("ui_denied")` + `card.button.nudge()`.
- `UpgradePriceButton.nudge()` (`ui/popup/upgrade_price_button.gd`) je trzaj −8 / +8 / 0 px za **0,18 s**; s Reduce motion ga nema. Dugme je u sheetu (nije skrol) → touch klikne na pritisak.
- Cijena levela (`visual/ui_camp.gd`): `UP_FLOWER_COSTS [5, 10, 2, 5]`, `UP_FLOWER_SLOT [0, 1, 2, 2]` (0 = prvi ★2, 1 = drugi ★2, 2 = ★3 sezone), `UP_COIN_COST [100, 250, 500, 800]`. Plaća se **T3 cvijećem iz `garden_crystal_stash`** (Camp → tab **Flowers**), nikad sjemenom; vrsta = `GameState.upgrade_flower_type(season_id, level)`, sezona = `upgrade_sheet_season_id()` (polje otvoreno na Homeu, inače aktivna). Imaju = `spendable_upgrade_flowers` (sve, bez Kept granice).
- Hub (`meta/meta_hub_controller.gd`): `go_to_page(index, animated)` odmah instancira stranicu (`_load_page`; ako je u `BackgroundLoad`, uzme je iz threada), pa `SwipePager.go_to_page` → `page_changed` → `_on_page_changed` → `_refresh_embedded_page` → Camp `refresh_for_meta_hub()` (forsira default odabir!). Snap traje `SNAP_DURATION 0,28 s` (`UiMotion.dur` → 0,15 s s Reduce motion). Stranice van ekrana imaju `PROCESS_MODE_DISABLED`.
- Coin čip je u top baru huba (`coin_chip`, PanelContainer u HBoxu). Postoji `pulse_coin_chip()` (Shop „coins short“): prsten 6 px #FFD56B, `top_level`, 0,3 s.
- Camp (`camp/camp_controller.gd`): tabovi `_on_tab_pressed` (animira grid 0,16 s), odabir `_selected_crystal_type`, lista `stash_scroll` (ScrollContainer) → `StashLists` (VBox) → `SeedBagGrid` / `CrystalGrid` (2 kolone, čip 489 × 176). Prazan tab = `EmptyState` + skriven skrol i Trade bar.
- Oblačić sistema postoji: `CoachBubble` (`ui/popup/coach_bubble.gd`) — redovi s diskom (ikona ili crtež cvijeta), rep u 4 smjera, ne blokira dodir, `pop_in` / `pop_out` (Reduce motion: bez skale).
- Vodič (`ui/guide/guide_hub.gd`) pali lekciju Campa 0,6 s poslije dolaska na stranicu — mora pričekati dok traje oznaka.

## UX (tačno)

### Redoslijed i vremena

| t | Šta |
|---|---|
| 0 | Tap na sivo dugme cijene: `ui_denied` + **shake dugmeta −12 / +12 / −8 / +8 / 0 px, 0,32 s** (isti obrazac kao Shop „fali coina“; bio je 0,18 s ±8 — presitno da bi se „završio“). Red „Need …“ ispod dugmeta ostaje. |
| 0,46 s | (shake 0,32 + 0,14 pauze; s Reduce motion nema shakea → 0,30 s) hub kreće na **Camp** (klizanje 0,28 s). Sheet ostaje na Home stranici i klizne s njom van ekrana; zatvara se (bez animacije) kad je Home van vida. |
| odmah pri kretanju | Camp se pripremi: pravi tab bez animacije taba, odabran čip (Trade bar pokazuje taj cvijet — s 9e i katanac + „Magnet needs … more of these“), lista skrolovana na vrh / do čipa. |
| kad pager stane (≈0,75 s) | **Oznaka**: čip se trese (0,32 s, isti obrazac), oko njega **prsten 7 px #EF5D7A blinka 3×** (0,16 s gore / 0,16 s dolje), pa ostaje upaljen; **oblačić** ispod (ili iznad, ako nema mjesta) s diskom boje rariteta + crtež cvijeta: **„Need 3 more Barn Tulip“**. Fale coini → **isti prsten + shake na coin čipu gore** i oblačić ispod njega: **„Need 160 more coins“**. |
| +3,2 s | Sve se ugasi (fade 0,2 s): prsten, oblačići, duh čip. |
| bilo kad prije | **Dodir bilo gdje** gasi oznaku odmah (fade 0,12 s) — dodir i dalje radi svoje (ne troši se). Odlazak sa Camp stranice gasi oznaku bez animacije. |

### Šta fali → gdje

| Fali | Tab | Oznaka |
|---|---|---|
| samo cvijeće | Flowers | čip cvijeta (ili duh čip) + oblačić „Need N more <ime>“ |
| samo coini | Seeds | coin čip gore + oblačić „Need N more coins“ / drugi red „Trade spare seeds for coins“ (Seeds tab = odakle se najlakše prave coini) |
| oboje | Flowers | oboje: čip cvijeta + oblačić, coin čip + oblačić (svaki uz svoj resurs) |

### Cvijeta nema u Campu — „duh“ čip

- Na vrh Flowers liste (iznad grida, širina jednog čipa 489 × 176) privremeno stoji **duh čip**: isprekidan obrub (ink 45 %), u okviru **silueta** cvijeta (crtež T3 obojen tamno, 30 %), ime cvijeta, pilula **„0 / 5“** i kratka uputa ispod imena.
- Uputa (i drugi red oblačića): ima li sjemena te vrste u vreći → **„Merge its seeds in the Arena“** (ikona Arene); nema → **„Catch its seeds in runs“** (ikona sjemena).
- Oblačić: **„Need 5 Barn Tulip“** (bez „more“ kad nema nijednog).
- Duh se pojavi (fade + 0,85 → 1), trese i blinka kao pravi čip, a nestane s ostatkom oznake. Ne ulazi u broj na tabu i ne može se odabrati ni prodati. Ako je Flowers tab inače prazan (nema nijednog cvijeta), dok traje duh vidi se lista s njim umjesto praznog stanja; Trade bar ostaje skriven.

### Reduce motion

Bez shakea (dugme, čip, coin čip) i bez blinkanja — prsten je **stalno upaljen**, oblačić ulazi samo fadeom, duh bez skale. Poruka i oznaka ostaju; prelaz stranice kraći (`UiMotion.dur`). Pauza prije prelaza 0,30 s da se čuje „denied“ i vidi red „Need …“.

## Arhitektura

- `GameState.upgrade_shortfall(track, season_id = "")` (dio `upgrade_*`): `{track, season_id, level, flower_type, flower_cost, flower_have, flower_need, coin_cost, coin_need}`.
- `main_menu.gd` (samo deny put): `_deny_upgrade(kind)` → shake → `_route_missing_to_camp(kind)` (async, jedan na čekanju; otkaže se ako je sheet u međuvremenu zatvoren, polje zatvoreno ili igrač otišao s Homea).
- `meta_hub_controller.gd` (nove funkcije, odvojen blok): `show_missing_resources(req) -> bool`, `clear_missing_highlight(animated)`, `is_missing_highlight_active()`, `missing_highlight_info()`; token protiv zastarjelih korutina; čeka `swipe_pager.is_moving() == false` (najviše ~1,5 s); `_input` gasi oznaku na pritisak; `_on_page_changed` gasi kad se ode s Campa; coin prsten / shake / oblačić žive na hubu.
- `camp_controller.gd`: `prepare_missing_focus(req)` (tab bez animacije, odabir ili duh), `play_missing_highlight(req)` (skrol do čipa, oznaka, oblačić u koordinatama stranice), `clear_missing_highlight(animated)`, `missing_highlight_state()` za testove. Brojač taba i prazno stanje ne broje duha.
- `camp_stash_chip.gd`: `play_attention()` / `stop_attention(animated)` — prsten kao dijete chipa (raspoređen u `NOTIFICATION_SORT_CHILDREN` preko cijelog chipa + 6 px), shake preko `position:x` s vraćanjem i `queue_sort` roditelja na kraju.
- Novi `camp/camp_ghost_chip.gd` (CampGhostChip): crta duha (isprekidan obrub, silueta, tekst), isti `play_attention()` / `stop_attention()`.
- `guide_hub.gd` (jedna linija u `tick`): lekcija ne kreće dok `hub.is_missing_highlight_active()`.
- Stilovi / stringovi u `visual/ui_camp.gd`: `MISSING_RING`, `S_NEED_MORE`, `S_NEED_FIRST`, `S_NEED_COINS`, `S_HINT_MERGE`, `S_HINT_CATCH`, `S_HINT_TRADE`, `T_MISSING_*`.

## Rubni slučajevi

- Nema huba (samostalna `main_menu.tscn` u testovima) → samo stari deny (zvuk + shake), bez prelaza.
- Dupli tap na sivo dugme → jedan prelaz (drugi deny samo zvuk + shake).
- Igrač zatvori sheet / prevuče stranicu prije isteka pauze → prelaz se otkazuje.
- Hub zaključan (Arena runda) → bez prelaza.
- Camp stranica još nije učitana (lijeno / `BackgroundLoad`) → `go_to_page` je instancira odmah; oznaka čeka dok pager stane i raspored se složi (2 frejma), pa skrol do čipa.
- `refresh_for_meta_hub` (poziva ga prelaz) resetuje odabir — priprema ide **poslije** `go_to_page`, a odgođeni `_refresh_ui` nove stranice zadrži odabir (force zastavice su već potrošene).
- Rebuild grida usred oznake (npr. trejd) → čip / duh nestane; sve reference se provjeravaju `is_instance_valid`.
- Igrač ode sa Campa usred oznake → oznaka se gasi odmah; povratak na Camp ne vraća je.
- Vodič: lekcija Campa čeka kraj oznake.
- Sezona sheeta ≠ aktivna sezona (otvoreno polje druge sezone) → cvijet i broj su iz sezone sheeta (`upgrade_sheet_season_id`).

## Test plan

- Novi `dev/boost_missing_to_camp_smoke.gd` (hub scena, izolovan APPDATA, čist save): (1) fali cvijet koji postoji → poslije shakea hub je na Campu, tab Flowers, odabran taj čip, prsten aktivan, tekst „Need 3 more Barn Tulip“, sheet zatvoren; dodir bilo gdje gasi; (2) fali samo coin → tab Seeds, coin prsten + „Need N more coins“; (3) cvijeta nema → duh čip „0 / N“ + uputa, brojač taba bez duha; (4) oboje; (5) Reduce motion: nema shake / blinka, oznaka i tekst ostaju; (6) odlazak sa Campa gasi oznaku; (7) pravi `InputEventScreenTouch` na sivo dugme pokreće put; (8) Shop se nikad ne otvara.
- Postojeći: `upgrade_sheet_v2_smoke`, `meta_hub_smoke`, `meta_hub_flow_smoke`, camp smokeovi, `home_basket_picker_smoke`, `loot_camp_nav_smoke`.
- Slike `fix-tel-9-slike/9d_*`: sheet u deny, Camp s označenim čipom, coin čip, duh čip, oboje; 20:9 i 16:9.

## Rezultat (2026-12-10)

Urađeno kako je gore opisano; odstupanja od plana:

- **Prsten na čipu leži NA rubu chipa** (inset 0, 7 px, radius 20), ne 6 px van — skrol liste reže sve van chipa (lijeva kolona i prvi red bi imali odsječen prsten). Oko coin čipa gore prsten stoji 6 px van ruba.
- **Coin prsten i oblačić su djeca huba sa `z_index = 2`**: TopBar ima `z_index = 1`, pa se `top_level` prsten (obrazac iz `pulse_coin_chip`) crtao ispod neprozirnog top bara i nije se vidio (slika prije popravke: nema prstena). Vidi prijedlog za `greske-katalog`.
- **Sheet se zatvara 0,35 s poslije prelaza samo ako igrač nije već nazad na Homeu** — inače bi zakašnjelo zatvaranje ugasilo ponovo otvoren sheet (uhvatio test).
- Duh čip je `MarginContainer "GhostRow"` iznad `CrystalGrid` u `StashLists` (ne u gridu): broj na tabu i svi `CampStashChip` castovi ostaju čisti.
- Ghost tekst ispod imena je **„Not in your Camp"**; uputa ide u drugi red oblačića (u čip ne staje bez prelamanja).

Tekstovi (tačno): „Need 3 more Barn Tulip", „Need 5 Barn Tulip", „Merge its seeds in the Arena", „Catch its seeds in runs", „Need 200 more coins", „Trade spare seeds for coins", „Not in your Camp", pilula „0 / 5".

Fajlovi: `ui/main_menu.gd` (deny put), `ui/popup/upgrade_price_button.gd` (shake 0,32 s, vraća trajanje), `meta/meta_hub_controller.gd` (novi blok na kraju + po jedna linija u `_input` i `_on_page_changed`), `camp/camp_controller.gd` (prepare / play / clear + duh u `_refresh_stash_view`), `camp/camp_stash_chip.gd` (`play_attention`), novi `camp/camp_missing_fx.gd` (CampMissingFx) i `camp/camp_ghost_chip.gd` (CampGhostChip), `visual/ui_camp.gd` (konstante / tekstovi), `autoload/game_state.gd` (`upgrade_shortfall`), `ui/guide/guide_hub.gd` (lekcija čeka dok traje oznaka).

Testovi: novi `dev/boost_missing_to_camp_smoke.gd` — OK (sve tačke test plana, pravi `InputEventScreenTouch`; Shop se nikad ne pojavi). Regresija: vidi izvještaj sesije (camp / hub / upgrade smokeovi).

Slike (`fix-tel-9-slike/`): `9d_poslije_{20x9,16x9}_sheet_twin.png`, `…_sheet_twin_shake.png` (dugme usred shakea), `…_kamp_cvijet.png` (Barn Tulip + oblačić + Trade traka „Twin Seeds needs 3 more of these"), `…_kamp_coini_blink.png` / `…_kamp_coini.png` (coin čip), `…_kamp_duh.png` (duh čip + „Merge its seeds…"), `…_kamp_duh_oboje.png` (prazan Flowers tab, fale i cvijet i coini); Reduce motion: `9d_rm_20x9_kamp_cvijet.png`, `9d_rm_20x9_kamp_coini_blink.png`, `9d_rm_20x9_kamp_duh_oboje.png` (prsten odmah pun, bez blinka).

Otvoreno: oblačić ispod čipa privremeno prekrije red ispod (3,2 s ili do dodira) — prihvaćeno; da li Seeds tab kod „fale samo coini" treba i sam nešto označiti (npr. Trade dugme) — za sada samo coin čip + red „Trade spare seeds for coins".
