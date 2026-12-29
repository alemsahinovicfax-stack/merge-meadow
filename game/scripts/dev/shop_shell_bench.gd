extends SceneTree

## Dev (U0a · Shop školjka, 2026-12-29): A/B Shopa prije / poslije podjele na školjku i stranice.
## Ne ulazi u igru. Mjeri isto kao redesign_bench_runner.gd (SubViewport 1080 × 2400, vsync off,
## GPU i CPU rendera viewporta, main = od nastavka u process_frame do frame_pre_draw):
##   build    gradnja u hubu (meta_hub_embedded): jedan korak po frejmu — najgori main po frejmu
##   enter    ulaz u Shop (refresh_for_meta_hub): main tog frejma + najgori frejm u 0,5 s
##   idle     Looks miran 3 s
##   tabs     promjena taba svakih 0,3 s (Seasons → Looks → Boosters, s animacijom) 3,6 s
## Varijante se smjenjuju u svakom ponavljanju (A B, B A, …), pa je razlika pouzdana i pod
## opterećenjem laptopa.
## Env: MM_SHOP_VARIANTS=old=res://…tscn,new=res://scenes/ui/shop_screen.tscn · MM_REPS=3 ·
##      MM_SIZE=1080x2400 · MM_OUT=putanja.csv · MM_RM=1 (i tabovi s Reduce motion)
## Pokretanje BEZ --headless (GPU vrijeme), prozor van ekrana, bez zvuka, APPDATA na kopiji:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/shop_shell_bench.gd

const DEFAULT_SCENE := "res://scenes/ui/shop_screen.tscn"

var _svp: SubViewport
var _host: Control
var _vp_rid: RID
var _gs: Node
var _size := Vector2i(1080, 2400)
var _reps := 3
var _rows: Array[Dictionary] = []
var _pre_draw_us := 0
var _pre_cb := Callable()
var _errors := 0


func _initialize() -> void:
	call_deferred("_go")


func _env_f(name: String, def: float) -> float:
	var v := OS.get_environment(name)
	return float(v) if v.is_valid_float() else def


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _go() -> void:
	var backup := CampSmokeUtil.backup_save()
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_reps = maxi(1, int(_env_f("MM_REPS", 3.0)))
	var sz := OS.get_environment("MM_SIZE")
	if sz.contains("x"):
		_size = Vector2i(int(sz.get_slice("x", 0)), int(sz.get_slice("x", 1)))
	var variants: Array = []
	var vs := OS.get_environment("MM_SHOP_VARIANTS")
	if vs.is_empty():
		variants.append(["cur", DEFAULT_SCENE])
	else:
		for part in vs.split(","):
			variants.append([part.get_slice("=", 0), part.get_slice("=", 1)])
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 12500)
	_gs.set("reduce_motion", false)
	_svp = SubViewport.new()
	_svp.size = _size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	_vp_rid = _svp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	_pre_cb = func() -> void: _pre_draw_us = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(_pre_cb)
	_host = Control.new()
	_host.size = Vector2(_size)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(_host)
	print("shop_shell_bench: %dx%d, reps %d, GPU %s, variants %s" % [_size.x, _size.y, _reps, RenderingServer.get_video_adapter_name(), str(variants)])
	await _frames(10)
	var rm := OS.get_environment("MM_RM") == "1"
	for rep in _reps:
		var order := variants.duplicate()
		if rep % 2 == 1:
			order.reverse()
		for v in order:
			await _run_variant(str(v[0]), str(v[1]), rep, false)
			if rm:
				await _run_variant(str(v[0]), str(v[1]), rep, true)
	_summary()
	_write_csv()
	RenderingServer.frame_pre_draw.disconnect(_pre_cb)
	_pre_cb = Callable()
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, backup)
	_svp.queue_free()
	await _frames(2)
	quit(0)


func _main_of_last_frame(p_us: int, now: int) -> float:
	if _pre_draw_us > p_us and _pre_draw_us < now:
		return float(_pre_draw_us - p_us) / 1000.0
	return -1.0


