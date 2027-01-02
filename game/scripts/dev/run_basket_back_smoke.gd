extends SceneTree

## Build 24 #14 (B8) — korpa na Pipovim leđima (docs/06-production/build-24/run.md § 7):
##  1. korpa u Campu (tulip) → Pip u runu (pogled odozgo) i mali Pip na traci (spreda) nose korpu:
##     dijete kosti `body`, sličica = cvijet izabrane vrste (RewardBush.flower_texture), 24 px odozgo;
##  2. z: odozgo iznad tijela / repa, ispod glave; spreda iza tijela; Sir Pip: preko plašta u oba pogleda;
##  3. svaki skin (Classic, Blossom, Sky, Sir Pip): korpa preživi ponovnu gradnju riga;
##  4. PRAVI touch swipe u drugu stazu: korpa ide s Pipom (ista x, ostaje na leđima);
##  5. Reduce motion: korpa ostaje (statična, Pip ne galopira);
##  6. novi run bez korpe → ni Pip ni traka nemaju korpu.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s scripts/dev/run_basket_back_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
## Učitava se u toku rada: reward_bush.gd koristi autoload GameState, pa statička referenca
## obori kompajliranje smokea prije nego što autoloadi postoje.
const BUSH_PATH := "res://scripts/run/reward_bush.gd"
const SKINS := ["classic", "blossom", "sky", "knight"]

var _failed: bool = false
var _backup: String = ""
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_basket_back_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	_gs = get_root().get_node("GameState")
	await _frames(2)
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("active_season_id", "country_bloom")
	_gs.set("seed_unlock_index", 4)
	_gs.set("loadout_type_id", "tulip")
	if str(_gs.call("loadout_boost_type")) != "tulip":
		_fail("setup: tulip basket should be active, got '%s'" % str(_gs.call("loadout_boost_type")))
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	get_root().add_child(run)
	var pip := await _run_actor(run)
	var mini := await _rail_actor(run)
	if pip == null or mini == null:
		_fail("Pip rigs did not spawn (run %s, rail %s)" % [str(pip), str(mini)])
		_quit(1)
		return
	var want := (load(BUSH_PATH) as GDScript).call("flower_texture", "tulip") as Texture2D
	_check_actor(pip, "top", want, 24.0, "run")
	_check_actor(mini, "front", want, 30.0, "rail")
	await _check_skins(pip, mini, want)
	await _check_swipe(run, pip)
	_check_reduce_motion(pip, mini, want)
	run.queue_free()
	await _frames(3)
	await _check_no_basket()
	# smoke-all traži „<ime> OK" (bez dvotačke, katalog #237).
	print("run_basket_back_smoke %s" % ("FAIL" if _failed else "OK"))
	_quit(1 if _failed else 0)


func _run_actor(run: Node) -> UiPip:
	var pv: Node = run.get_node("Player/PipVisual")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		var a := pv.get("actor") as UiPip
		if a != null and a.body != null:
			return a
		await process_frame
	return null


func _rail_actor(run: Node) -> UiPip:
	var rail: Node = run.get("progress_rail")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		var a := rail.call("pip_actor") as UiPip if rail != null else null
		if a != null and a.body != null:
			return a
		await process_frame
	return null


## Zbir z_index od čvora do UiPip (z_as_relative u cijelom rigu).
func _abs_z(n: Node2D, stop: Node) -> int:
	var z := 0
	var c: Node = n
	while c != null and c != stop:
		if c is CanvasItem:
			z += (c as CanvasItem).z_index
		c = c.get_parent()
	return z


