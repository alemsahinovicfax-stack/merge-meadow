## Balans ciklus 1 (2026-10-21): rijetkost sjemena, par prepreka, Endless otključavanje / rekord i
## plijen poslije pada. Krivulja levela i Endless rampa: scripts/dev/economy_balance_smoke.gd.
extends "res://test/unit/game_state_test_base.gd"

const POOL: Array[String] = ["a", "b", "c", "d", "e", "f"]
const RAR: Array[int] = [1, 1, 1, 2, 2, 3]


func after_each() -> void:
	super.after_each()
	_gs.run_is_endless = false
	_gs.load_player_save()


func _shares(r2: float, r3: float, n: int) -> Dictionary:
	var counts := {1: 0, 2: 0, 3: 0}
	for i in n:
		var t := RunBalance.pick_weighted(POOL, RAR, r2, r3, (float(i) + 0.5) / n)
		var r: int = RAR[POOL.find(t)]
		counts[r] = int(counts[r]) + 1
	return counts


func test_weighted_pick_matches_formula() -> void:
	var counts := _shares(0.4, 0.12, 10000)
	for r in [1, 2, 3]:
		var want := RunBalance.rarity_share(RAR, r, 0.4, 0.12)
		assert_almost_eq(float(counts[r]) / 10000.0, want, 0.005, "★%d share" % r)


func test_star3_rarer_than_any_single_star1_type() -> void:
	# Ravnomjerno (stari izbor) je ★3 bio 1/6 = isto kao svaki ★1 tip.
	var star3 := RunBalance.rarity_share(RAR, 3, RunBalance.BASE_RARE2, RunBalance.BASE_RARE3)
	var one_star1 := RunBalance.rarity_share(RAR, 1, RunBalance.BASE_RARE2, RunBalance.BASE_RARE3) / 3.0
	assert_lt(star3, one_star1 / 3.0)
	assert_lt(star3, 1.0 / 6.0)


func test_uniform_weights_keep_old_behaviour() -> void:
	assert_almost_eq(RunBalance.rarity_share(RAR, 3, 1.0, 1.0), 1.0 / 6.0, 0.0001)


func test_pick_edges() -> void:
	assert_eq(RunBalance.pick_weighted([] as Array[String], [] as Array[int], 1.0, 1.0, 0.3), "")
	assert_eq(RunBalance.pick_weighted(POOL, RAR, 0.4, 0.12, 0.0), "a")
	assert_eq(RunBalance.pick_weighted(POOL, RAR, 0.4, 0.12, 0.999999), "f")


func test_pair_lane_is_always_another_lane() -> void:
	for lane in 3:
		var seen := {}
		for k in 20:
			var other := RunBalance.pair_lane(lane, float(k) / 20.0)
			assert_ne(other, lane)
			assert_between(other, 0, 2)
			seen[other] = true
		assert_eq(seen.size(), 2, "both other lanes should be possible from %d" % lane)


func test_endless_unlocks_after_level_15_per_season() -> void:
	var d: LevelPathDomain = _gs.level_path_domain
	d.set_level("lantern_meadow", LevelPathDomain.ENDLESS_UNLOCK_LEVEL)
	d.set_level("amber_canopy", LevelPathDomain.ENDLESS_UNLOCK_LEVEL + 1)
	assert_false(_gs.is_endless_unlocked("lantern_meadow"))
	assert_true(_gs.is_endless_unlocked("amber_canopy"))
	d.set_level("lantern_meadow", LevelPathDomain.COMPLETE)
	assert_true(_gs.is_endless_unlocked("lantern_meadow"))


func test_endless_best_keeps_longest_and_saves() -> void:
	var d: LevelPathDomain = _gs.level_path_domain
	d.endless_best.erase("coral_tide")
	assert_true(d.record_endless("coral_tide", 120.0))
	assert_false(d.record_endless("coral_tide", 90.0))
	assert_true(d.record_endless("coral_tide", 121.5))
	var copy := LevelPathDomain.new(_gs)
	copy.apply_from_save(d.to_save_dict())
	assert_almost_eq(copy.endless_best_of("coral_tide"), 121.5, 0.001)


func test_endless_fall_keeps_all_loot_level_fall_keeps_half() -> void:
	_gs.tutorial_complete = true
	_gs.multiplier_level = 0
	_gs.run_is_endless = false
	_gs.begin_fresh_run()
	_gs.finish_run({"clover": 7}, 9, true, 40.0)
	assert_eq(_gs.last_run_coins, 5)
	assert_eq(int(_gs.last_seed_bag.get("clover", 0)), 4)
	_gs.run_is_endless = true
	_gs.begin_fresh_run()
	_gs.finish_run({"clover": 7}, 9, true, 140.0)
	assert_eq(_gs.last_run_coins, 9)
	assert_eq(int(_gs.last_seed_bag.get("clover", 0)), 7)
	assert_true(_gs.last_run_endless)
	assert_almost_eq(float(_gs.last_endless_sec), 140.0, 0.001)


