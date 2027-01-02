extends SceneTree

## design_handoff_settings_fixes · D — Settings u pravom hubu (headless):
##  1. zupčanik otvara SettingsScreen; X stoji tačno na mjestu zupčanika;
##  2. sekcije Sound / Gameplay / Purchases / Privacy & help (+ Developer u debug buildu) —
##     Purchases samo s kupovinama pravim novcem (v1 bez njih: MonetizationConfig.IAP_ENABLED = false);
##  3. slider Music 30 → bus „Music" = linear_to_db(0,3); mute → bus utišan; unmute vraća 30;
##  4. toggle Reduce motion / Vibration mijenja GameState odmah;
##  5. Restore purchases (stub) završi u DONE ili NONE, ne ostaje BUSY (samo s kupovinama);
##  6. zatvaranje sprema user://settings.cfg; Back (ui_cancel) zatvara; Credits → X vraća;
##  7. build 21 · g3: red „Rate Merge Meadow" (iznad Credits) otvara Play — kroz link_opener,
##     bez pravog preglednika: van Androida odmah web stranica.
## Postavke se vraćaju na kraju (fajl settings.cfg i stanje GameState).

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const HEADER_GEAR := "RootVBox/TopBar/Panel/HBox/SettingsButton"
## Bez statičke reference: UiSettings u funkcijama koristi autoload GameState, a -s skripta se
## kompajlira prije autoloada.
const UI_SETTINGS := "res://scripts/visual/ui_settings.gd"

var UiS: Script

