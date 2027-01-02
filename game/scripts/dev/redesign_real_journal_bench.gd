extends SceneTree

## Dev (U4 · Journal redizajn, 2026-12-29): A/B starog i novog Journala. Ne ulazi u igru. Mjeri isto
## kao shop_shell_bench.gd (U0a): SubViewport, vsync off, GPU i CPU rendera viewporta, main = od
## nastavka u process_frame do frame_pre_draw.
##
## MM_MODE=panel (zadano) — Journal u SubViewportu (meta_hub_embedded), varijante se smjenjuju u
## svakom ponavljanju (A B, B A, …):
##   build    gradnja kao u hubu: novi hub_prewarm_step po frejmu; stari prewarm() pa njegov tik
##   enter    refresh_for_meta_hub (+ hub_page_entered): poziv, main prvog frejma, najgori u 0,5 s
##   journal_page  stranica Albuma miruje 3 s (budžet plana § 6.7: 4,50 ms GPU / 0,16 ms main)
##   scroll   skrol prvog vidljivog ScrollContainera kao perf_suite_bench journal_scroll (5 s)
##   samo novi: page_turn (okret svakih 0,9 s; budžet 5,06–5,20 ms GPU), blooms (skrol indeksa 48
##   pločica, 5 s),
##   tabs (Album → Seasons → Blooms svakih 0,3 s)
## Env: MM_JOURNAL_VARIANTS=old=res://_ab_tmp/old_journal.tscn,new=res://scenes/ui/collection_journal.tscn
##      MM_REPS=3 · MM_SIZE=1080x2400 · MM_OUT=putanja.csv · MM_RM=1 (i Reduce motion)
##
## MM_MODE=hub — pravi hub (glavna scena): Home, čekaj da priprema Journala završi, pa tab Journal
## (go_to_page animirano, kao tap na tab): main prvog frejma i najgori frejm u 1,2 s = trzaj ulaska.
## Prvo crtanje novog Journala ide ispod pokrova huba (pravilo 14), pa ulazak ne smije platiti
## 255–363 ms (krug 5c). Varijanta je ono što je na putanji stranice; MM_LABEL je imenuje u CSV-u.
##   MM_DETAIL=1 prvi tap na detalj poslije ulaska; MM_WARM_TAP=1 topli tapovi na nov cvijet, naizmjenično
##   poslije brisanja keša na 1,0 (#142) i bez (U4-c; MM_WARM_N, MM_WARM_PARTS, MM_WARM_DUMP);
##   MM_WARM_PAGE=1 topli tap kao igrač (stranica po stranica, sve sezone igrive), MM_ART_AB=1 + MM_ART_PHASE
##   A/B slika unaprijed u istom procesu, MM_ART_WAIT=1 cijeli proces kao prije U4-c (U4-c (2), katalog #446).
##
## Pokretanje BEZ --headless (GPU vrijeme), prozor van ekrana, bez zvuka, APPDATA na kopiji:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/redesign_real_journal_bench.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const DEFAULT_SCENE := "res://scenes/ui/collection_journal.tscn"
const FIELDS := ["gpu", "cpu", "main", "main_p99", "main_max", "draw", "nodes", "frames", "ready_ms", "main_avg", "step_max",
	"wall_ms", "call_ms", "main_first", "over33", "prep_ms"]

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
## Cvijet za detalj (MM_DETAIL): prvi ★3 iz _setup_state.
var _detail_id := ""
## MM_WARM_TAP: otkriveni cvjetovi redom (svaki tap drugi).
var _warm_ids: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_go")


func _env_f(name: String, def: float) -> float:
	var v := OS.get_environment(name)
	return float(v) if v.is_valid_float() else def


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _setup_state() -> void:
	_gs = root.get_node("GameState")
	if OS.get_environment("MM_GLYPH_TRIM") == "0":
		# A/B: bez brisanja glyph keša huba (katalog #142) — da li detalj plaća glifove na svakom otvaranju.
		var trim: Variant = load("res://scripts/visual/glyph_cache_trim.gd")
		trim.enabled = false
	# U4-c A/B u istom procesu: prva stranica Albuma je A (MM_ART_PHASE=0) ili B (1) — zastavica prije huba,
	# jer red slika prve stranice nastaje pri ulasku.
	if OS.get_environment("MM_ART_AB") == "1":
		FlowerAssets.wait_for_art = OS.get_environment("MM_ART_PHASE") != "1"
	elif OS.get_environment("MM_ART_WAIT") == "1":
		FlowerAssets.wait_for_art = true
	# MM_WARM_PAGE: sve sezone igrive (kao igrač koji ih je otključao) — kartica pokaže svoj tier i otvori detalj;
	# kartice sezone koja se ne igra su zaključane siluete T3 (bez detalja), pa takav tap ne postoji u igri.
	if OS.get_environment("MM_WARM_PAGE") == "1":
		var sd: Object = _gs.get("seasons_domain")
		var unlocked: Array[String] = sd.get("unlocked")
		var paid: Array[String] = sd.get("owned_paid")
		for def: SeasonDef in SeasonCatalog.all_defs():
			if def.is_free():
				if not unlocked.has(def.id):
					unlocked.append(def.id)
			elif not paid.has(def.id):
				paid.append(def.id)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 12500)
	_gs.set("reduce_motion", false)
	# Stanje igrača koji je igrao: dvije sezone s cvijećem, dvije nagrade, NEW u drugoj sezoni.
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var pages: Array = uj.call("book_pages", _gs.call("get_collection_journal_entries"))
	var seen := {}
	var kept := {}
	var pending := {}
	# MM_WARM_TAP: sve sezone otkrivene — svaki topli tap otvara drugi cvijet (novi tekst za raspored).
	var all_seen := OS.get_environment("MM_WARM_TAP") == "1" or OS.get_environment("MM_WARM_PAGE") == "1"
	var n_pages := pages.size() if all_seen else mini(2, pages.size())
	for pi in n_pages:
		var entries: Array = pages[pi]["entries"]
		for i in entries.size():
			var t := str(entries[i]["type_id"])
			seen[t] = true
			_warm_ids.append(t)
			if i < 2:
				kept[t] = 3
				if _detail_id.is_empty():
					_detail_id = t
			elif i < 4:
				kept[t] = 2
			if pi == 1 and i == 0:
				pending[t] = 1
	_gs.set("discovered_blooms", seen)
	_gs.set("collection_kept_tiers", kept)
	_gs.set("collection_journal_pending", pending)
	_gs.set("journal_t3_claimed", {})


