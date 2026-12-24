extends SceneTree

## Build 22 P13: slike Pipa na mjestima gdje je ostao stari crtež (pip_idle.svg), za
## prije / poslije. Isti fajl radi i na starom i na novom kodu (samo pozivi kroz call/get).
##   MM_PART=rail — Pip na progress traci runa, 4 skina (classic, Blossom, Sky, Sir Pip)
##   MM_PART=pill — Ormar: dugme „ko trči" (Pip | Mochi), 4 skina
##   MM_PART=all (default) — oboje
## PNG ide u $MM_OUT s prefiksom $MM_TAG (npr. prije / poslije). Pokretanje BEZ --headless,
## prozor van ekrana (-12000,-12000), --audio-driver Dummy.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SKINS := ["", "pip_blossom", "pip_sky", "pip_knight"]
const SKIN_NAMES := ["classic", "blossom", "sky", "knight"]

var _backup := ""
var _svp: SubViewport
var _out := ""
var _tag := ""
var _gs: Node


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _capture(file: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if crop.size.x > 0:
		img = img.get_region(crop)
	img.save_png(_out.path_join("%s_%s.png" % [_tag, file]))
	print("captured ", file)


func _equip(skin_id: String) -> void:
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"pip_blossom": true, "pip_sky": true, "pip_knight": true})
	cos.set("equipped", {} if skin_id.is_empty() else {"pip_skin": skin_id})
	if _gs.has_signal("cosmetics_changed"):
		_gs.emit_signal("cosmetics_changed", ["pip_skin"])


func _clear() -> void:
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)


func _rail_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	for i in SKINS.size():
		await _clear()
		_equip(str(SKINS[i]))
		_gs.set("active_season_id", "country_bloom")
		_gs.set("tutorial_complete", true)
		_gs.set("run_level", 12)
		_gs.call("begin_campaign_run")
		var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
		_svp.add_child(run)
		await _frames(40)
		await create_timer(1.6).timeout
		run.set("_state", 2)
		run.set("elapsed", float(_gs.call("get_run_duration")) * 0.40)
		run.call("_update_hud")
		var rail := run.get("progress_rail") as Control
		rail.call("reset")
		rail.call("set_progress", 0.40)
		await create_timer(1.2).timeout
		if rail.has_method("freeze_pip_time"):
			rail.call("freeze_pip_time", 2.0)
		await _frames(3)
		await _capture("rail_%s" % SKIN_NAMES[i], Rect2i(0, 700, 300, 560))
		await _capture("rail_%s_full" % SKIN_NAMES[i])


func _pill_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	await _clear()
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("set_active_season", "country_bloom")
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(hub)
	await _frames(30)
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	home.call("refresh_for_meta_hub")
	var w := home.get("wardrobe_sheet") as Node
	for i in SKINS.size():
		_equip(str(SKINS[i]))
		w.call("open", "country_bloom", false)
		await create_timer(1.0).timeout
		var pill := w.call("runner_pill", "pip") as Control
		var r := pill.get_global_rect().grow(24.0)
		var crop := Rect2i(int(r.position.x) - 260, int(r.position.y), int(r.size.x) + 300, int(r.size.y))
		crop = crop.intersection(Rect2i(Vector2i.ZERO, _svp.size))
		await _capture("pill_%s" % SKIN_NAMES[i], crop)
		w.call("close", false)
		await _frames(6)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_p13")
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "shot"
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = get_root().get_node("GameState")
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	var part := OS.get_environment("MM_PART")
	if part.is_empty():
		part = "all"
	if part == "rail" or part == "all":
		await _rail_part()
	if part == "pill" or part == "all":
		await _pill_part()
	await _clear()
	CampSmokeUtil.restore_save(self, _backup)
	print("P13 capture done")
	quit(0)
