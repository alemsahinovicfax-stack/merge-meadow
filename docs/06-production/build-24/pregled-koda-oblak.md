---
type: tehnicko
status: draft
milestone: M8
tags: [build-24, pregled-koda, greske, qa]
povezano:
  - arena
  - run
  - journal-sezona
  - sjemenka-sedmice
  - notifikacije
  - tezina-levela
  - greske-katalog
ai_sažetak: "Statički pregled builda 24 (2026-12-25, oblak, bez izmjene koda): diff build23-integration...build24-integration (281 fajl), 3 srednje greške (tagline preko vijenca pune livade, tap kroz zalijepljeno zaglavlje Journala, sjemenka sedmice se mijenja usred sedmice za nove igrače), 10 malih, 3 napomene; svaka s fajlom, linijom, scenarijem i prijedlogom popravke. Nema pada igre ni gubitka savea."
---

# Build 24 — statički pregled koda (oblak)

> **2026-12-25.** Samo čitanje. Kod se ne mijenja; popravke radi sesija koja spaja build 24.
> Pregledano: `git diff origin/claude/build23-integration...origin/claude/build24-integration` (281 fajl, +17 364 / −298), commit `ffaa4a7`. Linije su s tog commita.
> Pravila: `CLAUDE.md`, `docs/05-technical/godot/` (scene-node-pravila, konvencije-koda, [[greske-katalog]]).
> Godot nije pokretan. Svaki nalaz je provjeren čitanjem koda. „Potvrđeno“ znači da put kroz kod postoji; „vjerovatno“ znači da zavisi od vremena ili uređaja i treba ga reprodukovati.

## 0. Ukratko

| # | Težina | Šta | Gdje | Status |
|---|---|---|---|---|
| 1 | **srednja** | Tagline sezone se crta preko vijenca pune livade | `season_stage.gd:746-752`, `main_menu.gd:30, 1720` | potvrđeno |
| 2 | **srednja** | Tap na zalijepljeno zaglavlje Journala otvori skriveni red ispod | `collection_journal.gd:680-692` | potvrđeno |
| 3 | **srednja** | Sjemenka sedmice se mijenja usred sedmice (novi igrači, Country Bloom) | `weekly_seed.gd:93-112` | potvrđeno |
| 4 | mala–srednja | Najava zlatnog grma i naljepnice se vide preko menija pauze | `run_bonus_fx.gd:20, 111, 337-350`, `run_controller.gd:971-980` | potvrđeno |
| 5 | mala (važna za podatke) | Izlaz iz runa se broji kao pad za Second wind i analitiku | `run_controller.gd:1013-1020`, `game_state.gd:2168-2170, 2207-2221` | potvrđeno |
| 6 | mala | Oznaka „This week“ uvijek skrati ime cvijeta | `collection_journal_row.gd:405-421` | potvrđeno (mjereno) |
| 7 | mala | Pozadina zalijepljenog zaglavlja ne prati papir albuma | `collection_journal.gd:690, 550-553` | potvrđeno |
| 8 | mala | Naljepnice u runu mogu pokriti prepreku u Pipovoj stazi | `run_bonus_fx.gd:18, 199-201` | vjerovatno |
| 9 | mala | Sjemenka spašena od Nibbsa ostane podignuta poslije vrlo brzog tapa | `arena_seed_chip.gd:299-315, 374-381` | vjerovatno |
| 10 | mala | Izlaz na Back možda ne zakaže podsjetnike | `reminders.gd:85-91` | vjerovatno, provjeriti na telefonu |
| 11 | mala | Tagline mijenja temu fonta svaki frejm prelaza; detalj cvijeta učita T2 sinhrono | `season_stage.gd:747-749`, `flower_detail_sheet.gd:236-242` | potvrđeno / vjerovatno |
| 12 | mala (uspavana) | Second wind pravi novi config objekat svaki frejm | `run_controller.gd:605`, `game_state.gd:2263-2269` | potvrđeno, danas isključeno |
| 13 | mala | Detalj cvijeta klizi preko donje trake tabova | `flower_detail_sheet.gd:70, 150, 172, 433` | potvrđeno (isti obrazac kao Ormar) |
| N1 | napomena | Zaglavlje CSV telemetrije ne dobije nove kolone u starom fajlu (samo debug) | `run_telemetry.gd:76-88` | — |
| N2 | napomena | Komentar analitike kaže „nikad ID“, a `look_buy` šalje id izgleda | `analytics_events.gd:15, 262-276` | nije greška |
| N3 | napomena | `flower_notes.json` nije u testovima iz paketa; `version/code` je još 22 | `release-check.ps1:41`, `export_presets.cfg:47, 548` | prijedlog |

