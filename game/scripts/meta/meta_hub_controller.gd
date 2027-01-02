extends Control

const MetaHubPagesScript := preload("res://scripts/meta/meta_hub_pages.gd")
## Build 22 P12: šta na Homeu čeka igrača (tačka na tabu Home).
const HomeNewsScript := preload("res://scripts/ui/home_news.gd")
## Build 23 (C3): tačka na tabu Arena dok aktivna sezona ima ≥ 50 sjemenki za spajanje.
const ArenaNewsScript := preload("res://scripts/ui/arena_news.gd")
const SAFE_AREA := preload("res://scripts/ui/safe_area_helper.gd")
const TEXT_LAYOUT := preload("res://scripts/ui/ui_text_layout.gd")
const PICKUP_ASSETS := preload("res://scripts/visual/pickup_assets.gd")
const UI_ASSETS := preload("res://scripts/visual/ui_assets.gd")
const GlyphTrim := preload("res://scripts/visual/glyph_cache_trim.gd")
## Build 23 (F4): coini u headeru se odbroje naviše (docs/06-production/build-23/male-stavke.md).
const CoinCountUpScript := preload("res://scripts/ui/coin_count_up.gd")

## Settings ekran je D0-P — do tada kratka poruka ispod headera (kao ranije na Home).
## Debljina prstena „fali coina" oko čipa u headeru (px baze).
const COIN_RING_W := 6
const JOURNAL_PREWARM_DELAY_SEC := 0.9
## Prvo otvaranje polja u sesiji (FPS b24, greske-katalog #148): sivi shader cvijeća se kompajlira u
## prvom mirnom trenutku poslije starta, ne u frejmu kad se polje otvori do kraja.
const FIELD_PREWARM_DELAY_SEC := 1.5
## Koliko poslije odlaska s Homea stranica sigurno nije u vidu (SwipePager.SNAP_DURATION 0,28 s).
const HOME_LEFT_DELAY_SEC := 0.35
## Kuke huba za stranice redizajna (plan-ugradnje § 6.2; imena su fiksna, U0a i U4 ih implementiraju):
##   page.hub_page_entered() / page.hub_page_left() — stranica postane / prestane biti trenutna;
##   page.hub_prewarm_step() -> bool — jedan komad pripreme po frejmu dok je hub miran; true = gotovo.
## Komad je najviše PREWARM_BUDGET_MS (pravila 12, 14, 15 u fps-budzet-godot.md § 9). Hub mjeri svaki
## komad; skuplji komad plati pauzom (preskoči toliko frejmova), pa prosjek ostane u budžetu.
## Stari Journal (prewarm()) ide kroz isti red, kao jedan komad.
const PREWARM_BUDGET_MS := 2.5
## Novoučitana stranica čeka ovoliko prije prvog komada (frejmovi gradnje stranice prođu).
const PREWARM_LOAD_DELAY_SEC := 0.3
## Poslije promjene stranice: dok snap (SwipePager.SNAP_DURATION 0,28 s) ne završi.
const PREWARM_PAGE_DELAY_SEC := 0.35
## Najviše frejmova pauze poslije jednog skupog komada.
const PREWARM_MAX_SKIP := 30
## Hub mora biti miran ovoliko prije komada: ne u frejmu u kojem snap stane / prst se digne (stranice
## tada same rade). Prvi mirni frejm je u A/B-u dao +7 ms najgorem frejmu swipea (u0b-shared § FPS).
const PREWARM_CALM_MS := 120
## Pokrov (pravilo 14 + krug 5c, fps-budzet-godot § 14.2): prvo crtanje stranice Journala i bine
## (180–363 ms na laptopu) plaća se iza pozadine huba. Čvor dobije apsolutni z ispod svega huba.
const COVER_Z := -1024
const COIN_POP_POS := Vector2(150, 132)  # design_handoff_shop · CoinSpendPop
## Berba na polju (FIX-TEL-8b): veličina komada rasipanja (px baze) i bazen.
const HARVEST_COIN_PX := 64.0
const HARVEST_SEED_PX := 92.0
## Build 21 (10e): cijeli MAX_LIVE (24) — brzo tapkanje polja (8 / s) je pravilo 2–5 novih komada u frejmu tapa.
const HARVEST_PREWARM := ScatterBurst.MAX_LIVE

@onready var swipe_pager: SwipePager = $RootVBox/SwipePager
@onready var top_bar: MarginContainer = $RootVBox/TopBar
@onready var top_bar_panel: PanelContainer = $RootVBox/TopBar/Panel
@onready var coin_chip: PanelContainer = $RootVBox/TopBar/Panel/HBox/CoinChip
@onready var seed_chip: PanelContainer = $RootVBox/TopBar/Panel/HBox/SeedChip
@onready var flower_chip: PanelContainer = $RootVBox/TopBar/Panel/HBox/FlowerChip
@onready var coins_label: Label = $RootVBox/TopBar/Panel/HBox/CoinChip/HBox/CoinsLabel
@onready var seeds_label: Label = $RootVBox/TopBar/Panel/HBox/SeedChip/HBox/SeedsLabel
@onready var flowers_label: Label = $RootVBox/TopBar/Panel/HBox/FlowerChip/HBox/FlowersLabel
@onready var coin_icon: TextureRect = $RootVBox/TopBar/Panel/HBox/CoinChip/HBox/CoinIcon
@onready var seed_icon: TextureRect = $RootVBox/TopBar/Panel/HBox/SeedChip/HBox/SeedIcon
@onready var flower_icon: TextureRect = $RootVBox/TopBar/Panel/HBox/FlowerChip/HBox/FlowerIcon
@onready var settings_button: HubIconButton = $RootVBox/TopBar/Panel/HBox/SettingsButton
@onready var nav_panel: PanelContainer = $RootVBox/PageIndicator/NavPanel
@onready var page_tabs: HBoxContainer = $RootVBox/PageIndicator/NavPanel/Content/TabsRow
@onready var active_indicator: Panel = $RootVBox/PageIndicator/NavPanel/Content/ActiveIndicator
@onready var nav_lock_pill: PanelContainer = $RootVBox/PageIndicator/NavPanel/Content/NavLockPill
@onready var nav_lock_icon: TextureRect = $RootVBox/PageIndicator/NavPanel/Content/NavLockPill/HBox/LockIcon
@onready var nav_lock_label: Label = $RootVBox/PageIndicator/NavPanel/Content/NavLockPill/HBox/LockLabel

var _tabs: Array[HubTab] = []
var _pages_loaded: Array[bool] = []
## Stranice koje se učitavaju u pozadinskom threadu (perf 2026-10-09): lijeno učitavanje susjeda
## padalo je usred swipea (Shop hladno ~0,8 s, toplo ~48 ms), a sve odjednom na otvaranju huba
## produžava start za 1–2 s. Zato: početna + susjedi odmah, ostale preko load_threaded_request,
## a instancira se po jedna, kad je gotova i kad pager stoji.
var _bg_pages: Array[int] = []
var _arena_page: Control = null
var _tabs_enabled: bool = true
var _nav_locked: bool = false
var _current_page: int = MetaHubPagesScript.MAIN
## #362: stranica koju je _on_page_changed zadnji put osvježio (-1 = nijedna ili nije bila učitana).
## Swipe koji se vrati na nju je ne osvježava ponovo.
var _shown_page: int = -1
var _safe_insets: Vector4 = Vector4.ZERO
var _settings: SettingsScreen = null
## #362: brojevi zaglavlja kad su se Settings otvorili (prazno = nisu otvoreni dugmetom huba).
var _settings_counts: Array = []
## FIX-TEL-6c: poslije svih stranica i Settingsa, run i loot scena se učitaju u pozadini i ostanu
## u SceneRouteru — prvi Play u sesiji ne prevodi run skripte u trenutku tapa.
const PREWARM_SCENES: Array[String] = [
	"res://scenes/run/run_scene.tscn",
	"res://scenes/ui/loot_screen.tscn",
]
var _prewarm_pending: Array[String] = []
var _prewarm_started: bool = false
## Berba (FIX-TEL-8b): rasipanje novčića / sjemena + koliko je još u zraku (brojač čeka).
var _harvest_burst: ScatterBurst = null
var _harvest_air: Dictionary = {"coin": 0, "seed": 0}
## F4: broj coina koji se vidi (-1 = header još nije napunjen), cilj brojanja i tween. Isključen
## prekidač = stari skok (FPS A/B bench).
var coin_count_up_enabled: bool = true
var _coins_shown: int = -1
var _coins_target: int = -1
var _coin_tween: Tween = null
var _coin_icon_tween: Tween = null
## Kuke stranica (U0b): stranica koja je dobila hub_page_entered (-1 = nijedna) i da li je boot gotov.
var _entered_page: int = -1
var _booted: bool = false
## Red pripreme: indeks stranice → msec od kad smije (hub_prewarm_step ili stari prewarm()).
var _prewarm_due: Dictionary = {}
var _prewarm_skip: int = 0
## Od kad je hub miran (msec), -1 = nije / red je prazan.
var _calm_since_ms: int = -1
var _prewarm_stats: Dictionary = {"steps": 0, "max_ms": 0.0, "over": 0, "skipped": 0, "done": 0, "by_page": {}}
## Pokrov: instance id → {item, z, rel, hide, page_id} (page_id 0 = čvor trenutne stranice / van huba).
var _covered: Dictionary = {}
## Stranice pomjerene pod pokrov: id → {page, pos, z, rel, n} (n = koliko čvorova te stranice je pod
## pokrovom; stranica se vraća kad padne na 0 — i kad su pod pokrovom i stranica i njen dio).
var _cover_pages: Dictionary = {}


