extends SceneTree

## Dev (paket i performanse, build 23 → 24): vrijeme pokretanja do Homea, memorija i najgori frejmovi
## na Homeu, u runu i u Areni. Pravi hub i run u SubViewportu 1080 × 1920 (kao perf_suite_bench),
## vsync isključen. Izvještaj: docs/06-production/build-23/paket-i-performanse.md.
##
## Faze (svaka: prosjek, p95, najgori frejm, frejmova > 33 ms i > 100 ms; pa memorija na kraju):
##   boot      — od kreiranja huba do „smirenog" Homea (sve stranice + Settings izgrađeni)
##   home      — Home u mirovanju 6 s
##   run       — run (country_bloom) 12 s, promjena staze svakih 0,7 s; hub oslobođen kao u igri
##   arena     — povratak na hub, stranica Arena: 3 s mirno + 4 s sipanja iz vreće
## Memorija: OS static (CPU, trenutno i vrh), teksture, bufferi i ukupno video (Performance),
## broj objekata i čvorova. Vrijeme pokretanja: ticks od starta procesa (engine + autoloadi) do
## prvog frejma Homea i do smirenog Homea — na telefonu je sve sporije, ali omjeri vrijede.
##
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, APPDATA kopija, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 64x64 -s res://scripts/dev/startup_memory_bench.gd
## MM_OUT=putanja.json zapiše rezultate (za poređenje prije / poslije), MM_SHOTS=folder slike Home /
## run / Arena. Save se vraća na kraju.
## MM_TEX=1: popis tekstura po fazi (čvorovi, njihove varijable i resursi, statički kešovi skripti;
## veličina = širina × visina × bajtova po pikselu formata, bez mipmapa) — „gdje su megabajti".
## Najgori frejmovi: uz svaki koliko je čvorova i MB tekstura nastalo u tom frejmu i vrijeme
## skripti (TIME_PROCESS) — razlikuje instanciranje, pravljenje tekstura i zastoj van skripti.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const SETTLE_CAP_S := 20.0
const WORST_N := 4
## Statički kešovi tekstura (git grep "^static var" u scripts/, bez dev/).
const STATIC_CACHES := {
	"res://scripts/camp/arena_auto_merge_badge.gd": ["_base_tex"],
	"res://scripts/camp/arena_chip_bake.gd": ["_cache"],
	"res://scripts/camp/arena_meadow_bg.gd": ["_shape_cache"],
	"res://scripts/camp/muncher_rig.gd": ["_rig", "_atlas", "_libs"],
	"res://scripts/run/obstacle_visual.gd": ["_tex_cache"],
	"res://scripts/run/pickup_art.gd": ["_atlas", "_regions", "_plants"],
	"res://scripts/run/reward_bush.gd": ["_tex"],
	"res://scripts/ui/daily_goals_panel.gd": ["_tex_cache"],
	"res://scripts/ui/home_gift_card.gd": ["_tex_cache"],
	"res://scripts/ui/item_preview.gd": ["_title_tex", "_lock_tex"],
	"res://scripts/ui/meadow_trophy_badge.gd": ["_wreath_tex"],
	"res://scripts/ui/season_field_flower.gd": ["_glow_tex", "_spark_mats"],
	"res://scripts/visual/camp_plant_draw.gd": ["_crop_cache"],
	"res://scripts/visual/flower_assets.gd": ["_cache"],
	"res://scripts/visual/level_path_kit.gd": ["_tex", "_chests"],
	"res://scripts/visual/pickup_assets.gd": ["_coin_tex", "_seed_tex"],
	"res://scripts/visual/season_backdrop.gd": ["_scenes", "_shape_cache"],
	"res://scripts/visual/ui_arena_v2.gd": ["_fields_kit"],
	"res://scripts/visual/ui_assets.gd": ["_cache"],
	"res://scripts/visual/ui_levels.gd": ["_cache"],
	"res://scripts/visual/ui_pip.gd": ["_rig", "_skins", "_atlas", "_libs", "_by_view", "_hud_tex", "_main_raster"],
	"res://scripts/visual/ui_wardrobe.gd": ["_icons"],
}
## Bajtova po pikselu (Image.Format); komprimovani formati: prosjek po pikselu.
const BPP := {
	Image.FORMAT_L8: 1.0, Image.FORMAT_LA8: 2.0, Image.FORMAT_R8: 1.0, Image.FORMAT_RG8: 2.0,
	Image.FORMAT_RGB8: 3.0, Image.FORMAT_RGBA8: 4.0, Image.FORMAT_RGBA4444: 2.0, Image.FORMAT_RGB565: 2.0,
	Image.FORMAT_RF: 4.0, Image.FORMAT_RGF: 8.0, Image.FORMAT_RGBF: 12.0, Image.FORMAT_RGBAF: 16.0,
	Image.FORMAT_RH: 2.0, Image.FORMAT_RGH: 4.0, Image.FORMAT_RGBH: 6.0, Image.FORMAT_RGBAH: 8.0,
	Image.FORMAT_DXT1: 0.5, Image.FORMAT_DXT3: 1.0, Image.FORMAT_DXT5: 1.0, Image.FORMAT_BPTC_RGBA: 1.0,
	Image.FORMAT_ETC2_RGB8: 0.5, Image.FORMAT_ETC2_RGBA8: 1.0, Image.FORMAT_ASTC_4x4: 1.0, Image.FORMAT_ASTC_8x8: 0.25,
}

