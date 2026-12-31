extends SceneTree

## Dev: FPS i štekanje kroz cijelu igru (pravi hub 1080 × 1920 u SubViewportu, vsync isključen).
## Za svaki scenarij: prosjek, p95, p99, najgori frejm, broj frejmova > 16,7 ms i > 33 ms,
## draw pozivi i vrijeme skripti (TIME_PROCESS). Scenariji:
##   save        — cijena jednog save_player_save() (JSON + disk), Arena ga zove pri mergeu
##   hub_boot_5s — prvih 5 s na Homeu (ostale stranice se grade u pozadini)
##   hub_*       — svaka stranica u mirovanju + prvi ulaz (učitavanje / kompajliranje)
##   swipe       — animirani prelazi između stranica
##   home_open   — otvaranje i zatvaranje polja sezone
##   arena_*     — mirno polje, sipanje, spajanje (stvarni drag → merge → combo), muncher jede,
##                 usisavanje ostataka
##   run         — run s promjenom staze svakih 0,7 s (pickupi, grm, burst)
##   run_early / run_mid / run_late — Endless od sata 0:00 / 2:00 (start Briska) / 5:00
##   loot        — loot ekran posle runa
##   journal_scroll_gold — Album sa zlatnim okvirom (prozor + poklopci)
##   settings_*  — Settings: ulaz / izlaz, vučenje slidera, skrol
## Filter: MM_ONLY=arena,run (početak imena scenarija). MM_ROOT=1 crta u prozor igre (540 × 960,
## kao na laptopu) umjesto SubViewporta 1080 × 1920; MM_VSYNC=1 ostavlja vsync (60 Hz) — tada je
## frejm > 20 ms stvarno preskočen frejm. Kolone cpu / gpu = vrijeme renderovanja viewporta;
## main = prosjek / p99 / najviše ms glavnog threada po frejmu prije crtanja (skripte, tweenovi,
## _draw — bez GPU-a); step = ukupno / najviše ms u sinhronom dijelu akcije scenarija (otvaranje
## Ormara, tap, merge…).
## MM_RARITY_SHAPES=0 gasi znak rijetkosti (Build 24 · K10, A/B prekidača „Rarity shapes“).
## Pokretanje BEZ --headless:
##   godot --path game --rendering-driver opengl3 -s scripts/dev/perf_suite_bench.gd
## Save se vraća na kraju (CampSmokeUtil).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const LOOT_SCENE := "res://scenes/ui/loot_screen.tscn"

var _backup := ""
var _svp: SubViewport
var _host: Node
var _vp_rid: RID
var _gs: Node
var _only: PackedStringArray = []
var _rows: Array[String] = []
var _vsync := false
var _settings_backup := ""
## MM_DIAG=1 (FPS b24): poslije svakog scenarija ispiše ko se crta iznova po frejmu (signal `draw`),
## koliko čvorova vrti `_process`, najviše živih tweenova i vrijeme skripti. Ne zavisi od opterećenja
## laptopa (broji, ne mjeri), pa pokazuje uzrok i kad su ms šum. Spojeni signali koštaju — brojevi ms
## s MM_DIAG nisu za poređenje.
var _diag := false
var _diag_counts := {}
var _diag_links: Array = []
## main = CPU glavnog threada u frejmu: od početka frejma (fizika / process_frame) do
## RenderingServer.frame_pre_draw (skripte, tweenovi, _draw, odgođeni pozivi). Ne uključuje GPU
## ni render, pa je pouzdaniji A/B dok drugi program dijeli GPU.
var _main_t0 := -1
var _main_last := 0.0
const SETTINGS_CFG := "user://settings.cfg"


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	if FileAccess.file_exists(SETTINGS_CFG):
		_settings_backup = FileAccess.get_file_as_string(SETTINGS_CFG)
	call_deferred("_run")


