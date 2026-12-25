extends SceneTree

## Build 24 · E3 (sjemenka sedmice) — slike za docs/06-production/build-24/sjemenka-sedmice.md:
##   e3_1_home_naljepnica   Home polje, naljepnica „This week“ ispod korpe + oblačić poslije tapa
##   e3_2_korpa_bedz        korpa: pločica sjemenke sedmice s bedžom „Week“
##   e3_3_arena_bloom       Arena: T3 sjemenke sedmice → „Weekly bloom! +150“
##   e3_4_home_gotovo       Home poslije nagrade: mint kvačica + „Weekly bloom done!“
##   e3_5_journal_bedz      Journal red s bedžom „This week“
##   e3_6_run_odsjaj        pickup sjemenke sedmice (zlatni odsjaj) pored obične ★2 sjemenke
## Dodir kroz SubViewport.push_input. BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/weekly_seed_capture.gd
## PNG ide u $MM_OUT (zadano docs/06-production/build-24/arena-slike; slike se ne commitaju).

const SID := "country_bloom"
const DAY := "2027-02-09"
const DT := 1.0 / 60.0

var _svp: SubViewport
var _out := ""
var _gs: Node
var _backup := ""
var _week := ""
var _next_id := 41000


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _capture(shot: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("weekly_seed_capture: empty image for %s (needs a renderer, not --headless)" % shot)
		return
	if crop.size.x > 0:
		img = img.get_region(crop.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	var path := _out.path_join("%s.png" % shot)
	img.save_png(path)
	print("captured ", path)


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	_svp.push_input(ev, true)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(3)


func _drag(from: Vector2, to: Vector2, steps: int = 12) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		_svp.push_input(ev, true)
		prev = p
		await process_frame


func _box(rects: Array, grow: float) -> Rect2i:
	var r: Rect2 = rects[0]
	for x in rects:
		r = r.merge(x as Rect2)
	r = r.grow(grow)
	return Rect2i(r.position, r.size)


func _clear_svp() -> void:
	for c in _svp.get_children():
		_svp.remove_child(c)
		c.queue_free()
	await _frames(3)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/build-24/arena-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("_debug_leftover_bag_applied", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_gs.call("mark_arena_pest_tutorial_shown")
	_gs.set("seed_unlock_index", SeedUnlockConfig.chain_size() - 1)
	(_gs.call("_upgrade_row", SID) as Dictionary)["automerge"] = 0
	_gs.set("loadout_type_id", "")
	var ws: Object = _gs.get("weekly_seed")
	ws.set("debug_date", DAY)
	ws.set("week", "")
	ws.set("bloomed", false)
	_week = str(_gs.call("weekly_seed_for", SID))
	var discovered: Dictionary = {}
	var kept: Dictionary = {}
	for t in SeedCatalog.types_for_season(SID):
		_gs.call("record_seed_pickup_lifetime", t, 1)
		discovered[t] = true
		kept[t] = 2
	_gs.set("discovered_blooms", discovered)
	_gs.set("collection_kept_tiers", kept)
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	print("weekly_seed_capture: seed of the week %s → %s" % [DAY, _week])
	await _shots_home(false)
	await _shots_arena()
	await _shots_home(true)
	await _shots_journal()
	await _shots_run()
	ws.set("debug_date", "")
	CampSmokeUtil.restore_save(self, _backup)
	print("weekly_seed_capture OK")
	quit(0)


func _home_scene() -> Control:
	await _clear_svp()
	var home := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as Control
	_svp.add_child(home)
	await _frames(12)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field", SID, false)
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await _wait(0.02)
		else:
			break
	home.call("_refresh_basket_card")
	await _wait(0.6)
	return home


func _shots_home(done: bool) -> void:
	var home := await _home_scene()
	var st := home.get("week_sticker") as Control
	var basket := home.get("field_basket") as Control
	if st == null or not st.visible:
		push_error("weekly_seed_capture: sticker missing")
		return
	await _tap(st.get_global_rect().get_center())
	await _wait(0.4)
	var bubble := home.get("_week_bubble") as Control
	var name := "e3_4_home_gotovo" if done else "e3_1_home_naljepnica"
	print("%s: \"%s\"" % [name, str(bubble.call("get_text")).replace("\n", " / ")])
	await _capture(name)
	await _capture(name + "_izrez", _box([basket.get_global_rect(), st.get_global_rect(), bubble.get_global_rect()], 30.0))
	if done:
		return
	# Korpa: pločica sjemenke sedmice s bedžom „Week“.
	await _wait(4.2)
	home.call("_open_basket_picker")
	await _wait(0.7)
	var list := home.get_node("%PickerList") as Node
	for c in list.get_children():
		if str(c.get("type_id")) == _week:
			await _capture("e3_2_korpa_bedz")
			await _capture("e3_2_korpa_bedz_izrez", _box([(c as Control).get_global_rect()], 24.0))
	home.call("_close_basket_picker")
	await _wait(0.5)


func _shots_arena() -> void:
	await _clear_svp()
	var arena := (load("res://scenes/camp/merge_arena.tscn") as PackedScene).instantiate() as Control
	_svp.add_child(arena)
	await _frames(16)
	arena.get_node("Bg").call("set_season", SID)
	var pest: Node = arena.get("_pest")
	if pest != null:
		pest.set_process(false)
	arena.call("_clear_field_chips")
	arena.set("_session_open", false)
	var data: Array = []
	for i in 2:
		_next_id += 1
		data.append({"chip_id": _next_id, "type_id": _week, "tier": 2})
	arena.call("_start_session_if_needed")
	var chips: Array = arena.call("_spawn_poured_chips", data)
	var b: Rect2 = arena.call("_playfield_bounds")
	for i in chips.size():
		var chip: Node = chips[i]
		chip.call("set_center", b.position + b.size * Vector2(0.3 + 0.4 * i, 0.5))
		arena.call("_sync_chip_pos", chip)
		chip.call("_ensure_art")
	_gs.set("seed_bag", {"clover": 8, _week: 8})
	arena.call("_refresh_bag")
	await _wait(0.3)
	var p0 := (chips[0] as Control).get_global_rect().get_center()
	var p1 := (chips[1] as Control).get_global_rect().get_center()
	_touch(p0, true)
	await _frames(1)
	await _drag(p0, p1)
	_touch(p1, false)
	await _wait(0.5)
	print("e3_3_arena_bloom: \"%s\" blooms %d" % [str(arena.call("get_weekly_bloom_text")), int(arena.get("weekly_blooms"))])
	await _capture("e3_3_arena_bloom")
	await _capture("e3_3_arena_bloom_izrez", Rect2i(0, 0, 1080, 760))


func _shots_journal() -> void:
	await _clear_svp()
	var journal := (load("res://scenes/ui/collection_journal.tscn") as PackedScene).instantiate() as Control
	_svp.add_child(journal)
	await _frames(6)
	if journal.has_method("refresh_for_meta_hub"):
		journal.call("refresh_for_meta_hub")
	var t0 := Time.get_ticks_msec()
	while bool(journal.get("_building")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await _wait(0.6)
	var rows: Array = []
	_collect_rows(journal, rows)
	for r in rows:
		if str(r.call("get_type_id")) == _week:
			await _capture("e3_5_journal_bedz")
			await _capture("e3_5_journal_bedz_izrez", _box([(r as Control).get_global_rect()], 30.0))
			return
	push_error("weekly_seed_capture: Journal row for %s not found" % _week)


func _collect_rows(n: Node, out: Array) -> void:
	for child in n.get_children():
		if child.has_method("is_t3_claim_waiting"):
			out.append(child)
		else:
			_collect_rows(child, out)


func _shots_run() -> void:
	await _clear_svp()
	var bg := ColorRect.new()
	bg.color = Color("#9CCB6E")
	bg.size = Vector2(1080, 1920)
	_svp.add_child(bg)
	var other := "tulip" if _week != "tulip" else "sunflower"
	var packed := load("res://scenes/run/seed_pickup.tscn") as PackedScene
	var spots := [[_week, Vector2(380, 900)], [other, Vector2(700, 900)]]
	for s in spots:
		var p := packed.instantiate() as Node2D
		p.position = s[1]
		p.scale = Vector2(1.6, 1.6)
		_svp.add_child(p)
		p.call("setup", str(s[0]), int(_gs.call("get_seed_rarity", str(s[0]))))
	await _wait(0.8)
	await _capture("e3_6_run_odsjaj", Rect2i(200, 640, 680, 460))
