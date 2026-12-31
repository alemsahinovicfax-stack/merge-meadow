extends SceneTree

## FIX-TEL-9d (2026-12-10) — tap na boost bez resursa: shake dugmeta se završi, pa hub prebaci u
## Camp i pokaže šta fali. Nikad Shop (Pillar 2). Provjere:
##  1. fali cvijet koji postoji → Camp · Flowers, odabran taj čip, prsten + shake, oblačić
##     „Need 3 more Barn Tulip", Trade bar s rezervom boosta; sheet zatvoren; prelaz tek poslije shakea;
##  2. dodir bilo gdje gasi oznaku;
##  3. fale samo coini → Camp · Seeds, coin čip gore: prsten + „Need 200 more coins / Trade spare …";
##  4. cvijeta nema, prazan Flowers tab, fale i coini → duh čip „0 / 5" + uputa, coin oznaka;
##  5. cvijeta nema, bez sjemena → „Catch its seeds in runs"; broj na tabu ne broji duha;
##  6. odlazak sa Campa gasi oznaku (i duha); sama se gasi poslije T_MISSING_HOLD;
##  7. Reduce motion: bez shakea i blinka, prsten i poruka ostaju;
##  8. dupli tap = jedan prelaz; zatvoren sheet prije isteka pauze = nema prelaza.
## U3b (BoostMissingRoute — isti put sa svih mjesta kupovine nivoa traka):
##  9. Shop kartica traka (BoostTrackCard): tres + `ui_denied`, pa Camp; dupli tap = jedan prelaz;
## 10. pregled iz Shopa (BoostTrackSheet): Camp, pregled zatvoren;
## 11. pregled s Homea (tap na Home karticu van cijene): Camp, zatvoren i pregled i Boosts sheet.
## Nikad Shop (Pillar 2).
## Pravi InputEventScreenTouch kroz viewport (dugme sheeta okida na pritisak).
## Build 23: čeka STANJE, ne vrijeme (greske-katalog #115) — pod opterećenjem 4 frejma traju duže
## od shakea (0,32 s), pa se „hub još čeka" gleda u trenutku pritiska.

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
var K_UiShopV2: GDScript

var K_BoostMissingRoute: GDScript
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
var _pager: Node
var _pages_seen: Array[int] = []
## Stranica huba odmah poslije pritiska na boost (prije ijednog frejma).
var _page_at_press := -1
var _sounds: Array[String] = []


