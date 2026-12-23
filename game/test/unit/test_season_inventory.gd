## Build 22 (P11-C, želja vlasnika 2026-12-23): svaka sezona ima svoj plijen. Camp (Seeds, Flowers,
## Trade, Sell all, tačka), Arena (sipanje, vrata) i brojači u headeru vide samo sjeme / cvijeće
## aktivne sezone; ništa se ne gubi ni ne miješa pri promjeni sezone; dnevni poklon daje sjeme
## aktivne sezone. Spremište je i dalje jedno — svaka vrsta pripada tačno jednoj sezoni.
extends "res://test/unit/game_state_test_base.gd"

const CB := "country_bloom"
const FO := "frost_orchard"

var _state_before: Dictionary


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	(_gs.seasons_domain.unlocked as Array).append(FO)
	_gs.set_active_season(CB)
	_gs.home_season_field_open = false
	_gs.tutorial_complete = true
	_gs.seed_bag = {"clover": 12, "daisy": 4, "frost_snowdrop": 9, "ice_crocus": 4}
	_gs.garden_crystal_stash = {"pumpkin": 3, "crystal_peony": 2}
	_gs.last_seed_bag = {}
	_gs.wallet_coins = 0
	_gs.flower_extra_domain.seen = {}
	_gs.flower_extra_domain.invalidate()
	_gs.arena_domain.clear_pour_locks()


func after_each() -> void:
	if _state_before != null:
		_gs._apply_save_dict(_state_before)
	_gs.flower_extra_domain.invalidate()
	super.after_each()


func _types(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(str((r as Dictionary).get("type_id", "")))
	out.sort()
	return out


func test_every_type_belongs_to_exactly_one_season() -> void:
	var owner := {}
	for def in SeasonCatalog.all_defs():
		for type_id in SeedCatalog.types_for_season(def.id):
			assert_false(owner.has(type_id), "%s is in %s and %s" % [type_id, owner.get(type_id, ""), def.id])
			owner[type_id] = def.id
			assert_eq(_gs.season_of_type(type_id), def.id)
	assert_eq(owner.size(), SeedCatalog.all_type_ids().size(), "every catalog type has a season")


func test_unknown_type_shows_in_the_first_season() -> void:
	assert_eq(_gs.season_of_type("old_retired_seed"), SeasonCatalog.DEFAULT_SEASON_ID)


func test_camp_seeds_and_header_show_only_the_active_season() -> void:
	assert_eq(_types(_gs.get_seed_bag_entries()), ["clover", "daisy"])
	assert_eq(_gs.sum_seed_bag_only(), 16, "header counts Country Bloom seeds only")
	assert_eq(_gs.sum_seed_bag_all(), 29)
	assert_true(_gs.set_active_season(FO))
	assert_eq(_types(_gs.get_seed_bag_entries()), ["frost_snowdrop", "ice_crocus"])
	assert_eq(_gs.sum_seed_bag_only(), 13)
	assert_true(_gs.get_seed_bag_entries().size() == 2 and _gs.first_exchangeable_type_in_bag() in ["frost_snowdrop", "ice_crocus"],
		"Trade picks a seed of the active season")


func test_flowers_and_header_show_only_the_active_season() -> void:
	assert_eq(_types(_gs.get_garden_crystal_entries()), ["pumpkin"])
	assert_eq(_gs.get_garden_crystal_total(), 3)
	assert_eq(_gs.t3_flower_count(), 5, "all seasons together stay available")
	_gs.set_active_season(FO)
	assert_eq(_types(_gs.get_garden_crystal_entries()), ["crystal_peony"])
	assert_eq(_gs.get_garden_crystal_total(), 2)


func test_switching_seasons_loses_and_mixes_nothing() -> void:
	var bag: Dictionary = _gs.seed_bag.duplicate()
	var stash: Dictionary = _gs.garden_crystal_stash.duplicate()
	_gs.set_active_season(FO)
	_gs.set_active_season(CB)
	_gs.set_active_season(FO)
	assert_eq(_gs.seed_bag, bag)
	assert_eq(_gs.garden_crystal_stash, stash)


func test_arena_pours_only_the_active_season() -> void:
	var queue: Array = _gs.arena_domain._build_pour_queue()
	assert_eq(queue.count("clover"), 12)
	assert_eq(queue.count("daisy"), 4)
	assert_false(queue.has("frost_snowdrop") or queue.has("ice_crocus"), "no Frost Orchard seed in a Country Bloom round")
	var chips: Array = _gs.arena_domain.pull_seeds(40)
	for c in chips:
		assert_eq(_gs.season_of_type(str((c as Dictionary).get("type_id", ""))), CB)
	assert_eq(int(_gs.seed_bag.get("frost_snowdrop", 0)), 9, "Frost Orchard seeds stay in their bag")
	_gs.set_active_season(FO)
	queue = _gs.arena_domain._build_pour_queue()
	assert_eq(queue.count("frost_snowdrop"), 9)
	assert_false(queue.has("clover"))


func test_arena_gate_counts_only_the_active_season() -> void:
	_gs.seed_bag = {"clover": 60, "frost_snowdrop": 2}
	assert_eq(_gs.mergeable_seed_count(), 60)
	_gs.set_active_season(FO)
	assert_eq(_gs.mergeable_seed_count(), 0, "Country Bloom seeds do not open the Frost Orchard Arena")
	_gs.last_seed_bag = {"frost_snowdrop": 60}
	assert_true(_gs.arena_gate_open_with_loot(), "this run's Frost Orchard loot opens it")
	_gs.last_seed_bag = {"clover": 60}
	assert_false(_gs.arena_gate_open_with_loot(), "loot of another season does not")


func test_sell_all_sells_only_the_active_season() -> void:
	_gs.garden_crystal_stash = {"daisy": 3, "frost_snowdrop": 4}
	_gs.set_active_season(FO)
	var res: Dictionary = _gs.sell_all_flower_extra(false)
	assert_eq(int(res.get("flowers", 0)), 4)
	assert_false(_gs.garden_crystal_stash.has("frost_snowdrop"))
	assert_eq(int(_gs.garden_crystal_stash.get("daisy", 0)), 3, "Country Bloom flowers wait in their own Camp")


func test_extra_dot_only_for_the_active_season() -> void:
	_gs.garden_crystal_stash = {"frost_snowdrop": 2}
	assert_false(_gs.has_new_flower_extra(), "Country Bloom Camp has nothing new to show")
	_gs.set_active_season(FO)
	assert_true(_gs.has_new_flower_extra(), "Frost Orchard Camp has new extra")


func test_daily_gift_gives_seeds_of_the_active_season() -> void:
	_gs.set_active_season(FO)
	var before: Dictionary = _gs.seed_bag.duplicate()
	_gs.last_daily_chest_day = ""
	_gs.claim_daily_chest()
	var got := ""
	for type_id in _gs.seed_bag:
		if int(_gs.seed_bag[type_id]) > int(before.get(type_id, 0)):
			got = str(type_id)
	assert_ne(got, "", "the gift adds seeds")
	assert_eq(_gs.season_of_type(got), FO)
