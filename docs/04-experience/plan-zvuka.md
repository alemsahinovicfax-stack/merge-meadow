---
type: iskustvo
status: draft
milestone: M8
tags: [iskustvo, audio, zvuk, sfx, ambijent, licence, I1, I2]
povezano:
  - audio-direction
  - zvuk-izvjestaj
  - muzika-sezone
  - muzika-brief
  - plan-build-22
  - design-pillars
ai_sažetak: "Plan za I1 i I2: inventar svih 60 efekata (63 WAV, 2,6 MB) i 24 teme (OGG, 4,9 MB) s mjestom u kodu; redoslijed zamjene (P1 17 foley zvukova, P2 23, P3 20 ostaje sinteza); CC0 izvori (Kenney, freesound CC0) i log licenci; ambijent po sezoni od −18 do −8 dB po izraslom cvijeću; veličina paketa (+~2,3 MB); koraci bez izmjene koda i pitanja za vlasnika."
---

# Plan zvuka — pravi zvukovi (I1) i ambijent vrta (I2)

> Roditelj: [[04-experience/_index|_index]] · sistem i miks: [[04-experience/audio-direction|audio-direction]] · backlog: [[06-production/plan-build-22|plan-build-22]] (I1, I2) · kod: `origin/master` (build 22) · datum: 2026-12-25

## Sažetak

- **Danas:** 60 efekata (63 WAV fajla, 2,6 MB) i 24 teme (OGG, 4,9 MB). Sve je sinteza (`"source": "synth"`). U paketu je ~5,4 MB zvuka, jer Godot WAV pakuje kao QOA (~5× manje).
- **I1 u tri koraka.** P1: 17 „foley" zvukova koji se najviše čuju (tap, coin, spajanje, sjemenke, berba, run). P2: 23 zvuka (prozori, nagrade, kupovina). P3: 20 ostaje sinteza (Pip, Nibbs, tonski zvuci).
- **Izvori:** Kenney paketi (CC0) i freesound.org samo s CC0 filterom. Plaćeni paket ne treba.
- **Zamjena bez koda:** isti fajl, `"source": "real"`, `sfx_gen.py --measure`, import, `audio_smoke`.
- **Dvije zamke:** `--measure` mjeri samo 16-bit WAV (24-bit dobije najveće pojačanje, OGG se ne mjeri). Budžet u `audio_smoke` (8192 KB) puca već poslije P1.
- **I2:** jedan sloj ambijenta po sezoni, samo na nivou „home". Od −18 dB (0 / 13) do −8 dB (13 / 13), prelaz 2 s. Novi bus `Ambience` ide u `Music`, pa ga vodi Music slider.
- **Veličina:** +~2,3 MB poslije P1 + P2 + ambijenta. AAB ~72 MB, ispod cilja od 80 MB.
- **Muzika:** kasnije. Prvo efekti i ambijent, pa muzika po [[04-experience/design-drafts/muzika-brief|muzika-brief]].

## 1. Inventar

### 1.1 Stanje kataloga

- `game/data/audio/sounds.json`: `sfx` 60, `music` 24. Svih 84 ima `"source": "synth"`.
- [[06-production/plan-build-22|plan-build-22]] kaže „83 zvuka". Tačno je 60 + 24 = 84. [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]] (2026-10-14) broji 59 efekata; od tada je dodan `auto_merge` (uz Auto Merge).
- Svi WAV: mono, 44,1 kHz, 16-bit. Svih 63 `.import` ima `compress/mode=2` (QOA).
- Sve teme: OGG Vorbis, mono, 24 kHz, ~36–53 kbps. `.import` ima `loop=false`; petlju uključuje kod (`audio_manager.gd:405–406`).
- **Ember Fen je već na masteru:** 8. red u `game/data/seasons/seasons.json` (tema, `season_pack_ember_fen`) i 3 teme u katalogu. Na masteru je zaključana: `LOCK_UNRELEASED_SEASONS := true` (`game/scripts/economy/seasons.gd:30`) i `"soon": true` u `seasons_kit.json`. Build 23 (`origin/claude/build23-integration`) skida lokot; `seasons.json` tamo nije mijenjan.
- 9. sezona je prijedlog na grani `cloud/season-9` ([[06-production/build-25/sezona-9|sezona-9]]; preporuka Rainpetal Hollow, kiša). Ambijent za nju je u § 4.1, red 9.

### 1.2 Efekti

Kolona „gdje svira" je putanja ispod `game/scripts/` i linija poziva (provjereno grepom). `s` = dužina fajla, `KB` = svi fajlovi tog zvuka (KB = 1024 B). `P` = prioritet iz § 2.

#### ui (cilj −23 dB)

| id | fajl | gdje svira | s | KB | P |
|---|---|---|---|---|---|
| `ui_tap` | ui_tap.wav | default dugmeta: ui/ui_click_button:56, ui/hub_pressable:11, ui/wardrobe_pressable:15, ui/settings_screen:1085; + 11 direktnih poziva (npr. ui/season_field:330) | 0.09 | 7.8 | P1 |
| `ui_back` | ui_back.wav | ui/home_v3_play_button:124, ui/settings_screen:1048, ui/guide/guide_overlay:297 (+1) | 0.09 | 7.8 | P1 |
| `ui_tab` | ui_tab.wav | ui/hub_tab:30, ui/home_v3_tabs:70, ui/shop_tab_bar:116 (+4) | 0.26 | 22.4 | P1 |
| `ui_swipe` | ui_swipe.wav | meta/meta_hub_controller:324, ui/season_stage:853 | 0.22 | 19.0 | P1 |
| `ui_open` | ui_open.wav | ui/popup/popup_modal:124, ui/main_menu:1354, run/run_controller:1065 (+3) | 0.35 | 30.6 | P2 |
| `ui_close` | ui_close.wav | ui/popup/popup_modal:139, ui/main_menu:1371, ui/settings_screen:1029 (+1) | 0.35 | 30.2 | P2 |
| `ui_toggle_on` | ui_toggle_on.wav | ui/settings_screen:506, :571, ui/main_menu:1410 (+1) | 0.16 | 13.4 | P2 |
| `ui_toggle_off` | ui_toggle_off.wav | ui/settings_screen:506, :571 | 0.16 | 13.4 | P2 |
| `ui_slider` | ui_slider.wav | ui/settings_screen:488 | 0.03 | 2.6 | P3 |
| `ui_toast` | ui_toast.wav | ui/popup/popup_toast:36, camp/arena_cue:52, ui/guide/guide_overlay:164 (+1) | 0.14 | 12.1 | P2 |
| `reward_tick` | reward_tick.wav | visual/scatter_burst:145, run/run_resume_countdown:74 | 0.11 | 9.8 | P1 |
| `seed_pick` | seed_pick.wav | ui/season_field:340 (**berba na polju**), camp/merge_arena_controller:708, camp/camp_stash_chip:526, ui/collection_journal_row:327 | 0.06 | 5.2 | P1 |
| `seed_land` | seed_land_1…3.wav | camp/arena_seed_chip:267 | 0.05 | 13.0 | P1 |

