extends SceneTree

## Build 21 P9b (10k): nastavak runa poslije Revive reklame — level i Endless, pravi tok:
## run → sudar → Loot → nagrada Revive (loot_screen._on_rewarded_completed) → ista run scena iznova.
##   · priprema: stanje odbrojavanja (3 → 2 → 1), staza stoji, plijen i vrijeme runa sačuvani, svijet
##     prazan; prst na ekranu ne pomjera Pipa ni tokom ni poslije odbrojavanja; pauza radi i tu;
##   · ubrzanje: prva brzina ≈ REVIVE_K0 × brzine pri padu, raste monotono i stigne punu (= brzinu pri
##     padu) za REVIVE_WARM_SEC (+ frejm); nijedna prepreka se ne stvori dok traje (sigurna zona);
##     vrijeme runa teče × k, a staza pređe tačno puna brzina × vrijeme runa (cilj i rekord tačni);
##   · pauza usred ubrzanja zaustavi i ubrzanje i vrijeme; aplikacija u pozadini → pauza;
##   · jedan Revive po runu (drugi pad: nema dugmeta ni clawbacka);
##   · level: Revive pred kraj → run završi CILJEM, traka cilja stigne do Pipa kad istekne vrijeme;
##   · Endless: ista stepenica (Pace) i ista brzina kao pri padu; Reduce motion bez greške.
## Pokretanje: godot --headless --path game -s res://scripts/dev/run_revive_resume_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const PLACEMENT_REVIVE := "revive"

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run_all")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_revive_resume_smoke: " + msg)
	print("run_revive_resume_smoke FAIL: " + msg)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Čeka scenu čiji put sadrži `part` (do `limit` s).
func _await_scene(part: String, limit: float = 8.0) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		var cs := current_scene
		if cs != null and cs.scene_file_path.contains(part) and cs.is_node_ready():
			return cs
		await process_frame
	_fail("scene %s did not open (now %s)" % [part, current_scene.scene_file_path if current_scene else "none"])
	return null


func _obstacles(run: Node) -> int:
	var n := 0
	for c in run.get_node("World").get_children():
		if c.is_in_group("obstacle") and not c.is_queued_for_deletion():
			n += 1
	return n


func _no_hits(run: Node) -> void:
	var player: Node = run.get("player")
	for conn in player.get_signal_connection_list("hit_obstacle"):
		player.disconnect("hit_obstacle", conn["callable"])


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2) -> void:
	for i in range(1, 5):
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = from.lerp(to, float(i) / 4.0)
		ev.relative = (to - from) / 4.0
		root.push_input(ev, true)
		await process_frame


## Run do sudara: postavi vrijeme i plijen, sudar, čekaj Loot, pa nagrada Revive (kao poslije reklame).
## Vraća [run poslije Revive, brzina pri padu, vrijeme pri padu, coini pri padu].
func _crash_and_revive(run: Node, at_sec: float, coins: int) -> Array:
	run.set("elapsed", at_sec)
	run.set("coin_count", coins)
	await _frames(3)
	var crash_speed := float(run.get("scroll_speed"))
	var crash_sec := float(run.get("elapsed"))
	run.call("_on_player_hit_obstacle")
	var loot := await _await_scene("loot")
	if loot == null:
		return [null, 0.0, 0.0, 0]
	await _frames(3)
	if not bool(loot.call("shows_revive")):
		_fail("the first fall must offer Revive")
	loot.call("_on_rewarded_completed", PLACEMENT_REVIVE)
	var again := await _await_scene("run_scene")
	await _frames(2)
	return [again, crash_speed, crash_sec, coins]


func _run_all() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", false)
	await _check_level()
	await _check_level_finish()
	await _check_endless()
	_finish()


# --- 1 · level: priprema, ubrzanje, sigurna zona, prst na ekranu, pauza u pripremi ------------------

