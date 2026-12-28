extends SceneTree

## Dev (FPS b24): ko troši glavni thread u jednom stanju ekrana. Gasi podstablo po podstablo
## (`process_mode = DISABLED`: _process, AnimationPlayer, tweenovi vezani za čvor i redraw koji oni
## pokreću) i mjeri „main" = ms od početka frejma do RenderingServer.frame_pre_draw, naizmjenično
## uključeno / isključeno (medijan od MM_REPS blokova po MM_BLOCK frejmova). Silazi u podstabla
## koja nose ≥ MM_DESCEND ms. Ne zavisi od GPU-a (vlasnikova igra ga dijeli), pa radi i na
## opterećenom laptopu — ali CPU šum ostaje: gledaj samo razlike iznad ~0,1 ms.
## Stanja (MM_STATE): home_idle, home_field (default), arena_field, run.
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/fps_attrib_bench.gd
## Save se vraća na kraju (CampSmokeUtil).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"

var _backup := ""
var _svp: SubViewport
var _gs: Node
var _main_t0 := -1
var _main_last := 0.0
var _block := 30
var _reps := 3
var _descend := 0.25
var _max_depth := 9


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _on_frame_start() -> void:
	if _main_t0 < 0:
		_main_t0 = Time.get_ticks_usec()


func _on_pre_draw() -> void:
	if _main_t0 >= 0:
		_main_last = float(Time.get_ticks_usec() - _main_t0) / 1000.0
		_main_t0 = -1


func _env_num(key: String, def: float) -> float:
	var v := OS.get_environment(key)
	return float(v) if not v.is_empty() else def


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	physics_frame.connect(_on_frame_start)
	process_frame.connect(_on_frame_start)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	_block = int(_env_num("MM_BLOCK", 30))
	_reps = int(_env_num("MM_REPS", 3))
	_descend = _env_num("MM_DESCEND", 0.25)
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 420)
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	var state := OS.get_environment("MM_STATE")
	if state.is_empty():
		state = "home_field"
	var scene_root: Node = await _setup(state)
	await _frames(60)
	if OS.get_environment("MM_MAIN_ONLY") == "1":
		# Brzi A/B (stari / novi kod naizmjenično između pokretanja): 5 blokova po 120 frejmova.
		var blocks: Array[float] = []
		for _b in 5:
			blocks.append(await _main_avg(120))
		var txt := PackedStringArray()
		for b in blocks:
			txt.append("%.3f" % b)
		print("MAIN state %s · median %.3f ms · blocks %s" % [state, _median(blocks), ", ".join(txt)])
	else:
		var base := await _main_avg(_block * 3)
		print("ATTRIB state %s · main avg %.3f ms (%d frames)" % [state, base, _block * 3])
		await _attrib(get_root(), 0)
	if scene_root != null:
		scene_root.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _setup(state: String) -> Node:
	if state == "run":
		_gs.set("active_season_id", "country_bloom")
		_gs.call("begin_campaign_run")
		var run := (load(RUN_SCENE) as PackedScene).instantiate()
		_svp.add_child(run)
		await _frames(30)
		var player: Node = run.get_node("Player")
		var hit := Callable(run, "_on_player_hit_obstacle")
		if player.is_connected("hit_obstacle", hit):
			player.disconnect("hit_obstacle", hit)
		return run
	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub)
	# Sve stranice u pozadini (Shop, Arena…) moraju biti gotove prije mjerenja.
	await create_timer(6.0).timeout
	if state.begins_with("home"):
		hub.call("go_to_page", MetaHubPages.MAIN, false)
		await _frames(20)
		if state == "home_field":
			if OS.get_environment("MM_FULL_FIELD") == "1":
				# Kasnija igra: sva mjesta polja aktivne sezone izrasla (u memoriji; save se vraća).
				var def: SeasonDef = _gs.call("get_season_def", str(_gs.get("active_season_id")))
				var stash: Object = _gs.get("crystal_stash_domain")
				var grown: Dictionary = (stash.get("grown") as Dictionary).duplicate()
				for t in def.seed_type_ids:
					grown[t] = 99
				stash.set("grown", grown)
			var page: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host").get_node("Page_%d" % MetaHubPages.MAIN)
			page.get_node("%SeasonStage").call("open_season_field", "", false)
			await _frames(30)
	elif state == "arena_field":
		hub.call("go_to_page", MetaHubPages.ARENA, false)
		await _frames(20)
		var arena: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host").get_node("Page_%d" % MetaHubPages.ARENA)
		var ctrl: Node = arena
		if not arena.has_method("_on_bag_clicked"):
			for n in arena.find_children("*", "", true, false):
				if n.has_method("_on_bag_clicked"):
					ctrl = n
					break
		ctrl.call("_on_bag_clicked")
		await create_timer(2.5).timeout
	return hub


func _main_avg(frames: int) -> float:
	# Prva 3 frejma bloka su prelaz (ponovno uključivanje), ne broje se.
	await _frames(3)
	var vals: Array[float] = []
	for _i in frames:
		await process_frame
		vals.append(_main_last)
	vals.sort()
	# Odsjeci gornjih 10 % (skokovi tuđih procesa), prosjek ostatka.
	var keep := maxi(1, int(vals.size() * 0.9))
	var t := 0.0
	for i in keep:
		t += vals[i]
	return t / keep


func _median(a: Array[float]) -> float:
	var s := a.duplicate()
	s.sort()
	return s[s.size() / 2]


func _delta(node: Node) -> float:
	var on: Array[float] = []
	var off: Array[float] = []
	var keep := node.process_mode
	for r in _reps:
		on.append(await _main_avg(_block))
		node.process_mode = Node.PROCESS_MODE_DISABLED
		off.append(await _main_avg(_block))
		node.process_mode = keep
	return _median(on) - _median(off)


func _label(n: Node) -> String:
	var scr: Script = n.get_script()
	var kind := scr.resource_path.get_file() if scr != null else n.get_class()
	return "%s (%s, %d)" % [n.name, kind, n.get_child_count()]


func _attrib(root: Node, depth: int) -> void:
	var rows: Array = []
	for kid in root.get_children():
		if kid.process_mode == Node.PROCESS_MODE_DISABLED or not kid.can_process():
			continue
		# Bench sam (SubViewport) se ne gasi — silazi se u njega.
		if kid == _svp:
			await _attrib(kid, depth)
			continue
		var d := await _delta(kid)
		rows.append([d, kid])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var pad := "  ".repeat(depth)
	for r in rows:
		if float(r[0]) >= 0.05:
			print("ATTRIB %s%-60s %6.3f ms" % [pad, _label(r[1]), float(r[0])])
	if depth >= _max_depth:
		return
	for r in rows:
		var n: Node = r[1]
		if float(r[0]) >= _descend and n.get_child_count() > 0:
			print("ATTRIB %s> %s" % [pad, n.name])
			await _attrib(n, depth + 1)
