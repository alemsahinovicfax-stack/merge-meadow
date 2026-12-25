extends SceneTree

## Dev (K2 + K3, build 23): kadrovi za store video (Godot Movie Maker) i sirovi K3 screenshotovi,
## sve u JEDNOM pokretanju. Plan: docs/06-production/build-23/k2-video-movie-maker.md.
##
## Pokreće ga scripts/store-media/record.ps1 (game/override.cfg = viewport stretch → video i slike
## 1080×1920, prozor van ekrana, --audio-driver Dummy, APPDATA kopija). Ručno:
##   godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --path game
##         --write-movie <dir>/store_video.avi --fixed-fps 30 -s res://scripts/dev/store_video.gd
##
## MM_SHOT = zarezom odvojeni dijelovi (run, finish, arena, home, journal, meadows, endless) ili prazno = svi.
## Svaki video dio ispiše „REC <ime> IN <s>“ i „REC <ime> OUT <s>“ = sekunde u AVI-ju (frejm / 30),
## a ffmpeg rez ih čita iz loga (scripts/store-media/edit.ps1). K3 slike (PNG iz root viewporta) idu u
## $MM_OUT/raw (bez MM_OUT: %TEMP%/mm_store_media/raw).
##
## Pip je neranjiv (signal hit_obstacle isključen) i vozi ga autopilot: izbjegne prepreku kad je blizu
## (tijesno, kao igrač) i ide prema stazi sa sjemenkama. Muzika je u snimku utišana (bus Music):
## jedna traka muzike iz igre ide u montaži, da se ne siječe na svakom rezu. Efekti (bus SFX) ostaju.
## Save: CampSmokeUtil.backup_save() / restore_save() (druga zaštita; prva je APPDATA kopija).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const FPS := 30.0
const FAST := 6.0
const SID := "country_bloom"
const EMBER := "ember_fen"
const SEED_BAG := {"clover": 18, "daisy": 16, "buttercup": 12, "tulip": 14, "sunflower": 10}
const PAID := ["moonlit_warren", "coral_tide", "starfall_glade", EMBER]
const LEVELS := {
	"country_bloom": 8, "frost_orchard": 14, "lantern_meadow": 10, "amber_canopy": 16,
	"moonlit_warren": 12, "coral_tide": 9, "starfall_glade": 12, "ember_fen": 9,
}

var _gs: Node
var _out := ""
var _backup := ""
var _parts: PackedStringArray = []
var _failed := false

# Autopilot.
var _pilot_run: Node = null
var _pilot_cool := 0.0
var _pilot_reach := 170.0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


# ── vrijeme i oznake ─────────────────────────────────────────────────────────

func _now() -> float:
	return float(Engine.get_frames_drawn()) / FPS


func _rec(name: String, edge: String) -> void:
	print("REC %s %s %.3f" % [name, edge, _now()])


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _fail(msg: String) -> void:
	_failed = true
	push_error("store_video: " + msg)


func _still(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.get_size() != Vector2i(1080, 1920):
		_fail("still %s is %s, expected 1080x1920 (override.cfg missing?)" % [shot, str(img.get_size())])
	var dir := _out.path_join("raw")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join("%s.png" % shot))
	print("STILL %s %s at %.3f" % [shot, str(img.get_size()), _now()])


func _mute_music() -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)


# ── stanje igre ──────────────────────────────────────────────────────────────

func _rich_state() -> void:
	_gs.set("tutorial_complete", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 8450)
	_gs.set("seed_bag", SEED_BAG.duplicate())
	_gs.set("seed_unlock_index", 4)
	var discovered: Dictionary = _gs.get("discovered_blooms")
	for type_id in SEED_BAG:
		discovered[str(type_id)] = true
	_gs.set("discovered_blooms", discovered)
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	_gs.call("clear_owned_paid_seasons")
	for id in PAID:
		_gs.call("grant_paid_season", id)
	var lp = _gs.get("level_path_domain")
	for id in LEVELS:
		lp.set_level(id, int(LEVELS[id]))
	lp.claimed[SID] = [5]
	_gs.call("mark_arena_pest_tutorial_shown")
	_gs.set("level_path_hop", {})
	# Home: dnevni sanduk čeka (dan 3 niza), Pip drži poklon, dnevni ciljevi s napretkom.
	_gs.set("last_daily_chest_day", "")
	var gift: Object = _gs.get("daily_gift")
	if gift != null:
		gift.call("reset")
		gift.set("step", 2)
		gift.set("last_seen_day", str(_gs.call("today_key")))
	var dg: Object = _gs.get("daily_goals")
	if dg != null:
		dg.call("reset")
		_gs.call("ensure_daily_goals")
		var goals: Array = dg.get("goals")
		goals.clear()
		for e in [["runs", 2, 1], ["run_coins", 80, 35], ["merge", 8, 3]]:
			goals.append({"k": str(e[0]), "t": int(e[1]), "p": int(e[2]), "c": false})
		dg.set("bonus_claimed", false)