func _ready() -> void:
	add_to_group("meta_hub")
	GameState.meta_hub_active = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	swipe_pager.page_changed.connect(_on_page_changed)
	_pages_loaded.resize(MetaHubPagesScript.PAGE_COUNT)
	for i in MetaHubPagesScript.PAGE_COUNT:
		_pages_loaded[i] = false
	_build_tabs()
	var start := GameState.meta_hub_pending_page
	if start < 0:
		start = MetaHubPagesScript.MAIN
	start = clampi(start, 0, MetaHubPagesScript.PAGE_COUNT - 1)
	GameState.meta_hub_pending_page = MetaHubPagesScript.MAIN
	swipe_pager.start_page = start
	swipe_pager.current_page = start
	_request_neighbor_pages(start)
	call_deferred("_finish_boot", start)
	_setup_chrome()
	if not get_viewport().size_changed.is_connected(_refresh_safe_insets):
		get_viewport().size_changed.connect(_refresh_safe_insets)
	# Android reports the cutout a frame after the window exists.
	call_deferred("_refresh_safe_insets")
	refresh_top_bar()
	# N-42: Godot zove _exit_tree huba tek kad su sva djeca izašla, pa bi stranica tamo dobila
	# hub_page_left van stabla. Djeca izlaze od zadnjeg: ovaj čvor (iza stranica) izlazi prije njih.
	var exit_marker := Node.new()
	exit_marker.name = "HubExitMarker"
	exit_marker.tree_exiting.connect(_leave_pages)
	add_child(exit_marker)


var _guide_acc: float = 0.0
## P12: tačke donjeg menija koje se mijenjaju same (cvijet izraste, poklon novog dana) — 1 × u sekundi.
var _badge_acc: float = 0.0


func _process(delta: float) -> void:
	_sync_active_indicator()
	# Jedan pozadinski posao po frejmu: nova stranica huba ILI komad pripreme stranice.
	if not _poll_background_pages():
		_poll_page_prewarm()
	# FIX-TEL-6e: lekcije vodiča (četiri puta u sekundi dovoljno).
	_guide_acc += delta
	if _guide_acc >= 0.25:
		_guide_acc = 0.0
		GuideHub.tick(self, _current_page)
	_badge_acc += delta
	if _badge_acc >= 1.0:
		_badge_acc = 0.0
		_refresh_tab_badges()


## FIX-TEL-6c: svaki dodir javlja UiActivity (ne troši event) — pozadinska gradnja čeka mir.
func _input(event: InputEvent) -> void:
	UiActivity.note(event)
	# Pokrov: dodir odmah vraća sve na mjesto — GUI (poslije _input) bira dugme na pravoj stranici.
	if not _covered.is_empty() and _is_press(event):
		end_cover_draws(true)
	# FIX-TEL-9d: dodir bilo gdje gasi oznaku „fali za boost" (dodir i dalje radi svoje).
	if _missing_active and _is_press(event):
		clear_missing_highlight(true)


## Start (2026-12-27, optimizacija-memorija-start-paket.md): susjedi početne stranice i dalje su
## gotovi prije prvog frejma, ali se njihova scena (skripte, resursi) učitava u threadu dok glavni
## thread gradi početnu stranicu — ranije je Journal (~1 s) i Camp (~2,5 s pod opterećenjem) išao
## sinhrono POSLIJE Homea. _finish_boot ih preuzme preko _bg_pages (load_threaded_get čeka ostatak).
## Hladni start samo: poslije runa su scene već u SceneRouteru.
func _request_neighbor_pages(start: int) -> void:
	for i: int in [start - 1, start + 1]:
		if i < 0 or i >= MetaHubPagesScript.PAGE_COUNT or _pages_loaded[i] or _bg_pages.has(i):
			continue
		var path: String = MetaHubPagesScript.PAGE_SCENES[i]
		if SceneRouter.is_kept(path) or not ResourceLoader.exists(path):
			continue
		if BackgroundLoad.request(path):
			_bg_pages.append(i)


func _queue_background_pages() -> void:
	for i in MetaHubPagesScript.PAGE_COUNT:
		if _pages_loaded[i] or _bg_pages.has(i):
			continue
		var path: String = MetaHubPagesScript.PAGE_SCENES[i]
		# Već u SceneRouteru (ranije u sesiji): ne treba thread, samo instanciranje u miru.
		if SceneRouter.is_kept(path):
			_bg_pages.append(i)
		elif ResourceLoader.exists(path) and BackgroundLoad.request(path):
			_bg_pages.append(i)


## Jedna gotova stranica po frejmu, samo dok pager stoji (ne usred swipea) i dok prst miruje
## (FIX-TEL-6c: UiActivity — ne usred skrola Campa). Vraća true kad je ovaj frejm već imao težak
## posao (nova stranica, Settings) — tada komad pripreme stranice čeka sljedeći frejm.
func _poll_background_pages() -> bool:
	if swipe_pager == null or swipe_pager.is_moving() or UiActivity.busy():
		return false
	if _bg_pages.is_empty():
		# Sve stranice su tu: Settings se gradi skriven, dio po frejm (prvo otvaranje bez ~65 ms).
		if _settings == null and _pages_loaded.count(false) == 0:
			_settings = SettingsScreen.prebuild_over(self, settings_button.get_global_rect())
			_settings.closed.connect(_on_settings_closed)
			return true
		elif _settings != null and not _settings.is_building():
			_poll_scene_prewarm()
		return _settings != null and _settings.is_building()
	for i in _bg_pages:
		var path: String = MetaHubPagesScript.PAGE_SCENES[i]
		if SceneRouter.is_kept(path) and not _pages_loaded[i]:
			_load_page(i)
			_apply_page_activity(_current_page)
			return true
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED and not _pages_loaded[i]:
			_load_page(i)
			_apply_page_activity(_current_page)
			return true
		_bg_pages.erase(i)
		return false
	return false


func _setup_chrome() -> void:
	_safe_insets = SAFE_AREA.get_insets(get_viewport())
	top_bar_panel.add_theme_stylebox_override("panel", _header_style())
	_setup_chip(coin_chip, coin_icon, coins_label)
	_setup_chip(seed_chip, seed_icon, seeds_label)
	_setup_chip(flower_chip, flower_icon, flowers_label)
	_setup_resource_icons()
	settings_button.set_icon(UI_ASSETS.get_chrome_icon("icon_settings_light"))
	settings_button.clicked.connect(_on_settings_pressed)
	_setup_nav_lock_pill()
	_apply_nav_lock_visuals()


func _setup_chip(chip: PanelContainer, icon: TextureRect, label: Label) -> void:
	chip.add_theme_stylebox_override("panel", UiChrome.chip_style())
	chip.custom_minimum_size.y = UiChrome.CHIP_H
	icon.custom_minimum_size = Vector2(UiChrome.CHIP_ICON_SIZE, UiChrome.CHIP_ICON_SIZE)
	TEXT_LAYOUT.header_chip_count(label)


## Ikone valuta iz CD-a (v2: u boji, nikad tintane); pickup sprite je fallback ako
## import fali (greske-katalog #6).
func _setup_resource_icons() -> void:
	coin_icon.texture = _chrome_icon_or("icon_coin", PICKUP_ASSETS.get_coin_texture())
	seed_icon.texture = _chrome_icon_or("icon_seed", PICKUP_ASSETS.get_seed_texture())
	flower_icon.texture = UI_ASSETS.get_chrome_icon("icon_flower")


func _chrome_icon_or(icon_name: String, fallback: Texture2D) -> Texture2D:
	var tex := UI_ASSETS.get_chrome_icon(icon_name)
	return tex if tex != null else fallback


## X3 · „Round in progress" (design_handoff_popups): ink pilula s kremastim rubom (tokeni toasta),
## isto mjesto i mjere kao chrome v2; tekst više nije velikim slovima.
func _setup_nav_lock_pill() -> void:
	var sb := UiPopups.nav_lock_pill()
	sb.content_margin_left = 22.0
	sb.content_margin_right = 26.0
	nav_lock_pill.add_theme_stylebox_override("panel", sb)
	nav_lock_icon.custom_minimum_size = Vector2(UiChrome.LOCK_ICON_SIZE, UiChrome.LOCK_ICON_SIZE)
	nav_lock_icon.texture = UI_ASSETS.get_chrome_icon("icon_lock")
	nav_lock_label.text = UiPopups.S_ROUND_IN_PROGRESS
	nav_lock_label.add_theme_font_size_override("font_size", UiChrome.LOCK_FONT_SIZE)
	nav_lock_label.add_theme_font_override("font", UiPopups.font(900, UiChrome.LOCK_FONT_SIZE))
	nav_lock_label.add_theme_color_override("font_color", UiPopups.WARM_WHITE)


## Traka se produžava u safe area (notch gore, gesture bar dolje) — bez tamne "rupe".
## Notch / status bar grows the header; gesture bar grows the footer. The pager
## keeps whatever height is left, so a 20:9 phone fills the screen and 16:9
## (insets zero) stays 143 + 1633 + 144.
func _refresh_safe_insets() -> void:
	var next := SAFE_AREA.get_insets(get_viewport())
	if next.is_equal_approx(_safe_insets) and top_bar_panel.has_theme_stylebox_override("panel"):
		return
	_safe_insets = next
	top_bar_panel.add_theme_stylebox_override("panel", _header_style())
	_apply_nav_lock_visuals()


