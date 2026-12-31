extends SceneTree

## U3b · review N-49 i N-50 (docs/06-production/sljedeci-build/review-bug-security.md § 2g), pravi hub,
## pravi dodir (TouchDrive: InputEventScreenTouch):
##  1. N-49 Shop kartica: 4 brza tapa (80 ms razmak) → tačno +1 nivo; tapovi tokom „✓ Lv N" (0,6 s) ne
##     naoružaju potvrdu, ne puste zvuk i ne kupe; poslije „✓" dva tapa kupe normalno;
##  2. N-49 pregled traka u Shopu (isti sheet kao s Homea): isto;
##  3. N-50 potvrda traka ide kroz ShopPurchaseFlow: jedna naoružana u isto vrijeme (Magnet → Loot
##     otkaže Magnet), promjena taba je otkaže, istek 3 s je otkaže; potvrda pregleda otkaže karticu;
##  4. N-49 Reduce motion: isto pravilo (bez prstena, „✓" isto vrijeme).
## Stari kod (prije popravke): 4 brza tapa kupe 2 nivoa (ovaj smoke pada) — A/B u u3b-boosts.md.

## greske-katalog #46 / #381: klase koje zovu autoload učitavaju se tek u _initialize.
const TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]
var K_BoostTrackCard: GDScript
var K_UiShopV2: GDScript

const SID := "country_bloom"
const GAP_S := 0.08
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _fails := 0
var _gs: Node
var _hub: Node
var _home: Node
var _shop: Node
var _sounds: Array[String] = []
var _levels_bought: Dictionary = {}