func _check_level() -> void:
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	var run := await _await_scene("run_scene")
	if run == null:
		return
	await _wait(0.6)
	var dur := float(_gs.call("get_run_duration"))
	var got := await _crash_and_revive(run, minf(31.0, dur * 0.5), 7)
	run = got[0]
	if run == null:
		return
	var crash_speed := float(got[1])
	var crash_sec := float(got[2])
	var player: Node2D = run.get("player")
	# Priprema.
	if int(run.get("_state")) != 3:
		_fail("level revive: should open in the countdown state (state %d)" % int(run.get("_state")))
	var cd: Node = run.get("resume_countdown")
	if not bool(cd.call("is_running")):
		_fail("level revive: 3 → 2 → 1 should be on screen")
	if absf(float(run.get("elapsed")) - crash_sec) > 0.01:
		_fail("level revive: run time %.2f, crash at %.2f" % [float(run.get("elapsed")), crash_sec])
	if int(run.get("coin_count")) != int(got[3]):
		_fail("level revive: coins %d, had %d" % [int(run.get("coin_count")), int(got[3])])
	if _obstacles(run) != 0:
		_fail("level revive: the world should start empty")
	# Prst na ekranu tokom odbrojavanja i poslije: nema poteza.
	var lane0 := int(player.get("lane_index"))
	var finger := Vector2(540, 1400)
	_touch(finger, true)
	await _drag(finger, finger + Vector2(160, 0))
	if int(player.get("lane_index")) != lane0:
		_fail("level revive: a finger during the countdown must not move Pip")
	# Pauza u pripremi → meni; Keep running → opet odbrojavanje.
	await _wait(0.3)
	var t_before := float(run.get("elapsed"))
	run.call("_on_pause_pressed")
	if int(run.get("_state")) != 2:
		_fail("level revive: pause during the countdown should open the menu")
	await _wait(0.3)
	run.call("_on_keep_running")
	if int(run.get("_state")) != 3 or not bool(cd.call("is_running")):
		_fail("level revive: Keep running should count down again")
	if absf(float(run.get("elapsed")) - t_before) > 0.001:
		_fail("level revive: run time moved during the countdown / pause")
	# Kraj odbrojavanja (realno vrijeme), pa ubrzanje.
	var t0 := Time.get_ticks_msec()
	while int(run.get("_state")) == 3 and Time.get_ticks_msec() - t0 < 4000:
		await process_frame
	if int(run.get("_state")) != 0:
		_fail("level revive: the run should start after the countdown (state %d)" % int(run.get("_state")))
		return
	# Isti prst (nije dignut) se pomjeri poslije odbrojavanja — i dalje ništa.
	await _drag(finger + Vector2(160, 0), finger + Vector2(320, 0))
	_touch(finger + Vector2(320, 0), false)
	if int(player.get("lane_index")) != lane0:
		_fail("level revive: a finger left on the screen must not move Pip after the countdown")
	await _check_ramp(run, crash_speed, "level")
	# Jedan Revive po runu.
	run.call("_on_player_hit_obstacle")
	var loot := await _await_scene("loot")
	if loot != null:
		await _frames(3)
		if bool(loot.call("shows_revive")) or bool(_gs.call("_apply_revive_clawback")):
			_fail("only one Revive per run")


## Ubrzanje od pada: monotono, od ≈ K0 do pune (= brzina pri padu) za REVIVE_WARM_SEC; bez prepreka;
## vrijeme runa × k; put staze = puna × vrijeme runa.
func _check_ramp(run: Node, crash_speed: float, label: String) -> void:
	var consts: Dictionary = run.get_script().get_script_constant_map()
	var warm := float(consts["REVIVE_WARM_SEC"])
	var k0 := float(consts["REVIVE_K0"])
	var marker := Node2D.new()
	marker.name = "RampMarker"
	run.get_node("World").add_child(marker)
	marker.position = Vector2(-500.0, -3000.0)
	var y0 := marker.position.y
	var e0 := float(run.get("elapsed"))
	var speeds: Array[float] = []
	var t0 := Time.get_ticks_msec()
	var full_at := -1
	var spawned := 0
	while Time.get_ticks_msec() - t0 < int((warm + 0.6) * 1000.0):
		await process_frame
		if int(run.get("_state")) != 0:
			break
		var s := float(run.get("scroll_speed"))
		speeds.append(s)
		spawned = maxi(spawned, _obstacles(run))
		if full_at < 0 and not bool(run.call("is_revive_warming")):
			full_at = Time.get_ticks_msec() - t0
	if speeds.is_empty():
		_fail("%s: no running frames after the countdown" % label)
		return
	var full := float(run.call("full_speed"))
	print("run_revive_resume_smoke: %s crash %.0f px/s · first %.0f · full %.0f after %d ms · %d frames" % [
		label, crash_speed, speeds[0], full, full_at, speeds.size()])
	if absf(full - crash_speed) > crash_speed * 0.06:
		_fail("%s: full speed %.0f should be the speed at the crash %.0f" % [label, full, crash_speed])
	if speeds[0] > crash_speed * (k0 + 0.12) or speeds[0] < crash_speed * k0 * 0.95:
		_fail("%s: first speed %.0f should be ≈ %.0f × %.0f" % [label, speeds[0], k0, crash_speed])
	for i in range(1, speeds.size()):
		if speeds[i] + 0.01 < speeds[i - 1]:
			_fail("%s: speed fell during the ramp (%.1f → %.1f)" % [label, speeds[i - 1], speeds[i]])
			break
	if full_at < 0 or full_at > int((warm + 0.3) * 1000.0):
		_fail("%s: full speed after %d ms, want ≤ %d" % [label, full_at, int((warm + 0.3) * 1000.0)])
	if absf(speeds[speeds.size() - 1] - full) > 0.5:
		_fail("%s: after the ramp the track should run at full speed (%.0f vs %.0f)" % [label, speeds[speeds.size() - 1], full])
	if spawned > 0:
		_fail("%s: %d obstacle(s) spawned during the safe ramp" % [label, spawned])
	var run_time := float(run.get("elapsed")) - e0
	var real := float(Time.get_ticks_msec() - t0) / 1000.0
	if run_time >= real - 0.3:
		_fail("%s: run time should slow down during the ramp (%.2f run s in %.2f real s)" % [label, run_time, real])
	if is_instance_valid(marker):
		var moved := marker.position.y - y0
		var want := full * run_time
		if absf(moved - want) > want * 0.04 + 6.0:
			_fail("%s: track moved %.0f px, full speed × run time = %.0f" % [label, moved, want])
		marker.queue_free()


