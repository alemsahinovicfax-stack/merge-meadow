## Build 24 (B1): zlatni grm — raspored (level 25–50 %, nikad u tutorijalu; Endless 45 / 105 / 165 …),
## nagrada (najrjeđa otključana vrsta u poolu sezone + 5 coina, korpa ne utiče), Revive prenos,
## pečat na kraju runa. Run (spawn, najava, let, naljepnica): run_golden_bush_smoke.
extends "res://test/unit/game_state_test_base.gd"

const BONUS := preload("res://scripts/run/run_bonus.gd")
const SID := "country_bloom"

var _season_before: String = ""
var _unlock_before: int = 0
var _loadout_before: String = ""


func before_each() -> void:
	super.before_each()
	_season_before = _gs.active_season_id
	_unlock_before = int(_gs.seed_unlock_index)
	_loadout_before = str(_gs.loadout_type_id)
	_gs.active_season_id = SID


func after_each() -> void:
	_gs.active_season_id = _season_before
	_gs.seed_unlock_index = _unlock_before
	_gs.loadout_type_id = _loadout_before
	_gs.last_run_golden = 0
	_gs.last_run_twins = 0
	_gs.last_loot_multiplier = 1.0
	super.after_each()
	_gs.load_player_save()


func test_level_time_is_inside_25_to_50_percent() -> void:
	assert_almost_eq(RunBalance.golden_bush_level_at(60.0, 0.0), 15.0, 0.001)
	assert_almost_eq(RunBalance.golden_bush_level_at(60.0, 1.0), 30.0, 0.001)
	assert_almost_eq(RunBalance.golden_bush_level_at(90.0, 0.5), 33.75, 0.001)
	for i in 50:
		var roll := float(i) / 49.0
		var at := RunBalance.golden_bush_level_at(80.0, roll)
		assert_true(at >= 80.0 * 0.25 - 1e-4 and at <= 80.0 * 0.50 + 1e-4, "%.2f s is in 25–50 %% of 80 s" % at)
	assert_almost_eq(RunBalance.golden_bush_level_at(60.0, -3.0), 15.0, 0.001, "roll is clamped")
	assert_almost_eq(RunBalance.golden_bush_level_at(60.0, 9.0), 30.0, 0.001, "roll is clamped")


func test_level_plan_is_one_bush_and_never_in_the_tutorial() -> void:
	var p: Variant = BONUS.GoldenPlan.new()
	p.start_level(60.0, false, 0.5)
	assert_almost_eq(p.next_at, 22.5, 0.001)
	assert_false(p.is_due(22.4))
	assert_true(p.is_due(22.5))
	p.spawned(22.5)
	assert_eq(p.seen, 1)
	assert_eq(p.next_at, INF, "only one golden bush per level run")
	assert_false(p.is_due(59.0))
	var tut: Variant = BONUS.GoldenPlan.new()
	tut.start_level(60.0, true, 0.5)
	assert_eq(tut.next_at, INF, "never in the first (tutorial) run")
	assert_false(tut.is_due(1e9))


func test_chance_is_one_hundred_percent() -> void:
	assert_eq(RunBalance.GOLDEN_BUSH_CHANCE, 1.0, "§ 11.3: golden bush is guaranteed once per level")
	var p: Variant = BONUS.GoldenPlan.new()
	p.start_level(60.0, false, 0.0, 0.999)
	assert_lt(p.next_at, INF, "any chance roll still gives the bush")


func test_endless_schedule_45_then_every_60() -> void:
	assert_eq(RunBalance.golden_bush_endless_at(0), 45.0)
	assert_eq(RunBalance.golden_bush_endless_at(1), 105.0)
	assert_eq(RunBalance.golden_bush_endless_at(2), 165.0)
	var p: Variant = BONUS.GoldenPlan.new()
	p.start_endless()
	assert_eq(p.next_at, 45.0)
	p.spawned(45.0)
	assert_eq(p.next_at, 105.0)
	# Grm na ekranu je zakasnio zlatni (izašao tek u 110 s) — sljedeći je i dalje po rasporedu.
	p.spawned(110.0)
	assert_eq(p.next_at, 165.0)
	# Dugo zakašnjenje ne daje dva zaredom.
	p.spawned(240.0)
	assert_eq(p.next_at, 285.0)
	assert_eq(p.seen, 3)


