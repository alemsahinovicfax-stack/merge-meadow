extends RefCounted

## Dev (krug 5, 2026-12-28): jezgra redesign bencha — ista za laptop (redesign_bench.gd, SceneTree
## skripta `-s`) i telefon (redesign_phone_bench.tscn, dev scena u APK-u „Android Phone Perf").
## Sve što je bilo u redesign_bench.gd (efekti, osnovica, mjerenje, sažetak, CSV) je ovdje; omotači
## samo daju SceneTree i završe proces. Ne uvezuje se u igru (scripts/dev/* nije u AAB-u).
## Env kao prije (MM_ONLY, MM_VARIANTS, MM_REPS, MM_SECS, MM_SIZE, MM_OUT, MM_SHOTS, MM_WARM) + MM_JSON
## (rezultat kao JSON; telefon ga čita skripta scripts/phone-perf-run.ps1). Na telefonu env postavi
## dev scena iz user://phone_perf/config.json (OS.set_environment).
## MM_FIRST=1 (krug 5, § 10.6): prvi case u procesu dobije i PRVE frejmove poslije builda (MM_FIRST_S,
## zadano 1,0 s, prije zagrijavanja): frejm po frejm — trajanje, glavna petlja, crtanje + swap, GPU.
## Za „prvo crtanje" pokreni jedan case × varijanta po procesu (MM_ONLY=case, MM_VARIANTS=v, MM_REPS=1).
## MM_FIRST_PRE=<s> (krug 5c): prije prozora prvih frejmova ekran se toliko crta bez stepa, pa se
## efekat prvi put otvara na već nacrtanom ekranu (kao tap u igri); bez nje frejm 1 = ekran + efekat.
## MM_VRAM=s3tc|bptc|etc2|astc|astc8 (krug 5, § 10.10): pečene teksture VRAM-kompresovane (kit.baked_tex);
## varijanta u CSV-u dobije „@<format>" (svoja grupa u izvještaju), info dobije MB prije / poslije.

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

var _tree: SceneTree
var _json := ""
## Opis napretka za ekran telefona (case / varijanta); omotač ga može čitati.
var status := ""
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
var _pre_draw_cb := Callable()
var _post_draw_us := 0
var _post_draw_cb := Callable()
var _first_mode := false
var _first_s := 1.0
var _first_done := false


func _init(tree: SceneTree) -> void:
	_tree = tree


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
		await _tree.process_frame