func _check_actor(a: UiPip, view: String, want: Texture2D, seed_px: float, where: String) -> void:
	if a.view != view:
		_fail("%s: Pip view %s, want %s" % [where, a.view, view])
	if not a.has_basket():
		_fail("%s (%s): Pip should carry the basket" % [where, a.skin])
		return
	var b := a.basket_node
	var body := a.nodes.get("body") as Node2D
	if b.get_parent() != body:
		_fail("%s: basket parent %s, want the body bone" % [where, str(b.get_parent())])
	var art := b.get_node_or_null("Art") as Sprite2D
	var seed_spr := b.get_node_or_null("Seed") as Sprite2D
	if art == null or art.texture == null:
		_fail("%s: basket art missing (import of pip_basket_%s.svg?)" % [where, view])
	if seed_spr == null or seed_spr.texture != want:
		_fail("%s: basket should show the tulip picture" % where)
	elif absf(maxf(seed_spr.texture.get_width(), seed_spr.texture.get_height()) * seed_spr.scale.x - seed_px) > 0.5:
		_fail("%s: seed picture %.1f px, want %.0f" % [where, maxf(seed_spr.texture.get_width(), seed_spr.texture.get_height()) * seed_spr.scale.x, seed_px])
	var zb := _abs_z(b, a)
	var zbody := _abs_z(body, a)
	if view == "top":
		var head := a.nodes.get("head") as Node2D
		if zb <= zbody or zb >= _abs_z(head, a):
			_fail("%s: basket z %d must be above the body (%d) and under the head (%d)" % [where, zb, zbody, _abs_z(head, a)])
	elif zb >= zbody:
		_fail("%s: basket z %d must be behind the body (%d)" % [where, zb, zbody])
	var cape := a.nodes.get("k_cape") as Node2D
	if cape != null:
		var zc := _abs_z(cape, a)
		if zb < zc or (zb == zc and b.get_index() < cape.get_index()):
			_fail("%s: Sir Pip basket must draw over the cape (z %d vs %d)" % [where, zb, zc])


func _check_skins(pip: UiPip, mini: UiPip, want: Texture2D) -> void:
	for key in SKINS:
		var t0 := Time.get_ticks_msec()
		while not UiPip.atlas_ready(key) and Time.get_ticks_msec() - t0 < 15000:
			UiPip.request_atlas(key)
			await process_frame
		if not UiPip.atlas_ready(key):
			_fail("atlas for skin %s not ready" % key)
			continue
		pip.set_skin(key)
		mini.set_skin(key)
		await _frames(2)
		_check_actor(pip, "top", want, 24.0, "run/" + key)
		_check_actor(mini, "front", want, 30.0, "rail/" + key)
	pip.set_skin("classic")
	mini.set_skin("classic")


func _check_swipe(run: Node, pip: UiPip) -> void:
	var player: Node2D = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	var lane0 := int(player.get("lane_index"))
	var dir := -1 if lane0 > 0 else 1
	var vp := run.call("_viewport_size") as Vector2
	var start := Vector2(vp.x * 0.5, vp.y * 0.78)
	var end := start + Vector2(160.0 * float(dir), 0.0)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = start
	t.pressed = true
	root.push_input(t, true)
	var prev := start
	for i in range(1, 5):
		var p := start.lerp(end, float(i) / 4.0)
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = p
		d.relative = p - prev
		d.velocity = (p - prev) * 60.0
		root.push_input(d, true)
		prev = p
		await process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = end
	up.pressed = false
	root.push_input(up, true)
	await _wait(0.4)
	if int(player.get("lane_index")) == lane0:
		_fail("touch swipe should move Pip to another lane")
	if not pip.has_basket():
		_fail("basket lost after the lane change")
		return
	var bx := pip.basket_node.global_position.x
	var px := (pip.nodes.get("body") as Node2D).global_position.x
	if absf(bx - px) > 2.0:
		_fail("basket at x %.1f, Pip body at %.1f — should ride on his back" % [bx, px])


func _check_reduce_motion(pip: UiPip, mini: UiPip, want: Texture2D) -> void:
	_gs.set("reduce_motion", true)
	pip.on_reduce_motion_changed()
	mini.on_reduce_motion_changed()
	pip.build()
	mini.build()
	_check_actor(pip, "top", want, 24.0, "run/reduce motion")
	_check_actor(mini, "front", want, 30.0, "rail/reduce motion")
	_gs.set("reduce_motion", false)


func _check_no_basket() -> void:
	_gs.set("loadout_type_id", "")
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	get_root().add_child(run)
	var pip := await _run_actor(run)
	var mini := await _rail_actor(run)
	await _frames(3)
	if pip == null or mini == null:
		_fail("second run: rigs did not spawn")
	elif pip.has_basket() or mini.has_basket():
		_fail("run without a basket must not show one (run %s, rail %s)" % [str(pip.has_basket()), str(mini.has_basket())])
	run.queue_free()
	await _frames(2)
