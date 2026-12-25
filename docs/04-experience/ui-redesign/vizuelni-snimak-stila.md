---
type: iskustvo
status: aktivan
milestone: —
tags: [ui, redizajn, stil, tokeni, snimak]
povezano:
  - inventar-shop-journal
  - ui-i-art-alati
  - art-direction
  - pristupacnost
ai_sažetak: "Snimak postojećeg vizuelnog stila iz koda (boje, fontovi, radijusi, rubovi, sjene, dugmad, ikone, komponente, hub chrome) s file:line izvorima i listom nedosljednosti — ulaz za UI kit redizajna."
---

# Vizuelni snimak stila (stanje koda, build 24)

> Roditelj: [[04-experience/_index|Iskustvo]] · stil: [[art-direction]] · alati: [[ui-i-art-alati]] · čitljivost: [[pristupacnost]]

Sve vrijednosti su pročitane iz koda (2026-12-25, grana `claude/ui-capture-b98683` na `a483b75`). Putanje su **relativne od `game/`**; `:N` = broj reda. Baza je 1080 × 1920 px (`project.godot:43-44`, `window/stretch/mode="canvas_items"` `:47`); na telefonu užem od 9:16 igra prelazi na `CONTENT_SCALE_ASPECT_EXPAND` (`scripts/autoload/game_state.gd:1242`), pa stranica postaje **viša** od 1633 (širina ostaje 1080).

Oznake u tablicama: **@N %** = alfa; „mrtvo" = konstanta / funkcija postoji, ali je nijedna skripta ne koristi (provjereno grepom).

---

## 1. Boje

### 1.1 Pozadine stranica

| Površina | Hex | Izvor |
|---|---|---|
| Hub chrome (header + footer) | `#2A2233` „dusk plum" | `scripts/visual/ui_chrome.gd:9` |
| Settings traka (= header) | `#2A2233` | `scripts/visual/ui_settings.gd:10` |
| Shop | `#FBEDD7` | `scripts/visual/ui_shop_v2.gd:10` (koristi `scripts/ui/shop_screen.gd:63`) |
| Journal (Varijanta A) | `#FFF8F0` | `scripts/visual/ui_journal.gd:10` (`scripts/ui/collection_journal.gd:99`) |
| Journal Varijanta B (nekorištena) | `#2E4733` | `scripts/visual/ui_journal.gd:11` |
| Settings | `#FFF8F0` | `scripts/visual/ui_settings.gd:9` |
| Camp | `#4E3F5A` „dusk heather" | `scripts/visual/ui_camp.gd:27` (`scripts/camp/camp_controller.gd:116`) |
| Home — biranje sezone | `palette.page` sezone (tablica 1.9) ili formula `ground + 55 % ka bijeloj` | `scripts/visual/ui_seasons.gd:113-115`, `scripts/visual/ui_home_v3.gd:197-200` |
| Home — polje (dok livada ne sjedne) | `#2E4733` | `scripts/visual/ui_home_field.gd:10` |
| Arena | `base` livade po sezoni (npr. Country `#EAF3DF`→`#EEF6E2`) | `scripts/visual/ui_arena_v2.gd:41` |
| Run — tlo / staza | `#26382C` / `#3A5C41` | `scripts/visual/ui_run.gd:10-11` |
| Mrtvo: UiStage stranica | `#243329` | `scripts/visual/ui_stage.gd:13` |
| Mrtvo: RunPalette nebo / fade | `#B8E0F5` / `#E2F2FA` (cijeli `RunPalette` nema poziva) | `scripts/visual/run_palette.gd:6-7` |

### 1.2 Kartice, paneli, ploče

| Uloga | Hex | Izvor |
|---|---|---|
| Kartica (Shop, Settings, red, sekundarno dugme) | `#FFFFFF` | `ui_shop_v2.gd:13`, `ui_settings.gd:14`, `ui_popups.gd:12`, `ui_wardrobe.gd:19`, `ui_home_field.gd:39` |
| „Tvoje" / izabrano / tray / decision ploča | `#FFF6D6` | `ui_shop_v2.gd:14` (CARD_YOURS), `ui_popups.gd:11` (ACTIVE_RIM), `ui_wardrobe.gd:15`, `ui_home_field.gd:11`, `ui_levels.gd:159` (RIM) |
| Krem panel (modal, sheet, naljepnica, toast tekst) | `#FFF8F0` | `ui_palette.gd:11`, `ui_popups.gd:8`, `ui_home_field.gd:12,32`, `ui_home_v3.gd:10`, `ui_stage.gd:15`, `ui_levels.gd:163` |
| Disk iza portreta (Shop) | `#FFF8F0` | `ui_shop_v2.gd:31` |
| Chip well u headeru | `#1F1926` | `ui_chrome.gd:10` |
| Camp sekcija | `#FFF8F0` (WARM_WHITE) | `ui_camp.gd:466` |
| Tier okvir (neutralan) | `#FFF8F0` + rub `#CBC2B6` | `ui_palette.gd:70-71` |
| Svijetla mint (flash kupovine boosta) | `#E9F8F0` | `ui_popups.gd:194` |
| Mint traka / seed tile (Shop) | `#DCF5EC` | `ui_shop_v2.gd:28-29` |
| Coin tile (Shop) | `#FFE8B8` | `ui_shop_v2.gd:27` |
| Tamni well (Camp/Arena/polje) | `#22342A`, rub `#16211B` | `ui_camp.gd:24-25`, `ui_home_field.gd:27-28`, `ui_arena.gd:9-10` |
| Settings OFF track / razdjelnik | `#E3DCD3` / `#2D3436 @10 %` | `ui_settings.gd:18,16` |

### 1.3 Tinta (tekst i rubovi)

| Uloga | Hex | Izvor |
|---|---|---|
| **Primarna tinta + rub** | `#2D3436` | `ui_palette.gd:12` (OUTLINE), `ui_shop_v2.gd:15`, `ui_home_v3.gd:11`, `ui_popups.gd:9`, `ui_journal.gd:12`, `ui_settings.gd:12`, `ui_camp.gd:19`, `ui_coin_price.gd:30`, `ui_run.gd:21`, `ui_levels.gd:164`, `scripts/ui/notify_dot.gd:22` |
| Duboka tinta (ime sezone, tekst na tintu sezone) | `#1A1A14` | `ui_shop_v2.gd:16`, `ui_home_v3.gd:12`, `ui_palette.gd:10` (GOLD_INK), `ui_camp.gd:29`, `scripts/ui/week_badge.gd:11` |
| **Sekundarna tinta** | `#555C5E` | `ui_shop_v2.gd:17`, `ui_stage.gd:16`, `ui_popups.gd:10`, `ui_journal.gd:13`, `ui_settings.gd:13`, `ui_camp.gd:30`, `ui_wardrobe.gd:14`, `ui_levels.gd:158`, `ui_coin_price.gd:31` |
| Caption na rarity podlozi | `#3F4547` | `ui_journal.gd:14` |
| Disabled tekst | `#5C5C58` | `ui_journal.gd:15`, `ui_camp.gd:35` |
| Camp neaktivan tab | `#4A5153` | `ui_camp.gd:31` |
| Tekst na Camp kartici sezone | `#3D3D33` (+ `#44443A` dim) | `ui_camp.gd:32-33`, `ui_seasons.gd:47` |
| Trade disabled | `#5C6264` | `ui_camp.gd:36` |
| Stara UI tinta (legacy) | `#4A4A4A` | `ui_palette.gd:14` (UiClickButton, `scripts/ui/loot_screen.gd:111`) |
| Svijetla tinta na tamnom (broj u chipu, toast) | `#FFF8F0` | `ui_chrome.gd:16`, `ui_popups.gd:8` |
| Tekst na livadi | `#1A1A14` svijetli kit / `#FFF8F0` tamni kit | `data/seasons/seasons_kit.json` `palette.ink_field` (tablica 1.9), `ui_seasons.gd:98-101` |

### 1.4 Akcenti