## Sjeme u korpi ima × težinu pri biranju tipa, ali ostaje po svojoj rijetkosti (opšti RunBalance;
## korpa od 9g koristi × 1,2 — test ispod).
func test_basket_type_weight_boosts_only_that_type() -> void:
	var pool: Array[String] = ["a", "b", "c"]
	var rar: Array[int] = [1, 2, 3]
	var base := RunBalance.type_share(pool, rar, "c", 0.4, 0.24)
	var boosted := RunBalance.type_share(pool, rar, "c", 0.4, 0.24, "c", 2.0)
	assert_almost_eq(base, 0.24 / 1.64, 0.0001)
	assert_almost_eq(boosted, 0.48 / 1.88, 0.0001)
	assert_lt(boosted, RunBalance.type_share(pool, rar, "a", 0.4, 0.24, "c", 2.0))
	assert_almost_eq(RunBalance.type_share(pool, rar, "c", 0.4, 0.24, "x", 2.0), base, 0.0001)
	# roll tik ispod granice a / b / c (težine 1, 0.4, 0.48 → ukupno 1.88)
	assert_eq(RunBalance.pick_weighted(pool, rar, 0.4, 0.24, 1.39 / 1.88, "c", 2.0), "b")
	assert_eq(RunBalance.pick_weighted(pool, rar, 0.4, 0.24, 1.41 / 1.88, "c", 2.0), "c")
	assert_eq(RunBalance.pick_weighted(pool, rar, 0.4, 0.24, 0.5, "", 2.0), "a")


func test_basket_type_picks_more_in_run_but_not_loot_burst() -> void:
	var pool: Array = _gs.get_active_season_spawn_types()
	if pool.is_empty():
		pass_test("no active pool")
		return
	var target: String = pool[pool.size() - 1]
	var keep_loadout: String = _gs.loadout_type_id
	_gs.loadout_type_id = ""
	# Ovaj test mjeri samo korpu; sjemenka sedmice (build 24 · E3) ima svoj test_weekly_seed.
	_gs.weekly_seed.active = false
	seed(11)
	var off := 0
	for i in 4000:
		if _gs.pick_run_seed_type(0.4, 0.24) == target:
			off += 1
	_gs.loadout_type_id = target
	seed(11)
	var on := 0
	var burst := 0
	for i in 4000:
		if _gs.pick_run_seed_type(0.4, 0.24) == target:
			on += 1
	seed(11)
	for i in 4000:
		if _gs.pick_random_run_seed_type() == target:
			burst += 1
	_gs.loadout_type_id = keep_loadout
	_gs.weekly_seed.active = true
	var typed: Array[String] = []
	var rar: Array[int] = []
	for t in pool:
		typed.append(str(t))
		rar.append(_gs.get_seed_rarity(str(t)))
	var want := RunBalance.type_share(typed, rar, target, 0.4, 0.24, target, 1.0 + GameState.LOADOUT_SEED_BONUS) * 4000.0
	assert_gt(on, off, "basket type should drop more often (off %d on %d)" % [off, on])
	assert_almost_eq(float(on), want, 4000.0 * 0.02, "basket share should follow the formula")
	assert_eq(burst, off, "Loot Burst outside a run ignores the basket")


## FIX-TEL-9g: korpa = izabrano sjeme pada tačno 20 % češće po nagradi, ostala sjemena isto kao bez
## korpe (razliku plaćaju coini).
func test_basket_plus_20_only_for_that_seed() -> void:
	var pool: Array[String] = ["a", "b", "c", "d"]
	var rar: Array[int] = [1, 1, 2, 3]
	var bonus := GameState.LOADOUT_SEED_BONUS
	assert_almost_eq(bonus, 0.20, 0.0001)
	for basket in ["a", "c", "d"]:
		var base_chance := 0.31
		var share := RunBalance.type_share(pool, rar, basket, 0.49, 0.48)
		var chance := RunBalance.basket_seed_chance(base_chance, share, bonus)
		for t in pool:
			var before := base_chance * RunBalance.type_share(pool, rar, t, 0.49, 0.48)
			var after := chance * RunBalance.type_share(pool, rar, t, 0.49, 0.48, basket, 1.0 + bonus)
			var want := before * (1.2 if t == basket else 1.0)
			assert_almost_eq(after, want, 0.000001, "basket %s, seed %s per reward" % [basket, t])
		assert_almost_eq(1.0 - chance, (1.0 - base_chance) - base_chance * share * bonus, 0.000001, "coins pay the difference")


func test_loadout_seed_chance_only_with_basket_in_pool() -> void:
	var pool: Array[String] = _gs.get_active_season_spawn_types()
	var keep_loadout: String = _gs.loadout_type_id
	_gs.loadout_type_id = ""
	assert_almost_eq(_gs.loadout_seed_chance(0.3, 0.49, 0.48), 0.3, 0.000001, "empty basket")
	_gs.loadout_type_id = "no_such_seed"
	assert_almost_eq(_gs.loadout_seed_chance(0.3, 0.49, 0.48), 0.3, 0.000001, "basket outside the season")
	var target: String = pool[pool.size() - 1]
	_gs.loadout_type_id = target
	var rar: Array[int] = []
	for t in pool:
		rar.append(_gs.get_seed_rarity(t))
	var share := RunBalance.type_share(pool, rar, target, 0.49, 0.48)
	assert_almost_eq(_gs.loadout_seed_chance(0.3, 0.49, 0.48), 0.3 * (1.0 + 0.2 * share), 0.000001, "basket in the season")
	_gs.loadout_type_id = keep_loadout
