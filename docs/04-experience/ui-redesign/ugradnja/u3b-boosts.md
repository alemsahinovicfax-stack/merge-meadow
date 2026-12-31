---
type: tehnicko
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, boosts, u3b, shop, home, fps]
povezano:
  - _index
  - plan-ugradnje
  - shop-boosters
  - fps-budzet-godot
  - greske-katalog
ai_sažetak: U3b · Boosts — 4 traka (Auto Merge, Magnet, Twin Seeds, Loot Boost) imaju isti pregled (BoostTrackSheet, pozornica u petlji, nivoi 1–4, kupovina u dva tapa) iz Shopa i s Homea; Shop kartica traka po ugovoru s U3a (make_shop_card); Home Boosts lista je u krugu 8 prešla na jezik Shopa (vinjeta iz istog keša, crtice, Shop dugme, jedan tap); fali → uvijek Camp (BoostMissingRoute).
---

# U3b · Boosts: 4 traka u Shopu i na Homeu — izvještaj

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · plan: `plan-ugradnje.md` § 6.6b · spec:
`design/ui-redesign/shop-boosters/spec.md` (krug 7 § 2–2c, krug 8 § 2b) · FPS pravila: [[fps-budzet-godot]] § 9.

Grana `claude/redesign-u3b-boosts` (od integracije `2bd8bff`), nije pushana.

## Urađeno

### Krug 7 — pregled traka i Shop kartica

| Fajl | Šta |
|---|---|
| `scripts/visual/ui_boosts.gd` (`UiBoosts`) | tokeni (vinjeta 980 × 300, pozornica, oznake), tekstovi (engleski, tačno kao spec), `kept_note`, `fine_text`, `try_buy` (zove `GameState.try_upgrade_*`, isto kao Home) |
| `scripts/ui/boosts/boost_track_sheet.gd` (`BoostTrackSheet` extends `ShopSheet`) | pregled traka: zaglavlje, pozornica, čipovi nivoa 1–4 (ostali trakovi Lv 0 u pregledu — odluka 16), dugme kupovine u dva tapa (odluka 15), red „Uses flowers saved for …”; `for_host(host, from)` = jedan sheet po domaćinu (Shop školjka ili Home); `prewarm_step` gradi pozornice u komadima |
| `scripts/ui/boosts/boost_stage*.gd` | pozornice: `BoostStage` (osnova: `prepare_tick`, `seek`, `set_level`, Reduce motion = mirne slike na Timeru 2,4 s), `boost_stage_automerge.gd` (Arena isječak), `boost_stage_run.gd` + `magnet` / `twin` / `loot` (staza trke) |
| `scripts/ui/boosts/boost_track_card.gd` (`BoostTrackCard` extends `ShopCard`) | Shop kartica traka po ugovoru s U3a: `make_shop_card(track) -> Control`; pečena vinjeta (SubViewport → ImageTexture, jedan komad po frejmu, statički keš „trak\|nivo\|sezona”), oznaka nivoa, „▶ Preview”, crtice, dugme u dva tapa |
| `scripts/ui/boosts/boost_buy_button.gd` (`BoostBuyButton` extends `ShopBuyButton`) | lice „cvijeće + coini” u svim stanjima; od kruga 8 statičko `draw_face` dijele Shop i Home |
| `scripts/ui/boosts/boost_missing_route.gd` (`BoostMissingRoute`) | fali cvijet ili coini → tres, `ui_denied`, pa **Camp** (nikad Shop); zovu ga Shop kartica, pregled iz Shopa, pregled s Homea i Home cijena (`main_menu._route_missing_to_camp`) |
| `scripts/ui/main_menu.gd` (samo Boosts dio) | tap na Home karticu van cijene → isti pregled (`from = home`, sezona polja); pregled se gradi dok je Boosts sheet otvoren (`_boost_prewarm`, 450 ms poslije ulaza, komad po frejmu); Boosts sheet ispod pregleda `visible = false` |

