extends SceneTree

## U3b · „Kupovina iz Shopa i s Home daje isti nivo" (plan-ugradnje § 6.6b, spec § 2b), pravi hub i
## pravi dodir (TouchDrive):
##  1. Shop kartica traka: dva tapa → nivo +1; Home kartica istog traka pokaže taj nivo;
##  2. Home cijena (jedan tap, kao prije) → Shop kartica pokaže novi nivo;
##  3. pregled s Homea (tap na karticu van cijene): dva tapa → nivo +1; Home kartica ispod i Shop
##     kartica pokažu isti nivo;
##  4. ista sezona na oba mjesta (upgrade_sheet_season_id) i `upgrade` (→ boost_up) tačno jednom po
##     kupovini; `upgrade` zvuk jednom po kupovini iz Shopa / pregleda.

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## = GameState.UPGRADE_TRACKS (smoke s -s ne smije imenovati autoload, greske-katalog #46).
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
var _notes: Array = []
var _sounds: Array[String] = []


func _initialize() -> void:
	K_BoostTrackCard = load("res://scripts/ui/boosts/boost_track_card.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("boost_same_level_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _set_level(track: String, level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row[track] = level
	if track == "magnet":
		_gs.set("magnet_level", level)
	elif track == "loot":
		_gs.set("multiplier_level", level)


func _level(track: String) -> int:
	return int(_gs.call("get_upgrade_level", track, str(_gs.call("upgrade_sheet_season_id"))))


func _rich() -> void:
	var stash := {}
	for lv in UiCamp.UP_LEVELS:
		stash[str(_gs.call("upgrade_flower_type", SID, lv))] = 99
	_gs.set("garden_crystal_stash", stash)
	_gs.set("wallet_coins", 100000)


func _upgrade_notes() -> Array:
	return _notes.filter(func(n: Array) -> bool: return n[0] == "upgrade")


func _face(btn: Control) -> Vector2:
	return btn.get_global_transform() * (btn.call("face_rect") as Rect2).get_center()


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_gs.connect("analytics_note", func(kind: String, data: Dictionary) -> void: _notes.append([kind, data.duplicate()]))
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
	if _home == null:
		_fail("home missing")
		_done()
		return
	var stage: Node = _home.get_node("%SeasonStage")
	if not bool(stage.call("open_season_field")):
		_fail("open Bloom field failed")
	await SmokeWait.until(func() -> bool: return not bool(stage.call("is_field_transitioning")), 20.0)
	await _frames(2)
	if str(_gs.call("upgrade_sheet_season_id")) != SID:
		_fail("Home Boosts season must be the open field (%s)" % SID)
	for t in TRACKS:
		_set_level(t, 0)
	_rich()

	# --- 1. Shop kartica: dva tapa ---
	var card := await _shop_card("twin")
	if card == null:
		_fail("no Shop track card")
		_done()
		return
	_notes.clear()
	var up0 := _sounds.count("upgrade")
	await TouchDrive.tap(self, _face(card.buy))
	if _level("twin") != 0:
		_fail("Shop card: the first tap only confirms")
	await TouchDrive.tap(self, _face(card.buy))
	if _level("twin") != 1:
		_fail("Shop card: the second tap buys Lv 1, level %d" % _level("twin"))
	if _upgrade_notes().size() != 1 or _sounds.count("upgrade") - up0 != 1:
		_fail("Shop card: one boost_up and one `upgrade` per purchase (%d / %d)" % [_upgrade_notes().size(), _sounds.count("upgrade") - up0])
	elif str((_upgrade_notes()[0][1] as Dictionary).get("season", "")) != SID:
		_fail("Shop card buys in the Home field season: %s" % str(_upgrade_notes()[0][1]))
	if card.level() != 1 or card.tag_text() != K_UiBoosts.tag_text("twin", 1):
		_fail("Shop card shows Lv 1: level %d, tag '%s'" % [card.level(), card.tag_text()])
	await _open_home_sheet()
	var home_twin := _home.call("get_upgrade_card", "twin") as Control
	if int(home_twin.get("level")) != 1:
		_fail("Home card must show the level bought in the Shop (1), got %d" % int(home_twin.get("level")))

	# --- 2. Home cijena (jedan tap) → Shop ---
	_notes.clear()
	var home_magnet := _home.call("get_upgrade_card", "magnet") as Control
	var mbtn := home_magnet.get("button") as Control
	await TouchDrive.tap(self, mbtn.get_global_transform() * (mbtn.call("button_rect") as Rect2).get_center())
	await _frames(4)
	if _level("magnet") != 1 or _upgrade_notes().size() != 1:
		_fail("Home price buys with one tap (level %d, notes %d)" % [_level("magnet"), _upgrade_notes().size()])
	var magnet_card := await _shop_card("magnet")
	if magnet_card == null or magnet_card.level() != 1:
		_fail("Shop card must show the level bought on Home (1)")

	# --- 3. Pregled s Homea: dva tapa ---
	await _open_home_sheet()
	_notes.clear()
	home_twin = _home.call("get_upgrade_card", "twin") as Control
	await TouchDrive.tap(self, (home_twin.get("title") as Control).get_global_rect().get_center())
	var preview := _home.call("get_boost_preview") as Control
	if preview == null or not await SmokeWait.until(func() -> bool:
			return preview.is_open() and absf(preview.panel.position.y - preview.open_y()) < 1.0, 8.0):
		_fail("Home card tap (not the price) opens the preview")
	else:
		await _frames(2)
		if not preview.fine_text().ends_with(K_UiBoosts.S_SAME_PRICE_HOME):
			_fail("Home preview line: '%s'" % preview.fine_text())
		await TouchDrive.tap(self, _face(preview.buy_button()))
		await TouchDrive.tap(self, _face(preview.buy_button()))
		if _level("twin") != 2 or _upgrade_notes().size() != 1:
			_fail("preview: two taps buy Lv 2 once (level %d, notes %d)" % [_level("twin"), _upgrade_notes().size()])
		if int(home_twin.get("level")) != 2:
			_fail("the Home card under the preview shows Lv 2, got %d" % int(home_twin.get("level")))
		preview.close(false)
	var twin_again := await _shop_card("twin")
	if twin_again == null or twin_again.level() != 2:
		_fail("Shop card shows the level bought in the Home preview (2)")
	_done()


func _open_home_sheet() -> void:
	if int(_hub.call("current_page_index")) != MetaHubPages.MAIN:
		_hub.call("go_to_page", MetaHubPages.MAIN, false)
		await _frames(4)
	var overlay := _home.get("upgrades_overlay") as Control
	if not overlay.visible:
		_home.call("_open_upgrades_sheet")
	var panel := _home.get("upgrades_panel") as Control
	await _frames(2)
	await SmokeWait.until(func() -> bool: return not SheetSlide.is_running_on(panel), 10.0)
	await _frames(2)


## Shop kartica traka: sa stranice Boosters kad je U3a ugradi, inače ista kartica iz ugovora
## (make_shop_card) u Shop školjci. Stranica zove refresh() na ulaz — fallback isto.
func _shop_card(track: String) -> Control:
	var overlay := _home.get("upgrades_overlay") as Control
	if overlay.visible:
		_home.call("_close_upgrades_sheet")
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var page := await SmokeWait.hub_page(MetaHubPages.SHOP)
	await _frames(4)
	var shop: Node = null
	if page != null:
		if page.has_method("add_sheet"):
			shop = page
		else:
			for n in page.find_children("*", "", true, false):
				if n.has_method("add_sheet") and n.has_method("open_sheet"):
					shop = n
					break
	if shop == null:
		return null
	var boosters: Node = shop.call("get_page", "boosters") if shop.has_method("get_page") else null
	var found := boosters.call("get_card", track) as Control if boosters != null else null
	if K_BoostTrackCard.instance_has(found) and found.is_visible_in_tree():
		var scroll := found.get_parent()
		while scroll != null and not scroll is ScrollContainer:
			scroll = scroll.get_parent()
		if scroll != null:
			(scroll as ScrollContainer).ensure_control_visible(found)
			await _frames(3)
		return found as Control
	var old := shop.get_node_or_null("SmokeCard_%s" % track)
	if old != null:
		old.free()
	var card = K_BoostTrackCard.make_shop_card(track) as Control
	card.name = "SmokeCard_%s" % track
	card.position = Vector2(24, 560)
	card.z_index = 5
	shop.add_child(card)
	await _frames(3)
	card.refresh()
	return card


func _done() -> void:
	TouchDrive.reset()
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		push_error("boost_same_level_smoke: %d failure(s)" % _fails)
		quit(1)
		return
	print("boost_same_level_smoke OK")
	quit(0)
