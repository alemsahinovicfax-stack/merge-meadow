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
ai_sažetak: U3b · Boosts — 4 traka (Auto Merge, Magnet, Twin Seeds, Loot Boost) imaju isti pregled (BoostTrackSheet, pozornica u petlji, nivoi 1–4, kupovina u dva tapa) iz Shopa i s Homea; Shop kartica traka po ugovoru s U3a (make_shop_card); Home Boosts lista je u krugu 8 prešla na jezik Shopa (vinjeta iz istog keša, crtice, Shop dugme, jedan tap); fali → uvijek Camp (BoostMissingRoute). Review N-49/50/53/54: „✓ Lv N” ne prima tap, potvrda kroz ShopPurchaseFlow, pozadinski zahtjevi se uvijek preuzmu, sheet pregleda se gradi u komadima po pravilima huba.
---

# U3b · Boosts: 4 traka u Shopu i na Homeu — izvještaj

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · plan: `plan-ugradnje.md` § 6.6b · spec:
`design/ui-redesign/shop-boosters/spec.md` (krug 7 § 2–2c, krug 8 § 2b) · FPS pravila: [[fps-budzet-godot]] § 9.

Grana `claude/redesign-u3b-boosts` (od integracije `2bd8bff`), nije pushana.
Popravke reviewa (N-49, N-50, N-53, N-54): grana `claude/fix-u3b-review` od `2be1d5d` — § Popravke reviewa.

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

## Popravke reviewa (N-49, N-50, N-53, N-54) — 2026-12-31