func _wants(name: String) -> bool:
	if _only.is_empty():
		return true
	for o in _only:
		if name.begins_with(o):
			return true
	return false


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _secs(s: float) -> void:
	await create_timer(s).timeout


## Mjeri `seconds`; `step(t)` se zove prije svakog frejma (t = sekunde od početka).
func _sample(label: String, seconds: float, step: Callable = Callable()) -> void:
	var dts: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	var calls := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var gpu_max := 0.0
	var step_ms := 0.0
	var step_max := 0.0
	var tweens_max := 0
	var mains: Array[float] = []
	if _diag:
		_diag_begin()
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		if step.is_valid():
			var s0 := Time.get_ticks_usec()
			step.call(float(s0 - start) / 1000000.0)
			var sd := float(Time.get_ticks_usec() - s0) / 1000.0
			step_ms += sd
			step_max = maxf(step_max, sd)
		await process_frame
		var now := Time.get_ticks_usec()
		dts.append(float(now - last) / 1000.0)
		last = now
		mains.append(_main_last)
		if _diag:
			tweens_max = maxi(tweens_max, get_processed_tweens().size())
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid)
		var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		gpu += g
		gpu_max = maxf(gpu_max, g)
	var n := dts.size()
	var sorted := dts.duplicate()
	sorted.sort()
	var total := 0.0
	var over16 := 0
	var over33 := 0
	var limit := 20.0 if _vsync else 16.7
	for d in dts:
		total += d
		if d > limit:
			over16 += 1
		if d > 33.3:
			over33 += 1
	# Prvi uzorak je frejm prije scenarija.
	if mains.size() > 1:
		mains.remove_at(0)
	var msorted := mains.duplicate()
	msorted.sort()
	var mtotal := 0.0
	for m in mains:
		mtotal += m
	var mn := maxi(1, mains.size())
	var row := "PERF %-30s avg %5.2f  p95 %5.2f  p99 %6.2f  max %6.2f  >%dms %3d  >33ms %3d  n %4d  draw %4.0f  cpu %5.2f  gpu %5.2f/%5.2f  main %5.2f/%6.2f/%6.2f  step %5.1f/%5.1f" % [
		label, total / n, sorted[int(n * 0.95)], sorted[mini(n - 1, int(n * 0.99))], sorted[n - 1],
		int(limit), over16, over33, n, calls / n, cpu / n, gpu / n, gpu_max,
		mtotal / mn, msorted[mini(mn - 1, int(mn * 0.99))] if not msorted.is_empty() else 0.0,
		msorted.back() if not msorted.is_empty() else 0.0, step_ms, step_max
	]
	print(row)
	_rows.append(row)
	if _diag:
		_diag_end(label, n, tweens_max)


func _on_frame_start() -> void:
	if _main_t0 < 0:
		_main_t0 = Time.get_ticks_usec()


func _on_pre_draw() -> void:
	if _main_t0 >= 0:
		_main_last = float(Time.get_ticks_usec() - _main_t0) / 1000.0
		_main_t0 = -1


func _diag_hook(node: Node) -> void:
	var ci := node as CanvasItem
	if ci == null:
		return
	var id := ci.get_instance_id()
	var cb := _diag_on_draw.bind(id)
	if not ci.draw.is_connected(cb):
		ci.draw.connect(cb)
		_diag_links.append([ci, cb])


func _diag_on_draw(id: int) -> void:
	_diag_counts[id] = int(_diag_counts.get(id, 0)) + 1


func _diag_begin() -> void:
	_diag_counts.clear()
	_diag_links.clear()
	_diag_hook(_host)
	for n in _host.find_children("*", "", true, false):
		_diag_hook(n)
	if not node_added.is_connected(_diag_hook):
		node_added.connect(_diag_hook)


