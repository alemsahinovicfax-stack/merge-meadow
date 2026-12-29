extends SceneTree

## Build 23 · E1 (docs/06-production/build-23/ember-fen-trofej.md): Ember Fen, osma livada, od
## ponude do kraja puta — kako ga igrač vidi (v1: kupovina za coine, IAP isključen):
##  0. podaci: plaćena tema, nije zaključana ni „soon", 10000 coina, osma i zadnja po redu, 6 cvjetova;
##  1. Camp: sljedeća ponuda je Ember s cijenom 10000 (bez coina „short");
##  2. Shop · Seasons, PRAVI dodir (InputEventScreenTouch): premalo coina → „Need N more coins",
##     ništa skinuto; s cijenom dva dodira → Ember je tvoj, novčanik tačno 10000 manji, aktivna sezona;
##  3. ▶ Play na kartici (dodir) → Home s otvorenim poljem Embera; Themes kartica „active", nije
##     prigušena; Play vodi na Level Path;
##  4. polje: kit Embera, 13 mjesta; izrastao ★3 se bere dodirom (coini u novčanik); tačka na tabu
##     Home gori dok berba čeka i gasi se kad je nema;
##  5. Level Path: 25 levela, Ember kreće od levela 1, sanduk 5 čeka;
##  6. Boostovi: 4 trake (Magnet, Loot, Twin/Basket, Auto Merge) plaćaju se cvijećem Embera; Magnet 1 kupljen;
##  7. Journal: grupa Embera prva (aktivna), 6 cvjetova;
##  8. Arena: tema ember_fen_arena, iz vreće se sipa sjeme Embera;
##  9. run: tema ember_fen_run, prepreke i grmovi Embera, kraj runa vraća plijen Embera u vreću.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/ember_fen_smoke.gd
## S MM_OUT=<folder> (prozor van ekrana, bez --headless) snimi svaki korak puta; MM_TAG = sufiks (npr. 16x9).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## Shop i Journal samo kroz sonde (U0a, plan-ugradnje § 5.3): U1 / U4 mijenjaju svoju sondu.
const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")
const SeasonsProbe := preload("res://scripts/dev/shop_probes/seasons_probe.gd")
const JournalProbe := preload("res://scripts/dev/shop_probes/journal_probe.gd")
## Hub osvježava tačke jednom u sekundi vremena procesa — rok u sekundama IGRE (#115, #145).
const DOT_GAME_SEC := 3.0
## home_news.gd zove GameState → učitava se u _run (katalog #108).
const NEWS := "res://scripts/ui/home_news.gd"
const HARVEST := "harvest"
const SID := "ember_fen"
const SKU := "season_pack_ember_fen"
const PRICE := 10000
const OTHER_THEMES := ["moonlit_warren", "coral_tide", "starfall_glade"]
const NEED := "Need %s more coins"