func _go() -> void:
	var backup := CampSmokeUtil.backup_save()
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_reps = maxi(1, int(_env_f("MM_REPS", 3.0)))
	var sz := OS.get_environment("MM_SIZE")
	if sz.contains("x"):
		_size = Vector2i(int(sz.get_slice("x", 0)), int(sz.get_slice("x", 1)))
	_setup_state()
	_pre_cb = func() -> void: _pre_draw_us = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(_pre_cb)
	if OS.get_environment("MM_MODE") == "hub":
		await _hub_mode()
	else:
		await _panel_mode()
	_summary()
	_write_csv()
	RenderingServer.frame_pre_draw.disconnect(_pre_cb)
	_pre_cb = Callable()
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, backup)
	await _frames(2)
	print("redesign_real_journal_bench: done, %d errors" % _errors)
	quit(0 if _errors == 0 else 1)


# --- panel ---

func _panel_mode() -> void:
	var variants: Array = []
	var vs := OS.get_environment("MM_JOURNAL_VARIANTS")
	if vs.is_empty():
		variants.append(["cur", DEFAULT_SCENE])
	else:
		for part in vs.split(","):
			variants.append([part.get_slice("=", 0), part.get_slice("=", 1)])
	_svp = SubViewport.new()
	_svp.size = _size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	_vp_rid = _svp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	_host = Control.new()
	_host.size = Vector2(_size)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(_host)
	print("redesign_real_journal_bench: panel %dx%d, reps %d, GPU %s, variants %s" % [_size.x, _size.y, _reps, RenderingServer.get_video_adapter_name(), str(variants)])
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
	_svp.queue_free()


func _main_of_last_frame(p_us: int, now: int) -> float:
	if _pre_draw_us > p_us and _pre_draw_us < now:
		return float(_pre_draw_us - p_us) / 1000.0
	return -1.0


func _first_scroll(page: Node) -> ScrollContainer:
	for n in page.find_children("*", "ScrollContainer", true, false):
		if (n as ScrollContainer).is_visible_in_tree():
			return n
	return null


