extends SceneTree

## Build 22 P8 (izmjena 14, smjer D) — traka napretka, ciklus 2: topli kamenovi, tamni pojas,
## veći Pip, cvijet kroz sve faze, finale.
##  1. reset: Pip na kamenu 0, kamen 0 pređen, kamen 1 = NEXT, ostali ispred; sjeme u humci,
##     nijedna oznaka; atlas (SubViewport RailArt) postoji; pojas iza trake postoji.
##  2. jedan kamen naprijed = JEDAN skok: čučanj, luk (> 20 px iznad kamena) sa stretchom i nagibom,
##     sjena na tlu se smanji, doskok (kamen propadne i zanjiše se, prašina), na kamenu 0 nikne
##     oznaka (pop > 1,1 pa 1); poslije Pip stoji na novom kamenu, sve se vrati.
##  3. bez _process: traka i djeca ne rade ništa između skokova (disanje, uši, sjaj su shaderi).
##  4. faze: kamen 2 = klica (pop poslije doskoka + iskrice), preskok više kamenova = bez skoka,
##     kamen 4 = listići, 6 = pupoljak; zadnjih 17 % = otvara se (međusličica → otvoren), sjaj breskva.
##  5. finish(): Pip skoči do cvijeta (luk), pun cvijet, latice i iskrice pa nestanu, zlatni prsten.
##  6. sve lijevo od staza (x < TRACK_LEFT).
##  6b. prekidi: novi skok usred doskoka vrati kamen ravno; preskok usred popa sakrije iskrice.
##  7. Reduce motion: shaderi stoje (motion 0), bez luka i squasha (meki fade), bez popa i čestica;
##     faze i kraj se samo zamijene; prekidač usred runa važi poslije sync_motion().
## Tipovi se ne spominju statički (RunProgressRail zavisi od GameState autoloada).

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## Stanje, ne vrijeme (#115): korak ručnog sata tweenova trake (vidi _rail_tweens).
const RAIL_STEP := 1.0 / 60.0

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


## Stanje, ne vrijeme (#115): tweenovi trake (_hop = skok / fade / finale, _goal_tween = pop / prasak)
## koji upravo idu. Test ih vrti ručno (custom_step, RAIL_STEP) ODMAH poslije okidača, bez frejma
## između (SceneTree ih tada ne dira — obrazac journal_claim_smoke), i uzima uzorak poslije svakog
## koraka: pop / iskrice / latice / fade traju 0,1–0,5 s, a frejm pod punim CPU-om (60–380 ms) bi
## uzorkom jednom po frejmu preskočio vrh.
func _rail_tweens(rail: Control) -> Array[Tween]:
	var out: Array[Tween] = []
	for key in ["_hop", "_goal_tween"]:
		var tw := rail.get(key) as Tween
		if tw != null and tw.is_valid() and tw.is_running():
			out.append(tw)
	return out


## Jedan ručni korak (RAIL_STEP) svih tweenova; false kad su svi gotovi (ili ubijeni).
func _rail_step(tws: Array[Tween]) -> bool:
	var any := false
	for tw in tws:
		if tw.is_valid() and tw.is_running():
			tw.custom_step(RAIL_STEP)
			any = true
	return any


