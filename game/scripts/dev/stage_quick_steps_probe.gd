extends SceneTree

## Bina Looksa poslije brzih ‹ › (N-75, greske-katalog #527): pop-up Shop › Looks za Frost Pipa, bina
## spremna, pa 8 tapova (razmak MM_STEP_MSEC, default 120 ms): ‹ pa 7 × ›. Lista ima 8 skinova, pa bi 8 × ›
## vratilo na Frost (već spreman); ovako zadnji skin nije bio viđen, a usput se prođe i povratak na Frost. Mjeri od zadnjeg tapa: kad je atlas Pipa
## zadnjeg skina spreman, kad bina pokaže zadnji skin, najgori frejm, koliko atlasa Pipa je rađeno na glavnom
## threadu (UiPip._main_raster: posao je čekao nit duže od 1,2 s) i koliko je poslova bine dobilo nit.
## MM_PROBE_MODE = "looks" (default) ili "wardrobe" (Ormar: 8 brzih Wear na kartice skinova, Ormar.pick).
## Pravi prozor van ekrana (put PriorityLoad s niti); save je APPDATA kopija. Bez statičkih tipova za klase
## koje vide GameState (-s skripta, greske-katalog #250). Ispis: red PROBE_SUM.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SKIN_ITEM := "pip_frost"
const DELTAS := [-1, 1, 1, 1, 1, 1, 1, 1]
const OWNED_SKINS := ["pip_blossom", "pip_sky", "pip_frost", "pip_honey", "pip_lantern", "pip_knight",
	"pip_acorn", "pip_gardener"]

var _gs: Node
var _up: Script
var _pl: Script
var _usl: Script


func _initialize() -> void:
	call_deferred("_run")


func _setup_save() -> void:
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	var cos: Object = _gs.get("cosmetics")
	var owned := {"meadow_lavender": true, "journal_gold": true}
	for s: String in OWNED_SKINS:
		owned[s] = true
	cos.set("owned", owned)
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


## Stari PriorityLoad nema brojač (−1). Statičku funkciju skripte has_method ne vidi: lista metoda.
func _started() -> int:
	for d: Dictionary in _pl.get_script_method_list():
		if str(d.get("name", "")) == "started_count":
			return int(_pl.call("started_count"))
	return -1


func _until(cond: Callable, msec: int) -> int:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < msec:
		if bool(cond.call()):
			return Time.get_ticks_msec() - t0
		await process_frame
	return -1


## Pop-up Looksa: [bina, sheet] ili [].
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
		return []
	shop.call("select_tab", "looks", false)
	await create_timer(1.2).timeout
	var sheet: Node = looks.call("get_sheet")
	looks.call("_open_sheet", SKIN_ITEM)
	return [sheet.get("stage"), sheet]


## Ormar na Pipu: [bina, Ormar] ili [].
func _open_wardrobe(hub: Node) -> Array:
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await create_timer(0.8).timeout
	var page := hub.find_child("Page_%d" % MetaHubPages.MAIN, true, false) as Control
	var field: Node = page.get_node_or_null("%SeasonStage")
	var sid := str(_gs.get("active_season_id"))
	field.call("open_season_field", sid)
	var tw: Tween = field.get("_field_tween")
	if tw:
		tw.kill()
	field.call("_set_u", 1.0)
	field.call("_on_field_tween_finished")
	await create_timer(1.2).timeout
	var ws: Node = page.get("wardrobe_sheet")
	ws.call("open", sid, false, "pip_skin")
	return [ws.get("_stage_pip"), ws]


