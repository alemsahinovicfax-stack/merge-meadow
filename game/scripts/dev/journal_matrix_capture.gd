extends SceneTree

## Dev (U4 · Journal redizajn): slike Journala u pravom hubu, root viewport (aspect kao na telefonu).
## Za screen-matrix.ps1 -Script res://scripts/dev/journal_matrix_capture.gd -Offscreen (6 omjera).
##   album        ulazna stranica (NEW + nagrade: Collect N na traci, pilule na karticama)
##   album_stuck  ista stranica skrolovana: traka zalijepljena iznad kartica (N-17)
##   album_locked zaključana besplatna sezona (kartica uslova)
##   seasons      tab Seasons (zbir, dugme nagrada, grupe)
##   blooms       tab Blooms (filteri, zalijepljeno zaglavlje sezone)
##   night        okvir Night Sky iz Ormara (papir, traka, uglovi; Golden Album nije u ovom buildu)
##   pressed      okvir Pressed Petals
##   detail       detalj cvijeta preko stranice (U4-b: heroj, portret, ‹ ›, T1–T3)
##   detail_t3    isti detalj skrolovan do dna (nagrada ★3, „Collect N coins")
##   mystery      „Not found yet" za neotkriven cvijet (U4-b)
##   rm_album     Reduce motion (mirna nagrada)
## PNG ide u $MM_OUT/<MM_TAG>_journal_<slika>.png. MM_ONLY=album,blooms bira slike.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _out := ""
var _tag := ""
var _only: PackedStringArray = []
var _gs: Node
var _hub: Node
var _journal: Node


func _initialize() -> void:
	call_deferred("_run")


func _wants(shot: String) -> bool:
	return _only.is_empty() or _only.has(shot)


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_journal_%s.png" % [_tag, shot])
	root.get_texture().get_image().save_png(path)
	print("captured ", path, " viewport ", root.get_visible_rect().size)


func _album() -> Node:
	return _journal.call("album")


func _open(sid: String) -> void:
	_journal.call("select_tab", "album", false)
	_album().call("open_page", sid, "", false)
	var t0 := Time.get_ticks_msec()
	while bool(_journal.call("is_building")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await create_timer(0.6).timeout


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_matrix")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [root.size.x, root.size.y]
	var only := OS.get_environment("MM_ONLY")
	if not only.is_empty():
		_only = only.split(",")
	var backup := CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 8450)
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var pages: Array = uj.call("book_pages", _gs.call("get_collection_journal_entries"))
	var p0: Array = pages[0]["entries"]
	var p1: Array = pages[1]["entries"]
	var seen := {}
	var kept := {}
	for e in p0:
		seen[str(e["type_id"])] = true
	for i in 4:
		seen[str(p1[i]["type_id"])] = true
	kept[str(p0[0]["type_id"])] = 3
	kept[str(p0[1]["type_id"])] = 3
	kept[str(p0[2]["type_id"])] = 2
	kept[str(p0[3]["type_id"])] = 2
	kept[str(p1[0]["type_id"])] = 2
	_gs.set("discovered_blooms", seen)
	_gs.set("collection_kept_tiers", kept)
	_gs.set("collection_journal_pending", {str(p0[4]["type_id"]): 1, str(p0[2]["type_id"]): 2})
	_gs.set("journal_t3_claimed", {})
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await create_timer(2.5).timeout
	_hub = current_scene
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await create_timer(1.6).timeout
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_journal = host.get_node("Page_%d" % MetaHubPages.COLLECTION)
	var sid0 := str(pages[0]["sid"])
	await _open(sid0)
	if _wants("album"):
		await _shot("album")
	if _wants("album_stuck"):
		var page: Node = _album().call("current_page")
		var scroll: ScrollContainer = page.call("scroll")
		scroll.scroll_vertical = int(float(page.call("scene_height")) + 120.0)
		await create_timer(0.5).timeout
		await _shot("album_stuck")
		scroll.scroll_vertical = 0
	if _wants("album_locked"):
		for p in pages:
			if str(p["status"]) == "locked" or str(p["status"]) == "ready":
				await _open(str(p["sid"]))
				await _shot("album_locked")
				break
		await _open(sid0)
	if _wants("seasons"):
		_journal.call("select_tab", "seasons", false)
		await create_timer(0.8).timeout
		await _shot("seasons")
	if _wants("blooms"):
		_journal.call("select_tab", "blooms", false)
		await create_timer(0.4).timeout
		var iscroll: ScrollContainer = (_journal.call("index") as Node).call("scroll")
		iscroll.scroll_vertical = 420
		await create_timer(0.6).timeout
		await _shot("blooms")
		iscroll.scroll_vertical = 0
	for frame in ["night", "pressed"]:
		if not _wants(frame):
			continue
		var cos: Object = _gs.get("cosmetics")
		(cos.get("owned") as Dictionary)["journal_" + frame] = true
		_gs.call("equip_cosmetic", "journal_" + frame)
		await _open(sid0)
		await _shot(frame)
		_gs.call("unequip_cosmetic", "journal_frame")
		await create_timer(0.3).timeout
	if _wants("detail"):
		await _open(sid0)
		_journal.call("open_flower_detail", str(p0[0]["type_id"]), false)
		await create_timer(0.8).timeout
		await _shot("detail")
		if _wants("detail_t3"):
			var dscroll: ScrollContainer = (_journal.get("_detail") as Node).call("scroll_node")
			dscroll.scroll_vertical = 100000
			await create_timer(0.6).timeout
			await _shot("detail_t3")
		_journal.call("close_flower_detail", false)
		await create_timer(0.3).timeout
	if _wants("mystery"):
		await _open(sid0)
		# Prvi neotkriven cvijet (stranica 2 ima viđena samo prva 4).
		var unseen := ""
		for pg in pages:
			for e in (pg as Dictionary)["entries"]:
				if unseen.is_empty() and not seen.has(str(e["type_id"])):
					unseen = str(e["type_id"])
		_journal.call("_show_mystery", unseen)
		await create_timer(0.8).timeout
		await _shot("mystery")
		(_journal.get("_detail") as Node).call("close_mystery", false)
		await create_timer(0.3).timeout
	if _wants("rm_album"):
		_gs.set("reduce_motion", true)
		_journal.call("refresh_for_meta_hub")
		await _open(sid0)
		await _shot("rm_album")
		_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, backup)
	print("journal_matrix_capture OK")
	quit(0)