func _run_variant(variant: String, path: String, rep: int, rm: bool) -> void:
	_gs.set("reduce_motion", rm)
	_setup_state()
	_gs.set("reduce_motion", rm)
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("redesign_real_journal_bench: no scene %s" % path)
		_errors += 1
		return
	var journal := packed.instantiate() as Control
	journal.set_meta("meta_hub_embedded", true)
	journal.size = Vector2(_size)
	var hooked := journal.has_method("hub_prewarm_step")
	var t0 := Time.get_ticks_usec()
	var p_us := Time.get_ticks_usec()
	_host.add_child(journal)
	journal.size = Vector2(_size)
	if journal.has_method("set_meta_hub_mode"):
		journal.call("set_meta_hub_mode", true)
	var ready_main := float(Time.get_ticks_usec() - p_us) / 1000.0
	if OS.get_environment("MM_PREP") == "1" and journal.has_method("hub_prewarm_step"):
		await _prep_profile(journal, variant, rm, rep)
		journal.queue_free()
		await _frames(6)
		return
	if not hooked and journal.has_method("prewarm"):
		journal.call("prewarm")
	var build_frames := 0
	var build_max := 0.0
	var build_sum := 0.0
	var step_max := 0.0
	var stage_max: Dictionary = {}
	while build_frames < 900:
		if hooked:
			var stage := _stage_of(journal)
			var s0 := Time.get_ticks_usec()
			var done := bool(journal.call("hub_prewarm_step"))
			var st_ms := float(Time.get_ticks_usec() - s0) / 1000.0
			step_max = maxf(step_max, st_ms)
			stage_max[stage] = maxf(float(stage_max.get(stage, 0.0)), st_ms)
			if done:
				break
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if mm >= 0.0 and build_frames > 0:
			build_max = maxf(build_max, mm)
			build_sum += mm
		build_frames += 1
		if not hooked and not bool(journal.call("is_building")):
			break
	var build_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_rows.append({"case": "build", "variant": variant, "rm": rm, "rep": rep, "frames": build_frames,
		"ready_ms": ready_main, "main_max": build_max, "main_avg": build_sum / maxf(1.0, float(build_frames - 1)),
		"step_max": step_max, "wall_ms": build_ms})
	print("JB build  %-4s rm%d r%d ready %6.2f ms, %3d frejmova, main max %6.2f avg %5.2f, korak max %5.2f, ukupno %7.1f ms" % [
		variant, int(rm), rep, ready_main, build_frames, build_max, build_sum / maxf(1.0, float(build_frames - 1)), step_max, build_ms])
	# Najduži korak pripreme po dijelu (gdje je trzaj dok je igrač na Home).
	for stage in stage_max:
		_rows.append({"case": "st_" + str(stage), "variant": variant, "rm": rm, "rep": rep, "main_max": stage_max[stage]})
	if not stage_max.is_empty():
		print("JB steps  %-4s rm%d r%d %s" % [variant, int(rm), rep, str(stage_max)])
	if OS.get_environment("MM_BUILD_ONLY") == "1":
		journal.queue_free()
		await _frames(6)
		return
	await _sample_quiet(0.8)
	# Ulaz: main tog frejma + najgori u 0,5 s.
	await process_frame
	p_us = Time.get_ticks_usec()
	var e0 := Time.get_ticks_usec()
	journal.call("refresh_for_meta_hub")
	if journal.has_method("hub_page_entered"):
		journal.call("hub_page_entered")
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
	print("JB enter  %-4s rm%d r%d poziv %6.2f ms, main 1. frejma %6.2f, najgori 0,5 s %6.2f" % [variant, int(rm), rep, enter_call, first, worst])
	await _frames(20)
	_record("journal_page", variant, rm, rep, await _sample(3.0, Callable()))
	if OS.get_environment("MM_DETAIL") == "1":
		await _detail_cases(journal, variant, rm, rep)
		if journal.has_method("on_meta_page_left"):
			journal.call("on_meta_page_left")
		journal.queue_free()
		await _frames(6)
		return
	if OS.get_environment("MM_LAYERS") == "1" and journal.has_method("hub_prewarm_step"):
		await _layers(journal, variant, rm, rep)
		journal.call("on_meta_page_left")
		journal.queue_free()
		await _frames(6)
		return
	var scroll := _first_scroll(journal)
	if scroll != null:
		_record("scroll", variant, rm, rep, await _sample(5.0, func(t: float) -> void:
			var span := maxf(1.0, scroll.get_v_scroll_bar().max_value - scroll.size.y)
			scroll.scroll_vertical = int((0.5 - 0.5 * cos(t * 1.6)) * span)))
		scroll.scroll_vertical = 0
	if hooked:
		var album: Node = journal.call("album")
		var order: PackedStringArray = (album.call("rail") as Node).call("season_order")
		var turn := func(t: float) -> void:
			var want := order[int(t / 0.9) % mini(4, order.size())]
			if str(album.call("current_season_id")) != want and not bool(album.call("is_turning")):
				album.call("open_page", want, "journal_page", true)
		_record("page_turn", variant, rm, rep, await _sample(4.5, turn))
		journal.call("select_tab", "blooms", false)
		await _frames(4)
		var iscroll: ScrollContainer = (journal.call("index") as Node).call("scroll")
		_record("blooms", variant, rm, rep, await _sample(5.0, func(t: float) -> void:
			var span := maxf(1.0, iscroll.get_v_scroll_bar().max_value - iscroll.size.y)
			iscroll.scroll_vertical = int((0.5 - 0.5 * cos(t * 1.6)) * span)))
		var tabs := ["album", "seasons", "blooms"]
		_record("tabs", variant, rm, rep, await _sample(3.6, func(t: float) -> void:
			var want: String = tabs[int(t / 0.3) % tabs.size()]
			if str(journal.call("current_tab")) != want:
				journal.call("select_tab", want, true)))
	if journal.has_method("on_meta_page_left"):
		journal.call("on_meta_page_left")
	journal.queue_free()
	await _frames(6)


## MM_DETAIL=1 (U4-b A/B detalja, stari i novi): prvi tap (main frejma tapa + najgori u 0,6 s),
## detalj otvoren 3 s, petlja otvori / zatvori svakih 0,8 s.
func _detail_cases(journal: Node, variant: String, rm: bool, rep: int) -> void:
	await process_frame
	if OS.get_environment("MM_DETAIL_TRACE") == "1":
		await _detail_trace(journal, variant, rm)
		return
	var p_us := Time.get_ticks_usec()
	var c0 := Time.get_ticks_usec()
	journal.call("open_flower_detail", _detail_id, true)
	var call_ms := float(Time.get_ticks_usec() - c0) / 1000.0
	var worst := 0.0
	var first := -1.0
	var t_end := Time.get_ticks_usec() + 600000
	while Time.get_ticks_usec() < t_end:
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if first < 0.0:
			first = mm
		worst = maxf(worst, mm)
	_rows.append({"case": "detail_tap", "variant": variant, "rm": rm, "rep": rep, "call_ms": call_ms, "main_first": first, "main_max": worst})
	print("JB detail %-4s rm%d r%d tap %6.2f ms, main 1. frejma %6.2f, najgori 0,6 s %6.2f" % [variant, int(rm), rep, call_ms, first, worst])
	if not bool(journal.call("is_flower_detail_open")):
		push_error("redesign_real_journal_bench: detail %s did not open (%s)" % [_detail_id, variant])
		_errors += 1
		return
	await _wait_s(0.5)
	_record("detail_open", variant, rm, rep, await _sample(3.0, Callable()))
	var last := [0.0]
	_record("detail_loop", variant, rm, rep, await _sample(4.0, func(t: float) -> void:
		if t - last[0] < 0.8:
			return
		last[0] = t
		if bool(journal.call("is_flower_detail_open")):
			journal.call("close_flower_detail", true)
		else:
			journal.call("open_flower_detail", _detail_id, true)))
	journal.call("close_flower_detail", false)
	await _frames(4)