**Ukupno ui:** 13 zvukova, 15 fajlova, 187 KB.

#### soft (−21 dB)

| id | fajl | gdje svira | s | KB | P |
|---|---|---|---|---|---|
| `ui_denied` | ui_denied.wav | camp/merge_arena_controller:902, :919, camp/camp_controller:864 (+9) | 0.23 | 19.9 | P1 |
| `purchase_fail` | purchase_fail.wav | autoload/audio_manager:121, ui/settings_screen:726 | 0.53 | 45.7 | P3 |
| `seed_drop` | seed_drop.wav | camp/merge_arena_controller:1640 | 0.10 | 8.7 | P1 |
| `seed_wobble` | seed_wobble.wav | camp/merge_arena_controller:1637 | 0.32 | 27.6 | P3 |
| `crystal_fly` | crystal_fly.wav | camp/merge_arena_controller:1764, ui/level_path_reward_popup:228 | 0.75 | 64.9 | P3 |
| `vacuum` | vacuum.wav | camp/merge_arena_controller:1827 | 0.43 | 37.1 | P3 |
| `muncher_yawn` | muncher_yawn.wav | camp/arena_pest:465 | 0.65 | 56.0 | P3 |
| `pip_land` | pip_land.wav | visual/ui_pip:740 (`sfx:land`) | 0.10 | 8.7 | P3 |
| `pip_pop` | pip_pop.wav | ui/season_field:315 (tap na Pipa, mapa :78), visual/ui_pip:740 | 0.12 | 10.4 | P3 |
| `pip_sneeze` | pip_sneeze.wav | visual/ui_pip:740 (`sfx:sneeze`) | 0.33 | 28.5 | P3 |
| `pip_bonk` | pip_bonk.wav | ui/season_field:315 (mapa :78), visual/ui_pip:740 | 0.16 | 13.8 | P3 |
| `pip_thump` | pip_thump.wav | ui/season_field:315 (mapa :78), visual/ui_pip:740 | 0.14 | 12.1 | P3 |
| `pip_cough` | pip_cough.wav | visual/ui_pip:740 (`sfx:cough`) | 0.16 | 13.8 | P3 |
| `pip_blow` | pip_blow.wav | visual/ui_pip:740 (`sfx:blow`) | 0.45 | 38.8 | P3 |
| `field_open` | field_open.wav | ui/season_stage:731, :1311 | 0.79 | 68.1 | P2 |
| `field_close` | field_close.wav | ui/season_stage:731, :1334 | 0.63 | 54.3 | P2 |
| `auto_merge` | auto_merge.wav | camp/merge_arena_controller:2227 | 0.47 | 40.5 | P3 |

**Ukupno soft:** 17 zvukova, 17 fajlova, 549 KB.

#### game (−18 dB)

| id | fajl | gdje svira | s | KB | P |
|---|---|---|---|---|---|
| `ui_play` | ui_play.wav | ui/home_v3_play_button:124 | 0.53 | 45.7 | P2 |
| `coin` | coin.wav | run/run_controller:1464, :1509, camp/camp_controller:871 (+5) | 0.54 | 47.0 | P1 |
| `merge` | merge.wav | camp/merge_arena_controller:1678, :1681 (combo lanac) | 0.32 | 27.2 | P1 |
| `pour` | pour.wav | camp/merge_arena_controller:933 | 0.69 | 59.1 | P1 |
| `muncher_wake` | muncher_wake.wav | camp/arena_pest:448 | 0.25 | 21.5 | P3 |
| `muncher_awake` | muncher_awake.wav | camp/arena_pest:183 | 0.68 | 58.6 | P3 |
| `muncher_chomp` | muncher_chomp_1…2.wav | camp/arena_pest:209, :254 | 0.14 | 24.0 | P2 |
| `muncher_hmph` | muncher_hmph.wav | camp/arena_pest:433 | 0.32 | 27.6 | P3 |
| `muncher_freeze` | muncher_freeze.wav | camp/arena_pest:462 | 0.72 | 62.1 | P3 |
| `muncher_thaw` | muncher_thaw.wav | camp/arena_pest:194 | 0.50 | 42.9 | P3 |
| `run_go` | run_go.wav | run/run_controller:312, :935 | 0.64 | 55.2 | P2 |
| `lane` | lane.wav | run/run_controller:186 | 0.18 | 15.9 | P1 |
| `run_seed` | run_seed.wav | run/run_controller:1482, :1509 | 0.25 | 21.6 | P1 |
| `bush` | bush.wav | run/run_controller:1631 | 0.52 | 44.8 | P1 |
| `run_hit` | run_hit.wav | run/run_controller:1674 | 0.25 | 21.6 | P1 |
| `loot_reveal` | loot_reveal.wav | visual/ui_popups:312 | 0.42 | 36.2 | P1 |

**Ukupno game:** 16 zvukova, 17 fajlova, 611 KB.

#### reward (−16 dB)

