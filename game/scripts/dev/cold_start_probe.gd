extends SceneTree

## Dev (FPS krug 8): hladan start i trzaji „prvi put u procesu" (docs/05-technical/fps-optimizacija-b24.md).
## Hub se pravi kao main_scene: u _initialize se učita, instancira i doda u root (current_scene), pa
## autoloadi i hub dobiju _ready istim redom kao u igri. Pravi prozor (ne SubViewport), van ekrana,
## bez fokusa. Vsync isključen (MM_VSYNC=1 uključi), da se zastoj vidi kao dug frejm.
##
## Pokretanje BEZ --headless, APPDATA kopija (čist save = prazan APPDATA), bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 540x960 -s res://scripts/dev/cold_start_probe.gd
##
## Ispis:
##   COLD_PHASE at <ms od starta procesa> +<ms od prethodnog> <događaj> — engine + _init autoloada,
##       load i instanciranje huba, _ready svakog autoloada i huba, stranice u prvom frejmu, prvi frejm Homea
##   COLD_FRAME <korak> t=<s u koraku> <ukupno> ms (main · crtanje) nodes / tex / scene / događaji —
##       prvih MM_FIRST_FRAMES (6) frejmova svakog koraka i svaki frejm > 33 ms
##   COLD_STEP <korak> n · worst · >33 · >50 · zbir frejmova > 33 ms · trajanje
##   COLD_SUMMARY first_home · quiet (prvi frejm ≤ 33 ms poslije Homea) · settled (kraj zadnjeg frejma
##       > 50 ms u koraku home_settle) · init (engine + _init autoloada)
## MM_FLOW=0: samo start (boot + Home MM_SETTLE s). Inače i tok kao igrač: Camp, Arena (sipanje + merge),
## Home, polje, Boosts sheet, Endless run (pickup, žbun / rasipanje), pad, loot, Revive, run, pad, loot,
## povratak u hub (To Camp). MM_SETTLE (zadano 8): sekundi Homea u mirovanju poslije prvog frejma.
## MM_LIVE=1: događaji se ispisuju i odmah (uz --verbose se vidi šta se učitava između njih).
## MM_LOW_RAM=1: D4 (LowRamMode) uključen. MM_BOOT_PREFETCH=1: SceneRouter traži Home u threadu pri
## _init (kao igra bez -s skripte). MM_HARD_EXIT=1: proces se ubije poslije izvještaja (izlaz zna visiti).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const SLOW_MS := 33.0
const BAD_MS := 50.0
const BOOT_CAP_US := 90_000_000
## Scene čiji se ulazak u stablo i _ready bilježe kao događaj (ostale se samo broje po frejmu).
const TRACKED_PREFIX := "Page_"
## Pickupi runa: prvi `collected` svake vrste je događaj.
const PICKUPS := ["coin", "seed_pickup", "orb"]
const PLACEMENT_REVIVE := "revive"

var _t_init_us := 0
var _events: Array = []
var _frames: Array = []
var _last_post_us := 0
var _pre_us := 0
var _step := "boot"
var _steps: Array = []
var _first_home_us := -1
var _home_ready_us := -1
var _nodes_prev := 0
var _tex_prev := 0.0
var _scene_adds: Dictionary = {}
## Novi podstabla u frejmu: oznaka korijena → broj čvorova; id čvora → oznaka korijena.
var _roots: Dictionary = {}
var _root_of: Dictionary = {}
var _firsts: Dictionary = {}
var _first_frames := 6
var _scatter_seen := false
var _live := OS.get_environment("MM_LIVE") == "1"


func _initialize() -> void:
	_t_init_us = Time.get_ticks_usec()
	_ev("initialize (engine + autoload _init)")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	if OS.get_environment("MM_VSYNC") != "1":
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if OS.get_environment("MM_FIRST_FRAMES") != "":
		_first_frames = int(OS.get_environment("MM_FIRST_FRAMES"))
	var not_ready := PackedStringArray()
	for c in root.get_children():
		if not c.is_node_ready():
			not_ready.append(c.name)
			var label := "ready autoload %s" % c.name
			c.ready.connect(func() -> void: _ev(label), CONNECT_ONE_SHOT)
	print("COLD autoloads not ready at _initialize: %s" % ", ".join(not_ready))
	var router := root.get_node_or_null("SceneRouter")
	print("COLD Home prefetched in a thread at autoload init: %s" % str(router != null
		and router.has_method("is_boot_pending") and bool(router.call("is_boot_pending", "res://scenes/main_menu.tscn"))))
	var gs := root.get_node_or_null("GameState")
	if gs != null:
		# Izvezena igra nema debug otključavanje sezona.
		gs.set("skip_debug_season_unlock", true)
	node_added.connect(_on_node_added)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	var packed := load(HUB_SCENE) as PackedScene
	_ev("hub scene loaded")
	var hub := packed.instantiate()
	_ev("hub instantiated")
	hub.ready.connect(func() -> void: _ev("ready hub"), CONNECT_ONE_SHOT)
	root.add_child(hub)
	current_scene = hub
	_ev("hub added to root")
	_last_post_us = Time.get_ticks_usec()
	_nodes_prev = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_tex_prev = _tex_mb()
	_steps.append(["boot", _last_post_us])
	call_deferred("_run")


