extends SceneTree

## Prvo igranje — build 21 (10i, vlasnik: „izbaci practice, ostavi tutorijal na prvom lvlu"):
##  1. novi save, Test seeds isključen: prvi run je „Level 1" (najava, 60 s, prepreke, bez „Practice");
##  2. mirni početak: nema reda prepreka prije 8 s, prva 3 reda bez parova; zagarantovano sjeme na 30 s;
##  3. kraj prvog runa (pređen) završi tutorijal, Level Path ide na 2, korpa otključana;
##     pad u prvom runu isto završi tutorijal (Level Path ostaje 1);
##  4. stari save u RUN1 / RUN2 (Practice) → sljedeći run je Level 1;
##  5. prvi spoj: vrata Arene 8 (dvije gomile po 4), plijen nudi „Next level" dok vrata nisu otvorena;
##     poslije spoja vrata 50 i „To Camp" glavno kao prije;
##  6. zaključan poklon objašnjava „Unlocks after your first run".
## Pokretanje: godot --headless --path game -s res://scripts/dev/tutorial_flow_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const DEBUG_GD := "res://scripts/autoload/game_state_debug.gd"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const PAUSED := 2

var _backup := ""
var _flags_backup := ""
var _had_flags := false
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("tutorial_flow_smoke: " + msg)