| id | fajl | gdje svira | s | KB | P |
|---|---|---|---|---|---|
| `coins_spend` | coins_spend.wav | autoload/audio_manager:109, ui/shop_screen:508 | 0.77 | 66.4 | P2 |
| `purchase_ok` | purchase_ok.wav | autoload/audio_manager:112, ui/settings_screen:715 (Restore) | 1.55 | 134.0 | P3 |
| `gift` | gift.wav | ui/main_menu:920, ui/level_path_reward_popup:142, ui/collection_journal_row:328 | 0.86 | 74.1 | P2 |
| `wear` | wear.wav | ui/shop_screen:525, ui/wardrobe_sheet:255, ui/main_menu:1496 (+1) | 0.70 | 60.3 | P2 |
| `upgrade` | upgrade.wav | ui/main_menu:840 | 0.86 | 74.1 | P2 |
| `gate_open` | gate_open.wav | camp/merge_arena_controller:1305 | 0.99 | 85.3 | P2 |
| `run_fail` | run_fail.wav | run/run_controller:810 | 0.72 | 62.1 | P2 |
| `revive` | revive.wav | ui/loot_screen:336 | 1.06 | 91.2 | P2 |
| `loot_double` | loot_double.wav | ui/loot_screen:329 | 0.93 | 79.8 | P2 |
| `discover` | discover.wav | ui/collection_journal:241 | 0.87 | 74.7 | P2 |

**Ukupno reward:** 10 zvukova, 10 fajlova, 802 KB.

#### big (−15 dB)

| id | fajl | gdje svira | s | KB | P |
|---|---|---|---|---|---|
| `unlock` | unlock.wav | ui/season_stage:1003, camp/season_link_card:588, run/run_controller:1306 (+3) | 1.50 | 129.2 | P2 |
| `merge_t3` | merge_t3.wav | camp/merge_arena_controller:1675 | 1.32 | 113.7 | P2 |
| `field_clear` | field_clear.wav | camp/merge_arena_controller:361 | 1.22 | 105.1 | P2 |
| `run_finish` | run_finish.wav | run/run_controller:824 | 1.72 | 148.2 | P2 |

**Ukupno big:** 4 zvuka, 4 fajla, 496 KB.

**Svi efekti:** 60 zvukova, 63 fajla, 2 708 784 B (2 645 KB), 30,7 s zvuka. QOA procjena u paketu: ~530 KB (zvuk-izvjestaj je izmjerio 549 KB za 62 fajla).

### 1.3 Muzika (24 teme)

Sve se biraju kroz `AudioManager.play_level` (`game/scripts/autoload/audio_manager.gd:339`): hub `meta/meta_hub_controller:325` (Arena = `arena`, ostale stranice = `home`, :376–377), loot `ui/loot_screen:34` (`home`), run `run/run_controller:193` (`run`). Prva tema se traži na startu (`audio_manager.gd:83`).

| Sezona | home | arena | run |
|---|---|---|---|
| country_bloom | 38.4 s · 236 KB | 29.1 s · 186 KB | 34.3 s · 202 KB |
| frost_orchard | 43.6 s · 258 KB | 34.3 s · 210 KB | 30.0 s · 163 KB |
| lantern_meadow | 56.5 s · 337 KB | 40.0 s · 230 KB | 36.9 s · 227 KB |
| amber_canopy | 32.0 s · 181 KB | 22.9 s · 140 KB | 35.6 s · 201 KB |
| moonlit_warren | 41.7 s · 182 KB | 43.6 s · 221 KB | 36.0 s · 197 KB |
| coral_tide | 30.0 s · 195 KB | 36.9 s · 207 KB | 29.1 s · 156 KB |
| starfall_glade | 35.6 s · 189 KB | 32.5 s · 179 KB | 32.0 s · 167 KB |
| ember_fen | 61.9 s · 332 KB | 44.8 s · 241 KB | 32.0 s · 191 KB |

**Ukupno muzika:** 24 fajla, 5 149 004 B (5 028 KB), 14,8 min.

### 1.4 Busovi i postavke

- `game/default_bus_layout.tres`: `Master` (HardLimiter, −1 dB), `Music` → Master, `SFX` → Master.
- `UiSettings.apply` (`game/scripts/visual/ui_settings.gd:247–253`) postavlja glasnoću i mute na `Music` i `SFX`. Default: Music 80, SFX 100 (`:145–146`).
- Reduce motion ne dira zvuk.

## 2. Šta zamijeniti pravim zvukom

### 2.1 Pravilo

- **Sinteza je dobra za tonske zvukove:** zvona, harfa, arpeđo, fanfara. Oni i u stvarnosti zvuče „čisto".
- **Sinteza je slaba za foley:** drvo, zrna, lišće, coin, mjehur, udarac, papir, tkanina. Tu se „kompjuterski" zvuk najviše čuje.
- **Prvo ono što se čuje stotine puta po sesiji.** Tap, coin, spajanje i run zvuci se ponavljaju. Fanfara se čuje rijetko.

### 2.2 Prioriteti

**P1 — prvo (17 id-a, ~40 fajlova s varijantama).** Foley koji se čuje najčešće:
- UI: `ui_tap`, `ui_back`, `ui_tab`, `ui_swipe`, `ui_denied`.
- Ekonomija: `coin` (run, Camp, Arena, Journal), `reward_tick` (svaki coin koji uleti u čip).
- Arena: `merge`, `seed_pick` (i berba na polju), `seed_drop`, `seed_land`, `pour`.
- Run: `lane` (svaki potez), `run_seed`, `run_hit`, `bush`.
- Loot: `loot_reveal` (svaki čip na kraju runa).
- Svaki P1 zvuk dobije 2–3 varijante. Ponavljanje istog snimka zamara više nego sinteza.

**P2 — poslije slušanja P1 (23 id-a).**
- Foley koji je rjeđi: `ui_open`, `ui_close`, `ui_toggle_on`, `ui_toggle_off`, `ui_toast`, `coins_spend`, `wear`, `gift`, `muncher_chomp`.
- Tonski trenuci: `ui_play`, `run_go`, `field_open`, `field_close`, `gate_open`, `upgrade`, `discover`, `loot_double`, `revive`, `run_fail`, `unlock`, `merge_t3`, `field_clear`, `run_finish`. Za njih prvo poslušaj sintezu uz nove P1 zvukove. Mijenjaj samo ono što „ispada" iz miksa.
- `run_fail` ostaje mekan pad, bez kazne (pravilo iz [[04-experience/audio-direction|audio-direction]]).

