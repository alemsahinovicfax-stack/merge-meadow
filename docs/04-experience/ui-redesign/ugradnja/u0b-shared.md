---
type: produkcija
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, u0b, skrol, pokret, zvuk, fps, reduce-motion]
povezano:
  - plan-ugradnje
  - fps-budzet-godot
  - pokret-i-zvuk
  - novi-zvukovi
  - vizuelni-jezik
  - greske-katalog
ai_sažetak: "U0b · Zajedničko (talas 0 ugradnje Shop/Journal redizajna): vodoravna traka u TouchScrolleru (attach_rail), radnja na puštanje u HubPressable (action_on_release, O2), UiMotion tokeni + Reduce motion, PartMotion (shader pokreta dijelova + njihanje), SeasonAmbient kapa i premještanje, kuke huba (hub_page_entered / hub_page_left / hub_prewarm_step ≤ 2,5 ms) + pokrov za prvo crtanje, S2 B (unlock 0,3 s poslije kupovine sezone), TouchDrive (pravi dodir u testovima), -Script u bench skriptama; API za U0a / U1 / U2 / U4, testovi, FPS i unosi za katalog i UZ. Popravke reviewa (grana claude/redesign-u0b-fixes): N-40 ulaz u Shop jedan refresh_shop() umjesto dva (hub i dalje zove refresh_for_meta_hub pa hub_page_entered — U4-a Journal ulazi u refreshu; Shopova kuka u frejmu ulaska ne radi ništa), N-41 traka van vidnog dijela liste i stranica pod pokrovom ne hvataju dodir (DragScroll.visible_at), N-42 hub_page_left pri izlasku iz huba dok je stranica u stablu (HubExitMarker)."
---

# U0b · Zajedničko — izvještaj ugradnje

Paket **U0b** iz [[04-experience/ui-redesign/plan-ugradnje|plana ugradnje]] (§ 6.2), talas 0. Grana
`claude/redesign-u0b-b4b6cb`, baza integracija `6b9a851`. Ovo su zajedničke kocke na kojima stoje
U0a (Shop), U1 (Seasons), U2 (Looks), U3a / U3b (Boosters, Boosts) i U4 (Journal). Shop, Journal i `sounds.json`
ovaj paket ne dira.

Popravke poslije reviewa (N-40–N-42, `review-bug-security.md` § 2e) i #362 (brojač novčića huba) su na
grani `claude/redesign-u0b-fixes`, baza integracija `def4fc8` (U0a, U0b, U1, U3a, U3b, U4-a–c spojeni;
N-40–N-42 su pisani i mjereni na `9147fd6`) — sekcija „Popravke poslije reviewa (N-40–N-42)" niže.

## Urađeno

| Fajl | Šta |
|---|---|
| `game/scripts/ui/touch_scroller.gd` | `attach_rail(scroll)` — vodoravna traka; skrol po osi trake, druga os ostaje listi / huba; traka u grupi `block_hub_swipe`; ugniježđeni TouchScrolleri puste gestu onom koji je prvi krenuo (`touch_scroller_yield`) |
| `game/scripts/ui/hub_pressable.gd` | `action_on_release` (O2): radnja na puštanje i van liste; zvuk van liste na pritisak, u listi na puštanje; klizanje s dugmeta, pomak > TAP_SLOP ili swipe huba → bez radnje. Podrazumijevano `false` = staro ponašanje |
| `game/scripts/visual/ui_motion.gd` | tokeni redizajna (pritisak, sheet, pop-up sezone, toast, tab), `tab_slide()`, `sheet_snap()`, `still()`, `press()`, grupa `RM_GROUP` |
| `game/scripts/visual/part_motion.gd` (novo) | `PartMotion` — jedna statična mreža + vertex shader iz `TIME`, parametri u RGBAF teksturi, `still` = Reduce motion / van fokusa; njihanje cvijeta kroz dijeljene materijale |
| `game/shaders/redesign/part_motion.gdshader`, `sway.gdshader` (novo) | port shadera iz bench kita (17 vrsta pokreta) i njihanje oko dna (±3°, 3 + (i % 5) · 0,5 s) |
| `game/scripts/visual/season_ambient.gd` | `max_particles` (ravnomjerno kroz slojeve), `set_season(id, cap)`, `move_to(parent, rect)`, `follow_reduce_motion` (RM stvarno zaustavi petlju), `on_reduce_motion_changed()` |
| `game/scripts/visual/sfx.gd` | `Sfx.bloom_step(tier, manual)` — korak = tier − 1; T1, ručni tap i RM tihi |
| `game/scripts/autoload/audio_manager.gd` | **S2 B**: kupljena sezona (coini ili Play) → `coins_spend` / `purchase_ok`, pa `unlock` 0,3 s kasnije, na jednom mjestu; Camp kartica i drugi `unlock` u tom prozoru se ne dupliraju |
| `game/scripts/meta/meta_hub_controller.gd` | kuke stranica, red pripreme po komadima (≤ 2,5 ms, pauza za skup komad, hub miran ≥ 120 ms), stari Journal `prewarm()` kroz isti red, pokrov za prvo crtanje (`draw_under_cover`) |
| `game/scripts/dev/touch_drive.gd` (novo) | `TouchDrive` — tap / povlačenje / bacanje / swipe pravim `InputEventScreenTouch` / `ScreenDrag`; `phone = true` ide kroz `Input` (emulirani miš kao na telefonu) |
| `scripts/screen-matrix.ps1`, `scripts/redesign-bench.ps1` | parametar `-Script <dev skripta>` (+ `-Offscreen` u screen-matrix: prozor van ekrana i `--audio-driver Dummy`) |

