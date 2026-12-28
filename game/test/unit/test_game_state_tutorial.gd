## Characterizes GameState's tutorial-step behavior (extracted into Tutorial at
## plan-arhitektura-refaktor.md Stage 4.2). Build 21 (10i): nema Practice runova — prvi run je
## Level 1 i njegov kraj završi tutorijal; stari saveovi u RUN1 / RUN2 idu pravo na Level 1, CAMP_MERGE
## → gotovo. Vrata Arene 8 dok prvi spoj nije urađen, pa 50; savjet za prvi spoj kad su vrata otvorena.
extends "res://test/unit/game_state_test_base.gd"

var _complete_before: bool
var _step_before: int
var _arena_pest_before: bool
var _merged_before: bool
var _bag_before: Dictionary
var _season_before: String


func before_each() -> void:
	super.before_each()
	_complete_before = _gs.tutorial_complete
	_step_before = _gs.tutorial_step
	_arena_pest_before = _gs.tutorial.arena_pest_shown
	_merged_before = _gs.tutorial.merged
	_bag_before = _gs.seed_bag.duplicate()
	_season_before = _gs.active_season_id


func after_each() -> void:
	_gs.tutorial_complete = _complete_before
	_gs.tutorial_step = _step_before
	_gs.tutorial.arena_pest_shown = _arena_pest_before
	_gs.tutorial.merged = _merged_before
	_gs.seed_bag = _bag_before
	_gs.active_season_id = _season_before
	super.after_each()


func test_first_run_is_level_1() -> void:
	_gs.tutorial_complete = false
	_gs.tutorial_step = _gs.TutorialStep.RUN1
	_gs.run_is_endless = false
	_gs.run_level = 1
	assert_true(_gs.is_first_run())
	assert_almost_eq(_gs.get_run_duration(), 60.0, 0.01, "first run is Level 1 (60 s), not a 45 s Practice")


func test_first_run_completes_tutorial() -> void:
	for step in [_gs.TutorialStep.RUN1, _gs.TutorialStep.RUN2]:
		_gs.tutorial_complete = false
		_gs.tutorial_step = step
		_gs.tutorial.advance_after_run()
		assert_true(_gs.tutorial_complete, "one run (any old practice step) ends the tutorial")
		assert_eq(_gs.tutorial_step, _gs.TutorialStep.FREE)
		assert_false(_gs.is_first_run())


func test_advance_after_run_is_noop_once_complete() -> void:
	_gs.tutorial_complete = true
	_gs.tutorial_step = _gs.TutorialStep.FREE
	_gs.tutorial.advance_after_run()
	assert_true(_gs.tutorial_complete)
	assert_eq(_gs.tutorial_step, _gs.TutorialStep.FREE)


func test_old_practice_saves_go_to_level_1() -> void:
	var t := Tutorial.new(_gs)
	for step in [_gs.TutorialStep.RUN1, _gs.TutorialStep.RUN2]:
		t.apply_from_save({"tutorial_complete": false, "tutorial_step": step})
		assert_false(t.complete, "practice save keeps the tutorial (next run = Level 1)")


func test_old_saves_stuck_waiting_for_merge_move_on() -> void:
	var t := Tutorial.new(_gs)
	t.apply_from_save({"tutorial_complete": false, "tutorial_step": _gs.TutorialStep.CAMP1})
	assert_false(t.complete)
	assert_eq(t.step, _gs.TutorialStep.RUN2)
	t.apply_from_save({"tutorial_complete": false, "tutorial_step": _gs.TutorialStep.CAMP_MERGE})
	assert_true(t.complete)
	assert_eq(t.step, _gs.TutorialStep.FREE)
	assert_false(t.merged, "stuck save never merged")
	t.apply_from_save({"tutorial_complete": true, "tutorial_step": _gs.TutorialStep.FREE})
	assert_true(t.merged, "old completed tutorial required a merge")


