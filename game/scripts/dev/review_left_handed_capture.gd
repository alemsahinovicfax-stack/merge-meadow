extends SceneTree

## Review N-14 / N-21 (docs/06-production/sljedeci-build/review-popravke.md) — slike moda za ljevake:
##   n14_n21_run_desno / _lijevo      run 16:9: kupljeni ukras staze (Crystal Posts) na sredini ekrana,
##                                    dvije poruke plijena („Goal 5:00!" + sjeme), traka napretka
##   n14_pregled_desno / _lijevo      pregled ukrasa (pozornica Ormara, 1032 × 300)
## BEZ --headless (treba renderer), prozor van ekrana, bez zvuka, APPDATA kopija:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/review_left_handed_capture.gd
## PNG ide u $MM_OUT (obavezno; slike se ne commitaju).

const SID := "country_bloom"
const DECOR := "trail_crystal_post"
const SIZE := Vector2i(1080, 1920)

var _svp: SubViewport
var _out := ""
var _gs: Node
var _backup := ""


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("review_left_handed_capture: empty image for %s (needs a renderer, not --headless)" % shot)
		return
	var path := _out.path_join("%s.png" % shot)
	img.save_png(path)
	print("captured ", path)


func _set_lh(on: bool) -> void:
	_gs.set("left_handed", on)
	call_group("left_handed_layout", "on_left_handed_changed")


func _host(size: Vector2i) -> void:
	if _svp != null:
		_svp.queue_free()
		await _frames(2)
	_svp = SubViewport.new()
	_svp.size = size
	_svp.transparent_bg = false
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		push_error("review_left_handed_capture: set MM_OUT")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("_debug_leftover_bag_applied", true)
	_gs.set("reduce_motion", true)
	_gs.call("set_active_season", SID)
	var cos: Object = _gs.get("cosmetics")
	(cos.get("owned") as Dictionary)[DECOR] = true
	(cos.get("equipped") as Dictionary)["trail"] = DECOR
	cos.call("set_trail_enabled", DECOR, true)   # Trail v2: run čita uključene ukrase
	await _host(SIZE)
	for lh in [false, true]:
		_set_lh(lh)
		await _shot_run("n14_n21_run_%s" % ("lijevo" if lh else "desno"))
	await _host(Vector2i(1032, 300))
	for lh in [false, true]:
		_set_lh(lh)
		await _shot_preview("n14_pregled_%s" % ("lijevo" if lh else "desno"))
	_set_lh(false)
	var tw := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - tw < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	print("review_left_handed_capture OK")
	quit(0)


func _shot_run(shot: String) -> void:
	_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _wait(1.2)
	run.set("_state", 2)
	var rail: Node = run.get("progress_rail")
	if rail != null and rail.has_method("hop_pose"):
		rail.call("hop_pose", 3, 1.0)
	var decor: Node = run.get("trail_decor")
	var guard := 0
	while decor != null and guard < 400 and not (bool(decor.call("is_active")) and (decor.call("decor_rect_base") as Rect2).position.y > 330.0):
		decor.call("add_scroll", 20.0)
		guard += 1
	var feed: Node = run.get("pickup_feed")
	if feed != null:
		feed.call("push_goal_toast", 300, 400)
		feed.call("push_seed_toast", "clover", 2)
	await _wait(0.5)
	await _capture(shot)
	run.queue_free()
	await _frames(3)


## ItemPreview / CosmeticCatalog kroz load(): class_name iz igre u `-s` skripti vuče GameState prije
## autoloada (katalog #160 / #205).
func _shot_preview(shot: String) -> void:
	var script: GDScript = load("res://scripts/ui/item_preview.gd")
	var catalog: GDScript = load("res://scripts/monetization/cosmetic_catalog.gd")
	var p: Control = script.new()
	p.set("preview_size", script.get_script_constant_map()["SIZE_STAGE"])
	p.size = Vector2(1032, 300)
	_svp.add_child(p)
	p.call("configure", "trail", {"decor": catalog.call("get_trail_decor_key", DECOR)}, {}, SID)
	await _wait(0.3)
	await _capture(shot)
	p.queue_free()
	await _frames(3)
