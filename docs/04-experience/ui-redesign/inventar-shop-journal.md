---
type: iskustvo
status: aktivan
milestone: —
tags: [ui, redizajn, shop, journal, inventar]
povezano: [vizuelni-snimak-stila, ui-i-art-alati]
ai_sažetak: Inventar svih elemenata Shopa (i Journala) — šta crta koja skripta, stanja, tap, art i spisak stavki; snimci u snimci/.
---

# Inventar Shopa i Journala

Roditelj: [[04-experience/_index|Iskustvo]] · stil: [[vizuelni-snimak-stila]]. Snimci: `snimci/shop/`, `snimci/journal/` (skripta `game/scripts/dev/ui_redesign_capture.gd`, pokretanje `scripts/ui-redesign-capture.ps1`). Linkovi na snimke su uz svaki element; spisak svih snimaka je odmah ispod.

> Tekst je izvučen iz koda (linije provjerene čitanjem fajlova, stanje commita `a483b75`); snimci su iz iste verzije igre.

## Spisak snimaka

Logički px telefona: **1080×2400** (20:9) i **1080×1920** (16:9); `1080xNNNN` = duga slika cijelog taba / liste (SubViewport naraste za cijeli skrol). Stanja kartica i redova su samo na 20:9 (izgled kartice ne zavisi od omjera). Probni save: Amber Canopy aktivna, 15 000 coina, 13 otkrivenih cvjetova. Snimci su van ekrana, animacije uključene (reduce motion isključen). Ponovo: `.\scripts\ui-redesign-capture.ps1` (vidi zaglavlje skripte).

**Nije snimljeno:** karta „Coming soon" (Ember Fen više nije zaključan, a bez IAP-a se ne pojavljuje); link Restore purchases (skriven bez Play Billing veze — na računaru uvijek); kostur „Loading…" i NEW na ★3.

### Shop

| Snimak | Veličine |
|---|---|
| `01_looks_ulaz_vrh` | [1080x1920](snimci/shop/01_looks_ulaz_vrh_1080x1920.png), [1080x2400](snimci/shop/01_looks_ulaz_vrh_1080x2400.png) |
| `02_looks_skrol_02` | [1080x1920](snimci/shop/02_looks_skrol_02_1080x1920.png), [1080x2400](snimci/shop/02_looks_skrol_02_1080x2400.png) |
| `02_looks_skrol_03` | [1080x1920](snimci/shop/02_looks_skrol_03_1080x1920.png), [1080x2400](snimci/shop/02_looks_skrol_03_1080x2400.png) |
| `02_looks_skrol_04` | [1080x1920](snimci/shop/02_looks_skrol_04_1080x1920.png), [1080x2400](snimci/shop/02_looks_skrol_04_1080x2400.png) |
| `02_looks_skrol_05` | [1080x1920](snimci/shop/02_looks_skrol_05_1080x1920.png), [1080x2400](snimci/shop/02_looks_skrol_05_1080x2400.png) |
| `02_looks_skrol_06` | [1080x1920](snimci/shop/02_looks_skrol_06_1080x1920.png) |
| `02_looks_skrol_07` | [1080x1920](snimci/shop/02_looks_skrol_07_1080x1920.png) |
| `03_seasons_skrol_01` | [1080x1920](snimci/shop/03_seasons_skrol_01_1080x1920.png), [1080x2400](snimci/shop/03_seasons_skrol_01_1080x2400.png) |
| `03_seasons_skrol_02` | [1080x1920](snimci/shop/03_seasons_skrol_02_1080x1920.png) |
| `04_boosters_skrol_01` | [1080x1920](snimci/shop/04_boosters_skrol_01_1080x1920.png), [1080x2400](snimci/shop/04_boosters_skrol_01_1080x2400.png) |
| `05_looks_cijeli_tab` | [1080x9383](snimci/shop/05_looks_cijeli_tab_1080x9383.png) |
| `06_seasons_cijeli_tab` | [1080x2400](snimci/shop/06_seasons_cijeli_tab_1080x2400.png) |
| `07_boosters_cijeli_tab` | [1080x2400](snimci/shop/07_boosters_cijeli_tab_1080x2400.png) |
| `10_looks_kartica_coins_buy` | [1080x2400](snimci/shop/10_looks_kartica_coins_buy_1080x2400.png) |
| `11_looks_kartica_potvrda_prvi_tap` | [1080x2400](snimci/shop/11_looks_kartica_potvrda_prvi_tap_1080x2400.png) |
| `12_looks_kartica_drugi_tap_kupljeno_pop` | [1080x2400](snimci/shop/12_looks_kartica_drugi_tap_kupljeno_pop_1080x2400.png) |
| `13_looks_kartica_poslije_kupovine` | [1080x2400](snimci/shop/13_looks_kartica_poslije_kupovine_1080x2400.png) |
| `14_looks_yours_i_wearing` | [1080x2400](snimci/shop/14_looks_yours_i_wearing_1080x2400.png) |
| `15_looks_nema_coina_dugme` | [1080x2400](snimci/shop/15_looks_nema_coina_dugme_1080x2400.png) |
| `16_looks_nema_coina_tap_oblacic` | [1080x2400](snimci/shop/16_looks_nema_coina_tap_oblacic_1080x2400.png) |
| `17_looks_tap_na_pregled_potpis_a` | [1080x2400](snimci/shop/17_looks_tap_na_pregled_potpis_a_1080x2400.png) |
| `18_looks_tap_na_pregled_potpis_b` | [1080x2400](snimci/shop/18_looks_tap_na_pregled_potpis_b_1080x2400.png) |
| `19_looks_sir_pip_coins_buy` | [1080x2400](snimci/shop/19_looks_sir_pip_coins_buy_1080x2400.png) |
| `20_looks_sir_pip_potvrda` | [1080x2400](snimci/shop/20_looks_sir_pip_potvrda_1080x2400.png) |
| `21_looks_sir_pip_yours` | [1080x2400](snimci/shop/21_looks_sir_pip_yours_1080x2400.png) |
| `22_looks_sir_pip_obuci_toast` | [1080x2400](snimci/shop/22_looks_sir_pip_obuci_toast_1080x2400.png) |
| `23_looks_livada_wearing` | [1080x2400](snimci/shop/23_looks_livada_wearing_1080x2400.png) |
| `24_looks_okviri_albuma_wearing` | [1080x2400](snimci/shop/24_looks_okviri_albuma_wearing_1080x2400.png) |
| `25_looks_kraj_wardrobe_link` | [1080x2400](snimci/shop/25_looks_kraj_wardrobe_link_1080x2400.png) |
| `30_seasons_play_i_buy` | [1080x2400](snimci/shop/30_seasons_play_i_buy_1080x2400.png) |
| `31_seasons_potvrda_prvi_tap` | [1080x2400](snimci/shop/31_seasons_potvrda_prvi_tap_1080x2400.png) |
| `32_seasons_nema_coina` | [1080x2400](snimci/shop/32_seasons_nema_coina_1080x2400.png) |
| `33_seasons_nema_coina_tap_oblacic` | [1080x2400](snimci/shop/33_seasons_nema_coina_tap_oblacic_1080x2400.png) |
| `40_boosters_merge_hint_potvrda` | [1080x2400](snimci/shop/40_boosters_merge_hint_potvrda_1080x2400.png) |
| `41_boosters_nema_coina` | [1080x2400](snimci/shop/41_boosters_nema_coina_1080x2400.png) |
| `42_boosters_nema_coina_tap_oblacic` | [1080x2400](snimci/shop/42_boosters_nema_coina_tap_oblacic_1080x2400.png) |
| `43_boosters_merge_hint_owned_all_set` | [1080x2400](snimci/shop/43_boosters_merge_hint_owned_all_set_1080x2400.png) |
| `44_boosters_merge_hint_i_loot_burst` | [1080x2400](snimci/shop/44_boosters_merge_hint_i_loot_burst_1080x2400.png) |
| `45_boosters_loot_burst_potvrda` | [1080x2400](snimci/shop/45_boosters_loot_burst_potvrda_1080x2400.png) |
| `46_boosters_loot_burst_kupljen_toast` | [1080x2400](snimci/shop/46_boosters_loot_burst_kupljen_toast_1080x2400.png) |
| `47_boosters_merge_hint_owned_loot_burst` | [1080x2400](snimci/shop/47_boosters_merge_hint_owned_loot_burst_1080x2400.png) |
| `50_iap_support_skrol_01` | [1080x1920](snimci/shop/50_iap_support_skrol_01_1080x1920.png), [1080x2400](snimci/shop/50_iap_support_skrol_01_1080x2400.png) |
| `51_iap_seasons_vrh` | [1080x1920](snimci/shop/51_iap_seasons_vrh_1080x1920.png), [1080x2400](snimci/shop/51_iap_seasons_vrh_1080x2400.png) |
| `52_iap_boosters_vrh` | [1080x1920](snimci/shop/52_iap_boosters_vrh_1080x1920.png), [1080x2400](snimci/shop/52_iap_boosters_vrh_1080x2400.png) |
| `53_iap_looks_sir_pip_euro` | [1080x1920](snimci/shop/53_iap_looks_sir_pip_euro_1080x1920.png), [1080x2400](snimci/shop/53_iap_looks_sir_pip_euro_1080x2400.png) |
| `54_iap_support_kupljeno` | [1080x2400](snimci/shop/54_iap_support_kupljeno_1080x2400.png) |

### Journal

| Snimak | Veličine |
|---|---|
| `01_vrh_probni_save` | [1080x1920](snimci/journal/01_vrh_probni_save_1080x1920.png), [1080x2400](snimci/journal/01_vrh_probni_save_1080x2400.png) |
| `02_skrol_probni_save_01` | [1080x1920](snimci/journal/02_skrol_probni_save_01_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_01_1080x2400.png) |
| `02_skrol_probni_save_02` | [1080x1920](snimci/journal/02_skrol_probni_save_02_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_02_1080x2400.png) |
| `02_skrol_probni_save_03` | [1080x1920](snimci/journal/02_skrol_probni_save_03_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_03_1080x2400.png) |
| `02_skrol_probni_save_04` | [1080x1920](snimci/journal/02_skrol_probni_save_04_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_04_1080x2400.png) |
| `02_skrol_probni_save_05` | [1080x1920](snimci/journal/02_skrol_probni_save_05_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_05_1080x2400.png) |
| `02_skrol_probni_save_06` | [1080x1920](snimci/journal/02_skrol_probni_save_06_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_06_1080x2400.png) |
| `02_skrol_probni_save_07` | [1080x1920](snimci/journal/02_skrol_probni_save_07_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_07_1080x2400.png) |
| `02_skrol_probni_save_08` | [1080x1920](snimci/journal/02_skrol_probni_save_08_1080x1920.png), [1080x2400](snimci/journal/02_skrol_probni_save_08_1080x2400.png) |
| `02_skrol_probni_save_09` | [1080x1920](snimci/journal/02_skrol_probni_save_09_1080x1920.png) |
| `02_skrol_probni_save_10` | [1080x1920](snimci/journal/02_skrol_probni_save_10_1080x1920.png) |
| `03_cijela_lista_probni_save` | [1080x12074](snimci/journal/03_cijela_lista_probni_save_1080x12074.png) |
| `10_zalijepljeno_zaglavlje` | [1080x2400](snimci/journal/10_zalijepljeno_zaglavlje_1080x2400.png) |
| `11_redovi_t1_t2_t3_ceka_neotkriven` | [1080x2400](snimci/journal/11_redovi_t1_t2_t3_ceka_neotkriven_1080x2400.png) |
| `12_red_t3_ceka_tap_sjaj` | [1080x2400](snimci/journal/12_red_t3_ceka_tap_sjaj_1080x2400.png) |
| `13_red_t3_tap_prsten` | [1080x2400](snimci/journal/13_red_t3_tap_prsten_1080x2400.png) |
| `14_red_t3_coini_lete` | [1080x2400](snimci/journal/14_red_t3_coini_lete_1080x2400.png) |
| `15_red_t3_poslije_claima` | [1080x2400](snimci/journal/15_red_t3_poslije_claima_1080x2400.png) |
| `16_red_new_oznaka` | [1080x2400](snimci/journal/16_red_new_oznaka_1080x2400.png) |
| `17_detalj_otvaranje_animacija` | [1080x2400](snimci/journal/17_detalj_otvaranje_animacija_1080x2400.png) |
| `18_detalj_cvijeta_t1` | [1080x2400](snimci/journal/18_detalj_cvijeta_t1_1080x2400.png) |
| `19_detalj_cvijeta_t2` | [1080x2400](snimci/journal/19_detalj_cvijeta_t2_1080x2400.png) |
| `20_detalj_cvijeta_t3` | [1080x2400](snimci/journal/20_detalj_cvijeta_t3_1080x2400.png) |
| `21_prazan_journal_vrh` | [1080x2400](snimci/journal/21_prazan_journal_vrh_1080x2400.png) |
| `22_prazan_journal_cijela_lista` | [1080x12074](snimci/journal/22_prazan_journal_cijela_lista_1080x12074.png) |
| `23_prvi_cvijet_new` | [1080x2400](snimci/journal/23_prvi_cvijet_new_1080x2400.png) |
| `24_pun_journal_vrh` | [1080x2400](snimci/journal/24_pun_journal_vrh_1080x2400.png) |
| `25_pun_journal_cijela_lista` | [1080x12074](snimci/journal/25_pun_journal_cijela_lista_1080x12074.png) |
| `26_okvir_journal_gold_vrh` | [1080x2400](snimci/journal/26_okvir_journal_gold_vrh_1080x2400.png) |
| `27_okvir_journal_gold_skrol` | [1080x2400](snimci/journal/27_okvir_journal_gold_skrol_1080x2400.png) |
| `28_okvir_journal_gold_detalj` | [1080x2400](snimci/journal/28_okvir_journal_gold_detalj_1080x2400.png) |
| `29_okvir_journal_pressed_vrh` | [1080x2400](snimci/journal/29_okvir_journal_pressed_vrh_1080x2400.png) |
| `30_okvir_journal_pressed_skrol` | [1080x2400](snimci/journal/30_okvir_journal_pressed_skrol_1080x2400.png) |
| `31_okvir_journal_pressed_detalj` | [1080x2400](snimci/journal/31_okvir_journal_pressed_detalj_1080x2400.png) |
| `32_okvir_journal_night_vrh` | [1080x2400](snimci/journal/32_okvir_journal_night_vrh_1080x2400.png) |
| `33_okvir_journal_night_skrol` | [1080x2400](snimci/journal/33_okvir_journal_night_skrol_1080x2400.png) |
| `34_okvir_journal_night_detalj` | [1080x2400](snimci/journal/34_okvir_journal_night_detalj_1080x2400.png) |


# Shop — inventar trenutnog UI-ja (za redizajn)

> Stanje koda: worktree `ui-capture-b98683` (build 24 integracija, commit `a483b75`). Sve mjere su u logičkim px baze **1080 × 1920** (na višim telefonima stranica je viša, širina ostaje 1080). Boje su hex kako stoje u kodu. Font svuda: **Nunito Variable** (`res://assets/fonts/nunito/Nunito-Variable.ttf`), težina 800/900 kroz `UiStage.font` (`game/scripts/visual/ui_stage.gd:29`); tekst se crta s `UiHomeV3.draw_text` (`game/scripts/visual/ui_home_v3.gd:283`, line box = px, kao CSS `font: W px/1`).
>
> Dizajn handoffi na koje se kod poziva: `design_handoff_shop_v2/` (README, `design/ShopScreen.dc.html`, `godot/shop_v2_export.json`), `design_handoff_ads_only/godot/coin_price.json`, `premium_tag.json`, `shop_tabs.json`.
>
> **v1 činjenica koja mijenja sve:** `MonetizationConfig.IAP_ENABLED = false` (`game/scripts/monetization/monetization_config.gd:17`). Igrač vidi **3 taba** (Seasons · Looks · Boosters), sve se plaća **coinima**, nema € cijena ni taba Support. IAP grane su opisane jer je kod tu i vraća se kad se prekidač upali.

---

## 1. Pregled ekrana

### 1.1 Raspored odozgo prema dolje (u hubu)

| # | Sloj | Visina | Ko crta |
|---|------|--------|---------|
| 1 | **Hub header** (zajednički za sve stranice huba) | 143 | `game/scenes/meta/meta_hub.tscn` (TopBar), `game/scripts/meta/meta_hub_controller.gd` |
| 2 | **Shop stranica** (`ShopScreen`, Control full rect) | 1633 na 1920 (raste s telefonom) | `game/scripts/ui/shop_screen.gd`, scena `game/scenes/ui/shop_screen.tscn` |
| 2a | pozadina stranice `Bg` ColorRect `#FBEDD7` | cijela stranica | `shop_screen.gd:63` (`UiShopV2.PAGE`) |
| 2b | **Tenda s tabovima** `ShopTabBar` 1080 × 172, na y 0 stranice, z 20 — lebdi PREKO liste | 172 | `game/scripts/ui/shop_tab_bar.gd` |
| 2c | Tri (s IAP-om četiri) `ScrollContainer` stranice, jedna vidljiva; sadržaj počinje na y 196 (ispod tende) | full rect | `shop_screen.gd:144-169` |
| 2d | Plutajući slojevi: oblačić „Need N more coins" (z 21), toast (z 22) | — | `shop_screen.gd:107-115` |
| 3 | **Hub footer** (5 tabova) | 144 | `meta_hub.tscn` (PageIndicator/NavPanel), `game/scripts/ui/hub_tab.gd` |

(snimak: [01_looks_ulaz_vrh](snimci/shop/01_looks_ulaz_vrh_1080x2400.png), [05_looks_cijeli_tab](snimci/shop/05_looks_cijeli_tab_1080x2400.png)) · (snimak: [03_seasons_skrol_01](snimci/shop/03_seasons_skrol_01_1080x2400.png), [06_seasons_cijeli_tab](snimci/shop/06_seasons_cijeli_tab_1080x2400.png)) · (snimak: [04_boosters_skrol_01](snimci/shop/04_boosters_skrol_01_1080x2400.png), [07_boosters_cijeli_tab](snimci/shop/07_boosters_cijeli_tab_1080x2400.png))

**Hub header — šta se vidi na Shop stranici** (Shop nema svoj TopBar, `meta_hub_controller.gd:463-464`):
- Traka dusk plum `#2A2233` (`UiChrome.CHROME_DEEP`, `game/scripts/visual/ui_chrome.gd:9`), visina 143.
- Tri čipa (h 100, udubljen well `#1F1926`, broj 48 px krem `#FFF8F0`, ikona 64): **CoinChip** (`res://assets/ui/chrome/icon_coin.svg`), **SeedChip** (`res://assets/ui/chrome/icon_seed.svg`), **FlowerChip** (`res://assets/ui/chrome/icon_flower.svg`); desno **Settings** dugme (`res://assets/ui/chrome/icon_settings_light.svg`, ikona 56 u slotu 124).
- Shop utiče na header na tri načina: `refresh_top_bar` (broj coina, `meta_hub_controller.gd:754`), **puls coin čipa** kod coins.short (`pulse_coin_chip`, `meta_hub_controller.gd:870-909`: scale 1 → 1,06 (0,12 s back-out) → 1 (0,18 s) + prsten 6 px `#FFD56B` oko čipa koji izblijedi za 0,3 s) i **pop potrošnje** „−N" (`show_coin_spend_pop`, `meta_hub_controller.gd:913`: `FloatPop.spend_at`, roze broj 64/900 s ink obrubom 10 + coin 58, pada 60 px i nestaje za 0,6 s, ispod coin čipa — `game/scripts/ui/popup/float_pop.gd:111`).