## MM_DETAIL_TRACE=1: otvori / zatvori 5 puta i ispiši svaki frejm > 6 ms (main do pre_draw) iza radnje.
func _detail_trace(journal: Node, variant: String, rm: bool) -> void:
	for k in 5:
		for act in ["open", "close"]:
			var c0 := Time.get_ticks_usec()
			if act == "open":
				journal.call("open_flower_detail", _detail_id, true)
			else:
				journal.call("close_flower_detail", true)
			var call_ms := float(Time.get_ticks_usec() - c0) / 1000.0
			var p_us := Time.get_ticks_usec()
			var line := "JB trace %s rm%d k%d %s call %.2f |" % [variant, int(rm), k, act, call_ms]
			for f in 40:
				await process_frame
				var now := Time.get_ticks_usec()
				var mm := _main_of_last_frame(p_us, now)
				p_us = now
				if mm > 6.0 or (f == 0 and mm >= 0.0):
					line += " f%d=%.1f" % [f, mm]
			print(line)
	journal.call("close_flower_detail", false)
	await _frames(4)


func _wait_s(sec: float) -> void:
	var t_end := Time.get_ticks_usec() + int(sec * 1000000.0)
	while Time.get_ticks_usec() < t_end:
		await process_frame


## MM_PREP=1 (novi Journal): korak „data" pripreme (`_refresh_data`) rastavljen na dijelove, 4 puta
## (prvi je hladan: nova instanca), plus koraci gradnje stranice / sadržaja / indeksa poslije.
func _prep_profile(journal: Node, variant: String, rm: bool, rep: int) -> void:
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var album: Node = journal.get("_album")
	var contents: Node = journal.get("_contents")
	var index: Node = journal.get("_index")
	for k in 4:
		var parts: Dictionary = {}
		var t0 := Time.get_ticks_usec()
		var entries: Array = _gs.call("get_collection_journal_entries")
		parts["entries"] = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		var pages: Array = uj.call("book_pages", entries)
		parts["book_pages"] = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		var esid: String = uj.call("entry_page", pages, str(_gs.get("active_season_id")), "")
		parts["entry_page"] = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		(album.get("_rail") as Node).call("set_pages", pages, esid)
		parts["rail"] = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		album.call("set_pages", pages, esid)
		parts["album"] = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		contents.call("set_pages", pages)
		parts["contents"] = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		index.call("set_pages", pages)
		parts["index"] = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		var tot: Dictionary = uj.call("book_totals", pages)
		(journal.get("_head") as Node).call("apply", tot)
		(journal.get("_seg") as Node).call("set_badges", tot)
		parts["head"] = float(Time.get_ticks_usec() - t0) / 1000.0
		print("JB prep   %-4s rm%d r%d k%d %s" % [variant, int(rm), rep, k, str(parts)])
		for key in parts:
			_rows.append({"case": "prep_%s_k%d" % [key, mini(k, 1)], "variant": variant, "rm": rm, "rep": rep, "main_max": parts[key]})
		await _frames(3)


## Dio pripreme koji sljedeći hub_prewarm_step radi: „album/cur3" = korak 3 trenutne stranice itd.
func _stage_of(journal: Node) -> String:
	var prep := str(journal.get("_prep"))
	if prep == "contents":
		var q: Array = (journal.get("_contents") as Node).get("_queue")
		return "contents/" + (str((q[0] as Array)[0]) if not q.is_empty() else "-")
	if prep == "index":
		var pq: Array = (journal.get("_index") as Node).get("_prefetch_q")
		return "index/prefetch" if not pq.is_empty() else "index/sec"
	if prep != "album":
		return prep
	var album: Node = journal.call("album")
	var cur: Node = album.get("_cur")
	if cur != null and not bool(cur.call("is_built")):
		return "album/cur%d" % int(cur.get("_step"))
	var spare: Node = album.get("_spare")
	if spare != null and not bool(spare.call("is_built")):
		return "album/spare%d" % int(spare.get("_step"))
	return "album/next"


## MM_LAYERS=1 (samo novi Journal): GPU po sloju stranice Albuma u mirovanju — jedan dio skriven, 2 s
## uzorak, pa vraćen. Razlika prema `full` je cijena tog dijela (overdraw na iGPU-u).
func _layers(journal: Node, variant: String, rm: bool, rep: int) -> void:
	var album: Node = journal.call("album")
	var page: Node = album.call("current_page")
	var parts := {
		"bg": [journal.get_node_or_null("Bg")],
		"back": [album.get("_back")],
		"scene": [page.get("_scene")],
		"ambient": [page.call("ambient")],
		"cards": page.call("cards"),
		"bar": [page.call("bar")],
		"head": [journal.get("_head"), journal.get("_seg")],
		"frame": [journal.get("_frame")],
		"rail": [album.call("rail")],
	}
	_record("layer_full", variant, rm, rep, await _sample(2.0, Callable()))
	for key: String in parts:
		var hidden: Array[CanvasItem] = []
		for n in parts[key]:
			var ci := n as CanvasItem
			if ci != null and ci.visible:
				ci.visible = false
				hidden.append(ci)
		await _frames(4)
		_record("layer_no_" + key, variant, rm, rep, await _sample(2.0, Callable()))
		for ci in hidden:
			ci.visible = true
		await _frames(4)


# --- hub ---

