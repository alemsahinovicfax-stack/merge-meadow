## Build 23 · D3 — sezonski trofej (vijenac pune livade): polje je puno tek kad svih 13 mjesta
## izraste; nagrada (MeadowTrophyDomain.COINS) se uzima jednom po sezoni; berba ne kvari trofej;
## save / load i stari save bez ključa; tačka na tabu Home dok nagrada čeka.
## Plan: docs/06-production/build-23/ember-fen-trofej.md § D3.
extends "res://test/unit/game_state_test_base.gd"

const HomeNews := preload("res://scripts/ui/home_news.gd")
const SID := "country_bloom"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.skip_debug_season_unlock = true
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.home_season_field_id = SID
	_gs.tutorial_complete = true
	_gs.last_daily_chest_day = _gs._today_key()
	_gs.wallet_coins = 0
	_gs.garden_crystal_stash = {}
	_gs.loadout_type_id = ""
	_gs.crystal_stash_domain.grown.clear()
	_gs.field_harvest.reset()
	_gs.level_path_domain.reset()
	_gs.meadow_trophies.reset()
	_gs.cosmetics.mark_wardrobe_seen()


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func _pool(sid: String) -> Array[String]:
	return (_gs.get_season_def(sid) as SeasonDef).seed_type_ids


func _grow_all(sid: String, n: int = 1) -> void:
	for tp in _pool(sid):
		_gs.crystal_stash_domain.grown[tp] = n


func test_every_season_has_13_spots_covering_all_six_flowers() -> void:
	for def in SeasonCatalog.free_defs_sorted() + SeasonCatalog.paid_defs():
		var spots: Array = UiSeasons.spots(def.id)
		assert_eq(spots.size(), 13, "%s has 13 meadow spots" % def.id)
		var used := {}
		for spec in spots:
			used[int((spec as Array)[3])] = true
		assert_eq(used.size(), def.seed_type_ids.size(), "%s: every flower of the season has a spot" % def.id)


func test_empty_meadow_is_not_complete() -> void:
	assert_eq(_gs.meadow_grown(SID), Vector2i(0, 13))
	assert_false(_gs.is_meadow_complete(SID))
	assert_false(_gs.meadow_trophy_ready(SID))
	assert_eq(_gs.claim_meadow_trophy(SID), 0, "nothing to claim on an empty meadow")
	assert_eq(_gs.wallet_coins, 0)


func test_one_missing_flower_keeps_the_wreath_away() -> void:
	var pool := _pool(SID)
	for i in pool.size() - 1:
		_gs.crystal_stash_domain.grown[pool[i]] = 5
	var g: Vector2i = _gs.meadow_grown(SID)
	assert_lt(g.x, 13, "a flower that was never grown leaves soil")
	assert_false(_gs.is_meadow_complete(SID))
	assert_eq(_gs.claim_meadow_trophy(SID), 0)


func test_full_meadow_pays_once() -> void:
	_grow_all(SID)
	assert_eq(_gs.meadow_grown(SID), Vector2i(13, 13))
	assert_true(_gs.is_meadow_complete(SID))
	assert_true(_gs.meadow_trophy_ready(SID))
	assert_eq(_gs.claim_meadow_trophy(SID), MeadowTrophyDomain.COINS)
	assert_eq(_gs.wallet_coins, MeadowTrophyDomain.COINS)
	assert_false(_gs.meadow_trophy_ready(SID), "claimed: no longer waiting")
	assert_true(_gs.is_meadow_complete(SID), "the wreath itself stays")
	assert_eq(_gs.claim_meadow_trophy(SID), 0, "second claim pays nothing")
	assert_eq(_gs.wallet_coins, MeadowTrophyDomain.COINS)


func test_each_season_has_its_own_trophy() -> void:
	_grow_all(SID)
	_grow_all("frost_orchard")
	assert_eq(_gs.claim_meadow_trophy(SID), MeadowTrophyDomain.COINS)
	assert_true(_gs.meadow_trophy_ready("frost_orchard"), "claiming one season leaves the other waiting")
	assert_eq(_gs.claim_meadow_trophy("frost_orchard"), MeadowTrophyDomain.COINS)


