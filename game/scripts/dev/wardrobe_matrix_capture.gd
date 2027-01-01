extends SceneTree

## Ormar, redizajn 2027-01: slike na matrici omjera (scripts/screen-matrix.ps1 -Script … -Offscreen).
## Pravi prozor (ne headless), root viewport, save je APPDATA kopija. Po omjeru: Pip (vrh i odskrolano),
## Meadow, Album, Trail (2 uključena), novi igrač (samo Classic + „+N more"). Uz svaku sliku u log ide
## provjera rasporeda: sheet od vrha stranice, mreža završava na stranici, ≥ 1,5 red kartica ispod bine.
## PNG: $MM_OUT/<MM_TAG>_wardrobe_<korak>.png
## Bez statičkih tipova za klase koje vide GameState (-s skripta, greske-katalog #250).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _out := ""
var _tag := ""
var _gs: Node
var _bad := 0


func _initialize() -> void:
	call_deferred("_run")


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_wardrobe_%s.png" % [_tag, shot]))
	print("captured ", shot, " viewport ", root.get_visible_rect().size)


func _check(ws: Node, page: Control, step: String) -> void:
	var panel := ws.call("sheet_node") as Control
	var grid := ws.call("grid_scroll") as Control
	var stage: Rect2 = ws.call("stage_rect")
	var top := panel.get_global_rect().position.y - page.get_global_rect().position.y
	var rows := grid.get_global_rect().size.y / (UiWardrobe.CARD3.y + UiWardrobe.GRID3_GAP)
	var grid_end := grid.get_global_rect().end.y
	var page_end := page.get_global_rect().end.y
	var ok := absf(top - UiWardrobe.TOP_GAP) < 1.5 and grid_end <= page_end + 0.5 and rows >= 1.49
	if not ok:
		_bad += 1
	print("%s layout %s: page %.0f · top %.0f · stage %.0f · grid rows %.2f · grid end %.0f / page end %.0f" % [
		"OK " if ok else "BAD", step, page.size.y, top, stage.size.y, rows, grid_end, page_end])


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_matrix")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [root.size.x, root.size.y]
	_gs = root.get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"pip_blossom": true, "pip_sky": true, "pip_frost": true, "pip_honey": true, "pip_lantern": true,
		"meadow_sunset": true, "meadow_lavender": true, "journal_gold": true,
		"trail_paper_lanterns": true, "trail_windmill": true, "trail_flower_arch": true,
		"trail_scarecrow": true, "trail_iceberg": true})
	cos.set("equipped", {"pip_skin": "pip_frost", "meadow_bg": "meadow_lavender", "journal_frame": "journal_gold"})
	cos.set("trail_on", [] as Array[String])
	cos.set("wardrobe_seen", 99)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await create_timer(2.5).timeout
	var hub: Node = current_scene
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await create_timer(0.8).timeout
	var page := hub.find_child("Page_%d" % MetaHubPages.MAIN, true, false) as Control
	var stage: Node = page.get_node_or_null("%SeasonStage")
	var sid := str(_gs.get("active_season_id"))
	stage.call("open_season_field", sid)
	var tw: Tween = stage.get("_field_tween")
	if tw:
		tw.kill()
	stage.call("_set_u", 1.0)
	stage.call("_on_field_tween_finished")
	await create_timer(1.2).timeout
	var ws: Node = page.get("wardrobe_sheet")
	ws.call("open", sid, false, "pip_skin")
	# Slike bine i izloga stižu iz pozadine (BackgroundLoad); na sporom laptopu 1 s nije uvijek dosta.
	await create_timer(2.5).timeout
	_check(ws, page, "pip")
	await _shot("1_pip")
	(ws.call("grid_scroll") as ScrollContainer).scroll_vertical = 500
	await create_timer(0.4).timeout
	await _shot("2_pip_scrolled")
	for step in [["meadow_bg", "3_meadow"], ["journal_frame", "4_album"]]:
		ws.call("select_slot", step[0])
		await create_timer(0.8).timeout
		_check(ws, page, step[1])
		await _shot(step[1])
	ws.call("select_slot", "trail")
	ws.call("toggle_trail", "trail_paper_lanterns", true)
	ws.call("toggle_trail", "trail_windmill", true)
	# Trail v2: sezonski ukras (Country Bloom) zadnji uključen → on je na bini; Frost ledenjak ostaje isključen.
	ws.call("toggle_trail", "trail_scarecrow", true)
	await create_timer(1.0).timeout
	await _shot("5_trail")
	ws.call("close", false)
	await create_timer(0.4).timeout
	cos.set("owned", {})
	cos.set("equipped", {})
	cos.set("trail_on", [] as Array[String])
	ws.call("open", sid, false, "pip_skin")
	await create_timer(1.0).timeout
	_check(ws, page, "new_player")
	await _shot("6_new_player")
	ws.call("close", false)
	print("wardrobe_matrix_capture %s: %d layout problems" % [_tag, _bad])
	quit(0)
