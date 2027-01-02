extends SceneTree

## Build 22 P13: slike Pipa na mjestima gdje je ostao stari crtež (pip_idle.svg), za
## prije / poslije. Isti fajl radi i na starom i na novom kodu (samo pozivi kroz call/get).
##   MM_PART=rail (default; i „all") — Pip na progress traci runa, 4 skina (classic, Blossom, Sky,
##   Sir Pip). Dio „pill" (dugme „ko trči" u Ormaru) je izbačen 2026-12-31 s drugim pratiocem.
## PNG ide u $MM_OUT s prefiksom $MM_TAG (npr. prije / poslije). Pokretanje BEZ --headless,
## prozor van ekrana (-12000,-12000), --audio-driver Dummy.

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
	await _clear()
	CampSmokeUtil.restore_save(self, _backup)
	print("P13 capture done")
	quit(0)
