## Build 24 § 8.8 (D9 + F2) — „sezona spremna" (scripts/economy/season_ready.gd): sljedeća
## besplatna sezona je spremna kad coini ≥ cijene i ★3 ≥ uslova; tačka na Home tabu dok igrač ne
## otvori karticu, vraća se tek poslije promjene stanja; poruka jednom po sezoni; plaćene nikad.
## Pod-plan: docs/06-production/build-24/journal-sezona.md.
extends "res://test/unit/game_state_test_base.gd"

const HomeNews := preload("res://scripts/ui/home_news.gd")
const SeasonReady := preload("res://scripts/economy/season_ready.gd")

const S2 := "frost_orchard"
const S3 := "lantern_meadow"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.skip_debug_season_unlock = true
	_gs.reset_seasons_to_s1()
	_gs.tutorial_complete = true
	_gs.last_daily_chest_day = _gs._today_key()
	_gs.wallet_coins = 0
	_gs.garden_crystal_stash = {}
	_gs.crystal_stash_domain.grown.clear()
	_gs.field_harvest.reset()
	_gs.level_path_domain.reset()
	_gs.cosmetics.mark_wardrobe_seen()
	_gs.season_ready.reset()


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


## Coini i ★3 prethodne besplatne sezone (uslov se broji u njenom ★3 cvijetu).
func _fund(season_id: String, coins: int, stars: int) -> void:
	var def: SeasonDef = _gs.get_season_def(season_id)
	var prev := SeasonCatalog.previous_free_id(def)
	_gs.wallet_coins = coins
	_gs.garden_crystal_stash = {}
	if not prev.is_empty() and stars > 0:
		_gs.garden_crystal_stash[_gs.seasons_domain.star3_type_id_for_season(prev)] = stars


func _req(season_id: String) -> Vector2i:
	var def: SeasonDef = _gs.get_season_def(season_id)
	return Vector2i(def.coins_cost, def.t3_flowers_required)


func test_requirements_match_the_design() -> void:
	assert_eq(_req(S2), Vector2i(2500, 40))
	assert_eq(_req(S3), Vector2i(4500, 45))
	assert_eq(_req("amber_canopy"), Vector2i(6500, 50))


func test_not_ready_without_enough_coins() -> void:
	var r := _req(S2)
	_fund(S2, r.x - 1, r.y)
	assert_eq(_gs.season_ready.ready_id(), "")
	assert_false(_gs.season_ready.dot_on())
	assert_false(HomeNews.reasons().has(HomeNews.SEASON_READY))


func test_not_ready_without_enough_stars() -> void:
	var r := _req(S2)
	_fund(S2, r.x, r.y - 1)
	assert_eq(_gs.season_ready.ready_id(), "")
	assert_false(HomeNews.reasons().has(HomeNews.SEASON_READY))


func test_ready_when_both_are_met() -> void:
	var r := _req(S2)
	_fund(S2, r.x, r.y)
	assert_eq(_gs.season_ready.ready_id(), S2, "same rule as the Unlock button")
	assert_true(_gs.can_unlock_free(S2))
	assert_true(_gs.season_ready.is_ready(S2))
	assert_true(_gs.season_ready.dot_on())
	assert_true(_gs.season_ready.dot_on(S2))
	assert_false(_gs.season_ready.dot_on(S3), "only the next free season")
	assert_true(HomeNews.reasons().has(HomeNews.SEASON_READY), "Home tab dot")


func test_home_dot_waits_for_the_tutorial() -> void:
	var r := _req(S2)
	_fund(S2, r.x, r.y)
	_gs.tutorial_complete = false
	assert_false(HomeNews.reasons().has(HomeNews.SEASON_READY))


func test_opening_the_card_turns_the_dot_off() -> void:
	var r := _req(S2)
	_fund(S2, r.x, r.y)
	assert_true(_gs.season_ready.mark_seen(S2), "first open counts")
	assert_false(_gs.season_ready.mark_seen(S2), "second open changes nothing")
	assert_false(_gs.season_ready.dot_on())
	assert_false(HomeNews.reasons().has(HomeNews.SEASON_READY))
	assert_true(_gs.season_ready.is_ready(S2), "still ready, just seen")


