extends SceneTree

## Build 24 · C7 — cijena nagiba istih sjemenki (dizajn-sljedeci-talas § 12.10: ulazi samo ako je
## A/B s 200 sjemenki ≤ +0,3 ms medijan). Igrač „drži" sjemenku i vuče je u krug preko polja, svaki frejm.
##   200 same   200 djetelina T1 (najgori slučaj: svaka je ista kao držana → puls na 199, nagib na 8,
##              izbor 8 najbližih od 199 svakih REFRESH_SEC)
##   30 mixed   30 sjemenki, 4 vrste (stvarna Arena)
## Svako stanje on / off naizmjenično, ROUNDS puta (laptop nije miran). „off" = kontroler bez nagiba
## (`_seed_lean = null`), sve ostalo isto (magnet, puls, Merge Hint).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana:
##   godot --path game --rendering-driver opengl3 --position -12000,-12000 --resolution 360x640 \
##         -s res://scripts/dev/arena_seed_lean_bench.gd
## MM_SEC = sekundi po mjerenju (default 5), MM_ROUNDS (default 4).

const TYPES := ["clover", "daisy", "buttercup", "tulip"]

var SEC := float(OS.get_environment("MM_SEC")) if OS.get_environment("MM_SEC") != "" else 5.0
var ROUNDS := int(OS.get_environment("MM_ROUNDS")) if OS.get_environment("MM_ROUNDS") != "" else 4

