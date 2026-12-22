extends SceneTree

## Build 22 P8 (izmjena 14): slike PRAVOG Run HUD-a poslije redizajna (smjer D: naljepnice + kamenovi,
## Pip cijelim tijelom skače) za odobrenje vlasnika, i dvije varijante trake za poređenje.
## Ciklus 2 (2026-12-22): topli kamenovi, tamni pojas, veći Pip, cvijet kroz sve faze, finale.
##   MM_PART=main   — 5 stanja (početak, sredina, pred kraj, kraj, Endless) × 16:9 i 20:9 → d2_<h>_<stanje>.png
##   MM_PART=frames — skok u 6 frejmova, Reduce motion fade, finale (skok do cvijeta + prasak),
##                    mirovanje (disanje / treptaj / uši, zamrznuto vrijeme shadera) → jump_*, rm_*, fin_*, idle_*
##   MM_PART=phases — sve sličice cvijeta (sjeme … pun cvijet) krupno → phase_<f>.png
##   MM_PART=atlas  — atlas umjetnosti trake → atlas.png
##   MM_PART=vars   — varijante b (staza) i c (maslačak): sredina 16:9 + 5 frejmova pokreta
##   MM_PART=bench  — FPS: run pauziran, napredak raste svaki frejm kao u igri (level od 90 s).
##                    A bez trake / O stara traka (MM_OLD_RAIL = putanja do kopije stare skripte bez
##                    class_name) / P traka iz ciklusa 1 (MM_C1_RAIL, isto) / B nova miruje (disanje,
##                    puls, njihanje) / C nova, skok svake sekunde / D nova + Reduce motion;
##                    naizmjenično, MM_ROUNDS krugova
## Prozor je samo nosač renderera (van ekrana). Pokretanje BEZ --headless.

var _backup := ""
var _svp: SubViewport
var _out := ""
var _gs: Node
var _vars: GDScript


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _capture(file: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if crop.size.x > 0:
		img = img.get_region(crop)
	img.save_png(_out.path_join(file))
	print("captured ", file)


func _start_run(endless: bool, progress: float) -> Node:
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)
	_gs.set("active_season_id", "country_bloom")
	_gs.set("tutorial_complete", true)
	if endless:
		_gs.call("begin_endless_run", 2)
	else:
		_gs.set("run_level", 12)
		_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(40)
	await create_timer(1.6).timeout
	run.set("_state", 2)
	if endless:
		run.set("elapsed", 74.0)
	else:
		run.set("elapsed", float(_gs.call("get_run_duration")) * progress)
	run.set("coin_count", 23)
	run.set("seeds_by_type", {"clover": 4, "daisy": 2})
	run.call("_update_hud")
	var rail := run.get("progress_rail") as Control
	if rail and rail.visible:
		# Mirna slika: bez skoka u toku, Pip stoji na svom kamenu.
		rail.call("reset")
		rail.call("set_progress", progress)
		await create_timer(0.7).timeout
	return run


func _main() -> void:
	var states := [["start", false, 0.03], ["mid", false, 0.5], ["low", false, 0.86], ["end", false, 1.0], ["endless", true, 0.0]]
	for vp: String in ["1080x1920", "1080x2400"]:
		var wh := vp.split("x")
		_svp.size = Vector2i(int(wh[0]), int(wh[1]))
		for st in states:
			var run := await _start_run(bool(st[1]), float(st[2]))
			if str(st[0]) == "end":
				(run.get("progress_rail") as Control).call("finish")
				await create_timer(1.4).timeout
			await _frames(4)
			await _capture("d2_%s_%s.png" % [wh[1], st[0]])


