extends SceneTree

## U3b · kartice traka pravim dodirom (TouchDrive, telefon: dodir + emulirani miš):
##  1. Shop › Boosters: povlačenje koje počne na vinjeti kartice skrola listu i NE otvara pregled;
##  2. povlačenje koje počne na dugmetu kartice skrola i ne traži potvrdu (ništa se ne kupuje);
##  3. tap bez pomaka na karticu otvara pregled (`ui_tap` + `ui_open`);
##  4. Home Boosts sheet: povlačenje preko kartice pomjeri sheet (malo → vrati se, puno → zatvori) i
##     NE otvara pregled; tap bez pomaka otvara pregled.

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## = GameState.UPGRADE_TRACKS (smoke s -s ne smije imenovati autoload, greske-katalog #46).
## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
var K_UiShopV2: GDScript

const TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]
var K_BoostTrackCard: GDScript
var K_UiBoosts: GDScript

const SID := "country_bloom"
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _fails := 0
var _gs: Node
var _hub: Node
var _home: Node
var _sounds: Array[String] = []


func _initialize() -> void:
	K_UiShopV2 = load("res://scripts/visual/ui_shop_v2.gd")
	K_BoostTrackCard = load("res://scripts/ui/boosts/boost_track_card.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("touch_scroll_boosts_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	var stash := {}
	for lv in UiCamp.UP_LEVELS:
		stash[str(_gs.call("upgrade_flower_type", SID, lv))] = 99
	_gs.set("garden_crystal_stash", stash)
	_gs.set("wallet_coins", 100000)
	var audio := root.get_node_or_null("AudioManager")
	if audio != null and audio.has_signal("played"):
		audio.connect("played", func(id: String) -> void: _sounds.append(id))
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_done()
		return
	_home = await SmokeWait.hub_page(MetaHubPages.MAIN)
	await _frames(4)
	_hub = current_scene
	await _shop_cases()
	await _home_cases()
	if TouchDrive.sent == 0:
		_fail("no touch was sent")
	_done()


func _shop_cases() -> void:
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var page_node := await SmokeWait.hub_page(MetaHubPages.SHOP)
	await _frames(4)
	var shop: Node = null
	for n in ([page_node] + page_node.find_children("*", "", true, false)) if page_node != null else []:
		if (n as Node).has_method("add_sheet") and (n as Node).has_method("get_page"):
			shop = n
			break
	if shop == null:
		_fail("Shop screen not found")
		return
	shop.call("select_tab", "boosters", false)
	await _frames(4)
	var page := shop.call("get_page", "boosters") as ScrollContainer
	if page == null:
		_fail("Boosters page not found")
		return
	# Kartice traka: s U3a ih stranica već ima; bez U3a ih test stavi u PRAVU listu stranice.
	var cards: Array[Control] = []
	for track in TRACKS:
		var found := page.call("get_card", track) as Control if page.has_method("get_card") else null
		if K_BoostTrackCard.instance_has(found):
			cards.append(found as Control)
	if cards.is_empty():
		var content := page.get("content") as Container
		for track in TRACKS:
			var c = K_BoostTrackCard.make_shop_card(track) as Control
			content.add_child(c)
			content.move_child(c, 0)
			cards.append(c)
	await _frames(4)
	var card := cards[0]
	page.ensure_control_visible(card)
	await _frames(3)
	page.scroll_vertical = maxi(0, page.scroll_vertical - 200)
	await _frames(3)
	var sheet = card.sheet_for_card()

	# --- 1. povlačenje s vinjete ---
	var vis = card.get_global_transform() * (K_BoostTrackCard.VIS_POS + K_UiBoosts.VIGNETTE * 0.5)
	var s0 := page.scroll_vertical
	await TouchDrive.drag(self, vis, vis + Vector2(0, -320))
	await TouchDrive.wait(self, TouchDrive.SETTLE_SEC)
	if page.scroll_vertical == s0:
		_fail("a drag that starts on the card vignette must scroll the list")
	if sheet != null and sheet.is_open():
		_fail("a scroll drag on a card must not open the preview")
		sheet.close(false)

	# --- 2. povlačenje s dugmeta ---
	page.ensure_control_visible(card)
	await _frames(3)
	var btn = card.boost_button()
	var bp = btn.get_global_transform() * btn.face_rect().get_center()
	s0 = page.scroll_vertical
	var lv0 := int(_gs.call("get_upgrade_level", card.track, SID))
	await TouchDrive.drag(self, bp, bp + Vector2(0, 320))
	await TouchDrive.wait(self, TouchDrive.SETTLE_SEC)
	if page.scroll_vertical == s0:
		_fail("a drag that starts on the card button must scroll the list")
	if btn.state == K_UiShopV2.COINS_CONFIRM or int(_gs.call("get_upgrade_level", card.track, SID)) != lv0:
		_fail("a scroll drag on the button must not confirm or buy")
	if sheet != null and sheet.is_open():
		_fail("a scroll drag on the button must not open the preview")

	# --- 3. tap bez pomaka ---
	page.ensure_control_visible(card)
	await _frames(3)
	vis = card.get_global_transform() * (K_BoostTrackCard.VIS_POS + K_UiBoosts.VIGNETTE * 0.5)
	var tap0 := _sounds.count("ui_tap")
	var open0 := _sounds.count("ui_open")
	await TouchDrive.tap(self, vis)
	sheet = card.sheet_for_card()
	if sheet == null or not await SmokeWait.until(func() -> bool: return sheet.is_open(), 5.0):
		_fail("a still tap on the card opens the preview")
	else:
		if _sounds.count("ui_tap") - tap0 != 1 or _sounds.count("ui_open") - open0 != 1:
			_fail("card tap plays ui_tap + ui_open once each (%d / %d)" % [_sounds.count("ui_tap") - tap0, _sounds.count("ui_open") - open0])
		sheet.close(false)
		await _frames(2)


func _home_cases() -> void:
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(4)
	var stage: Node = _home.get_node("%SeasonStage")
	if not bool(stage.call("open_season_field")):
		_fail("open Bloom field failed")
	await SmokeWait.until(func() -> bool: return not bool(stage.call("is_field_transitioning")), 20.0)
	await _frames(2)
	var overlay := _home.get("upgrades_overlay") as Control
	var panel := _home.get("upgrades_panel") as Control
	_home.call("_open_upgrades_sheet")
	await _frames(2)
	await SmokeWait.until(func() -> bool: return not SheetSlide.is_running_on(panel), 10.0)
	await _frames(2)
	var card := _home.call("get_upgrade_card", "twin") as Control
	var at := (card.get("title") as Control).get_global_rect().get_center()

	# --- 4a. malo povlačenje: sheet se vrati, nema pregleda ---
	var rest := panel.position.y
	await TouchDrive.drag(self, at, at + Vector2(0, 90))
	await TouchDrive.wait(self, 0.5)
	var preview := _home.call("get_boost_preview") as Control
	if preview != null and preview.is_open():
		_fail("a small sheet drag over a Home card must not open the preview")
		preview.close(false)
	if not overlay.visible or absf(panel.position.y - rest) > 1.0:
		_fail("a small drag snaps the Boosts sheet back (y %.1f, rest %.1f)" % [panel.position.y, rest])

	# --- 4b. tap bez pomaka: pregled ---
	at = (card.get("title") as Control).get_global_rect().get_center()
	await TouchDrive.tap(self, at)
	preview = _home.call("get_boost_preview") as Control
	if preview == null or not await SmokeWait.until(func() -> bool: return preview.is_open(), 5.0):
		_fail("a still tap on a Home card opens the preview")
	else:
		await SmokeWait.until(func() -> bool: return absf(preview.panel.position.y - preview.open_y()) < 1.0, 5.0)
		preview.close(false)
		await _frames(3)

	# --- 4c. dugo povlačenje: Boosts sheet se zatvori, nema pregleda ---
	at = (card.get("title") as Control).get_global_rect().get_center()
	await TouchDrive.drag(self, at, at + Vector2(0, 420))
	await SmokeWait.until(func() -> bool: return not overlay.visible, 3.0)
	if overlay.visible:
		_fail("a long drag over a Home card closes the Boosts sheet")
	if preview != null and preview.is_open():
		_fail("a long sheet drag must not open the preview")


func _done() -> void:
	TouchDrive.reset()
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		push_error("touch_scroll_boosts_smoke: %d failure(s)" % _fails)
		quit(1)
		return
	print("touch_scroll_boosts_smoke OK")
	quit(0)