### Krug 8 — Home Boosts lista jezikom Shopa (vlasnik, 2026-12-29)

Mockup: `design/ui-redesign/shop-boosters/png/krug8/` (k8-home, k8-home-max, k8-home-short, k8-home-opening + k8-home-preview, k8-home-bought, k8-home-route, `1920/k8-home.png`). Spec § 2b „Krug 8”.

Jedna kartica za oba mjesta nije išla: Home ugovor (testovi, `main_menu`, b24 alati) je širok — imena čvorova, `get_upgrade_card`, let cvjetića #17, `PriceButton` API. Zato je `UpgradeCard` ostala klasa Home kartice, ali crta **isti jezik i iste dijelove** kao Shop kartica:

- **Vinjeta** — isječak iste pečene slike kao na Shop kartici (`BoostTrackCard.vignette_step` / `cached_vignette`, zajednički keš i zajednički red „jedan komad po frejmu za sve kartice traka”). Ista slika se peče jednom, bez obzira gdje je igrač prvo vidi. Dok se peče: ikona boosta na boji pozornice.
- **Kartica** — `UiShopV2.card_style` (bijela, rub 4, radius 36, tvrda sjena), krem „yours” na Lv 4; oznaka „Lv 2” / „Off”, ▶; ime 52 + 4 crtice (kao Shop); efekat „Reach 150 → [205]” ili „Top level”.
- **Fali** — isprekidan roze chip „2 / 5” (cvijet) i / ili „300 / 500” (coini), jezik Camp ghosta. Red „Need …” ispod dugmeta je nestao.
- **Cijena** — `UpgradePriceButton` crta lice Shop dugmeta (`BoostBuyButton.draw_face`): zlatno, disk cvijeta + broj │ coin + cijena; fali = ravno; Max = „✓ Max”; kupljeno = „✓ Lv N” + prsten. I dalje **jedan tap** (odluka 15). Znak rijetkosti na disku (Settings „Rarity shapes”) crta zajedničko `draw_flower_disc` — sad ga ima i Shop dugme.
- **Sheet** — stranica `#FBEDD7`, rub tinte 6, gornji radius 64, ručka 140 × 14; zaglavlje: mint pločica 124 s dvostrukom strelicom, „Boosts” 64, „Levels for **sezona**” 38, krug „×” 112 desno. Napomena o čuvanom cvijeću je pilula s katancem (`icon_lock_ink`) u razmaku iznad kartica (kartice se ne pomjeraju; tekst i `get_upgrade_kept_note()` isti). Visina ostaje 1486 (`UiHomeField.SHEET_UPGRADES_H`).

