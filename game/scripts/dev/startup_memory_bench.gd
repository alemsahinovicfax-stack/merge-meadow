extends SceneTree

## Dev (paket i performanse, build 23 → 24): vrijeme pokretanja do Homea, memorija i najgori frejmovi
## na Homeu, u runu i u Areni. Pravi hub i run u SubViewportu 1080 × 1920 (kao perf_suite_bench),
## vsync isključen. Izvještaj: docs/06-production/build-23/paket-i-performanse.md.
##
## Faze (svaka: prosjek, p95, najgori frejm, frejmova > 33 ms i > 100 ms; pa memorija na kraju):
##   boot      — od kreiranja huba do „smirenog" Homea (sve stranice + Settings izgrađeni)
##   home      — Home u mirovanju 6 s
##   run       — run (country_bloom) 12 s, promjena staze svakih 0,7 s; hub se oslobodi PRIJE runa
##               (igra ga oslobađa tek poslije instanciranja runa — vrh prelaza mjeri hub_run_transition_bench)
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
## Popis sam privremeno zauzme ~26 MB static memorije: vrh čitati iz prolaza BEZ MM_TEX (katalog #133).
## MM_PHONE=1440x3200: pravi ekran telefona (oversampling fonta); MM_JOURNAL=1: faza „journal" poslije
## Homea; MM_LOW_RAM=1/0: LowRamMode (D4, grana claude/opt-mem-decisions) uključen / isključen;
## MM_GLYPH_TRIM=0: bez brisanja glyph keša na 1,0 (A/B za katalog #142); MM_IDLE=11: Home i Arena još toliko
## sekundi mirno prije mjerenja (ustaljeno stanje — brisanje ide svakih 10 s, prvi frejm huba traje ~10 s).
## MM_LOOT=4: poslije runa loot ekran toliko sekundi (faza „loot"), pa povratak na hub: red HUBBUILD (add_child
## huba + prvih 11 frejmova, faza „hub_in11") i red PREWARM; MM_GLYPH_PREWARM=0: bez predgrijavanja glifova
## huba na lootu (A/B za katalog #195).
## MM_ATTRIB=1: uz svaki MEM keš fonta po oversamplingu i unosi nastali od prethodne faze (FONTKEŠ, FONTNOVO);
## poslije Arene redom oslobodi keš fonta (pa hub sve ponovo nacrta: FONTMRTAV = unosi koje hub ne crta),
## sakrivene stranice huba, statičke keševe i scene koje drži SceneRouter i ispiše static / teksture poslije
## svakog koraka (red ATTRIB) — šta drži memoriju Arene. Destruktivno: samo za mjerenje, bench tada završava.
## Najgori frejmovi: uz svaki koliko je čvorova i MB tekstura nastalo u tom frejmu i vrijeme
## skripti (TIME_PROCESS) — razlikuje instanciranje, pravljenje tekstura i zastoj van skripti.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const LOOT_SCENE := "res://scenes/ui/loot_screen.tscn"
const SETTLE_CAP_S := 20.0
const WORST_N := 4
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
	_atlas_row(label)
	_glyph_row(label)
	if OS.get_environment("MM_ATTRIB") == "1":
		_font_phase(label)
	if OS.get_environment("MM_TEX") == "1":
		_tex_census(label)


## Pip atlasi: gotovi, crtani na glavnom threadu (posao na niti je prekoračio ATLAS_WAIT_MSEC) i napušteni
## poslovi na niti — završen napušten posao drži svoju sliku (raster) dok ga niko ne sačeka.
func _atlas_row(label: String) -> void:
	var pip: Variant = load("res://scripts/visual/ui_pip.gd")
	var abandoned: Array = pip._abandoned_tasks
	var done := 0
	for t in abandoned:
		if WorkerThreadPool.is_task_completed(int(t)):
			done += 1
	var main_keys: Array = (pip._main_raster as Dictionary).keys()
	var row := "ATLAS %-8s atlasi %s  na glavnom %s  napušteno %d (završeno %d)  na niti %s" % [
		label, str((pip._atlas as Dictionary).keys()), str(main_keys), abandoned.size(), done,
		str((pip._jobs as Dictionary).keys())]
	print(row)
	_rows.append(row)


