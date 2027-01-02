extends SceneTree

## U4 · Journal redizajn (spec `design/ui-redesign/journal/spec.md`, plan-ugradnje § 6.7) kroz pravi hub
## i PRAVI dodir (TouchDrive, InputEventScreenTouch / ScreenDrag):
##   1. tri taba: tap na Seasons / Blooms / Album mijenja panel, palac segmenta ide za tapom;
##   2. knjiga: jezičak po stranici, redom besplatne pa teme; ulazna stranica = aktivna sezona s NEW;
##   3. listanje prevlačenjem: lijevo = sljedeća stranica (okret 0,52 s), desno = nazad; na prvoj
##      stranici prevlačenje desno ne lista (gumica, vrati se) i hub ostaje na Journalu;
##   4. tap na jezičak 3 dalje = skok (jedan okret), rail centrira aktivni jezičak;
##   5. tap kroz zalijepljenu traku sezone ne pogodi karticu ispod (b24 #2): detalj se ne otvori,
##      stranica ide na vrh; traka ima papir okvira (b24 #7);
##   6. N-17: bedževi kartica (NEW, Week) su ispod trake: apsolutni z ≤ z trake i traka je kasnije u stablu;
##   7. Collect N na traci: sve nagrade stranice u brojač, kartice više ne čekaju, traka bez dugmeta;
##   8. red sadržaja (Seasons) i „Open ›" (Blooms) otvore tu stranicu u Albumu;
##   9. sljedeća stranica je gotova unaprijed (hub_prewarm_step), okret je ne gradi;
##  10. Reduce motion (spec § 10): prelaz taba bez pomaka (samo pretapanje), okret × 0,55 (286 ms, i dalje
##      okret, ne skok), dodir i dalje lista.
##   godot --headless --path game -s res://scripts/dev/journal_book_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _gs: Node
var _hub: Node
var _journal: Node
var _failed := false
## Skripte igre kroz load() (katalog #160: class_name u -s smokeu vuče autoloade kroz zavisnosti).
var UJ: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("journal_book_smoke: %s" % msg)
	print("journal_book_smoke FAIL: %s" % msg)


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _album() -> Control:
	return _journal.call("album") as Control


func _await_turn() -> void:
	var t0 := Time.get_ticks_msec()
	while bool(_album().call("is_turning")) and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	await TouchDrive.frames(self, 3)


func _abs_z(n: CanvasItem) -> int:
	var z := 0
	var node: Node = n
	while node != null and node is CanvasItem:
		z += (node as CanvasItem).z_index
		if not (node as CanvasItem).z_as_relative:
			break
		node = node.get_parent()
	return z


