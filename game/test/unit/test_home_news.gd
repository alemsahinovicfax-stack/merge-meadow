## Build 22 P12 — tačka na tabu Home u donjem meniju (scripts/ui/home_news.gd): svaki izvor sam
## pali tačku i gasi se kad se riješi; berba gleda samo polje izabrane sezone.
## Tabela: docs/06-production/build-22/P12-automerge-tekst-tacke.md § 4.
extends "res://test/unit/game_state_test_base.gd"

const HomeNews := preload("res://scripts/ui/home_news.gd")

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.skip_debug_season_unlock = true
	_gs.reset_seasons_to_s1()
	(_gs.seasons_domain.unlocked as Array).append("frost_orchard")
	_gs.set_active_season("country_bloom")
	_gs.home_season_field_id = "country_bloom"
	_gs.tutorial_complete = true
	_gs.last_daily_chest_day = _gs._today_key()
	# Build 23 (G4): Pipov poklon danas već uzet — ne pali tačku u ostalim testovima.
	_gs.daily_gift.pip_day = _gs._today_key()
	# Build 23 (G3): danas viđen, bez poklona za povratak.
	_gs.daily_gift.last_seen_day = _gs._today_key()
	_gs.daily_gift.comeback_days = 0
	_gs.wallet_coins = 0
	_gs.garden_crystal_stash = {}
	_gs.loadout_type_id = ""
	_gs.seed_unlock_index = 0
	_gs.lifetime_seeds_collected = {}
	_gs.crystal_stash_domain.grown.clear()
	_gs.field_harvest.reset()
	_gs.level_path_domain.reset()
	_gs.cosmetics.mark_wardrobe_seen()
	# Build 23 · G1: Daily Goals bez napretka (pravi save može imati nagradu koja čeka).
	_gs.daily_goals.reset()


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func test_nothing_waiting_no_dot() -> void:
	assert_eq(HomeNews.reasons(), [] as Array[String], "clean Home: no reason")
	assert_false(HomeNews.any())


func test_gift_lights_until_opened() -> void:
	_gs.last_daily_chest_day = ""
	assert_eq(HomeNews.reasons(), ["gift"] as Array[String])
	_gs.last_daily_chest_day = _gs._today_key()
	assert_false(HomeNews.any(), "opened today: off")


func test_goal_reward_lights_until_claimed() -> void:
	_gs.ensure_daily_goals()
	var g: Dictionary = _gs.daily_goals.goals[0]
	_gs.daily_goals.note(str(g.k), int(g.t))
	assert_eq(HomeNews.reasons(), ["goals"] as Array[String])
	_gs.claim_daily_goal(0)
	assert_false(HomeNews.any(), "claimed: off")


func test_gift_waits_for_the_tutorial() -> void:
	_gs.last_daily_chest_day = ""
	_gs.tutorial_complete = false
	assert_false(HomeNews.reasons().has("gift"), "no gift dot before the tutorial is done")


## Build 23 (G4): Pip drži poklon na polju → tačka dok ga igrač ne uzme (i ne prije tutorijala).
func test_pip_gift_lights_until_taken() -> void:
	_gs.daily_gift.pip_day = ""
	assert_eq(HomeNews.reasons(), ["pip_gift"] as Array[String])
	_gs.tutorial_complete = false
	assert_false(HomeNews.reasons().has("pip_gift"), "no Pip gift dot before the tutorial is done")
	_gs.tutorial_complete = true
	_gs.claim_pip_gift()
	assert_false(HomeNews.reasons().has("pip_gift"), "taken: off")


func test_boost_lights_while_affordable() -> void:
	var sid: String = HomeNews.season()
	_gs.garden_crystal_stash = {_gs.upgrade_flower_type(sid, 0): 99}
	_gs.wallet_coins = 100000
	assert_true(HomeNews.boost_ready(sid))
	assert_true(HomeNews.reasons().has("boosts"))
	_gs.wallet_coins = 0
	assert_false(HomeNews.reasons().has("boosts"), "not enough coins: off")


func test_harvest_only_counts_the_selected_season() -> void:
	for tp in (_gs.get_season_def("frost_orchard") as SeasonDef).seed_type_ids:
		_gs.crystal_stash_domain.grown[str(tp)] = 3
	assert_gt(HomeNews.harvest_ready_count("frost_orchard"), 0, "Frost Orchard has blooms ready")
	assert_eq(HomeNews.harvest_ready_count("country_bloom"), 0)
	assert_false(HomeNews.reasons().has("harvest"), "another season's blooms do not light Home")
	for tp in (_gs.get_season_def("country_bloom") as SeasonDef).seed_type_ids:
		_gs.crystal_stash_domain.grown[str(tp)] = 3
	assert_true(HomeNews.reasons().has("harvest"), "blooms of the selected season light Home")


func test_harvest_clears_when_picked() -> void:
	var sid := "country_bloom"
	var pool: Array[String] = (_gs.get_season_def(sid) as SeasonDef).seed_type_ids
	for tp in pool:
		_gs.crystal_stash_domain.grown[tp] = 3
	var spots: Array = UiSeasons.spots(sid)
	for i in spots.size():
		var spec: Array = spots[i]
		_gs.field_pick(sid, i, pool[clampi(int(spec[3]), 0, pool.size() - 1)])
	assert_eq(HomeNews.harvest_ready_count(sid), 0, "all picked: nothing ready")
	assert_false(HomeNews.reasons().has("harvest"))