**Nema** pada igre, gubitka savea, pogrešnog tipa `@onready`, konstante 1633 / 1920 ni `FileAccess` na asset s `.import` (§ 3).

---

## 1. Srednje greške

### 1. Tagline sezone preko vijenca pune livade

**Gdje:**
- `game/scripts/ui/season_stage.gd:746-752` — tagline (build 24) na `y = NAME_FIELD_TOP + NAME_FIELD_SIZE + TAGLINE_GAP = 36 + 56 + 12 = 104`, širina 600, centriran, 1–2 reda (~104–176).
- `game/scripts/ui/main_menu.gd:30` (`MEADOW_TROPHY_TOP := 104.0`) i `:1720` — vijenac (build 23, D3) na `y = 104`, centriran, 250 × 183.

```gdscript
# season_stage.gd:749-752
_tagline.size = Vector2(TAGLINE_W, _tagline.get_minimum_size().y)
_tagline.position = Vector2(
	(UiHomeV3.PAGE.x - TAGLINE_W) * 0.5, UiHomeV3.NAME_FIELD_TOP + UiHomeV3.NAME_FIELD_SIZE + TAGLINE_GAP
)
# main_menu.gd:1720
meadow_trophy.position = Vector2((top_chrome.size.x - meadow_trophy.size.x) * 0.5, MEADOW_TROPHY_TOP)
```

**Scenarij:** otvori polje bilo koje sezone u kojoj je svih 13 mjesta izraslo (vijenac se vidi, uzet ili ne). Tekst taglinea ide preko gornjeg dijela vijenca. Tagline je u `TravelLayer` (z 7), vijenac u `TopChrome` (z 6), pa je tekst iznad. Dešava se na svakoj punoj livadi, kod igrača koji su najviše igrali.

**Zašto testovi ne vide:** `journal_detail_smoke` provjerava preklapanje taglinea s pločicama u uglovima, ne s vijencem.

**Popravka (jedna od dvije):**
- vijenac ide ispod taglinea: `meadow_trophy.position.y = tagline_rect.end.y + 8` (`season_stage.tagline_node()` već postoji); osvježiti poziciju kad se tagline promijeni;
- ili sakriti tagline dok je `meadow_trophy.visible`.
- Test: dopuna `meadow_trophy` smokea — rect vijenca i rect taglinea se ne sijeku.

### 2. Tap kroz zalijepljeno zaglavlje Journala

**Gdje:** `game/scripts/ui/collection_journal.gd:680-692` (i kopije u `_season_head` / `_season_header`, `:457`, `:476`).

```gdscript
_sticky = Control.new()
_sticky.name = "StickySeasonHead"
_sticky.z_index = 2
_sticky.mouse_filter = Control.MOUSE_FILTER_IGNORE
...
_sticky_bg.color = UiJournal.PAGE_BG
_sticky_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
```

