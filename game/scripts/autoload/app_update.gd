extends Node

## Autoload AppUpdate — build 22 P15: igrač s internetom igra najnoviju verziju s Playa.
## Detalji i kako se mijenja broj dana: docs/06-production/build-22/P15-azuriranje.md.
##
## Android plugin PlayAppUpdate (android-plugins/play_app_update, Googleov In-App Updates)
## samo pita Play i otvara Playev ekran; KADA pitati i kada zaključati igru odlučuje ova skripta:
##   1. Provjera kad se hub otvori i kad se igra vrati iz pozadine, ne češće od CHECK_INTERVAL_SEC.
##   2. Play kaže „nova verzija, IMMEDIATE dozvoljen" → kad je igrač na hubu (ne u runu, ne u
##      rundi Arene), igra se sačuva i otvori se Playev ekran za ažuriranje (immediate flow).
##   3. Igrač ga zatvori: prvih BLOCK_AFTER_DAYS dana (Playev clientVersionStalenessDays; nepoznato
##      = 0) igra normalno, pita se opet na sljedećoj provjeri. Od BLOCK_AFTER_DAYS. dana preko igre
##      ostaje naš ekran „Update needed" s dugmetom Update dok ne ažurira.
##   4. Niko ne ostaje zaključan: nema plugina (desktop, editor, testovi, iOS), nema interneta,
##      nema Playa, sideload, greška u Playevom ekranu ili IMMEDIATE nije dozvoljen → igra radi
##      normalno, ekran se skida.
##   5. Ažuriranje koje je već u toku (igrač ga je prihvatio pa izašao) nastavlja se na povratku
##      u igru, kako Google traži.

signal blocking_changed(blocked: bool)

## Od ovog dana (koliko dugo Play nudi novu verziju) zatvaranje Playevog ekrana zaključa igru.
const BLOCK_AFTER_DAYS := 3
## Najkraći razmak između dvije provjere (otvaranje huba, povratak iz pozadine).
const CHECK_INTERVAL_SEC := 1800
## Koliko često (dok čeka ažuriranje) gleda je li igrač stigao na hub.
const SAFE_POLL_SEC := 0.5
## Play nije odgovorio na provjeru: poslije ovoga smije nova.
const CHECK_TIMEOUT_SEC := 60.0
const SINGLETON := "PlayAppUpdate"

## Play: UpdateAvailability.
const AVAIL_UNKNOWN := 0
const AVAIL_NONE := 1
const AVAIL_READY := 2
const AVAIL_IN_PROGRESS := 3
## Plugin: update_flow_result.
const FLOW_OK := 0
const FLOW_CANCELED := 1
const FLOW_FAILED := 2
const FLOW_NOT_STARTED := 3

const TITLE := "Update needed"
const BODY := "A new version of Merge Meadow is ready. Update to keep playing."
const BUTTON := "Update"

## IDLE ništa · CHECKING čeka Play · WAITING ima ažuriranje, čeka hub · FLOW Playev ekran je otvoren.
enum Phase { IDLE, CHECKING, WAITING, FLOW }

var phase: Phase = Phase.IDLE
## Zadnji odgovor Playa koji traži ažuriranje: {"days": int, "version": int}. Prazno = nema.
var pending: Dictionary = {}
## Testovi: vrijeme u sekundama (default Time.get_ticks_msec / 1000).
var clock: Callable = Callable()
## Testovi: smije li se sada otvoriti Playev ekran (default: hub, bez runde Arene).
var safe_check: Callable = Callable()
## Testovi: snimanje igre prije ažuriranja (default /root/GameState.flush_save_soon).
var save_game: Callable = Callable()
## Testovi: analitika (name, props) (default /root/Analytics.note_update).
var track: Callable = Callable()

var _backend: Object = null
## Naš ekran „Update needed" je gore (igra zaključana).
var _blocked: bool = false
var _last_check_sec: float = -INF
var _flow_started: bool = false
## Kad je igrač zadnji put zatvorio Playev ekran u prvim danima (ne pita se opet prije CHECK_INTERVAL_SEC).
var _declined_sec: float = -INF
var _poll_acc: float = 0.0
var _layer: CanvasLayer = null
var _screen: PopupModal = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton(SINGLETON):
		set_backend(Engine.get_singleton(SINGLETON))