**P3 — ostaje sinteza (20 id-a).**
- Pip (`pip_*`, 7) i Nibbs glasovi (`muncher_wake`, `_awake`, `_hmph`, `_freeze`, `_thaw`, `_yawn`): to su „glasovi likova". CC0 glasove teško je naći da pašu jedan uz drugi. Bolje ostaviti sintezu dok ne bude glumac ili jedan glasovni paket.
- Tonski ili rijetki: `crystal_fly`, `vacuum`, `auto_merge`, `seed_wobble`, `ui_slider`, `purchase_ok`, `purchase_fail` (pravi novac je u v1 isključen; čuje se samo kod Restore).

**Berba (opcija za P2, traži jednu liniju koda).** Berba na polju danas dijeli `seed_pick` s Arenom (`ui/season_field:340`). Ako berba treba svoj zvuk (šuš stabljike + mekano zvonce), to je novi id `field_pick` i izmjena te linije. Bez toga, P1 zvuk za `seed_pick` mora pasati i Areni i polju.

### 2.3 Muzika: sada ili kasnije

- **Preporuka: kasnije.** I1 je veličina M; muzika je najveći dio.
  - 24 loopa, svaki mora loopati bez šava.
  - Treba odluka o putu (kompozitor, paket, AI) i licenci bez Content ID-a — sve je u [[04-experience/design-drafts/muzika-brief|muzika-brief]].
  - Sintetizovane teme su već razdvojene po žanru i izmjerene ([[04-experience/muzika-sezone|muzika-sezone]]).
- Redoslijed kad dođe na red: 8 home tema, pa arena, pa run (isto kao muzika-brief).
- Efekti i ambijent donose više za manje posla. Igrač ih čuje i kad je muzika ugašena.

## 3. CC0 izvori

### 3.1 Kako je provjereno

- Licence ispod su provjerene **pretragom** (WebSearch čita stranicu izvora). Direktno otvaranje `kenney.nl` i `opengameart.org` iz oblaka nije radilo (mreža sesije ne pušta te domene).
- Zato: **prije preuzimanja otvori stranicu paketa i `License.txt` u zipu.** Mora pisati CC0. Tek onda koristi fajl.

### 3.2 Preporučeni izvori

| Izvor | Licenca | Šta piše na izvoru (po pretrazi) | Za koje id-ove | Stranica / preuzimanje |
|---|---|---|---|---|
| Kenney — opšti uslovi | CC0 | „all game assets on the asset pages are public domain licensed (CC0)", smiju se koristiti i komercijalno; navođenje nije obavezno; Kenney logo se ne smije koristiti | — | https://kenney.nl/support |
| Kenney **Interface Sounds** | CC0 | 100 fajlova, OGG | `ui_tap`, `ui_back`, `ui_tab`, `ui_denied`, `reward_tick`, `run_seed`, `loot_reveal`, `ui_open`, `ui_close`, `ui_toast` | https://kenney.nl/assets/interface-sounds (dugme Download; donacija je dobrovoljna) |
| Kenney **UI Audio** | CC0 | 50 fajlova (button, switch, click), v1.0 | `ui_toggle_on`, `ui_toggle_off`, rezerva za `ui_tap` | https://kenney.nl/assets/ui-audio |
| Kenney **Impact Sounds** | CC0 | 130 fajlova | `seed_drop`, `seed_land`, `run_hit` | https://kenney.nl/assets/impact-sounds |
| Kenney **RPG Audio** | CC0 | 50 fajlova (foley, footstep; na OGA i coin, cloth) | `coins_spend`, `wear` | https://kenney.nl/assets/rpg-audio |
| Kenney **Music Jingles** | CC0 | 85 fajlova (17 džinglova × 5 instrumenata, po opisu na OpenGameArt) | samo ako sinteza smeta: `unlock`, `run_finish`, `run_fail` | https://kenney.nl/assets/music-jingles |
| Kenney **Casino Audio** | CC0 | 50 fajlova: karte, kocke, žetoni — **bez coina** | ništa sigurno; možda sloj za `coins_spend` | https://kenney.nl/assets/casino-audio |
| Kenney **Digital Audio** | CC0 | 60 fajlova: digitalno, svemir, laser | ne paše „cozy" pravcu; najviše za `crystal_fly` | https://kenney.nl/assets/digital-audio |
| **freesound.org**, samo CC0 | po zvuku (CC0 / CC BY / CC BY-NC) | licenca je **na svakom zvuku posebno**; CC BY traži navođenje, CC BY-NC se ne smije u igri koja zarađuje | `coin`, `merge`, `pour`, `seed_land`, `ui_swipe`, `lane`, `bush`, `gift`, `muncher_chomp`, ambijent | pravila: https://freesound.org/help/faq/#licenses · pretraga s filterom: `https://freesound.org/search/?q=<riječ>&f=license:%22Creative+Commons+0%22` |
| **OpenGameArt.org**, samo CC0 | po fajlu | ima i CC-BY i OGA-BY; filter „CC0" u naprednoj pretrazi | rezerva | https://opengameart.org (napredna pretraga, licenca CC0) |

Pravilo za freesound i OpenGameArt: **samo CC0**, i za svaki fajl zapiši URL i autora (§ 3.5). Freesound traži prijavu za preuzimanje.

Imena fajlova u Kenney zipovima nisu provjerena. U § 3.3 su vrste zvuka, ne tačna imena.

### 3.3 Šta tražiti za svaki P1 id