Sve u kopiji zaglavlja je `MOUSE_FILTER_IGNORE`. Godot bira metu dodira po stablu i filteru, ne po onome što se vidi (katalog #97). Tap na traku zaglavlja (~120 px na vrhu liste) zato ide redu koji je skrolovan ispod nje.

**Scenarij:** skroluj unutar sezone, pa tapni zalijepljeno ime sezone ili „x / 6 kept“. Otvori se detalj cvijeta koji se ne vidi (`DetailZone`, `collection_journal_row.gd:136`). Ako je ispod kristal ★3 koji čeka, `T3ClaimZone` (`:242`) ga uzme bez da igrač vidi šta je uzeo.

**Popravka:** `_sticky_bg.mouse_filter = Control.MOUSE_FILTER_STOP`. Skrol i dalje radi: `TouchScroller` i swipe huba čitaju dodir u `_input`, prije GUI-ja. Test: `journal_detail_smoke` — pravi `InputEventScreenTouch` na zalijepljeno zaglavlje ne otvara detalj i ne mijenja stash.

### 3. Sjemenka sedmice se mijenja usred sedmice

**Gdje:** `game/scripts/economy/weekly_seed.gd:93-112`.

```gdscript
## Kandidati sezone: otključane ★2 / ★3 vrste, redom iz seasons.json.
func candidates(season_id: String) -> Array[String]:
	for type_id in _owner.get_unlocked_loadout_types_for_season(season_id):
		if int(_owner.get_seed_rarity(type_id)) >= 2:
			out.append(type_id)
...
	return list[pick_index(w.x, w.y, order, list.size())]   # posmod(..., count)
```

U Country Bloomu se vrste otključavaju lancem (`SeedUnlockConfig`, `game_state.gd:1486-1491`). ★2 / ★3 su Barn Tulip, Sunfence i Harvest Pumpkin. Kad se otključa nova, lista naraste (1 → 2 → 3), pa se mijenja i `posmod(…, count)`.

**Scenarij:** nov igrač, ista sedmica. U ponedjeljak ima samo Tulip → sjemenka sedmice je Tulip. U srijedu otključa Sunfence → indeks po modulu 2 može biti Sunfence. Naljepnica na Homeu, oznaka u Journalu i bonus ×1,5 skoče na drugu vrstu. To su prvi dani igre, kada igrač najviše gleda nove stvari. Nagrada sedmice (`try_bloom`) se ne može uzeti dvaput, pa nema štete po ekonomiju.

**Usput:** `YEAR_STRIDE := 53` (`:19`). U godini sa 52 sedmice prelaz W52 → W01 skače za 2. Ako sezona ima 2 kandidata, ista vrsta tada ostane dvije sedmice zaredom. Kozmetički, nije greška.

**Popravka (jedna od dvije):**
- birati iz **cijelog** roster-a ★2 / ★3 sezone (stalna lista), a zaključanu vrstu ne prikazivati (ili prikazati kao „?“);
- ili spremiti izbor u save (`weekly_seed.picks[season] = type` za tekuću sedmicu) i ne računati ga ponovo dok traje sedmica.
- Test: GUT `test_weekly_seed` — otključavanje vrste usred sedmice ne mijenja sjemenku sedmice.

---

## 2. Male greške

### 4. Najava zlatnog grma i naljepnice preko menija pauze

**Gdje:** `game/scripts/run/run_bonus_fx.gd:20` (`FX_Z := 45`), `:111` (`z_index = FX_Z`), `:337-350` (`show_herald` s petljom tweena); `game/scripts/run/run_controller.gd:971-980` (`_on_pause_pressed`), `:819-831` (`_end_run`); scena `run_scene.tscn:161-162` (`FlyLayer` z 10). `PopupRoot` (pauza, `RunBanner`, odbrojavanje) je u istom `HUD` CanvasLayeru sa z 0 (`run_controller.gd:1040-1043`).

**Scenarij:** zlatni grm je sekundu iznad ekrana i ispod headera se vidi iskrica najave. Igrač tapne Pauzu. Pauza mijenja samo `_state`; `_update_run_bonus()` (`:1748`) se više ne zove, pa niko ne sakrije najavu. Iskrica pulsira preko zatamnjenog menija pauze dok traje pauza. Isto kod pada u tom trenutku: najava ostane preko banera i uđe u snimak za ekran plijena. Naljepnice („Close!“, „Bush ×2“) do 0,9 s isto idu preko modala.

**Popravka:** `bonus_fx.hide_herald()` u `_on_pause_pressed()` i `bonus_fx.clear()` na početku `_end_run()`. Bolje: `_popup_root.z_index = 60`, da su modali i baneri uvijek iznad efekata (`ScatterBurst` z 40 ima isti problem od ranije).

### 5. Izlaz iz runa se broji kao pad

**Gdje:** `game/scripts/run/run_controller.gd:1013-1020` → `_end_run(true)` → `GameState.finish_run(…, failed = true, …)`; `game/scripts/autoload/game_state.gd:2168-2170` (`_note_fail_streak(played_level, last_failed, …)`) i `:2207-2221`.

```gdscript
func _on_quit_to_camp() -> void:
	...
	_end_reason = "quit"
	_end_run(true)
```

**Scenarij:** igrač na levelu 18 tri puta izađe iz runa preko Pauze → Quit. `note_fail` poveća niz padova kao da je tri puta pao, i šalje se događaj `second_wind` (step 1). Danas je Second wind isključen (`levels.json` `assist.second_wind: false`), pa igrač ništa ne osjeti. Ali odluka BAL-01 (uključiti pomoć ili ne) se donosi baš iz tih podataka, a izlasci ih napuhuju.

**Popravka:** proslijediti razlog do `finish_run` (npr. `quit: bool`) i u `_note_fail_streak` ne brojati izlazak kao pad (niti ga brisati kao prolaz). Analitika `f<L>` iz builda 23 vjerovatno ima isti problem — provjeriti pri popravci. Test: GUT — quit ne mijenja `level_path_domain` niz padova.

### 6. Oznaka „This week“ uvijek skrati ime

**Gdje:** `game/scripts/ui/collection_journal_row.gd:405-421` (`_fit_name`).

Red albuma ima 484 px za ime. Oznaka rijetkosti uzme 44 (ostaje 440), a „This week“ još ~168 (ostaje ~272). Mjereno fontom igre (Nunito 900, 44 px): Harvest Pumpkin 368, Golden Oak Bloom 403, Hoarfrost Rose 325, Crystal Peony 297. Svako ime ★2 / ★3 osim Barn Tulip (220) i Sunfence (195) je šire od 272 px.

**Scenarij:** sjemenka sedmice je skoro uvijek prikazana kao „Harvest Pu…“. Spec ([[sjemenka-sedmice]]) kaže „ime se skrati ako treba“; u praksi je to uvijek. Usput: „Paper Lantern Bloom“ (454 px) je sada skraćen u svakom redu zbog oznake rijetkosti.

**Popravka (odluka dizajna):** oznaka ide u red ispod imena (caption), ili kraća oznaka „Week“ kao na pločici sjemena.

### 7. Pozadina zalijepljenog zaglavlja ne prati papir albuma

**Gdje:** `game/scripts/ui/collection_journal.gd:690` (`_sticky_bg.color = UiJournal.PAGE_BG`, postavi se jednom) i `:550-553` (`_apply_frame` boji `$Bg` i poklopce bojom papira, ali ne `_sticky_bg`).

**Scenarij:** igrač nosi album Night Sky (papir `#F7F4FF`) i skroluje Journal. Preko hladne lavanda stranice stoji topla krem traka. Spec ([[journal-sezona]] § 8.8, tačka 8) kaže da je zaglavlje „na pozadini stranice“.

**Popravka:** u `_apply_frame` dodati `if _sticky_bg != null: _sticky_bg.color = paper`.

### 8. Naljepnice u runu mogu pokriti prepreku ispred Pipa

**Gdje:** `game/scripts/run/run_bonus_fx.gd:18` (`STICKER_ABOVE := 190.0`), `:199-201`.

Naljepnice su neprozirne i centrirane na Pipovu stazu, 153–305 px iznad njega. „Golden bush!“ je ~318 px širok, a staza 270 px. Spec ([[run]] § 5): „iznad Pipa, ne preko njega ni preko prepreke ispred“.

**Scenarij:** Pip uzme zlatni grm; 0,8–0,9 s stoje „Golden bush!“ i „Bush ×2“. Pravilo pravednosti grma čisti samo ±300 px oko grma. Sljedeća prepreka u Pipovoj stazi je obično 300–500 px ispred, pa na 600 px/s zadnjih ~0,3 s prije udarca prolazi iza naljepnica.

**Popravka:** naljepnice pomjeriti više ili u stranu (prema šavu dalje od najbliže prepreke u stazi), ili ih učiniti poluprozirnim. Test: smoke provjera da se rect naljepnice ne siječe s preprekama u Pipovoj stazi (`_check_sticker_rects` danas gleda samo rub ekrana i druge naljepnice).

### 9. Sjemenka spašena od Nibbsa ostane podignuta

**Gdje:** `game/scripts/camp/arena_seed_chip.gd:299-315` (`set_being_eaten`), `:374-381` (`_end_drag`), `:388-397` (`_tween_pose`); `DRAG_LIFT_SEC := 0.12`, spašavanje traje 0,15 s.

**Scenarij:** Nibbs jede sjemenku; igrač je pritisne. U istom frejmu je Nibbs pusti (`set_being_eaten(false)`): `_fx_tween` vodi skalu na 1,12 i nagib na −3° za 0,15 s. Igrač pusti prst za manje od ~30 ms i spusti sjemenku na isto mjesto. `_end_drag` ubije samo `_pose_tween` i pokrene novi (0,12 s do 1,0 / 0°), ali ne ubije `_fx_tween`. Kad `_pose_tween` završi, `_fx_tween` još radi i zadnji upiše 1,12 / −3°. Sjemenka stoji na polju kao da je u ruci, dok je nešto drugo ne pomjeri.

**Popravka:** kad je `not on and _dragging`, skalu i nagib voditi kroz `_tween_pose(DRAG_SCALE, DRAG_ROT)` (koji `_end_drag` već zamjenjuje), a u `_fx_tween` ostaviti samo `modulate:a`. Ili `_kill_tweens()` na početku `_end_drag()`.

### 10. Izlaz na Back možda ne zakaže podsjetnike

**Gdje:** `game/scripts/autoload/reminders.gd:85-91`.

```gdscript
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			leave()
```

Projekat ne mijenja `quit_on_go_back` (default `true`). Kad igrač izađe Back dugmetom s početnog ekrana, Godot na Androidu šalje `NOTIFICATION_WM_GO_BACK_REQUEST` i gasi petlju. Nije sigurno da `APPLICATION_PAUSED` stigne prije gašenja, a `WM_CLOSE_REQUEST` se na Androidu ne šalje za Back.

**Scenarij:** igrač je pristao na podsjetnike i izlazi Back dugmetom (ne Home dugmetom). Podsjetnici se ne zakažu, pa igrač ne dobije poruku sutra.

**Provjera:** na telefonu (ili emulatoru): uključiti podsjetnike, izaći Back dugmetom, `adb shell dumpsys jobscheduler | grep mergemeadow` (WorkManager) ili log `last_plan`.

**Popravka ako se potvrdi:** zakazati i u `_exit_tree()` autoloada, ili postaviti `quit_on_go_back = false` i prije `get_tree().quit()` pozvati `Reminders.leave()`. Ne zakazivati na svaki `WM_GO_BACK_REQUEST` (Back se koristi i za zatvaranje prozora u igri).

### 11. Dva mala troška performansi

- **(a) Potvrđeno.** `game/scripts/ui/season_stage.gd:747-749`: `_apply_tagline()` se zove na svakom frejmu prelaza polja. Svaki put `add_theme_color_override` (Label preračuna oblik teksta) i `get_minimum_size()`. Popravka: boju i tekst postaviti samo kad se promijeni `season_id`; svaki frejm pisati samo `modulate.a`.
- **(b) Vjerovatno.** `game/scripts/ui/flower_detail_sheet.gd:236-242`: detalj crta sva tri tiera, a hub unaprijed učita samo T3 (`FlowerAssets.prefetch_rosters`). Prvo otvaranje cvijeta koji igrač ima samo do T1 učita T2 teksturu sinhrono u `_draw` (~6 ms na telefonu, po bilješci u `flower_assets.gd`). Popravka: `FlowerAssets.prefetch([type_id], 2)` kad se gradi red, ili `get_texture` u `open()` prije klizanja.
- FPS A/B oba mjesta pri sljedećem mjerenju.

### 12. Second wind pravi novi objekat svaki frejm (uspavano)

**Gdje:** `game/scripts/run/run_controller.gd:605` (`GameState.get_run_duration()` svaki frejm) → `game_state.gd:2263-2269` → `RunLevelLibrary.with_second_wind()` → `cfg.copy()` (`run_level_library.gd:108-111`).

**Scenarij:** danas nikad (`second_wind: false`). Kad se uključi, svaki frejm svakog runa sa Second windom pravi novi `RefCounted` sa 13 polja. Mali trošak, ali bez potrebe.

**Popravka:** trajanje spremiti jednom u `_apply_run_level_config()`; ne mijenja se tokom runa (Endless vraća INF).

### 13. Detalj cvijeta klizi preko trake tabova

**Gdje:** `game/scripts/ui/flower_detail_sheet.gd:70` (`z_index = 20`), `:150`, `:172`, `:433`.

Dok se sheet otvara, zatvara ili vuče nadolje, dio ispod dna stranice se crta preko trake tabova (GL Compatibility ne reže crtanje izvan roditelja). Ormar (`wardrobe_sheet`, z 45) radi isto na Homeu.

**Odluka:** prihvatiti kao Ormar, ili ograničiti `_drag_y` na `sheet_height()` i spustiti z ispod trake tabova. Usklađeno s katalogom #86.

---

## 3. Napomene

- **N1 · Telemetrija (samo debug).** `game/scripts/run/run_telemetry.gd:76-88` piše zaglavlje samo kad pravi novi `user://balance_log.csv`. Na dev telefonu sa starim fajlom redovi imaju 33 polja ispod zaglavlja od 30, pa `--calibrate` (čita po imenu) ne vidi `golden_bush_seen`, `golden_bush_taken`, `bush_combo_max` dok se fajl ne obriše. Popravka: ako broj polja u zaglavlju nije `FIELDS.size()`, preimenovati stari fajl i početi novi.
- **N2 · Komentar analitike.** `game/scripts/analytics/analytics_events.gd:15` kaže „nikad slobodan tekst ni ID“, a `look_buy` (`:262-276`) šalje `it` = id izgleda iz kataloga. To je kategorija iz kataloga, ne ID igrača ni uređaja, pa Data safety ostaje isti. Samo uskladiti komentar („id iz kataloga, prečišćen kroz `category()`“).
- **N3 · Paket.**
  - `FlowerNotes` čita `res://data/journal/flower_notes.json` kroz `FileAccess`. JSON nema `.import` i izvozi se kao i `seasons.json` (koji se čita isto), pa je u redu. Ali nijedan test iz paketa (`release-check.ps1:41`: `svg_source_smoke`, `touch_scroll_smoke`, `shop_open_smoke`) ne čita bilješke. Prijedlog: u test iz paketa dodati provjeru da `FlowerNotes` vraća bilješku za `clover`.
  - `version/code=22` (`game/export_presets.cfg:47, 548`). Podići prije `release-check.ps1` za build 24 (skripta to i provjerava).

---

## 4. Provjereno i u redu

- **Save:** novi ključevi `weekly_seed` {week, bloomed} i `season_ready` {seen, toasted} su opcioni; stari save bez njih učita prazno stanje (`weekly_seed.gd:37-45`, `season_ready.gd:30-36`). Kozmetika paket 2 koristi postojeće ključeve. `SAVE_VERSION` nije mijenjan.
- **`@onready` i scene:** build 24 ne dodaje nijedan `@onready`. Sve nove `$` / `%` putanje postoje (`collection_journal.tscn`: `ListScroll` je direktno dijete; `main_menu` `BasketButton`; `SeasonHead → SeasonHeader/Count`).
- **Raspored:** nema konstanti 1633 / 1920 u produkcijskom kodu diffa. Najduži novi tekstovi stanu: Second wind pilula ~771 px od 1080; najduži savjet o broju sjemenki ~998 px od 1032; mjehurić sjemenke sedmice (3 reda) ~772 px; tagline najviše 2 reda u 600 px (Home) i 1 red u 706 px (Journal); red kartice sezone s kvačicama ~924 od 1032.
- **Asseti:** 7 `bush_golden_*.svg` imaju `.import`; `fx/sparkle` i `fx/sweat` idu kroz `SvgSource` i imaju ogledala u `data/svg_src/`; svih 136 SVG-ova riga i skinova ima ažurna `.svgsrc` ogledala; ornamenti albuma idu kroz `load()` i imaju `.import`.
- **Run:** jedan zlatni grm po levelu, nikad u tutorijalu; Revive vraća plan; kombo 3 → 5, 4 → 6, 5 → 8; „Close!“ se računa iz interpolisanog vremena dodira; niz korpe broji samo sjeme sa staze; prekidači BAL-01 isključeni.
- **Arena:** spašavanje sjemenke u istom frejmu; vibracija partnera najviše 4/s i poštuje postavku; pilula C8 okida na puštanje i ne blokira swipe huba; weekly bloom radi i za ručno spajanje i za Auto Merge.
- **Journal i detalj cvijeta:** otvara se samo za otkrivene vrste; Back zatvara samo sheet; zatvara se pri napuštanju stranice (#107); skrol se pauzira i vraća; red se ponovo koristi bez dvostrukog spajanja signala.
- **Pip na polju:** sve animacije iz `behaviors.json` postoje u `animations.json`; sezonski klipovi imaju `reduce_motion: expr`; prekidi (tap, poklon, berba) čiste rekvizite.
- **Shop i kozmetika:** NEW se računa iz snimka na početku posjete; tačka taba je `NotifyDot` (IGNORE); `ItemPreview` čeka atlas i čita trenutni skin (#126).
- **Podsjetnici (G5):** plugin `MeadowNotify` se traži preko `Engine.has_singleton`; bez plugina sve je no-op; ključevi u Settings se čuvaju pri spremanju.
- **Analitika:** novi događaji `weekly_bloom` i `look_buy` su u listi `RARE_EVENTS`; svojstva prolaze kroz `category()` i `clampi`.

---

## 5. Redoslijed popravki (prijedlog)

1. #2 (jedna linija, sprječava slučajno uzimanje kristala) i #1 (vidljivo na svakoj punoj livadi).
2. #3 (zbunjuje nove igrače) i #5 (podaci za BAL-01).
3. #4, #7, #9 (male, jedna do tri linije).
4. #6, #8, #13 (odluka dizajna).
5. #10 (prvo reprodukovati na telefonu), #11, #12, N1–N3.

Za svaku popravku: test koji je hvata (GUT ili smoke s pravim dodirom), pa `release-check.ps1`. Ako popravka potroši vrijeme, unos u [[greske-katalog]].

## Povezano

- [[arena]] · [[run]] · [[journal-sezona]] · [[sjemenka-sedmice]] · [[notifikacije]] · [[tezina-levela]] · [[pip-polje]] · [[kozmetika-2]]
- [[greske-katalog]] · [[06-production/_index|← Produkcija]]