func _header_style() -> StyleBoxFlat:
	var style := UiChrome.chrome_style(true)
	style.content_margin_top = _safe_insets.x
	style.content_margin_left = UiChrome.HEADER_PAD_LEFT + _safe_insets.w
	style.content_margin_right = _safe_insets.y
	return style


func _footer_style(locked: bool) -> StyleBoxFlat:
	var style := UiChrome.chrome_style(false, locked)
	style.content_margin_left = _safe_insets.w
	style.content_margin_right = _safe_insets.y
	style.content_margin_bottom = _safe_insets.z
	return style


func _finish_boot(start: int) -> void:
	var host: Control = swipe_pager.get_pages_host() as Control
	if host:
		_ensure_page_slots(host)
	_load_page(start)
	_load_neighbors(start)
	# Frejm kasnije: početna stranica je već nacrtala svoje cvijeće (sinhrono). Cvijeće ostalih
	# sezona ide u red threadova PRIJE Shopa i Arene — red je FIFO, a kartica koja traži teksturu
	# iz reda čeka sve ispred nje (Arena ~650 ms u probi 2026-10-10).
	get_tree().process_frame.connect(func() -> void:
		_prefetch_home_field()
		FlowerAssets.prefetch_rosters()
		_queue_background_pages()
	, CONNECT_ONE_SHOT)
	_prewarm_journal_soon()
	_prewarm_field_soon()
	swipe_pager.go_to_page(start, false)
	_booted = true
	_on_page_changed(start)
	_show_swipe_hint_if_needed()
	_show_save_lost_notice()
	_show_save_newer_notice()
	# P15: ima li nova verzija na Playu (bez plugina / interneta ne radi ništa).
	AppUpdate.hub_opened()


func _ensure_page_slots(host: Control) -> void:
	while host.get_child_count() < MetaHubPagesScript.PAGE_COUNT:
		var slot_index := host.get_child_count()
		var slot := Control.new()
		slot.name = "PageSlot_%d" % slot_index
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(slot)


func go_to_page(index: int, animated: bool = true) -> void:
	index = clampi(index, 0, MetaHubPagesScript.PAGE_COUNT - 1)
	if _nav_locked and index != _current_page:
		return
	var host: Control = swipe_pager.get_pages_host() as Control
	if host:
		_ensure_page_slots(host)
	_load_page(index)
	_load_neighbors(index)
	swipe_pager.go_to_page(index, animated)


func set_swipe_enabled(enabled: bool) -> void:
	if swipe_pager:
		swipe_pager.set_swipe_enabled(enabled)


func set_tabs_enabled(enabled: bool) -> void:
	_tabs_enabled = enabled
	for tab in _tabs:
		tab.disabled = not enabled


func set_nav_locked(locked: bool) -> void:
	if _nav_locked == locked:
		return
	_nav_locked = locked
	set_swipe_enabled(not locked)
	set_tabs_enabled(not locked)
	# Runda u Areni: ni Settings (2026-10-16) — kao tabovi, zupčanik je prigušen i ne reaguje.
	if settings_button:
		settings_button.disabled = locked
	_apply_nav_lock_visuals()


func is_nav_locked() -> bool:
	return _nav_locked


func current_page_index() -> int:
	return _current_page


func _on_page_changed(index: int) -> void:
	if _missing_active and index != MetaHubPagesScript.CAMP:
		clear_missing_highlight(false)
	if _current_page == MetaHubPagesScript.COLLECTION and index != MetaHubPagesScript.COLLECTION:
		_notify_journal_left()
	if _current_page == MetaHubPagesScript.MAIN and index != MetaHubPagesScript.MAIN:
		_notify_home_left_soon()
	# Swipe zvuk (tab ga preduhitri: ista grupa „nav" u katalogu); Arena ima svoju temu.
	if index != _current_page:
		Sfx.play("ui_swipe")
	Sfx.music_level(_music_level_for_page(index))
	_current_page = index
	_load_neighbors(index)
	_update_tab_highlight(index)
	# #362: swipe koji se vrati (pager javi isti indeks) nije novi ulaz — bez refresh_top_bar (brojač
	# novčića bi preskočio novčiće koji još lete, npr. Collect N u Journalu) i bez osvježavanja stranice
	# (Shop bi opet prošao cijeli refresh_shop()).
	if index != _shown_page:
		refresh_top_bar()
		# Ugovor kuka (N-40): ulaz = refresh_for_meta_hub, pa hub_page_entered, u istom frejmu. Stranica
		# koja ima oba ne radi isti posao dvaput (Shop: kuka ne radi ništa kad je ulaz već bio u frejmu).
		_refresh_embedded_page(index)
		_shown_page = index if _page_node(index) != null else -1
	# Journal briše "novo" tek u refresh_for_meta_hub, pa badge ide poslije.
	_refresh_tab_badges()
	_notify_arena_page_active(index == MetaHubPagesScript.ARENA)
	_sync_page_hooks()
	_prewarm_journal_soon()
	_arm_hook_pages(PREWARM_PAGE_DELAY_SEC)


## Journal gradi listu dok igrač gleda drugu stranicu (FIX-TEL 2026-11): ulazak zatekne gotove
## redove umjesto da ih gradi pred igračem. Odgoda da prelaz stranice prođe bez dodatnog rada.
## Run i loot scena u pozadinskom threadu, pa u SceneRouter (jedna po jedna, kad je mirno).
func _poll_scene_prewarm() -> void:
	if not _prewarm_started:
		_prewarm_started = true
		for path in PREWARM_SCENES:
			if not SceneRouter.is_kept(path) and ResourceLoader.exists(path) and BackgroundLoad.request(path):
				_prewarm_pending.append(path)
		return
	for path in _prewarm_pending:
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			SceneRouter.keep(path, ResourceLoader.load_threaded_get(path) as PackedScene)
		_prewarm_pending.erase(path)
		return


## Sadnice ★1 / ★2 sezone čije se polje otvara tapom na Home kartu — u pozadinskom threadu, prve u
## redu (polje je najčešći sljedeći korak). Polje ih traži kad se otvori do kraja (prewarm_harvest_fx):
## sinhrono je to bilo ~70 ms u jednom frejmu. Druga sezona (igrač prebaci kartu) učita kao i prije.
func _prefetch_home_field() -> void:
	var def: SeasonDef = GameState.get_season_def(GameState.home_hero_center_id())
	if def == null:
		return
	FlowerAssets.prefetch(def.seed_type_ids, 1)
	FlowerAssets.prefetch(def.seed_type_ids, 2)


func _prewarm_field_soon() -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(FIELD_PREWARM_DELAY_SEC).timeout.connect(_prewarm_field)


## Sivi shader (~50 ms kompajliranja u prvom crtežu) dok je mirno — ne dok igrač vuče ili skrola.
func _prewarm_field() -> void:
	if not is_inside_tree():
		return
	if (swipe_pager != null and swipe_pager.has_method("is_moving") and bool(swipe_pager.call("is_moving"))) \
			or UiActivity.busy():
		_prewarm_field_soon()
		return
	SeasonFieldFlower.prewarm_grey(self)


## Journal kroz isti red kao kuke stranica (plan-ugradnje § 6.2): novi Journal (U4) ima
## hub_prewarm_step i gradi se po komadima; stari prewarm() je jedan komad, kao do sada 0,9 s poslije
## odlaska s Journala i samo dok Journal nije na ekranu.
func _prewarm_journal_soon() -> void:
	if not is_inside_tree() or _current_page == MetaHubPagesScript.COLLECTION:
		return
	_arm_prewarm(MetaHubPagesScript.COLLECTION, JOURNAL_PREWARM_DELAY_SEC)


# --- kuke stranica redizajna (U0b) ---------------------------------------------------------------

func _page_node(index: int) -> Control:
	if index < 0 or index >= MetaHubPagesScript.PAGE_COUNT or swipe_pager == null:
		return null
	var host: Control = swipe_pager.get_pages_host() as Control
	return host.get_node_or_null("Page_%d" % index) as Control if host else null


## hub_page_left starom, hub_page_entered novom trenutnom (kad je učitana). Zove se na promjenu
## stranice i kad se trenutna stranica tek učita.
func _sync_page_hooks() -> void:
	if not _booted or _entered_page == _current_page:
		return
	var old := _page_node(_entered_page)
	_entered_page = -1
	if old != null and old.has_method("hub_page_left"):
		old.call("hub_page_left")
	var cur := _page_node(_current_page)
	if cur == null:
		return
	_entered_page = _current_page
	if cur.has_method("hub_page_entered"):
		cur.call("hub_page_entered")


## Stranica traži pripremu (hub_prewarm_step / stari prewarm()) najranije za `delay_sec`.
func _arm_prewarm(index: int, delay_sec: float) -> void:
	if index < 0 or index >= MetaHubPagesScript.PAGE_COUNT:
		return
	_prewarm_due[index] = Time.get_ticks_msec() + int(delay_sec * 1000.0)