## Plugin (ili lažni backend u testu). Bez njega skripta ne radi ništa.
func set_backend(backend: Object) -> void:
	if _backend != null:
		_disconnect_backend()
	_backend = backend
	if _backend == null:
		return
	_backend.connect("update_checked", _on_update_checked)
	_backend.connect("update_check_failed", _on_update_check_failed)
	_backend.connect("update_flow_result", _on_flow_result)


func has_backend() -> bool:
	return _backend != null


func is_blocking() -> bool:
	return _blocked


## Ekran „Update needed" (null dok nije potreban) — za testove i smoke.
func screen() -> PopupModal:
	return _screen


## Hub se otvorio (meta_hub_controller._finish_boot).
func hub_opened() -> void:
	request_check(false)


## Pita Play, osim ako je zadnja provjera bila prije manje od CHECK_INTERVAL_SEC (`force` je preskače).
func request_check(force: bool) -> void:
	if _backend == null:
		return
	var now := _now()
	if phase == Phase.CHECKING and now - _last_check_sec < CHECK_TIMEOUT_SEC:
		return
	# Playev ekran je otvoren: samo povratak u igru (force) smije pitati ponovo.
	if phase == Phase.FLOW and not force:
		return
	if not force and now - _last_check_sec < CHECK_INTERVAL_SEC:
		return
	_last_check_sec = now
	phase = Phase.CHECKING
	_backend.call("check_update")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_on_resumed()


func _on_resumed() -> void:
	if _backend == null:
		return
	# Zaključan igrač ili ažuriranje koje smo pokrenuli: uvijek pitaj (nastavak / skidanje ekrana).
	request_check(_blocked or _flow_started)


func _process(delta: float) -> void:
	if phase != Phase.WAITING:
		return
	_poll_acc += delta
	if _poll_acc < SAFE_POLL_SEC:
		return
	_poll_acc = 0.0
	if _is_safe_moment():
		_start_flow("update_prompt_shown")


# --- odgovori plugina ------------------------------------------------------------

func _on_update_checked(availability: int, immediate_allowed: bool, staleness_days: int,
		version_code: int, _install_status: int) -> void:
	if availability == AVAIL_IN_PROGRESS:
		# Igrač je prihvatio, ažuriranje teče: Google traži da se Playev ekran vrati odmah.
		pending = {"days": maxi(staleness_days, 0), "version": version_code}
		_start_flow("")
		return
	if availability == AVAIL_READY and immediate_allowed:
		pending = {"days": maxi(staleness_days, 0), "version": version_code}
		if _blocked:
			# Ekran ostaje; Playev se otvara tek na dugme Update.
			phase = Phase.IDLE
			return
		if _now() - _declined_sec < CHECK_INTERVAL_SEC:
			# Upravo ga je zatvorio (povratak u igru zna stići prije Playevog odgovora): ne odmah opet.
			pending = {}
			phase = Phase.IDLE
			return
		phase = Phase.WAITING
		_poll_acc = 0.0
		if _is_safe_moment():
			_start_flow("update_prompt_shown")
		return
	# Nema ažuriranja ili Play ne dozvoljava IMMEDIATE: igraj.
	_release()


func _on_update_check_failed(_error_code: int, _message: String) -> void:
	# Nema interneta / Playa / sideload: igra radi normalno (i zaključan igrač se pušta).
	_release()


func _on_flow_result(result: int, _activity_result: int) -> void:
	_flow_started = false
	var days := int(pending.get("days", 0))
	match result:
		FLOW_OK:
			_track("update_accepted", {"d": days})
			# Immediate: Play instalira i restartuje igru. Ako se ipak vrati — sljedeća provjera.
			_release()
		FLOW_CANCELED:
			_track("update_declined", {"d": days})
			if days >= BLOCK_AFTER_DAYS:
				_block()
			else:
				_declined_sec = _now()
				pending = {}
				if phase == Phase.FLOW:
					phase = Phase.IDLE
		_:
			# Greška u Playevom ekranu ili nema šta pokrenuti: nikad ne zaključaj.
			_release()


