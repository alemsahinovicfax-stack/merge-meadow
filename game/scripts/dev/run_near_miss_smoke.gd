extends SceneTree

## Build 24 (B10 + H6 + B11) — u pravom runu koji teče (docs/06-production/build-24/run.md):
##  1. PRAVI swipe iz staze u kojoj bi prepreka udarila Pipa ~0,2 s poslije poteza → „Close!",
##     krug od 6 iskrica, mali Pip na traci `hud_worried` + kap znoja; Pip nije udaren;
##  2. drugi takav potez u 2 s → ništa (cooldown); poslije 2 s → opet „Close!";
##  3. prepreka koja stigne tek ~0,45 s poslije poteza → ništa;
##  4. Revive: poslije odbrojavanja Pip na traci se zabrine (bez kapi);
##  5. Reduce motion: samo naljepnica i lice (bez iskrica i kapi);
##  6. „Basket ×3!": 3 sjemena iz korpe zaredom → naljepnica, puls čipa sjemena, mint odsjaj; drugo
##     sjeme prekida, coin ne; bez korpe nikad; Reduce motion bez pulsa;
##  7. udarac poslije poteza → nikad „Close!".
## Pokretanje: godot --headless --audio-driver Dummy --path game -s scripts/dev/run_near_miss_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const BONUS_PATH := "res://scripts/run/run_bonus.gd"

var _failed: bool = false
var _backup: String = ""
var _gs: Node
var _bonus: Dictionary = {}
var _hits: int = 0
## Uzorak po frejmu za vrijeme poteza (iskrice traju 0,4 s, naljepnica 0,6 s).
var _max_sparks: int = 0
var _seen_stickers: Dictionary = {}
var _sweat_seen: bool = false
var _rects_seen: Array[Rect2] = []
var _fx: Node2D
var _rail: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_near_miss_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	_gs = get_root().get_node("GameState")
	await _frames(2)
	_bonus = (load(BONUS_PATH) as GDScript).get_script_constant_map()
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("active_season_id", "country_bloom")
	_gs.set("seed_unlock_index", 2)
	_gs.set("loadout_type_id", "clover")
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	get_root().add_child(run)
	await _frames(40)
	var player: Node2D = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	player.connect("hit_obstacle", func() -> void: _hits += 1)
	# Run teče (staza, sat, „Close!" u _process), ali sam ne stvara ništa.
	run.set("_spawn_interval", 1e9)
	run.set("_obstacle_rate_mult", 1.0)
	run.set("_next_bush_at", 1e9)
	(run.get("golden_plan") as Object).set("next_at", INF)
	_clear_world(run)
	var fx: Node2D = run.get("bonus_fx")
	var rail: Node = run.get("progress_rail")
	_fx = fx
	_rail = rail
	var actor: Node2D = null
	var ta := Time.get_ticks_msec()
	while actor == null and Time.get_ticks_msec() - ta < 4000:
		actor = rail.call("pip_actor") as Node2D
		if actor == null:
			await process_frame
	if fx == null or actor == null:
		_fail("run needs BonusFx and the rail Pip (fx %s, actor %s)" % [str(fx), str(actor)])
		_quit(1)
		return
	if str(run.get("_basket_type")) != "clover":
		_fail("basket clover should work this run, got „%s\"" % str(run.get("_basket_type")))

	await _check_close(run, player, fx, rail)
	await _check_cooldown_and_late(run, player, fx)
	_check_revive_worry(run, rail)
	await _check_reduce_motion(run, player, fx, rail)
	await _check_basket(run, player, fx)
	await _check_hit_blocks(run, player, fx)
	if _hits > 0:
		_fail("Pip was hit %d times in a near miss (the test obstacles must be dodgeable)" % _hits)
	print("run_near_miss_smoke FAILED" if _failed else "run_near_miss_smoke OK")
	_quit(1 if _failed else 0)