## Glyph keš Nunita na oversamplingu 1,0 (raspored teksta): unosa i jedinstvenih slika (CPU). Na ekranu
## ≠ 1080 px se ne crta — GlyphCacheTrim ga briše svakih 10 s (katalog #142).
func _glyph_row(label: String) -> void:
	var f: FontFile = load("res://assets/fonts/nunito/Nunito-Variable.ttf")
	var entries := 0
	var images := 0
	var bytes := 0
	var seen := {}
	for ci in f.get_cache_count():
		for sz in f.get_size_cache_list(ci):
			entries += 1
			for ti in f.get_texture_count(ci, sz):
				var img := f.get_texture_image(ci, sz, ti)
				if img == null or seen.has(img.get_instance_id()):
					continue
				seen[img.get_instance_id()] = true
				images += 1
				bytes += img.get_data_size()
	var trim: Variant = load("res://scripts/visual/glyph_cache_trim.gd")
	# Unosi se broje po kešu svake varijacije (povezane varijacije dijele isti unos — zbir je veći od stvarnog);
	# slike su jedinstvene (instance_id).
	var row := "GLYPH %-8s keš 1,0: unosa (po varijacijama) %d, slika %d = %.1f MB  (brisanje %s, oversampling %.3f)" % [
		label, entries, images, _mb(bytes), "da" if bool(trim.enabled) and bool(trim.needed(float(trim.current_oversampling()))) else "ne",
		float(trim.current_oversampling())]
	print(row)
	_rows.append(row)


func _prewarm_row(label: String) -> void:
	var trim: Variant = load("res://scripts/visual/glyph_cache_trim.gd")
	var st: Dictionary = trim.prewarm_stats()
	var row := "PREWARM %-6s zapamćeno %d glifova (pamćenje ukupno %.1f ms), nacrtano %d u %d frejmova = %.1f ms (od toga brisanje ostataka %.1f ms)%s" % [
		label, int(trim.remembered_count()), float(trim.remember_ms), int(st["done"]), int(st["frames"]),
		float(st["ms"]), float(st["clear_ms"]), "" if bool(trim.prewarm_enabled) else "  (isključeno)"]
	print(row)
	_rows.append(row)


