---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-22, shop, camp]
povezano: [plan-build-22a, camp-sell-cd-brief]
ai_sažetak: "Build 22 P2 (izmjene 1, 5, 6, 7): Shop iz menija otvara Looks; Camp Flowers ima rezervu gore i višak dolje, izbor i prodaja idu po višku dok ga ima; dugme „Sell all“ s ikonom coina; kraći tekst za Seeds."
---

# P2 — Shop na Looks, Camp: redoslijed, izbor, Sell all

## Cilj

1. Shop iz menija (Home → donji meni ili swipe) otvara tab **Looks**. Ulaz iz Ormara („More in Shop“) i dalje ide na Looks sa slotom.
2. U Camp → Flowers:
   - „Not recommended to sell“ (rezerva) je **gore**, „Recommended to sell“ (višak) **dolje**;
   - prvi izbor je uvijek iz viška;
   - dok se prodaje, izbor ide na **sljedeći čip viška**;
   - tek kad viška nigdje nema, Trade prelazi na prvi čip rezerve gore.
3. Dugme „Sell all extra“ postaje **„Sell all“**, a umjesto riječi „coins“ stoji ikona coina („+255 🪙“). Modal se zove „Sell all?“ i već ima coin i „+N“.
4. Tekst za Seeds je samo „Seeds merge into flowers in the Arena.“, bez „— sell only when the bag is full.“.

## Stanje u kodu (prije)

- `shop_screen.gd` `_enter_shop()` je otvarao `visible_tabs()[0]` (Seasons).
- `camp_controller.gd`:
  - `_build_sections` je stavljao višak gore;
  - `_crystal_step` i `_validate_crystal_selection` su poslije potrošenog viška birali **rezervu iste vrste** (pa je držanje stajalo na granici);
  - `_next_crystal_after` je birao bilo koji sljedeći čip.
- Tekstovi su u `ui_camp.gd` (`S_SELL_ALL*`, `S_SEEDS_SUB`). Dugme je `camp_section_header.gd` → `CampButton`.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | `UiShopV2.ENTRY_TAB = "looks"` + `entry_tab()`. Kad Looks nije vidljiv, ulaz ide na prvi vidljivi tab. Tab koji si izabrao ostaje dok si u Shopu, a na ponovni ulaz Shop opet kreće od Looks i vrha. | Vlasnik: meni → Looks. Ostali ulazi već idu na Looks (Ormar), a drugih ulaza u Shop nema (boost bez resursa vodi u Camp). |
| 2 | Sekcije se samo premještaju (`move_child`): rezerva, razdjelnik, pa višak s „Sell all“. Lekcija vodiča `camp_sell` ide istim redom („Flowers on top are kept…“, „Extra flowers sit below…“). | Isti čvorovi i stilovi, bez novog koda za crtanje. |
| 3 | `_next_crystal_after`: prvo sljedeći čip **viška** (poslije trenutnog, pa ukrug); tek kad viška nema, prva rezerva. Isto važi za tap i za držanje. | Tačno pravilo vlasnika. |
| 4 | **Držanje Trade** s viška jedne vrste nastavlja na višak sljedeće vrste i staje tek na rezervi (granica sezone ili boosta). | Kao stari automatski prelaz kad se vrsta potpuno proda. Prodaje se samo višak, a rezerva je i dalje zaštićena zaustavljanjem i rozim upozorenjem. |
| 5 | Tap na čip rezerve dok te vrste ima viška i dalje bira višak, i čip skoči. | Pravilo iz build 21 ostaje: prodaja prvo troši višak. |
| 6 | Ikona coina iza „+N“ (`CampButton.set_sub_icon`, 36 px). | Manje teksta, isti jezik kao modal i Shop. |
| 7 | Provjera skoka u testu ide preko brojača skokova na čipu (`jump_count`), umjesto provjere „skače li baš sada“. | U build 21 P13 je ta provjera pala pod opterećenjem; sad ne zavisi od tempa. |

## Testovi

- `shop_open_smoke`, `iap_off_smoke`, `meta_hub_flow_smoke`: Shop se otvara na Looks.
- `camp_sell_sections_smoke`:
  - novi raspored (rezerva pa višak);
  - „Sell all“ + „+N“ + vidljiva ikona coina;
  - novi korak 3b: kad je višak bundeve potrošen, izbor ide na višak tratinčice; poslije zadnjeg viška ide na prvu rezervu;
  - brojač skokova; uz Reduce motion nema skoka.
- `camp_boost_reserve_smoke` 2b: držanje s viška lale prelazi na višak suncokreta.
- `camp_hold_floor_smoke`: granica sezone bez drugog viška.
- Rezultat (smoke-all, `-CleanSave`): Shop, IAP, meta hub i Ormar 10/10; Camp i vodič 17/17 poslije prilagođavanja dva testa (`camp_boost_reserve`, `camp_hold_floor`) novom pravilu; GUT 196/196.

## Slike

- `P02-slike/sheet_camp.png`: split, prodaja rezerve, prazan višak, Seeds.
- `P02-slike/sheet_sell.png`: modal „Sell all?“ i stanje poslije prodaje.
- Slike su lokalne, nisu u gitu.

## Rezultat

- ✅ 2026-12-22.

## Povezano

- [[plan-build-22a]] · [[_index|← Produkcija]]