func test_harvest_and_selling_do_not_take_the_trophy_away() -> void:
	_grow_all(SID)
	var pool := _pool(SID)
	var spots: Array = UiSeasons.spots(SID)
	for i in spots.size():
		var spec: Array = spots[i]
		_gs.field_pick(SID, i, pool[clampi(int(spec[3]), 0, pool.size() - 1)])
	_gs.garden_crystal_stash = {}
	assert_true(_gs.is_meadow_complete(SID), "picked spots are still grown")
	assert_true(_gs.meadow_trophy_ready(SID))


func test_ember_fen_has_a_trophy_too() -> void:
	_grow_all("ember_fen")
	assert_true(_gs.is_meadow_complete("ember_fen"))
	assert_eq(_gs.claim_meadow_trophy("ember_fen"), MeadowTrophyDomain.COINS)


func test_save_round_trip_and_old_save() -> void:
	_grow_all(SID)
	_gs.claim_meadow_trophy(SID)
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_true((data.get("meadow_trophies", {}) as Dictionary).has(SID), "claim is written to the save")
	_gs.meadow_trophies.reset()
	assert_true(_gs.meadow_trophy_ready(SID), "reset: waiting again")
	_gs._apply_save_dict(data)
	assert_false(_gs.meadow_trophy_ready(SID), "loaded: claimed stays claimed")
	# Stari save (prije builda 23) nema ključ → ništa nije uzeto.
	var old := data.duplicate(true)
	old.erase("meadow_trophies")
	_gs._apply_save_dict(old)
	assert_true(_gs.meadow_trophies.claimed.is_empty())
	# Pokvaren ključ ne ruši učitavanje.
	var d := MeadowTrophyDomain.new(null)
	d.apply_from_save({"meadow_trophies": ["junk"]})
	assert_true(d.claimed.is_empty())
	d.apply_from_save({"meadow_trophies": {"": 5, "frost_orchard": 0}})
	assert_eq(d.claimed.keys(), ["frost_orchard"])
	assert_true(d.is_claimed("frost_orchard"))


func test_home_tab_dot_until_claimed() -> void:
	assert_false(HomeNews.reasons().has(HomeNews.TROPHY))
	_grow_all(SID)
	assert_true(HomeNews.reasons().has(HomeNews.TROPHY), "a full meadow with a reward lights Home")
	_gs.claim_meadow_trophy(SID)
	assert_false(HomeNews.reasons().has(HomeNews.TROPHY), "claimed: off")


func test_home_tab_dot_waits_for_the_tutorial() -> void:
	_gs.tutorial_complete = false
	_grow_all(SID)
	assert_false(HomeNews.reasons().has(HomeNews.TROPHY))


func test_trophy_is_small_next_to_the_economy() -> void:
	# Jednokratno po sezoni; svih 8 zajedno manje od prve besplatne sezone (2500 coina + ★3).
	var seasons := SeasonCatalog.free_defs_sorted().size() + SeasonCatalog.paid_defs().size()
	assert_eq(seasons, 8, "8 meadows")
	assert_lte(MeadowTrophyDomain.COINS * seasons, 2500)
	assert_gte(MeadowTrophyDomain.COINS, 100, "worth a tap")


## greske-katalog #134: vijenac jedne sezone čeka ulaz (prepare_pop = alpha 0), a igrač za to vrijeme
## otvori polje druge sezone. Stari ulaz odustane (druga sezona), pa je novi vijenac ostajao
## nevidljiv (alpha 0) do kraja sesije, iako tačke na Homeu i kartici gore.
func test_badge_shows_again_when_the_season_changes_during_its_pop() -> void:
	var badge := MeadowTrophyBadge.new()
	badge.setup(SID, true)
	badge.prepare_pop()
	assert_almost_eq(badge.modulate.a, 0.0, 0.001, "waiting for its pop: hidden")
	badge.setup("frost_orchard", false)
	assert_almost_eq(badge.modulate.a, 1.0, 0.001, "another season's wreath is visible")
	assert_eq(badge.scale, Vector2.ONE)
	badge.prepare_pop()
	badge.setup("frost_orchard", false)
	assert_almost_eq(badge.modulate.a, 0.0, 0.001, "same season: its own pop is still on the way")
	badge.free()
