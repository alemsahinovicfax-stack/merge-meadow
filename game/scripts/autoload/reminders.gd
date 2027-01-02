extends Node

## Autoload Reminders — build 24 (G5): Pipovi podsjetnici (lokalne notifikacije, samo uz pristanak).
## Plan i odluke: docs/06-production/build-24/notifikacije.md.
##
## Android plugin MeadowNotify (android-plugins/meadow_notify, WorkManager + NotificationCompat)
## samo zakazuje, briše i pita za dozvolu; ŠTA i KADA odlučuju ReminderPolicy i ova skripta:
##   1. Igrač izađe iz igre → zakaži plan (ReminderPolicy.plan); uđe → obriši sve (i prikazanu).
##   2. Pitanje „Little reminders?" jednom, poslije zatvorenog prozora dnevnog poklona, ne na dan
##      prvog pokretanja. „No thanks", tap van prozora ili odbijena dozvola → isključeno i igra više
##      sama ne pita. Uključiti može samo igrač, u Settings.
##   3. Stanje je u user://settings.cfg (UiSettings: reminders, reminders_asked, reminders_denied),
##      ne u saveu napretka.
##   4. Bez plugina (desktop, editor, testovi, iOS) ne radi ništa: nema zakazivanja, pitanja ni reda
##      u Settings.

## Prekidač se promijenio (odgovor na pitanje, dozvola, povratak iz Androidovih postavki).
signal changed(on: bool)

const SINGLETON := "MeadowNotify"

const ASK_TITLE := "Little reminders?"
const ASK_BODY := "Pip can let you know when a gift is waiting. At most once a day, never on days you play."
const ASK_YES := "Yes, please"
const ASK_NO := "No thanks"

## Testovi: lokalni datum i vrijeme (default Time.get_datetime_dict_from_system).
var clock: Callable = Callable()
## Testovi: je li tutorijal gotov (default /root/GameState.tutorial_complete).
var tutorial_check: Callable = Callable()
## Testovi: lokalni dan prvog pokretanja "YYYY-MM-DD" (default iz GameState.first_launch_unix).
var first_day_source: Callable = Callable()
## Zadnji zakazani plan (testovi i dijagnostika).
var last_plan: Array[Dictionary] = []

var _backend: Object = null
## Igrač je otišao u Androidove postavke notifikacija iz Settings: na povratku provjeri.
var _await_settings: bool = false
var _layer: CanvasLayer = null
var _ask: PopupModal = null
var _answered: bool = false
## Review N-20: plan je već zakazan za ovaj izlaz (Back, pa pauza, pa gašenje zovu leave() redom) —
## zakazuje se jednom; back() ga briše.
var _left: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton(SINGLETON):
		set_backend(Engine.get_singleton(SINGLETON))
	# Igra je upravo otvorena: igrač je tu, zakazani podsjetnici više ne trebaju.
	back()


## Plugin (ili lažni u testu). Bez njega skripta ne radi ništa.
func set_backend(backend: Object) -> void:
	if _backend != null and _backend.is_connected("permission_result", _on_permission_result):
		_backend.disconnect("permission_result", _on_permission_result)
	_backend = backend
	if _backend != null:
		_backend.connect("permission_result", _on_permission_result)


func has_backend() -> bool:
	return _backend != null


## Prekidač kako ga igrač vidi: pristao je i Android dozvoljava notifikacije igri.
func is_on() -> bool:
	return _backend != null and pref(UiSettings.K_REMINDERS) and bool(_backend.call("are_enabled"))


func is_asking() -> bool:
	return _ask != null and _ask.is_open()


## Prozor „Little reminders?" (null dok nije otvoren) — testovi i smoke.
func ask_window() -> PopupModal:
	return _ask


func pref(key: String) -> bool:
	return bool(UiSettings.load_settings().get(key, false))