| Uloga | Hex (+ rub) | Izvor |
|---|---|---|
| **Coini / cijena u coinima** | `#FFD56B`, rub `#D6A82F` | `ui_shop_v2.gd:19`, `ui_chrome.gd:14`, `ui_home_v3.gd:14`, `ui_popups.gd:16`, `ui_coin_price.gd:32`, `ui_journal.gd:20-21`, `ui_camp.gd:20-21`, `ui_home_field.gd:16-17` |
| „UI zlatna" (Upgrade ready, Camp Unlock ready, legacy gold) | `#E8C44A`, rub `#BA9D3B` | `ui_palette.gd:9`, `ui_home_field.gd:18-19`, `ui_camp.gd:22,875-876` |
| **Novac / IAP (€ lice)** | `#D4A5FF`, meko `#EAD2FF` | `ui_shop_v2.gd:21-22`, `ui_coin_price.gd:36` |
| Reklama (Ad dugme) / učitavanje | `#D4A5FF` / `#EAD2FF` | `ui_popups.gd:14-15` |
| Endless | `#D4A5FF` (rub `#AA84CC`) | `ui_levels.gd:162`, `ui_home_field.gd:22-23` |
| **Play / primarno / CTA** | `#FFB88C`, rub `#E8A374` | `ui_shop_v2.gd:23`, `ui_home_v3.gd:13`, `ui_popups.gd:13`, `ui_palette.gd:8,17` |
| **Owned / uspjeh / ✓** | `#A8E6CF`, rub `#7FC9AC` | `ui_shop_v2.gd:24`, `ui_popups.gd:17`, `ui_settings.gd:17`, `ui_palette.gd:6`, `ui_camp.gd:43` |
| Aktivan tab (Shop, footer, Ormar, Camp) | `#FFB88C`; pritisnut aktivan `#E8A374` | `ui_shop_v2.gd:18`, `ui_chrome.gd:13,125-127`, `ui_wardrobe.gd:16,304`, `ui_camp.gd:612` |
| Aktivan tab Home („Journey" / „Themes") | `#FFF8F0` / `#C2E2FA` | `scripts/ui/home_v3_tabs.gd:80` |
| „Special" (posebno za coine) | `#C2E2FA` | `scripts/ui/special_tag.gd:10` |
| Roza (pao, −N, NEW, badge) | `#FFCCD5`, rub `#E89AAA` | `ui_popups.gd:18`, `ui_chrome.gd:15`, `ui_journal.gd:22`, `ui_camp.gd:45-46` |
| Crvena tačka „novo / čeka te" | `#E8504A` (rub 4 `#2D3436`) | `scripts/ui/notify_dot.gd:21-22` |
| Shimmer tačke/taba | `#FFB88C @55 %` | `scripts/ui/notify_dot.gd:30-31` |
| Tenda Shopa | `#A8E6CF` / `#FFF8F0` pruge | `ui_shop_v2.gd:11-12` |
| Pojasevi težine (Stroll→Blitz) | `#A8E6CF`, `#FFD56B`, `#FF9F5A`, `#F27C8E`, `#B98BF0` | `ui_levels.gd:12-17` |
| Run HUD naljepnice (level / coin / seed / pause) | `#A8E6CF` / `#FFD56B` / `#CDEBC0` / `#FFCCD5` | `ui_run.gd:195-198` |

**Raritet (jedini izvor, FIX-TEL-8d):** `scripts/visual/ui_palette.gd:25-42`

| | Podloga (BG) | Rub (EDGE) | Duboka (DEEP) |
|---|---|---|---|
| 1 Common (plava) | `#B8D4F0` | `#7FA8D4` | `#3F86D1` |
| 2 Rare (ljubičasta) | `#DCC2FB` | `#A983D8` | `#8A56D6` |
| 3 Epic (zlatna) | `#FFDB80` | `#D9A73A` | `#E0A21C` |
| Zaključano | `#E4E4E0` | `#B6B6B2` | — |