func _ev(label: String) -> void:
	_events.append([Time.get_ticks_usec(), label])
	if _live:
		print("COLD_LIVE %.1f %s" % [Time.get_ticks_usec() / 1000.0, label])


func _tex_mb() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0


func _on_node_added(n: Node) -> void:
	var parent := n.get_parent()
	var pid := parent.get_instance_id() if parent != null else 0
	var root_label: String = _root_of.get(pid, "")
	if root_label.is_empty():
		root_label = "%s/%s" % [String(parent.name) if parent != null else "", _node_label(n)]
	_root_of[n.get_instance_id()] = root_label
	_roots[root_label] = int(_roots.get(root_label, 0)) + 1
	var path := n.scene_file_path
	if path.is_empty():
		return
	var base := path.get_file().get_basename()
	if String(n.name).begins_with(TRACKED_PREFIX) or n.get_parent() == root:
		var label := "%s (%s)" % [n.name, base]
		_ev("add " + label)
		if not n.is_node_ready():
			n.ready.connect(func() -> void:
				_ev("ready " + label)
				if base == "main_menu":
					_home_ready_us = Time.get_ticks_usec()
			, CONNECT_ONE_SHOT)
		return
	_scene_adds[base] = int(_scene_adds.get(base, 0)) + 1
	if base in PICKUPS and not _firsts.has(base) and n.has_signal("collected"):
		for s in n.get_signal_list():
			if s["name"] == "collected":
				n.connect("collected", _on_first.bind(base).unbind((s["args"] as Array).size()), CONNECT_ONE_SHOT)


func _node_label(n: Node) -> String:
	var sc: Script = n.get_script() as Script
	var kind := sc.resource_path.get_file().get_basename() if sc != null and not sc.resource_path.is_empty() else n.get_class()
	return "%s<%s>" % [n.name, kind]


func _top_roots() -> String:
	if _roots.is_empty():
		return ""
	var keys: Array = _roots.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(_roots[a]) > int(_roots[b]))
	var parts := PackedStringArray()
	for k in keys.slice(0, 4):
		parts.append("%s ×%d" % [k, int(_roots[k])])
	return " · new " + ", ".join(parts)


func _on_first(kind: String) -> void:
	if _firsts.has(kind):
		return
	_firsts[kind] = Time.get_ticks_usec()
	_ev("first %s collected" % kind)


func _on_pre_draw() -> void:
	_pre_us = Time.get_ticks_usec()


func _on_post_draw() -> void:
	var now := Time.get_ticks_usec()
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var tex := _tex_mb()
	_frames.append({
		"t0": _last_post_us, "pre": _pre_us, "post": now, "step": _step,
		"nodes": nodes - _nodes_prev, "tex": tex - _tex_prev, "scenes": _scene_adds.duplicate(),
		"roots": _top_roots(),
	})
	_scene_adds.clear()
	_roots.clear()
	_root_of.clear()
	_nodes_prev = nodes
	_tex_prev = tex
	_last_post_us = now
	if _first_home_us < 0 and _home_ready_us > 0 and _home_ready_us < _pre_us:
		_first_home_us = now
		_ev("first frame with Home drawn")
	_poll_scatter()


func _poll_scatter() -> void:
	if _scatter_seen:
		return
	var run := current_scene
	if run == null or not run.scene_file_path.ends_with("run_scene.tscn"):
		return
	var fx: Variant = run.get("scatter_fx")
	if fx is Node and is_instance_valid(fx) and int((fx as Node).call("active_pieces")) > 0:
		_scatter_seen = true
		_ev("first scatter (ScatterBurst pieces live)")