Review: `docs/06-production/sljedeci-build/review-bug-security.md` (grana `claude/review-bug-sec-e13111` @ `665bca5`), tabela N-49 do N-54.
Grana `claude/fix-u3b-review` od lokalnog vrha integracije `2be1d5d` (U3a, U3b, U4-b, U1, prilagodljiva težina, #242–#245). Nije pushana.
N-51 i N-52 su U3a, a N-53 za U4 i U1 su njihovi paketi — nisu dirani.

| ID | Problem | Popravka (fajl) |
|---|---|---|
| **N-49** (važno, ekonomija) | Poslije kupovine nivoa dugme 0,6 s crta „✓ Lv N”, ali je stanje ispod već sljedeća cijena (`COINS_BUY_FLOWERS`, može se tapnuti). Treći brzi tap naoruža potvrdu koju igrač ne vidi, a četvrti kupi sljedeći nivo. | `boost_buy_button.gd`: dok traje „✓” (`is_buying()`), dugme ne prima tap. Pritisak ne mijenja crtež, ne pušta `ui_tap` i ne šalje `clicked` (`is_tap_blocked`, `_apply_state`, `_tap_sound`, `_emit_clicked`). Tap koji je počeo za vrijeme „✓” ostaje blokiran i ako se pusti poslije. Isto pravilo kao Home cijena (`upgrade_price_button._set_final`). U `_on_buy` kartice i sheeta je dodatna provjera na početku. |
| **N-50** | Potvrda traka (kartica i pregled) imala je svoj token i tajmer od 3 s, mimo `ShopPurchaseFlow`. Promjena taba je nije otkazivala, a moglo je biti više naoružanih odjednom. | U Shopu kartica i pregled idu kroz `flow.request_confirm(id)` (`boost_track:<trak>`, `boost_preview:<trak>`). Istek od 3 s, promjenu taba, `open_sheet` i tuđu potvrdu vodi flow. Kartica se osvježi kroz `refresh_shop`, a pregled sluša `flow.changed` (`_on_flow_changed`). Kupovina i otkazivanje zovu `cancel_confirm` samo za svoj id. Na Homeu flowa nema, pa ostaje lokalni token (Home ima jedno dugme po kartici i jedan pregled). |
| **N-53** (U3b dio) | `stage_script` i `_job_pick_json` / `_job_art` su prvo pitali `has_cached`. Kad pozadinsko učitavanje završi, resurs je u kešu, pa `load_threaded_get` nije pozvan i zahtjev je ostao nepreuzet. | `boost_track_sheet.stage_script`: prvo `load_threaded_get_status`. Dok učitavanje traje, prewarm čeka (tap čeka `load_threaded_get`). Svaki drugi status osim `INVALID` (gotov ili neuspio) uvijek ide kroz `load_threaded_get`, uz `load()` kao rezervu. Novi zahtjev ide kroz `BackgroundLoad.request`, koji pri izlasku preuzme sve. `boost_stage_run`: `_job_pick_json` traži novi zahtjev samo kad ga nema i kad JSON nije u kešu. `_job_art` uvijek preuzme svoj zahtjev. |
| **N-54** | Kartica sama (u `_process`) gradi cijeli `BoostTrackSheet` u jednom komadu, van budžeta i pravila huba. Shop i Home drže svaki svoj sheet. | Izmjereno (tabela niže), pa popravljen trošak frejmova. **(1)** `BoostTrackSheet` se gradi u 7 komada (`build_step`: zaglavlje, pozornica, čipovi 1–2, 3–4, „Preview”, dugme, sitni tekst). `for_host` napravi samo okvir, `prewarm_step` prvo gradi sheet pa pozornice, a `open_track` / `refresh` / getteri zovu `ensure_built()`. Home (`_boost_prewarm`) dobija isto. **(2)** Kartica sama radi komad samo po pravilima huba (`_poll_page_prewarm`): ne dok igrač dira ekran (`UiActivity.busy()`), ne prvih 0,35 s poslije pojave, ne dok hub ima svoju pripremu (`prewarm_pending`, najviše 4 s), a komad preko 2,5 ms plati pauzom (`ceil(ms / 2,5) − 1` frejmova, najviše 30). `self_drive_stats()` za bench. **Memorija nije dirana** (odluka niže). |

### A/B

**N-49 i N-50:** `scripts/dev/boost_fast_tap_smoke.gd`. Pravi hub, pravi dodir (`TouchDrive`, `InputEventScreenTouch`), 4 tapa s razmakom 80 ms. A = isti smoke na `2be1d5d` (4 fajla vraćena, pa opet B).

| Provjera | A (`2be1d5d`) | B |
|---|---|---|
| Shop kartica: 4 brza tapa | **2 nivoa**, `ui_tap` ×2 za vrijeme „✓” | **1 nivo**, nijedan `ui_tap` za vrijeme „✓”; poslije 0,7 s potvrda + kupovina rade |
| Pregled traka u Shopu: 4 brza tapa | **2 nivoa**, dva `upgrade` | **1 nivo**, jedan `upgrade` |
| Magnet pa Loot: jedna potvrda u isto vrijeme | ✗ (obje naoružane) | ✓ |
| Promjena taba (Looks → Boosters) otkaže potvrdu | ✗ (jedan tap poslije povratka kupi, nivo 0 → 1) | ✓ (jedan tap ne kupi) |
| Istek 3,3 s otkaže potvrdu | ✓ | ✓ |
| Otvaranje pregleda otkaže potvrdu kartice; potvrda pregleda ide kroz flow; zatvaranje je otkaže | ✗ | ✓ |
| Ukupno | **11 grešaka** | **OK** (i s Reduce motion) |

**N-54:** `scripts/dev/boost_preview_cost_bench.gd`, prozor van ekrana (vinjete se stvarno peku), pravi hub, čist save. „main” = CPU frejma od `process_frame` do `frame_pre_draw` (kao `redesign_real_boosts_bench`). A = kod bez N-54 (s N-49/50/53), B = s N-54. Redoslijed A1, B1, A2, B2; laptop je bio zauzet Godotima drugih sesija (~18 fps u prozoru van ekrana).

| Mjera | A1 / A2 | B1 / B2 |
|---|---|---|
| gradnja sheeta, jedan komad (`new` + ulaz u stablo), ms: hladno · toplo medijan · max | 2,57 · 3,19 · 3,72 / 3,70 · 3,51 · 3,84 (prvi prolaz: 4,00 · 5,62 · 5,87) | 0,41 · 0,43 · 0,48 / 0,47 · 0,45 · 0,88 (samo okvir) |
| najskuplji od 7 komada gradnje, ms: hladno · toplo medijan · max | — | 0,68 · 0,52 · 0,69 / 0,83 · 0,56 · 0,78 |
| main frejma u kojem sheet nastane (prvi ulaz u Shop) | **5,31 / 5,38 ms** | **1,94 / 1,45 ms** |
| prvi ulaz u Shop do spremnih kartica: main medijan · p95 | 2,13 · 8,58 / 2,07 · 7,91 | 1,85 · 5,79 / 1,88 · 6,25 |
| frejmova > 8 ms · > 16,7 ms | 22 · 6 / 22 · 11 | 20 · 9 / 21 · 6 |
| komadi koje kartica radi sama: broj · najskuplji · preko 2,5 ms · frejmova čekanja | — | 421 · 7,55 · 35 · 102 / 425 · 6,65 · 34 · 99 |
| kartice spremne (vinjete + sheet + 4 pozornice) | 418 / 436 frejmova (22,7 / 24,1 s) | 529 / 530 frejmova (28,6 / 28,6 s) |
| jedan pripremljen sheet (4 pozornice) | static 5,17 MB · 1 759 objekata · 977 čvorova · teksture 0 MB | isto |

- **Trošak je bio stvaran, ali mali.** Gradnja sheeta je bila jedan komad od 2,6–5,9 ms na laptopu (telefon je 4–8× sporiji, dakle 10–45 ms), van budžeta 2,5 ms i van pravila huba. Sada je to 7 komada ≤ 0,9 ms, a frejm u kojem sheet nastane pao je sa 5,3 na 1,5–1,9 ms.
- **Pozornice:** najskuplji komad je i dalje 6,7–7,6 ms. To su nedjeljivi Pip i Muncher rigovi iz kruga 7 (§ FPS). Sada ih prati pauza kao u huba, pa se skupi komadi ne nižu u uzastopnim frejmovima.
- **Cijena:** kartice su spremne ~100 frejmova kasnije (pauze poslije skupih komada i čekanje huba). Na telefonu sa 60 fps to je ~1,7 s. Tap prije kraja pripreme radi kao i prije (`open_track` dovrši pripremu).
- **Ostali skokovi pri ulasku u Shop** (frejmovi 1 i 3: 30–49 ms; nalet od 4 frejma 16–68 ms ~10 s poslije ulaska) postoje i u A i u B, a nijedan komad kartice nije duži od 7,6 ms. To nije N-54. Vidi otvoreno niže.
- **Memorija — ne diram.** Jedan pripremljen sheet drži 5,17 MB statičke memorije i 977 čvorova. Teksture su dijeljene, pa sheet nema svojih. Home pravi svoj tek dok je otvoren Boosts sheet na Homeu (`main_menu._boost_prewarm`), Shop dok je otvoren tab Boosters. Dvije kopije znače ~10 MB i ~2 000 čvorova bez `_process` (#389). Oslobađanje na `hub_page_left` bi pri svakom povratku ponovo platilo ~420 komada pripreme, a tap prije kraja pripreme bi dao skok. Dijeljenje jednog sheeta između Shopa i Homea traži premještanje među roditeljima usred tuđih sheetova (U0a i Home). Za D4 (≤ 3 GB) to je kandidat ako memorija na telefonu pokaže potrebu. Prijedlog: pod `LowRamMode.on()` Home pregled oslobodi kad se Boosts sheet zatvori.

### Testovi (B, čist save, jedan Godot, headless osim bencha)

| Grupa | Rezultat |
|---|---|
| GUT (cijeli) | **842 / 842**, 12 465 asserta |
| Kompajliranje | `u3b_compile_check`: 55 skripti, 0 grešaka |
| Novi smoke | `boost_fast_tap_smoke` ✓ (i Reduce motion ✓) — A/B gore |
| `boost_*` | `boost_missing_to_camp_smoke` ✓ (i Reduce motion ✓), `boost_same_level_smoke` ✓, `boost_price_smoke` ✓, `boost_track_sheet_smoke` ✓, `boost_track_sheet_run_smoke` ✓, `boost_track_sheet_arena_smoke` ✓ |
| Home | `upgrade_sheet_v2_smoke` ✓ (i Reduce motion ✓), `upgrades_per_season_smoke` ✓, `loot_boost_twin_smoke` ✓, `home_back_button_smoke` ✓ |
| Shop | `shop_boost_tracks_smoke` ✓, `shop_shell_smoke` ✓ (vidi napomenu), `shop_booster_sheet_smoke` ✓, `shop_booster_guard_smoke` ✓, `shop_nav_smoke` ✓, `shop_open_smoke` ✓, `coin_offers_smoke` ✓, `iap_off_smoke` ✓, `touch_scroll_boosts_smoke` ✓, `touch_scroll_boosters_smoke` ✓, `back_button_smoke` ✓ |
| Hub | `meta_hub_smoke` ✓, `meta_hub_flow_smoke` ✓, `hub_prewarm_smoke` ✓, `hub_chrome_smoke` ✓ |
| Bench | `boost_preview_cost_bench` (prozor van ekrana) — tabela N-54 gore |

- **Napomena `shop_shell_smoke`:** u jednom od dva B prolaza smoke je prošao, ali je ispisao 12 × „Animation not found: m_hunt_side / m_hunt_back / m_eat_front / m_eat_side” (`MuncherRig.play` ← `boost_stage_automerge._step_muncher_clips`). Ponovljeni B, A (bez N-54) i `2be1d5d`: 0. **Uzrok je latentni bag u `scripts/camp/muncher_rig.gd` (nije U3b):** `build()` zakači biblioteku animacija za Reduce motion kakav je u tom trenutku (`_library(rm)`), a `_ensure_anim` kasnije dodaje klip u biblioteku za trenutni Reduce motion. Ako se Reduce motion promijeni između gradnje riga i prvog puštanja klipa, klip završi u biblioteci koja nije zakačena. Smoke baš tada mijenja Reduce motion (`_check_reduce_motion`), a N-54 pomjera pripremu pozornica kasnije, pa je pogodak češći. U igri: igrač promijeni Reduce motion dok se priprema pregled Auto Merge, i Muncher tog klipa stoji. Ako je klip već bio u zakačenoj biblioteci, pusti se verzija starog načina (Reduce motion ne važi za taj rig). Isto vrijedi za `merge_hint_stage` (U3a). Prijedlog je u „Otvoreno”.

### Za katalog (#450–454)

Blok #388–389 je već zauzet u ovom izvještaju (§ Za katalog: kit `setBuy`, `_process` na `READY`), pa popravke reviewa idu od #450.

- **#450 — „✓” koji se samo crta (N-49).** `ShopBuyButton._play_buying` 0,6 s crta „✓”, ali `disabled` i `state` ostaju. Kad je stanje ispod opet tap (trak: sljedeći nivo, `COINS_BUY_FLOWERS`), brzi tapovi naoružaju nevidljivu potvrdu i kupe sljedeći nivo. Ostala Shop dugmad idu u „✓” samo prema završnim stanjima (Yours, Max…; Wear i Home su tap, ali bez novca). **Pravilo:** dok dugme crta „gotovo”, ne prima tap ni zvuk. Testira se s 4 brza tapa pravim dodirom, ne s 2 (`boost_fast_tap_smoke`).
- **#451 — vlastita potvrda mimo `ShopPurchaseFlow` (N-50).** Lokalni token i tajmer od 3 s ne znaju za promjenu taba, otvaranje sheeta ni tuđu potvrdu. **Pravilo:** u Shopu svaka potvrda u dva tapa ide kroz `flow.request_confirm(id)` s jedinstvenim id-om. Ko ne dobija `refresh_shop` (sheet u školjci) sluša `flow.changed`.
- **#452 — `has_cached` prije `load_threaded_get` (N-53).** Kad pozadinsko učitavanje završi, resurs je u kešu. Provjera keša tada preskoči `load_threaded_get` i zahtjev ostane nepreuzet do izlaza (poruke „still in use”, #39). **Pravilo:** prvo `load_threaded_get_status(path)`. Ako nije `INVALID`, uvijek `load_threaded_get`, a `has_cached` / `load()` tek kad zahtjeva nema. Novi zahtjevi idu kroz `BackgroundLoad.request`.
- **#453 — samostalna priprema mimo pravila huba (N-54).** Čvor koji sam vodi pripremu u `_process`, kad ga hub ne vodi, mora imati ista pravila: komadi ≤ 2,5 ms (gradnju dijeli na korake), ne dok igrač dira ekran (`UiActivity.busy()`), ne odmah po pojavi, ne usporedo s pripremom huba, a skup komad plati pauzom. Mjeri se `main` frejma (`process_frame` → `frame_pre_draw`), ne `TIME_PROCESS`: taj monitor u `-s` skripti daje istu, zastarjelu vrijednost za mnogo frejmova (45,7 ms u 30 frejmova zaredom).
- **#454 — GDScript lambda hvata lokalnu varijablu po vrijednosti (test).** `var sheet = null; await SmokeWait.until(func(): sheet = ...; return sheet != null)` čeka dok se sheet ne otvori, ali poslije čekanja `sheet` je i dalje `null`, jer je lambda dodjeljivala svojoj kopiji. Smoke je javio „pregled se ne otvara”, a pregled je bio otvoren i sljedeći tapovi su pali na njegov veo. **Pravilo:** u lambdi samo čitaj, a vrijednost uzmi ponovo poslije `await`, ili koristi polje klase ili Array / Dictionary.

Bez broja: smoke koji tapne karticu na vrhu ScrollContainera može pogoditi traku tabova iznad nje. `boost_fast_tap_smoke._shop_card` karticu prvo centrira u listi.

### Otvoreno / za UZ

- **U0a (`shop_screen.gd`):** `hub_page_left` ne otkaže potvrdu u `ShopPurchaseFlow`. Potvrda traka sada živi u flowu, pa vrijedi isto kao za sve Shop potvrde: istek od 3 s ostaje.
- **U3a (`shop_page_boosters.gd`):** `prewarm_step` stranice ne zove `card.prewarm_step()` kartica traka, pa kartice uvijek same rade pripremu (sad po pravilima huba). Bolje je da ih stranica vodi kroz hub prewarm (pokrov, jedan budžet): jedan red u petlji stranice, a samostalni rad ostaje kao rezerva. Nije moj fajl, pa nije diran.
- **Skokovi pri ulasku u Shop** koji nisu od kartica (A i B: frejmovi 1 i 3, 30–49 ms; nalet od 4 frejma do 68 ms ~10 s poslije ulaska) — za FPS pregled huba (`hub_switch_bench`, profiler).
- **N-53 za U4 (`journal_page.gd`) i U1 (`season_sheet.gd`)** — isti obrazac, njihovi paketi (pravilo #452).
- **`MuncherRig` i promjena Reduce motion** (vlasnik `scripts/camp/muncher_rig.gd`). Prijedlog: u `_ensure_anim`, prije dodavanja klipa, zakačiti biblioteku trenutnog načina kad se razlikuje od zakačene:
  `var lib := _library(rm)` → `if body.get_animation_library("") != lib:` → `body.remove_animation_library("")`, `body.add_animation_library("", lib)`, isto za `overlay`.
  Test: `muncher_rig_smoke` s promjenom `reduce_motion` između `build()` i `play()`.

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
