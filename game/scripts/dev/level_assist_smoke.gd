extends SceneTree

## Build 24 · težina levela (BAL-01, docs/06-production/build-24/tezina-levela.md) i #411 adaptivna
## težina (stepenice levels.json "second_wind_steps"): prava run scena na levelu 20.
##   · kako ide u igru: tri prava pada zaredom u run sceni (udar u prepreku → loot) — prva dva starta su
##     tabela, treći ima ×0,75 (2 pada), četvrti ×0,55 (3 pada) i toplu pilulu „A gentle breeze helps you"
##   · mreža: 7 padova zaredom → ×0,05 toka prepreka i bez parova; trajanje i brzina isti
##   · prekidači isključeni: tok prepreka = tabela, uvod kaže „<pojas> · 2:00"
##   · blaža kriva + Second wind uključeni: ×0,53 (kriva) × 0,55 (3 pada), pilula stane u ekran
## Autoloadi preko get_node / call (katalog #108). Save: CampSmokeUtil backup / restore.

const SID := "country_bloom"
const LEVEL := 20
## Padova zaredom prije starta → [stepenica, tok prepreka, parovi ×] (isporučeno, #411).
const REAL_FAILS := {0: [0, 1.0, 1.0], 1: [0, 1.0, 1.0], 2: [1, 0.75, 1.0], 3: [2, 0.55, 1.0]}

var _backup := ""
var _failed := false
var _gs: Node
var _lib: Node
var _base: Object
var _base_rows := 0.0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("level_assist_smoke: %s" % msg)


