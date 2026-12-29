extends SceneTree

## Build 24 · § 12.6 (I5) — cijena motiva plaćene teme (A/B). Pravi hub, FPS bez ograničenja i bez
## vsynca, dva ekrana na kojima se motiv crta svaki put kad se kartica crta:
##   home   Home, tab Themes, kartica Moonlit Warren (kupljena)
##   camp   Camp, kartica nudi Moonlit Warren (nekupljena)
## Za svaki ekran: motiv isključen (ThemeMotif.enabled = false) / uključen, 3 kruga × MM_SEC
## (default 20 s), naizmjenično, jer laptop nije miran. Kartice se na svakom frejmu crtaju iznova
## (queue_redraw), da se cijena crtanja medaljona vidi i kad kartica inače miruje.
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 506x900 -s res://scripts/dev/premium_motif_bench.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PAID := ["moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]

var SEC := float(OS.get_environment("MM_SEC")) if OS.get_environment("MM_SEC") != "" else 20.0
## MM_ONLY=home | camp — samo jedan ekran; MM_ROUNDS — broj krugova (default 3).
var ONLY := OS.get_environment("MM_ONLY")
var ROUNDS := int(OS.get_environment("MM_ROUNDS")) if OS.get_environment("MM_ROUNDS") != "" else 3
var _backup := ""
var _gs: Node
var _hub: Node
var _motif: Script
var _results := {}


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_backup = CampSmokeUtil.backup_save()
	_motif = load("res://scripts/visual/ui_theme_motif.gd")
	_gs = root.get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	_gs.call("reset_seasons_to_s1")
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	_gs.call("grant_paid_season", "moonlit_warren")
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = current_scene
	print("BENCH renderer %s  GPU %s  window %s" % [RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size())])
	# Home: kartica Moonlit Warren.
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	var home: Node = _page(MetaHubPages.MAIN)
	_gs.call("set_paid_strip_focus", "moonlit_warren")
	_gs.call("set_home_band", "paid")
	home.call("refresh_for_meta_hub")
	await _wait(1.5)
	var stage: Control = home.get_node("%SeasonStage")
	var content: Control = stage.call("get_card_content")
	# Prvo rasterizovanje crteža nije cijena frejma u igri (keš).
	_motif.call("texture", "moonlit_warren", 40)
	for round in (ROUNDS if ONLY != "camp" else 0):
		await _measure("home · motif off", content, false)
		await _measure("home · motif on", content, true)
	# Camp: ponuda Moonlit Warren (nekupljena).
	_gs.call("clear_owned_paid_seasons")
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	var camp: Node = _page(MetaHubPages.CAMP)
	camp.call("refresh_for_meta_hub")
	await _wait(1.5)
	var card: Control = camp.get_node("%SeasonLinkCard")
	for round in (ROUNDS if ONLY != "home" else 0):
		await _measure("camp · motif off", card, false)
		await _measure("camp · motif on", card, true)
	print("BENCH ---- averages over %d rounds (%.0f s each state) ----" % [ROUNDS, SEC * ROUNDS])
	var base := 0.0
	for label in _results:
		var r: Array = _results[label]
		var avg := 0.0
		var worst := 0.0
		var p95 := 0.0
		for e in r:
			avg += float(e[0])
			worst = maxf(worst, float(e[1]))
			p95 += float(e[2])
		avg /= r.size()
		if label.ends_with("off"):
			base = avg
		print("BENCH %-24s avg %6.3f ms (%+.3f)  p95 %6.2f ms  worst %6.2f ms" % [
			label, avg, avg - base, p95 / r.size(), worst])
	_motif.set("enabled", true)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _measure(label: String, canvas: CanvasItem, on: bool) -> void:
	_motif.set("enabled", on)
	canvas.queue_redraw()
	await _frames(10)
	var times: Array[int] = []
	var last := Time.get_ticks_usec()
	var start := last
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		canvas.queue_redraw()
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
	var total := 0
	for t in times:
		total += t
	var sorted := times.duplicate()
	sorted.sort()
	var avg := total / 1000.0 / times.size()
	var p95: float = float(sorted[int(sorted.size() * 0.95)]) / 1000.0
	var worst: float = float(sorted[sorted.size() - 1]) / 1000.0
	print("BENCH %-24s avg %6.3f ms  p95 %6.2f ms  worst %6.2f ms  frames %d" % [label, avg, p95, worst, times.size()])
	if not _results.has(label):
		_results[label] = []
	(_results[label] as Array).append([avg, worst, p95])
