extends SceneTree

## Build 24 (G5) — Pipovi podsjetnici na pravom hubu, pravim dodirom (InputEventScreenTouch),
## s lažnim pluginom MeadowNotify (isti signal, bilježi pozive):
##   1. bez plugina (desktop): nema reda Reminders u Settings, poklon ne otvara pitanje;
##   2. s pluginom, dan prvog pokretanja: poklon uzet i zatvoren → nema pitanja;
##   3. kasniji dan: poklon uzet, prozor zatvoren pravim dodirom na dugme → „Little reminders?"
##      s glavom Pipa; vodič čeka (is_notice_open); prozor stane na 3 omjera ekrana;
##      dodir iza prozora ne stiže do huba;
##   4. „Yes, please" pravim dodirom → Androidov prozor (request_permission); dozvoljeno → uključeno;
##   5. izlaz iz igre → 2 zakazana (sutra + 3. dan, različiti dani); povratak → sve obrisano;
##   6. Settings: red Reminders uključen; dodir → isključeno i obrisano; dodir → opet uključeno;
##   7. sljedeći poklon → pitanje se ne ponavlja.
## Plan: docs/06-production/build-24/notifikacije.md.
## Pokretanje: godot --headless --path game -s res://scripts/dev/reminders_smoke.gd
## UiSettings i PopupModal se ne pominju po imenu klase: prevele bi se prije autoloada (katalog #108).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HEADER_GEAR := "RootVBox/TopBar/Panel/HBox/SettingsButton"
const SEASON := "country_bloom"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920)]
const UI_SETTINGS := "res://scripts/visual/ui_settings.gd"


class FakeNotify:
	extends Node
	signal permission_result(granted: bool)

	var enabled: bool = false
	var needs: bool = true
	var requests: int = 0
	var settings_opened: int = 0
	var cancels: int = 0
	var scheduled: Array = []

	func are_enabled() -> bool:
		return enabled

	func needs_permission() -> bool:
		return needs

	func request_permission() -> void:
		requests += 1

	func open_settings() -> void:
		settings_opened += 1

	func schedule(id: int, delay_sec: int, title: String, body: String) -> void:
		scheduled.append({"id": id, "delay_sec": delay_sec, "title": title, "body": body})

	func cancel_all() -> void:
		cancels += 1
		scheduled.clear()

	func reply(granted: bool) -> void:
		if granted:
			enabled = true
			needs = false
		permission_result.emit(granted)