func _frames_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	var run := await _start_run(false, 0.40)
	var rail := run.get("progress_rail") as Control
	var crop := Rect2i(0, 760, 210, 420)
	rail.call("freeze_pip_time", 2.0)
	var ts := [0.0, 0.16, 0.3, 0.48, 0.7, 0.84]
	for i in ts.size():
		rail.call("hop_pose", 3, float(ts[i]))
		await _frames(2)
		await _capture("jump_%d.png" % i, crop)
	# Mirovanje: obično / treptaj / uši (zamrznuto vrijeme shadera Pipa).
	rail.call("reset")
	rail.call("set_progress", 0.40)
	await create_timer(0.3).timeout
	var idle_crop := Rect2i(20, 940, 170, 210)
	for pair in [["idle_0.png", 2.0], ["idle_1.png", 0.05], ["idle_2.png", 3.36]]:
		rail.call("freeze_pip_time", float(pair[1]))
		await _frames(3)
		await _capture(str(pair[0]), idle_crop)
	rail.call("freeze_pip_time", 2.0)
	# Finale: skok sa zadnjeg kamena do cvijeta, pa prasak.
	rail.call("reset")
	rail.call("set_progress", 0.999)
	rail.call("set_progress", 1.0)
	await create_timer(0.6).timeout
	var fin_crop := Rect2i(0, 230, 210, 420)
	var fi := 0
	for t in [0.1, 0.45, 0.8]:
		rail.call("finale_pose", float(t))
		await _frames(2)
		await _capture("fin_%d.png" % fi, fin_crop)
		fi += 1
	rail.call("finale_pose", 1.0)
	for u in [0.12, 0.35, 0.7]:
		rail.call("bloom_pose", float(u))
		await _frames(2)
		await _capture("fin_%d.png" % fi, fin_crop)
		fi += 1
	rail.call("bloom_pose", 1.0)
	rail.call("freeze_pip_time", -1.0)
	rail.call("set_progress", 0.40)
	rail.call("reset")
	rail.call("set_progress", 0.40)
	await create_timer(0.6).timeout
	var pip := rail.get_node("ProgressPip") as Node2D
	var script: GDScript = rail.get_script()
	var a: Vector2 = script.call("feet_on", 3)
	var b: Vector2 = script.call("feet_on", 4)
	var poses := [[a, 1.0], [a, 0.35], [b, 0.0], [b, 0.55], [b, 1.0]]
	for i in poses.size():
		pip.position = poses[i][0]
		pip.modulate.a = float(poses[i][1])
		await _frames(2)
		await _capture("rm_%d.png" % i, crop)


func _phases_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	var run := await _start_run(false, 0.03)
	var rail := run.get("progress_rail") as Control
	for f in [0, 1, 2, 3, 6, 4, 5]:
		rail.call("show_frame", f)
		await _frames(3)
		await _capture("phase_%d.png" % f, Rect2i(20, 230, 160, 280))


func _atlas_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	var run := await _start_run(false, 0.5)
	var rail := run.get("progress_rail") as Control
	var vp := rail.call("art_viewport") as SubViewport
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(_out.path_join("atlas.png"))
	print("captured atlas.png")


func _vars_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	for v in ["b", "c"]:
		var run := await _start_run(false, 0.5)
		var ov: Control = _vars.call("apply", run, v, 0.5, 0.0)
		await _frames(4)
		await _capture("var_%s_mid.png" % v)
		var crop := Rect2i(0, 560, 300, 520) if v == "b" else Rect2i(0, 480, 300, 560)
		for i in 5:
			ov.set("phase", float(i) / 5.0)
			ov.queue_redraw()
			await _frames(2)
			await _capture("var_%s_frame_%d.png" % [v, i], crop)
		ov.set("progress", 0.88)
		ov.set("phase", 0.0)
		ov.queue_redraw()
		await _frames(2)
		await _capture("var_%s_low.png" % v)


func _sample(sec: float, rail: Control = null, p0: float = 0.3) -> Array:
	var out: Array = []
	var last := Time.get_ticks_usec()
	var end := last + int(sec * 1000000.0)
	var p := p0
	while true:
		if rail != null:
			p += 1.0 / (60.0 * 90.0)
			rail.call("set_progress", p)
		await process_frame
		var now := Time.get_ticks_usec()
		out.append(now - last)
		last = now
		if now >= end:
			break
	return out


