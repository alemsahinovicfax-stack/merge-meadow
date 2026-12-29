extends SceneTree

## Dev (FPS b24): gdje ide sinhrono vrijeme kod akcija sa skokom — otvaranje / zatvaranje polja
## (korak po korak), Ormar (Looks) otvori / zatvori / promjena taba, listanje karata sezona,
## promjena stranice huba. Ispisuje ms poziva i trajanje prvog frejma poslije (do frame_post_draw).
## Zove privatne funkcije SeasonStage / WardrobeSheet — ako se preimenuju, popravi probu.
##   MM_PART=field,wardrobe,cards,pages  — samo ovi dijelovi (zadano svi)
##   MM_FULL_FIELD=1                     — sva mjesta polja aktivne sezone izrasla (u memoriji)
##   MM_FIELD_REPS=N                     — otvaranja polja korak po korak (zadano 5; prvo gradi)
## FIELD_OPEN_STEPS: frame1 = do frame_post_draw, f1_main = njegov dio do frame_pre_draw (glavni
## thread: skripte, tweenovi, _draw); ostatak je crtanje (render, GPU).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/fps_spike_probe.gd
## Save se vraća na kraju (CampSmokeUtil).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
var _gs: Node
var _part := ""


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ms(t0: int) -> float:
	return float(Time.get_ticks_usec() - t0) / 1000.0


func _want(p: String) -> bool:
	return _part.is_empty() or p in _part.split(",")


## Jedan frejm do kraja crtanja (frame_post_draw) — koliko traje prvi frejm poslije akcije.
func _next_frame_ms() -> float:
	var t := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	return _ms(t)


## Isti frejm razložen: x = ms do frame_pre_draw (glavni thread), y = ms do frame_post_draw.
func _next_frame_split() -> Vector2:
	var t := Time.get_ticks_usec()
	await RenderingServer.frame_pre_draw
	var pre := _ms(t)
	await RenderingServer.frame_post_draw
	return Vector2(pre, _ms(t))


func _run() -> void:
	_part = OS.get_environment("MM_PART")
	var backup := CampSmokeUtil.backup_save()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	var svp := SubViewport.new()
	svp.size = Vector2i(1080, 1920)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(svp)
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	svp.add_child(hub)
	await create_timer(8.0).timeout
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(30)
	var page: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host").get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = page.get_node("%SeasonStage")
	if OS.get_environment("MM_FULL_FIELD") == "1":
		# Kasnija igra: sva mjesta polja aktivne sezone izrasla (u memoriji; save se vraća).
		var def: SeasonDef = _gs.call("get_season_def", str(_gs.get("active_season_id")))
		var stash: Object = _gs.get("crystal_stash_domain")
		var grown: Dictionary = (stash.get("grown") as Dictionary).duplicate()
		for t in def.seed_type_ids:
			grown[t] = 99
		stash.set("grown", grown)
	if _want("field"):
		await _field(stage)
	if _want("wardrobe"):
		await _wardrobe(page, stage)
	if _want("cards"):
		await _cards(stage)
	if _want("pages"):
		await _pages(hub)
	hub.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, backup)
	quit(0)