var _backup := ""
var _svp: SubViewport
var _gs: Node
var _t_script_ms := 0
var _rows: Array[String] = []
var _out := {}


func _initialize() -> void:
	_t_script_ms = Time.get_ticks_msec()
	if OS.get_environment("MM_STOP") == "init":
		print("BOOT engine + autoloadi %d ms (MM_STOP=init)" % _t_script_ms)
		quit(0)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _mb(bytes: float) -> float:
	return bytes / 1048576.0


func _mem(label: String) -> void:
	var m := {
		"static": _mb(OS.get_static_memory_usage()),
		"static_peak": _mb(OS.get_static_memory_peak_usage()),
		"tex": _mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
		"buf": _mb(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)),
		"video": _mb(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
	}
	var row := "MEM %-8s static %6.1f MB (vrh %6.1f)  teksture %6.1f MB  bufferi %5.1f MB  video %6.1f MB  objekata %6d  čvorova %5d  resursa %5d" % [
		label, m.static, m.static_peak, m.tex, m.buf, m.video, m.objects, m.nodes, m.resources]
	print(row)
	_rows.append(row)
	_out["mem_" + label] = m
	if OS.get_environment("MM_TEX") == "1":
		_tex_census(label)


## Mjeri frejmove dok `until` ne vrati true ili istekne `seconds`; `step(t)` se zove svaki frejm.
func _sample(label: String, seconds: float, step: Callable = Callable(), until: Callable = Callable()) -> float:
	var times: Array[float] = []
	var info: Array[Dictionary] = []
	var start := Time.get_ticks_usec()
	var last := start
	var worst_at := 0.0
	var nodes0 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var tex0 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var pipe0 := Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)
	while true:
		var t := float(Time.get_ticks_usec() - start) / 1000000.0
		if t >= seconds:
			break
		if until.is_valid() and bool(until.call()):
			break
		if step.is_valid():
			step.call(t)
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		if times.is_empty() or ms > times.max():
			worst_at = t
		times.append(ms)
		var nodes1 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var tex1 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		var pipe1 := Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)
		info.append({"t": t, "ms": ms, "nodes": nodes1 - nodes0, "tex": _mb(tex1 - tex0), "pipe": int(pipe1 - pipe0),
			"script": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0})
		nodes0 = nodes1
		tex0 = tex1
		pipe0 = pipe1
		last = now
	var elapsed := float(Time.get_ticks_usec() - start) / 1000000.0
	if times.is_empty():
		return elapsed
	var sorted := times.duplicate()
	sorted.sort()
	var avg := 0.0
	for x in times:
		avg += x
	avg /= times.size()
	var p95: float = sorted[int(floor(0.95 * (sorted.size() - 1)))]
	var over33 := times.filter(func(x: float) -> bool: return x > 33.4).size()
	var over100 := times.filter(func(x: float) -> bool: return x > 100.0).size()
	var row := "FRAMES %-8s %5.1f s  %5d frejmova  prosjek %6.2f ms  p95 %6.2f ms  najgori %7.1f ms (u %4.1f s)  >33 ms %4d  >100 ms %3d" % [
		label, elapsed, times.size(), avg, p95, sorted[-1], worst_at, over33, over100]
	print(row)
	_rows.append(row)
	info.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.ms) > float(b.ms))
	var worst_rows: Array = []
	for i in mini(WORST_N, info.size()):
		var w: Dictionary = info[i]
		if float(w.ms) < 50.0:
			break
		var wr := "  SPIKE %-8s u %5.2f s  %7.1f ms  skripte %6.1f ms  čvorova %+5d  teksture %+6.1f MB  pipeline %+3d" % [
			label, w.t, w.ms, w.script, w.nodes, w.tex, w.pipe]
		print(wr)
		_rows.append(wr)
		worst_rows.append(w)
	_out["frames_" + label] = {"seconds": elapsed, "frames": times.size(), "avg": avg, "p95": p95,
		"worst": sorted[-1], "over33": over33, "over100": over100, "spikes": worst_rows}
	return elapsed


