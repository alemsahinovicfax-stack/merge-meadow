extends SceneTree

## Q-02 (katalog #421) — Android Back i gest „nazad". Isti događaj kao na telefonu: NOTIFICATION_WM_GO_BACK_REQUEST
## kroz cijelo stablo + Window.go_back_requested (SceneTree s quit_on_go_back = true bi tada ugasio proces, pa
## smoke ne bi stigao do „OK"). Provjerava:
##  1. quit_on_go_back = false (projekat i SceneTree);
##  2. Home bez ičega otvorenog: toast „Press back again to exit"; drugi Back u 2 s = izlaz (quit_override); poslije
##     2 s opet samo toast;
##  3. Shop, Journal, Camp, Arena → Home; 3b. otvoren ShopSheet na Shopu: Back zatvori samo njega (katalog #242);
##     3c. isto za pop-up sezone (U1 SeasonSheet, otvoren tapom na karticu u hubu);
##  4. polje sezone: Back zatvara polje (bez toasta za izlaz); preko polja: Daily goals, izbor Endlessa, pregled traka
##     iznad Boosts sheeta (samo pregled, katalog #243), Boosts
##     sheet i Ormar se zatvaraju, a polje ostaje;
##  5. Settings se zatvara, stranica ostaje;
##  6. run: usred trke → pauza; na pauzi → Keep running (odbrojavanje); u odbrojavanju → pauza; proces živ.
## Headless: godot --headless --path game -s res://scripts/dev/back_button_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB := "res://scenes/meta/meta_hub.tscn"
const SHOP_SHEET := "res://scripts/ui/shop/shop_sheet.gd"
const RUN := "res://scenes/run/run_scene.tscn"
const SID := "country_bloom"
const S_RUNNING := 0
const S_PAUSED := 2
const S_COUNTDOWN := 3

