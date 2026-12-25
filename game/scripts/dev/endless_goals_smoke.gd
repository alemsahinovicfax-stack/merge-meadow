extends SceneTree

## Build 23 (B15) — Endless ciljevi (docs/06-production/build-23/male-stavke.md § B15):
##  1. pravi Endless run: sat pređe 1:00 → zlatna poruka „Goal 1:00!" + „+50" u feedu, jednom;
##  2. skok sata preko 2:00 i 3:00 → po poruka za svaki cilj, nijedna ponovo;
##  3. cilj pređen prije runa se ne javlja; Level run nema poruka cilja;
##  4. kraj Endlessa: coini ciljeva u novčaniku, loot ima zlatnu pilulu „+150 · 2 goals" ispod
##     Pace / Best (stane u blok), bez novog cilja krem „Next goal 3:00 · +150", svi pređeni → ništa;
##  5. Level Path poslije 25 levela: lavanda pilula „Goal 3:00 · +150" / „All goals done" ispod
##     sanduka 25; ne prekriva banner, Pipa, kamenje 24 / 25, sanduk 25 ni zastavicu.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/endless_goals_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const LOOT_SCENE := "res://scenes/ui/loot_screen.tscn"
const SID := "country_bloom"

var _failed := false
var _backup := ""
var _gs: Node
var _goals: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("endless_goals_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _quit() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("endless_goals_smoke FAILED")
		quit(1)
	else:
		print("endless_goals_smoke OK")
		quit(0)


## Konstanta iz endless_goals.gd (učitan u _run: preload u -s skripti kompajlira GameState prije autoloada).
func _c(name: String) -> Variant:
	return _goals.get_script_constant_map().get(name)


func _domain() -> Object:
	return _gs.get("level_path_domain")


func _start_run(endless: bool) -> Node:
	if endless:
		_gs.call("begin_endless_run")
	else:
		_gs.set("run_level", 12)
		_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	root.add_child(run)
	await _frames(30)
	var player: Node = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	return run


func _captions(run: Node) -> PackedStringArray:
	return (run.get("pickup_feed") as Node).call("get_news_captions")


func _clock(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]


func _run_checks() -> void:
	# 1 · sat pređe 1:00.
	var run := await _start_run(true)
	run.set("elapsed", 59.4)
	await _wait(0.9)
	var caps := _captions(run)
	var want1: String = _c("S_RUN_TOAST") % _clock(60)
	if not caps.has(want1):
		_fail("crossing 1:00 should pop %s, captions %s" % [want1, str(caps)])
	else:
		var feed: Node = run.get("pickup_feed")
		for t in (feed.get("_toasts") as Array):
			if is_instance_valid(t) and str(t.get("caption")) == want1 and str(t.get("pop").get("text")) != "+50":
				_fail("goal 1:00 toast should say +50, got %s" % str(t.get("pop").get("text")))
	if not (run.call("endless_goals_seen") as Array).has(60):
		_fail("run should remember goal 60 as seen")
	await _wait(0.5)
	if _captions(run).count(want1) > 1:
		_fail("goal 1:00 must pop once")
	# 2 · skok preko 2:00 i 3:00.
	run.set("elapsed", 185.0)
	await _frames(6)
	caps = _captions(run)
	for s in [120, 180]:
		if not caps.has(_c("S_RUN_TOAST") % _clock(s)):
			_fail("jumping past %s should pop its goal, captions %s" % [_clock(s), str(caps)])
	var seen: Array = run.call("endless_goals_seen")
	await _wait(0.4)
	if (run.call("endless_goals_seen") as Array).size() != seen.size():
		_fail("no goal may pop twice")
	run.queue_free()
	await _frames(3)

	# 3 · cilj pređen prije runa; Level run.
	(_domain().get("endless_goals") as Dictionary)[SID] = [60]
	run = await _start_run(true)
	run.set("elapsed", 61.0)
	await _wait(0.5)
	if not _captions(run).is_empty():
		_fail("a goal done before the run must not pop again: %s" % str(_captions(run)))
	run.queue_free()
	await _frames(3)
	run = await _start_run(false)
	run.set("elapsed", 61.0)
	await _wait(0.5)
	if not _captions(run).is_empty():
		_fail("a level run has no Endless goals: %s" % str(_captions(run)))
	run.queue_free()
	await _frames(3)
	_gs.set("run_is_endless", false)


func _score_node(loot: Node) -> Control:
	for n in loot.find_children("*", "Control", true, false):
		if n.has_method("goal_pill_rect"):
			return n as Control
	return null


func _loot_checks() -> void:
	var d := _domain()
	(d.get("endless_goals") as Dictionary).erase(SID)
	(d.get("endless_best") as Dictionary)[SID] = 95.0
	var w0 := int(_gs.get("wallet_coins"))
	_gs.set("run_is_endless", true)
	_gs.call("finish_run", {"clover": 4}, 0, true, 131.0)
	var paid := int(_gs.get("wallet_coins")) - w0 - int(_gs.get("last_run_coins"))
	if paid != 150:
		_fail("goals 1:00 + 2:00 should pay 150 coins at the end of the run, paid %d" % paid)
	var loot := (load(LOOT_SCENE) as PackedScene).instantiate()
	root.add_child(loot)
	await _wait(1.0)
	var sc: Dictionary = loot.call("get_endless_score")
	if str(sc.get("goal", "")) != "2 goals" or int(sc.get("goal_coins", 0)) != 150:
		_fail("loot should show +150 · 2 goals, got %s" % str(sc))
	_check_pill(loot, "won")
	loot.queue_free()
	await _frames(3)

	_gs.set("run_is_endless", true)
	_gs.call("finish_run", {"clover": 2}, 0, true, 40.0)
	loot = (load(LOOT_SCENE) as PackedScene).instantiate()
	root.add_child(loot)
	await _wait(1.0)
	sc = loot.call("get_endless_score")
	var want_next: String = _c("S_LOOT_NEXT") % [_clock(180), 150]
	if str(sc.get("goal", "")) != want_next or int(sc.get("goal_coins", 0)) != 0:
		_fail("loot without a new goal should show '%s', got %s" % [want_next, str(sc)])
	_check_pill(loot, "next")
	loot.queue_free()
	await _frames(3)

	(d.get("endless_goals") as Dictionary)[SID] = [60, 120, 180, 240, 300]
	_gs.set("run_is_endless", true)
	_gs.call("finish_run", {"clover": 1}, 0, true, 20.0)
	loot = (load(LOOT_SCENE) as PackedScene).instantiate()
	root.add_child(loot)
	await _wait(1.0)
	sc = loot.call("get_endless_score")
	if not str(sc.get("goal", "")).is_empty():
		_fail("all goals done → no goal pill, got %s" % str(sc))
	var node := _score_node(loot)
	if node != null and node.custom_minimum_size.y > 300.0:
		_fail("score block should not keep room for a missing goal pill (%.0f)" % node.custom_minimum_size.y)
	loot.queue_free()
	await _frames(3)
	_gs.set("run_is_endless", false)


func _check_pill(loot: Node, what: String) -> void:
	var node := _score_node(loot)
	if node == null:
		_fail("%s: loot has no Endless score block" % what)
		return
	var r: Rect2 = node.call("goal_pill_rect", 0.0)
	if r.size.x < 100.0 or r.position.x < -0.5 or r.end.x > node.size.x + 0.5:
		_fail("%s: goal pill %s must fit the score block (w %.0f)" % [what, str(r), node.size.x])
	if node.size.y + 0.5 < node.custom_minimum_size.y:
		_fail("%s: score block is shorter than its pills" % what)


func _path_checks() -> void:
	var d := _domain()
	d.call("set_level", SID, int(LevelPathDomain.COMPLETE))
	(d.get("claimed") as Dictionary)[SID] = [5, 10, 15, 20, 25]
	(d.get("endless_goals") as Dictionary)[SID] = [60, 120]
	_gs.set("level_path_hop", {})
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.0)
	var hub: Node = current_scene
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(6)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", SID, false)
	await _frames(3)
	stage.call("open_season_field", SID, false)
	await _wait(0.6)
	stage.call("open_level_path", false)
	await _wait(0.8)
	var path: Node = stage.get("level_path")
	if path == null or not bool(path.call("is_banner_visible")):
		_fail("complete path should show the banner")
		return
	var want: String = "%s · +150" % (_c("S_PATH_GOAL") % _clock(180))
	if str(path.call("banner_goal_text")) != want:
		_fail("banner goal row should read '%s', got '%s'" % [want, str(path.call("banner_goal_text"))])
	var gr: Rect2 = path.call("banner_goal_rect")
	for item in path.call("banner_blockers"):
		var br: Rect2 = item
		if gr.intersects(br.grow(-6.0)):
			_fail("banner goal row %s overlaps %s on the path" % [str(gr), str(br)])
	(d.get("endless_goals") as Dictionary)[SID] = [60, 120, 180, 240, 300]
	path.call("refresh_banner")
	await _frames(2)
	if str(path.call("banner_goal_text")) != str(_c("S_PATH_ALL")):
		_fail("all goals done → banner should read '%s', got '%s'" % [_c("S_PATH_ALL"), str(path.call("banner_goal_text"))])
	d.call("set_level", SID, 18)


func _run() -> void:
	_gs = root.get_node("GameState")
	_goals = load("res://scripts/economy/endless_goals.gd")
	await _frames(2)
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	var d := _domain()
	d.call("reset")
	d.call("set_level", SID, 18)
	await _run_checks()
	await _loot_checks()
	await _path_checks()
	_quit()