var UiS: Script
var _backup := ""
var _cfg_backup := ""
var _had_cfg := false
var _failed := false
var _gs: Node
var _rem: Node
var _hub: Node
var _menu: Node
var _stage: Node
var _fake: FakeNotify


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("reminders_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Pravi dodir prstom: pritisak i puštanje na istoj tački (kao telefon).
func _touch(pos: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = pos
	root.push_input(down, true)
	await _frames(2)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = pos
	root.push_input(up, true)
	await _frames(2)


func _pref(key: String) -> bool:
	return bool(UiS.load_settings().get(key, false))


func _reset_prefs() -> void:
	var s: Dictionary = UiS.load_settings()
	s[UiS.K_REMINDERS] = false
	s[UiS.K_REMINDERS_ASKED] = false
	s[UiS.K_REMINDERS_DENIED] = false
	UiS.save_settings(s)


func _open_field() -> void:
	_gs.set("meta_hub_pending_page", MetaHubPages.MAIN)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = current_scene
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_menu = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _menu.get_node("%SeasonStage")
	_gs.call("set_active_season", SEASON)
	_stage.call("show_season", SEASON, false)
	await _wait(0.4)
	_stage.call("open_season_field", SEASON, false)
	await _wait(1.5)


## Novi dan: poklon opet spreman. Uzmi ga pravim dodirom i zatvori prozor dugmetom (pravi dodir).
func _claim_and_close_gift(tag: String) -> bool:
	_gs.set("last_daily_chest_day", "")
	var gift: Control = _menu.get("gift_chest")
	if gift == null or not gift.is_visible_in_tree():
		_fail("%s: the Gift tile should be visible" % tag)
		return false
	_menu.call("_refresh_chest_card")
	await _frames(10)
	await _touch(gift.get_global_rect().get_center())
	await _wait(1.0)
	if not bool(_menu.call("is_gift_open")):
		_fail("%s: a tap on the ready chest should open the gift window" % tag)
		return false
	var modal: Control = _menu.get("reward_overlay")
	var ok_button: Control = _menu.get("_gift_button")
	if ok_button == null:
		_fail("%s: no button in the gift window" % tag)
		return false
	await _touch(ok_button.get_global_rect().get_center())
	await _wait(0.8)
	if bool(modal.call("is_open")):
		_fail("%s: the gift button should close the gift window" % tag)
		return false
	return true


func _run() -> void:
	UiS = load(UI_SETTINGS)
	_had_cfg = FileAccess.file_exists(UiS.SETTINGS_PATH)
	if _had_cfg:
		_cfg_backup = FileAccess.get_file_as_string(UiS.SETTINGS_PATH)
	_gs = root.get_node("GameState")
	_rem = root.get_node("Reminders")
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 1000)
	(_gs.get("daily_gift") as Object).call("reset")
	_reset_prefs()
	var today := "%04d-%02d-%02d" % [Time.get_date_dict_from_system().year, Time.get_date_dict_from_system().month,
		Time.get_date_dict_from_system().day]

	# 1 — desktop: nema plugina.
	if bool(_rem.call("has_backend")):
		_fail("desktop has no MeadowNotify plugin — Reminders must have no backend")
	await _open_field()
	var screen := await _open_settings()
	if screen != null and screen.find_child("ToggleRow_reminders", true, false) != null:
		_fail("no plugin: Settings must not show the Reminders row")
	await _close_settings(screen)
	if await _claim_and_close_gift("desktop"):
		await _frames(10)
		if bool(_rem.call("is_asking")):
			_fail("no plugin: the gift must not open the reminders question")

	# 2 — plugin, dan prvog pokretanja.
	_fake = FakeNotify.new()
	root.add_child(_fake)
	_rem.call("set_backend", _fake)
	_rem.set("first_day_source", func() -> String: return today)
	await _open_field()
	if await _claim_and_close_gift("first day"):
		await _frames(10)
		if bool(_rem.call("is_asking")):
			_fail("first-launch day: no reminders question")
		if _pref(UiS.K_REMINDERS_ASKED):
			_fail("first-launch day: the question is still owed for a later day")

	# 3 — kasniji dan: pitanje poslije poklona.
	_rem.set("first_day_source", func() -> String: return "2020-01-01")
	if await _claim_and_close_gift("later day"):
		await _wait(0.6)
		if not bool(_rem.call("is_asking")):
			_fail("later day: closing the gift should open 'Little reminders?'")
		else:
			await _part_question()

	# 5 — izlaz / povratak.
	_rem.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if _fake.scheduled.size() != 2:
		_fail("leaving with reminders on should schedule 2 (got %d)" % _fake.scheduled.size())
	else:
		var d0 := int(_fake.scheduled[0].delay_sec) / 86400
		if int(_fake.scheduled[0].delay_sec) <= 0 or int(_fake.scheduled[1].delay_sec) - int(_fake.scheduled[0].delay_sec) < 86400:
			_fail("the two reminders must land on different days (%s)" % str(_fake.scheduled))
		if d0 > 1:
			_fail("the first reminder is tomorrow (delay %d s)" % int(_fake.scheduled[0].delay_sec))
	_rem.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	if not _fake.scheduled.is_empty():
		_fail("coming back must drop scheduled reminders")

	# 6 — Settings.
	await _part_settings()

	# 7 — pitanje se ne ponavlja.
	if await _claim_and_close_gift("next gift"):
		await _frames(20)
		if bool(_rem.call("is_asking")):
			_fail("the reminders question is asked only once")

	_done()


func _part_question() -> void:
	var win := _rem.call("ask_window") as Control
	if not bool(_hub.call("is_notice_open")):
		_fail("guide lessons must wait while Pip asks about reminders")
	if str(win.get("title")) != str(_rem.get_script().ASK_TITLE):
		_fail("question title should be '%s'" % _rem.get_script().ASK_TITLE)
	for size in SIZES:
		root.size = size
		_gs.call("_apply_tall_screen")
		await _frames(12)
		_check_window(win, "%dx%d" % [size.x, size.y])
	root.size = SIZES[0]
	_gs.call("_apply_tall_screen")
	await _frames(12)
	# Dodir na footer iza prozora ne smije promijeniti stranicu huba (tap van prozora = „No thanks",
	# zato ga ovdje ne radimo — pokriva GUT).
	var page_before := int(_hub.call("current_page_index"))
	var yes := win.find_child("RemindersYes", true, false) as Control
	await _touch(yes.get_global_rect().get_center())
	await _frames(10)
	if int(_hub.call("current_page_index")) != page_before:
		_fail("a tap on the question must not reach the hub")
	if _fake.requests != 1:
		_fail("'Yes, please' should open Android's permission dialog (requests %d)" % _fake.requests)
	if not _pref(UiS.K_REMINDERS_ASKED):
		_fail("answering should remember that the game asked")
	_fake.reply(true)
	await _wait(0.6)
	if not _pref(UiS.K_REMINDERS) or not bool(_rem.call("is_on")):
		_fail("allowed in Android: reminders should be on")
	if bool(_rem.call("is_asking")):
		_fail("the question should close after the answer")
	if bool(_hub.call("is_notice_open")):
		_fail("guide lessons should run again after the question")


func _check_window(win: Control, tag: String) -> void:
	if win == null or not bool(win.call("is_open")) or not win.is_visible_in_tree():
		_fail("%s: question window should be visible" % tag)
		return
	var vis := root.get_visible_rect()
	var panel := (win.get("panel") as Control).get_global_rect()
	var plate := (win.get("plate") as Control).get_global_rect()
	if not vis.encloses(panel) or not vis.encloses(plate):
		_fail("%s: panel %s / plate %s must be on screen %s" % [tag, panel, plate, vis])
	var scrim := (win.get("scrim") as Control).get_global_rect()
	if not scrim.encloses(vis.grow(-1.0)):
		_fail("%s: scrim %s must cover the screen %s" % [tag, scrim, vis])
	var lab := win.find_child("RemindersAskText", true, false) as Label
	if lab == null or lab.text != str(_rem.get_script().ASK_BODY):
		_fail("%s: question text missing" % tag)
	elif lab.get_line_count() > 4:
		_fail("%s: question text must fit in 4 lines (%d)" % [tag, lab.get_line_count()])
	for n in ["RemindersYes", "RemindersNo"]:
		var b := win.find_child(n, true, false) as Control
		if b == null or not panel.encloses(b.get_global_rect()):
			_fail("%s: %s must sit inside the panel" % [tag, n])


func _open_settings() -> Node:
	(_hub.get_node(HEADER_GEAR) as Control).emit_signal("clicked")
	await _wait(0.8)
	return _hub.get_node_or_null("SettingsScreen")


func _close_settings(screen: Node) -> void:
	if screen != null and is_instance_valid(screen):
		screen.call("close")
	await _wait(0.8)


func _part_settings() -> void:
	var screen := await _open_settings()
	if screen == null:
		_fail("Settings should open")
		return
	var row := screen.find_child("ToggleRow_reminders", true, false) as Control
	if row == null:
		_fail("with the plugin, Settings should show the Reminders row")
		await _close_settings(screen)
		return
	if not bool((screen.get("values") as Dictionary).get(UiS.K_REMINDERS, false)):
		_fail("Settings: Reminders should show on")
	# Skrolaj red u vidno polje pa ga dirni prstom.
	var scroll := screen.find_child("ScrollBody", true, false) as ScrollContainer
	if scroll != null:
		scroll.ensure_control_visible(row)
	await _frames(6)
	var cancels := _fake.cancels
	await _touch(row.get_global_rect().get_center())
	await _wait(0.5)
	if _pref(UiS.K_REMINDERS) or bool((screen.get("values") as Dictionary).get(UiS.K_REMINDERS, true)):
		_fail("Settings: a tap should turn reminders off")
	if _fake.cancels <= cancels:
		_fail("Settings: off should drop scheduled reminders")
	await _touch(row.get_global_rect().get_center())
	await _wait(0.5)
	if not _pref(UiS.K_REMINDERS) or not bool((screen.get("values") as Dictionary).get(UiS.K_REMINDERS, false)):
		_fail("Settings: a second tap should turn reminders on (Android allows)")
	# Drugi prekidač ne smije vratiti stari pristanak (Reminders vodi svoje ključeve).
	screen.call("_on_toggle", "tap_to_move")
	screen.call("_on_toggle", "tap_to_move")
	if not _pref(UiS.K_REMINDERS):
		_fail("Settings: saving another toggle must keep reminders on")
	await _close_settings(screen)


func _done() -> void:
	if _fake != null:
		_rem.call("set_backend", null)
		_fake.queue_free()
	_rem.set("first_day_source", Callable())
	root.size = SIZES[0]
	if _had_cfg:
		var f := FileAccess.open(UiS.SETTINGS_PATH, FileAccess.WRITE)
		f.store_string(_cfg_backup)
		f.close()
	elif FileAccess.file_exists(UiS.SETTINGS_PATH):
		DirAccess.remove_absolute(UiS.SETTINGS_PATH)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("reminders_smoke FAILED")
		quit(1)
		return
	print("reminders_smoke OK")
	quit(0)
