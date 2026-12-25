extends SceneTree

## Build 24 · K11 — slike moda za ljevake (docs/06-production/build-24/mod-za-ljevake.md).
## Za 16:9 (1080 × 1920), 18:9 (1080 × 2160) i 20:9 (1080 × 2400) — tablet 4:3 je „keep“, isti raspored kao 16:9:
##   k11_<omjer>_run_desno / _run_lijevo       HUD runa (pauza, čipovi, traka napretka)
##   k11_<omjer>_arena_desno / _arena_lijevo   Arena sa sjemenkama, Pip i značka Auto Mergea
## Samo 16:9, ljevak:
##   k11_vodic_traka      vodič „Reach the gate“ obasja traku desno
##   k11_pauza_zvuk       pauza → Sound: X stoji nad pauzom lijevo
##   k11_settings         Settings → Gameplay „Left-handed“ uključeno
## BEZ --headless (treba renderer), prozor van ekrana, bez zvuka, APPDATA kopija:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/left_handed_capture.gd
## PNG ide u $MM_OUT (zadano docs/06-production/build-24/arena-slike; slike se ne commitaju).

const SID := "country_bloom"
const SETTINGS_CFG := "user://settings.cfg"
const SIZES := {"16x9": Vector2i(1080, 1920), "18x9": Vector2i(1080, 2160), "20x9": Vector2i(1080, 2400)}

var _svp: SubViewport
var _out := ""
var _gs: Node
var _guide: GDScript
var _backup := ""
var _settings_backup := ""
var _next_id := 9400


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
		push_error("left_handed_capture: empty image for %s (needs a renderer, not --headless)" % shot)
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
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/build-24/arena-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_backup = CampSmokeUtil.backup_save()
	if FileAccess.file_exists(SETTINGS_CFG):
		_settings_backup = FileAccess.get_file_as_string(SETTINGS_CFG)
	_gs = get_root().get_node("GameState")
	_guide = load("res://scripts/ui/guide/guide.gd")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("_debug_leftover_bag_applied", true)
	_gs.set("reduce_motion", true)
	_gs.call("set_active_season", SID)
	_gs.call("mark_arena_pest_tutorial_shown")
	(_gs.call("_upgrade_row", SID) as Dictionary)["automerge"] = 2
	for tag in SIZES:
		await _host(SIZES[tag])
		for lh in [false, true]:
			_set_lh(lh)
			await _shot_run("k11_%s_run_%s" % [tag, "lijevo" if lh else "desno"], lh and tag == "16x9")
			await _shot_arena("k11_%s_arena_%s" % [tag, "lijevo" if lh else "desno"])
	await _host(SIZES["16x9"])
	_set_lh(true)
	await _shot_settings()
	_set_lh(false)
	(_gs.call("_upgrade_row", SID) as Dictionary)["automerge"] = 0
	_guide.set("force_enabled", -1)
	if _settings_backup.is_empty():
		if FileAccess.file_exists(SETTINGS_CFG):
			DirAccess.remove_absolute(SETTINGS_CFG)
	else:
		var f := FileAccess.open(SETTINGS_CFG, FileAccess.WRITE)
		f.store_string(_settings_backup)
		f.close()
	var tw := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - tw < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	print("left_handed_capture OK")
	quit(0)


func _shot_run(shot: String, extras: bool) -> void:
	_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _wait(1.2)
	run.set("_state", 2)
	var rail: Node = run.get("progress_rail")
	if rail != null and rail.has_method("hop_pose"):
		rail.call("hop_pose", 3, 1.0)
	await _wait(0.3)
	await _capture(shot)
	if extras:
		# Vodič „Reach the gate“ na traci.
		_guide.set("force_enabled", 1)
		for id in ["run_swipe", "run_obstacle", "run_coins", "run_seeds", "run_bush"]:
			_gs.call("guide_mark_seen", id)
		((_gs.get("tutorial") as Object).get("guide_seen") as Array).erase("run_finish")
		run.set("_state", 0)
		run.set("elapsed", float(_gs.call("get_run_duration")) - 5.0)
		run.call("_guide_run_tick")
		await _wait(0.8)
		await _capture("k11_vodic_traka")
		var ov: Object = _guide.get("active")
		if ov != null and is_instance_valid(ov):
			ov.call("skip")
		_guide.set("force_enabled", -1)
		await _wait(0.4)
		run.set("_state", 0)
		run.call("_on_pause_pressed")
		await _wait(0.5)
		run.call("open_sound_settings")
		await _wait(0.8)
		await _capture("k11_pauza_zvuk")
	run.queue_free()
	await _frames(3)


func _shot_arena(shot: String) -> void:
	_gs.set("seed_bag", {"clover": 40, "daisy": 30, "tulip": 20})
	var arena := (load("res://scenes/camp/merge_arena.tscn") as PackedScene).instantiate()
	_svp.add_child(arena)
	await _frames(16)
	arena.get_node("Bg").call("set_season", SID)
	arena.set_process(false)
	var pest: Node = arena.get("_pest")
	if pest != null:
		pest.set_process(false)
	arena.call("_start_session_if_needed")
	var entries: Array = []
	for i in 22:
		_next_id += 1
		entries.append({"chip_id": _next_id, "type_id": ["clover", "daisy", "tulip"][i % 3], "tier": 1})
	for c in arena.call("_spawn_poured_chips", entries):
		c.call("_ensure_art")
	arena.call("_refresh_bag")
	# Značka Auto Mergea: tajmer na pola (nivo 2).
	var badge: Node = arena.get("_auto_badge")
	if badge != null:
		badge.call("set_state", true, 0.5, false)
	await _wait(0.4)
	await _capture(shot)
	arena.call("_clear_field_chips")
	arena.queue_free()
	await _frames(3)


func _shot_settings() -> void:
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(hub)
	await _wait(1.5)
	(hub.get_node("RootVBox/TopBar/Panel/HBox/SettingsButton") as Control).emit_signal("clicked")
	await _wait(0.8)
	var screen := hub.get_node_or_null("SettingsScreen")
	if screen == null:
		push_error("left_handed_capture: Settings did not open")
		return
	var row := screen.find_child("ToggleRow_left_handed", true, false) as Control
	(screen.get("_scroll") as ScrollContainer).ensure_control_visible(row)
	if not bool((screen.get("values") as Dictionary).get("left_handed", false)):
		screen.call("_on_toggle", "left_handed")
	await _wait(0.5)
	await _capture("k11_settings")
	screen.call("_on_toggle", "left_handed")
	screen.call("close")
	await _wait(0.6)
	hub.queue_free()
	await _frames(3)