Uz boju ide oblik (K10, Settings „Rarity shapes", default uključeno): tačka / romb / kristal, 30 px (24 malo), krem obrub 3 `#FFF8F0` — `ui_palette.gd:184-198, 205-219`.

### 1.5 Stanja

| Stanje | Hex | Izvor |
|---|---|---|
| Fail (status, restore fail) | `#FFCCD5` | `ui_shop_v2.gd:25`, `ui_settings.gd:22` |
| Pending / „treba coina" / „This week" | `#FFE8B8` | `ui_shop_v2.gd:26`, `ui_palette.gd:13` (PRICE_BG), `scripts/ui/need_coins_bubble.gd:21`, `scripts/ui/week_badge.gd:10` |
| Disabled / nema dovoljno coina | `#F1EAE0`, rub `#2D3436 @30–35 %` | `ui_shop_v2.gd:20,339`, `ui_popups.gd:19-20`, `ui_coin_price.gd:33,123`, `ui_wardrobe.gd:21`, `ui_home_field.gd:37-38` |
| Zaključan okvir / veo diska | `#E3D9CC` | `ui_home_v3.gd:77`, `ui_popups.gd:23`, `ui_wardrobe.gd:23` |
| Zaključana pločica | `#EFE8DE` | `ui_home_field.gd:35`, `ui_wardrobe.gd:150` |
| Camp neaktivan tab / trade disabled | `#F1EBE4` / `#EAE4DD` (rubovi `#D9D3CC`, `#C9C4BE`) | `ui_camp.gd:37-41` |
| Hold zamrznut | `#FFDCC2` | `ui_camp.gd:44` |
| Fail u Runu | `#E88B8B` | `ui_run.gd:55` |
| Fali cvijet (prsten) | `#EF5D7A` | `ui_camp.gd:990` |
| Kupovina: prsten / flash | `#FFF5D1` | `ui_coin_price.gd:37`, `ui_camp.gd:42`, `ui_arena.gd:21` |

### 1.6 Sjene (boja + alfa)

Osnovna sjena je **`#1A1A14`** = `Color(0.102, 0.102, 0.078, a)`:

| Element | Alfa | Pomak y | Izvor |
|---|---|---|---|
| Shop kartica | 22 % | 10 | `ui_shop_v2.gd:32,47` |
| Shop / coin dugme | 28 % | 8 | `ui_shop_v2.gd:33,48`, `ui_coin_price.gd:38,41` |
| Shop aktivni tab | 24 % | 6 | `ui_shop_v2.gd:365`, `scripts/ui/shop_tab_bar.gd:114` |
| Tenda Shopa | 16 % | 6 | `scripts/ui/shop_tab_bar.gd:12,104` |
| Home kartica sezone | 26 % | 12 | `ui_home_v3.gd:24,39` |
| Home dugme / strelica / tab | 28 / 24 / 22 % | 10 / 6 / 6 | `ui_home_v3.gd:25-27`, `scripts/ui/home_v3_arrow.gd:60`, `scripts/ui/home_v3_tabs.gd:81` |
| Home Play (kartica → polje) | 30 → 28 % | 10 → 8 | `ui_home_v3.gd:117-124` |
| Naljepnica polja (Gift, korpa…) | 28 % | 8 | `ui_home_field.gd:34,201-204` |
| Popup dugme / coach | 28 % | 8 | `ui_popups.gd:28,100,213` |
| Settings kartica / dugme | 22 % | 10 / 8 | `ui_settings.gd:15,38,74` |
| Need-coins oblačić | 22 % | 4 | `scripts/ui/need_coins_bubble.gd:16,22` |
| Camp kartica sezone (kit) | 22 % | 8 | `ui_seasons.gd:48-50` |

Ostale boje sjena:

| Element | Boja | Pomak / blur | Izvor |
|---|---|---|---|
| Modal panel u hubu | `#140E1A @45 %` | y 14, tvrda | `ui_popups.gd:27,41,133` |
| Modal u Runu | `#0A0E0C @55 %` | y 14, tvrda | `ui_popups.gd:29,133` |
| Run HUD naljepnica | `#2D3436 @90 %` | y 6, tvrda | `ui_run.gd:201-202,214-216` |
| Journal NEW badge | `#2D3436 @22 %` | y 3, tvrda | `ui_journal.gd:278-280` |
| Golden plaque | `#D6A82F` puna | y 5, tvrda | `ui_journal.gd:374-376` |
| Legacy CTA | `#0F1412 @40 %` | y 6, tvrda | `ui_palette.gd:157-159` |
| **Hub chrome** | `#140E1A @34 %` | y ±6, **blur 14** | `ui_chrome.gd:12,97-99` |
| **Camp sekcija / kartica sezone** | `#140E1A @34 %` | y 8, **blur 8** | `ui_camp.gd:28,471,794` |
| **Camp chip / trade bar / +N** | `#141A16 @16–30 %` | y 3–10, **blur 3–8** | `ui_camp.gd:48-49,488,494,499,504,664,782` |
| **Journal red** | `#2D3436 @12 %` | y 4, **blur 4** | `ui_journal.gd:220-222` |
| Pickup u Runu (odvojena „pluta") | `#121C16 @30 %` | elipsa 64 × 18, y 40 | `ui_run.gd:34-36` |

### 1.7 Veo i scrim

| Uloga | Boja | Izvor |
|---|---|---|
| Scrim modala/sheeta (hub i run) | `#1A161E @55 %` | `ui_popups.gd:26`, `ui_home_field.gd:42`, `ui_wardrobe.gd:29` |
| Veo preko Shop kartice | `#E3D9CC @84 %` | `ui_shop_v2.gd:30` |
| Pauza u Runu | `#16211B @82 %` | `ui_run.gd:188` |
| Overlay Arene | `#0F1412 @82 %` | `ui_arena.gd:24` |
| Disk cvijeta koji fali (Home) | `#FFF8F0 @55 %` | `ui_home_v3.gd:21` |
| „Coming soon" crtež | bijela @50 % | `ui_home_v3.gd:23` |
| Labela u pregledu Ormara | `#1A241E @84 %`, rub krem @40 % | `ui_wardrobe.gd:27-28` |
| Toast Run (mrtvo) | `#16211B @78 %` | `ui_run.gd:22` |

### 1.8 Journal — okvir albuma

| Dio | Vrijednost | Izvor |
|---|---|---|
| Plain prozor liste | rub 3 `#E3DCD3`, r 26, rect (24, 121, 1032, 1488) | `ui_journal.gd:95-98` |
| Golden prozor | rub 8 `#D6A82F`, r 30, rect (44, 158, 992, 1403) | `ui_journal.gd:92-94,144` |
| Golden okvir | edge 13 `#D6A82F` (3+7+3) + traka 7 `#FFD56B`, uvučen 12 | `ui_journal.gd:152-154,310-316` |
| Plaketa | 92 h, font 56, fill `#FFD56B`, rub 3 `#D6A82F`, r 22, sjena y 5 | `ui_journal.gd:155-156,366-377` |
| Grabber | 8 px, r 4, `#2D3436 @22 %` | `ui_journal.gd:100,128-134` |
| Kozmetički okviri (build 24) | Golden Album `#E8C44A`*; Pressed Petals traka `#F2B8C6` / edge `#B8607A` / plaketa `#F7C9D4` / papir `#FFF7EE`; Night Sky `#3B5292` / `#1B2650` / `#2F4277` / tinta plakete `#FFF3C4` / papir `#F7F4FF` | `data/cosmetics/cosmetics.json:216,228-229,243-244`; boje čita `ui_journal.gd:322-334` |

\* Za Golden Album JSON nema `edge`, pa `album_colors()` vraća `#FFD56B` / `#D6A82F` (`ui_journal.gd:323-324`) — `#E8C44A` iz JSON-a se ne vidi.

### 1.9 Boje po sezoni

| Sezona | Livada / mood (`MEADOW_GROUND`) | Stranica izbora (`palette.page`) | Tekst na livadi | Camp tint / rub |
|---|---|---|---|---|
| country_bloom | `#E6F2DB` | `#F4F9EF` | `#1A1A14` | `#E6F2DB` / `#B8C2AF` (sheet) |
| frost_orchard | `#D1E6FF` | `#EEF4FB` | `#1A1A14` | `#C5D5E8` / `#9FB4CC` |
| lantern_meadow | `#EBD6FF` | `#E9E1F5` | `#FFF8F0` (tamni kit) | `#C9B8E0` / `#A193B3` |
| amber_canopy | `#FFEBC7` | `#FBF1DE` | `#1A1A14` | `#E8C48A` / `#BA9D6E` |
| moonlit_warren | `#B8BDFF` | `#DFE1FF` | `#FFF8F0` (tamni) | `page` −7 % / −24 % |
| coral_tide | `#FFE0D6` | `#EAF7F6` | `#1A1A14` | isto |
| starfall_glade | `#DBCCFF` | `#E6E0FA` | `#FFF8F0` (tamni) | isto |
| ember_fen | `#FFC79E` | `#F7E4D8` | `#FFF8F0` (tamni) | isto |

Izvori: `scripts/visual/ui_home_field.gd:126-135` (isti `mood` je u `scripts/visual/ui_arena_v2.gd:41`); `data/seasons/seasons_kit.json:1915-1916, 3364-3365, 4844-4845, 7662-7663, 9338-9339, 10938-10939, 12666-12667, 15288-15289`; Camp `scripts/visual/ui_camp.gd:52-57, 378-409`. Tokeni kita: `seasons_kit.json:28-61` (ink `#2D3436`, cream, peach, lavender, mint, gold; `text_min` 34, `text_min_home` 38, `season_name_min` 52, `touch_min` 120, kontrast naljepnica 6,14 / tekst 4,5 / objekt 3). Pravilo za stvari pod kontrolama: L ≥ 0,46 ili L ≤ 0,036, bez mid-tonova (`seasons_kit.json:49`).

### 1.10 Ista uloga — različiti hex (za redizajn)

| Uloga | Varijante | Gdje |
|---|---|---|
| Zlatna | `#FFD56B` (coin) vs `#E8C44A` (UI gold) vs `#FFDB80` (raritet 3) | 1.4, raritet |
| „Deep ink" pod imenom `INK` | `UiHomeField.INK = #1A1A14` dok je svuda drugdje `INK = #2D3436` | `ui_home_field.gd:13` |
| Stranica | `#FBEDD7` / `#FFF8F0` / `#4E3F5A` / po sezoni / `#2A2233` | 1.1 |
| Aktivan tab | peach (+ ink rub 4 Shop, bez ruba footer, ink 3 Ormar, **peach-edge** 4 Camp), krem / `#C2E2FA` Home | 1.4, § 4.5 |
| „Novo" | crvena tačka `#E8504A`, roza pilula `#FFCCD5` (Journal), **mint** pločica (Ormar „New") | § 6 |
| Toast podloga | ink `#2D3436` (sistem), krem `#FFF8F0` (mrtvo, UiChrome), zelena `#16211B @78 %` (mrtvo, Run) | § 6 |
| Rarity u pregledu Ormara | `#E0C4FF`, `#FFE8B8` (stare) umjesto `#DCC2FB`, `#FFDB80` | `scripts/ui/item_preview.gd:27` |
| Chrome tamna | `#2A2233` (UiChrome) vs `#1A241E` (UiJournal.CHROME_DEEP, mrtvo) | `ui_journal.gd:23` |
| Isti krem `#FFF8F0` | 12+ imena: WARM_WHITE, CREAM, STICKER, DISC, PAGE_BG, RIM, NUMBER_INK… | 1.2 |

---

## 2. Fontovi

### 2.1 Fajlovi i mehanika

| Font | Gdje | Kako |
|---|---|---|
| **Nunito Variable** (jedini fajl fonta u igri, OFL) | `assets/fonts/nunito/Nunito-Variable.ttf` (+ `OFL.txt`); nema `.tres` FontVariation resursa | `UiStage.NUNITO` (`scripts/visual/ui_stage.gd:8`); težina kroz OpenType osu `wght` u runtime `FontVariation` (`ui_stage.gd:10,29-43`) |
| Godotov ugrađeni default (`ThemeDB.fallback_font`, nije Nunito) + `variation_embolden` | header broj, brojač na tabu footera, cijeli Camp (36 poziva `style_label`/`tight_font`), Arena combo i vreća | `UiChrome.heavy_font` (`ui_chrome.gd:199-208`; EMBOLDEN_700 0,25 / 800 0,5 `:66-67`), `UiCamp.tight_font` (`ui_camp.gd:429-442`, HEAVY 0,5 `:186`) |

- Visina reda kao CSS `font: W px/LH` — `spacing_top/bottom` skraćuju prirodnu visinu (`ui_stage.gd:36-40`); zato **Label s ovim fontom ne smije `clip_text`** (`ui_stage.gd:27-28`).
- Razlomljene veličine u tweenu: crta se iz najbliže veće cijele i skalira (`ui_home_v3.gd:281-292`).
- Tabularne cifre (`tnum`) za cijene i brojače: `UiHomeV3.num_font` (`ui_home_v3.gd:181,266-274`).
- Credits: „Nunito — SIL Open Font License." (`ui_settings.gd:142`).

### 2.2 Težine

Prebrojano u `scripts/`: **900 ≈ 146 poziva**, **800 ≈ 21**, **700 ≈ 10**. 900 je zadana za sve naslove, imena, dugmad, cijene, tabove, toast. 800 = podnaslovi i meta tekst (npr. Shop sub `scripts/ui/shop_card.gd:125`, „Back to" `scripts/ui/home_v3_play_button.gd:197`, verzija `scripts/ui/settings_screen.gd:201`, opis boosta `scripts/ui/popup/upgrade_card.gd:92`). 700 = statistika i tagline Journala (`scripts/ui/activity_stats_view.gd:55-189`, `scripts/ui/collection_journal.gd:466`). Nema 400–600.

### 2.3 Skala veličina (px baze, sve u upotrebi)

| Uloga | px | Izvor |
|---|---|---|
| Banner naslov (kraj runa) | 104 | `ui_popups.gd:48` |
| Najava levela | 96 | `ui_levels.gd:41` |
| Ime sezone na kartici → na polju | 80 → 56 | `ui_home_v3.gd:42,107-108` |
| Home Play kartica → polje | 76 → 64 | `ui_home_v3.gd:119,123` |
| Naslov Journala | 60 | `ui_journal.gd:33` |
| Naslov ekrana / modala / plakete | 56 (Settings, Ormar, ModalPlate, Golden plaque, Camp ime sezone, vrijednost slidera) | `ui_settings.gd:28,59`, `ui_wardrobe.gd:47`, `ui_popups.gd:46`, `ui_journal.gd:156`, `ui_camp.gd:181` |
| Run HUD brojač / level | 56 / 48 | `ui_run.gd:83-85` |
| Ime kartice Shopa | 52 | `ui_shop_v2.gd:66` |
| Cijena (kratka / duga > 7 znakova) | 52 / 44 | `ui_shop_v2.gd:67-69,181-182` |
| Coin dugme S / M / L | 44 / 52 / 56 | `ui_coin_price.gd:17-19` |
| Popup dugme / Ad dugme | 48 / 44 | `ui_popups.gd:101-102` |
| Header broj (chip) | 48 (fallback font) | `ui_chrome.gd:26` |
| Tab Home / Camp / Shop / Ormar | 46 / 46 / 44 / 40 | `ui_home_v3.gd:35`, `ui_camp.gd:171`, `ui_shop_v2.gd:70`, `ui_wardrobe.gd:64` |
| Labela reda Settings, naslov sekcije, toast, coach | 44 | `ui_settings.gd:34,42`, `ui_popups.gd:82,85` |
| Ime reda Journala | 44 | `ui_journal.gd:52` |
| Podnaslov Ormara, ime sezone u Journalu | 40 | `ui_wardrobe.gd:48`, `ui_journal.gd:45` |
| Caption Journala, ime karte Ormara/Campa | 38 | `ui_journal.gd:53`, `ui_wardrobe.gd:74`, `ui_camp.gd:165` |
| Shop sub, Settings sub, Lock pill | 36 / 36 / 38 | `ui_shop_v2.gd:71`, `ui_settings.gd:43`, `ui_chrome.gd:57` |
| Status pilula, need-coins, tier label | 34 | `ui_shop_v2.gd:72`, `scripts/ui/need_coins_bubble.gd:13`, `ui_journal.gd:84` |
| **Ispod minimuma 34** | NEW badge 30, „Free/Special" ispod imena 30, Special S/M 26/32, brojač footera 26, Endless HUD 28/26, level path 24, main menu 30/32, opis boosta 30 | `ui_journal.gd:76`, `ui_wardrobe.gd:126`, `scripts/ui/special_tag.gd:14-15`, `ui_chrome.gd:50`, `ui_levels.gd:139-143`, `scripts/ui/level_path_view.gd:1142`, `scripts/ui/main_menu.gd:164,587`, `scripts/ui/popup/upgrade_card.gd:92` |

Pravila minimuma: tekst ≥ 34 (`ui_popups.gd:36`, `ui_wardrobe.gd:84`, `seasons_kit.json:39`), na Home polju ≥ 38 i broj ≥ 44 (`ui_home_field.gd:54-55`), ime sezone ≥ 52 (`seasons_kit.json:41`).

**Legacy skala (praktično mrtva):** `UiTypography` 42 / 28 / 24 / 22 / 18 / 32 / 22 (`scripts/ui/ui_typography.gd:6-12`) + `UiReadability` +2 px (`scripts/ui/ui_readability.gd:7,10-13`). Koristi je samo `UiClickButton` (default 32 → 34, `scripts/ui/ui_click_button.gd:21,226`) i helperi `UiTextLayout` koje niko ne zove osim `ellipsize` / `header_chip_count`.

### 2.4 Razmak, obrub i sjena teksta

- **Tracking:** samo ime sezone −0,015 em (kartica) → −0,01 em (polje) (`ui_home_v3.gd:109-110`, `scripts/ui/season_stage.gd:641`). `NEW_BADGE_SPACING 2` i `LOCK_GLYPH_SPACING 2` su definisani, ali se ne koriste (`ui_journal.gd:77`, `ui_chrome.gd:58`).
- **Obrub teksta (outline):** samo leteći brojevi/poruke — `POP_STROKE 10` ink (`ui_popups.gd:94,457-469`; `scripts/ui/popup/float_pop.gd:70`), seed ime 8, Camp „+N" (`scripts/camp/camp_trade_bar.gd:65-66`), combo oznaka u Areni 8 (`ui_arena_v2.gd:28`), Pip „Zzz" 6 (`ui_seasons.gd:27`). Popuna: coin `#FFD56B`, trošak `#FFCCD5` (`ui_popups.gd:260-261`).
- **Sjena teksta:** nema (nijedan `font_shadow` u kodu).

---

## 3. Zaobljenja, rubovi, sjene

### 3.1 Pravilo „ravne boje, jedna tvrda sjena"

Zapisano u zaglavljima: `ui_shop_v2.gd:6` („Ravne boje, jedna tvrda sjena (shadow_size 1 + offset), bez blura/glowa/gradijenata."), `ui_popups.gd:4`, `ui_coin_price.gd:8`. Model:

- **Ispuna:** jedna puna boja, bez gradijenta (gradijenti postoje samo u svijetu: `scripts/run/reward_bush.gd`, `scripts/ui/season_field_flower.gd`).
- **Rub:** puna tinta `#2D3436`, 3 ili 4 px.
- **Sjena:** ista forma pomjerena **samo nadolje** (`0 Y 0`), bez blura. Dva načina:
  1. `StyleBoxFlat.shadow_size = 1` + `shadow_offset (0, y)` — `UiShopV2.hard_shadow` (`ui_shop_v2.gd:318-322`, „1 = tvrda sjena (0 je ne crta)"), `UiPopups._hard_shadow` (`ui_popups.gd:123-127`), `UiHomeField.sticker` (`ui_home_field.gd:197-205`), `UiRun.sticker_style` (`ui_run.gd:206-217`), `UiSettings.box` (`ui_settings.gd:178-181`);
  2. posebna kutija boje sjene nacrtana ispod (piksel-tačno) — `UiHomeV3.draw_panel` (`ui_home_v3.gd:296-306`), `UiCoinPrice.draw` (`ui_coin_price.gd:121-122`), Shop kartica (`scripts/ui/shop_card.gd:104`).
- **Glow:** nema; jedina prozirnost u Shopu je prsten kupovine 1 → 0 (`ui_coin_price.gd:9,160-162`).

**Ko poštuje:** Shop, Popups (modal, sheet, coach, toast, dugmad), coin dugme, Home v3 (kartica, tabovi, strelice, Play), Home polje (naljepnice), Ormar, Settings, Run HUD naljepnice, Camp kartica sezone s kitom (`ui_seasons.gd:48`, „jedna tvrda sjena 0 8 0 (pravilo §8)").
**Ko ne poštuje:** hub chrome (blur 14, `ui_chrome.gd:98`), cijeli Camp (blur 3–8; komentar „sjene imaju mali blur" `ui_camp.gd:13`), redovi Journala (blur 4, `ui_journal.gd:221`), legacy `UiPalette` (rub 2 @14 %, hover/pressed zatamnjenje — `UiClickButton`), mrtvi `UiChrome.toast_style` (blur 4) i `UiJournal.album_page_style` (blur 8).

### 3.2 Debljine ruba

| Rub | Gdje | Izvor |
|---|---|---|
| **4 ink** | Shop kartica + dugme + aktivni tab, coin dugme, modal, popup dugme, ModalPlate, sheet (gore), coach, Settings kartica + dugme, Home kartica + Play (kartica), strelica, Run naljepnica, NotifyDot prsten | `ui_shop_v2.gd:46`, `ui_coin_price.gd:40`, `ui_popups.gd:40,63,77,99`, `ui_settings.gd:37`, `ui_home_v3.gd:38,118`, `ui_run.gd:200`, `scripts/ui/notify_dot.gd:18` |
| **3 ink** | naljepnice Home polja, Play na polju, Home tabovi, Ormar (tab, kartica, stage, New, Free), toast (krem rub), status pilula, Special tag, need-coins, Journal NEW, reward chip, stampovi | `ui_home_field.gd:198`, `ui_home_v3.gd:122`, `home_v3_tabs.gd:81`, `ui_wardrobe.gd:53,304,314,330`, `ui_popups.gd:149-155,230`, `special_tag.gd:11`, `need_coins_bubble.gd:15`, `ui_journal.gd:274` |
| 5 / 6 | Banner kraja runa 5; izabrana pločica korpe 6; izabran Camp chip 5 (peach) | `ui_popups.gd:395`, `ui_popups.gd:182`, `ui_camp.gd:149,486` |
| 2–3 prozirna tinta ili „20 % tamnija" boja | hub chrome (krem @55 %, gold @85 % zaključano), chip (krem @14 %), footer tab (ink @14 %), Camp (ink @16–18 %, PEACH_EDGE, MINT_EDGE, GOLD_EDGE), Journal red (rarity edge 3), legacy (ink @14 %) | `ui_chrome.gd:20,89-91,108-109,121-122`, `ui_camp.gd:467-469,613,650,660`, `ui_journal.gd:213-214`, `ui_palette.gd:140-142` |

Dvije filozofije ruba žive paralelno: **(a) „naljepnica"** — tamni ink rub na svemu (novi ekrani, `ui_home_field.gd:30-31`: rub drži ≥ 6,14:1 na svih 8 sezona), i **(b) „rub = ispuna 20 % tamnija"** iz [[art-direction]] (PEACH_EDGE, GOLD_EDGE, MINT_EDGE, rarity edge — Camp, Journal redovi, legacy).

**Pravilo dvostrukog ruba** (ink izvana + svijetla traka unutra): sjeme u Areni (`ui_arena_v2.gd:9-12`), Merge Hint (ink 18 + traka 10, `ui_shop_v2.gd:93-94,288-301`), rep coach oblačića (ink 52 × 32 + krem 36 × 24, `ui_popups.gd:80-81,218-227`), rep need-coins oblačića (`need_coins_bubble.gd:113-123`), skin Pipa (L tijela ≥ L `#A8E6CF`, `ui_wardrobe.gd:262-264`).

### 3.3 Radijusi po komponenti

| Komponenta | r | Izvor |
|---|---|---|
| Home kartica sezone, modal | 48 | `ui_home_v3.gd:37`, `ui_popups.gd:39` |
| Shop kartica, Settings kartica, sheet (gornji uglovi), tray, popup dugme, premium rim | 36 | `ui_shop_v2.gd:43`, `ui_settings.gd:36`, `ui_popups.gd:50,62,98`, `ui_home_v3.gd:74` |
| Field pločica (Gift/korpa/Upgrades/Ormar), Play sticker (mrtvo), coach, seed/upgrade kartica | 32 | `ui_home_field.gd:62,238`, `ui_popups.gd:76,182-194` |
| Golden prozor Journala | 30 | `ui_journal.gd:94` |
| Ormar kartica/stage/dugmad, Seasons/Endless sticker, Shop status | 28 | `ui_wardrobe.gd:52,71,346`, `ui_home_field.gd:235,241`, `ui_shop_v2.gd:370` |
| Journal red, plain prozor, rarity okvir sjemena, Camp sekcija (CTA) | 26 | `ui_journal.gd:97,215`, `ui_popups.gd:190`, `ui_palette.gd:22` |
| Ormar tab, picker red, Shop preview | 24 | `ui_wardrobe.gd:59`, `ui_home_field.gd:268`, `ui_shop_v2.gd:44` |
| Golden plaque | 22 | `ui_journal.gd:371` |
| Hub chrome (chip, footer tab, settings tile), Camp chip/tab/trade | 20 | `ui_chrome.gd:60`, `ui_palette.gd:20` |
| Ikona-pločica u naljepnici, label chip | 18 | `ui_home_field.gd:217`, `ui_wardrobe.gd:287,299` |
| Ormar „New" | 16 | `ui_wardrobe.gd:330` |
| Legacy dugme | 12 | `ui_palette.gd:19` |
| **Pilula (h / 2)** | Shop dugme i tab 60 (h 120), coin dugme h/2, Settings dugme 60, Home Play h/2 (90 → 70), Home tab 54 / staza 62, toast 50, ModalPlate 56, need-coins 32, status 28, Special h/2, Journal NEW 23, Free 22, Run naljepnica 34 (h 128 — nije pilula) | `ui_shop_v2.gd:45`, `ui_coin_price.gd:118`, `ui_settings.gd:73`, `home_v3_play_button.gd:158`, `home_v3_tabs.gd:75,81`, `ui_popups.gd:143,230`, `need_coins_bubble.gd:12`, `special_tag.gd:43`, `ui_journal.gd:275`, `ui_wardrobe.gd:335`, `ui_run.gd:199` |

---

## 4. Dugmad

### 4.1 ShopBuyButton + UiCoinPrice (Shop, Home kartica teme, Camp)

Osnova: h 120, min w 280, r 60, rub 4 ink, sjena `#1A1A14 @28 %` y 8 (`ui_shop_v2.gd:45-48,64-65`; `scripts/ui/shop_buy_button.gd:4-8`). U v1 (bez IAP) dugme ima `size_key` i crta ga `UiCoinPrice` fiksne širine: **S 300 × 120** (font 44, coin 48), **M 320 × 120** (52 / 56), **L 360 × 132** (56 / 64) (`ui_coin_price.gd:16-20`).

| Stanje | Ispuna | Tinta | Sjena | Sadržaj | Izvor |
|---|---|---|---|---|---|
| `coins.buy` | `#FFD56B` | `#2D3436` | y 8 | coin + cijena (tnum) | `ui_shop_v2.gd:334-335`, `ui_coin_price.gd:80-81` |
| `coins.confirm` | **`#2D3436`** (obrnuto) | `#FFD56B` | y 8 | ✓ `check_confirm.svg` + cijena + zlatna traka 8 px koja se skuplja 3 s | `ui_shop_v2.gd:336-337,356`, `ui_coin_price.gd:84-85,134-140` |
| `coins.short` | `#F1EAE0`, rub ink @35 % | `#555C5E` | nema, spušteno 8 | coin @55 %, tap = drhtaj | `ui_shop_v2.gd:338-339`, `ui_coin_price.gd:104-106,123` |
| `money.buy` / `money.busy` / `money.dim` | `#D4A5FF` / `#EAD2FF` / `#EAD2FF` (rub @30 %) | ink / ink / `#555C5E` | y 8 / ravno | € cijena; busy = 3 tačke (jedini loop, 0,9 s) | `ui_shop_v2.gd:340-345`, `shop_buy_button.gd:271-277` |
| `play` | `#FFB88C` | ink | y 8 | ▶ + „Play" | `ui_shop_v2.gd:346-347`, `ui_coin_price.gd:148-156` |
| `owned` / `buying` | `#A8E6CF` | ink | nema, spušteno 8 | ✓ `check_ink.svg` + „Yours/Wearing" (≤ 48) | `ui_shop_v2.gd:348-349`, `ui_coin_price.gd:86-87,141-147` |

Pritisak: lice +4 px, sjena ostaje na 8 → vidi se 4 (`ui_coin_price.gd:120`, `shop_buy_button.gd:186,245`). Promjena stanja: pop 1 → 1,06 → 1 za 0,22 s (TRANS_BACK, `shop_buy_button.gd:195-205`). Short: drhtaj −12 / 12 / −8 / 8 / 0 za 0,32 s + zvuk `ui_denied` (`shop_buy_button.gd:147-170`). Kupovina: mint „✓ Yours" + prsten `#FFF5D1` (12 px, 0,3 → 1,6 h) 0,42 s, ukupno 0,6 s (`ui_coin_price.gd:48-55`).

### 4.2 PopupButton / AdButton (`scripts/ui/popup/popup_button.gd`)

h 132 (reklama uvijek 120), r 36, rub 4, sjena y 8 `#1A1A14 @28 %`, tekst 48/900 (reklama 44), gap 16, ikona 56, video oznaka 64 × 48, disk 72 / ikona 46 (`popup_button.gd:4-19`; `ui_popups.gd:96-102`).

| kind | Ispuna | Sjena | Izvor |
|---|---|---|---|
| primary | `#FFB88C` | y 8 | `ui_popups.gd:241` |
| secondary (default) | `#FFFFFF` | y 8 | `ui_popups.gd:246` |
| ad | `#D4A5FF` | y 8 | `ui_popups.gd:242` |
| disabled | `#F1EAE0`, rub ink @30 %, tinta `#555C5E` | — | `ui_popups.gd:243,257` |
| loading | `#EAD2FF` + 3 tačke (0,9 s) | — | `ui_popups.gd:244`, `popup_button.gd:251-255` |
| done | `#A8E6CF` + ✓ | — | `ui_popups.gd:245` |
| tone epic / gold (boost) | rarity BG 2 / 3, blijedo +55 % bijele | — | `popup_button.gd:24-27,114-120` |

Pritisak: lice **+6 px**, sjena 8 → **2** (`popup_button.gd:185-197`, `ui_popups.gd:248-251`). „Fali" pilula iza teksta: `#FFCCD5`, r 24 (`popup_button.gd:258-262`).

### 4.3 Home Play (`scripts/ui/home_v3_play_button.gd`)

Jedan objekat koji interpolira kartica → polje: **520 × 180, rub 4, sjena y 10 @30 %, tekst 76** → **432 × 140, rub 3, sjena y 8 @28 %, tekst 64**; ▶ trougao 48 × 30 → 42 × 26 (`ui_home_v3.gd:117-124`). Pilula (r = h/2), peach `#FFB88C`, ink tekst + ▶ (`home_v3_play_button.gd:156-180`). Pritisak: lice dolje min(4, sjena/2), sjena se smanji isto toliko (`:152-155`). Mod „Back to <sezona>": blaga nijansa livade (krem 45–90 %, L ≥ 0,62), chevron ‹, „Back to" 34/800 @78 % + ime 56 → 44/900 (`:54-75,183-198`; `ui_home_v3.gd:127-135`).

### 4.4 Naljepnice Home polja (`UiHomeField.sticker`)

Krem `#FFF8F0`, rub 3 ink, sjena y 8 @28 %; pritisnuto = sjena y **2**, lice se ne pomjera (`ui_home_field.gd:196-210`; `scripts/ui/field_goals_button.gd:85-89`). Pločica 180 × 180, r 32, ikona-pločica 84 (r 18, rub 3) (`ui_home_field.gd:61-63,216-217`). Seasons dugme 236 × 124 r 28 krem, Endless 236 × 124 r 28 lavanda (zaključano krem + prsten napretka), Play 432 × 140 (`ui_home_field.gd:80-84,234-241`; `ui_levels.gd:116-123`).

### 4.5 Hub i tabovi

| Komponenta | Mjere / stanja | Pritisak | Izvor |
|---|---|---|---|
| Footer tab (`HubTab`) | slot 216 × 141 = hit; tile 184 × 108, top 20, r 20; aktivan: peach tile + ikona u boji 72 (lift −2) + indikator 72 × 8 (top 6); neaktivan: prozirno + krem linijska ikona 64 @82 %; pritisnut aktivan `#E8A374`, pritisnut neaktivan krem @12 % | scale 0,96 (samo neaktivan) | `scripts/ui/hub_tab.gd:9,96-117`, `ui_chrome.gd:39-48,117-134` |
| Settings tile (`HubIconButton`) | tile 100 × 100 u hit-zoni 124 × 140, krem @10 % (pritisnut @18 %), rub krem @38 %, ikona 56; zaključan 60 % | scale 0,96 | `scripts/ui/hub_icon_button.gd:6-8,32-38`, `ui_chrome.gd:27-32,138-144` |
| Shop tenda + tabovi | 1080 × 172; 18 pruga 60 × 160, dno r 30, ink obrub 4, sjena 6 @16 %; tabovi 3 × 336 × 120 (v1) / 4 × 249 × 120 (IAP), razmak 12, bijeli rub 3; aktivni = peach klizač rub 4 + sjena 6, klizi 0,2 s cubic-out; labela 44/900 | scale 0,97 | `scripts/ui/shop_tab_bar.gd:1-145`, `ui_shop_v2.gd:50-62,153-163,363-366` |
| Home tabovi (Journey / Themes) | staza 1032 × 124 r 62 ink @10 %; tab 508 × 108 r 54, izabran krem / `#C2E2FA`, rub 3, sjena 6 @22 %; ikona 56, labela 46 | — (okida na puštanje) | `scripts/ui/home_v3_tabs.gd:4-8,74-90`, `ui_home_v3.gd:31-35` |
| Ormar tabovi | h 120, r 24, pad 28, ikona 56, font 40; aktivan peach rub 3 ink, neaktivan bijeli rub ink @18 % | scale 0,97 / 80 ms | `ui_wardrobe.gd:58-65,303-304`, `scripts/ui/wardrobe_pressable.gd:16-17,87-92` |
| Camp tabovi | h 120, r 20; aktivan peach rub 4 `#E8A374`, neaktivan `#F1EBE4` rub 2 `#D9D3CC` | — | `ui_camp.gd:75,609-623` |

### 4.6 Ostala dugmad

- **Ormar:** „More in Shop" bijelo r 28 rub 3, sjena y 6 → 2; „Close" krem r 28 rub 3, pritisnut `#F1EAE0`, h 132 (`ui_wardrobe.gd:80-81,345-354`).
- **Settings:** dugme h 120 r 60 rub 4, sjena y 8; Restore stanja bijelo / `#EAD2FF` / `#A8E6CF` / `#FFCCD5`; toggle 168 × 96, knob 76, ON `#A8E6CF` / OFF `#E3DCD3`, 0,15 s; slider 672, track 32 r 16, palac 76 (`ui_settings.gd:49-79,191-196`).
- **Camp:** Trade peach rub 3 `#E8A374` r 20 (hold `#E8A374`, stop `#FFDCC2`, warn `#FFCCD5`, disabled `#EAE4DD`); Unlock zlatna `#E8C44A` rub `#BA9D3B` / `#FFD56B` / krem @55 %; „Merge" prečica mint rub `#7FC9AC` (`ui_camp.gd:647-689,832-846`).
- **Upgrade (polje — mrtvo, zamijenio UiPopups):** ready `#E8C44A` sjena 6, maxed mint, blocked `#F1EAE0` (`ui_home_field.gd:291-302`).
- **Legacy `UiClickButton`** (PanelContainer; `scenes/main_menu.tscn`, `scenes/camp/camp_scene.tscn`, `scenes/ui/collection_journal.tscn`): varijante secondary (mint) / primary (peach) / accent (lavanda) / subtle (krem) / gold / price / cta; r 12 (cta 26), rub 2 ink @14 % (gold @25 %), hover +5–7 %, pressed −6–7 % tamnije, tekst `#4A4A4A`, Kenney ikone 32; disabled alfa 0,45 (ghost 0,6) (`ui_palette.gd:119-160`, `scripts/ui/ui_click_button.gd:137-155,244-253`).
- **Pill linkovi:** „Back to…" (§ 4.3), Pip/Mochi pilule 196 × 80 u Ormaru (aktivna kao tab, `ui_wardrobe.gd:131-141`), Lock pill „Round in progress" ink r 32 rub 3 krem, h 64, 36 px iznad footera, ikona 34, font 38 (`ui_popups.gd:235-236`, `ui_chrome.gd:54-57`, `scripts/meta/meta_hub_controller.gd:208-220`).

### 4.7 Dodir i pritisak

- Svako hub dugme nasljeđuje `HubPressable`: touch klikne **na pritisak**, miš na otpuštanje; u skrolu tap **na puštanje**, povlačenje > TAP_SLOP otkazuje (`scripts/ui/hub_pressable.gd:56-101`). Home Play i Home tabovi okidaju na puštanje (`home_v3_play_button.gd:101-125`).
- Minimalna dodirna zona 120 (`ui_popups.gd:35`, `ui_home_field.gd:53`, `seasons_kit.json:42`).
- Zvukovi: `ui_tap`, `ui_tab`, `ui_play`, `ui_back`, `ui_denied`, `ui_toast` (`hub_pressable.gd:11`, `shop_buy_button.gd:176-182`, `home_v3_play_button.gd:124`).

### 4.8 Pokret (UiMotion i tajminzi)

`scripts/visual/ui_motion.gd` je jedino mjesto za Reduce motion (`:4-14`): trajanja × 0,55 (min 0,06) (`:17-18,30-33`), pop počinje od 1 (`:37-38`), vrh odskoka 1 (`:42-43`), BACK/ELASTIC/BOUNCE/SPRING → CUBIC (`:47-52`), tresenje 0 (`:56-57`), bez konfeta/iskri (`:61-62`), bez petlji u mirovanju (`:66-67`), leti 1 komad (`:71-72`). Vlasnik ima Reduce motion **uključen**.

| Animacija | Vrijednost | Izvor |
|---|---|---|
| Modal ulaz / izlaz | 0,22 s (scale 0,9 → 1, BACK out) / 0,16 s (1 → 0,96, cubic in) | `ui_popups.gd:105,264-271,524-529` |
| Sheet ulaz / izlaz | 0,32 / 0,28 s cubic; 2 „topla" frejma, korak ≤ 1/30 s | `ui_popups.gd:105`, `scripts/ui/sheet_slide.gd:14-15,61-78` |
| Coach / Toast | 0,18 (0,85 → 1 BACK) / ulaz 0,18 (y +24) izlaz 0,16 | `ui_popups.gd:106,280-296` |
| Reward chipovi | 0,24 s, stagger 0,09, 0,6 → 1 BACK | `ui_popups.gd:107,299-312` |
| Leteći broj | dizanje 0,42 / trošak 0,6 | `ui_popups.gd:108` |
| Shop | T_PRESS 0,08 (definisan, **ne koristi se** — pritisak je trenutan), pop 0,22, drhtaj 0,32, potvrda 3,0, coin pop 0,7, toast 1,6, tab 0,2, busy tačke 0,9 | `ui_shop_v2.gd:61,83-89` |
| Home v3 | otvaranje 0,56 / zatvaranje 0,44 (ease in-out cubic), swap 0,22, snap 0,18, toast 1,4 | `ui_home_v3.gd:159-179,204-206` |
| Ormar | pritisak 0,08 (scale 0,97), otvaranje 0,32, zatvaranje 0,28, toast 2,6, Pip skok 1,12 / 1,18 | `ui_wardrobe.gd:88-105` |
| Settings | ulaz 0,24 / izlaz 0,20, toggle 0,15, pritisak 0,08, rezultat 1,06 / 0,22 | `ui_settings.gd:45-46,67,75-77` |
| NotifyDot | „diše" 1 → 1,12 → 1 svakih 1,6 s; peach pojas 0,6 s svake 3 s (shader, 0 CPU) | `scripts/ui/notify_dot.gd:23-31` |
| Need-coins | ulaz 0,15 s (0,9 → 1 BACK), živi 1,6 s | `scripts/ui/need_coins_bubble.gd:23-24,81-85` |

---

## 5. Ikone

### 5.1 Gdje žive

| Folder | Sadržaj | Učitava |
|---|---|---|
| `assets/ui/chrome/` (27 SVG) | `tab_{shop,journal,home,camp,arena}` + `_light`; `icon_coin`, `icon_seed`, `icon_flower`, `icon_lock`, `icon_lock_ink`, `icon_settings`, `icon_settings_light`, `icon_sound`, `icon_sound_off`, `icon_special`, `icon_video`, `icon_half`, `icon_chevron`, `icon_close_light`, `icon_external`, `check_confirm`, `check_ink` | `UiAssets.get_chrome_icon` (`scripts/visual/ui_assets.gd:39-41`) |
| `assets/ui/arena/` | `icon_auto_merge`, `icon_check`, `icon_crystal`, `icon_target` | `get_arena_icon` (`:44-45`) |
| `assets/ui/camp/` | `icon_hold_stop`, `icon_merge_arrow`, `icon_mergeable`, `icon_reserved` | `get_camp_icon` (`:49-50`) |
| `assets/ui/run/` | `icon_basket`, `icon_pause` | `get_run_icon` (`:54-55`) |
| `assets/ui/wardrobe/` | `icon_wardrobe`, `icon_shop_ink`, `slot_pip`, `slot_meadow`, `slot_album`, `slot_generic` | `UiWardrobe.icon` (`ui_wardrobe.gd:144-163`) |
| `assets/ui/album/`, `assets/ui/home/` | `orn_petals`, `orn_stars`; `meadow_wreath.svg`, `flowers/` placeholderi | — |
| `assets/ui/kenney/` (6 PNG, legacy) | `icon_settings/wallet/retry/home/revive/double.png` | `get_kenney_icon` (`:15-22,31-35`), samo `UiClickButton` |
| `assets/ui/icon_play.png` (Figma) | ▶ za legacy dugme | `get_play_icon` (`:6,27-28`) |
| Drugo | `assets/levels_endless/{bands,chest,endless,finish,fx,obstacles}` (`ui_levels.gd:8`), `assets/home/daily_chest_*.svg`, `assets/pip/hud/pip_hud_*.svg` (glave Pipa za HUD), `assets/pickups/coin.png` / `seed.png` (rezerva), `assets/branding/` | — |

Rezolucija za sve: `UiPopups.icon()` (`ui_popups.gd:401-408`).

### 5.2 Stil

- **viewBox 128 × 128**, **ink obris `#2D3436` debljine 7**, `stroke-linejoin/linecap="round"`, pastelna puna ispuna iz palete (mint `#A8E6CF`, krem `#FFF8F0`, peach-edge `#E8A374`, gold `#FFD56B`, roza `#FFCCD5`), mali krem odsjaj (elipsa `#FFF3D0`) — npr. `assets/ui/chrome/tab_home.svg`, `icon_seed.svg`, `icon_flower.svg`, `assets/ui/wardrobe/slot_pip.svg`.
- `icon_coin.svg`: dva diska — tamniji `#D6A82F` pomjeren **+8 px dolje** (tvrda sjena u samoj ikoni), lice `#FFD56B`, unutrašnji krug `#FFE8B8` rub `#D6A82F`.
- **`_light` varijante** (neaktivan tab na tamnom chromeu): samo krem `#FFF8F0` linije 7 px, bez ispune (`tab_home_light.svg`). Pravilo: kod mijenja samo `modulate.a`, nikad RGB (`ui_chrome.gd:71`, `hub_tab.gd:115-116`).
- Izuzeci: `icon_pause` i `icon_crystal` su pune ink silhuete; `icon_lock` je puna zlatna `#E8C44A` bez ink obrisa (postoji i `icon_lock_ink`); `icon_special` je 48 × 48 sa obrisom 3,5.
- SVG-ovi nose C2PA `<metadata>` blok (izvor: Claude Design).

### 5.3 Veličine u upotrebi (px)

| Gdje | px | Izvor |
|---|---|---|
| Footer tab aktivan / neaktivan | 72 / 64 | `ui_chrome.gd:43-44` |
| Valuta u header chipu | 64 | `ui_chrome.gd:22` |
| Coin dugme S / M / L | 48 / 56 / 64 | `ui_coin_price.gd:17-19` |
| Coin u ShopBuyButton (legacy put) | 60 | `shop_buy_button.gd:15` |
| Settings tile, popup dugme, Home tab, Ormar tab | 56 | `ui_chrome.gd:32`, `popup_button.gd:11`, `ui_home_v3.gd:34`, `ui_wardrobe.gd:61` |
| Ikona-pločica naljepnice / Ormar glyph | 84 / 66 | `ui_home_field.gd:63`, `ui_wardrobe.gd:35-36` |
| Run HUD chip / pauza | 52 / 60 | `ui_run.gd:77-78` |
| Toast disk / ikona | 60 / 40 | `ui_popups.gd:86`, `scripts/ui/popup/popup_toast.gd:12` |
| Katanac (lock pill, Journal sezona) | 34 | `ui_chrome.gd:56`, `ui_journal.gd:47` |
| Special zvjezdica L / M / S | 36 / 32 / 26 | `special_tag.gd:13-15` |
| Kenney legacy dugme / HUD | 32 / 24 | `ui_assets.gd:12-13` |

---

## 6. Komponente koje se ponavljaju

| Komponenta | Recept | Izvor |
|---|---|---|
| **Kartica (Shop)** | bijela / „tvoje" `#FFF6D6`, r 36, rub 4 ink, sjena y 10 @22 %, padding 20, širina 1032, ime 52/900 + sub 36/800, dugme desno u redu 120 | `ui_shop_v2.gd:13-14,40-47`, `scripts/ui/shop_card.gd:4-6,14-17,104` |
| Kartica (Settings) | bijela r 36 rub 4 sjena 10; Dev = `#F1EAE0` bez sjene | `ui_settings.gd:36-39,187-188` |
| Kartica (Ormar) 240 × 272 | bijela rub 3 ink @18 % / nošena `#FFF6D6` rub 4 ink / „none" `#F1EAE0`; r 28, pregled 210 × 150 r 18 (`#16211B`) | `ui_wardrobe.gd:68-79,307-322` |
| Red Journala 200 h | rarity BG + rarity edge 3, r 26, sjena blur 4 | `ui_journal.gd:39,206-223` |
| **Status pilula** | h 56, r 28, rub 3, pad 22, 34/900; Fail `#FFCCD5`, Pending `#FFE8B8` | `ui_shop_v2.gd:72,249-261`, `scripts/ui/shop_card.gd:17,128-131` (crta je kartica, ne `status_style`) |
| **NEW badge (Journal)** | pilula 46 h, `#FFCCD5`, rub 3 ink, sjena y 3 @22 %, 30/900, offset (28, −18) | `ui_journal.gd:74-78,266-281` |
| „New" (Ormar) | `#A8E6CF` r 16 rub 3, h 52, 34/900 | `ui_wardrobe.gd:78,329-330` |
| „Free" (Ormar) | mint pilula 44 h rub 3, 30 px | `ui_wardrobe.gd:121-128,333-335` |
| **Special tag** | `#C2E2FA`, rub 3 ink, bez sjene, pilula; L 60 / M 52 / S 44 h; zvjezdica `icon_special` | `scripts/ui/special_tag.gd:4-16,40-50` |
| **NotifyDot** | Ø 36, `#E8504A`, prsten 4 `#2D3436`, gore desno +10 / −10, diše + peach pojas | `scripts/ui/notify_dot.gd:4-35` |
| Brojač na tabu (Journal) | Ø 44 pilula boje tačke, rub 4, 26 px (fallback font) krem, max „9+" | `ui_chrome.gd:49-53,155-166`, `hub_tab.gd:10,146-147,190` |
| „This week" naljepnica | `#FFE8B8`, ink `#1A1A14`, rub 3, pad 14 | `scripts/ui/week_badge.gd:8-13` |
| **Toast (sistem)** | ink `#2D3436` pilula h 100 r 50, krem rub 3 @90 %, 44/900 krem, opcioni disk 60 (krem / ✓ mint / katanac zlatna), bez sjene, max 2 (korak 116), y 167 / 1253 / 1393 | `scripts/ui/popup/popup_toast.gd:4-12,107-129`, `ui_popups.gd:84-91,229-233` |
| **Bottom sheet** | krem, gornji uglovi r 36, gornji rub 4 ink, ručka 120 × 12 ink @28 %, zatvaranje povlačenjem 160 px, visine 1326 (korpa, Ormar) / 1486 (Upgrades), scrim @55 % | `ui_popups.gd:60-65,167-176`, `ui_wardrobe.gd:42-45` |
| **Modal** | scrim `#1A161E @55 %` + krem panel 984 w, r 48, rub 4, sjena y 14 (`#140E1A @45 %` / run `@55 %`), padding 92/48/48/48, gap 36; **ModalPlate** h 112 pilula na gornjem rubu (pola iznad, lift 52), naslov 56/900, ton: reward `#FFD56B` · success `#A8E6CF` · fail `#FFCCD5` · endless `#D4A5FF` · decision `#FFF6D6` | `scripts/ui/popup/popup_modal.gd:4-13`, `ui_popups.gd:38-46,132-143` |
| Banner (kraj runa) | h 180, naslov 104, rub 5, sjena 12, y 640 | `ui_popups.gd:47-48,395-397` |
| Coach oblačić | krem r 32 rub 4, sjena 8, pad 34/26, max w 760, rep 52 × 32 / 36 × 24, 44 px | `ui_popups.gd:76-82,212-227` |
| Reward chip / tray | chip h 132 pilula bijela rub 3, art disk 92 (rarity boja), broj 56, „was" 40; tray `#FFF6D6` r 36 rub 3 ink @18 % | `ui_popups.gd:50-58,145-162` |
| **Need-coins oblačić** | `#FFE8B8`, h 64, r 32, rub 3 ink, sjena y 4 @22 %, 34/900 tnum, rep 28 × 14 ka sredini dugmeta, iznad i desno poravnat (u Campu ispod), 1,6 s; Shop, Home, Camp | `scripts/ui/need_coins_bubble.gd:4-24,106-128`, tekst `ui_shop_v2.gd:125,220-221` |
| **Header coin chip** | well `#1F1926`, r 20, rub 2 krem @14 %, h 100, ikona 64 (boju nosi ikona), gap 10, pad 14 / 18, broj 48 heavy krem `#FFF8F0` desno (16,3:1), format „999,999" / „1.2M" | `ui_chrome.gd:10-11,21-26,104-114,211-223`, `scripts/ui/ui_text_layout.gd:93-103` |
| Shop tab bar (tenda) | vidi § 4.5 | `scripts/ui/shop_tab_bar.gd` |
| Footer (`HubTab`) | vidi § 4.5 | `scripts/ui/hub_tab.gd` |
| Rarity okvir crteža | rarity BG + rarity edge (ili ink) 3–4, r po veličini | `ui_palette.gd:76-84` |
| Segment nivoa | mint pilula rub 3 / prazno ink @16 % | `ui_popups.gd:201-204` |
| Run HUD naljepnica | boja + rub 4 ink + sjena ink @90 % y 6 + bijeli sjaj @35 % (traka 14 h, r 7) | `ui_run.gd:192-229` |

---

## 7. Hub chrome i safe area

| Mjera | Vrijednost | Izvor |
|---|---|---|
| Header | **143** = hit-zona Settings 140 + donji rub 3 (nema konstante „143" u UiChrome) | `scenes/meta/meta_hub.tscn:118-119`, `ui_chrome.gd:18,20,28-29` |
| Footer | **144** = gornji rub 3 + sadržaj 141 (bio 180) | `ui_chrome.gd:35-37`, `scenes/meta/meta_hub.tscn:133-141` |
| Stranica | **1633** = 1920 − 143 − 144 | `ui_chrome.gd:38`, `ui_shop_v2.gd:5,36`, `ui_journal.gd:26`, `ui_camp.gd:6-7,60`, `ui_home_field.gd:49-50`, `ui_popups.gd:34`, `seasons_kit.json:13-21` |
| Rub chromea | 3 px krem @55 % (zaključano zlatna @85 %) | `ui_chrome.gd:20,86-100` |
| Header raspored | pad lijevo 20, 3 chipa (coin / seed / flower) razmak 16, Settings slot 124 × 140 (4 + 100 + 20) | `ui_chrome.gd:19-32`, `scenes/meta/meta_hub.tscn:42-44` |
| Footer raspored | 5 tabova (Shop, Journal, Home, Camp, Arena; Home = centar) | `scripts/meta/meta_hub_pages.gd:6-31` |
| Zaključana navigacija | neaktivni tabovi 60 %, Lock pill 36 px iznad footera | `ui_chrome.gd:54-62` |
| Toast ispod headera | y 167 (24 ispod) | `ui_popups.gd:91` |

**Safe area** (`scripts/ui/safe_area_helper.gd`): `DisplayServer.get_display_safe_area()` + izrezi kamere, preračunato u px viewporta (`:49-101`), samo na mobilnom (`:44-54`; test: `MM_SAFE_INSETS="t,r,b,l"`, `:13,32-41`). Hub produžava **traku**, ne stranicu: header `content_margin_top += inset gore`, lijevo `20 + inset`; footer `content_margin_bottom += inset dolje` (`scripts/meta/meta_hub_controller.gd:223-249`) — pager dobija ostatak, pa je na 16:9 uvijek 143 + 1633 + 144. Visok telefon (uži od 9:16) → `ASPECT_EXPAND`, stranica > 1633: Home kartica raste (`ui_home_v3.gd:137-157,214-236`), prozor Journala se produži (`ui_journal.gd:104-110`). Run: `SAFE_TOP 60` + inset (`ui_run.gd:58`, `scripts/run/run_controller.gd:286-296`); Shop tenda +8 (`scripts/ui/shop_screen.gd:70`); Settings (`scripts/ui/settings_screen.gd:181`). Pravilo projekta: **nikad konstanta 1633 / 1920 za „pri dnu"**.

---

## 8. Zaključak

### 8.1 Duh postojeće grafike (mora preživjeti redizajn)

- **Krem + pastel:** topla krem `#FFF8F0` kao papir, pet pastelnih akcenata s jasnim značenjem — mint = gotovo/tvoje, peach = igraj/primarno, zlatna `#FFD56B` = coini, lavanda = novac/reklama/Endless, roza = fail/novo.
- **Ink `#2D3436` kao kontura svega** (naljepnica): debeo rub 3–4 px na dugmadi, karticama i ikonama; drži kontrast ≥ 6,14:1 na svih 8 livada.
- **Jedna tvrda sjena nadolje** (`0 Y 0`, `#1A1A14 @22–30 %`, y 6–12), bez blura, glowa i gradijenata; pritisak = lice ide dolje, sjena se smanji.
- **Ravne pune boje** i jednostavni oblici; tekst nikad preko prozirne podloge.
- **Nunito 900** (zaobljen, debeo) kao jedini glas; tabularne cifre za cijene; tekst ≥ 34 px, dodir ≥ 120 px.
- **Pilule i veliki radijusi** (dugmad h 120–132, kartice r 36–48); sve „mekano", ništa oštro.
- **Livada kao pozornica:** svaka sezona je paleta (mood, page, ink_field) i kontrole plutaju preko nje kao naljepnice; tamni kit → svijetla tinta.
- **Raritet bojom + oblikom** (plava/ljubičasta/zlatna + tačka/romb/kristal), tier se nikad ne boji.
- **Pip** (cutout rig `UiPip`, mint tijelo — pravilo dvostrukog ruba za skinove, `ui_wardrobe.gd:262-264`) i Nibbs su lica igre; HUD glave u `assets/pip/hud/`.
- **Dusk plum chrome `#2A2233`** uokviruje stranice i svijetle i tamne livade.
- **Ikone kao naljepnice:** 128 viewBox, ink 7, pastelna ispuna, krem odsjaj; `_light` linijske za tamnu traku.
- **Mirno kretanje:** kratki pop/back-out (0,18–0,32 s), jedan loop po ekranu, potpuno poštovanje Reduce motiona.

### 8.2 Nedosljednosti za ispraviti

1. **Nema jednog izvora tokena:** isti hex je prepisan u 10+ fajlova pod različitim imenima (`#FFF8F0` ≥ 12 imena; `#FFF6D6` = CARD_YOURS / ACTIVE_RIM / RIM), a `UiPalette` drže samo stari ekrani.
2. **Dvije zlatne** (`#FFD56B` coin vs `#E8C44A` UI gold: Upgrade, Camp Unlock, `icon_lock`, Golden Album u JSON-u) + treća za raritet 3 (`#FFDB80`).
3. **`INK` nije isto ime za istu boju:** `UiHomeField.INK = #1A1A14` (`ui_home_field.gd:13`) naspram `#2D3436` svuda drugdje.
4. **Fontovi:** header brojevi, brojač footera, cijeli Camp i Arena (combo, vreća) koriste Godotov fallback + embolden umjesto Nunita; legacy skala `UiTypography` (18–42) i dalje živi kroz `UiClickButton`.
5. **Tekst ispod 34 px** na badgeovima (26–30), Special S, Endless HUD (26/28), level path (24), main menu (30/32), opisu boosta (30).
6. **Sjene s blurom** u hub chromeu (14), Campu (3–8) i redovima Journala (4) krše pravilo; boje sjena variraju (`#1A1A14`, `#140E1A`, `#141A16`, ink @90 %).
7. **Rub:** dvije filozofije (ink 3–4 naspram „20 % tamnija" / ink @14–18 %): Camp i Journal redovi nemaju ink konturu.
8. **Aktivni tab** ima 5 recepata (peach ink 4 + sjena; peach bez ruba; peach ink 3; peach + peach-edge 4; krem / `#C2E2FA`), radijusi 60 / 20 / 24 / 20 / 54.
9. **Dugmad:** visine 120 / 124 / 132 / 140 / 180, radijusi pilula / 36 / 32 / 28 / 20 / 12; pritisak na 6 načina (+4, +6 i sjena 2, samo sjena 8 → 2, scale 0,96, scale 0,97 / 80 ms, zatamnjenje); `UiShopV2.T_PRESS` definisan a nekorišten.
10. **„Novo" na tri načina:** crvena tačka `#E8504A`, roza pilula (Journal), mint „New" (Ormar) — iako komentar kaže da je roza „novo" svuda (`ui_journal.gd:22`).
11. **Toast:** sistem je ink pilula, ali postoje mrtve varijante (UiWardrobe r 28 bez ruba, UiChrome krem s blurom, Run zelena) i različita trajanja (1,4 / 1,6 / 2,6 s).
12. **Stare rarity boje** u pregledu Albuma u Ormaru (`scripts/ui/item_preview.gd:27`: `#E0C4FF`, `#FFE8B8`); Golden Album JSON boja `#E8C44A` se ignoriše (`ui_journal.gd:323-324`).
13. **Lavanda nosi tri značenja** (novac/IAP, reklama, Endless) i blizu je rariteta 2 (`#DCC2FB`).
14. **Pozadine stranica** bez sistema: `#FBEDD7` Shop, `#FFF8F0` Journal/Settings, `#4E3F5A` Camp, po sezoni Home/Arena, `#26382C` Run.
15. **Ikone iz tri izvora** (CD SVG, Kenney PNG, Figma PNG); `icon_lock` bez ink konture, `icon_special` u drugom viewBoxu i debljini.
16. **Mrtvi tokeni/stilovi** za čišćenje prije kita: cijeli `RunPalette`; `UiStage.PAGE_BG`, `HINT_RING`; `UiJournal.CHROME_DEEP` (`#1A241E`), `tab_dot_style`, `album_page_style`; `UiChrome.toast_style`, `lock_pill_style`; `UiPalette.panel_style`, `rarity_bg_style`; `UiShopV2.card_style`, `status_style`, `portrait_style`; `UiHomeField` picker / upgrade / play stilovi; `UiWardrobe.toast`.
17. Legacy put `ShopBuyButton` (bez `size_key`, samo IAP Support): crta ručnu sjenu na y 8 i preko nje `button_style()` koji ima svoju sjenu y 8 — moguća dvostruka sjena (`shop_buy_button.gd:245-253` + `ui_shop_v2.gd:350`).