func test_plan_survives_revive_dict() -> void:
	var p: Variant = BONUS.GoldenPlan.new()
	p.start_level(60.0, false, 0.2)
	p.spawned(20.0)
	p.taken = 1
	var q: Variant = BONUS.GoldenPlan.new()
	q.from_dict(p.to_dict())
	assert_eq(q.next_at, INF, "Revive in a level never gives a second golden bush")
	assert_eq(q.taken, 1)
	var e: Variant = BONUS.GoldenPlan.new()
	e.start_endless()
	e.spawned(45.0)
	var e2: Variant = BONUS.GoldenPlan.new()
	e2.from_dict(e.to_dict())
	assert_true(e2.endless)
	assert_eq(e2.next_at, 105.0, "Endless schedule goes on after Revive")


func test_rarest_type_picks_highest_rarity_among_ties() -> void:
	var pool: Array[String] = ["clover", "daisy", "tulip", "sunflower"]
	var rar: Array[int] = [1, 1, 2, 2]
	assert_eq(RunBalance.rarest_type(pool, rar, 0.0), "tulip")
	assert_eq(RunBalance.rarest_type(pool, rar, 0.99), "sunflower")
	var only: Array[String] = ["clover"]
	var r1: Array[int] = [1]
	assert_eq(RunBalance.rarest_type(only, r1, 0.7), "clover", "at the very start ★1 is the rarest")
	var empty: Array[String] = []
	var r0: Array[int] = []
	assert_eq(RunBalance.rarest_type(empty, r0, 0.5), "")


func test_game_state_pick_follows_unlocks() -> void:
	_gs.seed_unlock_index = 0
	assert_eq(_gs.golden_bush_seed_type(0.5), "clover")
	_gs.seed_unlock_index = 3  # tulip (★2) unlocked, sunflower / pumpkin not yet
	for i in 10:
		assert_eq(_gs.golden_bush_seed_type(float(i) / 10.0), "tulip", "★2 when ★3 is locked")
	_gs.seed_unlock_index = 4
	var seen := {}
	for i in 20:
		seen[_gs.golden_bush_seed_type(float(i) / 20.0)] = true
	assert_eq(seen.size(), 2, "both ★2 types can come")
	assert_true(seen.has("tulip") and seen.has("sunflower"))
	_gs.seed_unlock_index = 5
	assert_eq(_gs.golden_bush_seed_type(0.3), "pumpkin")


func test_never_a_locked_star3() -> void:
	for idx in [0, 1, 2, 3, 4]:
		_gs.seed_unlock_index = idx
		for i in 25:
			var t: String = _gs.golden_bush_seed_type(float(i) / 25.0)
			assert_true(_gs.is_seed_type_unlocked(t), "%s must be unlocked (index %d)" % [t, idx])
			assert_ne(t, "pumpkin", "★3 pumpkin is locked at index %d" % idx)


func test_basket_does_not_change_the_pick() -> void:
	_gs.seed_unlock_index = 5
	_gs.loadout_type_id = "clover"
	assert_eq(_gs.loadout_boost_type(), "clover")
	for i in 10:
		assert_eq(_gs.golden_bush_seed_type(float(i) / 10.0), "pumpkin")


func test_reward_numbers() -> void:
	assert_eq(RunBalance.GOLDEN_BUSH_SEEDS, 1)
	assert_eq(RunBalance.GOLDEN_BUSH_COINS, 5)
	assert_eq(RunBalance.combo_coins(RunBalance.GOLDEN_BUSH_COINS, 2), 8, "combo turns the 5 coins into 8")


