## U3b · Boosts (shop-boosters/spec.md § 2, plan-ugradnje § 6.6b): tekstovi nivoa iz funkcija igre,
## red ispod dugmeta (Same price … / Uses flowers saved for … / Top level), kupovina iz Shopa i s Homea
## je ISTA funkcija (isti nivo, ista sezona — upgrade_sheet_season_id), `upgrade` (→ boost_up) tačno
## jednom po kupovini, a put u Camp (BoostMissingRoute.shortfall) je prazan kad ništa ne fali.
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"

var _notes: Array = []
var _state_before: Variant
var _field_open_before: bool = false


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_field_open_before = _gs.home_season_field_open
	_gs.home_season_field_open = false
	_notes.clear()
	_gs.analytics_note.connect(_on_note)


func after_each() -> void:
	_gs.analytics_note.disconnect(_on_note)
	_gs.home_season_field_open = _field_open_before
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()
	_gs.load_player_save()


func _on_note(kind: String, data: Dictionary) -> void:
	_notes.append([kind, data.duplicate()])


func _upgrades() -> Array:
	return _notes.filter(func(n: Array) -> bool: return n[0] == "upgrade").map(func(n: Array) -> Dictionary: return n[1])


## Nivo traka u sezoni sheeta (Magnet / Loot aktivne sezone žive u magnet_level / multiplier_level).
func _set_level(track: String, level: int) -> void:
	var row: Dictionary = _gs._upgrade_row(SID)
	row[track] = level
	if track == "magnet":
		_gs.magnet_level = level
	elif track == "loot":
		_gs.multiplier_level = level


func _rich() -> void:
	var stash := {}
	for lv in UiCamp.UP_LEVELS:
		stash[str(_gs.upgrade_flower_type(SID, lv))] = 99
	_gs.garden_crystal_stash = stash
	_gs.wallet_coins = 100000


func _broke() -> void:
	_gs.garden_crystal_stash = {}
	_gs.wallet_coins = 0


# --- tekstovi nivoa ---


func test_level_values_follow_the_game_and_grow_with_level() -> void:
	for lv in range(1, UiCamp.UP_LEVELS + 1):
		assert_eq(UiBoosts.level_text("magnet", lv), "reach %d" % int(_gs.get_magnet_radius_for_level(lv)))
		assert_eq(UiBoosts.level_text("twin", lv), "%d%% pairs" % int(round(UiCamp.twin_chance(lv) * 100.0)))
		assert_eq(UiBoosts.level_text("loot", lv), "loot ×%s" % str(UiHomeField.loot_multiplier(lv)))
		assert_eq(UiBoosts.level_text("automerge", lv), "every %ds" % int(UiCamp.auto_merge_interval(lv)))
		if lv > 1:
			assert_gt(UiBoosts.magnet_reach(lv), UiBoosts.magnet_reach(lv - 1), "Magnet reach grows")
			assert_gt(UiBoosts.twin_percent(lv), UiBoosts.twin_percent(lv - 1), "Twin chance grows")
			assert_gt(UiBoosts.loot_mult(lv), UiBoosts.loot_mult(lv - 1), "Loot multiplier grows")
			assert_lt(UiBoosts.merge_every(lv), UiBoosts.merge_every(lv - 1), "Auto Merge gets faster")


func test_tag_and_now_texts() -> void:
	for track in GameState.UPGRADE_TRACKS:
		assert_eq(UiBoosts.tag_text(track, 0), UiBoosts.S_OFF, "%s Lv 0 tag" % track)
		assert_eq(UiBoosts.tag_text(track, 2), "Lv 2 · %s" % UiBoosts.level_text(track, 2))
	# Magnet ima osnovni domet i bez boosta; ostali su „off".
	assert_eq(UiBoosts.now_text("magnet", 0), "reach %d" % UiBoosts.magnet_reach(0))
	assert_eq(UiBoosts.now_text("twin", 0), UiBoosts.S_OFF_LOWER)
	assert_eq(UiBoosts.preview_say("automerge", 3, 1),
		"Preview: Lv 3, a pair every %ds · Now every %ds" % [UiBoosts.merge_every(3), UiBoosts.merge_every(1)])
	assert_string_contains(UiBoosts.stage_label("automerge", SID), UiBoosts.S_ARENA)
	assert_string_contains(UiBoosts.stage_label("magnet", SID), UiBoosts.S_RUN)


# --- red ispod dugmeta ---


func test_fine_text_names_the_other_place() -> void:
	_rich()
	_set_level("twin", 0)
	var shop := UiBoosts.fine_text("twin", SID, UiBoosts.FROM_SHOP)
	var home := UiBoosts.fine_text("twin", SID, UiBoosts.FROM_HOME)
	assert_true(shop.begins_with(UiBoosts.upgrade_to_text("twin", 1)), shop)
	assert_true(shop.ends_with(UiBoosts.S_SAME_PRICE_SHOP), "from the Shop: same price as on Home — %s" % shop)
	assert_true(home.ends_with(UiBoosts.S_SAME_PRICE_HOME), "from Home: same price as in the Shop — %s" % home)
	assert_eq(UiBoosts.upgrade_to_text("automerge", 2), "Upgrade to Lv 2: a pair every %ds." % UiBoosts.merge_every(2))


