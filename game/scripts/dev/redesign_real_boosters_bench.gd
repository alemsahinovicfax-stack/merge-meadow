extends SceneTree

## Dev (U3a · Shop › Boosters, 2026-12-29): FPS prave stranice Boosters i Merge Hint sheeta.
## Mjeri kao shop_shell_bench.gd / redesign_bench_runner.gd: SubViewport (MM_SIZE, zadano 1080 × 2400),
## vsync off, GPU i CPU rendera viewporta, main = od nastavka u process_frame do frame_pre_draw.
## Grupe (MM_ONLY, zarezom): list, tap, loop, rm, prewarm.
##   list     tab Boosters miran 3 s (vinjeta Merge Hinta, Loot Burst)
##   tap      A/B: `cold` = Shop bez pripreme (tap gradi i prvi put crta sheet — stari put) ·
##            `warm` = priprema kroz hub_prewarm_step + prvo crtanje ispod pokrova (U3a, pravila 14–16);
##            main frejma tapa i najgori frejm u 0,6 s poslije (cilj ≤ 10 ms, poželjno 6)
##   loop     sheet otvoren, petlja 10 s (sjemenke, oznaka, Muncher, Pip, usisavanje); A/B:
##            `cover` = redovi liste pod panelom se ne crtaju (posrednik `under`, pravilo 5) ·
##            `nocover` = crtaju se (ShopPageBoosters.cover_rows = false)
##   rm       Reduce motion: 3 mirne slike (7,2 s)
##   prewarm  najgori main po frejmu dok hub_prewarm_step gradi i crta sheet (budžet komada 2,5 ms)
## Varijante se smjenjuju po ponavljanju (A B, B A …). Pokrov: lažni hub u grupi "meta_hub" s
## draw_under_cover (čvor ide iza neprozirne pozadine, kao MetaHubController.COVER_Z).
## Env: MM_ONLY · MM_REPS=3 · MM_SIZE=1080x2400 · MM_OUT=putanja.csv
##   .\scripts\redesign-bench.ps1 -Script res://scripts/dev/redesign_real_boosters_bench.gd -Groups "list,tap,loop,rm,prewarm"

const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const COVER_Z := -1024
const ALL := ["list", "tap", "loop", "rm", "prewarm"]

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
var _hub: _FakeHub


## Lažni hub: samo pokrov za prvo crtanje (isti ugovor kao MetaHubController.draw_under_cover).
class _FakeHub:
	extends Control

	var covered: Dictionary = {}

	func _init() -> void:
		add_to_group("meta_hub")
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func draw_under_cover(item: CanvasItem, on: bool, _hide_on_abort: bool = true) -> void:
		var id := item.get_instance_id()
		if on:
			if covered.has(id):
				return
			covered[id] = [item.z_index, item.z_as_relative]
			item.z_as_relative = false
			item.z_index = COVER_Z - 10
		elif covered.has(id):
			var rec: Array = covered[id]
			covered.erase(id)
			item.z_index = int(rec[0])
			item.z_as_relative = bool(rec[1])

	func is_drawing_under_cover(item: CanvasItem) -> bool:
		return covered.has(item.get_instance_id())

	# Shop zove grupu "meta_hub" i za ovo (bench nema top bar ni coin chip).
	func refresh_top_bar() -> void:
		pass

	func pulse_coin_chip() -> void:
		pass

	func show_coin_spend_pop(_amount: int) -> void:
		pass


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
	var only := OS.get_environment("MM_ONLY")
	var groups: Array = ALL.duplicate() if only.is_empty() else Array(only.split(","))
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("merge_hint_owned", false)
	_svp = SubViewport.new()
	_svp.size = _size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	_vp_rid = _svp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	_pre_cb = func() -> void: _pre_draw_us = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(_pre_cb)
	# Neprozirna pozadina huba (z COVER_Z): ono što je ispod pokrova se crta, ali se ne vidi.
	var bg := ColorRect.new()
	bg.color = Color("#FFF8F0")
	bg.size = Vector2(_size)
	bg.z_as_relative = false
	bg.z_index = COVER_Z
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(bg)
	_host = Control.new()
	_host.size = Vector2(_size)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(_host)
	print("boosters_bench: %dx%d, reps %d, GPU %s, groups %s" % [_size.x, _size.y, _reps, RenderingServer.get_video_adapter_name(), str(groups)])
	await _frames(10)
	for rep in _reps:
		for g in groups:
			match str(g):
				"list":
					await _case_list(rep)
				"tap":
					var order := ["cold", "warm"] if rep % 2 == 0 else ["warm", "cold"]
					for v in order:
						await _case_tap(str(v), rep)
				"loop":
					var lorder := ["nocover", "cover"] if rep % 2 == 0 else ["cover", "nocover"]
					for v in lorder:
						await _case_loop(rep, false, str(v))
				"rm":
					await _case_loop(rep, true)
				"prewarm":
					await _case_prewarm(rep)
	_summary()
	_write_csv()
	RenderingServer.frame_pre_draw.disconnect(_pre_cb)
	_pre_cb = Callable()
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, backup)
	_svp.queue_free()
	await _frames(2)
	print("greške skripti/motora tokom mjerenja: %d" % _errors)
	quit(0 if _errors == 0 else 1)


