extends SceneTree

## Dev (FPS b24): gdje ide sinhrono vrijeme kod akcija sa skokom — otvaranje / zatvaranje polja
## (korak po korak), Ormar (Looks) otvori / zatvori / promjena taba, listanje karata sezona,
## promjena stranice huba. Ispisuje ms poziva i trajanje prvog frejma poslije (do frame_post_draw).
## Zove privatne funkcije SeasonStage / WardrobeSheet — ako se preimenuju, popravi probu.
##   MM_PART=field,wardrobe,cards,pages  — samo ovi dijelovi (zadano svi)
##   MM_PART=prebuild                    — cijena UiPip.prebuild_view("side") na skrivenom rigu
##   MM_PART=backdrop                    — sync_field_backdrop (Home) po dijelovima, polje otvoreno / zatvoreno
##   MM_PART=cardfirst                   — prvi prikaz svake sezone na kartici Homea, po dijelovima
##   MM_PART=swipes                      — strelica na sljedeću sezonu svake MM_SWIPE_SEC s (kao igrač)
##   MM_FULL_FIELD=1                     — sva mjesta polja aktivne sezone izrasla (u memoriji)
##   MM_FIELD_REPS=N                     — otvaranja polja korak po korak (zadano 5; prvo gradi)
## FIELD_OPEN_STEPS: frame1 = do frame_post_draw, f1_main = njegov dio do frame_pre_draw (glavni
## thread: skripte, tweenovi, _draw); ostatak je crtanje (render, GPU).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/fps_spike_probe.gd
## Save se vraća na kraju (CampSmokeUtil).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
## Dijelovi sync_field_backdrop (MM_PART=backdrop).
const BACKDROP_PARTS := [
	"sync_field_backdrop", "_style_field_bottom_row", "_refresh_chest_card", "_refresh_goals_button",
	"_refresh_tutorial_hint", "_refresh_upgrades_button", "_refresh_wardrobe_button",
	"_sync_loadout_to_open_season", "_refresh_basket_card", "_refresh_endless_button",
	"_refresh_seasons_row_button", "_refresh_field_upgrades", "_refresh_meadow_trophy",
	"_sync_field_hub_swipe_chrome",
]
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
	if _want("prebuild"):
		await _prebuild(svp)
	if _want("field"):
		var fpip: Node = (stage.get("season_field") as Node).get("meadow_pip")
		var actor: Object = fpip.get("actor") if fpip != null else null
		var kept: Variant = actor.get("_kept_views") if actor != null else null
		print("FIELD_PIP walk view kept before the first open: %s" % str(kept is Dictionary and (kept as Dictionary).has("side")))
		await _field(stage)
	if _want("backdrop"):
		await _backdrop(page, stage)
	if _want("wardrobe"):
		await _wardrobe(page, stage)
	if _want("swipes"):
		await _card_swipes(stage)
	if _want("cardfirst"):
		await _cards_first(stage)
	if _want("cards"):
		await _cards(stage)
	if _want("pages"):
		await _pages(hub)
	hub.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, backup)
	quit(0)


## Cijena UiPip.prebuild_view("side") na skrivenom rigu opremljenog skina (frejm u kom polje
## gradi pogled za hod unaprijed). Stari UiPip nema tu funkciju: „PREBUILD n/a".
func _prebuild(host: Node) -> void:
	for rep in 8:
		var pip := UiPip.new()
		pip.follow_equipped = false
		pip.skin = UiPip.equipped_skin_key()
		pip.visible = false
		host.add_child(pip)
		pip.set_loop("idle")
		await _frames(2)
		if not pip.has_method("prebuild_view"):
			print("PREBUILD n/a")
			pip.queue_free()
			return
		var t := Time.get_ticks_usec()
		pip.call("prebuild_view", "side")
		var c := _ms(t)
		print("PREBUILD %d: call %.2f · frame1 %.2f" % [rep, c, await _next_frame_ms()])
		pip.queue_free()
		await _frames(5)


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


