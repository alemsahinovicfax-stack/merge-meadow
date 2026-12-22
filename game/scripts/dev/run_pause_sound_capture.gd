extends SceneTree

## Build 22 P4 (izmjena 2): slike pauze s dugmetom „Sound" i ekrana zvuka iznad pauze — level i
## Endless, 16:9 i 20:9. Prozor je samo nosač renderera (van ekrana, 64×64); slike u $MM_OUT.
##   godot --path game --rendering-driver opengl3 -s res://scripts/dev/run_pause_sound_capture.gd

var _backup := ""
var _svp: SubViewport
var _out := ""
var _gs: Node


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	_svp.get_texture().get_image().save_png(path)
	print("captured ", path.get_file())


func _shots(h: String, endless: bool) -> void:
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)
	_gs.set("active_season_id", "country_bloom")
	_gs.set("tutorial_complete", true)
	if endless:
		_gs.call("begin_endless_run", 2)
	else:
		_gs.set("run_level", 12)
		_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(40)
	await create_timer(1.6).timeout
	run.set("coin_count", 23)
	run.set("seeds_by_type", {"clover": 4, "daisy": 2})
	run.call("_update_hud")
	run.call("_on_pause_pressed")
	await create_timer(0.6).timeout
	var tag := "endless" if endless else "level"
	await _capture(_out.path_join("pause_%s_%s.png" % [tag, h]))
	run.call("open_sound_settings")
	await create_timer(0.6).timeout
	await _capture(_out.path_join("sound_%s_%s.png" % [tag, h]))


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_design").path_join("b22_pause")
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_svp = SubViewport.new()
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	for vp: String in ["1080x1920", "1080x2400"]:
		var wh := vp.split("x")
		_svp.size = Vector2i(int(wh[0]), int(wh[1]))
		await _shots(wh[1], false)
		await _shots(wh[1], true)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)
