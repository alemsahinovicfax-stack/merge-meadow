## Build 23 (B15): Endless ciljevi 1:00–5:00 po sezoni, jednokratni coini (male-stavke.md § B15).
## Tabela i čiste funkcije (endless_goals.gd), pamćenje u LevelPathDomain (save), isplata u
## GameState.finish_run (jednom po cilju, stari rekord, Revive, samo Endless). Run / loot / put:
## endless_goals_smoke.
extends "res://test/unit/game_state_test_base.gd"

const GOALS := preload("res://scripts/economy/endless_goals.gd")
const SID := "country_bloom"


func after_each() -> void:
	super.after_each()
	_gs.run_is_endless = false
	_gs.load_player_save()


func _ints(a: Array) -> String:
	return str(a.map(func(x: Variant) -> int: return int(x)))


func test_table_is_rising_and_sums_to_950() -> void:
	assert_eq(_ints(GOALS.secs()), "[60, 120, 180, 240, 300]")
	assert_eq(GOALS.count(), 5)
	assert_eq(GOALS.total_coins(), 950)
	var prev := 0
	for s in GOALS.secs():
		assert_gt(GOALS.coins_of(s), prev, "coins rise with the goal (%d s)" % s)
		prev = GOALS.coins_of(s)
	assert_lt(GOALS.total_coins(), 2000, "all goals pay less than the level 25 reward alone")
	assert_eq(GOALS.coins_of(61), 0)


func test_reached_counts_the_exact_second_and_skips_done() -> void:
	assert_eq(_ints(GOALS.reached(59.9, [])), "[]")
	assert_eq(_ints(GOALS.reached(60.0, [])), "[60]")
	assert_eq(_ints(GOALS.reached(185.0, [60])), "[120, 180]")
	assert_eq(_ints(GOALS.reached(900.0, GOALS.secs())), "[]")
	assert_eq(GOALS.coins_for([60, 180]), 200)
	assert_eq(GOALS.coins_for([]), 0)


func test_next_goal_and_labels() -> void:
	assert_eq(str(GOALS.next_goal([])), str({"sec": 60, "coins": 50}))
	assert_eq(str(GOALS.next_goal([60, 120])), str({"sec": 180, "coins": 150}))
	assert_true(GOALS.next_goal(GOALS.secs()).is_empty(), "all done → no next goal")
	assert_eq(GOALS.loot_label([120]), "Goal 2:00")
	assert_eq(GOALS.loot_label([60, 120, 180]), "3 goals")
	assert_eq(GOALS.loot_label([]), "")
	assert_eq(GOALS.S_RUN_TOAST % UiLevels.clock(300.0), "Goal 5:00!")


func test_domain_stores_each_goal_once_and_saves() -> void:
	var lp: LevelPathDomain = _gs.level_path_domain
	lp.reset()
	assert_eq(_ints(lp.reach_endless_goals("frost_orchard", 130.0)), "[60, 120]")
	assert_eq(_ints(lp.reach_endless_goals("frost_orchard", 130.0)), "[]", "a goal pays once")
	assert_eq(_ints(lp.reach_endless_goals("frost_orchard", 200.0)), "[180]")
	assert_eq(_ints(lp.endless_goals_of("frost_orchard")), "[60, 120, 180]")
	assert_eq(str(lp.next_endless_goal("frost_orchard")), str({"sec": 240, "coins": 250}))
	assert_eq(_ints(lp.endless_goals_of(SID)), "[]", "goals are per season")
	assert_eq(_ints(lp.reach_endless_goals("", 300.0)), "[]")
	var copy := LevelPathDomain.new(_gs)
	copy.apply_from_save(lp.to_save_dict())
	assert_eq(_ints(copy.endless_goals_of("frost_orchard")), "[60, 120, 180]")
	lp.reset()
	assert_eq(_ints(lp.endless_goals_of("frost_orchard")), "[]", "reset clears goals")


func test_bad_save_values_are_dropped() -> void:
	var lp := LevelPathDomain.new(_gs)
	lp.apply_from_save({"season_endless_goals": {"a": [120, 61, "60", 120, -5], "b": "bad", "c": []}})
	assert_eq(_ints(lp.endless_goals_of("a")), "[60, 120]")
	assert_eq(_ints(lp.endless_goals_of("b")), "[]")
	assert_false(lp.endless_goals.has("c"))
	var old := LevelPathDomain.new(_gs)
	old.apply_from_save({})
	assert_true(old.endless_goals.is_empty(), "old save without the key loads empty")


func test_finish_run_pays_new_goals_once() -> void:
	_gs.tutorial_complete = true
	_gs.set_active_season(SID)
	_gs.level_path_domain.reset()
	_gs.begin_endless_run()
	var w0: int = _gs.wallet_coins
	_gs.finish_run({}, 0, true, 125.0, 0)
	assert_eq(_ints(_gs.last_endless_goals), "[60, 120]")
	assert_eq(_gs.last_endless_goal_coins, 150)
	assert_eq(_gs.wallet_coins - w0, 150 + int(_gs.last_run_coins))
	_gs.begin_endless_run()
	_gs.finish_run({}, 0, true, 100.0, 0)
	assert_eq(_ints(_gs.last_endless_goals), "[]", "nothing new under the record")
	assert_eq(_gs.last_endless_goal_coins, 0)
	_gs.begin_endless_run()
	w0 = _gs.wallet_coins
	_gs.finish_run({}, 0, true, 185.0, 0)
	assert_eq(_ints(_gs.last_endless_goals), "[180]")
	assert_eq(_gs.wallet_coins - w0, 150 + int(_gs.last_run_coins))


func test_record_from_before_goals_pays_on_next_run() -> void:
	_gs.tutorial_complete = true
	_gs.set_active_season(SID)
	_gs.level_path_domain.reset()
	_gs.level_path_domain.endless_best[SID] = 250.0
	_gs.begin_endless_run()
	_gs.finish_run({}, 0, true, 30.0, 0)
	assert_eq(_ints(_gs.last_endless_goals), "[60, 120, 180, 240]")
	assert_eq(_gs.last_endless_goal_coins, 550)


func test_revive_pays_only_the_new_goal() -> void:
	_gs.tutorial_complete = true
	_gs.set_active_season(SID)
	_gs.level_path_domain.reset()
	_gs.begin_endless_run()
	_gs.finish_run({}, 0, true, 125.0, 0)
	assert_eq(_gs.last_endless_goal_coins, 150)
	assert_true(_gs._apply_revive_clawback())
	_gs.finish_run({}, 0, true, 190.0, 0)
	assert_eq(_ints(_gs.last_endless_goals), "[180]", "revive time counts, old goals stay paid")
	assert_eq(_gs.last_endless_goal_coins, 150)


func test_level_run_pays_no_goals() -> void:
	_gs.tutorial_complete = true
	_gs.set_active_season(SID)
	_gs.level_path_domain.reset()
	_gs.run_is_endless = false
	_gs.begin_fresh_run()
	_gs.finish_run({}, 0, false, 200.0, 0)
	assert_eq(_ints(_gs.last_endless_goals), "[]")
	assert_eq(_gs.last_endless_goal_coins, 0)
	assert_eq(_ints(_gs.level_path_domain.endless_goals_of(SID)), "[]")