func _finish() -> void:
	var dbg = load(DEBUG_GD)
	if _had_flags:
		var f := FileAccess.open(dbg.DEV_FLAGS_PATH, FileAccess.WRITE)
		f.store_string(_flags_backup)
		f.close()
	elif FileAccess.file_exists(dbg.DEV_FLAGS_PATH):
		DirAccess.remove_absolute(dbg.DEV_FLAGS_PATH)
	CampSmokeUtil.restore_save(self, _backup)
	if not _failed:
		print("tutorial_flow_smoke OK")
	quit(1 if _failed else 0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _new_player() -> void:
	_gs.set("tutorial_complete", false)
	_gs.set("tutorial_step", 0)
	_gs.get("tutorial").set("merged", false)
	_gs.get("level_path_domain").reset()
	_gs.set("seed_bag", {})
	_gs.set("wallet_coins", 0)
	_gs.call("reset_seasons_to_s1")
	_gs.get("debug").set("_leftover_bag_applied", false)


func _obstacles() -> int:
	var n := 0
	for o in get_nodes_in_group("obstacle"):
		if not (o as Node).is_queued_for_deletion():
			n += 1
	return n


func _clear_world(run: Node) -> void:
	var world := run.get("world") as Node
	for c in world.get_children():
		if c.is_in_group("obstacle") or c.is_in_group("pickup") or c.is_in_group("seed") or c.is_in_group("bush"):
			world.remove_child(c)
			c.free()


func _run() -> void:
	await _frames(2)
	_gs = get_root().get_node("GameState")
	var dbg = load(DEBUG_GD)
	_had_flags = FileAccess.file_exists(dbg.DEV_FLAGS_PATH)
	_flags_backup = FileAccess.get_file_as_string(dbg.DEV_FLAGS_PATH) if _had_flags else ""
	dbg.set_test_bag_enabled(false)
	_new_player()

	# 1 · Prvi run = Level 1 (bez Practice).
	if UiRun.mode_text(false, "", 1) != "Level 1":
		_fail("mode text should be 'Level 1'")
	_gs.call("begin_campaign_run")
	if absf(float(_gs.call("get_run_duration")) - 60.0) > 0.01 or not bool(_gs.call("is_first_run")):
		_fail("first run should be Level 1 (60 s), got %.0f s" % float(_gs.call("get_run_duration")))
	change_scene_to_file(RUN_SCENE)
	# Stanje, ne vrijeme (#115): najava traje 1,18 s pravog vremena (delta) — 12 frejmova pod
	# opterećenjem (60–300 ms) je preleti. Najava krene u _ready runa; uzorak na početku svakog frejma
	# je vidi prije njenog prvog _process-a, a provjere ispod idu odmah, u tom istom trenutku.
	await SmokeWait.until(func() -> bool:
		var cs := current_scene
		if cs == null or not cs.has_method("calm_start"):
			return false
		var it = cs.get("level_intro")
		return it != null and bool(it.is_playing()), 30.0)
	var run := current_scene
	run.set("_state", PAUSED)
	var lbl := run.get_node("HUD/TopHud/LevelChip/Row/ModeLabel") as Label
	var intro = run.get("level_intro")
	if lbl.text != "Level 1" or not intro.is_playing() or intro.sub_text() != "Stroll · 1:00":
		_fail("first run should be 'Level 1' with the level intro (got '%s')" % lbl.text)
	if not bool(run.call("calm_start")) or not bool(run.call("_obstacle_stream")):
		_fail("first run should use the level obstacle stream with a calm start")

	# 2 · Mirni početak: nijedan red prije 8 s; poslije ide; prva 3 reda bez parova.
	_clear_world(run)
	run.set("_obstacle_wait", 0.0)
	run.set("_rows_spawned", 0)
	var t := 0.0
	while t < 7.9:
		run.set("elapsed", t)
		run.call("_update_obstacle_stream", 0.1)
		t += 0.1
	if _obstacles() > 0 or int(run.get("_rows_spawned")) > 0:
		_fail("calm start: no obstacle row before 8 s (got %d obstacles)" % _obstacles())
	while t < 12.0 and int(run.get("_rows_spawned")) == 0:
		run.set("elapsed", t)
		run.call("_update_obstacle_stream", 0.1)
		t += 0.1
	if int(run.get("_rows_spawned")) == 0 or t < 8.0:
		_fail("first obstacle row should come right after 8 s (rows %d at %.1f s)" % [int(run.get("_rows_spawned")), t])
	_clear_world(run)
	run.set("_rows_spawned", 0)
	run.set("_pair_chance", 1.0)
	for i in 3:
		var before := _obstacles()
		run.call("_spawn_obstacle_row")
		if _obstacles() - before != 1:
			_fail("calm start: row %d should be a single obstacle (got %d)" % [i + 1, _obstacles() - before])
		_clear_world(run)
	var b4 := _obstacles()
	run.call("_spawn_obstacle_row")
	if _obstacles() - b4 != 2:
		_fail("row 4 may be a pair again (pair chance 1 → 2 obstacles, got %d)" % (_obstacles() - b4))
	_clear_world(run)
	# Zagarantovano sjeme (stari Practice 1) na 30 s, jednom.
	var seeds0 := get_nodes_in_group("seed").size()
	var world := run.get("world") as Node
	var kids0 := world.get_child_count()
	run.set("elapsed", 29.0)
	run.call("_update_tutorial_run_events")
	if world.get_child_count() != kids0:
		_fail("guaranteed seed should wait until 30 s")
	run.set("elapsed", 30.5)
	run.call("_update_tutorial_run_events")
	run.call("_update_tutorial_run_events")
	if world.get_child_count() != kids0 + 1:
		_fail("first run should drop exactly one guaranteed seed at 30 s (children %d → %d, seeds group %d)" % [
			kids0, world.get_child_count(), seeds0])

	# 3 · Kraj prvog runa (pređen) → tutorijal gotov, Level Path 2, korpa otključana.
	_gs.call("finish_run", {"clover": 5}, 12, false, 60.0, 0)
	if not bool(_gs.get("tutorial_complete")):
		_fail("the tutorial should end after the first run")
	if int(_gs.call("season_level", "country_bloom")) != 2 or (_gs.get("level_path_hop") as Dictionary).is_empty():
		_fail("clearing the first run should move the Level Path to 2 (it is a real Level 1)")
	if not bool(_gs.call("loadout_enabled")):
		_fail("basket should unlock after the first run")
	if bool(run.call("calm_start")):
		_fail("calm start only in the first run")

	# Pad u prvom runu: tutorijal isto gotov, put ostaje na 1.
	_new_player()
	_gs.call("begin_campaign_run")
	_gs.call("finish_run", {"clover": 2}, 4, true, 20.0, 0)
	if not bool(_gs.get("tutorial_complete")) or int(_gs.call("season_level", "country_bloom")) != 1:
		_fail("a failed first run also ends the tutorial; Level Path stays on 1")

	# 4 · Stari save usred Practice (RUN1 / RUN2) → sljedeći run je Level 1.
	for step in [0, 2]:
		var tut: Object = _gs.get("tutorial")
		tut.call("apply_from_save", {"tutorial_complete": false, "tutorial_step": step})
		if bool(_gs.get("tutorial_complete")) or not bool(_gs.call("is_first_run")) \
				or absf(float(_gs.call("get_run_duration")) - 60.0) > 0.01:
			_fail("old save in practice step %d should go straight to Level 1" % step)

	# 5 · Prvi spoj: vrata 8, plijen „Next level" dok vrata nisu otvorena.
	_new_player()
	_gs.set("tutorial_complete", true)
	_gs.set("seed_bag", {"clover": 4, "daisy": 3})
	if int(_gs.call("arena_gate_min")) != 8 or bool(_gs.call("arena_gate_open")):
		_fail("before the first merge the gate is 8 (7 mergeable-ish seeds → closed)")
	_gs.set("last_seed_bag", {})
	_gs.set("last_failed", false)
	_gs.set("run_is_endless", false)
	_gs.set("last_run_endless", false)
	var loot_gd: GDScript = load("res://scripts/ui/loot_screen.gd")
	var ls: Object = loot_gd.new()
	if not bool(ls.call("run_is_primary")):
		_fail("before the first merge and with a closed gate, Next level / Retry should be the main button")
	_gs.set("last_seed_bag", {"daisy": 1})
	if not bool(_gs.call("arena_gate_open_with_loot")) or bool(ls.call("run_is_primary")):
		_fail("loot that opens the gate (4 + 4) should make To Camp the main button")
	if ls is Node:
		(ls as Node).free()
	_gs.set("seed_bag", {"clover": 4, "daisy": 4})
	if not bool(_gs.call("arena_gate_open")) or not bool(_gs.call("should_offer_merge_arena")):
		_fail("8 mergeable seeds should open the Arena before the first merge")
	_gs.get("tutorial").call("notify_merge_completed")
	if int(_gs.call("arena_gate_min")) != 50 or bool(_gs.call("arena_gate_open")):
		_fail("after the first merge the gate is 50 again")

	# 6 · Zaključan poklon: tekst stane u čip (880 − 70 px).
	if UiPopups.text_w(900, 52, UiPopups.S_HINT_BASKET) + 70.0 > 880.0:
		_fail("'%s' is too wide for the gift chip" % UiPopups.S_HINT_BASKET)
	if UiPopups.S_HINT_BASKET != "Unlocks after your first run":
		_fail("basket / gift hint should say 'Unlocks after your first run'")
	_finish()
