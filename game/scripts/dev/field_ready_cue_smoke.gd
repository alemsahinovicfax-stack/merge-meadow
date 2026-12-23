extends SceneTree

## FIX-HOME-1 (2026-12-17, želja vlasnika): ★3 cvijet spreman za berbu „zove" na tap.
##  1. Otvoreno polje: spreman cvijet dobije znak (sjaj + 3 iskrice), uvede se za ~0,35 s.
##  2. Sjaj i iskrice animira GPU (shader s TIME, iskrice van takta); cvijet u ~6 s bar jednom zaigra (≤ 5°).
##  3. Tap (berba): znak nestaje odmah; sivi izdanak nema znak; tap na izdanak ga ne vraća.
##  4. Zatvoreno polje (ne prima tapove): nijedan cvijet nema znak.
##  5. Reduce motion: znak stoji mirno (iste vrijednosti), bez igre i njihanja; poslije opet živi.
##  6. Izdanak koji ponovo izraste do ★3 opet dobije znak.
##  7. Cijena petlje: _process polja sa svim znakovima vs bez znakova (CPU, µs po frejmu; najviše ×2 + 60 µs).
## S MM_OUT (prozor) snimi polje sa znakovima.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_ready_cue_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _tap(pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down, true)
	await _frames(2)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	root.push_input(up, true)
	await _frames(2)


func _flowers(field: Node) -> Array[Control]:
	var out: Array[Control] = []
	for c in field.get_children():
		if c.is_in_group("meadow_flower") and not c.is_queued_for_deletion():
			out.append(c as Control)
	return out


func _spark(fl: Node, j: int) -> Node2D:
	return fl.get_node_or_null("ReadySpark_%d" % j) as Node2D