func test_reward_bush_keeps_golden_fields_for_revive() -> void:
	var b := RewardBush.new().setup(0, SID, {"kind": "seed", "amount": 1, "type_id": "tulip", "variant": 7, "golden": true, "coins": 8})
	assert_true(b.golden)
	assert_eq(b.bonus_coins, 8)
	var d := b.reward_dict()
	assert_true(bool(d.get("golden", false)))
	assert_eq(int(d.get("coins", 0)), 8)
	var c := RewardBush.new().setup(0, SID, d)
	assert_true(c.golden)
	assert_eq(c.bonus_coins, 8)
	assert_eq(c.reward_type_id, "tulip")
	var plain := RewardBush.new().setup(1, SID, {"kind": "coin", "amount": 4, "variant": 1})
	assert_false(plain.golden)
	assert_false(plain.reward_dict().has("golden"))
	b.free()
	c.free()
	plain.free()


func test_golden_art_exists_for_every_shape() -> void:
	for shape in UiRun.BUSH_SHAPES:
		for part in ["back", "front"]:
			var path := UiRun.bush_texture_path(RewardBush.GOLDEN_LOOK, part, shape)
			assert_true(ResourceLoader.exists(path), path)
	assert_true(ResourceLoader.exists(UiRun.bush_texture_path(RewardBush.GOLDEN_LOOK, "leaf")))
	assert_not_null(RewardBush.glow_texture())


func test_golden_bush_draws_golden_leaves_and_its_flower() -> void:
	var b := RewardBush.new().setup(1, SID, {"kind": "seed", "amount": 1, "type_id": "tulip", "variant": 2, "golden": true, "coins": 5})
	add_child_autofree(b)
	var look: Dictionary = b.look()
	var tex: Texture2D = look["back"]
	assert_not_null(tex)
	assert_true(tex.resource_path.contains("bush_golden_"), "golden leaves, not %s" % tex.resource_path)
	assert_eq(b.drawn_pieces().size(), 1, "the reward flower peeks out")


func test_loot_stamp_says_golden_bush() -> void:
	assert_eq(UiPopups.S_GOLDEN_ONE, "1 golden bush")
	_gs.last_loot_multiplier = 1.0
	_gs.last_run_twins = 2
	_gs.last_run_golden = 1
	assert_eq(_stamp(), "2 twins · 1 golden bush")
	_gs.last_run_twins = 0
	_gs.last_run_golden = 3
	assert_eq(_stamp(), "3 golden bushes")
	_gs.last_run_golden = 0
	assert_eq(_stamp(), "")


func test_fresh_run_clears_golden_and_carry() -> void:
	_gs.last_run_golden = 2
	_gs.carry_run_bonus = {"combo": {"streak": 3}}
	_gs.begin_fresh_run()
	assert_eq(_gs.last_run_golden, 0)
	assert_eq((_gs.carry_run_bonus as Dictionary).size(), 0)


func test_long_stamp_drops_golden_part_first() -> void:
	var tray := RewardTray.new()
	tray.setup(880.0, [], "", "Loot Boost ×1.25 · 12 twins · 1 golden bush")
	var shown := tray.shown_boost_text()
	assert_true(shown.begins_with("Loot Boost ×1.25"))
	assert_lte(UiPopups.text_w(900, 38, shown) + 44.0, 880.0 - 62.0, "stamp fits the tray")
	tray.setup(880.0, [], "", "2 twins · 1 golden bush")
	assert_eq(tray.shown_boost_text(), "2 twins · 1 golden bush", "short stamp stays whole")
	tray.free()


## LootScreen.get_boost_stamp bez ulaska u stablo (čita samo GameState).
func _stamp() -> String:
	var loot: Control = preload("res://scripts/ui/loot_screen.gd").new()
	var s := str(loot.call("get_boost_stamp"))
	loot.free()
	return s