## Cijelo mjerenje; vraća exit kod (0 = bez grešaka skripti/motora, 2 = bilo ih je).
func run() -> int:
	OS.add_logger(_errors)
	# Krug 5: vodič (Guide) je pod -s skriptom isključen, u dev sceni (telefon) uključen — bez ovoga hub u sceni
	# nacrta lekciju „home_*" (CanvasLayer, +7 čvorova, +4–10 draw) i osnovica nije ista kao na laptopu.
	# Preko MM_GUIDE (Guide.enabled ga čita), ne `Guide.force_enabled`: ime klase ovdje bi pod -s (preload prije
	# globalnih klasa) učitalo skripte huba prerano — HubTab._ready „implicit_initializer is null" (katalog).
	var guide_env := OS.get_environment("MM_GUIDE")
	OS.set_environment("MM_GUIDE", "0")
	var backup := CampSmokeUtil.backup_save()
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
	_json = OS.get_environment("MM_JSON")
	_first_mode = OS.get_environment("MM_FIRST") == "1"
	_first_s = _env_f("MM_FIRST_S", 1.0)
	_gs = _tree.root.get_node("GameState")
	_base_state()
	_svp = SubViewport.new()
	_svp.size = _size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_tree.root.add_child(_svp)
	_vp_rid = _svp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	# Krug 5: lambda drži runner — mora se odspojiti na kraju (runner živi kraće od procesa; spojena
	# lambda mrtvog objekta je rušila izlaz, 0xC0000005).
	_pre_draw_cb = func() -> void: _pre_draw_us = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(_pre_draw_cb)
	if _first_mode:
		_post_draw_cb = func() -> void: _post_draw_us = Time.get_ticks_usec()
		RenderingServer.frame_post_draw.connect(_post_draw_cb)
	_host = Control.new()
	_host.name = "BenchHost"
	_host.size = Vector2(_size)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(_host)
	print("redesign_bench: faza %d, SubViewport %dx%d, vsync off, reps %d, secs x%.2f, GPU %s, art %s (%s)" % [
		KIT.phase(), _size.x, _size.y, _reps, _secs, RenderingServer.get_video_adapter_name(),
		"ui-art" if KIT.has_art() else "rezerva", KIT.art_dir()])
	status = "start"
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
	CampSmokeUtil.restore_save(_tree, backup)
	OS.remove_logger(_errors)
	var n_err := int(_errors.get("count"))
	print("redesign_bench: greške skripti/motora tokom mjerenja: %d" % n_err)
	for e in _errors.get("first"):
		print("RB ERR %s" % e)
	_write_json(n_err)
	if RenderingServer.frame_pre_draw.is_connected(_pre_draw_cb):
		RenderingServer.frame_pre_draw.disconnect(_pre_draw_cb)
	_pre_draw_cb = Callable()   # lambda drži runner: bez ovoga krug runner → lambda → runner
	if _post_draw_cb.is_valid() and RenderingServer.frame_post_draw.is_connected(_post_draw_cb):
		RenderingServer.frame_post_draw.disconnect(_post_draw_cb)
	_post_draw_cb = Callable()
	_svp.queue_free()
	if guide_env.is_empty():
		OS.unset_environment("MM_GUIDE")
	else:
		OS.set_environment("MM_GUIDE", guide_env)
	status = "gotovo"
	return 0 if n_err == 0 else 2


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
		await _tree.process_frame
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
	status = "%s / %s%s (r%d)" % [case_id, variant, " RM" if rm else "", rep + 1]
	_gs.set("reduce_motion", rm)
	var tb := Time.get_ticks_usec()
	await effect.call("build", case_id, variant, rm, _host, Vector2(_size))
	var build_ms := (Time.get_ticks_usec() - tb) / 1000.0
	var step := Callable(effect, "step")
	var first := ""
	if _first_mode and not _first_done:
		_first_done = true
		first = await _first_frames(step, _first_s)
	# Zagrijavanje (upload tekstura, kompajliranje shadera) — ne ulazi u mjerenje.
	await _sample(_warm, step)
	var m: Dictionary = await _sample(secs, step)
	var info := "faza %d; build %.1f ms; %s" % [KIT.phase(), build_ms, str(effect.call("info"))]
	if not first.is_empty():
		info += "; " + first
	var vram := KIT.vram_mode()
	if not vram.is_empty():
		info += "; " + KIT.vram_info()
	_record(case_id, variant if vram.is_empty() else "%s@%s" % [variant, vram], rm, rep, m, info)
	if rep == 0:
		await _shot("%s__%s%s" % [case_id, variant, "__rm" if rm else ""])
	await effect.call("teardown")
	_gs.set("reduce_motion", false)
	await _frames(4)


