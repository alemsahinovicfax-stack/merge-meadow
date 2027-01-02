extends SceneTree

## Build 22 P12 (vlasnik 2026-12-23): tab Home u donjem meniju ima tačku dok na Homeu nešto čeka —
## na pravom hubu, svaki izvor sam upali tačku i njegovo rješenje je ugasi (hub osvježava 1 × u s):
##  · Basket: vrjednije neviđeno sjeme → otvoren picker (viđeno);
##  · Boosts: nadogradnja se može kupiti → nema više coina;
##  · Gift: dnevni poklon spreman → otvoren;
##  · Pip: Pip na polju drži poklon (build 23 · G4) → uzet;
##  · berba: izrasli ★3 na polju AKTIVNE sezone (broj = cvjetovi koje polje stvarno nudi) → ubrani;
##    izrasli cvjetovi druge sezone ne pale tačku;
##  · Build 24 § 8.8: sljedeća besplatna sezona spremna → tačka; otvorena kartica → ugašena;
##  · tačka Home taba svjetluca (pojas) kao tab Flowers; Journal tab s brojačem ★3 nagrada isto
##    svjetluca, brojač ostaje na vrhu.
## Pokretanje: godot --headless --path game -s res://scripts/dev/home_tab_news_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const NEWS := "res://scripts/ui/home_news.gd"
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## Hub osvježava tačke jednom u sekundi; rok je za spor računar (katalog #95), ne očekivano vrijeme.
## Rok tačke u sekundama IGRE (hub je osvježava jednom u sekundi vremena procesa): pod opterećenjem
## (test od 372 s) 6 s pravog vremena je bilo premalo, a vrijeme igre ostaje jednako strogo (#145).
const DOT_SEC := 6.0

var _backup := ""
var _failed := false
var _gs: Node
var _news: GDScript
var _hub: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("home_tab_news_smoke: %s" % msg)


func _home_tab() -> Node:
	return (_hub.get("_tabs") as Array)[MetaHubPages.MAIN]


func _reasons() -> Array:
	return _news.call("reasons")


## Hub osvježava tačke jednom u sekundi — čeka do DOT_SEC sekundi igre da tačka dođe u stanje `want`.
func _expect_dot(want: bool, label: String) -> void:
	if await SmokeWait.until_game(func() -> bool: return bool(_home_tab().call("is_badge_dot_on")) == want, DOT_SEC):
		return
	var tab := _home_tab()
	_fail("%s: Home tab dot should be %s (reasons %s, any %s, dot_on %s, count %d, gift %s)" % [label, "on" if want else "off", _reasons(),
		_news.call("any"), tab.get("_dot_on"), int(tab.call("get_badge_count")), _gs.call("can_claim_daily_chest")])


func _expect_only(reason: String, label: String) -> void:
	var got := _reasons()
	if got != [reason]:
		_fail("%s: reasons should be [%s], got %s" % [label, reason, got])
	await _expect_dot(true, label)


func _all_off() -> void:
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	(_gs.get("daily_gift") as Object).set("pip_day", str(_gs.call("_today_key")))
	(_gs.get("daily_gift") as Object).set("last_seen_day", str(_gs.call("_today_key")))
	(_gs.get("daily_gift") as Object).set("comeback_days", 0)
	_gs.set("wallet_coins", 0)
	_gs.set("garden_crystal_stash", {})
	_gs.set("loadout_type_id", "")
	(_gs.get("crystal_stash_domain").grown as Dictionary).clear()
	(_gs.get("field_harvest") as Object).call("reset")
	(_gs.get("cosmetics") as Object).call("mark_wardrobe_seen")
	_goals_all_claimed()


## Build 23 · G1: dnevni zadaci su ovdje sav pokupljeni, da berba / run u testu ne upali „goals"
## (taj izvor ima svoj test: daily_goals_smoke).
func _goals_all_claimed() -> void:
	_gs.call("ensure_daily_goals")
	var dg: Object = _gs.get("daily_goals")
	for g in (dg.get("goals") as Array):
		g["p"] = int(g["t"])
		g["c"] = true
	dg.set("bonus_claimed", true)