## MM_SHOTS=folder: slika SubViewporta (dokaz da se igra isto vidi prije i poslije uštede).
func _shot(label: String) -> void:
	var dir := OS.get_environment("MM_SHOTS")
	if dir.is_empty():
		return
	var img := _svp.get_texture().get_image()
	if img != null:
		img.save_png(dir.path_join("%s.png" % label))


func _tex_bytes(tex: Texture2D) -> float:
	var fmt := RenderingServer.texture_get_format(tex.get_rid())
	return float(tex.get_width()) * float(tex.get_height()) * float(BPP.get(fmt, 4.0))


## Skuplja jedinstvene teksture (po RID-u) iz vrijednosti; `owner` = gdje je prvi put nađena.
func _collect(v: Variant, owner: String, seen: Dictionary, found: Dictionary, depth: int) -> void:
	if depth > 8 or v == null:
		return
	match typeof(v):
		TYPE_ARRAY:
			for x in v:
				_collect(x, owner, seen, found, depth + 1)
		TYPE_DICTIONARY:
			for k in v:
				_collect(v[k], owner, seen, found, depth + 1)
		TYPE_OBJECT:
			if not is_instance_valid(v) or v is Node:
				return
			if v is Texture2D:
				var tex: Texture2D = v
				if tex is AtlasTexture:
					_collect((tex as AtlasTexture).atlas, owner, seen, found, depth + 1)
					return
				var rid := tex.get_rid()
				if not rid.is_valid() or found.has(rid):
					return
				var path := tex.resource_path
				found[rid] = {"bytes": _tex_bytes(tex), "w": tex.get_width(), "h": tex.get_height(),
					"name": path if not path.is_empty() else "%s (%s)" % [owner, tex.get_class()]}
				return
			if v is Resource:
				var id := (v as Object).get_instance_id()
				if seen.has(id):
					return
				seen[id] = true
				for p in (v as Object).get_property_list():
					if int(p.usage) & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
						continue
					var t := int(p.type)
					if t == TYPE_OBJECT or t == TYPE_ARRAY or t == TYPE_DICTIONARY:
						_collect((v as Object).get(p.name), owner, seen, found, depth + 1)


func _asset_paths(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["png", "svg", "webp", "jpg", "ttf", "otf"]:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_asset_paths(dir.path_join(d)))
	return out