func _diag_end(label: String, frames: int, tweens_max: int) -> void:
	if node_added.is_connected(_diag_hook):
		node_added.disconnect(_diag_hook)
	for link in _diag_links:
		# Čvor je možda oslobođen u scenariju: provjera prije tipiziranja (inače SCRIPT ERROR).
		if not is_instance_valid(link[0]):
			continue
		var ci := link[0] as CanvasItem
		if ci.draw.is_connected(link[1]):
			ci.draw.disconnect(link[1])
	_diag_links.clear()
	# Ko se crta iznova: grupisano po skripti (ili klasi) + najgori pojedinačni čvorovi.
	var by_kind := {}
	var top: Array = []
	var total := 0
	for id in _diag_counts:
		var c := int(_diag_counts[id])
		total += c
		var o := instance_from_id(id)
		var kind := "?"
		var path := "?"
		if o != null and is_instance_valid(o):
			var scr: Script = (o as Object).get_script()
			kind = scr.resource_path.get_file() if scr != null else (o as Object).get_class()
			path = str((o as Node).name)
			var p := (o as Node).get_parent()
			if p != null:
				path = "%s/%s" % [p.name, path]
		by_kind[kind] = int(by_kind.get(kind, 0)) + c
		top.append([c, "%s(%s)" % [path, kind]])
	top.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var kinds: Array = []
	for k in by_kind:
		kinds.append([int(by_kind[k]), str(k)])
	kinds.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var f := float(maxi(1, frames))
	var ks := PackedStringArray()
	for i in mini(8, kinds.size()):
		ks.append("%s %.2f" % [kinds[i][1], float(kinds[i][0]) / f])
	var ts := PackedStringArray()
	for i in mini(6, top.size()):
		ts.append("%s %.2f" % [top[i][1], float(top[i][0]) / f])
	# Čvorovi koji vrte _process / _physics_process (vidljivi ili ne).
	var procs := {}
	var nproc := 0
	for n in get_root().find_children("*", "", true, false):
		if (n.is_processing() or n.is_physics_processing()) and n.can_process():
			nproc += 1
			var scr2: Script = n.get_script()
			var k2 := scr2.resource_path.get_file() if scr2 != null else n.get_class()
			procs[k2] = int(procs.get(k2, 0)) + 1
	var pl: Array = []
	for k in procs:
		pl.append([int(procs[k]), str(k)])
	pl.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var ps := PackedStringArray()
	for i in mini(10, pl.size()):
		ps.append("%s×%d" % [pl[i][1], pl[i][0]])
	var row := "DIAG %-30s redraw/frame %.2f · by kind: %s\n     top: %s\n     processing %d: %s · tweens max %d" % [
		label, float(total) / f, ", ".join(ks), ", ".join(ts), nproc, ", ".join(ps), tweens_max]
	print(row)
	_rows.append(row)


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	physics_frame.connect(_on_frame_start)
	process_frame.connect(_on_frame_start)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	_vsync = OS.get_environment("MM_VSYNC") == "1"
	_diag = OS.get_environment("MM_DIAG") == "1"
	if not _vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var only := OS.get_environment("MM_ONLY")
	if not only.is_empty():
		_only = only.split(",")
	if OS.get_environment("MM_RARITY_SHAPES") == "0":
		UiPalette.rarity_shapes = false
	_gs = get_root().get_node("GameState")
	_base_state()
	if OS.get_environment("MM_ROOT") == "1":
		_host = get_root()
		_vp_rid = get_root().get_viewport_rid()
	else:
		_svp = SubViewport.new()
		_svp.size = Vector2i(1080, 1920)
		_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		get_root().add_child(_svp)
		_host = _svp
		_vp_rid = _svp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	print("perf_suite: %s, vsync %s, rarity shapes %s" % ["window 540x960" if _svp == null else "SubViewport 1080x1920", str(_vsync), str(UiPalette.rarity_shapes)])
	if _wants("save"):
		_save_cost()
	if _wants("hub") or _wants("swipe") or _wants("home") or _wants("arena") or _wants("camp") \
			or _wants("journal") or _wants("shop") or _wants("settings"):
		await _hub_suite()
	if _wants("run") or _wants("loot"):
		await _run_suite()
	print("---- PERF SUMMARY ----")
	for r in _rows:
		print(r)
	CampSmokeUtil.restore_save(self, _backup)
	# Settings scenariji vuku slider — vrati settings.cfg kakav je bio.
	if _settings_backup.is_empty():
		if FileAccess.file_exists(SETTINGS_CFG):
			DirAccess.remove_absolute(SETTINGS_CFG)
	else:
		var f := FileAccess.open(SETTINGS_CFG, FileAccess.WRITE)
		f.store_string(_settings_backup)
		f.close()
	quit(0)


