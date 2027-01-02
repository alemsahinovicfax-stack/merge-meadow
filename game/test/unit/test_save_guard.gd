## #304 — GUT ne smije pisati pravi save: odluka „pravi folder ili scratch” (test/save_guard.gd)
## i to da GameState testovi na pravom folderu stanu.
extends GutTest

const SaveGuard := preload("res://test/save_guard.gd")
const BASE := preload("res://test/unit/game_state_test_base.gd")

const PROFILE := "C:\\Users\\Owner"
const REAL := "C:/Users/Owner/AppData/Roaming/Godot/app_userdata/Merge Meadow"


func test_real_windows_folder_is_refused() -> void:
	assert_true(SaveGuard.is_real_user_dir(REAL, PROFILE, ""))
	assert_true(SaveGuard.is_real_user_dir(
			"c:\\users\\owner\\appdata\\roaming\\Godot\\app_userdata\\Merge Meadow\\", PROFILE, ""),
			"case, backslashes and a trailing slash are the same folder")
	assert_true(SaveGuard.is_real_user_dir("C:/Users/Owner/AppData/Roaming", PROFILE + "\\", ""))


func test_scratch_folders_are_allowed() -> void:
	assert_false(SaveGuard.is_real_user_dir(
			"C:/Users/Owner/AppData/Local/Temp/mm_gut_appdata_1a2b/Godot/app_userdata/Merge Meadow",
			PROFILE, ""))
	assert_false(SaveGuard.is_real_user_dir("D:/scratch/Godot/app_userdata/Merge Meadow", PROFILE, ""))
	assert_false(SaveGuard.is_real_user_dir(
			"C:/Users/Owner/AppData/RoamingCopy/Godot/app_userdata/Merge Meadow", PROFILE, ""),
			"a folder that only starts with the same letters is not the real one")


func test_without_userprofile_home_decides() -> void:
	assert_true(SaveGuard.is_real_user_dir(
			"/home/owner/.local/share/godot/app_userdata/Merge Meadow", "", "/home/owner"))
	assert_false(SaveGuard.is_real_user_dir(
			"/tmp/mm/godot/app_userdata/Merge Meadow", "", "/home/owner"))
	assert_true(SaveGuard.is_real_user_dir("/tmp/mm", "", ""), "unknown = refuse")


## Ovaj krug sam: GUT ide na scratch APPDATA (inače bi ga hook prekinuo prije ovog testa).
func test_this_run_is_on_a_scratch_folder() -> void:
	assert_eq(SaveGuard.refusal(), "", "user:// = %s" % OS.get_user_data_dir())


func test_game_state_tests_run_only_off_the_real_folder() -> void:
	var t: Node = BASE.new()
	var skip: Variant = t.should_skip_script()
	t.free()
	assert_eq(typeof(skip), TYPE_BOOL, "an empty String would make GUT skip every GameState test")
	assert_false(bool(skip))