# --- 2 · level: Revive pred kraj → cilj stigne do Pipa tačno kad istekne vrijeme ------------------

func _check_level_finish() -> void:
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	var run := await _await_scene("run_scene")
	if run == null:
		return
	await _wait(0.4)
	var dur := float(_gs.call("get_run_duration"))
	var got := await _crash_and_revive(run, dur - 4.0, 3)
	run = got[0]
	if run == null:
		return
	_no_hits(run)
	run.call("skip_resume_countdown")
	var player: Node2D = run.get("player")
	var gate_gap := -1.0
	var t0 := Time.get_ticks_msec()
	while int(run.get("_state")) == 0 and Time.get_ticks_msec() - t0 < 15000:
		var g: Node2D = run.get("finish_gate")
		if g != null and is_instance_valid(g):
			gate_gap = player.position.y - g.position.y
		await process_frame
	if int(run.get("_state")) != 1:
		_fail("level finish after Revive: the run did not end")
		return
	if bool(_gs.get("last_failed")):
		_fail("level finish after Revive: should end at the finish, not as a fail")
	if gate_gap < 0.0 or gate_gap > 60.0:
		_fail("level finish after Revive: the finish line should reach Pip as the time runs out (gap %.0f px)" % gate_gap)
	print("run_revive_resume_smoke: level finish after Revive, gate gap at the end %.1f px" % gate_gap)
	await _await_scene("loot")


# --- 3 · Endless: ista stepenica i brzina, pauza usred ubrzanja, aplikacija u pozadini, Reduce motion

func _check_endless() -> void:
	_gs.set("reduce_motion", true)
	_gs.call("begin_endless_run")
	change_scene_to_file(RUN_SCENE)
	var run := await _await_scene("run_scene")
	if run == null:
		return
	await _wait(0.4)
	run.set("elapsed", 135.0)
	await _frames(3)
	var tier := int(run.get("_endless_tier"))
	var got := await _crash_and_revive(run, 135.0, 4)
	run = got[0]
	if run == null:
		return
	var crash_speed := float(got[1])
	run.call("skip_resume_countdown")
	await _frames(2)
	if int(run.get("_endless_tier")) != tier:
		_fail("Endless revive: Pace %d, fell on %d" % [int(run.get("_endless_tier")), tier])
	# Pauza usred ubrzanja: ubrzanje i vrijeme stoje.
	await _wait(0.6)
	run.call("_on_pause_pressed")
	var k_paused := float(run.call("revive_warm_factor"))
	var e_paused := float(run.get("elapsed"))
	await _wait(0.5)
	if absf(float(run.call("revive_warm_factor")) - k_paused) > 0.0001 or absf(float(run.get("elapsed")) - e_paused) > 0.0001:
		_fail("Endless revive: the ramp and run time must stand while paused")
	if k_paused >= 1.0:
		_fail("Endless revive: the ramp should still run 0.6 s after the countdown (k %.2f)" % k_paused)
	run.call("_on_keep_running")
	run.call("skip_resume_countdown")
	var t0 := Time.get_ticks_msec()
	var spawned := 0
	while bool(run.call("is_revive_warming")) and Time.get_ticks_msec() - t0 < 4000:
		spawned = maxi(spawned, _obstacles(run))
		await process_frame
	await _frames(2)
	var full := float(run.call("full_speed"))
	if absf(full - crash_speed) > crash_speed * 0.02 or absf(float(run.get("scroll_speed")) - full) > 0.5:
		_fail("Endless revive: speed %.0f / full %.0f, fell at %.0f" % [float(run.get("scroll_speed")), full, crash_speed])
	if spawned > 0:
		_fail("Endless revive: obstacles spawned during the ramp")
	# Aplikacija u pozadini usred runa → pauza (meni, pa 3 → 2 → 1).
	run.notification(NOTIFICATION_APPLICATION_PAUSED)
	if int(run.get("_state")) != 2:
		_fail("app in the background during a run should pause it (state %d)" % int(run.get("_state")))
	_gs.set("reduce_motion", false)


func _finish() -> void:
	_gs.set("run_is_endless", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("run_revive_resume_smoke FAILED")
		quit(1)
		return
	print("run_revive_resume_smoke OK")
	quit(0)