`drag_scroll.gd` u prvom krugu nije trebalo mijenjati (TAP_SLOP 12 px i `in_scroll` su dovoljni); popravka
N-41 mu je dodala `visible_at()`.

## Popravke poslije reviewa (N-40–N-42)

| Nalaz | Popravka | Fajl |
|---|---|---|
| **N-40** (važno, spoj U0a × U0b): ulaz u Shop je zvao `refresh_shop()` dvaput u istom frejmu (`refresh_for_meta_hub`, pa `hub_page_entered`, a Shopova kuka opet zove refresh) | **u Shopu**: `hub_page_entered()` ne radi ništa kad je ulaz (`_enter_shop`) već bio u istom frejmu; sama (trenutna stranica se tek učitala) radi cijeli ulaz. Hub ostaje kakav je bio i zove oba — prijedlog iz reviewa „hub ne zove refresh stranici s kukom" bi na `9147fd6` pokvario U4-a Journal: njegova kuka samo pali knjigu, a ulaz (viđeno, zvuk „novo", slika knjige, kraj pokrova) radi `refresh_for_meta_hub` | `shop_screen.gd` (`hub_page_entered`); ugovor zapisan u `meta_hub_controller.gd` |
| **N-41** (sitno, uspavano): traka odskrolana van liste i stranica pod pokrovom hvatale su dodir i blokirale swipe huba | `DragScroll.visible_at(control, pos)`: tačka mora biti i u vidljivom dijelu svakog roditelja koji odsijeca (`ScrollContainer`, `clip_contents`), kao kad GUI bira kontrolu; penje se samo kroz isto platno (`top_level`, `CanvasLayer`, `Viewport` prekidaju). Koriste je `TouchScroller._begin` i `SwipePager.should_block_hub_swipe_at`; ovaj drugi preskače i ugašen čvor (`can_process()` false — stranica pod pokrovom stoji na mjestu trenutne) | `drag_scroll.gd`, `touch_scroller.gd`, `swipe_pager.gd` |
| **#362** (javila U4 sesija, ostatak N-56 na strani huba): hub je zvao `refresh_top_bar()` i kad se swipe vrati na istu stranicu i pri svakom zatvaranju Settingsa. `refresh_top_bar` postavi brojač na novčanik, pa usred leta novčića Collect N (ili berbe) brojač skoči prije nego novčići slete | (1) `_on_page_changed` za stranicu koju je već osvježio (`_shown_page`; swipe ispod praga javi isti indeks) ne zove ni `refresh_top_bar` ni `refresh_for_meta_hub` — ni Shop ne prolazi opet `refresh_shop()`; (2) `refresh_top_bar` pokaže novčanik minus ono što leti (`_harvest_air`, kao `_sync_harvest_labels`), pa ni ulaz u drugu stranicu ni group poziv (Shop, Camp) usred berbe ne gurne brojač; (3) zatvaranje Settingsa osvježi zaglavlje samo ako su se novčanik, sjeme ili cvijeće promijenili dok su bili otvoreni (Dev dugmad, kupovine) — pokriva i prve cvjetove Collect N, koji lete bez knjigovodstva huba (dvostruki tap na zupčanik: X je na njegovom mjestu). Stranica se pri zatvaranju osvježi uvijek | `meta_hub_controller.gd` |
| **N-42** (sitno, uspavano): pri izlasku iz huba `hub_page_left` je stizao kad je stranica već van stabla (Godot zove `_exit_tree` roditelja tek kad su sva djeca izašla) | hub u `_ready` doda prazan čvor `HubExitMarker` kao zadnje dijete. Djeca izlaze od zadnjeg, pa njegov `tree_exiting` javi `hub_page_left` dok su stranice još u stablu. `_exit_tree` zove isto (drugi put ne radi ništa) | `meta_hub_controller.gd` (`_leave_pages`) |

### Testovi popravki