## Kratka tačka oko prelaza hub → run: static sada i vrh procesa (vrh raste samo kad ga nešto pređe).
func _trans(label: String) -> void:
	var row := "TRANS %-10s static %6.1f MB  vrh %6.1f MB  teksture %6.1f MB  čvorova %5d" % [
		label, _mb(OS.get_static_memory_usage()), _mb(OS.get_static_memory_peak_usage()),
		_mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
	print(row)
	_rows.append(row)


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
			# Resurs ili pomoćni objekt skripte (RefCounted kit, npr. UiArenaV2 instanca u varijabli).
			if v is Resource or (v as Object).get_script() != null:
				var id := (v as Object).get_instance_id()
				if seen.has(id):
					return
				seen[id] = true
				if v is Script:
					return
				for p in (v as Object).get_property_list():
					if int(p.usage) & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
						continue
					var t := int(p.type)
					if t == TYPE_OBJECT or t == TYPE_ARRAY or t == TYPE_DICTIONARY:
						_collect((v as Object).get(p.name), owner, seen, found, depth + 1)


var _statics_cache := {}


## putanja skripte → imena `static var` (samo skripte koje su već u kešu ResourceLoadera).
func _static_vars() -> Dictionary:
	if _statics_cache.is_empty():
		var re := RegEx.create_from_string("(?m)^static var (\\w+)")
		for path in _files_with_ext("res://scripts", "gd"):
			if path.begins_with("res://scripts/dev/"):
				continue
			var src := FileAccess.get_file_as_string(path)
			var names: Array[String] = []
			for m in re.search_all(src):
				names.append(m.get_string(1))
			if not names.is_empty():
				_statics_cache[path] = names
	var out := {}
	for path in _statics_cache:
		if ResourceLoader.has_cached(path):
			out[path] = _statics_cache[path]
	return out


func _files_with_ext(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == ext:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files_with_ext(dir.path_join(d), ext))
	return out


func _asset_paths(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["png", "svg", "webp", "jpg", "ttf", "otf"]:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_asset_paths(dir.path_join(d)))
	return out


## Glyph keš fonta: slike po (veličina, obrub) — CPU kopija + ista tekstura na GPU-u.
## Varijacije koje se razlikuju samo po razmaku (spacing_top/bottom/glyph iz UiStage.font) su u Godotu
## „linked": dijele glifove osnovne varijacije — zato se broji jedinstvena slika (instance_id), ne keš.
## Grupa = ista težina (variation coords) + embolden + transform + face.
func _font_census(label: String, font: FontFile) -> void:
	var bytes := 0.0
	var raw_bytes := 0.0
	var sizes := 0
	var textures := 0
	var by_dim := {}
	var seen_img := {}
	var groups := {}
	var by_cache: Array[String] = []
	for ci in font.get_cache_count():
		var coords: Dictionary = font.get_variation_coordinates(ci)
		var gkey := "%s e%.2f %s f%d" % [str(coords), font.get_embolden(ci), str(font.get_transform(ci)), font.get_face_index(ci)]
		var g: Dictionary = groups.get(gkey, {"caches": 0, "bytes": 0.0, "sizes": {}, "first": ci})
		g.caches = int(g.caches) + 1
		var c_bytes := 0.0
		var c_sizes: Array[String] = []
		for sz in font.get_size_cache_list(ci):
			var s_bytes := 0.0
			var s_tex := 0
			for ti in font.get_texture_count(ci, sz):
				var img := font.get_texture_image(ci, sz, ti)
				if img == null:
					continue
				raw_bytes += float(img.get_data_size())
				var iid := img.get_instance_id()
				if seen_img.has(iid):
					continue
				seen_img[iid] = true
				textures += 1
				s_tex += 1
				s_bytes += float(img.get_data_size())
				var dk := "%dx%d f%d" % [img.get_width(), img.get_height(), img.get_format()]
				by_dim[dk] = int(by_dim.get(dk, 0)) + 1
			if s_tex > 0:
				sizes += 1
				(g.sizes as Dictionary)[sz.x] = true
			bytes += s_bytes
			c_bytes += s_bytes
			if s_tex > 0:
				c_sizes.append("%d/%d:%d×=%.2f" % [sz.x, sz.y, s_tex, _mb(s_bytes)])
		g.bytes = float(g.bytes) + c_bytes
		groups[gkey] = g
		if c_bytes > 0.0:
			by_cache.append("    cache %2d var %s  %.2f MB  [%s]" % [ci, str(coords), _mb(c_bytes), ", ".join(PackedStringArray(c_sizes))])
	var row := "  FONT %-8s %s: keševa %d (težina/grupa %d), veličina s glifovima %d, jedinstvenih tekstura %d = %.1f MB CPU (+ isto na GPU)  [bez dedupa %.1f MB]  dimenzije %s" % [
		label, font.resource_path.get_file(), font.get_cache_count(), groups.size(), sizes, textures, _mb(bytes), _mb(raw_bytes), str(by_dim)]
	print(row)
	_rows.append(row)
	var gk := groups.keys()
	gk.sort_custom(func(a: String, b: String) -> bool: return float(groups[a].bytes) > float(groups[b].bytes))
	var group_out: Array = []
	for k in gk:
		var g: Dictionary = groups[k]
		var szs: Array = (g.sizes as Dictionary).keys()
		szs.sort()
		var gl := "  FONTG %-8s %-40s keševa %2d  veličina %2d  %.2f MB  px %s" % [label, String(k).left(40), int(g.caches), szs.size(), _mb(float(g.bytes)), str(szs)]
		print(gl)
		_rows.append(gl)
		group_out.append({"key": k, "caches": g.caches, "sizes": szs, "mb": _mb(float(g.bytes))})
	if OS.get_environment("MM_FONT_DETAIL") == "1":
		for line in by_cache:
			print("  FONT" + line)
	_out["font_" + label] = {"caches": font.get_cache_count(), "groups": groups.size(), "sizes": sizes, "textures": textures,
		"mb": _mb(bytes), "raw_mb": _mb(raw_bytes), "dims": by_dim, "by_group": group_out}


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
		for m in n.get_meta_list():
			_collect(n.get_meta(m), owner + " meta", seen, found, 0)
	# Statički kešovi: svaka `static var` iz već učitanih skripti (izvor .gd se čita samo u editoru —
	# bench nije u exportu, scripts/dev/* je isključen u AAB presetu).
	var statics := _static_vars()
	for path in statics:
		var s: Script = ResourceLoader.get_cached_ref(path) as Script
		if s == null:
			continue
		for var_name in statics[path]:
			_collect(s.get(var_name), "static %s.%s" % [String(path).get_file().get_basename(), var_name], seen, found, 0)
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
	_rs_census(label, found)


## Tačan popis iz renderera: svaka tekstura (RID, dimenzije, format, bajtovi, putanja). Bez putanje →
## vlasnik iz popisa čvorova (`found`, po RID-u), inače format + dimenzije (LA8 = glyph keš fonta).
func _rs_census(label: String, found: Dictionary) -> void:
	# Godot 4.7 ne izlaže texture_debug_usage GDScriptu (samo C++ / debugger) — tada se preskače.
	if not ClassDB.class_has_method("RenderingServer", "texture_debug_usage"):
		return
	var info: Array = RenderingServer.call("texture_debug_usage")
	var groups := {}
	var total := 0.0
	for d in info:
		var bytes := float(d.get("bytes", 0))
		total += bytes
		var path := String(d.get("path", ""))
		var key := ""
		if not path.is_empty():
			key = path.get_base_dir() if path.begins_with("res://assets") else path
		else:
			var rid: RID = d.get("texture", RID())
			if found.has(rid):
				var n := String(found[rid].name)
				key = n.get_base_dir() if n.begins_with("res://") else n
			elif int(d.get("format", -1)) == Image.FORMAT_LA8:
				key = "(glyph keš fonta, LA8)"
			else:
				key = "(bez putanje) f%d %dx%d" % [int(d.get("format", -1)), int(d.get("width", 0)), int(d.get("height", 0))]
		var g: Dictionary = groups.get(key, {"bytes": 0.0, "count": 0, "max": "", "max_b": 0.0})
		g.bytes = float(g.bytes) + bytes
		g.count = int(g.count) + 1
		if bytes > float(g.max_b):
			g.max_b = bytes
			g.max = "%s %dx%d f%d" % [path.get_file(), int(d.get("width", 0)), int(d.get("height", 0)), int(d.get("format", -1))]
		groups[key] = g
	var keys := groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return float(groups[a].bytes) > float(groups[b].bytes))
	var head := "RSTEX %-8s %d tekstura = %.1f MB (monitor %.1f MB)" % [label, info.size(), _mb(total),
		_mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))]
	print(head)
	_rows.append(head)
	var top: Array = []
	for i in mini(24, keys.size()):
		var g: Dictionary = groups[keys[i]]
		var line := "  RSTEX %-8s %6.2f MB  %3d ×  %-60s najveća %s" % [label, _mb(float(g.bytes)), int(g.count), String(keys[i]).right(60), g.max]
		print(line)
		_rows.append(line)
		top.append({"group": keys[i], "mb": _mb(float(g.bytes)), "count": g.count, "max": g.max})
	_out["rstex_" + label] = {"total_mb": _mb(total), "count": info.size(), "top": top}


