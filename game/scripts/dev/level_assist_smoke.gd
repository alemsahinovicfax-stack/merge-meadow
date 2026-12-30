extends SceneTree

## Build 24 · težina levela (BAL-01, docs/06-production/build-24/tezina-levela.md): prava run scena na
## levelu 20 poslije 4 pada zaredom.
##   · levels.json (review N-28): Second wind uključen, blaža kriva isključena → ×0,9 i pilula Second wind
##   · prekidači isključeni: tok prepreka = tabela, uvod kaže „<pojas> · 2:00"
##   · blaža kriva + Second wind uključeni: tok prepreka ×0,53 (kriva) ×0,9 (Second wind), uvod kaže
##     „Second wind · fewer obstacles" i pilula stane u ekran; trajanje i brzina isti
## Autoloadi preko get_node / call (katalog #108). Save: CampSmokeUtil backup / restore.

const SID := "country_bloom"
const LEVEL := 20

var _backup := ""
var _failed := false
var _gs: Node
var _lib: Node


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
	for _i in 4:
		lp.call("note_fail", SID, LEVEL)
	var base: Object = _lib.call("base_level", LEVEL)
	var base_rows := float(base.get("spawn_chance")) * float(base.get("obstacle_chance")) \
		/ float(base.get("spawn_interval")) * float(base.get("obstacle_rate_mult"))

	# --- kako ide u igru (levels.json): samo Second wind ---
	var run: Node = await _open_run()
	if run == null:
		_quit()
		return
	_check_run(run, "shipped", 0.9, base_rows, true)

	# --- isključeno: isto kao prije ---
	_lib.call("set_assist", false, false)
	run = await _open_run()
	if run == null:
		_quit()
		return
	_check_run(run, "off", 1.0, base_rows, false)

	# --- uključeno: blaža kriva × Second wind ---
	_lib.call("set_assist", true, true)
	run = await _open_run()
	if run == null:
		_quit()
		return
	_check_run(run, "on", 0.53 * 0.9, base_rows, true)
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


func _check_run(run: Node, tag: String, want_scale: float, base_rows: float, second_wind: bool) -> void:
	if int(_gs.get("run_level")) != LEVEL:
		_fail("%s: run should be level %d, is %d" % [tag, LEVEL, int(_gs.get("run_level"))])
	var scale := float(run.call("obstacle_scale"))
	if absf(scale - want_scale) > 0.0005:
		_fail("%s: obstacle scale %.4f, want %.4f" % [tag, scale, want_scale])
	var rows := float(run.call("obstacle_rows_per_sec"))
	if absf(rows - base_rows * want_scale) > 0.001:
		_fail("%s: obstacle rows %.4f / s, want %.4f" % [tag, rows, base_rows * want_scale])
	if absf(float(_gs.call("get_run_duration")) - 120.0) > 0.01:
		_fail("%s: level %d should still last 2:00" % [tag, LEVEL])
	# Build 24 pregled #12: trajanje se računa jednom na startu runa, ne svaki frejm.
	var cached: Variant = run.get("_run_duration")
	if cached == null or absf(float(cached) - float(_gs.call("get_run_duration"))) > 0.001:
		_fail("%s: the run should keep its duration from the start (%s, want %.2f)" % [tag, str(cached), float(_gs.call("get_run_duration"))])
	var cut := float(_gs.get("run_second_wind_cut"))
	if second_wind != (cut > 0.0):
		_fail("%s: Second wind cut %.2f" % [tag, cut])
	var intro: Object = run.get("level_intro")
	if intro == null:
		_fail("%s: level intro missing" % tag)
		return
	var sub := str(intro.call("sub_text"))
	if second_wind:
		if sub != UiLevels.S_SECOND_WIND:
			_fail("%s: intro pill should say Second wind, says '%s'" % [tag, sub])
		var w := UiPopups.text_w(900, UiLevels.INTRO_SUB_FONT, sub) + 18.0 + UiLevels.INTRO_SUB_DISC + 14.0 + 34.0
		if w > 1000.0:
			_fail("%s: Second wind pill is %.0f px wide (screen 1080)" % [tag, w])
	elif sub.find("Second wind") >= 0 or sub.find("2:00") < 0:
		_fail("%s: intro pill should be '<band> · 2:00', is '%s'" % [tag, sub])
	print("level_assist_smoke %s: scale %.3f, rows %.3f / s, pill '%s'" % [tag, scale, rows, sub])