**Hub footer — šta se vidi** (`UiChrome` `ui_chrome.gd:35-58`, `hub_tab.gd`):
- Traka `#2A2233`, visina 144 (rub 3 + 141). 5 tabova (slot 216 × 141, pločica 184 × 108 na y 20): **Shop** (indeks 0, krajnje lijevo) · Journal · Home · Camp · Arena (`game/scripts/meta/meta_hub_pages.gd`). Bez teksta, samo ikone.
- Na Shop stranici je tab Shop aktivan: peach pločica `#FFB88C`, ikona u boji `res://assets/ui/chrome/tab_shop.svg` 72 px + indikator 72 × 8 na y 6. Neaktivni tabovi: krem linijske ikone `tab_*_light.svg` 64 px.
- Crvena tačka (NotifyDot) na tabu Shop dok postoje nove nekupljene stvari koje igrač nije vidio u Looks i tutorijal je gotov (`meta_hub_controller.gd:862-864`, `GameState.cosmetics.has_new_in_shop()`).

### 1.2 Ulaz u Shop

| Ulaz | Šta se otvori | Kod |
|------|---------------|-----|
| Footer tab Shop ili swipe do stranice 0 | Hub zove `refresh_for_meta_hub` → `_enter_shop()`: počinje „posjeta" (snimak NEW stvari), dovrši gradnju, ugasi oblačić, **svi tabovi skrol na 0**, otvori **Looks** bez animacije | `shop_screen.gd:376-390`, `770-772`; `UiShopV2.ENTRY_TAB = "looks"` `game/scripts/visual/ui_shop_v2.gd:133`, `entry_tab()` `:137-139` |
| Ormar (Wardrobe sheet) → „More in Shop" | Ormar se zatvori, hub ode na Shop, `show_cosmetic_slot(slot, "")`: **Looks**, skrol na zaglavlje slota, zaglavlje **bljesne 1,2 s** | `game/scripts/ui/wardrobe_sheet.gd:661-662`, `game/scripts/ui/main_menu.gd:1819-1833`, `shop_screen.gd:395-425` |
| Ormar → tap na nekupljen skin iz Shopa (Sir Pip, Blossom, Sky, …) | Isto, ali skrol na **karticu tog skina** (`item_id`) | `wardrobe_sheet.gd:667-672`, `shop_screen.gd:416-422` |