| id | šta tražiti | prvi izbor |
|---|---|---|
| `ui_tap` | kratak mekan „tik" (drvo / plastika), ≤ 0,1 s, napad odmah | Interface Sounds — click / tick |
| `ui_back` | isti tik, malo niži | Interface Sounds — back (ili `ui_tap` spušten 2 polutona) |
| `ui_tab` | tik + svijetlo zvonce | Interface Sounds — select / switch |
| `ui_swipe` | mekan whoosh ~0,2 s | freesound CC0 „soft whoosh" |
| `ui_denied` | mekan dvostruki „bup", nije zujalica | Interface Sounds — error (samo najmekši) |
| `coin` ×3 | jedan svijetao „plink" | freesound CC0 „coin pickup" / „single coin" |
| `reward_tick` ×2 | sitan trzaj | Interface Sounds — tick |
| `merge` ×3 | sočan „pop" (mjehur, čep) | freesound CC0 „bubble pop" / „cork pop"; ili Interface — pluck / drop |
| `seed_pick` ×2 | kratko „pip", čupanje | Interface Sounds — pluck |
| `seed_drop` ×2 | tup mekan pad | Impact Sounds — soft, light |
| `seed_land` ×3 | jedno zrno na drvo, ≤ 0,05 s | Impact Sounds — wood / glass light; ili freesound CC0 „seed drop" |
| `pour` ×2 | zrna se prospu u zdjelu | freesound CC0 „seeds pour" / „rice pour" |
| `lane` ×2 | kratak whoosh, **0,15–0,25 s** (test to traži) | freesound CC0 „swish short" |
| `run_seed` ×2 | trzaj + pop | Interface Sounds — pluck / drop |
| `run_hit` ×2 | mekan „bonk", bez bola | Impact Sounds — soft, medium |
| `bush` ×2 | šuš lišća (zvonce može ostati iz sinteze, miks u Audacityju) | freesound CC0 „bush rustle" / „leaves rustle" |
| `loot_reveal` ×2 | pop + zvonce | Interface Sounds — glass / confirmation |

