---
type: tehnicko
status: aktivan
milestone: M6
tags: [tehnicko, godot, greske, gotchas]
povezano:
  - _index
  - scene-node-pravila
  - dev-workflow
ai_sažetak: "Živa lista naučenih Godot grešaka u projektu — simptom, uzrok, rješenje. Dodaj novi unos kad nešto pukne."
---

# Katalog grešaka (gotchas)

> **Živa lista.** Kad nešto pukne i potrošiš vrijeme na to — dodaj unos ovdje. Format: **Simptom → Uzrok → Rješenje → Prevencija.**

---

## #1 — `@onready` tip ne odgovara node-u u sceni

**Datum:** 2026-07-03 (M6 B2, prvi playtest)

**Simptom:**
- Swipe radi (kvadratić se pomiče), ALI tajmer stoji na "75s", orb brojač na 0, ništa se ne spawna ni ne kreće.

**Uzrok:**
```gdscript
@onready var loot_overlay: Control = $LootOverlay   # LootOverlay je CanvasLayer!
```
`CanvasLayer` nije `Control`. Godot baci grešku pri izvršavanju te linije u `_ready()` i **prekine ostatak `_ready()`** — `_start_run()` se nikad ne pozove, `run_active` ostane `false`, pa `_process()` odmah izlazi (`if not run_active: return`). Swipe radi jer je `player.gd` nezavisna skripta.

**Rješenje:**
```gdscript
@onready var loot_overlay: CanvasLayer = $LootOverlay   # tip = tip u sceni
```

**Prevencija:**
- [[scene-node-pravila|scene-node-pravila]] "Zlatno pravilo": tip u `@onready` = tip node-a u sceni.
- **Headless smoke-test** ([[dev-workflow|dev-workflow]]) bi ovu grešku ispisao u konzolu prije nego što se otvori editor.
- Prati Godot **Output/Debugger panel** — greška je bila tamo, samo neuhvaćena.

---

## #2 — `_draw()` na `Area2D` + Control portrait size 0

**Datum:** 2026-07-04 (F1 Pip placeholder)

**Simptom:**
- U runu se vidi samo HUD tekst "Pip" gore lijevo; zeko se ne crta na dnu ekrana.
- Main menu / HUD portrait prazan (samo layout).

**Uzrok:**
1. Custom `_draw()` na `Area2D` nije pouzdano vidljiv u play modu (collision node, ne vizualni).
2. `Control` s `custom_minimum_size` ali `size == (0,0)` prije layouta → `scale = 0` u `_draw()`.

**Rješenje:**
- Pip vizual kao **`Node2D` child** (`PipVisual` + `pip_visual.gd`) koji crta u `_draw()`.
- UI portrait: `_ensure_size()` + `NOTIFICATION_RESIZED` u `pip_placeholder_control.gd`.

**Prevencija:**
- Vizual lika = **Node2D/Sprite2D child**, ne `_draw()` na `Area2D`.
- UI custom draw: provjeri `size` prije crtanja.

---

## #3 — Viewport 0×0 u `_ready()` → Pip gore lijevo, nema laneova

**Datum:** 2026-07-04 (F2)

**Simptom:**
- Pip u gornjem lijevom kutu (0,0); nema vertikalnih traka; spawn/scroll ne radi ili je sve na jednoj točki.

**Uzrok:**
`get_viewport_rect().size` u `_ready()` ponekad još **0×0** → `lane_x_positions = [0,0,0]`, `player.position.y = 0`.

**Rješenje:**
- `await` dok viewport nije ≥ 100 px visine prije `_calculate_lanes()`.
- Lane guide: **`Line2D`** umjesto `ColorRect` pod `Node2D`.

**Prevencija:** `_wait_for_viewport()` pri svakom world setupu; ne računaj lane pozicije u prvom frameu bez provjere.

---

## #4 — `CONNECT_DEFERRED` na `Button.pressed` ne poziva handler

**Datum:** 2026-07-04 (M7)

**Simptom:**
- Hover i pressed vizual gumba rade, ali ništa se ne dogodi (ni Double tekst, ni promjena scene).

**Uzrok:**
`button.pressed.connect(_on_pressed, CONNECT_DEFERRED)` — na Godot 4.7 + touch emulacija callback se ne izvrši.

**Rješenje:** spoji `pressed` **bez** `CONNECT_DEFERRED`; scene change u handleru preko `call_deferred("_do_change_scene", path)` na istom Control nodeu.

**Prevencija:** [[scene-node-pravila|scene-node-pravila]].

---

## #5 — `emulate_touch_from_mouse` lomi UI klik na desktopu

**Datum:** 2026-07-04 (M7)

**Simptom:**
- Hover i pressed **vizual** gumba rade; `Button.pressed` / handler se **ne pozove** (miš na Windowsu).

**Uzrok:**
`project.godot` → `pointing/emulate_touch_from_mouse=true` — klik miša postane touch event; `BaseButton.pressed` često ne okine handler (Godot 4.7).

**Rješenje:**
1. `emulate_touch_from_mouse=false` u `project.godot` + `Input.emulate_touch_from_mouse = false` u `GameState._ready()` (runtime sigurnost).
2. **`UiClickButton` extends `PanelContainer`** (ne `Button`) — hvata miš + touch u `gui_input`, emituje `clicked`. BaseButton interno guta signale na desktopu.
3. `SceneRouter` autoload za promjenu scene iz UI-a.

**Prevencija:** svi gameplay UI gumbi koriste `UiClickButton`; scene change preko `SceneRouter`.

---

## #6 — Novi sprite nevidljiv (`load()` = null)

**Datum:** 2026-07-06 (C2 Pip art pass)

**Simptom:**
- Pip (ili drugi PNG/SVG) **potpuno nevidljiv** u runu i UI; nema `SCRIPT ERROR`.

**Uzrok:**
Novi fajl u `game/assets/` dodan izvan editora. Godot **nije importao** asset → `ResourceLoader.exists()` = false → `load()` vraća `null` → `Sprite2D` bez texture.

**Rješenje:**
1. `.\scripts\godot-import.ps1` (ili `godot-run.ps1` koji sada import radi automatski)
2. Commit **`pip_idle.svg.import`** uz source fajl
3. `pip_assets.gd`: provjeri `ResourceLoader.exists` + fallback na `PipDraw`

**Prevencija:**
- [[dev-workflow|dev-workflow]] — import prije playtesta
- `.cursor/rules/godot-assets-import.mdc`
- Agent: nakon novog asseta uvijek `godot-import.ps1`

---

## #7 — Android emulator: "Unable to set up Godot engine" / crni ekran

**Datum:** 2026-07-09 (D4 screenshot prep), prošireno 2026-07-10

**Simptom:**
- Klik na ikonu igre u emulatoru → **Unable to set up Godot engine** (ili crni ekran).
- Logcat: `createContext failed: EGL_SUCCESS` ili `Couldn't present to Vulkan queue (VkResult error 5)`.

**Uzrok (lanac):**

| # | Problem | Simptom |
|---|---------|---------|
| 1 | Stari test APK (`com.example.newgameproject`) | Pogrešna app / crash |
| 2 | Export bez **x86_64** ABI | APK ne radi na Pixel AVD |
| 3 | **API 30 system image** → guest `ANDROID_EMU_gles_max_version_2` (GLES 2 only) | Godot 4 `gl_compatibility` treba **GLES 3+** → `createContext failed: EGL_SUCCESS` |
| 4 | Stale export cache → manifest `rendering.method=mobile` (Vulkan) | Engine starta, ali crni ekran (Vulkan queue error) |
| 5 | **SwiftShader** na API 33 | Godot starta, ali shader uniform limit (261) — koristi **`-gpu host`** |

**Rješenje (provjereno 2026-07-10):**

1. Instaliraj **API 33+** system image (`google_apis` ili `google_apis_playstore`, x86_64):
   ```powershell
   sdkmanager "system-images;android-33;google_apis;x86_64"
   ```
2. Kreiraj AVD **Pixel_4_API33** (skripta ispod to radi automatski).
3. Pokreni emulator s **host GPU** (AMD integrisana OK na API 33):
   ```powershell
   .\scripts\start-android-emulator.ps1              # Pixel_4_API33, -gpu host
   .\scripts\android-launch-game.ps1                 # install + start + logcat
   ```
4. Export: `x86_64=true`, manifest `gl_compatibility`, `merge_meadow_debug.apk`.
5. **Ne koristi Pixel_4 (API 30)** za Godot 4 — guest je uvijek GLES 2, bez obzira na SwiftShader/host.

**Prevencija:**
- `export_presets.cfg`: `x86_64=true`, `command_line/extra_args="--rendering-driver opengl3"`.
- `project.godot`: `renderer/rendering_method.mobile="gl_compatibility"`.
- Dev emulator: **Pixel_4_API33** (ne API 30 s default GPU).
- Screenshot tek nakon svježeg exporta iz `game/`.

---

## #8 — Loot → Camp: dupli klik pokreće Play

**Datum:** 2026-07-10

**Simptom:** Fail loot → **To Camp** → kamp se otvori, ali odmah krene novi run.

**Uzrok:** `camp_controller._unhandled_input` hvata **mouse release** na Play poziciji. To Camp i Play su skoro isti Y; release nakon scene change aktivira Play.

**Rješenje:**
1. Uklonjen dupli button routing iz `camp_controller` (`UiClickButton.clicked` je dovoljan).
2. `SceneRouter` blokira UI input 400 ms nakon `change_to`.
3. `UiClickButton` ignorira input dok je block aktivan.
4. Loot zaključava gumbe pri odlasku u kamp.

**Prevencija:** ne dodavati `_unhandled_input` release-handling za gumbe s `UiClickButton`.

---

## #10 — Shop: `ScrollContainer` + `custom_minimum_size.x` sync → crash (signal 11)

**Datum:** 2026-07-29 (D0 polish)

**Simptom:** Klik **Shop** (ili headless `shop_open_smoke.gd`) — Godot **signal 11** / „Object was deleted while awaiting a callback”; cijeli proces pukne.

**Uzrok:** `shop_screen.gd` slušao `MainScroll.resized` i postavljao `MainContent.custom_minimum_size.x = scroll.width`. Na Godot 4.7 (OpenGL, headless) to pokrene layout petlju / use-after-free u ScrollContainer-u.

**Rješenje:**
1. Ukloniti `_sync_scroll_width` / `resized` handler na shop `MainScroll`.
2. Širinu sadržaja držati preko `size_flags_horizontal = EXPAND_FILL` na `MainContent` (bez runtime min-width sync-a).
3. Dinamički shop redovi: `HBoxContainer` / `VBoxContainer` (ne `PanelContainer.new()` u scrollu).

**Prevencija:** `UiClickGuard` autoload + `scripts/dev/ui_button_click_smoke.gd` prije playtesta; ne sync-ati `custom_minimum_size` iz `ScrollContainer.resized` bez potrebe.

---

## #9 — Autoload `GameState` ne učitava → Play (i sve) ne radi

**Datum:** 2026-07-12 (D0 / Mochi)

**Simptom:** Main menu **Play** ne reagira; u Godot outputu `Invalid access ... on Nil` za `GameState`.

**Uzrok:** Parse error u `game_state.gd` — `mochi_unlock_seen` korišten u save/load bez `var` deklaracije. Cijeli autoload padne; global `GameState` je `null`.

**Rješenje:** Dodati `var mochi_unlock_seen: bool = false` uz ostale companion varijable.

**Prevencija:** headless `--verbose` ili `--quit-after 3` — provjeri da se `GameState` pojavi u root children; svaka nova save polja mora imati `var`.

---

## #11 — Meta hub: `Invalid new child index` pri lazy load stranice

**Datum:** 2026-07-29 (D0-F2)

**Simptom:** Loot → Camp/Arena ili `go_to_page(3)` pri bootu — ERROR `Invalid new child index: 3` u `meta_hub_controller._load_page`.

**Uzrok:** `host.move_child(page, index)` zahtijeva da host već ima dovoljno djece; stranice su se učitavale out-of-order (npr. Arena prije Shop/Home).

**Rješenje:** `_ensure_page_slots()` — 5 placeholder `PageSlot_*` kontrola prije učitavanja; zamjena slota pravom scenom na indeksu.

**Prevencija:** `meta_hub_flow_smoke.gd` + `loot_camp_nav_smoke.gd`.

---

## Kako dodati novi unos

```markdown
## #N — kratak naslov

**Datum:** YYYY-MM-DD (milestone/checkpoint)

**Simptom:** što se vidi / ne radi.

**Uzrok:** prava tehnička greška.

**Rješenje:** konkretna promjena (kod/postavka).

**Prevencija:** koje pravilo/doc ovo sprječava ubuduće.
```

---

## #12 — Signal emit + `.bind` = dupli argument (Shop cosmetics)

**Datum:** 2026-08-16 (M8 D0, Bug-017)

**Simptom:**
- Klik na „N coins“ u Shop Cosmetics ne smanjuje wallet; dugme izgleda klikabilno.

**Uzrok:**
```gdscript
signal buy_pressed(item_id: String)
row.buy_pressed.connect(_on_cosmetic_buy.bind(item_id))
# emit(item_id) + bind(item_id) → handler dobije 2 argumenta, očekuje 1 → fail
```

**Rješenje:**
```gdscript
row.buy_pressed.connect(_on_cosmetic_buy)  # koristi emitirani ID
```

**Prevencija:**
- Kad signal već nosi ID, **ne** `.bind` isti ID.
- Headless smoke za buy path (`shop_cosmetic_buy_smoke.gd`).

## #13 — Home season kartice gutaju swipe (`mouse_filter STOP`)

**Datum:** 2026-08-19 (HOME-02 HIT-A)

**Simptom:** Swipe/tap sezona radi samo u prazninama između panela. Srednja kartica nije klikabilna; bokovi nisu swipeable.

**Uzrok:** `PanelContainer` slotovi i Labeli default/STOP. `SeasonStage.gui_input` nikad ne vidi prst na kartici.

**Rješenje:** `MOUSE_FILTER_IGNORE` na `Row` stablu (`_ignore_hits`); Stage ostaje STOP. Browser/Unlock sheet ne IGNORE.

**Prevencija:** `season_home_smoke` assert filtera; [[../../03-content/ideje-home-hit-targets-tehnika|HOME-02 tehnika]].

## #14 — SurfaceTool mesh "inside-out" (CCW winding iz glTF/three.js navike)

**Datum:** 2026-09-16 (CD capability test, `seed_bag_mesh.gd`)

**Simptom:** Proceduralni mesh izgleda prozirno/šuplje uz `CULL_BACK`, iako su normale tačne i isti model iz `.gltf`/`.obj` izgleda ispravno.

**Uzrok:** Godot koristi **clockwise** front face. glTF, OBJ i three.js koriste counter-clockwise, a Godotovi importeri pri uvozu okreću redoslijed. SurfaceTool/ArrayMesh ne okreću ništa.

**Rješenje:** u builderu dodaj vrhove redom `a, c, b` (normala i dalje `(b−a)×(c−a)` prema van).

**Prevencija:** headless provjera: za svaki trokut `(b−a)×(c−a)` mora biti **suprotan** spremljenoj normali, kao kod uvezenog glTF-a (`_cd_sandbox/_cc_verify/cd_verify_smoke.gd`).

## #15 — Android export ne prihvata scenu s komandne linije

**Datum:** 2026-09-16 (benchmark na emulatoru)

**Simptom:** `adb shell am start ... --esa command_line_params res://.../scena.tscn` → logcat: `ERROR: Scene path was specified on the command line, but this Godot binary was compiled without support for path overrides. Aborting.`

**Uzrok:** export templates su kompajlirani s `disable_path_overrides`. `GodotAppLauncher` alias uz to odbacuje extras, a `GodotApp` nije exported (treba `adb root`).

**Rješenje:** za jednokratni APK privremeno promijeni `application/run/main_scene` u `project.godot`, uradi `--export-debug` u scratch putanju, pa vrati backup i provjeri hash.

**Prevencija:** ne gubi vrijeme na intent extras za izbor scene. Benchmark scena se mora sama ugasiti (`get_tree().quit()`) i ispisati rezultat u konzolu (logcat).

## #16 — `queue_free` + novi child u `configure()` = beskonačna petlja resize-a i crash

**Datum:** 2026-09-21 (Home redizajn, `HomePremiumHeader`)

**Simptom:** meta hub pada već u prvom frejmu: stotine redova `Object was deleted while awaiting a callback.`, pa `CrashHandlerException: signal 11`. Sama Home scena, učitana bez huba, radi.

**Uzrok:** `configure()` je brisao tačkice s `queue_free()` i odmah dodavao nove. Stare žive do kraja frejma, pa je red svakim pozivom bio širi za 264 px. ScrollContainer s `horizontal_scroll_mode = DISABLED` preuzima širinu sadržaja → `resized` → `_refresh_trail()` → `configure()` → još širi red … zauvijek u istom frejmu.

**Rješenje:** djeca se ponovo koriste (sakrij višak, dodaj samo ako fali), a `_on_trail_resized` osvježava samo kad se promijeni visina (širina ne mijenja raspored).

**Prevencija:** u kodu koji se zove iz `resized` nikad `queue_free` + `add_child` istog sadržaja; ako baš mora, `remove_child` prije `queue_free`. Pri sumnji: privremeni brojač poziva s `Engine.get_process_frames()` odmah pokaže petlju u jednom frejmu.

## #17 — Home se izlijeva van ekrana (min. širina djeteta razvuče VBox)

**Datum:** 2026-09-23 (HOME-20, Season Stage v2)

**Simptom:** cijela Home kolona 1286 px umjesto 1032 — kartica, dock i Play red izlaze 103 px lijevo i desno.

**Uzrok:** stari "Daily gift" sadržaj (ikona + dva teksta u redu) imao je minimalnu širinu 438 px; `PlayRow` (836 + 12 + 438) je prisilio `HomeColumn` na svoju min. širinu, a kontejneri je ne smanjuju ispod nje.

**Rješenje:** Gift je sada custom `Control` od tačno 180 × 180 (crta sadržaj u `_draw()`), stage je apsolutni raspored iz `SeasonStage.dc.html`.

**Prevencija:** `season_home_smoke` provjerava tačne rectove i da nijedna vidljiva kontrola Home stranice ne izlazi iz 1080 × 1597.

## #18 — Nunito variable: `variation_opentype = {"wght": 900}` ne radi

**Datum:** 2026-09-23 (HOME-20)

**Simptom:** sve težine iste širine kao default (200); tekst tanak.

**Uzrok:** `FontVariation.variation_opentype` ne prepoznaje string ključ `"wght"`.

**Rješenje:** int tag `0x77676874` (ili ime ose `"weight"`) — `UiStage.AXIS_WEIGHT`.

**Prevencija:** kod novog variable fonta izmjeri `get_string_size` za 400 i 900; moraju se razlikovati.

## #19 — `move_child(a, b.get_index())` stavi `a` IZA `b` kad ide naprijed

**Datum:** 2026-09-23 (HOME-19 polje sezone)

**Simptom:** u polju sezone redoslijed livada → Play → nadogradnje → korpa umjesto livada → korpa → nadogradnje → Play.

**Uzrok:** `move_child` prvo ukloni dijete pa ga ubaci na indeks; kad se pomjera unaprijed, indeks cilja je već pomaknut za 1.

**Rješenje:** red djece je u `.tscn`; runtime pomjeranje uklonjeno.

**Prevencija:** raspored drži u sceni; ako baš treba `move_child` unaprijed, cilj je `b.get_index() - 1`.

## #20 — skok na sekciju u `ScrollContainer`: pozicija djeteta već sadrži skrol

**Datum:** 2026-09-24 (Shop chipovi Looks · Seasons · Boosters · Support)

**Simptom:** prvi tap na chip odskroluje tačno, svaki sljedeći stane prekratko (Support je pokazivao kraj sezona).

**Uzrok:** `ScrollContainer` skroluje tako što pomjera svoje dijete, pa `pad.position.y` postaje `-scroll`. Cilj je računat kao `sekcija.position.y + pad.position.y`, što je oduzimalo već preskrolanu visinu.

**Rješenje:** cilj se računa samo iz sadržaja (`sekcija.position.y + content.position.y`), bez pozicije skrolovanog kontejnera — isto i za scroll-spy.

**Prevencija:** za `scroll_vertical` koristi koordinate unutar sadržaja; ako baš treba globalno, oduzmi `scroll.global_position.y` i dodaj trenutni `scroll_vertical`.

## #21 — smoke test javi „OK", a skripta se nije ni kompajlirala

**Datum:** 2026-09-28 (Home v3 prenos)

**Simptom:** `godot --headless -s scripts/dev/X_smoke.gd` ispiše „X_smoke OK" i izađe s 0, a iznad stoji `SCRIPT ERROR: Compile Error` (npr. `Identifier not found: GameState` ili `Could not find type "HomeV3Glyph"`).

**Uzrok:** dva odvojena slučaja.
1. `-s` skripta (`extends SceneTree`) kompajlira se **prije** autoloada. Ako statički koristi klasu (`UiHomeV3.X`, `as HomeV3Card`) koja preko lanca ovisnosti koristi autoload identifikator (`PipDraw` → `GameState`), kompajliranje padne.
2. Nova `class_name` klasa napravljena izvan editora nije u global class cacheu dok Godot ne odradi import, pa je druge skripte ne vide.

**Rješenje:** u testu učitaj takvu klasu tek u `_run()` (`var V: GDScript = load("res://…/ui_home_v3.gd")`, pa `V.KONSTANTA`), bez statičkih tipova. Poslije nove `class_name` klase pokreni `--headless --import` (ili `godot-import.ps1`).

**Prevencija:** u izlazu testa uvijek traži i `SCRIPT ERROR`, ne samo „OK" (`grep -c "SCRIPT ERROR"` mora biti 0).

**Dopuna 2026-10-14 (zvuk):** isto važi za `class_name` klase koje test koristi direktno (`UiPip`, `UiPopups`, kartice…) — kad one statički pozovu autoload (`AudioManager.play`), `-s` test pada. Zato zvuk ide kroz `Sfx` (`scripts/visual/sfx.gd`): statičke funkcije koje autoload traže u toku igre (`root.get_node_or_null("AudioManager")`), a bez njega su tihe. Isti obrazac za svaki budući servis koji zovu i UI klase.

**Dopuna 2026-10-21 (balans):** `PopupButton` → `HubPressable` → `SceneRouter` — `PopupButton.new()` u `-s` testu ne kompajlira („Identifier not found: SceneRouter"). U `economy_balance_smoke` dugme se pravi s `load("res://scripts/ui/popup/popup_button.gd").new()` i `call()` / `set()`.

## #22 — tekstura iz `load()` u `_draw()` se crta kao bijeli pravougaonik

**Datum:** 2026-10-05 (Sezone faza 1, prepreke u runu)

**Simptom:** nova SVG prepreka u runu je bijeli pravougaonik tačno svoje veličine (176 × 150). Headless provjera piksela teksture je ispravna, a ista tekstura na `Sprite2D` se vidi normalno.

**Uzrok:** `draw_texture_rect(load(path), …)` u `_draw()` upisuje u canvas samo RID teksture, ne i referencu na `Texture2D`. Kad `_draw()` završi, niko ne drži resurs, pa se oslobodi i renderer crta nevažeći RID (bijelo). Ako isti resurs drži neko drugi (npr. `Sprite2D`), greška se ne vidi.

**Rješenje:** teksturu koju crtaš drži u varijabli ili statičkom kešu (`static var _tex_cache` u `obstacle_visual.gd`, `FlowerAssets._cache`, `PipAssets._skin_cache`).

**Prevencija:** nikad `load()` direktno u argumentu `draw_*` poziva; tekstura mora imati vlasnika koji živi dok se crtež vidi.

## #23 — oslobođen objekat je `== null`: „isti cilj" grana proguta sakrivanje

**Datum:** 2026-10-05 (Merge Hint u Areni)

**Simptom:** zagrade Merge Hinta ostanu na polju poslije spajanja para i kad sesija Arene završi.

**Uzrok:** `set_target(null)` je prvo provjeravao `if target == _target: follow(); return`. Kad se označena sjemenka spoji, `_target` je oslobođen objekat, a u Godotu 4.7 je `oslobođen == null` **true** (headless provjera: `freed == null` true, `freed != null` false, `is_instance_valid(freed)` false). Zato je `null == _target` prošlo kao „isti cilj" i oznaka se nikad nije sakrila. Uz to `set_arena_page_active(false)` gasi `_process`, pa se oznaka ne bi ni osvježila.

**Rješenje:** poredi s `get_target()` (vraća `null` za nevažeći), stanje „prikazano" drži u svom flagu (`_shown`), ne u `visible` dok traje izlaz, a na kraju sesije i pri gašenju stranice zovi `clear_now()`.

**Prevencija:** za čuvanu referencu na čvor koji može nestati nikad ne poredi `== null` / `==` direktno; prvo `is_instance_valid()`.

**Dopuna 2026-10-14 (muncher, „sjemenka pobjegla"):** ista zamka. `if _target_chip != null and not is_instance_valid(_target_chip)` nikad nije uhvatio spojenu metu, jer je oslobođena meta već `== null`. Rješenje: flag `_target_held` (meta je postojala u prošlom ticku) + `is_instance_valid` / `is_queued_for_deletion()`; test `muncher_rig_smoke.gd`.

## #24 — GL Compatibility na laptopu ne reže crtanje (ni `clip_contents`)

**Datum:** 2026-10-05 (kartica izbora sezone i Shop kartica)

**Simptom:** recept Season Kita ide do −2 / 102 / 101 % recta, pa pozadina kartice izbora i Shop kartice viri izvan okvira kartice (najviše u swipeu između kartica).

**Uzrok:** proba sa `--rendering-driver opengl3` na AMD iGPU (i u SubViewportu i u glavnom prozoru): crvena površina veća od svog Controla ostala je neodrezana i sa `clip_contents = true` na roditelju, i sa `RenderingServer.canvas_item_set_clip` + `canvas_item_set_custom_rect` na zasebnom canvas itemu. Scissor se ovdje ne primjenjuje, pa se rezanje ne može prepustiti rendereru.

**Rješenje:** rezati geometriju. `SeasonBackdrop` reže slojeve u % na [0, 100] jednom pri gradnji (`Geometry2D.intersect_polygons` / `intersect_polyline_with_polygon`), a oblik koji viri preko recta pri crtanju trokut po trokut. Uglovi kartice i dalje idu maskom u boji stranice.

**Prevencija:** crtež koji mora ostati u okviru na ovom rendereru ne smije izaći iz svog recta; ne oslanjaj se na `clip_contents` / `clip_children` za ukrasne mreže.


**Dopuna 2026-10-12 (Album):** lista u `ScrollContainer` iza okvira je izlazila ispod donje ivice zlatnog okvira. Obrazac koji radi: lista je pravougaona „rupa", oko nje četiri neprozirna `ColorRect` poklopca (z iznad liste), pa obrub prozora (`draw_center = false`, z iznad poklopaca) — `UiJournal.list_window()`, test `album_window_smoke.gd`. Isti princip ima Settings: neproziran TopBar iznad liste.
## #25 — smoke testovi pregaze pravi save

**Datum:** 2026-10-05 (Sezone faza 1)

**Simptom:** poslije punog headless prolaza kroz `scripts/dev/*_smoke.gd` pravi save (`%APPDATA%/Godot/app_userdata/Merge Meadow/player_save.json`) ima druge `active_season_id`, `owned_paid_seasons`, `magnet_level`, `wallet_coins`, `home_band`, `wardrobe_seen` i `lifetime_seeds_collected`.

**Uzrok:** `--script` test i igra dijele isti `user://`. GameState snima skoro na svaku promjenu (`save_player_save()`), a 24 smoke testa i `balance_snapshot.gd` mijenjali su stanje ili brisali `player_save.json` bez backupa.

**Rješenje:** test u `_initialize()` uzme `CampSmokeUtil.backup_save()` (to je prije nego GameState boota), a svaki izlaz ide kroz `_quit(code)`, koji zove `CampSmokeUtil.restore_save(self, _backup)` pa `quit(code)`. Prazan backup znači da savea nije bilo, pa `restore_save` briše fajl koji je test napravio.

**Prevencija:** smoke test nikad ne zove `quit()` direktno, samo `_quit()`. Provjera: kopiraj save sa strane, pusti sve `*_smoke.gd`, pa `cmp` sa kopijom mora reći da su isti.

**Dopuna 2026-10-10:** odgođeni save (`save_player_save_soon`, Arena i swipe sezona) se isprazni i na izlazu (`NOTIFICATION_PREDELETE`) — **poslije** testovog vraćanja kopije. Testovi s vlastitim `_restore_save` (samo upišu fajl) su tako ostavljali testno stanje u saveu (testni save 1447 → 2003 bajta između dva mjerenja). Rješenje u `GameState`: pamti hash sadržaja koji je sam napisao ili učitao (`_save_disk_hash`); `flush_save_soon` preskače ako je fajl u međuvremenu promijenio neko drugi.

## #26 — `PackedInt32Array` u Dictionaryju: `append` ne stiže nazad

**Datum:** 2026-10-06 (Sezone faza 2, test kontrasta)

**Simptom:** mreža ćelija `grid[key] = PackedInt32Array()` pa `(grid[key] as PackedInt32Array).append(i)` ostane prazna. Svaki uzorak boje je bio „bijel", a kontrast isti za svih 8 sezona.

**Uzrok:** Packed nizovi (`PackedInt32Array`, `PackedVector2Array` …) su vrijednosni tipovi s copy-on-write. Čitanje iz Dictionaryja daje kopiju, pa `append` mijenja kopiju, ne vrijednost u rječniku.

**Rješenje:** u rječniku drži `Array` (referentni tip), ili poslije izmjene vrati niz nazad (`grid[key] = arr`).

**Prevencija:** Packed niz u Dictionaryju / Arrayu mijenjaj samo preko lokalne varijable koju na kraju upišeš nazad. Isto važi za `chunk["idx"]` u `SeasonBackdrop._append` (zato tamo stoji `chunk["idx"] = all_idx`).

## #27 — StyleBoxFlat sjena ne crta se sa `shadow_size = 0`

**Datum:** 2026-10-09 (Run HUD v2, pilula `N / 50` u Areni)

**Simptom:** „tvrda sjena 0 6 0" iz dizajna se ne vidi ispod čipa.

**Uzrok:** StyleBoxFlat crta sjenu samo kad je `shadow_size > 0`; `shadow_offset` sam ništa ne radi.

**Rješenje:** `shadow_size = 1` (gotovo tvrda sjena), kao `UiPopups._hard_shadow`.

**Prevencija:** za CSS `box-shadow: 0 Npx 0` uvijek `shadow_size = 1` + `shadow_offset`. Shop v2 `hard_shadow()` popravljen istim putem (commit 6655a82).

## #28 — Label s `text_overrun_behavior` ima minimalnu širinu 0

**Datum:** 2026-10-09 (Run HUD v2, LevelChip)

**Simptom:** „Level 12" se ne vidi u čipu; zastavica je tu, tekst ne.

**Uzrok:** kad je overrun uključen (ili `clip_text`), Label ne traži širinu teksta — u `PanelContainer`/`HBox` dobije 0 px i sav tekst se odreže.

**Rješenje:** overrun samo kad tekst stvarno ne stane, uz fiksnu `custom_minimum_size.x` (vidi `run_controller._layout_level_chip`).

**Prevencija:** test provjerava da je širina labele ≥ širine teksta (`font.get_string_size`), ne samo da tekst postoji.

## #29 — skupo crtanje: AA StyleBoxFlat i AA linije po komadu

**Datum:** 2026-10-09 (FPS pregled cijele igre, `perf_suite_bench.gd`)

**Simptom:** Arena šteka pri svakom spajanju (frejm 28–46 ms); Home kartica sezone bez cvijeća ima ~1300 draw poziva.

**Uzrok:**
- `draw_style_box` sa zaobljenim AA StyleBoxFlat košta ~0,15 ms CPU po pozivu; sjemenka u Areni ih je crtala 4–6 (0,7 ms), a posle mergea se prekrtalo ~25 sjemenki.
- Svaki AA `draw_polyline` / `draw_line` je svoj draw poziv; isprekidan rub kao niz crtica = stotine poziva svaki frejm.
- Puls / animacija rješavana kroz `queue_redraw()` cijelog crteža svaki frejm.

**Rješenje:** statični dio se iscrta jednom u teksturu (`ArenaChipBake`); sve crtice jednim `draw_multiline(..., true)`; animirani dio u zaseban čvor, pa se mijenja samo `modulate` / transform (prsten sjemenke, glava munchera, sloj rasutih elemenata livade).

**Prevencija:** prije nego nešto animiraš kroz `queue_redraw()`, provjeri cijenu crteža (`perf_suite_bench.gd`, `MM_ROOT=1 MM_VSYNC=1`). Pravilo: po frejmu se mijenjaju transformi i modulate, ne geometrija.

**Dopuna 2026-10-10:** `draw_multiline(..., true)` s **poluprozirnom** bojom za luk iz ravnih segmenata daje pruge: meki rubovi susjednih segmenata se preklapaju i dvaput miješaju (magnet prsten u runu). Za isprekidan luk: jedna mreža trouglova s trakom alfa 0 na rubu (`pip_visual._draw_dash_ring`, `RenderingServer.canvas_item_add_triangle_array`) = 1 draw poziv, pravi luk.

## #30 — `load_threaded_get` čeka sve ispred sebe u redu threadova

**Datum:** 2026-10-10 (start huba, prefetch cvijeća)

**Simptom:** posle dodavanja prefetcha tekstura start huba je duži 1,2 s; kasnije jedan frejm od ~650 ms baš kad se doda Arena stranica.

**Uzrok:** pozadinska učitavanja (`ResourceLoader.load_threaded_request`) idu kroz isti red niskog prioriteta u `WorkerThreadPool` — praktično redom. Tekstura cvijeća zatražena posle Shop i Arena scena čeka da se one učitaju (~0,6 s). Kad kartica u tom trenutku nacrta cvijeće, `load_threaded_get` (a i obični `load()` iste putanje) blokira glavni thread do kraja cijelog reda ispred.

**Rješenje:** male stvari koje UI uskoro crta (cvijeće, ~100 ms za 48 tekstura) zatraži **prije** velikih scena; ono što početna stranica crta odmah ne ide u pozadinu (`meta_hub_controller._finish_boot`: frejm kasnije prvo `FlowerAssets.prefetch_rosters()`, pa stranice).

**Prevencija:** pri dodavanju `load_threaded_request` pitaj: ko će ovo `get`-ovati i šta je ispred u redu? Mjeri vremensku liniju starta (frejm po frejm, koja stranica je dodana kad), ne samo prosjek.

## #31 — GDScript u `WorkerThreadPool` pri izlasku = pad (exit 139)

**Datum:** 2026-10-10 (Pip atlas u pozadini)

**Simptom:** smoke test ispiše „OK", pa proces padne s kodom 139 (segfault) — samo testovi koji grade Shop.

**Uzrok:** zadatak (`WorkerThreadPool.add_task` s GDScript lambdom) je još radio dok se SceneTree gasio i skripte oslobađale.

**Rješenje:** pri prvom zadatku `root.tree_exiting.connect(_drain_jobs)` — sačekaj (`wait_for_task_completion`) sve zadatke prije gašenja (`UiPip`). Svaki `add_task` mora imati tačno jedan `wait_for_task_completion`.

**Prevencija:** svaki posao u threadu treba vlasnika koji ga sačeka i na izlazu; smoke testovi gledaju i exit kod, ne samo „OK" u izlazu.

## #32 — debug pomoć koja sama mijenja save briše pravi napredak

**Datum:** 2026-10-12 (prijava: sezone se ne slažu između sekcija, kupljene nestaju)

**Simptom:** posle runa (ili novog pokretanja) kupljene premium sezone nisu „tvoje", otključana sezona iz Campa je opet zaključana, Home polje pokazuje jednu sezonu, Arena drugu.

**Uzrok:** `meta_hub_controller._ready()` i `main_menu._ready()` u debug buildu su zvali `GameState.debug_playtest_two_free()` (playtest iz CAMP-02 ere): svaki put kad se hub napravi — start, povratak iz runa — obriše `owned_paid_seasons`, vrati `unlocked_seasons` na S1 + S2, postavi aktivnu na Frost i snimi. Igrač igra debug build (`godot-run.ps1`), pa je to izgledalo kao nasumične greške sinhronizacije. Smoke testovi su to sakrili jer postavljaju `skip_debug_season_unlock = true`.

**Rješenje:** poziv izbačen; debug pomoći se zovu samo ručno (Dev sekcija u Settingsu). `season_sync_smoke.gd` namjerno NE postavlja `skip_debug_season_unlock` i provjerava da povratak u hub ne mijenja sezone.

**Prevencija:** debug pomoć koja piše u save nikad ne ide u `_ready()` ni u bilo koji automatski tok. Bar jedan test mora ići kroz igru bez „skip" zastavica koje gase dev ponašanje.

## #33 — Pip rig crta preko susjednih oznaka (z do 11)

**Datum:** 2026-10-12 (Ormar, oznaka „Free" na Classic Pipu; veo na nekupljenim skinovima)

**Simptom:** oznaka „Free" je pola sakrivena iza glave Pipa; Pip na kartici pod velom ostaje pun boje.

**Uzrok:** `UiPip` daje dijelovima riga `z_index` do 11 (`_part_z`, relativno). Sve što je u istom pregledu sa z 0 (oznake, kvačica, veo nacrtan u `_draw` pregleda) crta se ispod njih.

**Rješenje:** oznake kartice `z_index = 12` (`ItemCard.TAG_Z`); pod velom se Pip priguši `modulate.a = 0.45` (`ItemPreview.veil` setter).

**Prevencija:** UI iznad Pipa u istom kontejneru mora imati z > 11; veo koji treba da prekrije Pipa ide kao čvor sa z > 11, ne u `_draw`.

**Dopuna 2026-10-14:** Pip u pregledu sad stoji na `UiPip.HOST_LIFT` (+4, vidi #35), pa oznake idu na `TAG_Z = 16`; „Free" / „Premium" su ispod imena kartice, ne preko pregleda.

## #34 — zajednička AnimationLibrary s klipovima za čvorove koje nemaju svi

**Datum:** 2026-10-14 (Sir Pip, premium skin)

**Simptom:** svaki Classic / Blossom Pip u Shopu ispiše desetine `AnimationMixer: 'k_cape_idle', couldn't resolve track: 'root/pip/body/k_cape:…'`, čim se negdje napravi Sir Pip.

**Uzrok:** `UiPip` dijeli jednu `AnimationLibrary` po pogledu. AnimationMixer pri osvježavanju keša provjerava putanje **svih** animacija u biblioteci, ne samo one koja svira. Kad Sir Pip doda klipove sa `k_cape` / `k_helm`, Classic instance ih ne nalaze.

**Rješenje:** skin sa vlastitim čvorovima riga ima svoju biblioteku (`_lib_skin`, ključ `pogled|rm|skin`); ostali skinovi i dalje dijele jednu.

**Prevencija:** biblioteka koja se dijeli između instanci smije imati samo klipove čije putanje postoje u svakoj instanci. Test bez upozorenja: `grep -c WARNING` u izlazu `premium_pip_smoke` mora biti 0.

## #35 — dio s negativnim z pada ispod pozadine domaćina

**Datum:** 2026-10-14 (Sir Pip u Shopu i Ormaru)

**Simptom:** ogrtač Sir Pipa (z −1) i sjena Pipa (z −4) se ne vide u pregledu u Shopu / Ormaru, a na polju se vide.

**Uzrok:** `ItemPreview` (i Shop kartice) crtaju pozadinu u svom `_draw()` na z 0. Dijete sa z < 0 se crta prije roditelja, dakle ispod njegove pozadine.

**Rješenje:** domaćin koji sam crta pozadinu diže Pipa: `actor.z_index = UiPip.HOST_LIFT` (4) — `ItemPreview`, „All set", Starter Pack. Najviši dio je tada 15, pa oznake kartice idu na 16.

**Prevencija:** pri novom domaćinu za Pip (ili drugi rig s negativnim z) provjeri da li roditelj crta u `_draw()`; ako da, digni dijete za najniži z riga. Snimak površine s premium skinom (ogrtač iza tijela) to odmah pokaže.

## #36 — pravilo iz CD paketa nije tačno za fajlove iz istog paketa

**Datum:** 2026-10-14 (design_handoff_muncher_premium_pip)

**Simptom:** uši i šape Sir Pipa ostaju mint u igri, a u pregledaču paketa su medene.

**Uzrok:** `skins_knight.json` kaže „zamijenjeni dijelovi su u finalnim bojama, bez recolora", ali SVG-ovi `k_ear_*` / `k_paw_*` / `k_body_*` nose classic tokene krzna (`#A8E6CF`, `#7CCBAE`, `#FFCCD5`). Pregledač ih tiho preboji.

**Rješenje:** recolor ide na sve dijelove skina; boje oklopa nisu classic tokeni, pa ostaju (`UiPip._raster`).

**Prevencija:** poslije prenosa paketa uvijek tabla svih pogleda × skinova (Godot snimak) uz pregledač paketa — ne vjerovati opisu pravila, nego boji na ekranu. Isti paket: SVG-ovi nose ~7,7 KB C2PA metapodataka po fajlu (skida ih kopiranje u `game/assets`).

## #37 — sinhroni `load()` zvukova na startu = kasni frejmovi huba

**Datum:** 2026-10-14 (zvuk u igri)

**Simptom:** posle dodavanja zvuka start huba (`hub_boot_5s`) ima 21–35 kasnih frejmova od ~280 (bilo 7–11), najgori 64–97 ms; bez zvuka (`AudioManager` zamijenjen praznim) opet normalno.

**Uzrok:** `AudioManager` je efekte učitavao „u pozadini" sa 4 `load()` po frejmu na glavnom threadu. Jedan WAV (QOA) je ~3 ms (do 10 ms), tema (OGG) ~13 ms — pa je prvih ~16 frejmova dobilo +13 ms baš dok hub gradi stranice, a `play_music("meadow")` na startu još 13 ms.

**Rješenje:** sve preko `ResourceLoader.load_threaded_request`, efekti **po jedan** (sljedeći se traži tek kad je prethodni gotov — red je FIFO, #30, pa stranice huba ne čekaju iza 62 fajla), prva tema se traži već u `_ready` autoloada, ostale kad zatrebaju (stara počne da se gasi odmah, nova uđe kad je fajl tu). Efekat koji zatreba prije reda: sinhrono (~3 ms, jednom); ako je baš taj fajl u threadu, `load(path, "", CACHE_MODE_IGNORE)` — inače bi `load()` čekao sve ispred njega u redu. A/B (3 × naizmjenično): sa zvukom 16–24 kasna, bez zvuka 21–27 — šum laptopa.

**Prevencija:** svaki „preload" mjeri u ms po fajlu (`ResourceLoader.load(..., CACHE_MODE_IGNORE)` u petlji) prije nego odlučiš koliko po frejmu; više od ~1 ms po frejmu na startu ide u thread. Bench starta uvijek A/B (servis isključen preko `override.cfg` `[autoload]`), jer laptop šumi ±10 kasnih frejmova.

## #38 — Vibration u Settingsu ne radi na Androidu (dozvola isključena)

**Datum:** 2026-10-14 (haptika uz zvuk)

**Simptom:** prekidač Vibration postoji i čuva se, `Input.vibrate_handheld()` se zove, a telefon ne vibrira.

**Uzrok:** `export_presets.cfg` je imao `permissions/vibrate=false` — Android tiho ignoriše vibraciju bez dozvole `VIBRATE`.

**Rješenje:** `permissions/vibrate=true` (normalna dozvola, korisnik je ne mora odobriti, ne mijenja Play listing).

**Prevencija:** za svaku funkciju koja zove sistemski servis (vibracija, mreža, notifikacije) provjeri dozvolu u `export_presets.cfg` u istom koraku kad dodaješ kod; desktop i headless testovi to nikad neće uhvatiti.

## #39 — izlaz usred pozadinskog učitavanja scene = „Parse Error … shop_screen.tscn"

**Datum:** 2026-10-14 (smoke testovi huba, od 2026-10-10)

**Simptom:** `meta_hub_smoke` (i `hub_chrome_icons_smoke`, `swipe_snap_smoke`) poslije „OK" ispiše `ERROR: Parse Error: Failed. [Resource file res://scenes/ui/shop_screen.tscn:13]` i `Failed loading resource`; exit kod 0. U 4 od 4 prolaza.

**Uzrok:** test izađe 3 frejma poslije starta huba, dok se Shop stranica još učitava u threadu (`load_threaded_request`). Pri gašenju `ResourceLoader` namjerno prekida učitavanja u toku — zavisnost (skripta Shopa, linija 13 `script = ExtResource(...)`) se više ne učita, pa scena „ne parsira". Isto bi se desilo kad igrač ugasi igru u prvoj sekundi.

**Rješenje:** `BackgroundLoad` (`scripts/visual/background_load.gd`): svako pozadinsko učitavanje ide kroz `BackgroundLoad.request(path)` (hub stranice, cvijeće, `AudioManager`), a na `root.tree_exiting` se preuzme sve što vlasnik nije uzeo — u toku (čeka se) i gotovo (inače „Resource still in use"). 0 grešaka u 12 prolaza; gašenje isto brzo. `meta_hub_smoke` provjerava da hub ide kroz `BackgroundLoad`.

**Napomena (nije od ovoga):** muzika koja svira u trenutku `quit()` ponekad ostane u AudioServeru (zaustavljena reprodukcija se čisti tek sljedećeg frejma, kog nema) → „N resources still in use" za `.ogg`. Bezopasno; test koji pušta muziku je utiša i sačeka 0,3 s prije izlaza (`audio_smoke`).

**Prevencija:** svaki `load_threaded_request` ide kroz `BackgroundLoad.request` — kao poslovi u `WorkerThreadPool` (#31), ko pokrene posao, sačeka ga i na izlazu.

**Dopuna 2027-01-02 (`arena_nav_lock_smoke`, pun krug talasa 2):** 2 od 4 pokretanja (pun krug i samostalna ponavljanja `smoke-all -Filter`; logovi `mm_smokes_20270102_014923_60`, `…_031958_13896`) ispišu `arena_nav_lock_smoke OK`, pa `Parse Error … seed_pickup.tscn:12` ili `coin.tscn:12` (red 12 = `script = ExtResource(...)`). Obje scene preloada `run_controller.gd`; greške nema u `user://logs/godot.log` (zatvoren je prije), dakle nastaje u samom gašenju motora, kad Godot prekine učitavanje koje niko nije sačekao.
- **Lokalno se ne ponavlja:** 0 / 11 bez nove zaštite (5× `run_smoke`, 2× normalno + 3× `--frame-delay 70`; 6× kroz `smoke-all -CleanSave -Workers 1`, kao integracija). Kod integracije se desilo pod teretom više sesija.
- **Proba `exit_drain_probe_smoke`:** izlaz tačno dok hub u pozadini učitava run scenu (3 učitavanja u toku) — bez greške i **bez** nove zaštite (5 / 5, `MM_EXIT_DRAIN=0`): igrin `BackgroundLoad._drain` na `tree_exiting` taj slučaj pokriva. Pad iz kruga je, znači, učitavanje koje `_drain` ne vidi (pokrenuto mimo `BackgroundLoad` ili poslije `tree_exiting`); izvor nije nađen.
- **Zaštita u testovima:** zajednički izlaz smokeova `CampSmokeUtil.restore_save()` (zove se tik prije `quit`, 260 skripti) prvo zove `drain_before_quit()` → `SmokeWait.drain_background()`: pozadinska učitavanja i poslovi Pipa / Munchera se sačekaju dok je stablo cijelo i motor radi, ne u gašenju. U probi čeka 2–3 učitavanja 2–4 s i ispiše `smoke exit: waited for N background loads`. `MM_EXIT_DRAIN=0` je gasi (A/B).
- **Ako se ponovi:** pusti pad s `--verbose` (Godot tada ispiše koje je učitavanje u toku pri gašenju) i traži ko ga pokreće; tek to je pravi uzrok.

## #40 — sloj iznad stranice (Settings, štand Shopa) ima manji z od sadržaja stranice

**Datum:** 2026-10-16 (playtest)

**Simptom:**
- U Areni otvoriš Settings — neki elementi Arene (muncher, pilula „N / 50", combo oznaka) ostanu preko Settingsa.
- U Shopu na Boosters tabu skrolaš — Pip (skin) iz kraja „All set" ide preko štanda s tabovima.

**Uzrok:** `z_index` se sabira niz roditelje i važi preko cijelog canvasa, bez obzira na red u stablu:
- Settings je imao z 50, a Arena ima slojeve do z 60 (muncher 45 + rig, pilula 60, combo 60; letenje coina je top_level z 100).
- Štand Shopa je imao z 3, a Pip u karticama ide do z 15 (`UiPip.HOST_LIFT` 4 + dijelovi do 11), oznaka „Premium" z 16.
- `clip_contents` ne pomaže: GL Compat na laptopu ne reže (#24), a štand je unutar iste stranice.

**Rješenje:**
- `SettingsScreen.Z` = 200.
- Štand Shopa `TAB_BAR_Z` = 20, toast 22.
- `fixes_1016_smoke.gd` računa efektivni z cijelog podstabla (relativni z, top_level) i traži da je sloj iznad najvišeg sadržaja.

**Prevencija:** svaki sloj koji mora pokriti stranicu (overlay, štand, header) dobija z iznad **najvišeg efektivnog z sadržaja** — izmjeri ga (kao u testu), ne pretpostavljaj. Kad dodaješ novi visok z (Pip `HOST_LIFT`, oznake, letenje), provjeri overlaye iznad njega.

## #41 — vreća sjemena s limitom tiho briše plijen

**Datum:** 2026-10-16 (drugi put; prvi put 2026-10-05, `seasons-izvjestaj` #4)

**Simptom:** na kraju runa plijen se vidi (i ×2), a u Campu sjemena nema.

**Uzrok:** `SEED_BAG_SOFT_CAP` 40 — `add_seeds_to_bag` je dodavao samo do limita, a `deposit_loot_to_camp` je ostatak brisao. U save-u igrača 38 / 40 → od plijena su stala 2 sjemena. Poruka „Bag full · X of Y" na kraju runa nije bila dovoljna.

**Rješenje:** vreća nema limit (`SeedBagDomain.add`). Arena ionako sipa samo koliko polje prima, pa višak čeka u vreći. Isto su ranije tiho gubili ostatak Arene (T1 natrag u vreću) i vacuum T2 → 2 × T1.

**Prevencija:** pravilo koje odbacuje igračevu zaradu ne smije biti tiho — ili se ne odbacuje, ili igrač bira (prodaj / ostavi). Test: `fixes_1016_smoke` (vreća 38 + plijen 20 = 58).

## #42 — množitelj po tipu „pojede" bonus; revive ga primijeni dvaput

**Datum:** 2026-10-16

**Simptom:** igrač kupi Loot Boost, a plijen izgleda isto kao prije („kao da se ne aplicira").

**Uzrok:**
- `finish_run` je zaokruživao svaki tip posebno: `round(1 × 1,25) = 1`. Run s mnogo tipova po jedno-dva sjemena dobije 0–1 bonusa.
- Revive je nastavljao od `carry_seed_bag` (već pojačan), pa se na kraju množilo drugi put.
- Nigdje se nije vidjelo da je boost primijenjen.

**Rješenje:** `scale_loot_seeds` — cilj na ukupnom broju, raspodjela najvećim ostatkom; sirovi carry za revive; zlatni pečat na loot ekranu.

**Prevencija:** množitelj na zbiru koji se dijeli po kategorijama računaj na **ukupno** pa raspodijeli; stanje koje se nastavlja čuvaj **prije** transformacije. Testovi: `loot_boost_twin_smoke`, GUT `test_game_state_loot_boost`.

## #43 — obrisan `class_name` sruši headless: „Identifier X not declared"

**Datum:** 2026-10-17

**Simptom:** poslije brisanja skripte s `class_name` (npr. `UiShop`), GUT i headless padnu na tuđim klasama (`UiSettings`, `BackgroundLoad`, `Sfx`) i `GameState` autoload se ne učita. U `.godot/global_script_class_cache.cfg` stari unos još pokazuje na obrisani fajl, a novije klase mogu nestati iz keša.

**Uzrok:** Godot u headlessu registruje globalne klase iz tog keša. Pokvaren ili nepotpun keš znači da `class_name` više nije u opsegu, pa se svaka skripta koja ga koristi ne parsira.

**Rješenje:** `.\scripts\godot-import.ps1` (rebuild keša). Ne ručno krpati cfg osim kao hitan korak prije importa.

**Prevencija:** poslije brisanja `class_name` skripte uvijek import, pa GUT. Keš je u `.godot/` i nije u gitu.

## #44 — animacija iz JSON-a čitana po frejmu: 3 ms samo za efekte

**Datum:** 2026-10-20

**Simptom:** efekti dodira pickupa (design_handoff_run_pickups) radili su tačno, ali headless CPU mjerenje je pokazalo ~3,3 ms po frejmu u najgorem slučaju (15 dodira / s), a idle 10 pickupa ~0,45 ms. GPU bench to nije jasno pokazao — laptop šeta i do 2× između pokretanja.

**Uzrok:** za svaki sprite svaki frejm: 7 poziva `key(keys.get("x"), …)` nad Dictionary / Array iz JSON-a (dinamički tipovi, petlja kroz ključeve), plus `.get()` na podacima idle-a. U GDScriptu na ovom laptopu poziv funkcije ≈ 2–5 µs, upis svojstva čvora ≈ 1 µs.

**Rješenje:** `PickupArt.events()` jednom prevede događaje u tipizirane klase (`CEvent`, `CSpr`) i ispeče staze (120 uzoraka / s) u `PackedFloat32Array`; runtime miješa dva uzorka. Jedan upis `transform` umjesto tri svojstva; alfa samo kad se mijenja; idle parametri u varijablama iz `_ready`. Rezultat ~0,35 ms najgore, ~45 µs tipično.

**Prevencija:** za svaki CD paket s animacijom iz JSON-a izmjeri i **CPU skripti headless** (minimum od više naizmjeničnih prolaza, s referentnim poslom), ne samo GPU bench. Headless `-s` test koji pukne skriptnom greškom poslije `await` nikad ne pozove `quit()` — pokreći ga s vremenskim ograničenjem (`Start-Process` + `WaitForExit`).

## #45 — smoke test zavisi od stanja na računaru (Reduce motion, pravi save)

**Datum:** 2026-10-20

**Simptom:** 7 smoke testova pada isto i na čistom HEAD-u, a kod igre je ispravan:
- `muncher_rig_smoke` („expected m_frozen, got m_freeze"), `pip_rig_smoke` („cape loop should play while idle");
- `fixes_1016_smoke` (napomena „Kept" u nadogradnjama prazna), `home_basket_picker_smoke` (zaključana bundeva postane loadout), `season_meadow_smoke` (polje ne raste na povratku, 13 → 13);
- `loot_logic_smoke` (Loot Burst se ne dodijeli), `merge_arena_smoke` (bez poruke).

**Uzrok:** testovi i igra dijele `user://` (#25). Na laptopu je u `settings.cfg` uključen **Reduce motion**, pa se klipovi Nibbsa i petlja ogrtača preskaču. Testovi čitaju i **pravi save**: Frost nadogradnje na max (nema „can", nema napomene), velik `lifetime_seeds_collected` (prvi pickup otključa lanac do bundeve), pun `star3_grown` (polje već puno 13 / 13). `loot_logic_smoke` je očekivao staro ponašanje Loot Bursta (nagrada na restore), a MEAD-4 ga je prebacio na `consume_purchase`; `merge_arena_smoke` je prolazio, ali nije ispisivao „OK".

**Rješenje:** `CampSmokeUtil.backup_save()` u memoriji gasi Reduce motion (ne snima settings.cfg); `pip_rig_smoke` to radi sam (ne koristi backup). Testovi resetuju stanje koje provjeravaju: Frost red u `season_upgrades`, `lifetime_seeds_collected`, `crystal_stash_domain.grown`. `loot_logic_smoke` ima lažni billing klijent (consume odmah uspije) i provjerava novo pravilo: nagrada tek poslije consume-a, bez tokena nema nagrade, svaki token jednom. `merge_arena_smoke` ispisuje „OK".

**Prevencija:** test postavlja **svako** stanje koje provjerava, i ono koje „obično" stoji na nuli (nivoi po sezoni, lifetime brojevi, uzgojeno). Postavke iz `settings.cfg` (Reduce motion, zvuk) nikad ne smiju odlučivati ishod testa. Kad padne test, prvo ga pokreni na čistom HEAD-u (worktree): pad i tamo = test / okruženje, ne nova izmjena. Svaki test ispisuje „<ime> OK".

## #46 — smoke skripta s tipom klase koja koristi autoload: „Identifier not found: GameState"

**Datum:** 2026-10-20

**Simptom:** headless smoke (`extends SceneTree`) padne na kompajliranju: „Identifier not found: GameState" / „SceneRouter", „Failed to compile depended scripts", a MainMenu poslije javi „Trying to assign value of type 'PanelContainer' to a variable of type 'ui_click_button.gd'".

**Uzrok:** `-s` skripta se kompajlira PRIJE nego što su autoloadi registrovani. Tip `var path: LevelPathView` ili `as UiClickButton` u smoke skripti povuče kompajliranje te klase (i njenih zavisnosti) u tom trenutku, a one koriste `GameState` / `SceneRouter` kao identifikator. Pokvarena klasa ostane pokvarena i za scene koje se učitaju kasnije.

**Rješenje:** u smoke skripti UI čvorove drži bez tipa (`var path = stage.get("level_path")`) ili kao `Node` / `Control` i zovi `call()`. Statičke klase bez autoloada (`LevelPathKit`, `LevelPathDomain`, `UiSeasons`) smiju se tipizirati. Autoload uvijek preko `get_root().get_node("GameState")`.

**Prevencija:** u `scripts/dev/*_smoke.gd` ne tipiziraj varijable klasama iz `scripts/ui/` (sve one diraju `GameState`). Smoke koji ispiše „OK" uz „SCRIPT ERROR" nije prošao — `run_some.ps1` to broji kao FAIL.

**Dopuna 2026-12-22 (build 22 P6 → P9):** isto važi i za UI skriptu koju test **preloada**.
- `collection_journal_row.gd` je dobila ★3 claim: `var _claim_zone: HubPressable`, `GameState.claim_journal_t3`, `Sfx.play`. Zbog toga je `plant_frame_fit_smoke` (preload reda) pao tek u cijelom smoke-allu, jer uži Journal set nije uključivao taj test.
- Popravka: zona je `Control` iz `load("res://scripts/ui/hub_pressable.gd")` u runtimeu, a autoloadi idu preko `/root/GameState` i `/root/Sfx`.
- Pravilo: skripta reda / ćelije koju preloada neki test ne smije imenom zvati autoload ni klasu koja ga zove. Poslije takve izmjene pusti `smoke-all -Filter` s imenom skripte (`grep -l "collection_journal_row" scripts/dev`).

## #47 — SeasonBackdrop: „Condition vertex_count == 0" kod recepta s linijama

**Datum:** 2026-10-20

**Simptom:** na Level Pathu u logu `ERROR: Condition "vertex_count == 0" is true` iz `canvas_item_add_triangle_array`, jednom po crtanju.

**Uzrok:** `_build` zatvara komad (chunk) prije i poslije svakog sloja linije (`line`, `ridge.rim`, `fence`). Dvije linije zaredom (ruta, pa krakovi do sanduka) ostave prazan komad bez trokuta, a RenderingServer ne prima prazan niz.

**Rješenje:** `SeasonBackdrop.draw` preskače komad s praznim `idx`.

**Prevencija:** recepti polja i Campa to do sada nisu imali, pa greška nije bila vidljiva. Kad dodaješ novu vrstu sloja koja „zatvara" komad, pusti `season_kit_all_smoke` i pogledaj stderr.

## #48 — „Claim" na Level Pathu ne reaguje, sanduk da

**Datum:** 2026-10-21 (playtest)

**Simptom:** spremni sanduk (`reward_ready`) ima breskvastu pilulu „Claim" ispod sebe; tap na pilulu ne radi ništa, tap na sam sanduk otvara popup.

**Uzrok:** pilulu crta `_ChestLabel._draw()` ispod pravougaonika sanduka (y 184–260 px, sanduk je 190 px visok), a `LevelPathView._tap()` provjerava samo `Rect2(sanduk)` i kamen. Crtež izvan `size` kontrole se vidi, ali ga hit-test ne zna.

**Rješenje:** pilula izbačena (korisnik: „izbacimo dugme, neka sanduk skakuće"); zona dodira sanduka produžena na `CHEST_TAP_H` (270 px × k) da hvata i traku ispod; privremena animacija skok + klimanje. Test: `level_path_smoke` tapne ispod sanduka.

**Prevencija:** sve što izgleda kao dugme mora biti unutar zone dodira — ako crtaš van `size`, proširi i hit-test (ili napravi pravu kontrolu).

## #49 — plijen ostaje ispred Pipa kad level stane

**Datum:** 2026-10-21 (playtest)

**Simptom:** na kraju levela run stane, a ispred Pipa su coini / sjeme koje više ne može pokupiti.

**Uzrok:** spawn je radio do zadnje sekunde; od linije spawna (y −80) do Pipa (y ≈ 1574) predmet putuje 2,5–4 s.

**Rješenje:** `run_controller._spawn_reaches_pip()` — ništa (pickup, prepreka, grm) se ne stvara ako `elapsed + put / brzina ≥ trajanje`. Brzina samo raste, pa je procjena sigurna. Endless nema kraja. Test u `economy_balance_smoke`.

**Prevencija:** sve što se pojavljuje na vrhu staze mora proći provjeru „stiže li prije kraja"; cilj na kraju levela (CD) koristi istu računicu.

**Dopuna 2026-10-22 (design_handoff_leveli_endless):** provjera je sad `remaining_distance() > put` — preostali put do kraja integrisan po stepenicama brzine (isto pravilo kao cilj). „Put / trenutna brzina" griješi kad stepenica padne u zadnju dionicu (L6: 3,40 umjesto 3,46 s).

## #50 — CD SVG: dio crteža van viewBoxa je odsječen (zastavica para)

**Datum:** 2026-10-22 (prenos design_handoff_leveli_endless)

**Simptom:** mint zastavica na paru prepreka („prolaz je ovdje") vidi se samo kao štap. Odsječena je i u CD mocku, ne samo u igri.

**Uzrok:** u 16 SVG-ova `*_pair_wide/side.svg` vrh zastavice ide do x 480–490 (okvir 460) odnosno 256–271 (okvir 240), a gornji rub do y −5. I pregledač i Godot (ThorVG) režu sve van `viewBox`.

**Rješenje:** pri kopiranju u `game/assets/levels_endless/obstacles/` okvir je proširen (`0 −8 496 228` / `0 −8 276 228`), a sidro u kodu pomjereno za +8 po y (`UiLevels.PAIR_*_ANCHOR`). Test provjerava veličinu teksture.

**Prevencija:** za svaki CD paket pusti provjeru granica (min / max koordinata oblika prema `viewBox`; skripta u izvještaju prenosa) prije kopiranja. U briefu traži „ništa van okvira".

**Dopuna (isti paket):** `fill="rgba(26,26,20,.24)"` / `stroke="rgba(…)"` Godot (ThorVG) crta kao **puno crno** — sjena sanduka, podnožje zastavice pojasa i traka cilja imali su crne mrlje (u pregledaču je sve izgledalo dobro). Rješenje: `#1A1A14` + `fill-opacity="0.24"` (16 mjesta u 12 fajlova). Prevencija: `grep -l "rgba(" *.svg` na svakom CD paketu prije kopiranja; ostatak igre nema nijedan.

## #51 — `set_process(false)` u `_init` ne drži: efekat krene sam od sebe

**Datum:** 2026-10-22 (design_handoff_leveli_endless, snimke)

**Simptom:**
- Traka cilja na kraju levela nije pukla: polovine su stajale na 0°, a konfete su stajale u Pipu.
- Endless dugme se ~0,4 s poslije učitavanja huba samo „otključalo", s oblačićem „Endless unlocked!". `season_sync_smoke` je povremeno padao na koraku 11 (prsten „14 / 15", ali `unlocked = true`).

**Uzrok:** Godot sam uključi processing kad čvor sa `_process` uđe u stablo (NOTIFICATION_READY), pa `set_process(false)` iz `_init` ne vrijedi. Sat efekta (`_t += delta`) je krenuo od −1 i za ~1 s „odigrao" animaciju u prazno. Cilj je zato bio „već potrošen" kad je Pip stigao, a lice dugmeta je ušlo u granu otključavanja jer `_anim` nije bio „lock". Headless testovi s ručnim frejmovima (`run._process(1/60)`) to nisu vidjeli.

**Rješenje:** svaki `_process` efekta počinje stražom: `if _t < 0.0: set_process(false); return` (lice dugmeta: `if _anim.is_empty()`). Test `levels_endless_smoke` sad pušta **prave** frejmove: cilj vozi 1,2 s pa mora puknuti, lice stoji 1,6 s i mora ostati zaključano. Bez straže test pada.

**Prevencija:** stanje „miruje" drži u samom `_process` (straža), ne samo u `_init`. Ili zovi `set_process(false)` u `_ready`, poslije auto-uključivanja. Smoke za animaciju uvijek pusti i kroz prave frejmove, ne samo ručne pozive.

## #52 — debug build preskače tutorijal: „novi igrač" nije moguć bez prekidača

**Datum:** 2026-10-22 (playtest „kao da prvi put igram")

**Simptom:** u debug buildu (editor, `godot-run.ps1`) svako pokretanje sa saveom i svako otvaranje Arene postavi `tutorial_complete = true`, otključa 5 tipova sjemena i prepiše vreću test-sjemenkama (19 / 22 / 13 / 28 / 18). Arena se učita s hubom, pa je tutorijal preskočen već na prvom pokretanju bez savea.

**Uzrok:** stari ARENA-02 fixture `apply_debug_leftover_test_bag()` (GameStateDebug) zove se iz `GameState._ready` (save postoji) i iz `merge_arena_controller._deferred_boot`, uvijek kad je `OS.is_debug_build()`. Release build nije pogođen.

**Rješenje:** dev prekidač `user://dev_flags.cfg` → `[dev] leftover_test_bag=false` (Settings → Developer → „Test seeds: on / off", važi od sljedećeg pokretanja). Bez fajla je uključeno, kao i prije. Testovi koji fixture zovu direktno (`_try_apply_debug_leftover_test_bag(true)`) rade i dalje. GUT `test_dev_flags`.

**Prevencija:** za playtest „novi igrač" isključi Test seeds, napravi backup i obriši `player_save.json*`. Dev fixture ne smije sam mijenjati tutorijal bez prekidača.

## #53 — tutorijal nikad ne završi: „Practice" na svakom runu, „To Camp" vodi pred zatvorenu Arenu

**Datum:** 2026-10-22 (playtest „kao novi igrač")

**Simptom:**
- Svaki run prve sezone ima „Practice" u čipu: nema levela, Level Patha ni korpe.
- „To Camp" vodi u Arenu, a tamo stoji „Not enough seeds" (treba 50).

**Uzrok:**
- Stari tok RUN1 → CAMP1 → RUN2 → CAMP_MERGE završavao je tutorijal tek **prvim mergeom u Areni**. Arena od Camp v3 traži 50 sjemenki za spajanje (`UiCamp.GATE_MIN`), a tutorijal run od 45 s daje ~10. Tutorijal je zato trajao dok igrač ne skupi 50, a do tada je svaki run bio „Practice".
- CAMP1 → RUN2 se pomjerao samo Play dugmetom **u Campu**. Play na Homeu je ostavljao igrača na CAMP1, bez prepreka.
- `go_to_camp()` je slao u Arenu čim je vreća imala ijedno sjeme (`sum > 0`), ne kad su vrata otvorena.

**Rješenje:**
- Tutorijal su dva vođena runa: RUN1 → RUN2 → gotovo (`Tutorial.advance_after_run`). Tutorijal run ne pomjera Level Path, pa je sljedeći run Level 1.
- Stari saveovi: CAMP1 → RUN2, CAMP_MERGE → gotovo.
- `should_offer_merge_arena()` = `arena_gate_open()`.
- Savjet za prvi spoj (`should_prompt_merge`) se prikazuje kad su vrata otvorena, dok prvi merge nije urađen (save `first_arena_merge_done`).
- Hint korpe: „Unlocks after your first 2 runs".
- Test `tutorial_flow_smoke` + GUT `test_game_state_tutorial`.

**Prevencija:** kad se uvede prag (vrata Arene, cijena, minimum), provjeri i tutorijal i „put" koji vodi do tog ekrana. Tutorijal ne smije zavisiti od nečega što igrač u tom trenutku ne može imati.

## #54 — Android plugin „nije pronađen" iako je instaliran: `ClassDB` ne vidi GDScript `class_name`

**Datum:** 2026-10-23 (LAUNCH-PREP B/C)

**Simptom:** `IAPManager` i `AdManager` bi na Androidu zauvijek ostali u stubu / „unavailable", iako su Billing i AdMob plugin u `addons/`.

**Uzrok:** oba managera su plugin tražila s `ClassDB.class_exists("BillingClient")` / `("RewardedAdLoader")`. `ClassDB` zna samo engine (C++/GDExtension) klase. GodotGooglePlayBilling od 3.0 i Poing AdMob 5.x su **GDScript** `class_name` omotači oko JNI singletona — za `ClassDB` ne postoje.

**Rješenje:** prepoznaj plugin po fajlu (`ResourceLoader.exists("res://addons/GodotGooglePlayBilling/BillingClient.gd")`, `FileAccess.file_exists("res://addons/admob/plugin.cfg")`) i napravi objekt s `load(path).new()`. AdMob kod je u posebnoj skripti (`admob_backend.gd`) koja se učitava samo na Androidu.

**Prevencija:** za GDScript klase iz addona — `ProjectSettings.get_global_class_list()` ili putanja, nikad `ClassDB`. Test s lažnim klijentom (`test_iap_billing_flow`, `test_ad_manager`) mora proći kroz isti ulaz (`attach_*`).

## #55 — Gradle export pada: `game/android/` je bila ravna kopija `android_source.zip`

**Datum:** 2026-10-23

**Simptom:** uključen `use_gradle_build` → export bi javio „Android build template not installed".

**Uzrok:** u julu je `android_source.zip` raspakovan direktno u `game/android/` (i commitan). Godot traži `res://android/build/` + `res://android/.build_version` (+ `.gdignore`). Jedina razlika od zipa bila je `screenOrientation` u manifestu, koju Godot ionako upisuje iz projekta.

**Rješenje:** stari folder obrisan, `game/android/` u `.gitignore`; `scripts/android-export.ps1` svaki put zove `--install-android-build-template` uz `--export-release/--export-debug`. Pluginovi ne mijenjaju template (export pluginovi), pa ga ne treba čuvati u gitu.

**Prevencija:** build template se instalira alatom (meni ili CLI flag), nikad ručnim raspakivanjem. **Ali ne na svakom exportu:** `--install-android-build-template` kad template već postoji ga reinstalira usred scana editora — drugi AAB export je pao s `exit -1` bez ijedne poruke („Scan thread aborted"). Skripta flag dodaje samo kad `game/android/.build_version` fali ili nije `4.7.stable`.

## #59 — Gradle: „Unable to strip" (fali tačan NDK) i export koji visi / pada s `exit -1`

**Datum:** 2026-10-23

**Simptom:**
- Gradle log: `Unable to strip the following libraries, packaging them as they are: libc++_shared.so, libgodot_android.so.` AAB 72,4 MB.
- Drugi i svaki sljedeći AAB export iz skripte: `exit -1` bez poruke; log fajl je ostao od prvog runa. Ručno: `out-file: The process cannot access the file '…export_aab.log' because it is being used by another process`.

**Uzrok:**
- Godot 4.7 template (`config.gradle`) traži **NDK 29.0.14206865**; na laptopu su bili samo 29.0.13113456 / 13599879. AGP bez tačnog NDK-a ne ogoli `.so`.
- **Gradle daemon** (java) naslijedi stdout pipe Godot console omotača → omotač ne izađe ni kad je export gotov, i drži `export_*.log` otvoren. Sljedeći `Tee-Object` ne može pisati u log → skripta pada prije Godota.

**Rješenje:**
- `sdkmanager "ndk;29.0.14206865"` → `stripStandardReleaseDebugSymbols` bez upozorenja, AAB 68,6 MB.
- `android-export.ps1`: `GRADLE_OPTS=-Dorg.gradle.daemon=false` i `--verbose` (bez njega Godot ne ispiše Gradle izlaz).
- `exclude_filter` u Android presetima: `addons/gut/*`, AdMob `assets` / `mock` / `translations` / `docs` / `ios` (samo editor).
- Napomena o veličini: release APK za emulator (3 ABI-ja, `.so` nekompresovan) ima ~234 MB — to je normalno; Play iz AAB-a šalje samo jedan ABI.

**Prevencija:** poslije Godot upgradea pročitaj `ndkVersion` u `game/android/build/config.gradle` i instaliraj tu verziju; u export logu traži „Unable to strip". Kad headless export „visi", provjeri `java.exe` / `*_console.exe` procese.

## #56 — PowerShell 5.1: crtica „—" u stringu ruši skriptu; jedan rezultat `Where-Object` se indeksira po slovima

**Datum:** 2026-10-23

**Simptom:**
- `android-export.ps1`: `Missing closing '}' in statement block` na liniji koja izgleda ispravno.
- Poslije: `The term 'C' is not recognized` — Godot exe je bio samo slovo „C".

**Uzrok:**
- PowerShell 5.1 čita `.ps1` **bez BOM-a** kao Windows-1252. „—" (UTF-8 `E2 80 94`) postane `â€”`, a bajt `0x94` je u 1252 desni navodnik `"` — string se zatvori usred teksta.
- `$c = @(...) | Where-Object {...}` s **jednim** pogotkom vrati string, ne niz → `$c[0]` je prvo slovo.

**Rješenje:** u stringovima `.ps1` skripti samo ASCII (crtica `-`); u komentarima smije UTF-8. Rezultat filtera omotaj: `$c = @(@(...) | Where-Object {...})`.

**Prevencija:** isto važi za `git commit -F -` s PowerShell here-stringom (poruka ode kao pathspec) i `Set-Content -Encoding utf8` (dodaje BOM) — poruku commita piši u fajl alatom Write pa `git commit -F <fajl>`.

## #57 — prava Play kupovina bi pala s „missing_product_id"

**Datum:** 2026-10-23 (pregled koda prije spajanja plugina)

**Simptom:** (nije se desilo na uređaju — uhvaćeno čitanjem) svaka Play kupovina → `purchase_failed(..., "missing_product_id")`, ništa se ne daje.

**Uzrok:** `_process_purchase` je provjeravao `product_ids is Array`. Plugin 3.x šalje **`PackedStringArray`**, a `PackedStringArray is Array` je u GDScriptu `false`.

**Rješenje:** `IAPManager.first_product_id()` prima i `PackedStringArray` i `Array`; GUT `test_iap_billing_flow` šalje `PackedStringArray` kao plugin.

**Prevencija:** lažni klijent u testovima mora slati iste tipove kao pravi plugin (pročitaj `BillingClient.gd` / Kotlin `Utils.kt`), ne „lijepe" Arraye.

## #58 — Poing AdMob briše `admob/general/android/app_id` iz `project.godot`

**Datum:** 2026-10-23

**Simptom:** ručno upisan `[admob] general/android/app_id="ca-app-pub-3940256099942544~3347511713"` nestane poslije `--import`; GUT test App ID-a pada (`""`).

**Uzrok:** plugin pri pokretanju editora registruje postavke s **initial value = Googleov test App ID** i snimi projekt; Godot ne piše postavku jednaku initial value. Export plugin tada u manifest upiše isti default.

**Rješenje:** test čita `ProjectSettings.get_setting(path, ADMOB_TEST_APP_ID_ANDROID)`; `android-export.ps1` upozorava kad u `project.godot` **nema** produkcijskog App ID-a (ne kad ima test ID).

**Prevencija:** prije zaključka „postavka nije snimljena" provjeri nije li jednaka defaultu nekog plugina.

## #60 — na telefonu jedan dodir = dva klika (emulirani miš + touch)

**Datum:** 2026-10-26 (release APK na emulatoru, RET-01)

**Simptom:** desktop radi; na telefonu jedan tap na X u Settingsu dok je otvoren Credits / „Your stats" zatvori cijeli Settings umjesto da vrati na listu. Isto pogađa vlastita dugmad koja čitaju i miš i touch — npr. coin kupovina u Shopu ide na jedan tap (Buy → Confirm → kupljeno).

**Uzrok:** `emulate_mouse_from_touch` je po defaultu uključen. `Input` uz svaki dodir pošalje i `InputEventMouseButton` s `device = InputEvent.DEVICE_ID_EMULATION`, i to **prije** `InputEventScreenTouch` (pritisak i otpuštanje). Kontrole iz #5 kliknu na touch pritisak i ponovo na mišje otpuštanje (`HubPressable`, `UiClickButton`), ili na oba pritiska (`FieldBasketButton`, `FieldUpgradesButton`, scrim `PopupModal`, Gift / dim sheetova u `main_menu`, `CampStashChip`), ili na oba otpuštanja (`ArenaSeedBag`, `ShopBuyButton` u coins.short).

**Rješenje:** u grani za miš `event.device == InputEvent.DEVICE_ID_EMULATION` → `accept_event()` i ništa — na telefonu klik ide samo kroz touch, pravi miš na desktopu kao prije. Isto pravilo za drag gdje stižu i `ScreenDrag` i emulirani `MouseMotion`: `drag_scroll.drag_delta` (skrol zalihe u Campu išao duplo brže), `level_path_view` (drugi `_move` istog pomaka prepolovi brzinu flinga). GUT `test_touch_emulated_click` šalje sekvencu s telefona (na starom kodu 2 klika).

**Prevencija:** nova kontrola koja čita i `InputEventMouseButton` i `InputEventScreenTouch` mora preskočiti emulirani miš (ili čitati samo miš, kao `WardrobePressable`). Obrazac „pritisak postavi stanje, otpuštanje klikne ako je stanje još tu" (`_Tap` u Settingsu, `HomeV3Tabs`, `SeasonLinkCard`) ne duplira, ali i dalje dobije oba eventa.

## #61 — na visokom telefonu crne trake; u runu samo magnet prsten

**Datum:** 2026-11-10 (snimak s telefona, internal test)

**Simptom:** na 19:9 ekranu igra je 16:9 s debelim crnim trakama. U runu se zeko ne vidi, samo isprekidani krug. Isti atlas kasni i na kartici Homea (nema Pipa na Country Bloom).

**Uzrok:** `window/stretch/aspect` nije bio postavljen (default `keep` = letterbox), a Android export je imao `edge_to_edge=false` uz target SDK 36 (prozor ne ide ispod sistemskih traka). Pipov atlas se slaže u `WorkerThreadPool`; na Androidu taj posao može da ne završi, a `atlas_ready` je čekao u petlji — `UiPip` se nikad ne napravi, magnet krug (`pip_visual.gd`) se crta i bez njega. Ikona na traci napretka je zasebna uvezena tekstura, zato ona radi.

**Rješenje:** kad je prozor viši od 16:9, `content_scale_aspect` prelazi na expand (širina ostaje 1080, visina raste); 16:9 i širi prozor ostaju keep, pa headless testovi i laptop ne pomjere layout. `edge_to_edge=true` na sva tri Android preseta, safe area u viewport pikselima na headeru, footeru i HUD-u runa. Donji red Homea (Play, tačke, Seasons) prati dno stranice kad je stranica viša od 1633. `atlas_ready` poslije 1,2 s (ili praznog atlasa) rasterizuje na glavnom threadu; run bez regiona crta proceduralni fallback.

**Prevencija:** `phone_playtest_smoke` traži `expand`, `edge_to_edge=true` i teksturirani sprite zeke u runu.

## #62 — „Play a run" na praznoj Areni otvara Home bez headera i taba

**Datum:** 2026-11-10 (snimak: Run Failed → To Camp → Arena → „Play a run")

**Simptom:** Home (Country Bloom, polje otvoreno) nema gornju traku ni donji nav i ne može se napustiti. Dugmad su na y iz dizajna 1461, ne ispod headera (143+1461).

**Uzrok:** prazna vreća mijenja dugme modala u „Play a run", a ono zove `go_to_scene(SCENE_MAIN)` — `main_menu.tscn` kao korijen, van huba. Polje otvoreno blokira swipe, a taba nema.

**Rješenje:** isto dugme zove `go_to_meta_home()` (hub, stranica Home).

**Prevencija:** `phone_playtest_smoke` ide Camp → Arena → Home i pritisne „Play a run"; header i nav moraju ostati, stranica Home između njih.

## #63 — u buildu nema skinova, novog Pipa ni Nibbsa: export ne nosi sirovi `.svg`

**Datum:** 2026-11-11 (prvi playtest na telefonu, AAB 1.0.1 code 10)

**Simptom:** na telefonu stari Pip, u Shopu / Ormaru / runu nema skinova, Nibbs u Areni nevidljiv. Na kompjuteru sve radi. Jučerašnji #61 („u runu samo magnet prsten") je bio isti uzrok, zakrpljen fallbackom.

**Uzrok:** Pip rig, recolor skinova i Nibbs se rasterizuju iz SVG **teksta** (`FileAccess.get_file_as_string("res://assets/…svg")`). Za fajl koji ima `.import` Godot u export stavlja samo `.ctex` i `.import`; `include_filter` s putanjama `.svg` fajlova **ne** dodaje sirovi fajl. `unzip -l merge_meadow.aab` → 0 fajlova `.svg` (isto u svim ranijim APK-ovima).

**Rješenje:** `SvgSource.read()` (`game/scripts/visual/svg_source.gd`) čita sirovi fajl, a kad ga nema kopiju `res://data/svg_src/<putanja>.svgsrc` (ekstenzija bez importera, u export ulazi kroz `include_filter="*.svgsrc"`). Kopije pravi `scripts/sync-svg-src.ps1` (zove ga `android-export.ps1`).

**Prevencija:** `svg_source_smoke` (kopija fali / zastarjela → pad; atlasi svih skinova i Nibbsa imaju regione) — pokreće se i **iz exportovanog paketa** (`scripts/phone-like-run.ps1 -Smoke …`). `android-export.ps1` poslije builda broji `.svgsrc` u AAB-u i pada ako fale. Pravilo: **nikad `FileAccess` na `res://` asset koji ima `.import`**; sve što radi u editoru a čita fajl s diska provjeri iz paketa.

## #64 — visok telefon: bijela traka na Level Pathu, kontrole „na sredini", lista ne ide do dna

**Datum:** 2026-11-11

**Simptom:** na 20:9 ekranu Level Path ima bijelu traku u donjih ~20 % ekrana, pločica „Looks" na Homeu stoji na sredini desne ivice, Camp sekcija (lista + Trade bar) staje prije dna.

**Uzrok:** od #61 viewport na visokom telefonu je 1080 × 2400, a stranice huba računaju s fiksnih 1633 px (`PAGE_H`, `UiHomeField.PAGE.y`, `UiCamp.section_height`). 2400 − 1920 = 480 px = 20 %.

**Rješenje:** visina se čita sa stvarne stranice: `LevelPathKit.page_h` / `scroll_max()` + `LevelPathView.set_page_height()`, `SeasonStage._path_page_h()`, pločica „Looks" prati dno (`_place_wardrobe_button`), Camp sekcija dobije višak visine (samo u hubu — samostalna scena je cijeli ekran).

**Prevencija:** `scripts/screen-matrix.ps1` slika svih 5 stranica + polje + Level Path na 6 omjera (16:9, 19,5:9, 20:9, 21:9, tablet 16:10, tablet 4:3). Nova stranica / kontrola: **nikad konstanta 1633 ili 1920 za poziciju „pri dnu"** — uzmi `size.y` roditelja.

## #65 — prstom ne radi, mišem radi: Shop skrol i sjeme u Areni

**Datum:** 2026-11-11

**Simptom A:** Shop skrola samo između kartica; povlačenje koje počne na kartici skina ili dugmetu za kupovinu ne skrola. **Simptom B:** sjeme spušteno na par u Areni skoči u gornji lijevi ugao.

**Uzrok A:** `ScrollContainer` skrola na dodir samo kad dodir stigne do njega; `HubPressable` / `UiClickButton` ga prihvate (`accept_event`, klik na pritisak), a obični `Control` je po defaultu `MOUSE_FILTER_STOP`. **Uzrok B:** u `_gui_input` je `InputEventScreenDrag.position` **lokalna** koordinata kontrole, a išla je pravo u `global_position`; miš je koristio `get_global_mouse_position()`. Na telefonu je chip vraćao tek emulirani miš, pa ga je puštanje znalo zateći gore lijevo.

**Rješenje:** `TouchScroller` (dijete skrola, gleda dodir u `_input` kao `SwipePager`): pomak > 12 px i pretežno vertikalan → lista prati prst + inercija, dugmad dobiju `cancel_press()`. Dugme u skrolu okida tap na **puštanje**. Chip: `get_global_transform() * drag.position`.

**Prevencija:** `touch_scroll_smoke` šalje prave `InputEventScreenTouch` / `ScreenDrag` (skrol s dugmeta i s kartice, tap prije i poslije, chip prati prst). Zamke pri pisanju takvog testa: (1) `ScrollContainer` na kompjuteru **ne** skrola na dodir (`DisplayServer.is_touchscreen_available()`), (2) headless frejm traje djelić milisekunde — inerciju čekaj **vremenom** (`create_timer`), ne brojem frejmova, (3) `mouse_exited` gasi „pritisnuto" usred dodira — stanje dodira drži u posebnoj zastavici.

## #66 — dijete `PanelContainer`-a ne ostaje gdje ga postaviš (prsten oko coin čipa)

**Datum:** 2026-11-11

**Simptom:** prsten „fali coina" oko coin čipa u headeru je pomjeren i manji od čipa (i na kompjuteru).

**Uzrok:** prsten je bio dijete `CoinChip` (`PanelContainer`), a kontejner svako dijete rasporedi u svoj sadržaj i pregazi `size` / `position` postavljene u kodu.

**Rješenje:** `top_level = true` + globalni rect čipa; radius uglova iz stila čipa + debljina prstena.

**Prevencija:** ukras koji mora izaći iz okvira kontejnera nikad nije obično dijete kontejnera (`top_level`, ili roditelj koji nije kontejner).

## #67 — Pip u sličici izrezan (uši, glava): `actor.box_px = N` ne mijenja skalu

**Datum:** 2026-11-12

**Simptom:** u Ormaru (i Shop · Looks) skinovima fale uši, nekima i dio glave; na kompjuteru isto.

**Uzrok:** `UiPip.box_px` je bio obična `@export` varijabla. Skala se računa u `build()` / `set_box()`, pa `actor.box_px = 121` **poslije** `add_child` nije radio ništa — Pip je ostajao na zadanih 190 px u okviru za 121.

**Rješenje:** `box_px` ima setter (`_apply_scale()` kad je rig izgrađen); `ItemPreview` dodatno ograniči veličinu prema najvišem skinu (uši Pip Sky sežu 107 % kutije).

**Prevencija:** `scripts/dev/pip_bounds_probe.gd` ispiše stvarne granice crteža po skinu i pogledu. Svojstvo koje mijenja izgled a računa se samo pri gradnji mora imati setter.

## #68 — Camp trejd šteka: stil svih chipova po trejdu + rušenje liste i save na svako puštanje

**Datum:** 2026-11-12

**Simptom:** Trade u Campu trza, najviše kad se klikće dok novčić leti (telefon).

**Uzrok:** mjerenje (`camp_trade_bench`): jedan trejd **31 ms** na laptopu. (1) `_sync_chip_counts` zove `set_count` na svim chipovima, a `set_count` je svaki put radio `add_theme_stylebox_override` + tri `style_label` (≈ 40 ms za listu); (2) svako puštanje dugmeta — i običan tap — zvalo je `_refresh_ui()` (ruši i gradi obje liste) i `save_player_save()` (7–21 ms). Let novčića je bio 0,03 ms — nije on.

**Rješenje:** setter-i s ranim izlazom (chip, tab, Trade bar, kartica sezone: isti izgled = samo brojevi), puštanje dugmeta radi lagano osvježavanje i `save_player_save_soon()`, letači su `CoinStreamFx` (bazen `Sprite2D`, jedan `_process`, kao pickupi u runu). Poslije: **1,4 ms** po trejdu.

**Prevencija:** kad nešto „šteka", prvo izmjeri po koracima (bench skripta), ne pogađaj po onome što se vidi na ekranu. Theme override nikad u kodu koji se zove po događaju bez provjere „je li se išta promijenilo".

## #69 — broj u krugu se ne vidi: `draw_set_transform` + pomoćna `draw_text`

**Datum:** 2026-11-12

**Simptom:** odbrojavanje poslije pauze crta krug, ali bez broja.

**Uzrok:** `UiHomeV3.draw_text` (i `UiPopups.draw_text*`) sami zovu `draw_set_transform(pos, …)` i na kraju ga vrate na identitet — vanjski `draw_set_transform` pozivaoca se gubi, pa tekst završi u uglu kontrole.

**Rješenje:** bez vanjskog transforma: skalu uračunati u rect i veličinu fonta.

**Prevencija:** novi crtež uvijek slikati (`fix_tel2_capture.gd`), ne samo testirati logiku.

## #70 — `\` u Python zakrpi iz Bash heredoca: `\n` ostane kao tekst, `\a` postane zvono

**Datum:** 2026-11-12

**Simptom:** (1) `Parse Error: Expected new line after "\"` u `.gd` fajlu poslije zakrpe; (2) `release-check.ps1` pada s „Illegal characters in path" (`Godot<BEL>pp_userdata`).

**Uzrok:** zakrpe pisane kao Python u `bash <<'EOF'`: nastavak reda (`\` + novi red) i putanja `Godot\app_userdata` su prošli kroz Python string escape.

**Rješenje / prevencija:** Python zakrpu koja sadrži `\` pisati alatom Write u fajl (ili `chr(92)`), nikad u heredoc; poslije zakrpe skripte za kapiju **pokrenuti je** (jučerašnja izmjena kapije nije bila pokrenuta pa je greška čekala do danas). Poslije nove `class_name` skripte prvo `scripts/godot-import.ps1` (inače „Could not find type").

## #71 — Arena šteka kad se tapne vreća dok sjemenke lete: save na disk usred leta + korpa se crta dvaput

**Datum:** 2026-11-12

**Simptom:** na telefonu jak trzaj pri tapu na vreću i pola sekunde poslije, dok sjemenke još lete. Na laptopu se skoro ne vidi.

**Uzrok (mjereno, `arena_bag_tap_bench`):** (1) svako sipanje zove `save_player_save_soon()` — save padne 0,5 s kasnije, usred leta (let traje do 1,6 s), a 94 % savea je rad s diskom na glavnoj niti: pročitaj fajl, piši tmp, pročitaj prethodni, piši .bak, obriši, preimenuj (7 ms na SSD-u laptopa); (2) `ArenaSeedBag.set_state` i `play_pour` su pri svakoj promjeni BROJA crtali cijelu korpu (pleter + 12 cvjetova, +4,9 ms po crtanju, dvaput po sipanju); (3) 30 sjemenki × 3 čvora u jednom frejmu.

**Rješenje:** odgođeni save slaže tekst na glavnoj niti, a piše u `WorkerThreadPool` niti (`GameState._on_save_soon_timer`; sinhroni save i pauza / izlaz čekaju nit); tijelo korpe se crta samo kad se promijeni vidljiva gomila ili vrste, broj je u sloju Front; crtež sjemenke (`Art`) nastaje kad dođe njen red u letu, prsten tek kad zatreba.

**Prevencija:** rad s diskom nikad na glavnoj niti u toku igre — samo kroz `save_player_save_soon()`. Skup crtež (`_draw` s mnogo primitiva) ne vezati za broj koji se često mijenja: broj u svoj sloj. Testovi: `arena_pour_light_smoke`, `save_async_smoke`.

## #72 — prvi crtež svake vrste cvijeta čita teksturu nazad s grafičke kartice

**Datum:** 2026-11-12

**Simptom:** zastoj pri prvom sipanju vrste, prvom T2 i prvom T3 (jednom po vrsti i tieru u sesiji); prvo sipanje 23 ms, sljedeća 7 ms na laptopu.

**Uzrok:** `CampPlantDraw._crop_rect()` traži rub vidljivog crteža preko `tex.get_image().get_used_rect()` — `get_image()` na teksturi je čitanje s GPU-a (sinhrono, skupo na telefonu).

**Rješenje:** rubovi su u generisanoj tabeli `scripts/visual/flower_crop_table.gd` (alat `scripts/dev/flower_crop_gen.gd`, pokreće se s prozorom). Red vrijedi samo ako se veličina teksture poklapa, inače stari put.

**Prevencija:** `Texture2D.get_image()` nikad u igri — samo u alatima. Poslije izmjene SVG-ova cvjetova pokrenuti `flower_crop_gen.gd` (ili `--check`).

## #73 — mjerna skripta s prozorom visi: `preload` skripte koja koristi autoload

**Datum:** 2026-11-12

**Simptom:** `-s scripts/dev/x.gd` s prozorom ne izlazi (prozor ostane otvoren do timeouta); headless ispiše `Compile Error: Identifier not found: GameState`.

**Uzrok:** `const X := preload(...)` skripte koja spominje autoload — u `-s` skripti se prevodi prije nego što autoloadi postoje. Skripta se ne učita, pa niko ne pozove `quit()`.

**Rješenje / prevencija:** u dev skriptama `load()` u `_run()`, ne `preload` na vrhu; novu skriptu prvo pokrenuti headless (greška se vidi odmah), pa tek s prozorom, uvijek pod `timeout`. I: `git stash` za „mjerenje prije izmjena" NE koristiti — u radnom stablu su i necommitane izmjene prethodnog kruga, pa stash vrati više od namjeravanog.

## #74 — `Control` koji se okreće ili skalira crta se u svakom frejmu (korpa u Areni)

**Datum:** 2026-11-12

**Simptom:** Arena je na telefonu „teška" cijelu rundu; test koji broji crtanja korpe našao je 288 crtanja za 288 frejmova.

**Uzrok:** `Control.set_rotation()`, `set_scale()` i `set_pivot_offset()` u Godotu sami zovu `queue_redraw()`. Korpa se klatila preko `_body.rotation = …` u `_process`, pa se njen `_draw` (pleter s AA linijama + 12 cvjetova) izvršavao u svakom frejmu — +1,4 ms po frejmu na laptopu. Komentar u skripti je tvrdio suprotno („crtež se ne obnavlja svaki frejm").

**Rješenje:** klaćenje preko `Node2D` stožera (`BodyPivot`) čije dijete je `Control` s crtežom — `Node2D.rotation` mijenja samo transform.

**Prevencija:** ono što se animira svaki frejm (rotacija, skala) ne smije biti `Control` sa skupim `_draw` — roditelj `Node2D` ili `modulate` / `position`. Provjera: `scripts/dev/redraw_audit.gd` ispiše čvorove koji se crtaju u svakom frejmu; `arena_pour_light_smoke` čuva korpu.

## #75 — GUT vraća izlazni kod 0 i kad test padne (kapija propustila build)

**Datum:** 2026-11-14

**Simptom:** `release-check.ps1` je završio s RELEASE OK, a u logu je pisalo „1 failing tests".

**Uzrok:** `gut_cmdln.gd -gexit` izlazi s kodom 0 bez obzira na ishod; `gut-run.ps1` je prosljeđivao samo taj kod.

**Rješenje:** `gut-run.ps1` čita ispis i vraća 1 kad vidi „N failing tests" ili „Failing Tests N". Bez `2>&1` u pipeu — uz `$ErrorActionPreference = Stop` prva linija na stderr prekine skriptu.

**Prevencija:** svaku novu provjeru u kapiji probati i namjerno pokvarenim ulazom — kapija koja nikad nije viđena kako pada nije dokazana.

## #76 — oznaka vezana za dugme ostane na staroj visini na visokom telefonu (roza tačka)

**Datum:** 2026-11-21

**Simptom:** u polju Country Blooma roza tačka lebdi nasred livade, pored Pipa; vlasnik je mislio da je greška jer ne stoji ni na čemu.

**Uzrok:** tačka „čeka sanduk na Level Pathu" se crta na uglu `play_button.button_rect()`, a taj pravougaonik je u koordinatama stranice 1080 × 1633. Na višem telefonu `season_stage` spusti Play za `page.y − 1633`, ali tačku nije. Ista vrsta greške kao #64 (konstanta visine stranice).

**Rješenje:** `_apply_badges` dodaje isti pomak. Test `fix_tel5_smoke` provjerava 1920 i 2400.

**Prevencija:** sve što se sidri na element koji `season_stage` pomjera za `extra_y` mora dobiti isti pomak; novi element u polju provjeri na `screen-matrix.ps1`.

## #77 — Journal „NEW" se palio bez provjere da li je tier nov

**Datum:** 2026-11-21

**Simptom:** poslije runde Arene Journal pokazuje NEW na cvijeću koje igrač odavno ima.

**Uzrok:** tri mjesta su zvala `_mark_collection_journal_new` bezuslovno: T3 spajanje u `arena.gd`, `record_star3_in_album` (svaki T3 koji uđe u stash) i `bloom_inbox.push`.

**Rješenje:** NEW samo kad je tier veći od `collection_kept_tiers` (odnosno kad vrsta još nije otkrivena).

**Prevencija:** `_mark_collection_journal_new` se zove samo iza provjere „je li ovo novo"; `fix_tel5_smoke` čuva sva tri puta.

## #78 — scene huba se poslije svakog runa ponovo prevode (štekanje Campa)

**Datum:** 2026-12-08

**Simptom:** poslije runa Camp par sekundi „baš šteka" pri skrolu; prelaz Arena → Camp odmah poslije runa jedan frejm do 4,2 s (prvo učitavanje u procesu).

**Uzrok:** (1) `change_scene` oslobodi skripte koje koristi samo stara scena — `main_menu.gd`, `season_stage.gd`… — pa ih povratak u hub ponovo čita i prevodi (`main_menu.gd` 3,7 s hladno); prelaz na stranicu čiji susjed nije učitan prevodi ga sinhrono. (2) Hub u prvim sekundama gradi Shop (30–80 čvorova po frejmu), Journal, Settings i šalje teksture (5–11 MB) — baš dok igrač skrola; `_poll_background_pages` je pazio samo na pager, a Shop van ekrana je i dalje `is_visible_in_tree()`.

**Rješenje:** `SceneRouter` drži PackedScene huba, stranica, Settingsa, runa i loota cijelu sesiju (+0,1 MB); `UiActivity` (hub `_input`) — pozadinska gradnja čeka 0,65 s mira; run i loot se pripreme u pozadini. Mjerenje: `camp_return_bench` (frejmovi > 33 ms za vrijeme skrola 28–32 → 0–6).

**Prevencija:** novi pozadinski posao u hubu pita `UiActivity.busy()`; „van ekrana" se ne provjerava s `is_visible_in_tree()` (pager drži stranice vidljive).

## #79 — `Window.get_window_safe_area()` ne postoji u Godotu 4.7 (kamera preko brojača)

**Datum:** 2026-12-08

**Simptom:** na telefonima s kamerom u sredini gornjeg ruba kamera prekriva brojač sjemena.

**Uzrok:** `SafeAreaHelper.get_insets()` je provjeravao `window.has_method("get_window_safe_area")` — `false` u Godotu 4.7 — i tada vraćao 0. Safe area od početka nije radila ni na jednom ekranu.

**Rješenje:** `DisplayServer.get_display_safe_area()` + `get_display_cutouts()`, samo na mobilnom; simulacija `MM_SAFE_INSETS` / `debug_override`; `screen-matrix.ps1 -SafeTop 110`. Settings traka sada raste ispod izreza.

**Prevencija:** kod koji zove API preko `has_method` mora imati test koji pokaže da grana stvarno radi (ovdje je tiho padao na nulu). `fix_tel6_smoke` provjerava izrez.

## #80 — Reduce motion: petlje mirovanja Pipa nastavljaju poslije prekidača

**Datum:** 2026-12-08

**Simptom:** s uključenim Reduce motion Pip na polju šeta, a u Areni mu se uši stalno mrdaju; prekidač u Settings ne zaustavi Pipa koji već diše.

**Uzrok:** šetnja polja nije pitala prekidač; petlje „expr" (idle, arena_idle…) su s Reduce motion i dalje animirale lice i uši; `UiSettings.apply` mijenja samo `GameState.reduce_motion`. Pauziran `AnimationPlayer` vraća prazan `current_animation` (treba `assigned_animation`).

**Rješenje:** `UiMotion` za cijelu igru; UiPip pauzira „expr" petlje (i na `animation_started`, deferred), grupa `ui_pip` + `on_reduce_motion_changed`; `reduce_motion_smoke` broji pomjeranja u mirovanju na 8 ekrana.

**Prevencija:** nova animacija pita `UiMotion` (dur / peak / fx / idle_loops); audit mora ostati na 0.

## #81 — osvježavanje stanja preskočeno dok traje sporedna animacija (berba na polju)

**Simptom:** poslije runa ubrani cvijet je ostao sivi izdanak umjesto ★2 pupoljka — ali samo ako je igrač malo prije tapnuo izdanak.
**Uzrok:** `_refresh_stages()` je preskakao cvijet dok je `is_fx_playing()` (da ne prekine animaciju berbe), a odmah zatim upisao novi „potpis" stanja, pa se cvijet više nikad nije osvježio. Tap na izdanak pokreće kratko klimanje (fx), koje je bilo dovoljno.
**Rješenje:** preskače se samo prava berba (`is_picking()`, zastavica dok traje naklon + latice); ostale animacije ne blokiraju promjenu faze. Pravilo: kad preskočiš element zbog animacije, ne označavaj stanje kao sinhronizovano — ili blokiraj samo animaciju koja i sama mijenja to stanje. Test: `field_harvest_smoke` (tap na izdanak, pa run).

## #82 — paralelni podagent usred izmjene obori prevođenje cijelog huba

**Simptom:** test polja (`field_harvest_smoke`) pada s „Cannot find member PLAY_BACK_DISC in UiHomeV3" iako polje nema veze s Play dugmetom.
**Uzrok:** drugi agent je u istom checkoutu bio između dvije izmjene (`ui_home_v3.gd` već bez konstante, `home_v3_play_button.gd` je još koristi). Hub prevodi sve skripte Homea, pa svaki test koji otvara hub pada.
**Rješenje:** testove koji otvaraju hub pokretati tek kad radnik javi da je gotov; dok čekaš, radi stvari koje ne učitavaju hub (domen, docs, simulator). Radnici neka mijenjaju konstantu i sve njene korisnike u istom koraku.

## #83 — ubrani cvijet ne posivi dok se ne izađe s Homea (stanje postavljeno u callbacku tweena)

**Simptom:** poslije tapa coini stignu, ali cvijet ostane šaren T3 do sljedeće izgradnje polja; češće poslije Arene i kod brzog branja.
**Uzrok:** `SeasonFieldFlower.play_pick` je sivi T1 postavljao tek u callbacku na kraju tweena. Pip dotrči do ubranog cvijeta → `play_sniff` → `_kill_fx()` ubije tween prije callbacka → GameState i slika se razilaze. Drugi, skriveni bug: `_tap_flower` je prepisivao cijeli `_built_stash` i tako sakrio promjenu rostera iz Arene (novi cvijet se nije izgradio).
**Rješenje:** logičko stanje (tier / grey) se postavlja odmah; slika (`_shown_*`) ga prati, a svaki prekid ili kraj animacije primijeni logičko stanje. Sniff / grow ne prekidaju berbu, nasumično njuškanje preskače cvijet koji se bere; berba mijenja samo potpis faza, a rebuild usred berbe čeka `pick_finished`.
**Pravilo:** stanje se nikad ne postavlja u callbacku tweena — animacija samo prikazuje već postavljeno stanje, a `_kill_fx` uvijek ostavlja krajnje stanje. Test: `field_grey_smoke.gd` (na starom kodu pada u 5/5 scenarija).

## #84 — test runner briše `dev_flags.cfg` → debug „test korpa" (100 sjemena) se upali

**Simptom:** pojedinačni Arena/Camp smokeovi (`arena_nav_lock`, `arena_pour_light`, `arena_round_cap`, `camp_hold_floor`, `fixes_1016`) padaju samo kroz izolovani runner, a sami prolaze.
**Uzrok:** runner čisti `*.cfg` u svom APPDATA slotu, uključujući `dev_flags.cfg`; bez fajla debug build pali `leftover_test_bag` (100 sjemena + forsirano stanje tutorijala).
**Rješenje:** runner poslije čišćenja upiše `[dev] leftover_test_bag=false`. `smoke-all.ps1` ga već ne kopira (izuzima `dev_flags.cfg`), pa ne pogađa kapiju.

## #85 — dnevni strop koji tiho vraća 0: „cvijeće na polju ne pušta ništa"

**Datum:** 2026-12-10 (FIX-TEL-9c)
**Simptom:** na telefonu tap na izrasli cvijet ne da ni coin ni sjeme; izgleda kao kvar.
**Uzrok:** berba je imala dnevne stropove (60 coina, 6 sjemena). Poslije ~4 runa u danu svako branje je vraćalo 0, bez rasipanja, a oblačić „puno za danas" se pokazao samo jednom dnevno. Sintetički dan od 78 branja: 57 praznih (73 %).
**Rješenje:** stropovi izbačeni (odluka vlasnika): coini uvijek kad cvijet izraste, sjeme 60 % najviše jednom dnevno po mjestu (`field_harvest.seed_days`).
**Pravilo:** limit koji tiho vrati 0 je na telefonu „pokvarena" funkcija — limit mora biti vidljiv **svaki put**, a smoke mora odigrati više krugova u istom danu (`field_harvest_smoke` sad bere 3 puna polja).

## #86 — `top_level` dijete pod TopBarom huba crta se ispod trake

**Datum:** 2026-12-10 (FIX-TEL-9d)
**Simptom:** prsten / oblačić oko coin čipa gore (fali resurs) se ne vidi ili je odsječen.
**Uzrok:** `top_level` dijete ostaje u CanvasItem redoslijedu roditelja; TopBar ima `z_index 1`, pa je dijete ispod. Isti problem ima i postojeći `pulse_coin_chip`.
**Rješenje:** efekat ide kao dijete huba sa `z_index 2` i prati globalni rect čipa. Usput: Label s `clip_text` i min. širinom 1 u `SHRINK_BEGIN` panelu se skupi na ništa (bedž „Kept · 3 / 5" je pokazivao samo katanac) — min. širina iz širine teksta; `set_anchors_preset(FULL_RECT)` na tek dodanom djetetu ostaje 0×0 — koristi `set_anchors_and_offsets_preset`.

## #87 — grm u runu: sinhrono učitavanje svih tekstura na startu (650–740 ms)

**Datum:** 2026-12-10 (FIX-TEL-9a)
**Simptom:** prva verzija sezonskog grma je start runa produžila za 0,65–0,74 s (8 sezona × 3 oblika + T2 cvijeće).
**Uzrok:** `RunBushFx.prepare` je `load()`-ao sve oblike i cvijeće odjednom u glavnom threadu.
**Rješenje:** oblici i T2 cvijeće idu kroz `BackgroundLoad` / `FlowerAssets.prefetch`, odmah samo list; grm koji se pojavi prije kraja učitavanja čeka thread (prvi grm ionako dolazi poslije odbrojavanja). Usput: Python `hash()` u generatoru arta se mijenja po procesu — za stabilne varijante `zlib.crc32`.

## #88 — slider zvuka: na telefonu tap ne postavi vrijednost (mora se prevlačiti)

**Datum:** 2026-12-10 (FIX-TEL-9f) · **nije potvrđeno na telefonu**
**Simptom:** u Settingsu tap na bar ne pomjeri vrijednost; prevlačenje radi.
**Uzrok (vjerovatno):** na kompjuteru tap radi na sve načine (i na starom kodu — `settings_slider_touch_smoke`). Na uređaju s dodirom Godotov `ScrollContainer` skrola na dodir (`is_touchscreen_available`, #65), a swipe huba gleda isti dodir u `_input` — kad bilo ko preuzme gestu, `_gui_input` slidera ostane bez pritiska / puštanja.
**Rješenje:** `_Slider` hvata dodir u `_input` (prije GUI-ja, kao `TouchScroller` / `SwipePager`): pritisak u zoni slidera odmah postavi vrijednost i označi event obrađenim; gesta ostaje sliderova do puštanja; emulirani miš se proguta (#60).
**Pravilo:** kontrole koje moraju reagovati na sam pritisak unutar ScrollContainera / swipe huba hvataju dodir prije GUI-ja; headless test ne može imati touchscreen — provjera na telefonu.

## #89 — revive broji run dvaput (polje izraste poslije jednog levela)

**Datum:** 2026-12-10 (FIX-TEL-9h, prijava s telefona)
**Simptom:** pad → Revive → završi level: cvijeće na Home polju izraste kao poslije 2 runa; „Your stats" broji 2 runa.
**Uzrok:** `finish_run` se zove na padu (ekran plijena nudi Revive) i ponovo na kraju nastavljenog runa. Revive je vraćao samo coine (`_apply_revive_clawback`), a brojači koje `finish_run` diže (`field_harvest.note_run`, `ActivityLog.note_run`, `endless_runs_completed`) su išli dvaput.
**Rješenje:** `finish_run` gleda `revive_used_this_run`: ako je ovo kraj poslije Revivea, run je već prebrojan — polje, statistika i Endless brojač se preskaču (vrijeme i napredak se i dalje bilježe). Test: `test_levels_endless.gd` · `test_revive_counts_*_once` (na starom kodu pada).
**Pravilo:** sve što `finish_run` broji „po runu" mora preživjeti dvostruki poziv preko Revivea — novi brojač ide iza iste provjere i u isti test.

## #90 — dva različita ekrana pri pokretanju; prvi taman, Pip odrezan

**Datum:** 2026-12-17 (prijava vlasnika s telefona, build 20)
**Simptom:** pri pokretanju se ~1 s vidi tamno siv ekran s odrezanim Pipom (stara adaptivna ikona u krugu), pa svijetli Godot boot splash (`splash_pip.png`) dok se igra ne učita.
**Uzrok:** (1) Android pravi svoj sistemski splash, a poslije njega Godot crta svoj boot splash — dvije slike. (2) Godot u temu splasha upisuje samo `android:windowSplashScreenBackground` (Android 12+). Na Androidu ≤ 11 AndroidX splash čita svoj atribut `windowSplashScreenBackground`, koji je po defaultu `?android:colorBackground` — u tamnom modu taman. (3) Ikona splasha bila je adaptivni foreground (Pip bez pozadine), sistem je reže na krug od 192 dp.
**Rješenje:** `splash_screen/disable_godot_boot_splash=true` — sistemski splash ostaje dok ne krene glavna petlja (`GodotApp.java` → `setKeepOnScreenCondition`), pa je to jedini ekran. `gradle_build/custom_theme_attributes` = `"[splash]windowSplashScreenBackground": "#fff8f0"` (krem i na starim Androidima, i u tamnom modu). Ikona = okrugla 3D značka 184 dp na platnu 288 dp (`splash_android_432.png`), uz oštru kopiju u `game/android_res/drawable-xxxhdpi/splash_icon.png`, koju `android-export.ps1` kopira u Gradle template. `android-export.ps1` odbija paket bez xxxhdpi splasha i bez `--disable_godot_splash` u `assets/_cl_`.
**Pravilo:** splash na Androidu se gleda na **dva** telefona: Android 12+ i Android ≤ 11 u tamnom modu. Slika koju Godot stavlja u `drawable/` je mdpi, pa je na telefonu razvučena; oštra verzija mora u `drawable-xxxhdpi`.

## #91 — testovi prolaze sa saveom, a padaju na čistom saveu (razvojna test-vreća)

**Datum:** 2026-12-17 (pregled prije builda 21)
**Simptom:** `smoke-all.ps1 -CleanSave` → 5 testova pada (`arena_pour_light`, `arena_round_cap`, `arena_nav_lock`, `fixes_1016`, `levels_endless`), i na zadnjem commitu. Bez `-CleanSave` (kopija savea) svih 5 prolazi. U Areni test postavi 36 sjemenki, a pilula pokaže „100 / 200".
**Uzrok:** (1) Razvojna test-vreća (`GameStateDebug`, `dev_flags.cfg` → `leftover_test_bag`; bez fajla = uključeno, samo debug build) ubaci se jednom po procesu: sa saveom pri pokretanju, **bez savea tek pri otvaranju Arene** (`merge_arena_controller.gd` → `apply_debug_leftover_test_bag()`), pa pregazi vreću koju je test već postavio. (2) `levels_endless`: na čistom saveu je Frost Orchard zaključan, pa `set_active_season("frost_orchard")` tiho ne prođe i test čita rekord pogrešne sezone.
**Rješenje:** testovi koji sami pune vreću označe test-vreću kao već ubačenu (`gs.set("_debug_leftover_bag_applied", true)`); `levels_endless` prvo otključa sezonu koju koristi. Igra nije mijenjana (u release buildu test-vreće nema).
**Pravilo:** novi test koji otvara Arenu ili bira sezonu pusti i s `-CleanSave` (novi igrač nema save): `scripts/smoke-all.ps1 -CleanSave -Filter <ime>`. Sezona koju test bira mora biti otključana u samom testu.

## #92 — animacija iz GDScripta na svakom frejmu: 5× skuplja od iste animacije u shaderu

**Datum:** 2026-12-17 (znak „spreman" na Home polju, FIX-HOME-1)
**Simptom:** prva verzija treperenja (sjaj + 3 iskrice po cvijetu, `modulate` / `scale` / `rotation` postavljani u `_process`) — petlja polja 653 µs po frejmu umjesto 137 µs za 13 cvjetova.
**Uzrok:** svaka promjena svojstva čvora (`modulate`, `scale`, `rotation`) u GDScriptu na svakom frejmu prolazi kroz pozive u engine i ponovno iscrtavanje; 13 cvjetova × 4 čvora × 3 svojstva = ~150 postavljanja po frejmu.
**Rješenje:** treperenje i disanje rade `canvas_item` shaderi s `TIME` (faza iz `MODEL_MATRIX` + uniform `offset`), materijali dijeljeni (statični); GDScript mijenja svojstva samo kad se znak pojavi / nestane, a kratka igra cvijeta ide kroz postojeću transformaciju njihanja (jedan `_apply_xform` po frejmu). Rezultat: ~180 vs ~105 µs (≈ 6 µs po cvijetu). Test `field_ready_cue_smoke` mjeri trošak.
**Pravilo:** stalna (idle) animacija koja se ponavlja na mnogo čvorova ide u shader; GDScript samo za promjene stanja. Uz novu idle animaciju ide i test koji mjeri trošak petlje (najbrže od 5 mjerenja, jer testovi idu paralelno).

## #93 — nijedna reklama na Playu: AdMob jedinice s „Partnersko licitiranje“ (HTTP 403)

**Datum:** 2026-12-21 (build 20 u produkciji od 2026-12-17; analiza [[analiza-reklame-2026-12-21]])
**Simptom:** na telefonu dugme „Double“ aktivno, poslije tapa „No ad now“; AdMob → izvještaj „AdMob mreža“ za **cijelo vrijeme: 0 zahtjeva**, iako je aplikacija „Spremno · Posluživanje oglasa omogućeno“. Ni testnih reklama.
**Uzrok:** obje jedinice (Nagrađeni `7270218917`, Međuprostorni `1774736691`) napravljene 2026-11-03 s označenim **„Partnersko licitiranje“** („… na drugoj platformi za medijaciju (a ne u AdMobu)“). Takve jedinice rade samo kroz tuđu platformu za medijaciju; direktan zahtjev iz Google Mobile Ads SDK-a server odbije s **HTTP 403** (`mads/gma` → `{"code":403}`, prazno tijelo) i ne broji ga. Kvačica se poslije kreiranja ne može skinuti. Ranija procjena („no fill, čekati“) bila je pogrešna — no fill daje *zahtjevi > 0*.
**Rješenje:** 2 nove jedinice **bez** kvačice → novi ID-evi u `monetization_config.gd` → build 21; prije uploada emulator mora za `mads/gma` dobiti **200** (emulator je Googleu testni uređaj, pa i prave jedinice vrate testnu reklamu).
**Pravilo:** (1) AdMob jedinica za direktan SDK: **Partnersko licitiranje NE označavati**. (2) Kad AdMob pokazuje **0 zahtjeva**, ne nagađati fill: pustiti release APK na emulatoru i pročitati odgovor servera u logcatu (`GoogleMobileAdsNetwork … onNetworkResponse`, `AdMob rewarded load failed: …`). (3) Svaka nova ili promijenjena jedinica prolazi provjeru na emulatoru prije Playa.

## #94 — Camp testovi padaju samo s vlasnikovim saveom (Camp sam skoči u Arenu)

**Datum:** 2026-12-21 (build 21, P2 / 10f7)
**Simptom:** `smoke-all.ps1` bez `-CleanSave` (kopija vlasnikovog savea): 7 `camp_*` smokeova pada („wrong scene“, nema Trade čvorova, istek vremena), `home_layout` traži prazno polje a vidi „Meadow 3 / 13“. S `-CleanSave` svi prolaze.
**Uzrok:** (1) samostalno učitan `camp.tscn` u `_ready` sam pozove `_on_merge_pressed` kad `should_offer_merge_arena()` i `should_prompt_merge_tutorial()` (vlasnikov save: tutorijal nije završen, `tutorial.merged = false`) → test je već u Areni. (2) `home_layout` je zavisio od toga dokle je igrač stigao (izrasli kristali u `crystal_stash.grown`). (3) `camp_trade_hold` je čitao labelu coina besplatne sezone i kad je skrivena (vlasnik ima sve besplatne sezone → kartica nudi plaćenu). (4) Nasumično pod opterećenjem: Trade dugme s `auto_repeat` ponavlja i u svom `_process` s pravim vremenom frejma; test koji tika ručno (`_tick_repeat`) a između čeka `process_frame` dobije komad viška kad frejm traje > 0,1 s (laptop na 100 % CPU).
**Rješenje:** `CampSmokeUtil.camp_without_arena_jump()` (u memoriji `tutorial.merged = true`) odmah poslije `backup_save()` u svih 7 Camp smokeova; `home_layout` isprazni `crystal_stash.grown`; labela sezone se provjerava samo kad je vidljiva; `CampSmokeUtil.press_hold(button)` = `begin_press(true)` + `set_process(false)` (ponavljaju samo ručni tikovi). Uz novo učitavanje savea (živi → `.tmp` → `.bak`) `restore_save` i GUT baza brišu i `.bak` / `.tmp` kad save prije testa nije postojao — inače bi ga sljedeće učitavanje „spasilo“.
**Pravilo:** test na početku postavi svako stanje koje mu treba (tutorijal, polje, sezona), ne oslanja se na to dokle je igrač stigao; novi test pustiti i bez i sa `-CleanSave`. Test koji briše save briše i `.bak` / `.tmp`. Test koji ručno tika vrijeme isključi `_process` čvora kojeg tika.

## #95 — kapija pada na testovima s mjerenjem vremena (opterećen laptop), a sami prolaze

**Datum:** 2026-12-22 (build 21, P13)
**Simptom:** `release-check.ps1` → `RELEASE BLOCKED` jer `field_harvest_fast_tap`, `field_ready_cue` i `fix_tel6` padaju i u ponavljanju na čistom saveu:
- siv izdanak 1034 ms poslije tapa (granica 650);
- „MeadowSpot_8 must wiggle at least once in 6 s“;
- ekrani se ne pripreme „after the hub settles“.

U drugom prolazu, pod opterećenjem, padnu i `camp_sell_sections` („jump: the top chip must pop + flash“), `run_lane_swipe` i `level_path`. Svaki od njih sam (`smoke1.sh`) prolazi: šesti tap 461 ms, ostali ~200 ms.
**Uzrok:**
- Prvi prolaz vrti 4 Godota na 4 jezgre, a uz to rade Docker Desktop (~3,3 GB) i aplikacije, pa frejm traje stotine ms.
- Ponavljanje je bilo s `-Workers 2`, pa su se i tamo dva testa s mjerenjem vremena gušila.
- Provjere u jednom trenutku (npr. `is_jumping()` 0,23 s poslije tapa) promaše animaciju od 0,24 s kad jedan frejm „preskoči“ cijelu animaciju.

**Rješenje:** ponavljanje u kapiji ide s `-Workers 1`. Test i dalje mora proći na čistom saveu, ali bez drugog Godota uz sebe. Drugi prolaz kapije: 7/7 OK, RELEASE OK.
**Pravilo:**
- Test s granicom u ms ili „u roku od N s“ mjeri samo sebe. Ponavljanje pada uvijek s jednim radnikom.
- Animaciju provjeriti brojačem (npr. „skok pokrenut“), ne stanjem u jednom trenutku. Dorada testova: [[plan-build-22]] § Build 22 Tehnika.
- Kad kapija padne, prvo pustiti pale testove same (`smoke1.sh` ili `smoke-all.ps1 -Workers 1 -Filter`), pa tek onda tražiti grešku u igri.

**Dopuna 2026-12-23 (build 22, kapija poslije spajanja Auto Mergea):** `fix_tel6_smoke` je pao i u ponavljanju s jednim radnikom, i sam dva puta zaredom: „run_scene / loot_screen should be kept / prewarmed after the hub settles“. CPU je bio stalno na 99–100 % od drugih programa (Edge, Docker / vmmem 2,4 GB, tuđi Python procesi; 4 logičke jezgre).
- Mjerenje (`prewarm_time.gd` u scratchu, čist save, isti `.godot` keš, naizmjenično): loot scena stigne za **26,1 / 23,3 s** na kodu prije spajanja (12a3e76) i za **24,9 / 24,1 s** poslije (86c5a97). Spajanje nije ništa usporilo; granica od 25 s je bila pretijesna za pun CPU.
- Rješenje: test čeka **do 60 s** i ispisuje vrijeme (`hub pages + run / loot prewarm in N ms`). Provjerava *da* se scene zagriju, ne koliko brzo. Prave granice iz FIX-TEL-6c (povratak iz runa ≤ 3 s, stranice ≤ 3 s poslije puštanja prsta) ostaju iste.
- Pravilo: kad test s rokom padne i sam, prije ispravke uporediti isti kod **prije i poslije** izmjene (A/B, naizmjenično). Rok se diže samo kad A/B pokaže da je spor i stari kod.

**Dopuna 2026-12-25 (build 23 G2–G4, grana `claude/daily-streak-b30d57`):** pun `smoke-all -CleanSave -Workers 2` uz 8–14 tuđih Godot procesa: 131 / 141 (70 min). Sa `-Workers 1` prođe 7 od 10 palih; ostaju `field_ready_cue` (petlja 338 vs 88 µs), `level_path` („path should be open after 0.56 s“) i `season_home`.
- A/B na baznom kodu (6ebfd5f, isti `.godot`, odmah poslije): `field_ready_cue` (395 vs 88 µs) i `level_path` padaju isto → nisu od G2–G4. `field_ready_cue` ionako mjeri samo `SeasonField._process`, a G2–G4 tamo ništa ne dodaje (`sync_pip_gift` ide na poll od 15 s).
- `season_home`: „meadow Pip should land on the home feet“ — Pip je bio **1,7 px** od cilja (659,3 / 1356,6 vs 661 / 1357): test čeka 3 frejma poslije kraja prelaza, a Pip u tom trenutku već hoda; uz frejm od stotine ms pomakne se. Prolazi i pada naizmjenično na oba koda (G2 bez oblačića pao, baza prošla, G2–G4 1 od 2). Poruka sada ispisuje stvarni i očekivani pravougaonik.
- Pravilo ostaje: prvo sami s jednim radnikom, pa A/B na baznom commitu (`git checkout <baza> -- <izmijenjeni fajlovi>`, test, `git checkout HEAD -- …`; samo kad je sve commitano).
- Isti dan: `field_harvest_smoke` („two runs after the last pick the bloom must be ready again") je pao i sam, s ispravkom #99 i bez nje (A/B: FAILED / OK bez, OK / OK s). Čekanje da izdanci izrastu animacijom je bilo najviše 4 s; sad je najviše 10 s (petlja izlazi čim je sve spremno) i ispiše vrijeme kad traje duže od 4 s. `field_harvest_fast_tap` (siv izdanak ≤ 650 ms) se ne dira: to je prava tražnja brzine.
- Isti dan: `field_ready_cue_smoke` je u kapiji pao i na čistom saveu, ali to nije bio rok nego prava greška (#99).

**Dopuna 2026-12-25 (build 23 (d)):** testovi iz ovog unosa i iz builda 22 čekaju stanje, ne vrijeme; opterećenje se ponavlja s `smoke-all.ps1 -FrameDelayMs 80` → #115.

## #96 — animacija ★3 u Journalu: +10 ms po frejmu, iako se „ništa ne crta“

**Datum:** 2026-12-22 (build 22, P6 — ★3 claim u Journalu)
**Simptom:** bench `journal_claim_capture.gd` (`MM_BENCH=1`, 1080×1920, laptop) sa 6 redova čiji ★3 čeka tap:
- 1. verzija (efekat se crta ispočetka svaki frejm, `queue_redraw` u `_process`): B − A **+4 do +7 ms**;
- 2. verzija (dijelovi efekta su `Control` nacrtani jednom; u `_process` se mijenjaju samo `scale` / `modulate`, a crtež cvijeta titra kroz `rotation`): B − A **+10 do +12 ms**, dakle gore od prve. Pisanje pivota i rotacije samo kad se mijenjaju nije pomoglo.

**Uzrok:** `Control.set_scale` / `set_rotation` / `set_pivot_offset` zovu `queue_redraw()` (kad se vrijednost promijeni). Zato se `Control` „nacrtan jednom“ kojem se svaki frejm mijenja skala zapravo crta svaki frejm. U Compatibility rendereru svaki `draw_style_box` / `draw_colored_polygon` ponovo pravi GPU bafere (kao #92).
**Rješenje:**
- Sjaj, prsten i iskrice su jedan `canvas_item` shader s `TIME` na jednom `ColorRect` po redu (faza po vrsti). GDScript ga dira samo kad se stanje promijeni.
- Titranje crteža je `Tween` (1,9 s čeka, 0,5 s titra), koji `rotation` piše samo dok titra i samo dok je red na ekranu.
- Prsten poslije tapa (0,45 s) su `Node2D` dijelovi: `Node2D.scale` / `position` ne crtaju ponovo.
- Rezultat (10 krugova): A 3,58 / B 4,28 / C 3,97 ms, **B − A +0,7 ms** (animacija sama ~0,3 ms).

**Pravilo:**
- Animacija koja traje dok igrač gleda ide u shader s `TIME` (kao #92), ne u `_process`.
- Kad se transform mijenja iz GDScripta svaki frejm, čvor je `Node2D` ili `Sprite2D`, ne `Control` s `_draw`.
- Svaka nova animacija dobija bench A / B / C (bez / sa / Reduce motion) naizmjenično u istom procesu. Kad laptop dijeli CPU s drugom sesijom, gleda se razlika B − A u istom mjerenju, ne apsolutni ms.

## #97 — prst na sjemenci koja leti hvata sjemenku ISPOD nje (dodir ide po stablu, ne po z_index)

**Datum:** 2026-12-22 (build 22, bug-hunt boosta Auto Merge, AM-02)
**Simptom:** par Auto Mergea leti preko treće sjemenke. Igrač dodirne sjemenku u letu baš iznad te treće: uhvati se donja sjemenka, a let nastavi i spoji par. Na ekranu se vidi gornja (u letu).
**Uzrok:** sjemenka u letu ima `z_index = 9`, pa se crta iznad ostalih. Godot GUI ne bira kontrolu po `z_index` nego po redoslijedu u stablu (zadnje dijete = prvo dobija dodir). Sjemenka u letu je u stablu bila ranije od one ispod.
**Rješenje:** `merge_arena_controller._raise_chips_for_touch()` na početku leta pomjeri oba člana para iza zadnje sjemenke u `playfield` (`move_child`), ne iza svih čvorova — modal, toast i vodič ostaju iznad. Test: `arena_auto_merge_bughunt_smoke` slučaj `touch_on_overlap` (pravi `InputEventMouseButton` + `InputEventScreenTouch`).
**Pravilo:** kad kontrola mora biti „gore" i za dodir, ne samo za crtanje, promijeni joj mjesto u stablu (`move_child`), ne samo `z_index`. Test dodira na preklopljenim kontrolama ide pravim eventom kroz `Viewport.push_input`, ne pozivom `_gui_input`.

## #98 — razmicanje sjemenki gura sjemenku koju igrač drži mirno

**Datum:** 2026-12-22 (build 22, bug-hunt boosta Auto Merge, AM-03 / AM-04)
**Simptom:** igrač drži sjemenku mirno, prst se ne miče. Auto spoj sleti tik uz nju (ili se let prekine tik uz nju): sjemenka se pomakne **24–39 px** od prsta. Igrač je pusti na drugo mjesto nego što misli.
**Uzrok:** `_resolve_overlaps_any()` (razmakni sjemenke koje se preklapaju) poslije slijetanja i prekida leta gledao je i sjemenku u prstu, i kao „moved" i kao „other". Bez boosta se ništa ne pojavi pored mirnog prsta, pa greška nije bila vidljiva.
**Rješenje:** razmicanje preskače sjemenke s `is_dragging()` (kao što već preskače `is_auto_flying()`); sjemenka u prstu se razmakne tek kad je igrač pusti. Isti dan (AM-05): bljesak „Field cleared" (`_play_clear_field_vfx`) ne skalira sjemenku u prstu ni u letu. Testovi: `arena_auto_merge_bughunt_smoke` slučajevi `land_next_to_finger`, `cancel_next_to_finger`, `clear_fx_while_holding`.
**Pravilo:** svaki kod koji sam pomjera ili skalira sjemenke (razmicanje, bljesak, magnet, sipanje) preskače sjemenku u prstu. Tweenovi idu po stvarnom vremenu: test koji vrti ručni `_process` čeka `create_timer` / `process_frame` prije nego čita `scale`.

## #99 — Reduce motion usred „igre" spremnog cvijeta: cvijet ostane nagnut

**Datum:** 2026-12-23 (build 22, kapija `release-check.ps1`, pun CPU)
**Simptom:** `field_ready_cue_smoke` pada i u ponavljanju na čistom saveu: „Reduce motion: no wiggle, no sway (rot 0.0228)". Ranije isto, povremeno (rot −0,0537; [[greske-katalog]] #95). Na telefonu: kad igrač uključi Reduce motion baš dok spreman ★3 cvijet na Home polju radi kratku igru (±5°, 1 → 1,06), cvijet ostane nagnut do 5° i malo veći, dok ga nešto drugo ne pomjeri.
**Uzrok:** `SeasonField._sync_sway()` pri gašenju petlje zove `set_sway(0)` (primijeni transformaciju s **još starim** uglom igre), pa `settle_ready_cue()`. Ta vraća `_cue_rot` na 0 i `_cue_s` na 1 (`_cue_still` / `_cue_hide_now`), ali **ne zove `_apply_xform()`**, a petlja polja poslije toga više ne zove `tick_ready`. Opterećenje je samo pomjerilo trenutak kad test uključi Reduce motion u prozor igre.
**Rješenje:** `settle_ready_cue()` na kraju zove `_apply_xform()`. Test: `field_ready_cue_smoke` sad sam stavi cvijet usred igre (`tick_ready` s `t` u prvih 20 % igre), pa redom kao polje `set_sway(0)` + `settle_ready_cue()`, i traži rotaciju 0 i skalu kao prije. Bez ispravke pada svaki put (rot 0,041, skala 1,035), s ispravkom prolazi.
**Pravilo:** funkcija koja mijenja dio transformacije (ugao, skalu) i nije zadnja u lancu mora je i primijeniti. Test animacije koji zavisi od trenutka napraviti deterministički: postaviti stanje „usred animacije" ručno, ne čekati da ga sat pogodi.

## #100 — ★3 claim u Journalu bez zvuka: `/root/Sfx` ne postoji

**Datum:** 2026-12-23 (build 22 P11-A, vlasnik na laptopu: „Journal claim nema zvuk ni animaciju kao berba“)
**Simptom:** tap na spreman ★3 cvijet u Journalu da coine, ali se ništa ne čuje. `journal_claim_smoke` je prolazio: nije slušao zvuk.
**Uzrok:** `collection_journal_row._on_claim_tapped()` i `JournalClaimFx.fly_coins` su tražili `get_node_or_null("/root/Sfx")`. Autoload zvuka je **`AudioManager`**; `Sfx` je statička klasa (`scripts/visual/sfx.gd`), ne čvor. `get_node_or_null` vrati null bez greške, pa je kod tiho preskočio zvuk. Uz vlasnikov Reduce motion (uključen) bio je i samo jedan coin, pa je claim izgledao „prazno“.
**Rješenje:** zvuk ide preko `/root/AudioManager` (`seed_pick` + `gift` + haptika), a coini kroz hub `show_harvest_from` (isto rasipanje kao berba). `journal_claim_smoke` sluša signal `AudioManager.played` i traži `gift`, `seed_pick` i `reward_tick`.
**Pravilo:** zvuk iz koda koji ne smije statički vući autoload: `/root/AudioManager`, nikad `/root/Sfx`. Test koji tvrdi „ima zvuk“ mora slušati `AudioManager.played`.

## #101 — lekcija vodiča ostaje preko druge stranice huba

**Datum:** 2026-12-23 (build 22 P11-B, mapa vodiča)
**Simptom:** usred Camp ili Home lekcije igrač swipe-a na drugu stranicu (ili tapne tab kroz reflektor). Kartica i scrim ostaju preko Arene ili Shopa, a reflektor prati cilj koji je otišao s ekrana.
**Uzrok:** `GuideOverlay` blokira samo GUI dodir (`MOUSE_FILTER_STOP`). `SwipePager`, `TouchScroller` i hub slušaju `_input`, pa swipe stranice radi i usred lekcije. Overlay je `CanvasLayer` 95 (`PROCESS_MODE_ALWAYS`) i crta se bez obzira na to koja je stranica na ekranu. `GuideHub.tick` se vraćao čim lekcija radi.
**Rješenje:** `GuideHub.tick` → `_leave_if_off_page`: kad je stranica lekcije van ekrana, `overlay.leave()` skloni lekciju bez „viđeno“, a `Guide.resume` je nastavi od istog koraka kad se igrač vrati.
- **Zamka:** dugmad huba (`HubPressable`, tabovi) okidaju na **pritisak** prsta. Stranica ode prije puštanja, pa `tick` (4× u sekundi) može skloniti lekciju prije nego što overlay vidi puštanje. Tada tap na cilj zadnjeg koraka nije bilježio lekciju (`guide_touch_smoke` je padao povremeno).
- Ako `leave()` stigne dok prst drži cilj, korak je odrađen.
- Zadnji korak se bilježi već na puštanju prsta (Play / Endless mijenjaju scenu prije odgođenog poziva).
**Pravilo:** overlay preko više stranica mora znati čiju stranicu pokriva i skloniti se kad ona ode. Test vodiča pravim dodirom mora proći više puta zaredom: dugme koje okida na pritisak pravi trku s periodičnim provjerama.

## #102 — Auto Merge „gličuje“ pri brzoj igri: let se prekida i ponavlja

**Datum:** 2026-12-23 (build 22 P12-1, vlasnik na laptopu: „ako stalno brzo spaja, ta se animacija prekida“)
**Simptom:** u Areni s Auto Mergeom igrač brzo spaja. Par koji leti stane na pola puta, vrati se u mirovanje, pa poslije ~1 s poleti opet, i tako u krug. Izgleda kao greška u animaciji.
**Uzrok:** pravilo iz bug-hunta (AM-01): `on_player_grab` je poništavao let kad igrač uhvati sjemenku **iste vrste i tiera** kao par u letu (`held_group`) ili sjemenku u letu (`grab`). Poslije poništenja novi pokušaj je dolazio za 1 s. Polje ima 2–3 vrste, pa brz igrač skoro uvijek dira istu grupu. Pojedinačni testovi su prolazili: svaki slučaj je izgledao razumno. Niko nije testirao **niz** brzih poteza.
**Rješenje:** let koji je krenuo se uvijek završi (vlasnik: „ništa ga ne može zaustaviti“).
- Nema `on_player_grab`.
- Dodir na sjemenku u letu se proguta (`ArenaSeedChip._gui_input`).
- Pauze (pozadina, popup, vodič, nivo 0) samo zaustave tajmer, a let ide dalje.
- Skrivena stranica i „Back to Camp“ zovu `finish_now`: par sleti odmah.
- Jedino poništenje je nestala sjemenka (odbrana).
- `arena_auto_merge_touch_smoke` § 5: 16 s brze igre pravim dodirom; svaki let koji krene spoji se tačno jednom.
**Pravilo:** automatska animacija koju igrač vidi ne smije se prekidati na potez igrača bez vidljivog razloga. Zaštita se radi **prije** starta (ne birati), ne poništenjem usred leta. Test za „ne smeta igraču“ mora odigrati niz brzih poteza, ne jedan.

## #103 — rep slova „g“ odsječen u Campu: `clip_text` + tijesan font

**Datum:** 2026-12-23 (build 22 P12-2, slika vlasnika: Camp → Flowers, „Amber Magnolia“)
**Simptom:** na Camp chipu i u Trade traci „Amber Magnolia“ nema donji dio slova „g“. Isto vrijedi za „Copper Leaf“, oznaku „Kept · 7 / 20“, imena u Journalu, liniju spajanja u Trade traci, traku rezerve i ime sezone na kartici Campa. Odsječeno je na svim omjerima ekrana.
**Uzrok:** `UiCamp.tight_font` i `UiStage.font` (koji koristi i `UiPopups.font`) imaju negativan `spacing_top` / `spacing_bottom`, da red bude `px × line_height` kao u mockupu. Na 46 px tijesan font ima ascent 41 / descent 5, a pravi 50 / 14. Glifovi zato vire iz recta Labela oko 9 px gore i dole. Label s `clip_text = true` reže crtež na svoj rect, pa repovi g, j, p, q, y nestanu.
**Rješenje:**
- Novi `UiTextLayout.ellipsize(label)`: `clip_text = false` + `text_overrun_behavior`. Postavljen je na svih 10 mjesta s `clip_text` i u 4 helpera (`screen_title`, `section_title`, `card_title`, `stat_label`).
- U Godotu 4.7 Label s overrunom već ima minimalnu širinu 1, s `clip_text` ili bez njega. Raspored je zato isti, a „…“ je piksel-identičan.
- Novi `text_clip_audit_smoke` hoda po pravom hubu na 4 veličine ekrana: Home, Camp, Arena, Journal, Shop, Settings, Run HUD i pauza (88 ekrana, ~1100 tekstova). Kutija glifa s pravim ascentom / descentom mora stati u clip rect Labela i svakog pretka koji reže. Prije ispravke je pao s 8 odsječenih Labela.
**Pravilo:** jednoredni tekst se skraćuje overrunom (`UiTextLayout.ellipsize`), nikad `clip_text`, posebno uz `tight_font` / `UiStage.font`. Novi ekran ili popup s tekstom dodaj u `text_clip_audit_smoke`.

## #104 — Auto Merge uzme sjemenku igraču iz ruke

**Datum:** 2026-12-24 (build 22 P13, vlasnik: „da auto merge ne može iz ruke igrača uzeti sjeme da bi ga spojilo u areni nego da uzme neko drugo“)
**Simptom:** igrač krene prstom na sjemenku, a ona baš tada odleti u auto spoj. Prst ostane prazan.
**Uzrok:** držana sjemenka nikad nije bila kandidat (pritisak odmah počne vučenje), ali par je kretao **u istom frejmu** kad je izabran. Prst koji stigne koji milisekund kasnije padne na sjemenku u letu, a P12 (#102) taj dodir proguta. Za igrača to je „uzeo mi je iz ruke“. Testovi su provjeravali samo sjemenku koja je već u prstu, ne utrku prsta i starta.
**Rješenje:**
- Izabran par prvo **nišani** `AIM_SEC` (0,25 s): mint prsten, sjemenke miruju i mogu se uhvatiti.
- Uhvati li ih igrač (ili sjemenku iste grupe), par se odbaci i bira se drugi. Nema drugog → čeka.
- Upravo puštena sjemenka se ne bira `TOUCH_GRACE_SEC` (0,6 s).
- Jedno pravilo za kontroler i test: `ArenaAutoMerge.chip_free`.
- GUT `test_auto_merge_hand.gd`, `arena_auto_merge_touch_smoke` § 6 (pravi prst).
**Pravilo:** automatska radnja nad stvarima koje igrač može dirati mora imati kratku najavu, za koje vrijeme ih igrač još može uzeti. Test „ne smeta igraču“ mora imati i prst koji stigne tačno na start, ne samo prst koji već drži.

## #105 — stari Pip na traci napretka i u Garderobi (Sir Pip kao Classic)

**Datum:** 2026-12-24 (build 22 P13, vlasnik: „pip koji je u runu sa strane na progress traci koristi stari svoj dizajn“)
**Simptom:** u runu je Pip na traci lijevo stari jednodijelni zec, ne rig s Homea. Sir Pip se tamo, kao i u pilulama Garderobe, vidi kao zeleni Classic.
**Uzrok:** redizajn Pipa (PIP-01) je zamijenio crtež na polju, Homeu, Shopu, Areni i u runu odozgo. Traka (P8) i `CompanionAssets` su i dalje zvali `PipAssets.get_texture()` sa starim `pip_idle.svg`, a recolor je znao samo Blossom i Sky. Stari fajlovi su ostali u projektu, pa ništa nije puklo i niko nije vidio razliku na testu.
**Rješenje:** traka nosi `UiPip` rig u opremljenom skinu (bez sjene riga), Garderoba i portreti crtaju glavu novog dizajna (`UiPip.hud_texture`). Stari crtež, `PipAssets`, `PipDraw` i mrtav kod su obrisani. `svg_source_smoke` pada ako se stari crtež vrati, a `run_progress_stones_smoke` provjerava rig i skin na traci.
**Pravilo:** kad redizajn zamijeni lik, obriši stari crtež u istom koraku. Dok postoji, neko mjesto ga i dalje koristi. Test neka traži da stari fajl NE postoji.

## #106 — obrisana Magnet meta u tipiziranom parametru

**Datum:** 2026-12-24 (build 22 P13, nađeno u `arena_auto_merge_touch_smoke`, 1 od 3 pokretanja, i na P12 kodu)
**Simptom:** `SCRIPT ERROR: Invalid type in function '_is_valid_magnet_partner' … (previously freed)` dok igrač vuče sjemenku, a zapamćena Magnet meta se u međuvremenu spoji ili nestane.
**Uzrok:** `_magnet_lock_partner` se pamti između frejmova. Kad sjemenka bude oslobođena, varijabla drži obrisan objekat. Prosljeđivanje u parametar tipa `ArenaSeedChip` je greška prije nego što `is_instance_valid` unutar funkcije stigne da je uhvati.
**Rješenje:** `_get_magnet_lock_partner` prvo očisti obrisanu metu (`is_instance_valid` prije poziva).
**Pravilo:** referenca na čvor koja živi duže od frejma provjerava se `is_instance_valid` **prije** nego što se preda tipiziranom parametru.

## #107 — oblačić s polja prelazi na sljedeću stranicu i ostaje

**Datum:** 2026-12-24 (build 22 P14, vlasnik na laptopu: „pop up poruka za već claimani cvijet se prenosi na sljedeću scenu a ne nestaje“)
**Simptom:** tap na ubran cvijet na Home polju pokaže „Blooms after 1 cleared level · or 1h 10m“. Kad igrač pređe na Camp (ili drugi tab), oblačić ostane nad Campom i ne nestaje.
**Uzrok:** `NeedCoinsBubble` na polju je `top_level` (globalna pozicija), pa ne klizi sa stranicom. Hub pauzira stranicu koju igrač napusti (`_apply_page_activity` → `PROCESS_MODE_DISABLED`), pa stane i tajmer od 1,6 s koji gasi oblačić. Isto važi za oblačić na kartici sezone u Campu.
**Rješenje:** `NeedCoinsBubble._notification(NOTIFICATION_DISABLED)` → `hide_now()`. Hub šalje `page_changed` na početku prelaza, pa oblačić nestane čim stranica krene. GUT `test_need_bubble_page_leave` (4) i `field_harvest_smoke` (tap → Camp → oblačić skriven).
**Pravilo:** prolazni UI (oblačić, tooltip) koji gasi tajmer mora se ugasiti i kad mu se stranica pauzira, posebno ako je `top_level`.

## #108 — smoke ne prevodi: `preload` skripte koja (kroz zavisnosti) zove autoload

**Datum:** 2026-12-24 (build 22 P15, `app_update_smoke`)
**Simptom:** `SCRIPT ERROR: Compile Error: Identifier not found: GameState` (poslije `… SceneRouter`), pa `Failed to compile depended scripts` i lanac `Nonexistent function '_ready'` / `@disabled_setter` po cijelom hubu. GUT s istim `preload`-om prolazi.
**Uzrok:** smoke je `extends SceneTree` i pokreće se s `-s`. Njegov `const X := preload("res://scripts/autoload/app_update.gd")` se prevodi **prije** nego što autoloadi postoje kao globalna imena. `app_update.gd` je zvao `GameState` / `Analytics` po imenu, a preko `PopupButton` → `HubPressable` vuče i `SceneRouter`. GUT učitava testove kasnije, kad autoloadi već postoje.
**Rješenje:** `app_update.gd` dohvata autoloade po putanji (`get_node_or_null("/root/GameState")`). Smoke ne preloada skriptu, nego konstante čita iz skripte autoloada u `_run` (`K = root.get_node("AppUpdate").get_script()`), a čvorove tipizira kao `Control`.
**Pravilo:** u SceneTree smokeu nema `const … := preload(...)` skripte koja (i preko zavisnosti) koristi ime autoloada. Učitaj je u `_run`, ili dohvati autoload čvor iz `root`.
**Dopuna 2026-12-25 (build 23, `new_seed_toast_smoke`):** isto i za **direktno ime autoloada u smokeu** — `GameState.SEED_DISPLAY_NAMES.get(...)` prevodi `game_state.gd` u pogrešnom trenutku („Identifier not found: SceneRouter" u `game_state.gd`), smoke se ne učita i visi do timeouta. Konstante autoloada: `(_gs.get_script() as GDScript).get_script_constant_map()`; konstante obične skripte: `load(path).get_script_constant_map()` u `_run`, a statične funkcije `load(path).call("ime")`.
**Isto za `class_name` (2026-12-25, build 24 E3 / K10):** `-s` skripta ne smije ni **imenovati** klasu koja koristi autoload — `UiSettings.DEFAULTS` (`ui_settings.gd` zove `GameState`), tip `WeeklySeedSticker` ili `SeedTile` (`HubPressable` → `SceneRouter`). Pukne i sam `GameState._ready` (`Nonexistent function 'load_settings'`), pa svi domeni budu `Nil`. Konstante čitaj sa `load(path).get_script_constant_map()`, čvorove tipiziraj kao `Control` i zovi kroz `get` / `call` / `has_method`.

## #109 — Aptabase tiho baca događaje starije od 24 h (a vrati 200)

**Datum:** 2026-12-24 (build 23, analitika v2; nađeno čitanjem Aptabase servera, `EventBody.IsValid`)
**Simptom:** igrač bez mreže dan-dva (avion, selo), pa se vrati: red neposlanih događaja ode, server vrati 200, igra ih skine iz reda — a u dashboardu ih nema. Najviše pogađa baš `day` / `return_dN` odlazećih igrača i lijevak prvog dana.
**Uzrok:** server odbaci događaj čiji je `timestamp` stariji od 1 dana (i sesiju stariju od 7 dana) bez greške u odgovoru. Naš klijent je čuvao originalno vrijeme nastanka.
**Rješenje:** `AnalyticsEvents.batch(now, session)` događaju starijem od `STALE_SEC` (20 h) da vrijeme slanja i trenutnu sesiju, a stvarno kašnjenje ide u svojstvo `late` (sati). Dan (`d`, `c`) je u svojstvima, pa retencija ostaje tačna. GUT `test_analytics_v2.gd` (stari događaj dobije `late`).
**Pravilo:** kad servis kaže „200“, ne znači da je sačuvao — pročitaj njegova pravila validacije (vrijeme, veličina, broj svojstava) i testiraj granice.

## #110 — `level_1` se ne šalje igraču koji padne prvi run pa ponovo otvori igru

**Datum:** 2026-12-24 (build 23, analitika v2; nađeno pri pregledu migracije stanja)
**Simptom:** lijevak `tutorial_done → level_1` pokazuje manje prelaza Level 1 nego što ih stvarno ima.
**Uzrok:** `AnalyticsEvents.from_dict` je pri **svakom** čitanju `user://analytics.json` označavao `level_1` kao poslan ako je `tutorial_done` označen (migracija za stari save iz builda 20). Novi igrač: prvi run (pad) → `tutorial_done`; zatvori igru; sljedeće otvaranje → `level_1` označen bez slanja.
**Rješenje:** fajl ima verziju (`v`: 2 od builda 23); migracija (`level_1`, novi `first_fail`) radi samo za stari fajl (`v` < 2). GUT `test_analytics_v2.gd` (migracija samo za stari fajl).
**Pravilo:** jednokratna migracija uvijek ima uslov verzije fajla — inače se ponavlja pri svakom učitavanju.

## #111 — svjež worktree: prvi `--import` visi na AdMob downloadu (i Android export nema template)

**Datum:** 2026-12-24 (build 23). Isti nalaz su nezavisno upisale sesije analitika v2 (#111), K1 (#116), G2–G4 i E1/D3 (obje kao #109); integracija build 23 (2026-12-25) ih je spojila ovdje.
**Simptom:** `godot --headless --import` u novom worktreeu radi 10–20+ min na skoro 0 % CPU-a i ne završi. Zadnje linije u izlazu: `AdMob Error: Synchronous download failed …` / `AdMob: Downloading synchronously from https://github.com/poingstudios/…/android-template-v4.7.0.zip` (pa iOS); zip u `game/addons/admob/downloads/` ostane na nekoliko KB, u `.godot/imported` samo font.
**Uzrok:** `game/addons/admob/android/bin` i `ios/bin` su u `.gitignore`, pa ih svjež worktree nema (glavni checkout ih ima). AdMob editor plugin (`addons/admob/internal/services/network/binary_installer.gd`) tada i u headless modu sinhrono skida binarne fajlove s GitHuba, a import čeka taj download.
**Rješenje:** ugasi samo svoj zaglavljeni Godot (proces čija komandna linija sadrži ime tvog worktreeja). Obriši `game/addons/admob/downloads/`. Kopiraj `game/addons/admob/android/bin` i `ios/bin` iz glavnog checkouta (iz njega se samo čita) i pokreni import ponovo (~5 min na opterećenom laptopu). Fajlovi su gitignore i ne ulaze u commit. Poslije importa vrati `.import` fajlove koje je import prepisao samo zbog kraja reda (`git checkout --`, u grupama od 100 zbog dužine komandne linije).
**Isto za Android export:** svjež worktree nema ni `game/android` (gitignore), a laptop nema `export_templates/4.7.stable/android_source.zip` — `android-export.ps1` padne s „No export template found … android_source.zip". Glavni checkout ima instaliran template: kopiraj `game/android/.build_version` i `game/android/build` **bez** `build/build` (1,2 GB izlaza Gradlea) i `build/.gradle` (~230 MB ostane). I export pokrene scan editora → opet vrati `.import` šum.
**Pravilo:** novi worktree dobije samo ono što je u gitu. Prije prvog importa kopiraj AdMob `bin` foldere, prije prvog Android exporta `game/android` (bez `build/build`). Import koji stoji na 0 % CPU-a s poluskinutim zipom u `downloads/` nije spor nego čeka mrežu.

## #112 — unutrašnja klasa ne vidi statičke funkcije vanjske skripte

**Datum:** 2026-12-24 (build 23 · G1 Daily Goals, `daily_goals_panel.gd`)
**Simptom:** `Parse Error: Function "goal_title()" not found in base self.` u `class _GoalRow extends Control` unutar panela, pa `Failed to compile depended scripts` za `main_menu.gd` → Home se ne učita, smoke ne može otvoriti modal (lanac `Nonexistent function 'new' in base 'GDScript'`).
**Uzrok:** GDScript (4.7) iz unutrašnje klase vidi **konstante** vanjske skripte (`W`, `BONUS_SLOT`, `preload` konstante), ali ne i njene **statičke funkcije** po imenu.
**Rješenje:** red poziva preko instance vanjske skripte koju već drži: `panel.call("goal_title", kind, t)`. (Alternativa: funkcije u zasebnu skriptu pa `preload`.)
**Pravilo:** u unutrašnjoj klasi zovi vanjske statičke funkcije kvalifikovano (instanca / `preload` skripte), nikad golim imenom. Headless smoke koji učita Home to odmah uhvati.

## #113 — ikona u `_draw` je bijeli pravougaonik (tekstura se oslobodi poslije crtanja)

**Datum:** 2026-12-25 (build 23 · G1 Daily Goals, `daily_goals_panel.gd`)
**Simptom:** na slikama modala „Daily goals" ikona zastavice (zadaci Play runs / Last 2 min) je puni bijeli pravougaonik 64×96 u disku; ikone novčića, sjemenke i cvijeta u istim redovima su ispravne. Ista zastavica u `TextureRect` ili u probi s `_draw` crta se normalno. Headless smoke to ne vidi (nema slike).
**Uzrok:** `draw_texture_rect` / `draw_texture` pamte samo RID teksture, **ne drže referencu** na `Texture2D`. Red je u `_draw` radio `var tex := load(FLAG_TEX)` — čim `_draw` završi, niko ne drži resurs, `RefCounted` se oslobodi, RID nestane i GL Compatibility crta zadanu bijelu teksturu. Ikone iz `UiPopups.icon()` rade jer ih drži njegov keš; proba je radila jer je istu teksturu držao i `TextureRect`.
**Rješenje:** statički keš u panelu (`static var _tex_cache`) — tekstura živi dok i skripta. GUT `test_kind_icons_stay_alive_after_draw` pušta lokalnu referencu i provjerava `is_instance_id_valid`.
**Pravilo:** teksturu koju crtaš u `_draw` uvijek drži negdje trajno (član, keš, `UiPopups.icon` / `UiAssets`), nikad samo lokalnu varijablu iz `load()`. Kad ikona ispadne bijela samo na slikama, prvo pitaj ko drži referencu.

## #114 — smoke vidi početnu vrijednost tweena: timer okine prije prvog koraka tweena

**Datum:** 2026-12-25 (build 23 F4, `hub_coin_count_smoke`)
**Simptom:** provjera „usred brojanja broj je između" (`await create_timer(0.12).timeout`, pa čitanje labele) povremeno vidi još stari broj, iako tween radi (u istom testu s ispisom po frejmu prolazi).
**Uzrok:** u jednom frejmu `SceneTree` prvo obradi timere, pa tek onda tweene. Kad je headless frejm dug (opterećen laptop, 0,1–0,3 s), timer od 0,12 s okine u PRVOM frejmu poslije starta — prije nego što je tween napravio ijedan korak.
**Rješenje:** vrijednost animacije se uzorkuje po frejmu (`await process_frame` u petlji do isteka, zapamti je li viđena međuvrijednost), ne jednim timerom.
**Pravilo:** timer u smokeu služi za „sačekaj da se završi", nikad za „uhvati sredinu animacije".

## #115 — testovi „sačekaj N s pa provjeri" padaju na opterećenom laptopu (ponovljivo s `--frame-delay`)

**Datum:** 2026-12-25 (build 23 (d), [[K1-ocjena-i-tehnika]])
**Simptom:** pod punim CPU-om (paralelni testovi drugih sesija, Gradle) padaju `run_hud_v2` („bush fx should clean up after ~0.7 s"), `level_path` („path should be open after 0.56 s"), `home_tab_news` (Journal brojač), `field_ready_cue` („must wiggle at least once in 6 s", trošak petlje), `season_sync` („hub pages did not load"), `run_lane_swipe` („drag during the jump and hold still: lanes [1, 2]") i `field_harvest_fast_tap` (medijan 336 ms > 320). Sami, na mirnom laptopu, prolaze. Druga sesija (G2–G4) je isti dan vidjela `home_tab_news` kako pada 3 / 3 bez ikakve izmjene.
**Uzrok:** test čeka fiksno vrijeme (`_wait(0.75)`, `create_timer(0.8)`) pa provjeri stanje u jednom trenutku. Kad frejm traje 80–200 ms, animacija od 0,56–0,7 s još nije gotova, hub se učitava 38 s umjesto 2 s, a potez „dok Pip skače" (3 uzorka po frejmu) traje duže od samog skoka (0,12 s) — test onda provjerava drugu situaciju.
**Ponavljanje bez pravog tereta:** Godot `--frame-delay <ms>` (svaki frejm spava toliko). `scripts/smoke-all.ps1 -FrameDelayMs 80` ga dodaje svakom testu. Stari testovi: 7 / 8 pada; novi: 8 / 8 prolaze (i uz 4–6 tuđih Godota u isto vrijeme).
**Rješenje** (`game/scripts/dev/smoke_wait.gd`, bez `class_name` — `const SmokeWait := preload(...)`):
- `SmokeWait.until(uslov, rok)` — čeka stanje; rok je gornja granica za spor računar, ne očekivano trajanje. Greška (stanje nikad ne dođe) i dalje pada, samo poslije roka.
- `SmokeWait.peak_until(vrijednost, kraj, rok)` — najveći broj viđen do kraja animacije (npr. letači nagrade svi krenu u istom frejmu), umjesto broja „0,3 s poslije".
- `SmokeWait.hub_page(i)` — hub je spreman kad postoji stranica i (do 90 s).
- `field_ready_cue`: „igra" cvijeta se gleda u vremenu polja (`_sway_t`), a amplituda 2–5° kroz ručno tjeranu petlju polja po 1/60 s (deterministički). Trošak petlje se mjeri do 3 kruga.
- `run_lane_swipe`: potez „dok Pip skače" šalje sve uzorke u istom frejmu (`_drag_fast`).
- `field_ready_cue`: tap na cvijet šalje pritisak i puštanje u istom frejmu. Polje broji tap samo do `TAP_MS` (650 ms po satu); pritisak držan 2 frejma je uz jedan zastoj laptopa postao „držanje" → „the tap must pick MeadowSpot_0". (Isto sad i `field_harvest_smoke._tap` — druga runda niže.)
- `field_harvest_fast_tap`: granice brzine ostaju (medijan 320, pojedinačno 650 ms), ali bez frejma u kojem je tap pao i frejma u kojem je cvijet posivio (oba zavise od računara); pojedinačna granica ne broji ni jedan najduži frejm između (zastoj).
**Zamka usput:** `field_ready_cue` je pod opterećenjem visio 15 min — polje je kasnije ponovo izgradilo cvjetove (`_on_resized`), test je zvao obrisan čvor, `SCRIPT ERROR` je zaustavio korutinu i test nikad nije pozvao `quit`. Sad test čeka da isti cvjetovi stoje ≥ 1 s, i čisto padne ako se polje ponovo izgradi.
**Pravilo:**
- U smokeu nema „sačekaj N s pa provjeri". Čekaj stanje (`SmokeWait.until`) ili broji događaj; ispiši vrijeme kad traje dugo.
- Novi ili izmijenjen smoke s animacijom pusti i s `smoke-all.ps1 -FrameDelayMs 80 -Filter <ime>`.
- A/B: stari test pod `--frame-delay` pada, novi prolazi; novi s ubačenom greškom i dalje pada.
- Smoke koji drži reference na čvorove koje igra može ponovo izgraditi: provjeri `is_instance_valid` prije poziva u petlji čekanja — `SCRIPT ERROR` u korutini ne pada, nego visi do roka.
**Druga runda (2026-12-25, isti dan, uz 8–14 tuđih Godota):** prepravljeni i testovi koje su druge sesije vidjele nestabilnim i na čistom masteru:
- `season_home_smoke`: Pip livade krene hodati (95 px/s) čim ga polje preuzme — stopala se gledaju u trenutku predaje, ne 3 frejma kasnije; veo („disk po disk", 0,54 s) se prati svaki frejm od Unlocka do kraja; prelaz se pauzira odmah poslije klika na Play (dva klika „zaključan unos" pod opterećenjem traju duže od prelaza); „prelaz prekratak" tek kad nema ni 3 frejma ni pola trajanja; hub preko `SmokeWait.hub_page`.
- `fix_tel6_smoke`: ton „lane" zvuka se čita kad zvuk krene (signal `played`) i od zvuka koji je tek krenuo (pod opterećenjem prethodni potez još svira 0,3 s kasnije — test je čitao njegov ton: „swipe left … got 1.062"); run scena se čeka po stanju; dvije granice brzine (povratak iz runa, stranice za 3 s) rastu s izmjerenom sporošću laptopa (prosječan frejm / 16,7 ms, 1–10×); zagrijavanje run / loot do 150 s (izmjereno 48–73 s).
- `boost_missing_to_camp_smoke`: „hub još čeka shake" se gleda u trenutku pritiska (4 frejma pod opterećenjem traju duže od shakea 0,32 s); sheet čeka kraj klizanja (`SheetSlide.is_running_on`) umjesto 0,5 s.
- `field_harvest_smoke`: tap je pritisak i puštanje u istom frejmu (isto kao `field_ready_cue`); let novčića se prati svaki frejm (najviše komada u zraku i šta brojači pokazuju dok lete), rast cvijeta i brojači čekaju stanje; „run" (`note_run` + `refresh_growth`) tek kad nijedan cvijet nije usred berbe — polje preskoči cvijet koji se klanja (0,8 s), pa je test pod opterećenjem padao „one run → coloured T2 bud (tier 1 grey true)". U igri run traje duže od berbe, pa to nije greška igre.
- `level_path_smoke`: hub (i poslije „runa") preko `SmokeWait.hub_page`; rokovi čekanja 15–25 s (bili 4–8 s; rok je gornja granica, ne usporava prolaz).
- Provjereno: svih 8 (5 iz ove runde + `home_tab_news`, `season_sync`, `field_ready_cue`) prolazi pod stvarnim opterećenjem, i 5 novih još i uz `-FrameDelayMs 80` (stare verzije: 3 / 5 padaju, `season_home` visi do roka); A/B s ubačenom greškom u igri — vidi [[K1-ocjena-i-tehnika]] § (d2).
- **Integracija build 23 (2026-12-25):** `journal_claim_smoke` — header coina se čeka po stanju (F4 odbrojava 0,25–0,6 s poslije zadnjeg novčića; fiksnih 1,2 s je pod teretom vidjelo 129 od 130). `fix_tel6` A/B pod istim teretom: master 37,8 s, build 23 42,1 s (run scena veća) — blokade nema. Još s „sačekaj N s": `journal_claim_smoke` ljuljanje kristala (uzorak 2,7 s pravog vremena) i `muncher_rig_smoke` („last 0.25 s should be m_thaw") — oba pala samo u punom smoke-allu, sami prolaze.
**Treća runda (2026-12-25 → 2027-01-02, grana `claude/b23-test-hardening-v3`, zadnja baza integracija `d370cae`):** pregled svih smokeova i tabela rizika — [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]]. Visoka mjesta su prepravljena u 38 smokeova (4 je integracija u međuvremenu sama ojačala, `journal_claim` / `muncher_rig` su u njoj od druge runde, `companion_picker` je otišao s Mochijem). Svaki: 2× normalno + 1× `--frame-delay 80`; novi smokeovi talasa 2 prolaze FD80 bez izmjene. Nove lekcije:
- **Dio igre ide sporije od pravog vremena** jer ograničava korak po frejmu: `SheetSlide` (najviše 1/30 s), odbrojavanje nastavka runa (0,1 s), Auto Merge (0,25 s). Tu ni široko „sačekaj N s" ne pomaže — čeka se stanje (`SheetSlide.is_running_on(panel)`, `_state`, let gotov).
- **Tajmeri `SceneTree` idu prije tweenova u istom frejmu.** „Sačekaj 0,45 s pa provjeri da je tween od 0,28 s gotov" pada čim jedan spor frejm pređe oba praga: tajmer okine, tween u tom frejmu još nije koraknuo.
- **Test vozi sat** kad provjerava prozor ili stanje usred animacije: vlasnikov `_process` ugašen, test zove `tick(1/60)` / `_process(dt)` (`muncher_rig`, `arena_session_end`, PickupFx u `run_pickups`), ili koraka tween sa `Tween.custom_step` (ljuljanje u `journal_claim`, duck u `audio`, rasipanje u `run_pickups` i `scatter_burst`, šina u `run_progress_stones`, pop u `hub_coin_count`).
- **Trajanje se mjeri u vremenu igre** (zbir delta, isto što dobija tween; `SmokeWait.until_game`), a granica gleda frejm u kojem je stanje viđeno (stiglo je između t − delta i t). Primjer: let cvjetića u `upgrade_sheet_v2` (bilo „+400 ms" pravog vremena).
- **Kratko stanje se hvata signalom:** handler spojen poslije igrinog vidi stanje u trenutku događaja (pop tačke od 0,2 s pri slijetanju leta), jer jedan spor frejm pređe cijeli pop.
- **Tap u istom frejmu, provjera odmah** za kratke znake: „Done" 0,4 s, toast, pilula „Need…", „busy".
- **Album Journala (U4):** `open_page` ne radi ništa dok sadržaj nije učitan — čekaj `loaded_season_count() > 0`, pa `current_season_id()` i `is_building()`.
- **Čekanje koje istekne ne pada samo:** poslije rebasea se preneseno čekanje spojilo bez konflikta, a uslov je i dalje tražio stanje `"owned"`, koje je U2 Looks preimenovao u `WEARING_STATE` — `until` je istekao (5 s), pa je pala provjera poslije njega s porukom „purchase toast missing“ (toast od 2 s je u međuvremenu nestao). Poslije rebasea pusti svaki preneseni smoke i čitaj prvi pad kao „možda je uslov čekanja zastario“.
- **A/B mora gađati ono što provjera stvarno mjeri:** usporen let cvjetića (`flight_slow`) test ne hvata — rezervni tajmer u igri (`flight_time + 0,3 s`) ugasi `is_flying` prije sporih komada, a test (i prije prenosa) mjeri upravo `is_flying`. Prebrz let (`flight_fast`) pada. Za ciljani A/B izaberi grešku koju provjera vidi, a ograničenje zapiši.
- **Pokretač testova:** ispis Godota ide direktno u fajl (`cmd /c … > log`), a posao se ubija (`taskkill /T`) na 50 MB ili isteku roka. `smoke-all.ps1` drži ispis u memoriji (`ReadToEndAsync`); jedan ispis od 878 MB je 31. 12. zauzeo 5,6 GB RAM-a. Alat: `docs/06-production/wip/b23-test-hardening/run_smoke.ps1` (čeka i kapiju čuvara).

## #116 — spojeno u #111

Integracija build 23 (2026-12-25): unos K1 sesije „svjež worktree: `--import` visi na AdMob downloadu, Android export nema template" je isti nalaz kao #111 (i dva unosa #109 sesija G2–G4 i E1/D3). Cijeli tekst, s dijelom o Android templateu, je u #111. Broj ostaje da stare reference vode ovamo.

## #117 — smoke traži tačno određene razloge Home tačke, a druga grana doda novi razlog

**Datum:** 2026-12-25 (integracija build 23, [[06-production/build-23/integracija|integracija]])
**Simptom:** na integracionoj grani padaju `daily_goals_smoke` („HomeNews should name only 'goals', got ["goals", "pip_gift"]“, „Home tab dot should be off (reasons ["pip_gift"])“) i `ember_fen_smoke` („fresh Ember, nothing to harvest: Home tab dot should be off (reasons ["pip_gift"])“). Na svojim granama su prolazili.
**Uzrok:** G4 (Pipov poklon) na čistom saveu poslije tutorijala daje razlog `pip_gift`. Grane G1 i E1 / D3 su pravljene od istog mastera i nisu znale za taj razlog, pa ga njihova postavka „ništa drugo na Homeu ne čeka“ ne gasi. Isto bi se desilo sa `goals` kad berba u testu slučajno završi dnevni zadatak „harvest“ (zadaci su nasumični po danu).
**Rješenje:** postavka testa gasi i Pipov poklon (`daily_gift.pip_day` / `last_seen_day` = danas, `comeback_days` = 0), a testovi koji beru ili spajaju označe današnje zadatke kao pokupljene (`ensure_daily_goals`, pa `p = t`, `c = true`, `bonus_claimed = true`). Urađeno u `daily_goals_smoke`, `ember_fen_smoke`, `meadow_trophy_smoke`.
**Pravilo:**
- Novi razlog u `HomeNews.reasons()` (ili tačka na tabu) → potraži sve smokeove koji provjeravaju tačan spisak ili „tačka ugašena“ (`grep -l "reasons\|Home tab dot" game/scripts/dev/*_smoke.gd`) i dodaj gašenje u njihovu postavku.
- Pri spajanju paralelnih grana pusti sve smokeove koji diraju Home tačku, ne samo smokeove grane koja dodaje razlog.

## #118 — model `b24_economy_sim` ugasi prepreke kad je `orm` ≤ 1 (lažnih 100 % prolaza)

**Datum:** 2026-12-25 (build 24, kalibracija blaže krive levela 15–25)
**Simptom:** u kalibraciji blaža kriva × Second wind na L22–25 daje 100 % prolaza (casual i average), a ×0,9 na istom levelu 3–7 %.
**Uzrok:** model (kao igra) ima tok prepreka samo kad je `obstacle_rate_mult` > 1 (`stream = orm > 1`), inače nema nijedne prepreke. Kalibracija je smanjivala tok množeći `orm` (3 × 0,40 × 0,8 = 0,96), pa je model isključio tok. Igra to nema: `obstacle_scale` je poseban broj u `obstacle_rows_per_sec()`, a `_obstacle_stream()` gleda samo `obstacle_rate_mult`.
**Rješenje:** `b24_level_calib.apply_assist` skalira `obstacle_chance` (isti broj redova u sekundi, `orm` ostaje 3); test `test_second_wind_stacks_and_never_turns_the_stream_off`.
**Pravilo:** kad se u modelu ili igri nešto „smanjuje množenjem“, provjeri da broj ne prelazi prag koji uključuje drugu granu koda (ovdje `> 1`). Rezultat od tačno 100 % ili 0 % u tabeli koja inače ima šum = prvo traži takav prag.

## #119 — Android plugin ne prevodi: `package androidx.core.app does not exist` uz WorkManager

**Datum:** 2026-12-25 (build 24 G5, plugin `MeadowNotify`)
**Simptom:** `android-plugins/meadow_notify/build.ps1` → `:compileReleaseJavaWithJavac FAILED`, `error: package androidx.core.app does not exist` (`NotificationCompat`, `NotificationManagerCompat`, `ActivityCompat`), iako je `androidx.work:work-runtime` u `compileOnly`.
**Uzrok:** `work-runtime` (2.7.0) objavljuje `androidx.core:core` samo kao **runtime** zavisnost (POM scope `runtime`), pa je na compile classpathu biblioteke nema. U APK-u postoji (AdMob / Godot je donose), ali javac je ne vidi.
**Rješenje:** u `build.gradle` plugina dodati i `compileOnly "androidx.core:core:1.6.0"` (najniža verzija koju work-runtime 2.7.0 traži; APK svakako dobije noviju preko Godotovog templatea). Ništa se ne pakuje u AAR — igra je dobije kroz `_get_android_dependencies` / postojeće zavisnosti.
**Pravilo:** Android plugin koji koristi klase iz tranzitivne zavisnosti navodi tu biblioteku eksplicitno kao `compileOnly` — tranzitivne runtime zavisnosti nisu na compile classpathu.
## #120 — vremenski prozor provjeren u frejmu kad je prelaz viđen: spor frejm ga izbaci iz prozora

**Datum:** 2026-12-25 (build 24 B10 „Close!“, `run_near_miss_smoke`)
**Simptom:** „Close!“ (prepreka stigne do Pipa ≤ 0,30 s poslije poteza) u smokeu nekad okine, nekad ne — isti raspored, razlika samo u opterećenju laptopa (0,8 GB slobodnog RAM-a, run 80 s umjesto 50 s).
**Uzrok:** provjera je uzimala vrijeme frejma u kojem je prepreka viđena PREKO linije. Pri sporom frejmu (0,1 s) prepreka preskoči liniju za cijeli frejm, pa „trenutak dodira“ ispadne do 0,1 s kasnije od stvarnog — van prozora. Na telefonu (16 ms) se rijetko vidi, ali pravilo je isto: odluka zavisi od brzine frejma.
**Rješenje:** tačan trenutak prelaza = vrijeme frejma − prebačaj / brzina (`over / scroll_speed`), pa se taj trenutak poredi s prozorom (`run_controller._check_close`).
**Pravilo:** kad pravilo glasi „u roku od X s“, računaj trenutak događaja interpolacijom, ne vrijeme frejma u kojem si ga primijetio. Uz to: smoke ne pokreći ispod 1 GB slobodnog RAM-a (pravilo roja) — spori frejmovi kriju i ovakve greške.

## #121 — natpis u FlyLayeru ispod letećih komada: ScatterBurst ima z 40

**Datum:** 2026-12-25 (build 24 B1 „Golden bush!“, slike `run_bonus_capture`)
**Simptom:** na slici popa zlatnog grma coini i cvijet koji lete u čipove prekriju natpis „Golden bush!“ (sakriju „G“), iako je `RunBonusFx` dodat u `FlyLayer` POSLIJE `bush_fx` / `scatter_fx`. Smoke (pozicije, broj naljepnica) to ne vidi.
**Uzrok:** `ScatterBurst` u `_init` postavlja `z_index = 40`, pa se njegovi komadi crtaju iznad svih braće sa z 0, bez obzira na redoslijed djece. Isto važi i unutar `RunBonusFx`: iskrice, kao kasnija djeca, padaju preko natpisa.
**Rješenje:** `RunBonusFx.FX_Z = 45` (iznad letača), naljepnice relativni `z_index = 1` (iznad svojih iskrica). Smoke provjerava `fx.z_index > scatter.z_index` (mutacija z 30 → pada).
**Pravilo:** novi sloj efekata u `FlyLayer` — prvo pogledaj `z_index` braće (`grep z_index`), redoslijed djece nije dovoljan. Raspored teksta naspram efekata provjeri na slici, ne samo smokeom.

## #122 — Nibbs pojede sjemenku iz prsta igrača

**Datum:** 2026-12-25 (build 24 · Arena, Q11 iz [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 0.2; integracija build 24: bivši #110)
**Simptom:** Nibbs krene jesti sjemenku, igrač je uhvati prstom (ima 0,5 s) i odvuče. Sjemenka ipak nestane iz ruke kad jelo istekne. Isto kad igrač drži jedinu preostalu sjemenku: Nibbs dođe do prsta i pojede je.
**Uzrok:** pravilo „sjemenka u prstu nije hrana“ je postojalo samo pri **izboru** mete (`_get_edible_chips_for_pest`). Jelo (`EATING`) je tajmer koji je tekao dalje bez provjere prsta, a `_pest_eat_chip` je brisao sjemenku bez obzira na to gdje je. Lov je zadržavao staru metu kad je bila jedina hrana, pa je Nibbs počinjao jesti i sjemenku u ruci. Testovi su provjeravali samo da Nibbs ne **bira** sjemenku u prstu, ne i šta se dešava kad je prst uhvati usred jela.
**Rješenje:**
- `ArenaPest.tick` u `EATING`: meta u prstu → `_rescue_target` (jelo staje u istom frejmu, sjemenka ostaje igraču).
- `_tick_hunting`: do mete u prstu Nibbs dođe, ali ne počinje jelo dok je igrač ne pusti.
- Zaštita u dubinu: `MergeArenaController._pest_eat_chip` odbije sjemenku u prstu.
- GUT `test_pest_rescue` (pada na starom kodu: 2 od 3), `arena_pest_rescue_smoke` s pravim dodirom.
**Pravilo:** pravilo „ovo igrač drži“ mora vrijediti za cijelo trajanje radnje (jelo, let, animaciju), ne samo u trenutku izbora mete. Test hvata prst koji stigne **usred** radnje.

## #123 — smoke u Areni: stanje se promijeni samo od sebe, a hub ne mijenja stranicu

**Datum:** 2026-12-25 (build 24 E3, `weekly_seed_smoke`; integracija build 24: bivši #119)
**Simptom:** smoke pripremi vreću i otključane vrste, ode u Arenu i spoji dvije sjemenke prstom, ali spoj ne da očekivani rezultat; `seed_unlock_index` padne s 5 na 4, a vreća ima druge sjemenke. Poslije runde `go_to_page(MAIN)` ne radi ništa: hub ostane na Areni, pa provjere Homea vide staro stanje.
**Uzrok:** (1) u debug buildu prva posjeta Areni pokrene `GameState.debug.try_apply_leftover_test_bag` (probna vreća: unlock 4 i nova vreća) i pregazi stanje koje je smoke pripremio. (2) Runda u Areni zaključa tabove huba (`set_nav_locked(true)`) dok ima sjemenki na polju; smoke koji obriše polje mimo kontrolera ne prođe kroz kraj runde, pa navigacija ostane zaključana i `go_to_page` se tiho ignoriše.
**Rješenje:** smoke prije Arene postavi `_gs.set("_debug_leftover_bag_applied", true)` i sačeka `get_auto_merge() != null` (+4 frejma); poslije ručnog čišćenja polja isprazni vreću i pozove `_hub.call("set_nav_locked", false)`, pa provjeri `current_page_index`.
**Pravilo:** smoke koji ide u Arenu gasi probnu vreću i otključava navigaciju kad sam čisti polje; poslije `go_to_page` uvijek provjeri da je stranica stvarno promijenjena.

## #124 — smoke: potez prstom zadan u pikselima prozora, a ne igre

**Datum:** 2026-12-25 (build 24, `journal_detail_smoke`, detalj cvijeta u Journalu)
**Simptom:** „kratko povlačenje (90 px) treba vratiti sheet“ pada: sheet se zatvori, iako je prag 160 px.
**Uzrok:** smoke je tačku pretvorio u koordinate prozora (`root.get_final_transform() * p`), pa toj tački dodao `Vector2(0, 90)`. Headless prozor nije 1080 širok, pa je 90 px prozora oko 180 px igre (> 160).
**Rješenje:** i početak i kraj poteza računaju se u koordinatama igre (kanvas), pa se oba pretvore u prozor (`_screen(c0)`, `_screen(c0 + Vector2(0, 90))`).
**Pravilo:** u smokeu s pravim dodirom svaka udaljenost (prag povlačenja, swipe) zadaje se u px igre i tek onda pretvara u prozor; nikad ne dodaji pomak tački koja je već u koordinatama prozora.

## #125 — smoke provjerava položaj N frejmova poslije početka hoda

**Datum:** 2026-12-25 (build 24, `season_home_smoke` „meadow Pip should land on the home feet“, pada povremeno i na masteru)
**Simptom:** pod opterećenjem (više Godot procesa) Pip je 2–3 px od kućnih stopala; tolerancija je 1,5 px. Sam test često prođe.
**Uzrok:** Pip krene u šetnju u istom frejmu u kojem završi prelaz, a smoke gleda položaj tek poslije 3 frejma. Koliko je odmakao zavisi od trajanja frejma (pod opterećenjem ~50 ms) i od nasumičnog cilja šetnje (duži put = brže na početku).
**Rješenje:** provjera „sletio na kućna stopala“ gleda početak puta kojim je krenuo (`pip_walk_path()[0]`), ne trenutni položaj.
**Pravilo:** ne provjeravaj položaj stvari koja se već kreće (tween, hod) poslije čekanja frejmova; provjeri tačku iz koje je krenula ili je zaustavi prije provjere.

## #126 — Shop u hubu pravi atlas svakog Pip skina iz Looksa već na Homeu

**Datum:** 2026-12-25 (build 24 · kozmetika 2, `home_tab_news_smoke`, `cosmetics_2_bench` MM_PART=hub)
**Simptom:** s 5 novih Pip skinova `home_tab_news_smoke` padne na „Journal: a ★3 reward waiting should show the counter" (baza prolazi). Bench huba: na Homeu, prije ulaska u Shop, 9 atlasa = 48 MB (baza 4 = 20 MB), teksture 98 MB umjesto 60.
**Uzrok:** hub gradi Shop dok je igrač na Homeu, a `ItemPreview` s `async_atlas` je atlas tražio odmah u `configure`, za svaku karticu. Atlas se rasterizuje na pomoćnoj niti, ali se završava na glavnoj (tekstura, a poslije 1,2 s cijela rasterizacija). Zato na startu huba ima više frejmova od ~300 ms, a jedan padne u smokeov fiksni prozor od 1,3 s. Uz to je pakovanje „samo zadnji red" dalo Frostu 1060 px i Gardeneru 1096 px, pa 1024 × 2048 (8 MB) umjesto 1024 × 1024.
**Rješenje:** async pregled traži atlas tek kad je kartica vertikalno blizu vidljivog dijela skrola (pola ekrana unaprijed; prva provjera poslije 8 frejmova, kad se raspored slegne). Na Homeu 6 atlasa = 28 MB, ostali pri skrolu kroz Looks. Pakovanje atlasa „prvi red u koji stane" (FFDH): Frost 990, Gardener 1022 px. Smoke čeka brojač do 3 s, kao `_expect_dot`.
**Pravilo:** svaki novi skin = još jedan atlas (4 MB, a 8 MB ako pređe 1024 px). Poslije novog skina pogledaj `BENCH MEM` u `cosmetics_2_bench` (MM_PART=hub). Smoke koji provjerava periodično osvježavanje čeka uslov s rokom, ne fiksno N s.

## #127 — dvije grane stave nešto ispod imena sezone: tagline preko vijenca pune livade

**Datum:** 2026-12-25 (integracija build 24, [[06-production/build-24/integracija|integracija]])
**Simptom:** na Home polju pune livade drugi red taglinea („pastures") i dio prvog stoje preko lišća vijenca s „Claim 300". Svaka grana za sebe je bila u redu; smokeovi i provjera preklapanja na integraciji nisu ništa javili.
**Uzrok:** vijenac (build 23 · D3) stoji na fiksnoj visini `MEADOW_TROPHY_TOP` (104) odmah ispod imena. Tagline (build 24 · § 8.6) je ubačen baš tu, između imena i vijenca, u drugom sloju (`SeasonStage.travel_layer`, a vijenac je u `top_chrome` Homea). Provjera preklapanja je gledala samo dugmad Homea, ne tekst.
**Rješenje:** `SeasonStage.tagline_bottom_in(space, sid)` vrati donju ivicu taglinea (i dok je skriven), a `main_menu._refresh_meadow_trophy` spusti vijenac 10 px ispod nje. `meadow_trophy_smoke` provjerava i da vijenac ne dira tagline, Goals ni „This week"; `build24_home_capture` ima tagline u provjeri preklapanja. A/B: smoke na starom `main_menu.gd` pada.
**Pravilo:**
- Element ispod drugog elementa se postavlja **od njegove donje ivice**, ne fiksnom konstantom — posebno kad su u različitim slojevima.
- Pri integraciji u provjeru preklapanja uvrsti i tekst (naslovi, tagline, oznake), ne samo dugmad; kontrola koja crta preko cijele stranice (npr. `HomeV3Marks`) nije za to — uzmi stvarni čvor teksta.

## #230 — stari save: sanduk otvoren prije ažuriranja pokaže „svih 7 dana uzeto“

**Datum:** 2026-12-25 (pregled koda build 23, [[06-production/build-23/pregled-koda|pregled-koda]]; integracija sljedećeg builda: bivši #130)
**Simptom:** igrač otvori dnevni sanduk u buildu 22, isti dan ažurira na build 23 i tapne pločicu Gift. Prozor kaže „Tomorrow: Day 1“, a traka niza pokazuje svih 7 dana uzetih, iako je uzeo samo jedan poklon.
**Uzrok:** stari save nema ključ `daily_gift`, pa `DailyGiftDomain.apply_from_save` ostavi `step = 0` i `last_claim_day` = dan starog sanduka. `GameState.daily_gift_day()` za „danas uzeto“ vraća `posmod(step − 1, 7) + 1` = 7. Korak 0 s današnjim claimom izgleda isto kao „upravo uzet 7. dan“.
**Rješenje:** stari sanduk (75 C + 5, isto kao dan 1) se računa kao dan 1 niza. Kad ključa nema, a postoji dan starog sanduka, `step = 1`, pa je sljedeći poklon dan 2. Bez ijednog otvorenog sanduka niz i dalje kreće od dana 1. Testovi su `test_old_save_chest_counts_as_day_one` i `test_old_save_opened_today_shows_day_one_taken` (`test_daily_gift.gd`).
**Pravilo:** kad novi brojač (niz, korak) nastaje iz starog polja savea, provjeri prikaz za stari save na dan ažuriranja. Stanje „0 + datum danas“ mora značiti isto što bi značilo u novoj verziji.

## #231 — poslije ponoći (ili noći u pozadini) tap na Gift kaže „Tomorrow“ umjesto da da poklon

**Datum:** 2026-12-26 (pregled koda build 23, [[06-production/build-23/pregled-koda|pregled-koda]]; integracija sljedećeg builda: bivši #131)
**Simptom:** igrač uzme dnevni sanduk, ostavi igru u pozadini preko noći i ujutro se vrati na isto polje. Home tab ima tačku, a pločica Gift nema. Tap na Gift pokaže „Tomorrow: Day N+1“, a traka označi današnji dan kao uzet. Poklon se može uzeti tek poslije promjene stranice.
**Uzrok:** `main_menu._chest_ui_state` se računa samo kod promjene stranice, polja ili claima (`_refresh_chest_card`). Ništa ga ne osvježi u ponoć ni kad se aplikacija vrati iz pozadine, a tap je vjerovao starom stanju `CLAIMED`. Staro stanje postoji od ranije, ali build 23 je tom stanju dodao pogrešan dan niza i traku.
**Rješenje:** `_on_daily_chest_pressed` prvo pozove `_refresh_chest_card()`, a `main_menu._notification(NOTIFICATION_APPLICATION_RESUMED)` osvježi pločicu (tačka). Test je dio „new day“ u `daily_gift_smoke`.
**Pravilo:** stanje dugmeta koje zavisi od dana provjeri u trenutku tapa i pri povratku iz pozadine (`NOTIFICATION_APPLICATION_RESUMED`), ne samo pri crtanju ekrana.

## #232 — Android Back dok je otvoren prozor na polju zatvori polje, a prozor ostane

**Datum:** 2026-12-26 (pregled koda build 23; integracija sljedećeg builda: bivši #132)
**Simptom:** na polju sezone otvoren je prozor „Daily goals“ (ili prozor poklona). Back zatvori polje ispod njega, a prozor ostane preko kartica sezona.
**Uzrok:** `season_stage._try_close_field_on_back` ima izuzetke za Ormar i popup Level Patha, ali ne i za `PopupModal`. `_apply_mode_layout(false)` sakrije pločicu Goals, ali ne zatvori modal.
**Rješenje:** `_close_modal_on_back()`: ako je otvoren `PopupModal`, Back zatvori onaj koji se zatvara tapom van (`dismiss_on_scrim`), a prozor koji traži odluku ostaje. Polje se tada ne dira. Test je Back u koraku zatvaranja `daily_goals_smoke`.
**Pravilo:** novi prozor ili sheet na ekranu koji sluša Back → provjeri šta Back radi dok je on otvoren.

## #233 — „Welcome back!“ prebriše otvoren prozor poklona

**Datum:** 2026-12-26 (pregled koda build 23; integracija sljedećeg builda: bivši #133)
**Simptom:** Pip preda poklon za povratak, a igrač u narednih 0,6 s tapne Gift. Prozor dnevnog poklona se otvori, pa ga „Welcome back!“ odmah prebriše (isti prozor dobije novi sadržaj). Ako u tih 0,6 s igrač tapne Play, u logu se javi greška da je `await` nastavljen na oslobođenom meniju.
**Uzrok:** `_on_pip_gift_given` je čekao `await create_timer(0.6)` pa pozvao `show_pip_welcome`, a ta funkcija koristi isti `reward_overlay` i briše mu sadržaj. Nije gledao da li je prozor već otvoren.
**Rješenje:** tajmer je spojen na `_show_pip_welcome_when_free` (`CONNECT_ONE_SHOT`, bez `await`, pa veza nestane s menijem). Ako je otvoren prozor poklona ili Daily goals, čeka njegov `closed`. Ako se sanduk upravo otvara, pokuša ponovo za 0,3 s. Test je `_part_comeback_waits` u `daily_gift_smoke`.
**Pravilo:** odgođen prozor ne smije dijeliti `PopupModal` s prozorom koji igrač može otvoriti u međuvremenu, ili mora čekati da se taj prozor zatvori. Za odgođen poziv na `Control` koristi tajmer s `connect`, a ne `await` (čvor može biti oslobođen).

## #234 — vijenac ostane nevidljiv kad se u toku njegovog ulaza otvori druga sezona

**Datum:** 2026-12-26 (pregled koda build 23; integracija sljedećeg builda: bivši #134)
**Simptom:** vijenac pune livade čeka ulaz (prvo izraste cvijeće, do ~2,6 s), a igrač u tom roku otvori polje druge sezone s punom livadom. Vijenac te sezone je nevidljiv do kraja sesije, ali tačke na Homeu i kartici gore.
**Uzrok:** `prepare_pop()` postavi alpha 0. Stari ulaz odustane jer je sezona druga, a `MeadowTrophyBadge.setup()` za novu sezonu ne vrati alpha. Novi ulaz se ne pokrene ako je sezona već bila „predstavljena“ ili je nagrada uzeta.
**Rješenje:** `setup()` s drugom sezonom pozove `_kill_fx()` (alpha 1, skala 1). Test je `test_badge_shows_again_when_the_season_changes_during_its_pop` (`test_meadow_trophy.gd`).
**Pravilo:** čvor koji se dijeli između više sadržaja (sezona) mora vratiti stanje animacije kad mu se sadržaj promijeni.

## #128 — popis glyph keša sabira svaku varijaciju fonta: 203 MB umjesto 17 MB

**Datum:** 2026-12-27 (build 24, `startup_memory_bench.gd` `MM_TEX=1`, [[05-technical/optimizacija-memorija-start-paket|optimizacija-memorija-start-paket]])
**Simptom:** bench javlja glyph keš Nunita od 203–257 MB i 321 teksturu, više od cijele memorije tekstura koju javlja renderer (93–117 MB). Na tome je zasnovana hipoteza „font je glavni trošak memorije".
**Uzrok:** `UiStage.font()` pravi `FontVariation` za svaku kombinaciju težine i razmaka. Varijacije iste težine su „povezane" (`FontFile.find_variation`) i **dijele iste slike glifova**; bench je za svaki od 28 keševa sabirao `Image.get_data_size()` svih tekstura, pa je istu sliku brojao do 7 puta.
**Rješenje:** popis broji svaku sliku jednom (`img.get_instance_id()`), grupiše keševe po (koordinate, embolden, transform, face) i ispisuje i broj bez dedupa radi poređenja. Stvarno: 31–32 teksture, 16,6–18,6 MB sirovo (~22–25 MB u brojaču renderera).
**Pravilo:** zbir iz popisa resursa uvijek uporedi s brojem koji javlja renderer (`Performance.RENDER_TEXTURE_MEM_USED`); ako je popis veći od cjeline, broji se nešto dvaput — dedup po `get_instance_id()` / RID prije zaključka.

## #129 — vremena mjerena na opterećenom laptopu ne govore ništa sama za sebe

**Datum:** 2026-12-27 (build 24, start igre, `run_bench.ps1 -Game`)
**Simptom:** „engine + autoloadi" traju 44–130 s, a cold start cilj je < 3 s; isti start dva puta zaredom daje 11,3 i 14,3 s do prvog frejma huba. CPU vrijeme procesa u `run_bench.ps1` je bilo 0.
**Uzrok:** 9–14 drugih Godot procesa + Gradle drže CPU na 100 %. Prazan Godot projekat u istom satu treba 109–176 s do prvog frejma — razlika je okruženje, ne igra. `Get-Process` je čitao `_console.exe` omotač, ne pravi Godot proces (dijete omotača).
**Rješenje:** vremena se porede samo **A/B naizmjenično** (A1 B1 A2 B2 A3 B3) u istom satu, uz prosječno opterećenje laptopa i CPU vrijeme pravog procesa (`Win32_Process` → `ParentProcessId` omotača). Izmjena se prihvata kad je svaki B bolji od svakog A i ukupni CPU nije veći.
**Pravilo:** uz svako vrijeme zapiši CPU laptopa i CPU vrijeme procesa; apsolutno vrijeme s opterećenog laptopa ne upoređuj s ciljem ni s ranijim mjerenjem. Zaustavljanje bencha s `MM_STOP=init` uz `--benchmark` je visilo (451 s CPU) — ne koristi tu kombinaciju. Skripta koja čeka Godot s rokom mora ga **ugasiti** kad rok istekne (`run_bench.ps1` je samo prestajao čekati, pa je zaglavljeni bench vrtio CPU 2,5 h i sam pravio dio opterećenja); poslije mjerenja provjeri da nijedan tvoj Godot proces nije ostao (`Win32_Process`, putanja worktreea u komandnoj liniji).

## #130 — PowerShell: `$shots` pregazi parametar `[switch]$Shots`

**Datum:** 2026-12-27 (`scripts/package-analysis/run_bench.ps1`, prenesen s `claude/package-perf`)
**Simptom:** `run_bench.ps1 -Shots` pada odmah: `Cannot convert value "System.String" to type "System.Management.Automation.SwitchParameter"`.
**Uzrok:** imena varijabli u PowerShellu ne razlikuju velika i mala slova; `$shots = Join-Path …` je dodjela istom `$Shots` parametru tipa switch.
**Rješenje:** folder slika je `$shotDir`.
**Pravilo:** u PowerShell skripti nijedna lokalna varijabla ne smije imati ime parametra (ni s drugim velikim / malim slovima).

## #131 — `RenderingServer.texture_debug_usage()` ne postoji u GDScriptu (4.7)

**Datum:** 2026-12-27 (build 24, `startup_memory_bench.gd`, pokušaj tačnog popisa GPU tekstura)
**Simptom:** skripta se ne parsira: „Static function "texture_debug_usage()" not found in base RenderingServer", pa se bench uopšte ne pokrene.
**Uzrok:** metoda postoji u C++ (`RenderingServer::texture_debug_usage`), ali u Godotu 4.7 nije izložena skriptama.
**Rješenje:** poziv je iza `ClassDB.class_has_method("RenderingServer", "texture_debug_usage")` i ide preko `RenderingServer.call(...)`; na 4.7 se preskoči, popis tekstura ostaje „stablo + statički kešovi".
**Pravilo:** API koji nije u dokumentaciji klase za verziju projekta zovi samo preko `ClassDB` provjere i `call()` — direktan poziv obori parsiranje cijele skripte.

## #133 — bench popis tekstura sam diže vrh static memorije; „vrh pri ulasku u run" nije postojao

**Datum:** 2026-12-27 (build 24, `startup_memory_bench.gd` `MM_TEX=1`, [[05-technical/optimizacija-memorija-start-paket|optimizacija-memorija-start-paket]] § 8 U1)
**Simptom:** bench javlja vrh static memorije 204,6 MB (1080 × 1920) / 209,7 MB (1080 × 2400) „u fazi runa", a na Homeu 181–184. Zaključak je bio: vrh je trenutak kad su hub i run oba živi, pa je predložena odluka U1 (osloboditi hub prije runa, procjena −45 do −55 MB vrha).
**Uzrok:** vrh je napravio **sam popis** (`_tex_census` poslije reda „MEM home"): prolaz kroz ~3 000 čvorova, njihova svojstva i resurse privremeno zauzme ~26 MB (koji dio popisa tačno, nije izdvajano). Tačke `TRANS` pokazuju da je vrh već 209,7 kod `hub_freed`, prije runa. Bez `MM_TEX` vrh ostaje vrh iz boota (183,6 MB), a run ga ne pređe. Pravom putanjom igre (`hub_run_transition_bench.gd`, `SceneRouter`): run se instancira dok je hub živ (+0,3 MB), Godot obriše hub **prije** `_ready` runa, a run sam dodaje +3–6 MB tek poslije toga. Static u prelazu ostaje na nivou Homea.
**Rješenje:** U1 nije napravljen (ne štedi ništa, a snimak ekrana za prelaz bi dodao ~10 MB). Vrh se čita samo iz mjerenja bez `MM_TEX`; `TRANS` tačke oko prelaza ostaju u benchu.
**Pravilo:** alat za popis memorije mijenja memoriju koju mjeri. Vrh (`get_static_memory_peak_usage`) uzimaj iz prolaza **bez** popisa, a popis koristi samo za raspodjelu. Prije prijedloga koji se oslanja na „vrh u trenutku X" izmjeri baš taj trenutak (tačke prije / poslije), ne fazu oko njega.

## #140 — glyph keš postoji dvaput na telefonu koji nije širok 1080 px, a popis vidi samo jedan

**Datum:** 2026-12-27 (build 24, bench `MM_PHONE=1440x3200` / `720x1600`)
**Simptom:** na 1440 × 3200 static je +29 do +41 MB veći nego na 1080 × 2400 (Home 186–190 MB umjesto 157), a popis fonta (`get_size_cache_list` + `get_texture_image`) javlja isti keš (31–32 teksture, 16,6–18,6 MB) na sve tri veličine ekrana. Na 720 × 1600 teksture su manje (−17 MB), a static je opet +5 do +9 MB veći.
**Uzrok:** od Godota 4.5 keš fonta ima unose po oversamplingu viewporta. Na ekranu širine W (logička širina 1080) tekst se crta u veličini × W/1080, u posebnom kešu: proba je pokazala da veličina 32 na 1440 px dobije i unos 42 px s `viewport_oversampling` 1,328 i teksturu 1 MB umjesto 256 KB. Keš na 1,0 ostaje, jer ga koristi raspored teksta (minimalna veličina, oblikovanje). CPU kopija oba keša je u static memoriji, na GPU ide samo onaj koji se crta. `get_size_cache_list` vraća samo unose na 1,0; `TextServer.font_get_size_cache_info(rid)` vidi oba, ali `FontFile.get_rids()` daje RID samo osnovnog keša, ne svake varijacije.
**Rješenje:** ništa nije mijenjano u igri. Uzrok je zapisan, a brojevi po veličini ekrana su u izvještaju § 3.6. Popis po oversamplingu je izbačen iz bencha, jer je pokazivao 0 MB. **Riješeno 2026-12-28 u #142** (keš na 1,0 nije potreban za raspored — raspored ga puni slikama, a briše se svakih 10 s).
**Pravilo:** memoriju fonta mjeri na pravoj širini ekrana (bench `MM_PHONE`), ne samo na 1080. Na Godotu 4.5+ jedan font na telefonu od 1440 px košta otprilike 1 + 1,78 puta keš na 1080 px u RAM-u.

## #141 — napušten posao atlasa na niti drži svoju sliku do izlaska iz igre (~16 MB static)

**Datum:** 2026-12-27 (build 24, `UiPip._raster_on_main`, [[05-technical/optimizacija-memorija-start-paket|optimizacija-memorija-start-paket]] § 3.3)
**Simptom:** static memorija na Homeu je ~16 MB veća nego što atlasi i čvorovi objašnjavaju i ne pada do kraja igre; u D4 A/B se činilo da „mali RAM" štedi −20 MB static, a teksture i čvorovi na Journalu su bili isti u oba načina. Bench red `ATLAS home`: 4 od 7 atlasa crtana na glavnom threadu, „napušteno 4 (završeno 4)".
**Uzrok:** kad posao na niti traje duže od `ATLAS_WAIT_MSEC` (1,2 s — na opterećenom laptopu skoro uvijek u bootu huba, na Androidu kad ThorVG stoji), `_raster_on_main` nacrta atlas na glavnom threadu i doda posao u `_abandoned_tasks`. Posao završi kasnije i upiše sliku (1024² RGBA, ~4 MB) u svoj `job` rječnik, a `WorkerThreadPool` drži callable posla (i preko njega `job` i sliku) **dok ga neko ne sačeka** — a čekao ga je samo `_drain_jobs` pri izlasku.
**Rješenje:** `UiPip._reap_abandoned()`: dok ima napuštenih poslova, svaki frejm (`process_frame`) sačeka svaki koji je završio (završen posao se sačeka odmah, bez blokiranja) i izbaci ga iz liste; posao koji još radi ostaje za `_drain_jobs`. A/B 3 + 3 (720 × 1600): Home static 162,0 → 146,0 MB, run 146,5 → 130,4, Arena 166,4 → 149,6; teksture, čvorovi i izgled isti. Test `test_ui_pip_abandoned_jobs.gd`, commit `49cbc5a`.
**Pravilo:** posao u `WorkerThreadPool` koji „pustiš" i dalje drži sve što njegov callable hvata dok ga ne sačekaš (`wait_for_task_completion`). Napušten posao čisti čim završi, ne tek pri izlasku. Kad static ne objašnjavaju teksture i čvorovi, prebroj napuštene poslove.

## #142 — raspored teksta puni keš fonta na 1,0 slikama glifova koje se na ekranu ≠ 1080 px nikad ne crtaju (−29 do −32 MB static)

**Datum:** 2026-12-28 (build 24, `GlyphCacheTrim`, [[05-technical/optimizacija-memorija-start-paket|optimizacija-memorija-start-paket]] § 3.6; nastavak #140)
**Simptom:** na 1440 × 3200 i 720 × 1600 static je veći nego na 1080 × 2400 iako se crta isti tekst (Home 174 / 147 prema 141 MB). Na 720 px je to suprotno očekivanju, jer se tamo crta manji keš.
**Uzrok:** raspored teksta (oblikovanje u `Label` / `TextLine` / `TextParagraph`, minimalna veličina) traži svaki glif u kešu fonta na veličini fonta i oversamplingu **1,0** — i pri tome ga rasterizuje (slika u kešu, CPU kopija u static memoriji). Crtanje traži glif u drugom unosu, u oversamplingu viewporta (širina / 1080). Proba (`font_size 32`, 1440 px): samo raspored (`TextLine`, `get_minimum_size`, bez crtanja) napravi unos 32 px sa slikom od 256 KB; crtanje doda unos 42 px (`viewport_oversampling` 1,328). Na 1080 px su to isti unos. `FontFile.oversampling = 1,333` ne pomaže (oba unosa ostaju). `get_size_cache_list` vraća baš unose na 1,0 (bez oversamplinga viewporta).
**Rješenje:** `GlyphCacheTrim` (`scripts/visual/glyph_cache_trim.gd`; tajmer pod `SceneRouter`-om, svakih 10 s): kad je |oversampling − 1| > 0,01, `remove_size_cache` za svaki unos iz `get_size_cache_list` (Nunito + zadani font teme). Na 1080 px ne radi ništa. Crtanje ostaje isto, jer ide iz svog keša: `glyph_trim_pixel_check.gd` na 3 veličine × 6 ekrana pokazuje 0 različitih piksela. Raspored ponovo napravi samo glifove teksta koji se ponovo rasporedi, s istim mjerama (GUT `test_glyph_cache_trim.gd`). A/B 3 + 3 u ustaljenom stanju: 1440 px Home 174,1 → 145,0, run 165–168 → 133–137, Arena 182–187 → 150–154 MB; 720 px Home 146,7 → 117,6, run 134–135 → 103, Arena 151–153 → 119–120 MB; 1080 px isto. Cijena: povratak na hub poslije runa ponovo rasterizuje glifove huba na 1,0. Gradnja huba traje +70–110 ms CPU (+5–8 %), u benchu `arena_in` najgori frejm je +10–40 ms (laptop 100 % CPU). U mirovanju trzaja nema.
**Pravilo:** memorija fonta na telefonu = keš za raspored (uvijek 1,0) + keš za crtanje (oversampling ekrana); na 1080 px je to jedan keš. Keš na 1,0 se smije brisati cijelim unosima kad se iz njega ne crta. Ne briši samo slike (#144). U headless testovima je oversampling korijena 0,033 (prozor 64 px), pa brisanje radi i u svim headless smokeovima i GUT-u. `Timer.autostart` se vrati na `false` kad tajmer krene — u testu provjeri `is_stopped()`.

## #143 — A/B periodičnog posla: dug prvi frejm huba poravna tajmer, pa bench uvijek mjeri prije brisanja

**Datum:** 2026-12-28 (build 24, `startup_memory_bench.gd`, A/B za #142)
**Simptom:** prvi A/B brisanja keša (#142) je pokazao Home static isti s brisanjem i bez njega (1440 px: 173,9 / 173,9 MB; 720 px: 146,2 / 146,2), s istim kešom na 1,0 (16,6 MB), a run −31 MB. Izgledalo je kao „brisanje na Homeu ne radi" ili „Home ga odmah ponovo napuni".
**Uzrok:** tajmer od 10 s počinje u `_ready` autoloada. Prvi frejm huba traje ~10 s (instanciranje, pod opterećenjem), pa tajmer okine na kraju tog frejma i sljedeći put ~10 s kasnije. To je svaki put malo poslije reda „MEM home" (hub smiren za ~14 s, pa 6 s mjerenja). Dug frejm poravna fazu tajmera, pa je ishod u svim prolazima isti. Proba bez tajmera (ručno brisanje na smirenom hubu): Home 173,1 → 156,4 MB i ostaje tako 12 s; Shop, Camp i Arena isto, ništa se ne vrati.
**Rješenje:** bench `MM_IDLE=11`: Home i Arena još 11 s mirno prije mjerenja, u obje varijante (ustaljeno stanje). Red `GLYPH` u benchu pokazuje koliko je unosa na 1,0 ostalo u trenutku mjerenja.
**Pravilo:** kad A/B mjeri posao koji ide periodično, uz broj zapiši stanje tog posla u trenutku mjerenja (ovdje red `GLYPH`), ili prije mjerenja čekaj barem jedan period u obje varijante. Isti broj u A i B ne znači „nema efekta" dok nije provjereno da se posao uopšte desio.

## #144 — `clear_textures` na kešu fonta: raspored ponovo pravi slike, a crtanje iz takvog keša daje pokvaren tekst

**Datum:** 2026-12-28 (build 24, proba za #142)
**Simptom:** ideja za jeftinije brisanje: zadržati mjere glifova (da raspored ništa ne rasterizuje ponovo), a obrisati samo slike (`FontFile.clear_textures(cache, size)`). Proba na 1440 px: poslije `clear_textures` novi raspored traje 11,3 ms (toplo 2,6, poslije `remove_size_cache` 21,4), a slike se vrate (8 tekstura). Kad se oversampling vrati na 1,0 (sklopivi telefon, promjena širine prozora), tekst se crta iz unosa bez slika: **203 987 pogrešnih piksela**, bez greške u logu. Poslije `remove_size_cache` je slika ista kao referenca (0).
**Uzrok:** glif ostaje u mapi unosa s indeksom teksture koja više ne postoji, ili je ponovo zauzeta novim glifom. Crtanje to ne provjerava i ne crta ga ponovo; raspored dio glifova ipak rasterizuje ponovo.
**Rješenje:** `GlyphCacheTrim` briše samo cijele unose (`remove_size_cache`); `clear_textures` se ne koristi.
**Pravilo:** keš fonta briši cijelim unosima (`remove_size_cache` / `clear_size_cache`), nikad samo slike (`clear_textures` / `remove_texture`). Ako se oversampling promijeni, unos na 1,0 postaje keš za crtanje.

## #195 — brisanje keša na 1,0 vraća trošak u gradnju huba poslije runa; loot ekran ga može platiti unaprijed

**Datum:** 2026-12-28 (build 24, `GlyphCacheTrim` predgrijavanje, [[05-technical/optimizacija-memorija-start-paket|optimizacija-memorija-start-paket]] § 3.6.2; nastavak #142)
**Simptom:** s brisanjem keša na 1,0 (#142) povratak u hub poslije runa je sporiji: `add_child` + prvih 11 frejmova +82 do +98 ms (720 px) i +50 do +53 ms (1440 px), najgori od tih frejmova +17 do +41 ms (A/B u istom procesu, `hub_loot_prewarm_bench.gd`).
**Uzrok:** brisanje tokom runa (svakih 10 s) ukloni i glifove huba na 1,0. Hub se poslije runa gradi iznova, a raspored ih rasterizuje ponovo, u najtežim frejmovima gradnje.
**Rješenje:** `GlyphCacheTrim` pamti glifove keša na 1,0 dok je hub na ekranu (pri brisanju) i kad hub izlazi (`MetaHub._exit_tree`). Loot ekran (`_ready` → `prewarm_for(self)`) ih poslije 0,5 s rasterizuje ponovo (`FontFile.render_glyph`), 1,5 ms po frejmu; prvi radni frejm prvo obriše ostatke runa i loota. Brisanje čeka dok je loot otvoren (najviše 60 s) i 4 s poslije. Gradnja huba je tada kao bez brisanja (B ≈ W). Loot nije sporiji: nijedan loot frejm > 33 ms nije imao predgrijavanje u sebi, a najduži frejm predgrijavanja je 2,1–5,8 ms. Cijena: dok je loot otvoren, static drži keš huba na 1,0 (+26 do +30 MB, kao bez brisanja). `render_glyph` daje iste mjere i piksele kao raspored (GUT) i ne pravi GPU teksture (proba).
**Pravilo:** posao koji gradnja ekrana mora uraditi, a ne zavisi od tog ekrana, uradi unaprijed na mirnom ekranu prije njega: s odgodom poslije ulazne animacije, s budžetom po frejmu i redom „najvažnije prvo". Zaustavi periodično čišćenje dok čeka, da ne obriše urađeno. Za dokaz da prethodni ekran nije sporiji mjeri i koliko je posao trajao u svakom frejmu (#197). Prazan unos keša (veličina 16, bez glifova) pravi sama `FontVariation`: test koji poredi sadržaj keša preskače prazne unose.

## #196 — novi `class_name` nije u kešu globalnih klasa worktreea: ime klase u skripti ruši i autoloade koji je preloadaju

**Datum:** 2026-12-28 (build 24, `glyph_cache_trim.gd`, predgrijavanje #195)
**Simptom:** probni bench je pokazao Home 173,9 MB static (kao bez brisanja #142), bez redova `GLYPH` i `PREWARM`. U `.err` logu: `Compile Error: Identifier not found: GlyphCacheTrim` (red u unutrašnjoj klasi `Prewarmer`), pa `Failed to compile depended scripts` za `scene_router.gd` i `game_state.gd` i `Nonexistent function 'start' in base 'GDScript'`. Igra je radila dalje, bez brisanja i s polomljenim autoloadima. `.log` (stdout) je izgledao normalno.
**Uzrok:** `GlyphCacheTrim` je dodan u ovom worktreeu poslije zadnjeg importa. `.godot/global_script_class_cache.cfg` (27. 12. 14:34) ga nema, pa ime klase ne postoji ni unutar njenog fajla. `SceneRouter` je preloada (`const GlyphTrim := preload(...)`), pa pad prevođenja pređe na `SceneRouter`, a preko njega na `GameState`. U editoru i exportu bi se keš osvježio i greške ne bi bilo — zato se ne vidi svugdje.
**Rješenje:** unutrašnja klasa ne koristi ime vanjske. Stanje (zadrška, brojači) dobija kao zajednički `Dictionary` i vrijednosti kroz konstruktor. Ostali fajlovi i dalje koriste `preload`, ne ime klase.
**Pravilo:** u skripti s novim `class_name` (i u njenim unutrašnjim klasama) ne koristi to ime dok editor / `--import` ne osvježi keš globalnih klasa. Koristi `preload` ili prosljeđuj vrijednosti. Poslije izmjene skripte koju autoload preloada prvo pogledaj `.err` prvog pokretanja (`Compile Error`, `Failed to compile depended scripts`) prije čitanja brojeva.

## #197 — najgori frejm ekrana pod opterećenjem skače nasumično: prije zaključka „posao X usporava" izmjeri koliko je X radio u tom frejmu

**Datum:** 2026-12-28 (build 24, A/B predgrijavanja #195)
**Simptom:** A/B između procesa (`startup_memory_bench.gd`, `MM_LOOT=4`, 1440 px) je pokazao loot s predgrijavanjem kao sporiji: najgori frejm 49–211 ms prema 28–53, frejmova > 33 ms 2–3 prema 0–1. To je ličilo na kršenje granice „loot ne smije biti sporiji".
**Uzrok:** na laptopu sa 100 % CPU (druge sesije) frejmovi od 35–145 ms dolaze nasumično u svim varijantama: bez brisanja 82,7 ms (skripte 81,8 ms), bez predgrijavanja 51,9 ms. Tri prolaza po varijanti ne razdvajaju to od efekta. Skok od 211 ms je bio u 1,16 s, a predgrijavanje je tada već bilo gotovo; skok od 122 ms je bio u 0,12 s, prije njegovog početka.
**Rješenje:** A/B u istom procesu, naizmjenično (`hub_loot_prewarm_bench.gd`). Uz svaki frejm se bilježi koliko je predgrijavanje radilo u njemu (razlika brojača `ms` u `prewarm_stats()`). Mjeri se i prozor u kom posao radi (0,5–1,5 s: prosjek i p95) i najduži frejm samog posla. Rezultat: svih 10 frejmova > 33 ms u 72 koraka imalo je 0,0 ms predgrijavanja; prosjek i p95 prozora isti su ±0,6 ms.
**Pravilo:** granicu „ekran ne smije biti sporiji" dokazuj (1) CPU vremenom samog posla po frejmu (najduži frejm posla), (2) prosjekom i p95 u prozoru u kom posao radi, u istom procesu i naizmjenično, i (3) atribucijom svakog sporog frejma. Najgori frejm iz nekoliko prolaza između procesa na opterećenom laptopu nije dokaz ni za ni protiv.

## #207 — keš fonta iz kog se crta: popis je na TextServeru i na RID-ovima varijacija, a unos na oversamplingu se ne briše pojedinačno

**Datum:** 2026-12-28 (build 24, Arena na 1440 px, [[05-technical/optimizacija-memorija-start-paket|optimizacija-memorija-start-paket]] § 3.7; nastavak #140, #142)
**Simptom:** Arena na 1440 × 3200 drži 150–154 MB static. Pokušaj da se nađe šta tačno u kešu fonta drži memoriju:
- `FontFile.get_size_cache_info()` → `Nonexistent function`;
- popis s RID-ova osnovnog Nunita (`get_rids()`) pokazuje samo prazan unos (16, 0);
- `FontFile.remove_size_cache(ci, Vector2i(74, 0))` i `TextServer.font_remove_size_cache(rid, Vector2i(74, 0))` obrišu samo unos na 1,0 (−2 MB). Unos iz kog se crta (98 px na 1,328) ostaje.
**Uzrok:**
- Popis svih unosa, i onih na oversamplingu ekrana, daje `TextServerManager.get_primary_interface().font_get_size_cache_info(rid)`. Unos ekrana ima ključ `viewport_oversampling`, a `size_px` je već pomnožen. `textures_size` broji 4 B/px; LA8 slika je pola toga.
- Keš se pravi na RID-u `FontVariation` (`fv.get_rids()`), ne na osnovnom fontu. Varijacije s istom težinom i emboldenom dijele keš.
- API za brisanje pojedinačnog unosa ne prima oversampling. Unos ekrana briše samo `clear_size_cache` / `font_clear_size_cache` cijelog keša, sa svim tekstom te težine.
- Stranica keša je `max(size × 8, 256)` zaokruženo na stepen dvojke, najviše 1024. Od 64 px na ekranu svaka veličina zato dobija 1024² (2 MB static + 2 MB GPU), i za 2–11 glifova.
**Rezultat:** od 41,6–46,1 MB keša u Areni hub za svoj tekst treba 18–20 MB. Ostatak čine:
- `ArenaComboMark.prewarm()`: 8 unosa, ~16 MB, namjerno — prvi combo ne smije zastati;
- veliki tekstovi runa (Nunito 900, 56–96 px na ekranu): 5–7 MB. Oni su i razlika 150 / 154 MB.
Izgled se ne može zadržati, a memorija osloboditi, bez posebnog primjerka fonta za run. Ništa nije mijenjano.
**Pravilo:**
- Keš fonta popisuj preko TextServera, na RID-ovima varijacija, i grupiši po parametrima keša.
- Prije plana „obriši samo veličinu X" provjeri da li API briše unos na oversamplingu. Ne briše ga.
- Tekst koji je kratko na ekranu u velikoj veličini (≥ 64 px na ekranu) košta ~4 MB po veličini dok god font živi.

## #208 — sporiji telefon na laptopu: affinity na jednu jezgru ne usporava glavnu nit; skrati budžet po frejmu i mjeri posao, ne samo ms

**Datum:** 2026-12-28 (build 24, predgrijavanje na lootu #195, § 3.6.3)
**Simptom:**
- Godot na jednoj logičkoj jezgri (`run_bench.ps1 -Affinity 1`) je predgrijavanje završio za 1,1–1,2 s od otvaranja loota, brže nego na cijelom laptopu (1,3–1,5 s). Simulacija sporijeg telefona nije uspjela.
- A/B gradnje huba na tapu od 0,6 s je u četiri skupa dao B +5 do +16 ms. Rasponi su se preklapali, pa ms nisu mogli reći „gore" ili „isto".
- Prvi brojač glifova koje gradnja rasterizuje dao je 4 930 umjesto 663.
**Uzrok:**
- Posao je na glavnoj niti. Jedna jezgra joj ne smanjuje takt, samo oduzme jezgre ostalim nitima, a druge sesije ionako opterećuju sve jezgre. Budžet predgrijavanja je vrijeme zida.
- Pod 100 % CPU šum gradnje je ±30–60 ms (#197).
- Povezane varijacije dijele keš. Brojač po cache indexu je isti glif brojao u svakoj varijaciji.
**Rješenje:**
- `GlyphCacheTrim.prewarm_budget_ms` (static var) i `MM_SLOW=k` u `hub_loot_prewarm_bench.gd`: budžet / k = isti posao po glifu, k× manje glifova po frejmu, kao k× sporiji CPU. Uz to loot na 60 fps (`MM_FPS`), tap u `MM_LOOT_S`.
- Red `HUB` broji glifove koje gradnja (prvih 11 frejmova) mora rasterizovati, jednom po parametrima keša. A je stabilan: 661–666 u svakom krugu.
- Rezultat: na tapu od 0,6 s B rasterizuje 633 glifa prema 663, na 1,0 s 553, a kad predgrijavanje završi 3.
**Pravilo:**
- Sporiji CPU simuliraj skraćivanjem budžeta ili produženjem posla po frejmu, ne affinityjem.
- Za dokaz „nije gore" uz ms mjeri i posao koji se ne mijenja s opterećenjem (broj glifova, čvorova, bajtova).
- Glif broji jednom po parametrima keša (težina, embolden, transform, veličina), ne po cache indexu.

## #209 — MSDF font: manji keš na velikom ekranu, ali glif se pravi ~200× duže, a raspon mora pokriti obrub

**Datum:** 2026-12-28 (build 24, ideja „MSDF za Nunito", § 3.8 — odbačeno, nije commitano)
**Simptom:** MSDF Nunita (`multichannel_signed_distance_field`, `msdf_size` 48) smanji keš fonta u Areni na 1440 px s 87 na 59 MB (static + GPU, headless), a sa zadanim fontom na 17 MB. CPU Godota za isti bench ipak naraste 14–47 %. Na 720 px MSDF samo Nunita dodaje memoriju (+0,4 MB procjena s prozorom).
**Uzrok:**
- MSDF glif se računa iz konture, na glavnoj niti, kad se tekst prvi put pojavi: 5,2 ms po glifu s rasponom 8 i 11,6 ms s rasponom 20. Bitmap glif jedne veličine traje 0,03–0,1 ms.
- MSDF keš je isti na svakom ekranu, pa štedi samo tamo gdje su bitmap glifovi veliki (1440 px, oversampling 1,33).
- Shader obrub ograniči na `msdf_pixel_range / 2` piksela MSDF-a, a to je 48 px. Obrub 8 na fontu 40 px traži raspon ≥ 2 × 8 × 48 / 40 = 18,1; zadani 16 ga stanji.
**Rješenje:** nije uvedeno. Ušteda (−15 MB static na 1440 px za Nunito) ne opravdava trzaj od ~230 ms za 20 novih znakova. Opcija koja nije mjerena: MSDF glifovi napravljeni pri importu („Pre-render configurations"). Izgled nije provjeren, jer slike čekaju dozvolu za prozor.
**Pravilo:**
- Prije prelaska na MSDF izmjeri cijenu jednog glifa (proba sa svježim fontom, `CACHE_MODE_IGNORE`) i uštedu na sve tri širine ekrana.
- Raspon izračunaj iz najvećeg odnosa obrub / veličina u igri; popis daju unosi keša sa `size_px.y > 0`.
- Bez glifova napravljenih unaprijed MSDF nije za tekst koji se mijenja tokom igre.

## #210 — headless bench: static je ~80–90 MB veći nego s prozorom (dummy renderer drži kopiju svake teksture)

**Datum:** 2026-12-28 (build 24, mjerenja bez prozora po pravilu vlasnika, § 2)
**Simptom:** isti bench i isti kod na 1440 px headless pokaže Home 223 MB i Arenu 240–248 MB static. S prozorom je Home 145 MB, a Arena 150–154 MB. Izgleda kao da je memorija eksplodirala.
**Uzrok:** headless koristi dummy renderer, koji uz svaku teksturu drži i njenu sliku u RAM-u (`DummyTexture`; na izlazu `RID allocations of type ... DummyTexture were leaked`). Ono što s prozorom ide u memoriju tekstura (GPU), headless je u static. Brisanje cijelog keša fonta u Areni headless oslobodi 83,1 MB static, a s prozorom 41,6 MB static i 41,5 MB tekstura. Memorija tekstura headless je 0.
**Rješenje:** headless se poredi samo s headless (A/B u istim uslovima). Razlika u kešu fonta ili teksturama je zbir static i GPU memorije; s prozorom je pola u static, pola u teksturama. Apsolutni brojevi za cilj „static < 150 MB" i memorija tekstura traže prozor („čeka dozvolu za prozor").
**Pravilo:** uz svaki headless broj memorije napiši da je headless. Ne poredi ga s ciljem ni s brojevima mjerenim s prozorom.

## #132 — njihanje koje crta iznova: Control s `rotation` / `scale` / `queue_redraw()` svaki frejm

> Broj #132, ne #128: grana „Optimizacija memorije, starta i paketa" (isti dan, ista baza `a483b75`) koristi #128–#131. Commit `b4e7ebf` u poruci još kaže „#128".

**Datum:** 2026-12-27 (FPS b24, [[../fps-optimizacija-b24|fps-optimizacija-b24]])
**Simptom:** na otvorenom Home polju glavni thread troši ~3,6 ms po frejmu dok se ništa ne dešava (ostale stranice 0,3–0,8 ms). `perf_suite_bench` s `MM_DIAG=1` pokazuje 6–7 ponovnih crtanja po frejmu (oblačić s poklonom, kartica poklona, cvjetovi), a `fps_attrib_bench` daje oblačiću s poklonom **1,4 ms**, kartici poklona 0,56 ms.
**Uzrok (dva):**
1. Animacija koja je samo pomak / nagib je pisana kao `_process` → promijeni broj → `queue_redraw()`, a `_draw` crta sve iznova (oblačić: 15 oblika, 2 nova `StyleBoxFlat`, AA linije; kartica: StyleBox kartice, tekstura, tekst).
2. **Godot 4.7: promjena `rotation`, `scale` ili `pivot_offset` na `Control`u sama pozove `_draw`** (proba: 20 / 20 frejmova), isto kao promjena veličine. `position` i `modulate` ne. Na `Node2D` nijedna transformacija ne precrtava (0 / 20). Zato se njišući cvijet polja (Control, `rotation` svaki frejm) crta iznova svaki frejm iako niko ne zove `queue_redraw()`.
**Rješenje:** crtež ide u dijete `Node2D` (sloj) koje se nacrta jednom; animacija mijenja `position` / `rotation` tog sloja. Redoslijed djece čuva redoslijed crtanja (kartica → sanduk → natpis → tačka). Cvijet polja ostaje `Control` (raspored, pivot, skala, dodir), a sjena + biljka su u internom prvom djetetu „Art" (`Node2D`, `use_parent_material` zbog sivog shadera, `INTERNAL_MODE_FRONT` da `get_children()` ostane isti). Piksel po piksel isto (`fps_component_capture.gd`, 24 / 24 slike oblačića, 14 / 14 kartice, 40 / 40 cvijeća, `max 0/255`). A/B 3 kruga, glavni thread Home polja: oblačić 3,62–3,66 → 2,18–2,42 ms, pa kartica 2,53–2,80 → 1,81–1,96 ms; puno polje (`MM_FULL_FIELD=1`) cvijeće 3,93–4,12 → 2,07–2,28 ms.
**Pravilo:**
- Animacija koja samo pomjera / okreće / skalira gotov crtež ne zove `queue_redraw()` — crtež u `Node2D` dijete, animiraj njegovu transformaciju.
- Na `Control`u s **skupim `_draw`** ne animiraj `rotation` / `scale` / `pivot_offset` u petlji (njihanje, puls): svaka promjena je novo crtanje. Kratak pop (0,2 s) je u redu; beskonačna petlja nije.
- Provjera: `perf_suite_bench` s `MM_DIAG=1` — red `DIAG … redraw/frame` i `top:` pokazuju ko se crta iznova; `fps_attrib_bench` (MM_STATE) koliko ms nosi koje podstablo.

## #145 — smoke ovisi o tuđem stanju savea i o trajanju frejma: poklon kod Pipa, tap od 2 frejma, rok u pravom vremenu

**Datum:** 2026-12-27 (FPS b24, krug 2, [[../fps-optimizacija-b24|fps-optimizacija-b24]] § Krug 2)
**Simptom:** `field_pip_life` pada i na mirnom laptopu s „no seasonal interaction" za svih 7 sezona i „tap mid-interaction: want tap_giggle / TAP, got 'cb_butterfly'". Pod opterećenjem (`smoke-all.ps1 -FrameDelayMs 250`): `field_pip_tap` „tap 1: Pip plays 'hop', want 'tap_giggle'" (svih 5 tapova), `ember_fen` „touching a ready Ember bloom should pay coins", `arena_tab_news` „50 seeds: Arena tab dot should be on"; memorija je vidjela `home_tab_news` / `arena_tab_news` kako padaju na tački taba u testu od 355–372 s.
**Uzrok (tri):**
1. **Stanje savea koje test ne postavlja.** `smoke-all` pravi kopiju vlasnikovog savea. Ako vlasnik danas nije uzeo Pipov poklon, Pip ga drži: sezonska interakcija namjerno ne kreće (`_season_life_id`), a tap predaje poklon (binky) umjesto reakcije. Test je padao samo nekim danima — isti obrazac kao #117.
2. **Tap držan 2 frejma.** Polje broji tap samo do `TAP_MS` (650 ms po satu). Kad frejm traje 300–400 ms, pritisak + 2 frejma + puštanje je „držanje" — Pip ne reaguje i nastavi hodati. Uz to je provjera reakcije išla 2 frejma poslije puštanja, kad je reakcija (0,6–1 s) pod opterećenjem već mogla biti gotova.
3. **Rok u pravom vremenu za nešto što ide u vremenu igre.** Tačka taba se osvježava jednom u sekundi vremena procesa (`_badge_acc`), FSM Pipa i klipovi idu po tweenovima (skalirani delta, `Engine.time_scale`). Rok od 3 s pravog vremena je pod opterećenjem 3–5 frejmova; rok u pravom vremenu uz `time_scale = 3` ne znači isto na brzom i sporom računaru.
**Rješenje:**
- `field_pip_life`: postavka gasi Pipov poklon (kao `field_pip_tap`, `home_tab_news`).
- Tap na polje (Pip, cvijet, kutija s poklonom) je pritisak i puštanje u istom frejmu, a reakcija se provjerava odmah (krene sinhrono) — `field_pip_life`, `field_pip_tap`, `daily_gift`, `ember_fen` (`_tap_field`). Dugmad i pločice zadržavaju 1 frejm držanja.
- `SmokeWait.until_game(uslov, sekunde_igre)` — rok u vremenu igre (zbir skaliranih delta), uz `hard_sec` pravog vremena kao zadnju granicu. Tweenovi tekućeg frejma idu poslije nastavka korutine, pa se zadnji delta ne računa kao odrađen. Rokovi tački ostaju isti (3 s Arena / Ember, 6 s Home), samo u vremenu igre.
- `SmokeWait.settle(sec, min_frames)` — mirovanje bez uslova: i vrijeme i najmanje N frejmova.
- „Sačekaj N s pa provjeri" zamijenjeno uslovom: hub (`hub_page`), polje otvoreno do kraja (`is_harvest_on` + Pip s rigom), prozor poklona otvoren i animacija gotova, kraj reakcije (stanje ≠ TAP), berba gotova (`_any_flower_picking`), let nagrade sletio (`ScatterBurst.active_pieces`).
- Provjera „Pip stoji dok reaguje / tokom klipa" ide svaki frejm, ali samo dok je gornja granica odrađenog vremena manja od dužine klipa — poslije toga tween (klip + odmor) smije završiti i Pip krenuti.
**Provjereno:** `-FrameDelayMs 250` — stari: `field_pip_tap`, `ember_fen`, `arena_tab_news` padaju (i `field_pip_life` već na 80 ms); novi: svih 6 prolazi. Bez kašnjenja svih 6 prolazi. Ubačena greška u igri (tap na Pipa ne reaguje, tačka Arene se ne gasi) i dalje obara nove testove.
**Nije trajanje frejma:** provjera skrola u Shopu u `ember_fen` („Ember buy button should be on screen after scrolling to it", viđena jednom pod pravim teretom) ne pada ni na 80 ni na 250 ms. Ostala je ista; poruka sad ispisuje okvir stranice, dugmeta, skrol i tab, za sljedeći put.
**Pravilo:**
- Smoke koji dira Pipa na polju ili Home tačku gasi Pipov poklon u postavci (#117) — save iz kojeg `smoke-all` pravi kopiju je vlasnikov i mijenja se svaki dan.
- Tap na polje u smokeu: pritisak i puštanje u istom frejmu, provjera reakcije u tom frejmu.
- Rok za nešto što ide po tweenu / `_process` deltu / `time_scale` → `SmokeWait.until_game`, ne `until` / `_wait`.
- Novi ili izmijenjen smoke s Pipom ili tačkom pusti i s `smoke-all.ps1 -FrameDelayMs 250 -Filter <ime>` (80 ms ne hvata tap od 2 frejma).

**Dopuna (isti dan):** `CampSmokeUtil.restore_save` je gasio `_save_soon_pending`, ali nije čekao save koji je već u threadu. U benchu / probi s prozorom (headless testovi snimaju sinhrono) thread je još radio tmp → .bak → rename dok se backup vraćao: „live save missing or unreadable — restored player_save.json.bak" ili stanje bencha preko vraćenog savea. Sad prvo `_join_save_task` (`aca1e5f`). **Pravilo:** prije vraćanja / brisanja savea u testu sačekaj pozadinski save, ne samo zastavicu.

## #146 — `run_perf_bench`: „Cannot call method 'get_node_or_null' on a previously freed instance" u `_breakdown`

**Datum:** 2026-12-27 (FPS b24, krug 2)
**Simptom:** bench ispiše 2 od 4 reda `PART` pa `SCRIPT ERROR … previously freed instance` u `_breakdown` / `_avg_ms`; pod opterećenjem češće.
**Uzrok:** Pip u benchu ne mijenja trake, pa udari u prvu prepreku. Run završi (`_end_run` → plijen), scena se oslobodi, a `_breakdown` drži referencu na staru scenu i mjeri ono što se tada crta (pad, prelaz), ne run.
**Rješenje:** kao `perf_suite_bench` i `balance_perf_bench` — odmah kad run scena postane trenutna, odspoji `hit_obstacle` → `_on_player_hit_obstacle`. `_breakdown(run)` prima scenu i prije svakog dijela provjeri da run i dalje traje (kraj po vremenu runa); ako ne, ispiše koliko dijelova je stigao.
**Pravilo:** bench koji mjeri run odspoji udarac u prepreku i drži run kao argument, ne `current_scene` usred mjerenja.

## #147 — posao u threadu koji neko čeka ide kao „niski prioritet" i stoji iza svih učitavanja (Pip atlas na glavnom threadu, 265–330 ms)

**Datum:** 2026-12-27 (FPS b24, krug 2, [[../fps-optimizacija-b24|fps-optimizacija-b24]] § Krug 2)
**Simptom:** u prvih ~25 s na Homeu poslije starta 3–4 frejma po 265–330 ms, svaki +5,3 MB tekstura. Sesija za memoriju ih je zapisala kao „upload Pip atlasa na glavnom threadu" ([[../optimizacija-memorija-start-paket|optimizacija-memorija-start-paket]] § 9). `boot_timeline_probe` pokazuje da je to `_raster_on_main`: cijeli SVG raster skina (blossom, knight, frost, lantern) na glavnom threadu.
**Uzrok:** `WorkerThreadPool.add_task(fn)` je po defaultu **niski prioritet**. Godot za niski prioritet drži `max(1, 0,3 × jezgre)` threadova — na 4 jezgre **jedan** — a dijeli ga sa svakim `ResourceLoader.load_threaded_request` (`BackgroundLoad`: muzika, ~25 zvukova, cvijeće ★3 svih sezona, stranice huba, run scena). Pip raster je čekao iza tog reda duže od `ATLAS_WAIT_MSEC` (1,2 s), pa je `atlas_ready` uradio raster sam, na glavnom threadu. Shop stranica (gradi se u pozadini) traži 5 skinova → 3–4 takva frejma. Isti red: na kraju `arena_tab_news` smokea (~100 s) je još ~30 učitavanja „u toku", a Pip posao „blossom" nije ni krenuo.
**Rješenje:** Pip raster ide kao posao **visokog prioriteta** (`add_task(fn, true, "pip atlas")`), i dalje jedan po jedan. Isti `_raster`, isti atlasi (MD5 piksela svih 6 atlasa isti prije i poslije). A/B 4 kruga: rasteri na glavnom threadu 4/4/3/3 → 0/0/0/0, zbir frejmova > 40 ms 1312–1817 → 349–996 ms, najgori 284–331 → 102–199 ms.
**Pravilo:**
- `WorkerThreadPool.add_task(fn)` bez drugog argumenta = niski prioritet = jedan thread na 4 jezgre, iza svih pozadinskih učitavanja. Niski prioritet samo za posao koji niko ne čeka.
- Posao koji glavni thread čeka (`wait_for_task_completion`, `_join_*`) ili koji ima rezervu „poslije X ms uradi na glavnom" → `add_task(fn, true, "opis")`.
- Brojeve skokova na startu provjeri s `boot_timeline_probe` (zapisuje i `MAIN_RASTER`), ne samo po memoriji tekstura — +5,3 MB je i raster i upload.
**Otvoreno (nije mijenjano):** `GameState._save_task` (odgođeni save) i `MuncherRig` raster su i dalje niski prioritet. Save je malen (~7 ms), ali `_join_save_task` na pauzi / izlazu / sljedećem saveu čeka da prođe red učitavanja ispred njega — kandidat za isti popravak (odluka koordinatora, save se ovdje nije dirao).

## #148 — „prewarm" koji se radi u istom frejmu kao ono što treba ubrzati (prvo otvaranje polja ~240 ms)

**Datum:** 2026-12-27 (FPS b24, krug 2)
**Simptom:** prvo otvaranje polja u sesiji: `set_u` 68–84 ms + prvi frejm 104–317 ms; drugo otvaranje `set_u` ~2 ms, prvi frejm ~20 ms.
**Uzrok:** kad otkrivanje dođe do kraja (`u = 1`), `season_field._sync_harvest` zove `hub.prewarm_harvest_fx(types)` „prije prvog tapa". To je u **istom frejmu** kao kraj otvaranja: sinhrono učitavanje sadnica ★1 i ★2 svih vrsta sezone (`PickupArt.plant` + `FlowerAssets.get_texture`, ~70–80 ms) i `SeasonFieldFlower.prewarm_grey`, čiji se shader kompajlira na prvo crtanje (~50–60 ms u F1/F2). Rastavljeno probom: slike unaprijed → `set_u` ~2 ms; sivi shader unaprijed → F1 + F2 60 + 47 → 16 + 4 ms; rasipanje i isječci sadnica — zanemarivo.
**Rješenje:** hub poslije starta (frejm poslije `_finish_boot`, prije roster cvijeća i stranica u pozadini) traži ★1 / ★2 sezone s Home karte kroz `FlowerAssets.prefetch` (pozadinski thread); sivi shader se zagrije u prvom mirnom trenutku (`FIELD_PREWARM_DELAY_SEC` 1,5 s, ne dok igrač vuče ili skrola — `UiActivity.busy`). Polje i dalje zove `prewarm_harvest_fx` (za drugu sezonu / kasni tap) — sad nađe gotovo. A/B 3 kruga, tap 3 s poslije starta: tap → kraj F2 **236–241 → 99–124 ms** (sinhrono 110–123 → 39–46 ms); tap poslije 1 s: 237 → 170 ms (slike gotove, shader još ne).
**Pravilo:**
- Prewarm mora biti u frejmu **prije** onog koji štiti — „prije prvog tapa" u frejmu kad se ekran otvori je samo drugi frejm istog trzaja.
- Teksture → pozadinski thread (`FlowerAssets.prefetch` / `BackgroundLoad`) čim se zna da će trebati; shader → mirni trenutak (tajmer + `UiActivity.busy`), jer kompajliranje ide samo na glavnom threadu.
- Red u pozadini je FIFO i jedan thread na 4 jezgre (#147): što treba prvo, traži prvo.

## #149 — smoke ispiše OK pa visi na `quit()` (20 min, bez CPU-a) dok je ~30 pozadinskih učitavanja u toku

**Datum:** 2026-12-27 (FPS b24, krug 2)
**Simptom:** `arena_tab_news_smoke` bez kašnjenja: log ima samo `arena_tab_news_smoke OK`, pa ništa — ni upozorenja o curenju koja Godot ispiše na samom kraju gašenja. `smoke-all` ga ubije poslije `-TimeoutSec` (FAIL „timeout"). Proces stoji: CPU vrijeme raste ~0,001 s u 20 s, glavni thread u stanju „Wait". Viđeno 1 od 6 pokretanja.
**Šta se zna:** na kraju testa (Arena, sipanje) je u `BackgroundLoad` još 28–38 učitavanja „u toku" (muzika, ~25 zvukova, `shop_screen.tscn`, `merge_arena.tscn`, cvijeće ★3) i Pip posao za Shop (blossom + 4 u redu): sva učitavanja dijele jedan thread niskog prioriteta (#147). Kad ih test sam sačeka prije `quit` (`BackgroundLoad._drain`, `UiPip._drain_jobs`, `MuncherRig._drain_job` — isto što igra radi na `tree_exiting`), to traje 6,8–15,6 s i završi; 0 od 3 + 3 pokretanja nije viselo.
**Šta se ne zna:** na čemu tačno stoji gašenje (nema debuggera na laptopu; `--verbose` ne kaže gdje). Kandidati: čekanje na učitavanje u `tree_exiting` / `ResourceLoader::clear_thread_load_tasks` dok se stablo gasi.
**Rješenje (smoke):** `SmokeWait.drain_background()` u `_finish` Arena smokea — pozadina se isprazni dok je stablo cijelo, pa tek onda `quit`. Uslovi testa su isti.
**Pravilo:** smoke koji obiđe hub (Arena, Shop, stranice u pozadini) i odmah izađe → `SmokeWait.drain_background()` prije `quit`. Ako smoke visi poslije OK linije, gledaj šta je još u toku (`BackgroundLoad.in_progress()`, `UiPip._jobs`), ne uslove testa.
**Otvoreno:** isto gašenje u pravoj igri na desktopu (Android ne izlazi preko `quit` iz huba) — nije reprodukovano van smokea.

## #190 — skup posao kreće u istom frejmu u kojem se scena gradi u pozadini (`ArenaChipBake`: novi SubViewport u boot frejmu Arene)

> Broj #190 / #191 iz bloka #190–#194 (koordinator, 2026-12-28).

**Datum:** 2026-12-28 (FPS b24, krug 3, [[../fps-optimizacija-b24|fps-optimizacija-b24]] § Krug 3)
**Simptom:** prvi frejm pozadinskog učitavanja Arene traje ~90 ms (83–273) u svakom svježem procesu (sesija FPS budžeta redizajna, `fps-budzet-godot.md` § 7). U hubu: frejm `Page_4` (Arena) 79–173 ms.
**Uzrok:** `ArenaChipBake.bake()` kreće iz `_deferred_boot` Arene, u istom frejmu kao ostatak gradnje (torba, štetočine, kombo, Auto Merge ~22 ms). Napravi SubViewport i painter (10–18 ms: render target, prvi `_draw`), pa odmah prvu varijantu. Readback svake od 12 varijanti (`get_image`) je 6–20 ms, ali svaki je već u svom frejmu.
**Rješenje:** `bake()` prvo sačeka frejm (boot Arene završi sam), napravi viewport i painter, pa sačeka još jedan frejm prije petlje varijanti. Petlja je ista. Ako Arena izađe iz stabla prije kraja, `_exit_tree` vrati stanje (`_baking = false`), pa sljedeći `bake()` kreće ispočetka.
**Provjereno:** A/B u hubu, 3 kruga: najgori frejm od `Page_4` do kraja pečenja 173 / 79 / 104 → 69 / 55 / 67 ms. Zbir frejmova je isti (769 / 414 / 473 → 419 / 431 / 410 ms), a pečenje je gotovo 2 frejma kasnije (15 → 17). MD5 svih 12 pečenih slika je isti u svih 8 logova.
**Odbačeno:**
- Sve varijante u mreži u jednom viewportu (1 readback): druga projekcija daje ±1 LSB u 2–121 bajtova po slici. Izgled nije isti bit po bit, pa je odbačeno.
- 12 viewporta u jednom frejmu: isti pikseli, ali postavka košta 67 ms.

**Pravilo:**
- Posao koji scena pokreće iz `_ready` / boot frejma (pečenje, novi Viewport, raster) ne smije biti u istom frejmu kao gradnja scene: sačekaj `process_frame`.
- Napravi Viewport u jednom frejmu, a prvi render i readback radi tek u sljedećem.
- Pečenje provjeri MD5 slika prije/poslije. Promjena projekcije ili rasporeda u viewportu mijenja piksele.

## #191 — gradnja mreže u jednom pozivu (`LaneBackground` 18–21 ms, `ArenaMeadowBg` 22–29 ms): postepeno, s vremenskim budžetom, ne u threadu

**Datum:** 2026-12-28 (FPS b24, krug 3)
**Simptom:** sesija FPS budžeta redizajna (`fps-budzet-godot.md` § 5.1, § 6, § 9) izmjerila je dva zastoja:
- smjena sezone u snimku runa (Looks): `LaneBackground.apply_theme` traje 18–21 ms u jednom frejmu, i kad je pripremljen sekundu ranije;
- najveći komad Merge Hint sheeta: `ArenaMeadowBg` (`set_season` + prvi `_draw`) traje 22–29 ms.

Bench je to emulirao privatnim API-jem u ~100 komada.

**Uzrok:** obje klase grade cijelu mrežu u jednom pozivu: `_build_kit` (daljina, blizina, staza, ambijent) i triangulacija u `set_season` + `_build_cache`. Thread nije opcija. `SeasonBackdrop._shape_cache` i boje `UiSeasons` su lijeni statični rječnici, a pune se pri prvoj gradnji.
**Rješenje (API, igra ga zasad zove samo kroz stari put):**
- `LaneBackground.begin_theme(sezona)`, `step_theme(budget_usec = 1000) -> bool`, `is_theme_ready()` i `finish_theme()`.
  - Pod-korak je jedan oblik daljine/blizine, jedna pločica staze ili jedna čestica ambijenta (`SeasonAmbient.part_jobs` / `build_part`), i odmah se spoji.
  - `finish_theme` samo zamijeni mreže i nacrta. Ako nešto nije gotovo, prvo to dovrši sam.
- `ArenaMeadowBg.prepare_step(budget_usec = 1000) -> bool` i `is_prepared()`.
  - Pod-korak je triangulacija jednog sloja, osnova, jedan sloj ili 2 rasuta elementa.
  - Nova sezona ili veličina počinje ispočetka. `_draw` prije kraja sam dovrši ostatak (`whole` put, bez sitnih koraka).
- `set_season` više ne triangulira, nego to radi prvi `_draw` / `prepare_step`. Booster kartica koja zove `set_season` dvaput sada triangulira jednom.
- Budžet je vrijeme, ne broj koraka: telefon je 3–4× sporiji pa uradi manje pod-koraka po pozivu, ali frejm ostaje isti.

**Provjereno:**
- Mreže `_build_kit` / `_build_cache` za svih 8 sezona imaju isti MD5 prije/poslije, i slike livade (SubViewport) su iste.
- Postepeni rezultat je `==` jednokratnom u svih 16 slučajeva (probe i GUT `test_stepwise_builds`).
- Jednokratna gradnja, naizmjenično u istom procesu, 8 krugova, zbir 8 sezona:
  - lane A 165,6 / 161,8 → B 170,9 / 163,6 ms;
  - meadow A 65,5 / 65,4 → B 67,5 / 62,7 ms (isto u šumu).
- Postepeno, CPU 100 %: korak p50 1,05 ms, p95 2,7–3,0 ms, najveći 3,5–3,9 ms. Bilo je 446–471 koraka za lane i 167–172 za livadu (24 izgradnje).

**Zamke na putu:**
1. Fiksni korak „jedan red pločica" / „24 rasuta" / „cijeli ambijent" daje 3–6 ms po koraku: redovi nisu jednaki, a ambijent je jedan komad od 3,4 ms. Pod-korak mora biti najmanja jedinica, a granica vrijeme.
2. Spajanje skupljenih mreža na kraju poziva je van budžeta. Spoji svaki oblik odmah.
3. `PackedVector2Array` u rječniku je COW: `acc["pts"].append_array(...)` kopira cijeli niz svaki put. Zato `SeasonBackdrop.merge_into` izvadi nizove, doda ih, pa vrati.

**Pravilo:**
- Gradnja > ~3 ms koju treba rasporediti po frejmovima: pod-korak najmanje jedinice + vremenski budžet po pozivu, a nikad fiksan broj koraka.
- Izlaz uporedi `==` s jednokratnom gradnjom u GUT-u.
- Thread samo kad nijedan statični keš nije lijen.

## #192 — `_process` uključen „sam od sebe": sinhronizacija na `ENTER_TREE`, a Godot pali `_process` tek na `READY` (oblačić s poklonom)

**Datum:** 2026-12-28 (FPS b24, krug 4; nalaz sesije Reduce motion, `skriveni-posao-b24.md`)
**Simptom:** na Homeu (polje zatvoreno) skriven oblačić s poklonom iznad Pipa livade radi `_process` svaki frejm. U `hidden_pip_probe` piše `vis=false processing=true`.
**Uzrok:** `PipGiftBubble._notification` uskladi `_process` s vidljivošću na `NOTIFICATION_ENTER_TREE` i `VISIBILITY_CHANGED`. Godot poslije toga, na `NOTIFICATION_READY`, sam uključi `_process` svakoj skripti koja ga ima. Ako se vidljivost poslije više ne promijeni (oblačić ima poklon, a polje je zatvoreno), `_process` ostaje uključen do kraja.
**Rješenje:** u uslov je dodat `NOTIFICATION_READY`. Skriptin `_notification(READY)` ide poslije Godotovog uključivanja, pa ga ugasi.

**Provjereno:**
- A/B 3 kruga, main na Homeu: 0,352 / 0,360 / 0,361 → 0,307 / 0,303 / 0,308 ms.
- GUT `test_hidden_pip_work`: oblačić s poklonom u zatvorenom polju ne radi, a otvoreno polje ga uključi.

**Pravilo:**
- Skripta koja sama pali i gasi `_process` uskladi ga i na `NOTIFICATION_READY`, ne samo na `ENTER_TREE`.
- Druga mogućnost je da sam `_process` provjeri uslov i ugasi se (kao `home_gift_card.gd`).
- Isti obrazac je StageHint (#152).

## #193 — skriven `UiPip` vrti AnimationPlayere i `IdleDetail` tajmer

**Datum:** 2026-12-28 (FPS b24, krug 4; nalaz sesije Reduce motion)
**Simptom:** na Homeu rade dva skrivena riga (Pip livade dok je polje zatvoreno, Pip skrivenog Level Patha), uz to TravelPip dok je polje otvoreno i pregled u Ormaru. Body svira petlju mirovanja koju niko ne vidi.
**Uzrok:** `visible = false` (na rigu ili roditelju) ne zaustavlja AnimationPlayer ni Timer. Oni rade dok im je `process_mode` aktivan.
**Rješenje:**
- `UiPip._sync_hidden()` na `VISIBILITY_CHANGED` / `READY` / `ENTER_TREE` i na kraju `build()`: dok rig nije `is_visible_in_tree()`, Skin / Body / Overlay i IdleDetail dobiju `PROCESS_MODE_DISABLED`. Kad se rig vidi, odmah idu nazad na `INHERIT` i nastave s iste faze.
- Pauza ide na kraju frejma (`call_deferred`), a ne usred tuđe promjene vidljivosti.
- Jednokratni klip (`binky`, `stage_hop`…) se prije pauze odradi do kraja (`advance`): `animation_finished` dođe kao i ranije (polje, `_after_pose`), a pri sljedećem prikazu se klip ne ponavlja.
- Klip pušten skrivenom rigu završi na kraju tog frejma, kao da je svirao skriven.

**Provjereno:**
- A/B 3 kruga, main na Homeu (uz #192): 0,307 / 0,303 / 0,308 → 0,266 / 0,274 / 0,280 ms. Ukupno s #192: 0,36 → 0,27 ms, −23 % glavnog threada Homea u mirovanju.
- GUT `test_hidden_pip_work`, 7 testova:
  - pauza i nastavak s iste faze;
  - skriven roditelj, i rig skriven od početka;
  - jednokratni klip prije pauze;
  - `play_then_pose` dok je rig skriven;
  - nova gradnja (`set_view`) dok je rig skriven.

**Pravilo:** čvor koji živi skriven (sloj polja, skriven panel) a ima AnimationPlayer, Timer ili petlju tweena stavi u `PROCESS_MODE_DISABLED` dok se ne vidi. `visible = false` gasi samo crtanje. Jednokratnu animaciju prije pauze dovedi do kraja, da se ne pusti pri sljedećem prikazu.

## #194 — smoke sipa sjemenke jedne sezone, a Arena gleda aktivnu sezonu iz savea (`arena_redesign_smoke`)

**Datum:** 2026-12-28 (FPS b24, krug 5)
**Simptom:** `arena_redesign_smoke` na kopiji vlasnikovog savea javlja „full pour expected 30 chips, got 0" i „T3 should add 1 crystal to the stash (0 → 0)". Na čistom saveu prolazi.
**Uzrok:**
- Smoke stavlja u vreću djetelinu, tratinčicu, ljutić i tulipan, a to su sjemenke Country Blooma.
- Vreća, vrata i ostava kristala Arene gledaju samo aktivnu sezonu (`active_season_bag`, `active_season_stash`). Vlasnikov save ima `active_season_id = amber_canopy`.
- Zato Arena vidi praznu vreću, vrata ostaju zatvorena, a kristal od spajanja ide u ostavu Country Blooma, koju test ne broji.
- Uz to bi Auto Merge te sezone mogao sam spojiti par usred provjere.

**Rješenje:**
- Postavka smokea prije učitavanja Arene sama izabere Country Bloom (`set_active_season`), ugasi njen Auto Merge i isprazni vreću.
- Provjera sipanja kaže kad su vrata zatvorena i zašto.
- Igra nije mijenjana. Save se vraća na kraju, kao i ranije.

**Provjereno:** prolazi na čistom saveu i na kopiji vlasnikovog savea; stara verzija na istoj kopiji pada.

**Pravilo:** smoke koji koristi sjemenke ili kristale jedne sezone postavi tu sezonu kao aktivnu, isto kao i ostala stanja iz savea (#117, #145). Arena, vreća, vrata i Auto Merge idu po aktivnoj sezoni.

## #200 — `UiPip.set_view` je gradio cijeli rig za svaki prelaz pogleda (polje: hod ↔ stajanje)

**Datum:** 2026-12-28 (FPS b24, krug 5)
**Simptom:** `release_pip` na kraju otvaranja polja traje 10–11 ms, od toga je rig 5–9 ms. Isto se plaća svaki put kad Pip na polju krene ili stane. `set_pose` walk / idle na pravom polju: medijan 5–7 ms.
**Uzrok:**
- Polje mijenja pogled riga: „side" dok hoda, „front" dok stoji, njuši, spava, reaguje.
- `set_view` je zvao `build()`, koji oslobodi sve dijelove (1–3,5 ms) i napravi 37–41 nov čvor i 3 AnimationPlayera (3,4–7 ms).

**Rješenje:** `UiPip` čuva sagrađen pogled van stabla (`_kept_views`).
- Prelaz na već sagrađen pogled ga vrati umjesto nove gradnje. Vraćen pogled je kao tek sagrađen:
  - dijelovi u mirovanju (položaj, ugao iz radijana iz gradnje, skala, vidljivost, `modulate`);
  - početni okviri sprajtova;
  - playeri zaustavljeni, `speed_scale` 1;
  - IdleDetail od početka;
  - ista pauza kao skriven rig (#193).
- Pogled je važeći samo za isti skin, Reduce motion, sjenu i atlas. Inače se gradi iznova.
- `build()` (skin, Reduce motion, prvi put) briše čuvane poglede, a `NOTIFICATION_PREDELETE` ih oslobađa.
- `_build_view` pravi nove rječnike `nodes` / `sprites`. `clear()` bi ispraznio i rječnik čuvanog pogleda: tako je pogled „front" pokazivao na čvorove pogleda „side". Ovo je uhvatio test poređenja.

**Provjereno:**
- `set_view` front ↔ side, A/B: 5,4–6,6 → 1,3–1,8 ms medijan.
- Pravo polje `set_pose`: walk 5,0–7,2 → 2,0–2,2 ms, idle 5,4–7,3 → 2,0–4,0 ms.
- Slike:
  - 90 / 90 identične (9 skinova × 10 koraka kroz svih 5 pogleda, svaki korak zaustavljen na istom trenutku);
  - na pravim ekranima identični su Pipovi na Homeu i Level Pathu, sličice Ormara i Shop;
  - Pip polja na fiksnom mjestu (polje zaustavljeno, prozor van ekrana): Pip izolovan 19 / 19 isti, staro protiv novog i staro protiv starog. Bez fiksnog mjesta se razlikuje i staro protiv starog, jer Pip hoda na nasumično mjesto.
- `release_pip` kroz `fps_spike_probe`: s prozorom 9,4 → 5,4 ms medijan (3 kruga), headless 7,4 → 4,3 ms. Zatvaranje polja (headless) 20,6 → 10,2 ms.
- GUT 573/573 i 15 smokeova s Pipom: OK.
- GUT `test_pip_kept_views`: vraćen pogled je u svakom svojstvu isti kao tek sagrađen rig (Classic, Sir Pip), i poslije 0,37 s animacije.

**Pravilo:**
- Ne gradi čvorove iznova za stanje koje se ponavlja: sagrađen dio sačuvaj van stabla i vrati ga na početno stanje.
- Svako svojstvo koje animacije ili kod mijenjaju vrati na vrijednost iz gradnje, ne na pročitanu i ponovo upisanu (`rotation_degrees` nije bit-ista).
- Ne `clear()`-aj rječnik koji je neko drugi sačuvao.

## #150 — nova jednokratna animacija zaobiđe `UiMotion`, a Reduce motion smoke gleda samo mirovanje

**Datum:** 2026-12-27 (build 24, [[05-technical/reduce-motion-audit-b24|reduce-motion-audit-b24]])
**Simptom:** vlasnik igra s uključenim Reduce motion. Ipak vidi prsten koji se širi kod „✓ Yours” (Shop i Home kartica), „−500” koji pada ispod coin čipa, prsten pri otključavanju sezone u Campu, 5 novčića pri Sell all, najavu levela s „popom” i klizanjem i Pipa koji na Level Pathu skače lukom. Uz to prelazi Camp i Shop taba, zatvaranje Ormara, modal, baner u runu i pomak toasta traju punim trajanjem. `reduce_motion_smoke` je prolazio.
**Uzrok:** ove animacije su dodane poslije FIX-TEL-6b (build 22–24) i ne pitaju `UiMotion`. Smoke je gledao samo **mirovanje** (90 frejmova bez dodira), a jednokratna animacija (na kupovinu, prelaz, skok) se u mirovanju ne vidi. Usput je nađena i zamka u smokeu: poslije Arene `go_to_page` ne radi ništa, jer runda drži navigaciju zaključanom (`set_nav_locked`), a stranica van ekrana ima `PROCESS_MODE_DISABLED`. Njeni tweenovi zato stoje, pa provjera „ništa se ne pomjera” prolazi naprazno.
**Rješenje:** 15 mjesta je prepravljeno kroz postojeće funkcije (`fx()`, `count()`, `dur()`, `on()`, `from_scale()`); tabela je u [[05-technical/reduce-motion-audit-b24|reduce-motion-audit-b24]]. Bez Reduce motiona frame dump (`reduce_motion_frames.gd`, `--fixed-fps 60`) daje identičan ispis prije i poslije izmjene. `reduce_motion_smoke._one_shots` s RM okida 13 jednokratnih animacija. `_goto` otključa navigaciju i provjeri da je stranica zaista otvorena, a trajanje se mjeri u vremenu igre do stanja (`_expect_short`, bez „sačekaj N s”). A/B: na starom kodu pada svih 12 koje su bile pokvarene (puls coin čipa je već bio u redu); novi prolazi i sa `-FrameDelayMs 80`.
**Pravilo:**
- Svaki novi tween, `_process` efekat ili čestica ide kroz `UiMotion` već kad se piše: prsten, iskre i prasak kroz `fx()`; odskok kroz `peak()`, `from_scale()` i `trans()`; prelaz kroz `dur()`; let kroz `count()`; tresenje kroz `shake()`; pomak koji je samo ukras kroz `on()`.
- Nova jednokratna animacija dobije i slučaj u `reduce_motion_smoke._one_shots`; test mirovanja je ne vidi.
- Smoke koji provjerava nešto na stranici huba prvo provjeri da je ta stranica aktivna (`current_page_index()`). Na neaktivnoj stranici tween stoji, pa test „ne miče se” prolazi i kad je kod pogrešan.

## #151 — GUT test puni vreću sjemenkama jedne sezone, a vrata Arene broje samo aktivnu sezonu iz savea

**Datum:** 2026-12-28 (build 24, [[05-technical/reduce-motion-audit-b24|reduce-motion-audit-b24]] § Rezultati)
**Simptom:** `test_game_state_tutorial.gd` `test_merge_prompt_only_when_arena_gate_open` pada kad GUT radi s kopijom vlasnikovog savea (asserti na linijama 87–89 i 95: vrata zatvorena i s 8 sjemenki). Na čistom saveu prolazi, i na baznom kodu isto pada.
**Uzrok:** od P11-C vrata Arene broje samo sjeme **aktivne** sezone (`active_season_bag()`). Test stavi `clover` i `daisy` (Country Bloom) u vreću, ali ne postavi sezonu. Na čistom saveu aktivna je `country_bloom` (default), pa test prolazi slučajno. Vlasnikov save ima `amber_canopy`, pa se broji 0. To je isti uzorak koji je `audio_smoke` imao s točenjem u Areni (844e917).
**Rješenje:** test sam postavi `active_season_id = "country_bloom"`; `before_each`/`after_each` je sačuvaju i vrate. Uz to provjerava da su njegove sjemenke iz aktivne sezone, i da iste sjemenke dok je aktivna druga sezona **ne** otvaraju vrata. Test je tako strožiji. A/B: kad se `mergeable_seed_count` ručno pokvari da broji sve sezone, novi assert padne. Cijeli GUT: 555/555 i na kopiji vlasnikovog savea i na čistom saveu.
**Pravilo:**
- Test koji puni vreću, stash ili polje sjemenkama određene sezone **sam postavi aktivnu sezonu** (i vrati je). Sve što ide kroz `active_season_bag()`, `active_season_stash()`, `in_active_season()` ili `arena_gate_*()` zavisi od nje.
- GUT i smoke pusti i na kopiji odigranog savea, ne samo na čistom: čist save ima default sezonu i prazan napredak, pa zavisnost od savea tu prolazi slučajno.

## #152 — čvor skriven iz scene vrti `_process` cijelu igru: Godot ga sam uključi na `_ready`, a `VISIBILITY_CHANGED` ne stigne

**Datum:** 2026-12-28 (build 24, [[05-technical/skriveni-posao-b24|skriveni-posao-b24]])
**Simptom:** `HomeStageHint` (prsten oko Play u prvoj sesiji) je u `main_menu.tscn` `visible = false`, a vrtio je `_process` (+ `queue_redraw`) svaki frejm cijelu igru, na svakoj stranici huba. Isto radi oblačić s poklonom (`pip_gift_bubble.gd`) dok je polje zatvoreno.
**Uzrok:** skripta gasi `_process` u `_init` (ili na `NOTIFICATION_ENTER_TREE`) i pali ga samo na `NOTIFICATION_VISIBILITY_CHANGED`. Godot 4 **prije `_ready`** sam pozove `set_process(true)` za svaku skriptu koja ima `_process`, a `ENTER_TREE` stiže prije `READY`. Ako se vidljivost poslije nikad ne promijeni (hint je skriven od starta, oblačić je dodan pod skrivenog Pipa), notifikacija ne stigne i `_process` ostaje uključen.
**Rješenje:** ista provjera i u `_ready` (`_sync_process()`: vidljiv u stablu i bez Reduce motiona). Oblačić je u FPS fajlu: zapisano (dodati `NOTIFICATION_READY` u uslov `_notification`).
**Pravilo:** kad se `_process` pali i gasi po vidljivosti, sinhronizuj ga u `_ready` (ili na `NOTIFICATION_READY`), ne samo u `_init` / `ENTER_TREE` / `VISIBILITY_CHANGED`. Druga mogućnost je da `_process` sam provjeri uslov i ugasi se prvog frejma, kao `run_*` efekti i `home_gift_card`. Brza provjera: `hidden_work_probe.gd` nabroji čvorove koji rade a ne vide se.

## #153 — neprozirni ekran preko cijelog huba, a ispod sve radi i crta se

**Datum:** 2026-12-28 (build 24, [[05-technical/skriveni-posao-b24|skriveni-posao-b24]])
**Simptom:** dok je Settings otvoren preko polja, glavni thread je trošio ~1,7 ms i GPU ~9 ms po frejmu, a vidi se samo Settings.
**Uzrok:** Settings je dijete huba s neprozirnom pozadinom preko cijelog ekrana. Hub nije znao da je pokriven: polje se njihalo, ambijent i Pip su se vrtjeli i sve se crtalo ispod. Godot ne preskače crtanje onoga što je potpuno prekriveno.
**Rješenje:** kad je Settings potpuno gore (kraj ulaznog tweena), braća ispod njega (CanvasItem, niži z, prije njega u stablu) dobiju `process_mode = DISABLED` i `RenderingServer.canvas_item_set_visible(…, false)`. `visible` se ne dira, pa se `VISIBILITY_CHANGED` hookovi ne okidaju. `close()` sve vrati prije izlaznog slidea, pa se nastavi s iste faze. A/B: main 1,7 → 0,3 ms, GPU 9,0 → 2,3 ms. Slika dok je Settings gore je ista piksel po piksel. Test: `settings_cover_smoke`.
**Pravilo:**
- Ekran ili sheet koji je **potpuno** neproziran preko drugog sadržaja mora pauzirati ono ispod sebe dok je gore: process DISABLED zadržava fazu, a skrivanje u RenderingServeru štedi GPU bez okidanja logike vidljivosti.
- Ne pauziraj dok ekran ulazi ili izlazi, jer se tada ispod vidi.
- Ne diraj CanvasLayer i ono što je iznad prekrivača.
- Zvuk mora biti u autoloadu, inače bi ga pauza utišala.

## #211 — prekrivač u CanvasLayeru: „braća ispod" nisu sve što je ispod (Sound preko pauze u runu)

**Datum:** 2026-12-28 (build 24, [[05-technical/skriveni-posao-b24|skriveni-posao-b24]] § Krug 5)
**Simptom:** dok je Sound (Settings samo sa zvukom) otvoren preko pauze u runu, glavni thread je trošio ~1,2 ms i GPU ~5,0 ms po frejmu, a vidi se samo Settings. Popravka #153 tu nije radila ništa.
**Uzrok:**
- #153 je pauzirala samo braću ekrana u istom roditelju. U runu je ekran u `HUD/PopupRoot` (CanvasLayer 1), a run je ispod, u osnovnom canvasu. Tu je pozadina staze (`lane_background`), koja i na pauzi crta ambijent svaki frejm. To nisu braća ekrana, a crtaju se ispod jer je njihov sloj niži.
- Uz to je `sound_only` bio izričito isključen.

**Rješenje:** `_cover_below` se penje uz stablo do viewporta:
- na svakom nivou pauzira braću **prije** pretka u istom canvasu (z ne veći);
- preko granice CanvasLayera pauzira **sva** CanvasItem braća u nižem sloju;
- tu preskače podstablo s fizikom (`Player`, `World`), jer `PROCESS_MODE_DISABLED` vadi `CollisionObject2D` iz fizike (`disable_mode` REMOVE), a vraćanje bi ponovo okinulo `area_entered` za sve što se preklapa.

A/B: main 1,2 → 0,4 ms, GPU 5,0 → 1,6 ms. Slika je ista (0 piksela razlike), a run ostaje na pauzi s otvorenim menijem. Test: `settings_cover_smoke` (dio za run).
**Pravilo:**
- Ono što je ispod prekrivača su: braća prije njega, braća prije svakog njegovog pretka, i sve u nižim CanvasLayerima.
- Čvor s fizikom (ili njegovog pretka) ne pauziraj preko `process_mode` da bi uštedio crtanje. Preskoči ga, ili ga sakrij samo u RenderingServeru.

## #212 — `-s` skripta s klasom koja zavisi od autoloada: proba pokvari hub i daje lažne nalaze

**Datum:** 2026-12-28 (build 24, [[05-technical/skriveni-posao-b24|skriveni-posao-b24]] § Krug 5)
**Simptom:** prvi prolaz `hidden_work_probe` je javio 18–21 dugme `shop_buy_button.gd` u skrivenim tabovima Shopa koja vrte `_process`. U stderr je bilo `Compile Error: Identifier not found: SceneRouter (hub_pressable.gd)`, pa `Nonexistent function '_ready'` za `HubIconButton` / `HubTab`. U ispravnom prolazu tih „nalaza" nema.
**Uzrok:** proba je statički koristila `Guide.force_enabled`. `-s` skripta se kompajlira **prije** registracije autoloada, a `Guide` → `GuideOverlay` → `PopupButton` → `HubPressable` koristi autoload `SceneRouter`. `HubPressable` tada ostane nekompajliran do kraja procesa, pa sva dugmad huba (i Shopa) rade s pokvarenom skriptom.
**Rješenje:** klasa se u probi uzima u toku rada, `load("res://scripts/ui/guide/guide.gd")`, a static var preko `script.set("force_enabled", 1)`.
**Pravilo:**
- U `-s` dev skriptama (smoke, probe, bench) ne koristi klasu čiji lanac dolazi do autoloada: ni preko `class_name`, ni `preload` (i on se kompajlira odmah), ni kao statički tip. Uzmi je sa `load()` u toku rada (isto vrijedi za tipove, vidi napomenu u `settings_cover_smoke`).
- Ako stderr ima ijedan `Compile Error`, rezultate tog prolaza ne uzimaj.

## #155 — bench s razmakom `OS.delay_usec`: pola poziva odbije cooldown

**Datum:** 2026-12-28 (audit zvuka, `audio_burst_bench.gd`, [[zvuk-audit-b24]])
**Simptom:** `reward_tick` 30 puta svakih 45 ms (cooldown 30 ms) prođe samo 11–17 od 30 puta, a razmak u
zbiru izgleda tačno (30 × 45 ms ≈ 1,3 s). Prva verzija je čekala frejmove i bila još gora, jer headless frejm
na opterećenom laptopu traje 30–80 ms.
**Uzrok:** `OS.delay_usec` na Windowsu spava u koracima od ~15 ms, pa 45 ms ispadne kao 31 ili 62 ms.
Raspored je bio apsolutan (`start + i × razmak`), pa poslije kasnog poziva slijedi prekratak razmak
(< 30 ms) i cooldown ga odbije. Usput: `print()` u petlji košta 40–130 ms kad je izlaz preusmjeren, pa je i
debug ispis kvario razmak.
**Rješenje:** zadnjih 20 ms se čeka u petlji (`while Time.get_ticks_usec() < cilj`), a razmak se računa od
stvarnog prethodnog poziva (kao događaji u igri). Poslije toga prolazi 30/30.
**Pravilo:** u benchu koji mjeri vrijeme između poziva ne oslanjaj se na `OS.delay_usec` ni na frejmove;
koristi relativni raspored i čekanje u petlji, i ništa ne ispisuj unutar mjerene petlje.

## #156 — ffmpeg `ebur128`: momentary LUFS prazan bez `-v verbose`

**Datum:** 2026-12-28 (audit zvuka, mjerenje 63 efekta)
**Simptom:** `ffmpeg -hide_banner -nostats -i x.wav -af ebur128=framelog=verbose -f null -` daje samo sažetak
(I, LRA, vrh); redova `M: …` nema, pa je „najglasniji momentary” prazan za sve efekte. Mjerenje je trebalo
ponoviti (~5 min na opterećenom laptopu).
**Uzrok:** u ffmpeg 9 `framelog=verbose` piše redove na nivou loga `verbose`, a default nivo je `info`.
**Rješenje:** dodati `-v verbose`, i `apad=pad_dur=0.5` ispred `ebur128`, da i zvuk kraći od 400 ms dobije
bar jedan momentary prozor.
**Pravilo:** za LUFS kratkih zvukova uz momentary uvijek gledaj i mjeru generatora (150 ms, `sfx_gen.short_term_db`).
Momentary (400 ms) zvuk od 30–60 ms mjeri 4–7 LU niže nego što zvuči.

## #157 — pun bazen AudioManagera prekine fanfaru

**Datum:** 2026-12-28 (audit zvuka, `audio_burst_bench.gd` + simulacija, [[zvuk-audit-b24]] § 3)
**Simptom:** u rafalu (coini + tick + merge, svakih 6–8 ms) dok svira `purchase_ok`, `field_clear` ili
`unlock`, fanfara se prekine usred zvuka. Isto u 4 od 5 pokretanja i u simulaciji.
**Uzrok:** `AudioManager._voice_for`: kad je svih 12 playera zauzeto, uzme se onaj s najvećom pozicijom
reprodukcije, a to je najduži zvuk. Kategorija (`cat`) se ne gleda.
**Rješenje:** spremno na grani `claude/audio-z3-z4` (`cf6f5b7`), čeka odluku vlasnika (pitanje Z3 u
[[pitanja-zvuk-pokret-fps]], slušanje [[slusanje-z3-z4]]). Kad je bazen pun, prekida se najstariji `ui` /
`soft` / `game` glas, a `reward` / `big` (`KEEP_CATS`) samo kad sviraju svih 12. Bench: prije 3/3 pokretanja
s prekinutom fanfarom, poslije 0/4. GUT `test_audio_voices.gd` pada na starom kodu.
**Pravilo:** kad bazen glasova krade „najstariji”, najstariji je obično i najvažniji (fanfara traje 1–1,7 s,
a tick 0,1 s). Krađa mora gledati prioritet. Bench: `audio_burst_bench.gd`, red „storm + long sounds”.

## #214 — simulacija rafala s istim tonom svakog glasa precijeni glasnoću za ~3 dB

**Datum:** 2026-12-28 (slušanje Z3/Z4, `scripts/audio/listen_z3_z4.py`)
**Simptom:** audit ([[zvuk-audit-b24]] § 3) je izmjerio rafal coina na −8,5 dB (najglasnijih 150 ms), tj.
~6,5 dB iznad fanfare. Fajl za slušanje, koji svakom coinu daje nasumičan pitch kao igra, dao je −11,5.
**Uzrok:** `audit_burst_sim.py` je svakom pozivu davao sredinu raspona pitcha (`(min + max) / 2`). Kad lanac
dođe do vrha (7 polutonova), svi coini imaju potpuno isti ton i isti talas, pa se sabiraju koherentno.
U igri `randf_range(0.99, 1.01)` daje svakom glasu malo drugi ton i zbir je manji.
**Rješenje:** u `listen_z3_z4.py` je pitch nasumičan (isti niz za sve varijante). Za 24 pokretanja s
nasumičnim pitchem: danas −12,0 dB (raspon −12,2 do −10,8), +3,0 dB iznad fanfare. Brojevi u auditu su
ispravljeni (§ 3, ispravka); −8,5 ostaje kao najgori slučaj.
**Pravilo:** simulacija miksa mora imati istu slučajnost kao igra (pitch, varijante fajla). Sredina raspona
daje najgori slučaj, a ne tipičan zvuk. Izmjeri raspon preko više nasumičnih pokretanja.

## #215 — GUT: redoslijed glasova se ne može testirati po poziciji reprodukcije

**Datum:** 2026-12-28 (GUT za Z3/Z4, `test_audio_voices.gd`)
**Simptom:** test „u dugom rafalu je svaki coin na −6 dB” je pao: zbir je ostao +1,85 dB umjesto 0,0.
Bench je u isto vrijeme pokazao 0,0.
**Uzrok:** u testu se svi pozivi dese u istom frejmu, a Dummy driver miksa u velikim komadima.
`get_playback_position()` je zato isti (0) za sve glasove. `_voice_for` kod izjednačenja uzme prvi u bazenu,
pa se uvijek krade isti glas, a ne najstariji. Bench ide u stvarnom vremenu, pa tamo radi.
**Rješenje:** GUT provjerava samo ono što ne zavisi od pozicije (fanfara ostaje, koliko glasova svira,
jačina novog glasa, zbir ≤ +3,6 dB). Ponašanje kroz vrijeme mjeri `audio_burst_bench.gd`.
**Pravilo:** u GUT-u sa zvukom ne testiraj „najstariji glas” ni ništa što traži da pozicija napreduje.
Bez čekanja svi glasovi imaju istu poziciju, a i s čekanjem je pozicija gruba.

## #216 — GUT: `-gtest=<putanja>` pokrene svih ~560 testova

**Datum:** 2026-12-28 (GUT za Z3/Z4)
**Simptom:** `gut_cmdln.gd -gexit -gtest=res://test/unit/test_audio_voices.gd` je pokrenuo cijeli paket
(560 testova, ~4 min) umjesto jedne skripte.
**Uzrok:** `.gutconfig.json` zadaje `dirs: ["res://test/unit"]`, a `-gtest` skriptu doda na taj spisak,
umjesto da ga zamijeni.
**Rješenje:** za jednu skriptu koristi `-gselect=test_audio_voices` (ime bez putanje). Tada ide samo ta
skripta (10 testova, ~30 s).
**Pravilo:** za brzu provjeru jedne GUT skripte koristi `-gselect`, a cijeli paket pokreni jednom na kraju.

## #134 — smoke puni vreću sjemenom jedne sezone, a aktivna je druga: tap na korpu otvori vrata

**Datum:** 2026-12-27 (`audio_smoke`, grana `claude/redesign-sfx-dc426e` na osnovi builda 24)
**Simptom:** „pour should play pour + seed_land (["ui_open"])" — tap na korpu u Areni otvori modal vrata umjesto sipanja. Pada na kopiji odigranog savea; na čistom saveu (`release-check`) prolazi, pa je izgledalo kao kvar builda 24.
**Uzrok:** smoke stavi `seed_bag` s Country Bloom sjemenom, ali vrata Arene od P11-C broje samo sjeme **aktivne** sezone (`mergeable_seed_count()` → `active_season_bag()`). Na saveu s aktivnom `amber_canopy` to je 0, pa `_on_bag_clicked` pozove `_show_arena_gate()` (`ui_open`). Igra radi kako treba.
**Rješenje:** smoke prije Arene postavi `active_season_id = "country_bloom"`, uz sjeme te sezone (kao što je već radio prije runa). A/B: stari smoke na istom saveu pada, novi prolazi i na odigranom i na čistom saveu. Ista grana: provjera pozadinskog učitavanja čeka uslov (red prazan; pada tek ako 15 s nijedan fajl nije gotov ili ukupno > 120 s) umjesto fiksnih 8 s, koje su padale na opterećenom laptopu.
**Pravilo:** smoke koji puni vreću, stash ili polje sjemenom određene sezone postavlja i `active_season_id` na tu sezonu. Smoke ne smije zavisiti od toga koja je sezona aktivna u saveu na kojem se vrti.

## #201 — postepena priprema (`begin_theme` … `finish_theme`) nije znala za noviji `apply_theme`: stara sezona može prepisati noviju (`LaneBackground`)

**Datum:** 2026-12-28 (FPS b24, krug 5; review `sljedeci-build/review-bug-security.md` N-09)
**Simptom (uspavano: igra ovaj API još ne zove, koristiće ga redizajn):** snimak runa u Looksu pokrene `begin_theme(amber_canopy)`. Igrač u međuvremenu promijeni aktivnu sezonu, pa `apply_theme()` nacrta novu. Zatim `finish_theme()` vrati Amber stazu.
**Uzrok:**
- `apply_theme` (jednokratna gradnja) nije dirao pripremu u toku (`_next`). `finish_theme` je poslije njega zamijenio noviji kit starijim.
- `begin_theme()` bez sezone uzme aktivnu sezonu u trenutku poziva. Ako se aktivna promijeni prije `finish_theme`, ugradi se zastarjela.

**Rješenje:**
- `apply_theme` na početku poništi pripremu (`_next = {}`): zadnji zahtjev pobjeđuje.
- `begin_theme()` bez sezone zapamti da prati aktivnu (`follow`). `finish_theme` tada provjeri da je pripremljena sezona još aktivna, a ako nije, gradi aktivnu (`apply_theme`).
- Izričita sezona (`begin_theme(id)`) ostaje ona koja je tražena.

**Provjereno:** GUT `test_stepwise_builds`, +3 testa:
- `apply_theme` poništi pripremu u toku;
- promjena aktivne sezone prije `finish_theme` → kit nove aktivne;
- izričita sezona ostaje.

Stara verzija pada na prva dva. Postojeći testovi (postepeno `==` jednokratno) prolaze.

**Pravilo:** kad ista stvar ima postepeni i jednokratni put, oba dijele jedno stanje „šta je zadnje traženo". Jednokratni poziv poništi postepeni u toku, a postepeni na kraju provjeri da je njegov zahtjev još važeći.

## #202 — korutina i statična zastavica: čvor izađe iz stabla i vrati se usred `await`, pa peku dva (`ArenaChipBake`)

**Datum:** 2026-12-28 (FPS b24, krug 5; review `sljedeci-build/review-bug-security.md` N-10)
**Simptom (uspavano: stranice huba se danas ne vade iz stabla):** domaćin bakea (stranica Arene) izađe iz stabla i vrati se usred pečenja. `ensure()` pokrene drugi baker, pa oba pišu u `_cache` i svaki pravi svoj SubViewport.
**Uzrok:**
- `_exit_tree` spusti statični `_baking`, a korutina `bake()` čeka `process_frame` / `frame_post_draw`. Ako je čvor tada opet u stablu, nastavi, jer je `is_inside_tree()` jedina provjera.
- Stari baker koji se probudi van stabla spusti `_baking` i dok novi peče. Sljedeći `ensure()` bi tada pokrenuo i treći.

**Rješenje:** broj bakea (statični `_gen`), a svaki baker pamti svoj (`_my_gen`).
- Poslije svakog `await` ide `_still_current()`:
  - ako je u međuvremenu pokrenut noviji bake, stari se ukloni (`queue_free`) i ne dira `_baking`;
  - ako je van stabla, stane (kao i ranije).
- `_exit_tree` spušta `_baking` samo za zadnji pokrenuti bake.
- Baker koji se vrati u stablo a niko ne pozove `ensure()` peče dalje kao i ranije.

**Provjereno:** GUT `test_arena_chip_bake`, 3 testa (headless nema `frame_post_draw`, pa test broji bakere i viewporte):
- povratak u stablo pa `ensure()` → radi jedan baker s jednim viewportom (stara verzija: 2 i 2);
- stari baker van stabla ne spušta zastavicu novom i ukloni se;
- izlazak usred pečenja → `ensure()` kreće iznova.

Stara verzija pada na prva dva.

**Zamka u testu:** `wait_frames()` u GUT-u broji fizikalne frejmove, a ne `process_frame`. Kad je frejm dug (CPU 100 %), Godot u jednom frejmu odradi više fizikalnih koraka, pa `wait_frames(4)` može završiti prije ijednog `process_frame`. Prva verzija testa zato nije vidjela nijedan nastavak korutine (0 viewporta i u staroj i u novoj verziji). Test sada čeka `get_tree().process_frame`.

**Pravilo:**
- Korutina koja preživi `await` provjeri da je i dalje važeća (broj generacije), ne samo `is_inside_tree()`: čvor se može vratiti u stablo.
- Statičnu zastavicu „posao u toku" mijenja samo zadnji pokrenuti posao.
- U GUT-u za kod koji čeka `process_frame` čekaj `get_tree().process_frame`, ne `wait_frames()`.

## #235 — paralelne grane uzmu iste brojeve u katalogu: build 23 #130–#134 se sudario s memorijom, FPS-om i zvukom

**Datum:** 2026-12-28 (integracija sljedećeg builda, [[06-production/sljedeci-build/integracija|integracija]])
**Simptom:** poslije spajanja grane `claude/b23-review-fixes` katalog je imao po dva unosa #130, #131, #132, #133 i #134. Git je pokazao samo sukob teksta u katalogu; reference u kodu (`# katalog #131`) i testovima su pokazivale na pogrešan unos.
**Uzrok:** brojevi su bili podijeljeni po granama (memorija #128–#131 i #133, FPS #132, zvuk #134), ali je pregled builda 23 uzeo sljedeće slobodne brojeve na svojoj osnovi (#130–#134), ne iz podjele.
**Rješenje:** unosi pregleda builda 23 su prenumerisani na **#230–#234**. Promijenjene su i sve reference: `pregled-koda.md`, `wip/b23-review-fixes.md`, komentari u `daily_gift.gd`, `main_menu.gd`, `meadow_trophy_badge.gd`, `season_stage.gd`, testovi i smokeovi. Red **Datum** svakog unosa kaže i bivši broj.
**Pravilo:**
- Poslije svakog spajanja provjeri duple brojeve: `grep -o '^## #[0-9]*' greske-katalog.md | sort | uniq -d` (mora biti prazno).
- Prenumeriši granu koja nije uzela svoj dio podjele, i to u cijelom stablu (`git grep -n '#13[0-4]'`), ne samo u katalogu.

## #236 — spajanje bez sukoba, a smoke se ne parsira: jedna grana obriše pomoćnu funkciju koju druga tek počne zvati

**Datum:** 2026-12-28 (integracija sljedećeg builda)
**Simptom:** poslije spajanja FPS grane `daily_gift_smoke` je pao s `Parse Error: Function "_wait()" not found`. Git nije javio nijedan sukob u tom fajlu.
**Uzrok:** FPS grana je zamijenila fiksna čekanja (`_wait(sec)`) čekanjem stanja (`SmokeWait`, #145) i obrisala `_wait`. Pregled builda 23 je u isti smoke dodao četiri nova `_wait(...)`, u drugim redovima. Tekstualno se spaja čisto, a skripta je pokvarena.
**Rješenje:** četiri poziva idu kroz `SmokeWait.until(...)` sa stanjem koje se čeka (poklon uzet i prozor otvoren, naslov „Welcome back!“). Jedno namjerno čekanje vremena (0,6 s ulaza) je `SmokeWait.until_game(func() -> bool: return false, …)` s komentarom (commit `763eec9`).
**Pravilo:** poslije spajanja pokreni smokeove fajlova koje su mijenjale **obje** grane, ne samo one iz sukoba. Za svaku funkciju koju grana briše uradi `git grep` po spojenom stablu.

## #237 — smoke ispiše „ime: OK“, a smoke-all traži „ime OK“: test koji prolazi se vodi kao pao

**Datum:** 2026-12-28 (integracija sljedećeg builda)
**Simptom:** `smoke-all` je za `run_golden_bush_smoke` i `run_near_miss_smoke` javljao `no OK line`, a u logu je stajalo `run_golden_bush_smoke: OK` i exit 0.
**Uzrok:** `smoke-all.ps1` traži red `<ime> OK` (ili `<ime s razmacima> OK`). Dvotačka između imena i OK ne odgovara uzorku. Oba smokea iz builda 24 su tako ispisivala od početka.
**Rješenje:** oba ispisuju `<ime> OK` ili `<ime> FAILED`.
**Pravilo:** zadnji red smokea je tačno `<ime_smokea> OK` (ili `FAILED`). Novi smoke prvi put pokreni kroz `smoke-all -Filter`, ne samo direktno.

## #238 — „sjemenka sedmice“ se računa iz liste koja raste usred sedmice: izbor skoči na drugu vrstu

**Datum:** 2026-12-28 (pregled koda build 24 #3, [[06-production/build-24/sjemenka-sedmice|sjemenka-sedmice]])
**Simptom:** nov igrač u ponedjeljak ima Barn Tulip kao sjemenku sedmice. U srijedu otključa Sunfence, a naljepnica na Homeu, oznaka u Journalu i bonus ×1,5 pređu na drugu vrstu.
**Uzrok:** `seed_for_season` je svaki put računao `posmod(formula sedmice, broj kandidata)`. Kandidati su samo otključane ★2 / ★3 vrste, pa se broj kandidata mijenja kad se vrsta otključa.
**Rješenje:** prvi izbor u sedmici se pamti po sezoni (`weekly_seed.picks_week` / `picks`, u saveu; stari save učita prazno). Važi dok je vrsta kandidat. Nova sedmica bira iz pune liste. Test je `test_unlock_mid_week_keeps_the_seed`.
**Pravilo:** dnevni ili sedmični izbor iz liste koja se u tom periodu može promijeniti (otključavanje, kupovina, novi sadržaj) se zapamti i spremi pri prvom prikazu, ne računa se ponovo.

## #239 — dva tweena na istom svojstvu: pobijedi onaj koji završi zadnji, ne onaj koji je zadnji pokrenut

**Datum:** 2026-12-28 (pregled koda build 24 #9)
**Simptom:** sjemenka koju igrač spasi od Nibbsa vrlo brzim tapom ostane podignuta i nagnuta na polju (skala 1,12, −3°), kao da je još u prstu.
**Uzrok:** spašavanje je vodilo skalu i nagib u `_fx_tween` (0,15 s). Puštanje (`_end_drag`) ubije samo `_pose_tween` i pokrene novi (0,12 s do 1,0 / 0°). Oba rade, a `_fx_tween` završi kasnije i zadnji upiše pozu u prstu.
**Rješenje:** skala i nagib idu samo kroz `_pose_tween` (koji `_end_drag` zamijeni). `_fx_tween` vodi samo providnost. Test je `test_quick_tap_rescue_lands_flat`.
**Pravilo:** jedno svojstvo čvora (scale, rotation, position) ima jednog vlasnika tweena. Ako ga dva efekta mijenjaju, idu kroz istu funkciju koja ubije prethodni tween tog svojstva.

## #160 — smoke ne prevodi: `class_name` iz igre vuče autoload kroz zavisnosti

**Datum:** 2026-12-25 (build 24 § 12.5, `field_pip_holds_loot_smoke`)
**Simptom:** `Compile Error: Identifier not found: IAPManager` u `ui_shop_v2.gd`, pa `Failed to compile depended scripts` za `ui_coin_price.gd`, `need_coins_bubble.gd` i sam smoke; smoke se ne pokrene („script error“, 0 provjera).
**Uzrok:** isto kao #108, ali bez `preload`: smoke je direktno pisao `NeedCoinsBubble.MARGIN`. Ime klase (`class_name`) u `-s` skripti se prevodi prije autoloada, a `NeedCoinsBubble` → `UiCoinPrice` → `UiShopV2` zove `IAPManager` po imenu.
**Rješenje:** konstante oblačića smoke čita u `_run` iz `load("res://scripts/ui/need_coins_bubble.gd").get_script_constant_map()`.
**Pravilo:** u SceneTree smokeu se ni `class_name` iz igre ne koristi direktno ako ta klasa (i preko zavisnosti) zove autoload — učitaj skriptu u `_run` (`load`) ili čitaj s čvora u stablu. Klase bez autoloada (`UiHomeV3`, `SeasonCatalog`) su OK.

## #161 — smoke mjeri trajanje igre zidnim satom × time_scale

**Datum:** 2026-12-25 (build 24 § 12.5, `field_pip_holds_loot_smoke`, „hold should end after 20 s“)
**Simptom:** pod opterećenjem (11 smokeova zaredom, 3 druge sesije s Godotom) držanje je izmjereno kao 32,6 s umjesto 20 s, a tap usred držanja nije pokrenuo reakciju.
**Uzrok:** smoke je trajanje računao kao stvarno vrijeme × `Engine.time_scale`, a polje broji fizičke frejmove (`_physics_process`, najviše 8 po frejmu) — kad frejm traje 100+ ms, sat polja zaostaje za zidnim satom. Tap je trajao duže od `TAP_MS` (650 ms), pa je bio „dugi pritisak“.
**Rješenje:** smoke čita sat polja (`pip_life().clock`) prije i poslije i traži 19–21,5 s; tap se ponovi jednom ako je trajao > 600 ms i ništa se nije desilo (kao u `field_harvest_smoke`).
**Pravilo:** trajanje u igri mjeri satom koji igra stvarno broji, ne zidnim satom; pravi tap u smokeu pod opterećenjem može postati dugi pritisak — provjeri posljedicu i ponovi jednom.

## #180 — test očekuje „No ad · Retry" poslije reklame koju je igrač sam zatvorio

**Datum:** 2026-12-25 (build 24, J2 rewarded mjesta, `test_ad_placements.gd`)
**Simptom:** GUT `test_chest_ad_closed_early_keeps_claim` pada: poslije `on_closed` bez `on_earned` dugme je `ready` („×2 coins"), a test očekuje `none` („No ad · Retry").
**Uzrok:** igra radi ispravno, test je pogrešno pretpostavio tok. Igrač zatvori reklamu prije kraja → `rewarded_failed(p, "not_earned")` postavi `none`, ali `AdManager` odmah učitava sljedeću reklamu (`_preload_rewarded`). Lažni backend je učita uspješno → `rewarded_ready` → ekran vrati ponudu (isto kao plijen od builda 21).
**Rješenje:** test provjerava `ready`, nedupliran čip i Claim. Poseban test pokriva `none`: lažni backend tada ne učita sljedeću reklamu (`rewarded_load_ok = false`).
**Pravilo:** u testu rewarded toka svaki neuspjeh prati preload sljedeće reklame. Stanje „No ad" se vidi samo ako i preload padne. Lažni backend podesi za oba koraka.

## #181 — novi smoke ne prevodi, a `smoke-all` javi samo „timeout" poslije 7 min

**Datum:** 2026-12-25 (build 24, J2, `rewarded_spots_smoke`)
**Simptom:** `smoke-all.ps1 -Filter rewarded_spots` → `FAIL rewarded_spots_smoke (421s) timeout`. Nema poruke o grešci, a smoke je trebao trajati oko minute.
**Uzrok:** ponovo #108. Smoke je po imenu koristio `UiShopV2` (koji zove `IAPManager`) i `LevelPathRewardPopup` (koji zove `GameState`). SceneTree skripta se prevodi prije autoloadova → `Compile Error` → `_initialize` se nikad ne pozove, nema `quit()`, i proces čeka do timeouta runnera.
**Rješenje:** te skripte se učitavaju u `_run` (`load(...)`), konstante idu kroz `get_script_constant_map()`, a popup se pravi s `_popup_gd.new()`. Ime `UiPopups` je sigurno (koristi ga i `loot_ad_retry_smoke`).
**Pravilo:** kad `smoke-all` javi `timeout` za novi smoke, prvo otvori njegov log u `%TEMP%\mm_smokes_*\<ime>.log` i traži `Compile Error`. U novom smokeu nijedno ime klase čija skripta (i preko zavisnosti) zove autoload — vidi #108.

## #203 — osvježavanje skrivenog sheeta i isti stilovi iznova: 6–9 ms u frejmu otvaranja polja

**Datum:** 2026-12-29 (FPS b24, krug 7, `fps-optimizacija-b24.md` izmjena 24)
**Simptom:** otvaranje Home polja: `sync_content` ~16 ms, od toga `sync_field_backdrop` 6,7–9,1 ms. I frejm poslije je duži.
**Uzrok:**
- `sync_field_backdrop` je pri svakom otvaranju osvježavao Boosts sheet: kartice, pilulu naslova, napomenu. Sheet je tada skriven, a otvaranje sheeta ga ionako osvježi.
- Donji red polja je svaki put iznova dobijao isti stylebox, font i labelu.
- Svaki `add_theme_*_override` javi `NOTIFICATION_THEME_CHANGED` čvoru. Labela ponovo oblikuje tekst, a kontejneri se preračunavaju i u sljedećem frejmu.

**Rješenje:**
- `_refresh_field_upgrades(even_hidden := false)` ne dira skriven sheet, a `_open_upgrades_sheet` zove s `true`.
- Donji red se stilizuje samo kad se promijeni labela.
- Rezultat: `sync_content` 15,9 → 9,9 ms, `home_open_close` p99 frejma 51,6 → 28,6 ms.

**Pravilo:**
- Funkcija osvježavanja koja se zove na prelazu ne postavlja theme override koji se nije promijenio. Zapamti ključ (labela, sezona) i preskoči ako je isti.
- Skriven panel osvježi kad se otvara, ne kad se otvara ekran ispod njega.
- Smoke neka provjeri da otvoreni panel pokazuje stanje promijenjeno dok je bio skriven.

## #204 — lambda na signalu `RenderingServer` drži RefCounted objekat: pad pri izlazu (0xC0000005)

> Brojeve #204–#206 je dodijelio koordinator sesija; #133–#203 su na drugim granama.

**Datum:** 2026-12-28 (FPS redizajna, krug 5, [[../../04-experience/ui-redesign/fps-budzet-godot|fps-budzet-godot]] § 14)
**Simptom:** bench napiše sve rezultate (CSV, JSON), pa proces padne pri izlazu s 0xC0000005. Pada i laptop skripta (`-s`) i dev scena za telefon. Prije izdvajanja jezgra bencha u `RefCounted` (`redesign_bench_runner.gd`) nije padao.
**Uzrok:** jezgro spoji lambdu na `RenderingServer.frame_pre_draw` (u jednom načinu i na `frame_post_draw`). Lambda drži `self`, a signal servera drži lambdu, pa objekat ne umre ni kad posao završi (krug signal → lambda → objekat). Server pri gašenju procesa još drži Callable objekta koji se gasi.
**Rješenje:** Callable lambde se čuva u varijabli, a na kraju posla se odspoji (`disconnect`) i obriše (`_cb = Callable()`). Poslije toga oba puta izlaze s 0, a poruke o curenju su iste kao prije.
**Pravilo:** lambda koju `RefCounted` objekat spoji na signal singletona (`RenderingServer`, `Engine`, autoload) se uvijek odspoji kad posao završi. Signal singletona živi do kraja procesa i drži sve što lambda drži.

## #205 — dev scena i `-s` skripta ne vide istu igru: vodič (Guide), i ime klase u preloadu ruši hub

**Datum:** 2026-12-28 (FPS redizajna, krug 5, [[../../04-experience/ui-redesign/fps-budzet-godot|fps-budzet-godot]] § 14.1)
**Simptom:** isto mjerenje osnovice (pravi hub) u dev sceni za telefon ima +4–10 draw callova i +0,5–1,1 ms GPU-a u odnosu na laptop skriptu (`-s`), u sva 3 kruga A/B. Prvi pokušaj ispravke (`Guide.force_enabled = 0` u jezgru bencha) je pod `-s` srušio hub: 266 grešaka `_super_implicit_constructor: Parameter "p_script->implicit_initializer" is null` i `HubTab._ready: Nonexistent function '_ready'`. U dev sceni je isti kod radio.
**Uzrok:**
1. `Guide.enabled()` vraća `false` kad je u argumentima `-s` / `--script`, da overlay ne smeta smoke testovima. U sceni je vodič uključen, pa je hub nacrtao lekciju „home_*" (`GuideLayer`, CanvasLayer, 7 čvorova). Nađeno poređenjem stabla huba (`MM_DUMP_TREE`): razlika je bila samo `GuideLayer` i lijeno građeni pregledi na skrivenom Looks tabu.
2. Ime klase `Guide` u skripti koju `-s` skripta preloada (`const RUNNER := preload(...)`) se rješava dok se glavna skripta kompajlira, prije nego što su globalne klase spremne. `guide.gd` povuče `GuideOverlay` i skripte huba, i one ostanu poluučitane.
**Rješenje:** jezgro na početku mjerenja postavi env `MM_GUIDE=0` (`Guide.enabled` ga čita), a na kraju vrati staru vrijednost. Bez imena klase. Poslije toga je draw isti u svih 11 grupa, a GPU ×1,00–1,05 (A/B 3 kruga).
**Pravilo:**
- Dev scena i `-s` alat se razlikuju u svemu što čita `OS.get_cmdline_args()`. Prije poređenja uporedi bar draw callove, a bolje stablo čvorova.
- U skripti koju `-s` skripta preloada ne koristi imena klasa igre koja vuku UI (Guide i sl.). Koristi env prekidač ili `load()` u toku rada.

## #206 — ETC2 / ASTC tekstura na laptopu: Godot je raspakuje uz grešku po teksturi

**Datum:** 2026-12-28 (FPS redizajna, krug 5, [[../../04-experience/ui-redesign/fps-budzet-godot|fps-budzet-godot]] § 14.3)
**Simptom:** bench s `MM_VRAM=etc2` (pečene teksture kompresovane prije prikaza) na laptopu završi s exit 2. Log ima 61× `Image format ETC2_RGB8 / ETC2_RGBA8 not supported by hardware, converting to RGBA8` (`texture_storage.cpp:987`), jednom po teksturi.
**Uzrok:** AMD iGPU (OpenGL 3.3) nema ETC2 ni ASTC. Godot takvu teksturu pri uploadu raspakuje u RGBA8, tako da memorija ne padne, a svaka tekstura ispiše grešku. Na telefonu je obrnuto: S3TC i BPTC nisu podržani.
**Rješenje:** bench pita `RenderingServer.has_os_feature("etc2" | "astc" | "s3tc" | "bptc")`. Format koji GPU ne podržava ostavi kao RGBA8 i kaže to u infou („GPU podržava etc2: ne (ostalo RGBA8, nije mjereno)"). Ne mjeri se, i nema greške.
**Pravilo:**
- VRAM-kompresovane teksture igre se uvoze za oba skupa formata. U projektu je `import_etc2_astc=true` za telefon, a S3TC / BPTC za desktop su podrazumijevani. Ne ručno samo jedan.
- Mjerenje memorije kompresovanih tekstura ima smisla samo na GPU-u koji taj format čita.
- Kompresija mijenja veličinu slike čija strana nije višekratnik bloka. S3TC, BPTC i ETC2 je dopune do višekratnika 4, ASTC je skalira (1411 → 1412). Pečene slike peci u višekratniku 4.

## #240 — dvije grane bez sukoba, a popravka jedne tiho prestane raditi: N-20 zavisi od `quit_on_go_back`, Q-02 ga isključi

**Datum:** 2026-12-31 (integracija sljedećeg builda)
**Simptom:** nijedan test ne pada. Na telefonu bi drugi Back na Homeu ugasio igru bez zakazanih podsjetnika (G5), iako obje grane imaju svoje testove zelene.
**Uzrok:** review N-20 (`reminders.gd`) zakazuje podsjetnike na `NOTIFICATION_WM_GO_BACK_REQUEST` samo kad je `get_tree().quit_on_go_back` uključen, jer se na Androidu plugin odjavi PRIJE nego autoload izađe iz stabla. QA Q-02 (`back_nav.gd`, #421) je pisan od starijeg koda: postavi `application/config/quit_on_go_back=false` i gasi igru sam kroz `get_tree().quit()`, računajući na `_exit_tree` — upravo put koji N-20 kaže da na Androidu ne radi. Git spoji oba fajla čisto; N-20 test i dalje prolazi jer sam uključi `quit_on_go_back`.
**Rješenje:** `BackNav.quit_game()` prvo zove `Reminders.leave()` (dok je plugin živ), pa `quit()`. GUT `test_reminders.test_back_nav_quit_schedules_before_quit`: u trenutku `quit` su već zakazana 2 podsjetnika, a plan ostaje i kad se plugin oslobodi prije `_exit_tree`. A/B: bez poziva `leave()` test pada. Jednom, ne dvaput: poslije `quit()` stižu i `APPLICATION_PAUSED`, `WM_CLOSE_REQUEST` i `_exit_tree`, a čuvar `_left` u `leave()` ih propusti bez novog brisanja i zakazivanja — GUT `test_back_nav_quit_schedules_once` (A/B: bez čuvara 4 brisanja umjesto 1).
**Pravilo:** kad grana mijenja globalnu postavku ili tok (ovdje `quit_on_go_back`, način gašenja), `git grep` po spojenom stablu za sve što tu postavku čita — popravka druge grane može zavisiti od starog ponašanja, a njen test ga sam postavlja pa ne vidi promjenu.

## #241 — dva kruga `smoke-all` u istoj sekundi dijele folder i APPDATA: test čita save koji drugi upravo piše

**Datum:** 2026-12-31 (integracija sljedećeg builda)
**Simptom:** `season_sync_smoke` je pao s „save unreadable" (`JSON.parse_string` vratio null, „Error at line 0") usred inače zelenog kruga. Sam, tri puta zaredom: OK. U folderu kruga su bili i logovi smokeova koje taj krug nije pustio (`collection_journal_smoke`, `journal_*`, `premium_motif_smoke`).
**Uzrok:** `smoke-all.ps1` je folder kruga zvao samo po vremenu do sekunde (`%TEMP%\mm_smokes_yyyyMMdd_HHmmss`), a `New-Item -Force` ne javlja da folder već postoji. Druga sesija je u istoj sekundi pokrenula svoj krug (drugi worktree), pa su oba Godota radila u istom `appdata_0`: dok je jedan pisao `player_save.json` (tmp → .bak → preimenovanje), drugi ga je čitao prazan. Sa više sesija i čuvarom koji pušta Godote u istom trenutku (kad `ok_godot` postane true) to više nije rijetko.
**Rješenje:** `New-SmokeRunRoot` u `scripts/godot-lib.ps1`: ime ima i PID (`mm_smokes_<vrijeme>_<pid>`), a isti proces dva puta u sekundi dobije `_2`, `_3`. `smoke-all.ps1` ga koristi. `scripts/godot-lib-test.ps1` (bez Godota): dva poziva odmah jedan za drugim daju dva nova foldera, ime ima PID. A/B: staro ime pada na 2 provjere (isti folder).
**Pravilo:** privremeni folder koji alat dijeli s drugim pokretanjima (APPDATA, logovi, export) dobija ime koje je jedinstveno po procesu (PID ili GUID), ne samo po vremenu — paralelne sesije kreću u istoj sekundi kad im kapija javi „slobodno".

## #242 — Back na novom sheetu, a BackNav ga ne vidi: Q-02 je pisan prije U0a, sheet zatvori sebe, BackNav ode dalje

**Datum:** 2026-12-31 (integracija sljedećeg builda, statički pregled QA / review / FPS 8 poslije spajanja)
**Simptom:** nijedan test ne pada. Na telefonu: na Shopu s otvorenim sheetom (U2 Looks, U3a Merge Hint, U3b Boosts) jedan Back zatvori sheet i prebaci na Home; na Homeu s Boosts sheetom (U3b) Back zatvori sheet i pokaže „Press back again to exit", pa drugi Back ugasi igru umjesto da ostane na Homeu.
**Uzrok:** QA Q-02 (`BackNav`) i redizajn U0a (`ShopSheet`) su pisani odvojeno. Back stiže prvo autoloadu (BackNav zapamti stanje, odluka na kraju frejma), pa ekranima. Svaki stari sheet (Ormar, detalj cvijeta, Settings) javlja `SceneRouter.note_back_handled()` i ima svoju grupu u `BackNav.page_idle()`; `ShopSheet` (U0a) se zatvara na `WM_GO_BACK_REQUEST`, ali ne javlja ništa, a `shop_sheet_open` BackNav ne gleda. Git nije javio sukob (različiti fajlovi), a testovi obje grane su prolazili.
**Rješenje:** `ShopSheet._notification` zove `SceneRouter.note_back_handled()` prije `close()`; `BackNav.page_idle()` vraća false dok postoji čvor u grupi `shop_sheet_open` (`G_SHOP_SHEET`). GUT `test_back_nav_shop_sheet` (3 testa: otvoren sheet nije „mirna" stranica; Back na Shopu zatvori samo sheet; Back na Homeu zatvori sheet bez toasta za izlaz) i korak 3b u `back_button_smoke` (pravi hub, Back kroz cijelo stablo). A/B: sa starim `shop_sheet.gd` i `back_nav.gd` GUT 799 / 802 (padaju tačno 3 nova testa), s popravkom 802 / 802; `back_button_smoke` sa starim kodom pada tačno na koraku 3b (4 provjere), s popravkom OK. Smoke ide kroz `load()` (#250): `ShopSheet` koristi autoload, pa ga SceneTree skripta ne smije imenovati.
**Pregledano i bez sukoba (isti pregled):** Q-12 (Gift pločica preko ponoći) i N-23 koriste isti `game_day()`; Q-04 kuka `on_meta_page_left` se i dalje zove iz huba poslije U0a / U0b; FPS 8 `BOOT_PAGES` ide preko `MetaHubPages` konstanti, pa prati U0a raspored; Q-05 (pauza na gubitak fokusa) ne sreće rewarded oglase — Revive i dupli plijen su na ekranu plijena, run je tada završen; dvostruko zakazivanje podsjetnika na izlazu Backom — vidi #240.
**Pravilo:** svaki novi sheet / prozor koji zatvara sebe na Back mora (1) javiti `SceneRouter.note_back_handled()` i (2) biti u grupi koju `BackNav.page_idle()` gleda. Za talas 2: U3b pregled traka je `ShopSheet` (pokriven); na Homeu je dijete Boosts sheeta, koji se zatvara u `main_menu.on_meta_page_left()` (Q-04) i pri tome zatvori i pregled — provjereno poslije spajanja U3b. Back na pregledu iznad Boosts sheeta: #243.

## #243 — Back na sheetu koji je dijete drugog sheeta: roditelj dobije Back prvi i zatvori oba (Q-02 uz U3b)

**Datum:** 2026-12-31 (integracija sljedećeg builda, spajanje U3b)
**Simptom:** na Homeu: Boosts sheet → tap na karticu (U3b pregled traka) → Android Back zatvori i pregled i Boosts sheet; sljedeći Back zatvori polje sezone. Testovi obje grane su prolazili (U3b je od `2bd8bff`, prije QA Q-02).
**Uzrok:** Back (`NOTIFICATION_WM_GO_BACK_REQUEST`) ide kroz stablo od korijena, roditelj PRIJE djece (`propagate_notification`). Q-02 `main_menu._close_sheet_on_back` zatvara Boosts sheet (`_close_upgrades_sheet`, koji zatvori i pregled) i javi `note_back_handled`; U3b pregled (`BoostTrackSheet`, ShopSheet) je dijete `UpgradesOverlay`a, pa je zatvoren prije nego Back stigne do njega.
**Rješenje:** `_close_sheet_on_back` prvo pita za otvoren pregled (`_boost_preview`): zatvori samo njega i javi `note_back_handled`. `back_button_smoke` korak 4: pregled iznad Boosts sheeta — Back zatvori samo pregled, Boosts sheet i polje ostaju. A/B: bez popravke smoke pada („Back on the track preview must keep the Boosts sheet open", pa lanac: sljedeći Back zatvori polje), s popravkom OK.
**Pravilo:** kad je sheet dijete drugog sheeta ili ekrana koji obrađuje Back, roditelj prvi dobije Back: on mora pitati ima li otvoreno dijete iznad sebe i zatvoriti samo njega. Ne računati da dijete „prvo" vidi Back — vidi ga zadnje.

## #244 — dva paketa, dva ključa: jedan traži karticu po traku, drugi je pamti po id-u reda; smoke tiho pravi svoju

**Datum:** 2026-12-31 (integracija sljedećeg builda, U3a + U3b se prvi put sreću)
**Simptom:** nijedan test ne pada. U3b smokeovi (`touch_scroll_boosts`, `boost_same_level`, `boost_missing_to_camp`) za Shop kartice `automerge`, `loot` i `twin` nisu našli pravu karticu na stranici Boosters, pa su napravili svoju (`make_shop_card`) — testirali su karticu koje na tom mjestu u igri nema. Samo `magnet` je bio pravi.
**Uzrok:** U3a (`shop_page_boosters.gd`) pamti kartice po id-u reda kataloga (`auto_merge`, `loot_boost`, `twin_seeds`), a U3b smokeovi pitaju `get_card(<trak>)`; isti su samo za `magnet`. Paketi su testirani odvojeno (U3b bez U3a, rezerva je tada bila namjerna), pa razlika nije mogla pasti.
**Rješenje:** `get_card(id)` prima i ime traka (`BoosterCatalog.row_for_track`). Novi `shop_boost_tracks_smoke` (pravi hub, bez rezerve): svaki red s trakom je `BoostTrackCard` tog traka, vidljiv, u redu kataloga; `get_card(id reda)` i `get_card(trak)` daju isti čvor; tap prstom (TouchDrive) na Magnet otvori pregled u Shop školjci; Back zatvori samo pregled (#242). A/B: bez popravke pada tačno na 3 traka (`automerge`, `loot`, `twin`), s popravkom OK.
**Pravilo:** rezerva u testu („nema prave stvari → napravi svoju") je u redu dok drugi paket ne postoji, ali kad se paketi sretnu, test ugovora mora ići bez rezerve — inače prolazi bez onoga što provjerava.

## #245 — odobrena izmjena jednog paketa (O1) probudi stari kod koji ne zna za pravilo memorije (D4)

**Datum:** 2026-12-31 (integracija sljedećeg builda, krug poslije U4-b)
**Simptom:** `low_ram_atlas_smoke` pada: u „malom RAM" načinu (`LowRamMode`) na Homeu je u kešu UiPipa i atlas skina Blossom, ne samo nošenog („Home: only the equipped skin classic should have an atlas, also: blossom"), i opet poslije runa. Poslije U4-a je prolazio; U3a ga u svom krugu nije pokretao.
**Uzrok:** do U3a Support bez kupovina pravim novcem nije gradio ništa. U3a (O1, odobreno) Support gradi uvijek, dok je igrač na Homeu (Shop se gradi u pozadini), pa kartica Starter Packa (`shop_support_card.gd`, `_Tiles._add_pip`) odmah traži atlas skina Blossom — direktno kroz `UiPip.request_atlas`, bez pravila blizine koje ima `ItemPreview` (D4 / N-19: uz LowRamMode atlas tek kad je Shop trenutna ili susjedna stranica). Kod kartice nije nov; nov je samo put koji ga pokreće.
**Rješenje:** `_add_pip` uz `LowRamMode.on()` čeka (`ItemPreview.NEAR_CHECK_FRAMES`, pa `ItemPreview.near_hub_page`) da Shop bude trenutna ili susjedna stranica, pa tek onda traži atlas. Na običnom telefonu ništa se ne mijenja. A/B: bez popravke `low_ram_atlas_smoke` pada na Homeu i na Homeu poslije runa, s popravkom prolazi; Support smokeovi (`shop_support`, `shop_support_free_coins`, `shop_shell`, `iap_off`) ostaju zeleni.
**Pravilo:** kad odobrena izmjena gradi nešto što ranije nije bilo izgrađeno (tab koji se nije vidio, red koji se preskakao), pusti i smokeove memorije i FPS-a za taj ekran (`low_ram_atlas`, bench) — ne samo smokeove paketa. Svako učitavanje atlasa skina u Shopu ide kroz isto pravilo blizine kao `ItemPreview`.

## #246 — rok smokea izmjeren na grani paketa, a u punom hubu je priprema duža: smoke na granici

**Datum:** 2026-12-31 (integracija sljedećeg builda, krug poslije U4-c)
**Simptom:** `journal_book_smoke` pada u krugu poslije U4-c: „hub_prewarm_step never finished while the Journal was off screen". Sam, odmah poslije, prolazi. Poslije U4-b je prolazio.
**Uzrok:** smoke čeka da hub pripremi Journal najviše 10 s. U punom hubu integracije (Shop s U1 / U3a / U3b, Journal U4) album gradi trenutnu pa susjednu stranicu komad po frejmu (~2,6 s svaka, headless) i čeka grbove jahača (~2,7 s): sonda je izmjerila 5,7–9,9 s, zavisno od opterećenja laptopa (radio je i Godot druge sesije). A/B: tri fajla igre iz U4-c vraćena na stanje prije spajanja daju 8,1–8,3 s, s U4-c 6,7–9,9 s — paket nije uzrok, rok je bio na granici od ranije.
**Rješenje:** rok 20 s (provjera je „gotovo dok je Journal van ekrana", ne brzina) i smoke ispiše izmjereno vrijeme, da se rast vidi u logu.
**Pravilo:** rok smokea koji čeka pripremu huba izmjeri se u punom hubu integracije, ne na grani paketa, i ima bar 2× rezerve; smoke ispiše izmjereno vrijeme. Prije podizanja roka A/B (uz sondu), da se ne sakrije stvarno usporenje.

## #247 — odobrena promjena dizajna okrene assert u GUT-u, a smoke s istom tvrdnjom ostane star

**Datum:** 2026-12-31 (integracija sljedećeg builda, pun `smoke-all -CleanSave` talasa 2)
**Simptom:** `ads_only_design_smoke` pada: „v1 tab should be 336 wide, got 249.0" i „v1 tabs should sit at 24 / 372 / 720, got [24, 285, 546, 807]". Igra crta tendu tačno po dizajnu za 4 taba.
**Uzrok:** U3a (O1, odobreno 31. 12.) pokazuje Support i bez kupovina pravim novcem, pa Shop u v1 ima 4 taba. Grana je okrenula dva GUT asserta koja su tvrdila suprotno (`test_iap_switch`, `test_coin_offers`), ali `ads_only_design_smoke` (build 19, ads-only paket) je tvrdio „v1 = 3 taba" fiksnim brojevima. Krugovi paketa ga nisu puštali (nije Support / Shop izbor), pa je pao tek u punom krugu.
**Rješenje:** smoke uzme broj tabova od stranica (`UiShopV2.visible_tabs()`, ugovor `tab_visible()`), traži da ih traka pokaže tačno toliko i provjeri raspored iz dizajna za taj broj (3 taba 336 / 24·372·720, 4 taba 249 / 24·285·546·807).
**Pravilo:** kad odobrena promjena okrene neku tvrdnju, `grep` po cijelom `game/scripts/dev/` i `game/test/` za istu tvrdnju (broj tabova, tekst, mjere), ne samo testove koji padnu u krugu paketa. Smoke ne tvrdi broj nečega što drugi ugovor određuje: pita taj ugovor.

## #248 — `release-gate-test.ps1` iz Git Basha: ispis kapije izgubi dijakritike, provjera N-31 pada

**Datum:** 2027-01-02 (sljedeći build · integracija, poslije spajanja UZ)
**Simptom:** `release-gate-test.ps1 -Only rules` pokrenut iz Git Basha (`powershell -File …`) daje „GATE TEST PAO - 1 od 44": `FAIL PADA (N-31): code 23 već ima AAB iz drugog commita`. Iz PowerShella isti test na istom commitu: 44 / 44. Grana UZ je javila 44 / 44.
**Uzrok:** slučaj pokreće pravu kapiju u lažnom repou kao zaseban `powershell` proces i čita njegov ispis. Kapija je ispravno pala (`RELEASE BLOCKED: version/code 23 je vec dobio AAB … abc1234`), ali kad je roditelj pokrenut iz Git Basha, konzola nije UTF-8, pa „već" stigne kao „vec" i regex `već dobio AAB` se ne poklopi. Iz PowerShella je `[Console]::OutputEncoding` UTF-8.
**Rješenje:** nije mijenjano u kodu; test kapije se pušta iz PowerShella (kao `release-check.ps1`). Prijedlog za hardening: regex bez dijakritike (`ve. dobio AAB`) ili postaviti `[Console]::OutputEncoding = UTF8` u testu prije poziva.
**Pravilo:** test koji poredi tekst iz drugog procesa ne zavisi od dijakritika u poruci; kad provjera padne samo na regexu, prvo pogledaj stvarni ispis.

## #250 — smoke (SceneTree skripta) ne vidi autoload po imenu: „Identifier not found“, Godot visi

**Datum:** 2026-12-25 / 2026-12-28 (build 24 #14 `run_basket_back_smoke`, #18 `endless_start_choice_smoke`)
**Simptom:** smoke se ne pokrene. U logu je samo `Compile Error: Identifier not found: GameState` (ili `RunLevelLibrary`), a proces radi dok ga ne ugasi timeout (do 10 min), jer `quit()` niko ne pozove.
**Uzrok:** skripta pokrenuta sa `-s` (`extends SceneTree`) kompajlira se prije nego što autoloadovi postoje kao globalna imena. Pada i indirektno: statička referenca na klasu čija skripta koristi autoload (npr. `RewardBush.flower_texture(...)`, `reward_bush.gd` zove `GameState`) povuče kompajliranje te skripte. Klase bez autoloada (`UiPip`, `CampSmokeUtil`, `LevelPathDomain`) rade.
**Rješenje:** autoload preko stabla: `root.get_node("RunLevelLibrary").call("get_endless_config_at", 120.0)`. Klasa koja koristi autoload učitava se u runtimeu: `(load("res://scripts/run/reward_bush.gd") as GDScript).call("flower_texture", "tulip")`.
**Pravilo:** u `scripts/dev/*_smoke.gd`, `*_bench.gd` i `*_capture.gd` nema statičkog imena autoloada (`GameState`, `RunLevelLibrary`, `Sfx` …) ni klase koja ga koristi. GUT testovi (`extends GutTest`) to smiju, jer se učitavaju kad autoloadovi već postoje.

## #251 — smoke drži Home poslije dodira koji mijenja scenu: oslobođena instanca, smoke visi

**Datum:** 2026-12-28 (build 24 #18 `endless_start_choice_smoke`)
**Simptom:** `Cannot call method 'call' on a previously freed instance`, poslije popravke `Invalid type in function '_choice_of' … (previously freed)`. Smoke onda stoji do timeouta.
**Uzrok:** dodir na Endless bez izbora (Calm) odmah zove `SceneRouter.change_to(run)`. Router mijenja scenu `call_deferred`, pa je Home oslobođen već u nekoliko frejmova koje `_tap` čeka. Smoke je nakon toga zvao metodu na staroj referenci. Ni provjera `is_instance_valid(home)` ne pomaže ako je parametar tipiziran (`home: Control`): oslobođen objekat pukne već pri pozivu funkcije.
**Rješenje:** helper prima `Variant` (`func _choice_of(home: Variant)`) pa radi `is_instance_valid`. Poslije dodira koji može promijeniti scenu provjerava se `GameState` i `current_scene`, a ne stari node.
**Pravilo:** u smokeu je svaka referenca na scenu sumnjiva poslije dodira koji vodi kroz `SceneRouter`. Helperi za takve reference nisu tipizirani. Script error u `await` lancu ne gasi smoke, nego ga ostavi da visi, pa smokeove uvijek puštaj s timeoutom.

## #170 — reflektor vodiča promaši zrcaljen čvor (negativna širina)

**Datum:** 2026-12-28 (build 24 · K11 mod za ljevake; #150–#157 su uzele druge grane)
**Simptom:** traka napretka ljevaka je zrcaljena (`scale.x < 0`) i stoji desno (x 940–1056), ali `Guide.rect_of(traka)` vrati pravougaonik x 1056–1172 i y prema GORE od trake — reflektor vodiča „Reach the gate“, tap kroz rupu i `Guide.union` bi gađali prazno mjesto desno od ekrana.
**Uzrok:** `rect_of` je pravio `Rect2(xf.origin, size * xf.get_scale())`. Godot `Transform2D.get_scale()` znak zrcaljenja stavlja na **Y**, ne na X (zrcaljenje po X čita kao okret 180° + scale `(1, −1)`), pa je i prvi pokušaj ispravke (`.abs()` na rezultat) bio pogrešan — GUT ga je uhvatio (lijeva ivica 1056 umjesto 940).
**Rješenje:** `xf * Rect2(Vector2.ZERO, size)` — omeđujući pravougaonik transformisanog recta (isti rezultat kao prije za nezrcaljen čvor, i za skaliran). GUT `test_left_handed` (zrcaljen, nezrcaljen, skaliran čvor), `left_handed_smoke` provjerava rupu vodiča na traci desno.
**Pravilo:** pravougaonik čvora iz transforma računaj kao `xf * Rect2(Vector2.ZERO, size)`, ne `size * xf.get_scale()` (ni `get_global_rect()`, isti problem) — čvor može biti zrcaljen ili zarotiran.

## #171 — rotacija Controla svaki frejm ga ponovo iscrta (+0,75 ms za 8 sjemenki)

**Datum:** 2026-12-29 (build 24 · C7 nagib istih sjemenki, `arena_seed_lean_bench.gd`)
**Simptom:** nagib do 8 sjemenki prema podignutoj (samo promjena ugla crteža, ≤ 16 čvorova) je s 200 sjemenki u Areni dizao medijan frejma za +0,75 ms, a CPU samog `ArenaSeedLean.tick` je bio ~0,1 ms; draw calls isti. FPS uslov (≤ +0,3 ms) pada.
**Uzrok:** ugao se mijenjao na Controlu crteža (`_art.rotation`). `Control.set_rotation` (kao i `scale`, `pivot_offset`) zove `queue_redraw()`, pa je svaka nagnuta sjemenka svaki frejm dok se ugao kreće iznova izvršavala svoj `_draw` (sjemenka, prsten rijetkosti, oznaka oblika).
**Rješenje:** crtež je dijete `Node2D` „Tilt“ u centru sjemenke i nagib okreće taj Node2D — mijenja se samo transform, `_draw` se ne ponavlja. A/B u istom pokretanju (`MM_OLD=1`): Control +0,67 / +0,75 ms, Node2D −0,02 / +0,23 ms.
**Pravilo:** ono što se animira svaki frejm (rotacija, scale) na čvoru s vlastitim `_draw` radi kroz roditelja `Node2D` (ili `RenderingServer` transform), ne kroz svojstvo samog Controla. A/B performansi pravi naizmjenično u istom stanju (off, on, off …) i poredi s prosjekom susjednih blokova — opterećen laptop daje drift veći od efekta.

## #304 — GUT IAP testovi ostave tokene u saveu; drugi krug na istom APPDATA pada

**Datum:** 2026-12-29 (sljedeći build · prijavio U0a, popravka na grani review-fixes)
**Simptom:** `test_iap_billing_flow.test_consumable_consumes_and_grants_once_per_token` i `test_iap_grant.test_loot_burst_token_grants_once` padaju kad GUT ide drugi put na istom APPDATA (`[] != ["tok-lb"]`, `first` false). Izmjereno: svjež APPDATA 731/731, isti folder drugi put 729/731, a save poslije prvog kruga nosi `tok-lb` i `tok-burst`. Bez scratch APPDATA bi tokeni išli u pravi save.
**Uzrok:** IAP testovi su skripte 46–47 od 77, a na svježem APPDATA tada još nema savea. `game_state_test_base.gd` bez savea samo obriše fajlove, a `load_player_save()` u `after_each` bez fajla ne vrati memoriju. Tokeni ostanu u `GameState.granted_purchase_tokens`, i kasniji save (najkasnije odloženi save na izlasku) ih upiše. Test sam ne curi: pušten pojedinačno, sa saveom i bez njega, ostavi čist fajl.
**Rješenje:**
- oba testa u `before_each` sačuvaju i isprazne `granted_purchase_tokens`, a u `after_each` ga vrate. Ne zavise ni od savea s kojim krug počne: na saveu koji već nosi oba tokena IAP testovi prolaze 21/21;
- `test/save_guard.gd`: GUT ne piše u pravi folder (sve ispod `%USERPROFILE%\AppData\Roaming`). Pre-run hook iz `.gutconfig.json` prekine CLI krug prije prvog testa. `game_state_test_base.gd` → `should_skip_script()` preskoči GameState testove i u GUT panelu editora, koji `.gutconfig.json` ne čita;
- `scripts/gut-run.ps1`: kad je APPDATA pravi, napravi svjež privremeni folder i poslije ga obriše. Prekinut krug (GUT tada izlazi sa 0) javi kao pad, exit 3, a krug bez ijednog testa exit 4. Uvijek `--audio-driver Dummy`;
- `release-check.ps1` obriše svoj GUT folder prije kruga.

GUT `test_save_guard` (5). Dokaz:
- dva kruga zaredom kroz `gut-run.ps1` na istom APPDATA: 736/736 i 736/736, bez tokena u saveu (prije: 731/731, pa 729/731);
- lažni profil, folder izgleda kao pravi: hook prekine krug, `gut-run` exit 3, a save se ne promijeni. Bez hooka baza preskoči 3 IAP skripte. Stari kod u istom folderu pusti svih 21 test i piše u folder (nastaje `.bak`);
- APPDATA = (lažni) Roaming: `gut-run` ode u svoj privremeni folder, 736/736, i obriše ga.

**Pravilo:** test koji mijenja GameState vraća i memoriju, ne samo fajl, jer `load_player_save()` bez savea na disku ne vraća ništa. GUT ide samo sa scratch APPDATA: `gut-run.ps1`, kapija ili smoke s kopijom.

## #370 — zvuk za dio koji je otpao ostane „pending" zauvijek

**Datum:** 2027-01-02 (sljedeći build · UZ, završni korak redizajna; #370–#379 su UZ)
**Simptom:** ambijent Shopa (`amb_shop_seasons`, `shop_seasons.ogg`, ~103 KB) je ostao u katalogu zvukova i u AAB-u s `"pending": "ui-redesign"`, iako ga je vlasnik isključio (P3), a kod ga nikad nije puštao. Kapija (N-07) je zbog njega (i 4 efekta koja su već bila u igri) tražila `-AllowPendingSounds`, tj. samo probni build.
**Uzrok:** `pending` je značio i „dolazi" i „otpao", pa niko nije imao razlog da ga skine.
**Rješenje:** (grana `claude/redesign-uz`, `2834c13`) 4 efekta koja se čuju u igri (`journal_page`, `journal_season`, `collect_all`, `bloom_step`) su konačni, bez `pending`; ambijent je izbačen iz kataloga i iz `game/`. `ambience_gen.py`: unos s `"off": razlog` se ne pravi i izbaci se iz kataloga (`--with-off` ga napravi samo za slušanje, s `pending`). `Get-PendingSounds` na katalogu: 5 → 0; `release-gate-test.ps1 -Only rules` 44 provjere.
**Pravilo:** `pending` je samo za dio koji **dolazi**; zvuk za dio koji je otpao izlazi iz kataloga i iz `game/` u istom koraku kad vlasnik odluči.

## #371 — `boost_track_sheet_smoke` treperi na vremenu pripreme pod opterećenjem

**Datum:** 2027-01-02 (UZ)
**Simptom:** sa 3 tuđa headless Godota 11–15 od ~500 koraka pripreme Boosts sheeta pređe 12 ms, a dozvoljeno je 2 % (10); na UZ 3 / 5 OK. Sam ili uz jedan Godot prolazi; A/B katalog `d370cae` / UZ (naizmjenično, po 2×) 4 / 4 OK, najgori korak prije 117 i 24 ms, poslije 6,6 i 5,7 ms.
**Uzrok:** mjerenje vremena na laptopu s 2 jezgre koje dijele drugi Godoti; nije od izmjene (isti obrazac kao `shop_booster_sheet` „section:arena" pod opterećenjem).
**Rješenje:** nije mijenjano. Prijedlog: kad padne samo ova provjera, ponovi je jednom; ili dozvolu veži za `perf` iz mm-watchdog `state.json`.
**Pravilo:** pad samo na „prewarm steps over 12 ms" znači: pusti ponovo kad je laptop miran, prije nego se traži uzrok u kodu.

## #372 — capture skripte bez smokea istrunu neprimijećeno

**Datum:** 2027-01-02 (UZ)
**Simptom:** `ui_redesign_capture.gd` i `premium_motif_capture.gd` su pukle s U4 (čitaju stari kostur liste Journala: `_groups`, `_add_season`, `list_scroll`, `UiJournal.order_seasons`). Vidjelo se tek u reviewu.
**Uzrok:** ništa ih ne pokreće (ni smoke, ni GUT, ni `smoke-all`, ni `release-check`), pa paket koji briše funkciju ili node ne vidi da ih je slomio.
**Rješenje:** (`d6b16f3`) obrisane `ui_redesign_capture.gd` + `scripts/ui-redesign-capture.ps1`, `premium_motif_capture.gd`, `boost_stage_arena_capture.gd` (jednokratno poređenje s mockupom, nula referenci). U `ui-redesign/_index.md` piše odakle se vraćaju (`f658c73`).
**Pravilo:** paket koji briše funkciju ili node pretraži i `scripts/dev/*_capture.gd` / `*_bench.gd`. Jednokratne capture skripte se brišu na kraju paketa, a u izvještaju ostane commit iz kog se vraćaju.

## #373 — necommitani `.uid` se prave na svaki `--import`

**Datum:** 2027-01-02 (UZ)
**Simptom:** 28 skripti na integraciji nema `.uid` u gitu (npr. `audio_burst_bench.gd.uid`, `test/unit/test_audio_voices.gd.uid`), pa ih svaki worktree napravi pri importu, svaki sa svojim UID-om, i oni stoje kao necommitani fajlovi.
**Uzrok:** `.uid` nastane tek kad Godot vidi skriptu; grane koje su skripte dodale nisu pokrenule import prije commita.
**Rješenje:** nije urađeno. Commit iz jednog worktreeja bi u checkoutu koji ih ima kao necommitane srušio `git pull --ff-only` („untracked working tree files would be overwritten"). Prijedlog: jedan commit na masteru kad je glavni checkout čist (ili tamo prvo obrisati necommitane `.uid`).
**Pravilo:** nova skripta ide u commit zajedno sa svojim `.uid` (pokreni import prije commita); tuđe necommitane `.uid` ne commitaj usput.

## #374 — niz letova s jednim knjigovodstvom na kraju: brojač coina skoči na novčanik pa padne

**Datum:** 2027-01-02 (UZ dodatak, grana `claude/redesign-uz` `043fc3e` / `715f609`; review „Sitnice bez ID-a (U4)", #362)
**Simptom:** Journal „Collect N": novčanik se podigne na tap, a prvi cvjetovi lete bez iznosa u zraku; zbir javi tek zadnji cvijet poslije (N − 1) × 90 ms. Svaki `refresh_top_bar` u tom razmaku (promjena stranice, zatvaranje Settingsa, sletanje drugog claima) pokaže pun novčanik, pa brojač padne za zbir i opet raste.
**Uzrok:** knjigovodstvo „u zraku" je čekalo kraj niza, a razmak između letova je vodio ekran (Journal) koji može nestati.
**Rješenje:** `MetaHubController.show_harvest_series(shots, coins, pieces, stagger_sec)`: cijeli zbir ide u zrak odmah, na tap; svaki komad nosi svoj iznos (`["coin", iznos]`); razmak vode tajmeri huba. Journal samo preda tačke i iznose. Smoke `journal_collect_hold_smoke` (pravi dodir, `refresh_top_bar()` svaki frejm, normalno i Reduce motion): stari kod PADA 4 / 4, novi OK 4 / 4.
**Pravilo:** cijeli iznos ide u zrak u istom frejmu u kom se upiše u novčanik, a svaki dio leta nosi svoj iznos; tajmere niza drži onaj ko drži knjigovodstvo (hub), ne ekran koji može nestati.

## #400 — sat koji ne kreće od nule: jedan pozivalac ispravljen, drugi (iz druge grane) ne

**Datum:** 2026-12-29 (sljedeći build · review N-12; #400+ su popravke reviewa)
**Simptom:** Brisk Endless kreće od sata 2:00. Pokretanje Briska pa Quit poslije 1 s ispuni dnevni cilj „Last 2 min in one Endless run" (+20 coina, i dio bonusa +40). Jednokratni cilj 5:00 (400 coina) Brisk igrač dobije poslije 3:00 igre, a rekord Brisk runa ga kasnije plati i kroz „rekord iz vremena prije ciljeva" (`maxf(elapsed, endless_best)`).
**Uzrok:** #18 (grana `b24-run`) je ispravio samo provjeru polja (`elapsed - run_start_clock()`). Dnevni ciljevi (build 23 G1) na toj grani još nisu postojali, pa je spoj ostavio `_daily_goals_note_run(…, elapsed)` sa satom. Jednokratni ciljevi su uzimali max sa rekordom, a rekord je po satu.
**Rješenje:** `finish_run` jednom računa `played = elapsed − run_start_clock()` i daje ga polju, dnevnim ciljevima i ciljevima Endlessa. Najduže odigrano po sezoni je novi ključ `season_endless_played` (sezona bez reda uzima rekord: prije Briska sat = odigrano). Poruka „Goal 5:00!" u runu takođe ide po odigranom. GUT `test_endless_brisk` (3 testa; bez popravke padaju).
**Pravilo:** kad uvedeš pomak sata (start od 2:00, Revive, pauza), izračunaj „stvarno odigrano" na JEDNOM mjestu i proslijedi ga svim potrošačima; pri spajanju grana traži sve pozivaoce iste vrijednosti, ne samo one koje je grana znala.

## #401 — rewarded koji se učitava nema vlasnika: kasna reklama iskoči na drugom ekranu, nagrada nestane

**Datum:** 2026-12-29 (sljedeći build · review N-13; Double i Revive su na Playu od builda 21)
**Simptom:** reklama nije unaprijed učitana, igrač tapne Double (učitavanje do 8 s), pa Camp ili Retry. Loot ekran nestane, reklama se učita i iskoči preko Campa ili usred novog runa. Igrač je odgleda, a `rewarded_completed` nema slušaoca (ekran se odjavio u `_exit_tree`) — plijen se ne udvostruči, analitika je broji kao datu nagradu. Isto za ×2 na sanduku kad igrač pređe na drugi tab huba (stranica ostaje u stablu, `PROCESS_MODE_DISABLED`). ×2 se upisivao tek poslije hold tweena od 0,55 s, a tween stoji na stranici van ekrana.
**Uzrok:** `AdManager.request_rewarded` nije znao ko čeka ishod; callback učitavanja je provjeravao samo serijski broj. Isplatu radi ekran, pa ekran koji je otišao = izgubljena nagrada.
**Rješenje:** `request_rewarded(placement, requester)` — AdManager drži WeakRef i sluša `tree_exiting` → `cancel_rewarded()` (`rewarded_failed(…, "cancelled")`, nije `ad_fail`). Kad reklama stigne, ne prikaže se ako je vlasnik otišao ili stao (`can_process()`). `SceneRouter.change_to` otkaže reklamu koja se učitava i kad pozivalac nije dao vlasnika. Reklama koja je već na ekranu se ne prekida. ×2 se upiše odmah poslije reklame (`_take`), hold je samo prikaz (`_present`). Izabrano „ne prikazuj" umjesto „prikaži pa plati iz autoloada": nagrade se vežu za stanje ekrana koji je otišao, a reklama u trenutku koji igrač nije izabrao krši Pillar 2 i AdMob pravilo za rewarded. GUT `test_ad_placements` (4) i `test_ad_manager` (2), lažni backend s odgođenim `load_rewarded`; bez popravke padaju.
**Pravilo:** asinhroni zahtjev koji traje sekundama (reklama, kupovina, mreža) mora znati ko čeka odgovor i moći se otkazati kad taj ode; odgovor koji stigne bez slušaoca je greška, ne „no-op". Nagradu upiši čim je zarađena, animacija ide poslije.

## #402 — zrcaljen raspored (ljevak) pomjeri traku, ali ne i ono što je stajalo „na drugoj strani" od nje

**Datum:** 2026-12-29 (sljedeći build · review N-14, N-21)
**Simptom:** u modu za ljevake traka napretka je u desnom pojasu (x 912–1056). Kupljeni ukras staze (npr. Crystal Posts, 4000 coina) je i dalje stajao uz desni rub (x 920–1070) — traka i mali Pip su ga prekrivali. Poruka plijena ispod Seed čipa (x 606–1046) je prekrivala cvijet cilja na vrhu trake (i metu vodiča „Reach the gate").
**Uzrok:** K11 je zrcalio samo čvorove gornjeg reda i traku. Ukras (kozmetika 3, druga grana) i poruka su svoje mjesto birali po pravilu „desno je slobodno, jer je traka lijevo" — pravilo koje mod za ljevake obrće.
**Rješenje:** `RunTrailDecor.center_x(left_handed)` (995 → 85 px baze, uz lijevi rub; pregled u Shopu / Ormaru isto, `ItemPreview._trail_x(…, left_handed)`), `UiRun.feed_rect(left_handed)` — desni rub poruke = desni rub staza (910). `left_handed_smoke` (3 omjera) provjerava da se poruka i ukras ne sijeku s trakom (bez popravke 6 padova); GUT `test_trail_decor_spawn`, `test_left_handed`. Slike prije / poslije: `docs/06-production/sljedeci-build/review-popravke-slike/`.
**Pravilo:** kad uvodiš zrcaljen raspored, potraži sve što je mjesto biralo RELATIVNO prema onome što se zrcali (komentari tipa „desno, jer je lijevo X") i dodaj provjeru preklapanja za oba moda u smoke koji vidi pravu scenu.

## #403 — „novi dan" kao „drugi datum": sat vraćen unazad ponovo daje dnevne limite

**Datum:** 2026-12-29 (sljedeći build · review N-16)
**Simptom:** igrač 30.12. iskoristi 3 × Free coins, vrati datum na 29.12. i dobije još 3, pa na 30.12. još 3. Isto je bilo i kod dnevnih ciljeva (novo izvlačenje i isplata nepokupljenog), Pipovog poklona G4, dnevnog sanduka G2 (niz ide korak naprijed), Arena combo coina (dnevni strop 30), Arena dnevnog badgea (niz +1) i sjemena s mjesta na polju.
**Uzrok:** svaki dnevni brojač je pitao `zadnji_dan != danas`. Vraćen datum je „drugi datum", pa novi dan. Samo `DailyGiftDomain.touch` (G3) je ignorisao sat unazad.
**Rješenje:** `ActivityLog.is_new_day(last, today)`: novi dan je samo dan POSLIJE zadnjeg (`day_number`). Za neispravan ili prazan ključ vrijedi staro pravilo, da pokvaren save nikad ne zaključa poklon. Koriste ga `RewardedSpots`, `DailyGoals.needs_roll`, `DailyGiftDomain.pip_kind`, `GameState.can_claim_daily_chest` / `daily_gift_day`, `ArenaDomain` (combo strop, dnevni zadatak, badge, red na Homeu) i `FieldHarvestDomain` (`can_drop_seed`; `prune` čuva budući dan). GUT `test_clock_moved_back` ima 7 testova; bez popravke pada njih 6.
**Pravilo:** dnevni limit poredi dane po redoslijedu (`day_number(today) > day_number(last)`), nikad samo po različitosti ključa. Novi dnevni brojač ide kroz `ActivityLog.is_new_day`.

## #404 — klip preko „držanja": stanje polja kaže „drži", a šape su prazne

**Datum:** 2026-12-29 (sljedeći build · review N-18)
**Simptom:** Pip na Home polju drži najbolji nalaz runa (20 s). Igrač otvori Ormar, promijeni skin i zatvori ga. Pip odigra apply klip i sjeme nestane, ali polje ostane u stanju HOLD do kraja 20 s: Pip stoji praznih šapa, tap i dalje kaže „Best find: …", a `pip_find()` javlja nalaz.
**Uzrok:** `_begin_clip` (svaki klip) zove `drop_seed(false)`. Polje kod apply klipa (`play_apply_moment`) nije znalo da je Pip pustio sjeme.
**Rješenje:** `season_field_pip.play_apply` zapamti sjeme koje je Pip držao i vrati ga u šape kad apply klip završi (`_on_actor_done`). Ako se klip ne pusti, sjeme se vraća odmah. `drop_seed` briše zapamćeno, pa poslije tapa, kraja držanja ili zatvorenog polja ništa se ne vraća. Nalaz ostaje igraču. `field_pip_holds_loot_smoke` korak 3b provjerava da se stanje polja i šape slažu poslije apply klipa. Bez popravke smoke pada („field state 7 but paws hold ''"), s popravkom prolazi.
**Pravilo:** kad zajednička funkcija klipa mijenja rekvizit (sjeme u šapama), svaki pozivalac koji čuva svoje stanje mora ga vratiti ili završiti. Provjeri invarijantu „stanje == ono što se vidi", ne samo kraj klipa.

## #405 — pravilo „mali RAM" (D4) primijenjeno samo na atlas, ne i na drugu sliku iste kartice

**Datum:** 2026-12-29 (sljedeći build · review N-19)
**Simptom:** na telefonu s ≤ 3 GB RAM-a kartice ukrasa staze u Shop → Looks učitaju SVG teksture i dok je igrač na Homeu, dvije stranice od Shopa. Atlas skina na istim karticama čeka.
**Uzrok:** spoj kozmetike 3 i D4 (`1b12e1d`) je provjeru `_may_request_atlas()` (LowRamMode + `near_hub_page`) zadržao samo za atlas. Ukras je čekao samo `_until_near_scroll_view()`.
**Rješenje:** `ItemPreview._until_may_request()` čeka isto pravilo kao atlas, i ukras staze ga koristi. `low_ram_atlas_smoke` 1c: na Homeu, kad je kartica u vidljivom dijelu Looksa, ukras nije učitan. 3b: na Shopu jeste. Bez popravke 1c pada, s popravkom smoke prolazi.
**Pravilo:** kad grana komponenti doda novu vrstu sporog učitavanja, a komponenta već ima pravilo „kad smije učitati", novo učitavanje ide kroz ISTU funkciju pravila, ne kroz vlastitu provjeru. Smoke koji skrola listu vraća skrol na mjesto koje očekuju sljedeći koraci.

## #406 — zakazivanje na gašenju: na Androidu je plugin već odjavljen kad autoload izađe iz stabla

**Datum:** 2026-12-29 (sljedeći build · review N-20; na telefonu još nije provjereno)
**Simptom (vjerovatno, iz izvornog koda Godota):** igrač uključi podsjetnike i izađe Back dugmetom s Homea, a podsjetnik se ne zakaže. `_exit_tree` autoloada dođe poslije odjave JNI singletona `MeadowNotify`, pa `leave()` tiho izađe (`is_instance_valid(_backend)`). GUT je prolazio jer lažni backend ostaje živ.
**Uzrok:** popravka #10 (`597d7eb`) je zakazivala u `_exit_tree`, a pri gašenju na Androidu Godot (`_terminate`) prvo oslobodi singletone pluginova, pa tek onda završi `SceneTree`.
**Rješenje:** `Reminders` zakazuje na `NOTIFICATION_WM_GO_BACK_REQUEST` kad je `get_tree().quit_on_go_back` uključen (Back koji gasi igru), dok je plugin još živ. `_exit_tree` ostaje rezerva. Zastavica `_left` sprečava dvostruko zakazivanje istog izlaza (Back → pauza → gašenje), a `back()` je briše. GUT `test_reminders` ima 3 nova testa: lažni plugin se oslobodi prije izlaska iz stabla (kao na Androidu), Back u igri bez quit ne zakazuje, a jedan izlaz zakazuje jednom. Bez popravke 2 testa padaju.
**Pravilo:** posao koji traži plugin (JNI singleton) radi dok je igra još živa, na pauzi ili na zahtjevu za izlaz, a ne u `_exit_tree` ni u `NOTIFICATION_PREDELETE`. Lažni backend u testu mora moći „umrijeti" prije čvora koji ga koristi.

## #407 — provjera koja ne može pasti: red bez kristala i statičan keš

**Datum:** 2026-12-29 (sljedeći build · review N-22)
**Simptom:** dvije provjere iz popravki oblaka bi prolazile i bez popravke. (1) `journal_detail_smoke` 7b, „tap na zalijepljeno zaglavlje ništa ne plati": ispod zaglavlja je bio red T2, a on nema zonu claima ★3. (2) #11b, „red T1 unaprijed traži T2": `FlowerAssets._cache` / `_pending` su statični za cijeli proces, pa bi provjeru zadovoljio i `<other>_t2` koji je učitao neko drugi.
**Rješenje:** u koraku 7b-2 se ispod zaglavlja postavi kristal ★3 koji čeka claim (`T3ClaimZone`) i tapne se. Novčanik se ne smije promijeniti, a claim mora i dalje čekati. Za #11b se T2 tog cvijeta briše iz keša prije huba. A/B: bez popravki oblaka (`StickyBg` na `MOUSE_FILTER_IGNORE`, bez `FlowerAssets.prefetch`) obje provjere padaju („wallet 220 -> 340", „should prefetch its T2"). S popravkama smoke prolazi.
**Pravilo:** svaku novu provjeru popravke treba probati A/B: vrati popravku i provjera mora pasti. Meta tapa mora imati baš reakciju koju provjera zabranjuje. Stanje iz statičnog keša očisti na početku koraka.

## #408 — zarađeno, a nije na disku: sjeme runa čeka tap na Camp

**Datum:** 2026-12-29 (sljedeći build · review N-24; postoji od F3)
**Simptom:** igrač završi run i na ekranu plijena zatvori igru (prevlačenje iz liste aplikacija), ili Android ugasi igru dok traje reklama ×2 ili usred nastavka poslije Revivea. Coini runa ostanu, a sjeme runa nestane; udvostručeno sjeme isto. Poslije Revivea nestanu i coini koje je Revive skinuo.
**Uzrok:** `finish_run` je coine upisao u novčanik i snimio, ali sjeme je držao samo u memoriji (`last_seed_bag`). U korpu je išlo tek na Camp / Retry (`deposit_loot_to_camp`). Ni ×2 sjemena ni povrat Revivea nisu bili u saveu.
**Rješenje:** save nosi `pending_loot` (sjeme koje još nije u korpi; ×2 ga snimi odmah) i `pending_revive_coins` (koliko je Revive skinuo, dok nastavljeni run ne plati). Na startu `recover_pending_loot()`: sjeme ide u korpu, povrat u novčanik, `pending_*` se isprazni i snimi, pa kasniji Camp / Retry nema šta platiti. GUT `test_run_loot_survives_kill` (5; „ponovo pokrenuta igra" je nova instanca `game_state.gd` koja čita save s diska) i `loot_kill_resume_smoke` (pravi ekran plijena; Double i Revive kroz dugmad, stub reklama). Bez popravke: GUT pada 4 od 5 (peti, Camp pa gašenje, čuva od dvostruke isplate i prolazi i prije), smoke pada na A, B i C. S popravkom sve prolazi.
**Pravilo:** sve što je igrač zaradio (ili za šta je gledao reklamu) mora biti na disku u trenutku dodjele, ne tek na sljedećem tapu. Stanje „čeka tap" ide u save, a start ga dovrši tačno jednom.

## #409 — svaki dnevni sistem sa svojim „danas": sedmica unazad ponovo daje bloom

**Datum:** 2026-12-29 (sljedeći build · review N-23; nastavak #403)
**Simptom:** sedmica vraćena unazad pa nazad: weekly bloom daje 150 C svaki put (4 promjene → +600 C). Let na zapad poslije sanduka davao je Pipov poklon za raniji dan, pa još jedan kad kalendar opet stigne do istog dana. Prije #403 je bilo gore: 10 promjena datuma = 10 sanduka i 10 Pipovih poklona.
**Uzrok:** `WeeklySeedDomain.bloomed_this_week` je poredio samo „ista sedmica" (`week == current_week_key()`). #403 je pravilo „dan samo naprijed" dao svakom brojaču posebno, svakom prema njegovom zadnjem danu.
**Rješenje:** jedan dan igre `GameState.game_day()` = najveći lokalni dan koji je igra vidjela (`max_seen_day`, u saveu; stari save ga izvede iz najkasnijeg dana dnevnih nagrada). Kroz njega idu sanduk, Pipov poklon (i G3 `touch`), dnevni ciljevi, Arena (strop, zadatak, badge), Free coins, sjeme berbe i sedmica (`WeeklySeedDomain.today()`). Analitika i ActivityLog broje stvarni datum. Kad se sat vrati (ručno ili zbog zone), nagrada najvećeg dana koja još nije uzeta stoji, a ostale čekaju; ništa se ne gubi. GUT `test_game_day` (7, lažni sat `debug_today`). A/B: na kodu prije #403 pada svih 7 (10 dodatnih sanduka, 10 Pipovih poklona, novi ciljevi, strop Arene, +600 C bloom). Na kodu s #403 padaju 3 (bloom, let na zapad, restart i stari save); četiri dnevna slučaja je već zatvorio #403.
**Pravilo:** dnevna i sedmična nagrada pita `game_day()` (ili sedmicu iz njega), nikad sat sistema direktno. Novi „jednom dnevno" sistem ne smije imati samo svoj zadnji dan kao zaštitu.

## #410 — cijena 0 u podacima = besplatno: Sir Pip kroz kupovinu Looksa

**Datum:** 2026-12-29 (sljedeći build · review N-27; uspavano)
**Simptom:** `Cosmetics.buy_with_coins("pip_knight")` daje i obuče Sir Pipa za 0 C („Purchased Sir Pip!"). Danas ga ništa ne zove (Looks pravi kartice samo za `source: shop`), ali bi ga svaki budući put kroz UI dao besplatno.
**Uzrok:** Sir Pip ima `source: iap` i `coin_cost: 0` (za 3000 C ga prodaje IAPManager), a `_try_spend_coins(0)` vraća true.
**Rješenje:** `buy_with_coins` odbije stvar koja nije iz Shopa ili nema cijenu („Not for sale here."). Već kupljenu stvar i dalje samo obuče. GUT `test_coin_offers` (+2): Sir Pip kroz Looks se odbija i novčanik ostaje isti; kupljen kroz IAPManager se samo obuče; stvar iz Shopa se i dalje kupuje. Bez popravke pada prvi test (A/B), s popravkom prolaze oba.
**Pravilo:** kupovina za coine provjerava izvor i cijenu > 0 prije trošenja. „Besplatno" nikad ne dolazi iz cijene 0 u podacima.

## #411 — pomoć sa stropom: Second wind olakša malo, a slab igrač i dalje ne pređe

**Datum:** 2026-12-31 (sljedeći build · adaptivna težina; vlasnik 2026-12-29: „ne želimo nikoga zarobiti“)
**Simptom:** u modelu (`b24_level_calib.py`, n = 1000) casual igrač i sa Second windom pređe L20 u 10 pokušaja samo 6 % puta, a L22–25 1 % ili manje; stres profil `weak` (1,5 × casual hazard) od L19 praktično nikad. Pomoć je uključena, a igrač je i dalje zarobljen.
**Uzrok:** stepenice su bile formula (`second_wind_after_fails` 3 × `cut_per_step` 0,1 do `max_cut` 0,3). Kalibracija je gledala prolaz **po pokušaju** prosječnog igrača, a nije provjerila da li najslabiji igrač na najtežem levelu ikad pređe. Strop od 30 % na L25 daje casual igraču 0 % po pokušaju.
**Rješenje:** stepenice su lista u podacima (`second_wind_steps` [{fails, cut, pairs}]): 2 / 3 / 5 / 7 padova → 25 / 45 / 70 / 95 % manje redova prepreka, od 5 padova bez parova. Zadnja stepenica je mreža. Model: `weak` L15–25 za 5,6–8,1 pokušaja (≥ 98 % u 10), casual 4,3–7,7 (100 % u 10); na mreži `weak` prelazi L25 u 72 % pokušaja. Prva dva pokušaja su tabela (dobar igrač ne osjeti razliku). Pokvaren JSON vraća istu tabelu iz koda, ne stari strop. GUT `test_level_difficulty` (14) i `level_assist_smoke` (tri prava pada u run sceni → ×0,55; 7 padova → ×0,05 bez parova). A/B na starom kodu: `gut-run.ps1` exit 5 (skripta testova se ne učita, #413), smoke pada (poslije 2 prava pada ×1,0 umjesto ×0,75). GUT 800 / 800.
**Pravilo:** pomoć protiv zaglavljivanja se mjeri na najslabijem realnom profilu i najtežem levelu, metrikom „prolaz u N pokušaja“, ne samo „prolaz po pokušaju“. Zadnja stepenica mora garantovati prolaz; stepenice drži u podacima, ne u formuli.

## #412 — izvještaj koji računa 10 minuta pa padne na prvom ispisu: stdout u fajl je cp1252

**Datum:** 2026-12-31 (sljedeći build · adaptivna težina #411)
**Simptom:** `python scripts/analytics/b24_level_calib.py --n 1000 --levels 10-25 > report.md` radi ~10 minuta (model, 1000 runova po ćeliji), pa padne s `UnicodeEncodeError: 'charmap' codec can't encode character '\u0107'`. Fajl ostane prazan, a računanje je izgubljeno. U konzoli isti poziv radi.
**Uzrok:** Python na Windowsu piše u preusmjeren stdout kodnom stranicom sistema (cp1252), a ona nema „ć“ / „č“. Izvještaj se ispisuje tek na kraju, pa greška dođe poslije cijelog računanja.
**Rješenje:** `main()` prebaci stdout na UTF-8 (`sys.stdout.reconfigure(encoding="utf-8")`), kao što već rade `retention_forecast.py` i `aab_diff.py`. Isti poziv s preusmjerenjem poslije toga prođe i napiše izvještaj.
**Pravilo:** skripta koja ispisuje naša slova postavi UTF-8 na stdout (ili piše kroz `--out` s `encoding="utf-8"`). Dug proračun ne čuva rezultat samo za zadnji `print`: ili ga upiši usput, ili prvo provjeri ispis kratkim pokretanjem (`--n 10`).

## #413 — test skripta koja se ne parsira tiho nestane iz GUT-a, a kapija ostane zelena

**Datum:** 2026-12-31 (sljedeći build · adaptivna težina #411, nađeno A/B provjerom)
**Simptom:** (1) GUT na starom kodu s novim testovima: „786 / 786 passing“ — `test_level_difficulty.gd` (14 testova) nije ni pokrenut. (2) Svjež prelazak grane bez `--import`: 773 / 775 sa 2 pala, a 25 testova iz `test_shop_purchase_flow.gd` i `test_ui_motion_tokens.gd` nije ni pokrenuto. `gut-run.ps1` (i zato `release-check.ps1`) bi oba kruga pustio, odnosno prijavio samo 2 pala.
**Uzrok:** kad se test skripta ne parsira (zastario keš klasa — `ShopPage`, `PartMotion` iz integracije; ili poziv funkcije koje u starom kodu nema), GUT je preskoči uz upozorenje `Ignoring script … because it does not extend GutTest` i broji samo ostale. Ishod gleda samo „failing tests“ i „Tests 0“.
**Rješenje:** `gut-run.ps1` skuplja skripte iz tog upozorenja i tada izlazi sa **5** („Test scripts did not load and were skipped“). Zeleni krug (800 / 800 poslije `--import`) nema nijedno takvo upozorenje. Smoke koji zove metodu novog API-ja prvo provjeri `has_method` (inače poziv prekine funkciju prije ijedne provjere i smoke kaže OK).
**Pravilo:** broj pokrenutih testova i preskočene skripte su dio ishoda, ne samo pali testovi. Poslije prelaska grane prvo `--import` (keš klasa). A/B koji „prolazi“ na starom kodu prvo provjeri da li je test uopšte pokrenut.

## #414 — skok sata unaprijed zamrzne dnevne nagrade dok kalendar ne stigne

**Datum:** 2026-12-31 (sljedeći build · review N-46; nastavak #403 i #409)
**Simptom:** sat telefona ode 10 dana naprijed (ručno ili pogrešan datum mreže), igrač uzme sanduk, pa se sat vrati: sanduk, Pipov poklon, dnevni ciljevi, Free coins, strop Arene i sjeme berbe stoje do dana na koji je sat bio otišao (ovdje 9 dana bez dnevnih nagrada).
**Uzrok:** #409 je dan igre napravio „samo naprijed" (`max_seen_day`), da sat unazad ne daje ništa. Za sat koji se vrati s pogrešne budućnosti nije bilo izlaza.
**Rješenje:** `GameState.game_day()`: kad je zapamćeni dan više od `CLOCK_FIX_DAYS` (2) ispred sata uređaja, dan igre postaje današnji (`_unfreeze_game_day`). Varanje sa satom ne daje ništa više nego danas:
- dan čije su nagrade uzete dok je sat bio naprijed ostaje uzet (`day_reused`: dnevni limiti iskorišteni, sjeme berbe zatvoreno);
- svjež je samo dan koji je skok unaprijed preskočio (`day_gap_from` / `day_gap_to`), i samo jednom;
- weekly bloom pamti sedmice koje su cvjetale (`WeeklySeedDomain.bloomed_weeks`, najviše 12);
- pošten igrač gubi najviše jedan dan.
Bilješka `clock_fix` → `err_clock` bez datuma (`a` 3 / 7 / 30, `f`; iza `ERROR_EVENTS_ENABLED`). GUT `test_clock_fix` (12): +10 dana pa nazad pa normalan dan; 2 dana nazad čeka, 3 popravi; varanje naprijed-nazad nikad ne da isti dan dvaput (put od 25 dana: bez duplikata); sat koji stalno skače na isti pogrešan dan dobije sanduk svaki pravi dan; bloom, polje, stari save, restart, analitika. A/B na kodu prije popravke (`11f2f39`): pada 9 od 12. Prolaze samo tri testa protiv varanja (isti dan dvaput, naprijed-nazad, bloom jednom sedmično) — zamrzavanje ni prije nije davalo ništa više, popravka to drži.
**Pravilo:** zaštita od sata unazad mora imati izlaz za sat koji je bio pogrešno naprijed. Dan igre se smije vratiti samo tako da nijedan dan ne da nagrade drugi put: uzet dan ostaje uzet, svjež je samo dan koji igra nikad nije vidjela.

## #415 — zaštita pravog savea samo u GUT-u: smoke pokrenut ručno piše vlasnikov save

**Datum:** 2026-12-31 (sljedeći build · review N-47; nastavak #304)
**Simptom:** agent ili vlasnik pokrene jedan smoke direktno (`godot --path game -s res://scripts/dev/x_smoke.gd`, bez scratch APPDATA). Smoke snimi coine, sezonu, `reduce_motion`, tokene analitike i marker sesije u pravi folder (`%APPDATA%\Godot\app_userdata\Merge Meadow`).
**Uzrok:** #304 je zaštitio samo GUT (pre-run hook `test/save_guard.gd`). Dev skripte (316 sa `_initialize` u `scripts/dev/`) nemaju zajedničku bazu, a pisači u `user://` su u igri.
**Rješenje:** `scripts/autoload/real_save_guard.gd` (preload, bez class_name): skripta glavne petlje iz `res://scripts/dev/` + `user://` pod `%USERPROFILE%\AppData\Roaming` (isto pravilo kao #304, jedno mjesto) = `writes_blocked()`. Tada:
- nijedan pisač ne piše: save (`_write_save_atomic`, karantin, reset), `settings.cfg`, `analytics.json`, `session_state.cfg`, `in_app_review.cfg`, `dev_flags.cfg`, `ads_debug.cfg`, `balance_log.csv`, `CampSmokeUtil.restore_save`;
- `GameState._ready` ispiše `MM SMOKE REFUSED: …` (kako pokrenuti) i ugasi proces poslije prvog frejma sa izlazom **3** (ponovi ga i pri gašenju, da smoke koji sam zove `quit(0)` ne izgleda kao prošao).
Igra, GUT (svoja zaštita) i sve `.ps1` skripte (smoke-all, phone-like-run, screen-matrix, redesign-bench / -bake, ui-redesign-capture, release-check: sve već daju scratch APPDATA) rade kao prije. `MM_ALLOW_REAL_SAVE=1` namjerno pusti alat na pravi save (`grant_test_seeds_and_flowers.gd`). GUT `test_real_save_guard` (6): odluka u oba smjera, komandna linija, isto pravilo kao GUT; save i settings stoje kad je blokirano, a pišu kad nije. Pravi krug na lažnom „pravom" profilu (`USERPROFILE` i `APPDATA` u scratchu, `save_persistence_smoke`): izlaz 3, `player_save.json` i `settings.cfg` bajt po bajt isti (piše samo engine u `logs/`, kao i igra); isti krug sa `MM_ALLOW_REAL_SAVE=1`: `save_persistence_smoke OK`.
**Zamka (mjereno, prva verzija):** samo ugašeni pisači + izlaz poslije prvog frejma su bili GORI od ništa. `quit()` gasi proces tek na kraju frejma, a `save_persistence_smoke` u tom frejmu (poslije `await process_frame`) sam briše `player_save.json` (`DirAccess.remove_absolute`). Snimanje i vraćanje backupa su tada blokirani, pa je save na lažnom „pravom" profilu nestao. Zato `GameState._ready` skine skriptu s glavne petlje (`set_script(null)`): od nje prođe samo `_initialize`, a nijedna od 316 dev skripti tu ne piše u `user://` (provjereno skriptom).
**Pravilo:** novi pisač u `user://` (u igri ili u pomoćniku smokeova) prvo pita `RealSaveGuard.writes_blocked()`. Dev skripta se ručno pokreće sa scratch APPDATA (dev-workflow.md § 2).

## #416 — tap na splashu okine dugme Homea: dodir iz prvog frejma stigne poslije njega

**Datum:** 2026-12-31 (sljedeći build · review N-48; krug 8 skraćuje prozor, postojalo i prije)
**Simptom:** igrač tapne splash dok se igra pali; kad se Home pojavi, Play je već pritisnut (otvori se polje ili krene run), a Home nije ni vidio. Potvrđeno smokeom (2026-12-31): pravi `InputEventScreenTouch` (pritisak + puštanje) poslan usred prvog frejma huba, na mjestu gdje će biti Play, stigne na početku sljedećeg frejma i okine Play (`splash_tap_fired=1`), i kao `-s` skripta i na pravom hladnom startu (`MM_BOOT_PREFETCH=1`).
**Uzrok:** hub gradi Home u svom prvom frejmu (`_finish_boot`), a splash ostaje dok se taj frejm ne nacrta. Dodir iz tog vremena ulaz preda na početku sljedećeg frejma, kad je Home već tu, a ulaz nije blokiran. Blokada `SceneRouter.is_input_blocked()` (400 ms) postoji samo poslije `change_to`. Prijedlog iz reviewa („sva dugmad već poštuju blokadu") ne bi pomogao: Play (`HomeV3PlayButton._gui_input`) je ne pita.
**Rješenje:** `SceneRouter.guard_boot_touches()`: na hladnom startu (isti uslov kao boot prefetch) root ne prima ulaz (`gui_disable_input`) do procesnog frejma POSLIJE prvog frejma, tačno ono što je stiglo dok je splash bio vidljiv. Pritisak progutan → ni puštanje ne okida. Root koji je isključio neko drugi ne dira; router koji nestane vrati ulaz. Smoke `splash_tap_smoke`: prije popravke `splash_tap_fired=1`, poslije 0, a tap kad je Home na ekranu okine Play tačno jednom (oba načina pokretanja). GUT `test_scene_router_boot` +3 (dva frejma, tuđi isključen root, obrisan router). Na telefonu nije provjereno; smoke koristi isti red ulaza (`Input` drži dodir do sljedećeg flush-a).
**Pravilo:** ulaz koji stigne u frejmu poslije dugog frejma je napravljen DOK je taj frejm trajao (igrač nije vidio novi ekran). Ekran koji se pojavi poslije dugog frejma (start, prelaz) ne smije primiti dodir iz tog vremena, a „sva dugmad pitaju blokadu" se provjeri, ne pretpostavi.

## #420 — `GlyphCacheTrim` obriše unos keša fonta iz kog se upravo crta: tekst postane pun crni pravougaonik

**Datum:** 2026-12-29 (sljedeći build, QA kritičar Q-01 i Q-15, [[06-production/sljedeci-build/qa-popravke|qa-popravke]]; nastavak #142)
**Simptom:** na telefonu koji nije širok tačno 1080 px, ~10 s poslije otvaranja polja sezone dugme **Play** (i naslov sezone, Level Path, izbor Endlessa) postane pun pravougaonik u boji teksta i ostaje takav do sljedećeg crtanja (dodir). `glyph_trim_pixel_check` je pokazivao „0 različitih piksela", a headless stres-test (`MM_GLYPH_TRIM=force`) ništa.
**Uzrok:** ključ unosa u kešu fonta je veličina × 64 × oversampling. Raspored traži veličinu `k` na 1,0 (ključ `k·64`), a crtanje veličinu `n` na oversamplingu ekrana (ključ `n·m`, `m` = oversampling × 64, zaokruženo). Kad je `k·64 = n·m` (540 px: `m` = 32, pa tekst od 64 px crta iz unosa rasporeda od 32 px; 360 px: `m` = 21), crtanje i raspored dijele **isti** unos, a `get_size_cache_list` ga vraća kao unos na 1,0. `remove_size_cache` oslobodi njegove teksture, a već snimljene komande crtanja ih i dalje koriste. Tekst ostaje pravougaonik dok se kontrola ne precrta. Stari pixel-check je poslije brisanja slao `THEME_CHANGED` i `queue_redraw` cijelom stablu, pa nikad nije vidio sliku koju vidi igrač. Headless nema crtanja.
**Rješenje:** `GlyphCacheTrim.trim_font` pamti oversampling ekrana (`m`, i dolje i gore zaokruženo) i sve veličine koje je vidio po fontu (ključ: instanca, varijacija, embolden, transform, face). Unos `k` se ne briše kad je `k·64` djeljivo s nekim `m` i `k·64 / m` je viđena veličina. Isto pravilo važi za brisanje na prvom radnom frejmu predgrijavanja i za `force`. `glyph_trim_pixel_check` dobija sliku **B0** (3 frejma poslije brisanja, bez `THEME_CHANGED` / `queue_redraw`), ekran „field" (polje sezone) i pada na bilo kakvu razliku A2 → B0. A/B na 540 × 1200: stari kod Home 1498 px i field 2416 px razlike (naslov „Country Bloom" pun crnih blokova), novi 0 na 7 ekrana. Na 720 × 1600 i 1440 × 3200 je novi kod 0. GUT: 4 nova testa (pravilo ključa, sačuvan dijeljeni unos, brisanje nedijeljenih).
**Cijena:** na 540 × 1200 ostaje 99 unosa na 1,0 sa 6 slika (1,9 MB). Static je Home 120,0 prema 117,3 MB, run 103,5 prema 101,7 i Arena 120,6 prema 119,2 MB (+1,4 do +2,7 MB, po jedan prolaz, `startup_memory_bench` MM_IDLE=11). Na 720 i 1440 px sudara skoro nema (`m` = 42/43 i 85), pa ušteda iz #142 ostaje. Na 1080 px brisanja nema, kao i prije.
**Pravilo:** keš fonta na 1,0 smije se brisati samo kad se iz tog unosa ne crta, a to nije isto što i „oversampling ekrana ≠ 1". Provjera ide preko ključa (`k·64 = n·m`). Test koji provjerava brisanje keša slika ekran **bez** ponovnog crtanja (ono što igrač vidi), na širini koja daje sudar (540 px), i ne oslanja se na headless.

## #421 — Android Back na Homeu (i gest „nazad" s ivice) gasi igru bez pitanja

**Datum:** 2026-12-29 (sljedeći build, QA kritičar Q-02, [[06-production/sljedeci-build/qa-popravke|qa-popravke]])
**Simptom:** Back (dugme ili gest s ivice ekrana) na Homeu, na Shopu / Journalu / Campu / Areni, na polju sezone bez otvorenog sheeta, i usred runa — igra se odmah ugasi. Gest s ivice se lako desi pri swipeu po hubu ili u runu.
**Uzrok:** `application/config/quit_on_go_back` nije postavljen, pa vrijedi zadani `true`: `SceneTree` na `Window.go_back_requested` zove `quit()`. Ekrani su `NOTIFICATION_WM_GO_BACK_REQUEST` obrađivali samo za svoje prozore (Settings, Ormar, cvijet, polje, pauza), a ostalo je padalo na izlaz. Run je Back primao samo na pauzi.
**Rješenje:** `quit_on_go_back = false` u `project.godot`. `BackNav` (dijete `SceneRoutera`, `scripts/autoload/back_nav.gd`) prima Back prvi (roditelj prije djece), zapamti stanje i odluku donese na kraju frejma, kad su ekrani rekli svoje. Ekran koji iskoristi Back javi `SceneRouter.note_back_handled()` (polje, sheet korpe / Boosts, Ormar, cvijet, Settings, prozor Arene, run). Ostatak: najgornji otvoren `PopupModal` se zatvori ako se zatvara tapom van, inače ostaje (odluka); stranica huba ≠ Home → Home; Home bez ičega otvorenog → toast „Press back again to exit", drugi Back u 2 s izlazi. Run: Back usred trke ili odbrojavanja → pauza, na pauzi → Keep running. Smoke `back_button_smoke` šalje pravi `NOTIFICATION_WM_GO_BACK_REQUEST` i `go_back_requested` na 14 mjesta. A/B: sa starim `project.godot` proces izađe na prvom Backu, bez reda „OK".
**Pravilo:** svaki ekran ili prozor koji sam obradi Back javi `SceneRouter.note_back_handled()`, i provjeri `SceneRouter.is_back_handled()` ako je ispod nečega što Back zatvara prvo (sheet na polju). Novi `PopupModal` ne treba ništa: BackNav zatvara najgornji. Smoke za Back šalje i notifikaciju (`root.propagate_notification`) i signal (`root.go_back_requested.emit()`), jer `quit_on_go_back` reaguje na signal.

## #422 — sheet koji pri otvaranju snimi stanje, pa ga primijeni na zatvaranje, pregazi promjenu napravljenu negdje drugo

**Datum:** 2026-12-29 (sljedeći build, QA kritičar Q-04 i Q-13)
**Simptom:** Ormar otvoren → tab bar → Shop → kupi ili obuci Frost → Home: Ormar je i dalje otvoren, pokazuje stari izgled i Frost kao nekupljen; zatvaranje skine Frost (coini ostaju potrošeni). Ormar otvoren → aplikacija u pozadinu → ubijena: izbor iz Ormara izgubljen.
**Uzrok:** `WardrobeSheet.open` snimi obučeno (`_saved`, `pending`), a `close` primijeni cijeli `pending`. Ništa između ne javlja sheetu da se `GameState` promijenio. Home pri odlasku na drugu stranicu (`on_meta_page_left`) zatvara samo Daily goals i Level Path, pa Ormar ostaje otvoren iza Shopa. Snimanje je bilo samo na zatvaranje.
**Rješenje:** `on_meta_page_left` zatvara Ormar (tiho, bez zvuka i toasta; izbor se snimi kao na Close), sheet korpe i Boosts. Zatvaranje primjenjuje samo slotove koje je igrač mijenjao u Ormaru (`pending ≠ _saved`), a ostali ostaju kakvi su u `GameState`u. Dok je Ormar otvoren, `cosmetics_changed` osvježi `_saved`, `pending` i pregled. Na `APPLICATION_PAUSED` / `WM_CLOSE_REQUEST` izbor se primijeni i snimi odmah, a sheet ostaje otvoren. Smoke `qa_fixes_smoke` (Q-04 a–c, Q-13). A/B: stari kod pada na 9 provjera (Q-04 7, Q-13 2). Poslije snimanja na pauzi snimljeno stanje postaje novo polazno, inače izbor poslije povratka u igru koji je jednak starom stanju ne bi bio primijenjen (smoke je to uhvatio).
**Pravilo:** sheet koji drži „nacrt" (pending) stanja iz `GameState`a pri zatvaranju primjenjuje samo ono što je igrač u njemu mijenjao, sluša signal promjene dok je otvoren i zatvara se kad igrač ode s njegove stranice. Ono što je igrač izabrao snima se i na `APPLICATION_PAUSED` (Android smije ubiti aplikaciju u pozadini).

## #430 — promjena defaulta postavke: vrijednost iz settings.cfg ne kaže da je igrač birao

**Datum:** 2026-12-29 (run tap: „Tap to move" po defaultu uključen, grana `claude/run-tap-default`)
**Simptom (izbjegnut):** naivna migracija „ako je `tap_to_move` false, upali ga" bi upalila i igraču koji ga je sam ugasio. Obratno, „poštuj snimljeno" bi ostavila ugašeno svakome ko je ikad snimio bilo koju postavku.
**Uzrok:** `SettingsScreen._save` i `Reminders` snimaju **cijeli rječnik** postavki. Promjena muzike zato u settings.cfg upiše i `tap_to_move: false` (stari default), a to nije igračev izbor. Po vrijednosti se ne može razlikovati „nije dirao" od „ugasio je".
**Rješenje:** zastavica `tap_to_move_chosen` u settings.cfg postavlja se samo kad igrač dodirne prekidač (`settings_screen._on_toggle`). `UiSettings.tap_to_move_of` uzima snimljenu vrijednost samo uz zastavicu, a inače vraća novi default (uključeno). `load_settings` / `save_settings` primaju putanju, pa GUT `test_tap_to_move_default` radi s pravim ConfigFileom.
**Pravilo:** kad se mijenja default postavke koja se snima uz ostale, dodaj zastavicu „igrač birao" (ili verziju defaulta) i migriraj po njoj, nikad po vrijednosti. Prije toga provjeri u `play-uploads.md` koji je build uopšte imao tu postavku (ovdje build 22, koji nikad nije bio na Playu).

## #431 — tap_gate odbija tap u lekciji koja ga spominje (Player dobija dodir prije kartice)

**Datum:** 2026-12-29 (run tap)
**Simptom:** lekcija prvog runa „Swipe to move" čeka potez lijevo i desno. Sa „or tap either side" u tekstu tap ne bi radio, jer `_tap_allowed` odbija sve dok `Guide.is_running()`.
**Uzrok:** build 22 je odbijao tap za vrijeme bilo koje lekcije. `Player._input` dobija svaki dodir prije GUI-ja, pa bi tap na karticu (Skip) pomjerio Pipa. Lekcija tipa `wait: action` pušta dodire kroz overlay (`MOUSE_FILTER_IGNORE`), ali tap nikad nije stizao do koraka.
**Rješenje:** `_tap_allowed` u stanju `_STATE_GUIDE` pita `_guide_takes_tap`: korak čeka potez (`wait == "action"`), a tap nije na `card_rect()` + 16 px. Lekcije s dugmetom pauziraju stablo, pa ih gate i dalje odbija. `run_lane_swipe_smoke` §10 / §13: tap na karticu ne radi ništa, a swipe desno + tap lijevo završi lekciju (ne kao Skip).
**Pravilo:** gesta koju tekst lekcije spominje mora proći kroz isti gate kao u igri. Sve što čita `_input` prije GUI-ja mora isključiti karticu vodiča (`card_rect`), ne cijelo vrijeme lekcije.

## #463 — brisanje smokea izbačene funkcije obriše i provjere koje važe za ostatak igre

**Datum:** 2026-12-31 (Mochi izbačen, `docs/06-production/sljedeci-build/mochi-izbacen.md`)
**Simptom:** `companion_picker_smoke.gd` je obrisan s Mochijem. U njemu je bio i dio g6: tap na nekupljen Blossom pod velom zatvori Ormar, otvori Shop i skrola Looks do Blossom kartice. Nijedan drugi smoke to ne provjerava (`premium_pip_smoke` gleda samo signal `shop_requested` za Sir Pipa). Bez nje bi pukla veza Ormar → Shop prošla sve testove.
**Uzrok:** ime fajla je govorilo o izbačenoj funkciji („companion picker“), pa je izgledalo da je cijeli fajl o njoj. Provjere su bile grupisane po buildu (g1, T15, g6), ne po funkciji.
**Rješenje:** g6 je prenesen u novi `wardrobe_shop_link_smoke.gd`, sa čekanjem stanja (`SmokeWait`) iz grane za testove builda 23. g1 (birač) i T15 (kartica vodiča na Mochiju) su obrisani.
**Pravilo:** prije brisanja test fajla izbačene funkcije pročitaj svaku provjeru u njemu. Za svaku pitaj važi li i bez te funkcije. Ako važi, prenesi je u fajl s imenom koje opisuje šta provjerava. `git grep` po imenu metode (npr. `_cosmetic_cards`) pokaže pokriva li je još neko.

## #464 — headless proba na više veličina ekrana: `root.size` bez `_apply_tall_screen()` ostane 1080×1920

**Datum:** 2026-12-31 (Mochi izbačen, proba rasporeda Ormara i Arene umjesto `screen-matrix`)
**Simptom:** proba je postavila `root.size` na 1080×1920, 1080×2400 i 1440×1920 i javila `PROBE OK`. Ispis je pokazao da je `get_visible_rect()` na sve tri bio 1080×1920. Proba je tri puta provjerila isti ekran. Lažno zeleno.
**Uzrok:** stretch je `canvas_items` sa osnovom 1080×1920 i aspektom `KEEP`. Za ekran viši od 16:9 `GameState._apply_tall_screen()` prebaci aspekt na `EXPAND`, pa stranica postane viša. Poziva se na boot i na `size_changed` prozora, ali u headless `-s` skripti promjena `root.size` to ne pokrene. Zato ga svi smokeovi na više omjera zovu ručno (`daily_goals_smoke`, `app_update_smoke`). Širi ekran (1440×1920) namjerno ostaje 1080×1920.
**Rješenje:** poslije `root.size = …` pozovi `GameState._apply_tall_screen()` pa sačekaj 2 frejma (kao `daily_goals_smoke` korak 9). Proba ispisuje vidljivi pravougaonik za svaku veličinu.
**Pravilo:** test na više omjera mora ispisati `get_visible_rect()` i provjeriti da je na visokom ekranu (1080×2400) stranica zaista viša od 1920. Inače ne zna testira li išta. Šablon: `daily_goals_smoke._step_sizes`.

## #467 — „klik ne radi" u Shopu nije bio bag unosa nego ugašeno dugme

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** vlasnik (miš, laptop) klikne kupljenu stvar ili prozor kartice u Looksu — ništa se ne desi.
**Uzrok:** stari Looks za `owned` crta ugašeno „✓ Yours" (`is_tappable` false), a prozor kartice nema radnju. Klik stiže do dugmeta, samo ga dugme ignoriše.
**Dijagnostika:** sonda s pravim klikom (`Input.parse_input_event`, prozor van ekrana), spisak kontrola ispod tačke i stanje dugmeta.
**Rješenje:** svaka kartica ima radnju (pop-up); ugašeno dugme pušta dodir kartici (`ShopBuyButton.pass_when_idle`).
**Pravilo:** `looks_no_dead_tap_smoke`: svaki tap mora dati reakciju. Test ide sa saveom kao igračev (s kupljenim stvarima), ne s praznim saveom.

## #468 — `-s` smokeovi napisani bez pokretanja nisu se ni kompajlirali

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji); dopuna za #250
**Simptom:** novi smokeovi U2 nisu prošli ni kompajliranje.
**Uzrok:** statički su koristili `UiShopLooks`, `UiShopV2`, `LookStagePip`, `UiCoinPrice` i `ShopSheet`: klase koje (i preko ovisnosti) zovu `GameState` / `IAPManager`, kojih u `-s` kompajliranju još nema (#250).
**Rješenje:** te klase se učitaju u `_run()` kroz `load()`.
**Pravilo:** smoke se pokrene prije nego što se javi gotovim. Brza provjera bez Godota: skripta koja za svaki `class_name` prati ovisnosti do autoloada i javi koje „otrovne" klase smoke koristi statički.

## #469 — pop-up bez `under` ne sakriva listu ispod (pravilo 5), i niko to ne vidi

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** lista Looksa se crtala ispod neprozirnog pop-upa. Na ekranu se ne vidi, ali troši crtanje.
**Uzrok:** `LookSheet` nije postavio `under`. Uhvatio ga je samo `look_sheet_smoke` (`is_under_hidden`).
**Rješenje:** `_sheet.under = self`, kao u Seasons.
**Pravilo:** svaka nova `ShopSheet` podklasa postavlja `under` ili izričito kaže zašto ne.

## #470 — meni s više pilula nego što stane: zadnja pilula ispod Filtera, tap ide u prazno

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** kad je Album postao kategorija (4 pilule), red je bio ~1 100 px u 888 px. Trail je bio pola sakriven, a tap na njega nije mijenjao kategoriju.
**Rješenje:** pilule se stisnu (`LooksRail.fit_level`); smoke provjerava da sve stoje lijevo od Filtera (`pills_fit`).
**Pravilo:** kad se doda kategorija, test mjeri širinu reda, ne samo da pilula postoji.

## #471 — zvuk s cooldownom „nestane" u testu koji tapka brže od igrača

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** Take off odmah poslije Wear nije pustio zvuk u smokeu.
**Uzrok:** `wear` ima cooldown 250 ms (`sounds.json`). Nije bag igre.
**Rješenje:** test čeka 0,3 s.
**Pravilo:** prije provjere `_heard(x)` pogledaj `cooldown_ms` tog zvuka.

## #472 — `redesign-bake.ps1 -RevertEolNoise` u svježem worktreeju vraća fajl po fajl

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** 972 fajla ≈ 40 min, i sudar s drugim `git checkout` na `index.lock`.
**Rješenje:** jedan `git diff --ignore-cr-at-eol --name-only`, pa `git checkout` u paketima (`xargs -0 -n 100`, #465).
**Pravilo:** masovno vraćanje fajlova ide u paketima, nikad jedan `git` poziv po fajlu.

## #473 — `Start-Process -PassThru` bez `$p.Handle` vrati prazan `ExitCode`

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** poslije `WaitForExit` je `ExitCode` prazan, pa skripta ne zna je li Godot pao.
**Rješenje / pravilo:** u PowerShellu 5.1 odmah poslije pokretanja `$null = $p.Handle`; tek tada `ExitCode` poslije `WaitForExit` ima vrijednost.

## #474 — Gradient id u regexu pečenja

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji); u nacrtu U2-a bilo #340
**Simptom:** pečeni PNG dijela scene ispadne prazan.
**Uzrok:** `s-sun` / `g-sun` su id-jevi `radialGradient`, pa ih `extract` „nađe" kao dio.
**Pravilo:** regex dijelova gađa samo crteže (`cloud-*`), ne id-jeve iz `<defs>`.

## #475 — `position.x = …` na Controlu s anchorima „ispeče" širinu u offsete

**Datum:** 2026-12-31 (U2 Looks, grana `claude/u2-looks-finish`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji); ispravka `453ff2d`, provjerena tek u krugu integracije poslije spajanja
**Simptom:** u hubu je Shop › Looks bio 1 128 px (ekran 1 080), pa je desni čip zaglavlja bio van ekrana. U samostalnom Shopu sve je bilo uredu.
**Uzrok:** prelaz taba je klizao stranicu preko `position.x`. Godot tada računa offsete iz trenutne širine, a hub gradi stranicu dok je roditelj uži, pa razlika ostane zauvijek.
**Dijagnostika:** izmjeri `size` svih stranica u pravom hubu, ne samo u samostalnoj sceni.
**Rješenje:** `ShopScreen._set_page_x` pomjera `offset_left` i `offset_right` zajedno, pa širina uvijek prati roditelja.
**Pravilo:** full-rect stranice se ne pomjeraju kroz `position`; smoke mjeri širine stranica u hubu.

## #480 — `git status --short` stavi navodnike oko putanje s razmakom, pa masovno vraćanje fajlova pukne

**Datum:** 2026-12-31 (Mochi izbačen, vraćanje EOL šuma poslije `--import`)
**Simptom:** lista ` M` fajlova iz `git status --short` ide u `xargs git checkout --`. Git javi `pathspec '"design_handoff_wardrobe/design/Wardrobe Specs.dc.html"' did not match` i stane, pa ~970 `.import` fajlova ostane izmijenjeno. Lista „mojih“ fajlova (`git diff --name-only`) nije imala navodnike, pa se ista putanja nije poklopila ni pri izuzimanju.
**Uzrok:** `git status` po defaultu citira putanje sa razmakom ili ne-ASCII slovima (`core.quotepath`). `git diff --name-only` citira samo ne-ASCII. Dvije liste istog fajla nisu iste.
**Rješenje:** `git -c core.quotepath=off status --porcelain`, skini navodnike, a za `xargs` koristi `-z` / `-0`. Poslije provjeri `git status` da je ostalo samo tvoje.
**Pravilo:** spisak fajlova za skriptu uzimaj sa `-z` (`git status -z`, `git diff --name-only -z`) i `xargs -0`. Nikad ne poredi spiskove iz dvije različite git komande bez `core.quotepath=off`. Repo ima foldere s razmakom (`Mobilna igra`, `Wardrobe Specs.dc.html`).

## #485 — izbačena stvar iz kataloga obori smokeove koji imaju tvrdi spisak ili broj kartica

**Datum:** 2027-01-01 (sljedeći build, [[06-production/sljedeci-build/trail-ukrasi-v2|Trail v2]])
**Simptom:** poslije izbacivanja Mushroom Rings i Bunting Flags (i 8 novih sezonskih ukrasa) GUT je zelen, a `meta_hub_flow_smoke` pada sa „expected 21 cosmetic cards got 27“. Isti tvrdi broj ima `shop_open_smoke`, a spisak id-jeva `shop_looks_v2_smoke`, `wardrobe_smoke` (s cijenama), `cosmetics_3_bench` i `cosmetics_3_capture`.
**Uzrok:** smokeovi provjeravaju katalog prepisanim spiskom ili brojem kartica (namjerno, da uhvate slučajno izgubljenu stavku), a GUT ne pokreće smokeove.
**Rješenje:** svi spiskovi i brojevi ažurirani (27 = 5 + 10 + 4 opšta + 8 sezonskih Trail ukrasa). Smokeovi koji su direktno pisali `equipped["trail"]` sada zovu `set_trail_enabled` (run čita listu uključenih).
**Pravilo:** kad se stvar dodaje ili izbacuje iz `cosmetics.json`, prvo `grep` po id-ju i po starom broju kartica u `scripts/dev/` i `test/`, pa pusti sve smokeove koji pominju `cosmetic`, `trail`, `looks` ili `wardrobe` — ne samo GUT.


## #486 — vraćanje iz .tmp / .bak pregazi save koji je učitavanje upravo snimilo

**Datum:** 2027-01-01 (sljedeći build, [[06-production/sljedeci-build/trail-ukrasi-v2|Trail v2]], review N-69)
**Simptom:** (test) živi fajl fali, `.tmp` ima Bunting Flags → učitavanje vrati 2 500 coina, ali na disku ostane stari tekst rezerve: Bunting u `owned`, bez `cosmetic_refunds`, stari broj coina. Sljedeće pokretanje bi povrat isplatilo opet.
**Uzrok:** `load_player_save` u grani rezerve prvo zove `_apply_save_dict` (koji na kraju sam snima: povrat izbačenih stvari, i ranije migracija boostera), pa tek onda upiše **originalni tekst rezerve** u živi fajl — preko upravo snimljenog novijeg stanja.
**Rješenje:** grana rezerve zapamti `_save_disk_hash` prije primjene; ako se promijenio (učitavanje je već snimilo), tekst rezerve se ne upisuje. Test: `test_trail_decor_refund_load.gd` (`.tmp`, `.bak`, dva učitavanja).
**Pravilo:** sve što `_apply_save_dict` mijenja i snima mora preživjeti i put kroz rezervu — test za novu migraciju učitava i živi fajl i `.tmp` / `.bak`, pa čita disk, ne samo memoriju.

## #495 — `Callable.bind()` dodaje argumente NA KRAJ: `pick.bind(slot)` na signalu `(item_id)` zove `pick(item_id, slot)`

**Datum:** 2027-01-01 (Garderoba redizajn, `docs/04-experience/ui-redesign/ugradnja/garderoba.md`)
**Simptom:** GUT `test_wardrobe_tap_wear`: tap na karticu ništa ne obuče. `apply_wardrobe` dobije slot `"pip_blossom"` i stvar `"pip_skin"`, pa vrati prazan spisak promjena. Nema greške u logu.
**Uzrok:** kartica emituje `wear_tapped(item_id)`, a veza je bila `card.wear_tapped.connect(pick.bind(_slot))`. `bind` argumente dodaje **iza** onih iz signala, pa je poziv bio `pick(item_id, _slot)`. Tipovi su isti (`String`, `String`), zato se ništa ne buni.
**Rješenje:** lambda koja imenuje redoslijed: `card.wear_tapped.connect(func(iid: String) -> void: pick(sid, iid))` (`sid` je lokalna kopija, ne polje koje se mijenja).
**Pravilo:** `bind` samo kad vezani argumenti idu na kraj potpisa. Kad vezani argument treba biti prvi, koristi lambdu. Test koji tapne pa provjeri `GameState` to hvata odmah, a test koji gleda samo signal ne hvata.

## #496 — `PopupToast` je prvih ~180 ms proziran: test koji čita tekst pilule odmah poslije radnje vidi prazno

**Datum:** 2027-01-01 (Garderoba redizajn)
**Simptom:** `test_wardrobe_tap_wear` / `test_wardrobe_trail_toggle`: „toast should name the item", a tekst je `""`, iako poruka na ekranu izađe.
**Uzrok:** `PopupToast.show_text` pokrene ulaz pilule (alfa 0 → 1) i tekst se u labelu upiše tek u prvom koraku animacije. Test je čitao isti frejm.
**Rješenje:** `WardrobeSheet.last_toast()` vraća zadnji tekst koji je Ormar poslao (upisuje se u `_show_toast` prije animacije). Testovi čitaju to, a smoke čeka pilulu `SmokeWait`om.
**Pravilo:** za poruke s animacijom test čita izvor (šta je poslano), ne crtež u istom frejmu. Ako test mora gledati crtež, neka čeka stanje (`SmokeWait.until`), ne fiksni broj frejmova.

## #497 — klasa koju smokeovi imenuju statički počne koristiti autoload: svi `-s` smokeovi s njom padnu na parsiranju (#250 iznova)

**Datum:** 2027-01-01 (Garderoba redizajn)
**Simptom:** prva verzija je nova pravila (prva kategorija, šta ide u mrežu, broj u Shopu) stavila u `UiWardrobe` kao `static func`, a one čitaju `GameState`. `notify_dots_smoke`, `iap_off_smoke` i `wardrobe_smoke` zovu `UiWardrobe.*` statički, pa bi pali prije prvog reda s `Identifier "GameState" not declared in the current scope` (isto kao #250). Uhvaćeno pregledom prije prvog pokretanja, pomoću `git grep "UiWardrobe\." game/scripts/dev`.
**Uzrok:** `-s` skripta (`extends SceneTree`) se kompajlira prije autoloada, pa svaka klasa koju imenuje statički, kao i sve što ta klasa imenuje, mora biti bez autoloada. `UiWardrobe` je do tada bio samo konstante i crtanje.
**Rješenje:** pravila sa stanjem su prebačena u novu `WardrobeRules` (`scripts/ui/wardrobe/wardrobe_rules.gd`), a `UiWardrobe` je opet bez autoloada (samo konstante, boje, tekstovi). Smokeovi `WardrobeRules`, `WardrobeTrail` i `LooksRail` uzimaju kroz `load("res://…").new()` / `load(…)` (helperi `_rules()`, `_trail()`). Ista zamka je u `UiShopV2` (čita `GameState`), pa `wardrobe_smoke` za višak panela koristi broj 64 umjesto `UiShopV2.RADIUS_SHEET`.
**Pravilo:** `Ui*` klase s konstantama ostaju bez autoloada. Čim funkcija treba `GameState`, ide u posebnu klasu. Prije nego dodaš `GameState` u postojeću klasu, `git grep -l "<Klasa>\." game/scripts/dev` pokaže koji je smokeovi imenuju.

## #498 — ShopSheet panel je namjerno 64 px viši od `sheet_h`: provjera „sheet = visina stranice" uvijek pada

**Datum:** 2027-01-01 (Garderoba redizajn)
**Simptom:** `wardrobe_smoke`: `sheet rect [P:(0, 24), S:(1080, 1673)] on page 1633`. Izgleda kao da sheet viri 64 px ispod ekrana.
**Uzrok:** `ShopSheet` (U0a) crta panel visok `sheet_h + UiShopV2.RADIUS_SHEET`, da se donji zaobljeni uglovi sakriju ispod dna stranice (isto radi Shop). Sadržaj (`body`) je `sheet_h - HEAD_H` i završava tačno na stranici.
**Rješenje:** smoke poredi `panel.size.y - 64` sa `page.size.y - TOP_GAP` i posebno provjerava da mreža (`ItemGrid`) završava na dnu stranice ili iznad.
**Pravilo:** za sheet provjeravaj kraj **sadržaja** (skrol ili mreža), ne kraj panela. Panel svjesno ide ispod ruba.

## #499 — pločica koja sluša samo `InputEventMouseButton`: smoke s dodirom direktno na čvor kaže „tap ne radi", a na telefonu radi

**Datum:** 2027-01-01 (Garderoba redizajn, `wardrobe_touch_smoke`)
**Simptom:** `finger tap on Looks did not open the Wardrobe`. Na telefonu pločica „Looks" na polju radi.
**Uzrok:** `FieldWardrobeButton._gui_input` prima samo miš. Na Androidu dodir ide kroz `Input`, a Godot doda emulirani miš (`emulate_mouse_from_touch`), pa pločica dobije klik. Smoke je slao `InputEventScreenTouch` pravo u `push_input`, pored `Input`a, pa emulirani miš nije nastao.
**Rješenje:** smoke prvo uključi `TouchDrive.phone = TouchDrive.phone_supported(self)`: dodir ide kroz `Input.parse_input_event`, kao na telefonu, pa nastaje i emulirani miš. Ako proces ne isporučuje dodir kroz `Input`, smoke padne s jasnom porukom, a ne lažno.
**Pravilo:** smoke „pravi prst" uvijek koristi `TouchDrive.phone` (šablon `looks_no_dead_tap_smoke`). Dodir direktno na viewport ne prolazi kroz emulaciju miša, pa testira drugi put od telefona.

## #500 — link „Wardrobe" iz Shop › Looksa otvara Ormar uvijek na Pipu: rezervni put ne šalje kategoriju

**Datum:** 2027-01-01 (Garderoba redizajn, `wardrobe_shop_link_smoke` g6)
**Simptom:** Shop › Looks na Meadow → „Wardrobe": Ormar se otvori, ali na Pipu. Smoke: `Looks → Wardrobe should open on meadow_bg, got pip_skin (open true, field true, transitioning false)`.
**Uzrok:** `ShopPageLooks._on_wardrobe_link` prvo traži čvor u grupi `main_menu` i njemu šalje kategoriju. Home u hubu nije u toj grupi, pa kod uvijek ide drugim putem (stranica `Page_1` iz huba), a taj je zvao `open_wardrobe_from_shop()` bez kategorije. Prvi put je dobio argument, drugi nije, a u hubu radi samo drugi.
**Rješenje:** kategorija se uzme jednom, prije prelaska, i ide na oba puta. Usput `open_wardrobe_from_shop` više ne čeka fiksno 4 frejma. Čeka dok je polje otvoreno i prelaz stao (najviše 120 frejmova), jer Ormar odustane od otvaranja usred prelaza.
**Pravilo:** kad funkcija ima dva puta do istog cilja (grupa / rezervna putanja), novi argument dodaj na **oba** (`git grep` po imenu metode). Smoke mora provjeriti **rezultat** (otvorena kategorija), ne samo da se nešto otvorilo. Dijagnostika u poruci pada (otvoren, polje, prelaz) odmah kaže koji dio nije istina.

## #501 — priprema u koracima (`await get_tree().process_frame`) u čvoru koji izađe iz stabla: `get_tree()` je null usred petlje

**Datum:** 2027-01-01 (Garderoba redizajn, `qa_fixes_smoke`)
**Simptom:** `qa_fixes_smoke` ispiše `OK`, a u logu je dvaput `SCRIPT ERROR: Invalid access to property or key 'process_frame' on a base object of type 'null instance'` u `LookStagePip._pack_layer`. Skripta za smokeove to broji kao pad.
**Uzrok:** Ormar sada ima `LookStagePip` na bini. Njegova priprema skina (slike → atlas dijelova → rig) ide u koracima i između njih čeka frejm. Smoke je otvorio Ormar i odmah prešao u run. Hub je izašao iz stabla usred pripreme, pa je sljedeći `get_tree()` u petlji vratio null. Token pripreme se mijenjao samo na novi `prepare`, a ne na izlazak iz stabla.
**Rješenje:** `LookStagePip._notification(NOTIFICATION_EXIT_TREE)` poveća `_token` i obriše `_prep_key`. Svaki korak pripreme poslije `await` provjeri token i stane prije sljedećeg `get_tree()`. Kad se isti skin kasnije traži, priprema kreće iznova (ne ostaje „u toku" zauvijek).
**Pravilo:** korutina u čvoru koja čeka frejmove mora se prekinuti kad čvor izađe iz stabla: token ili `is_inside_tree()` se provjerava poslije **svakog** `await`, prije sljedećeg `get_tree()`. Izlazak iz stabla poveća token u `NOTIFICATION_EXIT_TREE`.

## #502 — bina Pipa iz Looksa u širokom i niskom okviru: slika, čestice i Pip izlaze iznad bine, preko menija

**Datum:** 2027-01-01 (Garderoba redizajn, matrica ekrana `wardrobe_matrix_capture`)
**Simptom:** na 16:9 (bina 1032 × 425) Pipova glava i uši idu ~170 px iznad bine, preko pilula Pip / Album. Na 19,5:9 i 20:9 pahulje i oblaci skina lete preko menija kategorija i reda „Looks only". Na 21:9 je sve u redu.
**Uzrok:** `LookStagePip` kadrira „cover": k = max(širina / 1060, visina / 1080), a slika je poravnata dnom. Slika je skoro kvadratna, pa je na širokoj niskoj bini njen vrh visoko iznad bine. Glava Pipa je u bini tek od visine ~594 px. Pozadinske slike se crtaju odsječene na binu, ali dijelovi (PartMotion), pad (latice, pahulje) i rig Pipa ne. GL Compat na laptopu ne reže ni `clip_contents` (#24). U pop-upu Looksa iznad bine je puno zaglavlje, a u Ormaru su tu providni red i meni.
**Rješenje:** `LookStagePip.contain` (uključen samo u Ormaru, pop-up je kao prije):
- Pip stane cijeli: slika se spusti (stopala najviše 36 px iznad dna), a Pip se smanji tek za ostatak (na 16:9 ~7 %).
- Dio čiji vrh je iznad bine se ne crta.
- Pad kreće od vrha bine, ne od vrha slike.

Ormar ispod bine ima traku u boji panela iznad dijelova bine (z), a naslov sekcije i mreža su iznad trake, pa pad ne izlazi preko kartica. GUT `test_short_stage_keeps_pip_inside`; matrica na 6 omjera.
**Pravilo:** kad se postojeća bina (ili bilo šta što crta van svog recta) stavi u novi okvir drugačijeg omjera, prvo slikaj matricu ekrana (`screen-matrix.ps1 -Script … -Offscreen`) i pogledaj **ivice** bine. Zaštita od prelijevanja je ono što je iznad i ispod bine u starom okviru, a ne `clip_contents`.

## #503 — „obuci na tap" plati sve slušaoce `cosmetics_changed` u frejmu tapa: 136 ms (skriven Shop 50–65 ms)

**Datum:** 2027-01-01 (Garderoba redizajn, A/B `wardrobe_ab_bench` + sonda `wardrobe_tap_probe`)
**Simptom:** A/B: tap na karticu u novom Ormaru 125–200 ms u jednom pozivu (stari 7–15 ms, jer je samo birao). Zatvaranje je palo s 52–93 ms na ~1 ms. Posao se preselio, i bio je veći nego što se mislilo.
**Uzrok:** svaki `apply_wardrobe` emituje `cosmetics_changed`. Sonda mjeri svakog slušaoca posebno:
- `ShopScreen` (lambda → `refresh_shop()`) 49–67 ms, iako Shop nije na ekranu;
- skriveni Pip rigovi koji prate obučeno (Level Path, Camp, Arena, kraj taba) 3–6 ms svaki;
- bina Ormara ~9 ms;
- vidljiv Pip na polju ispod Ormara, pri prvom oblačenju skina: 200–300 ms. `set_skin` → `sub()` → `atlas_for()` pravi atlas u tom frejmu (čeka posao na niti ili rasterizuje SVG na glavnom threadu). Ovo se vidjelo tek u drugom krugu sonde, kad atlasi nisu bili unaprijed spremni.

Stari Ormar je to plaćao jednom, na zatvaranju.
**Rješenje:**
- `ShopScreen._on_cosmetics_changed` ne osvježava dok Shop nije trenutna stranica huba (`_current` od `_enter_shop` do `hub_page_left`), jer ulaz ionako zove `refresh_shop()`.
- `UiPip._on_cosmetics`: skriven rig samo označi `_skin_stale` i sagradi skin kad se opet vidi (`_sync_hidden` → `call_deferred`).
- Vidljiv rig (`_follow_skin`) obuče novi skin tek kad je atlas spreman (`request_atlas`, pa `atlas_ready` po frejmu; poslije `ATLAS_WAIT_MSEC` ga UiPip ionako napravi na glavnom threadu). Do tada nosi stari skin. Direktan `set_skin` ostaje odmah.
- GUT `test_hidden_pip_builds_the_new_skin_when_shown`.
**Pravilo:** kad radnja iz „jednom na kraju" postane „na svaki tap", izmjeri slušaoce njenog signala pojedinačno (šablon: `wardrobe_tap_probe.gd` skine veze, pa zove svaki Callable sam). Slušalac čiji rezultat se ne vidi (stranica van ekrana, skriven rig) zapiše „prljavo" i uradi posao kad se pokaže.

## #504 — fiksni pikseli u okviru čija visina zavisi od ekrana: natpis Albuma se preklapa, druga poruka pada iza donje trake

**Datum:** 2027-01-01 (Garderoba redizajn, matrica ekrana)
**Simptom:**
- Na 16:9 bina Albuma (425) crta malu stranicu, a pločica „Bloom Album" i broj „4 / 48" su fiksnih 38 / 34 px, pa tekst ulazi jedno u drugo.
- Dva brza tapa u Traila daju dvije poruke jednu ispod druge. Druga je 116 px niže, iza donje trake huba.
**Uzrok:**
- Stranica Albuma je računata od visine bine, a slova, pločica i razmaci su ostali u punoj veličini.
- `PopupToast` slaže pilule nadolje od `lane_y` (korak 116, najviše 2). Traka Ormara je postavljena za jednu pilulu.
**Rješenje:**
- Stranica se crta u jedinicama pune veličine (`REF_PAGE_H` 700) i umanji jednom transformacijom (`draw_set_transform`, i uglovi okvira). Prvi pokušaj nije uspio: `UiHomeV3.draw_text` postavi svoju transformaciju i na kraju vrati IDENTITY, pa su natpis i sve ćelije poslije njega ispali u punoj veličini. Matrica je to pokazala. Album sada ima svoj `_text`, koji slova crta u transformaciji stranice (veličina px × umanjenje, oštro).
- Ormar prije nove poruke zove `_toast.clear()`, jer važi samo zadnja promjena.
- GUT `test_only_the_last_toast_stays`; matrica.
**Pravilo:** crtež u okviru promjenljive visine crtaj u jednoj referentnoj veličini i skaliraj cijeli (ne samo okvir). Pomoćne funkcije za crtanje koje same zovu `draw_set_transform` (`UiHomeV3.draw_text`) brišu tvoju transformaciju: unutar skalirane stranice ih ne zovi. Traka poruka mora imati mjesta za `TOAST_MAX` pilula iznad donje trake, ili pokazuje samo jednu.

## #505 — filter sakrije upravo kupljenu karticu, mreža pomakne sljedeću pod prst (N-63)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** brzi tapovi u filtriranom Looksu kupe stvar koju igrač nije birao.
**Uzrok:** kupljena kartica ispadne iz filtera u frejmu kupovine, mreža se složi ponovo i sljedeća kartica dođe pod prst.
**Rješenje:** kartica koja ispada iz filtera ostaje do sljedećeg izbora igrača.
**Pravilo:** poslije radnje ništa se ne pomjera ispod prsta. Test: filter + 4 brza tapa pravim dodirom.

## #506 — popravka u jednoj podklasi ne pokriva sestre (N-63 / N-65)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** kvar brzih tapova popravljen u Boostsu živi i u Looksu.
**Uzrok:** blokada tapa iz N-49 je samo u `BoostBuyButton`, ne u zajedničkom dugmetu.
**Pravilo:** kad se popravlja ponašanje zajedničkog dugmeta, provjeriti sve stranice koje ga koriste.

## #507 — zatvaranje pop-upa mora otkazati njegovu potvrdu (N-64, ponavlja N-59)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** pop-up se zatvori, a potvrda kupovine ostane naoružana.
**Pravilo:** svaka `ShopSheet` podklasa s kupovinom spaja `closing` na otkazivanje potvrde.

## #508 — ponovo korišteno dugme nosi prolazno stanje na novu stvar (N-65)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** animacija kupovine (`_buying`) preživi promjenu stavke i pojavi se na drugoj stvari.
**Pravilo:** kad komponenta dobije drugi sadržaj, resetuje prolazna stanja.

## #509 — novi meni / overlay bez Back koda (N-66)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** Back na otvorenom meniju ode korak dalje (BackNav ne zna da je meni otvoren).
**Pravilo:** sve što se otvara iznad stranice hvata `WM_GO_BACK_REQUEST` i zove `SceneRouter.note_back_handled()` (kao #242).

## #510 — z_index overlaya u istoj listi kao slike s visokim z (N-67)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** zalijepljen meni se crta ispod oznaka na karticama.
**Pravilo:** overlay ima z iznad najvećeg z kartica (`TAG_Z`), a ispod trake tabova i sheeta. Provjera: zbir z uz roditelje.

## #511 — `kill()` tweena ostavi svojstvo na pola puta (N-68)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** izbor bez animacije naslijedi alfu prekinutog prelaza.
**Pravilo:** prije `kill()` (ili pri sljedećem primjenjivanju stanja) vrati krajnju vrijednost.

## #512 — smoke ugašen od čuvara izgleda kao bag

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** `exit -1` i zadnja greška („X did not close the pop-up").
**Uzrok:** gušenje i gašenje zbog malo RAM-a (`mm-watchdog/events.log`), ne igra.
**Pravilo:** prije traženja baga pogledaj `events.log` i ponovi smoke sam.

## #513 — kupovina skloni blok iznad mreže (Spotlight), mreža skoči ispod prsta (N-72)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** kao #505, ali za raspored: kupovina skloni Spotlight iznad mreže i kartice skoče.
**Pravilo:** ništa iznad kartica ne mijenja visinu u frejmu tapa. Stanje koje utiče na raspored (filter, Spotlight) se pamti pri izboru igrača i važi do sljedećeg izbora.

## #514 — zajedničko „otkaži" osvježi cijeli Shop u frejmu tapa (N-64, ponavlja #461 sa Seasons)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** `flow.cancel_confirm()` → `changed` → `refresh_shop` (4 stranice): 21–54 ms u Looksu.
**Rješenje:** stranica koja zna čija je potvrda očisti je tiho i osvježi samo tu karticu i red pop-upa (1,4 ms).
**Pravilo:** kad se jedna stranica popravi, provjeriti i ostale (#506).

## #515 — kupovina koju odbija nešto osim novca mora se vidjeti prije tapa (N-70)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** sezonski ukras zaključane sezone imao je cijenu; tap je naoružao potvrdu, kupovina vratila „Unlock … first." i kartica rekla „Didn't go through".
**Rješenje:** stanje dugmeta i odbijanje kupovine čitaju isti izvor (`cosmetic_locked_reason`); tap na takvo dugme kaže razlog, ne „Need N more coins".
**Pravilo:** svaki razlog odbijanja kupovine je vidljiv na dugmetu prije tapa.

## #516 — test koji drži šav zatvorenim pao tek poslije spajanja (N-71)

**Datum:** 2027-01-01 (review U2 Looks i Trail v2, grana `claude/u2-looks-finish` `ea1dd5e`; prijedlozi iz `u2-looks.md` § Za katalog, upisani pri integraciji)
**Simptom:** `test_look_stages` je tvrdio `is_multi_wear("trail") == false` („čeka set_trail_enabled") i pao tek na kraju.
**Uzrok:** GUT nije pušten na WIP grani (Trail commit bez testova je lomio svoje testove).
**Pravilo:** poslije spajanja grane s API-jem pusti cijeli GUT prije prenošenja UI commitova; test šava u poruci kaže koja grana ga otvara.

## #517 — slike bine čekaju u redu pozadinskog učitavanja iza prewarma run scene (prazna Pip bina ~3,4 s)

**Datum:** 2027-01-02 (Garderoba na konačnom kodu, grana `claude/wardrobe-redesign` `12d4101`)
**Simptom:** u matrici ekrana bina plaćenog skina (Frost Pip) u Ormaru je prazna, i tako ostaje ~3,4 s poslije otvaranja. Ista stvar je i u pop-upu Shop › Looks. Na brzom računaru se ne vidi, a provjera rasporeda u matrici prolazi.
**Uzrok:** LookStagePip je slike bine (`stages/<key>/sky|back|front.png` i dijelove) tražio kroz `BackgroundLoad.request`, tj. `load_threaded_request`. To su poslovi **niskog** prioriteta u WorkerThreadPoolu, a njih na 4 jezgre radi jedan thread (`0,3 × jezgre`). Hub poslije izgradnje stranica učitava run i loot scenu (prewarm, FIX-TEL-6c), pa muziku i cvijeće, i to drži taj thread 2,6–3,2 s. Slike bine čekaju iza toga. Sonda `scripts/dev/wardrobe_stage_ready_probe.gd`: spremno poslije 3 389 / 3 339 / 3 427 ms, a `run_scene.tscn` i `loot_screen.tscn` su se učitavali u trenutku otvaranja.
**Rješenje:** `scripts/visual/priority_load.gd` (`PriorityLoad`) učitava slike bine jednim poslom **visokog** prioriteta (`WorkerThreadPool.add_task(…, true)`), kao atlas Pipa (#147). Poslovi idu jedan po jedan, a headless ide starim putem (#518). Sada je bina spremna za 0,27–0,42 s, a prewarm ide dalje. Cijena: priprema bine sada ide za vrijeme prewarma, pa run scena bude gotova ~0,2–0,6 s kasnije. Play u prve ~3 s poslije otvaranja Ormara na hladnom hubu kasni jednom (izvještaj Garderobe, § Mjerenje).
**Pravilo:** ono što igrač čeka na ekranu ne ide u red pozadinskog učitavanja. Taj red je za prewarm i ima jedan thread. Poslije izmjene prewarma huba provjeri i ko još čeka iza njega.

## #518 — headless (dummy) renderer: teksture iz više niti odjednom daju „Parameter "t" is null"

**Datum:** 2027-01-02 (isti posao kao #517)
**Simptom:** s `PriorityLoad` GUT povremeno pada u `test_wardrobe_tap_wear` ili `test_hidden_pip_builds_the_new_skin_when_shown`: „Parameter "t" is null" (`texture_2d_initialize`, dummy `texture_storage.h:85`). To je 3 puta u ~14 pokretanja, a na starom kodu 0 od ~15. Backtrace pokazuje poziv RenderingServera na glavnom threadu (`set_shader_parameter`, `UiPip._apply_scale`), koji prvo izvrši komande na čekanju.
**Pogrešan prvi trag:** „tekstura oslobođena prije nego je RenderingServer napravi". Rezultati su zato držani do `RenderingServer.force_sync()`, i to je samo slučajno prošlo par krugova. Red komandi ide po redu (poziv s glavnog threada prvo izvrši red), pa oslobađanje ne može preteći inicijalizaciju.
**Uzrok:** headless renderer nije siguran kad teksture pravi više niti odjednom (dodjela RID-a teksture ide direktno u niti). Sonda `scripts/dev/priority_load_race_probe.gd` (40 krugova: učitavanje slika bina dok glavni thread pravi i oslobađa teksture):
- dva PriorityLoad posla odjednom: 12 grešaka;
- jedan posao: 0–2;
- **BackgroundLoad (stari put): 0–3**;
- s pravim rendererom (opengl3, prozor): **0 u svim načinima**.

Greška je dakle stara i postoji samo headless. Posao visokog prioriteta je kreće odmah, baš dok glavni thread gradi Ormar, a dva posla odjednom (zatvori pa odmah otvori) je čine još češćom.
**Potvrda iz izvora Godota 4.7** (review Garderobe, krug 10): dummy renderer drži teksture u `RID_PtrOwner<DummyTexture>` bez thread-safe zaštite, a RID pravi na niti koja učitava. GLES3 (telefon, prozor) ima thread-safe `RID_Owner<Texture, true>`, a prije svakog poziva s glavnog threada izvrši komande na čekanju (`flush_if_pending`). Zato je greška samo headless, a rad bez `force_sync` je siguran na GL Compat.
**Rješenje:** PriorityLoad poslovi idu jedan po jedan (mutex), a headless ide kroz red BackgroundLoada kao prije (`PriorityLoad.use_threads`, kao `GameState.save_async_enabled`). Test loadera uključuje niti, a zadnji test provjerava i headless put. `force_sync` i držanje rezultata su izbačeni.
**Pravilo:** greška u dummy rendereru nije dokaz da je isto na telefonu. Pusti istu sondu s prozorom (opengl3) prije nego što mijenjaš kod za uređaj. Kad popravka prođe 2–3 kruga, ponovi je još nekoliko puta prije nego što je proglasiš rješenjem.

## #519 — provjera rasporeda u matrici ne vidi šta je na bini

**Datum:** 2027-01-02 (isti posao kao #517)
**Simptom:** `matrix5` je imala 0 problema rasporeda, a Pip bina je bila prazna na svih 6 omjera. To je našao tek pregled slika.
**Uzrok:** provjera mjeri okvire (sheet, mreža, redovi), a ne sadržaj bine. Prazna bina ima isti okvir kao puna.
**Pravilo:** poslije svake matrice pogledaj slike. Za stvari koje se učitavaju, sonda koja mjeri „spremno poslije N ms" je pouzdanija od slike u fiksnom trenutku.

## #520 — test preko lažnog API-ja prolazi i kad se pravi prekidač pokvari

**Datum:** 2027-01-02 (review Garderobe, krug 7)
**Simptom:** `test_wardrobe_trail_toggle` je koristio šav (lažni Trail API) dok Trail v2 nije bio spojen. Kad je pravi `GameState.set_trail_enabled` stigao, test bi prolazio i da prekidač ne radi.
**Rješenje:** test ide kroz pravi `GameState.set_trail_enabled` / `get_enabled_trail_ids()` na scratch saveu. Mutacijska proba potvrđuje da hvata kvar: 3 mutacije (prekidač ne gasi, Ormar vidi samo jedan ukras, redovi ne prate stanje) obore 2, 4 i 3 testa, a bez mutacije je zeleno.
**Pravilo:** kad stigne pravi API, test sa šavom se prebacuje na njega u istom commitu. Poslije toga mutacija bar jednom, da se vidi da test pada kad kod pukne.

## #521 — fiksno čekanje pa tap u sheet koji još klizi (smoke „X did not close")

**Datum:** 2027-01-02 (U2, grana `claude/u2-looks-finish` `9166e9f` / `d9f4f74`; nalaz integracije na `d370cae`, prijedlog iz `u2-looks.md` § Za katalog)
**Simptom:** `looks_no_dead_tap_smoke` povremeno pada na „X did not close the pop-up" (korak tap na prozor kartice → X, `[mouse]`): na integraciji 1 / 3 OK, na grani `ea1dd5e` 0 / 3. Klik ode na `SheetPreview` (binu), jer je X u trenutku klika na y 306–456, a slegne se na 242.
**Uzrok:** smoke čeka fiksno 0,45 s, a `SheetSlide` drži sheet 2 frejma ispod ekrana i pomjera ga najviše 1/30 s po frejmu; na 16–29 FPS (gušenje, integracija) klizanje traje duže od `T_IN` (0,32 s).
**Rješenje:** `ShopSheet.is_fully_open()` (kao `SeasonSheet`); 6 Looks smokeova čeka taj uslov prije tapa na X ili dugmad pop-upa. Reprodukcija: `smoke-all -FrameDelayMs 70` (40 ms ne reproducira). Vjerovatno i uzrok #512.
**Pravilo:** smoke čeka stanje sheeta (`is_fully_open()`), nikad `T_IN + x`.

## #522 — „iznad A, ispod B" napisano kao isti z: meni filtera Looksa u ravni s trakom tabova Shopa

**Datum:** 2027-01-02 (pun krug talasa 2 na integraciji; popravka U2, grana `claude/u2-looks-finish` `46b8714` / `3bb5320`; ponavlja #510)
**Simptom:** `fixes_1016_smoke` pada stalno: „Shop tab bar z 20 must be above looks content (max 20)".
**Uzrok:** N-67 (`3fd38de`) je traku kategorija stavio na z 19 (`ShopLookCard.TAG_Z + 1`), a meni filtera relativno +1 → 20, koliko i `ShopScreen.TAB_BAR_Z`. „Strogo ispod trake tabova" postalo je izjednačenje koje rješava samo redoslijed u stablu, a #40 traži traku strogo iznad sadržaja.
**Rješenje:** meni filtera nema svoj z (19, kao traka kategorija); crta se iznad nje jer je dodan poslije nje u istom roditelju. `looks_review_fixes_smoke` sada provjerava i gornju granicu (menu < traka tabova). A/B na integraciji prije popravke: sa z 0 `fixes_1016` i `looks_review_fixes` 2 / 2 OK.
**Pravilo:** za „iznad A, ispod B" izaberi z strogo između; za dva sloja istog nivoa koristi redoslijed djece istog roditelja, ne +1. Test provjerava obje granice, ne samo onu koju je nalaz imenovao.

## #523 — `is_done()` pita pool za posao koji je drugi `start()` već sačekao (N-73)

**Datum:** 2027-01-02 (review Garderobe, krug 9; grana `claude/wardrobe-redesign`)
**Simptom:** bina jednog skina ostaje prazna zauvijek, a log svaki frejm ispisuje „Invalid Task ID". Ponovno otvaranje istog skina ne pomaže, jer `prepare()` izađe za isti `_prep_key`. Dešava se kad dvije bine (Ormar i pop-up Looksa) pripremaju u isto vrijeme, npr. tap u Ormaru, pa „+N more in the Shop", pa kartica u Looksu. Prozor je jedan frejm.
**Uzrok:** `PriorityLoad.start()` na početku sačeka (`_reap_done`) **sve** gotove poslove, i one čiji vlasnik još nije pitao `is_done()` (pita jednom po frejmu). `is_done()` je zatim zvao `WorkerThreadPool.is_task_completed()` za ID koji je već sačekan, a Godot za takav ID vraća false.
**Rješenje:** `is_done()` prvo provjeri `_running`: posla tu više nema, znači da je sačekan i da su rezultati u `_out`, pa je gotovo. Pool se pita samo za posao koji još radi. Test `test_a_job_joined_by_another_start_is_still_done` pada na starom kodu. Usput `PriorityLoad.release_finished()`: bina ga zove na zatvaranju i izlasku iz stabla, pa rezultati otkazane pripreme (~2,4 MB po skinu) ne čekaju sljedeći `start()`. (Od 1.1 umjesto toga pumpa svaki frejm i `cancel()`, #527.)
**Pravilo:** ID posla u WorkerThreadPoolu se čeka tačno jednom, i poslije toga ga više ništa ne pita. Kad više mjesta može sačekati isti posao, stanje „sačekan" se drži u svom skupu, a ne pita se pool.

## #524 — dvije bine dijele statički keš atlasa, a „spreman" ima svaka svoj (N-74)

**Datum:** 2027-01-02 (review integracije, faza 2; U2 × Garderoba)
**Simptom:** pop-up Looksa X, zatvori, pa Ormar (nošeni W), zatvori, pa opet pop-up X: bina X je bez oblaka, latica i pahulja, a pozadina i Pip su tu. Obrnuto je isto. Pod `LowRamMode` i isti pop-up s istim skinom ostane bez dijelova (postoji od U2 `8e1e2b7`). Isto se dešava i na promjenu veličine.
**Uzrok:** `LookStagePip._atlas_cache` je statički i dijele ga obje bine, dok `_ready_key` ima svaka bina svoj. `park()` jedne bine (`release_cache_except([svoj skin])`, pod LowRamMode i svoj) ili LRU od 2 izbaci skin druge bine. Druga bina i dalje misli da je spremna: `prepare()` izađe, a `_apply_ready()` dobije prazan keš i sakrije sve `PartMotion`.
**Rješenje:** svaka bina drži svoj atlas spremnog skina (`_ready_cache`, isti Dictionary kao u kešu). Izbacivanje iz statičkog keša je tako ne dira, a memorija je najviše atlas po bini. Pod LowRamMode `park()` pusti i taj atlas, pa `prepare()` za „spreman" skin bez atlasa sprema iznova (ušteda je ipak bila nula, jer su teksture držale mreže i slike bine: #528). `_layout()` i `is_prepared()` traže atlas. Provjera: GUT `test_look_stage_shared_cache` i smoke `looks_wardrobe_stage_parts_smoke` (pravi tok), oba padaju na starom kodu.
**Pravilo:** kad statički keš dijeli više instanci, instanca ne smije računati da je keš i dalje tu, jer ga svaka može smanjiti. Neka drži svoju referencu na ono što prikazuje, ili neka keš zna za sve instance koje ga koriste (kao `UiPip.release_unused_atlases`).

## #525 — PowerShell spljošti niz s jednim parom: `@(@(0, len))` sakrio OK liniju smokea bine

**Datum:** 2027-01-02 (korak 2b kapije, `scripts/stage-render-smokes.ps1`, grana `claude/release-pack-1-1` `1c4a32d`; nalaz sesije redesign-godot-perf, upisan pri integraciji)
**Simptom:** skripta ne čita cijeli log Godota u memoriju (do 50 MB), nego početak i kraj, po 4 MB. Za kratak log (do 8 MB, svaki normalan prolaz) ocjena je javljala „nema OK linije“, iako je smoke ispisao OK. Dugi log je radio, pa je greška zavisila od dužine izlaza.
**Uzrok:** `@(...)` oko jednog elementa koji je i sam niz ne pravi niz nizova, nego ga spljošti: `@(@([int64]0, $fs.Length))` je `[0, len]` (Count 2). `foreach ($c in $chunks)` dobije dva skalara. Na skalaru je `$c[0]` sam broj, a `$c[1]` je `$null`, pa `[int]$null` = 0 i čita se bafer od 0 bajtova. Tekst za ocjenu ostane prazan. Dva para (dugi log) `@(@(a, b), @(c, d))` ostaju niz nizova, zato je taj put radio.
**Rješenje:** unarni zarez: `@(, @([int64]0, $fs.Length))` (Count 1, unutra par), s komentarom u kodu. Greške (t is null, pad, SCRIPT ERROR, 0 dijelova) `Select-String` ionako traži kroz cijeli fajl, pa ovaj bag nije mogao sakriti grešku, samo OK liniju (lažni pad). Selftest kapije vrti pravu `stage-render-smokes.ps1` s lažnim Godotom i kratkim izlazom („PROLAZI: 3 smokea …“) i s 10 MB izlaza („t is null poslije 10 MB“), pa pokriva oba puta.
**Pravilo:** niz s jednim nizom u PowerShellu piši sa zarezom (`@(, $par)`) ili ga pravi kao `[object[]]`/`List`. Kad kod ima granu „jedan element“ i granu „više elemenata“, test mora proći kroz obje (kratak i dug ulaz). Provjera `$x.Count` na takvom nizu prije petlje odmah pokaže spljoštavanje.

## #526 — kapija s Dockerom: `smoke-all` bez `-Workers` pusti 4 Godota i kad je slobodno ~700 MB RAM-a

**Datum:** 2027-01-02 (prije kapije za 1.1 / 23, integracija `cfc5dfb`; javio koordinator)
**Simptom:** vlasniku treba Docker drugog projekta (~6,4 GB), slobodno ostane ~700 MB. `release-check.ps1` zove `smoke-all.ps1` bez `-Workers`, a default je bio **4**: četiri headless Godota odjednom, laptop ode u swap, čuvar (watchdog) ubija Godote, a kapija pada na smokeovima koji nisu pokvareni.
**Uzrok:** broj radnika je bio konstanta iz vremena kad je laptop imao slobodan RAM; ništa ga nije vezalo za stanje mašine. Ponavljanje palih ide s `-Workers 1`, ali prvi krug već ubije ili uspori sve.
**Rješenje:** `-Workers` je po defaultu 0 = auto (`Get-SmokeWorkerPlan` u `godot-lib.ps1`): eksplicitni `-Workers N` radi kao prije, zatim env `MM_SMOKE_WORKERS`, inače `floor((slobodni MB − 400) / 600)` iz `Win32_OperatingSystem.FreePhysicalMemory`, najmanje 1, najviše 4 (i ne više nego testova). Ispis: `smoke-all: workers auto = N (free X MB)`. Retry kapije ostaje `-Workers 1`. Selftest kapije (dio `workers`) vrti pravu `smoke-all.ps1` s lažnim Godotom: env 1 → 1 radnik, env 9 sa 3 smokea → 3, `-Workers 1` pobijedi env, auto odgovara formuli; stari `smoke-all` (`cfc5dfb`) pada na 3 od 14 provjera.
**Pravilo:** broj paralelnih Godota se računa iz slobodnog RAM-a u trenutku pokretanja, ne zadaje se konstantom. Skripta koju pokreće kapija ispiše koliko je radnika uzela i zašto, da se iz loga vidi je li pad od koda ili od mašine.

## #527 — napuštene pripreme bine drže niti poola i red (N-75)

**Datum:** 2027-01-02 (review Garderobe, krug 10; grana `claude/wardrobe-n75-n76`, ulazi u build 1.1)
**Simptom:** (telefon, performanse) brzo ‹ › u pop-upu Looksa ili brzi Wear u Ormaru: zadnji skin čeka slike svih ranijih. „pip atlas" (isto visoki prioritet) čeka slobodnu nit, pa ga `UiPip` poslije 1,2 s rasterizuje na glavnom threadu (zastoj). Async snimanje i prewarm čekaju.
**Uzrok:** svaki `PriorityLoad.start()` je odmah dobio nit poola, a poslovi su išli jedan po jedan preko mutexa (#518). Pripreme koje je bina napustila (novi token) nisu se otkazivale: niti su stajale u `lock.lock()`, a mutex nije FIFO, pa je zadnji skin mogao čekati sve ranije. Gotov posao se čekao tek na sljedećem `start()`.
**Rješenje:** red na glavnom threadu umjesto mutexa (kao `UiPip._job_queue`): u poolu je najviše jedan posao, a sljedeći dobije nit kad se prvi sačeka. `cancel()`: posao u redu se nikad ne pokrene, a posao koji radi završi, ali se njegovi rezultati puste čim se sačeka. Bina otkaže svoj posao na svakoj novoj pripremi i na izlasku iz stabla (`_stop_prep`). Dok ima posla, pumpa radi svaki frejm (kao `UiPip._reap_abandoned`). GUT: `test_quick_starts_use_one_thread_and_cancelled_jobs_never_run` i `test_a_finished_job_is_joined_without_another_start` padaju na starom kodu (8 poslova u poolu, posao nesačekan). A/B u prozoru: sonda `stage_quick_steps_probe` (izvještaj Garderobe).
**Pravilo:** posao u threadu koji vlasnik može napustiti mora imati `cancel()` i čekati u redu na glavnom threadu, a ne na mutexu u niti. Nit poola koja čeka lock je izgubljena za sve ostale.

## #528 — LowRamMode: zatvorena bina pušta samo rječnike, a teksture ostaju (N-76)

**Datum:** 2027-01-02 (review Garderobe, krug 10; postoji od U2)
**Simptom:** pod LowRamMode zatvaranje pop-upa Looksa ili Ormara ne oslobodi ništa. `park()` je praznio statički keš i `_ready_cache`, ali atlas su držale četiri `PartMotion` mreže, a slike bine `_sky` / `_back` / `_front`. Obje bine žive cijeli hub, pa je ušteda bila nula. Uz to je `b2a643c` pri svakom otvaranju istog skina gradio atlas iznova, dok je stari još bio u mrežama (kratko dva atlasa).
**Rješenje:** pod LowRamMode `park()` traži da se sve pusti, a `_release_art()` to uradi kad se bina sakrije (kraj animacije zatvaranja; za vrijeme klizanja bina je još na ekranu). Pušta slike bine, teksture i mreže `PartMotion`, svoj atlas i pripremu u toku, sakrije Pipa, a `_ready_key = ""`. Ponovno otvaranje sprema skin iznova, bez starog atlasa pored novog. Bez LowRamMode bina i dalje drži svoj skin (otvaranje je odmah). GUT `test_low_ram_closed_stage_lets_go_of_its_images_and_part_atlases` provjerava i da su teksture stvarno oslobođene (WeakRef), a smoke `looks_wardrobe_stage_parts_smoke` da obje zatvorene bine ne drže ništa. Oba padaju na starom kodu.
**Pravilo:** „oslobodi memoriju" se provjerava slabom referencom na teksturu, a ne praznim rječnikom. Prije toga nađi sve ko drži teksturu: čvorove (`texture`, `mesh`), polja skripte i keševe.

## #529 — › pa odmah ‹ nazad na spreman skin: priprema susjeda prepiše binu

**Datum:** 2027-01-02 (nađeno uz N-75; postoji od U2)
**Simptom:** pop-up Looksa ili Ormar: skin A je spreman, › na B, pa ‹ nazad na A prije nego je B spreman. Bina pokaže A, ali kad B završi, Pip obuče B, a pozadina postane B-ova (dijelovi ostanu A-ovi). GUT na starom kodu: poslije ‹ je `_ready_key` „blossom" umjesto „frost", a Pip i pozadina su od blossoma.
**Uzrok:** `prepare(A)` je za spreman skin odmah izašao i nije zaustavio pripremu B u toku. Njen token je ostao važeći, pa je na kraju upisala `_sky` / `_back` / `_front`, `actor.set_skin(B)` i `_ready_key = B`.
**Rješenje:** povratak na spreman skin zaustavi pripremu u toku (`_stop_prep`: novi token, otkaže posao učitavanja). Test `test_back_to_the_ready_skin_stops_the_neighbours_prep` (rani povratak, poslije 1 frejma) pada na starom kodu. Samo zaustavljanje ne pokriva kasni prozor, kad je susjed već upisao slike i obukao Pipa: to je #531 (N-77).
**Pravilo:** svaki izlaz iz `prepare()` koji mijenja ono što bina prikazuje mora poništiti pripremu u toku, ne samo izlaz koji kreće novu.

## #530 — headless kroz red BackgroundLoada i dalje daje „t is null" (1 od 14 punih GUT-ova)

**Datum:** 2027-01-02 (grana `claude/wardrobe-n75-n76`; nastavak #518)
**Simptom:** cijeli GUT 5 od 6: `test_wardrobe_tap_wear` › `test_layout_follows_the_page_height` padne s „Parameter "t" is null" u `PartMotion.pack_atlas` (atlas dijelova bine, glavni thread). Od `8354726` je to 1 od 14 punih GUT-ova, uvijek u testovima Ormara.
**Uzrok:** headless bina je i dalje učitavala slike kroz BackgroundLoad, dakle u niti. Test otvori Ormar i odmah ga zatvori, a sljedeći test napravi novi. Slike napuštene pripreme se još učitavaju u niti dok glavni thread gradi atlas, a spremište tekstura dummy renderera nije thread-safe (#518).
**Rješenje:** headless `PriorityLoad.start` učita odmah, na glavnom threadu, pa nijedna nit ne pravi teksture bine. Telefon i prozor su nepromijenjeni (posao u niti, #527). Nijedan smoke bine ne mjeri vrijeme frejma, pa je to sigurno. Provjera: GUT Ormara i cijeli GUT više puta zaredom (izvještaj Garderobe). Bez ove ispravke GUT u `release-check` može pasti na ovome otprilike jednom u 14 puta. Ista utrka postoji i u Journalu (`JournalPage` učitava slike scene kroz BackgroundLoad u niti): `test_journal_page_orphans` je jednom pao s „t is null" (vidi izvještaj Garderobe).
**Pravilo:** dok dummy renderer nije thread-safe, headless put ne smije praviti teksture u niti. Inače GUT ostaje nasumičan, koliko god rijetko padao.

## #531 — › pa ‹ nazad kad je susjed već obukao Pipa: bina ostane s tuđom pozadinom i Pipom (N-77)

**Datum:** 2027-01-02 (review Garderobe, krug 11 na `f8afef8`; ista grana, ulazi u build 1.1)
**Simptom:** pop-up Looksa ili Ormar: A je spreman, › na B, pa ‹ nazad na A, ali tek kad je priprema B već upisala svoje slike i obukla Pipa. Dijelovi bine (oblaci, latice) su od A, a pozadina, prednji plan i Pip od B. Tako i ostane. GUT s prvom ispravkom #529 je padao 3 od 3: atlas Pipa je u kešu, pa headless priprema stigne do toga prije povratka.
**Uzrok:** priprema B upiše `_rows`, `_sky` / `_back` / `_front` i `_ensure_actor` → `set_skin(B)`, pa 2–3 frejma gradi poglede Pipa (`prebuild_view` spreda i bočno), a tek onda postavi `_ready_key = B`. Povratak u tom prozoru (#529) je samo zaustavio pripremu: `prepare(A)` vidi spreman A i izađe, a `_apply_ready(A)` postavi dijelove od A preko slika i Pipa od B.
**Rješenje:** spremna bina pamti svoje slike i redove (`_ready_art`, uz `_ready_cache`). `prepare()` za spreman skin na **svakom** povratku zove `_restore_ready()`: kad se slike, redovi ili skin Pipa razlikuju od spremnih, vrati ih (inače ne radi ništa). Tako ni priprema prekinuta drugim putem (izlazak iz stabla) ne ostavi tuđe slike. Testovi: `test_back_to_the_ready_skin_after_the_neighbour_dressed_the_pip` (nazad tek kad je `actor.skin == b`; pada na `f8afef8`) i `test_the_ready_skin_comes_back_after_a_prep_stopped_by_leaving_the_tree` (pada na `6a115bd`, gdje se vraćalo samo dok priprema teče).
**Pravilo:** ako priprema piše u prikazano stanje prije kraja, poništavanje mora to stanje i vratiti, ili stanje mora znati čije je. Test mora pogoditi i kasni prozor: keš koji ubrzava pripremu (ovdje atlas Pipa) je pomjera naprijed.

## Brza dijagnostika (kad nešto "ne radi")

1. **Otvori Debugger/Output panel** u Godotu — greška je skoro uvijek tu.
2. Pokreni **headless smoke-test** ([[dev-workflow|dev-workflow]]) — vidiš greške bez GUI-a.
3. "Radi X ali ne Y?" → vjerojatno je nešto u `_ready()` puklo pa je Y neinicijaliziran.
4. Node reference `null`? → kriva putanja `$Path` ili tip u `@onready`.
5. Kolizija ne radi? → [[fizika-kolizije|fizika-kolizije]] layer/mask tablica.

## #539 — kapija prošla sve pa pala na zadnjoj liniji: `Read-ReleaseHistory | Where-Object` dao cijelu istoriju kao jedan red

**Datum:** 2027-01-02 (kapija za 1.1 / 23, krug 6 na `dcff907`; popravio koordinator)
**Simptom:** svih 6 koraka je prošlo (testovi, bina, paket, version code, AAB 86,5 MB sa sadržajem, lista za telefon), a kapija je pala na upisu u `docs/06-production/release-history.json`: `Sort-Object : Cannot convert the "System.Object[]" value of type "System.Object[]" to type "System.Int32"` (`release-rules.ps1:63`). Nema `RELEASE OK`, pa AAB ne smije na Play; još jedan krug od ~40 min.
**Uzrok:** `Read-ReleaseHistory` vraća `,@($obj.builds)` (zarez čuva niz). U dodjeli (`$h = Read-ReleaseHistory`) to je običan niz, ali u cijevi `Read-ReleaseHistory $Path | Where-Object { ... }` ide kao JEDAN objekt: `$_` je cijela istorija, `$_.code` je niz `21, 22`, filter ga pusti, pa `Sort-Object { [int]$_.code }` padne. S 0 ili 1 buildom u istoriji greška se ne vidi (`[int]@(21)` radi), a prava istorija je dobila drugi red tek kad su 29. 12. naknadno upisani build 21 i 22. Prva kapija koja je stigla do upisa bila je ova. `Add-ReleaseHistoryEntry` nije imao nijedan test.
**Rješenje:** u `Add-ReleaseHistoryEntry` prvo `$existing = Read-ReleaseHistory $Path`, pa `$existing | Where-Object`. Selftest kapije ima novi dio „Istorija: upis reda“: 2 builda + novi = `21,22,23`, JSON bez niza u nizu, ponovljena kapija (isti code + commit) zamijeni red, 1 build + novi, bez fajla = tačno 1 red, kopija prave `release-history.json` + red. Stari kod pada na 5 od tih 6 provjera, novi prolazi, a cijeli selftest daje `GATE TEST OK - 111 provjera`.
**Pravilo:** funkciju koja vraća `,@(...)` nikad ne stavljaj direktno u cijev ni u `@(...)` (i `@(F).Count` je 1): prvo dodjela u varijablu. Svaki kod koji kapija izvrši tek na `RELEASE OK` mora imati selftest s istorijom od 2+ reda, jer ga inače prvi put pokrene pravi build. Vidi i #525 (isti PowerShell trik s nizovima, druga strana).
Napomena: selftest kapije pokreći iz PowerShella. Iz Git Basha izlaz podskripti gubi dijakritiku („vec“ umjesto „već“), pa jedna provjera (N-31, poruka s „već“) lažno pada.

## Povezano

- [[scene-node-pravila|scene-node-pravila]]
- [[dev-workflow|dev-workflow]]
- [[_index|← Godot priručnik]]