# 1 · „Close!" pravim swipeom
func _check_close(run: Node, player: Node2D, fx: Node2D, rail: Node) -> void:
	var worried := int(rail.get("worried_count"))
	var played := int(fx.get("close_played"))
	await _near_miss_swipe(run, player, 0.20)
	if int(fx.get("close_played")) != played + 1:
		_fail("an obstacle reaching Pip 0.2 s after he left its lane should say Close! (played %d)" % (int(fx.get("close_played")) - played))
		return
	if not _seen_stickers.has(str(_bonus["S_CLOSE"])):
		_fail("„Close!\" sticker should show (seen %s)" % str(_seen_stickers.keys()))
	if _max_sparks != 6:
		_fail("6 sparkles around Pip, got %d" % _max_sparks)
	if int(rail.get("worried_count")) != worried + 1:
		_fail("rail Pip should play hud_worried")
	if not _sweat_seen:
		_fail("rail Pip should get a sweat drop")
	var pip := run.call("pip_hud_position") as Vector2
	for r: Rect2 in _rects_seen:
		if r.end.y > pip.y - 40.0:
			_fail("Close! sticker %s should sit above Pip (y %.0f)" % [str(r), pip.y])
	await _wait(1.0)
	if bool(rail.call("is_sweat_visible")) or not (fx.call("live_stickers") as Array).is_empty():
		_fail("sweat drop and sticker should be gone after 1 s")


# 2 + 3 · cooldown 2 s i prekasno
func _check_cooldown_and_late(run: Node, player: Node2D, fx: Node2D) -> void:
	var played := int(fx.get("close_played"))
	await _near_miss_swipe(run, player, 0.20)
	if int(fx.get("close_played")) != played:
		_fail("a second Close! within 2 s should not fire")
	await _wait(1.2)
	await _near_miss_swipe(run, player, 0.45)
	if int(fx.get("close_played")) != played:
		_fail("an obstacle arriving 0.45 s after the move is not close")
	await _wait(0.3)
	await _near_miss_swipe(run, player, 0.20)
	if int(fx.get("close_played")) != played + 1:
		_fail("Close! should fire again after the 2 s cooldown")
	await _wait(0.8)


# 4 · Revive
func _check_revive_worry(run: Node, rail: Node) -> void:
	var worried := int(rail.get("worried_count"))
	run.set("_state", 3)  # _STATE_COUNTDOWN
	run.set("_revive_warm_t", 0.0)
	run.call("skip_resume_countdown")
	if int(rail.get("worried_count")) != worried + 1:
		_fail("rail Pip should look worried when the run goes on after Revive")
	if bool(rail.call("is_sweat_visible")):
		_fail("no sweat drop after Revive (face only)")
	run.set("_revive_warm_t", -1.0)


# 5 · Reduce motion
func _check_reduce_motion(run: Node, player: Node2D, fx: Node2D, rail: Node) -> void:
	await _wait(2.1)
	_gs.set("reduce_motion", true)
	var played := int(fx.get("close_played"))
	var worried := int(rail.get("worried_count"))
	await _near_miss_swipe(run, player, 0.20)
	if int(fx.get("close_played")) != played + 1:
		_fail("Reduce motion: Close! still shows")
	elif not _seen_stickers.has(str(_bonus["S_CLOSE"])):
		_fail("Reduce motion: the sticker still shows")
	if _max_sparks != 0:
		_fail("Reduce motion: no sparkles (got %d)" % _max_sparks)
	if int(rail.get("worried_count")) != worried + 1 or _sweat_seen:
		_fail("Reduce motion: rail Pip face only, no sweat drop")
	_gs.set("reduce_motion", false)
	await _wait(0.8)


# 6 · „Basket ×3!"
func _check_basket(run: Node, player: Node2D, fx: Node2D) -> void:
	var chip: Control = run.get("seed_chip")
	var at := player.position + Vector2(0, -60)
	var played := int(fx.get("basket_played"))
	_seed(run, at, "clover")
	_seed(run, at, "clover")
	_seed(run, at, "daisy")
	_seed(run, at, "clover")
	_coin(run, at)
	_seed(run, at, "clover")
	await _frames(2)
	if int(fx.get("basket_played")) != played:
		_fail("another seed should break the basket streak")
	_seed(run, at, "clover")
	await _frames(3)
	if int(fx.get("basket_played")) != played + 1:
		_fail("3 basket seeds in a row (a coin between) should say Basket ×3!")
		return
	if not (fx.call("live_stickers") as Array).has(str(_bonus["S_BASKET"]) % 3):
		_fail("„Basket ×3!\" sticker should show (live %s)" % str(fx.call("live_stickers")))
	await _wait(0.1)
	if chip.scale.x < 1.04:
		_fail("seed chip should pulse (scale %.2f)" % chip.scale.x)
	if not (fx.get_node("BasketGlow") as Control).visible:
		_fail("mint glow over the seed chip should show")
	await _wait(0.8)
	if absf(chip.scale.x - 1.0) > 0.01 or (fx.get_node("BasketGlow") as Control).visible:
		_fail("pulse and glow should end (scale %.2f)" % chip.scale.x)
	# Reduce motion: naljepnica, bez pulsa.
	_gs.set("reduce_motion", true)
	for i in 3:
		_seed(run, at, "clover")
	await _frames(3)
	if int(fx.get("basket_played")) != played + 2:
		_fail("Reduce motion: Basket ×3! still shows")
	await _wait(0.1)
	if absf(chip.scale.x - 1.0) > 0.01 or (fx.get_node("BasketGlow") as Control).visible:
		_fail("Reduce motion: no chip pulse / glow")
	_gs.set("reduce_motion", false)
	# Bez korpe nikad.
	run.set("_basket_type", "")
	for i in 4:
		_seed(run, at, "clover")
	await _frames(3)
	if int(fx.get("basket_played")) != played + 2:
		_fail("no basket → never Basket ×3!")
	await _wait(1.0)


