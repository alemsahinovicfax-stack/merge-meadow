## Build 21 (P10 / 10b + g4): pravilo „Recommended to sell" (višak = imaš − čuvaš), Sell all
## extra (nikad ne dira rezervu ni Seeds) i crvena tačka „samo novi višak".
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"

var _state_before: Dictionary


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.home_season_field_open = false
	_set_levels(SID, 0, 0, 0, 0)
	_gs.garden_crystal_stash = {}
	_gs.seed_bag = {}
	_gs.wallet_coins = 0
	_gs.flower_extra_domain.seen = {}
	_gs.flower_extra_domain.invalidate()


func after_each() -> void:
	if _state_before != null:
		_gs._apply_save_dict(_state_before)
	_gs.flower_extra_domain.invalidate()
	super.after_each()


func _set_levels(season_id: String, magnet: int, loot: int, twin: int, auto_merge: int = 0) -> void:
	if season_id == _gs.active_season_id:
		_gs.magnet_level = magnet
		_gs.multiplier_level = loot
	var row: Dictionary = _gs._upgrade_row(season_id)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin
	row["automerge"] = auto_merge


func _req() -> int:
	return SeasonCatalog.get_def("frost_orchard").t3_flowers_required


func _slot(season_id: String, slot: int) -> String:
	return str(_gs.season_flower_by_slot(season_id, slot))


func test_next_season_keeps_star3_and_the_rest_is_extra() -> void:
	_gs.garden_crystal_stash = {"pumpkin": _req() + 5}
	assert_eq(_gs.flower_extra("pumpkin"), 5, "5 above the Frost Orchard floor are extra")
	assert_eq(_gs.flower_kept("pumpkin"), _req(), "the floor itself is kept")


func test_flower_nothing_needs_is_all_extra() -> void:
	_gs.garden_crystal_stash = {"daisy": 7}
	assert_eq(_gs.flower_extra("daisy"), 7)
	assert_eq(_gs.flower_kept("daisy"), 0)
	assert_eq(_gs.flower_kept_entries().size(), 0, "no kept chip for a flower nothing needs")


func test_boosts_keep_the_next_level_of_each_track() -> void:
	var tulip := _slot(SID, 0)
	_gs.garden_crystal_stash = {tulip: 25}
	# Build 22: Magnet L0 + Loot L0 + Twin L0 + Auto Merge L0 = 5 + 5 + 5 + 5 tulipa.
	assert_eq(_gs.flower_kept(tulip), 20)
	assert_eq(_gs.flower_extra(tulip), 5)
	_set_levels(SID, 4, 4, 4, 0)
	assert_eq(_gs.flower_kept(tulip), 5, "Auto Merge L0 still keeps its 5 tulips")
	_set_levels(SID, 4, 4, 4, 4)
	assert_eq(_gs.flower_extra(tulip), 25, "maxed boosts keep nothing")


func test_boost_reserve_covers_every_unlocked_season() -> void:
	var tulip := _slot(SID, 0)
	var frost_first := _slot("frost_orchard", 0)
	_gs.garden_crystal_stash = {tulip: 20, frost_first: 3}
	assert_eq(_gs.flower_kept(frost_first), 0, "locked Frost Orchard keeps nothing")
	(_gs.seasons_domain.unlocked as Array).append("frost_orchard")
	assert_eq(_gs.flower_kept(frost_first), 3, "unlocked Frost Orchard keeps its Magnet / Loot / Twin / Auto Merge flower")
	assert_eq(_gs.flower_kept(tulip), 20, "Country Bloom still keeps its own, whichever field is open")
	_gs.home_season_field_open = true
	_gs.home_season_field_id = "frost_orchard"
	assert_eq(_gs.flower_kept(tulip), 20, "the open field does not change the reserve")


func test_same_flower_for_season_and_boost_adds_up() -> void:
	# Magnet L2 plaća ★3 (pumpkin) 2 komada, a Frost Orchard traži REQ.
	_set_levels(SID, 2, 1, 0)
	_gs.garden_crystal_stash = {"pumpkin": _req() + 10}
	var info: Dictionary = _gs.flower_reserve_map().get("pumpkin", {})
	assert_eq(int(info.get("need", 0)), _req() + 2)
	assert_eq(str(info.get("who", "")), "Frost Orchard & Magnet")
	assert_eq(str(info.get("target", "")), "Frost Orchard", "the chip names the season when it keeps the flower")
	assert_eq(_gs.flower_extra("pumpkin"), 8)


func test_extra_entries_sorted_by_value_then_name() -> void:
	var tulip := _slot(SID, 0)
	_gs.garden_crystal_stash = {"daisy": 2, "clover": 1, tulip: 22, "pumpkin": _req() + 1}
	var ids: Array = []
	for e in _gs.flower_extra_entries():
		ids.append(str(e.get("type_id", "")))
	assert_eq(ids, ["pumpkin", tulip, "daisy", "clover"], "gold first, then purple, then blue by name")
	var counts: Array = []
	for e in _gs.flower_extra_entries():
		counts.append(int(e.get("count", 0)))
	assert_eq(counts, [1, 2, 2, 1], "each chip counts only the extra")


