extends SceneTree

## Dev (optimizacija memorije, odluka U1 u docs/05-technical/optimizacija-memorija-start-paket.md § 8):
## prelaz hub → run PRAVOM putanjom igre. Hub je current_scene u glavnom prozoru, Play ide kroz
## main_menu._start_run() → SceneRouter.change_to(SCENE_RUN), kao tap. Po frejmu (poslije crtanja) od
## tapa do 45 frejmova poslije runa: static (trenutno i vrh procesa), teksture, čvorovi, current_scene.
## Vrh procesa raste samo kad ga nešto pređe: ako prelaz ne pređe vrh iz boota, hub + run u istom
## trenutku nisu najveća memorija igre. MM_OUT=putanja.json.
## Video (Godot Movie Maker, van ekrana, bez zvuka; REC_IN / REC_OUT = sekunde videa za ffmpeg rez):
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 540x960 --write-movie out.avi --fixed-fps 30 -s res://scripts/dev/hub_run_transition_bench.gd
## Save: CampSmokeUtil backup/restore; pokretati s APPDATA kopijom (run_bench.ps1 -Script).

const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const SETTLE_CAP_S := 30.0
const AFTER_FRAMES := 45

var _backup := ""
var _rows: Array[String] = []
var _out := {}
var _t0 := 0
var _frames_after_run := -1
var _max_static := 0.0
var _max_static_label := ""
var _trace := false
var _first_run_frame_ms := -1
var _printed := 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _mb(bytes: float) -> float:
	return bytes / 1048576.0


func _print(row: String) -> void:
	print(row)
	_rows.append(row)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _hub_settled(hub: Node) -> bool:
	var loaded: Array = hub.get("_pages_loaded")
	var settings: Variant = hub.get("_settings")
	return loaded.count(false) == 0 and settings != null and not bool(settings.call("is_building"))


func _find_method(from: Node, method: String) -> Node:
	if from.has_method(method):
		return from
	for n in from.find_children("*", "", true, false):
		if n.has_method(method):
			return n
	return null


func _movie_sec() -> float:
	return float(Engine.get_frames_drawn()) / 30.0


func _mem_row(label: String) -> Dictionary:
	var m := {
		"static": _mb(OS.get_static_memory_usage()),
		"peak": _mb(OS.get_static_memory_peak_usage()),
		"tex": _mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	}
	_print("TRANS %-12s static %6.1f MB  vrh %6.1f MB  teksture %6.1f MB  čvorova %5d" % [label, m.static, m.peak, m.tex, m.nodes])
	return m


## Poslije svakog nacrtanog frejma od tapa: šta je na ekranu i koliko memorije.
func _on_post_draw() -> void:
	if not _trace:
		return
	var cs := current_scene
	var name := "—" if cs == null else cs.scene_file_path.get_file().get_basename()
	if name.is_empty() and cs != null:
		name = cs.name
	var is_run := cs != null and cs.scene_file_path == RUN_SCENE and cs.is_node_ready()
	if is_run and _first_run_frame_ms < 0:
		_first_run_frame_ms = Time.get_ticks_msec() - _t0
	var st := _mb(OS.get_static_memory_usage())
	var row := "FRAME %+6d ms  scena %-14s static %6.1f MB  vrh %6.1f MB  teksture %6.1f MB  čvorova %5d" % [
		Time.get_ticks_msec() - _t0, name, st, _mb(OS.get_static_memory_peak_usage()),
		_mb(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
	if _frames_after_run < 12 and _printed < 60:
		_printed += 1
		_print(row)
	if st > _max_static:
		_max_static = st
		_max_static_label = row
	if is_run:
		_frames_after_run += 1


func _run() -> void:
	var gs := root.get_node("GameState")
	gs.set("skip_debug_season_unlock", true)
	gs.set("tutorial_complete", true)
	gs.set("reduce_motion", false)
	gs.set("wallet_coins", 420)
	gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	var router := root.get_node("SceneRouter")
	change_scene_to_packed(router.call("packed", HUB_SCENE) as PackedScene)
	await _frames(3)
	var hub := current_scene
	var t_hub := Time.get_ticks_msec()
	while not _hub_settled(hub) and Time.get_ticks_msec() - t_hub < int(SETTLE_CAP_S * 1000.0):
		await process_frame
	await _frames(90)
	var menu := _find_method(hub, "_start_run")
	if menu == null:
		_print("GREŠKA: main_menu._start_run nije nađen")
		_finish(1)
		return
	gs.call("set_active_season", "country_bloom")
	# Play na Homeu prvo otvara polje sezone (SeasonStage); run kreće s polja.
	var stage := _find_method(hub, "open_season_field")
	if stage != null:
		stage.call("open_season_field", "country_bloom")
	await _frames(120)
	if not bool(gs.get("home_season_field_open")):
		_print("GREŠKA: polje sezone nije otvoreno — _start_run ne bi krenuo")
		_finish(1)
		return
	_out["home"] = _mem_row("home")

	RenderingServer.frame_post_draw.connect(_on_post_draw)
	_print("REC_IN=%.2f" % maxf(0.0, _movie_sec() - 0.5))
	_t0 = Time.get_ticks_msec()
	_trace = true
	menu.call("_start_run")
	var t_cap := Time.get_ticks_msec()
	while _frames_after_run < AFTER_FRAMES and Time.get_ticks_msec() - t_cap < 20000:
		await process_frame
	_trace = false
	_print("REC_OUT=%.2f" % _movie_sec())
	_print("MAX static u prelazu (po frejmu): %s" % _max_static_label.strip_edges())
	_print("PRVI frejm runa %d ms od tapa" % _first_run_frame_ms)
	_out["max_static_frame"] = _max_static
	_out["first_run_frame_ms"] = _first_run_frame_ms
	_out["run"] = _mem_row("run")
	_finish(0)


func _finish(code: int) -> void:
	print("---- HUB → RUN SUMMARY ----")
	for r in _rows:
		print(r)
	var out_path := OS.get_environment("MM_OUT")
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_out, "  "))
			f.close()
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)