func _grow_all(sid: String) -> void:
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	for tp in (_gs.call("get_season_def", sid) as Object).get("seed_type_ids"):
		grown[str(tp)] = 1


func _clear() -> void:
	Engine.time_scale = 1.0
	_pilot_run = null
	if current_scene != null and is_instance_valid(current_scene):
		current_scene.queue_free()
	for c in root.get_children():
		if c.is_in_group("store_video_scene"):
			c.queue_free()
	await _frames(4)


# ── run ──────────────────────────────────────────────────────────────────────

func _start_run(season: String, level: int) -> Node:
	await _clear()
	_gs.call("set_active_season", season)
	if level == 0:
		_gs.call("begin_endless_run")
	else:
		_gs.set("run_level", level)
		_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	run.add_to_group("store_video_scene")
	root.add_child(run)
	current_scene = run
	await _frames(2)
	_mute_music()
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	_pilot_run = run
	_pilot_cool = 0.0
	return run


func _fast_to(run: Node, sec: float) -> void:
	Engine.time_scale = FAST
	while is_instance_valid(run) and float(run.get("elapsed")) < sec and int(run.get("_state")) == 0:
		await process_frame
	Engine.time_scale = 1.0


func _lane_of(run: Node, x: float) -> int:
	var lanes: Array = run.get("lane_x_positions")
	var best := 0
	for i in lanes.size():
		if absf(float(lanes[i]) - x) < absf(float(lanes[best]) - x):
			best = i
	return best


## Autopilot (svaki frejm): prepreka u Pipovoj stazi bliže od _pilot_reach → korak u slobodnu susjednu;
## inače korak prema stazi s više plijena ispred (sjemenka vrijedi više od coina), uz pauzu između koraka.
func _pilot_tick(delta: float) -> void:
	var run := _pilot_run
	if run == null or not is_instance_valid(run) or int(run.get("_state")) != 0:
		return
	_pilot_cool -= delta
	var player: Node2D = run.get_node("Player")
	var lane := int(player.get("lane_index"))
	var py := player.position.y
	var danger := [false, false, false]
	var score := [0.0, 0.0, 0.0]
	for c in (run.get_node("World") as Node).get_children():
		var n := c as Node2D
		if n == null or n.is_queued_for_deletion():
			continue
		var ahead := py - n.position.y
		var li := _lane_of(run, n.position.x)
		if n.is_in_group("obstacle"):
			if ahead > -70.0 and ahead < _pilot_reach:
				danger[li] = true
		elif ahead > 80.0 and ahead < 760.0 and (n.is_in_group("seed") or n.is_in_group("coin")):
			score[li] += (3.0 if n.is_in_group("seed") else 1.0) * (1.0 - ahead / 900.0)
	if bool(danger[lane]):
		var dirs := [-1, 1]
		if lane + 1 <= 2 and (lane - 1 < 0 or float(score[lane + 1]) > float(score[lane - 1])):
			dirs = [1, -1]
		for d in dirs:
			var to: int = lane + int(d)
			if to >= 0 and to <= 2 and not bool(danger[to]):
				player.call("_step", int(d))
				_pilot_cool = 0.3
				return
		return
	if _pilot_cool > 0.0:
		return
	for d in [-1, 1]:
		var to: int = lane + int(d)
		if to < 0 or to > 2 or bool(danger[to]):
			continue
		if float(score[to]) > float(score[lane]) + 0.9:
			player.call("_step", int(d))
			_pilot_cool = 0.55
			return