func test_fine_text_at_top_level() -> void:
	_rich()
	_set_level("twin", UiCamp.UP_LEVELS)
	assert_eq(UiBoosts.fine_text("twin", SID, UiBoosts.FROM_SHOP), "Top level. Each season has its own Twin Seeds level.")


## Odluka 17: kupovina koja zadire u ★3 rezervu sljedeće besplatne sezone kaže „Uses flowers saved
## for <sezona>." (isti uslov kao napomena Home sheeta, GameState.upgrade_uses_kept_flowers).
func test_fine_text_kept_note() -> void:
	var next := str(_gs.next_locked_free_id())
	var star3 := str(_gs.star3_type_id_for_season(SID))
	var reserve := int(_gs.upgrade_flower_reserve(star3))
	if next.is_empty() or reserve <= 0:
		pass_test("no ★3 reserve in this catalog")
		return
	var star3_level := -1
	for lv in UiCamp.UP_LEVELS:
		if str(_gs.upgrade_flower_type(SID, lv)) == star3:
			star3_level = lv
			break
	assert_gt(star3_level, -1, "some level is paid with the ★3 flower")
	for track in GameState.UPGRADE_TRACKS:
		_set_level(track, UiCamp.UP_LEVELS)
	_set_level("magnet", star3_level)
	var cost := UiCamp.upgrade_flower_cost(star3_level)
	_gs.wallet_coins = 100000
	_gs.garden_crystal_stash = {star3: cost + reserve - 1}
	var note := UiBoosts.kept_note("magnet", SID)
	var def: SeasonDef = _gs.get_season_def(next)
	assert_eq(note, UiHomeField.S_UPGRADE_USES_KEPT % def.display_name + ".")
	assert_true(UiBoosts.fine_text("magnet", SID, UiBoosts.FROM_SHOP).ends_with(note))
	assert_true(_gs.upgrade_uses_kept_flowers(SID), "same rule as the Home sheet note")
	_gs.garden_crystal_stash = {star3: cost + reserve}
	assert_eq(UiBoosts.kept_note("magnet", SID), "", "enough left for the next season = no note")
	assert_false(_gs.upgrade_uses_kept_flowers(SID))


# --- kupovina ---


func test_try_buy_is_the_home_purchase_once_per_level() -> void:
	for track in GameState.UPGRADE_TRACKS:
		_rich()
		_set_level(track, 0)
		_notes.clear()
		var season := str(_gs.upgrade_sheet_season_id())
		assert_true(UiBoosts.try_buy(track), "%s Lv 1 from the Shop / preview" % track)
		assert_eq(_gs.get_upgrade_level(track, season), 1)
		assert_eq(_upgrades(), [{"track": track, "level": 1, "season": season}], "one boost_up per purchase")
		# Home cijena zove GameState direktno — isti nivo, ista sezona.
		var home_ok: bool
		match track:
			"magnet":
				home_ok = _gs.try_upgrade_magnet("")
			"loot":
				home_ok = _gs.try_upgrade_multiplier("")
			"twin":
				home_ok = _gs.try_upgrade_twin()
			_:
				home_ok = _gs.try_upgrade_automerge()
		assert_true(home_ok, "%s Lv 2 from Home" % track)
		assert_eq(_gs.get_upgrade_level(track, season), 2, "%s: both places raise the same level" % track)
		assert_eq(_upgrades().size(), 2)


func test_sheet_season_follows_the_open_field() -> void:
	_rich()
	assert_eq(str(_gs.upgrade_sheet_season_id()), SID)
	_set_level("twin", 0)
	assert_true(UiBoosts.try_buy("twin"))
	assert_eq(_gs.get_upgrade_level("twin", SID), 1)


func test_nothing_bought_without_resources() -> void:
	for track in GameState.UPGRADE_TRACKS:
		_broke()
		_set_level(track, 0)
		_notes.clear()
		assert_false(UiBoosts.try_buy(track), "%s: no flowers, no coins" % track)
		assert_eq(_gs.get_upgrade_level(track, SID), 0)
		assert_eq(_upgrades(), [])
		assert_false(BoostMissingRoute.shortfall(track).is_empty(), "%s: the Camp route knows what is missing" % track)
		_rich()
		assert_true(BoostMissingRoute.shortfall(track).is_empty(), "%s: nothing missing = no route" % track)
		_set_level(track, UiCamp.UP_LEVELS)
		_broke()
		assert_true(BoostMissingRoute.shortfall(track).is_empty(), "%s: max level = no route" % track)