func _quit() -> void:
	if _lib != null:
		_lib.call("reload_assist")
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("level_assist_smoke FAILED")
		quit(1)
	else:
		print("level_assist_smoke OK")
		quit(0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_lib = root.get_node("RunLevelLibrary")
	_lib.call("reload_assist")
	if bool(_lib.get("gentle_curve_enabled")) or not bool(_lib.get("second_wind_enabled")):
		_fail("levels.json should ship with Second wind ON and the gentle curve OFF (review N-28)")
	_gs.set("tutorial_complete", true)
	_gs.call("set_active_season", SID)
	_gs.set("run_is_endless", false)
	var lp: Object = _gs.get("level_path_domain")
	lp.call("set_level", SID, LEVEL)
	lp.call("clear_fail_streak", SID)
	_base = _lib.call("base_level", LEVEL)
	_base_rows = float(_base.get("spawn_chance")) * float(_base.get("obstacle_chance")) \
		/ float(_base.get("spawn_interval")) * float(_base.get("obstacle_rate_mult"))

	# --- kako ide u igru: tri prava pada zaredom, pa lakši level ---
	for fails in 4:
		var run: Node = await _open_run()
		if run == null:
			_quit()
			return
		var want: Array = REAL_FAILS[fails]
		_check_run(run, "after %d fails" % fails, float(want[1]), float(want[2]), int(want[0]))
		if fails == 3:
			break
		run.call("_on_player_hit_obstacle")
		if await _await_scene("loot") == null:
			_quit()
			return
		var streak := int(lp.call("fail_streak_of", SID, LEVEL))
		if streak != fails + 1:
			_fail("a real fail should grow the streak to %d, it is %d" % [fails + 1, streak])
		if int(_gs.get("run_level")) != LEVEL:
			_fail("a fail must not move Pip (level %d)" % int(_gs.get("run_level")))

	# --- mreža: 7 padova zaredom ---
	for _i in 4:
		lp.call("note_fail", SID, LEVEL)
	var net: Node = await _open_run()
	if net == null:
		_quit()
		return
	_check_run(net, "net (7 fails)", 0.05, 0.0, 4)

	# --- isključeno: isto kao prije ---
	_lib.call("set_assist", false, false)
	var off: Node = await _open_run()
	if off == null:
		_quit()
		return
	_check_run(off, "off", 1.0, 1.0, 0)

	# --- uključeno: blaža kriva × Second wind (3 pada) ---
	_lib.call("set_assist", true, true)
	lp.call("clear_fail_streak", SID)
	for _i in 3:
		lp.call("note_fail", SID, LEVEL)
	var on: Node = await _open_run()
	if on == null:
		_quit()
		return
	var curve: Object = _lib.call("gentle_level", LEVEL)
	_check_run(on, "on", 0.53 * 0.55, float(curve.get("pair_chance")) / float(_base.get("pair_chance")), 2)
	_quit()


func _open_run() -> Node:
	_gs.set("resume_pending", false)
	var err := change_scene_to_file("res://scenes/run/run_scene.tscn")
	if err != OK:
		_fail("run scene load failed %d" % err)
		return null
	await _frames(20)
	var run := current_scene
	if run == null or not run.has_method("obstacle_rows_per_sec"):
		_fail("run controller missing")
		return null
	return run


func _await_scene(part: String, limit: float = 10.0) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		var cs := current_scene
		if cs != null and cs.scene_file_path.contains(part) and cs.is_node_ready():
			return cs
		await process_frame
	_fail("scene %s did not open (now %s)" % [part, current_scene.scene_file_path if current_scene else "none"])
	return null


func _check_run(run: Node, tag: String, want_scale: float, want_pairs: float, want_step: int) -> void:
	if int(_gs.get("run_level")) != LEVEL:
		_fail("%s: run should be level %d, is %d" % [tag, LEVEL, int(_gs.get("run_level"))])
	# Poziv metode koje nema prekine ovu funkciju prije ijedne provjere (A/B na starom kodu je prošao).
	var step := -1
	if _gs.has_method("second_wind_step_of_run"):
		step = int(_gs.call("second_wind_step_of_run"))
	else:
		_fail("%s: GameState has no second_wind_step_of_run() (build 25 reads the step)" % tag)
	if step != want_step:
		_fail("%s: Second wind step %d, want %d" % [tag, step, want_step])
	var scale := float(run.call("obstacle_scale"))
	if absf(scale - want_scale) > 0.0005:
		_fail("%s: obstacle scale %.4f, want %.4f" % [tag, scale, want_scale])
	var rows := float(run.call("obstacle_rows_per_sec"))
	if absf(rows - _base_rows * want_scale) > 0.001:
		_fail("%s: obstacle rows %.4f / s, want %.4f" % [tag, rows, _base_rows * want_scale])
	var pairs := float(run.get("_pair_chance"))
	var want_pc := float(_base.get("pair_chance")) * want_pairs
	if absf(pairs - want_pc) > 0.0005:
		_fail("%s: pair chance %.3f, want %.3f" % [tag, pairs, want_pc])
	if absf(float(_gs.call("get_run_duration")) - 120.0) > 0.01:
		_fail("%s: level %d should still last 2:00" % [tag, LEVEL])
	# Build 24 pregled #12: trajanje se računa jednom na startu runa, ne svaki frejm.
	var cached: Variant = run.get("_run_duration")
	if cached == null or absf(float(cached) - float(_gs.call("get_run_duration"))) > 0.001:
		_fail("%s: the run should keep its duration from the start (%s, want %.2f)" % [tag, str(cached), float(_gs.call("get_run_duration"))])
	var helped := want_step > 0
	var cut := float(_gs.get("run_second_wind_cut"))
	if helped != (cut > 0.0):
		_fail("%s: Second wind cut %.2f" % [tag, cut])
	var intro: Object = run.get("level_intro")
	if intro == null:
		_fail("%s: level intro missing" % tag)
		return
	var sub := str(intro.call("sub_text"))
	if helped:
		if sub != UiLevels.S_SECOND_WIND:
			_fail("%s: intro pill should say '%s', says '%s'" % [tag, UiLevels.S_SECOND_WIND, sub])
		var w := UiPopups.text_w(900, UiLevels.INTRO_SUB_FONT, sub) + 18.0 + UiLevels.INTRO_SUB_DISC + 14.0 + 34.0
		if w > 1000.0:
			_fail("%s: Second wind pill is %.0f px wide (screen 1080)" % [tag, w])
	elif sub == UiLevels.S_SECOND_WIND or sub.find("2:00") < 0:
		_fail("%s: intro pill should be '<band> · 2:00', is '%s'" % [tag, sub])
	print("level_assist_smoke %s: step %d, scale %.3f, rows %.3f / s, pairs %.3f, pill '%s'" % [tag, step, scale, rows, pairs, sub])
