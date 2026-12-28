extends SceneTree

## Dev (2026-12-27): koliko bi najteži efekti redizajna Shopa i Journala koštali u igri
## (Godot 4.7, gl_compatibility) — PRIJE ugradnje. Ne uvezuje se u igru.
## Efekti (redesign_bench_*.gd): list (Shop › Seasons lista), popup (pop-up sezone s pravom
## livadom), looks (snimak runa u Looks pop-upu), hint (Boosters › Merge Hint mini-Arena),
## journal (listanje, claim, detalj cvijeta). Svaki efekat ima više implementacija (varijante).
## Osnovica: empty (prazan ekran) i base_* (pravi hub: Home kartica/polje, Shop, Journal).
##
## Mjerenje kao perf_suite_bench: SubViewport (MM_SIZE, zadano 1080x2400 = 20:9), vsync isključen,
## po scenariju prosjek / p50 / p95 / p99 / najgori frejm, frejmovi > 16,7 i > 33 ms, draw pozivi,
## primitivi, CPU i GPU rendera viewporta i „main" = vrijeme glavne petlje u frejmu prije crtanja
## (od process_frame do frame_pre_draw: step efekta, _process čvorova, tweenovi, poruke). TIME_PROCESS
## se ne koristi: Godot ga osvježava jednom u sekundi i daje NAJVEĆE vrijeme u toj sekundi. GPU vrijeme
## > 1 s je neispravan odgovor tajmera (dešava se uz GPU čestice / MultiMesh) i ne ulazi u prosjek.
## Svaki case se vrti
## MM_REPS puta (zadano 3); u svakom ponavljanju varijante idu naizmjenično, rotiranim redom.
## Na kraju SUM redovi (medijan ponavljanja) i CSV (MM_OUT). Vrijeme početka/kraja (unix) je u
## CSV-u, da se spoji s opterećenjem CPU-a/GPU-a koje bilježi pokretač.
##
## Env: MM_ONLY=list,popup,…,empty,base (efekat ili prefiks case-a) · MM_VARIANTS=a,b ·
## MM_REPS=3 · MM_SECS=1.0 (množilac trajanja) · MM_SIZE=1080x2400 · MM_OUT=putanja.csv ·
## MM_SHOTS=folder (PNG svakog case/varijante poslije mjerenja) · MM_WARM=0.6
## Pokretanje BEZ --headless, prozor van ekrana, bez zvuka, save na kopiji (APPDATA):
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/redesign_bench.gd

const KIT := preload("res://scripts/dev/redesign_bench_kit.gd")
const CHECK := preload("res://scripts/dev/redesign_bench_check.gd")
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const EFFECTS := [
	["list", "res://scripts/dev/redesign_bench_seasons_list.gd"],
	["popup", "res://scripts/dev/redesign_bench_season_popup.gd"],
	["looks", "res://scripts/dev/redesign_bench_looks_run.gd"],
	["hint", "res://scripts/dev/redesign_bench_merge_hint.gd"],
	["journal", "res://scripts/dev/redesign_bench_journal.gd"],
]

var _backup := ""
var _svp: SubViewport
var _host: Control
var _vp_rid: RID
var _gs: Node
var _only: PackedStringArray = []
var _variants: PackedStringArray = []
var _reps := 3
var _secs := 1.0
var _warm := 0.6
var _size := Vector2i(1080, 2400)
var _rows: Array[Dictionary] = []
var _shots := ""
var _out := ""
var _errors: Logger = CHECK._ErrorCounter.new()
var _pre_draw_us := 0


func _initialize() -> void:
	OS.add_logger(_errors)
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _env_f(name: String, def: float) -> float:
	var v := OS.get_environment(name)
	return float(v) if v.is_valid_float() else def


func _wants(name: String) -> bool:
	if _only.is_empty():
		return true
	for o in _only:
		if name.begins_with(o) or o.begins_with(name):
			return true
	return false


