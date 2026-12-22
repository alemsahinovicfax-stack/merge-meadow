## Build 22 · boost Auto Merge (docs/06-production/build-22/boost-auto-merge.md).
## Staza, cijene, save (stari save bez ključa = nivo 0) i rezerva cvijeća u Campu.
## Mehanika u Areni: scripts/dev/arena_auto_merge_smoke.gd i arena_auto_merge_touch_smoke.gd.
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.home_season_field_open = false
	var row: Dictionary = _gs._upgrade_row(SID)
	for track in _gs.UPGRADE_TRACKS:
		row[track] = 0
	_gs.apply_active_upgrade_levels()
	_gs.garden_crystal_stash = {}
	_gs.wallet_coins = 0


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	_gs.flower_extra_domain.invalidate()
	super.after_each()


func _give_for_level(level: int) -> void:
	var flower := str(_gs.upgrade_flower_type(SID, level))
	_gs.garden_crystal_stash[flower] = int(_gs.garden_crystal_stash.get(flower, 0)) + UiCamp.upgrade_flower_cost(level)
	_gs.wallet_coins += UiCamp.upgrade_coin_cost(level)


func test_interval_per_level() -> void:
	var want := [0.0, 8.0, 6.0, 4.0, 2.0]
	for level in want.size():
		assert_almost_eq(UiCamp.auto_merge_interval(level), float(want[level]), 0.0001, "level %d" % level)
	assert_almost_eq(UiCamp.auto_merge_interval(-2), 0.0, 0.0001, "below 0 clamps to Off")
	assert_almost_eq(UiCamp.auto_merge_interval(9), 2.0, 0.0001, "above max clamps to L4")


func test_fourth_track_in_card_order() -> void:
	var tracks: Array = _gs.upgrade_tracks()
	assert_eq(tracks, ["magnet", "loot", "twin", "automerge"])
	assert_eq(str(UiCamp.BOOST_NAMES.get("automerge", "")), "Auto Merge")


func test_new_track_starts_at_zero() -> void:
	assert_eq(int(_gs.get_auto_merge_level()), 0)
	assert_almost_eq(float(_gs.get_auto_merge_interval()), 0.0, 0.0001)
	assert_eq(str(_gs.upgrade_button_state("automerge", SID)), UiCamp.UP_SHORT_BOTH)


func test_buy_all_four_levels_with_same_costs_as_other_tracks() -> void:
	for level in UiCamp.UP_LEVELS:
		assert_false(bool(_gs.try_upgrade_automerge()), "level %d: nothing to pay with" % level)
		_give_for_level(level)
		var flower := str(_gs.upgrade_flower_type(SID, level))
		var flowers_before := int(_gs.garden_crystal_stash.get(flower, 0))
		var coins_before := int(_gs.wallet_coins)
		assert_true(bool(_gs.try_upgrade_automerge()), "level %d → %d" % [level, level + 1])
		assert_eq(int(_gs.get_auto_merge_level()), level + 1)
		assert_eq(int(_gs.garden_crystal_stash.get(flower, 0)), flowers_before - UiCamp.upgrade_flower_cost(level))
		assert_eq(int(_gs.wallet_coins), coins_before - UiCamp.upgrade_coin_cost(level))
		assert_almost_eq(float(_gs.get_auto_merge_interval()), UiCamp.auto_merge_interval(level + 1), 0.0001)
	_give_for_level(3)
	assert_false(bool(_gs.try_upgrade_automerge()), "L4 is max")
	assert_eq(int(_gs.get_auto_merge_level()), 4)
	assert_eq(int(_gs.get_upgrade_level("magnet", SID)), 0, "other tracks untouched")
	assert_eq(int(_gs.get_upgrade_level("twin", SID)), 0)


func test_levels_are_per_season() -> void:
	_give_for_level(0)
	assert_true(bool(_gs.try_upgrade_automerge()))
	assert_eq(int(_gs.get_upgrade_level("automerge", SID)), 1)
	assert_eq(int(_gs.get_upgrade_level("automerge", "frost_orchard")), 0, "another season keeps its own row")


func test_old_save_without_key_reads_level_zero() -> void:
	var parsed: Dictionary = _gs._parse_season_upgrades({
		SID: {"magnet": 2, "loot": 1, "twin": 3},
		"frost_orchard": {"magnet": 1},
	})
	assert_eq(int(parsed[SID]["automerge"]), 0)
	assert_eq(int(parsed[SID]["twin"]), 3, "existing tracks keep their level")
	assert_eq(int(parsed["frost_orchard"]["automerge"]), 0)


func test_bad_values_clamp() -> void:
	var parsed: Dictionary = _gs._parse_season_upgrades({SID: {"automerge": 99}, "frost_orchard": {"automerge": -4}})
	assert_eq(int(parsed[SID]["automerge"]), UiCamp.UP_LEVELS)
	assert_eq(int(parsed["frost_orchard"]["automerge"]), 0)


func test_save_round_trip_keeps_level() -> void:
	_gs._upgrade_row(SID)["automerge"] = 3
	var exported: Dictionary = _gs._export_season_upgrades()
	assert_eq(int(exported[SID]["automerge"]), 3)
	var text: String = _gs._build_save_text()
	var data: Dictionary = JSON.parse_string(text)
	_gs._upgrade_row(SID)["automerge"] = 0
	assert_true(bool(_gs._apply_save_dict(data)))
	assert_eq(int(_gs.get_auto_merge_level()), 3)


func test_full_old_save_loads_with_auto_merge_off() -> void:
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	var raw: Dictionary = data.get("season_upgrades", {})
	assert_false(raw.is_empty(), "save writes season_upgrades")
	for season_id in raw:
		(raw[season_id] as Dictionary).erase("automerge")
	_gs._upgrade_row(SID)["automerge"] = 2
	assert_true(bool(_gs._apply_save_dict(data)))
	assert_eq(int(_gs.get_auto_merge_level()), 0)
	assert_eq(str(_gs.upgrade_button_state("automerge", SID)), UiCamp.UP_SHORT_BOTH)


func test_camp_keeps_flowers_for_auto_merge() -> void:
	var tulip := str(_gs.season_flower_by_slot(SID, 0))
	var tracks: Array = []
	for need in _gs.upgrade_boost_needs(tulip, SID):
		tracks.append(str(need.get("track", "")))
	assert_eq(tracks, ["magnet", "loot", "twin", "automerge"], "L0 of all four tracks pay with the first purple flower")
	assert_eq(int(_gs.upgrade_boost_reserve(tulip, SID)), 4 * UiCamp.upgrade_flower_cost(0))
	_gs._upgrade_row(SID)["automerge"] = UiCamp.UP_LEVELS
	assert_eq(int(_gs.upgrade_boost_reserve(tulip, SID)), 3 * UiCamp.upgrade_flower_cost(0), "maxed Auto Merge keeps nothing")


func test_auto_merge_does_not_count_as_player_merge_for_activity() -> void:
	_gs.activity.first_merge_sec = -1
	var chips := {
		1: {"chip_id": 1, "type_id": "clover", "tier": 1, "pos": Vector2.ZERO},
		2: {"chip_id": 2, "type_id": "clover", "tier": 1, "pos": Vector2(8, 0)},
	}
	var result: Dictionary = _gs.try_merge_arena_chips(1, 2, chips, false)
	assert_true(bool(result.get("ok", false)), "the merge itself still happens")
	assert_eq(int(_gs.activity.first_merge_sec), -1, "RET-01 first merge stays the player's own")
