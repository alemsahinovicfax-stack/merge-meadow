extends SceneTree

## Build 24 #18 (B14) — Endless Calm / Brisk (docs/06-production/build-24/run.md), pravi dodir
## (InputEventScreenTouch kroz viewport):
##  1. rekord < 4:00: dodir na Endless → bez izbora, run kreće od 0:00 (Calm, Pace 0);
##  2. rekord ≥ 4:00: dodir → modal „Endless": Start: Calm (primary, gore) · Start: Brisk · podnaslov
##     „Skip the easy first 2 minutes." (tekst stane); dugme Endless ispod modala ne prima dodir;
##  3. tap van modala → zatvoren, run ne kreće;
##  4. Start: Brisk → run od 2:00: čip „2:00" + Pace 12, težina iz 2:00, prvi zlatni grm 2:45,
##     izbor zapamćen u saveu;
##  5. nazad na Home: Brisk je sad primary; Start: Calm → run od 0:00, izbor opet Calm;
##  6. druga sezona bez rekorda → bez izbora; Reduce motion → modal odmah pun (bez skale).
## Headless: godot --headless --path game -s res://scripts/dev/endless_start_choice_smoke.gd

const SID := "country_bloom"
const OTHER := "frost_orchard"
const HOME := "res://scenes/main_menu.tscn"