var _attrib_last := {}
var _fe_seen := {}


## MM_ATTRIB=1 uz svaki MEM: keš fonta po oversamplingu i unosi koji su nastali od prethodne faze.
func _font_phase(label: String) -> void:
	var ent := _font_entries()
	_font_entries_row(label, ent)
	var fresh: Array = []
	for k: String in ent:
		if not _fe_seen.has(k):
			fresh.append([k, ent[k][0], ent[k][1]])
		_fe_seen[k] = true
	fresh.sort_custom(func(a: Array, b: Array) -> bool: return float(a[2]) > float(b[2]))
	var b := 0.0
	for f in fresh:
		b += float(f[2])
	print("FONTNOVO %-8s %d unosa %.1f MB" % [label, fresh.size(), _mb(b)])
	for f in fresh.slice(0, 25):
		print("  FONTNOVO %-8s %-40s glifova %4d  %.2f MB" % [label, f[0], f[1], _mb(f[2])])


func _attrib_row(step: String) -> void:
	var st := _mb(OS.get_static_memory_usage())
	var tx := _mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var row := "ATTRIB %-14s static %6.1f MB" % [step, st]
	if not _attrib_last.is_empty():
		row += " (%+5.1f)" % (st - float(_attrib_last["st"]))
	row += "  teksture %6.1f MB" % tx
	if not _attrib_last.is_empty():
		row += " (%+5.1f)" % (tx - float(_attrib_last["tx"]))
	row += "  čvorova %5d" % nodes
	_attrib_last = {"st": st, "tx": tx}
	print(row)
	_rows.append(row)


