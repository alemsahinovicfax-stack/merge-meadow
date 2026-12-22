extends SceneTree

## Build 22 P1 (izmjena 14): slike Run HUD-a za izbor smjera — sadašnji HUD („before“) i smjerovi A / B / C
## na istom kadru runa: početak / sredina / kraj levela, low (kraj blizu), Endless; 16:9 i 20:9.
## Prozor je samo nosač renderera (van ekrana, 64×64); slike idu u $MM_OUT (ili %TEMP%/mm_design/b22_hud).
## Pokretanje BEZ --headless:
##   godot --path game --rendering-driver opengl3 -s res://scripts/dev/run_hud_dirs_capture.gd
## MM_DIRS=before,a,b,c (zadano sve) · MM_VPS=1080x1920,1080x2400 (zadano oba).

## Smjerovi se učitavaju tek u _run (poslije autoloada): skripta ih kompajlira prije GameState.
var _dirs: GDScript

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


func _shot(file: String, dir_id: String, endless: bool, progress: float) -> void:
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
	run.set("_state", 2)
	if endless:
		run.set("elapsed", 74.0)
	else:
		run.set("elapsed", float(_gs.call("get_run_duration")) * progress)
	run.set("coin_count", 23)
	run.set("seeds_by_type", {"clover": 4, "daisy": 2})
	run.call("_update_hud")
	if dir_id != "before":
		_dirs.call("apply", run, dir_id, progress, endless)
	await _frames(6)
	await _capture(_out.path_join(file))


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_design").path_join("b22_hud")
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = get_root().get_node("GameState")
	_dirs = load("res://scripts/dev/run_hud_dirs.gd") as GDScript
	_gs.set("skip_debug_season_unlock", true)
	var dirs := OS.get_environment("MM_DIRS")
	var dir_list := (dirs if not dirs.is_empty() else "before,a,b,c").split(",")
	var vps := OS.get_environment("MM_VPS")
	var vp_list := (vps if not vps.is_empty() else "1080x1920,1080x2400").split(",")
	_svp = SubViewport.new()
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	var states := [["start", false, 0.03], ["mid", false, 0.5], ["end", false, 0.93], ["low", false, 0.86], ["endless", true, 0.0]]
	for vp in vp_list:
		var wh := vp.split("x")
		_svp.size = Vector2i(int(wh[0]), int(wh[1]))
		for d in dir_list:
			for st in states:
				await _shot("%s_%s_%s.png" % [d, wh[1], st[0]], d, bool(st[1]), float(st[2]))
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)