func _run() -> void:
	_gs = root.get_node("GameState")
	UJ = load("res://scripts/visual/ui_journal.gd")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var entries: Array = _gs.call("get_collection_journal_entries")
	var pages: Array = UJ.call("book_pages", entries)
	if pages.size() < 5:
		_fail("need at least 5 pages in the book (got %d)" % pages.size())
		return _finish()
	var active := str(_gs.get("active_season_id"))
	var first: Dictionary = pages[0]
	var e0: Array = first["entries"]
	var t3a := str(e0[e0.size() - 1]["type_id"])
	var t3b := str(e0[e0.size() - 2]["type_id"])
	var t2 := str(e0[0]["type_id"])
	_gs.set("discovered_blooms", {t3a: true, t3b: true, t2: true})
	_gs.set("collection_kept_tiers", {t3a: 3, t3b: 3, t2: 2})
	_gs.set("collection_journal_pending", {t2: 2})
	_gs.set("journal_t3_claimed", {})
	_gs.set("wallet_coins", 100)

	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await TouchDrive.frames(self, 16)
	_hub = get_nodes_in_group("meta_hub")[0]
	# Priprema dok je Journal van ekrana (kuka huba): stranica i sljedeća gotove prije ulaska.
	var t0 := Time.get_ticks_msec()
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	while host.get_node_or_null("Page_%d" % MetaHubPages.COLLECTION) == null and Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	_journal = host.get_node("Page_%d" % MetaHubPages.COLLECTION)
	t0 = Time.get_ticks_msec()
	# Integracija (talas 2): album gradi trenutnu pa susjednu stranicu komad po frejmu (~2,6 s svaka headless) i
	# čeka grbove jahača — u punom hubu 5,7–9,9 s na laptopu pod opterećenjem (i prije U4-c 8,1–8,3 s), pa je
	# 10 s bilo na granici. Provjera je „gotovo dok je Journal van ekrana", ne rok.
	while not bool(_journal.call("prewarm_done")) and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	if not bool(_journal.call("prewarm_done")):
		_fail("hub_prewarm_step never finished while the Journal was off screen")
	else:
		print("journal_book_smoke: hub prewarm done in %d ms" % (Time.get_ticks_msec() - t0))
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await TouchDrive.frames(self, 8)

	# 2. knjiga
	var album := _album()
	var order: Array = (album.call("rail") as Node).call("season_order")
	if order.size() != pages.size():
		_fail("rail has %d tabs for %d pages" % [order.size(), pages.size()])
	var seen_paid := false
	for p in pages:
		if str(p["kind"]) == "paid":
			seen_paid = true
		elif seen_paid and str(p["kind"]) == "free":
			_fail("free season %s after a theme pack in the book" % str(p["sid"]))
	var entry := str(UJ.call("entry_page", pages, active, ""))
	if str(album.call("current_season_id")) != str(first["sid"]) and str(album.call("current_season_id")) != entry:
		_fail("entry page should be %s, got %s" % [entry, str(album.call("current_season_id"))])
	album.call("open_page", str(first["sid"]), "", false)
	await TouchDrive.frames(self, 3)

	# 1. tabovi
	var seg: Control = _journal.call("segment")
	for id in ["seasons", "blooms", "album"]:
		var z: Control = seg.call("zone", id)
		await TouchDrive.tap(self, _center(z))
		await TouchDrive.wait(self, 0.35)
		if str(_journal.call("current_tab")) != id:
			_fail("tap on the %s tab did not select it (tab=%s)" % [id, str(_journal.call("current_tab"))])
	if not album.visible or (_journal.call("contents") as Control).visible:
		_fail("Album panel should be the only one visible")

	# 9. sljedeća stranica gotova unaprijed
	var next_sid := str(pages[1]["sid"])
	var spare: Control = album.call("page_for", next_sid)
	if spare == null or not bool(spare.call("is_built")):
		_fail("next page %s should be built ahead (prewarm)" % next_sid)

	# 3. prevlačenje lijevo = sljedeća stranica; desno na prvoj = gumica
	var book: Control = album.call("book")
	var br := book.get_global_rect()
	await TouchDrive.drag(self, Vector2(br.position.x + br.size.x * 0.8, br.position.y + 600.0), Vector2(br.position.x + br.size.x * 0.2, br.position.y + 610.0))
	await _await_turn()
	if str(album.call("current_season_id")) != next_sid:
		_fail("swipe left should turn to %s, got %s" % [next_sid, str(album.call("current_season_id"))])
	if int(_hub.call("current_page_index")) != MetaHubPages.COLLECTION:
		_fail("a swipe in the book must not change the hub page")
	await TouchDrive.drag(self, Vector2(br.position.x + br.size.x * 0.2, br.position.y + 600.0), Vector2(br.position.x + br.size.x * 0.8, br.position.y + 610.0))
	await _await_turn()
	if str(album.call("current_season_id")) != str(first["sid"]):
		_fail("swipe right should turn back to %s, got %s" % [str(first["sid"]), str(album.call("current_season_id"))])
	await TouchDrive.drag(self, Vector2(br.position.x + br.size.x * 0.2, br.position.y + 600.0), Vector2(br.position.x + br.size.x * 0.8, br.position.y + 610.0))
	await TouchDrive.wait(self, 0.5)
	if str(album.call("current_season_id")) != str(first["sid"]) or absf((album.call("current_page") as Control).position.x) > 0.5:
		_fail("swipe right on the first page must snap back (sid=%s, x=%.1f)" % [str(album.call("current_season_id")), (album.call("current_page") as Control).position.x])
	if int(_hub.call("current_page_index")) != MetaHubPages.COLLECTION:
		_fail("rubber band on the first page must not swipe the hub")

	# 4. skok preko jezička
	var far := str(pages[mini(3, pages.size() - 1)]["sid"])
	await TouchDrive.tap(self, _center((album.call("rail") as Node).call("tab_for", far)))
	await _await_turn()
	if str(album.call("current_season_id")) != far:
		_fail("tap on the %s tab should jump there, got %s" % [far, str(album.call("current_season_id"))])
	album.call("open_page", str(first["sid"]), "", false)
	await TouchDrive.frames(self, 3)

	# 5. tap kroz zalijepljenu traku
	var page: Control = album.call("current_page")
	(page.call("scroll") as ScrollContainer).scroll_vertical = int(float(page.call("scene_height")) + 340.0)
	await TouchDrive.frames(self, 3)
	if not bool(page.call("is_bar_stuck")):
		_fail("the season bar should stick after scrolling past the scene")
	var bar: Control = page.call("bar")
	if bar.get_global_rect().position.y > page.get_global_rect().position.y + 1.0:
		_fail("stuck bar should sit at the top of the page")
	var under := bar.get_global_rect().get_center() + Vector2(-300.0, 0.0)
	await TouchDrive.tap(self, under)
	await TouchDrive.wait(self, 0.45)
	if bool(_journal.call("is_flower_detail_open")):
		_fail("tap on the stuck bar opened a flower detail under it (#2)")
		_journal.call("close_flower_detail", false)
	if (page.call("scroll") as ScrollContainer).scroll_vertical > 2:
		_fail("tap on the bar should scroll the page to the top (scroll=%d)" % (page.call("scroll") as ScrollContainer).scroll_vertical)

	# 6. N-17
	(page.call("scroll") as ScrollContainer).scroll_vertical = int(float(page.call("scene_height")) + 80.0)
	await TouchDrive.frames(self, 3)
	var bar_z := _abs_z(bar)
	for c in page.call("cards"):
		if not (c as Control).visible or (c.call("badge_rects") as Array).is_empty():
			continue
		var parts: Array = [c]
		parts.append_array((c as Node).find_children("*", "CanvasItem", true, false))
		for n in parts:
			if _abs_z(n) > bar_z:
				_fail("card %s: %s z %d above the season bar z %d (N-17)" % [str(c.call("get_type_id")), (n as Node).name, _abs_z(n), bar_z])
	if bar.get_index() < (page.call("scroll") as Node).get_index():
		_fail("season bar must come after the page scroll in the tree (drawn over the cards)")
	(page.call("scroll") as ScrollContainer).scroll_vertical = 0
	await TouchDrive.frames(self, 2)

	# 7. Collect N
	var collect: Control = bar.call("collect_button")
	if collect == null or not collect.visible:
		_fail("Collect N should be on the bar with 2 rewards waiting")
	else:
		var coins0 := int(_gs.get("wallet_coins"))
		var want := int(_gs.call("journal_t3_reward", t3a)) + int(_gs.call("journal_t3_reward", t3b))
		await TouchDrive.tap(self, _center(collect))
		await TouchDrive.wait(self, 1.2)
		var got := int(_gs.get("wallet_coins")) - coins0
		if got != want:
			_fail("Collect N should add %d coins, added %d" % [want, got])
		for id in [t3a, t3b]:
			var c: Control = page.call("card_for", id)
			if c == null or bool(c.call("is_t3_claim_waiting")):
				_fail("card %s should not wait for a reward after Collect N" % id)
		if collect.visible:
			_fail("Collect N should leave the bar after collecting")

	# 8. Seasons / Blooms → stranica
	var target := str(pages[2]["sid"])
	await TouchDrive.tap(self, _center(seg.call("zone", "seasons")))
	await TouchDrive.wait(self, 0.35)
	var row: Control = (_journal.call("contents") as Node).call("row_for", target)
	if row == null:
		_fail("Seasons has no row for %s" % target)
	else:
		(_journal.call("contents") as ScrollContainer).ensure_control_visible(row)
		await TouchDrive.frames(self, 3)
		await TouchDrive.tap(self, _center(row))
		await _await_turn()
		await TouchDrive.wait(self, 0.3)
		if str(_journal.call("current_tab")) != "album" or str(album.call("current_season_id")) != target:
			_fail("Seasons row should open %s in the Album (tab=%s page=%s)" % [target, str(_journal.call("current_tab")), str(album.call("current_season_id"))])

	# 10. Reduce motion
	_gs.set("reduce_motion", true)
	await TouchDrive.tap(self, _center(seg.call("zone", "blooms")))
	var moved := 0.0
	for _i in 14:
		await process_frame
		moved = maxf(moved, absf((_journal.call("index") as Control).position.x))
	if moved > 0.5:
		_fail("Reduce motion: the tab change must only fade, the panel moved %.1f px" % moved)
	await TouchDrive.tap(self, _center(seg.call("zone", "album")))
	await TouchDrive.wait(self, 0.35)
	var from_sid := str(album.call("current_season_id"))
	var t_turn := Time.get_ticks_usec()
	if not bool(album.call("turn_by", 1)) and not bool(album.call("turn_by", -1)):
		_fail("Reduce motion: no neighbour page to turn to")
	var turned := false
	while Time.get_ticks_usec() - t_turn < 2000000:
		await process_frame
		turned = turned or bool(album.call("is_turning"))
		if turned and not bool(album.call("is_turning")):
			break
	var turn_ms := float(Time.get_ticks_usec() - t_turn) / 1000.0
	if not turned or str(album.call("current_season_id")) == from_sid:
		_fail("Reduce motion: the page should still turn (sid %s)" % str(album.call("current_season_id")))
	elif turn_ms > 450.0:
		_fail("Reduce motion: the turn took %.0f ms (want 286 ms, × 0.55)" % turn_ms)
	_gs.set("reduce_motion", false)

	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("journal_book_smoke FAILED")
		quit(1)
	else:
		print("journal_book_smoke OK")
		quit(0)