## Svaka učitana stranica s hub_prewarm_step ponovo u red (stranica sama vrati true ako nema posla).
func _arm_hook_pages(delay_sec: float) -> void:
	for i in MetaHubPagesScript.PAGE_COUNT:
		var page := _page_node(i)
		if page != null and page.has_method("hub_prewarm_step"):
			_arm_prewarm(i, delay_sec)


## Hub je miran: pager stoji, prst miruje (UiActivity), nema obavještenja preko huba.
func _hub_calm() -> bool:
	if swipe_pager == null or swipe_pager.is_moving() or UiActivity.busy():
		return false
	return not is_notice_open()


## Redom: trenutna stranica (npr. sheet Merge Hinta pri ulasku u Shop), pa susjedi, pa ostale.
func _next_prewarm_page() -> int:
	var now := Time.get_ticks_msec()
	var best := -1
	var best_d := 1 << 30
	for key: int in _prewarm_due.keys():
		if int(_prewarm_due[key]) > now:
			continue
		var page := _page_node(key)
		if page == null:
			continue
		# Stari Journal se priprema samo dok nije na ekranu (prewarm() bez „viđeno").
		if key == _current_page and not page.has_method("hub_prewarm_step"):
			continue
		var d := absi(key - _current_page)
		if d < best_d:
			best_d = d
			best = key
	return best


## Jedan komad pripreme po frejmu, izmjeren. Skup komad (> budžeta) plati pauzom od toliko frejmova.
func _poll_page_prewarm() -> void:
	if _prewarm_due.is_empty():
		_calm_since_ms = -1
		return
	if _prewarm_skip > 0:
		_prewarm_skip -= 1
		_prewarm_stats["skipped"] = int(_prewarm_stats["skipped"]) + 1
		return
	if not _hub_calm():
		_calm_since_ms = -1
		return
	var now := Time.get_ticks_msec()
	if _calm_since_ms < 0:
		_calm_since_ms = now
	if now - _calm_since_ms < PREWARM_CALM_MS:
		return
	var index := _next_prewarm_page()
	if index < 0:
		return
	var page := _page_node(index)
	var done := true
	var t0 := Time.get_ticks_usec()
	if page.has_method("hub_prewarm_step"):
		done = bool(page.call("hub_prewarm_step"))
	elif page.has_method("prewarm"):
		page.call("prewarm")
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_note_prewarm_step(index, ms)
	if ms > PREWARM_BUDGET_MS:
		_prewarm_skip = mini(PREWARM_MAX_SKIP, int(ceil(ms / PREWARM_BUDGET_MS)) - 1)
	if done:
		_prewarm_due.erase(index)
		_prewarm_stats["done"] = int(_prewarm_stats["done"]) + 1


func _note_prewarm_step(index: int, ms: float) -> void:
	_prewarm_stats["steps"] = int(_prewarm_stats["steps"]) + 1
	_prewarm_stats["max_ms"] = maxf(float(_prewarm_stats["max_ms"]), ms)
	if ms > PREWARM_BUDGET_MS:
		_prewarm_stats["over"] = int(_prewarm_stats["over"]) + 1
	var by: Dictionary = _prewarm_stats["by_page"]
	var rec: Dictionary = by.get(index, {"steps": 0, "max_ms": 0.0, "over": 0})
	rec["steps"] = int(rec["steps"]) + 1
	rec["max_ms"] = maxf(float(rec["max_ms"]), ms)
	if ms > PREWARM_BUDGET_MS:
		rec["over"] = int(rec["over"]) + 1
	by[index] = rec


## Testovi i bench: koraci, najskuplji komad (ms), komadi preko budžeta, pauze, gotove stranice.
func prewarm_stats() -> Dictionary:
	return _prewarm_stats.duplicate(true)


func reset_prewarm_stats() -> void:
	_prewarm_stats = {"steps": 0, "max_ms": 0.0, "over": 0, "skipped": 0, "done": 0, "by_page": {}}


## Stranice koje još čekaju pripremu (indeksi).
func prewarm_pending() -> Array:
	return _prewarm_due.keys()


## Pokrov za prvo crtanje (pravilo 14; krug 5c: stranica Journala 255–363 ms, bina 180–301 ms u
## jednom frejmu). Stranica ga zove iz hub_prewarm_step za sebe ili za svoj dio, jedan dio po frejmu:
## dok je `on`, čvor se crta IZA pozadine huba (apsolutni z COVER_Z) — GPU ga nacrta (shaderi, teksture,
## glifovi se plate), igrač vidi samo pozadinu i trenutnu stranicu. Stranica huba koja nije na ekranu
## pomjeri se na mjesto trenutne (crta se, ali iza pozadine; ugašena je, pa ne prima dodir).
## Dodir bilo gdje odmah vrati sve (_input, prije GUI-ja); dio koji nije stranica tada dobije
## visible = false ako je `hide_on_abort` (stranica ga u sljedećem koraku pokaže ponovo).
func draw_under_cover(item: CanvasItem, on: bool, hide_on_abort: bool = true) -> void:
	if item == null or not is_instance_valid(item):
		return
	var id := item.get_instance_id()
	if not on:
		_end_cover(id, false)
		return
	if _covered.has(id):
		return
	var page := _hub_page_of(item)
	var pid := page.get_instance_id() if page != null else 0
	var rec := {"item": item, "z": item.z_index, "rel": item.z_as_relative, "hide": hide_on_abort, "page_id": 0}
	if page == item and _cover_pages.has(pid):
		# Stranica je već pomjerena zbog svog dijela: njen z / pozicija su u _cover_pages.
		var pr: Dictionary = _cover_pages[pid]
		rec["z"] = int(pr["z"])
		rec["rel"] = bool(pr["rel"])
	if page != null and page != _page_node(_current_page):
		if not _cover_pages.has(pid):
			var cur := _page_node(_current_page)
			_cover_pages[pid] = {"page": page, "pos": page.position, "z": page.z_index, "rel": page.z_as_relative, "n": 0}
			page.position = cur.position if cur != null else Vector2(page.size.x * float(_current_page), 0.0)
			page.z_as_relative = false
			page.z_index = COVER_Z
		_cover_pages[pid]["n"] = int(_cover_pages[pid]["n"]) + 1
		rec["page_id"] = pid
		if page == item:
			rec["hide"] = false
	item.z_as_relative = false
	item.z_index = COVER_Z
	_covered[id] = rec


func is_drawing_under_cover(item: CanvasItem) -> bool:
	return item != null and is_instance_valid(item) and _covered.has(item.get_instance_id())


## Sve sa pokrova nazad (dodir, izlazak iz huba). `aborted` = prekid (dio dobije visible = false).
func end_cover_draws(aborted: bool = false) -> void:
	for id in _covered.keys():
		_end_cover(id, aborted)


func _end_cover(id: int, aborted: bool) -> void:
	if not _covered.has(id):
		return
	var rec: Dictionary = _covered[id]
	_covered.erase(id)
	var item: Variant = rec["item"]
	var alive := is_instance_valid(item)
	if alive:
		(item as CanvasItem).z_index = int(rec["z"])
		(item as CanvasItem).z_as_relative = bool(rec["rel"])
	var pid := int(rec["page_id"])
	if pid != 0 and _cover_pages.has(pid):
		var pr: Dictionary = _cover_pages[pid]
		pr["n"] = int(pr["n"]) - 1
		if int(pr["n"]) <= 0:
			_cover_pages.erase(pid)
			var page: Variant = pr["page"]
			if is_instance_valid(page):
				(page as Control).position = pr["pos"]
				(page as Control).z_index = int(pr["z"])
				(page as Control).z_as_relative = bool(pr["rel"])
		elif alive and item == pr["page"]:
			# Stranica izlazi, njen dio ostaje: stranica ostaje pomjerena, z drži pokrov.
			(item as CanvasItem).z_index = COVER_Z
			(item as CanvasItem).z_as_relative = false
	if alive and aborted and bool(rec["hide"]):
		(item as CanvasItem).visible = false


## Stranica huba (Page_N u pages hostu) kojoj čvor pripada; null ako nije u hubu.
func _hub_page_of(item: Node) -> Control:
	var host: Control = swipe_pager.get_pages_host() as Control if swipe_pager else null
	if host == null:
		return null
	var node := item
	while node != null and node.get_parent() != host:
		node = node.get_parent()
	return node as Control


## Arena ima svoju temu; ostale stranice huba sviraju home temu aktivne sezone.
func _music_level_for_page(index: int) -> String:
	return "arena" if index == MetaHubPagesScript.ARENA else "home"


func _load_neighbors(index: int) -> void:
	_load_page(index)
	if index > 0:
		_load_page(index - 1)
	if index < MetaHubPagesScript.PAGE_COUNT - 1:
		_load_page(index + 1)
	_apply_page_activity(index)


## Stranice van ekrana ne vrte _process ni tweenove (Home ambijent, njihanje cvijeća, Pip,
## Journal…): učitane ostaju žive, a inače ih je plaćala i stranica na kojoj igrač jeste
## (perf 2026-10-09: Arena je štekala dok je Home iza nje animirao). Arena ima svoj
## set_arena_page_active (sesija, nav lock), pa je ovdje preskočena.
func _apply_page_activity(index: int) -> void:
	var host: Control = swipe_pager.get_pages_host() as Control if swipe_pager else null
	if host == null:
		return
	for i in MetaHubPagesScript.PAGE_COUNT:
		if i == MetaHubPagesScript.ARENA:
			continue
		var page := host.get_node_or_null("Page_%d" % i)
		if page != null:
			page.process_mode = Node.PROCESS_MODE_INHERIT if i == index else Node.PROCESS_MODE_DISABLED