func _hub_mode() -> void:
	var label := OS.get_environment("MM_LABEL")
	if label.is_empty():
		label = "cur"
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		push_error("redesign_real_journal_bench: hub load failed")
		_errors += 1
		return
	await _frames(16)
	var hub: Node = get_nodes_in_group("meta_hub")[0]
	_vp_rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	print("redesign_real_journal_bench: hub, label %s, reps %d, GPU %s" % [label, _reps, RenderingServer.get_video_adapter_name()])
	for rep in _reps:
		hub.call("go_to_page", MetaHubPages.MAIN, false)
		# Priprema Journala dok je van ekrana (novi: kuka + pokrov; stari: prewarm()).
		var t0 := Time.get_ticks_msec()
		var journal: Node = null
		while Time.get_ticks_msec() - t0 < 30000:
			await process_frame
			journal = host.get_node_or_null("Page_%d" % MetaHubPages.COLLECTION)
			if journal == null:
				continue
			var pending: Array = hub.call("prewarm_pending")
			var done := bool(journal.call("prewarm_done")) if journal.has_method("prewarm_done") else not bool(journal.call("is_building"))
			if done and not pending.has(MetaHubPages.COLLECTION):
				break
		var prep_ms := Time.get_ticks_msec() - t0
		await _sample_quiet(1.0)
		await process_frame
		var p_us := Time.get_ticks_usec()
		hub.call("go_to_page", MetaHubPages.COLLECTION, true)
		var first := -1.0
		var worst := 0.0
		var over33 := 0
		var n := 0
		var t_end := Time.get_ticks_usec() + 1200000
		while Time.get_ticks_usec() < t_end:
			await process_frame
			var now := Time.get_ticks_usec()
			var mm := _main_of_last_frame(p_us, now)
			p_us = now
			if mm < 0.0:
				continue
			n += 1
			if first < 0.0:
				first = mm
			worst = maxf(worst, mm)
			if mm > 33.3:
				over33 += 1
		var st: Dictionary = hub.call("prewarm_stats")
		_rows.append({"case": "hub_enter", "variant": label, "rm": false, "rep": rep, "main_first": first,
			"main_max": worst, "over33": over33, "n": n, "prep_ms": prep_ms, "step_max": float(st.get("max_ms", 0.0))})
		print("JB hub_enter %-4s r%d priprema %5d ms (korak max %.2f ms), main 1. frejma %6.2f, najgori 1,2 s %6.2f, > 33 ms: %d od %d" % [
			label, rep, prep_ms, float(st.get("max_ms", 0.0)), first, worst, over33, n])
		hub.call("reset_prewarm_stats")
		await _sample_quiet(0.5)
		if OS.get_environment("MM_DETAIL") == "1":
			await _hub_detail(journal, label, rep)
		if OS.get_environment("MM_WARM_TAP") == "1":
			await _hub_warm_tap(journal, label, rep)
		if OS.get_environment("MM_WARM_PAGE") == "1":
			await _hub_page_tap(journal, label, rep)


## MM_WARM_PAGE=1 u hubu (U4-c): topli tap kao igrač — na vidljivoj stranici Albuma (1 s gledanja) tapne
## svaki otkriven cvijet, zatvori, pa animiran okret na sljedeću stranicu. Svaki cvijet jednom u procesu
## (keš FlowerAssets je procesni, pa samo krug 0), MM_WARM_N tapova (zadano 40; 0 = samo okreti, memorija).
## Brisanje keša na 1,0 stoji. Po tapu poziv + main frejmova 0–2 (zamjena slike T3 → tier pada u njih).
## MM_ART_AB=1: A/B u istom procesu, stranica po stranica — A = FlowerAssets.wait_for_art (kao prije U4-c:
## čeka sliku, bez reda Albuma, exists bez keša), B = U4-c; MM_ART_PHASE=0 počinje s A, 1 s B. Stanje
## laptopa (drugi Godoti, takt) se tako dijeli na obje strane.
func _hub_page_tap(journal: Node, label: String, rep: int) -> void:
	if rep > 0 or _detail_id.is_empty():
		return
	var timer := root.get_node_or_null("SceneRouter/GlyphCacheTrim") as Timer
	if timer != null:
		timer.stop()
	var ab := OS.get_environment("MM_ART_AB") == "1"
	var n := int(OS.get_environment("MM_WARM_N")) if not OS.get_environment("MM_WARM_N").is_empty() else 40
	var album: Node = journal.call("album")
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var pages: Array = uj.call("book_pages", _gs.call("get_collection_journal_entries"))
	var kept: Dictionary = _gs.get("collection_kept_tiers")
	var tex0 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var st0 := OS.get_static_memory_usage()
	journal.call("open_flower_detail", _detail_id, true)
	await _frames(30)
	journal.call("close_flower_detail", false)
	var groups := {}
	var done := 0
	for _pg in pages.size():
		var sid := str(album.call("current_season_id"))
		var group := ("A" if FlowerAssets.wait_for_art else "B") if ab else label
		if not groups.has(group):
			groups[group] = {"sum": [], "worst": [], 1: [], 2: [], 3: []}
		var g: Dictionary = groups[group]
		var page: Dictionary = {}
		for p: Dictionary in pages:
			if str(p["sid"]) == sid:
				page = p
		await _sample_quiet(1.0)
		if not bool(page.get("playable", true)):
			print("JB page_tap %-4s %s: sezona se ne igra (kartice zaključane), bez tapova" % [label, sid])
			page = {}
		print("JB page_tap %-4s %s %s: na stranici static %.2f MB, tekstura %.2f MB, u pozadini %d, FlowerAssets čeka %d" % [
			label, group, sid, float(OS.get_static_memory_usage()) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			BackgroundLoad.in_progress(), FlowerAssets._pending.size()])
		for e: Dictionary in page.get("entries", []):
			var fid := str(e.get("type_id", ""))
			if fid == _detail_id or done >= n or str(e.get("state", "locked")) == "locked":
				continue
			await process_frame
			var art := _art_state(fid)
			var c0 := Time.get_ticks_usec()
			journal.call("open_flower_detail", fid, true)
			var call_ms := float(Time.get_ticks_usec() - c0) / 1000.0
			var p_us := Time.get_ticks_usec()
			var fr: Array[float] = []
			while fr.size() < 3:
				await process_frame
				var now := Time.get_ticks_usec()
				var mm := _main_of_last_frame(p_us, now)
				p_us = now
				if mm >= 0.0:
					fr.append(mm)
			var tier := clampi(int(kept.get(fid, 1)), 1, 3)
			(g["sum"] as Array).append(call_ms + fr[0])
			(g[tier] as Array).append(call_ms + fr[0])
			(g["worst"] as Array).append(fr.max())
			_rows.append({"case": "page_tap_" + group, "variant": label, "rm": false, "rep": done,
				"call_ms": call_ms, "main_first": fr[0], "main_max": fr.max()})
			print("JB page_tap %-4s %s %s T%d %-18s tap %5.2f + f0 %5.2f = %5.2f ms, f1–2 %s, slike %s" % [
				label, group, sid, tier, fid, call_ms, fr[0], call_ms + fr[0], str(fr.slice(1)), art])
			journal.call("close_flower_detail", false)
			await _sample_quiet(0.5)
			done += 1
		if (n > 0 and done >= n):
			break
		if ab:
			FlowerAssets.wait_for_art = not FlowerAssets.wait_for_art
		if not bool(album.call("turn_by", 1)):
			break
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 5000 and (bool(album.call("is_turning")) or str(album.call("current_season_id")) == sid):
			await process_frame
	await _sample_quiet(1.0)
	var tex1 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var st1 := OS.get_static_memory_usage()
	print("JB page_tap %-4s memorija: tekstura +%.2f MB, static +%.2f MB (%d tapova)" % [label,
		(tex1 - tex0) / 1048576.0, float(st1 - st0) / 1048576.0, done])
	for group: String in groups:
		var g: Dictionary = groups[group]
		var sums: Array = g["sum"]
		if sums.is_empty():
			continue
		var mean := 0.0
		for v: float in sums:
			mean += v
		mean /= sums.size()
		var tiers := PackedStringArray()
		for tr in [1, 2, 3]:
			var a: Array = g[tr]
			if a.is_empty():
				continue
			a.sort()
			tiers.append("T%d %.2f (n %d)" % [tr, float(a[a.size() >> 1]), a.size()])
		sums.sort()
		var worst: Array = g["worst"]
		worst.sort()
		print("JB page_tap %-4s %s: median %.2f ms, mean %.2f, min %.2f, max %.2f (n %d) | po tieru %s | najgori f0–2 median %.2f, max %.2f" % [
			label, group, float(sums[sums.size() >> 1]), mean, float(sums[0]), float(sums[-1]), sums.size(),
			", ".join(tiers), float(worst[worst.size() >> 1]), float(worst[-1])])
	FlowerAssets.wait_for_art = false
	if timer != null:
		timer.start()