func _redraw_all(n: Node) -> void:
	n.propagate_notification(Control.NOTIFICATION_THEME_CHANGED)
	for c in n.find_children("*", "CanvasItem", true, false):
		(c as CanvasItem).queue_redraw()


func _clear_static(path: String, names: Array) -> void:
	var sc := load(path) as GDScript
	if sc == null:
		return
	for nm in names:
		var v: Variant = sc.get(nm)
		if v is Dictionary:
			(v as Dictionary).clear()
		elif v is Array:
			(v as Array).clear()


## Unosi keša fonta (i iz kog se crta, s oversamplingom): ključ grupa|px|oversampling → [glifova, bajtova].
## Keš iz kog se crta je na RID-ovima FontVariationa (UiStage.font, teme kontrola; UiChrome.heavy_font i
## UiCamp.tight_font su zadani font teme s embolden), a TextServer.font_get_size_cache_info ga daje s
## viewport_oversampling. Povezane varijacije iste težine dijele unose, pa se broji jedna po težini / emboldenu.
## textures_size broji 4 bajta po pikselu; LA8 slika u static memoriji je pola toga (katalog #207).
func _font_entries() -> Dictionary:
	var groups := {}
	var base := load("res://assets/fonts/nunito/Nunito-Variable.ttf") as FontFile
	groups["base"] = base.get_rids()
	var stage := load("res://scripts/visual/ui_stage.gd") as GDScript
	var cands: Array = []
	var sf: Variant = stage.get("_fonts")
	if sf is Dictionary:
		cands.append_array((sf as Dictionary).values())
	for c in root.find_children("*", "Control", true, false):
		var f := (c as Control).get_theme_font("font")
		if f is FontVariation:
			cands.append(f)
	for f in cands:
		var fv := f as FontVariation
		if fv == null:
			continue
		var g := "w%s|e%.2f" % [str(fv.variation_opentype.values()), fv.variation_embolden]
		if not groups.has(g):
			groups[g] = fv.get_rids()
	var out := {}
	var ts := TextServerManager.get_primary_interface()
	for g: String in groups:
		var rids: Array = groups[g]
		if rids.is_empty():
			continue
		for e: Dictionary in ts.font_get_size_cache_info(rids[0]):
			var key := "%s|%s|%.3f" % [g, str(e.get("size_px", Vector2i.ZERO)), float(e.get("viewport_oversampling", 1.0))]
			out[key] = [int(e.get("glyphs", 0)), float(e.get("textures_size", 0))]
	return out