# --- izlaz / povratak ------------------------------------------------------------

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			leave()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			# Review N-20: Back koji gasi igru (quit_on_go_back) — zakaži odmah, dok je plugin još živ.
			# Na Androidu se singletoni pluginova odjave PRIJE nego autoload izađe iz stabla, pa bi
			# _exit_tree tiho prošao bez plana. Od Q-02 projekat ima quit_on_go_back = false i drugi
			# Back na Homeu gasi kroz BackNav.quit_game(), koji zove leave() prije quit(); ovaj put
			# ostaje za SceneTree s uključenim quit_on_go_back.
			if is_inside_tree() and get_tree().quit_on_go_back:
				leave()
		NOTIFICATION_APPLICATION_RESUMED:
			back()


## Build 24 pregled #10: izlaz Back dugmetom s početnog ekrana (quit_on_go_back) ugasi petlju, a
## APPLICATION_PAUSED možda ne stigne prije toga; WM_CLOSE_REQUEST se za Back ne šalje. Glavni put je
## WM_GO_BACK_REQUEST gore (N-20, dok je plugin živ); _exit_tree je rezerva za druga gašenja (desktop,
## quit()). Back u igri kad quit_on_go_back nije uključen ne zakazuje ništa.
func _exit_tree() -> void:
	leave()


## Igrač izlazi: zakaži podsjetnike za dane poslije današnjeg (ništa kad nije pristao).
func leave() -> void:
	if _left or _backend == null or not is_instance_valid(_backend):
		return
	_backend.call("cancel_all")
	last_plan = ReminderPolicy.plan(_now(), pref(UiSettings.K_REMINDERS), _tutorial_done(),
		bool(_backend.call("are_enabled")))
	for e in last_plan:
		_backend.call("schedule", int(e.id), int(e.delay_sec), str(e.title), str(e.body))
	_left = not last_plan.is_empty()


## Igrač je u igri: obriši zakazano. Povratak iz Androidovih postavki: dozvolio je → uključeno.
func back() -> void:
	_left = false
	if _backend == null:
		return
	_backend.call("cancel_all")
	last_plan.clear()
	if _await_settings:
		_await_settings = false
		if bool(_backend.call("are_enabled")):
			_save({UiSettings.K_REMINDERS: true})
			changed.emit(true)


# --- pitanje poslije poklona -------------------------------------------------------

## Prozor dnevnog poklona se zatvorio (main_menu). Jednom, ne prvi dan: otvori „Little reminders?".
func offer_after_gift() -> bool:
	if is_asking():
		return false
	var s := UiSettings.load_settings()
	if not ReminderPolicy.should_offer(_backend != null, bool(s.get(UiSettings.K_REMINDERS_ASKED, false)),
			_tutorial_done(), _first_day(), _today()):
		return false
	_show_ask()
	return true


## Odgovor na pitanje (dugmad, ili tap van prozora = „No thanks"). Pamti se da je igra pitala.
func answer(yes: bool) -> void:
	if _answered:
		return
	_answered = true
	_save({UiSettings.K_REMINDERS_ASKED: true})
	_hide_ask()
	if _backend == null:
		return
	if not yes:
		_save({UiSettings.K_REMINDERS: false})
		changed.emit(false)
		return
	if bool(_backend.call("needs_permission")):
		_backend.call("request_permission")
		return
	_save({UiSettings.K_REMINDERS: true})
	changed.emit(is_on())


func _on_permission_result(granted: bool) -> void:
	if granted:
		_save({UiSettings.K_REMINDERS: true, UiSettings.K_REMINDERS_DENIED: false})
	else:
		# Odbijeno: poštuje se — isključeno, igra više sama ne pita.
		_save({UiSettings.K_REMINDERS: false, UiSettings.K_REMINDERS_DENIED: true})
	changed.emit(is_on())


# --- Settings ----------------------------------------------------------------------

