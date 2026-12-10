---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, izvjestaj, home, polje, ekonomija]
povezano:
  - plan-fix-tel-7
  - play-uploads
  - CHECKPOINT
ai_sažetak: "FIX-TEL-7 izvještaj (2026-12-09, build 17): kartica sezona popunjava prazan prostor + traka stanja, „‹ Back to <sezona>" umjesto „★3 + Back", berba cvijeća na polju (2/3/5 coina, strop 60/dan, regrowth 1 run ili 2 h po koraku), novi dnevni sanduk u 3 stanja."
---

# FIX-TEL-7 — Home redizajn (izvještaj)

> Plan: [[plan-fix-tel-7|plan-fix-tel-7]] (7a–7d) · 2026-12-09 · Slike: `06-production/fix-tel-7-slike/`

## 1. Ukratko

| Prijava | Šta je sada |
|---|---|
| Prazan prostor ispod kartica sezona (Journey / Themes) | Kartica raste do tačkica na visokim telefonima; na dnu je **traka stanja** (Level 17 / 25 · Meadow 9 / 13 · Endless rekord; za zaključanu sezonu šta treba; za temu „6 new flowers · Theme · Not yours yet"). Na 16:9 sve ostaje kao prije |
| „★3 cvijet + Back" nije jasno | Otključana tuđa sezona → obično **▶ Play** (otvori tu sezonu). Zaključana / nekupljena → **„‹ Back to Country Bloom"** u boji aktivne sezone, bez diska s cvijetom |
| Cvijeće na polju — testeri ga tapkaju | **Berba**: tap na cvijet → latice, „+N" coina uleti gore, cvijet postane sivi izdanak i raste nazad (★1 sivo → ★2 → ★3). Tap na izdanak / praznu zemlju → oblačić s objašnjenjem |
| Daily chest — novi izgled | Pravi sanduk: **spreman** (lavanda poklon s mašnom, blago se njiše), **uzet** (otvoren, prazan, blijed), **zaključan** (katanac, tokom tutorijala) |

## 2. Cvijeće na polju — analiza i odluka

**Broj cvijeća nije haos:** svako polje ima 13 mjesta po istom šablonu u svih 8 sezona (4 besplatne + 4 teme):

| Vrsta u sezoni | Rijetkost | Mjesta | Coina po berbi |
|---|---|---|---|
| prve 3 (npr. Clover, Daisy, Buttercup) | obična | 2 × 3 = 6 | 2 |
| sljedeće 2 (npr. Tulip, Sunflower) | ★★ | 2 × 2 = 4 | 3 |
| zadnja (npr. Pumpkin) | rijetka | 3 (najveći naprijed) | 5 |

Puno polje = **39 coina**, dnevni strop **60** (kao Arena combo strop 30, dnevni poklon 75). Mjesto izraste kad je ta vrsta jednom uzgojena do T3 u Areni — to ostaje.

**Rast nazad:** korak = **1 završen run (bilo koji, i pad) ILI 2 sata**, zbraja se; 2 koraka do T3. Tako polje nagrađuje igranje, a ko samo navrati poslije par sati opet ima šta ubrati. Ništa se ne gubi ako ne dođeš (cvijet čeka).

**Zašto ne veća nagrada:** simulacija (`economy_sim`, prije / poslije, 8 putovanja po profilu):

| Profil (boost) | Do Amber Canopy | Svi izgledi | Coina od berbe (ukupno) |
|---|---|---|---|
| casual | 46,6 → **44,9** dana | 60,9 → **54,1** | ~4 400 |
| average | 19,7 → 20,8 (šum) | 26,1 → 27,7 (šum) | ~1 200 |
| skilled | 15,6 → 15,3 | 20,3 → 19,9 | ~870 |

Berba pomaže onome kome je najteže (casual, 2–7 dana kraće), a ostalima je sitniš. Veća nagrada bi polje pretvorila u „farmu" umjesto runova.

**Pillar 2 (Fair F2P):** nema reklame ni kupovine za brži rast, nema kazne za propušteno. ✔

**Ostalo:** Pip dotrči i onjuši ubrani cvijet; jednokratni savjet vodiča „Pick blooms" (poslije lekcije polja, kad bar jedan cvijet čeka); Reduce motion = bez latica i klimanja, cvijet odmah postane izdanak.

## 3. Šta je urađeno (tehnički)

- 7c: `scripts/economy/field_harvest.gd` (`FieldHarvestDomain`, save ključ `field_harvest`), `GameState.field_*`, `finish_run` broji runove; `season_field.gd` (tap = pritisak + puštanje < 24 px / 650 ms, pogodak od naprijed, oblačić `NeedCoinsBubble`, osvježavanje faza svakih 15 s i poslije runa), `season_field_flower.gd` (faze ★1/★2/★3, sivi shader, `play_pick`, `play_nudge`), `meta_hub_controller.show_coin_earn_from`, `guide_hub` lekcija `home_pick`, `economy_sim` izvor „berba polja".
- 7a + 7b (podagent): `ui_home_v3.gd` (`page_extra`, `card_rect`, `card_fit`, traka), `home_v3_card*.gd`, `home_v3_play_button.gd` (novi Back mod), `season_stage.gd` (`play_action`, traka, raspored).
- 7d (podagent): `scripts/art/daily_chest_gen.py` → `assets/home/daily_chest_{ready,open,locked}.svg`, `home_gift_card.gd` (teksture, njihanje kroz `_draw`, Reduce motion), `main_menu.gd` jedan red (`locked`).
- Novi testovi: `field_harvest_smoke`, `home_layout_smoke`, `home_back_button_smoke`, `daily_chest_look_smoke`; `season_home_smoke` usklađen s novim Play ponašanjem.
- Katalog: #81 (osvježavanje faze preskočeno tokom klimanja), #82 (paralelni radnik obori prevođenje huba).

## 4. Šta provjeriti na telefonu

1. Home, Journey i Themes na visokom telefonu: nema velike praznine ispod kartice; traka na dnu kartice je čitljiva.
2. Listaj na zaključanu sezonu / nekupljenu temu: dugme kaže „Back to …" i vraća na tvoju sezonu. Na otključanu tuđu sezonu: Play je otvara.
3. Polje: tapni cvijet → coini; tapni sivi izdanak → oblačić s vremenom; tapni praznu zemlju → koja vrsta tu raste. Odigraj run → izdanak postane pupoljak, drugi run → cvijet.
4. Swipe preko polja (prelaz na Camp / Journal) ne bere cvijeće.
5. Gift: spreman sanduk se njiše, poslije otvaranja je otvoren i blijed.

## 5. Šta nije potvrđeno

- Sve je provjereno na laptopu (prozor telefona), ne na pravom telefonu.
- Osjećaj nagrade (2 / 3 / 5, strop 60) i trajanje rasta (2 h) su procjena — ako testeri kažu „premalo" ili „prebrzo", mijenjaju se dvije konstante u `field_harvest.gd`.

## 6. Kapija

`release-check.ps1` → **RELEASE OK**, verzija 1.0.1, code 17, 12,6 min. GUT 149 / 149; smoke 95 / 102 s tvojim saveom, preostalih 7 (Camp testovi kao u prošlim krugovima + novi `home_layout_smoke`, koji očekuje praznu livadu Frost Orcharda) prolazi na čistom saveu. AAB: `game/export/android/merge_meadow.aab`, 69,4 MB.

Prvi prolaz kapije je stao na `level_path_smoke` i `camp_hold_floor_smoke` — oba mjere vrijeme na satu (čekaju animaciju 0,75 s / drže dugme), pa pod punim opterećenjem kapije povremeno promaše; sami prolaze (level_path 2 / 2, camp_hold_floor 1 / 1), a drugi prolaz kapije je čist. Nisu vezani za ovaj krug, ali su kandidati da čekaju stanje umjesto vremena.

## Povezano

- [[plan-fix-tel-7|plan-fix-tel-7]]
- [[play-uploads|play-uploads]]
- [[CHECKPOINT|CHECKPOINT]]