## Stanje slika T1–T3 cvijeta prije tapa: c u kešu, L učitano (čeka preuzimanje), P učitava se, - ništa.
func _art_state(fid: String) -> String:
	var out := ""
	for tier in [1, 2, 3]:
		var key := "%s_t%d" % [fid, tier]
		if FlowerAssets._cache.has(key):
			out += "c"
		elif FlowerAssets._pending.has(key):
			var stt := ResourceLoader.load_threaded_get_status(str(FlowerAssets._pending[key]))
			out += "P" if stt == ResourceLoader.THREAD_LOAD_IN_PROGRESS else "L"
		else:
			out += "-"
	return out


## MM_DETAIL=1 u hubu (U4-b): prvi tap na detalj poslije pripreme huba (novi: detalj je nacrtan ispod
## pokrova), poziv + main frejmova 0–2, pa zatvaranje.
func _hub_detail(journal: Node, label: String, rep: int) -> void:
	if _detail_id.is_empty():
		return
	await process_frame
	var c0 := Time.get_ticks_usec()
	journal.call("open_flower_detail", _detail_id, true)
	var call_ms := float(Time.get_ticks_usec() - c0) / 1000.0
	var p_us := Time.get_ticks_usec()
	var fr: Array[float] = []
	var worst := 0.0
	var t_end := Time.get_ticks_usec() + 600000
	while Time.get_ticks_usec() < t_end:
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if mm < 0.0:
			continue
		if fr.size() < 3:
			fr.append(mm)
		worst = maxf(worst, mm)
	_rows.append({"case": "hub_detail", "variant": label, "rm": false, "rep": rep, "call_ms": call_ms,
		"main_first": fr[0] if not fr.is_empty() else -1.0, "main_max": worst})
	print("JB hub_detail %-4s r%d tap %6.2f ms, main frejmova 0–2 %s, najgori 0,6 s %6.2f, tap + f0 %6.2f" % [
		label, rep, call_ms, str(fr), worst, call_ms + (fr[0] if not fr.is_empty() else 0.0)])
	journal.call("close_flower_detail", false)
	await _frames(4)


