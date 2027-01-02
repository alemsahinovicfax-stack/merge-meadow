extends SceneTree

## Build 24 · Arena (Q11, C2, C4, C8) — slike za docs/06-production/build-24/arena.md.
##   C8  tap na pilulu zaliha: iznad kapije (limit runde + koliko čeka) i ispod kapije (prag);
##   C2  Nibbs jede sjemenku → prst je uhvati: sjemenka puna, u prstu, Nibbs „huff“ i stoji;
##   C4  vučena sjemenka u magnetnom krugu para (vibracija se ne vidi — brojač ide u log).
## Dodir ide kroz SubViewport.push_input (InputEventScreenTouch / ScreenDrag), Arena se vrti ručno.
## BEZ --headless (treba renderer), prozor van ekrana, bez zvuka, APPDATA kopija:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/arena_b24_capture.gd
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


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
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
		push_error("arena_b24_capture: empty image for %s (needs a renderer, not --headless)" % shot)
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


func _drag(from: Vector2, to: Vector2, steps: int = 10) -> void:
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


func _screen_of(chip: Control) -> Vector2:
	return chip.get_global_rect().get_center()


func _box(points: Array, grow: float) -> Rect2i:
	var r := Rect2(points[0] as Vector2, Vector2.ZERO)
	for p in points:
		r = r.expand(p as Vector2)
	r = r.grow(grow)
	return Rect2i(r.position, r.size)


func _clear() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
	_pest.call("reset_to_nest")
	_gs.set("seed_bag", {})
	await _frames(2)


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
		# Sipanje iz korpe crta sjemenku tek u letu (lazy_art); ovdje nema leta.
		chip.call("_ensure_art")
	# Sjemenke u vreći: tipovi imaju put do T3 (puštanje ne vraća polje u vreću), pilula se sakrije.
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
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["automerge"] = 0
	_gs.set("seed_bag", {"clover": 800, "daisy": 640})
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	_arena = (load("res://scenes/camp/merge_arena.tscn") as PackedScene).instantiate()
	_svp.add_child(_arena)
	await _frames(16)
	_arena.get_node("Bg").call("set_season", SID)
	_pest = _arena.get("_pest")
	await _shots_c8()
	_arena.set_process(false)
	await _shots_c2()
	await _shots_c4()
	CampSmokeUtil.restore_save(self, _backup)
	print("arena_b24_capture OK")
	quit(0)


# ── C8: pilula zaliha ────────────────────────────────────────────────────────

func _shots_c8() -> void:
	for spec in [["c8_1_iznad_kapije", {"clover": 800, "daisy": 640}], ["c8_2_ispod_kapije", {"clover": 24, "daisy": 12}]]:
		_gs.set("seed_bag", spec[1])
		_arena.call("_refresh_bag")
		await _wait(0.4)
		var pill := _arena.get("_gate_count") as Control
		if pill == null or not pill.visible:
			push_error("arena_b24_capture: stock pill hidden for %s" % spec[0])
			continue
		var at := pill.get_global_rect().get_center()
		_touch(at, true)
		await _frames(1)
		_touch(at, false)
		await _wait(0.35)
		print("%s: \"%s\"" % [spec[0], str(_arena.call("get_count_tip_text"))])
		await _capture(spec[0])
		var tip := _arena.call("get_count_tip") as Control
		var pts: Array = [pill.get_global_rect().position, pill.get_global_rect().end]
		if tip != null and tip.visible:
			pts.append(tip.get_global_rect().position)
			pts.append(tip.get_global_rect().end)
		await _capture(spec[0] + "_izrez", _box(pts, 40.0))
		await _wait(3.2)


# ── C2: spas od Nibbsa ───────────────────────────────────────────────────────

func _shots_c2() -> void:
	await _clear()
	var c := _spawn([
		["clover", 1, Vector2(0.3, 0.45)], ["clover", 1, Vector2(0.75, 0.25)],
		["clover", 1, Vector2(0.1, 0.15)], ["daisy", 1, Vector2(0.8, 0.8)], ["daisy", 1, Vector2(0.55, 0.7)],
	])
	var a: Control = c[0]
	_pest.set("_state", 2)  # HUNTING, usta na sjemenci → sljedeći tick počne jelo
	_pest.set("_pest_center", a.call("get_center"))
	_pest.set("_target_chip", null)
	_pest.set("_target_reeval", 0.0)
	await _step(DT)
	await _step(0.25)
	await _wait(0.3)
	var nib: Vector2 = _arena.get("playfield").get_global_transform() * (_pest.call("get_center_point") as Vector2)
	await _capture("c2_1_nibbs_jede")
	await _capture("c2_1_nibbs_jede_izrez", _box([nib, _screen_of(a)], 230.0))
	var press := _screen_of(a)
	_touch(press, true)
	await _step(DT)
	# Prst odnese spašenu sjemenku malo ustranu, da se vidi pored Nibbsa koji se duri.
	var aside := press + Vector2(-170.0, 190.0)
	await _drag(press, aside, 8)
	await _wait(0.2)
	print("c2: dragging=%s eaten=%s huffing=%s pose=%s" % [a.call("is_dragging"), a.call("is_being_eaten"), _pest.call("is_huffing"), _pest.call("get_pose_key")])
	nib = _arena.get("playfield").get_global_transform() * (_pest.call("get_center_point") as Vector2)
	await _capture("c2_2_spasena")
	await _capture("c2_2_spasena_izrez", _box([nib, _screen_of(a)], 230.0))
	_touch(aside, false)
	await _step(0.7)


# ── C4: u krugu para ─────────────────────────────────────────────────────────

func _shots_c4() -> void:
	await _clear()
	var c := _spawn([["clover", 1, Vector2(0.25, 0.4)], ["clover", 1, Vector2(0.7, 0.4)], ["daisy", 1, Vector2(0.5, 0.75)]])
	var a: Control = c[0]
	var b: Control = c[1]
	var buzz: Object = _arena.call("get_pair_buzz")
	var before := int(buzz.get("buzz_count"))
	var press := _screen_of(a)
	_touch(press, true)
	await _frames(1)
	# Zaustavi se malo unutar 182 px od para (prije snapa).
	var scale := (_arena.get("playfield") as Control).get_global_transform().get_scale().x
	var dir := (_screen_of(b) - press).normalized()
	# Konstanta preko skripte autoloada: direktno ime `GameState` u -s skripti ruši prevođenje (#108).
	var radius := float((_gs.get_script() as Script).get_script_constant_map()["ARENA_MAGNET_RADIUS"])
	var stop := _screen_of(b) - dir * (radius - 30.0) * scale
	await _drag(press, stop, 14)
	await _wait(0.25)
	print("c4: buzz %d → %d" % [before, int(buzz.get("buzz_count"))])
	await _capture("c4_1_u_krugu_para")
	await _capture("c4_1_u_krugu_para_izrez", _box([_screen_of(a), _screen_of(b)], 200.0))
	_touch(stop, false)
	await _frames(3)
