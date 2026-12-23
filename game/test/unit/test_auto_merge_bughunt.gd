## Build 23 · Auto Merge — lov na greške (docs/06-production/build-22/boost-auto-merge-bugovi.md):
## Camp „Kept for Boosts" i ekonomija 4. staze na nivoima koji se plaćaju ★3 cvijetom, šta fali
## (upgrade_shortfall), tačka „boost spreman" kad je kupljiva SAMO Auto Merge, i stari save red po red.
## Mehanika u Areni: scripts/dev/arena_auto_merge_bughunt_smoke.gd i arena_auto_merge_hub_smoke.gd.
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.home_season_field_open = false
	_set_levels(0, 0, 0, 0)
	_gs.garden_crystal_stash = {}
	_gs.seed_bag = {}
	_gs.wallet_coins = 0
	_gs.flower_extra_domain.invalidate()


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	_gs.flower_extra_domain.invalidate()
	super.after_each()


func _set_levels(magnet: int, loot: int, twin: int, auto_merge: int) -> void:
	_gs.magnet_level = magnet
	_gs.multiplier_level = loot
	var row: Dictionary = _gs._upgrade_row(SID)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin
	row["automerge"] = auto_merge


func _star3() -> String:
	return str(_gs.star3_type_id_for_season(SID))


## Nivoi 2 → 3 i 3 → 4 se plaćaju ★3 cvijetom: Camp ga čuva samo za Auto Merge kad su ostale na max.
func test_star3_reserve_for_auto_merge_levels_3_and_4() -> void:
	var max_l := UiCamp.UP_LEVELS
	_set_levels(max_l, max_l, max_l, 2)
	var star3 := _star3()
	var needs: Array = _gs.upgrade_boost_needs(star3, SID)
	assert_eq(needs.size(), 1, "only Auto Merge still needs the ★3 flower")
	assert_eq(str(needs[0].get("track", "")), "automerge")
	assert_eq(int(_gs.upgrade_boost_reserve(star3, SID)), UiCamp.upgrade_flower_cost(2), "keeps 2 × ★3 for level 3")
	_set_levels(max_l, max_l, max_l, 3)
	assert_eq(int(_gs.upgrade_boost_reserve(star3, SID)), UiCamp.upgrade_flower_cost(3), "keeps 5 × ★3 for level 4")
	_set_levels(max_l, max_l, max_l, max_l)
	assert_eq(int(_gs.upgrade_boost_reserve(star3, SID)), 0, "all four maxed: the boosts keep nothing")


func test_reserve_adds_up_over_all_four_tracks() -> void:
	_set_levels(2, 3, 2, 3)
	var star3 := _star3()
	var want := UiCamp.upgrade_flower_cost(2) + UiCamp.upgrade_flower_cost(3) + UiCamp.upgrade_flower_cost(2) + UiCamp.upgrade_flower_cost(3)
	assert_eq(int(_gs.upgrade_boost_reserve(star3, SID)), want, "magnet L2 + loot L3 + twin L2 + auto L3")


func test_shortfall_names_the_auto_merge_flower_and_coins() -> void:
	_set_levels(0, 0, 0, 2)
	_gs.garden_crystal_stash = {_star3(): 1}
	_gs.wallet_coins = 100
	var req: Dictionary = _gs.upgrade_shortfall("automerge", SID)
	assert_eq(str(req.get("track", "")), "automerge")
	assert_eq(str(req.get("flower_type", "")), _star3())
	assert_eq(int(req.get("flower_need", -1)), UiCamp.upgrade_flower_cost(2) - 1)
	assert_eq(int(req.get("coin_need", -1)), UiCamp.upgrade_coin_cost(2) - 100)
	_set_levels(0, 0, 0, UiCamp.UP_LEVELS)
	assert_true((_gs.upgrade_shortfall("automerge", SID) as Dictionary).is_empty(), "nothing missing at max")


func test_buy_spends_exactly_the_price_and_saves_the_level() -> void:
	_set_levels(0, 0, 0, 3)
	var star3 := _star3()
	_gs.garden_crystal_stash = {star3: UiCamp.upgrade_flower_cost(3) + 2}
	_gs.wallet_coins = UiCamp.upgrade_coin_cost(3) + 7
	assert_true(_gs.try_upgrade_automerge(), "level 3 → 4 bought")
	assert_eq(int(_gs.garden_crystal_stash.get(star3, 0)), 2, "flowers spent: exactly the price")
	assert_eq(int(_gs.wallet_coins), 7, "coins spent: exactly the price")
	assert_eq(int(_gs.get_auto_merge_level()), 4)
	assert_false(_gs.try_upgrade_automerge(), "no level 5")
	var saved: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_eq(int(saved["season_upgrades"][SID]["automerge"]), 4, "level 4 in the save")


## Tačka na dugmetu Boosts / vodič „boost spreman": kupljiva je samo Auto Merge.
func test_boost_ready_when_only_auto_merge_can_be_bought() -> void:
	var max_l := UiCamp.UP_LEVELS
	_set_levels(max_l, max_l, max_l, 0)
	assert_false(GuideHub._boost_ready(_gs), "nothing to buy without flowers and coins")
	var flower := str(_gs.upgrade_flower_type(SID, 0))
	_gs.garden_crystal_stash = {flower: UiCamp.upgrade_flower_cost(0)}
	_gs.wallet_coins = UiCamp.upgrade_coin_cost(0)
	assert_eq(str(_gs.upgrade_button_state("automerge", SID)), UiCamp.UP_CAN)
	assert_true(GuideHub._boost_ready(_gs), "Auto Merge alone lights the boost-ready guide / dot")


## Stari save (prije build 23): red sezone bez ključa, i red s Auto Merge na nekoj drugoj sezoni.
func test_old_rows_mixed_with_new_rows() -> void:
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	data["season_upgrades"] = {
		SID: {"magnet": 2, "loot": 1, "twin": 3},
		"frost_orchard": {"magnet": 0, "loot": 0, "twin": 0, "automerge": 3},
	}
	_gs._apply_save_dict(data)
	assert_eq(int(_gs.get_upgrade_level("automerge", SID)), 0, "old row reads level 0")
	assert_eq(int(_gs.get_upgrade_level("twin", SID)), 3, "old row keeps the other tracks")
	assert_eq(int(_gs.get_upgrade_level("automerge", "frost_orchard")), 3, "new row keeps its level")
	var saved: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_eq(int(saved["season_upgrades"][SID].get("automerge", -1)), 0, "next save writes the key")
