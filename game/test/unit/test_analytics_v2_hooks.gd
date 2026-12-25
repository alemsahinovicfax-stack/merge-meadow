## Build 23 — analitika v2: mjesta u igri šalju prave bilješke (GameState.analytics_note) s pravim
## izvorom coina; kraj runa (čelo puta, Revive), ×2 iz reklame, Camp prodaja, upgrade boosta, Shop;
## kako je save učitan (za događaje o greškama) i marker sesije. Model: test_analytics_v2.gd.
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"
const MARKER := "user://test_session_marker.cfg"

var _notes: Array = []
var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.run_is_endless = false
	_gs.revive_used_this_run = false
	_gs.loot_doubled = false
	_gs.wallet_coins = 1000
	_notes.clear()
	_gs.analytics_note.connect(_on_note)


func after_each() -> void:
	_gs.analytics_note.disconnect(_on_note)
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	_gs.flower_extra_domain.invalidate()
	_gs.run_is_endless = false
	_gs.revive_used_this_run = false
	if FileAccess.file_exists(MARKER):
		DirAccess.remove_absolute(MARKER)
	super.after_each()
	_gs.load_player_save()


func _on_note(kind: String, data: Dictionary) -> void:
	_notes.append([kind, data.duplicate()])


func _of(kind: String) -> Array:
	return _notes.filter(func(n: Array) -> bool: return n[0] == kind).map(func(n: Array) -> Dictionary: return n[1])


func _coins() -> Array:
	return _of("coins").map(func(d: Dictionary) -> String: return "%s:%d" % [d.src, int(d.n)])


func test_coin_api_reports_source_and_sink() -> void:
	_gs._add_coins(5, "field")
	_gs._add_coins(0, "field")
	_gs._add_coins(3)
	assert_true(_gs._try_spend_coins(40, "look"))
	assert_false(_gs._try_spend_coins(999999, "season"), "not enough coins = nothing spent")
	assert_true(_gs._try_spend_coins(0, "shop"))
	assert_eq(_coins(), ["field:5", "other:3", "look:-40"])


func test_run_end_at_the_frontier_and_revive() -> void:
	_gs.level_path_domain.set_level(SID, 12)
	_gs.finish_run({"clover": 2}, 10, true, 20.0)
	var runs := _of("run")
	assert_eq(runs.size(), 1)
	var r: Dictionary = runs[0]
	assert_eq(int(r.level), 12)
	assert_eq(str(r.season), SID)
	assert_true(bool(r.failed))
	assert_false(bool(r.endless))
	assert_true(bool(r.counted))
	assert_true(bool(r.frontier))
	var half := int(_gs.last_run_coins)
	assert_eq(_coins(), ["run:%d" % half])
	_notes.clear()
	assert_true(_gs._apply_revive_clawback())
	assert_eq(_coins(), ["run:%d" % -half], "revive takes the half back from e_run")
	_notes.clear()
	_gs.finish_run({"clover": 4}, 10, false, 40.0)
	r = _of("run")[0]
	assert_false(bool(r.failed))
	assert_false(bool(r.counted), "end after revive: the fail was already counted")
	assert_true(bool(r.frontier))
	assert_eq(_gs.level_path_domain.level_of(SID), 13, "the pass moved Pip on")


## Build 24 (§ 8.1, `gb`): zlatni grmovi idu uz kraj runa; Revive nastavlja isti brojač, pa drugi
## kraj javi samo nove; novi run kreće od nule.
func test_golden_bushes_per_run_end_without_double_count_after_revive() -> void:
	_gs.level_path_domain.set_level(SID, 12)
	_gs.last_run_golden = 2
	_gs.finish_run({"clover": 2}, 10, true, 20.0)
	assert_eq(int(_of("run")[0].golden), 2)
	assert_true(_gs._apply_revive_clawback())
	_notes.clear()
	_gs.last_run_golden = 3
	_gs.finish_run({"clover": 4}, 10, false, 40.0)
	assert_eq(int(_of("run")[0].golden), 1, "after Revive: only the bush taken since the fail")
	_gs.begin_fresh_run()
	_notes.clear()
	_gs.last_run_golden = 1
	_gs.finish_run({"clover": 1}, 5, false, 30.0)
	assert_eq(int(_of("run")[0].golden), 1, "a new run counts from zero")