func _base_state() -> void:
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 420)
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})


func _save_cost() -> void:
	var t := 0
	var worst := 0
	for _i in 20:
		var a := Time.get_ticks_usec()
		_gs.call("save_player_save")
		var d := Time.get_ticks_usec() - a
		t += d
		worst = maxi(worst, d)
	var row := "PERF %-30s avg %5.2f ms  max %5.2f ms  (bytes %d)" % [
		"save_player_save()", t / 20000.0, worst / 1000.0,
		FileAccess.get_file_as_string("user://player_save.json").length()
	]
	print(row)
	_rows.append(row)


func _page(hub: Node, index: int) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _arena_ctrl(hub: Node) -> Node:
	var arena := _page(hub, MetaHubPages.ARENA)
	if arena != null and arena.has_method("_on_bag_clicked"):
		return arena
	for n in arena.find_children("*", "", true, false):
		if n.has_method("_on_bag_clicked"):
			return n
	return null


func _hub_suite() -> void:
	var t0 := Time.get_ticks_usec()
	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_host.add_child(hub)
	await _frames(2)
	var load_row := "PERF %-30s %6.1f ms (instantiate + 2 frames)" % ["hub_load", (Time.get_ticks_usec() - t0) / 1000.0]
	print(load_row)
	_rows.append(load_row)
	# Igrač gleda Home dok se Shop, Arena i cvijeće ostalih sezona grade u pozadini
	# (2026-10-10: Shop je tu bio jedan frejm od ~0,5 s).
	await _sample("hub_boot_5s", 5.0)
	var order := [MetaHubPages.MAIN, MetaHubPages.CAMP, MetaHubPages.ARENA, MetaHubPages.COLLECTION, MetaHubPages.SHOP]
	for idx in order:
		var name := str(MetaHubPages.PAGE_LABELS[idx]).to_lower()
		if not _wants("hub"):
			break
		hub.call("go_to_page", idx, false)
		await _sample("hub_%s_first_1s" % name, 1.0)
		await _sample("hub_%s_idle" % name, 3.0)
	if _wants("swipe"):
		var st := {"next": 0.0, "i": 0}
		await _sample("swipe_pages", 6.0, func(t: float) -> void:
			if t >= st["next"]:
				st["next"] = t + 0.6
				st["i"] = int(st["i"]) + 1
				hub.call("go_to_page", order[int(st["i"]) % order.size()], true))
	if _wants("home"):
		hub.call("go_to_page", MetaHubPages.MAIN, false)
		await _frames(10)
		var stage: Node = _page(hub, MetaHubPages.MAIN).get_node("%SeasonStage")
		var hs := {"next": 0.0, "open": false}
		await _sample("home_open_close", 6.0, func(t: float) -> void:
			if t >= hs["next"]:
				hs["next"] = t + 1.2
				if hs["open"]:
					stage.call("close_season_field", true)
				else:
					stage.call("open_season_field", "", true)
				hs["open"] = not hs["open"])
		stage.call("close_season_field", false)
		await _frames(20)
		var ids: Array[String] = []
		for d in SeasonCatalog.all_defs():
			ids.append(d.id)
		var ss := {"next": 0.0, "i": 0}
		await _sample("home_season_cards", 6.0, func(t: float) -> void:
			if t >= ss["next"]:
				ss["next"] = t + 0.6
				ss["i"] = int(ss["i"]) + 1
				stage.call("show_season", ids[int(ss["i"]) % ids.size()], true))
		stage.call("show_season", _gs.get("active_season_id"), false)
		await _frames(10)
		stage.call("open_season_field", "", false)
		await _frames(20)
		await _sample("home_field_idle", 4.0)
		var home := _page(hub, MetaHubPages.MAIN)
		var us := {"next": 0.0, "open": false}
		await _sample("home_upgrades_sheet", 5.0, func(t: float) -> void:
			if t >= us["next"]:
				us["next"] = t + 0.8
				home.call("_close_upgrades_sheet" if us["open"] else "_open_upgrades_sheet")
				us["open"] = not us["open"])
		home.call("_close_upgrades_sheet")
		await _frames(20)
		var ws := {"next": 0.0, "open": false}
		await _sample("home_wardrobe", 5.0, func(t: float) -> void:
			if t >= ws["next"]:
				ws["next"] = t + 1.0
				if ws["open"]:
					home.call("_close_wardrobe", true)
				else:
					home.call("_open_wardrobe")
				ws["open"] = not ws["open"])
		home.call("_close_wardrobe", false)
		stage.call("close_season_field", false)
		await _frames(10)
	if _wants("camp"):
		hub.call("go_to_page", MetaHubPages.CAMP, false)
		await _frames(20)
		var camp := _page(hub, MetaHubPages.CAMP)
		var types := ["clover", "daisy", "buttercup", "tulip"]
		var cs := {"next": 0.0, "i": 0}
		await _sample("camp_chip_taps", 5.0, func(t: float) -> void:
			if t >= cs["next"]:
				cs["next"] = t + 0.3
				cs["i"] = int(cs["i"]) + 1
				camp.call("_on_seed_chip_pressed", types[int(cs["i"]) % types.size()]))
		# Build 21 (P10): Flowers u dvije sekcije (višak + rezerva), tačka sa svjetlucanjem na tabu
		# Flowers (shader), Trade držanje na cvijetu (refresh_top_bar + tačka u footeru po trejdu).
		# Isti koraci rade i na starom Campu (A/B): samo stash, tabovi, skrol, Trade.
		var flower_ids: Array[String] = SeedCatalog.types_for_season(str(_gs.get("active_season_id")))
		var stash := {}
		for i in flower_ids.size():
			stash[flower_ids[i]] = 6 + i * 7
		for id in SeedCatalog.all_type_ids().slice(0, 12):
			if not stash.has(id):
				stash[id] = 9
		_gs.set("garden_crystal_stash", stash)
		var ext_seen: Variant = _gs.get("flower_extra_domain")
		if ext_seen != null:
			(ext_seen as Object).set("seen", {})
		camp.call("_on_tab_pressed", "seeds")
		camp.call("refresh_for_meta_hub")
		await _frames(20)
		await _sample("camp_dot_idle", 5.0)
		var rm_before := bool(_gs.get("reduce_motion"))
		_gs.set("reduce_motion", true)
		camp.call("refresh_for_meta_hub")
		await _frames(10)
		await _sample("camp_dot_idle_rm", 5.0)
		_gs.set("reduce_motion", rm_before)
		camp.call("_on_tab_pressed", "flowers")
		camp.call("refresh_for_meta_hub")
		await _frames(20)
		var fscroll := camp.get("stash_scroll") as ScrollContainer
		await _sample("camp_flowers_scroll", 5.0, func(t: float) -> void:
			var span := maxf(1.0, fscroll.get_v_scroll_bar().max_value - fscroll.size.y)
			fscroll.scroll_vertical = int((0.5 - 0.5 * cos(t * 1.6)) * span))
		fscroll.scroll_vertical = 0
		var trade := camp.get_node("%ExchangeButton")
		var first_free := ""
		for id in SeedCatalog.all_type_ids().slice(0, 12):
			if not flower_ids.has(id):
				first_free = id
				break
		if not first_free.is_empty():
			_gs.set("garden_crystal_stash", {first_free: 400})
			camp.call("refresh_for_meta_hub")
			await _frames(10)
			camp.call("_on_crystal_chip_pressed", first_free)
			await _frames(2)
			trade.call("begin_press", true)
			trade.set_process(false)
			var interval := 1.0 / float(trade.get("auto_repeat_rate"))
			trade.call("_tick_repeat", float(trade.get("auto_repeat_delay")))
			await _sample("camp_flower_trade_hold", 4.0, func(_t: float) -> void:
				trade.call("_tick_repeat", interval))
			trade.call("end_press")
			trade.set_process(true)
		_gs.set("garden_crystal_stash", {})
	for page_scroll in [[MetaHubPages.COLLECTION, "journal_scroll"], [MetaHubPages.SHOP, "shop_scroll"]]:
		if not _wants(str(page_scroll[1]).split("_")[0]):
			continue
		hub.call("go_to_page", page_scroll[0], false)
		await _frames(20)
		var scroll := _first_scroll(_page(hub, page_scroll[0]))
		if scroll == null:
			continue
		await _sample(str(page_scroll[1]), 5.0, func(t: float) -> void:
			var span := maxf(1.0, scroll.get_v_scroll_bar().max_value - scroll.size.y)
			scroll.scroll_vertical = int((0.5 - 0.5 * cos(t * 1.6)) * span))
	if _wants("journal"):
		# Zlatni okvir (settings_fixes · A): prozor + 4 poklopca; skrol mijenja samo listu i grabber.
		var cos: Object = _gs.get("cosmetics")
		var owned: Dictionary = (cos.get("owned") as Dictionary).duplicate()
		owned["journal_gold"] = true
		cos.set("owned", owned)
		_gs.call("equip_cosmetic", "journal_gold")
		hub.call("go_to_page", MetaHubPages.COLLECTION, false)
		await _frames(30)
		# U4: Journal nema %ListScroll — skrol stranice Albuma (prvi vidljivi ScrollContainer).
		var gscroll := _first_scroll(_page(hub, MetaHubPages.COLLECTION))
		await _sample("journal_scroll_gold", 5.0, func(t: float) -> void:
			if gscroll == null:
				return
			var span := maxf(1.0, gscroll.get_v_scroll_bar().max_value - gscroll.size.y)
			gscroll.scroll_vertical = int((0.5 - 0.5 * cos(t * 1.6)) * span))
		_gs.call("unequip_cosmetic", "journal_frame")
	if _wants("settings"):
		await _settings_suite(hub)
	if _wants("arena"):
		await _arena_suite(hub)
	hub.queue_free()
	await _frames(4)


