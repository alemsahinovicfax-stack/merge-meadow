extends SceneTree

## U4 · Journal prstom (PRAVI dodir kroz TouchDrive: InputEventScreenTouch / ScreenDrag, viewport i
## Input s emuliranim mišem kao na telefonu — greske-katalog #60):
##   1. Album: uspravni potez preko kartice skrola stranicu, ne otvori detalj; tap poslije skrola radi;
##   2. Album: vodoravni potez preko stranice lista knjigu, hub ostaje na Journalu (pitanje 4);
##   3. rail: vodoravni potez skrola jezičke, ne lista knjigu ni hub; tap na jezičak i dalje radi;
##   4. Seasons: uspravni potez preko reda skrola i ne otvori stranicu; tap na red otvori Album na toj
##      stranici;
##   5. Blooms: tap na čip filtrira; uspravni potez preko pločice skrola i ne otvori detalj; tap na
##      pločicu otvori detalj; zalijepljeno zaglavlje: tap otvori stranicu u Albumu (ne pločicu ispod);
##   6. Seasons / Blooms nisu knjiga: vodoravni potez tamo vodi hub na susjednu stranicu.
##   godot --headless --path game -s res://scripts/dev/touch_scroll_journal_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _gs: Node
var _hub: Node
var _journal: Node
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("touch_scroll_journal_smoke: %s" % msg)
	print("touch_scroll_journal_smoke FAIL: %s" % msg)


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _page_index() -> int:
	return int(_hub.call("current_page_index"))


func _album() -> Node:
	return _journal.call("album")


func _await_turn() -> void:
	var t0 := Time.get_ticks_msec()
	while bool(_album().call("is_turning")) and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	await TouchDrive.frames(self, 3)