## Glyph keš fonta: slike po (veličina, obrub) — CPU kopija + ista tekstura na GPU-u.
func _font_census(label: String, font: FontFile) -> void:
	var bytes := 0.0
	var sizes := 0
	var textures := 0
	var by_dim := {}
	var by_cache: Array[String] = []
	for ci in font.get_cache_count():
		var c_bytes := 0.0
		var c_sizes: Array[String] = []
		for sz in font.get_size_cache_list(ci):
			sizes += 1
			var s_bytes := 0.0
			for ti in font.get_texture_count(ci, sz):
				var img := font.get_texture_image(ci, sz, ti)
				if img != null:
					textures += 1
					s_bytes += float(img.get_data_size())
					var dk := "%dx%d f%d" % [img.get_width(), img.get_height(), img.get_format()]
					by_dim[dk] = int(by_dim.get(dk, 0)) + 1
			bytes += s_bytes
			c_bytes += s_bytes
			c_sizes.append("%d/%d:%.1f" % [sz.x, sz.y, _mb(s_bytes)])
		var coords: Dictionary = font.get_variation_coordinates(ci)
		by_cache.append("    cache %2d var %s  %.1f MB  [%s]" % [ci, str(coords), _mb(c_bytes), ", ".join(PackedStringArray(c_sizes))])
	var row := "  FONT %-8s %s: keševa %d, veličina %d, tekstura %d = %.1f MB  dimenzije %s" % [
		label, font.resource_path.get_file(), font.get_cache_count(), sizes, textures, _mb(bytes), str(by_dim)]
	print(row)
	_rows.append(row)
	for line in by_cache:
		print("  FONT" + line)
	_out["font_" + label] = {"caches": font.get_cache_count(), "sizes": sizes, "textures": textures, "mb": _mb(bytes)}


func _tex_census(label: String) -> void:
	var seen := {}
	var found := {}
	var vp_bytes := 0.0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(true):
			stack.append(c)
		if n is SubViewport and n != _svp:
			vp_bytes += float((n as SubViewport).size.x) * float((n as SubViewport).size.y) * 4.0
		var owner := "%s:%s" % [n.get_class(), (n.get_script() as Script).resource_path.get_file() if n.get_script() != null else n.name]
		for p in n.get_property_list():
			if int(p.usage) & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE | PROPERTY_USAGE_EDITOR) == 0:
				continue
			var t := int(p.type)
			if t == TYPE_OBJECT or t == TYPE_ARRAY or t == TYPE_DICTIONARY:
				_collect(n.get(p.name), owner, seen, found, 0)
	for path in STATIC_CACHES:
		var s: Script = load(path)
		if s == null:
			continue
		for var_name in STATIC_CACHES[path]:
			_collect(s.get(var_name), "static %s.%s" % [path.get_file().get_basename(), var_name], seen, found, 0)
	# Teksture iz fajlova koje drži bilo ko (preload konstante, PackedScene, lokalne reference):
	# svaki fajl iz res://assets koji je trenutno u kešu ResourceLoadera.
	var cached := 0
	for path in _asset_paths("res://assets"):
		if not ResourceLoader.has_cached(path):
			continue
		var res: Resource = ResourceLoader.get_cached_ref(path)
		if res is Texture2D:
			var before := found.size()
			_collect(res, "keš " + path.get_base_dir(), seen, found, 0)
			cached += found.size() - before
		elif res is FontFile:
			_font_census(label, res as FontFile)
	var groups := {}
	var total := 0.0
	for rid in found:
		var e: Dictionary = found[rid]
		total += float(e.bytes)
		var key: String = e.name
		if key.begins_with("res://"):
			key = key.get_base_dir()
		var g: Dictionary = groups.get(key, {"bytes": 0.0, "count": 0, "max": "", "max_b": 0.0})
		g.bytes += float(e.bytes)
		g.count += 1
		if float(e.bytes) > float(g.max_b):
			g.max_b = float(e.bytes)
			g.max = "%s %dx%d" % [String(e.name).get_file(), int(e.w), int(e.h)]
		groups[key] = g
	var keys := groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return float(groups[a].bytes) > float(groups[b].bytes))
	var head := "TEX %-8s nađeno %d tekstura = %.1f MB (+ SubViewporti %.1f MB) od %.1f MB koje javlja renderer" % [
		label, found.size(), _mb(total), _mb(vp_bytes), _mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))]
	print(head)
	_rows.append(head)
	var top: Array = []
	for i in mini(14, keys.size()):
		var g: Dictionary = groups[keys[i]]
		var line := "  TEX %-8s %6.1f MB  %3d ×  %-58s najveća %s" % [label, _mb(g.bytes), g.count, String(keys[i]).right(58), g.max]
		print(line)
		_rows.append(line)
		top.append({"group": keys[i], "mb": _mb(g.bytes), "count": g.count, "max": g.max})
	_out["tex_" + label] = {"found_mb": _mb(total), "viewports_mb": _mb(vp_bytes), "top": top}