func _font_entries_row(step: String, ent: Dictionary, other: Dictionary = {}) -> void:
	var total := 0.0
	var by_os := {}
	for k: String in ent:
		var b: float = ent[k][1]
		total += b
		var os := k.get_slice("|", 3)
		by_os[os] = float(by_os.get(os, 0.0)) + b
	var parts: Array[String] = []
	for os in by_os:
		parts.append("os %s %.1f MB" % [os, _mb(by_os[os])])
	print("FONTKEŠ %-10s unosa %d  %.1f MB  [%s]" % [step, ent.size(), _mb(total), ", ".join(parts)])
	if other.is_empty():
		return
	# Unosi kojih nema u `other` (hub ih ne crta) — po veličini.
	var gone: Array = []
	for k: String in ent:
		if not other.has(k):
			gone.append([k, ent[k][0], ent[k][1]])
	gone.sort_custom(func(a: Array, b: Array) -> bool: return float(a[2]) > float(b[2]))
	var gone_b := 0.0
	for g in gone:
		gone_b += float(g[2])
	print("FONTKEŠ ne crta hub: %d unosa %.1f MB" % [gone.size(), _mb(gone_b)])
	for g in gone:
		print("  FONTMRTAV %-40s glifova %4d  %.2f MB" % [g[0], g[1], _mb(g[2])])
	var less: Array = []
	for k: String in ent:
		if other.has(k) and float(other[k][1]) < float(ent[k][1]):
			less.append("%s %.2f→%.2f MB (glifova %d→%d)" % [k, _mb(ent[k][1]), _mb(other[k][1]), ent[k][0], other[k][0]])
	for l in less:
		print("  FONTMANJE %s" % l)