func _initialize() -> void:
	K_BoostTrackCard = load("res://scripts/ui/boosts/boost_track_card.gd")
	K_UiShopV2 = load("res://scripts/visual/ui_shop_v2.gd")
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("boost_fast_tap_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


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


func _face(btn: Control) -> Vector2:
	return btn.get_global_transform() * (btn.call("face_rect") as Rect2).get_center()


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", OS.get_environment("MM_RM") == "1")
	_gs.call("set_active_season", SID)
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
	for t in TRACKS:
		_set_level(t, 0)
	_rich()

	# --- 1. N-49: Shop kartica ---
	var card := await _shop_card("twin")
	if card == null:
		_fail("no Shop track card")
		_done()
		return
	await _fast_taps("card", card.buy, "twin")

	# --- 2. N-49: pregled traka u Shopu ---
	await _wait(0.7)
	card = await _shop_card("magnet")
	var sheet := await _open_preview(card)
	if sheet == null:
		_fail("Shop card tap (not the price) opens the preview")
	else:
		await _fast_taps("preview", sheet.buy_button(), "magnet")
		sheet.close(false)
		await _frames(4)

	# --- 3. N-50: potvrda kroz ShopPurchaseFlow ---
	await _wait(0.7)
	await _flow_checks()
	_done()


## Četiri brza tapa: prva dva kupe sljedeći nivo, treći i četvrti padnu u „✓ Lv N" (0,6 s) i ne
## smiju ništa. Pa poslije „✓" dva tapa kupe još jedan nivo.
func _fast_taps(where: String, btn: Control, track: String) -> void:
	var lv0 := _level(track)
	var up0 := _sounds.count("upgrade")
	var taps0 := _sounds.count("ui_tap")
	for i in 4:
		await TouchDrive.tap(self, _face(btn))
		if i == 1 and not bool(btn.call("is_buying")):
			_fail("%s: the second tap shows '✓ Lv N' (is_buying)" % where)
		if i < 3:
			await _wait(GAP_S)
	var bought := _level(track) - lv0
	_levels_bought[where] = bought
	print("FASTTAP %s: 4 fast taps bought %d level(s), state %s, buying %s" % [where, bought, str(btn.get("state")), str(btn.call("is_buying"))])
	if bought != 1:
		_fail("%s: 4 fast taps must buy exactly 1 level, bought %d (N-49)" % [where, bought])
	if str(btn.get("state")) == K_UiShopV2.COINS_CONFIRM:
		_fail("%s: a tap during '✓ Lv N' must not arm the confirm (N-49)" % where)
	if _sounds.count("upgrade") - up0 != bought:
		_fail("%s: one `upgrade` per level (%d / %d)" % [where, _sounds.count("upgrade") - up0, bought])
	# Tapovi u „✓" su tihi: samo prvi tap pušta ui_tap (drugi je potvrda — `upgrade`).
	if _sounds.count("ui_tap") - taps0 > 1:
		_fail("%s: taps during '✓ Lv N' are silent (ui_tap x%d)" % [where, _sounds.count("ui_tap") - taps0])
	await _wait(0.7)
	if bool(btn.call("is_buying")):
		_fail("%s: '✓ Lv N' must end after 0.6 s" % where)
	if str(btn.get("state")) != K_UiShopV2.COINS_BUY_FLOWERS:
		_fail("%s: after '✓' the button shows the next price (state %s)" % [where, str(btn.get("state"))])
	var lv1 := _level(track)
	await TouchDrive.tap(self, _face(btn))
	if _level(track) != lv1 or str(btn.get("state")) != K_UiShopV2.COINS_CONFIRM:
		_fail("%s: after '✓' the first tap only confirms (level %d → %d, state %s)" % [where, lv1, _level(track), str(btn.get("state"))])
	await _wait(GAP_S)
	await TouchDrive.tap(self, _face(btn))
	if _level(track) != lv1 + 1:
		_fail("%s: after '✓' two taps buy the next level (level %d → %d)" % [where, lv1, _level(track)])
	await _wait(0.7)


func _flow() -> Object:
	return _shop.call("get_purchase_flow") if _shop != null and _shop.has_method("get_purchase_flow") else null


func _flow_checks() -> void:
	var flow := _flow()
	if flow == null:
		_fail("Shop has no ShopPurchaseFlow")
		return
	var magnet := await _shop_card("magnet")
	var loot := await _shop_card("loot")
	if magnet == null or loot == null:
		_fail("Magnet / Loot cards missing")
		return
	var lv_m := _level("magnet")
	var lv_l := _level("loot")
	# Jedna naoružana: Magnet pa Loot.
	await TouchDrive.tap(self, _face(magnet.buy))
	await _frames(2)
	if str(magnet.buy.get("state")) != K_UiShopV2.COINS_CONFIRM:
		_fail("N-50: the first tap arms Magnet")
	if str(flow.get("confirm_id")).is_empty():
		_fail("N-50: the track confirm goes through ShopPurchaseFlow (confirm_id empty)")
	await _wait(GAP_S)
	await TouchDrive.tap(self, _face(loot.buy))
	await _frames(2)
	if str(loot.buy.get("state")) != K_UiShopV2.COINS_CONFIRM:
		_fail("N-50: the first tap arms Loot")
	if str(magnet.buy.get("state")) == K_UiShopV2.COINS_CONFIRM:
		_fail("N-50: arming Loot cancels the Magnet confirm (one armed at a time)")
	# Promjena taba otkaže.
	_shop.call("select_tab", "looks", false)
	await _frames(4)
	_shop.call("select_tab", "boosters", false)
	await _frames(4)
	loot = await _shop_card("loot")
	if str(loot.buy.get("state")) == K_UiShopV2.COINS_CONFIRM:
		_fail("N-50: a tab change cancels the track confirm")
	await TouchDrive.tap(self, _face(loot.buy))
	await _frames(2)
	if _level("loot") != lv_l:
		_fail("N-50: after a tab change one tap must not buy (level %d → %d)" % [lv_l, _level("loot")])
	# Istek 3 s.
	await _wait(K_UiShopV2.T_CONFIRM_TIMEOUT + 0.3)
	if str(loot.buy.get("state")) == K_UiShopV2.COINS_CONFIRM or not str(flow.get("confirm_id")).is_empty():
		_fail("N-50: the confirm ends after %.1f s (state %s, confirm_id '%s')" % [K_UiShopV2.T_CONFIRM_TIMEOUT, str(loot.buy.get("state")), str(flow.get("confirm_id"))])
	# Potvrda pregleda otkaže karticu.
	await TouchDrive.tap(self, _face(loot.buy))
	await _frames(2)
	var sheet := await _open_preview(magnet)
	if sheet != null:
		if str(loot.buy.get("state")) == K_UiShopV2.COINS_CONFIRM:
			_fail("N-50: opening the preview cancels the card confirm")
		await TouchDrive.tap(self, _face(sheet.buy_button()))
		await _frames(2)
		if str(sheet.buy_button().get("state")) != K_UiShopV2.COINS_CONFIRM:
			_fail("N-50: the first preview tap arms the preview")
		if str(flow.get("confirm_id")).is_empty():
			_fail("N-50: the preview confirm goes through ShopPurchaseFlow")
		sheet.close(false)
		await _frames(4)
		if str(sheet.buy_button().get("state")) == K_UiShopV2.COINS_CONFIRM or not str(flow.get("confirm_id")).is_empty():
			_fail("N-50: closing the preview cancels its confirm")
	if _level("magnet") != lv_m:
		_fail("N-50: nothing bought in the flow checks (magnet %d → %d)" % [lv_m, _level("magnet")])


func _open_preview(card: Control) -> Control:
	if card == null:
		return null
	var at := card.get_global_transform() * Vector2(card.size.x * 0.5, 120.0)
	await TouchDrive.tap(self, at)
	# Lambda hvata lokalne varijable po vrijednosti: sheet se uzme poslije čekanja.
	await SmokeWait.until(func() -> bool:
		var s := card.call("sheet_for_card") as Control
		return s != null and s.is_open() and absf(s.panel.position.y - s.open_y()) < 1.0 \
			and not SheetSlide.is_running_on(s.panel), 10.0)
	var sheet := card.call("sheet_for_card") as Control
	if sheet == null or not sheet.is_open():
		print("FASTTAP preview did not open: tap %s, card %s, sheet %s" % [str(at), str(card.get_global_rect()), str(sheet)])
		return null
	await _frames(2)
	return sheet


## Shop kartica traka sa stranice Boosters (U3a).
func _shop_card(track: String) -> Control:
	if int(_hub.call("current_page_index")) != MetaHubPages.SHOP:
		_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var page := await SmokeWait.hub_page(MetaHubPages.SHOP)
	await _frames(4)
	_shop = null
	if page != null:
		if page.has_method("add_sheet"):
			_shop = page
		else:
			for n in page.find_children("*", "", true, false):
				if n.has_method("add_sheet") and n.has_method("open_sheet"):
					_shop = n
					break
	if _shop == null:
		return null
	if str(_shop.call("active_tab")) != "boosters":
		_shop.call("select_tab", "boosters", false)
		await _frames(4)
	var boosters: Node = _shop.call("get_page", "boosters")
	var found := boosters.call("get_card", track) as Control if boosters != null else null
	if not K_BoostTrackCard.instance_has(found):
		return null
	var scroll := found.get_parent()
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll != null:
		# Kartica u sredinu liste (uz vrh bi tap pao pod traku tabova / gornju traku huba).
		var sc := scroll as ScrollContainer
		var rel := found.get_global_rect().position.y - sc.get_global_rect().position.y + float(sc.scroll_vertical)
		sc.scroll_vertical = int(rel - (sc.size.y - found.size.y) * 0.5)
		await _frames(3)
	var vis := root.get_visible_rect()
	if not vis.encloses(found.get_global_rect()):
		print("FASTTAP card %s not fully on screen: %s (screen %s)" % [track, str(found.get_global_rect()), str(vis)])
	return found


func _done() -> void:
	TouchDrive.reset()
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		push_error("boost_fast_tap_smoke: %d failure(s)" % _fails)
		quit(1)
		return
	print("boost_fast_tap_smoke OK")
	quit(0)
