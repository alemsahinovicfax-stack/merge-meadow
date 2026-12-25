extends SceneTree

## Build 24 #14 / #17 / #18 (docs/06-production/build-24/run.md) — slike za vlasnika, van ekrana
## (SubViewport). MM_OUT = folder, MM_VP = 1080x1920 (default) / 1080x2400 / 1440x1920,
## MM_TAG = prefiks imena, MM_PART = basket / upgrade / brisk (prazno = sve).
##   b14_classic / b14_blossom / b14_sky / b14_knight — Pip u runu i mali Pip na traci s korpom (tulip)
##   b14_none — isti run bez korpe; b14_rm — Reduce motion
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/b24_items_capture.gd

const SID := "country_bloom"
const SKINS := ["classic", "blossom", "sky", "knight"]

var _out := ""
var _tag := ""
var _svp: SubViewport
var _frame := Vector2i.ZERO
var _gs: Node
var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if _frame != Vector2i.ZERO and _frame != img.get_size():
		var framed := Image.create(_frame.x, _frame.y, false, img.get_format())
		framed.fill(Color.BLACK)
		framed.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (_frame - img.get_size()) / 2)
		img = framed
	img.save_png(_out.path_join("%s_%s.png" % [_tag, name]))
	print("captured %s_%s.png" % [_tag, name])


func _clear() -> void:
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)


func _base_state() -> void:
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", 4)
	_gs.set("loadout_type_id", "tulip")
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 9)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_temp_dir().path_join("mm_design").path_join("b24_items")
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := OS.get_environment("MM_VP")
	var size := Vector2i(1080, 1920)
	if not vp.is_empty():
		size = Vector2i(int(vp.split("x")[0]), int(vp.split("x")[1]))
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [size.x, size.y]
	_gs = root.get_node("GameState")
	await _frames(2)
	_base_state()
	_svp = SubViewport.new()
	if float(size.x) / float(size.y) > 1080.0 / 1920.0 + 0.01:
		_frame = size
		size = Vector2i(1080, 1920)
	_svp.size = size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	var part := OS.get_environment("MM_PART")
	if part.is_empty() or part == "basket":
		await _basket_shots()
	if part.is_empty() or part == "upgrade":
		if has_method("_upgrade_shots"):
			await call("_upgrade_shots")
	if part.is_empty() or part == "brisk":
		if has_method("_brisk_shots"):
			await call("_brisk_shots")
	await _clear()
	CampSmokeUtil.restore_save(self, _backup)
	print("b24_items_capture done")
	quit(0)


# --- #14 korpa na leđima -------------------------------------------------------------------

func _start_run(basket: String) -> Node:
	await _clear()
	_gs.set("loadout_type_id", basket)
	_gs.set("run_level", 9)
	_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(30)
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	run.set_process(false)
	for c in run.get_node("World").get_children():
		c.free()
	run.set("_bush", null)
	run.set("elapsed", 24.0)
	run.set("coin_count", 37)
	run.set("seeds_by_type", {"tulip": 3, "clover": 5})
	run.call("_update_hud")
	# Rig na stazi i na traci se pravi asinhrono (atlas skina).
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		var a: Variant = run.get_node("Player/PipVisual").get("actor")
		var m: Variant = (run.get("progress_rail") as Node).call("pip_actor")
		if a != null and m != null:
			break
		await process_frame
	(run.get("progress_rail") as Node).call("set_progress", 0.35)
	await _frames(20)
	return run


func _set_skin(run: Node, key: String) -> void:
	var t0 := Time.get_ticks_msec()
	while not UiPip.atlas_ready(key) and Time.get_ticks_msec() - t0 < 15000:
		UiPip.request_atlas(key)
		await process_frame
	for a: Variant in [run.get_node("Player/PipVisual").get("actor"), (run.get("progress_rail") as Node).call("pip_actor")]:
		if a != null:
			(a as UiPip).set_skin(key)
	await _frames(12)


func _basket_shots() -> void:
	var run := await _start_run("tulip")
	for key in SKINS:
		await _set_skin(run, key)
		await _shot("b14_" + key)
	await _set_skin(run, "classic")
	_gs.set("reduce_motion", true)
	for a: Variant in [run.get_node("Player/PipVisual").get("actor"), (run.get("progress_rail") as Node).call("pip_actor")]:
		if a != null:
			(a as UiPip).on_reduce_motion_changed()
	await _frames(10)
	await _shot("b14_rm")
	_gs.set("reduce_motion", false)
	await _start_run("")
	await _shot("b14_none")