func _load_page(index: int) -> void:
	if index < 0 or index >= MetaHubPagesScript.PAGE_COUNT:
		return
	if _pages_loaded[index]:
		return
	var host: Control = swipe_pager.get_pages_host() as Control
	if host == null:
		return
	_ensure_page_slots(host)
	var scene_path: String = MetaHubPagesScript.PAGE_SCENES[index]
	if not ResourceLoader.exists(scene_path):
		push_error("MetaHub: missing page scene %s" % scene_path)
		return
	var slot := host.get_node_or_null("PageSlot_%d" % index)
	if slot:
		host.remove_child(slot)
		slot.queue_free()
	var packed: PackedScene = null
	if _bg_pages.has(index):
		_bg_pages.erase(index)
		if not SceneRouter.is_kept(scene_path):
			# Već se učitava u pozadini — preuzmi (čeka samo ono što još nije gotovo).
			SceneRouter.keep(scene_path, ResourceLoader.load_threaded_get(scene_path) as PackedScene)
	packed = SceneRouter.packed(scene_path)
	var page := packed.instantiate() as Control
	page.name = "Page_%d" % index
	page.set_meta("meta_hub_embedded", true)
	page.set_anchors_preset(Control.PRESET_TOP_LEFT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(page)
	host.move_child(page, index)
	if swipe_pager.has_method("notify_pages_changed"):
		swipe_pager.notify_pages_changed()
	_pages_loaded[index] = true
	if index == MetaHubPagesScript.ARENA:
		_arena_page = page
		if page.has_method("set_arena_page_active"):
			page.call("set_arena_page_active", _current_page == MetaHubPagesScript.ARENA)
	_configure_embedded_page(page, index)
	# Kuke redizajna: priprema nove stranice kad hub smiri; trenutna dobije hub_page_entered.
	if page.has_method("hub_prewarm_step"):
		_arm_prewarm(index, PREWARM_LOAD_DELAY_SEC)
	if index == _current_page:
		_sync_page_hooks()


func _configure_embedded_page(page: Control, index: int) -> void:
	GameState.set_meta_hub_embedded(page, true)
	if page.has_method("set_meta_hub_mode"):
		page.set_meta_hub_mode(true)
	match index:
		MetaHubPagesScript.SHOP:
			pass  # Shop (2026-09-23) nema svoj TopBar ni ResourceBar — valute su u hubu
		MetaHubPagesScript.CAMP:
			_hide_node(page, "%HomeButton")
			_hide_node(page, "%SettingsButton")
			_hide_node(page, "%ResourceBar")
		MetaHubPagesScript.ARENA:
			_hide_node(page, "RootVBox/TopBar/BackButton")
		MetaHubPagesScript.COLLECTION:
			_hide_node(page, "%BackButton")


func _hide_node(root: Node, path: String) -> void:
	var node := root.get_node_or_null(path)
	if node:
		node.visible = false


## Home dobija javku tek kad stranica isklizi iz vida (trajanje snapa), i samo ako se igrač
## u međuvremenu nije vratio — Level Path se tada gasi bez da to iko vidi.
func _notify_home_left_soon() -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(HOME_LEFT_DELAY_SEC).timeout.connect(_notify_home_left)


func _notify_home_left() -> void:
	if _current_page == MetaHubPagesScript.MAIN or swipe_pager == null:
		return
	var host: Control = swipe_pager.get_pages_host() as Control
	var page := host.get_node_or_null("Page_%d" % MetaHubPagesScript.MAIN) if host else null
	if page != null and page.has_method("on_meta_page_left"):
		page.call("on_meta_page_left")


func _notify_journal_left() -> void:
	var host: Control = swipe_pager.get_pages_host() as Control if swipe_pager else null
	if host == null:
		return
	var page := host.get_node_or_null("Page_%d" % MetaHubPagesScript.COLLECTION)
	if page != null and page.has_method("on_meta_page_left"):
		page.call("on_meta_page_left")


func _refresh_embedded_page(index: int) -> void:
	var host: Control = swipe_pager.get_pages_host() as Control
	if host == null:
		return
	var page := host.get_node_or_null("Page_%d" % index) as Control
	if page == null:
		return
	if page.has_method("refresh_for_meta_hub"):
		page.refresh_for_meta_hub()
	elif page.has_method("_refresh_ui"):
		page.call("_refresh_ui")
	elif page.has_method("_refresh_menu"):
		page.call("_refresh_menu")


func _build_tabs() -> void:
	if page_tabs == null:
		return
	for child in page_tabs.get_children():
		child.queue_free()
	_tabs.clear()
	for i in MetaHubPagesScript.PAGE_COUNT:
		var label_text: String = MetaHubPagesScript.PAGE_LABELS[i]
		var icon_name: String = MetaHubPagesScript.PAGE_ICONS[i]
		var tab := HubTab.new()
		tab.name = "Tab_%s" % label_text
		tab.setup(
			label_text,
			UI_ASSETS.get_chrome_icon(icon_name),
			UI_ASSETS.get_chrome_icon(icon_name + "_light")
		)
		tab.clicked.connect(_on_tab_pressed.bind(i))
		page_tabs.add_child(tab)
		_tabs.append(tab)


func _on_tab_pressed(index: int) -> void:
	if not _tabs_enabled:
		return
	go_to_page(index)


## Settings (design_handoff_settings_fixes · D): pun ekran iznad huba; X na mjestu zupčanika.
## Po zatvaranju se osvježi stranica na kojoj si (Dev dugmad mijenjaju sezone / coine).
func _on_settings_pressed() -> void:
	if _nav_locked:
		return
	if is_instance_valid(_settings):
		if not _settings.visible:
			_settings_counts = _top_bar_counts()
			_settings.reopen()
			_settings.place_close(self, settings_button.get_global_rect())
		return
	_settings_counts = _top_bar_counts()
	_settings = SettingsScreen.open_over(self, settings_button.get_global_rect())
	_settings.closed.connect(_on_settings_closed)


## #362: zaglavlje se osvježi samo ako su Settings promijenili brojeve (Dev dugmad, kupovine). Inače bi
## brojač skočio na novčanik dok novčići Collect N još lete (dvostruki tap na zupčanik: X je na
## njegovom mjestu). Stranica se osvježi uvijek.
func _on_settings_closed() -> void:
	if _settings_counts != _top_bar_counts():
		refresh_top_bar()
	else:
		_refresh_tab_badges()
	_settings_counts = []
	_refresh_embedded_page(_current_page)


func _top_bar_counts() -> Array:
	return [GameState.wallet_coins, GameState.sum_seed_bag_only(), GameState.get_garden_crystal_total()]


func is_settings_open() -> bool:
	return is_instance_valid(_settings) and _settings.is_showing()


## Build 21 (10f3, pitanje 11): save je bio nečitljiv → GameState ga je sklonio (corrupt-*) i
## krenuo ispočetka. Igrač to sazna jednom, ovdje; ključ save_lost_notice ostaje u saveu dok
## ne tapne OK (Android smije ugasiti igru prije toga).
const SAVE_LOST_TITLE := "Sorry!"
const SAVE_LOST_TEXT := "Your saved progress couldn't be read, so a new game was started. Sorry about that!"
var _save_notice: PopupModal = null


func _show_save_lost_notice() -> void:
	if _save_notice != null or not GameState.has_save_lost_notice():
		return
	_save_notice = PopupModal.new()
	_save_notice.name = "SaveLostNotice"
	_save_notice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_save_notice.z_index = 60
	add_child(_save_notice)
	_save_notice.setup(SAVE_LOST_TITLE, "fail")
	var lab := Label.new()
	lab.name = "SaveLostText"
	lab.text = SAVE_LOST_TEXT
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.custom_minimum_size = Vector2(UiPopups.MODAL_W - 96, 0)
	lab.add_theme_font_override("font", UiPopups.font(800, 44))
	lab.add_theme_font_size_override("font_size", 44)
	lab.add_theme_color_override("font_color", UiPalette.OUTLINE)
	_save_notice.content.add_child(lab)
	var ok := PopupButton.new()
	ok.name = "SaveLostOk"
	ok.configure("primary", "OK")
	ok.clicked.connect(close_save_lost_notice)
	_save_notice.content.add_child(ok)
	_save_notice.open(true)


func close_save_lost_notice() -> void:
	GameState.clear_save_lost_notice()
	if _save_notice == null:
		return
	var modal := _save_notice
	_save_notice = null
	modal.closed.connect(modal.queue_free, CONNECT_ONE_SHOT)
	modal.close(true)


## Build 23 (b): save je napisala novija verzija igre (Auto Backup s drugog telefona, vraćena
## starija verzija). GameState ga je učitao, ali ga ne prepisuje i ništa ne snima — igrač to sazna
## jednom po pokretanju, uz dugme Update (Play stranica igre). Igra se ne zaključava.
const SAVE_NEWER_TITLE := "Update the game"
const SAVE_NEWER_TEXT := "Your progress is from a newer version of Merge Meadow. Update to keep playing. Until then, nothing new is saved."
const SAVE_NEWER_UPDATE := "Update"
const SAVE_NEWER_OK := "OK"
var _newer_notice: PopupModal = null
## Testovi: otvaranje Play stranice (default OS.shell_open), vraća Error.
var link_opener: Callable = func(uri: String) -> int: return OS.shell_open(uri)


func _show_save_newer_notice() -> void:
	if _newer_notice != null or not GameState.has_save_newer_notice():
		return
	GameState.mark_save_newer_notice_seen()
	_newer_notice = PopupModal.new()
	_newer_notice.name = "SaveNewerNotice"
	_newer_notice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_newer_notice.z_index = 60
	add_child(_newer_notice)
	_newer_notice.setup(SAVE_NEWER_TITLE, "decision")
	var lab := Label.new()
	lab.name = "SaveNewerText"
	lab.text = SAVE_NEWER_TEXT
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.custom_minimum_size = Vector2(UiPopups.MODAL_W - 96, 0)
	lab.add_theme_font_override("font", UiPopups.font(800, 44))
	lab.add_theme_font_size_override("font_size", 44)
	lab.add_theme_color_override("font_color", UiPalette.OUTLINE)
	_newer_notice.content.add_child(lab)
	var update := PopupButton.new()
	update.name = "SaveNewerUpdate"
	update.configure("primary", SAVE_NEWER_UPDATE)
	update.clicked.connect(_on_save_newer_update)
	_newer_notice.content.add_child(update)
	var ok := PopupButton.new()
	ok.name = "SaveNewerOk"
	ok.configure("secondary", SAVE_NEWER_OK)
	ok.clicked.connect(close_save_newer_notice)
	_newer_notice.content.add_child(ok)
	_newer_notice.open(true)


## Dugme Update: Play stranica igre (na Androidu aplikacija Play, inače web).
func _on_save_newer_update() -> void:
	if OS.get_name() != "Android" or int(link_opener.call(UiSettings.RATE_MARKET)) != OK:
		link_opener.call(UiSettings.RATE_WEB)
	close_save_newer_notice()


func close_save_newer_notice() -> void:
	if _newer_notice == null:
		return
	var modal := _newer_notice
	_newer_notice = null
	modal.closed.connect(modal.queue_free, CONNECT_ONE_SHOT)
	modal.close(true)


## Lekcije vodiča čekaju dok je poruka otvorena (i dok ekran „Update needed" drži igru, P15,
## i dok Pip pita za podsjetnike, build 24 G5).
func is_notice_open() -> bool:
	return (_save_notice != null and _save_notice.is_open()) \
		or (_newer_notice != null and _newer_notice.is_open()) or AppUpdate.is_blocking() \
		or Reminders.is_asking()


func _notify_arena_page_active(active: bool) -> void:
	if _arena_page == null:
		var host: Control = swipe_pager.get_pages_host() as Control if swipe_pager else null
		if host:
			_arena_page = host.get_node_or_null("Page_%d" % MetaHubPagesScript.ARENA) as Control
	if _arena_page and _arena_page.has_method("set_arena_page_active"):
		_arena_page.call("set_arena_page_active", active)


## Izlazak iz huba: pokrov nazad, trenutna stranica dobije hub_page_left dok je još u stablu
## (HubExitMarker; tween, get_tree() i zvuk tu rade). Drugi poziv (_exit_tree) ne radi ništa.
func _leave_pages() -> void:
	end_cover_draws(true)
	var entered := _page_node(_entered_page)
	_entered_page = -1
	if entered != null and entered.has_method("hub_page_left"):
		entered.call("hub_page_left")


func _exit_tree() -> void:
	_leave_pages()
	set_nav_locked(false)
	GameState.meta_hub_active = false
	# Glifovi huba na 1,0 za predgrijavanje na loot ekranu (GlyphCacheTrim, katalog #195).
	GlyphTrim.remember_hub()


func _update_tab_highlight(index: int) -> void:
	for i in _tabs.size():
		_tabs[i].set_active(i == index)
	_apply_tab_dim()


## Zaključano (Arena sesija): gold rub, NavLockPill, neaktivni tabovi 60 %; aktivan ostaje pun peach.
func _apply_nav_lock_visuals() -> void:
	nav_panel.add_theme_stylebox_override("panel", _footer_style(_nav_locked))
	active_indicator.add_theme_stylebox_override("panel", UiChrome.indicator_style(_nav_locked))
	nav_lock_pill.visible = _nav_locked
	if _nav_locked:
		_layout_nav_lock_pill()
	_apply_tab_dim()


func _apply_tab_dim() -> void:
	for i in _tabs.size():
		var dim := _nav_locked and i != _current_page
		_tabs[i].modulate.a = UiChrome.LOCKED_TAB_ALPHA if dim else 1.0


func _layout_nav_lock_pill() -> void:
	var content := nav_lock_pill.get_parent() as Control
	if content == null:
		return
	var pill_size := nav_lock_pill.get_combined_minimum_size()
	nav_lock_pill.size = pill_size
	nav_lock_pill.position = Vector2(
		floorf((content.size.x - pill_size.x) * 0.5),
		-float(UiChrome.LOCK_PILL_RISE + UiChrome.CHROME_EDGE_W)
	)


## Indikator prati živu poziciju pagera — i povlačenje prstom i snap tween.
func _sync_active_indicator() -> void:
	if active_indicator == null or page_tabs == null:
		return
	var slot_w := page_tabs.size.x / float(MetaHubPagesScript.PAGE_COUNT)
	if slot_w < 1.0:
		return
	var scroll_page := clampf(
		swipe_pager.get_scroll_page(), 0.0, float(MetaHubPagesScript.PAGE_COUNT - 1)
	)
	var pos := Vector2(
		page_tabs.position.x + scroll_page * slot_w + (slot_w - UiChrome.INDICATOR_W) * 0.5,
		UiChrome.INDICATOR_TOP
	)
	if active_indicator.position.is_equal_approx(pos):
		return
	active_indicator.position = pos
	active_indicator.size = Vector2(UiChrome.INDICATOR_W, UiChrome.INDICATOR_H)


## Brojač = stanje minus ono što još leti (#362: kao _sync_harvest_labels; poziv usred berbe ili
## claima ne gurne brojač na novčanik prije nego novčići slete).
func refresh_top_bar() -> void:
	_show_coins(maxi(0, GameState.wallet_coins - int(_harvest_air["coin"])))
	if seeds_label:
		seeds_label.text = UiChrome.format_count(maxi(0, GameState.sum_seed_bag_only() - int(_harvest_air["seed"])))
	if flowers_label:
		flowers_label.text = UiChrome.format_count(GameState.get_garden_crystal_total())
	_refresh_tab_badges()


## Level Path · let nagrade: centar chipa u headeru (globalno, s kanvasom).
func top_chip_center(kind: String) -> Variant:
	var chip: Control = coin_chip if kind == "coin" else flower_chip if kind == "flower" else seed_chip
	if chip == null:
		return null
	return chip.get_global_transform_with_canvas() * (chip.size * 0.5)


## Brojač raste po dolasku letača (nagrada je već upisana u GameState).
func preview_top_counts(coins: int, flowers: int) -> void:
	_show_coins(coins)
	if flowers_label:
		flowers_label.text = UiChrome.format_count(flowers)


## Trzaj chipa na dolasku: scale 1 → 1,12 → 1 / 0,12 s.
func bump_top_chip(kind: String) -> void:
	var chip: Control = coin_chip if kind == "coin" else flower_chip if kind == "flower" else seed_chip
	if chip == null or not UiMotion.fx():
		return
	chip.pivot_offset = chip.size * 0.5
	var tw := chip.create_tween()
	tw.tween_method(func(u: float) -> void:
		chip.scale = Vector2.ONE * (1.0 + 0.12 * sin(PI * u))
	, 0.0, 1.0, 0.12)


# --- F4 · brojanje coina u headeru ---

## Svi putevi do broja coina (refresh_top_bar, let nagrade Level Patha, berba) idu ovuda. Rast se
## odbroji (CoinCountUp: 0,25–0,6 s, ease-out, ikona 1 → 1,08 → 1); novi cilj usred brojanja
## nastavi od broja koji se vidi. Skok: prvo punjenje, smanjenje (potrošnja ima svoj „−N"),
## Reduce motion, hub van stabla / sakriven.
func _show_coins(value: int) -> void:
	if coins_label == null:
		return
	value = maxi(0, value)
	if value == _coins_target and _coins_shown >= 0:
		# Isti cilj: brojanje ide dalje; ako je stalo (hub je bio van stabla), dovrši skokom.
		if _coins_shown != value and not bool(coin_count_state()["counting"]):
			_set_coins_text(value)
		return
	var from := _coins_shown
	_coins_target = value
	if _coin_tween != null and _coin_tween.is_valid():
		_coin_tween.kill()
	_coin_tween = null
	if not coin_count_up_enabled or from < 0 or value <= from or not UiMotion.fx() or not is_visible_in_tree():
		_set_coins_text(value)
		return
	_pop_coin_icon()
	_coin_tween = create_tween()
	_coin_tween.tween_method(func(k: float) -> void:
		_set_coins_text(CoinCountUpScript.value_at(from, value, k))
	, 0.0, 1.0, CoinCountUpScript.duration(value - from))


func _set_coins_text(n: int) -> void:
	if n == _coins_shown:
		return
	_coins_shown = n
	coins_label.text = UiChrome.format_count(n)


## Broj koji header trenutno pokazuje i cilj brojanja (testovi, bench).
func coin_count_state() -> Dictionary:
	return {
		"shown": _coins_shown,
		"target": _coins_target,
		"counting": _coin_tween != null and _coin_tween.is_valid() and _coin_tween.is_running(),
	}


func _pop_coin_icon() -> void:
	if coin_icon == null or (_coin_icon_tween != null and _coin_icon_tween.is_valid() and _coin_icon_tween.is_running()):
		return
	coin_icon.pivot_offset = coin_icon.size * 0.5
	_coin_icon_tween = coin_icon.create_tween()
	_coin_icon_tween.tween_property(coin_icon, "scale", Vector2.ONE * CoinCountUpScript.ICON_PEAK, CoinCountUpScript.ICON_UP_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_coin_icon_tween.tween_property(coin_icon, "scale", Vector2.ONE, CoinCountUpScript.ICON_DOWN_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _refresh_tab_badges() -> void:
	if _tabs.size() <= MetaHubPagesScript.COLLECTION:
		return
	_tabs[MetaHubPagesScript.COLLECTION].set_badge_count(
		GameState.count_collection_journal_news()
	)
	# Build 21 (P10 / 10b): crvena tačka na Campu — novi višak cvijeća (keš u GameState).
	if _tabs.size() > MetaHubPagesScript.CAMP:
		_tabs[MetaHubPagesScript.CAMP].set_badge_dot(GameState.has_new_flower_extra())
	# Build 22 P12: tačka na Homeu dok tamo nešto čeka (Basket, Boosts, Gift, berba, Level Path,
	# Looks) — HomeNews, tabela u P12-automerge-tekst-tacke.md.
	if _tabs.size() > MetaHubPagesScript.MAIN:
		_tabs[MetaHubPagesScript.MAIN].set_badge_dot(HomeNewsScript.any())
	if _tabs.size() > MetaHubPagesScript.ARENA:
		_tabs[MetaHubPagesScript.ARENA].set_badge_dot(ArenaNewsScript.any())
	# Build 24 (kozmetika 2): tačka na Shopu dok ima novih izgleda koje igrač nije vidio u Looks
	# (Shop je upiše viđenim čim se Looks otvori). Ne za vrijeme tutorijala.
	_tabs[MetaHubPagesScript.SHOP].set_badge_dot(
		GameState.tutorial_complete and GameState.cosmetics.has_new_in_shop()
	)


## Shop javlja potrosnju coina; pop krece ispod coin chipa (design_handoff_shop).
## Shop v2 · coins.short: tap na dugme bez dovoljno coina — coin chip kratko pulsira
## (scale 1,06, prsten 6 px #FFD56B, 0,3 s), bez rečenice.
func pulse_coin_chip() -> void:
	if coin_chip == null:
		return
	coin_chip.pivot_offset = coin_chip.size * 0.5
	var tw := coin_chip.create_tween()
	tw.tween_property(coin_chip, "scale", Vector2.ONE * UiMotion.peak(1.06), 0.12).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	tw.tween_property(coin_chip, "scale", Vector2.ONE, 0.18)
	# Prsten prati stvarni oblik čipa: isti radius uglova + debljina prstena, tačno oko ruba
	# (ranije fiksni radius 26 — na čipu drugog radiusa prsten je odstajao u uglovima).
	var old_ring := coin_chip.get_node_or_null("CoinPulseRing")
	if old_ring != null:
		old_ring.queue_free()
	var ring := Panel.new()
	ring.name = "CoinPulseRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grow := COIN_RING_W
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_border_width_all(COIN_RING_W)
	sb.border_color = Color("#FFD56B")
	sb.anti_aliasing = true
	var chip_sb := coin_chip.get_theme_stylebox("panel") as StyleBoxFlat
	if chip_sb != null:
		sb.corner_radius_top_left = chip_sb.corner_radius_top_left + grow
		sb.corner_radius_top_right = chip_sb.corner_radius_top_right + grow
		sb.corner_radius_bottom_left = chip_sb.corner_radius_bottom_left + grow
		sb.corner_radius_bottom_right = chip_sb.corner_radius_bottom_right + grow
	else:
		sb.set_corner_radius_all(int(coin_chip.size.y * 0.5) + grow)
	ring.add_theme_stylebox_override("panel", sb)
	# CoinChip je PanelContainer: dijete bi rasporedio u svoj sadržaj (zato je stari prsten
	# bio pomjeren i manji od čipa). top_level ga vadi iz rasporeda; rect je u koordinatama huba.
	ring.top_level = true
	coin_chip.add_child(ring)
	var chip_rect := coin_chip.get_global_rect()
	ring.global_position = chip_rect.position - Vector2(grow, grow)
	ring.size = chip_rect.size + Vector2(grow, grow) * 2.0
	var rt := ring.create_tween()
	rt.tween_property(ring, "modulate:a", 0.0, 0.3)
	rt.tween_callback(ring.queue_free)


## X2 · leteća poruka (design_handoff_popups): potrošnja roze „−N" pada ispod coin chipa.
func show_coin_spend_pop(amount: int) -> void:
	if amount <= 0:
		return
	FloatPop.spend_at(self, _coin_pop_origin(), "−%d" % amount, UI_ASSETS.get_chrome_icon("icon_coin"))


## Arena javlja combo nagradu (+2 na combo 5): zlatna „+N" iskoči ispod chipa i uleti u njega.
func show_coin_earn_pop(amount: int) -> void:
	if amount <= 0:
		return
	var target := coin_chip.get_global_rect().get_center() - get_global_rect().position if coin_chip else Vector2(COIN_POP_POS)
	FloatPop.earn(self, _coin_pop_origin() + Vector2(0, 24), "+%d" % amount, UI_ASSETS.get_chrome_icon("icon_coin"), target, coin_chip)


## Berba na polju (FIX-TEL-8b): novčići (komad po coinu, najviše ScatterBurst.MAX_PER_BURST) se
## raspu oko glave cvijeta i odlete do coin čipa; sjeme te vrste (ilustracija bez pozadine) leti
## do seed čipa. Brojač se osvježi kad stigne zadnji komad svog rasipanja — do tada pokazuje
## stanje bez nagrade koja je još u zraku. at_screen = tačka na ekranu (viewport).
func show_harvest_from(at_screen: Vector2, coins: int, seed_type: String = "", seeds: int = 0) -> void:
	var burst := _ensure_harvest_burst()
	if coins > 0:
		_harvest_air["coin"] = int(_harvest_air["coin"]) + coins
		_sync_harvest_labels()
		burst.play(at_screen, UI_ASSETS.get_chrome_icon("icon_coin"), coins, coin_chip, HARVEST_COIN_PX, ["coin", coins])
	if seeds > 0 and not seed_type.is_empty():
		_harvest_air["seed"] = int(_harvest_air["seed"]) + seeds
		_sync_harvest_labels()
		burst.play(at_screen, PickupArt.plant(seed_type, 1), seeds, seed_chip, HARVEST_SEED_PX, ["seed", seeds])


## Journal „Collect N" (#374): niz cvjetova, svaki sa svojim iznosom (`coins[i]` leti iz `shots[i]`).
## Cijeli zbir ide u zrak odmah, na tap: brojač stoji na stanju prije claima, pa ga ni refresh_top_bar
## usred niza ne gurne na novčanik. Cvjetovi kreću s razmakom `stagger_sec`, na tajmerima huba, jer Journal
## može otići usred niza, a zrak se mora isprazniti. Brojač odbroji dio cvijeta kad sleti njegov zadnji
## komad. `pieces` je broj komada po cvijetu: najviše coina tog cvijeta, a ScatterBurst ga ograniči na
## MAX_PER_BURST, uz Reduce motion na jedan.
func show_harvest_series(shots: Array, coins: Array, pieces: int, stagger_sec: float) -> void:
	var total := 0
	for c in coins:
		total += maxi(0, int(c))
	if shots.is_empty() or shots.size() != coins.size() or total <= 0:
		return
	_harvest_air["coin"] = int(_harvest_air["coin"]) + total
	_sync_harvest_labels()
	for i in shots.size():
		var at: Vector2 = shots[i]
		var amount := maxi(0, int(coins[i]))
		if i == 0 or stagger_sec <= 0.0 or not is_inside_tree():
			_harvest_shot(at, amount, pieces)
		else:
			get_tree().create_timer(stagger_sec * i).timeout.connect(_harvest_shot.bind(at, amount, pieces))


## Jedan cvijet niza: komadi nose iznos cvijeta, pa zadnji koji sleti skine baš toliko iz zraka.
func _harvest_shot(at_screen: Vector2, coins: int, pieces: int) -> void:
	var n := clampi(mini(pieces, coins), 1, ScatterBurst.MAX_PER_BURST)
	_ensure_harvest_burst().play(at_screen, UI_ASSETS.get_chrome_icon("icon_coin"), n, coin_chip, HARVEST_COIN_PX, ["coin", coins])


## Polje se otvorilo: bazen komada + odrezane sadnice vrsta sezone (ne u frejmu berbe).
func prewarm_harvest_fx(type_ids: Array) -> void:
	_ensure_harvest_burst().prewarm(HARVEST_PREWARM)
	for id in type_ids:
		PickupArt.plant(str(id), 1)
		# Build 21 (10e): izdanak (★1) i pupoljak (★2) — prvi crtež poslije berbe ne učitava teksturu.
		FlowerAssets.get_texture(str(id), 1)
		FlowerAssets.get_texture(str(id), 2)
	SeasonFieldFlower.prewarm_grey(self)


## Build 22 (P11-A): ★3 claim u Journalu koristi isto rasipanje kao berba — bazen spreman prije
## prvog tapa (Journal ga zove iz prewarm, dok igrač gleda drugu stranicu).
func prewarm_reward_burst() -> void:
	_ensure_harvest_burst().prewarm(HARVEST_PREWARM)


func get_harvest_burst() -> ScatterBurst:
	return _harvest_burst


## Čvor rasipanja živi u hubu, iznad top bara (zadnje dijete, z 40).
func _ensure_harvest_burst() -> ScatterBurst:
	if _harvest_burst == null or not is_instance_valid(_harvest_burst):
		_harvest_burst = ScatterBurst.new()
		_harvest_burst.name = "HarvestBurst"
		add_child(_harvest_burst)
		_harvest_burst.piece_arrived.connect(_on_harvest_piece)
	return _harvest_burst


func _on_harvest_piece(tag: Variant, _index: int, last: bool) -> void:
	if not last or not tag is Array or (tag as Array).size() < 2:
		return
	var kind := str(tag[0])
	_harvest_air[kind] = maxi(0, int(_harvest_air.get(kind, 0)) - int(tag[1]))
	_sync_harvest_labels()


## Brojač = stanje minus ono što još leti (više berbi jedna za drugom ne skače unaprijed).
func _sync_harvest_labels() -> void:
	_show_coins(maxi(0, GameState.wallet_coins - int(_harvest_air["coin"])))
	if seeds_label:
		seeds_label.text = UiChrome.format_count(maxi(0, GameState.sum_seed_bag_only() - int(_harvest_air["seed"])))


func _coin_pop_origin() -> Vector2:
	if coin_chip == null:
		return Vector2(COIN_POP_POS)
	var r := coin_chip.get_global_rect()
	r.position -= get_global_rect().position
	return Vector2(r.position.x + 100.0, r.end.y + 36.0)


## X1 · toast sistema 24 px ispod headera (traka čvora „SettingsToast").
func _show_swipe_hint_if_needed() -> void:
	# Bug-019: caption removed; tab labels already name each page.
	pass


# --- FIX-TEL-9d · boost bez resursa → Camp pokaže šta fali (nikad Shop — Pillar 2) ---
# Home (main_menu._route_missing_to_camp) poslije shakea dugmeta zove show_missing_resources(req),
# req = GameState.upgrade_shortfall(track). Camp se pripremi odmah (tab, odabir, duh čip), oznaka
# kreće kad pager stane; coin čip gore dobija isti prsten + shake + oblačić. Token gasi zastarjele
# korutine (novi zahtjev, dodir, odlazak sa Campa).

## Najduže čekanje da pager stane (prelaz 0,28 s; lijeno učitan Camp + spor frejm).
const MISSING_SETTLE_MAX_SEC := 1.5

var _missing_active: bool = false
var _missing_token: int = 0
var _missing_req: Dictionary = {}
var _missing_coin_ring: Panel = null
var _missing_coin_bubble: CoachBubble = null


func show_missing_resources(req: Dictionary) -> bool:
	if req.is_empty() or _nav_locked or is_settings_open():
		return false
	if int(req.get("flower_need", 0)) <= 0 and int(req.get("coin_need", 0)) <= 0:
		return false
	clear_missing_highlight(false)
	_missing_token += 1
	var token := _missing_token
	_missing_req = req.duplicate()
	_missing_active = true
	go_to_page(MetaHubPagesScript.CAMP)
	var camp := _missing_camp_page()
	if camp != null and camp.has_method("prepare_missing_focus"):
		camp.call("prepare_missing_focus", _missing_req)
	_run_missing_highlight(token)
	return true


func is_missing_highlight_active() -> bool:
	return _missing_active


## Za testove / slike: hub dio oznake + stanje Campa.
func missing_highlight_info() -> Dictionary:
	var camp := _missing_camp_page()
	var ring_ok := _missing_coin_ring != null and is_instance_valid(_missing_coin_ring)
	var bubble_ok := _missing_coin_bubble != null and is_instance_valid(_missing_coin_bubble)
	return {
		"active": _missing_active,
		"page": _current_page,
		"req": _missing_req.duplicate(),
		"coin_ring": ring_ok and _missing_coin_ring.visible,
		"coin_ring_rect": _missing_coin_ring.get_global_rect() if ring_ok else Rect2(),
		"coin_shaking": CampMissingFx.is_shaking(coin_chip),
		"coin_text": _missing_coin_bubble.text() if bubble_ok else "",
		"coin_bubble_rect": Rect2(_missing_coin_bubble.position, _missing_coin_bubble.size) if bubble_ok else Rect2(),
		"camp": camp.call("missing_highlight_state") if camp != null and camp.has_method("missing_highlight_state") else {},
	}


func clear_missing_highlight(animated: bool = false) -> void:
	_missing_token += 1
	if not _missing_active and _missing_coin_ring == null and _missing_coin_bubble == null:
		return
	_missing_active = false
	_missing_req = {}
	var camp := _missing_camp_page()
	if camp != null and camp.has_method("clear_missing_highlight"):
		camp.call("clear_missing_highlight", animated)
	CampMissingFx.stop_shake(coin_chip)
	for item: Variant in [_missing_coin_ring, _missing_coin_bubble]:
		if item == null or not is_instance_valid(item):
			continue
		var node := item as CanvasItem
		if animated and node.is_inside_tree():
			var tw := node.create_tween()
			tw.tween_property(node, "modulate:a", 0.0, UiCamp.T_MISSING_TAP_OUT)
			tw.tween_callback(node.queue_free)
		else:
			node.queue_free()
	_missing_coin_ring = null
	_missing_coin_bubble = null


func _run_missing_highlight(token: int) -> void:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	while token == _missing_token and swipe_pager != null and swipe_pager.is_moving() \
			and Time.get_ticks_msec() - t0 < int(MISSING_SETTLE_MAX_SEC * 1000.0):
		await get_tree().process_frame
	# Jedan frejm za raspored Campa (novi grid / duh čip) poslije stajanja.
	await get_tree().process_frame
	if token != _missing_token or _current_page != MetaHubPagesScript.CAMP:
		return
	var camp := _missing_camp_page()
	if camp != null and camp.has_method("play_missing_highlight"):
		camp.call("play_missing_highlight", _missing_req)
	if int(_missing_req.get("coin_need", 0)) > 0:
		_play_missing_coins()
	await get_tree().create_timer(UiCamp.T_MISSING_HOLD).timeout
	if token == _missing_token:
		clear_missing_highlight(true)


func _missing_camp_page() -> Control:
	var host: Control = swipe_pager.get_pages_host() as Control if swipe_pager else null
	return host.get_node_or_null("Page_%d" % MetaHubPagesScript.CAMP) as Control if host else null


## Coin čip gore: prsten MISSING_RING_OUT px oko čipa, shake čipa s prstenom, oblačić ispod:
## „Need 160 more coins" (+ „Trade spare seeds for coins" kad fale samo coini). Prsten je dijete
## huba (ne top_level dijete čipa — top_level se crtao ispod neprozirnog top bara i nije se vidio).
func _play_missing_coins() -> void:
	if coin_chip == null:
		return
	var grow := UiCamp.MISSING_RING_OUT
	var radius := int(coin_chip.size.y * 0.5)
	var chip_sb := coin_chip.get_theme_stylebox("panel") as StyleBoxFlat
	if chip_sb != null:
		radius = chip_sb.corner_radius_top_left
	var ring := Panel.new()
	ring.name = "MissingCoinRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", UiCamp.missing_ring_style(radius + int(grow)))
	# TopBar ima z_index 1 (stranice klize ispod njega) — prsten i oblačić idu iznad.
	ring.z_index = 2
	add_child(ring)
	var xf := get_global_transform().affine_inverse()
	var chip_rect := coin_chip.get_global_rect()
	var r: Rect2 = xf * chip_rect
	ring.position = r.position - Vector2(grow, grow)
	ring.size = r.size + Vector2(grow, grow) * 2.0
	_missing_coin_ring = ring
	CampMissingFx.blink_in(ring)
	CampMissingFx.shake(coin_chip, ring)

	var need := int(_missing_req.get("coin_need", 0))
	var rows: Array = [{
		"text": UiCamp.S_NEED_COINS % need,
		"icon": UiAssets.get_chrome_icon("icon_coin"),
		"disc": UiPalette.PRICE_BG,
	}]
	if int(_missing_req.get("flower_need", 0)) <= 0:
		rows.append({"text": UiCamp.S_HINT_TRADE, "icon": UiAssets.get_chrome_icon("icon_seed")})
	var bubble := CoachBubble.new()
	bubble.name = "MissingCoinBubble"
	bubble.z_index = 2
	add_child(bubble)
	bubble.setup(rows, "up")
	var tip := Vector2(r.get_center().x, r.end.y + grow + 8.0)
	bubble.point_at(tip, 0.5, Rect2(Vector2.ZERO, size).grow(-24.0))
	bubble.pop_in()
	_missing_coin_bubble = bubble


static func _is_press(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Telefon: emulirani miš prati svaki dodir (već uhvaćen kao touch); točkić nije dodir.
		return mb.pressed and mb.device != InputEvent.DEVICE_ID_EMULATION \
				and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	return false