func _run_variant(variant: String, path: String, rep: int, rm: bool) -> void:
	_gs.set("reduce_motion", rm)
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("shop_shell_bench: no scene %s" % path)
		_errors += 1
		return
	var shop := packed.instantiate() as Control
	shop.set_meta("meta_hub_embedded", true)
	# Gradnja u hubu: koraci po frejmu dok _build_steps ne ostane prazan.
	var t0 := Time.get_ticks_usec()
	var p_us := Time.get_ticks_usec()
	_host.add_child(shop)
	var build_frames := 0
	var build_max := 0.0
	var build_sum := 0.0
	var ready_main := float(Time.get_ticks_usec() - p_us) / 1000.0
	while build_frames < 600:
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if mm >= 0.0 and build_frames > 0:
			build_max = maxf(build_max, mm)
			build_sum += mm
		build_frames += 1
		var steps: Variant = shop.get("_build_steps")
		if steps is Array and (steps as Array).is_empty():
			break
	var build_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_rows.append({"case": "build", "variant": variant, "rm": rm, "rep": rep, "frames": build_frames,
		"ready_ms": ready_main, "main_max": build_max, "main_avg": build_sum / maxf(1.0, float(build_frames - 1)), "wall_ms": build_ms})
	print("SB build  %-4s rm%d r%d ready %6.2f ms, %3d frejmova, main max %6.2f avg %5.2f, ukupno %7.1f ms" % [
		variant, int(rm), rep, ready_main, build_frames, build_max, build_sum / maxf(1.0, float(build_frames - 1)), build_ms])
	await _sample_quiet(0.8)
	# Ulaz u Shop: main tog frejma + najgori u 0,5 s.
	await process_frame
	p_us = Time.get_ticks_usec()
	var e0 := Time.get_ticks_usec()
	shop.call("refresh_for_meta_hub")
	var enter_call := float(Time.get_ticks_usec() - e0) / 1000.0
	var worst := 0.0
	var first := -1.0
	var t_end := Time.get_ticks_usec() + 500000
	while Time.get_ticks_usec() < t_end:
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if first < 0.0:
			first = mm
		worst = maxf(worst, mm)
	_rows.append({"case": "enter", "variant": variant, "rm": rm, "rep": rep, "call_ms": enter_call, "main_first": first, "main_max": worst})
	print("SB enter  %-4s rm%d r%d poziv %6.2f ms, main 1. frejma %6.2f, najgori 0,5 s %6.2f" % [variant, int(rm), rep, enter_call, first, worst])
	await _frames(20)
	var m := await _sample(3.0, Callable())
	_record("idle", variant, rm, rep, m)
	var tabs := ["seasons", "looks", "boosters"]
	var step := func(t: float) -> void:
		var want: String = tabs[int(t / 0.3) % tabs.size()]
		if str(shop.call("active_tab")) != want:
			shop.call("select_tab", want, true)
	m = await _sample(3.6, step)
	_record("tabs", variant, rm, rep, m)
	shop.queue_free()
	await _frames(6)


func _sample_quiet(seconds: float) -> void:
	var end := Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < end:
		await process_frame


func _sample(seconds: float, step: Callable) -> Dictionary:
	var start := Time.get_ticks_usec()
	var cpu := 0.0
	var gpu := 0.0
	var gpu_n := 0
	var main := 0.0
	var main_n := 0
	var main_max := 0.0
	var draw := 0.0
	var n := 0
	var p_us := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		if step.is_valid():
			step.call(float(Time.get_ticks_usec() - start) / 1000000.0)
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		if mm >= 0.0:
			main += mm
			main_n += 1
			main_max = maxf(main_max, mm)
		p_us = now
		n += 1
		draw += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid)
		var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		if g >= 0.0 and g < 1000.0:
			gpu += g
			gpu_n += 1
	return {"gpu": gpu / maxi(1, gpu_n), "cpu": cpu / maxi(1, n), "main": main / maxi(1, main_n),
		"main_max": main_max, "draw": draw / maxi(1, n), "n": n,
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}


func _record(case_id: String, variant: String, rm: bool, rep: int, m: Dictionary) -> void:
	m["case"] = case_id
	m["variant"] = variant
	m["rm"] = rm
	m["rep"] = rep
	_rows.append(m)
	print("SB %-6s %-4s rm%d r%d gpu %5.2f cpu %5.2f main %5.2f (max %6.2f) draw %5.1f n %4d nodes %5d" % [
		case_id, variant, int(rm), rep, m["gpu"], m["cpu"], m["main"], m["main_max"], m["draw"], m["n"], int(m["nodes"])])


func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return float(s[s.size() / 2])


func _summary() -> void:
	var groups := {}
	for r in _rows:
		var key := "%s|%s|%d" % [r["case"], r["variant"], int(r["rm"])]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(r)
	print("SB ── medijani (%d ponavljanja) ──" % _reps)
	var keys := groups.keys()
	keys.sort()
	for key in keys:
		var rows: Array = groups[key]
		var fields: Array = []
		for f in ["gpu", "cpu", "main", "main_max", "draw", "frames", "ready_ms", "main_avg", "wall_ms", "call_ms", "main_first"]:
			if (rows[0] as Dictionary).has(f):
				var vals: Array = []
				for r in rows:
					vals.append(float(r[f]))
				fields.append("%s %.2f" % [f, _median(vals)])
		print("SB MED %-24s %s" % [key, "  ".join(fields)])


func _write_csv() -> void:
	var out := OS.get_environment("MM_OUT")
	if out.is_empty():
		return
	var fd := FileAccess.open(out, FileAccess.WRITE)
	if fd == null:
		return
	var cols := ["case", "variant", "rm", "rep", "gpu", "cpu", "main", "main_max", "draw", "n", "frames", "ready_ms", "main_avg", "wall_ms", "call_ms", "main_first"]
	fd.store_line(",".join(cols))
	for r in _rows:
		var vals: Array[String] = []
		for c in cols:
			vals.append(str(r.get(c, "")))
		fd.store_line(",".join(vals))
	fd.close()
