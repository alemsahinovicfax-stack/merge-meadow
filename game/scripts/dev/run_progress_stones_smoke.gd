extends SceneTree

## Build 22 P8 (izmjena 14, smjer D): traka napretka = kamenovi + Pip cijelim tijelom koji skače.
##  1. reset: Pip na kamenu 0, kamen 0 pređen, kamen 1 = cilj (NEXT), ostali ispred; pupoljak zatvoren.
##  2. jedan kamen naprijed = JEDAN skok: luk (Pip > 20 px iznad kamena), stretch u zraku, doskok
##     (kamen propadne, prašina), pa Pip stoji na novom kamenu; kamen se vrati, prašina nestane.
##  3. bez _process: traka i djeca ne rade ništa između skokova (disanje i puls su shaderi).
##  4. preskok više kamenova (npr. Revive / test) = bez skoka, Pip odmah na kamenu.
##  5. zadnjih 17 %: pupoljak se otvori (tween), finish(): prsten + Pip na zadnjem kamenu.
##  6. Reduce motion: bez luka (Pip nikad iznad kamena), meki fade, disanje i puls stoje (motion 0);
##     prekidač usred runa važi poslije sync_motion().
##  7. sve lijevo od staza (x < TRACK_LEFT).
## Tipovi se ne spominju statički (RunProgressRail zavisi od GameState autoloada).

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_progress_stones_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	_gs = get_root().get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("run_level", 5)
	_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	get_root().add_child(run)
	await _frames(30)
	run.set("_state", 2)
	var rail := run.get_node("HUD/TopHud/ProgressRail") as Control
	var script: GDScript = rail.get_script()
	var pip := rail.get_node("ProgressPip") as Node2D
	var goal := rail.get_node("Goal") as Node2D
	var ring := rail.get_node("FinishRing") as CanvasItem
	var jumps := int(script.get("JUMPS"))
	var hop_sec := float(script.get("HOP_SEC"))

	# 1. reset
	rail.call("reset")
	await _frames(2)
	if int(rail.call("current_stone")) != 0 or int(rail.call("hop_count")) != 0:
		_fail("reset: stone %d hops %d" % [int(rail.call("current_stone")), int(rail.call("hop_count"))])
	_near_v("reset feet", pip.position, script.call("feet_on", 0))
	_check_states(rail, 0)
	if float(goal.get("open")) > 0.0:
		_fail("bud should be closed at the start")

	# 2. jedan skok
	var feet1: Vector2 = script.call("feet_on", 1)
	var stone1 := rail.get_node("Stone1") as Node2D
	var base1 := stone1.position.y
	var p1 := 1.0 / float(jumps) + 0.01
	rail.call("set_progress", p1)
	if not bool(rail.call("is_hopping")) or int(rail.call("hop_count")) != 1:
		_fail("one stone ahead should start exactly one hop")
	var top_y := 1e9
	var max_stretch := 0.0
	var max_dip := 0.0
	var dust_seen := false
	var t0 := Time.get_ticks_msec()
	while bool(rail.call("is_hopping")) and Time.get_ticks_msec() - t0 < 2000:
		top_y = minf(top_y, pip.position.y)
		max_stretch = maxf(max_stretch, pip.scale.y)
		max_dip = maxf(max_dip, stone1.position.y - base1)
		for c in rail.get_children():
			if c.get_class() == "Node2D" and c.name.begins_with("@") and (c as CanvasItem).visible and c != pip:
				dust_seen = true
		await process_frame
	if top_y > feet1.y - 20.0:
		_fail("hop should arc above the stone (top %.1f, feet %.1f)" % [top_y, feet1.y])
	if max_stretch < 1.05:
		_fail("hop should stretch in the air (max scale.y %.2f)" % max_stretch)
	if max_dip < 2.0:
		_fail("landing stone should dip (max %.1f px)" % max_dip)
	if not dust_seen:
		_fail("landing should kick up dust")
	await _frames(2)
	_near_v("after hop feet", pip.position, feet1)
	if not is_equal_approx(stone1.position.y, base1):
		_fail("stone should spring back (%.1f vs %.1f)" % [stone1.position.y, base1])
	if not pip.scale.is_equal_approx(Vector2.ONE):
		_fail("Pip scale back to 1 after landing, got %s" % str(pip.scale))
	_check_states(rail, 1)
	print("run_progress_stones_smoke: hop top %.0f (feet %.0f) stretch %.2f dip %.1f" % [top_y, feet1.y, max_stretch, max_dip])

	# 3. ništa po frejmu između skokova
	if _any_processing(rail):
		_fail("rail must not run _process between hops")
	# Isti kamen, sitan napredak: bez novog skoka.
	rail.call("set_progress", p1 + 0.02)
	if bool(rail.call("is_hopping")) or int(rail.call("hop_count")) != 1:
		_fail("progress within a stone must not hop")

	# 4. preskok više kamenova
	rail.call("set_progress", 0.6)
	var k6 := int(script.call("stone_for", 0.6))
	if bool(rail.call("is_hopping")) or int(rail.call("hop_count")) != 1 or int(rail.call("current_stone")) != k6:
		_fail("jumping several stones should place Pip without a hop (stone %d)" % int(rail.call("current_stone")))
	_near_v("skip feet", pip.position, script.call("feet_on", k6))
	_check_states(rail, k6)

	# 5. low + finish
	rail.call("set_progress", 0.8)
	await _wait(hop_sec + 0.1)
	if bool(rail.call("is_low")) or float(goal.get("open")) > 0.0:
		_fail("80 %: not low yet, bud closed")
	rail.call("set_progress", 0.86)
	await _wait(0.7)
	if not bool(rail.call("is_low")) or float(goal.get("open")) < 0.99:
		_fail("86 %%: low and the flower open (open %.2f)" % float(goal.get("open")))
	if ring.visible:
		_fail("finish ring waits for finish()")
	rail.call("finish")
	await _wait(hop_sec + 0.3)
	if not ring.visible or int(rail.call("current_stone")) != jumps:
		_fail("finish: ring + Pip on the last stone (stone %d)" % int(rail.call("current_stone")))
	_near_v("finish feet", pip.position, script.call("feet_on", jumps))
	var gc := rail.call("flag_center") as Vector2
	if not rail.get_global_rect().grow(40.0).has_point(gc):
		_fail("flag_center %s should sit on the rail" % str(gc))

	# 7. lijevo od staza
	var right := 0.0
	for i in jumps + 1:
		var c: Vector2 = script.call("stone_center", i)
		right = maxf(right, rail.position.x + c.x + float(script.call("stone_rx", i)) + 12.0)
	right = maxf(right, rail.position.x + (script.call("goal_center") as Vector2).x + float(script.get("GOAL_R")) * 1.3)
	right = maxf(right, rail.position.x + feet1.x + float(script.get("PIP_FRAME")) * 0.3)
	if right > float(UiRun.TRACK_LEFT):
		_fail("rail art reaches into the lanes (%.0f > %d)" % [right, UiRun.TRACK_LEFT])

	# 6. Reduce motion
	_gs.set("reduce_motion", true)
	rail.call("sync_motion")
	rail.call("reset")
	await _frames(2)
	var pip_mat := pip.material as ShaderMaterial
	var pulse_mat := (rail.get_node("StonePulse") as CanvasItem).material as ShaderMaterial
	if float(pip_mat.get_shader_parameter("motion")) != 0.0 or float(pulse_mat.get_shader_parameter("motion")) != 0.0:
		_fail("Reduce motion: breathing and pulse must stop")
	var feet_rm: Vector2 = script.call("feet_on", 1)
	rail.call("set_progress", p1)
	var lowest_a := 1.0
	var highest := 1e9
	t0 = Time.get_ticks_msec()
	while bool(rail.call("is_hopping")) and Time.get_ticks_msec() - t0 < 2000:
		lowest_a = minf(lowest_a, pip.modulate.a)
		highest = minf(highest, pip.position.y)
		if not pip.scale.is_equal_approx(Vector2.ONE):
			_fail("Reduce motion: no squash / stretch")
		await process_frame
	if highest < minf(feet_rm.y, (script.call("feet_on", 0) as Vector2).y) - 1.0:
		_fail("Reduce motion: Pip must not arc (top %.1f)" % highest)
	if lowest_a > 0.5:
		_fail("Reduce motion: Pip should fade between stones (lowest alpha %.2f)" % lowest_a)
	await _frames(2)
	_near_v("RM feet", pip.position, feet_rm)
	if pip.modulate.a < 0.99:
		_fail("Reduce motion: Pip fully visible after the fade")
	rail.call("set_progress", 0.86)
	await _frames(2)
	if float(goal.get("open")) < 0.99:
		_fail("Reduce motion: flower opens at once")
	_gs.set("reduce_motion", false)
	rail.call("sync_motion")
	if float(pip_mat.get_shader_parameter("motion")) != 1.0:
		_fail("sync_motion: breathing back on")

	run.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("run_progress_stones_smoke FAILED")
		quit(1)
	else:
		print("run_progress_stones_smoke OK")
		quit(0)


func _near_v(what: String, got: Vector2, want: Vector2) -> void:
	if got.distance_to(want) > 1.5:
		_fail("%s: got %s want %s" % [what, str(got), str(want)])


func _check_states(rail: Control, k: int) -> void:
	var n := int((rail.get_script() as GDScript).get("STONES"))
	for i in n:
		var st := rail.get_node("Stone%d" % i)
		var want := 0
		if i <= k:
			want = 2
		elif i == k + 1:
			want = 1
		if int(st.get("state")) != want:
			_fail("stone %d state %d want %d (Pip on %d)" % [i, int(st.get("state")), want, k])


func _any_processing(n: Node) -> bool:
	if n.is_processing() or n.is_physics_processing():
		return true
	for c in n.get_children():
		if _any_processing(c):
			return true
	return false