func _page(hub: Node, index: int) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _arena_ctrl(hub: Node) -> Node:
	var arena := _page(hub, MetaHubPages.ARENA)
	if arena == null:
		return null
	if arena.has_method("_on_bag_clicked"):
		return arena
	for n in arena.find_children("*", "", true, false):
		if n.has_method("_on_bag_clicked"):
			return n
	return null


func _hub_settled(hub: Node) -> bool:
	var loaded: Array = hub.get("_pages_loaded")
	var settings: Variant = hub.get("_settings")
	return loaded.count(false) == 0 and settings != null and not bool(settings.call("is_building"))


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 420)
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	await _frames(2)
	_mem("prazno")

	# boot: hub kao glavna scena igre.
	var t_hub := Time.get_ticks_msec()
	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub)
	await process_frame
	await process_frame
	var t_first := Time.get_ticks_msec()
	await _sample("boot", SETTLE_CAP_S, Callable(), func() -> bool: return _hub_settled(hub))
	var t_settled := Time.get_ticks_msec()
	var boot_row := "BOOT engine + autoloadi %5d ms  |  hub do prvog frejma %5d ms (od starta %5d ms)  |  do smirenog Homea %5d ms (od starta %5d ms)%s" % [
		_t_script_ms, t_first - t_hub, t_first, t_settled - t_hub, t_settled,
		"" if _hub_settled(hub) else "  — NIJE SMIREN za %d s" % int(SETTLE_CAP_S)]
	print(boot_row)
	_rows.append(boot_row)
	_out["boot"] = {"engine_ms": _t_script_ms, "hub_first_ms": t_first - t_hub, "hub_settled_ms": t_settled - t_hub,
		"from_start_first_ms": t_first, "from_start_settled_ms": t_settled}

	await _sample("home", 6.0)
	_shot("home")
	_mem("home")
	if OS.get_environment("MM_STOP") == "home":
		hub.queue_free()
		await _frames(2)
		CampSmokeUtil.restore_save(self, _backup)
		quit(0)
		return

	# run: igra mijenja scenu (hub se oslobađa).
	hub.queue_free()
	await _frames(3)
	_gs.set("active_season_id", "country_bloom")
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(30)
	run.set("_next_bush_at", 1.0)
	var player: Node = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	var rs := {"next": 0.0, "dir": 1}
	await _sample("run", 12.0, func(t: float) -> void:
		if t >= rs["next"]:
			rs["next"] = t + 0.7
			var lane := int(player.get("lane_index")) + int(rs["dir"])
			if lane < 0 or lane > 2:
				rs["dir"] = -int(rs["dir"])
				lane = int(player.get("lane_index")) + int(rs["dir"])
			player.set("lane_index", lane)
			player.call("_apply_lane", true))
	_shot("run")
	_mem("run")

	# arena: nazad na hub (kao poslije runa), stranica Arena.
	run.queue_free()
	await _frames(3)
	_gs.set("meta_hub_pending_page", MetaHubPages.ARENA)
	var hub2 := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub2)
	await _frames(2)
	await _sample("arena_in", 8.0, Callable(), func() -> bool: return _arena_ctrl(hub2) != null and _hub_settled(hub2))
	var ctrl := _arena_ctrl(hub2)
	await _sample("arena", 3.0)
	if ctrl != null:
		var ps := {"next": 0.0}
		await _sample("arena_pour", 4.0, func(t: float) -> void:
			if t >= ps["next"]:
				ps["next"] = t + 0.5
				ctrl.call("_on_bag_clicked"))
	_shot("arena")
	_mem("arena")

	print("---- STARTUP / MEMORY SUMMARY ----")
	for r in _rows:
		print(r)
	var out_path := OS.get_environment("MM_OUT")
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_out, "  "))
			f.close()
	hub2.queue_free()
	await _frames(2)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)