## Settings (settings_fixes · D): ulaz / izlaz (0,24 / 0,20 s) svakih 0,8 s, pa vučenje
## slidera (fill.scale + thumb.position, bez ponovnog crtanja) i skrol liste.
func _settings_suite(hub: Node) -> void:
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	var so := {"next": 0.0}
	await _sample("settings_open_close", 6.0, func(t: float) -> void:
		if t < float(so["next"]):
			return
		so["next"] = t + 0.8
		var open: Node = hub.get_node_or_null("SettingsScreen")
		if open != null and bool(open.call("is_showing")):
			open.call("close")
		elif open == null or not (open as Control).visible:
			hub.call("_on_settings_pressed"))
	await create_timer(0.5).timeout
	var shown: Node = hub.get_node_or_null("SettingsScreen")
	if shown == null or not (shown as Control).visible:
		hub.call("_on_settings_pressed")
		await create_timer(0.5).timeout
	var screen: Node = hub.get_node_or_null("SettingsScreen")
	if screen == null:
		return
	await _sample("settings_slider_drag", 4.0, func(t: float) -> void:
		screen.call("_on_slider", int(50.0 + 50.0 * sin(t * 3.0)), "music"))
	var body := screen.get_node("ScrollBody") as ScrollContainer
	await _sample("settings_scroll", 4.0, func(t: float) -> void:
		var span := maxf(1.0, body.get_v_scroll_bar().max_value - body.size.y)
		body.scroll_vertical = int((0.5 - 0.5 * cos(t * 1.6)) * span))
	screen.call("close")
	await create_timer(0.5).timeout