func _wants_case(effect: String, case_id: String) -> bool:
	if _only.is_empty():
		return true
	for o in _only:
		if o == effect or case_id.begins_with(o):
			return true
	return false


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var only := OS.get_environment("MM_ONLY")
	if not only.is_empty():
		_only = only.split(",")
	var vs := OS.get_environment("MM_VARIANTS")
	if not vs.is_empty():
		_variants = vs.split(",")
	_reps = maxi(1, int(_env_f("MM_REPS", 3.0)))
	_secs = _env_f("MM_SECS", 1.0)
	_warm = _env_f("MM_WARM", 0.6)
	var sz := OS.get_environment("MM_SIZE")
	if sz.contains("x"):
		_size = Vector2i(int(sz.get_slice("x", 0)), int(sz.get_slice("x", 1)))
	_shots = OS.get_environment("MM_SHOTS")
	if not _shots.is_empty():
		DirAccess.make_dir_recursive_absolute(_shots)
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("user://redesign_bench.csv")
	_gs = get_root().get_node("GameState")
	_base_state()
	_svp = SubViewport.new()
	_svp.size = _size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	_vp_rid = _svp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre_draw_us = Time.get_ticks_usec())
	_host = Control.new()
	_host.name = "BenchHost"
	_host.size = Vector2(_size)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(_host)
	print("redesign_bench: faza %d, SubViewport %dx%d, vsync off, reps %d, secs x%.2f, GPU %s, art %s (%s)" % [
		KIT.phase(), _size.x, _size.y, _reps, _secs, RenderingServer.get_video_adapter_name(),
		"ui-art" if KIT.has_art() else "rezerva", KIT.art_dir()])
	await _frames(5)
	if _wants("empty"):
		await _empty_suite()
	for e in EFFECTS:
		var key: String = e[0]
		if not _wants(key):
			continue
		if not ResourceLoader.exists(e[1]):
			print("redesign_bench: nema %s" % e[1])
			continue
		var effect: RefCounted = (load(e[1]) as GDScript).new()
		await _effect_suite(key, effect)
	if _wants("base"):
		await _base_suite()
	_summary()
	_write_csv()
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	OS.remove_logger(_errors)
	var n_err := int(_errors.get("count"))
	print("redesign_bench: greške skripti/motora tokom mjerenja: %d" % n_err)
	for e in _errors.get("first"):
		print("RB ERR %s" % e)
	quit(0 if n_err == 0 else 2)


func _base_state() -> void:
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 12500)
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	_gs.set("reduce_motion", false)
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	for d in SeasonCatalog.all_defs():
		for tp in d.seed_type_ids:
			grown[str(tp)] = 1


# ── Mjerenje ─────────────────────────────────────────────────────────────────