## MM_WARM_TAP=1 u hubu (topli tap, GlyphCacheTrim #142): svaki tap drugi cvijet (svi otkriveni, nijedan dvaput
## u procesu — isti cvijet ima već oblikovan tekst u kešu fonta i ne treba keš na 1,0), MM_WARM_N taps (zadano 10), naizmjenično
## „trim" (brisanje keša na 1,0 0,4 s prije tapa — kao tajmer od 10 s dok igrač gleda stranicu) i „keep" (bez
## brisanja). Periodično brisanje je za to vrijeme zaustavljeno, pa je razlika samo brisanje. Po tapu: poziv,
## main frejmova 0–2, koliko glifova na 1,0 je raspored napravio ponovo i u kojim unosima.
func _hub_warm_tap(journal: Node, label: String, rep: int) -> void:
	if _detail_id.is_empty():
		return
	var trim: Variant = load("res://scripts/visual/glyph_cache_trim.gd")
	var timer := root.get_node_or_null("SceneRouter/GlyphCacheTrim") as Timer
	if timer != null:
		timer.stop()
	var n := int(OS.get_environment("MM_WARM_N")) if not OS.get_environment("MM_WARM_N").is_empty() else 10
	# zagrijavanje: prvo otvaranje u ovom ulasku se ne broji
	journal.call("open_flower_detail", _detail_id, true)
	await _frames(30)
	journal.call("close_flower_detail", false)
	await _frames(10)
	var sums := {"trim": [], "keep": []}
	for i in n:
		var kind := "trim" if i % 2 == 0 else "keep"
		if kind == "trim":
			var removed: int = trim.call("trim_if_needed")
			if removed <= 0:
				print("JB warm_tap: trim removed nothing (oversampling %.3f, active %s)" % [float(trim.call("current_oversampling")), str(trim.call("active"))])
		await _sample_quiet(0.4)
		await process_frame
		var before := _glyph_entries()
		var dump_before := _glyph_dump() if OS.get_environment("MM_WARM_DUMP") == "1" and i < 2 else {}
		var fid := _warm_ids[(rep * n + i + 1) % _warm_ids.size()]
		var c0 := Time.get_ticks_usec()
		journal.call("open_flower_detail", fid, true)
		var call_ms := float(Time.get_ticks_usec() - c0) / 1000.0
		var p_us := Time.get_ticks_usec()
		var fr: Array[float] = []
		while fr.size() < 3:
			await process_frame
			var now := Time.get_ticks_usec()
			var mm := _main_of_last_frame(p_us, now)
			p_us = now
			if mm >= 0.0:
				fr.append(mm)
		var after := _glyph_entries()
		if not dump_before.is_empty():
			_print_glyph_dump(dump_before, _glyph_dump(), "%s %s %s" % [kind, fid, str(journal.get("_detail").call("texts"))])
		var added := 0
		var grown := PackedStringArray()
		for key: String in after:
			var d := int(after[key]) - int(before.get(key, 0))
			if d > 0:
				added += d
				grown.append("%s+%d" % [key, d])
		(sums[kind] as Array).append(call_ms + fr[0])
		_rows.append({"case": "warm_tap_" + kind, "variant": label, "rm": false, "rep": rep * 100 + i,
			"call_ms": call_ms, "main_first": fr[0], "main_max": fr.max()})
		print("JB warm_tap %-4s r%d %s tap %5.2f + f0 %5.2f = %5.2f ms, f1–2 %s, glifova na 1,0 +%d %s" % [
			label, rep, kind, call_ms, fr[0], call_ms + fr[0], str(fr.slice(1)), added,
			("[" + ", ".join(grown.slice(0, 14)) + "]") if kind == "trim" and i < 2 else ""])
		journal.call("close_flower_detail", false)
		await _frames(6)
	if OS.get_environment("MM_WARM_PARTS") == "1":
		await _warm_parts(trim, n * (_reps + 1))
	for kind: String in sums:
		var a: Array = sums[kind]
		a.sort()
		print("JB warm_tap %-4s r%d %s: median %.2f ms, min %.2f, max %.2f (n %d)" % [label, rep, kind,
			float(a[a.size() >> 1]), float(a[0]), float(a[-1]), a.size()])
	if timer != null:
		timer.start()


## MM_WARM_PARTS=1: dijelovi _Body.apply detalja za cvjetove koje tapovi nisu otvorili (svaki dio sam, ms):
## prefetch T1–T3 (ResourceLoader.exists + BackgroundLoad.request), tekstura tiera odmah poslije (kao
## _Hero.apply_art: load_threaded_get čeka učitavanje), bilješka, brojka uzgoja, raspored imena
## (900 / 72) i bilješke (750 / 40) — naizmjenično poslije brisanja keša na 1,0 i bez.
func _warm_parts(trim: Variant, start: int) -> void:
	var fa: GDScript = load("res://scripts/visual/flower_assets.gd")
	var fnotes: GDScript = load("res://scripts/seasons/flower_notes.gd") if ResourceLoader.exists("res://scripts/seasons/flower_notes.gd") else null
	var stage: GDScript = load("res://scripts/visual/ui_stage.gd")
	var name_f: Font = stage.call("font", 900, 72, 1.08, -0.01)
	var note_f: Font = stage.call("font", 750, 40)
	var entries := {}
	for e: Dictionary in _gs.call("get_collection_journal_entries"):
		entries[str(e.get("type_id", ""))] = e
	for i in 8:
		var idx := start + i
		if idx >= _warm_ids.size():
			break
		var id := _warm_ids[idx]
		var kind := "trim" if i % 2 == 0 else "keep"
		if kind == "trim":
			trim.call("trim_if_needed")
		await _frames(3)
		var t0 := Time.get_ticks_usec()
		for tier in [1, 2, 3]:
			fa.call("prefetch", [id], tier)
		var t1 := Time.get_ticks_usec()
		# kao _Hero.apply_art u istom pozivu: tekstura tiera odmah poslije zahtjeva (load_threaded_get čeka)
		var kept_tier := clampi(int((_gs.get("collection_kept_tiers") as Dictionary).get(id, 1)), 1, 3)
		var tg0 := Time.get_ticks_usec()
		fa.call("get_texture", id, kept_tier)
		var tex_ms := (Time.get_ticks_usec() - tg0) / 1000.0
		var note := str(fnotes.call("note", id)) if fnotes != null else ""
		var t2 := Time.get_ticks_usec()
		var grown := int(_gs.call("star3_grown_count", id))
		var t3 := Time.get_ticks_usec()
		var nm := str((entries.get(id, {}) as Dictionary).get("display_name", id))
		var w_name := 0.0
		for word in nm.split(" ", false):
			w_name += name_f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
		name_f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 72)
		var t4 := Time.get_ticks_usec()
		var line := ""
		for word in ("“%s”" % note).split(" ", false):
			line = word if line.is_empty() else line + " " + word
			note_f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
		var t5 := Time.get_ticks_usec()
		print("JB parts %s %-16s prefetch %5.2f, tekstura T%d %5.2f, note %5.2f, grown %5.2f (%d), name %5.2f, note_wrap %5.2f ms" % [
			kind, id, (t1 - t0) / 1000.0, kept_tier, tex_ms, (t2 - tg0) / 1000.0 - tex_ms, (t3 - t2) / 1000.0, grown, (t4 - t3) / 1000.0, (t5 - t4) / 1000.0])
	await _frames(30)


