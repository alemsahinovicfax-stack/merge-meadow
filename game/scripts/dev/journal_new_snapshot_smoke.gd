extends SceneTree

## HOME journal handoff — NEW ostaje na kartici cijelu posjetu, tab se briše na
## otvaranje, a odlazak sa stranice gasi NEW (spec Journala § 3.4). U4: Album otvori stranicu
## sezone s NEW (§ 3.2); stranica se osvježi u pripremi huba poslije odlaska, ne u frejmu swipea.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	push_error("journal_new_snapshot_smoke: %s" % msg)
	CampSmokeUtil.restore_save(self, _backup)
	quit(1)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Kartica s NEW cvijetom (clover) na trenutnoj stranici Albuma.
func _row(journal: Node) -> Node:
	return journal.call("row_for", "clover")


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	var gs := get_root().get_node_or_null("GameState")
	if gs == null:
		_fail("GameState missing")
		return
	gs.set("skip_debug_season_unlock", true)
	gs.set("tutorial_complete", true)
	gs.set("discovered_blooms", {"clover": true})
	gs.set("collection_kept_tiers", {})
	gs.set("collection_journal_pending", {"clover": 1})
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return
	await _frames(16)
	var hubs := get_nodes_in_group("meta_hub")
	if hubs.is_empty():
		_fail("hub missing")
		return
	var hub: Node = hubs[0]
	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _frames(20)
	if int(gs.call("count_collection_journal_news")) != 0:
		_fail("opening Journal must clear the tab badge")
		return
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var journal: Node = host.get_node_or_null("Page_%d" % MetaHubPages.COLLECTION)
	var album: Node = journal.call("album") if journal else null
	if album == null or str(album.call("current_season_id")) != SeedCatalog.season_id_for("clover"):
		_fail("the Album should open the page of the NEW bloom (spec § 3.2)")
		return
	var row := _row(journal)
	if row == null or not bool(row.call("is_new_visible")):
		_fail("NEW badge must stay visible after the Journal opens")
		return
	var badges: Array = row.call("badge_rects")
	if badges.is_empty() or not Rect2(Vector2.ZERO, (row as Control).size).encloses(badges[0] as Rect2):
		_fail("the NEW badge should sit inside the card (%s, card %s)" % [str(badges), str((row as Control).size)])
		return
	var segment: Node = journal.call("segment")
	if str(segment.call("badge", "album")) != "NEW":
		_fail("the Album tab should carry NEW while the page shows new blooms")
		return
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(8)
	# NEW se gasi u pripremi huba (miran hub), ne u frejmu swipea.
	await SmokeWait.until(func() -> bool: return not bool(row.call("is_new_visible")), 15.0)
	if bool(row.call("is_new_visible")):
		_fail("leaving Journal must hide NEW (after the hub prewarm)")
		return
	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _frames(20)
	row = _row(journal)
	if row == null or bool(row.call("is_new_visible")):
		_fail("a later visit must not replay NEW")
		return
	if str(segment.call("badge", "album")) != "":
		_fail("a later visit must not show NEW on the Album tab")
		return
	CampSmokeUtil.restore_save(self, _backup)
	print("journal_new_snapshot_smoke OK")
	quit(0)
