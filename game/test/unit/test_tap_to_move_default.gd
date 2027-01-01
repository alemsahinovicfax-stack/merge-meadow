## Run tap (2026-12-29): „Tap to move" je po defaultu uključen. Migracija settings.cfg: bez zastavice
## `tap_to_move_chosen` (nov igrač ili settings.cfg iz builda 22–24, gdje `_save` snima cijeli rječnik)
## → uključeno; igrač koji ga je sam isključio u Settings (zastavica) ostaje isključen.
## Fajl je pravi ConfigFile u user:// (APPDATA testa), kroz UiSettings.load_settings / save_settings.
extends GutTest

const PATH := "user://test_tap_to_move_settings.cfg"


func before_each() -> void:
	_remove()


func after_each() -> void:
	_remove()


func _remove() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func _write(pairs: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for k in pairs:
		cfg.set_value("settings", k, pairs[k])
	assert_eq(cfg.save(PATH), OK, "test settings file written")


func test_default_is_on_and_not_a_choice() -> void:
	assert_true(bool(UiSettings.DEFAULTS[UiSettings.K_TAP]), "Tap to move is on by default")
	assert_false(bool(UiSettings.DEFAULTS[UiSettings.K_TAP_CHOSEN]), "the default is not the player's choice")


func test_new_player_without_settings_file_gets_tap_on() -> void:
	var v := UiSettings.load_settings(PATH)
	assert_true(bool(v[UiSettings.K_TAP]), "no settings.cfg → on")
	assert_false(bool(v[UiSettings.K_TAP_CHOSEN]))


func test_untouched_old_settings_file_turns_tap_on() -> void:
	# settings.cfg iz builda 22–24: igrač je mijenjao muziku, pa je _save snimio i tap_to_move = false.
	_write({"music": 40, "tap_to_move": false, "left_handed": true, "reduce_motion": true})
	var v := UiSettings.load_settings(PATH)
	assert_true(bool(v[UiSettings.K_TAP]), "untouched toggle → on, whatever the old file says")
	assert_false(bool(v[UiSettings.K_TAP_CHOSEN]))
	assert_eq(int(v["music"]), 40, "other settings load as before")
	assert_true(bool(v["left_handed"]))
	assert_true(bool(v["reduce_motion"]))


func test_untouched_flag_false_in_file_still_turns_tap_on() -> void:
	_write({"tap_to_move": false, "tap_to_move_chosen": false})
	assert_true(bool(UiSettings.load_settings(PATH)[UiSettings.K_TAP]))


func test_player_turned_off_stays_off() -> void:
	_write({"tap_to_move": false, "tap_to_move_chosen": true})
	assert_false(bool(UiSettings.load_settings(PATH)[UiSettings.K_TAP]), "player's off stays off")


func test_player_turned_on_stays_on() -> void:
	_write({"tap_to_move": true, "tap_to_move_chosen": true})
	assert_true(bool(UiSettings.load_settings(PATH)[UiSettings.K_TAP]))


func test_off_survives_save_and_load() -> void:
	# Isto što radi Settings: prekidač postavi zastavicu, _save snimi cijeli rječnik.
	var v := UiSettings.load_settings(PATH)
	v[UiSettings.K_TAP] = false
	v[UiSettings.K_TAP_CHOSEN] = true
	UiSettings.save_settings(v, PATH)
	var again := UiSettings.load_settings(PATH)
	assert_false(bool(again[UiSettings.K_TAP]), "off after a save and a fresh load")
	assert_true(bool(again[UiSettings.K_TAP_CHOSEN]))
	# Drugi snimač (Reminders) učita i snimi sve — izbor ostaje.
	UiSettings.save_settings(UiSettings.load_settings(PATH), PATH)
	assert_false(bool(UiSettings.load_settings(PATH)[UiSettings.K_TAP]), "a later full save keeps the choice")


func test_untouched_save_round_trip_stays_on() -> void:
	# Reminders / Settings snime rječnik prije nego igrač dira Tap to move → i dalje uključeno.
	UiSettings.save_settings(UiSettings.load_settings(PATH), PATH)
	assert_true(bool(UiSettings.load_settings(PATH)[UiSettings.K_TAP]))


func test_tap_to_move_of_cases() -> void:
	assert_true(UiSettings.tap_to_move_of({}), "empty → on")
	assert_true(UiSettings.tap_to_move_of({"tap_to_move": false}), "old value without the flag → on")
	assert_false(UiSettings.tap_to_move_of({"tap_to_move": false, "tap_to_move_chosen": true}))
	assert_true(UiSettings.tap_to_move_of({"tap_to_move": true, "tap_to_move_chosen": true}))


func test_game_state_starts_with_tap_on() -> void:
	# Nova instanca (van stabla, bez _ready): samo inicijalizatori varijabli. get_property_default_value
	# radi samo u editoru (tool skripte), headless vraća null.
	var gs: Node = (load("res://scripts/autoload/game_state.gd") as GDScript).new()
	var on := bool(gs.get("tap_to_move"))
	gs.free()
	assert_true(on, "GameState default matches the settings default")


func test_run_lessons_mention_tap_only_when_on() -> void:
	var c: Dictionary = (load("res://scripts/run/run_controller.gd") as GDScript).get_script_constant_map()
	assert_true(str(c["GUIDE_MOVE_TAP_TEXT"]).contains("tap"), "run_swipe text with tap on")
	assert_false(str(c["GUIDE_MOVE_TEXT"]).to_lower().contains("tap"), "run_swipe text with tap off")
	assert_true(str(c["GUIDE_DODGE_TAP_TEXT"]).contains("tap"), "run_obstacle text with tap on")
	assert_false(str(c["GUIDE_DODGE_TEXT"]).to_lower().contains("tap"), "run_obstacle text with tap off")
