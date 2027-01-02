extends SceneTree

## Build 24 (§ 8.6 + § 8.8): slike za pod-plan docs/06-production/build-24/journal-sezona.md —
## Home kartica s porukom „ready to unlock", kartica spremne sezone (tačka + kvačice), tagline na
## polju, Journal (zaglavlje s taglineom, zalijepljeno zaglavlje, detalj T2 i T3), Camp kartica.
## Treba pravo crtanje (ne headless): prozor van ekrana, --audio-driver Dummy, APPDATA = kopija.
## PNG ide u $MM_OUT/<MM_TAG>_<slika>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _out := ""
var _tag := "shot"
var _gs: Node
var _hub: Node


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_%s.png" % [_tag, shot])
	root.get_texture().get_image().save_png(path)
	print("captured %s" % path)


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_user_data_dir()
	_tag = OS.get_environment("MM_TAG") if not OS.get_environment("MM_TAG").is_empty() else "shot"
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", "country_bloom")
	_gs.call("mark_tutorial_complete")
	_gs.set("reduce_motion", true)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	_gs.set("discovered_blooms", {"clover": true, "daisy": true, "tulip": true, "sunflower": true, "pumpkin": true})
	_gs.set("collection_kept_tiers", {"clover": 3, "daisy": 1, "tulip": 2, "sunflower": 1, "pumpkin": 3})
	_gs.set("journal_t3_claimed", {"clover": true, "pumpkin": true})
	_gs.set("collection_journal_pending", {})
	var grown: Dictionary = _gs.get("crystal_stash_domain").get("grown")
	grown["pumpkin"] = 12
	grown["clover"] = 31
	_gs.set("wallet_coins", 2500)
	_gs.set("garden_crystal_stash", {"pumpkin": 40})
	(_gs.get("season_ready") as Object).call("reset")

	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = get_nodes_in_group("meta_hub")[0]
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.6)
	var stage: Node = _page(MetaHubPages.MAIN).get_node("%SeasonStage")
	await _shot("1_home_toast")
	stage.call("show_season", "frost_orchard", false)
	await _wait(0.8)
	await _shot("2_home_ready_card")
	# Jedan uslov ispunjen: čipovi umjesto Unlock — ★3 čip mint s kvačicom, coini kremasti.
	_gs.set("wallet_coins", 1800)
	stage.call("refresh")
	await _wait(0.5)
	await _shot("2b_home_short_card")
	_gs.set("wallet_coins", 2500)
	stage.call("refresh")
	await _wait(0.3)
	stage.call("show_season", "country_bloom", false)
	await _wait(0.4)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.0)
	await _shot("3_home_field_tagline")
	stage.call("close_season_field", false)
	await _wait(0.4)

	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	var journal := _page(MetaHubPages.COLLECTION)
	var t0 := Time.get_ticks_msec()
	# U4: Journal je knjiga — stranica sezone pumpkin, traka sezone iznad kartica.
	var album: Node = journal.call("album")
	album.call("open_page", SeedCatalog.season_id_for("pumpkin"), "", false)
	while (journal.call("row_for", "pumpkin") == null or bool(journal.call("is_building"))) and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
	await _wait(0.5)
	var page: Node = album.call("current_page")
	var scroll: ScrollContainer = page.call("scroll")
	scroll.scroll_vertical = 0
	await _wait(0.3)
	await _shot("4_journal_header")
	scroll.scroll_vertical = int(float(page.call("scene_height")) + 120.0)
	await _wait(0.4)
	await _shot("5_journal_sticky")
	scroll.scroll_vertical = 0
	await _wait(0.3)
	journal.call("open_flower_detail", "tulip", false)
	await _wait(0.5)
	await _shot("6_journal_detail_t2")
	journal.call("close_flower_detail", false)
	journal.call("open_flower_detail", "pumpkin", false)
	await _wait(0.5)
	await _shot("7_journal_detail_t3")
	journal.call("close_flower_detail", false)

	# Promjena stanja zaboravi „viđeno" (kartica na Homeu je bila otvorena) → tačka na Unlock u Campu.
	_gs.set("wallet_coins", 0)
	(_gs.get("season_ready") as Object).call("dot_on")
	_gs.set("wallet_coins", 2500)
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(1.0)
	var camp := _page(MetaHubPages.CAMP)
	var link := camp.get_node_or_null("%SeasonLinkCard") as Control
	if link != null:
		link.call("refresh")
		var p := link.get_parent()
		while p != null and not (p is ScrollContainer):
			p = p.get_parent()
		if p != null:
			(p as ScrollContainer).ensure_control_visible(link)
		await _wait(0.5)
	await _shot("8_camp_ready")
	quit(0)
