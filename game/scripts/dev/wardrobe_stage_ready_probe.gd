extends SceneTree

## Bina Looksa (Ormar ili pop-up Shop › Looks): koliko joj treba da se napuni poslije otvaranja i na šta
## čeka (slike bine, atlas Pipa, rig), plus cijena za ostatak igre: kad se run i loot scena (prewarm huba,
## FIX-TEL-6c) učitaju i zadrže, i koliko kasni prvi run pokrenut odmah poslije zatvaranja (greske-katalog
## #517). Obučen Frost Pip, otvaranje usred prewarma, zatvaranje 2 s poslije otvaranja, pa run.
## MM_PROBE_MODE = "wardrobe" (default: polje sezone, pa Ormar na Pipu) ili "looks" (Shop › Looks, pop-up
## Frost Pipa). MM_PROBE_FIXED_CLOSE=1: zatvori na 2 s i kad bina nije spremna (pošteno poređenje starta runa
## sa i bez popravke: Play u istom trenutku). Ispis: promjene po frejmu + red PROBE_SUM. Pravi prozor van ekrana ili headless; save je
## APPDATA kopija. Bez statičkih tipova za klase koje vide GameState (-s skripta, greske-katalog #250).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SKIN_ITEM := "pip_frost"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const LOOT_SCENE := "res://scenes/ui/loot_screen.tscn"
const CLOSE_AFTER_MSEC := 2000

var _gs: Node
var _router: Node
var _up: Script
var _bl: Script
var _usl: Script
var _t_hub := 0
var _t0 := 0
var _last := {}
var _state := {}
var _abs := {}
var _watching := true


func _initialize() -> void:
	call_deferred("_run")


func _ms() -> int:
	return Time.get_ticks_msec() - _t0


func _abs_ms() -> int:
	return Time.get_ticks_msec() - _t_hub


func _note(what: String, value: Variant) -> void:
	var s := str(value)
	if str(_last.get(what, "<none>")) == s:
		return
	_last[what] = s
	print("%6d ms  %s = %s" % [_ms(), what, s])


## Cijelo vrijeme od učitavanja huba: kad se run / loot scena učitaju (thread) i kad ih SceneRouter zadrži.
func _watch_prewarm() -> void:
	while _watching:
		for path: String in [RUN_SCENE, LOOT_SCENE]:
			var tag := path.get_file().get_basename()
			if not _abs.has(tag + "_kept") and bool(_router.call("is_kept", path)):
				_abs[tag + "_kept"] = _abs_ms()
			if not _abs.has(tag + "_loaded") and (_bl.get("_paths") as Dictionary).has(path) \
					and ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_abs[tag + "_loaded"] = _abs_ms()
		await process_frame


func _snapshot(sp: Node, key: String, paths: Array[String]) -> bool:
	var atlas: Dictionary = _up.get("_atlas")
	_note("atlas ready", atlas.has(key))
	var loaded := 0
	for p in paths:
		if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			loaded += 1
	_note("stage images not in progress", "%d / %d" % [loaded, paths.size()])
	_note("BackgroundLoad in progress", _bl.call("in_progress"))
	var all: Dictionary = _bl.get("_paths")
	for path in all:
		var st := ResourceLoader.load_threaded_get_status(path)
		var was: int = int(_state.get(path, -1))
		if was == ResourceLoader.THREAD_LOAD_IN_PROGRESS and st != was:
			print("%6d ms    loaded %s" % [_ms(), str(path).get_file() if str(path).length() < 60 else str(path).right(60)])
		_state[path] = st
	var ready := str(sp.get("_ready_key")) == key
	_note("stage ready", ready)
	return ready


func _setup_save() -> void:
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"pip_blossom": true, "pip_sky": true, "pip_frost": true, "pip_honey": true, "pip_lantern": true,
		"meadow_sunset": true, "meadow_lavender": true, "journal_gold": true,
		"trail_paper_lanterns": true, "trail_windmill": true, "trail_flower_arch": true})
	cos.set("equipped", {"pip_skin": SKIN_ITEM, "meadow_bg": "meadow_lavender", "journal_frame": "journal_gold"})
	cos.set("trail_on", [] as Array[String])
	cos.set("wardrobe_seen", 99)
	cos.set("looks_seen", CosmeticCatalog.catalog_version())


func _find_shop(n: Node) -> Node:
	if n.has_method("get_tab_bar") and n.has_method("page_node"):
		return n
	for ch in n.get_children():
		var f := _find_shop(ch)
		if f != null:
			return f
	return null


## Otvori binu u traženom načinu; vrati [bina (LookStagePip), zatvaranje (Callable)] ili [] ako ne uspije.
func _open_wardrobe(hub: Node) -> Array:
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await create_timer(0.8).timeout
	var page := hub.find_child("Page_%d" % MetaHubPages.MAIN, true, false) as Control
	var stage: Node = page.get_node_or_null("%SeasonStage")
	var sid := str(_gs.get("active_season_id"))
	stage.call("open_season_field", sid)
	var tw: Tween = stage.get("_field_tween")
	if tw:
		tw.kill()
	stage.call("_set_u", 1.0)
	stage.call("_on_field_tween_finished")
	await create_timer(1.2).timeout
	var ws: Node = page.get("wardrobe_sheet")
	_begin_open()
	ws.call("open", sid, false, "pip_skin")
	return [ws.get("_stage_pip"), func() -> void: ws.call("close", false)]