| Test | Na kodu `9147fd6` (bez popravke) | S popravkom |
|---|---|---|
| `hub_prewarm_smoke` (dopunjen): korak 0 broji `refresh_shop()` u frejmu ulaska u pravi Shop (2. i 3. ulaz; prvi zagrijava NEW izglede) preko grupe `meta_hub`; korak 1 ugovor probne stranice (`refresh`, pa `entered`); korak 7 `is_inside_tree()` u `hub_page_left` pri izlasku iz huba | **pada**: „ran refresh_shop() 2 times in one frame" (2. i 3. ulaz), „hub_page_left came after the page left the tree". Originalni smoke sa `9147fd6` na istom kodu prolazi | OK |
| `touch_rail_smoke` (dopunjen, korak 10): lista odskrolana 560 px pa je traka iznad nje; `should_block_hub_swipe_at`, pravi swipe preko tog mjesta (hub pređe, traka stoji); Home pod pokrovom sa čvorom u `block_hub_swipe` preko cijele stranice | **pada** na svih 5 provjera N-41 (traka blokira i pojede potez: skrol 2173; pokrov blokira swipe) | OK |
| GUT `test_drag_scroll_visible_at` (novo, 4) | — | 4 / 4 |
| `hub_coin_hold_smoke` (novo, #362, na `def4fc8`): novčići vise u zraku (`show_harvest_from`, novčanik već upisan); `refresh_top_bar`, ulaz u Shop i povratak na Home usred leta; pravi swipe ispod praga na Shopu (`InputEventScreenDrag`, isti indeks); Settings otvoren i zatvoren bez promjene dok „prvi cvjetovi" lete bez knjigovodstva huba; Settings koji promijeni novčanik; brojač odbroji do novčanika kad novčići slete | **pada** na hubu prije #362 na svih 6 provjera (brojač skoči na novčanik; swipe koji se vrati zove `refresh_shop()`; Settings gurne brojač 40 → 70) | OK |
| Smokeovi koji diraju zaglavlje ili stranicu huba (17, na `def4fc8` s #362): `hub_coin_count`, `hub_chrome`, `hub_prewarm`, `touch_rail`, `settings_cover`, `meta_hub_flow`, `back_button`, `season_sync`, `shop_looks_v2`, `camp_sell_sections`, `boost_missing_to_camp`, `ember_fen`, `fixes_1016`, `journal_claim`, `field_harvest`, `field_harvest_fast_tap`, `daily_goals` | — | 17 / 17 |
| Cijeli GUT (čist APPDATA) | — | **834 / 834** (12 051 provjera) |
| Svi smokeovi, jedan po jedan, čist save svakom, kroz čuvara (scratch runner: ispis u fajl, granica 50 MB; kriterij kao `smoke-all.ps1 -CleanSave -Workers 1`) | `ads_only_design_smoke` i `low_ram_atlas_smoke` padaju **isto** i na `9147fd6` kodu | **189 / 191**; ista dva pada (nisu U0b, Za UZ 9) |

Korak 2 `hub_prewarm_smoke` je u 2 od 4 runa pao („0 prewarm steps"), i prije i poslije popravke. Od U4-a
Journal ima svoju pripremu, a trenutna stranica je prva u redu, pa probna stranica pod opterećenjem
laptopa čeka duže od 4 s. Čekanje je sad 12 s (staje čim komadi stignu). Poruka o padu ispisuje red i
statistiku pripreme.

### FPS popravki (`hub_switch_bench`, headless, A/B naizmjenično 3 + 3)

Laptop je radio s još 2–3 Godota drugih sesija, pa su pojedinačni brojevi bučni.

| Mjerenje | Prije (`9147fd6`) | Poslije |
|---|---|---|
| prvi ulaz u Shop (`switch`; u njemu je i ostatak gradnje Shopa) | 110,7 / 38,8 / 81,1 / 41,4 / 22,9 / 26,6 ms | 225,9 / 61,0 / 31,7 / 33,2 / 43,3 / 27,4 ms |
| **topli ulaz u Shop** (novo u benchu: 15 ulaza, Shop izgrađen) — medijana | 29,5 / 23,9 / 31,4 ms | **17,3 / 22,2 / 11,6 ms** |
| topli ulaz u Shop — min | 19,1 / 18,0 / 20,0 ms | **12,2 / 13,5 / 10,6 ms** |
| topli ulaz u Journal (kontrola, kod isti) — medijana | 9,9 / 9,5 / 12,1 ms | 13,4 / 8,5 / 6,9 ms |

- **Prvi ulaz** je pun gradnje Shopa (`_finish_build` u `_enter_shop`), pa se drugi `refresh_shop()` u šumu
  ne vidi — zato je benchu dodan topli dio. Prvih 6 runova (bez toplog dijela) dalo je isto: prvi ulaz
  110 / 39 / 81 prema 226 / 61 / 32 ms, bez smjera.
- **Topli ulaz: oko −7 ms po ulasku u Shop** na laptopu (min prema min), koliko traje jedan
  `refresh_shop()` (`part shop refresh_for_meta_hub` 7–12 ms). Na telefonu je to nekoliko puta više, u
  frejmu ulaska (`hub_shop_first_1s`). Kontrola (Journal) ostaje u šumu.
- I s popravkom topli ulaz u Shop traje 11–17 ms (jedan `refresh_shop()` svih stranica), iznad cilja
  benchmarka od 4 ms — Za UZ 7.

Prvi pokušaj (grana na `2bd8bff`) je N-40 rješavao u hubu. Kad je grana prešla na `9147fd6`, U4-a Journal
je već imao kuke i oslanjao se na oba poziva, pa je popravka premještena u Shop (dva reda), iako je plan bio
da se `shop_screen.gd` ne dira — drugog mjesta bez lomljenja Journala nema.

## API za ostale pakete

### TouchScroller — traka (K2)

```gdscript
TouchScroller.attach(list_scroll)            # uspravna lista (kao do sada)
TouchScroller.attach_rail(rail_scroll)       # vodoravna traka u listi ili na stranici huba
```

- `attach_rail` sam uključi vodoravni skrol (`SCROLL_MODE_SHOW_NEVER` ako je bio isključen), isključi
  uspravni i doda traku u `block_hub_swipe`: gesta koja krene na traci nikad ne postane swipe huba,
  ni na krajevima trake. Uspravan potez s trake skrola listu oko nje.
- Dugme u traci: tap na puštanje (kao u listi); povlačenje s dugmeta skrola i ne klikne (`cancel_press`).
- Dodir se računa samo u vidljivom dijelu trake / liste (N-41): dio odskrolan van liste (ili van roditelja
  sa `clip_contents`) ne pokrene skrol i ne blokira swipe huba. Isto važi za svaki čvor u `block_hub_swipe`;
  ugašen čvor (`can_process()` false) ne blokira nikad. Pomoćnik: `DragScroll.visible_at(control, pos)`.
- Upit: `is_rail()`, `is_scrolling()`.

### HubPressable — radnja na puštanje (O2)

```gdscript
var b := HubPressable.new()
b.action_on_release = true     # novi ekrani redizajna; default false = staro ponašanje huba
b.tap_sfx = "ui_tap"           # "" = dugme čija radnja pušta svoj zvuk
b.clicked.connect(_on_buy)
```

- Van liste: zvuk na pritisak, `clicked` na puštanje na dugmetu (± TAP_SLOP). U listi / traci: zvuk i
  `clicked` na puštanje.
- Prst koji sklizne s dugmeta, pređe > 12 px ili pokrene swipe huba → bez radnje (dugme prati
  `_input` samo dok je prst dolje).

### UiMotion — tokeni (vizuelni-jezik, pokret-i-zvuk)

| Token | Vrijednost | Reduce motion |
|---|---|---|
| `PRESS_SEC` / `PRESS_SCALE` / `PRESS_SCALE_HUB` | 0,08 s · 0,97 · 0,96 (K5) | isto (igra pritisak ne skraćuje) |
| `SHEET_IN_SEC` / `SHEET_OUT_SEC` | 0,32 / 0,28 s | `dur()` (~55 %) |
| `SHEET_SCRIM_SEC` / `SHEET_SCRIM_BOOSTS_SEC` | 0,198 / 0,22 s | `dur()` |
| `SHEET_CLOSE_DRAG_PX` / `SHEET_SNAP_SEC` | 160 px / 0,18 s | `sheet_snap()` = 0 |
| `SEASON_POPUP_IN_SEC` / `SEASON_POPUP_OUT_SEC` | 0,56 / 0,44 s, CUBIC IN-OUT | `dur()` |
| `TOAST_IN_SEC` / `TOAST_HOLD_SEC` / `TOAST_OUT_SEC` | 0,2 / 1,6 / 0,25 s | `dur()` za ulaz i izlaz |
| `TAB_SEC` / `TAB_SLIDE_PX` | 0,2 s / 48 px | `tab_slide()` = 0 (K7: samo pretapanje) |

- `UiMotion.press(item, down, scale := PRESS_SCALE) -> Tween` — pritisak oko centra, prekida prošli.
- `UiMotion.still()` — 1 s Reduce motion (uniform `still` u shaderima).
- `UiMotion.RM_GROUP` (`"reduce_motion_listeners"`) — čvorovi s `on_reduce_motion_changed()`;
  `PartMotion` i `SeasonAmbient` (s `follow_reduce_motion`) su u njoj. Settings je još ne zove (Za UZ).

### PartMotion — pokret dijelova arta (pravila 1, 2, 13)

```gdscript
var pm := PartMotion.new()
card.add_child(pm)
pm.setup(parts, atlas_tex, regions, k, origin)    # pečeni atlas (U5)
# ili: pm.setup_from_images(parts, k, origin)     # dio nosi "img": Image
pm.set_still(not focused)                         # kartica van fokusa = mirna (RM dodaje sam)
```

- Dio: `{kind, cx, cy, w, h, sec, a, b, sway, rot, ph, i, n}` u jedinicama arta (`k` = px po jedinici).
  `kind` je `PartMotion.Kind` ili ime (`"fall"`, `"twinkle"`, … `KIND_BY_NAME`).
- Jedna mreža = jedan draw poziv, CPU po frejmu 0. Granica sječenja = centri ± `MOTION_REACH · k`.
- Kapa kartice u fokusu: `PartMotion.CARD_MAX_PARTS` (24). GDScript po dijelu samo do
  `GDSCRIPT_MAX_PARTS` (10).
- Njihanje cvijeta: `PartMotion.make_sway_sprite(tex, base, phase)` (Sprite2D, pivot dno-sredina),
  `PartMotion.set_sway_still(sprite, still)`. Materijali su dijeljeni (najviše 2 × 16 faza).

### SeasonAmbient — kapa i premještanje

```gdscript
amb.set_season(season_id, 24)        # kartica u fokusu ≤ 24 · stranica Journala 12 · detalj 16
amb.follow_reduce_motion = true      # novi ekrani: RM zaustavi petlju (Home polje ostaje na set_still)
amb.move_to(focused_card, rect)      # jedan ambijent putuje na karticu u fokusu, vrijeme teče dalje
```

### Kuke huba (stranice U0a / U4)

Stranica huba (`Page_N`) može imati:

```gdscript
func hub_page_entered() -> void      # postala trenutna (i kad se trenutna tek učita)
func hub_page_left() -> void         # prestala biti trenutna; i pri izlasku iz huba
func hub_prewarm_step() -> bool      # jedan komad pripreme (≤ 2,5 ms); true = gotovo
```

- **Ugovor ulaza (N-40):** pri promjeni stranice hub nove stranice zove `refresh_for_meta_hub()`, pa (poslije
  badgeova tabova i Arene) `hub_page_left()` stare i `hub_page_entered()` nove — sve u istom frejmu.
  Stranica koja ima oba ne smije isti posao raditi dvaput: posao ulaza ide u jedno od njih, ili kuka
  provjeri frejm (Shop: `_entered_frame == Engine.get_process_frames()` → kuka ne radi ništa; Journal:
  ulaz u refreshu, kuka samo pali knjigu). Kad se trenutna stranica tek učita, stiže samo
  `hub_page_entered`. `refresh_for_meta_hub` stiže i bez ulaza, pri zatvaranju Settingsa (ista posjeta).
  Swipe koji se vrati na istu stranicu (`page_changed` s istim indeksom) od #362 **ne** osvježava ni
  stranicu ni zaglavlje.
- **Brojač novčića (#362):** `refresh_top_bar()` pokaže novčanik minus novčiće koji još lete kroz
  `show_harvest_from` — smije se zvati usred berbe ili claima. Let koji ide pored hubovog knjigovodstva
  (prvi cvjetovi Collect N, `burst.play` bez taga) hub ne vidi: tada brojač gura samo ulaz u drugu
  stranicu ili group poziv sa stranice.
- **Izlazak iz huba (N-42):** `hub_page_left` stiže dok je stranica još u stablu — tween, `get_tree()` i
  zvuk rade (tween se prekine kad stranica ode). Hub je tada zauzet (izlaze mu djeca): u kuki ne dodavati
  i ne uklanjati djecu **huba**; djeca same stranice i `queue_free` su u redu.

- Hub zove `hub_prewarm_step` najviše jednom po frejmu, samo kad je miran (pager stoji, prst ne
  radi — `UiActivity`, nema obavještenja) **najmanje 120 ms** (`PREWARM_CALM_MS`; ne u frejmu u kojem
  snap stane). Prvi komad 0,3 s poslije učitavanja stranice i 0,35 s
  poslije svake promjene stranice (sve stranice s kukom ponovo u red; stranica bez posla vrati `true`).
  Komad skuplji od 2,5 ms hub plati pauzom od `ceil(ms / 2,5) − 1` frejmova (najviše 30).
- Redom: trenutna stranica, pa susjedi, pa ostale. Trenutna stranica s kukom se priprema i dok je
  na ekranu (npr. sheet Merge Hinta pri ulasku u Shop).
- Stari Journal (`prewarm()`) ide kroz isti red, kao jedan komad, 0,9 s poslije odlaska s Journala
  (kao do sada). Kad U4 doda `hub_prewarm_step`, hub koristi kuku.
- `set_swipe_enabled` ostaje kako je bio.
- Mjerenje: `hub.prewarm_stats()` (koraci, najskuplji komad, komadi preko budžeta, pauze, po stranici),
  `reset_prewarm_stats()`, `prewarm_pending()`.

### Pokrov za prvo crtanje (pravilo 14; krug 5c: Journal 255–363 ms, bina 180–301 ms)

```gdscript
func hub_prewarm_step() -> bool:
	match _step:
		0: hub.draw_under_cover(self, true)        # stranica se crta IZA pozadine huba
		1: hub.draw_under_cover(self, false)       # sljedeći frejm: nazad na svoje mjesto
	...
```

- Dok je `on`, čvor ima apsolutni z `COVER_Z` (−1024), ispod neprozirne pozadine huba; stranica van
  ekrana se pomjeri na mjesto trenutne (crta se, ali se ne vidi, i ne prima dodir — ugašena je).
  GPU tada plati shadere, teksture i glifove, igrač vidi samo trenutnu stranicu.
- Dodir bilo gdje odmah vrati sve (`_input`, prije GUI-ja). Dio stranice koji nije sama stranica tada
  dobije `visible = false` (ako `hide_on_abort`), pa ga stranica pokaže u sljedećem koraku.
- Pod pokrovom mogu biti i stranica i njen dio istovremeno (brojač po stranici).
- `is_drawing_under_cover(item)`, `end_cover_draws(aborted)`. Izlazak iz huba prekida pokrov.
- **Napomena:** headless ne crta, pa smoke provjerava samo z / položaj / prekid. Da li je prvo crtanje
  stvarno plaćeno iza pozadine, U4 mjeri na prozoru (`redesign-first-draw.ps1` / `redesign-bench.ps1 -Script`).

### S2 B — fanfara kupljene sezone

- `AudioManager` na `IAPManager.purchase_completed`: coini → `coins_spend` + vibracija 25 ms, Play →
  `purchase_ok` + 35 ms; ako je SKU sezona (`MonetizationConfig.season_id_for_sku`) → `unlock`
  tačno 0,3 s kasnije (po satu, ne po zbiru delte — frejm kupovine je dug).
- Dok je fanfara zakazana, `play("unlock")` drugih (Camp kartica, Stage) se ne pušta — isti trenutak,
  jedan zvuk. Kartica koja bi pustila prije: zakazani udari u cooldown 600 ms. Booster / izgled: bez
  `unlock`. Besplatno otključavanje: kao do sada (odmah).
- Shop (U0a) i Stage ne treba da puštaju `unlock` za kupovinu: dovoljan je AudioManager.
- `AudioManager.is_season_unlock_pending()` za testove.

### Sfx.bloom_step

`Sfx.bloom_step(tier, manual := false) -> bool` — bina cvijeta (U1): T2 = korak 1 (+2 st),
T3 = korak 2 (+4 st), viši tierovi stoje na +4 (max_steps 2). T1, ručni tap na tier i Reduce motion
su tihi.

### TouchDrive — pravi dodir u testovima

```gdscript
await TouchDrive.tap(self, pos)                         # pritisak, 2 frejma, puštanje
await TouchDrive.drag(self, from, to, 8, 0.15)          # 8 koraka, prst stoji 0,15 s (bez inercije)
await TouchDrive.fling(self, from, to)                  # brzo, puštanje odmah (inercija)
await TouchDrive.swipe(self, from, Vector2(-620, 0))    # povlačenje + 1,2 s da stane
TouchDrive.press / move / release(self, pos)            # dio po dio
if TouchDrive.phone_supported(self): TouchDrive.phone = true   # kroz Input + emulirani miš
```

Pozicije su u koordinatama kanvasa (`get_global_rect()`); u `phone` načinu se same pretvore u
koordinate prozora. `TouchDrive.sent` broji poslane događaje. U `-s` smokeu `TouchDrive` je
siguran (ne vuče autoload), a `TouchScroller` / `HubPressable` učitaj sa `load()` (katalog #160).

### Bench i snimci paketa

```powershell
.\scripts\redesign-bench.ps1 -Script res://scripts/dev/<paket>_bench.gd -Groups "a,b"
.\scripts\screen-matrix.ps1 -Script res://scripts/dev/<paket>_capture.gd -Offscreen
```

## Testovi

| Test | Šta provjerava | Rezultat |
|---|---|---|
| GUT `test_ui_motion_tokens` (novo, 13) | tokeni, RM pravila, `press()` (pod RM puno trajanje — `custom_step`, ne frejm), PartMotion mreža / tekstura / `still` / atlas / njihanje, SeasonAmbient kapa / premještanje / RM | 13 / 13 |
| GUT `test_season_unlock_sound` (novo, 8) | S2 B: coini i Play → `unlock` jednom, 250–480 ms poslije; Camp kartica upijena; obrnut redoslijed; booster bez `unlock`; besplatno odmah; `bloom_step` +2 / +4 st, tihi slučajevi | 8 / 8 |
| GUT `test_touch_emulated_click` | jedan klik po tapu (telefon / miš / dodir) — staro ponašanje HubPressable | prolazi |
| Cijeli GUT (čist APPDATA) | konačni kod | **716 / 716** (11 355 provjera) |
| `touch_rail_smoke` (novo) | pravi dodir kroz pravi hub: tap u traci (jedan klik, na puštanje, zvuk na puštanje), vodoravno po traci (hub se ne pomjeri ni za 0,001 stranice), oba kraja trake, uspravno s trake skrola listu, bacanje, `action_on_release` van liste (zvuk na pritisak, radnja na puštanje, klizanje, swipe huba s dugmeta), kontrole (swipe van trake, staro dugme), put kroz `Input` + emulirani miš | OK |
| `hub_prewarm_smoke` (novo) | kuke: ulazak / izlazak, odgoda, jedan komad po frejmu, kraj na `true`, ništa dok prst radi, pauza za skup komad + statistika, stari Journal jednom, pokrov (položaj, z, prekid dodirom, stranica + dio), izlazak iz huba | OK |
| `reduce_motion_smoke` (dopunjen) | U0b tokeni pod RM; PartMotion i SeasonAmbient stoje, kontrola (RM off) kreće, RM on zaustavi odmah | OK (prvi put pao: `call_group` na `Window` umjesto na `SceneTree` — popravljeno u smokeu) |
| `hub_prewarm_smoke` + mir | prvi komad tek kad je hub miran 120 ms poslije podizanja prsta | OK |
| `smoke-all.ps1 -CleanSave -Workers 1` | svih **176** smokeova, jedan po jedan (`-Filter ^ime$`), svaki tek kad watchdog dozvoli; svaki sa čistim saveom u scratch APPDATA | **176 / 176** (smokeovi U0b poslije zadnje izmjene huba ponovljeni) |
| PartMotion na prozoru (scratch, GL Compatibility, 540×960) | shader se kompajlira; 6 vrsta dijelova se kreće (388 promijenjenih tačaka za 0,6 s); `still` → svi na mjestu (0 promjena), rime prigušen; njihani Sprite2D nagnut, pod `still` uspravan | OK (scratch skripta, nije u repou) |

## FPS

`perf_suite_bench.gd`, `MM_ONLY=hub,swipe` (hub_boot 5 s, svaka stranica prva 1 s + 3 s mirno,
swipe 6 s), prozor van ekrana (`--rendering-driver opengl3 --position -12000,-12000 --audio-driver Dummy`),
B = ova grana, A = isti worktree sa 7 skripti vraćenih na `HEAD` (`part_motion.gd` ostaje, niko ga ne
koristi), redom B A B A. Laptop dijeli 3–4 tuđa Godota, pa pojedinačni max frejmovi (50–170 ms) skaču
u oba kraka i nisu od ovog koda; gledaju se main nit i prosjeci. Srednja vrijednost dva kruga (ms):

| Red | avg B / A | p95 B / A | main avg B / A | main max B / A | GPU avg B / A |
|---|---|---|---|---|---|
| hub_boot_5s | 7,63 / 7,98 | 15,50 / 17,18 | 1,63 / 1,62 | 54,95 / 56,04 | 4,75 / 5,56 |
| hub_home_idle | 5,31 / 6,33 | 7,21 / 7,97 | 0,46 / 0,54 | 3,34 / 2,94 | 4,09 / 4,47 |
| hub_camp_idle | 4,16 / 4,08 | 5,55 / 5,60 | 0,29 / 0,29 | 2,25 / 2,15 | 3,30 / 3,36 |
| hub_arena_idle | 3,82 / 4,39 | 5,08 / 6,11 | 0,84 / 0,99 | 3,30 / 5,85 | 3,35 / 3,75 |
| hub_journal_first_1s | 4,01 / 4,08 | 5,87 / 5,94 | 0,34 / 0,32 | 3,06 / 1,95 | 3,04 / 3,14 |
| hub_journal_idle | 3,78 / 4,04 | 5,56 / 5,74 | 0,37 / 0,39 | 3,73 / 5,10 | 2,83 / 3,11 |
| hub_shop_first_1s | 6,46 / 7,47 | 8,35 / 10,55 | 0,60 / 0,74 | 6,63 / 7,64 | 4,74 / 5,27 |
| hub_shop_idle | 5,52 / 5,60 | 6,91 / 7,04 | 0,29 / 0,27 | 2,17 / 1,98 | 4,47 / 4,74 |
| swipe_pages | 4,91 / 5,52 | 7,56 / 7,99 | 0,69 / 0,79 | 64,89 / 76,34 | 3,67 / 4,05 |

- **Prvi krug (bez mira) je našao trošak:** `swipe_pages` main max 68,4 ms (B) prema 61,7 ms (A) u oba
  ponavljanja. Stari Journal `prewarm()` (~60 ms, jedan komad) je kroz red išao u PRVOM mirnom frejmu
  poslije snapa, zajedno s poslom stranica u tom frejmu; stari tajmer je padao u nasumičan trenutak.
  Popravka: `PREWARM_CALM_MS = 120` (hub miran 120 ms prije komada). Drugi krug (tabela): 64,9 / 76,3 ms.
- `hub_switch_bench` (headless, prvi krug): dijelovi promjene stranice isti (Journal `refresh_for_meta_hub`
  4,3 / 4,4 ms, Shop 10,4 / 10,8 ms, `stage.refresh` 1,4 / 1,5 ms).
- Kuke huba kad nijedna stranica nema `hub_prewarm_step`: jedan `is_empty()` po frejmu; `HubPressable`
  sa `action_on_release = false`: isti put kao prije (`_input` ugašen). PartMotion / SeasonAmbient kapa
  nemaju potrošača dok U1 / U2 / U4 ne uđu — njihov trošak je izmjeren u kitu (fps-budzet-godot § 9) i
  pakete koji ih koriste mjere oni.
- Laptop: main nit hub_journal_first_1s max +1 ms u oba kruga (3,0 / 2,0 ms) — u šumu, daleko ispod budžeta.

## Reduce motion

- `PartMotion`: uniform `still` = 1 (dijelovi stoje na mjestu, mirna alfa), i kad vlasnik traži pokret.
- Njihanje: miran materijal (`sway_material(true)`), zamjena materijala, bez obilaska čvorova.
- `SeasonAmbient` s `follow_reduce_motion`: petlja stane (`set_process(false)`), mirna slika ostaje;
  i bez poziva grupe stane u sljedećem frejmu.
- Tab: bez pomaka 48 px; sheet: povratak odmah; prelazi ~55 % (`dur`); pritisak 0,08 s ostaje.
- `bloom_step`: tih (bina odmah T3).
- Isključenje RM: grupa `RM_GROUP` ih pokrene odmah; dok Settings ne zove grupu, pokrenu se kad se
  ekran opet pokaže (`visibility_changed` / ulazak u stablo).
- Provjereno: `reduce_motion_smoke` (cijeli, i stari dio), GUT `test_ui_motion_tokens`, i na prozoru
  (GL Compatibility): pod `still` dijelovi i cvijet stoje (0 promijenjenih tačaka za 0,6 s).

## Za katalog (rezervisano #310–319)

- **#310 — `get_meta(key, null)` bez ključa javlja grešku.** U Godotu 4.7 `null` kao rezerva znači
  „bez rezerve": `Object.get_meta` ispiše *The object does not have any 'meta' values with the key*
  i GUT to broji kao neočekivanu grešku. **Pravilo:** `if node.has_meta(k): … get_meta(k)` (ili rezerva
  koja nije `null`). Nađeno u `UiMotion.press` (`test_ui_motion_tokens`).
- **#311 — tajmer pokrenut usred dugog frejma okine ranije.** `create_timer(0,3)` napravljen u frejmu
  kupovine (save, JSON) dobije cijeli taj frejm u prvoj delti: u GUT-u je `unlock` došao 131–229 ms
  poslije `coins_spend`. **Pravilo:** zvuk / događaj koji mora biti X ms poslije nečega čuvaj rok po
  satu (`Time.get_ticks_msec() + X`) i tajmer ponovo navij za ostatak (`AudioManager._wait_season_unlock`).
- **#312 — pokrov roditelja i djeteta: drugi zapis zapamti već pomjeren položaj.** Kad su pod pokrovom i
  stranica i njen dio, zapis dijela je čuvao položaj stranice POSLIJE pomaka, pa je prekid vratio
  stranicu na pogrešno mjesto (x 2160 umjesto 0). **Pravilo:** stanje zajedničkog roditelja čuvaj jednom,
  s brojačem korisnika (`_cover_pages`), ne u zapisu svakog djeteta.
- **#313 — test swipea huba: puštanje van pagera otkaže swipe, a Home kartica sezone blokira swipe.**
  `SwipePager` na puštanje van svog recta zove `_cancel_active_pointer` (stranica se vrati), a
  `SeasonStage` drži karticu, tabove i strelice u `block_hub_swipe`. Kontrolni swipe koji krene na
  sredini Homea i ode −620 px nikad ne promijeni stranicu. **Pravilo:** swipe u testu počni na ≥ 80 %
  širine i završi u pageru; probnu površinu stavi na zamjensku stranicu (`touch_rail_smoke`).
- **#314 — `SwipePager.is_moving()` je true poslije svakog puštanja.** Puštanje bez swipea zove
  `_ensure_page_aligned(true)` → snap tween (~0,28 s) i kad je stranica već poravnata. Test „hub se nije
  pomjerio" ne smije čitati `is_moving()`; mjeri `get_scroll_page()` u toku geste.
- **#315 — dodir van viewporta ne stiže ni do `_input`.** `root.push_input` s pozicijom van ekrana
  (npr. (−40, −40)) ne isporuči događaj ni `_input` čvorovima. Za dodir „koji ništa ne klikne" stavi
  providni štit (`MOUSE_FILTER_STOP`, visok z) preko ekrana — `_input` ga vidi, GUI dio pojede štit.
- **#316 — `ArrayMesh.get_aabb()` ne vraća `custom_aabb`.** 2D renderer siječe mrežu po `custom_aabb`
  (`MeshStorage.mesh_get_aabb`), a `get_aabb()` vraća granice tačaka. Mreža čije tačke pomjera vertex
  shader (PartMotion: sve 4 tačke dijela su u centru) mora imati `custom_aabb`; test čita `custom_aabb`.
- **#317 — pozadinski komad u PRVOM mirnom frejmu sabere se s poslom tog frejma.** Red pripreme koji
  čeka samo `not is_moving()` okine u frejmu u kojem snap pagera stane (i stranice rade svoje): najgori
  frejm swipea +7 ms (68,4 / 61,7 ms u A/B-u). **Pravilo:** pozadinski posao čeka mir određeno vrijeme
  (`PREWARM_CALM_MS` 120 ms), ne samo prvi frejm bez pokreta.
- **#318 — `call_group` je metoda `SceneTree`, ne `Window`.** `get_root().call_group(...)` u `-s` smokeu
  baci *Nonexistent function 'call_group' in base 'Window'*, funkcija stane usred provjere, Reduce motion
  ostane isključen, pa 12 kasnijih provjera pada s lažnim porukama („popup box scales…"). **Pravilo:**
  u `extends SceneTree` skripti `call_group(...)` direktno (ili `get_tree()` u čvoru); kod gomile padova
  prvo pročitaj prvi `SCRIPT ERROR` u logu.
- **#319 — `_exit_tree` roditelja dolazi tek kad su sva djeca izašla iz stabla (N-42).** Hub je u
  `_exit_tree` javljao stranici `hub_page_left`, a stranica je tada već bila van stabla: `get_tree()` je
  null, `create_tween()` javi grešku, `call_group` ne ide. Isto važi za `tree_exiting` i
  `NOTIFICATION_EXIT_TREE` roditelja. **Pravilo:** posao koji djeci treba stablo pri izlasku roditelja
  ide u `tree_exiting` zadnjeg djeteta (djeca izlaze od zadnjeg prema prvom) ili prije promjene scene;
  probna stranica u smokeu neka zapiše `is_inside_tree()` u trenutku poziva.
- Bez broja (za koordinatora, ako želi unos): **N-40 — dvije ispravne grane, dupli posao poslije spajanja.**
  Hub je zvao `refresh_for_meta_hub` i `hub_page_entered`, Shop je u kuki zvao isti refresh. Testovi
  obje grane su prolazili, jer je svaka zvala kuke ručno ili probnom stranicom. Popravka iz reviewa u hubu
  bi pak pokvarila treći paket (U4-a Journal), koji je u međuvremenu napisan za oba poziva. **Pravilo:** test
  ugovora kuke ide kroz pravi hub i pravu stranicu (`hub_prewarm_smoke` korak 0 broji `refresh_shop()` preko
  grupe `meta_hub`), a ugovor se mijenja tek kad su pročitani svi potrošači kuke (`git grep hub_page_entered`).

## Za UZ

1. **`ui_settings.gd`** (nije U0b): poslije postojećih `call_group("ui_pip", "on_reduce_motion_changed")`
   dodati jedan red `tree.call_group(UiMotion.RM_GROUP, "on_reduce_motion_changed")` — tada PartMotion,
   njihanje preko PartMotion i SeasonAmbient (`follow_reduce_motion`) reaguju na prekidač odmah, i kad
   je RM isključen dok je ekran otvoren. `reduce_motion_smoke` već zove istu grupu ručno.
2. Katalog #310–#319 iz sekcije iznad u `greske-katalog.md`.
3. `changelog.md`: U0b (API iznad).
4. U4: pokrov za prvo crtanje je samo servis — mjerenje na prozoru (headless ne crta) ostaje U4.
5. `.uid` fajlovi novih skripti (`part_motion.gd.uid`, `touch_drive.gd.uid`, smokeovi, GUT) su u U0b commitu;
   tuđi `.uid` koje je napravio import u ovom worktreeu nisu commitani.
6. Postojeći GUT nije hermetičan (nije U0b): `test_iap_grant.test_loot_burst_token_grants_once` i
   `test_iap_billing_flow.test_consumable_consumes_and_grants_once_per_token` padaju kad se cijeli GUT
   pusti drugi put na istom `user://` (token `tok-burst` / `tok-lb` ostane zapisan kao dodijeljen).
   Na čistom APPDATA prolaze. Kandidat za katalog / popravku testa (reset tokena u `before_each`).
7. **Topli ulaz u Shop i s N-40 traje 11–17 ms na laptopu** (`hub_switch_bench`, topli dio): `refresh_shop()`
   osvježi sve četiri stranice i prođe kroz sve kartice (`let_touch_through`) pri svakom ulazu. Kandidat za
   U0a: pri ulazu osvježiti samo vidljivu stranicu, a ostale kroz `hub_prewarm_step`. Nije dio U0b popravke.
8. **U0a / U3a / U4 nisu dirani osim jednog uslova u `shop_screen.gd`** (N-40). Ugovor kuka je sada zapisan
   u API-ju: hub zove `refresh_for_meta_hub`, pa `hub_page_entered`; stranica sama pazi da ne radi dvaput.
9. **Dva smokea padaju na vrhu integracije `9147fd6` (i bez U0b popravki, provjereno istim runom):**
   - `ads_only_design_smoke`: „v1 tab should be 336 wide, got 249" — Shop ima 4 taba (U3a: Support ostaje i
     bez IAP-a, O1), smoke očekuje 3. Plan ugradnje smoke daje U1;
   - `low_ram_atlas_smoke`: „Home: only the equipped skin classic should have an atlas, also: blossom" —
     pod LowRamMode se na Homeu učita atlas skina koji igrač nije obukao (i „Home poslije runa").
10. `smoke-all.ps1` drži cijeli ispis Godota u memoriji (`ReadToEndAsync`) — isti obrazac koji je 31. 12.
   pojeo 5,6 GB. Ovaj krug je zato išao kroz scratch runner s ispisom u fajl i granicom od 50 MB.