# 7 · udarac → nikad „Close!"
func _check_hit_blocks(run: Node, player: Node2D, fx: Node2D) -> void:
	await _wait(1.3)
	var played := int(fx.get("close_played"))
	var from_lane := int(player.get("lane_index"))
	_obstacle(run, player, from_lane, 0.20)
	_swipe_now(run, -1 if from_lane > 0 else 1)
	run.call("_on_player_hit_obstacle")
	await _wait(0.5)
	if int(fx.get("close_played")) != played:
		_fail("no Close! after Pip was hit")


## Prepreka u stazi Pipa stiže do njega `sec` poslije poteza; potez je pravi swipe (ScreenTouch +
## ScreenDrag) u istom trenutku. Čeka 0,6 s.
func _near_miss_swipe(run: Node, player: Node2D, sec: float) -> void:
	_clear_world(run)
	var lane := int(player.get("lane_index"))
	_obstacle(run, player, lane, sec)
	_swipe_now(run, -1 if lane > 0 else 1)
	if int(player.get("lane_index")) == lane:
		_fail("swipe did not move Pip")
	_max_sparks = 0
	_seen_stickers = {}
	_sweat_seen = false
	_rects_seen.clear()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600:
		await process_frame
		_max_sparks = maxi(_max_sparks, int(_fx.call("live_sparks")))
		for t in _fx.call("live_stickers"):
			_seen_stickers[str(t)] = true
		_sweat_seen = _sweat_seen or bool(_rail.call("is_sweat_visible"))
		for r: Rect2 in _fx.call("sticker_rects"):
			_rects_seen.append(r)
	_clear_world(run)


func _obstacle(run: Node, player: Node2D, lane: int, sec: float) -> void:
	var ob: Node2D = (run.get("_obstacle_scene") as PackedScene).instantiate()
	var lanes: Array = run.get("lane_x_positions")
	var speed := maxf(float(run.get("scroll_speed")), float(run.call("full_speed")))
	# `sec` = do dodira kutija sudara (tada bi prepreka udarila Pipa), ne do centra.
	var dy := float(run.call("_contact_dy"))
	ob.position = Vector2(float(lanes[lane]), player.position.y - dy - speed * sec)
	ob.call("set_kind", "stone")
	run.get_node("World").add_child(ob)


func _swipe_now(run: Node, dir: int) -> void:
	var vp := run.call("_viewport_size") as Vector2
	var start := Vector2(vp.x * 0.5, vp.y * 0.78)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = start
	t.pressed = true
	root.push_input(t, true)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = start + Vector2(120.0 * float(dir), 0.0)
	d.relative = d.position - start
	d.velocity = d.relative * 60.0
	root.push_input(d, true)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = d.position
	up.pressed = false
	root.push_input(up, true)


func _seed(run: Node, pos: Vector2, type_id: String) -> void:
	var s: Node2D = (run.get("_seed_scene") as PackedScene).instantiate()
	s.position = pos
	s.call("setup", type_id, int(_gs.call("get_seed_rarity", type_id)))
	s.connect("collected", Callable(run, "_on_seed_collected"))
	run.get_node("World").add_child(s)
	s.call("collect")


func _coin(run: Node, pos: Vector2) -> void:
	var c: Node2D = (run.get("_coin_scene") as PackedScene).instantiate()
	c.position = pos
	c.connect("collected", Callable(run, "_on_coin_collected"))
	run.get_node("World").add_child(c)
	c.call("collect")


func _clear_world(run: Node) -> void:
	for c in run.get_node("World").get_children():
		c.free()
