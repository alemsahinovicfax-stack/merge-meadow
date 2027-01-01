## Review N-47 (2026-12-31): dev skripta (`--script res://scripts/dev/…`) na pravom folderu savea ne
## piše ništa i ugasi se (izlaz 3); scratch APPDATA, GUT i igra pišu kao prije. Odluka u oba smjera +
## pisači stvarno stanu kad je zaštita uključena i pišu kad nije. Pravi krug (smoke na lažnom
## „pravom" profilu) je u greske-katalog #415.
extends "res://test/unit/game_state_test_base.gd"

const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
const UiSettingsScript := preload("res://scripts/visual/ui_settings.gd")

const PROFILE := "C:\\Users\\Owner"
const REAL := "C:/Users/Owner/AppData/Roaming/Godot/app_userdata/Merge Meadow"
const SCRATCH := "C:/Users/Owner/AppData/Local/Temp/mm_smoke_1/Godot/app_userdata/Merge Meadow"
const SMOKE := "res://scripts/dev/save_persistence_smoke.gd"
const SETTINGS := "user://settings.cfg"


func after_each() -> void:
	RealSaveGuard.set_for_tests(null)
	super.after_each()


func test_a_dev_script_on_the_real_folder_is_refused() -> void:
	var why := RealSaveGuard.refusal_for(SMOKE, REAL, PROFILE, "", "")
	assert_string_contains(why, "save_persistence_smoke")
	assert_string_contains(why, "MM_ALLOW_REAL_SAVE")
	assert_ne(RealSaveGuard.refusal_for("res://scripts\\dev/x_smoke.gd", REAL, PROFILE, "", ""), "",
			"backslashes are the same folder")
	assert_ne(RealSaveGuard.refusal_for(SMOKE, "/home/o/.local/share/godot/app_userdata/Merge Meadow", "",
			"/home/o", ""), "", "Linux / mac: under HOME")


func test_scratch_game_gut_and_the_switch_are_allowed() -> void:
	assert_eq(RealSaveGuard.refusal_for(SMOKE, SCRATCH, PROFILE, "", ""), "", "scratch APPDATA")
	assert_eq(RealSaveGuard.refusal_for("", REAL, PROFILE, "", ""), "", "the game itself (no --script)")
	assert_eq(RealSaveGuard.refusal_for("res://addons/gut/gut_cmdln.gd", REAL, PROFILE, "", ""), "",
			"GUT has its own guard (test/save_guard.gd)")
	assert_eq(RealSaveGuard.refusal_for(SMOKE, REAL, PROFILE, "", "1"), "", "MM_ALLOW_REAL_SAVE=1 on purpose")
	assert_ne(RealSaveGuard.refusal_for(SMOKE, REAL, PROFILE, "", "0"), "", "only 1 opens it")


## Rano u startu (glavna petlja još bez skripte) odluka ide iz komandne linije; relativna putanja je ista.
func test_the_command_line_names_the_script() -> void:
	assert_eq(RealSaveGuard.script_arg(PackedStringArray(["--headless", "-s", SMOKE, "--", "x"])), SMOKE)
	assert_eq(RealSaveGuard.script_arg(PackedStringArray(["--script", "scripts/dev/a_smoke.gd"])),
			"scripts/dev/a_smoke.gd")
	assert_eq(RealSaveGuard.script_arg(PackedStringArray(["--headless", "-s"])), "", "no path after -s")
	assert_eq(RealSaveGuard.script_arg(PackedStringArray(["--path", "game"])), "", "the game itself")
	assert_true(RealSaveGuard.is_dev_script("scripts/dev/a_smoke.gd"))
	assert_false(RealSaveGuard.is_dev_script("res://scripts/devtools/x.gd"))


func test_this_run_writes() -> void:
	assert_eq(RealSaveGuard.main_script_path(), "res://addons/gut/gut_cmdln.gd")
	assert_false(RealSaveGuard.writes_blocked(), "GUT on a scratch APPDATA writes as before")


## Isto pravilo kao GUT-ova zaštita (#304): jedno mjesto u igri.
func test_gut_guard_uses_the_same_rule() -> void:
	for dir in [REAL, SCRATCH, REAL + "/", "C:/Users/Owner/AppData/RoamingCopy/x"]:
		assert_eq(SaveGuard.is_real_user_dir(dir, PROFILE, ""), RealSaveGuard.is_real_user_dir(dir, PROFILE, ""), dir)


## Kad je zaštita uključena, save i settings stoje; kad nije, pišu (oba smjera na istom fajlu).
func test_writers_stop_when_blocked_and_write_when_not() -> void:
	_gs.wallet_coins = 111
	_gs.save_player_save()
	var before := FileAccess.get_file_as_string(PLAYER_SAVE_PATH)
	assert_string_contains(before, "\"wallet_coins\":111")
	var settings_before := FileAccess.get_file_as_string(SETTINGS) if FileAccess.file_exists(SETTINGS) else ""
	var values: Dictionary = UiSettingsScript.load_settings()

	RealSaveGuard.set_for_tests(true)
	_gs.wallet_coins = 222
	_gs.save_player_save()
	assert_eq(FileAccess.get_file_as_string(PLAYER_SAVE_PATH), before, "blocked: the save file is untouched")
	var changed := values.duplicate()
	changed["reduce_motion"] = not bool(values.get("reduce_motion", false))
	UiSettingsScript.save_settings(changed)
	var settings_now := FileAccess.get_file_as_string(SETTINGS) if FileAccess.file_exists(SETTINGS) else ""
	assert_eq(settings_now, settings_before, "blocked: settings (reduce_motion) untouched")

	RealSaveGuard.set_for_tests(false)
	_gs.save_player_save()
	assert_string_contains(FileAccess.get_file_as_string(PLAYER_SAVE_PATH), "\"wallet_coins\":222",
			"not blocked: the save is written")
	UiSettingsScript.save_settings(changed)
	assert_ne(FileAccess.get_file_as_string(SETTINGS), settings_before, "not blocked: settings are written")
	UiSettingsScript.save_settings(values)
