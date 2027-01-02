extends SceneTree

## Build 24 run (docs/06-production/build-24/run.md) — slike za vlasnika, van ekrana (SubViewport).
## MM_OUT = folder, MM_VP = 1080x1920 (default) / 1080x2400 / 1440x1920, MM_TAG = prefiks imena.
## Slike: b1_herald (zlatni grm iznad ekrana, iskra ispod headera), b1_track (zlatni grm na stazi),
## b1_pop (pokupljen zlatni + „Bush ×2"), b2_combo (grm s 8 coina + „Bush ×3"), b10_close
## („Close!" + zabrinuti mali Pip i kap), b11_basket („Basket ×3!" + puls čipa), loot_golden (pečat),
## i *_rm s Reduce motion (pop, close).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/run_bonus_capture.gd

const SID := "country_bloom"

var _out := ""
var _tag := ""
var _svp: SubViewport
## Ekran širi od 9:16 (tablet 4:3): igra drži KEEP, logički ekran ostaje 1080 x 1920 s trakama.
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
	_gs.set("loadout_type_id", "clover")
	_gs.set("discovered_blooms", {"clover": true, "daisy": true, "buttercup": true, "tulip": true})
	_gs.set("lifetime_seeds_collected", {"clover": 30, "daisy": 12, "buttercup": 9, "tulip": 4})
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 9)


func _start_run() -> Node:
	await _clear()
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
	run.set("seeds_by_type", {"clover": 5, "daisy": 2})
	run.call("_update_hud")
	await _wait(0.8)
	return run


func _shots(rm: bool) -> void:
	_gs.set("reduce_motion", rm)
	var sfx := "_rm" if rm else ""
	var run := await _start_run()
	var player: Node2D = run.get_node("Player")
	var pip := player.position
	if not rm:
		# B1 · najava: zlatni grm iznad ekrana, iskra ispod headera.
		var g: Node2D = run.call("_spawn_bush", 0, -260.0, run.call("golden_reward"))
		run.call("_update_run_bonus")
		await _wait(0.3)
		await _shot("b1_herald")
		# B1 · na stazi.
		g.position.y = pip.y - 520.0
		run.call("_update_run_bonus")
		await _wait(0.2)
		await _shot("b1_track")
		g.free()
		run.set("_bush", null)
	# B1 + B2 · pokupljen zlatni (drugi zaredom → „Bush ×2").
	(run.get("bush_combo") as Object).call("collected")
	var gold: Node2D = run.call("_spawn_bush", 0, pip.y - 40.0, run.call("golden_reward"))
	run.call("_on_bush_collected", gold)
	gold.free()
	run.set("_bush", null)
	await _wait(0.16)
	await _shot("b1_pop" + sfx)
	await _wait(1.4)
	if not rm:
		# B2 · grm s 8 coina na stazi poslije „Bush ×3".
		var b5: Node2D = run.call("_spawn_bush", 1, pip.y - 40.0, {"kind": "coin", "base": 4})
		run.call("_on_bush_collected", b5)
		b5.free()
		run.set("_bush", null)
		run.call("_spawn_bush", 0, pip.y - 560.0, {"kind": "coin", "base": 5, "variant": 2})
		await _wait(0.25)
		await _shot("b2_combo")
		for c in run.get_node("World").get_children():
			c.free()
		run.set("_bush", null)
		await _wait(1.2)
	# B10 + H6 · „Close!": prepreka u susjednoj stazi upravo pored Pipa.
	var lanes: Array = run.get("lane_x_positions")
	var ob: Node2D = (run.get("_obstacle_scene") as PackedScene).instantiate()
	ob.position = Vector2(float(lanes[0]), pip.y - 20.0)
	ob.call("set_kind", "stone")
	run.get_node("World").add_child(ob)
	run.call("_play_close")
	await _wait(0.18)
	await _shot("b10_close" + sfx)
	ob.free()
	await _wait(1.0)
	if not rm:
		# B11 · niz korpe.
		var fx: Node2D = run.get("bonus_fx")
		fx.call("play_basket", run.call("pip_hud_position"), "Basket ×3!", run.get("seed_chip"))
		await _wait(0.12)
		await _shot("b11_basket")
		await _wait(1.0)
	_gs.set("reduce_motion", false)


func _loot_shot() -> void:
	await _clear()
	_gs.set("run_is_endless", false)
	_gs.set("multiplier_level", 0)
	_gs.call("finish_run", {"clover": 9, "daisy": 4, "tulip": 2}, 74, false, 60.0, 2)
	_gs.set("last_run_golden", 1)
	var loot := (load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate()
	_svp.add_child(loot)
	await _wait(1.6)
	await _shot("loot_golden")


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_temp_dir().path_join("mm_design").path_join("run_bonus")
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
	await _shots(false)
	await _shots(true)
	await _loot_shot()
	await _clear()
	CampSmokeUtil.restore_save(self, _backup)
	print("run_bonus_capture done")
	quit(0)