## Prvi frejmovi poslije builda (MM_FIRST): isti step kao mjerenje, bez zagrijavanja. Po frejmu:
## trajanje, glavna petlja (process_frame → frame_pre_draw), crtanje + swap (frame_pre_draw →
## frame_post_draw), GPU viewporta. U info: prvi frejm, najgori (kad i od čega), > 33 / > 16,7 ms i
## svi frejmovi ≥ 12 ms.
func _first_frames(step: Callable, seconds: float) -> String:
	# Pred-rola (MM_FIRST_PRE s, krug 5c): ekran je izgrađen i crta se, a step (otvaranje efekta) još ne
	# ide — kao u igri, gdje je stranica već na ekranu kad igrač tapne. Bez nje frejm 1 = prvo crtanje
	# ekrana I efekta zajedno.
	var pre := _env_f("MM_FIRST_PRE", 0.0)
	if pre > 0.0:
		var p0 := Time.get_ticks_usec()
		while Time.get_ticks_usec() - p0 < int(pre * 1000000.0):
			await _tree.process_frame
	var start := Time.get_ticks_usec()
	var last := start
	var p_us := start
	var frames: Array = []
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		if step.is_valid():
			step.call(float(Time.get_ticks_usec() - start) / 1000000.0)
		await _tree.process_frame
		var now := Time.get_ticks_usec()
		var mm := float(_pre_draw_us - p_us) / 1000.0 if _pre_draw_us > p_us and _pre_draw_us < now else -1.0
		var dd := float(_post_draw_us - _pre_draw_us) / 1000.0 if _post_draw_us > _pre_draw_us and _post_draw_us < now else -1.0
		var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		frames.append([float(last - start) / 1000000.0, float(now - last) / 1000.0, mm, dd, g if g >= 0.0 and g < 1000.0 else -1.0])
		p_us = now
		last = now
	if frames.is_empty():
		return "prvi frejmovi: nema"
	var worst := 0
	var o33 := 0
	var o16 := 0
	var slow: Array[String] = []
	for i in frames.size():
		var f: Array = frames[i]
		if float(f[1]) > float(frames[worst][1]):
			worst = i
		if float(f[1]) > 33.3:
			o33 += 1
		if float(f[1]) > 16.7:
			o16 += 1
		if float(f[1]) >= 12.0:
			slow.append("#%d %.3f %.1f (%.1f / %.1f; %.1f)" % [i + 1, f[0], f[1], f[2], f[3], f[4]])
	var w: Array = frames[worst]
	return "prvi frejmovi (%s%.1f s poslije builda, bez zagrijavanja, %d frejmova): frejm 1 %.1f ms, najgori %.1f ms (#%d u %.3f s; proces %.1f / crtanje + swap %.1f; GPU %.1f), > 33 ms: %d, > 16,7 ms: %d [frejmovi ≥ 12 ms: #n s ms (proces / crtanje + swap; GPU): %s]" % [
		("pred-rola %.1f s bez stepa, pa " % pre) if pre > 0.0 else "", seconds, frames.size(), frames[0][1], w[1],
		worst + 1, w[0], w[2], w[3], w[4], o33, o16,
		" | ".join(slow) if not slow.is_empty() else "nema"]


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
	var dump := OS.get_environment("MM_DUMP_TREE")
	if not dump.is_empty():
		# Dijagnoza (krug 5): čvorovi huba poslije smirivanja — razlika skripta / dev scena.
		var fd := FileAccess.open(dump, FileAccess.WRITE)
		if fd != null:
			for n in hub.find_children("*", "", true, false):
				var ci := n as CanvasItem
				fd.store_line("%s %s %s" % [hub.get_path_to(n), n.get_class(), "vis" if ci != null and ci.is_visible_in_tree() else "-"])
			fd.close()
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
			status = "%s (r%d)" % [case_id, rep + 1]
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


## Isti redovi kao CSV, kao JSON (+ uređaj), za telefon: user:// i logcat (red „RB_JSON …").
func _write_json(n_err: int) -> void:
	var rows: Array = []
	for r in _rows:
		var d := {}
		for k in r:
			d[k] = r[k]
		rows.append(d)
	var doc := {
		"device": OS.get_model_name(), "os": OS.get_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"gpu_vendor": RenderingServer.get_video_adapter_vendor(), "phase": KIT.phase(),
		"size": [_size.x, _size.y], "reps": _reps, "secs": _secs, "art": KIT.has_art(), "errors": n_err,
		"only": ",".join(_only), "rows": rows,
	}
	var text := JSON.stringify(doc)
	if not _json.is_empty():
		DirAccess.make_dir_recursive_absolute(_json.get_base_dir())
		var f := FileAccess.open(_json, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
			f.close()
			print("redesign_bench: JSON %s" % _json)
	# Logcat skraćuje duge redove (~4 KB): po jedan red po mjerenju.
	print("RB_JSON_BEGIN %s %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name()])
	for r in rows:
		print("RB_JSON %s" % JSON.stringify(r))
	print("RB_JSON_END %d" % rows.size())