func _pick_all(season_id: String) -> void:
	var spots: Array = UiSeasons.spots(season_id)
	var pool: Array = (_gs.call("get_season_def", season_id) as Object).get("seed_type_ids")
	for i in spots.size():
		var spec: Array = spots[i]
		_gs.call("field_pick", season_id, i, str(pool[clampi(int(spec[3]), 0, pool.size() - 1)]))


func _field_ready_flowers(stage: Node) -> int:
	var field: Node = stage.get_node("%SeasonField")
	var n := 0
	for c in field.get_children():
		if c.has_method("is_ready_to_pick") and bool(c.call("is_ready_to_pick")):
			n += 1
	return n


func _run() -> void:
	_gs = root.get_node("GameState")
	_news = load(NEWS) as GDScript
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	(_gs.get("seasons_domain").get("unlocked") as Array).append("frost_orchard")
	_gs.call("set_active_season", "country_bloom")
	_gs.call("mark_tutorial_complete")
	_all_off()
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	# Build 23 (d): čeka da hub stvarno bude tu (pod punim CPU-om i 20+ s), ne fiksnih 2,5 s.
	var home: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if home == null:
		_fail("hub did not load")
		CampSmokeUtil.restore_save(self, _backup)
		quit(1)
		return
	_hub = current_scene
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	# Polje otvoreno do kraja (otkrivanje gotovo, prima tapove), pa postavka ispočetka.
	await SmokeWait.until(func() -> bool:
		return bool(_gs.get("home_season_field_open")) and bool(stage.get_node("%SeasonField").call("is_harvest_on")), 30.0)
	_all_off()
	if not _reasons().is_empty():
		_fail("setup: nothing should wait on Home, got %s" % _reasons())
	await _expect_dot(false, "setup")

	# 1 · Basket: korpa nosi Clover, picker nudi Tulip (r2) koji igrač nije vidio.
	_gs.set("seed_unlock_index", 3)
	_gs.set("lifetime_seeds_collected", {"clover": 5, "tulip": 2})
	_gs.set("loadout_type_id", "clover")
	_gs.set("basket_seen", {"clover": true})
	await _expect_only("basket", "basket")
	_gs.call("mark_basket_seen", str(_gs.call("upgrade_sheet_season_id")))
	await _expect_dot(false, "basket seen")

	# 2 · Boosts: dovoljno coina i cvijeća za prvi nivo.
	var sid := str(_gs.call("upgrade_sheet_season_id"))
	var stash := {}
	for lvl in 2:
		stash[str(_gs.call("upgrade_flower_type", sid, lvl))] = 99
	_gs.set("garden_crystal_stash", stash)
	# Cvijeće u stashu raste i na polju — uberi ga, da Boosts bude jedini razlog.
	_pick_all("country_bloom")
	_gs.set("wallet_coins", 100000)
	await _expect_only("boosts", "boosts")
	var dot: NotifyDot = _home_tab().call("badge_dot")
	if not dot.has_shimmer() or not dot.is_moving():
		_fail("Home tab dot should breathe and shimmer like the Flowers tab")
	_gs.set("wallet_coins", 0)
	await _expect_dot(false, "boosts unaffordable")

	# 3 · Gift: novi dan.
	_gs.set("last_daily_chest_day", "")
	await _expect_only("gift", "gift")
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	await _expect_dot(false, "gift opened")

	# 3b · Pip drži poklon na polju (build 23 · G4) → uzet.
	(_gs.get("daily_gift") as Object).set("pip_day", "")
	await _expect_only("pip_gift", "pip gift")
	_gs.call("claim_pip_gift")
	_gs.set("wallet_coins", 0)
	await _expect_dot(false, "pip gift taken")

	# 4 · Berba na polju aktivne sezone. Stash iz Boostsa (Tulip, Sunflower) se broji kao izraslo
	# cvijeće — bez njega Sunflower ostaje zemlja, pa livada nije puna i vijenac (build 23 · D3,
	# meadow_trophy_smoke) ne pali svoj razlog.
	_gs.set("garden_crystal_stash", {})
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	for tp in ["clover", "daisy", "buttercup", "tulip", "pumpkin"]:
		grown[tp] = 3
	(_gs.get("field_harvest") as Object).call("reset")
	stage.call("close_season_field", false)
	await SmokeWait.until(func() -> bool: return not bool(_gs.get("home_season_field_open")), 15.0)
	stage.call("open_season_field", "country_bloom", false)
	# Polje gradi izrasle cvjetove poslije otvaranja: čeka dok ne ponudi koliko HomeNews broji
	# (ako se nikad ne slože, test i dalje pada).
	var want := int(_news.call("harvest_ready_count", "country_bloom"))
	await SmokeWait.until(func() -> bool: return want > 0 and _field_ready_flowers(stage) == want, 30.0)
	var shown := _field_ready_flowers(stage)
	if want <= 0 or want != shown:
		_fail("harvest: HomeNews counts %d ready blooms, the field offers %d" % [want, shown])
	await _expect_only("harvest", "harvest")
	_pick_all("country_bloom")
	_gs.set("wallet_coins", 0)
	if int(_news.call("harvest_ready_count", "country_bloom")) != 0:
		_fail("harvest: everything picked, count should be 0")
	await _expect_dot(false, "harvest picked")
	# Izrasli cvjetovi druge sezone (Frost Orchard) ne pale tačku dok je aktivna Country Bloom.
	for tp in _gs.call("get_season_def", "frost_orchard").get("seed_type_ids"):
		grown[str(tp)] = 3
	if int(_news.call("harvest_ready_count", "frost_orchard")) <= 0:
		_fail("harvest: Frost Orchard should have ready blooms for this check")
	if _reasons().has("harvest"):
		_fail("harvest: another season's blooms must not light the Home tab")
	await _expect_dot(false, "other season's blooms")

	# 5 · Journal: brojač ★3 nagrada svjetluca kao tačka, brojač ostaje na vrhu.
	var kept: Dictionary = _gs.get("collection_kept_tiers")
	kept["clover"] = 3
	(_gs.get("journal_t3_claimed") as Dictionary).erase("clover")
	var jtab: Node = (_hub.get("_tabs") as Array)[MetaHubPages.COLLECTION]
	await SmokeWait.until_game(func() -> bool:
		return int(jtab.call("get_badge_count")) >= 1 and bool(jtab.call("is_shimmering")), DOT_SEC)
	if int(jtab.call("get_badge_count")) < 1:
		_fail("Journal: a ★3 reward waiting should show the counter")
	if not bool(jtab.call("is_shimmering")):
		_fail("Journal: the tab with a counter should shimmer (P12)")
	if bool(jtab.call("is_badge_dot_on")):
		_fail("Journal: no dot next to the counter")

	# 5b · Build 24 § 8.8: sljedeća besplatna sezona (Lantern Meadow) spremna — coini + ★3 Frost
	# Orcharda → tačka; kartica otvorena (viđena) → tačka se gasi. Stash ostaje za korak 6 (Boosts).
	var stash_before: Dictionary = (_gs.get("garden_crystal_stash") as Dictionary).duplicate()
	_all_off()
	var s3_def: Object = _gs.call("get_season_def", "lantern_meadow")
	var frost_star3 := str(_gs.get("seasons_domain").call("star3_type_id_for_season", "frost_orchard"))
	_gs.set("garden_crystal_stash", {frost_star3: int(s3_def.get("t3_flowers_required"))})
	_gs.set("wallet_coins", int(s3_def.get("coins_cost")))
	await _expect_only("season_ready", "season ready")
	(_gs.get("season_ready") as Object).call("mark_seen", "lantern_meadow")
	await _expect_dot(false, "season card opened")
	_gs.set("wallet_coins", 0)
	_gs.set("garden_crystal_stash", stash_before)

	# 6 · Reduce motion: tačka stoji (bez pojasa i disanja). Cvijeće za Boosts nazad (4 ga je skinuo).
	_gs.set("garden_crystal_stash", stash)
	_gs.set("wallet_coins", 100000)
	await _expect_dot(true, "boosts again")
	var ui_settings := load("res://scripts/visual/ui_settings.gd") as GDScript
	var v: Dictionary = ui_settings.call("load_settings")
	v["reduce_motion"] = true
	ui_settings.call("apply", v)
	await SmokeWait.until_game(func() -> bool: return not dot.is_moving(), 3.0)
	if dot.is_moving():
		_fail("Reduce motion: the Home tab dot should stand still")

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("home_tab_news_smoke FAILED")
		quit(1)
		return
	print("home_tab_news_smoke OK")
	quit(0)