func _set_step(step: String) -> void:
	_step = step
	_steps.append([step, Time.get_ticks_usec()])
	_ev("step " + step)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _until(cond: Callable, cap_sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(cap_sec * 1000.0):
		if cond.call():
			return true
		await process_frame
	return false


func _scene_is(name_end: String) -> bool:
	return current_scene != null and is_instance_valid(current_scene) \
		and current_scene.scene_file_path.ends_with(name_end)


func _run() -> void:
	while _first_home_us < 0 and Time.get_ticks_usec() - _t_init_us < BOOT_CAP_US:
		await process_frame
	var settle := float(OS.get_environment("MM_SETTLE")) if OS.get_environment("MM_SETTLE") != "" else 8.0
	_set_step("home_settle")
	await _wait(settle)
	if OS.get_environment("MM_FLOW") != "0":
		await _flow()
	_set_step("end")
	await process_frame
	_report()
	if OS.get_environment("MM_HARD_EXIT") == "1":
		# Izlaz ponekad visi (katalog #149); izvještaj je već ispisan.
		OS.kill(OS.get_process_id())
	quit(0)


func _page(hub: Node, idx: int) -> Node:
	var host: Node = hub.get("swipe_pager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % idx) if host != null else null


func _arena_ctrl(hub: Node) -> Node:
	var arena := _page(hub, MetaHubPages.ARENA)
	if arena == null:
		return null
	if arena.has_method("_on_bag_clicked"):
		return arena
	for n in arena.find_children("*", "", true, false):
		if n.has_method("_on_bag_clicked"):
			return n
	return null


func _merge_one(ctrl: Node) -> bool:
	var by_key := {}
	for c in ctrl.get("_chips"):
		if not is_instance_valid(c) or int(c.get("tier")) >= 3:
			continue
		var key := "%s_%d" % [c.get("type_id"), int(c.get("tier"))]
		if by_key.has(key):
			var a: Node = c
			var b: Node = by_key[key]
			a.call("_begin_drag", Vector2(60, 60))
			a.call("set_center", (b.call("get_center") as Vector2) + Vector2(12, 0))
			a.call("_end_drag")
			return true
		by_key[key] = c
	return false


func _flow() -> void:
	var hub := current_scene
	var gs := root.get_node("GameState")
	_set_step("camp_first")
	hub.call("go_to_page", MetaHubPages.CAMP, true)
	await _wait(2.5)
	_set_step("arena_first")
	hub.call("go_to_page", MetaHubPages.ARENA, true)
	await _wait(3.0)
	var ctrl := _arena_ctrl(hub)
	if ctrl != null:
		_set_step("arena_pour_first")
		gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
		ctrl.call("_refresh_bag")
		ctrl.call("_on_bag_clicked")
		await _wait(2.5)
		_set_step("arena_merge_first")
		for _i in 4:
			_merge_one(ctrl)
			await _wait(0.6)
	_set_step("home_back")
	hub.call("go_to_page", MetaHubPages.MAIN, true)
	await _wait(2.0)
	var home := _page(hub, MetaHubPages.MAIN)
	var stage: Node = home.get("season_stage") if home != null else null
	if stage == null:
		push_error("cold_start_probe: Home season_stage missing")
		return
	_set_step("field_open_first")
	stage.call("open_season_field", "", true)
	await _wait(2.0)
	_set_step("boosts_first")
	home.call("_open_upgrades_sheet")
	await _wait(1.5)
	home.call("_close_upgrades_sheet")
	await _wait(1.0)
	_set_step("run_start")
	home.call("_begin_endless", false)
	if not await _until(func() -> bool: return _scene_is("run_scene.tscn"), 20.0):
		push_error("cold_start_probe: run did not start")
		return
	await _run_part("run_first", 10.0)
	_set_step("run_end_first")
	await _fall()
	if not await _until(func() -> bool: return _scene_is("loot_screen.tscn"), 20.0):
		push_error("cold_start_probe: loot did not open")
		return
	_set_step("loot_first")
	await _wait(2.5)
	_set_step("revive")
	current_scene.call("_on_rewarded_completed", PLACEMENT_REVIVE)
	if not await _until(func() -> bool: return _scene_is("run_scene.tscn"), 20.0):
		push_error("cold_start_probe: revive did not start the run")
		return
	await _run_part("revive_run", 6.0)
	_set_step("run_end_second")
	await _fall()
	if not await _until(func() -> bool: return _scene_is("loot_screen.tscn"), 20.0):
		push_error("cold_start_probe: second loot did not open")
		return
	await _wait(2.0)
	_set_step("hub_return")
	current_scene.call("_on_camp_pressed")
	await _until(func() -> bool: return _scene_is("meta_hub.tscn"), 20.0)
	await _wait(4.0)


## Run bez pada MM sekundi (prepreka odspojena), traka svakih 0,7 s, prvi žbun za 1 s.
func _run_part(step: String, sec: float) -> void:
	var run := current_scene
	_set_step(step)
	run.set("_next_bush_at", 1.0)
	var player: Node = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	var t0 := Time.get_ticks_msec()
	var next := 0.0
	var dir := 1
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		if t >= next:
			next = t + 0.7
			var lane := int(player.get("lane_index")) + dir
			if lane < 0 or lane > 2:
				dir = -dir
				lane = int(player.get("lane_index")) + dir
			player.set("lane_index", lane)
			player.call("_apply_lane", true)
		await process_frame
	player.connect("hit_obstacle", hit)


func _fall() -> void:
	var run := current_scene
	if run != null and run.has_method("_on_player_hit_obstacle"):
		run.call("_on_player_hit_obstacle")


func _ms(us: int) -> float:
	return us / 1000.0


func _report() -> void:
	_events.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var prev := 0
	for e in _events:
		var t := int(e[0])
		if String(e[1]).begins_with("step ") or String(e[1]).begins_with("first "):
			prev = t
		print("COLD_PHASE at %.1f +%.1f %s" % [_ms(t), _ms(t - prev), e[1]])
		prev = t
	var step_first: Dictionary = {}
	var quiet_us := -1
	var settled_us := -1
	for f in _frames:
		var total := _ms(int(f["post"]) - int(f["t0"]))
		var step := String(f["step"])
		var k := int(step_first.get(step, 0))
		step_first[step] = k + 1
		if quiet_us < 0 and _first_home_us > 0 and int(f["t0"]) >= _first_home_us and total <= SLOW_MS:
			quiet_us = int(f["post"])
		if step == "home_settle" and total > BAD_MS:
			settled_us = int(f["post"])
		if total > SLOW_MS or k < _first_frames:
			print("COLD_FRAME %s t=%.2f %.1f ms (main %.1f · draw %.1f) nodes %+d tex %+.1f MB%s%s%s" % [
				step, _ms(int(f["post"]) - _step_start(step)), total, _ms(int(f["pre"]) - int(f["t0"])),
				_ms(int(f["post"]) - int(f["pre"])), int(f["nodes"]), float(f["tex"]),
				_scenes_note(f["scenes"]), String(f["roots"]), _events_note(int(f["t0"]), int(f["post"]))])
	for i in _steps.size():
		var sname := String(_steps[i][0])
		var a := int(_steps[i][1])
		var b := int(_steps[i + 1][1]) if i + 1 < _steps.size() else _last_post_us
		var n := 0
		var worst := 0.0
		var worst_at := 0.0
		var slow := 0
		var bad := 0
		var slow_sum := 0.0
		for f in _frames:
			if String(f["step"]) != sname:
				continue
			var total := _ms(int(f["post"]) - int(f["t0"]))
			n += 1
			if total > worst:
				worst = total
				worst_at = _ms(int(f["post"]) - a) / 1000.0
			if total > SLOW_MS:
				slow += 1
				slow_sum += total
			if total > BAD_MS:
				bad += 1
		print("COLD_STEP %s frames %d · worst %.1f ms @%.2fs · >33 %d · >50 %d · sum>33 %.0f ms · %.2f s" % [
			sname, n, worst, worst_at, slow, bad, slow_sum, _ms(b - a) / 1000.0])
	if settled_us < 0:
		settled_us = _first_home_us
	print("COLD_SUMMARY first_home %.0f ms · quiet %.0f ms · settled %.0f ms · init %.0f ms · low_ram %s" % [
		_ms(_first_home_us), _ms(quiet_us), _ms(settled_us), _ms(_t_init_us), str(LowRamMode.on())])


func _step_start(step: String) -> int:
	for s in _steps:
		if String(s[0]) == step:
			return int(s[1])
	return _t_init_us


func _scenes_note(scenes: Dictionary) -> String:
	if scenes.is_empty():
		return ""
	var parts := PackedStringArray()
	for k in scenes:
		parts.append("%s×%d" % [k, int(scenes[k])] if int(scenes[k]) > 1 else String(k))
	return " · scenes " + ", ".join(parts)


func _events_note(a: int, b: int) -> String:
	var parts := PackedStringArray()
	for e in _events:
		var t := int(e[0])
		if t > a and t <= b and not String(e[1]).begins_with("step "):
			parts.append(String(e[1]))
	return " · [" + "; ".join(parts) + "]" if not parts.is_empty() else ""