## MM_WARM_DUMP: glifovi po (ci, veličina) — koje nove glifove je raspored napravio na 1,0.
func _glyph_dump() -> Dictionary:
	var out := {}
	var trim: Variant = load("res://scripts/visual/glyph_cache_trim.gd")
	for f: FontFile in trim.call("fonts"):
		for ci in f.get_cache_count():
			for sz: Vector2i in f.get_size_cache_list(ci):
				out["%d|%d|%s|%s|%s" % [f.get_instance_id(), ci, str(f.get_variation_coordinates(ci)), str(f.get_embolden(ci)), str(sz)]] = f.get_glyph_list(ci, sz)
	return out


func _print_glyph_dump(a: Dictionary, b: Dictionary, what: String) -> void:
	print("JB dump %s" % what)
	for key: String in b:
		var old: PackedInt32Array = a.get(key, PackedInt32Array())
		var have := {}
		for g in old:
			have[g] = true
		var fresh: Array = []
		for g in (b[key] as PackedInt32Array):
			if not have.has(g):
				fresh.append(g)
		if fresh.is_empty():
			continue
		var sample := PackedStringArray()
		for g: int in fresh.slice(0, 24):
			sample.append("%d/%d" % [g & 0xffffff, g >> 24])
		print("JB dump   %s: %d → %d (+%d) %s" % [key, old.size(), (b[key] as PackedInt32Array).size(), fresh.size(), ", ".join(sample)])


## Glifovi u kešu na 1,0 po unosu (težina|veličina) — Nunito i zadani font teme.
func _glyph_entries() -> Dictionary:
	var out := {}
	var trim: Variant = load("res://scripts/visual/glyph_cache_trim.gd")
	for f: FontFile in trim.call("fonts"):
		for ci in f.get_cache_count():
			var wght: Variant = f.get_variation_coordinates(ci).get("weight", f.get_variation_coordinates(ci).get(2003265652, "?"))
			for sz: Vector2i in f.get_size_cache_list(ci):
				# Varijacije iste težine dijele keš (#207; ~20 indeksa za 900 zbog razmaka UiStage.font): max, ne zbir.
				var key := "w%s/%d" % [str(wght), sz.x]
				out[key] = maxi(int(out.get(key, 0)), f.get_glyph_list(ci, sz).size())
	return out


# --- mjerenje ---

func _sample_quiet(seconds: float) -> void:
	var end := Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < end:
		await process_frame


func _sample(seconds: float, step: Callable) -> Dictionary:
	var start := Time.get_ticks_usec()
	var cpu := 0.0
	var gpu := 0.0
	var gpu_n := 0
	var mains: Array[float] = []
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
			mains.append(mm)
		p_us = now
		n += 1
		draw += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid)
		var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		if g >= 0.0 and g < 1000.0:
			gpu += g
			gpu_n += 1
	var main_sum := 0.0
	for m in mains:
		main_sum += m
	mains.sort()
	var p99 := mains[mini(mains.size() - 1, int(floor(mains.size() * 0.99)))] if not mains.is_empty() else 0.0
	return {"gpu": gpu / maxi(1, gpu_n), "cpu": cpu / maxi(1, n), "main": main_sum / maxi(1, mains.size()),
		"main_max": mains[mains.size() - 1] if not mains.is_empty() else 0.0, "main_p99": p99,
		"draw": draw / maxi(1, n), "n": n, "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}


func _record(case_id: String, variant: String, rm: bool, rep: int, m: Dictionary) -> void:
	m["case"] = case_id
	m["variant"] = variant
	m["rm"] = rm
	m["rep"] = rep
	_rows.append(m)
	print("JB %-6s %-4s rm%d r%d gpu %5.2f cpu %5.2f main %5.2f (p99 %6.2f, max %6.2f) draw %5.1f n %4d nodes %5d" % [
		case_id, variant, int(rm), rep, m["gpu"], m["cpu"], m["main"], m["main_p99"], m["main_max"], m["draw"], m["n"], int(m["nodes"])])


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
	print("JB ── medijani (%d ponavljanja) ──" % _reps)
	var keys := groups.keys()
	keys.sort()
	for key in keys:
		var rows: Array = groups[key]
		var fields: Array = []
		for f in FIELDS:
			if (rows[0] as Dictionary).has(f):
				var vals: Array = []
				for r in rows:
					vals.append(float(r[f]))
				fields.append("%s %.2f" % [f, _median(vals)])
		print("JB MED %-24s %s" % [key, "  ".join(fields)])


func _write_csv() -> void:
	var out := OS.get_environment("MM_OUT")
	if out.is_empty():
		return
	var fd := FileAccess.open(out, FileAccess.WRITE)
	if fd == null:
		return
	var cols: Array = ["case", "variant", "rm", "rep", "n"] + FIELDS
	fd.store_line(",".join(cols))
	for r in _rows:
		var vals: Array[String] = []
		for c in cols:
			vals.append(str(r.get(c, "")))
		fd.store_line(",".join(vals))
	fd.close()