## Gdje ide sync_field_backdrop (Home, u sync_content otvaranja polja): svaki dio, polje otvoreno
## pa zatvoreno, najbolji od 5 poziva. Zove privatne funkcije main_menu.gd — preimenuj i ovdje.
func _backdrop(page: Node, stage: Node) -> void:
	for open in [true, false]:
		if open:
			stage.call("open_season_field", "", false)
		else:
			stage.call("close_season_field", false)
		await _frames(30)
		var rows := PackedStringArray()
		for m in BACKDROP_PARTS:
			if not page.has_method(m):
				rows.append("%s n/a" % m)
				continue
			var best := INF
			var first := 0.0
			for i in 5:
				var t := Time.get_ticks_usec()
				page.call(m)
				var ms := _ms(t)
				if i == 0:
					first = ms
				best = minf(best, ms)
			rows.append("%s %.2f/%.2f" % [m, first, best])
			await _frames(2)
		print("BACKDROP open=%s (first/best ms): %s" % [str(open), " · ".join(rows)])
		if not open:
			continue
		# _refresh_field_upgrades po dijelovima (sheet boostova je skriven).
		var sid: String = _gs.call("upgrade_sheet_season_id")
		var parts := {
			"title": func() -> void: page.call("_style_upgrade_season_title"),
			"kept_note": func() -> void: page.call("_refresh_upgrade_kept_note", sid),
		}
		for kind: String in page.get("UPGRADE_KINDS"):
			parts["card_" + kind] = func() -> void: page.call("_apply_upgrade_card", kind, int(_gs.call("get_upgrade_level", kind, sid)), sid)
		var up := PackedStringArray()
		for k: String in parts:
			var best := INF
			for i in 5:
				var t := Time.get_ticks_usec()
				(parts[k] as Callable).call()
				best = minf(best, _ms(t))
			up.append("%s %.2f" % [k, best])
		print("BACKDROP upgrades parts (best ms): %s" % " · ".join(up))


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
		# Dijelovi otvaranja (redizajn 2027-01: isti pozivi kao open — meni, mreža, bina).
		var rows := PackedStringArray()
		t = Time.get_ticks_usec()
		ward.call("_rebuild_rail")
		rows.append("rail %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_grid_signature")
		rows.append("sig %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_rebuild_grid")
		rows.append("grid %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_sync_cards")
		rows.append("sync_cards %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		ward.call("_refresh_stage", 0)
		rows.append("stage %.2f" % _ms(t))
		print("WARD_PARTS %d: %s" % [rep, " · ".join(rows)])
		await _frames(5)
		# Tap na karticu = obuci odmah (apply_wardrobe, save „uskoro").
		var cards: Array = ward.call("get_cards")
		var target: Node = cards[rep % cards.size()] if not cards.is_empty() else null
		t = Time.get_ticks_usec()
		if target != null:
			ward.call("pick", "pip_skin", str(target.get("item_id")))
		var ap := _ms(t)
		print("WARD_TAP %d: pick %.2f · frame1 %.2f · frame2 %.2f" % [rep, ap, await _next_frame_ms(), await _next_frame_ms()])
		t = Time.get_ticks_usec()
		page.call("_close_wardrobe", true)
		print("WARD_CLOSE %d: call %.2f · frame1 %.2f" % [rep, _ms(t), await _next_frame_ms()])
		await create_timer(1.0).timeout
	# Promjena slota (tab) = nova mreža.
	page.call("_open_wardrobe")
	await create_timer(1.0).timeout
	# Redizajn 2027-01: meni kategorija (select_slot), ne tabovi (_visible_slot_ids / _rebuild_tabs su obrisani).
	var ids: Array = ward.call("_category_ids")
	for rep in 2:
		for sid in ids:
			var t := Time.get_ticks_usec()
			ward.call("select_slot", str(sid))
			print("WARD_TAB %s: select_slot %.2f · frame1 %.2f" % [sid, _ms(t), await _next_frame_ms()])
			await _frames(10)
	page.call("_close_wardrobe", false)
	await _frames(10)
	stage.call("close_season_field", false)
	await _frames(20)


## Prvi prikaz sezone na kartici Homea, po dijelovima (prije bilo kog drugog prikaza): livada
## kartice (SeasonBackdrop.field_scene, statički keš), sadržaj kartice, cijeli show_season, frejm.
func _cards_first(stage: Node) -> void:
	var shown: String = stage.call("viewed_id")
	for d in SeasonCatalog.all_defs():
		var id: String = d.id
		if id == shown:
			continue
		var rows := PackedStringArray()
		var t := Time.get_ticks_usec()
		SeasonBackdrop.field_scene(id)
		rows.append("field_scene %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		stage.call("_card_data", id)
		rows.append("card_data %.2f" % _ms(t))
		t = Time.get_ticks_usec()
		stage.call("show_season", id, true)
		rows.append("show_season %.2f" % _ms(t))
		var f := await _next_frame_split()
		rows.append("frame1 %.2f (main %.2f)" % [f.y, f.x])
		print("CARD_FIRST %s: %s" % [id, " · ".join(rows)])
		await create_timer(0.5).timeout
	stage.call("show_season", _gs.get("active_season_id"), false)
	await _frames(10)


## Kao igrač: strelica na sljedeću sezonu svake MM_SWIPE_SEC s (zadano 2), do kraja taba pa nazad
## na početak. Prvi prikaz svake sezone; mjeri poziv (_page_by → _swap_to) i prvi frejm.
func _card_swipes(stage: Node) -> void:
	var pause := 2.0
	if OS.get_environment("MM_SWIPE_SEC").is_valid_float():
		pause = float(OS.get_environment("MM_SWIPE_SEC"))
	await create_timer(pause).timeout
	var tab: String = stage.get("_tab")
	var n: int = (stage.call("tab_ids", tab) as Array).size()
	for dir in [1, -1]:
		for _i in n:
			var before: String = stage.call("viewed_id")
			var t := Time.get_ticks_usec()
			stage.call("_page_by", dir)
			var c := _ms(t)
			var now: String = stage.call("viewed_id")
			if now == before:
				break
			var f := await _next_frame_split()
			print("CARD_SWIPE %s: call %.2f · frame1 %.2f (main %.2f)" % [now, c, f.y, f.x])
			await create_timer(pause).timeout
	stage.call("show_season", _gs.get("active_season_id"), false)
	await _frames(10)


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
	# Dijelovi poziva (_swap_to): fokus u save, kartica (_refresh_view), Play chip na Homeu, raspored.
	var home: Node = stage.get_parent()
	while home != null and not home.has_method("refresh_play_chip"):
		home = home.get_parent()
	for i in ids.size():
		var rows := PackedStringArray()
		var t := Time.get_ticks_usec()
		stage.call("show_season", ids[i], false)
		rows.append("show_season(no anim) %.2f" % _ms(t))
		for m: String in ["_persist_focus", "_refresh_view", "_apply"]:
			t = Time.get_ticks_usec()
			stage.call(m)
			rows.append("%s %.2f" % [m, _ms(t)])
		if home != null:
			t = Time.get_ticks_usec()
			home.call("refresh_play_chip")
			rows.append("refresh_play_chip %.2f" % _ms(t))
		var content: Object = (stage.get("season_card") as Object).get("content")
		t = Time.get_ticks_usec()
		content.call("configure", stage.call("_card_data", ids[i]))
		rows.append("content.configure %.2f" % _ms(t))
		print("CARD_PARTS %s: %s · frame %.2f" % [ids[i], " · ".join(rows), await _next_frame_ms()])
		await _frames(5)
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