## MM_ATTRIB=1: šta drži static memoriju Arene (redom, svaki korak oslobađa još nešto).
func _attrib(hub: Node) -> void:
	var trim_script := load("res://scripts/visual/glyph_cache_trim.gd")
	var fonts: Array = trim_script.call("fonts")
	_attrib_last = {}
	_attrib_row("arena")
	var ent_arena := _font_entries()
	_font_entries_row("arena", ent_arena)
	# 1) Cijeli keš fonta (i iz kog se crta): mjereno u istom frejmu, prije ponovnog crtanja.
	for f in fonts:
		var ff := f as FontFile
		for ci in ff.get_cache_count():
			ff.clear_size_cache(ci)
	_attrib_row("font_sve")
	# 2) Hub ponovo nacrta sav svoj tekst (sve stranice), pa se keš na 1,0 obriše kao u igri: ostaje ono što hub
	#    stvarno crta. Razlika prema „arena" = glifovi koje hub ne treba (run, loot, prolazni tekst).
	_redraw_all(hub)
	await _frames(20)
	for f in fonts:
		trim_script.call("trim_font", f)
	await _frames(2)
	_attrib_row("font_hub")
	var ent_hub := _font_entries()
	_font_entries_row("hub", ent_hub)
	_font_entries_row("arena-hub", ent_arena, ent_hub)
	# 3) Sakrivene stranice huba (sve osim Arene).
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	for c in host.get_children():
		if c.name != "Page_%d" % MetaHubPages.ARENA:
			c.queue_free()
	await _frames(3)
	_attrib_row("stranice")
	# 4) Statički keševi tekstura.
	_clear_static("res://scripts/visual/ui_pip.gd", ["_atlas"])
	await _frames(2)
	_attrib_row("pip_atlasi")
	_clear_static("res://scripts/camp/arena_chip_bake.gd", ["_cache"])
	await _frames(2)
	_attrib_row("chip_bake")
	_clear_static("res://scripts/camp/muncher_rig.gd", ["_atlas"])
	await _frames(2)
	_attrib_row("muncher")
	# 5) Scene koje drži SceneRouter (run, loot…).
	var router := root.get_node_or_null("SceneRouter")
	if router != null:
		var kept: Variant = router.get("_kept")
		if kept is Dictionary:
			(kept as Dictionary).clear()
	await _frames(2)
	_attrib_row("router")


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
	# MM_PHONE=1440x3200: ekran telefona u pikselima. Igra (canvas_items, širina 1080) se na njemu
	# vidi kao 1080 × (1080 · visina / širina) logičkih px, rastegnuto na fizičke — kao korijenski
	# prozor na telefonu. Glifovi se crtaju u fizičkoj veličini (oversampling = širina / 1080).
	var phone := OS.get_environment("MM_PHONE")
	if phone.contains("x"):
		var pw := int(phone.get_slice("x", 0))
		var ph := int(phone.get_slice("x", 1))
		var logical := Vector2i(1080, roundi(1080.0 * float(ph) / float(pw)))
		_svp.size = Vector2i(pw, ph)
		_svp.size_2d_override = logical
		_svp.size_2d_override_stretch = true
		_out["phone"] = {"w": pw, "h": ph, "logical_h": logical.y}
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	# GlyphCacheTrim (katalog #142): tekst se crta u ovom SubViewportu; MM_GLYPH_TRIM=0 = bez brisanja (A/B).
	var trim: Variant = load("res://scripts/visual/glyph_cache_trim.gd")
	trim.target = _svp
	trim.enabled = OS.get_environment("MM_GLYPH_TRIM") != "0"
	trim.prewarm_enabled = OS.get_environment("MM_GLYPH_PREWARM") != "0"
	await _frames(2)
	if _out.has("phone"):
		var os_note := ""
		if ClassDB.class_has_method("Viewport", "get_oversampling"):
			os_note = "  oversampling %.3f" % float(_svp.call("get_oversampling"))
		var pr := "PHONE %dx%d  logički 1080x%d%s" % [_svp.size.x, _svp.size.y, _svp.size_2d_override.y, os_note]
		print(pr)
		_rows.append(pr)
	_mem("prazno")

	# boot: hub kao glavna scena igre.
	var t_hub := Time.get_ticks_msec()
	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub)
	await process_frame
	await process_frame
	var t_first := Time.get_ticks_msec()
	# Koja stranica je kad izgrađena i koliko je tada bilo tekstura / static memorije (grubo:
	# rast između dva događaja ide na stranicu + lijeni posao koji je tada stigao, npr. atlas).
	var seen_pages := {}
	var track := func(_t: float) -> void:
		var loaded: Array = hub.get("_pages_loaded")
		for i in loaded.size():
			if bool(loaded[i]) and not seen_pages.has(i):
				seen_pages[i] = true
				var lr := "LOAD stranica %d (%s) u %5d ms od huba  teksture %6.1f MB  static %6.1f MB  čvorova %5d" % [
					i, MetaHubPages.PAGE_LABELS[i], Time.get_ticks_msec() - t_hub,
					_mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), _mb(OS.get_static_memory_usage()),
					int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
				print(lr)
				_rows.append(lr)
		var st: Variant = hub.get("_settings")
		if st != null and not seen_pages.has("settings") and not bool(st.call("is_building")):
			seen_pages["settings"] = true
			var sr := "LOAD Settings gotov u %5d ms od huba  teksture %6.1f MB  static %6.1f MB" % [
				Time.get_ticks_msec() - t_hub, _mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
				_mb(OS.get_static_memory_usage())]
			print(sr)
			_rows.append(sr)
	await _sample("boot", SETTLE_CAP_S, track, func() -> bool: return _hub_settled(hub))
	var t_settled := Time.get_ticks_msec()
	var boot_row := "BOOT engine + autoloadi %5d ms  |  hub do prvog frejma %5d ms (od starta %5d ms)  |  do smirenog Homea %5d ms (od starta %5d ms)%s" % [
		_t_script_ms, t_first - t_hub, t_first, t_settled - t_hub, t_settled,
		"" if _hub_settled(hub) else "  — NIJE SMIREN za %d s" % int(SETTLE_CAP_S)]
	print(boot_row)
	_rows.append(boot_row)
	_out["boot"] = {"engine_ms": _t_script_ms, "hub_first_ms": t_first - t_hub, "hub_settled_ms": t_settled - t_hub,
		"from_start_first_ms": t_first, "from_start_settled_ms": t_settled}

	await _sample("home", 6.0)
	var idle := float(OS.get_environment("MM_IDLE"))
	if idle > 0.0:
		await _sample("home_idle", idle)
	_shot("home")
	_mem("home")
	# MM_JOURNAL=1: swipe na Journal (susjed Shopa) i 6 s tamo — u „malom RAM" načinu (D4 / D1) se tu
	# crtaju atlasi Shop pregleda; najgori frejmovi pokazuju gdje je otišao njihov upload.
	if OS.get_environment("MM_JOURNAL") == "1":
		hub.call("go_to_page", MetaHubPages.COLLECTION, false)
		await _sample("journal", 6.0)
		_mem("journal")
		hub.call("go_to_page", MetaHubPages.MAIN, false)
		await _frames(30)
	if OS.get_environment("MM_STOP") == "home":
		hub.queue_free()
		await _frames(2)
		CampSmokeUtil.restore_save(self, _backup)
		quit(0)
		return

	# run: igra mijenja scenu (hub se oslobađa).
	hub.queue_free()
	await _frames(3)
	_trans("hub_freed")
	_gs.set("active_season_id", "country_bloom")
	_gs.call("begin_campaign_run")
	_trans("begin_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	_trans("run_inst")
	_svp.add_child(run)
	_trans("run_ready")
	for i in 30:
		await process_frame
		if i < 4 or i == 29:
			_trans("run_f%d" % (i + 1))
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
	var loot_s := float(OS.get_environment("MM_LOOT"))
	if loot_s > 0.0:
		# loot: kraj runa kao u igri, loot ekran loot_s sekundi (predgrijavanje glifova huba, katalog #195).
		_gs.call("finish_run", {"clover": 2}, 2, true, 10.0)
		var t_loot := Time.get_ticks_usec()
		var loot := (load(LOOT_SCENE) as PackedScene).instantiate()
		_svp.add_child(loot)
		var lr := "LOOTBUILD instanciranje + _ready %.1f ms" % (float(Time.get_ticks_usec() - t_loot) / 1000.0)
		print(lr)
		_rows.append(lr)
		await _sample("loot", loot_s)
		_mem("loot")
		_prewarm_row("loot")
		_svp.remove_child(loot)
		loot.queue_free()
	_gs.set("meta_hub_pending_page", MetaHubPages.ARENA)
	var t_hub2 := Time.get_ticks_usec()
	var hub2 := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub2)
	var add_ms := float(Time.get_ticks_usec() - t_hub2) / 1000.0
	if loot_s > 0.0:
		var hc := {"n": 0}
		var first_s := await _sample("hub_in11", 30.0, func(_t: float) -> void: hc["n"] = int(hc["n"]) + 1,
			func() -> bool: return int(hc["n"]) >= 11)
		var hb := "HUBBUILD add_child %.1f ms + 11 frejmova %.1f ms = %.1f ms" % [add_ms, first_s * 1000.0, add_ms + first_s * 1000.0]
		print(hb)
		_rows.append(hb)
	else:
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
	if idle > 0.0:
		await _sample("arena_idle", idle)
	_shot("arena")
	_mem("arena")
	if loot_s > 0.0:
		_prewarm_row("arena")
	if OS.get_environment("MM_ATTRIB") == "1":
		await _attrib(hub2)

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