## Mjeri `seconds`; step(t) se zove prije svakog frejma.
func _sample(seconds: float, step: Callable) -> Dictionary:
	var dts: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	var calls := 0.0
	var prims := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var gpu_max := 0.0
	var gpu_n := 0
	var main := 0.0
	var main_n := 0
	var mains: Array[float] = []
	var t0 := Time.get_unix_time_from_system()
	var p_us := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		if step.is_valid():
			step.call(float(Time.get_ticks_usec() - start) / 1000000.0)
		await process_frame
		var now := Time.get_ticks_usec()
		# Glavna petlja prethodnog frejma: od nastavka u process_frame do frame_pre_draw.
		if _pre_draw_us > p_us and _pre_draw_us < now:
			var mm := float(_pre_draw_us - p_us) / 1000.0
			main += mm
			main_n += 1
			mains.append(mm)
		p_us = now
		dts.append(float(now - last) / 1000.0)
		last = now
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid)
		var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		if g >= 0.0 and g < 1000.0:
			gpu += g
			gpu_n += 1
			gpu_max = maxf(gpu_max, g)
	var n := maxi(1, dts.size())
	mains.sort()
	var main_p95: float = mains[int(mains.size() * 0.95)] if not mains.is_empty() else 0.0
	var sorted := dts.duplicate()
	sorted.sort()
	var total := 0.0
	var over16 := 0
	var over33 := 0
	for d in dts:
		total += d
		if d > 16.7:
			over16 += 1
		if d > 33.3:
			over33 += 1
	return {
		"avg": total / n, "p50": sorted[int(n * 0.5)], "p95": sorted[int(n * 0.95)],
		"p99": sorted[mini(n - 1, int(n * 0.99))], "max": sorted[n - 1], "over16": over16, "over33": over33,
		"n": n, "draw": calls / n, "prims": prims / n, "cpu": cpu / n, "gpu": gpu / maxi(1, gpu_n), "gpu_max": gpu_max,
		"gpu_bad": n - gpu_n, "main": main / maxi(1, main_n), "main_p95": main_p95, "t0": t0, "t1": Time.get_unix_time_from_system(),
		"tex_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	}


func _record(case_id: String, variant: String, rm: bool, rep: int, m: Dictionary, info: String) -> void:
	m["case"] = case_id
	m["variant"] = variant
	m["rm"] = rm
	m["rep"] = rep
	m["info"] = info
	_rows.append(m)
	print("RB %-20s %-22s rm%d r%d avg %5.2f p50 %5.2f p95 %5.2f p99 %6.2f max %6.2f >16 %3d >33 %3d n %4d draw %5.1f prim %7.0f cpu %5.2f gpu %5.2f/%5.2f main %5.2f/%5.2f tex %5.1fMB nodes %5d" % [
		case_id, variant, int(rm), rep, m["avg"], m["p50"], m["p95"], m["p99"], m["max"], m["over16"], m["over33"], m["n"],
		m["draw"], m["prims"], m["cpu"], m["gpu"], m["gpu_max"], m["main"], m["main_p95"], m["tex_mb"], int(m["nodes"])])


func _shot(name: String) -> void:
	if _shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if img == null:
		return
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	img.save_png(_shots.path_join(name + ".png"))


# ── Osnovica: prazan ekran ───────────────────────────────────────────────────

func _empty_suite() -> void:
	for rep in _reps:
		var bg := ColorRect.new()
		bg.color = Color("f6edff")
		bg.size = Vector2(_size)
		_host.add_child(bg)
		await _frames(10)
		var m: Dictionary = await _sample(3.0 * _secs, Callable())
		_record("empty", "-", false, rep, m, "ColorRect")
		bg.queue_free()
		await _frames(3)


# ── Efekti ───────────────────────────────────────────────────────────────────

func _effect_suite(key: String, effect: RefCounted) -> void:
	var tp := Time.get_ticks_usec()
	if effect.has_method("prepare"):
		await effect.call("prepare", Vector2(_size))
	print("redesign_bench: %s prepare %.0f ms" % [key, (Time.get_ticks_usec() - tp) / 1000.0])
	for cs in effect.call("cases"):
		var case_id: String = cs["id"]
		if not _wants_case(key, case_id):
			continue
		var variants: Array = (cs["variants"] as Array).filter(func(v: String) -> bool:
			return _variants.is_empty() or _variants.has(v))
		if variants.is_empty():
			continue
		var rms: Array = cs.get("rm", [false])
		var secs := float(cs.get("secs", 4.0)) * _secs
		for rep in _reps:
			# Naizmjenično: svako ponavljanje počinje drugom varijantom.
			var order: Array = []
			for i in variants.size():
				order.append(variants[(i + rep) % variants.size()])
			for v in order:
				for rm in rms:
					await _run_one(effect, case_id, str(v), bool(rm), rep, secs)


func _run_one(effect: RefCounted, case_id: String, variant: String, rm: bool, rep: int, secs: float) -> void:
	_gs.set("reduce_motion", rm)
	var tb := Time.get_ticks_usec()
	await effect.call("build", case_id, variant, rm, _host, Vector2(_size))
	var build_ms := (Time.get_ticks_usec() - tb) / 1000.0
	var step := Callable(effect, "step")
	# Zagrijavanje (upload tekstura, kompajliranje shadera) — ne ulazi u mjerenje.
	await _sample(_warm, step)
	var m: Dictionary = await _sample(secs, step)
	var info := "faza %d; build %.1f ms; %s" % [KIT.phase(), build_ms, str(effect.call("info"))]
	_record(case_id, variant, rm, rep, m, info)
	if rep == 0:
		await _shot("%s__%s%s" % [case_id, variant, "__rm" if rm else ""])
	await effect.call("teardown")
	_gs.set("reduce_motion", false)
	await _frames(4)


# ── Osnovica: pravi hub (Home kartica / polje, Shop, Journal) ───────────────

func _page(hub: Node, index: int) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _first_scroll(page: Node) -> ScrollContainer:
	if page == null:
		return null
	for n in page.find_children("*", "ScrollContainer", true, false):
		if (n as ScrollContainer).is_visible_in_tree():
			return n
	return null


func _base_suite() -> void:
	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_host.add_child(hub)
	await _frames(2)
	# Stranice se grade u pozadini (~3–5 s) — čekaj da se smiri.
	await _sample(6.0, Callable())
	var stage: Node = _page(hub, MetaHubPages.MAIN).get_node("%SeasonStage")
	for rep in _reps:
		for case_id in ["base_home_card", "base_home_field", "base_shop_idle", "base_shop_scroll", "base_journal_idle", "base_journal_scroll"]:
			if not _wants_case("base", case_id):
				continue
			var step := Callable()
			match case_id:
				"base_home_card":
					hub.call("go_to_page", MetaHubPages.MAIN, false)
					stage.call("close_season_field", false)
				"base_home_field":
					hub.call("go_to_page", MetaHubPages.MAIN, false)
					stage.call("open_season_field", "", false)
				"base_shop_idle", "base_shop_scroll":
					stage.call("close_season_field", false)
					hub.call("go_to_page", MetaHubPages.SHOP, false)
				"base_journal_idle", "base_journal_scroll":
					hub.call("go_to_page", MetaHubPages.COLLECTION, false)
			await _frames(20)
			if case_id.ends_with("_scroll"):
				var page_i := MetaHubPages.SHOP if case_id.begins_with("base_shop") else MetaHubPages.COLLECTION
				var scroll := _first_scroll(_page(hub, page_i))
				if scroll != null:
					step = func(t: float) -> void:
						var span := maxf(1.0, scroll.get_v_scroll_bar().max_value - scroll.size.y)
						scroll.scroll_vertical = int((0.5 - 0.5 * cos(t * 1.6)) * span)
			var m: Dictionary = await _sample(4.0 * _secs, step)
			_record(case_id, "hub", false, rep, m, "pravi hub %dx%d" % [_size.x, _size.y])
			if rep == 0:
				await _shot("%s__hub" % case_id)
	stage.call("close_season_field", false)
	hub.queue_free()
	await _frames(4)


# ── Sažetak ──────────────────────────────────────────────────────────────────

func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return float(s[s.size() / 2])


func _summary() -> void:
	var groups := {}
	var order: Array = []
	for r in _rows:
		var key := "%s|%s|%d" % [r["case"], r["variant"], int(r["rm"])]
		if not groups.has(key):
			groups[key] = []
			order.append(key)
		groups[key].append(r)
	print("---- REDESIGN BENCH SUMMARY (medijan %d ponavljanja; avg min–max) ----" % _reps)
	for key in order:
		var rs: Array = groups[key]
		var col := func(f: String) -> Array:
			return rs.map(func(r: Dictionary) -> float: return float(r[f]))
		var avgs: Array = col.call("avg")
		print("SUM %-20s %-22s rm%s avg %5.2f (%5.2f–%5.2f) p95 %5.2f p99 %6.2f max %6.2f >16 %3d draw %5.1f prim %7.0f cpu %5.2f gpu %5.2f main %5.2f" % [
			str(rs[0]["case"]), str(rs[0]["variant"]), str(int(rs[0]["rm"])), _median(avgs), avgs.min(), avgs.max(),
			_median(col.call("p95")), _median(col.call("p99")), _median(col.call("max")), int(_median(col.call("over16"))),
			_median(col.call("draw")), _median(col.call("prims")), _median(col.call("cpu")), _median(col.call("gpu")), _median(col.call("main"))])
		print("    %s" % str(rs[0]["info"]))


func _write_csv() -> void:
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		print("redesign_bench: CSV se ne može pisati: %s" % _out)
		return
	f.store_line("case,variant,rm,rep,avg,p50,p95,p99,max,over16,over33,n,draw,prims,cpu,gpu,gpu_max,gpu_bad,main,main_p95,tex_mb,nodes,t0,t1,info")
	for r in _rows:
		f.store_line("%s,%s,%d,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%d,%d,%.1f,%.0f,%.3f,%.3f,%.3f,%d,%.3f,%.3f,%.1f,%d,%.2f,%.2f,\"%s\"" % [
			r["case"], r["variant"], int(r["rm"]), r["rep"], r["avg"], r["p50"], r["p95"], r["p99"], r["max"],
			r["over16"], r["over33"], r["n"], r["draw"], r["prims"], r["cpu"], r["gpu"], r["gpu_max"], r["gpu_bad"],
			r["main"], r["main_p95"], r["tex_mb"], int(r["nodes"]), r["t0"], r["t1"], str(r["info"]).replace("\"", "'")])
	f.close()
	print("redesign_bench: CSV %s (%d redova)" % [_out, _rows.size()])
