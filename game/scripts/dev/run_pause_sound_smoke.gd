extends SceneTree

## Build 22 (izmjena 2): pauza u runu → „Sound" — iste kontrole kao Settings → Sound.
## Sve kroz PRAVE InputEventScreenTouch (pauza, dugme, slider, mute, X):
##  1. tap na pauzu → meni pauze ima Keep running · Quit to Camp · Sound (dodir ≥ 120 px);
##  2. Sound → ekran samo sa sekcijom Sound (Music, Sound effects, Vibration), bez Gameplay / verzije;
##  3. tap na slider Music mijenja glasnoću busa odmah; mute Sound effects utiša SFX bus;
##  4. Back zatvara SAMO zvuk — run ostaje na pauzi, meni otvoren; vrijednosti su u settings.cfg;
##  5. ponovo Sound, pa X (na mjestu pauze) → nazad na pauzu;
##  6. Back na pauzi (bez zvuka) → Keep running (odbrojavanje), kao ranije.
##   godot --headless --path game -s res://scripts/dev/run_pause_sound_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const UI_SETTINGS := "res://scripts/visual/ui_settings.gd"
const STATE_PAUSED := 2
const STATE_COUNTDOWN := 3

var UiS: GDScript
var _backup := ""
var _cfg_backup := ""
var _had_cfg := false
var _failed := false
var _run: Node


func _initialize() -> void:
	call_deferred("_main")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_pause_sound_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


## Tap prstom u centar kontrole (globalno s canvas transformom — PopupRoot je skaliran).
func _tap(c: Control, fx: float = 0.5) -> void:
	var p := c.get_global_transform_with_canvas() * Vector2(c.size.x * fx, c.size.y * 0.5)
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(3)


func _back() -> void:
	# Android Back stiže kao notifikacija svim čvorovima.
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)


func _sound_screen() -> Node:
	return _run.find_child("SoundSettings", true, false)


func _main() -> void:
	UiS = load(UI_SETTINGS)
	_backup = CampSmokeUtil.backup_save()
	_had_cfg = FileAccess.file_exists(UiS.SETTINGS_PATH)
	if _had_cfg:
		_cfg_backup = FileAccess.get_file_as_string(UiS.SETTINGS_PATH)
	var defaults: Dictionary = (UiS.DEFAULTS as Dictionary).duplicate()
	UiS.save_settings(defaults)
	UiS.apply(defaults)
	var gs := root.get_node("GameState")
	gs.set("tutorial_complete", true)
	gs.set("skip_debug_season_unlock", true)
	gs.call("begin_campaign_run")
	if change_scene_to_file(RUN_SCENE) != OK:
		_fail("run scene did not load")
		return _finish()
	for _i in 120:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == RUN_SCENE and current_scene.is_node_ready():
			break
	_run = current_scene
	await _wait(1.2)

	# 1. Pauza pravim dodirom → tri dugmeta.
	var pause_btn := _run.get("pause_button") as Control
	await _tap(pause_btn)
	await _wait(0.4)
	if int(_run.get("_state")) != STATE_PAUSED:
		_fail("tap on pause did not pause (state %d)" % int(_run.get("_state")))
		return _finish()
	var col := _run.find_child("ModalButtons", true, false) as Control
	var sound_btn := _run.get("sound_button") as Control
	if col == null or sound_btn == null or sound_btn.get_parent() != col:
		_fail("pause menu should hold the Sound button")
		return _finish()
	var names: Array = col.get_children().map(func(n: Node) -> String: return str(n.name))
	if names != ["KeepButton", "QuitButton", "SoundButton"]:
		_fail("pause buttons should be Keep running · Quit to Camp · Sound, got %s" % str(names))
	if sound_btn.size.y < 120.0 or not sound_btn.is_visible_in_tree():
		_fail("Sound button must be visible with a ≥ 120 px touch height (%.0f)" % sound_btn.size.y)

	# 2. Sound → samo sekcija Sound.
	await _tap(sound_btn)
	await _wait(0.5)
	var screen := _sound_screen()
	if screen == null or not bool(screen.call("is_showing")):
		_fail("Sound did not open the sound screen")
		return _finish()
	for want in ["SliderRow_music", "SliderRow_sfx", "ToggleRow_vibration", "CloseButton"]:
		if screen.find_child(want, true, false) == null:
			_fail("sound screen is missing %s" % want)
	for not_want in ["ToggleRow_reduce_motion", "ToggleRow_tap_to_move", "VersionRow", "CreditsPage"]:
		if screen.find_child(not_want, true, false) != null:
			_fail("sound screen should not have %s" % not_want)
	if int(_run.get("_state")) != STATE_PAUSED:
		_fail("opening Sound must keep the run paused")

	# 3. Slider Music pravim tapom na 30 %; mute Sound effects.
	var music_row := screen.find_child("SliderRow_music", true, false) as Control
	var slider := music_row.find_child("Slider", true, false) as Control
	await _tap(slider, 0.3)
	var music := int((screen.get("values") as Dictionary)["music"])
	if music < 15 or music > 40:
		_fail("tap at 30%% of Music should set ~25, got %d" % music)
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0 and absf(AudioServer.get_bus_volume_db(bus) - float(UiS.volume_db(music, false))) > 0.1:
		_fail("Music bus volume should follow the slider (%.1f dB)" % AudioServer.get_bus_volume_db(bus))
	var sfx_row := screen.find_child("SliderRow_sfx", true, false) as Control
	await _tap(sfx_row.find_child("MuteButton", true, false) as Control)
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if sfx_bus >= 0 and not AudioServer.is_bus_mute(sfx_bus):
		_fail("mute on Sound effects should mute the SFX bus")

	# 4. Back zatvara samo zvuk.
	await _back()
	await _wait(0.6)
	if _sound_screen() != null and bool(_sound_screen().call("is_showing")):
		_fail("Back should close the sound screen")
	if int(_run.get("_state")) != STATE_PAUSED:
		_fail("Back on the sound screen must not resume the run (state %d)" % int(_run.get("_state")))
	var overlay := _run.get("pause_overlay") as Node
	if not bool(overlay.call("is_open")):
		_fail("pause menu should still be open after closing Sound")
	var saved: Dictionary = UiS.load_settings()
	if int(saved["music"]) != music or not bool(saved["sfx_mute"]):
		_fail("sound changes should be saved to settings.cfg, got %s" % str(saved))

	# 5. Ponovo Sound, pa X.
	await _tap(sound_btn)
	await _wait(0.5)
	screen = _sound_screen()
	if screen == null:
		_fail("Sound should open a second time")
		return _finish()
	await _tap(screen.find_child("CloseButton", true, false) as Control)
	await _wait(0.6)
	if _sound_screen() != null and bool(_sound_screen().call("is_showing")):
		_fail("X should close the sound screen")
	if int(_run.get("_state")) != STATE_PAUSED:
		_fail("X on the sound screen must not resume the run")

	# 6. Back na pauzi → Keep running.
	await _back()
	if int(_run.get("_state")) != STATE_COUNTDOWN:
		_fail("Back on the pause menu should keep running (countdown), state %d" % int(_run.get("_state")))
	_finish()


func _finish() -> void:
	if _had_cfg:
		var f := FileAccess.open(UiS.SETTINGS_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(_cfg_backup)
			f.close()
	elif FileAccess.file_exists(UiS.SETTINGS_PATH):
		DirAccess.remove_absolute(UiS.SETTINGS_PATH)
	UiS.apply(UiS.load_settings())
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("run_pause_sound_smoke OK")
	quit(0)