func _open_looks(hub: Node) -> Array:
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	var shop: Node = null
	var looks: Node = null
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 15000:
		await process_frame
		shop = _find_shop(hub)
		if shop != null:
			looks = shop.call("_page", "looks") as Node
			if looks != null and looks.has_method("get_sheet") and looks.call("get_sheet") != null:
				break
	if looks == null or looks.call("get_sheet") == null:
		print("wardrobe_stage_ready_probe: Shop › Looks did not build")
		return []
	shop.call("select_tab", "looks", false)
	await create_timer(1.2).timeout
	var sheet: Node = looks.call("get_sheet")
	_begin_open()
	looks.call("_open_sheet", SKIN_ITEM)
	return [sheet.get("stage"), func() -> void: sheet.call("close", false)]


func _begin_open() -> void:
	var atlas: Dictionary = _up.get("_atlas")
	var pending: Array[String] = []
	var all: Dictionary = _bl.get("_paths")
	for path in all:
		_state[path] = ResourceLoader.load_threaded_get_status(path)
		if int(_state[path]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			pending.append(str(path).get_file())
	print("wardrobe_stage_ready_probe: open at %d ms after hub load · atlases %s · still loading (%d): %s" % [
		_abs_ms(), str(atlas.keys()), pending.size(), str(pending)])
	_abs["open"] = _abs_ms()
	_t0 = Time.get_ticks_msec()
	_last.clear()


func _run() -> void:
	_gs = root.get_node("GameState")
	_router = root.get_node("SceneRouter")
	_up = load("res://scripts/visual/ui_pip.gd") as Script
	_bl = load("res://scripts/visual/background_load.gd") as Script
	_usl = load("res://scripts/visual/ui_shop_looks.gd") as Script
	var mode := OS.get_environment("MM_PROBE_MODE")
	var fixed_close := OS.get_environment("MM_PROBE_FIXED_CLOSE") == "1"
	if mode.is_empty():
		mode = "wardrobe"
	_setup_save()
	_t_hub = Time.get_ticks_msec()
	_t0 = _t_hub
	print("wardrobe_stage_ready_probe: mode %s · hub load" % mode)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	var hub: Node = null
	while hub == null or not hub.is_node_ready():
		await process_frame
		hub = current_scene
	_watch_prewarm()
	await create_timer(2.5).timeout
	var key := str(_usl.call("skin_key", SKIN_ITEM))
	var dir := str(_usl.call("stage_dir"))
	var paths: Array[String] = []
	for layer in ["sky", "back", "front"]:
		paths.append(dir.path_join("stages/%s/%s.png" % [key, layer]))
	var opened: Array = []
	if mode == "looks":
		opened = await _open_looks(hub)
	else:
		opened = await _open_wardrobe(hub)
	if opened.is_empty():
		quit(1)
		return
	var sp: Node = opened[0]
	var close_fn: Callable = opened[1]
	var frames := 0
	var slow := 0
	var worst := 0.0
	var prev := Time.get_ticks_usec()
	var ready_ms := -1
	while _ms() < 20000:
		if _snapshot(sp, key, paths) and ready_ms < 0:
			ready_ms = _ms()
			print("wardrobe_stage_ready_probe: stage READY after %d ms · %d frames · worst frame %.1f ms · frames over 50 ms %d" % [
				ready_ms, frames, worst, slow])
		if (ready_ms >= 0 or fixed_close) and _ms() >= CLOSE_AFTER_MSEC:
			break
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - prev) / 1000.0
		prev = now
		frames += 1
		worst = maxf(worst, dt)
		if dt > 50.0:
			slow += 1
	if ready_ms < 0:
		print("wardrobe_stage_ready_probe: stage NOT READY after %d ms" % _ms())
		if fixed_close:
			ready_ms = -2
	close_fn.call()
	await create_timer(0.5).timeout
	# Prvi run odmah poslije zatvaranja (isti put kao Play: SceneRouter.change_to → zadržana scena ili load).
	var kept_at_play := bool(_router.call("is_kept", RUN_SCENE))
	_abs["play"] = _abs_ms()
	_gs.call("begin_campaign_run")
	var t_play := Time.get_ticks_msec()
	_router.call("change_to", RUN_SCENE)
	var run_ms := -1
	while Time.get_ticks_msec() - t_play < 30000:
		await process_frame
		var cs := current_scene
		if cs != null and cs.has_method("start_run") and bool(cs.get("_world_ready")):
			run_ms = Time.get_ticks_msec() - t_play
			break
	_watching = false
	print("PROBE_SUM fixed_close=%s mode=%s stage_ready_ms=%d open_abs=%d run_loaded_abs=%d run_kept_abs=%d loot_loaded_abs=%d loot_kept_abs=%d play_abs=%d kept_at_play=%s run_start_ms=%d" % [
		str(fixed_close), mode, ready_ms, int(_abs.get("open", -1)), int(_abs.get("run_scene_loaded", -1)), int(_abs.get("run_scene_kept", -1)),
		int(_abs.get("loot_screen_loaded", -1)), int(_abs.get("loot_screen_kept", -1)), int(_abs.get("play", -1)),
		str(kept_at_play), run_ms])
	await create_timer(0.5).timeout
	quit(0 if ready_ms != -1 and run_ms >= 0 else 1)