func _bench() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_svp.size = Vector2i(1080, 1920)
	var run := await _start_run(false, 0.3)
	var rail := run.get("progress_rail") as Control
	var old := _load_rail_copy(rail, "MM_OLD_RAIL")
	var c1 := _load_rail_copy(rail, "MM_C1_RAIL")
	var rounds := int(OS.get_environment("MM_ROUNDS")) if OS.has_environment("MM_ROUNDS") else 5
	var modes := ["A"]
	if old != null:
		modes.append("O")
	if c1 != null:
		modes.append("P")
	modes.append_array(["B", "C", "D"])
	var acc := {}
	for m in modes:
		acc[m] = []
	for k in rounds:
		for mode in modes:
			_gs.set("reduce_motion", mode == "D")
			rail.visible = mode == "B" or mode == "C" or mode == "D"
			if old != null:
				old.visible = mode == "O"
			if c1 != null:
				c1.visible = mode == "P"
			rail.call("reset")
			rail.call("sync_motion")
			rail.call("set_progress", 0.3)
			await _frames(10)
			if mode == "O":
				(acc[mode] as Array).append_array(await _sample(2.0, old))
			elif mode == "P":
				(acc[mode] as Array).append_array(await _sample(2.0, c1))
			elif mode == "C" or mode == "D":
				# Skok svake sekunde (u igri: jedan skok na 7–15 s) — gornja granica troška.
				var times: Array = []
				for j in 2:
					rail.call("reset")
					rail.call("set_progress", 0.3)
					times.append_array(await _sample(0.4, rail, 0.3))
					rail.call("set_progress", 0.3 + 1.0 / 8.0)
					times.append_array(await _sample(0.6, rail, 0.3 + 1.0 / 8.0))
				(acc[mode] as Array).append_array(times)
			else:
				(acc[mode] as Array).append_array(await _sample(2.0, rail if mode == "B" else null))
	_gs.set("reduce_motion", false)
	var names := {"A": "A rail hidden", "O": "O OLD rail (tube + head)", "P": "P cycle-1 rail (P8)",
		"B": "B rail idle (breathe+pulse)",
		"C": "C hop every 1 s", "D": "D Reduce motion + fades"}
	for mode in modes:
		var times: Array = acc[mode]
		times.sort()
		var n := times.size()
		var sum := 0.0
		for x in times:
			sum += float(x)
		print("run_rail_bench %-30s median %.3f ms · avg %.3f ms · p95 %.3f ms · frames %d" % [
			names[mode], float(times[n / 2]) / 1000.0, sum / 1000.0 / n, float(times[int(n * 0.95)]) / 1000.0, n])


## Kopija druge trake (bez class_name) iz fajla u env varijabli; sakrivena dok je mod ne pokaže.
func _load_rail_copy(rail: Control, env: String) -> Control:
	var path := OS.get_environment(env)
	if path.is_empty():
		return null
	var s := GDScript.new()
	s.source_code = FileAccess.get_file_as_string(path)
	if s.reload() != OK:
		push_error("rail copy %s did not compile" % path)
		return null
	var c := s.new() as Control
	rail.get_parent().add_child(c)
	rail.get_parent().move_child(c, 0)
	c.position = rail.position
	c.scale = rail.scale
	c.call("reset")
	c.visible = false
	return c


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_design").path_join("b22_hud_d")
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", false)
	_vars = load("res://scripts/dev/run_hud_rail_variants.gd") as GDScript
	_svp = SubViewport.new()
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	var part := OS.get_environment("MM_PART")
	if part.is_empty():
		part = "main,frames,vars"
	for p in part.split(","):
		match p:
			"main":
				await _main()
			"frames":
				await _frames_part()
			"vars":
				await _vars_part()
			"phases":
				await _phases_part()
			"atlas":
				await _atlas_part()
			"bench":
				await _bench()
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)