func _main_of_last_frame(p_us: int, now: int) -> float:
	if _pre_draw_us > p_us and _pre_draw_us < now:
		return float(_pre_draw_us - p_us) / 1000.0
	return -1.0


## Shop na tabu Boosters. `embedded` = kao u hubu (gradnju i pripremu vodi hub_prewarm_step).
func _new_shop(embedded: bool) -> Control:
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	if embedded:
		shop.set_meta("meta_hub_embedded", true)
	_host.add_child(shop)
	await _frames(3)
	shop.call("get_page", "boosters")
	shop.call("refresh_shop")
	shop.call("select_tab", "boosters", false)
	await _frames(3)
	return shop


func _page(shop: Control) -> Node:
	return shop.call("get_page", "boosters") as Node


func _free_shop(shop: Control) -> void:
	shop.queue_free()
	await _frames(6)


## Hub: hub_prewarm_step jednom po frejmu dok ne vrati true; vraća najgori main i broj frejmova.
func _drive_prewarm(shop: Control) -> Dictionary:
	if _hub == null:
		_hub = _FakeHub.new()
		_svp.add_child(_hub)
	shop.call("_begin_visit")
	var frames := 0
	var worst := 0.0
	var step_worst := 0.0
	var p_us := Time.get_ticks_usec()
	while frames < 900:
		var s0 := Time.get_ticks_usec()
		var done := bool(shop.call("hub_prewarm_step"))
		step_worst = maxf(step_worst, float(Time.get_ticks_usec() - s0) / 1000.0)
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if mm >= 0.0:
			worst = maxf(worst, mm)
		frames += 1
		if done:
			break
	return {"frames": frames, "main_max": worst, "step_max": step_worst}


func _case_list(rep: int) -> void:
	var shop := await _new_shop(false)
	await _frames(30)
	var m := await _sample(3.0, Callable())
	_record("list", "cur", false, rep, m)
	await _free_shop(shop)


func _case_prewarm(rep: int) -> void:
	var shop := await _new_shop(true)
	var d := await _drive_prewarm(shop)
	var ready := bool(_page(shop).call("is_sheet_ready"))
	if not ready:
		_errors += 1
		push_error("boosters_bench: sheet not ready after prewarm")
	_rows.append({"case": "prewarm", "variant": "warm", "rm": false, "rep": rep, "frames": d["frames"],
		"main_max": d["main_max"], "step_max": d["step_max"]})
	print("BB prewarm r%d %3d frejmova, main max %6.2f ms, komad max %5.2f ms" % [rep, d["frames"], d["main_max"], d["step_max"]])
	# Najduža 3 komada Boosters stranice po imenu (prewarm_slowest).
	var slow: Dictionary = _page(shop).call("prewarm_slowest")
	var names: Array = slow.keys()
	names.sort_custom(func(x: Variant, y: Variant) -> bool: return float(slow[x]) > float(slow[y]))
	var top := PackedStringArray()
	for k in names.slice(0, 3):
		top.append("%s %.2f" % [str(k), float(slow[k])])
	print("BB prewarm r%d najduži komadi: %s" % [rep, ", ".join(top)])
	await _free_shop(shop)