var _backup := ""
var _cfg_backup := ""
var _had_cfg := false
var _fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("settings_screen_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _restore() -> void:
	if _had_cfg:
		var f := FileAccess.open(UiS.SETTINGS_PATH, FileAccess.WRITE)
		f.store_string(_cfg_backup)
		f.close()
	elif FileAccess.file_exists(UiS.SETTINGS_PATH):
		DirAccess.remove_absolute(UiS.SETTINGS_PATH)
	UiS.apply(UiS.load_settings())
	CampSmokeUtil.restore_save(self, _backup)


func _open(hub: Node) -> Node:
	(hub.get_node(HEADER_GEAR) as Control).emit_signal("clicked")
	await _settings_still(hub)
	return hub.get_node_or_null("SettingsScreen")


func _run() -> void:
	UiS = load(UI_SETTINGS)
	_backup = CampSmokeUtil.backup_save()
	_had_cfg = FileAccess.file_exists(UiS.SETTINGS_PATH)
	if _had_cfg:
		_cfg_backup = FileAccess.get_file_as_string(UiS.SETTINGS_PATH)
		# Default-provjere (Tap to move) traže čist settings.cfg; original se vraća na kraju.
		DirAccess.remove_absolute(UiS.SETTINGS_PATH)
		UiS.apply(UiS.load_settings())
	var gs := get_root().get_node("GameState")
	gs.set("tutorial_complete", true)
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	get_root().add_child(hub)
	await _frames(30)
	var gear := hub.get_node(HEADER_GEAR) as Control
	var screen := await _open(hub)
	if screen == null:
		_fail("gear did not open SettingsScreen")
		_finish()
		return
	var close := screen.find_child("CloseButton", true, false) as Control
	if close == null or close.get_global_rect().position.distance_to(gear.get_global_rect().position) > 2.0:
		_fail("X is not where the gear is")
	var iap := MonetizationConfig.iap_enabled()
	for sec in ["Section_Sound", "Section_Gameplay", "Section_Purchases", "Section_Privacyhelp"]:
		if sec == "Section_Purchases" and not iap:
			if screen.find_child(sec, true, false) != null:
				_fail("v1 without purchases must not build %s" % sec)
			continue
		if screen.find_child(sec, true, false) == null:
			_fail("missing %s" % sec)
	var dev := screen.find_child("Section_Developer", true, false)
	if (dev != null) != OS.is_debug_build():
		_fail("Developer section must exist only in a debug build")

	# Slider + mute → bus
	screen.call("_on_slider", 30, "music")
	var bus := AudioServer.get_bus_index("Music")
	if bus < 0:
		_fail("no Music bus")
	elif not is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.09)):
		# kvadratna kriva slidera: 30 → 0,3² amplitude (≈ −20,9 dB)
		_fail("Music bus %.2f dB, expected %.2f" % [AudioServer.get_bus_volume_db(bus), linear_to_db(0.09)])
	screen.call("_on_mute", "music")
	if bus >= 0 and not AudioServer.is_bus_mute(bus):
		_fail("mute did not mute the Music bus")
	screen.call("_on_mute", "music")
	if int((screen.get("values") as Dictionary)["music"]) != 30 or (bus >= 0 and AudioServer.is_bus_mute(bus)):
		_fail("unmute should bring back 30")
	if AudioServer.get_bus_index("SFX") < 0:
		_fail("no SFX bus")

	# Toggles
	var rm := bool(gs.get("reduce_motion"))
	screen.call("_on_toggle", "reduce_motion")
	if bool(gs.get("reduce_motion")) == rm:
		_fail("Reduce motion toggle did not reach GameState")
	screen.call("_on_toggle", "reduce_motion")
	var vib := bool(gs.get("vibration_enabled"))
	screen.call("_on_toggle", "vibration")
	if bool(gs.get("vibration_enabled")) == vib:
		_fail("Vibration toggle did not reach GameState")
	# Build 22 (izmjena 4) / run tap (2026-12-29): Tap to move — red u Gameplay, po defaultu UKLJUČEN;
	# prekidač ga gasi, stiže u GameState i bilježi igračev izbor (tap_to_move_chosen).
	if screen.find_child("ToggleRow_tap_to_move", true, false) == null:
		_fail("Gameplay should have the Tap to move row")
	var vals := screen.get("values") as Dictionary
	if not bool(gs.get("tap_to_move")) or not bool(vals.get("tap_to_move", false)):
		_fail("Tap to move must be on by default")
	if bool(vals.get("tap_to_move_chosen", true)):
		_fail("the default must not count as the player's choice")
	screen.call("_on_toggle", "tap_to_move")
	if bool(gs.get("tap_to_move")):
		_fail("Tap to move toggle did not reach GameState")
	if not bool(vals.get("tap_to_move_chosen", false)):
		_fail("turning Tap to move off should mark the player's choice")

	# Restore (stub) — samo kad postoji (kupovine pravim novcem uključene)
	if iap:
		screen.call("_on_restore")
		await _frames(10)
		var state := int(screen.get("_restore_state"))
		if state != UiS.Restore.DONE and state != UiS.Restore.NONE:
			_fail("restore ended in state %d" % state)

	# 7 — Rate (g3)
	var opened: Array = []
	screen.set("link_opener", func(uri: String) -> int:
		opened.append(uri)
		return OK)
	var rate := screen.find_child("LinkRow_Rate", true, false) as Control
	var credits_row := screen.find_child("LinkRow_Credits", true, false) as Control
	if rate == null:
		_fail("g3: no Rate Merge Meadow row")
	else:
		if credits_row != null and rate.get_index() >= credits_row.get_index():
			_fail("g3: Rate row should sit above Credits")
		rate.emit_signal("tapped")
		await _frames(1)
		if opened != [UiS.RATE_WEB]:
			_fail("g3: Rate opened %s, want the Play web page off Android" % str(opened))
	# Politika ide kroz isti opener (test nikad ne otvara pravi preglednik).
	opened.clear()
	var policy := screen.find_child("LinkRow_PrivacyPolicy", true, false) as Control
	if policy != null:
		policy.emit_signal("tapped")
		await _frames(1)
		if opened != [UiS.PRIVACY_URL]:
			_fail("privacy policy row opened %s" % str(opened))

	# Credits ↔ Settings, pa X zatvara i sprema
	screen.call("_show_credits", true)
	await _frames(2)
	close.emit_signal("clicked")
	await _frames(2)
	if (screen.get_node("CreditsPage") as Control).visible:
		_fail("X on Credits should go back to Settings")
	close.emit_signal("clicked")
	await _settings_gone(screen)
	if is_instance_valid(screen) and screen.visible:
		_fail("X did not close Settings")
	var saved: Dictionary = UiS.load_settings()
	if int(saved["music"]) != 30 or bool(saved["vibration"]) == vib or bool(saved.get("tap_to_move", true)):
		_fail("settings.cfg not saved on close: %s" % str(saved))
	# Run tap: igrač ga je isključio → poslije snimanja i novog učitavanja ostaje isključen.
	if not bool(saved.get("tap_to_move_chosen", false)):
		_fail("settings.cfg should keep the Tap to move choice: %s" % str(saved))

	# Back (ui_cancel) zatvara
	screen = await _open(hub)
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _settings_gone(screen)
	if is_instance_valid(screen) and screen.visible:
		_fail("Back did not close Settings")
	_finish()


func _finish() -> void:
	_restore()
	if _fails == 0:
		print("settings_screen_smoke OK")
	quit(_fails)

## Stanje, ne vrijeme (#115): Settings je stao — ulazni tween (0,24 s) je gotov. „0,6 s pa
## provjeri" je pucalo kad jedan spor frejm pređe i kraj tweena i tajmer.
func _settings_still(hub: Node) -> Node:
	var found: Array = [null]
	await SmokeWait.until(func() -> bool:
		var s := hub.get_node_or_null("SettingsScreen") as Control
		found[0] = s
		if s == null or not s.visible:
			return false
		var tw: Variant = s.get("_tween")
		var moving := tw is Tween and (tw as Tween).is_valid() and (tw as Tween).is_running()
		return not moving and is_equal_approx(s.position.y, 0.0) and s.modulate.a >= 0.999, 10.0)
	return found[0]


## Settings je zatvoren (izlazni tween 0,2 s pa callback).
func _settings_gone(screen: Node) -> void:
	await SmokeWait.until(func() -> bool:
		return not is_instance_valid(screen) or not (screen as Control).visible, 5.0)