# --- tok ---------------------------------------------------------------------------

func _start_flow(event: String) -> void:
	if _backend == null:
		return
	_save()
	if not event.is_empty():
		_track(event, {"d": int(pending.get("days", 0))})
	phase = Phase.FLOW
	_flow_started = true
	_backend.call("start_immediate_update")


## Dugme Update na našem ekranu.
func press_update() -> void:
	if not _blocked or phase == Phase.FLOW or phase == Phase.CHECKING:
		return
	_start_flow("")


func _block() -> void:
	phase = Phase.IDLE
	_show_screen()
	if not _blocked:
		_blocked = true
		_track("update_blocked", {"d": int(pending.get("days", 0))})
		blocking_changed.emit(true)


func _release() -> void:
	pending = {}
	phase = Phase.IDLE
	_flow_started = false
	_hide_screen()
	if _blocked:
		_blocked = false
		blocking_changed.emit(false)


func _is_safe_moment() -> bool:
	if safe_check.is_valid():
		return bool(safe_check.call())
	# Autoloadi po putanji: smoke testovi preloadaju ovu skriptu prije nego što autoloadi postoje.
	var gs := get_node_or_null("/root/GameState")
	if gs == null or not bool(gs.get("meta_hub_active")):
		return false
	var hub := get_tree().get_first_node_in_group("meta_hub")
	if hub == null:
		return false
	# Runda u Areni zaključa navigaciju huba — tada se čeka kraj runde.
	if hub.has_method("is_nav_locked") and bool(hub.call("is_nav_locked")):
		return false
	return true


func _save() -> void:
	if save_game.is_valid():
		save_game.call()
		return
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("flush_save_soon")


func _track(event: String, props: Dictionary) -> void:
	if track.is_valid():
		track.call(event, props)
		return
	var analytics := get_node_or_null("/root/Analytics")
	if analytics != null:
		analytics.call("note_update", event, props)


func _now() -> float:
	if clock.is_valid():
		return float(clock.call())
	return Time.get_ticks_msec() / 1000.0


func _disconnect_backend() -> void:
	for pair in [["update_checked", _on_update_checked], ["update_check_failed", _on_update_check_failed],
			["update_flow_result", _on_flow_result]]:
		if _backend.is_connected(pair[0], pair[1]):
			_backend.disconnect(pair[0], pair[1])


# --- ekran „Update needed" -------------------------------------------------------

func _show_screen() -> void:
	if _screen != null:
		if not _screen.is_open():
			_screen.open(false)
		return
	_layer = CanvasLayer.new()
	_layer.name = "UpdateNeededLayer"
	# Iznad huba, Settingsa i vodiča.
	_layer.layer = 120
	add_child(_layer)
	var root := Control.new()
	root.name = "UpdateNeededRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_screen = PopupModal.new()
	_screen.name = "UpdateNeeded"
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_screen)
	_screen.setup(TITLE, "decision")
	# Igra iza je zaključana: scrim ne propušta dodir i tap van ne zatvara.
	_screen.dismiss_on_scrim = false
	var lab := Label.new()
	lab.name = "UpdateNeededText"
	lab.text = BODY
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.custom_minimum_size = Vector2(UiPopups.MODAL_W - 96, 0)
	lab.add_theme_font_override("font", UiPopups.font(800, 44))
	lab.add_theme_font_size_override("font_size", 44)
	lab.add_theme_color_override("font_color", UiPalette.OUTLINE)
	_screen.content.add_child(lab)
	var button := PopupButton.new()
	button.name = "UpdateNeededButton"
	button.configure("primary", BUTTON)
	button.clicked.connect(press_update)
	_screen.content.add_child(button)
	_screen.open(true)


func _hide_screen() -> void:
	if _layer == null:
		return
	var layer := _layer
	_layer = null
	_screen = null
	layer.queue_free()