var _backup := ""
var _fails := 0
var _quits := 0
var _gs: Node
var _nav: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("back_button_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Android: DisplayServer → Window šalje WM_GO_BACK_REQUEST svim čvorovima i emituje go_back_requested.
func _back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	root.go_back_requested.emit()
	await _frames(4)


func _action() -> String:
	return str(_nav.get("last_action"))


func _hub() -> Node:
	return current_scene


func _page() -> int:
	return int(_hub().call("current_page_index"))


func _home() -> Node:
	return _hub().find_child("Page_%d" % MetaHubPages.MAIN, true, false)


func _stage() -> Node:
	return _home().get_node("%SeasonStage")


func _go_page(i: int) -> void:
	_hub().call("go_to_page", i, false)
	await create_timer(0.6).timeout


func _open_field() -> void:
	_stage().call("open_season_field", SID, false)
	await create_timer(0.6).timeout
	if not bool(_gs.get("home_season_field_open")):
		_fail("season field did not open")


func _expect(what: String, action: String) -> void:
	if _action() != action:
		_fail("%s: Back action %s, expected %s" % [what, _action(), action])


## 3c. U1 · pop-up sezone (SeasonSheet na ShopSheetu, bez svog Back koda): pravi WM_GO_BACK_REQUEST zatvara samo
## pop-up, hub ostaje na Shopu (#242 kroz baznu klasu). U1-ov season_sheet_smoke šalje samo ui_cancel.
func _season_sheet_back() -> void:
	var fails0 := _fails
	await _go_page(MetaHubPages.SHOP)
	var shop := _hub().find_child("Page_%d" % MetaHubPages.SHOP, true, false)
	if shop == null or not shop.has_method("page_node"):
		_fail("Shop page has no page_node")
		return
	shop.call("select_tab", "seasons", false)
	var page := shop.call("page_node", "seasons") as Node
	var card: Control = null
	var t0 := Time.get_ticks_msec()
	while page != null and card == null and Time.get_ticks_msec() - t0 < 60000:
		var focus := str(page.call("focused_season"))
		if not focus.is_empty():
			card = page.call("card_for_season", focus) as Control
		if card == null:
			var all: Array = page.call("cards")
			card = all[0] as Control if not all.is_empty() else null
		if card == null:
			await process_frame
	if card == null:
		_fail("the Seasons page has no card to open")
		return
	card.emit_signal("card_tapped")
	var sheet: Control = null
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:
		sheet = page.call("get_sheet") as Control
		if sheet != null and bool(sheet.call("is_fully_open")):
			break
		await process_frame
	if sheet == null or not bool(sheet.call("is_fully_open")):
		_fail("the season pop-up did not open")
		return
	if not sheet.is_in_group("shop_sheet_open"):
		_fail("an open season pop-up should be in shop_sheet_open")
	await _back()
	await create_timer(0.8).timeout
	_expect("season pop-up", "screen")
	if bool(sheet.call("is_open")):
		_fail("Back should close the season pop-up")
	if _page() != MetaHubPages.SHOP:
		_fail("Back on the season pop-up should stay on Shop, page %d" % _page())
	await _back()
	await create_timer(0.6).timeout
	_expect("Shop after the season pop-up", "home_page")
	if _fails == fails0:
		print("back_button_smoke: season pop-up Back OK")


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.set("home_season_field_open", false)
	_gs.call("set_active_season", SID)
	_nav = root.get_node("SceneRouter").get("back_nav") as Node
	if _nav == null:
		_fail("SceneRouter has no BackNav")
		_finish()
		return
	_nav.set("quit_override", func() -> void: _quits += 1)

	# 1. Podešavanje.
	if bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true)):
		_fail("project.godot: application/config/quit_on_go_back must be false")
	if quit_on_go_back:
		_fail("SceneTree.quit_on_go_back must be false")

	change_scene_to_file(HUB)
	await create_timer(3.0).timeout
	if _page() != MetaHubPages.MAIN:
		await _go_page(MetaHubPages.MAIN)
	if bool(_gs.get("home_season_field_open")):
		_stage().call("close_season_field", false)
		await create_timer(0.6).timeout
	await create_timer(0.5).timeout

	# 2. Home bez ičega: toast, pa izlaz drugim Backom u 2 s; poslije 2 s opet toast.
	await _back()
	_expect("Home root", "exit_hint")
	if str(_nav.call("exit_hint_text")) != "Press back again to exit":
		_fail("exit hint toast text: %s" % _nav.call("exit_hint_text"))
	if _quits != 0:
		_fail("first Back on Home must not exit")
	await create_timer(0.5).timeout
	await _back()
	_expect("Home root, second Back", "quit")
	if _quits != 1:
		_fail("second Back within 2 s should exit (quits %d)" % _quits)
	await _back()
	_expect("Home root after exit", "exit_hint")
	await create_timer(2.3).timeout
	await _back()
	_expect("Home root, Back after 2 s", "exit_hint")
	if _quits != 1:
		_fail("Back after the 2 s window shows the hint again, no exit")
	await create_timer(2.3).timeout

	# 3. Druge stranice → Home.
	for p in [MetaHubPages.SHOP, MetaHubPages.COLLECTION, MetaHubPages.CAMP, MetaHubPages.ARENA]:
		await _go_page(p)
		await _back()
		await create_timer(0.6).timeout
		_expect("page %d" % p, "home_page")
		if _page() != MetaHubPages.MAIN:
			_fail("Back on page %d should go to Home, page %d" % [p, _page()])
	if _quits != 1 or bool(_nav.call("is_exit_armed")):
		_fail("page → Home must not arm the exit")

	# 3b. Katalog #242 (U0a uz Q-02): otvoren ShopSheet na Shopu — Back zatvara samo sheet, Shop ostaje.
	await _go_page(MetaHubPages.SHOP)
	var shop := _hub().find_child("Page_%d" % MetaHubPages.SHOP, true, false)
	if shop == null or not shop.has_method("open_sheet"):
		_fail("Shop page has no open_sheet")
	else:
		# Katalog #250: klasa koja koristi autoload (ShopSheet → SceneRouter) samo kroz load() u runtimeu.
		var sheet: Control = (load(SHOP_SHEET) as GDScript).new()
		sheet.set("sheet_h", 600.0)
		shop.call("open_sheet", sheet, false)
		await create_timer(0.2).timeout
		await _back()
		await create_timer(0.6).timeout
		_expect("Shop sheet", "screen")
		if bool(sheet.call("is_open")):
			_fail("Back should close the Shop sheet")
		if _page() != MetaHubPages.SHOP:
			_fail("Back on a Shop sheet should stay on Shop, page %d" % _page())
		sheet.queue_free()
		await _back()
		await create_timer(0.6).timeout
		_expect("Shop after the sheet", "home_page")
	await _season_sheet_back()
	if _page() != MetaHubPages.MAIN:
		await _go_page(MetaHubPages.MAIN)

	# 4. Polje sezone i ono preko njega.
	await _open_field()
	await _back()
	await create_timer(0.8).timeout
	_expect("season field", "screen")
	if bool(_gs.get("home_season_field_open")):
		_fail("Back should close the season field")
	if bool(_nav.call("is_exit_armed")):
		_fail("closing the field must not arm the exit")

	var home := _home()
	await _open_field()
	if bool(_gs.call("daily_goals_active")):
		home.call("_open_daily_goals")
		await create_timer(0.5).timeout
		if not bool(home.call("is_daily_goals_open")):
			_fail("Daily goals did not open")
		await _back()
		await create_timer(0.5).timeout
		_expect("Daily goals", "screen")
		if bool(home.call("is_daily_goals_open")):
			_fail("Back should close Daily goals")
		if not bool(_gs.get("home_season_field_open")):
			_fail("Back on Daily goals must keep the field open")

	home.call("open_endless_start_choice")
	await create_timer(0.5).timeout
	if home.call("get_endless_start_choice") == null:
		_fail("Endless choice did not open")
	await _back()
	await create_timer(0.5).timeout
	if home.call("get_endless_start_choice") != null:
		_fail("Back should close the Endless choice")
	if not bool(_gs.get("home_season_field_open")):
		_fail("Back on the Endless choice must keep the field open")

	home.call("_open_upgrades_sheet")
	await create_timer(0.5).timeout
	var ups := home.get("upgrades_overlay") as Control
	if ups == null or not ups.visible:
		_fail("Boosts sheet did not open")
	# Katalog #243 (U3b uz Q-02): pregled traka (BoostTrackSheet) je iznad Boosts sheeta — Back zatvara samo
	# njega. Boosts sheet je roditelj pregleda, pa Back stiže prvo njemu.
	home.call("_on_upgrade_preview", "magnet")
	await create_timer(1.0).timeout
	var preview := home.call("get_boost_preview") as Control
	if preview == null or not bool(preview.call("is_open")):
		_fail("the track preview did not open over the Boosts sheet")
	else:
		await _back()
		await create_timer(0.6).timeout
		_expect("track preview over the Boosts sheet", "screen")
		if bool(preview.call("is_open")):
			_fail("Back should close the track preview")
		if ups == null or not ups.visible:
			_fail("Back on the track preview must keep the Boosts sheet open")
	await _back()
	await create_timer(0.3).timeout
	_expect("Boosts sheet", "screen")
	if ups != null and ups.visible:
		_fail("Back should close the Boosts sheet")
	if not bool(_gs.get("home_season_field_open")):
		_fail("Back on the Boosts sheet must keep the field open")

	home.call("_open_wardrobe")
	await create_timer(0.6).timeout
	if not bool(home.call("is_wardrobe_open")):
		_fail("Wardrobe did not open")
	await _back()
	await create_timer(0.8).timeout
	_expect("Wardrobe", "screen")
	if bool(home.call("is_wardrobe_open")):
		_fail("Back should close the Wardrobe")
	if not bool(_gs.get("home_season_field_open")):
		_fail("Back on the Wardrobe must keep the field open")
	if _quits != 1:
		_fail("no exit while something was open")

	# 5. Settings.
	await _go_page(MetaHubPages.CAMP)
	_hub().call("_on_settings_pressed")
	await create_timer(1.0).timeout
	if not bool(_hub().call("is_settings_open")):
		_fail("Settings did not open")
	await _back()
	await create_timer(0.8).timeout
	_expect("Settings", "screen")
	if bool(_hub().call("is_settings_open")):
		_fail("Back should close Settings")
	if _page() != MetaHubPages.CAMP:
		_fail("Back on Settings must stay on the page")

	# 6. Run.
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN)
	var run: Node = null
	for _i in 600:
		await process_frame
		if current_scene != null and current_scene.has_method("start_run") and bool(current_scene.get("_world_ready")):
			run = current_scene
			break
	if run == null:
		_fail("run scene did not start")
		_finish()
		return
	var player: Node = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	for _i in 300:
		if int(run.get("_state")) == S_RUNNING:
			break
		await process_frame
	await create_timer(0.5).timeout
	await _back()
	if int(run.get("_state")) != S_PAUSED:
		_fail("Back mid-run should pause (state %d)" % int(run.get("_state")))
	await create_timer(0.4).timeout
	await _back()
	if int(run.get("_state")) != S_COUNTDOWN:
		_fail("Back on pause = Keep running (state %d)" % int(run.get("_state")))
	await _back()
	if int(run.get("_state")) != S_PAUSED:
		_fail("Back in the countdown should pause again (state %d)" % int(run.get("_state")))
	if _quits != 1:
		_fail("Back in the run must never exit")
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("back_button_smoke OK")
		quit(0)
	else:
		print("back_button_smoke FAIL (%d)" % _fails)
		quit(1)