func test_mark_seen_ignores_a_season_that_is_not_ready() -> void:
	_fund(S2, 0, 0)
	assert_false(_gs.season_ready.mark_seen(S2))
	assert_true(_gs.season_ready.seen.is_empty())


func test_dot_comes_back_after_the_state_changes() -> void:
	var r := _req(S2)
	_fund(S2, r.x, r.y)
	_gs.season_ready.mark_seen(S2)
	_gs.wallet_coins = r.x - 1
	assert_false(_gs.season_ready.dot_on(), "not ready any more")
	assert_true(_gs.season_ready.seen.is_empty(), "seen forgotten when the season stops being ready")
	_gs.wallet_coins = r.x
	assert_true(_gs.season_ready.dot_on(), "ready again: the dot is back")


func test_toast_once_per_season() -> void:
	var r := _req(S2)
	_fund(S2, r.x, r.y)
	assert_eq(_gs.season_ready.take_toast(), S2)
	assert_eq(_gs.season_ready.take_toast(), "", "only once")
	_gs.wallet_coins = 0
	assert_eq(_gs.season_ready.take_toast(), "")
	_gs.wallet_coins = r.x
	assert_eq(_gs.season_ready.take_toast(), "", "once per season, even after the state changes")
	assert_eq(SeasonReady.toast_text("Frost Orchard"), "Frost Orchard is ready to unlock!")


func test_no_toast_when_nothing_is_ready() -> void:
	assert_eq(_gs.season_ready.take_toast(), "")
	assert_true(_gs.season_ready.toasted.is_empty())


func test_next_season_after_an_unlock() -> void:
	(_gs.seasons_domain.unlocked as Array).append(S2)
	var r := _req(S3)
	_fund(S3, r.x, r.y)
	assert_eq(_gs.season_ready.ready_id(), S3)
	assert_eq(_gs.season_ready.take_toast(), S3)
	_fund(S3, r.x, r.y - 1)
	assert_eq(_gs.season_ready.ready_id(), "", "★3 of Frost Orchard count for Lantern Meadow")


func test_paid_themes_are_never_ready() -> void:
	for def in SeasonCatalog.free_defs_sorted():
		if not (_gs.seasons_domain.unlocked as Array).has(def.id):
			(_gs.seasons_domain.unlocked as Array).append(def.id)
	_gs.wallet_coins = 999999
	assert_eq(_gs.season_ready.ready_id(), "", "every free season unlocked")
	for def in SeasonCatalog.paid_defs():
		assert_false(_gs.season_ready.is_ready(def.id), def.id)
		assert_false(_gs.season_ready.dot_on(def.id), def.id)
		assert_false(_gs.season_ready.mark_seen(def.id), def.id)
	assert_eq(_gs.season_ready.take_toast(), "")
	assert_false(HomeNews.reasons().has(HomeNews.SEASON_READY))


func test_save_keys_round_trip() -> void:
	var r := _req(S2)
	_fund(S2, r.x, r.y)
	_gs.season_ready.mark_seen(S2)
	_gs.season_ready.take_toast()
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_eq(data.get(SeasonReady.SAVE_KEY), {S2: true})
	assert_eq(data.get(SeasonReady.TOAST_KEY), {S2: true})
	_gs.season_ready.reset()
	_gs._apply_save_dict(data)
	assert_true(bool(_gs.season_ready.seen.get(S2, false)), "seen survives a restart")
	assert_true(bool(_gs.season_ready.toasted.get(S2, false)), "toast survives a restart")
	assert_false(_gs.season_ready.dot_on())


func test_old_or_broken_save_is_empty() -> void:
	_gs.season_ready.apply_from_save({})
	assert_true(_gs.season_ready.seen.is_empty())
	assert_true(_gs.season_ready.toasted.is_empty())
	_gs.season_ready.apply_from_save({SeasonReady.SAVE_KEY: "junk", SeasonReady.TOAST_KEY: [1, 2]})
	assert_true(_gs.season_ready.seen.is_empty())
	assert_true(_gs.season_ready.toasted.is_empty())
	_gs.season_ready.apply_from_save({SeasonReady.SAVE_KEY: {S2: false, S3: true}})
	assert_eq(_gs.season_ready.seen, {S3: true}, "false entries dropped")