## Plijen ispred Pipa: niz coina u njegovoj stazi, sjeme ★1–★3 u ostalim (stvarni pickupi).
func _stage_pickups(run: Node, coins: int, seeds: Dictionary, clear_obstacles: bool) -> void:
	var world := run.get_node("World")
	for c in world.get_children():
		if clear_obstacles or not c.is_in_group("obstacle"):
			c.free()
	var lanes: Array = run.get("lane_x_positions")
	var types: Array = _gs.call("get_active_season_spawn_types")
	var by_r := {}
	for t in types:
		by_r[int(_gs.call("get_seed_rarity", t))] = str(t)
	var player: Node2D = run.get_node("Player")
	var lane_pip := _lane_of(run, player.position.x)
	var side := (lane_pip + 1) % 3
	var other := (lane_pip + 2) % 3
	for k in 6:
		var coin: Node2D = (run.get("_coin_scene") as PackedScene).instantiate()
		coin.position = Vector2(float(lanes[lane_pip]), player.position.y - 260.0 - 150.0 * k)
		world.add_child(coin)
	var plan := [[side, 1, 620.0], [side, 2, 1000.0], [other, 3, 760.0], [other, 1, 420.0], [side, 1, 300.0]]
	for it in plan:
		var sp: Node2D = (run.get("_seed_scene") as PackedScene).instantiate()
		sp.call("setup", str(by_r.get(int(it[1]), types[0])), int(it[1]))
		sp.position = Vector2(float(lanes[int(it[0])]), float(it[2]))
		world.add_child(sp)
	run.set("coin_count", coins)
	run.set("seeds_by_type", seeds)
	run.call("_update_hud")


func _seeds_for_hud(n1: int, n2: int) -> Dictionary:
	var types: Array = _gs.call("get_active_season_spawn_types")
	return {str(types[0]): n1, str(types[1]): n2}


## k01 + k02: Country Bloom L8 — plijen, prelazak staza, tijesno izbjegavanje (rez 0–4 s i 4–6 s).
func _part_run() -> void:
	var run := await _start_run(SID, 8)
	await _fast_to(run, 14.0)
	_stage_pickups(run, 98, _seeds_for_hud(9, 4), true)
	_pilot_reach = 165.0
	await _frames(2)
	_rec("run", "IN")
	await _wait(1.3)
	await _still("k3_01_run")
	await _wait(5.7)
	_rec("run", "OUT")


## k03: kraj levela — staza do cilja, Pip prođe kapiju, prasak, banner.
func _part_finish() -> void:
	var run := await _start_run(SID, 8)
	var dur := float(_gs.call("get_run_duration"))
	await _fast_to(run, dur - 2.6)
	# Brojači kao poslije punog levela (inače kraj pokaže plijen samo iz ubrzanog dijela).
	run.set("coin_count", 104)
	run.set("seeds_by_type", _seeds_for_hud(8, 5))
	run.call("_update_hud")
	_pilot_reach = 200.0
	_rec("finish", "IN")
	await _wait(4.4)
	_rec("finish", "OUT")


## Endless Amber Canopy: rekord 4:25, prijeđe ga usred kadra („New best!“ je UI igre).
func _part_endless() -> void:
	var lp = _gs.get("level_path_domain")
	lp.endless_best["amber_canopy"] = 265.0
	var run := await _start_run("amber_canopy", 0)
	run.set("elapsed", 258.0)
	_pilot_reach = 230.0
	await _fast_to(run, 262.9)
	var amber: Array = _gs.call("get_active_season_spawn_types")
	_stage_pickups(run, 212, {str(amber[0]): 11, str(amber[1]): 6, str(amber[2]): 2}, true)
	await _frames(6)
	_rec("endless", "IN")
	await _wait(2.6)
	await _still("k3_07_endless")
	await _wait(1.6)
	_rec("endless", "OUT")


## k07: po jedan kratak run u 4 livade (Ember Fen zadnji i najduži).
func _part_meadows() -> void:
	for id in ["frost_orchard", "lantern_meadow", "starfall_glade", EMBER]:
		var run := await _start_run(id, int(LEVELS[id]))
		await _fast_to(run, 18.0)
		_stage_pickups(run, 60 + int(LEVELS[id]) * 4, _seeds_for_hud(7, 3), true)
		_pilot_reach = 170.0
		await _frames(2)
		_rec("meadow_" + id, "IN")
		await _wait(0.9)
		await _still("k3_05_" + id)
		await _wait(1.3 if id == EMBER else 0.8)
		_rec("meadow_" + id, "OUT")


# ── hub ──────────────────────────────────────────────────────────────────────

func _hub(page: int) -> Array:
	await _clear()
	_gs.call("set_active_season", SID)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	var node: Node = await SmokeWait.hub_page(page)
	if node == null:
		_fail("hub page %d did not load" % page)
		return [null, null]
	await _frames(4)
	var hub: Node = current_scene
	hub.call("go_to_page", page, false)
	await _frames(10)
	if node.has_method("refresh_for_meta_hub"):
		node.call("refresh_for_meta_hub")
	hub.call("refresh_top_bar")
	_mute_music()
	await _wait(0.6)
	return [hub, node]


