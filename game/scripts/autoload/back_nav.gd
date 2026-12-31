extends Node

## Q-02 (katalog #421): Android Back i gest „nazad" — dijete SceneRoutera (autoload), bez class_name (katalog #196).
## project.godot ima `application/config/quit_on_go_back=false`: Godot više ne gasi igru na Back (ranije se gasila
## svuda, i usred runa). Back stiže kao NOTIFICATION_WM_GO_BACK_REQUEST svim čvorovima — autoloadima prvo (ovaj
## čvor), pa ekranima. Ekran koji Back iskoristi (Settings, Ormar, detalj cvijeta, prozor Arene, polje sezone i
## njegovi prozori i sheetovi; u runu pauza / Keep running) to javi kroz SceneRouter.note_back_handled().
## Ako ga niko nije iskoristio, na kraju frejma:
##   1. otvoren prozor (PopupModal) → zatvori najgornji koji se zatvara tapom van; prozor koji traži odluku
##      (samo dugmetom) ostaje i Back ne radi ništa;
##   2. hub na drugoj stranici, ništa otvoreno → Home;
##   3. Home, ništa otvoreno (ni polje sezone) → toast „Press back again to exit"; drugi Back u 2 s izlazi.
##      Tako rade Android igre koje ne pitaju dijalogom: slučajan Back (gest s ivice) ne gasi igru, a dva
##      namjerna da. Izlaz ide kroz quit_game(): prvo zakaže podsjetnike (Reminders.leave), pa
##      get_tree().quit() — review N-20: na Androidu se plugin odjavi prije Remindersovog _exit_tree.
## Run, loot i ekrani van huba: Back nikad ne gasi igru (run ga sam pretvara u pauzu / Keep running).
## Autoload ne učitava skripte ekrana (start igre): prozore, Ormar i Settings prepoznaje po grupama i pozivima.

const EXIT_WINDOW_MS := 2000
const S_EXIT_HINT := "Press back again to exit"
## Toast iznad trake s tabovima (od dna vidljivog ekrana, ne konstanta visine — visoki telefoni).
const TOAST_FROM_BOTTOM := 420.0
## Iznad Settingsa i prozora huba.
const LAYER := 90
const MAIN_PAGE := 2  # MetaHubPages.MAIN
const G_MODAL := "popup_modal"  # PopupModal.GROUP
const G_SETTINGS := "settings_screen"  # SettingsScreen.GROUP
const G_WARDROBE := "wardrobe_sheet_open"  # WardrobeSheet.OPEN_GROUP
const G_FLOWER := "flower_detail_open"  # FlowerDetailSheet OPEN_GROUP
## U0a (katalog #242): generički sheet Shopa (Looks, Merge Hint, Boosts — i na Homeu).
const G_SHOP_SHEET := "shop_sheet_open"  # ShopSheet.OPEN_GROUP
const TOAST_SCRIPT := "res://scripts/ui/popup/popup_toast.gd"

## Zadnja odluka (testovi): "screen", "modal", "modal_blocked", "home_page", "exit_hint", "quit", "none".
var last_action: String = ""
## Testovi: poziva se umjesto get_tree().quit() (smoke mora preživjeti drugi Back).
var quit_override: Callable = Callable()
## Testovi: čvor umjesto autoloada /root/Reminders (null = autoload).
var reminders: Node = null

var _handled: bool = false
var _queued: bool = false
var _snap_home_root: bool = false
var _snap_page_idle: bool = false
var _exit_until_ms: int = 0
var _layer: CanvasLayer
var _toast: Control


func _init() -> void:
	name = "BackNav"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		on_back()


## Back je stigao (prije ekrana): zapamti stanje, a odluka ide na kraj frejma, kad su ekrani rekli svoje.
func on_back() -> void:
	_handled = false
	_snap_home_root = at_home_root()
	_snap_page_idle = page_idle()
	if not _queued:
		_queued = true
		call_deferred("_after_back")


func note_handled() -> void:
	_handled = true


func is_exit_armed() -> bool:
	return Time.get_ticks_msec() < _exit_until_ms