func _initialize() -> void:
	K_UiShopV2 = load("res://scripts/visual/ui_shop_v2.gd")
	K_BoostMissingRoute = load("res://scripts/ui/boosts/boost_missing_route.gd")
	K_BoostTrackCard = load("res://scripts/ui/boosts/boost_track_card.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("boost_missing_to_camp_smoke: %s" % msg)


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


func _tap_at(p: Vector2) -> void:
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(2)


func _boost_point(kind: String) -> Vector2:
	var card: Node = _home.call("get_upgrade_card", kind)
	var btn := card.get("button") as Control
	return btn.get_global_transform() * (btn.call("button_rect") as Rect2).get_center()


func _tap_boost(kind: String) -> void:
	var p := _boost_point(kind)
	_touch(p, true)
	_page_at_press = int(_hub.call("current_page_index"))
	await _frames(2)
	_touch(p, false)
	await _frames(2)


func _set_levels(magnet: int, loot: int, twin: int) -> void:
	_gs.set("magnet_level", magnet)
	_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin
	# Build 22: Auto Merge na max (ne čuva ništa) — test mjeri Magnet / Loot / Twin; Auto Merge u
	# rezervi: test/unit/test_auto_merge.gd, test_flower_extra.gd.
	row["automerge"] = 4


func _info() -> Dictionary:
	return _hub.call("missing_highlight_info")


func _camp_info() -> Dictionary:
	return _info().get("camp", {})


func _page(index: int) -> Node:
	return (_pager.call("get_pages_host") as Node).get_node_or_null("Page_%d" % index)


## Čeka da oznaka krene (prsten na čipu ili coin čipu) — najviše `sec`. Široko: prvi prelaz u Camp
## sinhrono učita i susjednu Arenu (headless uz druge procese zna trajati sekundama).
func _await_highlight(sec: float = 8.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		var info := _info()
		var camp: Dictionary = info.get("camp", {})
		if bool(info.get("active", false)) and (bool(camp.get("ring", false)) or bool(info.get("coin_ring", false))):
			return true
		await process_frame
	return false


## Home sa sheetom boostova: stash, coini, nivoi.
func _open_sheet(stash: Dictionary, coins: int, levels: Array, seeds: Dictionary = {}) -> void:
	if int(_hub.call("current_page_index")) != MetaHubPages.MAIN:
		_hub.call("go_to_page", MetaHubPages.MAIN, false)
		await _frames(4)
	_hub.call("clear_missing_highlight", false)
	_gs.set("garden_crystal_stash", stash.duplicate())
	_gs.set("wallet_coins", coins)
	_gs.set("seed_bag", seeds.duplicate())
	_set_levels(int(levels[0]), int(levels[1]), int(levels[2]))
	_home.call("_open_upgrades_sheet")
	var panel := _home.get("upgrades_panel") as Control
	await _frames(2)
	await SmokeWait.until(func() -> bool: return panel == null or not SheetSlide.is_running_on(panel), 10.0)
	await _frames(2)
	_pages_seen.clear()


func _on_page_changed(index: int) -> void:
	_pages_seen.append(index)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_done()
		return
	# Stranice huba se učitavaju u pozadini (pod opterećenjem i 40+ s): čeka stranicu, ne frejmove.
	_home = await SmokeWait.hub_page(MetaHubPages.MAIN)
	await _frames(4)
	_hub = current_scene
	_pager = _hub.get_node("RootVBox/SwipePager")
	_pager.connect("page_changed", _on_page_changed)
	var audio := root.get_node_or_null("AudioManager")
	if audio != null and audio.has_signal("played"):
		audio.connect("played", func(id: String) -> void: _sounds.append(id))
	if _home == null or not _hub.has_method("show_missing_resources"):
		_fail("hub / home missing")
		_done()
		return
	var stage: Node = _home.get_node("%SeasonStage")
	if not bool(stage.call("open_season_field")):
		_fail("open Bloom field failed")
	await SmokeWait.until(func() -> bool: return not bool(stage.call("is_field_transitioning")), 20.0)
	await _frames(2)
	var tulip := str(_gs.call("season_flower_by_slot", SID, 0))
	var sunflower := str(_gs.call("season_flower_by_slot", SID, 1))
	var pumpkin := str(_gs.call("season_flower_by_slot", SID, 2))
	var tulip_name := str(_gs.call("get_seed_display_name", tulip))
	var overlay := _home.get("upgrades_overlay") as Control

	# --- 1. Twin L0: fali 3 Barn Tulip (ima 2), coina dovoljno ---
	await _open_sheet({tulip: 2, sunflower: 12, pumpkin: 4}, 300, [1, 2, 0])
	var t_tap := Time.get_ticks_msec()
	await _tap_boost("twin")
	if _page_at_press != MetaHubPages.MAIN:
		_fail("the hub must wait for the button shake before leaving Home")
	if not await _await_highlight():
		_fail("flower-missing highlight never started: %s" % str(_info()))
	var dt := Time.get_ticks_msec() - t_tap
	if dt < int((UiCamp.T_MISSING_SHAKE + 0.1) * 1000.0):
		_fail("highlight came before the shake finished (%d ms)" % dt)
	var info := _info()
	var camp: Dictionary = info.get("camp", {})
	if int(info.get("page", -1)) != MetaHubPages.CAMP:
		_fail("must land on Camp, page=%s" % str(info.get("page")))
	if str(camp.get("tab", "")) != UiCamp.TAB_FLOWERS or str(camp.get("selected", "")) != tulip:
		_fail("Camp must open Flowers with %s selected, got %s / %s" % [tulip, str(camp.get("tab")), str(camp.get("selected"))])
	if str(camp.get("target_type", "")) != tulip or bool(camp.get("target_is_ghost", true)):
		_fail("highlight target must be the real %s chip: %s" % [tulip, str(camp)])
	if not bool(camp.get("ring", false)) or not bool(camp.get("shaking", false)):
		_fail("chip must ring and shake (motion on): %s" % str(camp))
	if str(camp.get("bubble_text", "")) != "Need 3 more %s" % tulip_name:
		_fail("bubble text: expected 'Need 3 more %s', got '%s'" % [tulip_name, str(camp.get("bubble_text"))])
	if bool(info.get("coin_ring", false)):
		_fail("coins are enough — no coin highlight")
	var camp_page := _page(MetaHubPages.CAMP)
	var bar: Node = camp_page.get_node("%ExchangeBar")
	if str(bar.call("get_warning_text")) != "Twin Seeds needs 3 more of these":
		_fail("Trade bar must show the boost reserve: '%s'" % str(bar.call("get_warning_text")))
	var target_rect: Rect2 = camp.get("target_rect", Rect2())
	var bubble_rect: Rect2 = camp.get("bubble_rect", Rect2())
	if bubble_rect.size.x < 10.0 or bubble_rect.intersects(target_rect.grow(-4.0)):
		_fail("bubble must sit next to the chip, not on it: bubble %s chip %s" % [bubble_rect, target_rect])
	await SmokeWait.until(func() -> bool: return not overlay.visible, 10.0)
	if overlay.visible:
		_fail("the boosts sheet must be closed after the move to Camp")
	if _pages_seen.has(MetaHubPages.SHOP):
		_fail("never route to the Shop (Pillar 2)")

	# --- 2. Dodir bilo gdje gasi ---
	var blank := Vector2(540, (_hub as Control).size.y * 0.5)
	await _tap_at(blank)
	if bool(_hub.call("is_missing_highlight_active")):
		_fail("a tap anywhere must dismiss the highlight")
	await SmokeWait.until(func() -> bool:
		return not bool(_camp_info().get("ring", false)) and str(_camp_info().get("bubble_text", "")).is_empty(), 5.0)
	if bool(_camp_info().get("ring", false)) or not str(_camp_info().get("bubble_text", "")).is_empty():
		_fail("after dismiss: ring off, bubble gone: %s" % str(_camp_info()))

	# --- 3. Loot L2: cvijeća dosta (pumpkin 4 ≥ 2), fali 200 coina ---
	await _open_sheet({tulip: 2, sunflower: 12, pumpkin: 4}, 300, [1, 2, 0])
	await _tap_boost("loot")
	if not await _await_highlight():
		_fail("coin highlight never started")
	info = _info()
	camp = info.get("camp", {})
	if str(camp.get("tab", "")) != UiCamp.TAB_SEEDS:
		_fail("coins only → Seeds tab, got %s" % str(camp.get("tab")))
	if not bool(info.get("coin_ring", false)):
		_fail("coin chip must ring")
	if not bool(info.get("coin_shaking", false)):
		_fail("coin chip must shake (motion on)")
	if str(info.get("coin_text", "")) != "Need 200 more coins / Trade spare seeds for coins":
		_fail("coin bubble text: '%s'" % str(info.get("coin_text")))
	if bool(camp.get("ring", false)):
		_fail("no flower is missing — no chip highlight")
	var coin_ring: Rect2 = info.get("coin_ring_rect", Rect2())
	var coin_chip := _hub.get("coin_chip") as Control
	if not coin_ring.grow(1.0).encloses(coin_chip.get_global_rect()):
		_fail("coin ring must surround the coin chip: ring %s chip %s" % [coin_ring, coin_chip.get_global_rect()])

	# --- 4. Cvijeta nema, prazan Flowers tab, fale i coini (Twin L0: 5 Barn Tulip + 100) ---
	await _open_sheet({}, 0, [0, 0, 0], {tulip: 3})
	await _tap_boost("twin")
	if not await _await_highlight():
		_fail("ghost highlight never started")
	await _frames(2)
	info = _info()
	camp = info.get("camp", {})
	if str(camp.get("tab", "")) != UiCamp.TAB_FLOWERS or not bool(camp.get("ghost", false)):
		_fail("missing flower → Flowers tab + ghost chip: %s" % str(camp))
	if not bool(camp.get("target_is_ghost", false)) or not bool(camp.get("ring", false)):
		_fail("the ghost chip carries the ring: %s" % str(camp))
	if str(camp.get("ghost_pill", "")) != "0 / 5" or str(camp.get("ghost_note", "")) != UiCamp.S_GHOST_NOTE:
		_fail("ghost must read '0 / 5' + note, got '%s' / '%s'" % [str(camp.get("ghost_pill")), str(camp.get("ghost_note"))])
	if str(camp.get("bubble_text", "")) != "Need 5 %s / Merge its seeds in the Arena" % tulip_name:
		_fail("ghost bubble text: '%s'" % str(camp.get("bubble_text")))
	if str(info.get("coin_text", "")) != "Need 100 more coins":
		_fail("both missing: coin bubble only names coins, got '%s'" % str(info.get("coin_text")))
	if (camp_page.get_node("%EmptyState") as Control).visible or not (camp_page.get_node("%StashScroll") as Control).visible:
		_fail("ghost on an empty Flowers tab: list visible, empty state hidden")
	if (camp_page.get_node("%ExchangeBar") as Control).visible:
		_fail("nothing to sell → Trade bar stays hidden even with the ghost")

	# --- 6a. Odlazak sa Campa gasi oznaku i duha ---
	_hub.call("go_to_page", MetaHubPages.ARENA)
	await _frames(3)
	if bool(_hub.call("is_missing_highlight_active")) or bool(_camp_info().get("ghost", true)):
		_fail("leaving Camp must clear highlight + ghost: %s" % str(_info()))
	if camp_page.get_node("%StashLists").get_node_or_null("GhostRow") != null:
		_fail("ghost row must be gone after leaving Camp")
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(3)
	if bool(_camp_info().get("ghost", true)) or not (camp_page.get_node("%EmptyState") as Control).visible:
		_fail("back on Camp: no ghost, empty Flowers tab shows its empty state")

	# --- 5. Cvijeta nema, bez sjemena; broj taba ne broji duha ---
	await _open_sheet({sunflower: 3, pumpkin: 1}, 500, [0, 0, 0], {})
	await _tap_boost("twin")
	if not await _await_highlight():
		_fail("ghost (no seeds) highlight never started")
	await _frames(2)
	camp = _camp_info()
	if str(camp.get("bubble_text", "")) != "Need 5 %s / Catch its seeds in runs" % tulip_name:
		_fail("no seeds → catch hint, got '%s'" % str(camp.get("bubble_text")))
	if str(camp.get("tab_count", "")) != "2":
		_fail("tab count must not include the ghost (2), got %s" % str(camp.get("tab_count")))

	# --- 6b. Sama se gasi poslije T_MISSING_HOLD ---
	await _wait(UiCamp.T_MISSING_HOLD + 0.5)
	if bool(_hub.call("is_missing_highlight_active")) or bool(_camp_info().get("ghost", true)):
		_fail("highlight must auto-dismiss after %.1f s" % UiCamp.T_MISSING_HOLD)

	# --- 8a. Dupli tap = jedan prelaz ---
	# Oba tapa u istom frejmu (dugme okida na pritisak): pod opterećenjem 4 frejma između tapova traju
	# duže od shakea + pauze, pa bi drugi tap pao na Camp i ugasio oznaku (dodir bilo gdje gasi).
	await _open_sheet({tulip: 1}, 500, [0, 0, 0])
	var mp := _boost_point("magnet")
	for _k in 2:
		_touch(mp, true)
		_touch(mp, false)
	await _frames(2)
	if not await _await_highlight():
		_fail("double tap: highlight never started")
	if _pages_seen.count(MetaHubPages.CAMP) != 1:
		_fail("double tap must move to Camp once, pages=%s" % str(_pages_seen))

	# --- 8b. Sheet zatvoren prije isteka pauze → ostaje na Homeu ---
	# Zatvaranje odmah poslije pritiska (u shakeu); pa čeka da pauza prelaza istekne (stanje, ne 0,9 s).
	await _open_sheet({tulip: 1}, 500, [0, 0, 0])
	var cp := _boost_point("magnet")
	_touch(cp, true)
	_touch(cp, false)
	if not bool(_home.get("_missing_route_pending")):
		_fail("the tap on a boost without resources should start the move to Camp")
	_home.call("_close_upgrades_sheet")
	await SmokeWait.until(func() -> bool: return not bool(_home.get("_missing_route_pending")), 10.0)
	await _frames(3)
	if int(_hub.call("current_page_index")) != MetaHubPages.MAIN or bool(_hub.call("is_missing_highlight_active")):
		_fail("closing the sheet during the shake cancels the move")

	# --- 7. Reduce motion: bez shakea / blinka, oznaka i poruka ostaju ---
	_gs.set("reduce_motion", true)
	await _open_sheet({tulip: 2}, 500, [0, 0, 0])
	await _tap_boost("twin")
	if not await _await_highlight():
		_fail("reduce motion: highlight never started")
	info = _info()
	camp = info.get("camp", {})
	if bool(camp.get("shaking", true)):
		_fail("reduce motion: no shake")
	if not bool(camp.get("ring", false)) or str(camp.get("bubble_text", "")) != "Need 3 more %s" % tulip_name:
		_fail("reduce motion keeps ring + message: %s" % str(camp))
	var chip := _find_chip(camp_page, tulip)
	var ring := chip.get_node_or_null("MissingRing") as CanvasItem if chip else null
	await _wait(0.2)
	if ring == null or not is_equal_approx(ring.modulate.a, 1.0):
		_fail("reduce motion: ring stays solid (no blink), alpha=%s" % (str(ring.modulate.a) if ring else "null"))
	_gs.set("reduce_motion", false)
	if _pages_seen.has(MetaHubPages.SHOP):
		_fail("never route to the Shop (Pillar 2)")

	# --- 9–11. U3b: Shop kartica, pregled iz Shopa, pregled s Homea ---
	await _run_track_entries(tulip, sunflower, pumpkin, tulip_name)
	_done()


## U3b · ista provjera kao 1 (Twin L0: fali 3 Barn Tulip), ali ulaz je Shop kartica traka, pregled iz
## Shopa i pregled s Homea.
func _run_track_entries(tulip: String, sunflower: String, pumpkin: String, tulip_name: String) -> void:
	var stash := {tulip: 2, sunflower: 12, pumpkin: 4}
	# --- 9. Shop kartica ---
	var shop := await _open_shop(stash)
	if shop == null:
		_fail("Shop screen with add_sheet not found")
		return
	var card := _shop_track_card(shop, "twin")
	if card == null:
		_fail("K_BoostTrackCard.make_shop_card('twin') must give a card")
		return
	await _frames(3)
	if str(card.call("get_state")) != K_UiShopV2.COINS_SHORT_STATE:
		_fail("Shop card: Twin without Barn Tulip must be short, got %s" % str(card.call("get_state")))
	var started0 = K_BoostMissingRoute.started_count
	var denied0 := _sounds.count("ui_denied")
	var bp := _face_center(card.get("buy") as Control)
	_touch(bp, true)
	_page_at_press = int(_hub.call("current_page_index"))
	await _frames(2)
	_touch(bp, false)
	_touch(bp, true)
	_touch(bp, false)
	await _frames(2)
	if _page_at_press != MetaHubPages.SHOP:
		_fail("Shop card: the hub waits for the shake before leaving the Shop")
	if _sounds.count("ui_denied") - denied0 < 1:
		_fail("Shop card: a short tap plays ui_denied")
	_check_flower_route("Shop card", tulip, tulip_name, await _await_highlight())
	if K_BoostMissingRoute.started_count - started0 != 1:
		_fail("Shop card: a double tap must move to Camp once, got %d" % (K_BoostMissingRoute.started_count - started0))
	card.queue_free()

	# --- 10. Pregled iz Shopa ---
	shop = await _open_shop(stash)
	card = _shop_track_card(shop, "twin")
	await _frames(3)
	var vis_pos: Vector2 = K_BoostTrackCard.VIS_POS + K_UiBoosts.VIGNETTE * 0.5
	await _tap_at((card as Control).get_global_transform() * vis_pos)
	var sheet := card.call("sheet_for_card") as Control
	if sheet == null or not await _await_sheet(sheet):
		_fail("Shop preview: a tap on the card must open the track sheet")
	else:
		if sheet.title_text() != K_UiBoosts.track_name("twin"):
			_fail("Shop preview title: '%s'" % sheet.title_text())
		await _tap_at(_face_center(sheet.buy_button()))
		_check_flower_route("Shop preview", tulip, tulip_name, await _await_highlight())
		await SmokeWait.until(func() -> bool: return not sheet.is_open(), 5.0)
		if sheet.is_open():
			_fail("Shop preview must be closed after the move to Camp")
	card.queue_free()

	# --- 11. Pregled s Homea ---
	await _open_sheet(stash, 300, [1, 2, 0])
	var home_card := _home.call("get_upgrade_card", "twin") as Control
	var title := home_card.get("title") as Control
	await _tap_at(title.get_global_rect().get_center())
	var preview := _home.call("get_boost_preview") as Control
	if preview == null or not await _await_sheet(preview):
		_fail("Home preview: a tap on the Home card (not the price) must open the track sheet")
		return
	var overlay := _home.get("upgrades_overlay") as Control
	if not overlay.visible:
		_fail("Home preview opens over the Boosts sheet (sheet stays open under it)")
	await _tap_at(_face_center(preview.buy_button()))
	_check_flower_route("Home preview", tulip, tulip_name, await _await_highlight())
	await SmokeWait.until(func() -> bool: return not preview.is_open() and not overlay.visible, 5.0)
	if preview.is_open() or overlay.visible:
		_fail("Home preview: preview and Boosts sheet must both be closed after the move to Camp")
	if _pages_seen.has(MetaHubPages.SHOP):
		_fail("U3b entries: never route to the Shop (Pillar 2)")


func _check_flower_route(where: String, tulip: String, tulip_name: String, started: bool) -> void:
	if not started:
		_fail("%s: highlight never started: %s" % [where, str(_info())])
		return
	var info := _info()
	var camp: Dictionary = info.get("camp", {})
	if int(info.get("page", -1)) != MetaHubPages.CAMP:
		_fail("%s: must land on Camp, page=%s" % [where, str(info.get("page"))])
	if str(camp.get("selected", "")) != tulip or str(camp.get("bubble_text", "")) != "Need 3 more %s" % tulip_name:
		_fail("%s: Camp must point at %s: %s" % [where, tulip, str(camp)])


## Shop sa stanjem kao 1; vraća Shop školjku (ima add_sheet / open_sheet).
func _open_shop(stash: Dictionary) -> Node:
	_hub.call("clear_missing_highlight", false)
	_gs.set("garden_crystal_stash", stash.duplicate())
	_gs.set("wallet_coins", 300)
	_gs.set("seed_bag", {})
	_set_levels(1, 2, 0)
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var page := await SmokeWait.hub_page(MetaHubPages.SHOP)
	await _frames(4)
	_pages_seen.clear()
	if page == null:
		return null
	if page.has_method("add_sheet"):
		return page
	for n in page.find_children("*", "", true, false):
		if n.has_method("add_sheet") and n.has_method("open_sheet"):
			return n
	return null


## Kartica traka sa stranice Boosters (kad je U3a ugradi), inače ista kartica iz ugovora
## (make_shop_card) stavljena u Shop školjku — dugme i tap rade isto.
func _shop_track_card(shop: Node, track: String) -> Control:
	if shop.has_method("get_page"):
		var page: Node = shop.call("get_page", "boosters")
		var found := page.call("get_card", track) as Control if page != null and page.has_method("get_card") else null
		if K_BoostTrackCard.instance_has(found) and found.is_visible_in_tree():
			(found as Control).refresh()
			var scroll := found.get_parent()
			while scroll != null and not scroll is ScrollContainer:
				scroll = scroll.get_parent()
			if scroll != null:
				(scroll as ScrollContainer).ensure_control_visible(found)
			return found
	var card = K_BoostTrackCard.make_shop_card(track)
	card.position = Vector2(24, 560)
	card.z_index = 5
	shop.add_child(card)
	return card


func _face_center(btn: Control) -> Vector2:
	return btn.get_global_transform() * (btn.call("face_rect") as Rect2).get_center()


## Sheet otvoren do kraja (ulaz gotov).
func _await_sheet(sheet: Control) -> bool:
	var ok := await SmokeWait.until(func() -> bool:
		return sheet.is_open() and not sheet.is_closing() and absf(sheet.panel.position.y - sheet.open_y()) < 1.0, 8.0)
	await _frames(2)
	return ok


## Build 21 (P10): cvijet koji boost čuva stoji u KeptGrid (Not recommended to sell).
func _find_chip(camp_page: Node, type_id: String) -> Node:
	for grid in [camp_page.get("kept_grid"), camp_page.get_node("%CrystalGrid")]:
		for child in (grid as Node).get_children():
			if str(child.call("get_type_id")) == type_id:
				return child
	return null


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		push_error("boost_missing_to_camp_smoke: %d failure(s)" % _fails)
		quit(1)
		return
	print("boost_missing_to_camp_smoke OK")
	quit(0)