func test_kept_entries_boosts_first_season_last() -> void:
	var tulip := _slot(SID, 0)
	_gs.garden_crystal_stash = {"pumpkin": 3, tulip: 4, "daisy": 9}
	var ids: Array = []
	for e in _gs.flower_kept_entries():
		ids.append(str(e.get("type_id", "")))
	assert_eq(ids, [tulip, "pumpkin"])


func test_sell_all_extra_sums_coins_and_never_touches_reserve_or_seeds() -> void:
	var tulip := _slot(SID, 0)
	_gs.garden_crystal_stash = {"pumpkin": _req() + 5, tulip: 25, "daisy": 3}
	_gs.seed_bag = {"daisy": 4, tulip: 6}
	_gs.wallet_coins = 100
	var totals: Dictionary = _gs.flower_extra_totals()
	var price_p: int = _gs.crystal_exchange_coins_for_type("pumpkin")
	var price_t: int = _gs.crystal_exchange_coins_for_type(tulip)
	var price_d: int = _gs.crystal_exchange_coins_for_type("daisy")
	var want := 5 * price_p + 5 * price_t + 3 * price_d
	assert_eq(int(totals.get("coins", 0)), want)
	assert_eq(int(totals.get("flowers", 0)), 13)
	assert_eq(int(totals.get("kinds", 0)), 3)
	var res: Dictionary = _gs.sell_all_flower_extra(false)
	assert_eq(int(res.get("coins", 0)), want)
	assert_eq(int(res.get("flowers", 0)), 13)
	assert_eq(int(_gs.wallet_coins), 100 + want)
	assert_eq(int(_gs.garden_crystal_stash.get("pumpkin", 0)), _req(), "the season floor stays")
	assert_eq(int(_gs.garden_crystal_stash.get(tulip, 0)), 20, "the boost floor stays")
	assert_false(_gs.garden_crystal_stash.has("daisy"), "free flowers are sold out")
	assert_eq(_gs.seed_bag, {"daisy": 4, tulip: 6}, "Seeds are never sold")
	assert_eq(_gs.flower_extra_entries().size(), 0, "nothing extra is left")
	assert_false(_gs.has_new_flower_extra(), "after Sell all there is nothing new to see")


func test_sell_all_with_nothing_extra_changes_nothing() -> void:
	_gs.garden_crystal_stash = {"pumpkin": 10}
	_gs.wallet_coins = 7
	var res: Dictionary = _gs.sell_all_flower_extra(false)
	assert_eq(int(res.get("coins", 0)), 0)
	assert_eq(int(res.get("flowers", 0)), 0)
	assert_eq(int(_gs.wallet_coins), 7)
	assert_eq(_gs.garden_crystal_stash, {"pumpkin": 10})


func test_dot_only_for_new_extra() -> void:
	var fx: Variant = _gs.flower_extra_domain
	_gs.garden_crystal_stash = {"pumpkin": 10}
	assert_false(_gs.has_new_flower_extra(), "kept flowers never light the dot")
	_gs.garden_crystal_stash = {"pumpkin": 10, "daisy": 2}
	assert_true(_gs.has_new_flower_extra(), "a new extra kind lights the dot")
	fx.mark_seen()
	assert_false(_gs.has_new_flower_extra(), "seen extra keeps the dot off")
	_gs.garden_crystal_stash["daisy"] = 3
	assert_true(_gs.has_new_flower_extra(), "more of the same kind lights it again")
	fx.mark_seen()
	_gs.garden_crystal_stash["daisy"] = 1
	assert_false(_gs.has_new_flower_extra(), "less extra (selling) does not light the dot")
	assert_eq(int(fx.seen.get("daisy", 0)), 1, "the seen count follows the extra down")
	_gs.garden_crystal_stash["daisy"] = 2
	assert_true(_gs.has_new_flower_extra(), "after selling, new flowers count as new")


func test_seen_survives_a_save_round_trip() -> void:
	_gs.garden_crystal_stash = {"daisy": 4}
	_gs.flower_extra_domain.mark_seen()
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_true(data.has("camp_flowers_seen"))
	_gs.flower_extra_domain.seen = {}
	_gs._apply_save_dict(data)
	assert_eq(int(_gs.flower_extra_domain.seen.get("daisy", 0)), 4)
	assert_false(_gs.has_new_flower_extra())


func test_old_save_without_the_key_lights_existing_extra_once() -> void:
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	data.erase("camp_flowers_seen")
	data["garden_crystal_stash"] = {"daisy": 2}
	_gs._apply_save_dict(data)
	assert_eq(_gs.flower_extra_domain.seen, {})
	assert_true(_gs.has_new_flower_extra())