func _drag(chip: Control, to: Vector2, sec: float, auto: Node) -> void:
	chip.call("_begin_drag", chip.size * 0.5)
	var from := chip.global_position
	var n := maxi(1, int(round(sec * FPS)))
	for i in n:
		var t := float(i + 1) / float(n)
		t = t * t * (3.0 - 2.0 * t)
		chip.global_position = from.lerp(to, t)
		if auto != null:
			auto.set("_t", 0.0)
		await process_frame
	chip.call("_end_drag")


func _set_chip(arena: Node, chip: Control, kind: String, tier: int) -> void:
	var data: Dictionary = arena.get("_chip_data")
	chip.set("type_id", kind)
	chip.call("set_tier", tier)
	chip.call("_redraw")
	var row: Dictionary = data[int(chip.get("chip_id"))]
	row["type_id"] = kind
	row["tier"] = tier


## k04 + k05: Arena — sjemenke se sipaju, dvije djeteline → cvijet, dva cvijeta → kristalni cvijet,
## pa Auto Merge sam spoji par (mint prsten). Usput K3 slika 02 (potez + Auto Merge nišani).
func _part_arena() -> void:
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["automerge"] = 4
	# Vrata Arene traže 50 sjemenki u vreći (jedno sipanje dâ ~30). Tri vrste, a potezi gore,
	# daleko od Nibbsove rupe u sredini.
	_gs.set("seed_bag", {"clover": 20, "daisy": 16, "buttercup": 14})
	var h: Array = await _hub(MetaHubPages.ARENA)
	var arena: Node = h[1]
	if arena == null:
		return
	var auto: Node = arena.call("get_auto_merge")
	if auto != null:
		auto.call("set_seed", 5)
		auto.set("_t", 0.0)
	var pest := arena.get_node_or_null("RootVBox/Playfield/MuncherPest")
	if pest != null and pest.has_method("reset_to_nest"):
		pest.call("reset_to_nest")
	_rec("arena", "IN")
	arena.call("_on_bag_clicked")
	for _i in int(1.5 * FPS):
		if auto != null:
			auto.set("_t", 0.0)
		await process_frame
	# Tri djeteline blizu sredine: A (t1) → B (t1) = cvijet; C (t2) → B = kristalni cvijet.
	var chips: Array = arena.get("_chips")
	var mid := Vector2(540, 620)
	var pool: Array = []
	for c in chips:
		if is_instance_valid(c) and not bool(c.get("_auto_flying")):
			pool.append(c)
	pool.sort_custom(func(a: Control, b: Control) -> bool:
		return a.get_global_rect().get_center().distance_to(mid) < b.get_global_rect().get_center().distance_to(mid))
	if pool.size() < 6:
		_fail("arena: only %d chips" % pool.size())
		return
	var b: Control = pool[0]
	var a: Control = pool[3]
	var c3: Control = pool[5]
	_set_chip(arena, a, "clover", 1)
	_set_chip(arena, b, "clover", 1)
	_set_chip(arena, c3, "clover", 2)
	for _i in 8:
		if auto != null:
			auto.set("_t", 0.0)
		await process_frame
	await _drag(a, b.global_position, 0.45, auto)
	# Spoj zadrži puštenu sjemenku (A, sada cvijet ★2), a partner B nestane.
	var keep: Control = a if is_instance_valid(a) else b
	if not is_instance_valid(keep) or not is_instance_valid(c3):
		_fail("arena: merged chip or C missing after the first merge")
		return
	for _i in int(0.55 * FPS):
		if auto != null:
			auto.set("_t", 0.0)
		await process_frame
	# K3 slika 02: C na pola puta do cvijeta, a Auto Merge već nišani drugi par.
	if auto != null:
		auto.set("_t", float(auto.call("interval")))
		auto.set("_recheck", 0.0)
	c3.call("_begin_drag", c3.size * 0.5)
	var from := c3.global_position
	var to := keep.global_position
	var n := int(0.5 * FPS)
	for i in n:
		var t := float(i + 1) / float(n)
		t = t * t * (3.0 - 2.0 * t)
		c3.global_position = from.lerp(to, t)
		if i == n / 2:
			await _still("k3_02_merge")
		await process_frame
	c3.call("_end_drag")
	# T3 trenutak, pa Auto Merge leti i spoji par.
	await _wait(3.6)
	_rec("arena", "OUT")


