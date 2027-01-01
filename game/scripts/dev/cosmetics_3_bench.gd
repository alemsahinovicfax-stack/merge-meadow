extends SceneTree

## Build 24 · kozmetika paket 3 (slot Trail): FPS A/B u runu i memorija.
##  · RUN — run (Country Bloom, level 6) bez ukrasa i sa svakim od 6 ukrasa; ukras se drži na
##          ekranu skoro stalno (čim izađe, odmah novi) da se mjeri najgori slučaj. Medijan,
##          prosjek, najgori frejm, draw pozivi, udio frejmova s ukrasom na ekranu i memorija
##          tekstura. „Bez ukrasa" se mjeri na početku i na kraju (koliko šumi mjerenje).
##  · HUB — hub na Homeu gradi Shop (kartice Trail s pregledima), pa ulazak u Shop i skrol kroz
##          Looks: trzanje i memorija. A/B: MM_PACK3=0 izbaci paket 3 iz kataloga (svaki slučaj
##          u svom procesu).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000
##         -s res://scripts/dev/cosmetics_3_bench.gd
## MM_SECONDS = sekundi po mjerenju (default 6), MM_PART = run | hub (default run).
## Save se vraća na kraju (CampSmokeUtil); pokreći s APPDATA na kopiji.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const RUN_ITEMS := [
	"", "trail_flower_arch", "trail_paper_lanterns", "trail_windmill", "trail_crystal_post",
	"trail_scarecrow", "",
]

var SECONDS := float(OS.get_environment("MM_SECONDS")) if OS.get_environment("MM_SECONDS") != "" else 6.0
var _backup: String = ""
var _gs: Node


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(540, 960))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _equip_trail(item_id: String) -> void:
	var cos: Object = _gs.get("cosmetics")
	var owned := {}
	for iid in CosmeticCatalog.all_ids():
		owned[iid] = true
	cos.set("owned", owned)
	cos.set("equipped", {} if item_id.is_empty() else {"trail": item_id})
	# Trail v2: run čita uključene ukrase (trail_enabled), ne equipped.
	var on: Array[String] = []
	if not item_id.is_empty():
		on.append(item_id)
	cos.set("trail_on", on)
	cos.set("looks_seen", CosmeticCatalog.catalog_version())


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_gs = get_root().get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var part := OS.get_environment("MM_PART")
	if part.is_empty():
		part = "run"
	if part == "run":
		for iid: String in RUN_ITEMS:
			_equip_trail(iid)
			var run := await _run_scene("country_bloom")
			await _measure("RUN %s" % ("no decor" if iid.is_empty() else iid), run)
	if part == "hub":
		await _hub_part()
	_quit(0)


func _run_scene(season: String) -> Node:
	_gs.set("active_season_id", season)
	_gs.set("run_level", 6)
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	await _frames(40)
	var run := current_scene
	# Bench mjeri crtanje, ne igru: bez kraja runa od sudara.
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	await create_timer(1.0).timeout
	return run


## Medijan / prosjek / najgori frejm, draw pozivi, udio frejmova s ukrasom i memorija tekstura.
func _measure(label: String, run: Node) -> void:
	# Bez statičkog tipa RunTrailDecor (-s skripta se kompajlira prije autoloada).
	var decor: Node = run.get_node_or_null("TrailDecor")
	var dts: Array[int] = []
	var calls := 0.0
	var on := 0
	var start := Time.get_ticks_usec()
	var last := start
	while Time.get_ticks_usec() - start < int(SECONDS * 1000000.0):
		# Najgori slučaj: ukras stalno na ekranu (čim izađe, sljedeći odmah ulazi).
		if decor != null and bool(decor.call("has_decor")) and not bool(decor.call("is_active")):
			decor.set("_until_next", 0.0)
		await process_frame
		var now := Time.get_ticks_usec()
		dts.append(now - last)
		last = now
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		if decor != null and bool(decor.call("is_on_screen")):
			on += 1
	var n := dts.size()
	var total := 0
	var worst := 0
	for dt in dts:
		total += dt
		worst = maxi(worst, dt)
	dts.sort()
	var median := dts[n / 2] / 1000.0
	print("BENCH %-34s median %5.2f ms  avg %5.2f ms  worst %6.2f ms  draw calls %4.0f  decor on %3d %%  frames %5d  textures %5.1f MB" % [
		label, median, total / 1000.0 / n, worst / 1000.0, calls / n, 100 * on / maxi(1, n), n,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	])


func _hub_part() -> void:
	var pack3 := OS.get_environment("MM_PACK3") != "0"
	if not pack3:
		var f := FileAccess.open(CosmeticCatalog.PATH, FileAccess.READ)
		var cat := JSON.parse_string(f.get_as_text()) as Dictionary
		cat["items"] = (cat["items"] as Array).filter(func(it: Dictionary) -> bool: return str(it.get("slot", "")) != "trail")
		cat["slots"] = (cat["slots"] as Array).filter(func(sd: Dictionary) -> bool: return str(sd.get("id", "")) != "trail")
		CosmeticCatalog.load_from_dict(cat)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})
	cos.set("looks_seen", 0)
	print("BENCH HUB catalog items %d" % CosmeticCatalog.all_ids().size())
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	while current_scene == null or not current_scene.has_method("go_to_page"):
		await process_frame
	await _frames(2)
	await _spikes("HUB home, pages build (pack3=%s)" % pack3, 10.0)
	_mem("after Home (pack3=%s)" % pack3)
	var hub: Node = current_scene
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _spikes("HUB enter Shop (pack3=%s)" % pack3, 4.0)
	var shop: Node = null
	for nd in hub.find_children("*", "", true, false):
		if nd.has_method("page_node") and nd.has_method("get_cosmetic_card"):
			shop = nd
			break
	if shop != null:
		var page: ScrollContainer = shop.call("page_node", "looks")
		var scroll := func() -> void: page.scroll_vertical += 40
		await _spikes("HUB scroll Looks (pack3=%s)" % pack3, 6.0, scroll)
	_mem("after Shop (pack3=%s)" % pack3)


func _mem(label: String) -> void:
	print("BENCH MEM %-30s textures %6.1f MB  static %6.1f MB" % [
		label, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
	])


## Trzanje: najgori frejm, broj frejmova > 50 / 100 ms i vrijeme preko 16,7 ms.
func _spikes(label: String, seconds: float, tick: Callable = Callable()) -> void:
	var frames := 0
	var worst := 0
	var over50 := 0
	var over100 := 0
	var lost := 0
	var start := Time.get_ticks_usec()
	var last := start
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		if tick.is_valid():
			tick.call()
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := now - last
		last = now
		frames += 1
		worst = maxi(worst, dt)
		if dt > 50000:
			over50 += 1
		if dt > 100000:
			over100 += 1
		lost += maxi(0, dt - 16667)
	print("BENCH %-44s frames %4d  worst %7.1f ms  >50ms %3d  >100ms %3d  over budget %6.0f ms" % [
		label, frames, worst / 1000.0, over50, over100, lost / 1000.0
	])