var _backup := ""
var _gs: Node
var _arena: Node
var _lean: Object
var _next_id := 30000
var _results := {}
var _pest: Node


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	(_gs.call("_upgrade_row", str(_gs.get("active_season_id"))) as Dictionary)["automerge"] = 0
	_gs.set("seed_bag", {})
	var svp := SubViewport.new()
	svp.size = Vector2i(1080, 1700)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(svp)
	_arena = load("res://scenes/camp/merge_arena.tscn").instantiate()
	svp.add_child(_arena)
	await _frames(20)
	_lean = _arena.call("get_seed_lean")
	_pest = _arena.get_node_or_null("RootVBox/Playfield/MuncherPest")
	print("BENCH renderer %s  GPU %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	for round in ROUNDS:
		for n in [200, 30]:
			# Redoslijed on/off se smjenjuje po rundi (zagrijavanje ne ide uvijek na istu stranu).
			var order := [true, false] if round % 2 == 0 else [false, true]
			for on in order:
				await _measure(n, on)
	await _cpu_tick()
	print("BENCH ---- over %d rounds ----" % ROUNDS)
	for n in [200, 30]:
		var on_r: Array = _results["%d on" % n]
		var off_r: Array = _results["%d off" % n]
		print("BENCH %3d seeds  median frame on %6.3f / off %6.3f ms (Δ %+.3f)  avg on %6.3f / off %6.3f (Δ %+.3f)  p95 on %6.2f / off %6.2f  draw on %5.1f / off %5.1f" % [
			n, _mean(on_r, 0), _mean(off_r, 0), _mean(on_r, 0) - _mean(off_r, 0),
			_mean(on_r, 1), _mean(off_r, 1), _mean(on_r, 1) - _mean(off_r, 1),
			_mean(on_r, 2), _mean(off_r, 2), _mean(on_r, 3), _mean(off_r, 3)])
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _mean(rows: Array, col: int) -> float:
	var s := 0.0
	for r in rows:
		s += float(r[col])
	return s / maxf(1.0, rows.size())


func _fill(n: int) -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_start_session_if_needed")
	var b: Rect2 = _arena.call("_playfield_bounds")
	var entries: Array = []
	for i in n:
		_next_id += 1
		var t: String = "clover" if n >= 200 else TYPES[(i / 2) % TYPES.size()]
		entries.append({"chip_id": _next_id, "type_id": t, "tier": 1})
	var chips: Array = _arena.call("_spawn_poured_chips", entries)
	var cols := 10 if n >= 200 else 5
	var rows := int(ceil(float(n) / cols))
	for i in chips.size():
		var chip: Node = chips[i]
		chip.call("_ensure_art")
		var at := b.position + b.size * Vector2((i % cols + 0.5) / cols, (i / cols + 0.5) / rows)
		chip.call("set_center", at)
		_arena.call("_sync_chip_pos", chip)
	await _frames(6)


func _keep_pest_asleep() -> void:
	if _pest != null and bool(_pest.call("is_active")):
		_pest.call("reset_to_nest")


func _measure(n: int, on: bool) -> void:
	await _fill(n)
	_arena.set("_seed_lean", _lean if on else null)
	var chips: Array = _arena.get("_chips")
	var held: Control = chips[0]
	var b: Rect2 = _arena.call("_playfield_bounds")
	held.call("_begin_drag", held.size * 0.5)
	var frames: Array[float] = []
	var calls := 0.0
	var last := Time.get_ticks_usec()
	var start := last
	var t := 0.0
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		# Prst kruži preko polja (skup najbližih se stalno mijenja).
		t += 1.0 / 60.0
		held.call("set_center", b.get_center() + Vector2(cos(t * 1.7), sin(t * 2.3)) * b.size * 0.38)
		_keep_pest_asleep()
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	held.call("_end_drag")
	await _frames(20)
	frames.sort()
	var med := frames[frames.size() / 2]
	var avg := 0.0
	for f in frames:
		avg += f
	avg /= frames.size()
	var p95 := frames[int(frames.size() * 0.95)]
	var leaning := (_lean.call("leaners") as Array).size() if on else 0
	print("BENCH %3d seeds lean %-3s  median %6.3f ms  avg %6.3f ms  p95 %6.2f ms  draw %5.1f  frames %d" % [
		n, "on" if on else "off", med, avg, p95, calls / frames.size(), frames.size()])
	var key := "%d %s" % [n, "on" if on else "off"]
	if not _results.has(key):
		_results[key] = []
	(_results[key] as Array).append([med, avg, p95, calls / frames.size()])
	_arena.set("_seed_lean", _lean)
	if leaning < 0:
		print(leaning)


## CPU samo nagiba: ArenaSeedLean.tick sa 200 istih, prst kruži (izbor 8 svakih REFRESH_SEC + 8 crteža).
func _cpu_tick() -> void:
	await _fill(200)
	var chips: Array = _arena.get("_chips")
	var held: Control = chips[0]
	var b: Rect2 = _arena.call("_playfield_bounds")
	_arena.set_process(false)
	held.call("_begin_drag", held.size * 0.5)
	var t := 0.0
	var all: Array[int] = []
	var refresh: Array[int] = []
	var n := 1200
	var every := int(round(float(_lean.get_script().get_script_constant_map()["REFRESH_SEC"]) * 60.0))
	for i in n:
		t += 1.0 / 60.0
		held.call("set_center", b.get_center() + Vector2(cos(t * 1.7), sin(t * 2.3)) * b.size * 0.38)
		var t0 := Time.get_ticks_usec()
		_lean.call("tick", 1.0 / 60.0, chips)
		var dt := Time.get_ticks_usec() - t0
		all.append(dt)
		if _lean.get("_refresh_left") > float(_lean.get_script().get_script_constant_map()["REFRESH_SEC"]) - 0.001:
			refresh.append(dt)
	all.sort()
	refresh.sort()
	var avg := 0.0
	for v in all:
		avg += v
	avg /= all.size()
	print("BENCH CPU ArenaSeedLean.tick, 200 same seeds: median %d us, p90 %d us, mean %.1f us per frame; refresh frames (%d, every %d) median %d us, p90 %d us" % [
		all[all.size() / 2], all[int(all.size() * 0.9)], avg, refresh.size(), every,
		refresh[refresh.size() / 2] if not refresh.is_empty() else -1,
		refresh[int(refresh.size() * 0.9)] if not refresh.is_empty() else -1])
	held.call("_end_drag")
	_arena.set_process(true)
