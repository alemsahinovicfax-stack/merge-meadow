extends SceneTree

## Build 23 male stavke (docs/06-production/build-23/male-stavke.md) — slike za vlasnika, van ekrana
## (SubViewport). MM_OUT = folder, MM_VP = 1080x1920 (default) / 1080x2400 / 1440x1920, MM_TAG =
## prefiks imena, MM_PART = samo jedna grupa (run, loot, path, hub).
## Slike: b9_new_seed (run), b15_goal_toast (Endless run), b15_loot_goals / b15_loot_next (kraj
## Endlessa), b15_path_goal / b15_path_all (Level Path poslije 25 levela), f4_count_mid (header
## usred brojanja), c3_arena_dot (tačka na tabu Arena).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/male_stavke_capture.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"

var _out := ""
var _tag := ""
var _part := ""
var _svp: SubViewport
## Ekran širi od 9:16 (tablet 4:3): igra drži KEEP (GameState._apply_tall_screen), logički ekran
## ostaje 1080 x 1920, a sa strane su trake — slika se slaže isto.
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
	Engine.time_scale = 1.0
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)


func _base_state() -> void:
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", "")
	_gs.call("set_active_season", SID)
	_gs.set("wallet_coins", 1480)
	_gs.set("discovered_blooms", {"clover": true, "daisy": true})
	_gs.set("lifetime_seeds_collected", {"clover": 30, "daisy": 12})
	_gs.set("seed_bag", {"clover": 18, "daisy": 9})
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 18)


func _start_run(endless: bool) -> Node:
	await _clear()
	if endless:
		_gs.call("begin_endless_run")
	else:
		_gs.set("run_level", 18)
		_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(20)
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	return run


func _run_shots() -> void:
	# B9 · obična poruka pa „New seed!" (tulip još nije u Journalu).
	var run := await _start_run(false)
	var feed: Control = run.get("pickup_feed")
	feed.call("push_seed_toast", "clover", 1, false)
	await _wait(0.5)
	feed.call("push_seed_toast", "tulip", 1, true)
	await _wait(0.4)
	await _shot("b9_new_seed")
	# B15 · Endless: sat pređe 1:00 i 2:00 (prave provjere run kontrolera).
	run = await _start_run(true)
	run.set("elapsed", 119.4)
	await _wait(0.9)
	await _shot("b15_goal_toast")


func _loot_shots() -> void:
	await _clear()
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.endless_goals.erase(SID)
	d.endless_best[SID] = 95.0
	_gs.set("run_is_endless", true)
	_gs.call("finish_run", {"clover": 12, "daisy": 6, "tulip": 2}, 88, true, 131.0)
	var loot := (load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate()
	_svp.add_child(loot)
	await _wait(1.6)
	await _shot("b15_loot_goals")
	await _clear()
	_gs.set("run_is_endless", true)
	_gs.call("finish_run", {"clover": 7, "daisy": 3}, 51, true, 104.0)
	loot = (load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate()
	_svp.add_child(loot)
	await _wait(1.6)
	await _shot("b15_loot_next")
	_gs.set("run_is_endless", false)


func _open_hub() -> Array:
	await _clear()
	_gs.set("level_path_hop", {})
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(hub)
	await _frames(30)
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	hub.call("refresh_top_bar")
	return [hub, home, stage]


func _open_field(f: Array) -> void:
	var home: Node = f[1]
	var stage: Node = f[2]
	stage.set("_known_ready", false)
	home.call("refresh_for_meta_hub")
	stage.call("show_season", SID, false)
	await _frames(4)
	stage.call("open_season_field", SID)
	var tw: Tween = stage.get("_field_tween")
	if tw:
		tw.kill()
	stage.call("_set_u", 1.0)
	stage.call("_on_field_tween_finished")
	stage.get_node("%SeasonField").call("_stop_wander")
	await _frames(6)


func _path_shots() -> void:
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.set_level(SID, LevelPathDomain.COMPLETE)
	d.claimed[SID] = [5, 10, 15, 20, 25]
	d.endless_best[SID] = 131.0
	d.endless_goals[SID] = [60, 120]
	var f := await _open_hub()
	await _open_field(f)
	(f[2] as Node).call("open_level_path", false)
	await _wait(0.8)
	await _shot("b15_path_goal")
	d.endless_goals[SID] = [60, 120, 180, 240, 300]
	f = await _open_hub()
	await _open_field(f)
	(f[2] as Node).call("open_level_path", false)
	await _wait(0.8)
	await _shot("b15_path_all")
	d.set_level(SID, 18)


func _hub_shots() -> void:
	# C3 · 60 sjemenki aktivne sezone za spajanje → tačka na Areni.
	_gs.set("seed_bag", {"clover": 32, "daisy": 20, "buttercup": 8})
	var f := await _open_hub()
	var hub: Node = f[0]
	hub.call("_refresh_tab_badges")
	await _wait(0.9)
	await _shot("c3_arena_dot")
	# F4 · +500 usred brojanja (ikona poskoči, broj između).
	_gs.set("wallet_coins", int(_gs.get("wallet_coins")) + 500)
	hub.call("refresh_top_bar")
	await _frames(1)
	await _wait(0.1)
	await _shot("f4_count_mid")


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_temp_dir().path_join("mm_design").path_join("male_stavke")
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := OS.get_environment("MM_VP")
	var size := Vector2i(1080, 1920)
	if not vp.is_empty():
		size = Vector2i(int(vp.split("x")[0]), int(vp.split("x")[1]))
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [size.x, size.y]
	_part = OS.get_environment("MM_PART")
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
	if _part.is_empty() or _part == "run":
		await _run_shots()
	if _part.is_empty() or _part == "loot":
		await _loot_shots()
	if _part.is_empty() or _part == "path":
		await _path_shots()
	if _part.is_empty() or _part == "hub":
		await _hub_shots()
	await _clear()
	CampSmokeUtil.restore_save(self, _backup)
	print("male_stavke_capture done")
	quit(0)