- Ormar postavlja „override" koji važi **2 s** (`ENTRY_OVERRIDE_MSEC = 2000`, `shop_screen.gd:20`, `383`) — ako hub u tom roku pozove `_enter_shop`, ne resetuje na vrh Looksa nego ostaje na slotu.
- Komentar na vrhu `shop_screen.gd:6` („Ulaz iz footera uvijek otvara Seasons") je **zastario** — od builda 22 ulaz je Looks.
- Drugih ulaza nema (boost bez resursa vodi u Camp, nikad u Shop — Pillar 2; `ui_shop_v2.gd:131-132`).
- Van huba (stara samostalna scena `GameState.SCENE_SHOP`) tenda dobija safe-area gornju marginu 8 (`shop_screen.gd:69-70`).

### 1.3 Promjena taba

- Tap na tab → `ShopTabBar.tab_selected` → `select_tab` (`shop_screen.gd:330-336`) → `_show_page` (`:339-371`).
- Klizač (peach „thumb") klizne na novi tab za **0,2 s cubic-out** (`shop_tab_bar.gd:64-75`, `UiShopV2.T_TAB = 0.2`).
- Stranice: dolazna kreće s `±48 px` (`TAB_SLIDE_PX`) po x i alfom 0 → 1, odlazna alfa 1 → 0, sve 0,2 s cubic-out, paralelno; smjer po redoslijedu tabova (desni tab dolazi zdesna). Na kraju se odlazna sakrije.
- Promjena taba **poništava otvorenu potvrdu** coin kupovine (`_cancel_confirm`, `:346`).
- Ulazak na Looks u posjeti upiše „viđeno" (`mark_looks_seen`) i osvježi tačku u footeru (`:344-345`).
- Zvuk taba: `ui_tab`; pritisak taba: scale 0,97 oko centra (`shop_tab_bar.gd:136-146`).

### 1.4 Skrol

- Svaki tab je svoj `ScrollContainer` (`TabPage_Seasons`, `TabPage_Looks`, `TabPage_Boosters`, `TabPage_Support`), horizontalni skrol isključen, vertikalni bez scrollbara (`SCROLL_MODE_SHOW_NEVER`), `shop_screen.gd:145-151`.
- Neaktivne stranice se samo sakriju → pamte skrol dok si u Shopu; svaki ulaz u Shop ih vrati na 0 (`:381-382`).
- `TouchScroller.attach(scroll)` (`game/scripts/ui/touch_scroller.gd:33`) — skrol prstom preko kartica, pregleda i dugmadi, s inercijom; `DRAG_SCROLL.let_touch_through` na svaki refresh pretvara STOP u PASS (`shop_screen.gd:496-497`).
- Dugmad u skrolu (`HubPressable`) okidaju **na puštanje**, ako je pomak prsta ≤ 12 px (`TAP_SLOP`, `game/scripts/ui/drag_scroll.gd:7`); tabovi (van skrola) okidaju na dodir.
- Unutrašnje margine sadržaja: lijevo/desno **24**, gore **196** (tenda 172 + 24), dolje **64**; razmak kartica **32**; u Looks razmak između grupa slotova **44**, unutar grupe (zaglavlje + kartice) **20** (`shop_screen.gd:154-166`, `227`; `ui_shop_v2.gd:36-41`).
- Pošto tenda lebdi iznad liste (z 20), kartice pri skrolu prolaze **ispod** tende; donji rub tende je nazubljen (zaobljena dna pruga), pa se između „zubaca" vidi sadržaj.
- Približne visine sadržaja (s marginama): Seasons ≈ 1852 px (4 kartice), Boosters ≈ 1248 px (2 kartice), **Looks ≈ 9100 px** (16 kartica u 3 grupe).

---

## 2. Tabovi

Definicija: `UiShopV2.TABS = ["seasons","looks","boosters","support"]`, labele `["Seasons","Looks","Boosters","Support"]` (`ui_shop_v2.gd:130`, `150`). Vidljivi: `visible_tabs()` (`:145-149`) — bez IAP-a samo prva tri.

### 2.1 Tenda (ShopTabBar) — `game/scripts/ui/shop_tab_bar.gd`

| Dio | Izgled | Linije |
|-----|--------|--------|
| Kontrola | 1080 × 172, `mouse_filter IGNORE` (dodir imaju samo tabovi), z 20 (`shop_screen.gd:18`, `104`) | `:20-38` |
| Pruge tende | **18 pruga × 60 px** (= 1080), visina 160, ravan vrh, polukružno dno r 30. Naizmjenično mint `#A8E6CF` (parne) / krem `#FFF8F0` (neparne). Tri prolaza: (1) sjena — pruga 68 × 164, r 34, pomak y +6, `rgba(26,26,20,0.16)`; (2) ink obris — 68 × 164, r 34, `#2D3436`; (3) ispuna 60 × 160, r 30 | `_draw` `:93-107`, `_stripe` `:118-124` |
| Pozadina tabova | svaki vidljiv tab: bijelo `#FFFFFF`, radius 60, rub 3 ink, bez sjene | `:108-111`, `UiShopV2.tab_style(false)` `ui_shop_v2.gd:363-366` |
| Klizač (aktivan) | peach `#FFB88C`, radius 60, rub 4 ink, tvrda sjena y +6 (boja sjene kartice, alfa 0,24); klizi 0,2 s | `:112-114` |
| Tab (`ShopTabButton`, HubPressable) | samo labela: 44 px / 900, ink `#2D3436`, centrirano; `tap_sfx = "ui_tab"` | `:128-146` |
| Geometrija | tabovi na **y 10**, visina 120 (leže preko pruga). **3 taba: 336 × 120, x = 24 / 372 / 720** (korak 348). 4 taba (IAP): 249 × 120, x = 24 / 285 / 546 / 807 | `ui_shop_v2.gd:56-60`, `153-163` |
| Tačka na Looks | `NotifyDot.attach(tab, 60)`: crvena `#E8504A` Ø 36, rub 4 ink, gore desno (prelazi rub za 10), „diše" 1 → 1,12 svakih 1,6 s + peach pojas preko taba 0,6 s svake 3 s (bez toga uz Reduce motion) | `set_dot` `:46-54`, `game/scripts/ui/notify_dot.gd:17-30`, `134-144` |

Pravilo tačke na Looks: upaljena dok u **ovoj posjeti** postoji bar jedna kozmetička kartica s oznakom NEW (`_sync_new_looks`, `shop_screen.gd:446-453`).

### 2.2 Seasons

- Kartice: jedna `SeasonPackCard` po plaćenoj sezoni iz `SeasonCatalog.paid_defs()` redom iz `seasons.json`: **Moonlit Warren → Coral Tide Garden → Starfall Glade → Ember Fen** (`shop_screen.gd:174-178`).
- Gradi se samo ako je `_offers(sku)`: IAP uključen, **ili** coin ponuda (`IAPManager.is_coin_offer`), **ili** igrač već ima sezonu (`:182-183`).
- Kraj taba: **ništa** (nema završnog elementa).

### 2.3 Looks

Redoslijed gradnje (`_queue_looks`, `shop_screen.gd:203-219`): za svaki slot iz `cosmetics.json` po `order`:
1. Zaglavlje slota (`_SlotHeader`)
2. Kartice stavki slota po `order` — `ShopCosmeticCard` za `source: "shop"`, `ShopPremiumLookCard` za `source: "iap"` (Sir Pip; u v1 ide jer ima coin cijenu, `MonetizationConfig.shows_paid_offer`).

Rezultat u v1:

| Grupa | Zaglavlje | Kartice redom |
|-------|-----------|---------------|
| `pip_skin` | ikona `slot_pip.svg` + „Pip" | Pip Blossom · Pip Sky · **Sir Pip** (premium kartica) · Frost Pip · Lantern Pip · Acorn Pip · Honey Pip · Gardener Pip |
| `meadow_bg` | `slot_meadow.svg` + „Meadow" | Sunset Meadow · Lavender Meadow · Moonbeam Meadow · Peach Haze · Mint Morning |
| `journal_frame` | `slot_album.svg` + „Album" | Golden Album · Pressed Petals · Night Sky |
| kraj | — | pilula-link **„Wardrobe"** (`_PillLink`) |

**Zaglavlje slota `_SlotHeader`** (`shop_screen.gd:840-869`): 1032 × 96, bez pozadine; ikona 64 × 64 na (20, 16) (`UiWardrobe.icon(slot.icon)`, rezerva `res://assets/ui/wardrobe/slot_generic.svg`); naslov 48/900 ink na (100, 24). **Bljesak** (iz Ormara): ploča `#FFF6D6`, radius 48, rub 4 ink preko cijelog zaglavlja, drži **1,2 s** pa nestaje naglo (bez fade-a).

**Link „Wardrobe" `_PillLink`** (`shop_screen.gd:260-272`, `873-893`): centriran; pilula h 120 (+8 sjena), širina = 36 + 64 + 18 + širina teksta + 48; bijela `#FFFFFF`, radius 60, rub 4 ink, tvrda sjena y +8 `rgba(26,26,20,0.22)`; ikona 64 na (36, 28) — `UiAssets.get_chrome_icon("icon_wardrobe")` ne postoji, pa se koristi **`res://assets/ui/wardrobe/icon_wardrobe.svg`**; tekst „Wardrobe" 44/900 ink na x 118. Pritisak: lice se spusti 4 px. Tap (`_on_wardrobe_link`, `:648-663`): hub ode na **Home**, otvori se polje aktivne sezone (ako nije otvoreno) i nakon 4 frejma **Ormar** (`main_menu.gd:1782-1787`). Zvuk `ui_tap`.

### 2.4 Boosters

- Kartice: `ShopBoosterCard` za `merge_hint`, pa `loot_burst` (`MonetizationConfig.all_booster_ids()`, `monetization_config.gd:205`), ako `_offers(sku)` (`shop_screen.gd:275-279`).
- **Loot Burst se sakrije** kad `GameState.can_buy_loot_burst()` = false, tj. sve besplatne sezone su otključane (`shop_screen.gd:481-487`; `game/scripts/economy/boosters.gd:61-84`).
- Kraj taba: **„All set here"** (`_AllSet`, `shop_screen.gd:922-975`) — vidi se samo kad je **Merge Hint kupljen I Loot Burst sakriven** (`:488-489`).
  - Control 1032 × 252 (24 + 180 + 8 + 40), bez dodira.
  - Pip iz riga (`UiPip`): pogled `front`, kutija 190, miran (`still`), **u skinu koji igrač nosi**, oči `happy`, usta `smile`; stopala na (centar, 204). Prati promjenu skina.
  - Tekst „All set here" 40/900 `#555C5E`, centriran, y 212.

### 2.5 Support (samo s IAP-om — u v1 se **ne gradi i ne vidi**)

- `_queue_support` izlazi odmah kad `iap_enabled()` = false (`shop_screen.gd:299-304`).
- S IAP-om: `ShopSupportCard` Remove Ads, pa Starter Pack, pa link **„Restore purchases"** (`_RestoreLink`, `:897-917`): podvučen tekst 38/800 (ink; dok traje „Restoring…" u `#555C5E`), podvlaka 3 px 8 px ispod teksta, zona (64 + tekst) × 120; vidi se samo kad billing nije stub (`:492-494`). Tap → `IAPManager.restore_purchases()`, toast „Purchases restored".

---

## 3. Kartice

### 3.0 Zajednička baza `ShopCard` + dugme `ShopBuyButton` + lice `UiCoinPrice`

**ShopCard** (`game/scripts/ui/shop_card.gd`):
- Širina **1032** (`CARD_W`), visina po vrsti (`set_card_height`, `:40-45`; min. size uključuje +10 za sjenu).
- Pozadina (`_draw_card_bg`, `:102-104`): bijela `#FFFFFF`, ili **`#FFF6D6`** kad je „tvoje" (`yours`); rub **4** ink `#2D3436`, radius **36**, **tvrda sjena** y +10 `rgba(26,26,20,0.22)` (bez blura).
- Unutrašnji pad 20 (+ rub 4 = 24 od ivice).
- **Red s dugmetom** na dnu: počinje na `card_h − 144` (`row_top`, `:49-50`), visok 120; dugme desno, 24 od desnog ruba (`_place_buy`, `:53-57`).
- **Blok imena** (`_draw_name_block`, `:108-125`): ime **52/900** (boja ink ili po kartici) lijevo (x 24), vertikalno centrirano u redu od 120; ispod opcioni **podnaslov 36/800 `#555C5E`** (razmak 10) ili **status pilula**.
- **Status pilula** (`_draw_status`, `:128-131`): h 56, radius 28, rub 3 ink, pad 22, tekst 34/900 ink. Tekstovi (`UiShopV2.status_for`, `ui_shop_v2.gd:250-260`): „Cancelled" (`#FFCCD5`), „Pending" (`#FFE8B8`), „Didn’t go through" (`#FFCCD5`). Briše se na sljedeći tap dugmeta (`clear_status`).
- Coin signali (v1): `coin_buy_requested`, `coin_buy_confirmed`, `coin_short` (`:10-12`, `_coin_tap` `:83-91`).
- Cijena na dugmetu (`offer_price_text`, `:96-99`): IAP → € iz prodavnice; v1 → coini formatirani kao u headeru („10,000", `UiChrome.format_count`).

**ShopBuyButton** (`game/scripts/ui/shop_buy_button.gd`, nasljeđuje `HubPressable`):
- Kartice Seasons koriste veličinu **S**, Looks i Boosters **M**; Support (IAP) nema `size_key` → širina po sadržaju, min 280 (`:28-32`, `_fit` `:212-232`).
- Kad postoji `size_key`, lice crta **`UiCoinPrice.draw`** (`game/scripts/visual/ui_coin_price.gd:112-162`); `money.busy`/`money.dim` i Support idu starim crtanjem (`shop_buy_button.gd:243-290`).
- Pritisak: lice se spusti do **4 px** (sjena ostaje na 8). Promjena stanja: **pop** scale 1 → 1,06 → 1 za 0,22 s (back-out; uz Reduce motion bez vrha) (`_pop` `:195-205`).
- Potvrda (`coins.confirm`): **zlatna traka** pri dnu lica koja se skupi za **3 s** (`_sync_confirm_bar` `:77-91`).
- Kupljeno iz potvrde: **0,6 s mint „✓ Yours"** + **prsten** (`_play_buying` `:95-107`), pa krajnje stanje.
- coins.short tap: **drhtaj** x −12 / 12 / −8 / 8 / 0 za 0,32 s (bez drhtaja uz Reduce motion), zvuk `ui_denied`, signal `short_tapped` (`:147-172`).
- Zvuk tapa (`_tap_sound`, `:176-182`): coins.buy / money.buy → `ui_tap`; play → `ui_play`; coins.confirm i owned → bez tap zvuka (kupovina / oblačenje sviraju svoje).
- Dodirljivo (`is_tappable`, `:140-144`): coins.buy, coins.confirm, coins.short, money.buy, play; owned samo ako `owned_tappable` (Sir Pip nenošen).

**Veličine lica `UiCoinPrice.SIZES`** (`ui_coin_price.gd:16-20`):

| Ključ | Gdje | Lice (w × h) | Footprint (+8 sjena) | Font | Ikona | Gap |
|-------|------|--------------|----------------------|------|-------|-----|
| S | Seasons kartica | 300 × 120 | 300 × 128 | 44 | 48 | 12 |
| M | Looks, Sir Pip, Boosters | 320 × 120 | 320 × 128 | 52 | 56 | 12 |
| L | (Home kartica teme, ne Shop) | 360 × 132 | — | 56 | 64 | 14 |

Radius = h/2 (60), rub 4, sjena tvrda y +8 `rgba(26,26,20,0.28)`; „ravna" stanja (short, buying, owned) leže 8 px niže bez sjene.

**Stanja dugmeta — izgled** (`UiShopV2.button_style/button_ink` `ui_shop_v2.gd:331-360`, `UiCoinPrice.fill/ink` `ui_coin_price.gd:78-101`):

| Stanje (`UiShopV2`) | Lice | Ispuna | Tekst / ikona | Sadržaj |
|---------------------|------|--------|---------------|---------|
| `coins.buy` | buy | zlatna `#FFD56B`, sjena | ink `#2D3436` | `icon_coin.svg` + cijena („2,500") 52/900 tabularno |
| `coins.confirm` | confirm | ink `#2D3436`, sjena | zlatna `#FFD56B` | `check_confirm.svg` + cijena; traka 8 px `#FFD56B`, 12 px od dna, širina (w − h) → 0 za 3 s |
| `coins.short` | short | `#F1EAE0`, rub ink 35 %, ravno (−8 px) | `#555C5E` | `icon_coin.svg` + cijena |
| (prelaz) | buying | mint `#A8E6CF`, ravno | ink | `check_ink.svg` (0,8 × ikona) + „Yours" (max 48 px); prsten `#FFF5D1` debljine 12, radijus 0,3 h → 1,6 h, alfa 1 → 0 za 0,42 s |
| `owned` | owned | mint `#A8E6CF`, ravno | ink | `check_ink.svg` + „Yours" / „Wearing" / („Ads off" / „Claimed" na Support) |
| `play` | play | peach `#FFB88C`, sjena | ink | trokut ▶ (0,75 × font) + „Play" |
| `money.buy` (IAP) | eur | ljubičasta `#D4A5FF`, sjena | ink | € string centriran (52; >7 znakova 44 na Supportu) |
| `money.busy` (IAP) | staro | `#EAD2FF`, spušteno 8, bez sjene | ink | 3 tačke Ø 20, razmak 14, pulsiraju (period 0,9 s) — **jedina petlja u Shopu** |
| `money.dim` (IAP) | staro | `#EAD2FF`, rub ink 30 %, ravno | `#555C5E` | € string |

### 3.1 SeasonPackCard — `game/scripts/ui/season_pack_card.gd`

(snimak: [30_seasons_play_i_buy](snimci/shop/30_seasons_play_i_buy_1080x2400.png), [31_seasons_potvrda_prvi_tap](snimci/shop/31_seasons_potvrda_prvi_tap_1080x2400.png), [32_seasons_nema_coina](snimci/shop/32_seasons_nema_coina_1080x2400.png), [33_seasons_nema_coina_tap_oblacic](snimci/shop/33_seasons_nema_coina_tap_oblacic_1080x2400.png))

**Dimenzije:** 1032 × **364** (+10 sjena) (`SEASON_CARD_H`, `:58`).

**Dijelovi:**
| Dio | Detalj | Linije |
|-----|--------|--------|
| Pozadina — **panorama** | Recept `kits[id].shop` iz `game/data/seasons/seasons_kit.json` (1032 × 364, slojevi band/scatter/shape/ridge/poly), crta `SeasonBackdrop.draw` u rect unutar ruba (grow −4). Uglovi: maske u boji stranice `#FBEDD7` (radius 32), pa rub 4 ink radius 36; sjena = oblik kartice pomjeren +10 minus tijelo, `rgba(26,26,20,0.22)`. Sve 4 plaćene sezone imaju recept. | `:41-44`, `:133-162`; `game/scripts/visual/season_backdrop.gd:137` |
| Rezerva bez recepta | ravna boja tla livade (`UiHomeField.MEADOW_GROUND`, npr. `#B8BDFF` Moonlit) + rub + sjena | `:142-147` |
| **6 portreta cvijeća** | `ShopFlowerPortrait` (3.7), roster sezone redom; **5 × Ø 148 + ★3 (raritet 3) Ø 172**; red visine 176 počinje na y 24; diskovi vertikalno centrirani (148 → y 38, 172 → y 26); x od 24 s jednakim razmakom (≈14,4) do 1008 | `_build_portraits` `:64-88`, `PORTRAIT_ROW_H` `:15` |
| Ime sezone | 52/900, **boja iz kita** `palette.ink_field` (Moonlit/Starfall/Ember `#FFF8F0` na tamnoj panorami, Coral `#1A1A14`); rezerva `#1A1A14` (`INK_NAME_SEASON`); x 24, red y 220–340; bez podnaslova | `_draw_front` `:165-167` |
| Dugme | S (300 × 120) na x 708, y 220 | `:59` |
| „Coming soon" pilula (stanje soon) | umjesto dugmeta: krem `#FFF8F0`, radius 60, **isprekidan rub 4 ink**, h 120, širina 88 + tekst, desno; tekst 44/900 ink; portreti na **50 %** alfe; bez cijene | `:46-49`, `:168-174` |

**Stanja** (`UiShopV2.season_state`, `ui_shop_v2.gd:224-231`):

| Stanje | Kad | Izgled | Tap |
|--------|-----|--------|-----|
| `soon` | sezona test-zaključana (`GameState.is_test_locked_season`) ili nema SKU | portreti 50 %, „Coming soon", nema dugmeta | ništa |
| `play` | sezona kupljena | peach „▶ Play" | `open_home_pressed` → `_on_open_on_home` (`shop_screen.gd:682-693`): fokus trake plaćenih na tu sezonu, Home band „paid", otvori njeno polje, hub ide na **Home** |
| `coins.buy` (v1) | coina ≥ 10,000 | zlatno, „10,000" | 1. tap → potvrda (3 s) |
| `coins.confirm` (v1) | nakon 1. tapa | ink, ✓ + „10,000", traka 3 s | 2. tap → `IAPManager.buy_with_coins` → buying 0,6 s → **Play** |
| `coins.short` (v1) | coina < 10,000 | `#F1EAE0`, siva cijena | drhtaj + `ui_denied` + puls coin čipa + oblačić „Need N more coins" |
| `money.buy/busy/dim` (IAP) | IAP uključen | € cijena iz Playa (rezerva €2.99/€3.49) | `buy_pressed` → `IAPManager.purchase` |

**Ember Fen danas:** `LOCK_UNRELEASED_SEASONS = false` (`game/scripts/economy/seasons.gd:32-33`, build 23 E1) → Ember **nije** zaključan i prodaje se kao ostale za 10,000. Stanje `soon` je danas **nedostižno u v1**: zaključana sezona nije coin ponuda (`IAPManager.is_coin_offer`, `game/scripts/monetization/iap_manager.gd:204-207`), pa se njena kartica u v1 uopće ne gradi (osim ako je već kupljena). „Coming soon" kartica se vidi samo s IAP-om + lokotom.

### 3.2 ShopCosmeticCard — `game/scripts/ui/shop_cosmetic_card.gd`

(snimak: [10_looks_kartica_coins_buy](snimci/shop/10_looks_kartica_coins_buy_1080x2400.png), [11_looks_kartica_potvrda_prvi_tap](snimci/shop/11_looks_kartica_potvrda_prvi_tap_1080x2400.png), [12_looks_kartica_drugi_tap_kupljeno_pop](snimci/shop/12_looks_kartica_drugi_tap_kupljeno_pop_1080x2400.png), [14_looks_yours_i_wearing](snimci/shop/14_looks_yours_i_wearing_1080x2400.png), [16_looks_nema_coina_tap_oblacic](snimci/shop/16_looks_nema_coina_tap_oblacic_1080x2400.png)) · (snimak: [23_looks_livada_wearing](snimci/shop/23_looks_livada_wearing_1080x2400.png)) · (snimak: [24_looks_okviri_albuma_wearing](snimci/shop/24_looks_okviri_albuma_wearing_1080x2400.png))

**Dimenzije:** 1032 × **488** (+10) = 4 + 20 + 300 + 20 + 120 + 20 + 4 (`:33`).

**Dijelovi:**
| Dio | Detalj | Linije |
|-----|--------|--------|
| Prozor pregleda `ItemPreview` | (24, 24), **984 × 300**, `SIZE_STAGE`, okvir rub 4 ink radius 24, uglovi maskirani bojom kartice; vrsta = `slot.preview` (companion / meadow / album) — vidi 3.8 | `:34-40`, `configure` `:76-81` |
| **NEW** oznaka | gore lijevo u pregledu (16, 16), z 16; pilula `#FFCCD5`, rub 3 ink, radius 23, pad 21 lijevo/desno, tvrda sjena y +3 (ink 22 %); „NEW" 30/900 ink, tracking 0,06 em; visina iz sadržaja (~36) | `:45-58`; `UiJournal.new_badge_style` `game/scripts/visual/ui_journal.gd:266-281`, `NEW_BADGE_FONT` `:76` |
| **EquippedBadge** (nošeno) | gore desno u pregledu (904, 16), Ø 64: krem disk r 32 `#FFF8F0`, ink disk r 28, krem kvačica debljine 5 | `:41-44`, `_Badge` `:130-141` |
| Ime | 52/900 ink, x 24, red y 344–464, bez podnaslova | `_draw` `:125-127` |
| Dugme | M (320 × 120) na x 688, y 344 | `:59-61` |

**Pravilo NEW** (`shop_screen.gd:433-453`; `game/scripts/economy/cosmetics.gd:163-186`): stavka je `source: shop`, nije kupljena i `new_since` > `looks_seen` igrača. Snimak se pravi **na ulazu u Shop**; ulazak u Looks odmah upiše `looks_seen = catalog_version (2)`, ali oznake i tačka na tabu ostaju do sljedećeg ulaska. Kupovinom oznaka nestaje. U v1 to su **10 stavki paketa 2** (`new_since: 2`): Frost, Lantern, Acorn, Honey, Gardener, Moonbeam Meadow, Peach Haze, Mint Morning, Pressed Petals, Night Sky. Sir Pip (iap) nikad nema NEW.

**Stanja** (`UiShopV2.cosmetic_state`, `ui_shop_v2.gd:196-204`):

| Stanje | Izgled kartice | Dugme | Tap |
|--------|----------------|-------|-----|
| `coins.buy` | bijela | zlatno, coin + cijena | `buy_requested` → `_request_confirm(item_id)` (`shop_screen.gd:519-523`): sve kartice se osvježe, ova u potvrdu; tajmer **3 s** (`T_CONFIRM_TIMEOUT`) → nazad na buy |
| `coins.confirm` | bijela | ink, ✓ + cijena, traka 3 s | `buy_confirmed` → `_on_cosmetic_buy_confirmed` (`:540-558`) → `GameState.buy_cosmetic_with_coins` (kupi **i odmah obuče**, `cosmetics.gd:61-74`) |
| `coins.short` | bijela | `#F1EAE0`, siva cijena | drhtaj + `ui_denied`; `short_tapped` → `_short_feedback` (`:581-585`): poništi potvrdu, puls coin čipa, oblačić „Need N more coins" |
| `owned` (nije nošeno) | **`#FFF6D6`** | mint „✓ Yours", nedodirljivo | ništa (oblači se u Ormaru) |
| `owned` + nošeno | `#FFF6D6` + EquippedBadge | mint „✓ Wearing", nedodirljivo | ništa |

Rezultat 2. tapa: „Purchased…" → `Sfx coins_spend` + haptika 25 ms + skok Pipa u pregledu (`show_bought` → `ItemPreview.hop`) + pop „−N" ispod coin čipa + `cosmetics_changed`; dugme: buying 0,6 s → „✓ Wearing". „Need…" (coini nestali u međuvremenu) → oblačić. Ostalo → status pilula „Didn’t go through". **Nema toasta** za coin kozmetiku.

Napomena: doc-komentar na vrhu fajla (`:4-8`) spominje „Owned" i „bez rečenice" — zastarjelo; kod pokazuje „Yours"/„Wearing" i oblačić „Need N more coins". `UiShopV2.S_OWNED` („Owned") se ne koristi nigdje.

### 3.3 ShopPremiumLookCard (Sir Pip) — `game/scripts/ui/shop_premium_look_card.gd`

(snimak: [19_looks_sir_pip_coins_buy](snimci/shop/19_looks_sir_pip_coins_buy_1080x2400.png), [20_looks_sir_pip_potvrda](snimci/shop/20_looks_sir_pip_potvrda_1080x2400.png), [21_looks_sir_pip_yours](snimci/shop/21_looks_sir_pip_yours_1080x2400.png), [22_looks_sir_pip_obuci_toast](snimci/shop/22_looks_sir_pip_obuci_toast_1080x2400.png))

**Dimenzije:** 1032 × 488 (+10), isto kao 3.2 (`:35`).

**Dijelovi:**
| Dio | Detalj | Linije |
|-----|--------|--------|
| Pregled | `ItemPreview` 984 × 300 na (24, 24), vrsta **companion** s lookom `{"skin":"knight"}`, pozadina Country Bloom | `:36-42`, `:78` |
| Oznaka **Special** (L) | `SpecialTag` na (20, 20) u pregledu, z 16: pilula `#C2E2FA`, h 60, radius 30, rub 3 ink, bez sjene; `icon_special.svg` 36 (pad lijevo 14, gap 8) + „Special" 34/900 ink, pad desno 24 | `:43-49`; `game/scripts/ui/special_tag.gd:9-50`; `UiShopV2.PREMIUM_TAG_POS` `ui_shop_v2.gd:128` |
| EquippedBadge | isto kao 3.2, (904, 16), z 16, samo kad je nošen | `:50-57`, `_draw_worn_badge` `:119-123` |
| Ime + podnaslov | „Sir Pip" 52/900 + „Meadow Knight · Looks only" 36/800 `#555C5E` | `_draw` `:114-116` |
| Dugme | M na x 688, y 344; `owned_tappable` kad je kupljen a nije nošen | `:58-61`, `:79-80` |

**Stanja** (v1: `UiShopV2.coin_state(sku, confirm_id)`; IAP: `money_state`) — `configure` `:64-81`:

| Stanje | Kartica | Dugme | Tap |
|--------|---------|-------|-----|
| `coins.buy` | bijela | zlatno „3,000" | potvrda 3 s (`coin_buy_requested`) |
| `coins.confirm` | bijela | ink ✓ „3,000" + traka | `coin_buy_confirmed` → `_on_coin_buy_confirmed` (`shop_screen.gd:626-635`) → `IAPManager.buy_with_coins("pip_knight")`: −3000 coina, grant kao Play, **obuče odmah** |
| `coins.short` | bijela | `#F1EAE0` | drhtaj + puls čipa + oblačić |
| `owned`, nije nošen | **bijela** (za razliku od 3.2!) | mint „✓ Yours", **dodirljivo** | `wear_pressed` → `_on_premium_wear` (`shop_screen.gd:562-572`): obuci, `Sfx wear`, skok Pipa, toast **„Pip wears Sir Pip"** |
| `owned`, nošen | `#FFF6D6` + badge | mint „✓ Wearing", nedodirljivo | ništa |
| `money.buy/busy/dim` (IAP) | bijela | € „€3.99" / tačke / prigušeno | `buy_pressed` → `IAPManager.purchase` |

Nakon coin kupovine: `purchase_completed` → `AudioManager` svira `coins_spend` + haptika 25 (`game/scripts/autoload/audio_manager.gd:106-113`), Shop: refresh, skok Pipa, toast „Pip wears Sir Pip" (`shop_screen.gd:704-722`), pop „−3000" ispod čipa.

### 3.4 ShopBoosterCard — Merge Hint — `game/scripts/ui/shop_booster_card.gd`

(snimak: [40_boosters_merge_hint_potvrda](snimci/shop/40_boosters_merge_hint_potvrda_1080x2400.png), [41_boosters_nema_coina](snimci/shop/41_boosters_nema_coina_1080x2400.png), [42_boosters_nema_coina_tap_oblacic](snimci/shop/42_boosters_nema_coina_tap_oblacic_1080x2400.png), [43_boosters_merge_hint_owned_all_set](snimci/shop/43_boosters_merge_hint_owned_all_set_1080x2400.png))

**Dimenzije:** 1032 × 488 (+10) (`setup` `:33-34`).

| Dio | Detalj | Linije |
|-----|--------|--------|
| Vinjeta Arene | Control 984 × 300 na (24, 24) (`clip_contents` je uključen, ali GL Compat ne reže — uglove maskira overlay). Pozadina `ArenaMeadowBg` 1080 × 1633 pomjerena na (−48, −636), sezona Country Bloom, T3 nivo 1,0 (proceduralno, bez fajla) | `:35-48` |
| 5 sjemenki | `ArenaChipDraw.draw_chip` tier 1, rim u boji rariteta: daisy (x 146, „drag" = podignuta), clover (326), daisy (512, puls), tulip (700, ljubičasti rim — raritet 2), daisy (876, puls); svi na y 146 | `VIGNETTE` `:15-16`, `_Overlay._draw` `:132-139` |
| Oznaka Merge Hint | 4 kutne zagrade oko daisy (512, 146): okvir 156, krak 40, prvo ink traka 18, pa `#DCF5EC` 10 | `UiShopV2.draw_merge_hint` `ui_shop_v2.gd:289-301` |
| Okvir | rub 4 ink, radius 24, uglovi maskirani bojom kartice | `ShopCard.draw_frame_masked` `shop_card.gd:147-163` |
| Ime + podnaslov | „Merge Hint" + „Marks the closest match" | `:106-107` |
| Dugme | M, „1,500" | `:65-67` |

**Stanja:** coins.buy / coins.confirm / coins.short kao gore; kupljen → `owned`: kartica `#FFF6D6`, mint „✓ Yours" (nedodirljivo). Uvijek vidljiv. Kupovina: `IAPManager.buy_with_coins("booster_merge_hint")` → `GameState.merge_hint_owned = true`; bez toasta; zvuk `coins_spend` (AudioManager), pop „−1500".

### 3.5 ShopBoosterCard — Loot Burst

(snimak: [44_boosters_merge_hint_i_loot_burst](snimci/shop/44_boosters_merge_hint_i_loot_burst_1080x2400.png), [45_boosters_loot_burst_potvrda](snimci/shop/45_boosters_loot_burst_potvrda_1080x2400.png), [46_boosters_loot_burst_kupljen_toast](snimci/shop/46_boosters_loot_burst_kupljen_toast_1080x2400.png))

**Dimenzije:** 1032 × **448** (+10) (vizual 260, `LOOT_H` `:18`).

| Dio | Detalj | Linije |
|-----|--------|--------|
| Vizual 984 × 260 na (24, 24) | tri trake sezone „from" (`UiShopV2.season_bands`: nebo = tlo + 30 % bijele y 0–82, tlo cijelo, blizina × 0,93 od y 174) | `:146-149`, `_bands` `:112-114`, `ui_shop_v2.gd:383-384` |
| Portret cvijeta | `ShopFlowerPortrait` Ø **204** (`LOOT_PORTRAIT`) na (36, 24): ★3 cvijet sezone koja otključava sljedeću besplatnu (npr. pumpkin za Frost Orchard) | `:50-51`, `:76-79` |
| „+5" bedž | ink pilula, rub 4 krem `#FFF8F0`, radius 38, h 76, na (172, 152); „+5" 48/900 krem | `_draw_plus` `:186-189` |
| Katanac + sljedeća sezona | `icon_lock.svg` 52 na (312, 52); ime sljedeće besplatne sezone 44/900 `#1A1A14` na (378, 56); desno „have / need" 44/900 tabularno (desni kraj x 936) | `:150-163` |
| Traka napretka | (312, 134), 624 × 52: krem `#FFF8F0` r 26; „have" mint `#A8E6CF` (lijevi uglovi r 26, desni rub 4 ink); „+5" segment `#DCF5EC` r 18 s isprekidanim ink rubom 3; okvir rub 4 ink r 26 | `:164-184`, `BAR_W` `:19` |
| Okvir | maskirani uglovi, rub 4, r 24 | `:143-144` |
| Ime | „Loot Burst", bez podnaslova | `:108-109` |
| Dugme | M, „1,000" | — |

**Stanja:** potrošno → nikad `owned`; coins.buy / confirm / short. **Sakriven** kad nema cilja (sve besplatne sezone otključane). Kupovina: +5 ★3 tog cvijeta u stash + Album (`boosters.gd:88-109`); toast **„+5 <ime cvijeta>"** (`S_TOAST_LOOT`, `shop_screen.gd:712-715`); zvuk `coins_spend`; pop „−1000". Traka se poslije osvježi.

### 3.6 ShopSupportCard — samo s IAP-om (u v1 se ne vidi) — `game/scripts/ui/shop_support_card.gd`

(snimak, s `iap_override = 1`: [50_iap_support_skrol_01](snimci/shop/50_iap_support_skrol_01_1080x2400.png), [54_iap_support_kupljeno](snimci/shop/54_iap_support_kupljeno_1080x2400.png))

**Remove Ads:** 1032 × **168** (+10) — samo red; ime „Remove Ads" + „No ads between runs" na x **36** (`:84`); dugme po sadržaju (min 280), € „€3.99". Stanja: money.buy / busy / dim; kupljeno → kartica `#FFF6D6`, „✓ Ads off". Toast „Ads are off".

**Starter Pack:** 1032 × **416** (+10) (`:26`).
| Dio | Detalj | Linije |
|-----|--------|--------|
| Pločice 984 × 228 na (24, 24) | coin pločica 236 `#FFE8B8`; skin pločica 296 `#FFF6D6`; sjemenke ostatak (420) `#DCF5EC`; sve radius 24, rub 4 ink | `_Tiles._draw` `:152-158` |
| Coini | `icon_coin.svg` 96 + „1000" 52/900 tabularno (bez zareza — `str()`; komentar u kodu kaže „100", konstanta je **1000**) | `:159-166`; `STARTER_PACK_COINS` `monetization_config.gd:104` |
| Pip Blossom | `UiPip` three_q, kutija 164, poza `pose_blossom`; ime „Pip Blossom" 34/900; ako igrač već ima Blossom (ne iz paketa) → mala kvačica Ø 60 gore desno pločice | `_add_pip` `:129-150`, `:167-176` |
| 5 sjemenki × 10 | diskovi Ø 68 (ink prsten 3, ispuna boje rariteta) s crtežom tier 1 (48): clover, daisy, buttercup, tulip, sunflower; ispod „×10" 48/900 | `:177-190` |
| Ime + vrijeme | „Starter Pack" 52/900 + krem čip h 56 r 28 rub 3: nacrtan sat + „6d left" / „5h left" 34/900 (zadnji dan u satima) | `_draw_starter_name_with_time` `:92-107`; `starter_time_text` `ui_shop_v2.gd:242-246` |
| Dugme | € „€1.99" | — |
| Istekao veo | preko cijele kartice (−4, −4, +8): `rgba(227,217,204,0.84)` radius 36; disk Ø 128 (ink rub 4, krem) s `icon_lock.svg` 64; pilula „Expired" 44/900, krem, rub 4, radius 36, h 72; **guta tap** | `_Veil` `:194-219` |

Stanja Starter Packa (`UiShopV2.starter_state`, `ui_shop_v2.gd:234-239`): `available` → money.buy; `busy` → money.busy; `bought` → `owned` „✓ Claimed" (kartica `#FFF6D6`); `expired` (7 dana od prvog pokretanja, nije kupljen) → money.dim + veo. Toast „Pack added".

### 3.7 ShopFlowerPortrait — `game/scripts/ui/shop_flower_portrait.gd`

- Disk Ø d (148 / 172 / 204): ink krug pun, pa disk u **boji rariteta** radijusa d/2 − 4: raritet 1 `#B8D4F0`, 2 `#DCC2FB`, 3 `#FFDB80` (`UiPalette.rarity_bg_color`, `game/scripts/visual/ui_palette.gd:25-28`, `91-100`).
- Crtež cvijeta **tier 3**, 78 % prečnika (`PORTRAIT_ART`), odrezan po sadržaju (`CampPlantDraw.draw_cropped_plant`); art `res://assets/sprites/flowers/<type>_t3.svg` (rezerva: proceduralni cvijet).
- **Znak rijetkosti** (build 24 · K10): na rubu diska gore lijevo (45°), 30 px (`RARITY_MARK_SIZE`), krem obrub 3; 1 = krug, 2 = romb, 3 = šesterougao (`UiPalette.draw_rarity_mark`, `ui_palette.gd:282`); gasi se prekidačem Settings → „Rarity shapes".
- `_draw` `:33-40`. Nema dodira.

### 3.8 ItemPreview (prozor pregleda) — `game/scripts/ui/item_preview.gd`

Ista komponenta kao Ormar; u Shopu `SIZE_STAGE`, 984 × 300, okvir rub 4 radius 24 (`set_frame`), `async_atlas = true`.

| Vrsta (`slot.preview`) | Šta crta u Shopu | Linije |
|------------------------|------------------|--------|
| `companion` (Pip skin, Sir Pip) | Livada **uvijek Country Bloom**: nebo `#EEF6E6` (gornjih 32 %), tlo `#E6F2DB`, blizina `#D6E1CC` (od 68 %); dva cvijeta tier 3 iz rostera Country Bloom: **clover** lijevo (13 % širine, kutija ~123 px) i **sunflower** desno (87 %, ~111 px); Pip rig **three_q** u skinu stavke, kutija ~234 px, stopala 5 % iznad dna, u **pokaznoj pozi skina** (`pose_<skin>`) | `_draw_companion` `:295-313`, `_sync_actor` `:138-178` |
| `meadow` (Meadow tint) | Traka runa Country Bloom × tint: tlo `#2F4A33`, staza `#44663F` (iz `seasons_kit.json` run), 3 staze (25/50/75 %), širina 200/1080, kosine, šavovi, busenje i latice; Pip u **skinu koji igrač nosi**, kutija 56 % visine | `_draw_meadow` `:346-385`, `run_colors` `:390-409` |
| `album` (Album okvir) | Tamnozelena podloga `#2E4733`; stranica 560 × 252 na sredini: papir (look.paper ili `#FFF8F0`), okvir debljine 12 (10 × 1,2) u boji `frame.color`, s `edge` = tamna ivica + traka u boji; ukrasi u uglovima 36 px (`orn_petals`/`orn_stars`); naslov PNG `title_bloom_album.png` (Golden Album: modulate 0,8); 4 reda `#B8D4F0`, `#E0C4FF`, `#FFE8B8`, `#E4E4E0`. **Bez Pipa** | `_draw_album` `:435-477` |
| `swatch` | rezerva (nije u upotrebi u v1) | `:481-499` |

- Uglovi okvira: maskirani bojom kartice (bez clip/shadera) — `_draw_frame` `:507-515`.
- **Async atlas** (build 24): atlas skina se traži tek kad je kartica unutar pola ekrana od vidljivog dijela skrola (provjera svakih 8 frejmova); dok atlas nije gotov, **Pip se ne crta** (prazna livada) (`:59-68`, `_wait_for_atlas` `:218-240`, `_near_scroll_view` `:244-254`).
- Nekupljene stavke u Shopu **nemaju** veo/katanac (`veil` ostaje false; to je samo Ormar).

---

## 4. Ponašanje tapova i povratna informacija

### 4.1 Tap na pregled (Pip)
- `ItemPreview._gui_input` (`item_preview.gd:257-264`): lijevi klik / dodir **na pritisak** (ne na puštanje) → `actor.play_then_pose(signature, pose)`: Pip odigra **potpisnu animaciju skina** (`sig_<skin>`, 1,3–1,5 s), pa se vrati u pokaznu pozu (`pose_<skin>`). Radi za companion i meadow (Pip prisutan), ne za album. `mouse_filter PASS` (skrol i dalje radi).
- Potpisi i poze: `UiPip.signature_for_skin` / `pose_for_skin` (`game/scripts/visual/ui_pip.gd:219-229`), podaci `game/data/pip/skins.json` + `animations.json` (tabela u 5.2).

### 4.2 Rezultat kupovine — sažetak

| Šta | Zvuk / haptika | Vizual | Toast |
|-----|----------------|--------|-------|
| Coin kozmetika (Looks) | `coins_spend` + 25 ms (`shop_screen.gd:550-551`) | dugme buying 0,6 s (mint „✓ Yours" + prsten) → „✓ Wearing"; kartica `#FFF6D6` + EquippedBadge; Pip skok (`stage_hop` 0,28 s: 1 → 1,12 → 1, y −11 %); pop „−N" ispod coin čipa | — |
| Sir Pip za coine | `coins_spend` + 25 ms (AudioManager) | isto + toast | „Pip wears Sir Pip" |
| Sir Pip „✓ Yours" → obuci | `wear` | Pip skok, „✓ Wearing", kartica krem | „Pip wears Sir Pip" |
| Sezona za coine | `coins_spend` + 25 ms | buying 0,6 s → „▶ Play"; pop „−10000" | — |
| Merge Hint | `coins_spend` + 25 ms | buying → „✓ Yours", kartica krem; pop „−1500"; na dnu taba se može pojaviti „All set here" | — |
| Loot Burst | `coins_spend` + 25 ms | traka napretka skoči; dugme ostaje buy (potrošno); pop „−1000" | „+5 <cvijet>" |
| Pravi novac (IAP) | `purchase_ok` + 35 ms; neuspjeh `purchase_fail` | money.busy tačke → owned/play; neuspjeh → status pilula | „Ads are off" / „Pack added" / „Pip wears …" / „+5 …" / „Purchases restored" |
| coins.short | `ui_denied` | drhtaj dugmeta, puls coin čipa, oblačić | — |

Zvučni fajlovi: `res://assets/audio/sfx/<id>.wav` za `ui_tap`, `ui_tab`, `ui_denied`, `ui_play`, `coins_spend`, `purchase_ok`, `purchase_fail`, `wear` (definicije `game/data/audio/sounds.json`).

### 4.3 Oblačić „Need N more coins" — `game/scripts/ui/need_coins_bubble.gd`

- Jedan po ekranu, dijete `ShopScreen` (z 21 → iznad tende), **ne skrola** s karticom (stoji na mjestu 1,6 s).
- Tekst `"Need %s more coins"`, N = max(1, cijena − coini), format „5,800" (`UiShopV2.need_coins_text`, `ui_shop_v2.gd:220-221`).
- Pilula `#FFE8B8`, h 64, radius 32, rub 3 ink, tvrda sjena y +4 `rgba(26,26,20,0.22)`, tekst 34/900 ink tabularno, pad 26; **rep** 28 × 14 (ink s unutrašnjom ispunom) prema sredini dugmeta (`:11-26`, `_draw` `:106-128`).
- Položaj: **iznad lica dugmeta**, razmak 6, desno poravnat s dugmetom (stegnut na marginu 24 od ivica) (`show_need` `:60-87`; poziv `shop_screen.gd:588-595`).
- Ulaz: scale 0,9 → 1 za 0,15 s (back-out); živi **1,6 s**; nestaje čim kartica izađe iz coins.short ili na novi ulaz u Shop (`shop_screen.gd:599-610`).

### 4.4 Toast — `shop_screen.gd:979-1005`

- Okvir 700 × 100 na **(190, 1456) stranice** (centar x 540), z 22. Pilula sistema `PopupToast.draw_pill` (`game/scripts/ui/popup/popup_toast.gd:108-129`): ispuna ink `#2D3436`, krem rub 3 (`#FFF8F0` 90 %), h 100, radius 50; mint disk Ø 60 `#A8E6CF` s ink kvačicom; tekst 44/900 `#FFF8F0`.
- Animacija: alfa 0 → 1 (0,2 s), drži **1,6 s**, alfa → 0 (0,25 s).
- Stringovi (`ui_shop_v2.gd:120-126`): „Pip wears %s", „+5 %s", „Ads are off", „Pack added", „Purchases restored".

### 4.5 Potvrda i tajmer

- Samo **jedna** potvrda u isto vrijeme (`_confirm_id` = item id ili SKU). Prvi tap na drugoj kartici prebacuje potvrdu tamo.
- Poništava se: 3 s bez tapa, promjena taba, coins.short tap, kupovina pravim novcem (`shop_screen.gd:519-537`).

---

## 5. Spisak svih stavki

### 5.1 Sezone (tab Seasons) — `game/data/seasons/seasons.json`, `monetization_config.gd:156-191`

| id | Ime na kartici | Tip | SKU | Coini (v1) | € (IAP rezerva) | Ime ink | Roster (raritet) | Stanje danas |
|----|----------------|-----|-----|-----------|------------------|---------|------------------|--------------|
| `moonlit_warren` | Moonlit Warren | paid | `season_pack_moonlit_warren` | 10,000 | €2.99 | `#FFF8F0` | moon_moss 1, nightshade_petal 1, silver_harebell 1, lunar_orchid 2, star_jasmine 2, umbral_lily 3 | prodaje se |
| `coral_tide` | Coral Tide Garden | paid | `season_pack_coral_tide` | 10,000 | €3.49 | `#1A1A14` | sea_thrift 1, salt_daisy 1, tide_anemone 1, coral_hibiscus 2, pearl_waterlily 2, reef_crown 3 | prodaje se |
| `starfall_glade` | Starfall Glade | paid | `season_pack_starfall_glade` | 10,000 | €2.99 | `#FFF8F0` | comet_sprig 1, nebula_clover 1, meteor_daisy 1, aurora_tulip 2, galaxy_sunburst 2, nova_bloom 3 | prodaje se |
| `ember_fen` | Ember Fen | paid | `season_pack_ember_fen` | 10,000 | €3.49 | `#FFF8F0` | marsh_rush 1, peat_violet 1, cinder_buttercup 1, flame_iris 2, smoke_lotus 2, fenfire_crown 3 | prodaje se (lokot isključen, `seasons.gd:32`); s lokotom: v1 skrivena, IAP „Coming soon" |

- Sve plaćene sezone imaju istu coin cijenu `PREMIUM_SEASON_COINS = 10000` (`monetization_config.gd:115`).
- Besplatne sezone (Country Bloom, Frost Orchard 40 ★3, Lantern Meadow 45, Amber Canopy 50) **nisu u Shopu** — figuriraju samo kao cilj Loot Bursta.
- Panorame (recept `shop`) iz `seasons_kit.json`: Moonlit — noćno nebo `#141833…#262C53`, zvijezde, mjesec Ø 150, humke s jazbinama; Coral — voda `#CDEEF2`, plićak, pijesak, školjke, morska zvijezda; Starfall — nebo `#0C0A1F…#191434`, zvijezde, iskre, meteor, jele; Ember — sumrak `#160B08…#22120D`, dim, rogoz, žeravica.

### 5.2 Pip skinovi (Looks → Pip) — `game/data/cosmetics/cosmetics.json` + `game/data/pip/skins.json`

| order | id | Naslov | Coini | Izvor | NEW (paket 2) | Skin key | Pokazna poza | Potpis (tap) | Art (`res://assets/pip/…`) |
|-------|----|--------|-------|-------|---------------|----------|--------------|--------------|-----------------------------|
| — | (default) | Classic Pip | — | default, **nije u Shopu** | — | `classic` | `pose_classic` | `sig_classic` (ear-flip, 1,3 s) | `parts/*.svg`, `hud/pip_hud_classic.svg` |
| 10 | `pip_blossom` | Pip Blossom | 2,500 | shop | ne | `blossom` (recolor) | `pose_blossom` | `sig_blossom` (okret + latice, 1,4 s) | `parts/` + `overlays/ov_sprig.svg`, `ov_btail.svg`; `hud/pip_hud_blossom.svg` |
| 20 | `pip_sky` | Pip Sky | 2,000 | shop | ne | `sky` (recolor) | `pose_sky` | `sig_sky` (cloud hop, 1,5 s) | `overlays/ov_ctip_l.svg`, `ov_ctip_r.svg`, `ov_ctail.svg`; `hud/pip_hud_sky.svg` |
| 30 | `pip_knight` | **Sir Pip** („Meadow Knight · Looks only") | **3,000** (SKU `pip_knight`, €3.99 s IAP-om) | **iap** → premium kartica, oznaka Special | ne | `knight` | `pose_knight` | `sig_knight` (zastava + pozdrav, 1,5 s) | `parts_knight/k_*.svg` (15 dijelova), `hud/pip_hud_knight.svg` |
| 40 | `pip_frost` | Frost Pip | 2,500 | shop | **da** | `frost` | `pose_frost` | `sig_frost` (drhti, mrazni dah) | `overlays/ov_scarf*.svg`, `ov_snowtail.svg`; `hud/pip_hud_frost.svg` |
| 50 | `pip_lantern` | Lantern Pip | 2,500 | shop | **da** | `lantern` | `pose_lantern` | `sig_lantern` (krijesnica oko glave) | `overlays/ov_firefly.svg`, `ov_lantern_tail.svg`; `hud/pip_hud_lantern.svg` |
| 60 | `pip_acorn` | Acorn Pip | 2,500 | shop | **da** | `acorn` | `pose_acorn` | `sig_acorn` (hvata list) | `overlays/ov_maple.svg`, `ov_acorn_tail.svg`; `hud/pip_hud_acorn.svg` |
| 70 | `pip_honey` | Honey Pip | 3,000 | shop | **da** | `honey` | `pose_honey` | `sig_honey` (pčela kruži) | `overlays/ov_bee.svg`, `ov_stripe_tail.svg`; `hud/pip_hud_honey.svg` |
| 80 | `pip_gardener` | Gardener Pip | 6,000 | shop | **da** | `gardener` | `pose_gardener` | `sig_gardener` (zalije, nikne cvijet) | `parts_gardener/g_*.svg` (šešir, kecelja, kanta), `hud/pip_hud_gardener.svg` |

- Pip u Shopu je **rig** (`UiPip`), atlas se rasterizuje u runtimeu iz SVG dijelova (`res://assets/pip/parts/`, `overlays/`, `parts_knight/`, `parts_gardener/`, `fx/`) prema `game/data/pip/rig.json` + `skins.json` (boje skina = `recolor` mapa u `skins.json`). HUD glave (`assets/pip/hud/`) se u Shopu ne crtaju.
- Prema CLAUDE.md: SVG tekst ide kroz `SvgSource.read()`; poslije izmjene SVG-ova u `assets/pip` pokrenuti `scripts/sync-svg-src.ps1`.

### 5.3 Meadow tint (Looks → Meadow)

| order | id | Naslov | Coini | NEW | `look.tint` (RGB množilac) |
|-------|----|--------|-------|-----|----------------------------|
| 10 | `meadow_sunset` | Sunset Meadow | 1,000 | ne | [1.08, 0.94, 0.86] |
| 20 | `meadow_lavender` | Lavender Meadow | 1,200 | ne | [0.94, 0.92, 1.06] |
| 30 | `meadow_moon` | Moonbeam Meadow | 1,500 | **da** | [0.86, 0.93, 1.08] |
| 40 | `meadow_peach` | Peach Haze | 1,200 | **da** | [1.07, 0.95, 0.93] |
| 50 | `meadow_mint` | Mint Morning | 1,200 | **da** | [0.92, 1.06, 0.98] |

Pregled: traka runa Country Bloom (tlo `#2F4A33`, staza `#44663F`) pomnožena tintom + Pip u nošenom skinu. Nema fajl-arta.

### 5.4 Album okviri (Looks → Album)

| order | id | Naslov | Coini | NEW | Okvir (`look.frame`) | Papir | Ukras / naslov |
|-------|----|--------|-------|-----|----------------------|-------|----------------|
| 10 | `journal_gold` | Golden Album | 800 | ne | color `#E8C44A`, width 10, radius 14 | (default `#FFF8F0`) | naslov modulate [0.8, 0.8, 0.8] |
| 20 | `journal_pressed` | Pressed Petals | 1,200 | **da** | color `#F2B8C6`, edge `#B8607A`, plaque `#F7C9D4`, width 10, r 14 | `#FFF7EE` | `ornament: petals` → `res://assets/ui/album/orn_petals.svg` |
| 30 | `journal_night` | Night Sky | 1,500 | **da** | color `#3B5292`, edge `#1B2650`, plaque `#2F4277`, plaque_ink `#FFF3C4`, width 10, r 14 | `#F7F4FF` | `ornament: stars` → `res://assets/ui/album/orn_stars.svg` |

Naslov u pregledu: `res://assets/ui/title_bloom_album.png` (`ItemPreview.TITLE_PATH`). Default „Plain Album" nije u Shopu.

### 5.5 Boosteri (tab Boosters) — `monetization_config.gd:137-155`

| booster_id | SKU | Naslov / podnaslov | Coini | € (IAP) | Potrošno | Šta radi | Art u kartici |
|------------|-----|--------------------|-------|---------|----------|----------|----------------|
| `merge_hint` | `booster_merge_hint` | Merge Hint / „Marks the closest match" | 1,500 | €0.99 | ne | U Areni, dok držiš sjemenku, kutne zagrade označe najbližu istu (tip + tier), histereza 24 px. Trajno. | proceduralna vinjeta Arene (`ArenaMeadowBg`, `ArenaChipDraw`), cvijeće `res://assets/sprites/flowers/{daisy,clover,tulip}_t1.svg` |
| `loot_burst` | `booster_loot_burst` | Loot Burst / (bez) | 1,000 | €0.99 | **da** | +5 ★3 cvijeta sezone koja otključava sljedeću besplatnu (`LOOT_BURST_STAR3 = 5`); upiše i u Album. Nestaje kad su sve besplatne otključane | portret `res://assets/sprites/flowers/<flower>_t3.svg`, `res://assets/ui/chrome/icon_lock.svg` |

### 5.6 Support (samo IAP) — `monetization_config.gd:121-136`, `101-108`

| SKU | Naslov | € | Coini | Sadržaj / pravilo |
|-----|--------|---|-------|-------------------|
| `remove_ads` | Remove Ads | €3.99 | 0 (ne nudi se) | gasi interstitial reklame između runova; rewarded ostaje |
| `starter_pack` | Starter Pack | €1.99 | 0 (ne nudi se) | **1000 coina** + **Pip Blossom** (ako nije tvoj, obuče se kad je slot prazan) + po **10** sjemenki: clover, daisy, buttercup, tulip, sunflower; nudi se **7 dana** od prvog pokretanja (`STARTER_PACK_DAYS`), pa „Expired" |
| — | Restore purchases | — | — | link, samo kad billing nije stub |

---

## 6. Art — sve putanje koje Shop koristi (provjereno da postoje u `game/assets/`)

**Chrome ikone (`res://assets/ui/chrome/`)**
- `icon_coin.svg` — dugmad (buy/short), pop „−N", Starter coin pločica, header čip
- `check_confirm.svg` — lice coins.confirm
- `check_ink.svg` — lica buying / owned
- `icon_special.svg` — oznaka Special (Sir Pip)
- `icon_lock.svg` — Loot Burst (sljedeća sezona), veo „Expired"
- (`icon_lock_ink.svg` — katanac ItemPreviewa; u Shopu se ne pokazuje jer nema vela)
- `icon_wardrobe.svg` **ne postoji** u chrome → rezerva `res://assets/ui/wardrobe/icon_wardrobe.svg`
- Hub: `icon_seed.svg`, `icon_flower.svg`, `icon_settings_light.svg`, `tab_shop.svg` / `tab_shop_light.svg` (+ ostali `tab_*`)

**Ormar / slotovi (`res://assets/ui/wardrobe/`)**
- `slot_pip.svg`, `slot_meadow.svg`, `slot_album.svg` (zaglavlja slotova), `slot_generic.svg` (rezerva), `icon_wardrobe.svg` (link Wardrobe)

**Album pregled**
- `res://assets/ui/title_bloom_album.png`, `res://assets/ui/album/orn_petals.svg`, `res://assets/ui/album/orn_stars.svg`

**Cvijeće (`res://assets/sprites/flowers/`)**
- Portreti sezona (tier 3): `<roster>_t3.svg` za svih 24 cvijeta iz 5.1 (svi postoje)
- Companion pregled: `clover_t3.svg`, `sunflower_t3.svg`
- Merge Hint vinjeta (tier 1): `daisy_t1.svg`, `clover_t1.svg`, `tulip_t1.svg`
- Loot Burst: ★3 cvijet prethodne besplatne sezone (npr. `pumpkin_t3.svg`, `crystal_peony_t3.svg`, `midnight_lotus_t3.svg`)
- Starter Pack (IAP): `clover_t1`, `daisy_t1`, `buttercup_t1`, `tulip_t1`, `sunflower_t1`

**Pip rig (`res://assets/pip/`)** — `parts/` (osnovni dijelovi, oči/usta/obrve), `overlays/` (dodaci skinova), `parts_knight/` (Sir Pip), `parts_gardener/` (Gardener), `fx/` (efekti potpisa: petal, snowflake, firefly, leaf, bee…); podaci `game/data/pip/rig.json`, `skins.json`, `animations.json`.

**Proceduralno (bez fajla):** tenda, kartice, dugmad, panorame sezona (`seasons_kit.json` recepti), livade pregleda, vinjeta Arene, trake Loot Bursta, bedževi, oblačić, toast, tačka (shader).

**Font:** `res://assets/fonts/nunito/Nunito-Variable.ttf`.

**Zvuk:** `res://assets/audio/sfx/{ui_tap,ui_tab,ui_denied,ui_play,coins_spend,purchase_ok,purchase_fail,wear}.wav`.

---

## 7. Poznate posebnosti / ograničenja

1. **GL Compatibility ne reže** (`clip_contents` ne radi na laptopu, `greske-katalog.md` #24): okviri pregleda, vinjete i panorame imaju **maske uglova** obojene bojom roditelja (`ShopCard.draw_frame_masked` `shop_card.gd:147-163`, `ItemPreview._draw_frame` `item_preview.gd:507-538`, `SeasonBackdrop.draw_corner_masks`). Redizajn koji traži prozirne/zaobljene klipove mora računati na isto (ili na shader).
2. **z-redoslijed:** Pip rig u pregledu z 4 (`HOST_LIFT`) + dijelovi do 11 → 15; Special / EquippedBadge / NEW z 16; **tenda z 20** (iznad svega na listi — inače su skinovi pri skrolu izlazili preko tende, `shop_screen.gd:101-104`); oblačić z 21; toast z 22.
3. **Gradnja u koracima:** hub gradi Shop dok je igrač na Homeu, **jedna kartica po frejmu** (`_build_next_step`, `shop_screen.gd:132-141`), preskače frejm dok traje skrol/povlačenje (`UiActivity.busy()`); ulaz u Shop ili bilo koji getter dovrši gradnju odmah (`_finish_build`). Razlog: sve odjednom je bio jedan frejm od ~140 ms.
4. **Async atlas Pipa** — Pip u pregledu se pojavi tek kad atlas skina bude gotov (traži se samo za kartice blizu vidljivog dijela) → pri brzom skrolu kroz Looks livade su kratko prazne.
5. **Companion pregledi uvijek u Country Bloom bojama** (ne prate aktivnu sezonu); Meadow pregledi uvijek na traci Country Bloom runa; Meadow i Album pregledi ne pokazuju skin stavke nego Pip u **nošenom** skinu (meadow) ili bez Pipa (album).
6. **Toast je na fiksnom y 1456 stranice** (`TOAST_RECT`, `shop_screen.gd:16`) — na visokim telefonima nije pri dnu (CLAUDE.md: nikad konstanta za „pri dnu").
7. **Oblačić ne prati skrol** — dijete je ekrana, ne kartice.
8. **NEW pravilo:** snimak na ulazu; tačka na tabu Looks i oznake traju cijelu posjetu; tačka u footeru nestaje odmah (ulaz otvara Looks → `mark_looks_seen`). Sir Pip (iap) nikad NEW.
9. **Cosmetic vs Premium „tvoje":** obična kozmetika postaje krem `#FFF6D6` čim je kupljena; Sir Pip samo dok je **nošen**. Obična kozmetika se **ne može obući iz Shopa** (dugme nedodirljivo; oblačenje je u Ormaru); Sir Pip može („✓ Yours" tap).
10. **Kupovina kozmetike je obuče odmah** (`cosmetics.gd:70-71`), pa dugme poslije kupovine kaže „Wearing".
11. **Ember / „Coming soon":** lokot isključen od builda 23 (`seasons.gd:32`); stanje `soon` u v1 nedostižno (vidi 3.1).
12. **Support tab, Restore, € cijene, money.* stanja, Starter Pack, Remove Ads** postoje u kodu, ali su u v1 nevidljivi (`IAP_ENABLED = false`). Tenda tada ima 3 taba po 336 px; s IAP-om 4 po 249 px.
13. **Zastarjeli komentari** (ne odgovaraju kodu): `shop_screen.gd:6` („Seasons od vrha" — sada Looks), `shop_cosmetic_card.gd:4-8` („Owned", „bez rečenice"), `shop_support_card.gd:6` i `:159` („100 coina" — konstanta 1000), `ShopTabBar.active = "seasons"` default (Shop ga odmah postavi). `UiShopV2.S_OWNED`, `S_COMING_SOON` u v1 se ne prikazuju.
14. **Reduce motion** (Settings, kod vlasnika uključen): bez drhtaja dugmeta, bez vrha popa (scale ostaje 1), back-out → cubic, tačka miruje bez pojasa, oblačić bez skale.
15. **Dodir:** dugmad u skrolu okidaju na puštanje (≤ 12 px pomaka); tap na pregled okida na pritisak; tabovi na dodir. Ponašanje prstom testirati pravim `InputEventScreenTouch` (`touch_scroll_smoke`).
16. **Jedini loop** u Shopu je `money.busy` (tri tačke, samo IAP); u v1 nema stalnih animacija osim tačke (shader) i potpisa Pipa na tap.


# Inventar ekrana: Journal / Bloom Album (stanje build 24, worktree `ui-capture-b98683`)

> Svrha: precizan popis svega što Journal danas crta i radi, za potpuni vizuelni redizajn (dizajner + druga AI sesija).
> Sve mjere su u logičkim px baze **1080 × 1920**; stranica huba je **1080 × 1633** (1920 − header 143 − footer 144). Na višim telefonima stranica je viša, a prozor liste se produži za razliku (vidi § 1.3).
> Kod: `game/`. Putanje u tekstu su od korijena repoa. Linije su provjerene čitanjem fajlova (stanje commita `a483b75` + necommitovan `.import` šum).
> Font svuda: **Nunito Variable** (`res://assets/fonts/nunito/Nunito-Variable.ttf`, preko `UiStage.font(weight, px)`, `game/scripts/visual/ui_stage.gd:8`). Težina se piše kao broj (700/800/900).

---

## 0. Imena — da li su „Journal", „Bloom Album" i „Album" isto?

**Da, to je jedna te ista stranica.**

| Gdje | Tekst |
|---|---|
| Tab u donjem meniju | `Journal` (`game/scripts/meta/meta_hub_pages.gd:16`) |
| Naslov na samoj stranici | `Bloom Album` (`game/scenes/ui/collection_journal.tscn:79`, i na zlatnoj pločici `:93`) |
| Opisi u redovima | „…then Keep in **Album**", „In your **Album**…" (`game/scripts/visual/ui_journal.gd:158-170`) |
| Kozmetički slot (Ormar/Shop) | slot `journal_frame`, naslov `Album`, default `Plain Album`, toast `Your Album wears {title}` (`game/data/cosmetics/cosmetics.json:47-59`) |
| Vodič (lekcija) | naslov `Journal`, tekst `Every flower you find is saved here. New ones get a NEW tag.` (`game/scripts/ui/guide/guide_hub.gd:59`) |
| Kod | scena `res://scenes/ui/collection_journal.tscn`, skripta `collection_journal.gd`, stranica huba `MetaHubPages.COLLECTION` = 1 |

„Golden Album", „Pressed Petals", „Night Sky" nisu posebne stranice nego **okviri** (kozmetika) iste stranice (§ 5).

---

## 1. Pregled ekrana

### 1.1 Raspored odozgo nadolje (hub, 16:9 = 1080 × 1920)

| y na ekranu | Element | Ko crta |
|---|---|---|
| 0–143 | **Hub header** (nije dio Journala): tamna „dusk plum" traka `#2A2233`, donji rub 3 px `#FFF8F0` @55 %, sjena; tri čipa (coin / seed / flower, well `#1F1926`, h 100, ikona 64, broj 48 px `#FFF8F0`) + zupčanik Settings (ikona `icon_settings_light.svg`). | `game/scripts/meta/meta_hub_controller.gd:174-200`, `game/scripts/visual/ui_chrome.gd:86-114` |
| 143–1776 | **Stranica Journala** 1080 × 1633 (detaljno ispod) | `game/scripts/ui/collection_journal.gd` |
| 1776–1920 | **Hub footer** (nije dio Journala): 5 tabova `Shop · Journal · Home · Camp · Arena`; Journal je drugi slijeva (indeks 1). Gornji rub 3 px. | `game/scripts/meta/meta_hub_controller.gd:522-540`, `game/scripts/meta/meta_hub_pages.gd:6-37` |

Unutar stranice (koordinate stranice, 0 = ispod headera), **default okvir (Plain Album)**:

| y (stranica) | Element |
|---|---|
| 0–30 | TopPad (prazno) |
| 30–94 | **TitleRow**: žuta crtica (TitleAccent) + naslov `Bloom Album` |
| 94–118 | DividerGap 24 |
| 121–1609 | **Prozor liste** (WindowRim, obrub 3 px) — unutra „rupa" `ListScroll` 27,124 → 1053,1606 |
| 124–1606 | Lista: 16 px razmak, pa sezona po sezona (zaglavlje sezone + 6 redova cvijeća), 24 px na dnu |
| 1606–1633 | donji poklopac (boja papira) |

Sa bilo kojim kupljenim okvirom (Golden / Pressed / Night) raspored je drugačiji (§ 5.2).

(snimak: [01_vrh_probni_save](snimci/journal/01_vrh_probni_save_1080x2400.png))

### 1.2 Hub oko Journala

- **Tab**: `HubTab` s labelom `Journal`, ikona `res://assets/ui/chrome/tab_journal.svg` (aktivan, u boji, 72 px) / `tab_journal_light.svg` (neaktivan, krem linijski, 64 px) (`game/scripts/meta/meta_hub_controller.gd:528-540`, `game/scripts/visual/ui_chrome.gd:43-44`).
- **Brojač na tabu (badge)**: broj = `GameState.count_collection_journal_news()` = broj vrsta s NEW (`collection_journal_pending`) + broj ★3 nagrada spremnih za tap koje nisu već u NEW (vrsta se broji jednom) (`game/scripts/autoload/game_state.gd:1982-1987`; poziv `game/scripts/meta/meta_hub_controller.gd:845-850`).
  - Izgled: krug Ø 44 crven `#E8504A`, rub 4 px `#2D3436`, broj 26 px težina 800 `#FFF8F0`; > 9 piše `9+`; sjedi na gornjem desnom uglu pločice taba, pomak (+10, −14) (`game/scripts/ui/hub_tab.gd:10,63-65,182-191`, `game/scripts/visual/ui_chrome.gd:49-53,155-165`).
  - Uz brojač ide i breskvasti „pojas" (shimmer `#FFB88C` @55 %, prelazi tab za 0,6 s svake 3 s) iz `NotifyDot`, ali bez same tačke (`set_band_only`) (`game/scripts/ui/notify_dot.gd:26-31,181-185`). Reduce motion: pojasa nema.
  - Osvježava se pri svakoj promjeni stranice i jednom u sekundi (`game/scripts/meta/meta_hub_controller.gd:119-122,344`).
- **Ulazak na stranicu** briše NEW iz savea (`mark_collection_journal_viewed`) **prije** nego se badge osvježi, pa poslije ulaska badge pokazuje samo još nepokupljene ★3 nagrade (`game/scripts/meta/meta_hub_controller.gd:342-344`).
- **Back dugme stranice** (`‹ Back`, 120 × 64, varijanta `subtle`, 32 px) postoji samo kad se scena otvori samostalno; u hubu je sakriveno (`game/scripts/meta/meta_hub_controller.gd:471-472`, `game/scripts/ui/collection_journal.gd:638-640`). Tap: u hubu → stranica Camp; samostalno → scena Camp (`game/scripts/ui/collection_journal.gd:631-635`).
- Dok je stranica van ekrana, njen `process_mode` je DISABLED (`game/scripts/meta/meta_hub_controller.gd:405-414`).
- Vodič: prva posjeta poslije tutorijala pokaže karticu `Journal` / `Every flower you find is saved here. New ones get a NEW tag.` (`game/scripts/ui/guide/guide_hub.gd:58-59`).

### 1.3 Visina stranice / visoki telefoni

- `_layout_window()` uzima stvarnu visinu stranice (`size.y`, ako je ≥ 600), inače 1633 (`game/scripts/ui/collection_journal.gd:576-578`).
- `UiJournal.list_window(golden, page_h)`: obrub prozora se produži za `page_h − 1633`, donji poklopac ostaje iste visine (`game/scripts/visual/ui_journal.gd:108-125`). Npr. na 1080 × 2400 stranica je viša za ~480 px (minus safe area), pa i lista.

### 1.4 Ponašanje pri ulasku (`_begin_visit`, `game/scripts/ui/collection_journal.gd:246-271`)

1. Pročita sve unose (`GameState.get_collection_journal_entries()`) — **sa** zastavicom `is_new` — pa tek onda obriše NEW u saveu (`mark_collection_journal_viewed`). Zato NEW oznake ostaju vidljive **cijelu posjetu** (`:248-249`).
2. Složi sezone (`UiJournal.order_seasons`, § 7.1) (`:250`).
3. Primijeni okvir (`_apply_frame`) (`:261`).
4. Osigura prve 3 sezone (već izgrađene ostaju) (`:263-265`).
5. Ako postoji ijedan NEW → zvuk `discover` (`res://assets/audio/sfx/discover.wav`), jednom po posjeti (`:266-268`).
6. **Lista uvijek kreće od vrha** (`scroll_vertical = 0`) — od builda 22 (izmjena 8) nema auto-skrola do prvog NEW (`:77-78,269`). (Komentar na vrhu fajla `:5` još pominje auto-skrol — zastario.)
7. Osvježi header huba (`refresh_top_bar`) (`:270-271`).

**Izlazak** (`on_meta_page_left`, `:280-294`): zatvori detalj cvijeta bez animacije, ugasi NEW na svim unosima i ponovo primijeni redove (NEW nestane). Lista se **ne skraćuje** (FIX-TEL 2026-11).

### 1.5 Učitavanje po 3 sezone + „Loading…" kostur

- `SEASONS_PER_CHUNK = 3` (`game/scripts/ui/collection_journal.gd:19`). Ukupno 8 sezona → komadi 3 + 3 + 2.
- **Prewarm**: hub 0,9 s poslije svake promjene stranice (ako igrač nije na Journalu, pager miruje i nema dodira) pozove `prewarm()` — lista se gradi u pozadini, bez „viđeno", zvuka i skrola; usput se pripremi bazen novčića za ★3 claim (`game/scripts/meta/meta_hub_controller.gd:18,369-384`, `game/scripts/ui/collection_journal.gd:229-235`).
- **Gradnja reda**: na `SceneTree.process_frame` (radi i kad je stranica DISABLED). Jedan red svaki 2. frejm dok igrač gleda Journal, svaki 3. frejm u pozadini (i ne dok traje dodir/skrol druge stranice) (`:26-30,174-224`). Tekstura cvijeta se učita prije reda (`:196-198`). Novi red se na ekranu pojavi fade-inom 0,16 s (ne s Reduce motion) (`:31,217-219`). `FRAME_BUDGET_USEC = 3000` (`:23`) je ostao definisan ali se više ne koristi.
- **Sljedeće 3 sezone** se dodaju kad je donja ivica vidljivog dijela < 400 px od kraja učitanog sadržaja (`LOAD_AHEAD_PX`, `:33,437-449`), samo dok je igrač na stranici i ništa se ne gradi.
- **Kostur** (`JournalSkeleton`, `:770-810`): čim se sezona doda, njeno zaglavlje je odmah tu, a ispod stoji kostur pune visine svih redova koji fale (pa se lista ne pomjera). Svaki red kostura: zaobljen pravougaonik 200 px visok, radius 26, ispuna `#2D3436` @4 %, rub 3 px `#2D3436` @10 %; desno tri prstena Ø 120 (ispuna @3 %, rub 3 @8 %), razmak 12, 27 px od desne ivice. U **prvom** redu kostura tekst `Loading` + 0–3 tačke (mijenja se svakih 0,3 s), 40 px težina 800, `#2D3436` @55 %, x = 31. Reduce motion: stoji `Loading...`. Kako se redovi grade, kostur se skraćuje za jedan red.

(snimak: nema — kostur „Loading…" traje djelić sekunde dok se sezona gradi)

### 1.6 Zalijepljeno zaglavlje sezone (sticky, build 24 H7)

- Kad zaglavlje sezone ode iznad vrha prozora, njegova **kopija** (ime, katanac, brojač, tagline) stoji na vrhu prozora dok se skrola kroz tu sezonu; zaglavlje sljedeće sezone je gura gore i preuzima mjesto (`game/scripts/ui/collection_journal.gd:676-764`).
- Traka: širina prozora, visina = 12 + visina zaglavlja + 14 (`STICKY_PAD_TOP/BOTTOM`, `:39-40`), pozadina puna boja `#FFF8F0` (`UiJournal.PAGE_BG`, `:690`), bez sjene i bez crte; sadržaj uvučen 12 px kao lista (`:761-763`).
- z 2: iznad liste, ispod poklopaca, pa dio koji „gurnut" izađe iznad prozora nestane ispod gornjeg poklopca (`:678-687`).
- Nije vidljiva na samom vrhu liste (prva sezona još nije otišla gore).

(snimak: [10_zalijepljeno_zaglavlje](snimci/journal/10_zalijepljeno_zaglavlje_1080x2400.png))

### 1.7 Z-redoslijed slojeva stranice

`Bg` (z 0) → `ListScroll` (z 1) → `Grabber` i sticky (z 2) → četiri poklopca `CapTop/Bottom/Left/Right` (z 3) → `WindowRim` (z 4) → `RootVBox` (zaglavlje stranice) i dva panela okvira (z 5) → `AlbumOrnaments` (z 6) → detalj cvijeta `FlowerDetailOverlay` (z 20) (`game/scenes/ui/collection_journal.tscn:15-199`, `game/scripts/ui/collection_journal.gd:111-114,684`, `game/scripts/ui/flower_detail_sheet.gd:70`).

---

## 2. Zaglavlje stranice i zaglavlje sezone

### 2.1 PageHead — Plain Album (bez okvira)

Scena: `game/scenes/ui/collection_journal.tscn:25-101`; stil: `game/scripts/ui/collection_journal.gd:238-243`; mjere po okviru: `:556-566`.

| Element | Izgled | Napomena |
|---|---|---|
| `RootVBox` | x 24 … 1056 (`PAD_X` 24) | `game/scripts/visual/ui_journal.gd:27` |
| `TopPad` | 30 px | `collection_journal.gd:562` |
| `TitleRow` | HBox, visina 64, razmak 18 | `.tscn:51-57` |
| `TitleAccent` | Panel 10 × 56, puna boja `#FFD56B` (`COIN_GOLD`), radius 5, vertikalno centriran | `collection_journal.gd:239` |
| `BloomAlbumTitle` | tekst **`Bloom Album`**, 60 px, težina 900, `#2D3436`, poravnat lijevo (počinje na x ≈ 52), širi se do kraja reda | `collection_journal.gd:240`, `.tscn:75-80` |
| `DividerGap` | 24 px | `collection_journal.gd:563` |
| Ukupna visina | `HEAD_H` 121 | `ui_journal.gd:30` |

Nema brojača na vrhu stranice (red „Album: N blooms kept · M spotted" izbačen 2026-10-12, `game/scripts/visual/ui_journal.gd:28-29`). Naslov nije dugme — tap ne radi ništa.

### 2.2 PageHead — s okvirom (Golden / Pressed / Night)

| Element | Izgled |
|---|---|
| `RootVBox` | x 44 … 1036 |
| `TopPad` | 40 px |
| `TitleAccent`, `BloomAlbumTitle` | sakriveni |
| `GoldenPlaque` | pločica preko cijele širine (992), visina 92; boja `plaque`, rub 3 px boje `edge`, radius 22, unutrašnji razmak L/D 47, „tvrda" sjena boje `edge`, 1 px, pomak (0, 5) — izgleda kao ispupčena pločica (`game/scripts/visual/ui_journal.gd:346-354,366-377`) |
| `PlaqueLabel` | **`Bloom Album`**, 56 px, težina 900, centriran, boja `ink` okvira (`collection_journal.gd:241,549`) |
| `DividerGap` | 14 px |
| Ukupna visina | `HEAD_H_GOLD` 165 |

Boje po okviru: § 5.3.

### 2.3 Zaglavlje sezone (u listi)

`_season_head()` / `_season_header()` — `game/scripts/ui/collection_journal.gd:454-506`.

```
SeasonHead (VBox, razmak 4)
├─ SeasonHeader (HBox, min. visina 60, razmak 18, centrirano)
│   ├─ ime sezone            40 px, 900, #2D3436                         (:480-483)
│   ├─ crta                  3 px visoka, širi se, #2D3436 @14 %         (:484-490)
│   ├─ [katanac]             34 × 34, samo ako sezona nije igriva        (:491-498)
│   └─ Count „%d / %d kept"  36 px, 800, #555C5E                         (:501-505)
└─ SeasonTagline             34 px, 700, #555C5E, skraćuje se s „…"      (:460-468)
```

- **Ime**: `display_name` iz `game/data/seasons/seasons.json` (npr. `Country Bloom`, `Coral Tide Garden`).
- **Brojač** `x / y kept`: x = broj cvjetova sezone u stanju `album_t2` ili `album_t3` (dakle T2 ili T3 „kept" u Albumu), y = ukupno cvjetova sezone (6) (`game/scripts/visual/ui_journal.gd:404-409`, tekst `collection_journal.gd:307-308`). Brojač se prepisuje na mjestu kad se promijeni, sezona se ne ruši (`:329-332`).
- **Katanac**: `res://assets/ui/chrome/icon_lock_ink.svg` (34 px), kad `GameState.is_season_playable(sid)` = false: besplatna sezona koja nije otključana ili plaćena sezona koja nije kupljena (`game/scripts/economy/seasons.gd:151-159`). Katanac **ne** znači da su cvjetovi zaključani — to su odvojene stvari.
- **Tagline** (build 24, H7): `tagline` iz `seasons.json`, uvijek ispod imena; ako ga nema, red se ne crta.
- Između zaglavlja i prvog reda 20 px (`SEASON_HEADER_GAP`), između sezona 36 px (`SEASON_GAP`), ispred prve sezone 16 px (`LIST_TOP`), na dnu 24 px (`LIST_BOTTOM`) (`game/scripts/visual/ui_journal.gd:38-44`, `collection_journal.gd:350-358,393-413`).
- Zaglavlje nije interaktivno (sve `MOUSE_FILTER_IGNORE`), nema sklapanja sezona.

### 2.4 Zalijepljena kopija

Ista funkcija `_season_head()` pravi kopiju (`collection_journal.gd:746`), pa izgleda identično; ponovo se gradi samo kad se promijeni ključ `sid|brojač|igriva|okvir` (`:736-747`). Detalji pozicije: § 1.6.

---

## 3. Red cvijeta (`CollectionJournalRow`)

Fajl: `game/scripts/ui/collection_journal_row.gd`. Gradnja `_ensure_built` `:126-260`, osvježavanje `_refresh` `:263-317`.

### 3.1 Struktura i mjere

Visina reda 200 (`ROW_H`). Širina = širina prozora − 2 × 12: **1002 px** (plain) ili **952 px** (okvir) (`game/scripts/ui/collection_journal.gd:599-604`, `game/scripts/visual/ui_journal.gd:99`). Razmak između redova 20.

```
Row (Control 200 visok)
├─ DetailZone   HubPressable preko cijelog reda (PRVO dijete) — tap = detalj       (:135-141)
├─ Panel        PanelContainer, row_style(rarity, locked)                          (:143-147)
│   └─ RowHBox (razmak 24)
│       ├─ InfoColumn (VBox, razmak 12, širi se, vertikalno centrirano)
│       │   ├─ name_line: [RarityMark 30] [BloomName] [12 + „This week"] [ostatak]  (:164-194)
│       │   └─ RowCaption (2 reda)                                                   (:196-201)
│       └─ TierStrip (HBox): 3 × SlotBox                                             (:203-233)
│           └─ svaki SlotBox: NewHalo · Frame · TierIcon  (+ na 3.: T3ClaimFx, T3ClaimZone)
└─ NewBadge     PanelContainer „NEW", viri iznad reda                                (:249-260)
```

| Dio | Vrijednosti |
|---|---|
| Podloga reda (`row_style`, `ui_journal.gd:206-223`) | ispuna = boja rijetkosti, rub 3 px boje rijetkosti, radius 26, unutrašnji razmak L 31 / D 27 / G 23 / D 23, sjena `#2D3436` @12 %, 4 px, pomak (0, 4) |
| Boje rijetkosti (`game/scripts/visual/ui_palette.gd:25-42`) | ★1 Common ispuna `#B8D4F0` rub `#7FA8D4` · ★2 Rare `#DCC2FB` / `#A983D8` · ★3 Epic `#FFDB80` / `#D9A73A` · zaključan `#E4E4E0` / `#B6B6B2` |
| `RarityMark` (build 24 K10, `game/scripts/ui/rarity_mark.gd:43-52,70-78`) | znak 30 px ispred imena + 12 px razmak: ★1 krug, ★2 romb, ★3 šesterougao „kristal" sa svjetlijom fasetom; ispuna DEEP boja (`#3F86D1` / `#8A56D6` / `#E0A21C`), krem obrub 3 px `#FFF8F0` (`ui_palette.gd:39-41,191-219`). Skriven na zaključanom redu. Settings → Gameplay „Rarity shapes" ga gasi (i ne zauzima mjesto). |
| `BloomName` | 44 px, 900, `#2D3436` (zaključan: `#5C5C58`), jedan red, skraćuje se `…`; širina se računa iz širine reda (`_fit_name`, `:405-422`) |
| „This week" (`WeekBadge`, `game/scripts/ui/week_badge.gd`) | pilula `#FFE8B8`, rub 3 px `#1a1a14`, tekst `This week` 26 px 900, visina 42, razmak L/D 14; samo za sjemenku sedmice i nezaključan red (`collection_journal_row.gd:308-310`) |
| `RowCaption` | 38 px, visina linije 45, max 2 reda, min. visina 90, prelama riječi; boja/težina po stanju (§ 3.2) |
| Krug tiera (`SlotBox`) | **136 px**, razmak 14, crtež 110 (plain) · **120 px**, razmak 10, crtež 96 (okvir) (`ui_journal.gd:60-68`, `collection_journal_row.gd:328-352`) |
| Okvir kruga (`tier_frame_style`, `ui_journal.gd:228-250`) | **prazan**: ispuna `#2D3436` @5 %, rub 4 px @32 %, krug · **pun (T1/T2)**: ispuna `#FFF8F0`, rub 3 px `#CBC2B6`, krug · **kristal (T3)**: iste boje, ali **zaobljen kvadrat** radius 36. Tier se nikad ne boji (FIX-TEL-8d); natpis „T3" izbačen (FIX-TEL-9f). |
| `TierIcon` (`game/scripts/ui/collection_bloom_icon.gd:24-40`) | crtež `res://assets/sprites/flowers/<type_id>_t<tier>.svg`, odrezan na sadržaj i uklopljen u kvadrat (`CampPlantDraw.draw_cropped_plant`, `game/scripts/visual/camp_plant_draw.gd:55-64`); prazan slot: ikona sakrivena, vidi se samo prsten |
| `NewHalo` | ružičasti „oreol" iza kruga novog tiera: ispuna `#FFCCD5`, rub 3 px `#2D3436`, 9 px veći sa svake strane; krug ili (za T3) zaobljen kvadrat radius 45 (`ui_journal.gd:253-263`) |
| `NewBadge` | pilula `NEW`: ispuna `#FFCCD5`, rub 3 px `#2D3436`, radius 23, razmak L/D 21, sjena `#2D3436` @22 % 1 px pomak (0, 3); tekst `NEW` 30 px 900 `#2D3436`, razmak slova 0,06 em; pozicija (28, −18) od gornjeg lijevog ugla reda — viri 18 px iznad reda (`ui_journal.gd:75-78,266-281`, `collection_journal_row.gd:249-260,312-316`) |

Na plain redu (1002) za ime + opis ostaje ~484 px; na redu s okvirom (952) ~490 px (zato manji krugovi, komentar `ui_journal.gd:63-65`).

### 3.2 Stanja reda

Stanje dolazi iz `GameState.get_collection_journal_entries()` (`game/scripts/autoload/game_state.gd:2022-2060`), polje `state`; broj punih krugova = `UiJournal.filled_tiers(state)` (`ui_journal.gd:184-192`). Opisi: `ui_journal.gd:158-180`.

| Stanje | Kad | Ime | Opis (caption) | Krugovi | Podloga | Tap |
|---|---|---|---|---|---|---|
| **locked** („???") | vrsta nije viđena (nije pokupljena u runu, nije spojena; za Country Bloom i nije otključana u lancu sjemena) | `???` u `#5C5C58` | `Keep playing to discover this bloom.` (700, `#5C5C58`) | 3 prazna prstena | siva `#E4E4E0` / `#B6B6B2`, bez znaka rijetkosti | **ništa** (detail zona ugašena, `:306`) |
| **seen** (otkriven, T1) | sjeme pokupljeno u runu (`discovered_blooms`) ili (samo Country Bloom) vrsta otključana u lancu | pravo ime | `Spotted in runs — merge to T2, then Keep in Album.` (700, `#3F4547`) | T1 pun (krug + crtež T1), T2 i T3 prazni | boja rijetkosti | otvara detalj (T1) |
| **album_t2** (★2 kept) | `collection_kept_tiers[id] = 2` | ime | `In your Album (T2 bloom). Merge to T3 for crystal.` | T1, T2 puni; T3 prazan | rijetkost | detalj (T2) |
| **album_t3** (★3 kept, nagrada pokupljena) | `collection_kept_tiers[id] = 3` i `journal_t3_claimed[id] = true` | ime | `Crystal bloom saved in Album!` | sva tri puna, T3 = zaobljen kvadrat | rijetkost | detalj (T3) |
| **album_t3, nagrada čeka** | kept 3, nije u `journal_t3_claimed` | ime | `Tap the crystal for %d coins!` (30 / 60 / 120 po rijetkosti, `game_state.gd:67`) — ima prednost i nad NEW opisom | sva tri + **zlatni efekt na T3** (§ 3.3) | rijetkost | tap na T3 krug (+ „Tap!") = **claim**; tap bilo gdje drugo na redu = detalj |
| **NEW** (dodatak na bilo koje nezaključano stanje) | vrsta je u `collection_journal_pending` na početku posjete | ime | `New discovery!` (tier 1) · `New bloom kept in Album!` (tier 2) · `New crystal in Album!` (tier 3) — **800, `#2D3436`** | + ružičasti oreol oko kruga tog tiera | rijetkost | kao osnovno stanje |

Napomene:
- **„Otkriven bez tiera" vizuelno ne postoji**: svaki nezaključan red ima bar T1 pun. Polje `display_tier` u unosu se ne koristi za crtanje.
- **Meadow Clover** (`clover`, prvi u lancu `SeedUnlockConfig.CHAIN`) je uvijek bar `seen`, i kod potpuno novog igrača (`game/scripts/progression/seed_unlock_config.gd:6`, `game_state.gd:2034-2037,1486-1491`).
- NEW se ne pokazuje na zaključanom redu (`collection_journal_row.gd:268`).
- Zaključan red u boji `DISABLED_INK #5C5C58` (5,3:1 na `#E4E4E0`); obični opis `CAPTION_INK #3F4547` (`ui_journal.gd:14-15`).
- „Pending" u kodu = `collection_journal_pending` = NEW (nije poseban vizuelni status). Jedini drugi „čeka" status je ★3 nagrada (`t3_claimable`).

(snimak: [11_redovi_t1_t2_t3_ceka_neotkriven](snimci/journal/11_redovi_t1_t2_t3_ceka_neotkriven_1080x2400.png), [22_prazan_journal_cijela_lista](snimci/journal/22_prazan_journal_cijela_lista_1080x2400.png)) (snimak: [11_redovi_t1_t2_t3_ceka_neotkriven](snimci/journal/11_redovi_t1_t2_t3_ceka_neotkriven_1080x2400.png)) (snimak: [11_redovi_t1_t2_t3_ceka_neotkriven](snimci/journal/11_redovi_t1_t2_t3_ceka_neotkriven_1080x2400.png)) (snimak: [11_redovi_t1_t2_t3_ceka_neotkriven](snimci/journal/11_redovi_t1_t2_t3_ceka_neotkriven_1080x2400.png), [15_red_t3_poslije_claima](snimci/journal/15_red_t3_poslije_claima_1080x2400.png)) (snimak: [23_prvi_cvijet_new](snimci/journal/23_prvi_cvijet_new_1080x2400.png), [16_red_new_oznaka](snimci/journal/16_red_new_oznaka_1080x2400.png)) (snimak: NEW na ★3 nije snimljen; NEW na ★1: [16_red_new_oznaka](snimci/journal/16_red_new_oznaka_1080x2400.png))

### 3.3 ★3 nagrada koja čeka tap (`JournalClaimFx`, build 22)

Fajl `game/scripts/ui/journal_claim_fx.gd`; postavlja ga red (`collection_journal_row.gd:236-246,301-305`).

**Dok čeka** (sve u jednom `canvas_item` shaderu, `:43-116`):
- zlatni sjaj `#FFD56B` oko kruga, 14 px širok, 10 px izvan, „diše" (period 1,2 s);
- prsten `#D6A82F` 6 px po rubu kristala (radius 36);
- 4 četverokrake iskrice na uglovima (`#D6A82F` + `#FFD56B` + bijelo srce), pale se naizmjenično (period 1,6 s);
- pilula **`Tap!`**: ispuna `#FFD56B`, rub 3 px `#2D3436`, tekst 28 px 900 `#2D3436`, visina 40, razmak L/D 16, centrirana ispod kruga i preklapa njegov donji rub 16 px (`:33-36,249-252,380-397`);
- crtež T3 svakih 2,4 s kratko zatitra (±5°, 0,5 s), samo dok je red na ekranu (`:21-23,256-280`);
- faza je pomjerena po vrsti, pa dva reda ne trepću u istom taktu (`collection_journal_row.gd:303`).
- **Reduce motion**: mirna zlatna ivica + `Tap!`, bez sjaja, iskri i titranja (`:181-193`).

**Zona tapa**: `T3ClaimZone` (HubPressable) od (−8, −8) veličine (slot+16) × (slot+36) — pokriva krug i „Tap!" (`collection_journal_row.gd:350-352`). U skrolu okida na puštanje prsta; povlačenje ne okida. Zona claima je dublje u stablu od zone detalja, pa pobjeđuje.

**Tap** (`_on_claim_tapped`, `collection_journal_row.gd:361-395`):
1. `GameState.claim_journal_t3(type_id)` → coini u novčanik, `journal_t3_claimed[id] = true`, save (`game_state.gd:2005-2012`).
2. Zvuk `seed_pick` + `gift` + vibracija 18 ms (`res://assets/audio/sfx/seed_pick.wav`, `gift.wav`).
3. Opis se odmah promijeni u `Crystal bloom saved in Album!` (ili NEW opis ako je red NEW).
4. Burst (`play_burst`, `journal_claim_fx.gd:216-231,299-311`): prsten se širi 46 px i blijedi, 8 iskri leti 80 px van, 0,45 s. Krug T3 poskoči na 1,18× (0,12 s) i vrati se (0,2 s, back-ease).
5. Novčići: hub `show_harvest_from(tačka, coins)` — isto rasipanje kao berba na Home polju (ikona `res://assets/ui/chrome/icon_coin.svg`, lete do coin čipa u headeru, brojač raste) (`game/scripts/meta/meta_hub_controller.gd:931-936`). Bez huba (testovi): 5 novčića 84 px, 0,55 s, luk (`journal_claim_fx.gd:322-376`).
6. Reduce motion: bez bursta, bez poskoka, jedan novčić.
7. Badge na tabu se smanji (nagrada više nije „news").

(snimak: [12_red_t3_ceka_tap_sjaj](snimci/journal/12_red_t3_ceka_tap_sjaj_1080x2400.png)) (snimak: [13_red_t3_tap_prsten](snimci/journal/13_red_t3_tap_prsten_1080x2400.png), [14_red_t3_coini_lete](snimci/journal/14_red_t3_coini_lete_1080x2400.png)) (snimak: [15_red_t3_poslije_claima](snimci/journal/15_red_t3_poslije_claima_1080x2400.png))

### 3.4 Tap na red → detalj

- `DetailZone` (HubPressable bez vlastitog izgleda — **red nema vidljivo „pritisnuto" stanje**, `game/scripts/ui/hub_pressable.gd:45-46`), vidljiva kad red nije zaključan. Tap → signal `details_requested(type_id)` → `CollectionJournal.open_flower_detail(type_id)` (`collection_journal_row.gd:398-401`, `collection_journal.gd:200,646-651`). Bez zvuka tapa (`tap_sfx = ""`); zvuk `ui_open` pušta sheet.
- Prevlačenje preko reda skrola listu (TouchScroller na cijeloj listi, `collection_journal.gd:106-108`) i ne otvara detalj.

### 3.5 Crtež cvijeta (izvor arta)

- Red i detalj crtaju **isti SVG** po tieru: `res://assets/sprites/flowers/<type_id>_t1.svg`, `_t2.svg`, `_t3.svg` (`game/scripts/visual/flower_assets.gd:8,16-28`). Svih 48 × 3 = 144 fajla postoje u `game/assets/sprites/flowers/`.
- Odrez na sadržaj: `FlowerCropTable` (generisana tabela) ili čitanje slike (`camp_plant_draw.gd:82-95`); fajl koji fali → proceduralni crtež.
- Nema posebnih „portreta" za Journal; T1 = izdanak, T2 = cvijet, T3 = kristalni cvijet (komentar `collection_bloom_icon.gd:3`).

---

## 4. Detalj cvijeta (`FlowerDetailSheet`, build 24 H5)

Fajl `game/scripts/ui/flower_detail_sheet.gd`. Pravi se lijeno na prvi tap kao dijete stranice Journala (`collection_journal.gd:646-651`).

### 4.1 Sadržaj odozgo nadolje (`_build` `:270-381`, `_fill` `:230-263`)

| # | Element | Izgled | Sadržaj |
|---|---|---|---|
| — | **Scrim** `DetailScrim` | cijela stranica Journala, `#1A161E` @55 % (`UiWardrobe.SCRIM`, `game/scripts/visual/ui_wardrobe.gd:29`) | tap = zatvori. **Header i footer huba ostaju aktivni** (scrim pokriva samo stranicu). |
| — | **Sheet** `DetailSheet` | pun širine stranice, uz dno stranice (iznad footera); `#FFF8F0`, gornji uglovi radius 36, gornji rub 4 px `#2D3436` (`game/scripts/visual/ui_popups.gd:62-63,167-173`); visina = 64 + sadržaj + 28 (≈ 1200 px) | — |
| — | ručka (grabber) | 120 × 12, `#2D3436` @28 %, y 23, centrirana (`:396-399`) | — |
| 1 | `ArtBox` | 380 × 380, centriran; ispuna boje rijetkosti, **rub 4 px `#2D3436`**, radius 48 (`ui_palette.gd:76-84`) | crtež **najvišeg tiera koji igrač ima**, 330 × 330 |
| 2 | `DetailTiers` | 3 okvira 132 × 132, razmak 28; isti stilovi kao u redu (prsten / krug / kristal-kvadrat) | crtež 108 px; tier koji igrač nema = **isti cvijet kao silueta** (crno @28 %, bez upitnika) u praznom prstenu |
| 3 | `DetailName` | 60 px, 900, `#2D3436`, centrirano, skraćuje `…` | ime cvijeta |
| 4a | `RarityPill` | visina 56, ispuna boje rijetkosti, rub 3 px boje rijetkosti, radius 28, razmak L/D 22 | `Common` / `Rare` / `Epic` (34 px 900) |
| 4b | `DetailSeason` (u istom redu, razmak 20) | 38 px, 800, `#555C5E` | ime sezone |
| 5 | `DetailNote` | 44 px, 800, `#2D3436`, visina linije 54, centrirano, prelama, min. 940 × 108 (2 reda) | rečenica iz `game/data/journal/flower_notes.json` (≤ 70 znakova); red se sakrije ako rečenice nema |
| 6 | `DetailGrown` | 38 px, 800, `#555C5E` | `Grown: %d` — koliko je ★3 te vrste ikad uzgojeno (`star3_grown_count`, `game_state.gd:1925-1926`); prikazuje se i kad je 0 |
| 7 | `DetailFound` | 38 px, 800, `#555C5E` | `Found in %s runs` (ime sezone); sakriven ako sezone nema |
| 8 | **Close** (`WardrobeSheet.CloseButton`) | puna širina (1032), visina 132, bijelo `#FFFFFF`, rub 4 px, radius 36, tvrda sjena 8 px; tekst **`Close`** 48 px 900 `#2D3436`; pritisnuto se spusti 6 px (`game/scripts/ui/wardrobe_sheet.gd:930-942`, `ui_popups.gd:239-251`) | zvuk tapa `ui_back` |

Razmak između blokova 22 (`GAP`), bočno 24, gore 64, dolje 28 (`:17-33`).

### 4.2 Po tieru

| Stanje cvijeta | Velika slika | Tri mala tiera | Ostalo |
|---|---|---|---|
| seen (T1) | T1 | T1 pun krug · T2 silueta u prstenu · T3 silueta u prstenu | `Grown: 0` (obično) |
| album_t2 | T2 | T1, T2 puni · T3 silueta | |
| album_t3 | T3 | T1, T2 krugovi · T3 kristal-kvadrat | `Grown: N` |
| locked | **ne otvara se** (`open` odbija, `:134-135`) | | |

Detalj ne pokazuje NEW, nagradu ni dugme za claim — claim je samo na redu. Sadržaj se čita svjež iz GameStatea (`_entry_for`, `:223-227`).

(snimak: [17_detalj_otvaranje_animacija](snimci/journal/17_detalj_otvaranje_animacija_1080x2400.png), [18_detalj_cvijeta_t1](snimci/journal/18_detalj_cvijeta_t1_1080x2400.png)) (snimak: [19_detalj_cvijeta_t2](snimci/journal/19_detalj_cvijeta_t2_1080x2400.png)) (snimak: [20_detalj_cvijeta_t3](snimci/journal/20_detalj_cvijeta_t3_1080x2400.png))

### 4.3 Otvaranje / zatvaranje / animacije

- **Otvaranje** (`open`, `:132-156`): zvuk `ui_open`; sheet klizi odozdo (`SheetSlide`, 0,32 s, cubic-out; prva 2 frejma stoji ispod ekrana da se sadržaj izgradi; korak po frejmu najviše 1/30 s), scrim 0 → 55 % za ~0,2 s (`game/scripts/ui/sheet_slide.gd:14-15,28-45,61-78`, `ui_wardrobe.gd:89`). Reduce motion: odmah na mjestu.
- **Zatvaranje** (`close`, `:159-175`): zvuk `ui_close`; sheet pada 0,28 s × (udio koji je još vidljiv), cubic-in, scrim blijedi.
- **Načini zatvaranja**: `Close`; tap na scrim (`:402-407`); povlačenje sheeta nadolje bilo gdje na njemu > 160 px (kraće → vrati se za 0,18 s) (`:412-447`, `ui_wardrobe.gd:91-92`); Android back / `ui_cancel` / Esc — zatvaraju **samo sheet**, ne Journal (`:201-218`); odlazak sa stranice (tab/swipe) zatvara bez animacije (`collection_journal.gd:282`).
- Nema „X" ikone — samo dugme `Close`.
- Dok je otvoren: skrol liste ispod stoji (TouchScroller DISABLED), hub swipe blokiran (grupa `block_hub_swipe`) (`:143-146,184-189`).

---

## 5. Album / okviri (kozmetika `journal_frame`)

### 5.1 Odakle dolazi

- Opremljena stavka slota `journal_frame` (`GameState.get_equipped_cosmetic`, `game/scripts/autoload/game_state.gd:3545`); kupuje se u Shopu (Looks), oprema u Ormaru (slot `Album`, ikona `res://assets/ui/wardrobe/slot_album.svg`). Promjena dok je Journal otvoren → odmah se primijeni (`cosmetics_changed` → `_apply_frame`, `game/scripts/ui/collection_journal.gd:531-533`).
- `_apply_frame` (`:536-571`): okvir = `CosmeticCatalog.get_album_frame(id)` (`game/scripts/monetization/cosmetic_catalog.gd:229`); **bilo koji** okvir = „golden" raspored. Boje: `UiJournal.album_colors` (`game/scripts/visual/ui_journal.gd:322-334`); papir: `get_album_paper` (`cosmetic_catalog.gd:236`); ukras: `get_album_ornament` (`cosmetic_catalog.gd:244`).

### 5.2 Šta se mijenja kad je okvir opremljen (u odnosu na Plain)

| | Plain Album (default) | Bilo koji okvir |
|---|---|---|
| Naslov | crtica `#FFD56B` + `Bloom Album` 60 px lijevo | pločica preko cijele širine, `Bloom Album` 56 px centriran |
| Okvir stranice | nema | dva panela bez ispune: **vanjski** uvučen 12 px od ivice stranice, rub 13 px boje `edge`, radius 38; **unutrašnji** uvučen 15 px, rub 7 px boje `band`, radius 35 → izgleda kao edge 3 + band 7 + edge 3 (`.tscn:169-199`, `collection_journal.gd:546-547`, `ui_journal.gd:310-316,338-343`) |
| Prozor liste (obrub) | (24, 121, 1032 × 1488), 3 px `#E3DCD3`, radius 26 | (44, 158, 992 × 1403), **8 px boje `edge`**, radius 30 (`ui_journal.gd:92-98,358-363`) |
| Rupa liste | (27, 124) – (1053, 1606) | (52, 166) – (1028, 1553) |
| Donji poklopac | 27 px | 80 px (okvir se crta preko) |
| Red | 1002 px, krugovi 136 / crtež 110 / razmak 14 | 952 px, krugovi 120 / crtež 96 / razmak 10 |
| Papir (Bg + poklopci) | `#FFF8F0` | `look.paper` ili `#FFF8F0` |
| Ukrasi u uglovima | nema | po `look.ornament` (§ 5.4) |
| Ostalo (redovi, zaglavlja sezona, NEW, sticky, kostur, detalj) | — | **isto** u svim okvirima |

### 5.3 Tri okvira (`game/data/cosmetics/cosmetics.json:207-247`)

| id | Naslov | Cijena | Band (unutrašnja traka) | Edge (vanjski rub, obrub prozora, rub pločice) | Pločica | Tekst pločice | Papir | Ukras |
|---|---|---|---|---|---|---|---|---|
| (bez) | **Plain Album** | — | — | — | — | — | `#FFF8F0` | — |
| `journal_gold` | **Golden Album** | 800 coina | `#FFD56B` | `#D6A82F` | `#FFD56B` | `#2D3436` | `#FFF8F0` | — |
| `journal_pressed` | **Pressed Petals** | 1200 coina | `#F2B8C6` | `#B8607A` | `#F7C9D4` | `#2D3436` | `#FFF7EE` | `petals` |
| `journal_night` | **Night Sky** | 1500 coina | `#3B5292` | `#1B2650` | `#2F4277` | `#FFF3C4` | `#F7F4FF` | `stars` |

- Golden Album nema `edge` u JSON-u, pa `album_colors` vraća stare zlatne konstante; njegov `"color": "#E8C44A"` se na stranici **ne koristi** (`ui_journal.gd:323-324`).
- `look.frame.width` / `radius` (10 / 14) i `title_modulate` Golden Albuma **ne koristi** stranica Journala — samo minijatura u Shopu/Ormaru (`game/scripts/ui/item_preview.gd:444-466`).
- Pressed Petals i Night Sky imaju `new_since: 2` (NEW u Shop → Looks).

### 5.4 Ukrasi u uglovima (`AlbumOrnaments`, build 24)

- `game/scripts/ui/album_ornaments.gd`: tekstura `res://assets/ui/album/orn_<kind>.svg` → `orn_petals.svg` (Pressed Petals), `orn_stars.svg` (Night Sky); oba postoje (+ `.import`).
- Crta se u sva 4 ugla **stranice**: 72 × 72 px, 4 px od ivice; izvorni crtež je gornji lijevi ugao (48 × 48 u fajlu), ostali uglovi su zrcaljeni (`:10-13,40-52,61-62`). z 6 (iznad okvira). Bez animacije, bez dodira. Zamjena = novi SVG istog imena.

(snimak: [26_okvir_journal_gold_vrh](snimci/journal/26_okvir_journal_gold_vrh_1080x2400.png), [27_okvir_journal_gold_skrol](snimci/journal/27_okvir_journal_gold_skrol_1080x2400.png), [28_okvir_journal_gold_detalj](snimci/journal/28_okvir_journal_gold_detalj_1080x2400.png)) (snimak: [29_okvir_journal_pressed_vrh](snimci/journal/29_okvir_journal_pressed_vrh_1080x2400.png), [30_okvir_journal_pressed_skrol](snimci/journal/30_okvir_journal_pressed_skrol_1080x2400.png), [31_okvir_journal_pressed_detalj](snimci/journal/31_okvir_journal_pressed_detalj_1080x2400.png)) (snimak: [32_okvir_journal_night_vrh](snimci/journal/32_okvir_journal_night_vrh_1080x2400.png), [33_okvir_journal_night_skrol](snimci/journal/33_okvir_journal_night_skrol_1080x2400.png), [34_okvir_journal_night_detalj](snimci/journal/34_okvir_journal_night_detalj_1080x2400.png))

---

## 6. Prazno i puno stanje

### 6.1 Potpuno nov igrač

- Aktivna sezona Country Bloom; otključana samo ona; nijedan cvijet pokupljen.
- Redoslijed sezona: **Country Bloom** (aktivna), pa sve ostale bez ijednog otkrivenog cvijeta redom iz kataloga: Frost Orchard, Lantern Meadow · (sljedeći komad) Amber Canopy, Moonlit Warren, Coral Tide Garden · (zadnji) Starfall Glade, Ember Fen.
- Country Bloom: `0 / 6 kept`, bez katanca; **Meadow Clover** je `seen` (T1 pun, `Spotted in runs — …`, bez NEW), ostalih 5 su `???`.
- Sve ostale sezone: katanac, `0 / 6 kept`, tagline, 6 sivih `???` redova.
- Nema NEW, nema zvuka, badge na tabu 0. Ništa nije tapabilno osim Clover reda (otvara detalj T1, `Grown: 0`).
- Grabber: lista je duža od prozora (3 sezone ≈ 3 × ~1450 px), pa je grabber vidljiv.

(snimak: [21_prazan_journal_vrh](snimci/journal/21_prazan_journal_vrh_1080x2400.png), [22_prazan_journal_cijela_lista](snimci/journal/22_prazan_journal_cijela_lista_1080x2400.png))

### 6.2 Igrač sa svim cvijećem na ★3

- Svi 48 redova `album_t3`, sve sezone `6 / 6 kept`, nijedan katanac (ako su sve sezone igrive).
- Redoslijed: aktivna sezona, pa ostale potpune redom iz kataloga (sve u grupi „potpune").
- **Prije claima**: svaki red ima zlatni efekt + `Tap!` + `Tap the crystal for 30/60/120 coins!`; badge na tabu = 48 (prikaz `9+`). Ukupna nagrada: po sezoni 3 × 30 + 2 × 60 + 1 × 120 = 330, × 8 sezona = **2640 coina** (`game_state.gd:67,2000-2001`). Svaki claim je poseban tap; nema „Claim all".
- **Poslije claima**: svi redovi mirni, `Crystal bloom saved in Album!`, badge 0. Nema posebnog ekrana/oznake „kompletirano" ni za sezonu ni za Journal.
- Performanse: shader efekt po redu (≈ 0 CPU po frejmu, `greske-katalog` #92/#96); titranje samo za redove na ekranu.

(snimak: pun Journal sa svim ★3 koji čekaju nije snimljen; jedan red koji čeka: [12_red_t3_ceka_tap_sjaj](snimci/journal/12_red_t3_ceka_tap_sjaj_1080x2400.png)) (snimak: [24_pun_journal_vrh](snimci/journal/24_pun_journal_vrh_1080x2400.png), [25_pun_journal_cijela_lista](snimci/journal/25_pun_journal_cijela_lista_1080x2400.png))

---

## 7. Spisak

### 7.1 Redoslijed sezona u Journalu (`UiJournal.order_seasons`, `game/scripts/visual/ui_journal.gd:393-426`)

Četiri grupe, svaka u **redu kataloga** (redoslijed u `seasons.json`, ne polje `order`):
1. aktivna sezona (`GameState.active_season_id`);
2. sezone s bar jednim, ali ne svim, nezaključanim cvijetom (`state != "locked"`);
3. sezone sa svih 6 nezaključanih;
4. sezone bez ijednog nezaključanog cvijeta.

„Nezaključan" ovdje znači cvijet viđen/kept (seen/T2/T3) — **ne** da li je sezona otključana. Redoslijed se računa pri svakom ulasku i prewarmu; izgrađena sezona se samo premjesti (`collection_journal.gd:314-347`).

### 7.2 Sezone i cvijeće (`game/data/seasons/seasons.json`; imena i rijetkost iz `roster`, `game/scripts/seasons/seed_catalog.gd:77-95`)

| # kat. | Sezona (id) | Vrsta | Tagline | Cvijeće (id → ime, ★) |
|---|---|---|---|---|
| 1 | **Country Bloom** (`country_bloom`) | free, start | Warm fields, soft petals, home pastures. | `clover` Meadow Clover ★1 · `daisy` Field Daisy ★1 · `buttercup` Buttercup Lane ★1 · `tulip` Barn Tulip ★2 · `sunflower` Sunfence ★2 · `pumpkin` Harvest Pumpkin ★3 |
| 2 | **Frost Orchard** (`frost_orchard`) | free, 2500 C + 40 ★3 | Crisp air, silver blossom. | `frost_snowdrop` Frost Snowdrop ★1 · `ice_crocus` Ice Crocus ★1 · `silver_aconite` Silver Aconite ★1 · `winter_camellia` Winter Camellia ★2 · `hoarfrost_rose` Hoarfrost Rose ★2 · `crystal_peony` Crystal Peony ★3 |
| 3 | **Lantern Meadow** (`lantern_meadow`) | free, 4500 C + 45 ★3 | Dusk lights among tall grass. | `dusk_firefly_grass` Dusk Firefly Grass ★1 · `paper_lantern_bloom` Paper Lantern Bloom ★1 · `evening_primrose` Evening Primrose ★1 · `foxfire_lily` Foxfire Lily ★2 · `glow_wisteria` Glow Wisteria ★2 · `midnight_lotus` Midnight Lotus ★3 |
| 4 | **Amber Canopy** (`amber_canopy`) | free, 6500 C + 50 ★3 | Warm late-season light through high leaves. | `copper_leaf` Copper Leaf ★1 · `maple_aster` Maple Aster ★1 · `russet_mallow` Russet Mallow ★1 · `cider_dahlia` Cider Dahlia ★2 · `golden_oak_bloom` Golden Oak Bloom ★2 · `amber_magnolia` Amber Magnolia ★3 |
| 5 | **Moonlit Warren** (`moonlit_warren`) | paid (IAP `season_pack_moonlit_warren`) | Night blooms under a quiet moon. | `moon_moss` Moon Moss ★1 · `nightshade_petal` Nightshade Petal ★1 · `silver_harebell` Silver Harebell ★1 · `lunar_orchid` Lunar Orchid ★2 · `star_jasmine` Star Jasmine ★2 · `umbral_lily` Umbral Lily ★3 |
| 6 | **Coral Tide Garden** (`coral_tide`) | paid (`season_pack_coral_tide`) | Salt breeze and seashell petals. | `sea_thrift` Sea Thrift ★1 · `salt_daisy` Salt Daisy ★1 · `tide_anemone` Tide Anemone ★1 · `coral_hibiscus` Coral Hibiscus ★2 · `pearl_waterlily` Pearl Waterlily ★2 · `reef_crown` Reef Crown ★3 |
| 7 | **Starfall Glade** (`starfall_glade`) | paid (`season_pack_starfall_glade`) | Petals that catch the night sky. | `comet_sprig` Comet Sprig ★1 · `nebula_clover` Nebula Clover ★1 · `meteor_daisy` Meteor Daisy ★1 · `aurora_tulip` Aurora Tulip ★2 · `galaxy_sunburst` Galaxy Sunburst ★2 · `nova_bloom` Nova Bloom ★3 |
| 8 | **Ember Fen** (`ember_fen`) | paid (`season_pack_ember_fen`) | Low firelight over marsh blooms. | `marsh_rush` Marsh Rush ★1 · `peat_violet` Peat Violet ★1 · `cinder_buttercup` Cinder Buttercup ★1 · `flame_iris` Flame Iris ★2 · `smoke_lotus` Smoke Lotus ★2 · `fenfire_crown` Fenfire Crown ★3 |

Unutar sezone redovi idu redom `seed_type_ids` (★1, ★1, ★1, ★2, ★2, ★3). Rečenice za detalj: `game/data/journal/flower_notes.json` (48 ključeva, isti id-evi).

### 7.3 Okviri Albuma

| id | Naslov | Cijena (coini) | Izvor |
|---|---|---|---|
| — | Plain Album (default) | — | — |
| `journal_gold` | Golden Album | 800 | shop |
| `journal_pressed` | Pressed Petals | 1200 | shop |
| `journal_night` | Night Sky | 1500 | shop |

---

## 8. Art koji Journal koristi

**Fajlovi** (svi provjereni u `game/assets/`, s `.import`):

| Putanja | Gdje |
|---|---|
| `res://assets/sprites/flowers/<type_id>_t1.svg` / `_t2.svg` / `_t3.svg` (144 fajla, 48 vrsta) | krugovi tiera u redu, velika slika i mali tierovi u detalju, siluete |
| `res://assets/ui/chrome/icon_lock_ink.svg` | katanac u zaglavlju sezone |
| `res://assets/ui/album/orn_petals.svg` | uglovi okvira Pressed Petals |
| `res://assets/ui/album/orn_stars.svg` | uglovi okvira Night Sky |
| `res://assets/ui/chrome/icon_coin.svg` | novčići koji lete poslije ★3 claima |
| `res://assets/ui/chrome/tab_journal.svg`, `tab_journal_light.svg` | tab u footeru huba |
| `res://assets/fonts/nunito/Nunito-Variable.ttf` | sav tekst |
| `res://assets/ui/wardrobe/slot_album.svg` | (nije na stranici) slot „Album" u Ormaru |

**Zvukovi** (`game/data/audio/sounds.json` → `res://assets/audio/sfx/`): `discover.wav` (ulazak s NEW), `ui_open.wav` / `ui_close.wav` (detalj), `ui_back.wav` (Close), `seed_pick.wav` + `gift.wav` (+ vibracija 18 ms) (claim), `coin.wav` (rezervni let novčića bez huba), `ui_swipe.wav` (hub, promjena stranice).

**Sve ostalo je proceduralno** (StyleBoxFlat / `_draw` / shader), bez fajlova: podloga reda, prstenovi i kristal-kvadrat tiera, NEW pilula i oreol, znak rijetkosti (mesh), „This week" pilula, ★3 sjaj/prsten/iskre (shader) i `Tap!` pilula, burst, kostur `Loading…`, grabber, crtica naslova, zlatna/obojena pločica, dva panela okvira, obrub prozora, poklopci, sticky traka, scrim, sheet, ručka, okvir velike slike, pilula rijetkosti, dugme Close.

---

## 9. Poznate posebnosti

1. **GL Compatibility ne reže crtanje** (`clip_contents` ne radi na laptopu, `greske-katalog` #24). Zato prozor liste = rupa između **četiri neprozirna poklopca** u boji papira (z 3) + obrub preko (z 4) (`game/scripts/visual/ui_journal.gd:86-101`, `collection_journal.gd:574-596`). Posljedice za dizajn: pozadina iza liste mora biti **jedna puna boja** (poklopci je ponavljaju); sve što viri iz reda (NEW pilula 18 px iznad, ★3 sjaj 36 px oko kruga, oreol 9 px) se pri skrolu reže ivicom prozora; sticky traka mora biti iznad liste a ispod poklopaca. Prozor je samo u pravouglom obliku; zaobljenje dolazi od obruba koji prekriva uglove.
2. **Sticky traka ne prati papir okvira**: pozadina joj je uvijek `#FFF8F0` (`collection_journal.gd:690`), a `_apply_frame` mijenja samo `Bg` i poklopce (`:550-553`). Na Night Sky (`#F7F4FF`) i Pressed Petals (`#FFF7EE`) traka je malo drugačije boje od papira.
3. **Kostur „Loading…"** crta prstenove Ø 120 (kompaktne) i u Plain prozoru gdje su pravi krugovi 136 (`collection_journal.gd:800-807`).
4. **Grabber** (8 px, radius 4, `#2D3436` @22 %, min. 64 px, 6 px od desne ivice rupe; `collection_journal.gd:607-623`, `ui_journal.gd:128-134`) preklapa zadnja 2 px desnog ruba redova (rupa − 12 px razmak liste vs. 8 + 6 px grabbera). Grabber nije dugme (samo pokazatelj), vidi se samo kad lista ne stane.
5. **Perf budžet / FIX-TEL**: jedan red po 2 (aktivno) ili 3 (pozadina) frejma; redovi se grade i dok stranica nije na ekranu (prewarm 0,9 s poslije promjene stranice); izlazak ne briše listu; nova sezona/novi brojač se samo premjeste/prepišu (`collection_journal.gd:9-13,19-40,297-347`). Red preskače `_refresh` kad su podaci isti (hash) i stilove kešira (`collection_journal_row.gd:56-70,320-324`, `ui_journal.gd:195-203`). ★3 efekt je jedan shader, jer GDScript animacija je koštala +8–12 ms/frejm za 6 redova (`greske-katalog` #92, #96).
6. **Dodir**: cijela lista skrola prstom (TouchScroller), i potez koji počne na kristalu; dugmad u listi (zona detalja, zona claima) okidaju na **puštanje** prsta, povlačenje ih ne okida (`collection_journal.gd:106-108`, `hub_pressable.gd:22-28`; CLAUDE.md „Dodir").
7. **NEW logika**: NEW se upisuje samo kad je tier stvarno nov (`greske-katalog` #77); `collection_journal_pending[id]` drži **najviši** novi tier od zadnje posjete (`game_state.gd:1969-1974`). Oreol je samo na tom jednom tieru.
8. **Claim zvuk** ide preko `/root/AudioManager` (ne `/root/Sfx`, `greske-katalog` #100); red ne zove autoloade imenom jer ga kompajliraju i testovi bez autoloada (`collection_journal_row.gd:363-371`).
9. **Ostaci u kodu** (ne crtaju se): Varijanta B (`PAGE_BG_B #2E4733`, `HEAD_H_B`, `ROW_W_B`, `album_page_style`), `TAB_DOT`/`tab_dot_style`, `TIER_LABEL_FONT`, `row_y`, `GOLD_FRAME_INSET`, `ACCENT_W/H`, `NEW_BADGE_SPACING`, `CHROME_DEEP` u `ui_journal.gd`; `_trim_groups` i `FRAME_BUDGET_USEC` u `collection_journal.gd`. Komentar `collection_journal.gd:5` („auto-scroll na prvi NEW") je zastario.
10. **Visoki telefoni**: ništa nije zakucano na 1633 osim osnovnih rectova; prozor se produžava (`list_window(page_h)`); sheet detalja se uvijek lijepi za dno stranice (`open_y = size.y − visina`, `flower_detail_sheet.gd:126-127`). Na 20:9 se vidi više redova; zaglavlje stranice je iste visine.
11. **Scroll na ulazu je uvijek 0** — igrač koji je bio duboko u listi vraća se na vrh pri svakom ulasku.

---

## Kako izazvati stanja (za capture skriptu)

Opšte (vidi postojeće `game/scripts/dev/journal_season_capture.gd`, `journal_claim_capture.gd`, `cosmetics_2_capture.gd`):
- Skripta kao `-s` SceneTree (vodič je tada sam ugašen, `game/scripts/ui/guide/guide.gd:18-29`), `--audio-driver Dummy`, `APPDATA` = kopija; `_gs = root.get_node("GameState")`.
- **Sve postaviti PRIJE ulaska na Journal** (ulazak čita NEW i odmah ga briše iz savea). Onda `change_scene_to_file("res://scenes/meta/meta_hub.tscn")`, `hub = get_nodes_in_group("meta_hub")[0]`, `hub.go_to_page(1, false)` (`MetaHubPages.COLLECTION = 1`), `journal = hub.get_node("RootVBox/SwipePager").get_pages_host().get_node("Page_1")`, pa čekati dok `journal.is_building() == false` i `journal.row_for("<type_id>") != null`. Skrol: `journal.get("list_scroll").scroll_vertical = N`.
- Ako je stranica već posjećena, novi NEW se vidi tek pri sljedećem ulasku (izađi na drugi tab pa se vrati).
- Samostalna scena `res://scenes/ui/collection_journal.tscn` radi `_begin_visit` u `_ready` samo ako `GameState.meta_hub_active == false` (`collection_journal.gd:117-120`, `game_state.gd:1280-1288`).
- Oblici polja (svi obični `Dictionary`, postaviti s `_gs.set(...)`):
  - `discovered_blooms`: `{type_id: true}`
  - `collection_kept_tiers`: `{type_id: 2 | 3}` (1 = isto kao samo otkriven)
  - `collection_journal_pending`: `{type_id: 1 | 2 | 3}` (NEW i tier oreola)
  - `journal_t3_claimed`: `{type_id: true}`
  - `seed_unlock_index`: `int` (0 = u Country Bloomu samo Clover „seen"; 5 = svih 6 „seen")
  - ★3 uzgojeno (detalj „Grown"): `_gs.get("crystal_stash_domain").get("grown")[type_id] = N` (ili `garden_crystal_stash` `{type_id: N}`)
  - sezone: `_gs.call("reset_seasons_to_s1")`, `_gs.call("set_active_season", sid)` (sezona mora biti igriva), besplatnu otključati sa `(_gs.get("unlocked_seasons") as Array).append(sid)` (tipiziran `Array[String]` — ne dodjeljivati novi niz), plaćenu sa `_gs.call("grant_paid_season", sid)`. `_gs.call("debug_unlock_all_seasons")` (samo debug build) **preskače Lantern Meadow i Amber Canopy** i postavi aktivnu Frost Orchard (`game/scripts/autoload/game_state_debug.gd:34-35,47-69`) — te dvije dodati ručno `append`-om, pa ponovo `set_active_season`
  - `reduce_motion`: `true` = mirni ★3 efekt, statičan `Loading...`, detalj bez animacije

| Stanje | Kako |
|---|---|
| **Prazan Journal** (nov igrač) | `reset_seasons_to_s1()`; `set_active_season("country_bloom")`; `seed_unlock_index = 0`; `discovered_blooms = {}`; `collection_kept_tiers = {}`; `collection_journal_pending = {}`; `journal_t3_claimed = {}`; `lifetime_seeds_collected = {}`; `garden_crystal_stash = {}`. Rezultat: Meadow Clover `seen` (T1), ostalih 47 `???`, sve osim Country Blooma s katancem. (Potpuno prazan Journal bez Clovera nije moguć — `CHAIN[0]`.) |
| **Red NEW, tier 1** | `discovered_blooms["daisy"] = true`, `collection_journal_pending = {"daisy": 1}` → NEW pilula, oreol na T1, `New discovery!`, zvuk `discover`, badge 1 prije ulaska |
| **Red NEW, tier 2** | `discovered_blooms["tulip"] = true`, `collection_kept_tiers["tulip"] = 2`, `collection_journal_pending["tulip"] = 2` → oreol na T2, `New bloom kept in Album!` |
| **Red NEW, tier 3** | `collection_kept_tiers["pumpkin"] = 3`, `discovered_blooms["pumpkin"] = true`, `journal_t3_claimed["pumpkin"] = true` (inače opis claima ima prednost), `collection_journal_pending["pumpkin"] = 3` → oreol na kristalu, `New crystal in Album!` |
| **★3 nagrada čeka (claimable)** | `collection_kept_tiers["pumpkin"] = 3`, `discovered_blooms["pumpkin"] = true`, `"pumpkin"` NIJE u `journal_t3_claimed` → `Tap the crystal for 120 coins!` + zlatni efekt + `Tap!`. Zamrznuti shader za sliku: `journal.row_for("pumpkin").get_claim_fx().freeze_at(0.42)` (`-1.0` = živo). Provjera: `row.is_t3_claim_waiting()`. |
| **Claim u toku / poslije** | `journal.row_for("pumpkin").get_claim_zone().emit_signal("clicked")` (ili `row._on_claim_tapped()`) → burst 0,45 s + novčići u header; slikati ~0,15 s poslije za burst, ~1 s poslije za „poslije" |
| **★3 pokupljen (claimed)** | kao gore + `journal_t3_claimed["pumpkin"] = true` → `Crystal bloom saved in Album!`, bez efekta |
| **Detalj otvoren, T1** | `discovered_blooms["daisy"] = true` (bez kept) → `journal.open_flower_detail("daisy", false)` → velika T1, T2/T3 siluete, `Grown: 0` |
| **Detalj otvoren, T2** | `collection_kept_tiers["tulip"] = 2` + discovered → `journal.open_flower_detail("tulip", false)` → velika T2, T3 silueta |
| **Detalj otvoren, T3** | `collection_kept_tiers["pumpkin"] = 3` + discovered + `grown["pumpkin"] = 12` → `journal.open_flower_detail("pumpkin", false)` → velika T3, `Grown: 12`, `Found in Country Bloom runs`. Zatvoriti: `journal.close_flower_detail(false)`. Provjera: `journal.is_flower_detail_open()`, `journal.flower_detail().texts()`. (Na zaključanoj vrsti `open` ne radi ništa.) |
| **Okvir opremljen** | `var cos = _gs.get("cosmetics"); cos.set("owned", {"journal_gold": true, "journal_pressed": true, "journal_night": true}); cos.set("equipped", {"journal_frame": "journal_night"}); _gs.emit_signal("cosmetics_changed", ["journal_frame"])` — id: `journal_gold` / `journal_pressed` / `journal_night`. Alternativa: `owned[id] = true` pa `_gs.call("equip_cosmetic", id)`. (Stavka koja nije u `owned` se ignoriše.) |
| **Plain Album (default)** | `cos.set("equipped", {})` (ili `_gs.call("unequip_cosmetic", "journal_frame")`) + `emit_signal("cosmetics_changed", ["journal_frame"])` |
| **Katanac na sezoni** | sezona nije u `unlocked_seasons` (free) / `owned_paid_seasons` (paid); skinuti ga: `append` / `grant_paid_season` |
| **Sticky zaglavlje** | poslije gradnje `journal.get("list_scroll").scroll_vertical = 520` (Country Bloom zalijepljen); ~1500+ za prelaz na drugu sezonu; provjera `journal.sticky_season_id()` |
| **Loading kostur** | slikati odmah poslije `go_to_page(1, false)` na svježem hubu (prije nego prewarm završi; ili ugasiti prewarm tako da se odmah ode na Journal), ili skrolati do dna (`scroll_vertical = 99999`) da krene sljedeći komad; provjera `journal.loading_season_count() > 0` |
| **„This week" bedž** | `_gs.get("weekly_seed").set("active", true)` (default) i `.set("debug_date", "YYYY-MM-DD")`; koja vrsta ga dobija: `_gs.get("weekly_seed").call("week_seeds")` (samo ★2/★3 otključane vrste); red mora biti nezaključan. Sakriti: `active = false`. |
| **Pun Journal** | za svaki `id` u `SeedCatalog.all_type_ids()`: `discovered_blooms[id] = true`, `collection_kept_tiers[id] = 3`; + `journal_t3_claimed[id] = true` (sve pokupljeno) ili prazno (sve čeka, badge `9+`); otključati sve sezone |
| **Badge na tabu** | broj = `collection_journal_pending.size()` + ★3 claimable vrste koje nisu u pending; slikati footer prije ulaska na Journal |