func test_replay_after_the_path_is_complete_is_not_frontier() -> void:
	_gs.level_path_domain.set_level(SID, LevelPathDomain.COMPLETE)
	_gs.finish_run({"clover": 1}, 5, false, 30.0)
	var r: Dictionary = _of("run")[0]
	assert_eq(int(r.level), LevelPathDomain.LEVELS)
	assert_false(bool(r.frontier))


func test_double_loot_coins_come_from_the_ad() -> void:
	_gs.level_path_domain.set_level(SID, 3)
	_gs.finish_run({"clover": 2}, 10, false, 30.0)
	_notes.clear()
	var before := int(_gs.last_run_coins)
	assert_true(_gs.double_loot_placeholder())
	assert_eq(_coins(), ["ad:%d" % before])


func test_chest_field_and_path_coin_sources() -> void:
	_gs.tutorial_complete = true
	_gs.last_daily_chest_day = ""
	_gs.claim_daily_chest()
	assert_eq(_coins(), ["chest:%d" % GameState.DAILY_CHEST_COINS])
	_notes.clear()
	_gs.level_path_domain.claimed.erase(SID)
	_gs.level_path_domain.set_level(SID, 6)
	var got: Dictionary = _gs.level_path_domain.claim(SID, 5)
	assert_false(got.is_empty(), "reward 5 is ready at level 6")
	assert_eq(_coins(), ["path:%d" % int(got.get("coins", 0))])
	_notes.clear()
	for spot in 8:
		var picked: Dictionary = _gs.field_pick(SID, spot, "clover")
		if int(picked.get("coins", -1)) >= 0:
			assert_eq(_coins(), ["field:%d" % int(picked.coins)])
			return
	pass_test("no ready field spot in this save — chest and path checked")


func test_camp_sales_report_counts_and_camp_coins() -> void:
	var flower := str(_gs.upgrade_flower_type(SID, 0))
	_gs.garden_crystal_stash = {flower: 3}
	assert_true(_gs.exchange_garden_crystal(flower, false))
	assert_eq(_of("camp_sale"), [{"flowers": 1, "seeds": 0}])
	assert_eq(_coins(), ["camp:%d" % int(_gs.crystal_exchange_coins_for_type(flower))])
	_notes.clear()
	_gs.seed_bag["clover"] = 20
	assert_true(_gs.exchange_seeds_from_bag("clover", false))
	var sale: Dictionary = _of("camp_sale")[0]
	assert_eq(int(sale.flowers), 0)
	assert_gt(int(sale.seeds), 0)
	assert_eq(_of("coins")[0].src, "camp")


func test_boost_upgrade_reports_track_level_and_coins() -> void:
	var row: Dictionary = _gs._upgrade_row(SID)
	row["twin"] = 0
	var flower := str(_gs.upgrade_flower_type(SID, 0))
	_gs.garden_crystal_stash = {flower: UiCamp.upgrade_flower_cost(0) + 5}
	_gs.wallet_coins = UiCamp.upgrade_coin_cost(0) + 7
	assert_true(_gs.try_upgrade_twin())
	assert_eq(_of("upgrade"), [{"track": "twin", "level": 1, "season": SID}])
	assert_eq(_coins(), ["upgrade:%d" % -UiCamp.upgrade_coin_cost(0)])