var _backup := ""
var _failed := false
var _gs: Node
var _iap: Node
var _am: Node
var _hub: Node
var _host: Node
var _roster: Array = []
var _news: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("ember_fen_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


## Dodir prstom na polje: pritisak i puštanje u istom frejmu (#115) — polje broji tap samo do
## TAP_MS (650 ms po satu), a pod opterećenjem pritisak držan 2 frejma postane „držanje" (#145).
func _tap_field(c: Control) -> void:
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	_touch(at, true)
	_touch(at, false)
	await _frames(4)


## Nijedan komad nagrade (ScatterBurst) nije u zraku.
func _bursts_idle(n: Node) -> bool:
	if n is ScatterBurst and (n as ScatterBurst).active_pieces() > 0:
		return false
	for c in n.get_children():
		if not _bursts_idle(c):
			return false
	return true


## Pravi dodir na sredinu kontrole (koordinate platna, kao prst).
func _tap_control(c: Control) -> void:
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	_touch(at, true)
	await _frames(2)
	_touch(at, false)
	await _frames(4)


func _page(index: int) -> Node:
	return _host.get_node_or_null("Page_%d" % index)


func _go(index: int) -> void:
	_hub.call("go_to_page", index, false)
	await SmokeWait.until(func() -> bool: return _page(index) != null, 90.0)
	await _frames(12)


func _capture(name: String) -> void:
	var out := OS.get_environment("MM_OUT")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(_hub) and _hub.is_inside_tree():
		_hub.call("refresh_top_bar")  # brojač coina na slici = novčanik
	await _frames(2)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	var tag := OS.get_environment("MM_TAG")
	root.get_texture().get_image().save_png(out.path_join(name + ("_" + tag if not tag.is_empty() else "") + ".png"))
	print("ember_fen_smoke: captured %s" % name)


func _reasons() -> Array:
	return _news.call("reasons")


func _home_dot_on() -> bool:
	return bool((_hub.get("_tabs") as Array)[MetaHubPages.MAIN].call("is_badge_dot_on"))


func _expect_dot(want: bool, label: String) -> void:
	if await SmokeWait.until_game(func() -> bool: return _home_dot_on() == want, DOT_GAME_SEC):
		return
	_fail("%s: Home tab dot should be %s (reasons %s)" % [label, "on" if want else "off", _reasons()])


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_news = load(NEWS) as GDScript
	_iap = root.get_node("IAPManager")
	_am = root.get_node_or_null("AudioManager")
	MonetizationConfig.iap_override = 0
	await process_frame
	_check_data()
	if not _failed:
		_setup_player()
		await _check_hub()
	if not _failed:
		await _check_run()
	MonetizationConfig.iap_override = -1
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("ember_fen_smoke FAILED")
		quit(1)
		return
	print("ember_fen_smoke OK")
	quit(0)


# --- 0. podaci ---

func _check_data() -> void:
	var def: SeasonDef = SeasonCatalog.get_def(SID)
	if def == null:
		_fail("Ember Fen has no season def")
		return
	_roster = def.seed_type_ids.duplicate()
	if not def.is_paid() or def.iap_product_id != SKU:
		_fail("Ember Fen should be a paid theme sold as %s (got '%s')" % [SKU, def.iap_product_id])
	if bool(_gs.call("is_test_locked_season", SID)):
		_fail("Ember Fen must not be test-locked in build 23")
	if UiSeasons.is_soon(SID):
		_fail("Ember Fen kit must not say coming soon")
	if not bool(_iap.call("is_coin_offer", SKU)) or int(_iap.call("get_coin_price", SKU)) != PRICE:
		_fail("Ember Fen should be a coin offer for %d (got %d)" % [PRICE, int(_iap.call("get_coin_price", SKU))])
	var all := SeasonCatalog.all_defs()
	if all.size() != 8 or all[all.size() - 1].id != SID:
		_fail("Ember Fen should be the 8th and last season (%d seasons)" % all.size())
	var paid := SeasonCatalog.paid_defs()
	if paid.is_empty() or paid[paid.size() - 1].id != SID:
		_fail("Ember Fen should be the last theme in paid order")
	if _roster.size() != 6:
		_fail("Ember Fen should grow 6 flowers, has %d" % _roster.size())
	for t in _roster:
		if SeedCatalog.season_id_for(str(t)) != SID:
			_fail("%s should belong to Ember Fen" % t)
	var spots: Array = UiSeasons.spots(SID)
	var kinds := {}
	for s in spots:
		kinds[int((s as Array)[3])] = true
	if spots.size() != 13 or kinds.size() != 6:
		_fail("Ember field should have 13 spots for all 6 flowers (%d spots, %d kinds)" % [spots.size(), kinds.size()])


## Igrač na čistom saveu: tutorijal gotov, 4 besplatne sezone i 3 teme, bez coina i stasha,
## bez ičega što pali tačku na Home tabu (dnevni sanduk uzet, Looks viđen).
func _setup_player() -> void:
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", false)
	_gs.call("reset_seasons_to_s1")
	_gs.call("clear_owned_paid_seasons")
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	for id in OTHER_THEMES:
		if not bool(_gs.call("grant_paid_season", id)):
			_fail("could not grant %s" % id)
	_gs.call("set_active_season", "amber_canopy")
	_gs.call("mark_tutorial_complete")
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	# Build 23 · G4 / G3: Pip na čistom saveu drži poklon (razlog `pip_gift`) — integracija.
	var gift := _gs.get("daily_gift") as Object
	gift.set("pip_day", str(_gs.call("_today_key")))
	gift.set("last_seen_day", str(_gs.call("_today_key")))
	gift.set("comeback_days", 0)
	# Build 23 · G1: današnji zadaci već pokupljeni — berba u testu ne smije upaliti razlog `goals`.
	_gs.call("ensure_daily_goals")
	var dg := _gs.get("daily_goals") as Object
	for g in (dg.get("goals") as Array):
		g["p"] = int(g["t"])
		g["c"] = true
	dg.set("bonus_claimed", true)
	_gs.set("wallet_coins", 10)
	_gs.set("garden_crystal_stash", {})
	_gs.set("seed_bag", {})
	_gs.set("loadout_type_id", "")
	(_gs.get("crystal_stash_domain").grown as Dictionary).clear()
	(_gs.get("field_harvest") as Object).call("reset")
	(_gs.get("meadow_trophies") as Object).call("reset")
	(_gs.get("level_path_domain") as Object).call("reset")
	(_gs.get("cosmetics") as Object).call("mark_wardrobe_seen")
	if str(_gs.call("next_unowned_paid_id")) != SID:
		_fail("with 3 themes owned the next theme should be Ember Fen, got %s" % _gs.call("next_unowned_paid_id"))


# --- 1–8 u hubu ---

func _check_hub() -> void:
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		_fail("hub did not load")
		return
	_hub = get_nodes_in_group("meta_hub")[0]
	_host = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	await _check_camp()
	if not _failed:
		await _check_shop_purchase()
	if not _failed:
		await _check_home_field()
	if not _failed:
		_check_level_path()
		_check_boosts()
	if not _failed:
		await _check_journal()
	if not _failed:
		await _check_arena()


func _check_camp() -> void:
	await _go(MetaHubPages.CAMP)
	var camp := _page(MetaHubPages.CAMP)
	var card: Control = camp.get_node("%SeasonLinkCard")
	camp.call("refresh_for_meta_hub")
	await _frames(4)
	if not card.visible or not bool(card.call("is_paid")) or str(card.call("get_season_id")) != SID:
		_fail("Camp card should offer Ember Fen (shows %s)" % card.call("get_season_id"))
		return
	if str(card.call("get_paid_button_state")) != "short":
		_fail("Camp with 10 coins should be short, got %s" % card.call("get_paid_button_state"))
	_gs.set("wallet_coins", PRICE)
	card.call("refresh")
	await _frames(2)
	if str(card.call("get_paid_button_state")) != "price" or str(card.call("get_price_text")) != UiChrome.format_count(PRICE):
		_fail("Camp button should read %s, got %s / %s" % [UiChrome.format_count(PRICE),
				card.call("get_paid_button_state"), card.call("get_price_text")])
	await _capture("ember_1_camp_ponuda")
	_gs.set("wallet_coins", 10)
	card.call("refresh")


func _check_shop_purchase() -> void:
	await _go(MetaHubPages.SHOP)
	var shop := _page(MetaHubPages.SHOP)
	if shop == null or not shop.has_method("get_season_card"):
		_fail("Shop page missing")
		return
	ShopProbe.select_tab(shop, "seasons", false)
	ShopProbe.refresh(shop)
	await _frames(6)
	if SeasonsProbe.card(shop, SKU) == null:
		_fail("Shop · Seasons should offer Ember Fen")
		return
	var btn := SeasonsProbe.buy_control(shop, SKU)
	var page := ShopProbe.page(shop, "seasons")
	page.ensure_control_visible(btn)
	await _frames(4)
	if not page.get_global_rect().encloses(btn.get_global_rect()):
		# Pod --frame-delay 80 / 250 ne pada (nije trajanje frejma); ispis za sljedeći put (#145).
		_fail("Ember buy button should be on screen after scrolling to it (page %s, button %s, scroll %d / %d, tab %s)" % [
				page.get_global_rect(), btn.get_global_rect(), page.scroll_vertical,
				int(page.get_v_scroll_bar().max_value), ShopProbe.active_tab(shop)])
		return
	# Premalo coina: dodir → pilula, ništa skinuto ni dato.
	if SeasonsProbe.state(shop, SKU) != "coins.short":
		_fail("Ember with 10 coins should be coins.short, got %s" % SeasonsProbe.state(shop, SKU))
		return
	await _tap_control(btn)
	var want := NEED % UiChrome.format_count(PRICE - 10)
	if ShopProbe.need_text(shop) != want:
		_fail("short touch should show '%s', got '%s'" % [want, ShopProbe.need_text(shop)])
	if int(_gs.get("wallet_coins")) != 10 or (_gs.get("owned_paid_seasons") as Array).has(SID):
		_fail("short touch must not spend or grant")
	# S cijenom: prvi dodir naoruža potvrdu, drugi kupi.
	_gs.set("wallet_coins", PRICE + 7)
	ShopProbe.refresh(shop)
	await _frames(4)
	if SeasonsProbe.state(shop, SKU) != "coins.buy":
		_fail("Ember with enough coins should be coins.buy, got %s" % SeasonsProbe.state(shop, SKU))
		return
	await _capture("ember_2_shop_cijena")
	await _tap_control(btn)
	await _capture("ember_3_shop_potvrda")
	if SeasonsProbe.state(shop, SKU) != "coins.confirm" or int(_gs.get("wallet_coins")) != PRICE + 7:
		_fail("first touch should only arm the confirm (%s)" % SeasonsProbe.state(shop, SKU))
		return
	await _tap_control(btn)
	await _frames(4)
	if not (_gs.get("owned_paid_seasons") as Array).has(SID):
		_fail("second touch should buy Ember Fen")
		return
	if int(_gs.get("wallet_coins")) != 7:
		_fail("wallet should be exactly %d lower (7 left), got %d" % [PRICE, int(_gs.get("wallet_coins"))])
	if str(_gs.get("active_season_id")) != SID or not bool(_gs.call("is_season_playable", SID)):
		_fail("bought Ember Fen should be playable and active (active %s)" % _gs.get("active_season_id"))
	if SeasonsProbe.state(shop, SKU) != "play":
		_fail("bought card should show ▶ Play, got %s" % SeasonsProbe.state(shop, SKU))
		return
	# ▶ Play dodirom → Home s poljem Embera.
	btn = SeasonsProbe.buy_control(shop, SKU)
	await _tap_control(btn)
	await SmokeWait.until(func() -> bool:
		return int(_hub.call("current_page_index")) == MetaHubPages.MAIN and bool(_gs.get("home_season_field_open")), 15.0)


func _check_home_field() -> void:
	if int(_hub.call("current_page_index")) != MetaHubPages.MAIN:
		_fail("▶ Play should bring the player Home (page %d)" % int(_hub.call("current_page_index")))
	var menu := _page(MetaHubPages.MAIN)
	var stage: Node = menu.get_node("%SeasonStage")
	if not bool(_gs.get("home_season_field_open")):
		_fail("▶ Play in the Shop should open the Ember field on Home")
		stage.call("open_season_field", SID, false)
		await SmokeWait.until(func() -> bool: return bool(_gs.get("home_season_field_open")), 15.0)
	var field: Control = stage.get_node("%SeasonField")
	if str(field.get("_open_season_id")) != SID or not bool(field.call("has_kit")):
		_fail("open field should be Ember's kit (got %s)" % field.get("_open_season_id"))
		return
	if int(field.call("get_meadow_spot_count")) != 13:
		_fail("Ember field should have 13 spots, got %d" % int(field.call("get_meadow_spot_count")))
	var status := str(stage.call("card_status", SID))
	if status != "active":
		_fail("Home · Themes card for Ember should be active, got %s" % status)
	var content: Node = stage.call("get_card_content")
	if content != null and content.has_method("is_dim") and bool(content.call("is_dim")):
		_fail("Ember card must not be dimmed like coming soon")
	await _capture("ember_4_home_polje")
	if str(stage.call("play_action")) != "path":
		_fail("Play on the open Ember field should lead to the Level Path, got %s" % stage.call("play_action"))
	await _expect_dot(false, "fresh Ember, nothing to harvest")
	# Pet od šest vrsta izraste (zadnja ostaje zemlja — bez vijenca, da tačka ima samo berbu).
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	for i in _roster.size() - 1:
		grown[str(_roster[i])] = 1
	field.call("refresh_growth")
	# Polje gradi izrasle cvjetove poslije refresh_growth: čeka spreman cvijet (rok = gornja granica).
	await SmokeWait.until(func() -> bool:
		for n in field.get_children():
			if str(n.name).begins_with("MeadowSpot_") and n.has_method("is_ready_to_pick") and bool(n.call("is_ready_to_pick")):
				return true
		return false, 15.0)
	if not _reasons().has(HARVEST):
		_fail("grown Ember blooms should wait for harvest (reasons %s)" % _reasons())
	if bool(_gs.call("is_meadow_complete", SID)):
		_fail("one flower kind missing: the meadow is not complete")
	await _expect_dot(true, "Ember harvest waiting")
	await _capture("ember_5_berba_tacka")
	# Berba pravim dodirom.
	var ready: Control = null
	for n in field.get_children():
		if str(n.name).begins_with("MeadowSpot_") and n.has_method("is_ready_to_pick") and bool(n.call("is_ready_to_pick")):
			ready = n as Control
			break
	if ready == null:
		_fail("no ready Ember bloom on the field")
		return
	field.call("_stop_wander")
	var before := int(_gs.get("wallet_coins"))
	await _tap_field(ready)
	if int(_gs.get("wallet_coins")) <= before:
		_fail("touching a ready Ember bloom should pay coins")
	# Ostatak berbe → nema razloga, tačka se gasi.
	var spots: Array = UiSeasons.spots(SID)
	for i in spots.size():
		var spec: Array = spots[i]
		var tp := str(_roster[clampi(int(spec[3]), 0, _roster.size() - 1)])
		if grown.has(tp):
			_gs.call("field_pick", SID, i, tp)
	# Let nagrade od dodira sleti prije nego što test vrati novčanik.
	await SmokeWait.until(func() -> bool: return _bursts_idle(root), 15.0)
	_gs.set("wallet_coins", 7)
	if _reasons().has(HARVEST):
		_fail("after the harvest nothing should wait (reasons %s)" % _reasons())
	await _expect_dot(false, "Ember harvested")


func _check_level_path() -> void:
	if LevelPathDomain.LEVELS != 25:
		_fail("Level Path should have 25 levels, has %d" % LevelPathDomain.LEVELS)
	if int(_gs.call("season_level", SID)) != 1 or int(_gs.get("run_level")) != 1:
		_fail("Ember should start at level 1 (path %d, run %d)" % [int(_gs.call("season_level", SID)), int(_gs.get("run_level"))])
	if str(_gs.call("season_level_reward_state", SID, 5)) != LevelPathDomain.REWARD_LOCKED:
		_fail("Ember chest 5 should wait for level 5")
	if bool(_gs.call("has_level_reward_ready", SID)):
		_fail("fresh Ember path has no reward to claim")


func _check_boosts() -> void:
	if (_gs.get("UPGRADE_TRACKS") as Array).size() != 4:
		_fail("Boosts should have 4 tracks (Magnet, Loot, Twin, Auto Merge)")
	for lv in 4:
		var flower := str(_gs.call("upgrade_flower_type", SID, lv))
		if not _roster.has(flower):
			_fail("Ember boost level %d should be paid in Ember flowers, got %s" % [lv + 1, flower])
	var first := str(_gs.call("upgrade_flower_type", SID, 0))
	_gs.set("wallet_coins", 100000)
	_gs.set("garden_crystal_stash", {first: 50})
	for track in _gs.get("UPGRADE_TRACKS"):
		if str(_gs.call("upgrade_button_state", track, SID)) != UiCamp.UP_CAN:
			_fail("Ember %s level 1 should be buyable with %s, state %s" % [track, first, _gs.call("upgrade_button_state", track, SID)])
	if not bool(_gs.call("try_upgrade_magnet")):
		_fail("Ember Magnet level 1 purchase failed")
	elif int(_gs.call("get_upgrade_level", "magnet", SID)) != 1:
		_fail("Ember Magnet should be level 1 after buying")
	if int((_gs.get("garden_crystal_stash") as Dictionary).get(first, 0)) != 50 - UiCamp.upgrade_flower_cost(0):
		_fail("Magnet level 1 should spend %d × %s" % [UiCamp.upgrade_flower_cost(0), first])
	_gs.set("wallet_coins", 7)
	_gs.set("garden_crystal_stash", {})


func _check_journal() -> void:
	var order: Array = JournalProbe.ordered_groups(_gs, SID)
	if order.is_empty() or JournalProbe.group_sid(order[0]) != SID:
		_fail("Journal should list the active Ember first")
	elif JournalProbe.group_size(order[0]) != 6:
		_fail("Journal Ember group should hold 6 flowers, has %d" % JournalProbe.group_size(order[0]))
	await _go(MetaHubPages.COLLECTION)
	var journal := _page(MetaHubPages.COLLECTION)
	if journal == null:
		_fail("Journal page missing")
		return
	JournalProbe.refresh(journal)
	await _frames(10)
	await _capture("ember_6_journal")
	var shown: Array = JournalProbe.season_order(journal)
	if shown.size() != 8 or str(shown[0]) != SID:
		_fail("Journal page should show 8 seasons with Ember first, got %s" % str(shown))


func _check_arena() -> void:
	await _go(MetaHubPages.ARENA)
	await _frames(10)
	if _am != null:
		if str(_am.call("track_for", "arena", SID)) != "ember_fen_arena":
			_fail("Ember should have its own arena theme, got %s" % _am.call("track_for", "arena", SID))
		if str(_am.call("current_music")) != "ember_fen_arena":
			_fail("Arena on Ember should play ember_fen_arena, got %s" % _am.call("current_music"))
	var page := _page(MetaHubPages.ARENA)
	var arena: Node = page if page != null and page.has_method("_on_bag_clicked") else null
	if arena == null and page != null:
		for n in page.find_children("*", "", true, false):
			if n.has_method("_on_bag_clicked"):
				arena = n
				break
	if arena == null:
		_fail("Arena controller missing")
		return
	_gs.set("seed_bag", {str(_roster[0]): 40, str(_roster[1]): 30})
	arena.call("_on_bag_clicked")
	await _frames(40)
	await _capture("ember_7_arena")
	var chips: Array = arena.get("_chips")
	if chips.is_empty():
		_fail("Arena should pour Ember seeds from the bag")
		return
	for chip in chips:
		if not _roster.has(str(chip.get("type_id"))):
			_fail("Arena poured %s, not an Ember seed" % chip.get("type_id"))
			return


# --- 9. run ---

func _check_run() -> void:
	_gs.set("seed_bag", {})
	_gs.call("set_active_season", SID)
	_gs.call("begin_campaign_run")
	if change_scene_to_file("res://scenes/run/run_scene.tscn") != OK:
		_fail("run scene failed to load")
		return
	await _frames(20)
	if _am != null:
		if str(_am.call("track_for", "run", SID)) != "ember_fen_run":
			_fail("Ember should have its own run theme")
		if str(_am.call("current_music")) != "ember_fen_run":
			_fail("run on Ember should play ember_fen_run, got %s" % _am.call("current_music"))
	if not OS.get_environment("MM_OUT").is_empty() and DisplayServer.get_name() != "headless":
		await _wait(4.0)  # slika: run je krenuo, prepreke Embera su na stazi
	await _capture("ember_8_run")
	for kind in [0, 1]:
		var path := UiSeasons.obstacle_texture(SID, kind)
		if path.is_empty() or not ResourceLoader.exists(path):
			_fail("Ember obstacle %d missing (%s)" % [kind, path])
	for shape in UiRun.BUSH_SHAPES:
		for part in ["back", "front"]:
			if not ResourceLoader.exists(UiRun.bush_texture_path(SID, part, shape)):
				_fail("Ember bush %s %d missing" % [part, shape])
	if UiSeasons.run_def(SID).is_empty():
		_fail("Ember has no run look")
	var spawn: Array = _gs.call("get_active_season_spawn_types")
	if spawn.is_empty():
		_fail("Ember run spawns no seeds")
	for t in spawn:
		if not _roster.has(str(t)):
			_fail("Ember run spawns %s, not an Ember seed" % t)
	# Kraj runa: plijen Embera ide u vreću.
	var a := str(_roster[0])
	var b := str(_roster[1])
	_gs.call("finish_run", {a: 3, b: 2}, 12, false, 40.0, 0)
	var carry: Dictionary = _gs.get("carry_seed_bag")
	if int(carry.get(a, 0)) < 3 or int(carry.get(b, 0)) < 2:
		_fail("run end should carry the Ember loot, got %s" % str(carry))
	_gs.call("ensure_loot_in_camp_bag")
	var bag: Dictionary = _gs.get("seed_bag")
	if int(bag.get(a, 0)) < 3 or int(bag.get(b, 0)) < 2:
		_fail("Ember loot should land in the seed bag, got %s" % str(bag))
