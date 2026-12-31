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


func _fixed_daily_goals(spec: Array) -> void:
	_gs.ensure_daily_goals()
	_gs.daily_goals.goals.clear()
	for e in spec:
		_gs.daily_goals.goals.append({"k": str(e[0]), "t": int(e[1]), "p": 0, "c": false})


## Review N-12: Brisk kreće od sata 2:00 — Quit poslije 5 s nije „Last 2 min in one Endless run"
## (+20 coina i dio bonusa +40). Dnevni cilj broji stvarno odigrano vrijeme, kao polje.
func test_daily_endless_goal_counts_real_play_time() -> void:
	var before: Variant = JSON.parse_string(_gs._build_save_text())
	_fixed_daily_goals([["endless", 1], ["run_seeds", 999], ["merge", 999]])
	_gs.level_path_domain.record_endless(SID, 300.0)
	_gs.begin_endless_run(true)
	_gs.finish_run({}, 0, true, 125.0, 0, true)
	assert_eq(int(_gs.daily_goals.goals[0].p), 0, "Brisk 2:00 → 2:05 (Quit) is 5 s of play")
	_gs.begin_endless_run(true)
	_gs.finish_run({}, 0, true, 239.0, 0)
	assert_eq(int(_gs.daily_goals.goals[0].p), 0, "2:00 → 3:59 is 119 s")
	_gs.begin_endless_run(true)
	_gs.finish_run({}, 0, true, 240.0, 0)
	assert_eq(int(_gs.daily_goals.goals[0].p), 1, "2:00 → 4:00 is 2 min of play")
	_gs._apply_save_dict(before)


## Review N-12 (odluka koordinatora 2026-12-29): jednokratni Endless ciljevi (B15) idu po stvarno
## odigranom vremenu — Goal 5:00 (400 coina) tek poslije 5:00 igre i u Brisku, ne poslije 3:00.
## Rekord ostaje po satu, pa ni rekord Brisk runa ne smije kasnije platiti cilj preko starog
## „rekord iz vremena prije ciljeva" puta.
func test_one_time_goals_count_real_play_time() -> void:
	_gs.begin_endless_run(false)
	_gs.finish_run({}, 0, true, 250.0, 0)
	assert_eq(_gs.level_path_domain.endless_goals_of(SID), [60, 120, 180, 240] as Array[int])
	assert_true(_gs.is_endless_brisk_open(SID))
	_gs.begin_endless_run(true)
	_gs.finish_run({}, 0, true, 310.0, 0)
	assert_eq(_gs.last_endless_goals, [] as Array[int], "Brisk 2:00 → 5:10 is 3:10 of play: no Goal 5:00")
	assert_eq(_gs.last_endless_goal_coins, 0)
	assert_almost_eq(_gs.endless_best_sec(SID), 310.0, 0.001, "the record still goes by the clock")
	_gs.begin_endless_run(false)
	_gs.finish_run({}, 0, true, 30.0, 0)
	assert_eq(_gs.last_endless_goals, [] as Array[int], "the Brisk clock record pays no goal later")
	_gs.begin_endless_run(true)
	_gs.finish_run({}, 0, true, 419.0, 0)
	assert_eq(_gs.last_endless_goals, [] as Array[int], "4:59 of play")
	_gs.begin_endless_run(true)
	var w0: int = _gs.wallet_coins
	_gs.finish_run({}, 0, true, 420.0, 0)
	assert_eq(_gs.last_endless_goals, [300] as Array[int], "2:00 → 7:00 is 5:00 of play")
	assert_eq(_gs.last_endless_goal_coins, 400)
	assert_eq(_gs.wallet_coins - w0, 400 + int(_gs.last_run_coins))


## Rekord iz starog savea (prije Briska sat = odigrano) i dalje plati ciljeve na sljedećem runu,
## i kad je taj run Brisk; najduže odigrano se snima.
func test_old_record_still_pays_goals_and_played_best_is_saved() -> void:
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	data["season_endless_best"] = {SID: 330.0}
	data.erase("season_endless_goals")
	data.erase("season_endless_played")
	_gs._apply_save_dict(data)
	_gs.begin_endless_run(true)
	_gs.finish_run({}, 0, true, 130.0, 0)
	assert_eq(_gs.last_endless_goals, [60, 120, 180, 240, 300] as Array[int], "old 5:30 record was real play")
	var saved: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_almost_eq(float((saved.get("season_endless_played", {}) as Dictionary).get(SID, -1.0)), 330.0, 0.001)
	saved["season_endless_played"] = {SID: 100.0, "bad": "x"}
	saved["season_endless_goals"] = {}
	_gs._apply_save_dict(saved)
	assert_almost_eq(_gs.level_path_domain.endless_played_best_of(SID), 100.0, 0.001, "loaded")
	_gs.begin_endless_run(false)
	_gs.finish_run({}, 0, true, 10.0, 0)
	assert_eq(_gs.last_endless_goals, [60] as Array[int], "goals up to the saved 1:40 of play, not the 5:30 clock")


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