## Vrata broje samo sjeme AKTIVNE sezone (P11-C), pa test sam postavi sezonu svojih sjemenki — inače
## zavisi od savea (vlasnikov save: amber_canopy → 0 sjemenki, greske-katalog #151).
func test_merge_prompt_only_when_arena_gate_open() -> void:
	_gs.tutorial.merged = false
	_gs.active_season_id = "country_bloom"
	assert_true(_gs.in_active_season("clover") and _gs.in_active_season("daisy"), "test seeds belong to the active season")
	_gs.seed_bag = {"clover": 4, "daisy": 3}
	assert_eq(_gs.arena_gate_min(), 8, "first round gate = two piles of 4 (build 21, 10h T7)")
	assert_false(_gs.arena_gate_open())
	assert_false(_gs.should_prompt_merge_tutorial())
	assert_false(_gs.should_offer_merge_arena(), "To Camp must not lead to closed Arena gates")
	_gs.seed_bag = {"clover": 4, "daisy": 4}
	_gs.active_season_id = "frost_orchard"
	assert_false(_gs.arena_gate_open(), "seeds of another season do not open the active season's gate")
	assert_false(_gs.should_prompt_merge_tutorial())
	_gs.active_season_id = "country_bloom"
	assert_true(_gs.arena_gate_open())
	assert_true(_gs.should_prompt_merge_tutorial())
	assert_true(_gs.should_offer_merge_arena())
	_gs.tutorial.notify_merge_completed()
	assert_false(_gs.should_prompt_merge_tutorial(), "tip only until the first merge")
	assert_eq(_gs.arena_gate_min(), 50)
	assert_false(_gs.arena_gate_open(), "after the first merge the gate is 50 again")
	_gs.seed_bag = {"clover": 40, "daisy": 20}
	assert_true(_gs.arena_gate_open())


func test_old_home_lesson_covers_new_single_cards() -> void:
	var t := Tutorial.new(_gs)
	t.apply_from_save({"tutorial_complete": true, "guide_seen": ["home_seasons", "home_field"]})
	for id in Tutorial.HOME_LESSONS_IN_OLD_FIELD:
		assert_true(t.guide_seen.has(id), "%s counts as seen for players who saw the old 7-card lesson" % id)
	t.apply_from_save({"tutorial_complete": true, "guide_seen": ["home_seasons", "home_play"]})
	assert_false(t.guide_seen.has("home_gift"), "new players get the single cards later")


func test_dev_reset_is_a_new_player() -> void:
	var t := Tutorial.new(_gs)
	t.apply_from_save({"tutorial_complete": true, "first_arena_merge_done": true,
		"arena_pest_tutorial_shown": true, "guide_seen": ["home_seasons"]})
	t.reset_for_dev()
	assert_false(t.complete)
	assert_false(t.merged)
	assert_false(t.arena_pest_shown)
	assert_true(t.guide_seen.is_empty())


func test_mark_tutorial_complete_sets_free_step() -> void:
	_gs.tutorial_complete = false
	_gs.tutorial_step = _gs.TutorialStep.RUN2
	_gs.mark_tutorial_complete()
	assert_true(_gs.tutorial_complete)
	assert_eq(_gs.tutorial_step, _gs.TutorialStep.FREE)


func test_notify_merge_completed_finishes_tutorial_early() -> void:
	# A T2+ merge still ends the tutorial (the debug leftover bag can merge before the 2nd run).
	_gs.tutorial_complete = false
	_gs.tutorial_step = _gs.TutorialStep.RUN1
	_gs.tutorial.notify_merge_completed()
	assert_true(_gs.tutorial_complete)


func test_should_show_arena_pest_tutorial_once() -> void:
	_gs.tutorial.arena_pest_shown = false
	assert_true(_gs.should_show_arena_pest_tutorial())
	_gs.mark_arena_pest_tutorial_shown()
	assert_false(_gs.should_show_arena_pest_tutorial())