P2 foley: `ui_open` / `ui_close` (Interface — open / close), `ui_toggle_*` (UI Audio — switch), `ui_toast` (Interface — drop), `coins_spend` (RPG Audio — coin handling), `wear` (RPG Audio — cloth), `gift` (freesound CC0 papir / traka + zvona iz sinteze), `muncher_chomp` (freesound CC0 „apple bite crunch").

### 3.4 Nije CC0 — ne za prvi prolaz

| Izvor | Licenca (po pretrazi) | Odluka |
|---|---|---|
| **Sonniss GDC Game Audio Bundle** | vlastita royalty-free licenca, ne CC0: komercijalno, bez navođenja, neograničeno projekata; po forumu se ne smije dijeliti nepromijenjen fajl; od 2024 zabranjeno treniranje AI. Uslovi se mijenjaju po godini. Tekst: https://sonniss.com/gdc-bundle-license | Samo ako CC0 nema nešto važno. Tada sačuvaj PDF licence **te godine** uz log |
| **Pixabay** (zvučni efekti) | Pixabay Content License, ne CC0: komercijalno i bez navođenja; ne smije se prodavati ili dijeliti fajl „samostalno"; neki sadržaj može imati dodatna prava trećih. Sažetak: https://pixabay.com/en/service/license/ | Ne. Teže je dokazati porijeklo i prava |
| **BBC Sound Effects** | RemArc licenca: samo lična, obrazovna i istraživačka upotreba. Igra s reklamama je komercijalna | **Ne smije se koristiti.** Komercijalna licenca je posebna (Pro Sound Effects) |

### 3.5 Log licenci

Prijedlog: novi dokument `docs/04-experience/zvuk-licence.md` s jednom tabelom. Red po fajlu:

| id | fajl u igri | izvor (URL fajla) | autor | licenca | preuzeto | izmjene |
|---|---|---|---|---|---|---|
| `ui_tap` | `sfx/ui_tap_1.wav` | https://kenney.nl/assets/interface-sounds → `<ime iz zipa>` | Kenney | CC0 1.0 | 2027-__-__ | mono, 44,1 kHz, odsječeno 10 ms tišine |
| `coin` | `sfx/coin_2.wav` | https://freesound.org/s/<broj>/ | <korisnik> | CC0 1.0 | 2027-__-__ | skraćeno na 0,4 s, fade-out |

U katalogu isto, mašinski. **Ne stavljaj `cc0:…` u `source`.** Oba generatora čuvaju samo `"source": "real"` (`scripts/audio/sfx_gen.py:621`, `scripts/audio/music_gen.py:710`). Svaka druga vrijednost znači: sljedeći `sfx_gen.py` prepiše tvoj fajl sintezom. Zato dva nova polja:

```json
"ui_tap": {
 "files": ["res://assets/audio/sfx/ui_tap_1.wav", "res://assets/audio/sfx/ui_tap_2.wav"],
 "source": "real",
 "origin": "cc0:kenney/interface-sounds/<ime_fajla>",
 "license": "CC0-1.0",
 "cat": "ui", "db": -10.6, "sec": 0.09, "pitch": [0.96, 1.05], "cooldown_ms": 40, "max": 3
}
```

- `AudioManager` čita samo poznata polja preko `.get` (`audio_manager.gd:221–249`); nova polja ne smetaju.
- `sfx_gen.py` za `real` zadrži cijeli unos i prepiše samo `db` (`:619–633`).
- Za freesound: `"origin": "cc0:freesound/<broj>/<korisnik>"`.
- Credits: CC0 ne traži navođenje. Ako želiš zahvalu („Sound effects: Kenney (CC0), freesound.org (CC0)"), to je jedna linija u `CREDITS` (`game/scripts/visual/ui_settings.gd:137`) — izmjena koda.

## 4. Ambijent po sezoni (I2)

Ideja iz dizajna (`dizajn-sljedeci-talas.md` § I. Zvuk, grana `claude/design-next-wave-f58516`): sloj ambijenta na Homeu, od −18 dB (0 / 13 izraslo) do −8 dB (13 / 13), prelaz 2 s. Zavisi od I1, jer sintetizovana priroda „zvuči jeftino". S CC0 snimcima I2 može ići u isti build kao P1.

### 4.1 Koncept po sezoni

Prati tagline iz `seasons.json`, vizuelni ambijent iz `seasons_kit.json` i okolinu run teme iz [[04-experience/muzika-sezone|muzika-sezone]]. Rijetki događaj: najviše jednom u ~15 s, nikad na šavu petlje.

| # | Sezona · tagline | Okolina u run temi | Ambijent Homea | Rijetki događaj | Traži (freesound CC0) |
|---|---|---|---|---|---|
| 1 | Country Bloom · *Warm fields, soft petals, home pastures.* | ptice, ovčja zvona | ptice pjevice na livadi, bumbari, vjetar u travi | pčela prozuji pored | `meadow birds`, `bees`, `grass wind` |
| 2 | Frost Orchard · *Crisp air, silver blossom.* | ledenice, saonice u daljini | tih zimski vjetar kroz voćke, sitno zveckanje ledenica | sjenica cvrkutne | `winter wind soft`, `icicles` |
| 3 | Lantern Meadow · *Dusk lights among tall grass.* | cvrčci, zvona na vjetru | cvrčci u sumrak, šum visoke trave | zvonce na vjetru | `crickets dusk`, `wind chime` |
| 4 | Amber Canopy · *Warm late-season light through high leaves.* | lišće, djetlić, vrana | šum krošnje, list padne | djetlić u daljini | `forest canopy leaves`, `woodpecker` |
| 5 | Moonlit Warren · *Night blooms under a quiet moon.* | skakavci, sova | tiha noć: skakavci, povjetarac | sova, meko i daleko | `katydids night`, `owl distant` |
| 6 | Coral Tide Garden · *Salt breeze and seashell petals.* | talasi, galebovi, mjehurići | mekani talasi na plićaku, pjena | galeb u daljini | `gentle waves shore`, `seagull distant` |
| 7 | Starfall Glade · *Petals that catch the night sky.* | iskre, meteori, kosmički hum | vjetar kroz jele, gotovo tišina (bez insekata — da se razlikuje od 3 i 5) | zvjezdani „šim" — može ostati sinteza | `pine forest wind night` |
| 8 | Ember Fen · *Low firelight over marsh blooms.* | žar, žabe, kapi | pucketanje žara, kapi u lokvi | žaba, meko (ne smije biti strašno) | `fire crackling soft`, `frogs pond`, `water drips` |
| 9 | Rainpetal Hollow (prijedlog, [[06-production/build-25/sezona-9|sezona-9]]) · *Soft rain wakes the hollow.* | — (teme još nema) | tiha kiša po lišću, kapi u lokvi, bez grmljavine | ptica zapjeva između kapi | `light rain leaves`, `rain drips puddle`, `bird after rain` |

### 4.2 Tehnički dizajn

- **Fajl:** `game/assets/audio/ambience/<season_id>.ogg`. Sezona bez fajla = tišina (bez rezerve na Country Bloom, za razliku od muzike).
- **Petlja:** 45 s (30–60), bez šava; pretapanje kraja u početak 1,5 s, kao ambijent u temama.
- **Format:** OGG Vorbis, mono, 24 kHz, q3 — isti `ENCODE` kao muzika (`scripts/audio/music_gen.py:52`). ~46 kbps, ~250 KB po sezoni. Ptice do ~8 kHz stanu ispod 12 kHz.
- **Glasnoća u fajlu:** −24 LUFS, kao home tema (`TARGET_LUFS`, `music_gen.py:50`; mjeri se ffmpeg-om, `lufs()` `:614`). `db` u katalogu = pomak do −24.
- **Kriva:** `volume_db = db + (−18 + 10 × g / 13) + duck`, gdje je `g` broj izraslih mjesta aktivne sezone. −18 / −8 su relativno prema home temi iste sezone (oba fajla na −24 LUFS):

| izraslo | 0 | 3 | 6 | 9 | 13 |
|---|---|---|---|---|---|
| pomak | −18,0 | −15,7 | −13,4 | −11,1 | −8,0 |

- Promjena broja ili sezone: prelaz 2 s.
- Kad je vrt pun, ambijent je ~8 dB ispod muzike; prazan vrt je skoro tih. Ako je na telefonu pretiho, digni obje granice za isti broj dB.
- **Gdje svira:** samo nivo `home` (hub i loot). Arena i run: utiša se za 2 s. Run teme već imaju svoju okolinu, a Arena traži pažnju.
- **Bus:** novi `Ambience`, `send = Music`. Music slider i mute ga vode sami; `UiSettings.apply` se ne dira. Ne treba novi slider.
- **Duck:** isti `_duck_db` kao muzika (T3, kupovina, kraj runa).
- **Pauza:** reklama i app u pozadini, isto kao muzika.
- **Reduce motion:** ne mijenja zvuk. Vizuelni `SeasonAmbient` ostaje kakav jeste.
- **Memorija:** jedan stream ~250 KB; dva playera samo dok traje prelaz.
- **Fair F2P / bez pritiska:** ambijent samo raste. Broji se **ikad** uzgojeno (`season_field.gd:439`), pa prodaja u Campu ne utiša vrt. Nema „tužnog vrta" kad igrač ne dođe, nema zvuka koji zove nazad, nema tajmera.

### 4.3 Gdje se kači u kod (za kasniji I2 posao)

Sve u `game/scripts/autoload/audio_manager.gd`, plus bus i katalog:

| Šta | Gdje |
|---|---|
| Nivo (home / arena / run) | `play_level` `:339–342` — kroz nju prolaze svi nivoi: `meta_hub_controller.gd:325`, `loot_screen.gd:34`, `run_controller.gd:193` |
| Promjena sezone | `_on_season_poll` `:353–357` (svakih 0,25 s, `SEASON_POLL` `:25`) |
| Dva nova playera na busu `Ambience` | kao muzički playeri `:72–78` |
| Petlja | kao muzika: `AudioStreamOggVorbis.loop = true` `:405–406` |
| Duck | `duck` `:426–432`, `_set_duck` `:435–442` |
| Pauza | `_apply_pause` `:451–453` |
| Katalog | nova sekcija `"ambience"` u `sounds.json`; `_load_catalog` `:171–178` |
| Bus | `game/default_bus_layout.tres`: `bus/3/name = &"Ambience"`, `bus/3/send = &"Music"` |
| Broj izraslih | ista pravila kao `ui/season_field.gd:774–797` (mjesto je izraslo kad `GameState.star3_grown_count(type) >= need`; svih 8 kitova ima 13 mjesta). Najčišće: jedna zajednička funkcija koju zovu i polje i AudioManager |

Signal `grown_changed` (`season_field.gd:80`) nije dobar izvor: `:537` šalje 0 kad se polje zatvori.

Test za I2 (kad se kodira): dopuna `audio_smoke` — ambijent svake sezone se učita; `home` svira, `arena` / `run` utišaju; 0 / 13 → −18, 13 / 13 → −8; mute Music utiša i ambijent.

### 4.4 Izvori ambijenta

- **freesound.org, CC0 filter** — glavni izvor. Riječi za pretragu su u § 4.1. Duže snimke skrati na 45 s i napravi šav.
- **Tragovi koje je pretraga označila kao CC0 (nisu otvoreni, provjeri licencu na stranici):**
  - https://freesound.org/s/481883 — „Night Ambience" (cvrčci, insekti; autor piše da je CC0) → Lantern / Moonlit.
  - https://polar-34.itch.io/ambient-sfx — ptice i vjetar, stranica navodi CC0 1.0 → Country Bloom / Amber.
  - https://opengameart.org/content/crickets-ambient-noise-loopable — cvrčci, ~11 s, CC0 → rezerva.
- Nije CC0: JC Sounds Nature Ambient Pack (CC-BY 4.0, traži navođenje), Epic Stock Media paketi (royalty-free, plaćeno).

## 5. Veličina paketa

### 5.1 Format

- **Kratki efekti: WAV u repou** (mono, 44,1 kHz, 16-bit). Godot ga uvozi kao **QOA** (`compress/mode=2`, svih 63 `.import`): ~3,2 bita po uzorku, ~5× manje od WAV-a, jeftino dekodiranje, svira odmah. Zadrži to.
- **OGG za efekte se ne isplati:** ~2× manji od QOA (ušteda < 0,5 MB), ali Vorbis dekoder radi po glasu, a `--measure` OGG preskoči (ostaje stari `db` sinteze).
- **Samo 16-bit WAV.** `read_wav` (`sfx_gen.py:585`) za 24-bit ili 32-bit vrati prazan signal. `--measure` tada izračuna −180 dB i upiše `db` −0,5 (najveće pojačanje): zvuk bi bio ~10 dB preglasan, a `audio_smoke` to ne hvata (pada tek iznad +0,5). Provjereno pokretanjem `short_term_db([])` → −180, `target_db` → −0,5.
- **IMA-ADPCM** (`compress/mode=1`): lošiji kvalitet od QOA. Ne.
- **Ambijent i muzika: OGG mono** (stream).

### 5.2 Procjena

Pretpostavke: P1 = 17 id-a, ~40 fajlova, ~17 s ukupno. P2 = 23 id-a, ~21 s (stvarni snimci ~1,2× duži). Ambijent = 8 × 45 s, ~46 kbps. MB = MiB, kao „69,5 MB" u [[06-production/build-22/upload-build-22|upload-build-22]].

| | danas | poslije P1 | P1 + P2 + ambijent |
|---|---|---|---|
| Efekti, WAV u repou | 2,58 | 3,64 | 3,93 |
| Efekti u paketu (QOA) | 0,52 | 0,73 | 0,79 |
| Muzika OGG | 4,91 | 4,91 | 4,91 |
| Ambijent OGG (8 sezona; s 9.: ~2,2) | — | — | ~2,0 |
| **Zvuk u paketu** | **5,4** | **5,6** | **~7,7** |
| Izvorni fajlovi koje broji `audio_smoke` (efekti + muzika) | 7 673 KB | ~8 750 KB ✗ | ~9 050 KB ✗ |
| AAB (danas 69,5 MB) | 69,5 | ~69,7 | ~71,8 |
| Instalacija (build 20: 46,4 MB) | — | +0,2 | +2,3 |

- Cilj veličine je < 80 MB (`docs/05-technical/performanse.md`). Ostaje daleko ispod.
- **`audio_smoke` budžet:** `AUDIO_BUDGET_KB := 8192` (`game/scripts/dev/audio_smoke.gd:14`) broji izvorne WAV + OGG bajtove. Danas ostaje 519 KB. Već P1 s varijantama ga probije, iako paket raste samo ~0,2 MB. Treba svjesno dići budžet (§ 7, pitanje 6).
- **Prava muzika kasnije:** mono 24 kHz q3 ostaje ~5 MB; mono 44,1 kHz q4 ~8 MB (zvuk-izvjestaj); stereo 44,1 kHz q4 ~13–14 MB (procjena). Sa stereo muzikom AAB bi bio ~80 MB.

## 6. Koraci (efekti, bez izmjene koda)

Radi grupu po grupu (P1 UI, P1 Arena, P1 Run), jedan commit po grupi.

1. **Preuzmi** Kenney Interface Sounds, Impact Sounds i RPG Audio u folder van repoa (npr. `Downloads/kenney/`). Otvori `License.txt` u svakom zipu: mora pisati CC0.
2. **Freesound:** prijavi se, uključi filter licence CC0. Za svaki preuzeti zvuk odmah upiši red u log (§ 3.5): URL, autor, datum.
3. **Slušaj i izaberi** 2–3 kandidata po id-u (§ 3.3). Slušaj uz muziku sezone, ne sam zvuk.
4. **Obradi u Audacityju:**
   - Tracks → Mix → Mix Stereo Down to Mono; Project Rate 44100 Hz (mjerenje računa s 44,1 kHz, `scripts/audio/dsp.py:11`).
   - Odsijeci tišinu na početku: napad u prvih ~5 ms (inače tap kasni).
   - Kratak fade-out na kraju; bez klika.
   - Effect → Normalize: vrh **−1 dBFS**. Važno: `--measure` smije pojačati najviše do `db` −0,5 (`MAX_DB`, `sfx_gen.py:476`); tih fajl bi ostao tih.
   - Export → WAV, **16-bit PCM** (ne 24-bit, § 5.1).
   - Isto ffmpeg-om: `ffmpeg -i ulaz.ogg -ac 1 -ar 44100 -sample_fmt s16 ui_tap_1.wav` (bez normalizacije i reza).
5. **Kopiraj** u `game/assets/audio/sfx/`. Isto ime zamijeni stari fajl. Varijante: `coin_1.wav`, `coin_2.wav`… Ako stari `coin.wav` više ne treba, obriši njega i njegov `.import`.
6. **Katalog** (`game/data/audio/sounds.json`), za taj id:
   - `"source": "real"`, `"origin"`, `"license"` (§ 3.5);
   - lista `files` ručno (varijante);
   - `sec` ručno (generator ga ne mijenja za `real`). Za `lane` mora ostati 0,15–0,25 s i kategorija `game` (`fix_tel6_smoke.gd:60–62`).
7. **Izmjeri:** `python scripts/audio/sfx_gen.py --measure` → upiše `db` do cilja kategorije (ui −23, soft −21, game −18, reward −16, big −15; `TARGET` `:471`).
8. **Import:** `.\scripts\godot-import.ps1`. Commitaj WAV + `.import` (ostaje `compress/mode=2`).
9. **Budžet:** prije prvog P1 commita dići `AUDIO_BUDGET_KB` (`audio_smoke.gd:14`), npr. na 12288 (pitanje 6). Inače `audio_smoke` pada.
10. **Testovi:** `.\scripts\smoke-all.ps1 -Filter "audio|settings_screen|run_pause_sound|journal_claim|fix_tel6"`:
    - `audio_smoke` — katalog, svaki fajl se učita i svira, budžet, svaki id ima poziv u kodu, Pip događaji, muzika;
    - `fix_tel6_smoke` — `lane` (kategorija, dužina, ton lijevo / desno);
    - `journal_claim_smoke` — claim mora čuti `seed_pick`, `gift` i `reward_tick`;
    - `settings_screen_smoke`, `run_pause_sound_smoke` — slideri i mute na busovima.
    - GUT nema testove zvuka.
11. **Slušaj na telefonu** (zvučnik pa slušalice): tura iz [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]] (10 tačaka). Pitanja: iritira li tap poslije 50 klikova, ima li zvuk „tijelo" iznad ~200 Hz, zamara li coin.
12. **Miks:** ciljevi ostaju — cijeli miks oko −20 LUFS, vrh ≤ −0,7 dBTP (Master limiter −1 dB). Zvuk koji „ispada": ručno `db` u katalogu (`TRIM` u `sfx_gen.py:474` važi samo za sintezu).
13. **Prije uploada:** `scripts/release-check.ps1` → `RELEASE OK`. Pa red u `play-uploads.md` i bilješka u `changelog.md`; u [[04-experience/audio-direction|audio-direction]] ažuriraj „Izvori i licence".

Ambijent (I2) i nova berba (`field_pick`) traže kod — to nije dio ovih koraka.

## 7. Pitanja za vlasnika

1. **Muzika sada ili samo efekti?** Preporuka: sada efekti (P1, pa P2 po sluhu) i ambijent; muzika poslije, po muzika-brief (8 home tema prvo).
2. **Ambijent prati koji slider?** Preporuka: **Music** (bus `Ambience` → `Music`). Ko utiša muziku zbog svog podcasta, ne želi ni pozadinu. Efekti su povratna informacija i ostaju na SFX.
3. **Ambijent na cijelom hubu ili samo na Home stranici?** Preporuka: cijeli nivo `home` (Home, Camp, Shop, Journal, loot). Jedno mjesto u kodu, bez promjene na svaki swipe; tih je.
4. **Plaćeni paket?** Preporuka: **ne treba** za efekte i ambijent; Kenney + freesound CC0 pokrivaju P1, P2 i 8 ambijenata. Novac tek za muziku (kompozitor ili AI plan). Sonniss samo kao rezerva, uz sačuvanu licencu te godine.
5. **Credits za Kenney / freesound?** CC0 ne traži. Preporuka: da, jedna linija u `CREDITS` (zahvala, nije obaveza) — mala izmjena koda.
6. **Budžet `audio_smoke` (8192 KB izvornih fajlova, ostalo 519 KB)?** Preporuka: dići na 12288 KB uz ovaj plan. U paketu raste samo ~2,3 MB, jer je WAV tamo QOA.
7. **Kako bilježiti izvor u katalogu?** Preporuka: `"source": "real"` + nova polja `origin` i `license` — bez izmjene generatora. Druga opcija: promijeniti dvije provjere (`sfx_gen.py:621`, `music_gen.py:710`) da sve osim `synth` bude „pravo".
8. **Pip i Nibbs glasovi ostaju sinteza?** Preporuka: da (P3), dok ne bude jedan glas za oba lika.
9. **Berba dobija svoj zvuk (`field_pick`)?** Preporuka: da, u P2 — jedna linija koda (`season_field.gd:340`) i jedan red u katalogu. Berba je drugačiji trenutak od uzimanja sjemenke u Areni.

## 8. Šta nije provjereno

- `kenney.nl` i `opengameart.org` nisu se otvorili iz oblaka. Licence su potvrđene pretragom; prije preuzimanja provjeri stranicu i `License.txt`.
- Tačna imena fajlova u Kenney zipovima.
- Tačan oblik CC0 filtera u URL-u freesounda (uzet iz foruma). Ako ne radi: u pretrazi izaberi License → Creative Commons 0.
- Uslovi Sonnissa za godinu koju bi preuzeo.
- Veličina instalacije builda 22 (poznato: build 20 = 46,4 MB, AAB builda 22 = 69,5 MB).
- Kako ambijent stvarno zvuči na −18 / −8 dB na telefonu — odluka uhom.

## Povezano

- [[04-experience/_index|_index]]
- [[04-experience/audio-direction|audio-direction]]
- [[04-experience/zvuk-izvjestaj|zvuk-izvjestaj]]
- [[04-experience/muzika-sezone|muzika-sezone]]
- [[04-experience/design-drafts/muzika-brief|muzika-brief]]
- [[06-production/plan-build-22|plan-build-22]]
- [[01-vision/design-pillars|design-pillars]]
- [[05-technical/performanse|performanse]]
- [[06-production/build-25/dizajn-build-25|dizajn-build-25]] (§ 4.6: I1 + I2 u buildu 25)
- [[06-production/build-25/sezona-9|sezona-9]]