var _backup := ""
var _fails := 0
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("endless_start_choice_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap_at(p: Vector2) -> void:
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(3)


func _tap(ctrl: Control) -> void:
	var p := ctrl.get_global_rect().get_center()
	if ctrl.has_method("button_rect"):
		p = ctrl.get_global_transform() * (ctrl.call("button_rect") as Rect2).get_center()
	await _tap_at(p)


## Home s otvorenim poljem sezone; SceneRouter blok dodira (0,4 s) je prošao.
func _open_home(season: String) -> Control:
	_gs.call("begin_campaign_run")
	_gs.set("run_is_endless", false)
	_gs.call("set_active_season", season)
	change_scene_to_file(HOME)
	await _frames(12)
	var home := current_scene as Control
	var stage: Node = home.get_node("%SeasonStage")
	if not bool(stage.call("open_season_field", season)):
		_fail("open %s field failed" % season)
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await create_timer(0.02).timeout
		else:
			break
	await create_timer(0.5).timeout
	home.call("_refresh_endless_button")
	await _frames(3)
	return home


## Otvoren izbor ili null; Calm bez izbora odmah mijenja scenu, pa Home može biti oslobođen.
func _choice_of(home: Variant) -> Control:
	if not is_instance_valid(home):
		return null
	return (home as Object).call("get_endless_start_choice") as Control


## Čeka da SceneRouter učita run i da run krene (sat se pomjeri bar jednom).
func _wait_run() -> Node:
	for _i in 600:
		await process_frame
		var s := current_scene
		if s != null and s.has_method("start_run") and s.get("endless_chip") != null:
			await create_timer(0.6).timeout
			return s
	_fail("run scene did not start")
	return null


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var unlocked: Array = _gs.get("unlocked_seasons")
	if not unlocked.has(OTHER):
		unlocked.append(OTHER)
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 16)
	d.set_level(OTHER, 16)
	_gs.set("endless_brisk_seasons", {})

	# 1. Rekord 3:59 → bez izbora, Calm.
	d.record_endless(SID, 239.0)
	var home := await _open_home(SID)
	var btn := home.get("endless_play_button") as Control
	if btn == null or not btn.is_visible_in_tree():
		_fail("Endless button should be visible in the open field")
	await _tap(btn)
	if _choice_of(home) != null:
		_fail("record 3:59: no Calm / Brisk choice")
	if not bool(_gs.get("run_is_endless")) or float(_gs.call("run_start_clock")) != 0.0:
		_fail("record 3:59: tap should start a Calm Endless run")
	var run := await _wait_run()
	if run != null:
		if float(run.get("elapsed")) > 3.0:
			_fail("Calm run should start at 0:00, clock %.1f" % float(run.get("elapsed")))
		if int((run.get("endless_chip") as Object).get("tier")) != 0:
			_fail("Calm run starts at Pace 0")

	# 2. Rekord 4:00 → modal.
	d.record_endless(SID, 240.0)
	home = await _open_home(SID)
	btn = home.get("endless_play_button") as Control
	await _tap(btn)
	await create_timer(0.4).timeout
	var modal := home.call("get_endless_start_choice") as Control
	if modal == null or not modal.is_visible_in_tree():
		_fail("record 4:00: tapping Endless should open the Calm / Brisk choice")
		_done()
		return
	if bool(_gs.get("run_is_endless")):
		_fail("opening the choice must not start a run")
	var calm := modal.find_child("StartCalm", true, false) as Control
	var brisk := modal.find_child("StartBrisk", true, false) as Control
	var sub := modal.find_child("BriskSub", true, false) as Label
	if calm == null or brisk == null or sub == null:
		_fail("modal needs StartCalm, StartBrisk and BriskSub")
		_done()
		return
	if str(calm.get("label")) != "Start: Calm" or str(brisk.get("label")) != "Start: Brisk":
		_fail("button texts: '%s' / '%s'" % [calm.get("label"), brisk.get("label")])
	if sub.text != "Skip the easy first 2 minutes.":
		_fail("subtitle text: '%s'" % sub.text)
	if str(calm.get("kind")) != "primary" or str(brisk.get("kind")) != "secondary":
		_fail("Calm is the default (primary), got %s / %s" % [calm.get("kind"), brisk.get("kind")])
	if calm.get_global_rect().position.y >= brisk.get_global_rect().position.y:
		_fail("Calm sits above Brisk")
	if sub.get_line_count() > 2 or sub.get_minimum_size().x > sub.size.x + 0.5:
		_fail("subtitle should fit (lines %d, min %.0f / %.0f)" % [sub.get_line_count(), sub.get_minimum_size().x, sub.size.x])
	var panel := modal.call("panel_rect") as Rect2
	for c: Control in [calm, brisk, sub]:
		if not panel.encloses(c.get_global_rect()):
			_fail("%s should sit inside the modal panel" % c.name)

	# 3. Tap van modala → zatvori, ništa ne kreće; dugme Endless ispod modala ne prima dodir.
	await _tap_at(Vector2(panel.position.x * 0.5, panel.end.y + 120.0))
	await create_timer(0.4).timeout
	if _choice_of(home) != null:
		_fail("tap outside should close the choice")
	if bool(_gs.get("run_is_endless")) or current_scene != home:
		_fail("closing the choice must not start a run")

	# 4. Start: Brisk → run od 2:00.
	await _tap(btn)
	await create_timer(0.4).timeout
	modal = home.call("get_endless_start_choice") as Control
	if modal == null:
		_fail("second tap should open the choice again")
		_done()
		return
	brisk = modal.find_child("StartBrisk", true, false) as Control
	await _tap(brisk)
	if not bool(_gs.call("endless_brisk_chosen", SID)):
		_fail("Brisk should be remembered for %s" % SID)
	run = await _wait_run()
	if run != null:
		var t := float(run.get("elapsed"))
		if t < 120.0 or t > 124.0:
			_fail("Brisk run should start at 2:00, clock %.1f" % t)
		var chip := run.get("endless_chip") as Object
		if not str(chip.call("clock_text")).begins_with("2:0"):
			_fail("chip clock should read 2:0x, got %s" % chip.call("clock_text"))
		if int(chip.get("tier")) != 12:
			_fail("Brisk starts at Pace 12 (2:00), got %d" % int(chip.get("tier")))
		# Autoload se u SceneTree skripti ne vidi po imenu (greske-katalog #140) — preko root-a.
		var lib := root.get_node("RunLevelLibrary")
		var want_speed := float((lib.call("get_endless_config_at", 120.0) as Object).get("scroll_speed_mult"))
		var calm_speed := float((lib.call("get_endless_config_at", 0.0) as Object).get("scroll_speed_mult"))
		if want_speed <= calm_speed:
			_fail("2:00 config should be faster than 0:00")
		var golden: Object = run.get("golden_plan")
		if absf(float(golden.get("next_at")) - 165.0) > 0.01:
			_fail("first golden bush at 2:45, got %.1f" % float(golden.get("next_at")))
		if float(run.get("_next_bush_at")) < 120.0:
			_fail("first bush should come after the 2:00 start")
	var saved: Dictionary = JSON.parse_string(str(_gs.call("_build_save_text")))
	if not (saved.get("endless_brisk_seasons", {}) as Dictionary).has(SID):
		_fail("the Brisk choice should be in the save")

	# 5. Home: Brisk je primary; Start: Calm → 0:00 i Calm zapamćen.
	home = await _open_home(SID)
	btn = home.get("endless_play_button") as Control
	await _tap(btn)
	await create_timer(0.4).timeout
	modal = home.call("get_endless_start_choice") as Control
	if modal == null:
		_fail("choice should open after a Brisk run")
		_done()
		return
	calm = modal.find_child("StartCalm", true, false) as Control
	brisk = modal.find_child("StartBrisk", true, false) as Control
	if str(brisk.get("kind")) != "primary" or str(calm.get("kind")) != "secondary":
		_fail("remembered Brisk should be primary, got %s / %s" % [calm.get("kind"), brisk.get("kind")])
	await _tap(calm)
	if bool(_gs.call("endless_brisk_chosen", SID)):
		_fail("Calm should be remembered again")
	run = await _wait_run()
	if run != null and float(run.get("elapsed")) > 3.0:
		_fail("Calm after Brisk should start at 0:00, clock %.1f" % float(run.get("elapsed")))

	# 6a. Druga sezona bez rekorda → bez izbora.
	_gs.call("set_endless_brisk_choice", OTHER, true)
	home = await _open_home(OTHER)
	btn = home.get("endless_play_button") as Control
	await _tap(btn)
	if _choice_of(home) != null:
		_fail("%s has no 4:00 record: no choice" % OTHER)
	run = await _wait_run()
	if run != null and float(run.get("elapsed")) > 3.0:
		_fail("%s without the record starts Calm, clock %.1f" % [OTHER, float(run.get("elapsed"))])

	# 6b. Reduce motion: modal odmah pun, bez skale.
	_gs.set("reduce_motion", true)
	home = await _open_home(SID)
	btn = home.get("endless_play_button") as Control
	await _tap(btn)
	modal = home.call("get_endless_start_choice") as Control
	if modal == null:
		_fail("Reduce motion: the choice should still open")
	else:
		var box := modal.get("box") as Control
		if box.scale != Vector2.ONE:
			_fail("Reduce motion: modal should not scale in (%s)" % str(box.scale))
	_gs.set("reduce_motion", false)
	_done()


func _done() -> void:
	_gs.set("run_is_endless", false)
	_gs.set("endless_start_sec", 0.0)
	change_scene_to_file(HOME)
	await _frames(4)
	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("endless_start_choice_smoke OK")
		quit(0)
	else:
		print("endless_start_choice_smoke FAILED (%d)" % _fails)
		quit(5)