func _first_scroll(page: Node) -> ScrollContainer:
	if page == null:
		return null
	for n in page.find_children("*", "ScrollContainer", true, false):
		if (n as ScrollContainer).is_visible_in_tree():
			return n
	return null


func _arena_suite(hub: Node) -> void:
	hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _frames(20)
	var ctrl := _arena_ctrl(hub)
	if ctrl == null:
		push_error("perf_suite: arena controller missing")
		return
	await _sample("arena_idle_empty", 2.0)
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	ctrl.call("_refresh_bag")
	await _sample("arena_pour", 2.5, _once(func() -> void: ctrl.call("_on_bag_clicked")))
	await _sample("arena_field_idle", 3.0)
	var ms := {"next": 0.0}
	await _sample("arena_merges", 8.0, func(t: float) -> void:
		if t >= ms["next"]:
			ms["next"] = t + 0.35
			if not _merge_one(ctrl):
				_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
				ctrl.call("_refresh_bag")
				ctrl.call("_on_bag_clicked"))
	var dr := {"chip": null}
	await _sample("arena_drag_hold", 3.0, func(t: float) -> void:
		var chips: Array = ctrl.get("_chips")
		if dr["chip"] == null and not chips.is_empty():
			dr["chip"] = chips[0]
			(dr["chip"] as Node).call("_begin_drag", Vector2(60, 60))
		var c: Control = dr["chip"]
		if c != null and is_instance_valid(c):
			c.call("set_center", Vector2(540, 800) + Vector2(cos(t * 3.0), sin(t * 2.0)) * 260.0))
	if dr["chip"] != null and is_instance_valid(dr["chip"]):
		(dr["chip"] as Node).call("_end_drag")
	var pest: Node = ctrl.get("_pest")
	if pest != null:
		await _sample("arena_muncher_eats", 5.0, _once(func() -> void: pest.call("on_seeds_poured", true)))
	await _sample("arena_leftover_vacuum", 3.0, _once(func() -> void:
		if ctrl.has_method("_resolve_stranded_t2"):
			ctrl.call("_resolve_t3_starved_types")
			ctrl.call("_resolve_stranded_t2")))