## Snimak znaka: nivo, prozirnost sjaja / iskrica, ugao igre.
func _pose(fl: Node) -> Array:
	var glow := fl.get_node_or_null("ReadyGlow") as Sprite2D
	var out: Array = [float(fl.call("get_ready_cue_level")), glow.modulate.a if glow else -1.0]
	for j in 3:
		var sp := _spark(fl, j)
		out.append(sp.modulate.a if sp else -1.0)
	out.append(float(fl.call("get_ready_cue_wiggle")))
	return out


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	await process_frame
	gs.set("tutorial_complete", true)
	gs.set("reduce_motion", false)
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	gs.call("set_active_season", "country_bloom")
	var harvest = gs.get("field_harvest")
	harvest.reset()
	var grown: Dictionary = gs.get("crystal_stash_domain").grown
	grown.clear()
	for t in ["clover", "daisy", "buttercup", "tulip", "pumpkin", "sunflower"]:
		grown[t] = 1
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var menu: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = menu.get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.0)
	var field: Control = stage.get_node("%SeasonField")
	# Pip ne njuši (njuškanje privremeno gasi igru cvijeta) — test gleda samo znak.
	field.call("_stop_wander")
	if not bool(field.call("is_harvest_on")):
		_fail("the open field must take taps")
	var flowers := _flowers(field)
	if flowers.size() < 4:
		_fail("expected a grown meadow, got %d flowers" % flowers.size())

	# --- 1. svi spremni cvjetovi imaju znak ---
	await _wait(0.6)
	for fl in flowers:
		var want := bool(fl.call("is_ready_to_pick"))
		var lvl := float(fl.call("get_ready_cue_level"))
		if want and lvl < 0.99:
			_fail("%s is ready but its cue level is %.2f" % [fl.name, lvl])
		if not want and lvl > 0.0:
			_fail("%s is not ready but shows a cue" % fl.name)
	var fl0: Control = flowers[0]
	var fl0_name := String(fl0.name)
	if fl0.get_node_or_null("ReadyGlow") == null or _spark(fl0, 2) == null:
		_fail("a ready flower needs a glow and 3 sparks")
	elif not (fl0.get_node("ReadyGlow") as CanvasItem).show_behind_parent:
		_fail("the glow must sit behind the flower")

	# --- 2. sjaj i iskrice animira GPU (shader s TIME); igra ide iz petlje polja ---
	if not bool(fl0.call("is_ready_cue_live")):
		_fail("with motion on the cue must run on the GPU shaders")
	else:
		for n in ["ReadyGlow", "ReadySpark_0", "ReadySpark_1", "ReadySpark_2"]:
			var sm := (fl0.get_node(n) as CanvasItem).material as ShaderMaterial
			if sm == null or not sm.shader.code.contains("TIME"):
				_fail("%s must twinkle in a TIME shader" % n)
		var offs := {}
		for j in 3:
			offs[float((_spark(fl0, j).material as ShaderMaterial).get_shader_parameter("offset"))] = true
		if offs.size() != 3:
			_fail("the 3 sparks of one flower must be out of phase")
	var wiggle_max := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6200:
		await process_frame
		var p := _pose(fl0)
		if absf(float(p[1]) - 1.0) > 0.001 or absf(float(p[2]) - 1.0) > 0.001:
			_fail("a settled live cue is fully faded in (glow %.2f, spark %.2f)" % [float(p[1]), float(p[2])])
			break
		for fl in flowers:
			var w := absf(float(fl.call("get_ready_cue_wiggle")))
			wiggle_max[fl.name] = maxf(float(wiggle_max.get(fl.name, 0.0)), w)
	for fl in flowers:
		if bool(fl.call("is_ready_to_pick")) and float(wiggle_max.get(fl.name, 0.0)) < 2.0:
			_fail("%s must wiggle at least once in 6 s (max %.2f°)" % [fl.name, float(wiggle_max.get(fl.name, 0.0))])
		if float(wiggle_max.get(fl.name, 0.0)) > 5.01:
			_fail("%s wiggles too far (%.2f°)" % [fl.name, float(wiggle_max.get(fl.name, 0.0))])

	# --- 3. berba: znak nestaje odmah ---
	harvest.seed_roll = func() -> float: return 1.0
	await _tap(fl0.get_global_rect().get_center())
	if bool(fl0.call("is_ready_to_pick")):
		_fail("the tap must pick %s" % fl0.name)
	if float(fl0.call("get_ready_cue_level")) > 0.0 or (fl0.get_node("ReadyGlow") as CanvasItem).visible:
		_fail("the cue must vanish the moment the flower is picked")
	await _wait(FLOWER_PICK_WAIT)
	if float(fl0.call("get_ready_cue_level")) > 0.0:
		_fail("a grey sprout must not show the cue")
	await _tap(fl0.get_global_rect().get_center())
	await _wait(0.5)
	if float(fl0.call("get_ready_cue_level")) > 0.0:
		_fail("tapping a sprout must not bring the cue back")

	# --- 5. Reduce motion: mirno ---
	var fl1: Control = flowers[1]
	gs.set("reduce_motion", true)
	await _frames(3)
	if bool(field.call("is_swaying")):
		_fail("Reduce motion must stop the field loop")
	var still := _pose(fl1)
	await _wait(1.2)
	var still2 := _pose(fl1)
	if float(still[0]) < 0.99:
		_fail("Reduce motion keeps a still cue on a ready flower (level %.2f)" % float(still[0]))
	if bool(fl1.call("is_ready_cue_live")) or (fl1.get_node("ReadySpark_0") as CanvasItem).material != null:
		_fail("Reduce motion: the cue is a still picture (no shader)")
	for k in still.size():
		if not is_equal_approx(float(still[k]), float(still2[k])):
			_fail("Reduce motion: the cue must not move (%s → %s)" % [str(still), str(still2)])
			break
	if absf(float(still[5])) > 0.0 or absf(fl1.rotation) > 0.0001:
		_fail("Reduce motion: no wiggle, no sway (rot %.4f)" % fl1.rotation)
	# Reduce motion uključen baš usred kratke igre (isti redoslijed kao SeasonField._sync_sway):
	# cvijet se mora ispraviti. Bug 2026-12-23 (kapija builda 22, pun CPU): settle_ready_cue je
	# vraćao ugao igre na 0 bez _apply_xform, pa je cvijet ostajao nagnut do 5° (rot 0,0228).
	var sc0 := fl1.scale
	var consts: Dictionary = (fl1.get_script() as Script).get_script_constant_map()
	var t_mid := float(consts["WIGGLE_SEC"]) * 0.2 - 1.3 * float(int(fl1.get_meta("spot_index", 0)))
	fl1.call("tick_ready", t_mid, 0.016, 2.0)
	if absf(float(fl1.call("get_ready_cue_wiggle"))) < 0.5:
		_fail("setup: the flower should be mid-wiggle (%.2f°)" % float(fl1.call("get_ready_cue_wiggle")))
	fl1.call("set_sway", 0.0)
	fl1.call("settle_ready_cue")
	if absf(fl1.rotation) > 0.0001 or not fl1.scale.is_equal_approx(sc0):
		_fail("Reduce motion mid-wiggle: the flower must stand straight (rot %.4f, scale %s → %s)" % [fl1.rotation, str(sc0), str(fl1.scale)])
	if bool(fl1.call("is_ready_cue_live")):
		_fail("Reduce motion mid-wiggle: the cue goes back to a still picture")
	gs.set("reduce_motion", false)
	field.call("_sync_sway")
	await _wait(2.0)
	if not bool(field.call("is_swaying")) or not bool(fl1.call("is_ready_cue_live")):
		_fail("motion back on: the cue must animate again")

	# --- 6. ponovo izraste → znak ---
	harvest.note_run()
	harvest.note_run()
	field.call("refresh_growth")
	var t_settle := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_settle < 4000:
		await _wait(0.2)
		var cur := field.get_node_or_null(NodePath(fl0_name)) as Control
		if cur != null and bool(cur.call("is_ready_to_pick")) and float(cur.call("get_ready_cue_level")) >= 0.99:
			break
	var again := field.get_node_or_null(NodePath(fl0_name)) as Control
	if again == null or float(again.call("get_ready_cue_level")) < 0.99:
		_fail("a sprout that grows back to ★3 must show the cue again")

	if not OS.get_environment("MM_OUT").is_empty():
		await _wait(0.8)
		var img := root.get_texture().get_image()
		img.save_png(OS.get_environment("MM_OUT").path_join("field_ready_cue.png"))

	# --- 7. cijena petlje (CPU): svi znakovi vs bez znakova ---
	# Naizmjenično 5 puta, uzima se najbrže mjerenje svake strane — testovi idu u 4 paralelna
	# radnika, pa jedno mjerenje zna biti 2× sporije zbog susjeda.
	flowers = _flowers(field)
	var with_cue := INF
	var without := INF
	for _rep in 5:
		with_cue = minf(with_cue, _loop_cost(field, 200))
		for fl in flowers:
			fl.call("set_ready_cue_allowed", false)
		without = minf(without, _loop_cost(field, 200))
		for fl in flowers:
			fl.call("set_ready_cue_allowed", true)
		await process_frame
	print("field_ready_cue_smoke: field loop %.1f µs/frame with cues, %.1f µs without (%d flowers)" % [with_cue, without, flowers.size()])
	# Prva verzija (animacija iz GDScripta) je bila 653 vs 137 µs — znak ne smije praviti takav trošak
	# (GPU verzija: ~180 vs ~105 µs za 13 cvjetova).
	if with_cue > without * 2.0 + 60.0:
		_fail("the cue costs too much CPU: %.1f µs vs %.1f µs per frame" % [with_cue, without])

	# --- 4. zatvoreno polje: nema znaka ---
	stage.call("close_season_field", false)
	await _wait(1.0)
	for fl in _flowers(field):
		if float(fl.call("get_ready_cue_level")) > 0.0:
			_fail("a closed field must not show cues (%s)" % fl.name)
			break

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_ready_cue_smoke FAILED")
		quit(1)
		return
	print("field_ready_cue_smoke OK")
	quit(0)


const FLOWER_PICK_WAIT := 1.4


func _loop_cost(field: Control, n: int) -> float:
	var t0 := Time.get_ticks_usec()
	for _i in n:
		field.call("_process", 1.0 / 60.0)
	return float(Time.get_ticks_usec() - t0) / float(n)
