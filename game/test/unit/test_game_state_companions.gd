## Characterizes GameState's companion behavior (extracted into Companions at
## plan-arhitektura-refaktor.md Stage 4.1). Since 2026-12-31 Pip is the only
## companion: always unlocked, always the runner, written to the save as "pip".
## The old-save migration test is in test_game_state_save_migration.gd.
extends "res://test/unit/game_state_test_base.gd"

var _active_before: String


func before_each() -> void:
	super.before_each()
	_active_before = _gs.companions.active_id


func after_each() -> void:
	_gs.companions.active_id = _active_before
	super.after_each()


func test_pip_is_always_unlocked() -> void:
	assert_true(_gs.is_companion_unlocked(_gs.COMPANION_PIP))


func test_unknown_companion_is_never_unlocked() -> void:
	assert_false(_gs.is_companion_unlocked("cat"), "only Pip exists")
	assert_false(_gs.is_companion_unlocked(""))


func test_get_active_companion_id_falls_back_to_pip() -> void:
	_gs.companions.active_id = "cat"
	assert_eq(_gs.get_active_companion_id(), _gs.COMPANION_PIP)


func test_save_dict_writes_pip_only() -> void:
	_gs.companions.active_id = "cat"
	assert_eq_deep(_gs.companions.to_save_dict(), {"active_companion_id": _gs.COMPANION_PIP})


func test_display_name_is_pip() -> void:
	assert_eq(_gs.get_companion_display_name(), "Pip")