func exit_hint_text() -> String:
	return str(_toast.call("last_text")) if _toast != null else ""


func _after_back() -> void:
	_queued = false
	if _handled:
		last_action = "screen"
		return
	var modal := top_open_modal()
	if modal != null:
		if bool(modal.get("dismiss_on_scrim")):
			modal.call("close")
			last_action = "modal"
		else:
			last_action = "modal_blocked"
		return
	var hub := _hub()
	if hub == null or SceneRouter.is_input_blocked():
		last_action = "none"
		return
	if int(hub.call("current_page_index")) != MAIN_PAGE:
		if _snap_page_idle and page_idle():
			hub.call("go_to_page", MAIN_PAGE)
			_exit_until_ms = 0
			last_action = "home_page"
		else:
			last_action = "none"
		return
	if not (_snap_home_root and at_home_root()):
		last_action = "none"
		return
	if is_exit_armed():
		_exit_until_ms = 0
		last_action = "quit"
		quit_game()
		return
	_exit_until_ms = Time.get_ticks_msec() + EXIT_WINDOW_MS
	_show_exit_hint()
	last_action = "exit_hint"


## Izlaz drugim Backom. Review N-20 uz Q-02: quit_on_go_back je isključen, pa Remindersov put na
## WM_GO_BACK_REQUEST (zakaži dok je plugin živ) više ne radi, a na Androidu se plugin odjavi PRIJE nego
## Reminders izađe iz stabla — _exit_tree tada nema s čim. Zato podsjetnike zakaži ovdje, pa tek onda gasi.
func quit_game() -> void:
	var rem: Node = reminders if reminders != null else get_node_or_null("/root/Reminders")
	if rem != null and rem.has_method("leave"):
		rem.call("leave")
	if quit_override.is_valid():
		quit_override.call()
	else:
		get_tree().quit()


func _hub() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var hubs := tree.get_nodes_in_group("meta_hub")
	if hubs.is_empty():
		return null
	var hub: Node = hubs[0]
	return hub if hub.is_inside_tree() and hub.has_method("current_page_index") else null


## Najgornji otvoren prozor (PopupModal; zadnji u redoslijedu crtanja).
func top_open_modal() -> Control:
	var best: Control = null
	for node in get_tree().get_nodes_in_group(G_MODAL):
		var m := node as Control
		if m == null or not m.is_visible_in_tree() or not bool(m.call("is_open")):
			continue
		if best == null or m.is_greater_than(best):
			best = m
	return best


## Stranica huba bez ičega otvorenog preko nje (prozor, Ormar, detalj cvijeta, sheet Shopa, Settings,
## runda Arene).
func page_idle() -> bool:
	var hub := _hub()
	if hub == null:
		return false
	var tree := get_tree()
	if top_open_modal() != null or not tree.get_nodes_in_group(G_SETTINGS).is_empty():
		return false
	if not tree.get_nodes_in_group(G_WARDROBE).is_empty() or not tree.get_nodes_in_group(G_FLOWER).is_empty():
		return false
	if not tree.get_nodes_in_group(G_SHOP_SHEET).is_empty():
		return false
	if bool(hub.call("is_nav_locked")) or bool(hub.call("is_notice_open")):
		return false
	return true


## Home i ništa otvoreno: ni polje sezone, ni prozor, ni sheet — jedino mjesto gdje Back vodi ka izlazu.
func at_home_root() -> bool:
	var hub := _hub()
	if hub == null or int(hub.call("current_page_index")) != MAIN_PAGE:
		return false
	return page_idle() and not GameState.home_season_field_open


func _show_exit_hint() -> void:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.name = "BackExitHint"
		_layer.layer = LAYER
		add_child(_layer)
		_toast = (load(TOAST_SCRIPT) as GDScript).new() as Control
		_layer.add_child(_toast)
	var vis := get_viewport().get_visible_rect().size
	_toast.call("setup", vis.y - TOAST_FROM_BOTTOM, float(EXIT_WINDOW_MS) / 1000.0 - 0.2, vis.x * 0.5)
	_toast.call("clear")
	_toast.call("show_text", S_EXIT_HINT)