func _close_detail() -> void:
	if bool(_journal.call("is_flower_detail_open")):
		_journal.call("close_flower_detail", false)
		await TouchDrive.frames(self, 4)


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var pages: Array = uj.call("book_pages", _gs.call("get_collection_journal_entries"))
	var e0: Array = pages[0]["entries"]
	var seen: Dictionary = {}
	for e in e0:
		seen[str(e["type_id"])] = true
	_gs.set("discovered_blooms", seen)
	_gs.set("collection_kept_tiers", {})
	_gs.set("collection_journal_pending", {})
	_gs.set("journal_t3_claimed", {})
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)

	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await TouchDrive.frames(self, 16)
	_hub = get_nodes_in_group("meta_hub")[0]
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await TouchDrive.frames(self, 8)
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_journal = host.get_node("Page_%d" % MetaHubPages.COLLECTION)
	var album := _album()
	album.call("open_page", str(pages[0]["sid"]), "", false)
	var t0 := Time.get_ticks_msec()
	while bool(_journal.call("is_building")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await TouchDrive.frames(self, 4)
	var page: Node = album.call("current_page")
	var scroll: ScrollContainer = page.call("scroll")

	# 1 · uspravni potez preko kartice
	var card := _journal.call("row_for", str(e0[3]["type_id"])) as Control
	var at := card.get_global_rect().get_center()
	scroll.scroll_vertical = 0
	await TouchDrive.swipe(self, at, Vector2(0.0, -320.0))
	if scroll.scroll_vertical < 120:
		_fail("a vertical drag over a card should scroll the page (scroll %d)" % scroll.scroll_vertical)
	if bool(_journal.call("is_flower_detail_open")):
		_fail("a drag over a card must not open its detail")
		await _close_detail()
	if _page_index() != MetaHubPages.COLLECTION:
		_fail("a vertical drag must keep the hub on the Journal")
	# Inercija zna odnijeti karticu iz kadra (pravi renderer pod opterećenjem, #532): sačekaj da stane i dovedi
	# je u kadar. Testira se tap poslije skrola, a ne gdje je skrol stao.
	await TouchDrive.settle(self, scroll)
	if not scroll.get_global_rect().has_point(_center(card)):
		print("touch_scroll_journal_smoke: the card left the page after the swipe (scroll %d), bringing it back"
			% scroll.scroll_vertical)
		if not await TouchDrive.bring_into_view(self, scroll, card):
			_fail("setup: the card could not be brought into view after the scroll")
	await TouchDrive.tap(self, _center(card))
	await TouchDrive.frames(self, 4)
	if not bool(_journal.call("is_flower_detail_open")):
		_fail("a tap after scrolling should still open the card detail")
	await _close_detail()
	scroll.scroll_vertical = 0
	await TouchDrive.frames(self, 3)

	# 2 · vodoravni potez preko stranice lista knjigu
	var sid0 := str(album.call("current_season_id"))
	var book := album.call("book") as Control
	var mid := book.get_global_rect().get_center()
	await TouchDrive.swipe(self, mid + Vector2(250.0, 0.0), Vector2(-520.0, 0.0))
	await _await_turn()
	if str(album.call("current_season_id")) == sid0:
		_fail("a left swipe over the book should turn to the next page")
	if _page_index() != MetaHubPages.COLLECTION:
		_fail("a swipe in the book must not move the hub (page %d)" % _page_index())
	album.call("open_page", sid0, "", false)
	await TouchDrive.frames(self, 4)

	# 3 · rail
	var rail := album.call("rail") as ScrollContainer
	var order: PackedStringArray = rail.call("season_order")
	var rr := rail.get_global_rect()
	var h0 := rail.scroll_horizontal
	await TouchDrive.swipe(self, Vector2(rr.end.x - 120.0, rr.get_center().y), Vector2(-420.0, 0.0))
	if rail.scroll_horizontal <= h0 and rail.get_h_scroll_bar().max_value > rr.size.x + 1.0:
		_fail("a sideways drag on the rail should scroll the tabs (%d -> %d)" % [h0, rail.scroll_horizontal])
	if str(album.call("current_season_id")) != sid0 or bool(album.call("is_turning")):
		_fail("a drag on the rail must not turn the book page")
	if _page_index() != MetaHubPages.COLLECTION:
		_fail("a drag on the rail must not move the hub")
	var tab := rail.call("tab_for", order[1]) as Control
	if tab != null and rail.get_global_rect().has_point(_center(tab)):
		await TouchDrive.tap(self, _center(tab))
		await _await_turn()
		if str(album.call("current_season_id")) != order[1]:
			_fail("a tap on a rail tab after scrolling should open %s" % order[1])

	# 4 · Seasons
	var seg := _journal.call("segment") as Node
	await TouchDrive.tap(self, _center(seg.call("zone", "seasons") as Control))
	await TouchDrive.wait(self, 0.4)
	if str(_journal.call("current_tab")) != "seasons":
		_fail("a tap on the Seasons tab should open the contents")
	var contents := _journal.call("contents") as ScrollContainer
	var row := contents.call("row_for", order[0]) as Control
	contents.scroll_vertical = 0
	await TouchDrive.frames(self, 2)
	await TouchDrive.swipe(self, _center(row), Vector2(0.0, -300.0))
	if contents.scroll_vertical < 100:
		_fail("a vertical drag over a Seasons row should scroll (scroll %d)" % contents.scroll_vertical)
	if str(_journal.call("current_tab")) != "seasons":
		_fail("a drag over a Seasons row must not open its page")
	contents.scroll_vertical = 0
	await TouchDrive.frames(self, 3)
	var target := order[2]
	row = contents.call("row_for", target) as Control
	await TouchDrive.tap(self, _center(row))
	await _await_turn()
	if str(_journal.call("current_tab")) != "album" or str(album.call("current_season_id")) != target:
		_fail("a tap on the %s row should open its page in the Album (tab %s, page %s)" % [target, str(_journal.call("current_tab")), str(album.call("current_season_id"))])

	# 5 · Blooms
	await TouchDrive.tap(self, _center(seg.call("zone", "blooms") as Control))
	await TouchDrive.wait(self, 0.4)
	var index := _journal.call("index") as Control
	await TouchDrive.tap(self, _center(index.call("chip", "missing") as Control))
	await TouchDrive.frames(self, 3)
	if str(index.get("filter")) != "missing":
		_fail("a tap on the Missing chip should filter the Blooms")
	await TouchDrive.tap(self, _center(index.call("chip", "all") as Control))
	await TouchDrive.frames(self, 3)
	var iscroll := index.call("scroll") as ScrollContainer
	iscroll.scroll_vertical = 0
	await TouchDrive.frames(self, 2)
	var tile := index.call("tile_for", str(e0[0]["type_id"])) as Control
	await TouchDrive.swipe(self, _center(tile), Vector2(0.0, -360.0))
	if iscroll.scroll_vertical < 100:
		_fail("a vertical drag over a tile should scroll the Blooms (scroll %d)" % iscroll.scroll_vertical)
	if bool(_journal.call("is_flower_detail_open")):
		_fail("a drag over a tile must not open its detail")
		await _close_detail()
	var sticky := index.call("sticky_head") as Control
	if sticky.visible:
		var ssid := str(sticky.get("sid"))
		await TouchDrive.tap(self, _center(sticky))
		await _await_turn()
		if bool(_journal.call("is_flower_detail_open")):
			_fail("a tap on the sticky season header must not open the tile under it")
			await _close_detail()
		if str(_journal.call("current_tab")) != "album" or str(album.call("current_season_id")) != ssid:
			_fail("a tap on the sticky header should open %s in the Album" % ssid)
		await TouchDrive.tap(self, _center(seg.call("zone", "blooms") as Control))
		await TouchDrive.wait(self, 0.4)
	else:
		_fail("setup: scrolled into a season, the Blooms header should stick")
	iscroll.scroll_vertical = 0
	await TouchDrive.frames(self, 3)
	tile = index.call("tile_for", str(e0[0]["type_id"])) as Control
	await TouchDrive.tap(self, _center(tile))
	await TouchDrive.frames(self, 4)
	if not bool(_journal.call("is_flower_detail_open")):
		_fail("a tap on a discovered tile should open its detail")
	await _close_detail()

	# 6 · Blooms nije knjiga: vodoravni potez vodi hub dalje
	var ir := iscroll.get_global_rect()
	await TouchDrive.swipe(self, Vector2(ir.end.x - 120.0, ir.get_center().y), Vector2(-640.0, 0.0))
	if _page_index() == MetaHubPages.COLLECTION:
		_fail("a sideways swipe on Blooms should move the hub to the next page")
	if TouchDrive.sent == 0:
		_fail("TouchDrive sent no events")
	_finish()


func _finish() -> void:
	_gs.set("reduce_motion", false)
	TouchDrive.reset()
	var t0 := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("touch_scroll_journal_smoke FAILED")
		quit(1)
		return
	print("touch_scroll_journal_smoke OK")
	quit(0)