## Tap na karticu (open_hint_sheet kao card_tapped): main frejma tapa + najgori u 0,6 s.
func _case_tap(variant: String, rep: int) -> void:
	var warm := variant == "warm"
	var shop := await _new_shop(warm)
	if warm:
		await _drive_prewarm(shop)
	await _frames(20)
	var page := _page(shop)
	var p_us := Time.get_ticks_usec()
	await process_frame
	p_us = Time.get_ticks_usec()
	var c0 := Time.get_ticks_usec()
	page.call("open_hint_sheet")
	var call_ms := float(Time.get_ticks_usec() - c0) / 1000.0
	var first := -1.0
	var worst := 0.0
	var t_end := Time.get_ticks_usec() + 600000
	while Time.get_ticks_usec() < t_end:
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if first < 0.0:
			first = mm
		worst = maxf(worst, mm)
	_rows.append({"case": "tap", "variant": variant, "rm": false, "rep": rep, "call_ms": call_ms, "main_first": first, "main_max": worst})
	print("BB tap %-4s r%d poziv %6.2f ms, main frejma tapa %6.2f, najgori 0,6 s %6.2f" % [variant, rep, call_ms, first, worst])
	var slow: Dictionary = page.call("prewarm_slowest")
	var parts := PackedStringArray()
	for k in slow:
		if str(k).begins_with("tap:"):
			parts.append("%s %.2f" % [str(k).trim_prefix("tap:"), float(slow[k])])
	print("BB tap %-4s r%d dijelovi poziva: %s" % [variant, rep, ", ".join(parts)])
	var sheet := page.call("hint_sheet") as Node
	sheet.call("close", false)
	await _free_shop(shop)


func _case_loop(rep: int, rm: bool, variant: String = "cover") -> void:
	_gs.set("reduce_motion", rm)
	var page_script := load("res://scripts/ui/shop/shop_page_boosters.gd") as Script
	page_script.call("set_cover_rows", variant == "cover")
	var shop := await _new_shop(true)
	await _drive_prewarm(shop)
	var page := _page(shop)
	page.call("open_hint_sheet")
	await _frames(40)
	var m := await _sample(7.2 if rm else 10.0, Callable())
	print("BB %s %s r%d redova pod panelom (ne crtaju se): %d" % ["rm" if rm else "loop", variant, rep, int(page.call("covered_rows"))])
	_record("rm" if rm else "loop", variant, rm, rep, m)
	page_script.call("set_cover_rows", true)
	var sheet := page.call("hint_sheet") as Node
	sheet.call("close", false)
	_gs.set("reduce_motion", false)
	await _free_shop(shop)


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
	var secs := float(Time.get_ticks_usec() - start) / 1000000.0
	return {"gpu": gpu / maxi(1, gpu_n), "cpu": cpu / maxi(1, n), "main": main / maxi(1, main_n),
		"main_max": main_max, "draw": draw / maxi(1, n), "n": n, "fps": float(n) / maxf(0.001, secs),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}


func _record(case_id: String, variant: String, rm: bool, rep: int, m: Dictionary) -> void:
	m["case"] = case_id
	m["variant"] = variant
	m["rm"] = rm
	m["rep"] = rep
	_rows.append(m)
	print("BB %-5s %-4s rm%d r%d gpu %5.2f cpu %5.2f main %5.2f (max %6.2f) draw %5.1f fps %6.1f n %4d nodes %5d" % [
		case_id, variant, int(rm), rep, m["gpu"], m["cpu"], m["main"], m["main_max"], m["draw"], m["fps"], m["n"], int(m["nodes"])])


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
	var keys := groups.keys()
	keys.sort()
	for key in keys:
		var rows: Array = groups[key]
		var fields: Array = []
		for f in ["gpu", "cpu", "main", "main_max", "draw", "fps", "frames", "step_max", "call_ms", "main_first"]:
			if (rows[0] as Dictionary).has(f):
				var vals: Array = []
				for r in rows:
					vals.append(float(r[f]))
				fields.append("%s %.2f" % [f, _median(vals)])
		print("SUM %-18s %s" % [key, "  ".join(fields)])


func _write_csv() -> void:
	var out := OS.get_environment("MM_OUT")
	if out.is_empty():
		return
	var fd := FileAccess.open(out, FileAccess.WRITE)
	if fd == null:
		_errors += 1
		return
	var cols := ["case", "variant", "rm", "rep", "gpu", "cpu", "main", "main_max", "draw", "fps", "n", "nodes",
		"frames", "step_max", "call_ms", "main_first"]
	fd.store_line(",".join(cols))
	for r in _rows:
		var vals: Array[String] = []
		for c in cols:
			vals.append(str(r.get(c, "")))
		fd.store_line(",".join(vals))
	fd.close()