## Ručno `sec` sekundi (koraci ≤ RAIL_STEP, zbir tačno `sec`).
func _rail_advance(tws: Array[Tween], sec: float) -> void:
	var n := maxi(1, ceili(sec / RAIL_STEP))
	for _i in n:
		for tw in tws:
			if tw.is_valid() and tw.is_running():
				tw.custom_step(sec / float(n))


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
	var shadow := rail.get_node("PipShadow") as Node2D
	var glow := rail.get_node("StonePulse") as CanvasItem
	var jumps := int(script.get("JUMPS"))
	var c_seed := int(script.get("SEED"))
	var c_sprout := int(script.get("SPROUT"))
	var c_leaves := int(script.get("LEAVES"))
	var c_bud := int(script.get("BUD"))
	var c_open := int(script.get("OPEN"))
	var c_full := int(script.get("FULL"))
	var c_opening := int(script.get("FRAME_OPENING"))

	# 1. reset
	rail.call("reset")
	await _frames(2)
	if int(rail.call("current_stone")) != 0 or int(rail.call("hop_count")) != 0:
		_fail("reset: stone %d hops %d" % [int(rail.call("current_stone")), int(rail.call("hop_count"))])
	_near_v("reset feet", pip.position, script.call("feet_on", 0))
	_check_states(rail, 0)
	if int(rail.call("flower_phase")) != c_seed or int(rail.call("flower_frame")) != c_seed:
		_fail("reset: the flower should be a seed")
	if _marks_on(rail) != 0:
		_fail("reset: no stone marks yet")
	var vp := rail.call("art_viewport") as SubViewport
	if vp == null or vp.size != (script.get("ATLAS_PX") as Vector2i) or not vp.transparent_bg:
		_fail("atlas SubViewport RailArt missing or wrong size")
	if rail.get_node_or_null("RailBand") == null:
		_fail("dark band behind the rail missing")
	# Build 22 P13: Pip na traci je novi rig (UiPip) u opremljenom skinu, bez sjene riga (traka ima svoju).
	# Stanje, ne vrijeme (#115): atlas skina se pravi na radnoj niti — pod punim CPU-om i 10+ s; rok 30 s
	# je gornja granica (poruka zadržava stari tekst).
	await SmokeWait.until(func() -> bool: return rail.call("pip_actor") != null, 30.0)
	var actor := rail.call("pip_actor") as Node2D
	if actor == null:
		_fail("rail Pip should be the UiPip rig (no actor after 4 s)")
	else:
		var want := str(load("res://scripts/visual/ui_pip.gd").call("equipped_skin_key"))
		if str(actor.get("skin")) != want or bool(actor.get("show_shadow")) or str(actor.get("view")) != "front":
			_fail("rail Pip: skin %s (want %s), shadow %s, view %s" % [actor.get("skin"), want, str(actor.get("show_shadow")), actor.get("view")])

	# 2. jedan skok
	var feet1: Vector2 = script.call("feet_on", 1)
	var stone1 := rail.get_node("Stone1") as Node2D
	var mark0 := rail.get_node("Stone0/Mark") as Node2D
	var base1 := stone1.position.y
	var p1 := 1.0 / float(jumps) + 0.01
	# P13: skok je tween u stvarnom vremenu; uzorak je jednom po frejmu, pa dug frejm (paralelni testovi)
	# preskoči vrh (dip / pop). Usporeno vrijeme = više uzoraka po skoku, isti oblik.
	Engine.time_scale = 0.25
	rail.call("set_progress", p1)
	if not bool(rail.call("is_hopping")) or int(rail.call("hop_count")) != 1:
		_fail("one stone ahead should start exactly one hop")
	var top_y := 1e9
	var max_stretch := 0.0
	var min_squash := 9.0
	var max_lean := 0.0
	var max_dip := 0.0
	var max_wobble := 0.0
	var min_shadow := 9.0
	var max_mark := 0.0
	var dust_seen := false
	var t0 := Time.get_ticks_msec()
	while bool(rail.call("is_hopping")) and Time.get_ticks_msec() - t0 < 8000:
		top_y = minf(top_y, pip.position.y)
		max_stretch = maxf(max_stretch, pip.scale.y)
		min_squash = minf(min_squash, pip.scale.y)
		max_lean = maxf(max_lean, absf(pip.rotation))
		max_dip = maxf(max_dip, stone1.position.y - base1)
		max_wobble = maxf(max_wobble, absf(stone1.rotation))
		min_shadow = minf(min_shadow, shadow.scale.x)
		if mark0.visible:
			max_mark = maxf(max_mark, mark0.scale.x)
		for i in 6:
			if (rail.get_node("Dust%d" % i) as CanvasItem).visible:
				dust_seen = true
		await process_frame
	# Marka kamena 0 iskoči i poslije slijetanja — dočekaj kraj popa u istom usporenom vremenu.
	var tm := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tm < 1200:
		if mark0.visible:
			max_mark = maxf(max_mark, mark0.scale.x)
		await process_frame
	Engine.time_scale = 1.0
	if top_y > feet1.y - 20.0:
		_fail("hop should arc above the stone (top %.1f, feet %.1f)" % [top_y, feet1.y])
	if max_stretch < 1.05 or min_squash > 0.92:
		_fail("hop should squash and stretch (scale.y %.2f … %.2f)" % [min_squash, max_stretch])
	if max_lean < 0.05:
		_fail("Pip should lean into the jump (max %.2f rad)" % max_lean)
	if max_dip < 2.0 or max_wobble < 0.02:
		_fail("landing stone should dip and wobble (dip %.1f px, wobble %.3f rad)" % [max_dip, max_wobble])
	if min_shadow > 0.8:
		_fail("shadow should shrink while Pip is in the air (min %.2f)" % min_shadow)
	if not dust_seen:
		_fail("landing should kick up dust")
	if max_mark < 1.1:
		_fail("the stone Pip left should sprout a mark with a pop (max scale %.2f)" % max_mark)
	await _frames(2)
	_near_v("after hop feet", pip.position, feet1)
	if not is_equal_approx(stone1.position.y, base1) or not is_zero_approx(stone1.rotation):
		_fail("stone should spring back (%.1f vs %.1f, rot %.3f)" % [stone1.position.y, base1, stone1.rotation])
	if not pip.scale.is_equal_approx(Vector2.ONE) or not is_zero_approx(pip.rotation):
		_fail("Pip back to rest after landing, got scale %s rot %.3f" % [str(pip.scale), pip.rotation])
	if not mark0.visible or not mark0.scale.is_equal_approx(Vector2.ONE):
		_fail("mark on stone 0 should stay at scale 1")
	_check_states(rail, 1)
	print("run_progress_stones_smoke: hop top %.0f (feet %.0f) stretch %.2f squash %.2f lean %.2f dip %.1f wobble %.3f" % [
		top_y, feet1.y, max_stretch, min_squash, max_lean, max_dip, max_wobble])

	# 3. ništa po frejmu između skokova
	if _any_processing(rail):
		_fail("rail must not run _process between hops")
	rail.call("set_progress", p1 + 0.02)
	if bool(rail.call("is_hopping")) or int(rail.call("hop_count")) != 1:
		_fail("progress within a stone must not hop")

	# 4. faze cvijeta
	rail.call("set_progress", 2.0 / float(jumps) + 0.01)
	if int(rail.call("flower_phase")) != c_sprout:
		_fail("stone 2 → sprout (phase %d)" % int(rail.call("flower_phase")))
	if int(rail.call("flower_frame")) != c_seed:
		_fail("the sprout pop should wait for the landing")
	var max_pop := 0.0
	var spark_seen := false
	# Stanje, ne vrijeme (#115): skok + pop (iznad 1,08 samo ~0,13 s) ručno do kraja, uzorak po koraku.
	var tws_pop := _rail_tweens(rail)
	for _i in ceili(1.3 / RAIL_STEP):
		max_pop = maxf(max_pop, goal.scale.y)
		if (rail.get_node("Spark0") as CanvasItem).visible:
			spark_seen = true
		if not _rail_step(tws_pop):
			break
	if max_pop < 1.08 or int(rail.call("flower_frame")) != c_sprout or not goal.scale.is_equal_approx(Vector2.ONE):
		_fail("sprout: pop (max %.2f) then frame %d at scale %s" % [max_pop, int(rail.call("flower_frame")), str(goal.scale)])
	if not spark_seen:
		_fail("phase pop should twinkle")
	rail.call("set_progress", 0.6)
	var k6 := int(script.call("stone_for", 0.6))
	if bool(rail.call("is_hopping")) or int(rail.call("hop_count")) != 2 or int(rail.call("current_stone")) != k6:
		_fail("jumping several stones should place Pip without a hop (stone %d)" % int(rail.call("current_stone")))
	_near_v("skip feet", pip.position, script.call("feet_on", k6))
	_check_states(rail, k6)
	if _marks_on(rail) != k6:
		_fail("every passed stone should carry a mark (%d / %d)" % [_marks_on(rail), k6])
	await _wait(0.6)
	if int(rail.call("flower_frame")) != c_leaves:
		_fail("stone 4 → leaves (frame %d)" % int(rail.call("flower_frame")))
	rail.call("set_progress", 0.8)
	await _wait(0.6)
	if bool(rail.call("is_low")) or int(rail.call("flower_frame")) != c_bud:
		_fail("80 %%: not low yet, bud (frame %d)" % int(rail.call("flower_frame")))
	var gold := glow.modulate
	rail.call("set_progress", 0.86)
	if not bool(rail.call("is_low")) or int(rail.call("flower_phase")) != c_open:
		_fail("86 %: low, the bud opens")
	var opening_seen := false
	# Stanje, ne vrijeme (#115): dva popa (1,24 s) ručno do kraja — tajmerska petlja od 1,6 s je pod
	# opterećenjem znala stati prije zadnje sličice.
	var tws_open := _rail_tweens(rail)
	for _i in ceili(1.6 / RAIL_STEP):
		if int(rail.call("flower_frame")) == c_opening:
			opening_seen = true
		if not _rail_step(tws_open):
			break
	if not opening_seen or int(rail.call("flower_frame")) != c_open:
		_fail("bud → opening → open (seen %s, frame %d)" % [str(opening_seen), int(rail.call("flower_frame"))])
	if glow.modulate.is_equal_approx(gold) or glow.modulate.b < gold.b:
		_fail("low: the stone glow should turn peach (%s)" % str(glow.modulate))
	if ring.visible:
		_fail("finish ring waits for finish()")

	# 5. finish
	var ffeet: Vector2 = script.call("finale_feet")
	rail.call("finish")
	if not ring.visible or int(rail.call("flower_phase")) != c_full:
		_fail("finish: ring + full flower phase at once")
	top_y = 1e9
	var petal_seen := false
	# Stanje, ne vrijeme (#115): finale (skok 0,56 s, prasak do 1,33 s) ručno do kraja — vrh luka i
	# latice imaju prozor ~0,1–0,2 s, a tajmerska petlja od 1,5 s je znala stati prije kraja praska.
	var tws_fin := _rail_tweens(rail)
	for _i in ceili(1.5 / RAIL_STEP):
		top_y = minf(top_y, pip.position.y)
		if (rail.get_node("Petal0") as CanvasItem).visible:
			petal_seen = true
		if not _rail_step(tws_fin):
			break
	if top_y > ffeet.y - 40.0:
		_fail("finale: Pip should leap to the flower (top %.0f, feet %.0f)" % [top_y, ffeet.y])
	_near_v("finale feet", pip.position, ffeet)
	if not petal_seen:
		_fail("finale: petals should burst")
	for i in 8:
		if (rail.get_node("Petal%d" % i) as CanvasItem).visible:
			_fail("finale: petal %d should be gone after the burst" % i)
	if int(rail.call("flower_frame")) != c_full or ring.modulate.a < 0.99 or int(rail.call("current_stone")) != jumps:
		_fail("finale: full flower %d, ring alpha %.2f, stone %d" % [int(rail.call("flower_frame")), ring.modulate.a, int(rail.call("current_stone"))])
	if not (rail.get_node("Stone%d/Mark" % jumps) as CanvasItem).visible:
		_fail("finale: the last stone gets its mark too")
	var gc := rail.call("flag_center") as Vector2
	if not rail.get_global_rect().grow(60.0).has_point(gc):
		_fail("flag_center %s should sit on the rail" % str(gc))

	# 6. lijevo od staza
	var right := 0.0
	for i in jumps + 1:
		var c: Vector2 = script.call("stone_center", i)
		right = maxf(right, rail.position.x + c.x + float(script.call("stone_rx", i)) + 14.0)
		var f: Vector2 = script.call("feet_on", i)
		right = maxf(right, rail.position.x + f.x + float(script.get("PIP_FRAME")) * 0.3)
	right = maxf(right, rail.position.x + (script.call("goal_center") as Vector2).x + float(script.get("GOAL_R")))
	right = maxf(right, float(script.get("BAND_RIGHT")))
	if right > float(UiRun.TRACK_LEFT):
		_fail("rail art reaches into the lanes (%.0f > %d)" % [right, UiRun.TRACK_LEFT])

	# 6b. prekidi
	rail.call("reset")
	await _frames(2)
	rail.call("set_progress", p1)
	# Stanje, ne vrijeme (#115): skok ručno tačno do 85 % (usred doskoka) — tajmer pod opterećenjem
	# preleti kraj skoka (0,5 s) i prekid bi se provjeravao na mirnom kamenu (ne dokazuje ništa).
	_rail_advance(_rail_tweens(rail), float(script.get("HOP_SEC")) * 0.85)
	rail.call("set_progress", 2.0 / float(jumps) + 0.01)
	if not is_zero_approx(stone1.rotation) or not is_equal_approx(stone1.position.y, base1):
		_fail("a new hop must straighten the stone it interrupts (rot %.3f)" % stone1.rotation)
	var spark_on := false
	# Stanje, ne vrijeme (#115): ručno do prve iskrice (prozor ~0,35 s), pa preskok odmah — usred popa.
	var tws_int := _rail_tweens(rail)
	for _i in ceili(1.5 / RAIL_STEP):
		spark_on = (rail.get_node("Spark0") as CanvasItem).visible
		if spark_on or not _rail_step(tws_int):
			break
	if not spark_on:
		_fail("interrupt setup: the sprout pop should twinkle")
	rail.call("set_progress", 0.8)
	for j in 5:
		if (rail.get_node("Spark%d" % j) as CanvasItem).visible:
			_fail("a skip mid-pop must hide spark %d" % j)
	if int(rail.call("flower_frame")) != c_bud or not goal.scale.is_equal_approx(Vector2.ONE):
		_fail("a skip mid-pop shows the new phase at once (frame %d)" % int(rail.call("flower_frame")))

	# 7. Reduce motion
	_gs.set("reduce_motion", true)
	rail.call("sync_motion")
	rail.call("reset")
	await _frames(2)
	for path in ["ProgressPip", "StonePulse", "Goal"]:
		var mat := (rail.get_node(path) as CanvasItem).material as ShaderMaterial
		if float(mat.get_shader_parameter("motion")) != 0.0:
			_fail("Reduce motion: %s shader must stop" % path)
	var feet_rm: Vector2 = script.call("feet_on", 1)
	rail.call("set_progress", p1)
	var lowest_a := 1.0
	var highest := 1e9
	# Stanje, ne vrijeme (#115): fade (0,12 + 0,18 s; alfa < 0,5 samo ~0,15 s) ručno do kraja, uzorak
	# po koraku — frejm od 300 ms bi ga cijelog preskočio.
	var tws_rm := _rail_tweens(rail)
	for _i in ceili(2.0 / RAIL_STEP):
		if not bool(rail.call("is_hopping")):
			break
		lowest_a = minf(lowest_a, pip.modulate.a)
		highest = minf(highest, pip.position.y)
		if not pip.scale.is_equal_approx(Vector2.ONE):
			_fail("Reduce motion: no squash / stretch")
		for i in 6:
			if (rail.get_node("Dust%d" % i) as CanvasItem).visible:
				_fail("Reduce motion: no dust")
		_rail_step(tws_rm)
	if highest < minf(feet_rm.y, (script.call("feet_on", 0) as Vector2).y) - 1.0:
		_fail("Reduce motion: Pip must not arc (top %.1f)" % highest)
	if lowest_a > 0.5:
		_fail("Reduce motion: Pip should fade between stones (lowest alpha %.2f)" % lowest_a)
	await _frames(2)
	_near_v("RM feet", pip.position, feet_rm)
	if pip.modulate.a < 0.99:
		_fail("Reduce motion: Pip fully visible after the fade")
	rail.call("set_progress", 2.0 / float(jumps) + 0.01)
	await _frames(1)
	if int(rail.call("flower_frame")) != c_sprout or not goal.scale.is_equal_approx(Vector2.ONE):
		_fail("Reduce motion: the sprout appears at once, no pop")
	rail.call("set_progress", 0.86)
	await _frames(2)
	if int(rail.call("flower_frame")) != c_open:
		_fail("Reduce motion: the flower opens at once")
	rail.call("finish")
	await _frames(1)
	if int(rail.call("flower_frame")) != c_full or ring.modulate.a < 0.99:
		_fail("Reduce motion: full flower and ring at once")
	highest = 1e9
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600:
		highest = minf(highest, pip.position.y)
		for i in 8:
			if (rail.get_node("Petal%d" % i) as CanvasItem).visible:
				_fail("Reduce motion: no petal burst")
		await process_frame
	_near_v("RM finale feet", pip.position, ffeet)
	if highest < minf(ffeet.y, (script.call("feet_on", jumps) as Vector2).y) - 1.0:
		_fail("Reduce motion: no leap at the end (top %.1f)" % highest)
	_gs.set("reduce_motion", false)
	rail.call("sync_motion")
	if float((pip.material as ShaderMaterial).get_shader_parameter("motion")) != 1.0:
		_fail("sync_motion: Pip shader back on")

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


func _marks_on(rail: Control) -> int:
	var n := 0
	for i in int((rail.get_script() as GDScript).get("STONES")):
		if (rail.get_node("Stone%d/Mark" % i) as CanvasItem).visible:
			n += 1
	return n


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