func _run() -> void:
	_gs = root.get_node("GameState")
	_up = load("res://scripts/visual/ui_pip.gd") as Script
	_pl = load("res://scripts/visual/priority_load.gd") as Script
	_usl = load("res://scripts/visual/ui_shop_looks.gd") as Script
	var mode := OS.get_environment("MM_PROBE_MODE")
	if mode.is_empty():
		mode = "looks"
	var step_ms := int(OS.get_environment("MM_STEP_MSEC")) if not OS.get_environment("MM_STEP_MSEC").is_empty() else 120
	_setup_save()
	print("stage_quick_steps_probe: mode %s · step %d ms · display %s · threads %s" % [mode, step_ms,
		DisplayServer.get_name(), str(_pl.get("use_threads"))])
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	var hub: Node = null
	while hub == null or not hub.is_node_ready():
		await process_frame
		hub = current_scene
	# Prewarm huba (run / loot scena) je gotov: mjeri se samo red bine i atlasa Pipa.
	await create_timer(6.0).timeout
	var opened: Array = []
	if mode == "looks":
		opened = await _open_looks(hub)
	else:
		opened = await _open_wardrobe(hub)
	if opened.is_empty():
		print("stage_quick_steps_probe: could not open the %s stage" % mode)
		quit(1)
		return
	var stage: Node = opened[0]
	var owner: Node = opened[1]
	var first_key := str(_usl.call("skin_key", SKIN_ITEM))
	if await _until(func() -> bool: return str(stage.get("_shown_key")) == first_key, 15000) < 0:
		print("stage_quick_steps_probe: the first skin never showed")
		quit(1)
		return
	await create_timer(1.5).timeout
	var raster_before := (_up.get("_main_raster") as Dictionary).size()
	var started_before := _started()
	var keys: Array[String] = []
	var worst := 0.0
	var slow := 0
	var prev := Time.get_ticks_usec()
	var t_seq := Time.get_ticks_msec()
	var t_last := 0
	var pos := OWNED_SKINS.find(SKIN_ITEM)
	for i in DELTAS.size():
		var d: int = DELTAS[i]
		if mode == "looks":
			owner.call("step", d)
			keys.append(str(stage.get("skin_key")))
		else:
			pos += d
			var item: String = OWNED_SKINS[posmod(pos, OWNED_SKINS.size())]
			owner.call("pick", "pip_skin", item)
			keys.append(str(_usl.call("skin_key", item)))
		t_last = Time.get_ticks_msec()
		if i == DELTAS.size() - 1:
			break
		while Time.get_ticks_msec() - t_last < step_ms:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - prev) / 1000.0)
			if (now - prev) / 1000.0 > 50.0:
				slow += 1
			prev = now
	var last := keys[-1]
	var seq_ms := t_last - t_seq
	var atlas_ms := -1
	var ready_ms := -1
	while Time.get_ticks_msec() - t_last < 20000 and ready_ms < 0:
		var atlas: Dictionary = _up.get("_atlas")
		if atlas_ms < 0 and atlas.has(last):
			atlas_ms = Time.get_ticks_msec() - t_last
		if str(stage.get("_shown_key")) == last:
			ready_ms = Time.get_ticks_msec() - t_last
			break
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - prev) / 1000.0)
		if (now - prev) / 1000.0 > 50.0:
			slow += 1
		prev = now
	var raster := (_up.get("_main_raster") as Dictionary).size() - raster_before
	var started := _started() - started_before if started_before >= 0 else -1
	var back := stage.get("_back") as Texture2D
	var right_art := back != null and back.resource_path.contains("/%s/" % last) and str((stage.get("actor") as Node).get("skin")) == last
	print("stage_quick_steps_probe: keys %s" % str(keys))
	print("PROBE_SUM mode=%s step_ms=%d last=%s seq_ms=%d atlas_ms=%d ready_ms=%d worst_frame_ms=%.1f slow_frames=%d main_raster=%d stage_jobs_started=%d right_art=%s" % [
		mode, step_ms, last, seq_ms, atlas_ms, ready_ms, worst, slow, raster, started, str(right_art)])
	owner.call("close", false)
	await create_timer(0.5).timeout
	quit(0 if ready_ms >= 0 and right_art else 1)