func _once(f: Callable) -> Callable:
	var st := {"done": false}
	return func(_t: float) -> void:
		if not st["done"]:
			st["done"] = true
			f.call()


## Jedan stvarni merge: drag čipa na par istog tipa i tiera, pa release (combo, T3 trenutak…).
func _merge_one(ctrl: Node) -> bool:
	var chips: Array = ctrl.get("_chips")
	var by_key := {}
	for c in chips:
		if not is_instance_valid(c) or int(c.get("tier")) >= 3:
			continue
		var key := "%s_%d" % [c.get("type_id"), int(c.get("tier"))]
		if by_key.has(key):
			var a: Node = c
			var b: Node = by_key[key]
			a.call("_begin_drag", Vector2(60, 60))
			a.call("set_center", (b.call("get_center") as Vector2) + Vector2(12, 0))
			a.call("_end_drag")
			return true
		by_key[key] = c
	return false


## Endless run Country Blooma od sata `start_sec` (Endless config i gustoća staze idu po satu).
## Pip ne pada (prepreka odspojena), traka se mijenja svakih 0,7 s; na kraju je run opet level.
func _endless_sample(label: String, start_sec: float) -> void:
	_gs.set("active_season_id", "country_bloom")
	_gs.set("run_is_endless", true)
	_gs.set("endless_start_sec", start_sec)
	_gs.call("begin_fresh_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	_host.add_child(run)
	await _frames(30)
	var player: Node = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	var rs := {"next": 0.0, "dir": 1}
	await _sample(label, 10.0, func(t: float) -> void:
		if t >= rs["next"]:
			rs["next"] = t + 0.7
			var lane := int(player.get("lane_index")) + int(rs["dir"])
			if lane < 0 or lane > 2:
				rs["dir"] = -int(rs["dir"])
				lane = int(player.get("lane_index")) + int(rs["dir"])
			player.set("lane_index", lane)
			player.call("_apply_lane", true))
	print("PERF_RUN %s clock %.1f s (start %.0f s)" % [label, float(run.get("elapsed")), start_sec])
	run.queue_free()
	await _frames(3)
	_gs.set("run_is_endless", false)
	_gs.set("endless_start_sec", 0.0)


## Hub je već oslobođen na kraju _hub_suite; u root modu root nosi i autoloade — ne dirati.
func _run_suite() -> void:
	await _frames(3)
	_gs.set("active_season_id", "country_bloom")
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	_host.add_child(run)
	await _frames(30)
	if _wants("run"):
		run.set("_next_bush_at", 1.0)
		var player: Node = run.get_node("Player")
		# Bez pada: prepreka ne smije prekinuti mjerenje (go_to_scene bi zamijenio root).
		var hit := Callable(run, "_on_player_hit_obstacle")
		if player.is_connected("hit_obstacle", hit):
			player.disconnect("hit_obstacle", hit)
		var rs := {"next": 0.0, "dir": 1}
		await _sample("run_play", 12.0, func(t: float) -> void:
			if t >= rs["next"]:
				rs["next"] = t + 0.7
				var lane := int(player.get("lane_index")) + int(rs["dir"])
				if lane < 0 or lane > 2:
					rs["dir"] = -int(rs["dir"])
					lane = int(player.get("lane_index")) + int(rs["dir"])
				player.set("lane_index", lane)
				player.call("_apply_lane", true))
		var ps := {"next": 0.0, "open": false}
		await _sample("run_pause_modal", 4.0, func(t: float) -> void:
			if t >= ps["next"]:
				ps["next"] = t + 0.8
				run.call("_on_keep_running" if ps["open"] else "_on_pause_pressed")
				ps["open"] = not ps["open"])
		if bool(ps["open"]):
			run.call("_on_keep_running")
			run.call("skip_resume_countdown")
	run.queue_free()
	await _frames(3)
	if _wants("run"):
		# Najteža sezona za run (zvjezdana prašina + čestice).
		_gs.set("active_season_id", "starfall_glade")
		_gs.call("begin_campaign_run")
		var run2 := (load(RUN_SCENE) as PackedScene).instantiate()
		_host.add_child(run2)
		await _frames(30)
		var p2: Node = run2.get_node("Player")
		var hit2 := Callable(run2, "_on_player_hit_obstacle")
		if p2.is_connected("hit_obstacle", hit2):
			p2.disconnect("hit_obstacle", hit2)
		await _sample("run_play_starfall", 8.0)
		run2.queue_free()
		await _frames(3)
		_gs.set("active_season_id", "country_bloom")
	# FPS b24 krug 6: Endless rano / srednje / kasno — sat 0:00, 2:00 (start Briska, gušća staza)
	# i 5:00. Ista traka svakih 0,7 s kao run_play.
	for spec in [["run_early", 0.0], ["run_mid", 120.0], ["run_late", 300.0]]:
		if _wants(str(spec[0])):
			await _endless_sample(str(spec[0]), float(spec[1]))
	if _wants("loot"):
		_gs.call("finish_run", {"clover": 6, "daisy": 3}, 24, false, 60.0)
		var loot := (load(LOOT_SCENE) as PackedScene).instantiate()
		_host.add_child(loot)
		await _sample("loot_screen", 4.0)
		loot.queue_free()
		await _frames(3)