func _field(stage: Node) -> void:
	var reps := 5
	if OS.get_environment("MM_FIELD_REPS").is_valid_int():
		reps = maxi(1, int(OS.get_environment("MM_FIELD_REPS")))
	for rep in reps:
		var id: String = stage.call("_home_focus_id")
		var rows := PackedStringArray()
		var t := Time.get_ticks_usec()
		stage.call("_focus_season", id)
		rows.append("focus %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		_gs.call("open_home_season_field")
		rows.append("gs_open %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		stage.set("_seen_focus", stage.call("_home_focus_id"))
		stage.call("_kill_swap")
		stage.call("_drop_buy_confirm")
		stage.call("_view_season", id)
		rows.append("view %.2f" % _ms(t))
		stage.set("_swap", 1.0)
		stage.set("_drag_x", 0.0)
		t = Time.get_ticks_usec()
		stage.call("_sync_field_content")
		rows.append("sync_content %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		stage.call("_refresh_view")
		rows.append("refresh_view %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		stage.call("_set_u", 1.0)
		rows.append("set_u %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		stage.call("_release_pip")
		rows.append("release_pip %.2f" % _ms(t))
		var f1 := await _next_frame_split()
		rows.append("frame1 %.2f" % f1.y)
		rows.append("f1_main %.2f" % f1.x)
		rows.append("frame2 %.2f" % await _next_frame_ms())
		print("FIELD_OPEN_STEPS %d: %s" % [rep, " · ".join(rows)])
		await _frames(20)
		t = Time.get_ticks_usec()
		stage.call("close_season_field", false)
		print("FIELD_CLOSE %d: call %.2f · frame1 %.2f" % [rep, _ms(t), await _next_frame_ms()])
		await _frames(20)
	for rep in 4:
		var t := Time.get_ticks_usec()
		stage.call("open_season_field", "", true)
		var o := _ms(t)
		print("FIELD_OPEN_ANIM %d: call %.2f · frame1 %.2f · frame2 %.2f" % [rep, o, await _next_frame_ms(), await _next_frame_ms()])
		await create_timer(1.0).timeout
		t = Time.get_ticks_usec()
		stage.call("close_season_field", true)
		print("FIELD_CLOSE_ANIM %d: call %.2f · frame1 %.2f" % [rep, _ms(t), await _next_frame_ms()])
		await create_timer(1.0).timeout


func _wardrobe(page: Node, stage: Node) -> void:
	stage.call("open_season_field", "", false)
	await _frames(30)
	var ward: Node = page.get("wardrobe_sheet")
	for rep in 4:
		var t := Time.get_ticks_usec()
		page.call("_open_wardrobe")
		var o := _ms(t)
		print("WARD_OPEN %d: call %.2f · frame1 %.2f · frame2 %.2f" % [rep, o, await _next_frame_ms(), await _next_frame_ms()])
		await create_timer(1.0).timeout
		# Dijelovi otvaranja (sheet je otvoren; isti pozivi kao _build_for_open).
		var rows := PackedStringArray()
		t = Time.get_ticks_usec()
		ward.call("_sync_runner_pick")
		rows.append("runner_pick %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_rebuild_tabs")
		rows.append("tabs %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_grid_signature")
		rows.append("sig %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_sync_cards")
		rows.append("sync_cards %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_refresh_stage")
		rows.append("stage %.2f" % _ms(t))
		print("WARD_PARTS %d: %s" % [rep, " · ".join(rows)])
		await _frames(5)
		# Zatvaranje: apply_wardrobe (+ save), mark_seen, applied signal.
		t = Time.get_ticks_usec()
		_gs.call("apply_wardrobe", (ward.get("pending") as Dictionary).duplicate())
		var ap := _ms(t)
		t = Time.get_ticks_usec()
		_gs.call("save_player_save")
		var sv := _ms(t)
		print("WARD_CLOSE_PARTS %d: apply_wardrobe %.2f · save_player_save %.2f" % [rep, ap, sv])
		t = Time.get_ticks_usec()
		page.call("_close_wardrobe", true)
		print("WARD_CLOSE %d: call %.2f · frame1 %.2f" % [rep, _ms(t), await _next_frame_ms()])
		await create_timer(1.0).timeout
	# Promjena slota (tab) = nova mreža.
	page.call("_open_wardrobe")
	await create_timer(1.0).timeout
	var ids: Array = ward.call("_visible_slot_ids")
	for rep in 2:
		for sid in ids:
			var t := Time.get_ticks_usec()
			ward.set("_slot", str(sid))
			ward.call("_rebuild_tabs")
			ward.call("_rebuild_grid")
			print("WARD_TAB %s: rebuild_grid %.2f · frame1 %.2f" % [sid, _ms(t), await _next_frame_ms()])
			await _frames(10)
	page.call("_close_wardrobe", false)
	await _frames(10)
	stage.call("close_season_field", false)
	await _frames(20)


func _cards(stage: Node) -> void:
	var ids: Array[String] = []
	for d in SeasonCatalog.all_defs():
		ids.append(d.id)
	for rep in 2:
		for i in ids.size():
			var t := Time.get_ticks_usec()
			stage.call("show_season", ids[(i + 1) % ids.size()], true)
			var c := _ms(t)
			var worst := 0.0
			var t_end := Time.get_ticks_msec() + 500
			var frames := 0
			while Time.get_ticks_msec() < t_end:
				worst = maxf(worst, await _next_frame_ms())
				frames += 1
			print("CARD %d %s: call %.2f · worst frame %.2f (%d frames)" % [rep, ids[(i + 1) % ids.size()], c, worst, frames])
	stage.call("show_season", _gs.get("active_season_id"), false)
	await _frames(10)


func _pages(hub: Node) -> void:
	for idx in [MetaHubPages.CAMP, MetaHubPages.ARENA, MetaHubPages.COLLECTION, MetaHubPages.SHOP, MetaHubPages.MAIN,
			MetaHubPages.CAMP, MetaHubPages.MAIN, MetaHubPages.SHOP, MetaHubPages.MAIN]:
		var t := Time.get_ticks_usec()
		hub.call("go_to_page", idx, true)
		var g := _ms(t)
		var worst := 0.0
		var t_end := Time.get_ticks_msec() + 600
		while Time.get_ticks_msec() < t_end:
			worst = maxf(worst, await _next_frame_ms())
		print("PAGE %d: call %.2f · worst frame %.2f" % [idx, g, worst])
		await create_timer(0.6).timeout