func test_season_and_look_spend_sinks() -> void:
	var next := str(_gs.next_locked_free_id())
	if next.is_empty():
		pass_test("no locked free season in this catalog")
		return
	var def := SeasonCatalog.get_def(next)
	_gs.wallet_coins = def.coins_cost + 10
	var types: Array = _gs.seasons_domain.star3_type_ids_for_season(SID)
	_gs.garden_crystal_stash = {str(types[0]): def.t3_flowers_required + 2}
	assert_true(_gs.can_unlock_free(next), "coins + ★3 flowers of the previous season")
	assert_true(_gs.unlock_free(next))
	assert_eq(_coins(), ["season:%d" % -def.coins_cost])
	_notes.clear()
	var look := ""
	for id in CosmeticCatalog.all_ids():
		if CosmeticCatalog.get_coin_cost(id) > 0 and not _gs.cosmetics.owns(id):
			look = id
			break
	if look.is_empty():
		return
	_gs.wallet_coins = CosmeticCatalog.get_coin_cost(look) + 1
	_gs.cosmetics.buy_with_coins(look)
	assert_eq(_coins(), ["look:%d" % -CosmeticCatalog.get_coin_cost(look)])
	assert_eq(_of("look_buy"), [{"it": look, "c": CosmeticCatalog.get_coin_cost(look)}], "look_buy note per item")


func test_shop_coin_sink_by_sku() -> void:
	var iap := get_node("/root/IAPManager")
	assert_eq(iap._coin_sink(MonetizationConfig.SKU_BOOSTER_LOOT_BURST), "shop")
	assert_eq(iap._coin_sink(MonetizationConfig.SKU_BOOSTER_MERGE_HINT), "shop")


# --- greške: save i marker ------------------------------------------------------------

func test_save_report_restored_from_backup() -> void:
	var text: String = _gs._build_save_text()
	var bak_before := _read(GameState.PLAYER_SAVE_BAK_PATH)
	DirAccess.remove_absolute(GameState.PLAYER_SAVE_PATH)
	_write(GameState.PLAYER_SAVE_BAK_PATH, text)
	assert_true(_gs.load_player_save())
	assert_eq(_gs.save_load_report, {"restored": "bak", "unreadable": ""})
	_restore(GameState.PLAYER_SAVE_BAK_PATH, bak_before)
	assert_true(_gs.load_player_save())
	assert_eq(_gs.save_load_report, {"restored": "", "unreadable": ""}, "a normal load clears the report")


func test_save_report_unreadable_is_quarantined() -> void:
	var bak_before := _read(GameState.PLAYER_SAVE_BAK_PATH)
	var tmp_before := _read(GameState.PLAYER_SAVE_TMP_PATH)
	_restore(GameState.PLAYER_SAVE_BAK_PATH, "")
	_restore(GameState.PLAYER_SAVE_TMP_PATH, "")
	_write(GameState.PLAYER_SAVE_PATH, "{ not json")
	var notice_before: bool = _gs.save_lost_notice
	assert_false(_gs.load_player_save())
	assert_engine_error_count(1, "corrupt json parse")
	assert_eq(_gs.save_load_report, {"restored": "", "unreadable": "quarantined"})
	_gs.save_lost_notice = notice_before
	for f in DirAccess.get_files_at("user://"):
		if str(f).begins_with("player_save.corrupt-"):
			DirAccess.remove_absolute("user://" + str(f))
	_restore(GameState.PLAYER_SAVE_BAK_PATH, bak_before)
	_restore(GameState.PLAYER_SAVE_TMP_PATH, tmp_before)


func test_session_marker() -> void:
	assert_eq(SessionMarker.read(MARKER), {"state": "", "build": 0}, "no file = clean")
	assert_false(SessionMarker.was_unclean(SessionMarker.read(MARKER)))
	assert_true(SessionMarker.write(SessionMarker.FOREGROUND, 23, MARKER))
	assert_eq(SessionMarker.read(MARKER), {"state": "fg", "build": 23})
	assert_true(SessionMarker.was_unclean(SessionMarker.read(MARKER)), "still fg at next start = unclean")
	SessionMarker.write(SessionMarker.BACKGROUND, 23, MARKER)
	assert_false(SessionMarker.was_unclean(SessionMarker.read(MARKER)), "paused / closed = clean")
	_write(MARKER, "garbage [[[")
	assert_eq(SessionMarker.read(MARKER), {"state": "", "build": 0}, "broken file = clean")


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## "" = fajl nije postojao → obriši ga.
func _restore(path: String, text: String) -> void:
	if text.is_empty():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	else:
		_write(path, text)