## k06 + K3 03/04/06: Home polje Country Bloom u punom cvatu, 3 berbe, coini lete u novčanik;
## pa Home kadar (Pip, Play, dnevni sanduk) i Level Path s 25 kamenova.
func _part_home() -> void:
	_grow_all(SID)
	var harvest = _gs.get("field_harvest")
	if harvest != null:
		harvest.reset()
		harvest.seed_roll = func() -> float: return 0.0
	var h: Array = await _hub(MetaHubPages.MAIN)
	var home: Node = h[1]
	if home == null:
		return
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", SID, false)
	await _frames(3)
	stage.call("open_season_field", SID, false)
	var field: Control = stage.get_node("%SeasonField")
	await SmokeWait.until(func() -> bool: return bool(field.call("is_harvest_on")), 10.0)
	if field.has_method("sync_pip_gift"):
		field.call("sync_pip_gift")
	await _wait(1.0)
	_rec("field", "IN")
	await _wait(0.6)
	var spots: Array = []
	for c in field.get_children():
		if c is Control and c.has_meta("spot_index") and not c.is_queued_for_deletion():
			spots.append(c)
	spots.sort_custom(func(a: Control, b: Control) -> bool:
		return absf(a.get_global_rect().get_center().x - 540.0) < absf(b.get_global_rect().get_center().x - 540.0))
	var picks := 0
	for s in spots:
		if picks >= 3:
			break
		await _tap((s as Control).get_global_rect().get_center())
		picks += 1
		if picks == 2:
			await _wait(0.3)
			await _still("k3_03_bloom")
			await _wait(0.4)
		else:
			await _wait(0.7)
	await _wait(2.0)
	_rec("field", "OUT")
	await _wait(1.2)
	await _still("k3_04_home")
	stage.call("open_level_path", false)
	await _wait(0.9)
	await _still("k3_06_levels")
	stage.call("close_level_path", false)
	await _frames(3)


func _tap(pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	root.push_input(up, true)
	await process_frame


## K3 08: Bloom Album — prve tri livade otkrivene, kristalni cvjetovi, dva ★3 čekaju „Tap!“.
func _part_journal() -> void:
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var order: Array = uj.call("order_seasons", _gs.call("get_collection_journal_entries"), SID)
	var disc := {}
	var kept := {}
	var claimed := {}
	var waiting := 0
	for si in mini(3, order.size()):
		for e: Dictionary in order[si]["entries"]:
			var id := str(e["type_id"])
			disc[id] = true
			kept[id] = 3
			if si == 0 and waiting < 2 and id != "clover":
				waiting += 1
			else:
				claimed[id] = true
	_gs.set("discovered_blooms", disc)
	_gs.set("collection_kept_tiers", kept)
	_gs.set("journal_t3_claimed", claimed)
	_gs.set("collection_journal_pending", {})
	var h: Array = await _hub(MetaHubPages.CAMP)
	var hub: Node = h[0]
	if hub == null:
		return
	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var journal: Node = host.get_node("Page_%d" % MetaHubPages.COLLECTION)
	await _frames(4)
	await SmokeWait.until(func() -> bool: return not bool(journal.get("_building")), 10.0)
	await _wait(1.4)
	await _still("k3_08_album")


# ── glavni tok ───────────────────────────────────────────────────────────────

func _process(delta: float) -> bool:
	_pilot_tick(delta)
	return false


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_store_media")
	DirAccess.make_dir_recursive_absolute(_out)
	var env := OS.get_environment("MM_SHOT").strip_edges()
	_parts = PackedStringArray(["run", "finish", "arena", "home", "journal", "meadows", "endless"])
	if not env.is_empty():
		_parts = env.split(",", false)
	_gs = root.get_node("GameState")
	_rich_state()
	print("store_video: root %s, parts %s" % [str(root.get_visible_rect().size), ",".join(_parts)])
	for part in _parts:
		match part.strip_edges():
			"run":
				await _part_run()
			"finish":
				await _part_finish()
			"arena":
				await _part_arena()
			"home":
				await _part_home()
			"journal":
				await _part_journal()
			"meadows":
				await _part_meadows()
			"endless":
				await _part_endless()
			_:
				_fail("unknown part " + part)
	await _clear()
	CampSmokeUtil.restore_save(self, _backup)
	print("store_video %s" % ("FAILED" if _failed else "OK"))
	quit(1 if _failed else 0)