**Šta se promijenilo u Home ugovoru** (sve ostalo ostaje: `_open_upgrades_sheet()`, `get_upgrade_card(kind)`, `%MagnetButton` / `%…Title` / `%UpgradesTitle` / `%UpgradesPanel` / `%UpgradesVBox/Cards` / `TitleGap/KeptNote`, djeca kartice `BoostIcon` / `Desc` / `LevelPips` / `Effect`, `effect_text()`, `level_text()`, stanja i `label` dugmeta, `has_hint()` / `hint_text()`, `flower_point()` / `coin_point()`, `nudge()`, let #17):

| Prije | Sada |
|---|---|
| `%UpgradesCloseButton` = `PopupButton` „Close” 132 na dnu sheeta | isti čvor, skripta `boost_sheet_close.gd` (krug „×” 112 u zaglavlju); `@onready` tip `HubPressable`; `main_menu.tscn` mijenja samo skriptu i min. veličinu tog čvora |
| `upgrades_title` u pilulici „SeasonTitle” | u redu „Levels for …” u zaglavlju `BoostsHead`; tekst je i dalje tačno ime sezone; čvor „SeasonTitle” više ne postoji (b23/b24 capture ga traže preko `_find`, bez njega preskoče) |
| `Desc` vidljiv | `Desc` postoji s tekstom, ali je skriven (vinjeta i pregled pričaju šta boost radi) |
| tačke nivoa `PIP` / `PIPS_H` | crtice `DASH` (40 × 20) / `TOP_H`; `FlyTarget` je na crtici novog nivoa |
| `set_done()` „Done” | `set_done("Lv N")` iz `main_menu`; prazno i dalje daje „Done” |
| dugme 300 × 132 + red „Need …” | dugme puna širina kolone (≥ 300 × 132), red „Need …” je chip u efektu kartice |

### Popravke koje su testovi našli (2026-12-31)

| Šta | Uzrok | Popravka |
|---|---|---|
| Pozornica vinjete se vrtjela (`_process` uključen); svaka pripremljena pozornica ispod Boosts sheeta trošila je `_process` svaki frejm | Godot sam upali `_process` na `READY` kad skripta ima `_process`; `set_process(false)` iz `_init` ne važi | `BoostStage._notification(READY)`: `_process` samo dok svira (`play()`), nikad za vinjetu |
| Prvi komad pripreme pozornice: 220–750 ms (debug) | hladni `load()` skripte pozornice = kompajliranje (`boost_stage_run.gd` 746 ms, `automerge` 572 ms, `magnet` 220 ms) u frejmu pripreme | `BoostTrackSheet.stage_script(track)`: `ResourceLoader.load_threaded_request`, `prewarm_step` čeka idući frejm dok se skripta učitava; isto peć vinjete (`BoostTrackCard`). Tap prije kraja pripreme i dalje čeka (kao i prije) |
| Promjena sezone usred prve pripreme pozornice staze → `add_child` na `null` u svakom frejmu (`prepare_all` u beskonačnoj petlji, log 878 MB) | `_season_changed` je zamijenio red poslova kraćim sezonskim redom, bez `nodes` / `pools` / Pipa | promjena sezone tokom prve pripreme čeka njen kraj (`_season_pending`), pa sezonski red; `prepare_all` ima osigurač 10 s |
| Hladni JSON pickupa + atlas u jednom komadu (~75 ms) | posao `data` je učitavao sve odjednom | posao `pick_json` (JSON), `data`, `kit` (UiSeasons, Home ga već drži), atlas pickupa u pozadini (`load_threaded_request`, `art` čeka) |
| Ljuska Auto Merge pozornice 24 ms | `ArenaMeadowBg.set_season` → hladni kit polja (UiSeasons JSON) | faza `SEASON_DATA` prije `SHELL` (nedjeljiva, kao `MUNCHER_DATA`) |
| Home kartica 290 umjesto 288 → panel 6 px viši od 1486 (`touch_scroll_boosts_smoke`) | vinjeta 242, red imena 58 | vinjeta 332 × 240, red imena 56 |

## Testovi

Sve na čistom saveu, jedan Godot (headless, `--audio-driver Dummy`), APPDATA na kopiji (pravi save netaknut), jedan po jedan.

| Grupa | Rezultat |
|---|---|
| GUT (cijeli) | **752 / 752**, 11 603 asserta (uklj. `test_upgrade_flight`, `test_boost_tracks`) |
| Moji smokeovi | `boost_missing_to_camp_smoke` ✓ (i Reduce motion ✓), `upgrade_sheet_v2_smoke` ✓ (i Reduce motion ✓), `boost_track_sheet_smoke` ✓, `boost_track_sheet_arena_smoke` ✓, `boost_track_sheet_run_smoke` ✓, `boost_same_level_smoke` ✓, `touch_scroll_boosts_smoke` ✓ |
| § 5.3 — U3b čuva zelenim | `boost_price_smoke` ✓, `upgrades_per_season_smoke` ✓, `loot_boost_twin_smoke` ✓, `home_field_overlay_smoke` ✓ (panel 1486), `season_meadow_smoke` ✓, `fix_tel8e_capture` ✓, `fix_tel9d_capture` ✓ |
| § 5.3 — mješoviti (UZ) | `coin_offers_smoke` ✓, `iap_off_smoke` ✓, `ember_fen_smoke` ✓, `fixes_1016_smoke` ✓, `text_clip_audit_smoke` ✓, `audio_smoke` ✓ |
| Tuđi koji otvaraju Boosts sheet | `rarity_marks_smoke` (U1) ✓ — znak rijetkosti na Home cijeni |
| Kompajliranje | `u3b_compile_check`: 41 skripta, 0 grešaka (privremeni alat, nije commitan) |

- **Pravi dodir** (`InputEventScreenTouch` / `TouchDrive`): `touch_scroll_boosts_smoke` (Shop lista i Boosts sheet: povlačenje ne otvara pregled, malo povlačenje vraća sheet), `upgrade_sheet_v2_smoke` (kupovina prstom, „×” u zaglavlju zatvara sheet), `boost_track_sheet_smoke` (čipovi nivoa, kupovina u dva tapa, zatvaranje: „×”, Esc, povlačenje, veo).
- **Reduce motion:** pregled = mirne slike na Timeru 2,4 s, `_process` isključen (`boost_track_sheet_smoke` § 7, run i arena smoke, bench `rm`: main 0,11–0,13 ms); Home let cvjetića i kupovina (`upgrade_sheet_v2_smoke` i `boost_missing_to_camp_smoke` s Reduce motion).
- **Slike** (prozor van ekrana, `boosts_matrix_capture.gd`): Home Boosts lista, kupljeno, Max, pregled sva 4 traka, Reduce motion, Shop kartice, napomena o čuvanom cvijeću — 16:9 i 20:9.

**Izmjene u testovima** (sve u mom paketu):

- `-s` kompajliranje (#381): klase kroz `K_Klasa = load(...)`, lokalni `TRACKS` umjesto `GameState.UPGRADE_TRACKS` — 8 smokeova / alata.
- `upgrade_sheet_v2_smoke`: „×” u zaglavlju (vidljiv, ≥ 96 px, iznad kartica, pravi dodir zatvara); trajanje leta se mjeri od starta leta (`UpgradeCard.flight_started_ms`), ne od kraja dodira.
- `boost_track_sheet_smoke`: čeka kraj `SheetSlide`; 80 ms između tapova (cooldown `ui_tap`); priprema: nedjeljiva hladna učitavanja posebno, najviše 2 % koraka preko 12 ms.
- `boost_track_sheet_run_smoke`: Pip i kit sezone učitani kao u igri; po poslu medijan, dva prolaza; `_render` p98.
- `boost_track_sheet_arena_smoke`: bez `as ArenaSeedChip` (`-s`); dužina petlje Lv 0/1 = 17,879 s (kao `arena.js`: let drugog para je duži od 2·I + 1,4); po fazi medijan, hladno i toplo; `SEASON_DATA` i `MUNCHER` nedjeljive.
- `test_upgrade_flight`: cilj leta je crtica novog nivoa.

## FPS

`scripts/dev/redesign_real_boosts_bench.gd`, prozor van ekrana, SubViewport 1080 × 2400, vsync isključen,
3 ponavljanja, A i B naizmjenično (isti šum pogodi oba). Laptop je bio zauzet (3–4 Godota drugih sesija,
opterećenje 80–115 %), zato su ovo **medijani** tri ponavljanja, u ms. Sirovi CSV: `scratchpad/bench_u3b.csv`
(nije u repou).

**Home Boosts lista (krug 8)** — A = stara lista (`UpgradeCard` iz `HEAD`, kopija u `scripts/dev/_u3b_old/`, nije commitana), B = nova:

| Mjera | A staro | B novo | Napomena |
|---|---|---|---|
| mirovanje: GPU / render CPU | 1,85 / 2,74 | 3,09 / 4,00 | 4 vinjete (teksture 980 × 300) umjesto ikona; ispod 16,7 ms s velikom rezervom |
| mirovanje: main prosjek / max | 0,08 / 0,69 | 0,11 / 2,16 | ništa ne radi u `_process` |
| draw calls | 202 | 181 | manje poziva (dugme i chip crtaju jedan `_draw`) |
| gradnja 4 kartice (poziv) | 9,25 | 15,36 | kartice su u `main_menu.tscn`: gradnja je pri učitavanju Homea, ne na tap |
| pečenje 4 vinjete: najgori main po frejmu | — | 12,9 (hladno 47,9) | jednom po (trak, nivo, sezona) u sesiji, poslije iz keša; dio je čitanje slike s GPU-a (`get_image`) |

**Pregled traka (krug 7, isti za Shop i Home)**:

| Mjera | Auto Merge | Magnet | Twin Seeds | Loot Boost |
|---|---|---|---|---|
| petlja Lv 1: GPU / main | 4,33 / 0,59 | 4,22 / 0,77 | 3,65 / 0,89 | 3,92 / 0,96 |
| petlja Lv 4: GPU / main | 4,64 / 0,70 | 4,80 / 1,00 | 3,92 / 0,88 | 3,88 / 0,92 |
| Reduce motion: main (bez `_process`) | 0,12 | 0,11 | 0,12 | 0,13 |
| priprema: najveći korak / frejmova | 5,90 / 219 | 6,13 / 225 | 4,90 / 202 | 5,23 / 212 |
| otvaranje: poziv / main prvog frejma | 8,43 / 29,4 | 8,06 / 23,2 | 7,60 / 22,9 | 6,31 / 17,7 |

- **Priprema:** komadi ≤ 2,5 ms osim nedjeljivih: gradnja riga Pipa (`UiPip._ready`, ~5 ms toplo) i Munchera (`MuncherRig.build`, ~5 ms) i hladna jednokratna učitavanja (JSON pickupa ~11 ms, kit sezone, prva tekstura). Skripte pozornica se učitavaju u pozadini (prije: jedan komad 220–750 ms).
- **Otvoranje pregleda — otvoreno:** prvi frejm poslije tapa ima 17–29 ms maina (laptop, zauzet). Gradnje nema (sve je pripremljeno), ali pozornica se tada **prvi put crta** (dotad je `visible = false`). Prijedlog za sljedeći krug: jedno crtanje pozornice van vidnog polja na kraju pripreme, da se taj trošak plati u praznom frejmu.
- **Pečenje vinjete:** `get_image()` čeka GPU. Prijedlog za sljedeći krug: držati `ViewportTexture` (SubViewport ostaje, `UPDATE_DISABLED`, pozornica se oslobodi) — bez čitanja slike.
- Pravila § 9: nema `clip_children`; na tap se ništa ne gradi; `_process` samo dok svira (popravljeno — vidi „Popravke”); Reduce motion = Timer 2,4 s i mirne slike; vinjete pečene; Boosts sheet ispod pregleda `visible = false`.

## Za katalog (rezervisani brojevi #380–389)

Prijedlozi za `greske-katalog.md` (koordinator upisuje; ovdje samo tekst):

- **#380 — dijete s `_init` gasi `_init` roditelja (GDScript 4.7).** `BoostTrackSheet extends ShopSheet` je imao svoj `_init` bez `super()`. `ShopSheet._init` (veo, panel, body) se nije izvršio, pa je `_ready` pukao na `null` (`_veil.color`, `body.add_child`). Komentar „roditelj se zove implicitno” je bio pogrešan. **Pravilo:** svaki `_init` u klasi čiji roditelj ima `_init` počinje sa `super()`.
- **#381 — `UiShopV2` (i sve što je imenuje) ne smije u `-s` smoke.** `ui_shop_v2.gd:238` zove `IAPManager.owns_product` po imenu. Smoke koji napiše `UiShopV2.COINS_CONFIRM` ne prođe kompajliranje („Identifier not found: IAPManager”), a ipak ispiše „OK”. Ista porodica kao #46; vrijedi i za `UiBoosts`, `BoostTrackCard`, `BoostTrackSheet`, `BoostStage*`. Popravka u U3b smokeovima: `K_Klasa = load(...)` u `_initialize`, tipovi `Control`, `is Klasa` → `K_Klasa.instance_has(x)`, `GameState.UPGRADE_TRACKS` → lokalna konstanta. Važno za druge pakete: `shop_shell_smoke`, `coin_offers_smoke`, `iap_off_smoke` i ostali `-s` smokeovi koji imenuju `UiShopV2` imaju isti rizik (provjeriti njihov log na „Compile Error”).
- **#382 — pečenje SubViewporta u headless modu.** Dummy renderer vrati `null` iz `get_image()` (`Parameter "t" is null` po frejmu). Pečenje vinjete u headless modu odmah vrati „nema slike” (boja pozadine), a slike se provjeravaju u prozoru van ekrana.
- **#383 — null u kešu pečenja = gotovo.** Bez pozornice (ili headless) keš drži `null` za ključ, inače bi kartica pekla iznova svaki frejm.
- **#384 — kartica s `MOUSE_FILTER_PASS` pod sheetom koji se vuče.** Tap na kartici se poništava i kad se kartica sama pomjeri ispod prsta (globalni y pri pritisku ≠ pri puštanju), ne samo kad prst pređe prag.
- **#385 — `ShopSheet` veo i zaglavlje u testu traže emulirani miš** (`TouchDrive.phone`) — dodir bez njega ne stigne do `gui_input` veila.
- **#386 — keš vinjete po nivou i sezoni.** Ključ „trak\|nivo\|sezona”; nova sezona ili nivo pravi novu sliku, a stara ostaje dok nova ne bude gotova (nema praznog okvira).
- **#387 — promjena sezone usred prve pripreme pozornice → beskonačna petlja grešaka (pravi bag u kodu igre).** `BoostStageRun._season_changed()` je usred prve (pune) pripreme zamijenio red poslova kraćim sezonskim redom (bez `nodes` / `pools` / Pipa). Posao `_job_picks` je onda zvao `add_child` na `null` u svakom frejmu, a `BoostStage.prepare_all()` (`while not prepare_step()`) se nikad nije završio. Smoke `upgrade_sheet_v2_smoke` je ispisao 878 MB, wrapper je to držao u memoriji (5,6 GB RAM-a) i čuvar je ugasio Godote svih sesija (2026-12-31, 01:03). U igri: Home pregled otvoren odmah poslije promjene sezone. **Popravka:** promjena sezone tokom prve pripreme samo zapamti `_season_pending` i sezonski red ide tek kad je puni red gotov (`_full_done`); `prepare_all()` staje poslije 10 s uz `push_error`. **Pravilo:** kraći red smije zamijeniti puni tek kad je puni jednom gotov, a svaka petlja `while not step()` ima osigurač vremena.
- **#388 — kit `setBuy` je brisao `className`** (izgubljena klasa `uface` na Home dugmetu). Postavljaj stanje preko `classList`, ne preko `className`.
- **#389 — Godot upali `_process` na `READY`.** Skripta koja ima `_process` dobije `set_process(true)` kad čvor uđe u stablo; `set_process(false)` u `_init` se poništi. Pozornica vinjete je vrtjela petlju, a sve pripremljene pozornice ispod sheeta su trošile `_process` svaki frejm. **Pravilo:** stanje `_process` postavi u `_ready` / `NOTIFICATION_READY` (ili poslije ulaska u stablo), ne u `_init`.

Dodatno (prijedlozi bez broja, koordinator dodjeljuje):

- **Hladni `load()` velike skripte je kompajliranje** (debug: `boost_stage_run.gd` 746 ms, `boost_stage_automerge.gd` 572 ms). Skripta koja se prvi put učitava usred „pripreme u komadima” obori cijeli budžet jednim komadom. **Pravilo:** skripte koje se prave tek po potrebi učitaj kroz `ResourceLoader.load_threaded_request` i uzmi ih kad je status `LOADED` (`BoostTrackSheet.stage_script`).
- **Restart laptopa ubija pozadinske zadatke i podagente** (bilo #387). Poslije restarta provjeri bravu (`godot.lock`) i stanje: zadaci se ne nastavljaju sami.
- **Ispis Godota u testnom wrapperu nikad u memoriju** (uz #387). `ReadToEndAsync()` / `StringBuilder` drže cijeli ispis: 878 MB teksta = 5,6 GB RAM-a. U3b wrapper sada piše red po red direktno u log fajl, u memoriji drži samo 60 filtriranih redova, kod 50 MB ispisa ili 2,5 GB RAM-a gasi **svoje stablo** procesa (`taskkill /T`: `Process.Kill()` gasi samo `_console.exe`, pravi Godot je njegovo dijete i ostane živ) i briše Godotov `user://logs/godot.log` veći od 20 MB (rotira se, pa bi i on rastao). Provjereno skriptom koja ispisuje 80 MB: ugašen na 47,9 MB, wrapper najviše 120 MB RAM-a, bez zaostalog Godota.
- **Headless tap i cooldown zvuka.** `TouchDrive.tap` traje 4 nezaključana frejma (par ms); `ui_tap` ima `cooldown_ms` 40 → svaki drugi tap u testu je tih. Test čeka ≥ 80 ms između tapova (čovjek ne tapne dva puta za 40 ms).
- **„Otvoren” sheet ≠ kraj ulaza.** Panel je na 1 px od vrha prije nego `SheetSlide` javi `finished` (tek tada `opened` pušta pozornicu). Test čeka `not SheetSlide.is_running_on(panel)`.
- **Mjere vremena na zagušenom laptopu.** S 3–4 Godota drugih sesija (opterećenje ~100 %) Windows otme nit na 10–120 ms u nasumičnom komadu. Najveći komad od 75 skoro uvijek padne na posao s najviše komada. Robusno: po poslu medijan (≥ 3 komada), jednokratni posao pada samo ako je spor u dva prolaza; `_render` p98, max se samo ispisuje.

## Za UZ

- **U3a:** `shop_page_boosters.gd` uzima karticu traka sa `BoostTrackCard.make_shop_card(track)` i poslije kupovine ili promjene sezone zove `refresh()` na kartici. Naslove sekcija crta U3a. `boost_track_section.gd` (ako je ostao u U3a grani) više ne treba.
- **Tokeni:** Shop kartica traka koristi Godot tokene (`BORDER` 4, `RADIUS_PREVIEW` 24), ne kit 6 / 34. Home kartica (krug 8) koristi iste.
- **`main_menu.gd` (samo Boosts dio) i `main_menu.tscn` (samo čvor `UpgradesCloseButton`):** zaglavlje `BoostsHead`, „×”, pilula napomene s katancem, vinjete Home kartica u `_boost_prewarm`, `set_done("Lv N")`. Ako drugi paket dira `main_menu.tscn`, sukob je samo u tom čvoru i u jednom `ext_resource` redu.
- **U3a / svi koji prave pregled:** skriptu pozornice uzimati kroz `BoostTrackSheet.stage_script(track)` (pozadinsko učitavanje), ne `load()` u frejmu pripreme.
- **Otvoreno za sljedeći krug (FPS):** prvi frejm otvaranja pregleda 17–29 ms (prvo crtanje pozornice) i čitanje slike pri pečenju vinjete (~8–13 ms toplo) — prijedlozi su u § FPS.
- **Zajednički docovi (koordinator):** spec § 2b krug 8 je u ovoj grani; red u `changelog.md` („U3b: 4 traka u Shopu i na Homeu, Home Boosts lista jezikom Shopa”); `CHECKPOINT.md` ne diram.
