extends SceneTree

## Build 24 · C7 — slike nagiba istih sjemenki (docs/06-production/build-24/sjemenke-se-gledaju.md):
##   c7_1_mirno         polje bez prsta (sve uspravne)
##   c7_2_drzi          prst drži djetelinu: 8 najbližih djetelina T1 nagnute prema njoj (puls istih i dalje)
##   c7_3_druga_strana  prst odnese djetelinu na drugu stranu — nagib se okrene, skup se promijeni
## Dodir ide kroz SubViewport.push_input (InputEventScreenTouch / ScreenDrag), Arena se vrti ručno.
## BEZ --headless (treba renderer), prozor van ekrana, bez zvuka, APPDATA kopija:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/arena_seed_lean_capture.gd
## PNG ide u $MM_OUT (zadano docs/06-production/build-24/arena-slike; slike se ne commitaju).

const SID := "country_bloom"
const DT := 1.0 / 60.0

var _svp: SubViewport
var _out := ""
var _gs: Node
var _arena: Control
var _pest: Node
var _backup := ""
var _next_id := 9900


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _step(sec: float) -> void:
	var n := int(ceil(sec / DT - 0.001))
	for i in n:
		_arena.call("_process", DT)
		if i % 6 == 5:
			await process_frame
	await process_frame


func _capture(shot: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("arena_seed_lean_capture: empty image for %s (needs a renderer, not --headless)" % shot)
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
		_arena.call("_process", DT)
		await process_frame


func _pt(frac: Vector2) -> Vector2:
	var b: Rect2 = _arena.call("_playfield_bounds")
	return b.position + b.size * frac


func _spawn(entries: Array) -> Array:
	var data: Array = []
	for e in entries:
		_next_id += 1
		data.append({"chip_id": _next_id, "type_id": str(e[0]), "tier": int(e[1])})
	_arena.call("_start_session_if_needed")
	var chips: Array = _arena.call("_spawn_poured_chips", data)
	for i in chips.size():
		var chip: Node = chips[i]
		chip.call("set_center", _pt(entries[i][2]))
		_arena.call("_sync_chip_pos", chip)
		chip.call("_ensure_art")
	_gs.set("seed_bag", {"clover": 8, "daisy": 8})
	_arena.call("_refresh_bag")
	return chips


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
	(_gs.call("_upgrade_row", SID) as Dictionary)["automerge"] = 0
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	_arena = (load("res://scenes/camp/merge_arena.tscn") as PackedScene).instantiate()
	_svp.add_child(_arena)
	await _frames(16)
	_arena.get_node("Bg").call("set_season", SID)
	_pest = _arena.get("_pest")
	_arena.set_process(false)
	if _pest != null:
		_pest.set_process(false)
	await _shots()
	CampSmokeUtil.restore_save(self, _backup)
	print("arena_seed_lean_capture OK")
	quit(0)


func _shots() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	var entries: Array = []
	var cols := [0.13, 0.38, 0.63, 0.88]
	var rows := [0.1, 0.27, 0.44, 0.61]
	var k := 0
	for r in rows.size():
		for c in cols.size():
			var at := Vector2(cols[c] + 0.012 * ((k * 5) % 3 - 1), rows[r] + 0.01 * ((k * 3) % 3 - 1))
			k += 1
			if r == 1 and c == 1:
				entries.push_front(["clover", 1, at])   # držana = prva
			elif (r == 0 and c == 3) or (r == 3 and c == 0) or (r == 2 and c == 2):
				entries.append(["daisy", 1, at])
			else:
				entries.append(["clover", 1, at])
	var chips := _spawn(entries)
	await _step(0.2)
	var field := Rect2i(0, 0, 1080, 1300)
	await _capture("c7_1_mirno", field)
	var held: Control = chips[0]
	var p0 := held.get_global_rect().get_center()
	_touch(p0, true)
	# Prst malo odnese sjemenku desno-dolje (između redova) i stane.
	var p1 := p0 + Vector2(120, 150)
	await _drag(p0, p1, 10)
	await _step(0.3)
	print("c7_2: leaning %d" % (_arena.call("get_seed_lean").call("leaners") as Array).size())
	await _capture("c7_2_drzi", field)
	var p2 := (_arena.get("playfield") as Control).get_global_transform_with_canvas() * _pt(Vector2(0.75, 0.53))
	await _drag(p1, p2, 14)
	await _step(0.4)
	print("c7_3: leaning %d" % (_arena.call("get_seed_lean").call("leaners") as Array).size())
	await _capture("c7_3_druga_strana", field)
	_touch(p2, false)
	await _step(0.3)
