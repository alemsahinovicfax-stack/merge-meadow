extends SceneTree

## Build 24 · § 12.6 (I5): slike za pod-plan docs/06-production/build-24/pip-plijen-motivi.md —
## motiv plaćene teme na Home kartici (sve teme s motivom), na Camp kartici, u Journal zaglavlju i
## na naslovu ekrana plijena; uz Home i plijen i 2,5× uvećanje oko motiva.
## Treba pravo crtanje (ne headless): prozor van ekrana, --audio-driver Dummy, APPDATA = kopija.
## PNG ide u $MM_OUT/<MM_TAG>_motif_<slika>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PAID := ["moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]
const ZOOM := 2.5

var _out := ""
var _tag := "shot"
var _gs: Node
var _hub: Node
var _motif: Script


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


## Slika ekrana; s `focus` (globalno, kanvas) i uvećana oko te tačke.
func _shot(shot: String, focus: Vector2 = Vector2(-1, -1)) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_motif_%s.png" % [_tag, shot])
	root.get_texture().get_image().save_png(path)
	print("captured %s" % path)
	if focus.x < 0.0:
		return
	var keep := root.canvas_transform
	var v := root.get_visible_rect().size * 0.5
	root.canvas_transform = Transform2D(0.0, Vector2(ZOOM, ZOOM), 0.0, v - focus * ZOOM)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_motif_%s_zoom.png" % [_tag, shot]))
	root.canvas_transform = keep
	await process_frame


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_user_data_dir()
	_tag = OS.get_environment("MM_TAG") if not OS.get_environment("MM_TAG").is_empty() else "shot"
	_motif = load("res://scripts/visual/ui_theme_motif.gd")
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("mark_tutorial_complete")
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	for sid in PAID:
		_gs.call("grant_paid_season", sid)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = current_scene
	# Home: kartica svake teme s motivom.
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.6)
	var home: Node = _page(MetaHubPages.MAIN)
	var stage: Control = home.get_node("%SeasonStage")
	var n := 0
	for sid in PAID:
		if not bool(_motif.call("has_motif", sid)):
			continue
		n += 1
		_gs.call("set_paid_strip_focus", sid)
		_gs.call("set_home_band", "paid")
		home.call("refresh_for_meta_hub")
		await _wait(0.8)
		var content: Control = stage.call("get_card_content")
		var r: Rect2 = content.get_global_transform_with_canvas() * (content.call("motif_rect") as Rect2)
		await _shot("%d_home_%s" % [n, sid], r.get_center() + Vector2(-120.0, 60.0) if n == 1 else Vector2(-1, -1))
	# Journal: zaglavlje prve teme s motivom pri vrhu liste.
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _wait(0.8)
	var journal: Node = _page(MetaHubPages.COLLECTION)
	var total := int(journal.call("total_season_count"))
	while (journal.get("_groups") as Array).size() < total:
		journal.call("_add_season", (journal.get("_groups") as Array).size())
		await _frames(2)
	await _wait(0.4)
	var scroll: ScrollContainer = journal.get("list_scroll")
	for g in journal.get("_groups"):
		if bool(_motif.call("has_motif", str(g["sid"]))):
			var group: Control = g["group"]
			scroll.scroll_vertical = int(group.position.y) - 40
			break
	await _wait(0.5)
	await _shot("5_journal")
	# Camp: ponuda prve plaćene teme koju igrač nema (Moonlit Warren).
	_gs.call("clear_owned_paid_seasons")
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(0.6)
	var camp: Node = _page(MetaHubPages.CAMP)
	camp.call("refresh_for_meta_hub")
	await _wait(0.6)
	var card: Control = camp.get_node("%SeasonLinkCard")
	var cr: Rect2 = card.get_global_transform_with_canvas() * (card.call("motif_rect") as Rect2)
	await _shot("6_camp", cr.get_center() + Vector2(-160.0, 60.0))
	for sid in PAID:
		_gs.call("grant_paid_season", sid)
	# Ekran plijena poslije runa u Coral Tide.
	_gs.call("set_active_season", "coral_tide")
	var seeds: Array = SeasonCatalog.types_for_season("coral_tide")
	_gs.call("finish_run", {str(seeds[0]): 3, str(seeds[1]): 1}, 4, true, 42.0)
	change_scene_to_file("res://scenes/ui/loot_screen.tscn")
	await _wait(1.6)
	var modal: Control = current_scene.get("modal")
	var plate: Control = modal.get("plate")
	await _shot("7_loot_coral", plate.get_global_transform_with_canvas() * (plate.size * 0.5))
	quit(0)
