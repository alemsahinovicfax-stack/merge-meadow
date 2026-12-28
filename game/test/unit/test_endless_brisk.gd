## Build 24 #18 (B14): Endless Calm / Brisk. Uz rekord sezone ≥ 4:00 dugme Endless nudi
## „Start: Calm · Brisk" (zapamćeno po sezoni, Calm default). Brisk kreće od sata i težine 2:00,
## plijen isti, rekord zajednički; polje broji stvarno odigrano vrijeme. Run i modal (pravi dodir):
## endless_start_choice_smoke.
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"
const BONUS := preload("res://scripts/run/run_bonus.gd")


func before_each() -> void:
	super.before_each()
	_gs.tutorial_complete = true
	_gs.set_active_season(SID)
	_gs.level_path_domain.reset()
	_gs.endless_brisk_seasons = {}


func after_each() -> void:
	super.after_each()
	_gs.run_is_endless = false
	_gs.endless_start_sec = 0.0
	_gs.load_player_save()


func test_old_difficulty_enum_is_gone() -> void:
	var src := (_gs.get_script() as GDScript).source_code
	assert_false(src.contains("enum EndlessDifficulty"), "EASY / NORMAL / HARD enum deleted")
	assert_false("endless_difficulty" in _gs, "no legacy var")
	assert_false(JSON.parse_string(_gs._build_save_text()).has("endless_difficulty"), "not saved any more")


func test_brisk_needs_a_four_minute_record() -> void:
	assert_eq(_gs.ENDLESS_BRISK_UNLOCK_SEC, 240.0)
	assert_false(_gs.is_endless_brisk_open(SID), "no record")
	_gs.level_path_domain.record_endless(SID, 239.0)
	assert_false(_gs.is_endless_brisk_open(SID), "3:59 is not enough")
	_gs.begin_endless_run(true)
	assert_eq(_gs.run_start_clock(), 0.0, "Brisk asked without the record → Calm")
	_gs.level_path_domain.record_endless(SID, 240.0)
	assert_true(_gs.is_endless_brisk_open(SID), "4:00 opens Brisk")
	assert_false(_gs.is_endless_brisk_open("frost_orchard"), "per season")


func test_brisk_starts_at_two_minutes() -> void:
	_gs.level_path_domain.record_endless(SID, 300.0)
	_gs.begin_endless_run(true)
	assert_true(_gs.is_endless_mode())
	assert_eq(_gs.run_start_clock(), 120.0, "clock starts at 2:00")
	var calm: Variant = RunLevelLibrary.get_endless_config_at(0.0)
	var brisk: Variant = RunLevelLibrary.get_endless_config_at(_gs.run_start_clock())
	assert_eq(RunLevelLibrary.endless_tier(120.0), 12, "Pace starts where 2:00 is")
	assert_gt(float(brisk.scroll_speed_mult), float(calm.scroll_speed_mult), "Brisk starts faster")
	_gs.begin_fresh_run()
	assert_eq(_gs.run_start_clock(), 120.0, "Retry keeps Brisk")
	_gs.begin_endless_run(false)
	assert_eq(_gs.run_start_clock(), 0.0, "Calm starts at 0:00")
	_gs.begin_endless_run(true)
	_gs.begin_campaign_run()
	assert_eq(_gs.run_start_clock(), 0.0, "a level always starts at 0:00")
	assert_eq(_gs.endless_start_sec, 0.0)


func test_field_counts_real_play_time() -> void:
	_gs.level_path_domain.record_endless(SID, 300.0)
	_gs.begin_endless_run(true)
	var field0: int = _gs.field_harvest.runs_total
	_gs.finish_run({}, 2, true, 210.0, 0)
	assert_eq(_gs.field_harvest.runs_total, field0, "Brisk 2:00 → 3:30 is 90 s: no field step")
	assert_almost_eq(_gs.last_endless_sec, 210.0, 0.001, "the clock is the score")
	_gs.begin_fresh_run()
	_gs.finish_run({}, 2, true, 240.0, 0)
	assert_eq(_gs.field_harvest.runs_total, field0 + 1, "2:00 → 4:00 is 120 s: counts")
	_gs.begin_endless_run(false)
	_gs.finish_run({}, 2, true, 130.0, 0)
	assert_eq(_gs.field_harvest.runs_total, field0 + 2, "Calm 0:00 → 2:10 counts as before")


func test_record_is_shared() -> void:
	_gs.level_path_domain.record_endless(SID, 250.0)
	_gs.begin_endless_run(true)
	_gs.finish_run({}, 2, true, 330.0, 0)
	assert_true(_gs.last_endless_new_best, "a Brisk run beats the Calm record")
	assert_almost_eq(_gs.endless_best_sec(SID), 330.0, 0.001)


func test_choice_is_remembered_per_season_and_saved() -> void:
	_gs.level_path_domain.record_endless(SID, 300.0)
	assert_false(_gs.endless_brisk_chosen(SID), "Calm is the default")
	_gs.set_endless_brisk_choice(SID, true)
	assert_true(_gs.endless_brisk_chosen(SID))
	assert_false(_gs.endless_brisk_chosen("frost_orchard"), "other season keeps Calm")
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_eq(data.get("endless_brisk_seasons", {}), {SID: true})
	_gs.endless_brisk_seasons = {}
	_gs._apply_save_dict(data)
	assert_true(_gs.endless_brisk_chosen(SID), "loaded from the save")
	_gs.set_endless_brisk_choice(SID, false)
	assert_false(_gs.endless_brisk_chosen(SID))
	assert_false(_gs.endless_brisk_seasons.has(SID), "Calm leaves no key")
	_gs.set_endless_brisk_choice(SID, true)
	_gs.level_path_domain.reset()
	assert_false(_gs.endless_brisk_chosen(SID), "without the record the choice is not offered")


func test_bad_save_values_are_ignored() -> void:
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	data["endless_brisk_seasons"] = {SID: false, "x": 1, "y": "yes", "z": true}
	data["endless_difficulty"] = 2
	_gs._apply_save_dict(data)
	assert_eq(_gs.endless_brisk_seasons, {"z": true}, "only true booleans stay; old difficulty ignored")
	data["endless_brisk_seasons"] = [1, 2]
	_gs._apply_save_dict(data)
	assert_eq(_gs.endless_brisk_seasons, {}, "wrong type → empty")


func test_golden_bush_keeps_the_calm_rhythm() -> void:
	var calm: Variant = BONUS.GoldenPlan.new()
	calm.start_endless()
	assert_eq(calm.next_at, 45.0, "Calm: first golden bush at 0:45")
	var brisk: Variant = BONUS.GoldenPlan.new()
	brisk.start_endless(120.0)
	assert_eq(brisk.next_at, 165.0, "Brisk: 45 s after the 2:00 start")
	brisk.spawned(165.0)
	assert_eq(brisk.next_at, 225.0, "then every 60 s")