## Igrač je dirnuo prekidač Reminders u Settings. Odgovor (dozvola, povratak) stiže kroz `changed`.
func toggle_from_settings(want_on: bool) -> void:
	if _backend == null:
		return
	# Igrač je sam izabrao — pitanje poslije poklona više ne treba.
	_save({UiSettings.K_REMINDERS_ASKED: true})
	if not want_on:
		_save({UiSettings.K_REMINDERS: false})
		_backend.call("cancel_all")
		changed.emit(false)
		return
	if bool(_backend.call("are_enabled")):
		_save({UiSettings.K_REMINDERS: true})
		changed.emit(true)
		return
	if bool(_backend.call("needs_permission")) and not pref(UiSettings.K_REMINDERS_DENIED):
		_backend.call("request_permission")
		return
	# Ranije odbijeno (ili isključeno u Androidu): Androidove postavke notifikacija za igru.
	_await_settings = true
	_backend.call("open_settings")


# --- prozor „Little reminders?" ------------------------------------------------------

func _show_ask() -> void:
	_answered = false
	_layer = CanvasLayer.new()
	_layer.name = "RemindersAskLayer"
	# Iznad huba i vodiča, ispod „Update needed" (P15, 120).
	_layer.layer = 110
	add_child(_layer)
	var root := Control.new()
	root.name = "RemindersAskRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_ask = PopupModal.new()
	_ask.name = "RemindersAsk"
	_ask.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_ask)
	_ask.setup(ASK_TITLE, "reward")
	_ask.dismiss_on_scrim = true
	var head := UiPip.hud_texture(UiPip.equipped_skin_key())
	if head != null:
		_ask.set_plate_icon(head, Vector2(84, 84))
	var lab := Label.new()
	lab.name = "RemindersAskText"
	lab.text = ASK_BODY
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.custom_minimum_size = Vector2(UiPopups.MODAL_W - 96, 0)
	lab.add_theme_font_override("font", UiPopups.font(800, 44))
	lab.add_theme_font_size_override("font_size", 44)
	lab.add_theme_color_override("font_color", UiPalette.OUTLINE)
	_ask.content.add_child(lab)
	var yes := PopupButton.new()
	yes.name = "RemindersYes"
	yes.configure("primary", ASK_YES)
	yes.clicked.connect(answer.bind(true))
	var no := PopupButton.new()
	no.name = "RemindersNo"
	no.configure("secondary", ASK_NO)
	no.clicked.connect(answer.bind(false))
	_ask.content.add_child(yes)
	_ask.content.add_child(no)
	# Tap van prozora = „No thanks" (pitanje se ne ponavlja). Samo za ovaj prozor: prozor zatvoren
	# dugmetom se još animira kad `_ask` već nije on.
	var modal := _ask
	_ask.closed.connect(func() -> void:
		if modal == _ask:
			answer(false), CONNECT_ONE_SHOT)
	_ask.open(true)


func _hide_ask() -> void:
	if _ask != null and _ask.is_open():
		_ask.close(true)
		var layer := _layer
		_ask.closed.connect(func() -> void:
			if is_instance_valid(layer):
				layer.queue_free(), CONNECT_ONE_SHOT)
	elif _layer != null:
		_layer.queue_free()
	_layer = null
	_ask = null


# --- pomoćno ---------------------------------------------------------------------------

func _save(changes: Dictionary) -> void:
	var s := UiSettings.load_settings()
	for k in changes:
		s[k] = changes[k]
	UiSettings.save_settings(s)


func _now() -> Dictionary:
	if clock.is_valid():
		return clock.call()
	return Time.get_datetime_dict_from_system()


func _today() -> String:
	var n := _now()
	return "%04d-%02d-%02d" % [int(n.year), int(n.month), int(n.day)]


func _tutorial_done() -> bool:
	if tutorial_check.is_valid():
		return bool(tutorial_check.call())
	# Autoload po putanji: smoke testovi znaju preloadati skripte prije autoloada.
	var gs := get_node_or_null("/root/GameState")
	return gs != null and bool(gs.get("tutorial_complete"))


func _first_day() -> String:
	if first_day_source.is_valid():
		return str(first_day_source.call())
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return ""
	return ReminderPolicy.local_day_key(int(gs.get("first_launch_unix")), int(Time.get_time_zone_from_system().get("bias", 0)))
