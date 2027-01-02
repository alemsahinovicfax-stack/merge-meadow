## Build 23 (C3) — tačka na tabu Arena (scripts/ui/arena_news.gd): aktivna sezona ima ≥ 50
## sjemenki za spajanje (gomile od 4+, isto kao pilula „N / 50" u Areni).
## Plan: docs/06-production/build-23/male-stavke.md § C3.
extends "res://test/unit/game_state_test_base.gd"

const ArenaNews := preload("res://scripts/ui/arena_news.gd")

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.skip_debug_season_unlock = true
	_gs.reset_seasons_to_s1()
	(_gs.seasons_domain.unlocked as Array).append("frost_orchard")
	_gs.set_active_season("country_bloom")
	_gs.seed_bag = {}


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func test_empty_bag_no_dot() -> void:
	assert_eq(ArenaNews.mergeable(), 0)
	assert_false(ArenaNews.any())


func test_threshold_is_fifty() -> void:
	_gs.seed_bag = {"clover": 30, "tulip": 19}
	assert_eq(ArenaNews.mergeable(), 49)
	assert_false(ArenaNews.any(), "49 to merge: no dot")
	_gs.seed_bag = {"clover": 30, "tulip": 20}
	assert_eq(ArenaNews.mergeable(), UiCamp.GATE_MIN)
	assert_true(ArenaNews.any(), "50 to merge: dot")


func test_small_stacks_do_not_count() -> void:
	# Gomila ispod 4 ne ulazi u Arenu (UiCamp.gate_count) — ne pali tačku.
	_gs.seed_bag = {"clover": 47, "tulip": 3, "daisy": 3}
	assert_eq(ArenaNews.mergeable(), 47)
	assert_false(ArenaNews.any())


func test_other_season_does_not_count() -> void:
	var frost := ""
	for type_id in SeedCatalog.types_for_season("frost_orchard"):
		frost = str(type_id)
		break
	_gs.seed_bag = {"clover": 40, frost: 60}
	assert_false(ArenaNews.any(), "only the active season's seeds go into the Arena")
	_gs.set_active_season("frost_orchard")
	assert_true(ArenaNews.any(), "the same bag lights the dot when that season is active")
