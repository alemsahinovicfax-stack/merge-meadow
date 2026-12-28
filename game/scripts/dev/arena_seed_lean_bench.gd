extends SceneTree

## Build 24 · C7 — cijena nagiba istih sjemenki (dizajn-sljedeci-talas § 12.10: ulazi samo ako je
## A/B s 200 sjemenki ≤ +0,3 ms medijan). Igrač „drži" sjemenku i vuče je u krug preko polja, svaki frejm.
##   200 same   200 djetelina T1 (najgori slučaj: svaka je ista kao držana → puls na 199, nagib na 8,
##              izbor 8 najbližih od 199 dok prst ide)
##   30 mixed   30 sjemenki, 4 vrste (stvarna Arena)
## A/B naizmjenično u ISTOM polju i istom držanju (2026-12-28, laptop pod opterećenjem):
##   zagrijavanje (ne broji se), pa off, on, off, on, …, off — ROUNDS blokova „on“ i ROUNDS + 1 „off“.
##   MM_OLD=1: off, on, old, off, on, old, …, off — „old“ = isti nagib, ali i Control crteža (`Art`)
##   rotiran kao prije 2026-12-28 (rotacija Controla ga svaki frejm ponovo iscrta).
##   „off" = kontroler bez nagiba (`_seed_lean = null`, nagnuti crteži vraćeni na 0), sve ostalo isto
##   (magnet, puls, Merge Hint). Δ bloka „on“ = on − prosjek susjednih „off“ (poništi spori drift).
##   Mjere: medijan frejma (zid) i medijan `TIME_PROCESS` (CPU _process, bez čekanja na GPU).
## CPU samo `ArenaSeedLean.tick` se mjeri PRVI (ako se proces kasnije sruši, red je već ispisan).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana:
##   godot --path game --audio-driver Dummy --rendering-driver opengl3 --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/arena_seed_lean_bench.gd
## MM_SEC = sekundi po bloku (default 3), MM_ROUNDS = blokova „on“ (default 8).

const TYPES := ["clover", "daisy", "buttercup", "tulip"]
const WARM_FRAMES := 20

var SEC := float(OS.get_environment("MM_SEC")) if OS.get_environment("MM_SEC") != "" else 3.0
var ROUNDS := int(OS.get_environment("MM_ROUNDS")) if OS.get_environment("MM_ROUNDS") != "" else 8
var OLD := OS.get_environment("MM_OLD") == "1"
var _mode := "off"

var _backup := ""
var _gs: Node
var _arena: Node
var _lean: Object
var _next_id := 30000
var _pest: Node
var _t := 0.0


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
	print("BENCH renderer %s  GPU %s  block %.1f s  rounds %d" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name(), SEC, ROUNDS])
	await _cpu_tick()
	for n in [200, 30]:
		await _ab(n)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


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


func _set_lean(on: bool, held: Control) -> void:
	for c in _arena.get("_chips"):
		var art: Variant = (c as Object).get("_art")
		if art != null:
			(art as Control).rotation = 0.0
	if on:
		_arena.set("_seed_lean", _lean)
		_lean.set("enabled", true)
		_lean.call("begin", held, _arena.get("_chips"))
	else:
		_lean.call("reset")
		_arena.set("_seed_lean", null)


func _median(v: Array) -> float:
	if v.is_empty():
		return 0.0
	var s := v.duplicate()
	s.sort()
	return float(s[s.size() / 2]) if s.size() % 2 == 1 else (float(s[s.size() / 2 - 1]) + float(s[s.size() / 2])) * 0.5


## Jedan blok: prst kruži SEC sekundi; vraća [medijan frejma ms, medijan TIME_PROCESS ms, draw calls].
func _block(held: Control, b: Rect2, measure: bool) -> Array:
	var frames: Array[float] = []
	var procs: Array[float] = []
	var calls := 0.0
	for _i in WARM_FRAMES:
		_step(held, b)
		await process_frame
	var last := Time.get_ticks_usec()
	var start := last
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		_step(held, b)
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		procs.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		last = now
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	if not measure:
		return []
	return [_median(frames), _median(procs), calls / maxf(1.0, frames.size()), frames.size()]


func _step(held: Control, b: Rect2) -> void:
	# Prst kruži preko polja (skup najbližih se stalno mijenja).
	_t += 1.0 / 60.0
	held.call("set_center", b.get_center() + Vector2(cos(_t * 1.7), sin(_t * 2.3)) * b.size * 0.38)
	_keep_pest_asleep()
	if _mode == "old":
		# Kao prije: ugao nagiba i na Control crteža (isti ugao → Control ne crta ponovo).
		for c in (_lean.get("_targets") as Dictionary).keys():
			if is_instance_valid(c):
				var art: Control = (c as Object).get("_art")
				if art != null:
					art.pivot_offset = art.size * 0.5
					art.rotation = float((c as Object).call("get_lean"))


func _ab(n: int) -> void:
	await _fill(n)
	_arena.set("_seed_lean", _lean)
	var chips: Array = _arena.get("_chips")
	var held: Control = chips[0]
	var b: Rect2 = _arena.call("_playfield_bounds")
	held.call("_begin_drag", held.size * 0.5)
	# Zagrijavanje: oba stanja jednom, ne broji se.
	for on in [false, true]:
		_set_lean(on, held)
		await _block(held, b, false)
	var off_rows: Array = []
	var on_rows: Array = []
	var old_rows: Array = []
	var cycle: Array = ["off", "on", "old"] if OLD else ["off", "on"]
	for i in ROUNDS * cycle.size() + 1:
		_mode = cycle[i % cycle.size()]
		var on := _mode != "off"
		_set_lean(on, held)
		var r: Array = await _block(held, b, true)
		var leaning := (_lean.call("leaners") as Array).size() if on else 0
		print("BENCH %3d seeds block %2d %-3s  frame median %6.3f ms  process median %6.3f ms  draw %5.1f  frames %d  leaning %d" % [
			n, i, _mode, r[0], r[1], r[2], r[3], leaning])
		{"off": off_rows, "on": on_rows, "old": old_rows}[_mode].append(r)
	_mode = "off"
	held.call("_end_drag")
	_set_lean(true, held)
	await _frames(20)
	if OLD:
		_report(n, "old", old_rows, off_rows)
	_report(n, "on", on_rows, off_rows)


func _report(n: int, label: String, on_rows: Array, off_rows: Array) -> void:
	# Δ svakog bloka prema prosjeku susjednih „off“ blokova (off[i], off[i + 1]).
	var d_frame: Array = []
	var d_proc: Array = []
	for i in on_rows.size():
		d_frame.append(float(on_rows[i][0]) - (float(off_rows[i][0]) + float(off_rows[i + 1][0])) * 0.5)
		d_proc.append(float(on_rows[i][1]) - (float(off_rows[i][1]) + float(off_rows[i + 1][1])) * 0.5)
	var on_f: Array = on_rows.map(func(r: Array) -> float: return float(r[0]))
	var off_f: Array = off_rows.map(func(r: Array) -> float: return float(r[0]))
	var on_p: Array = on_rows.map(func(r: Array) -> float: return float(r[1]))
	var off_p: Array = off_rows.map(func(r: Array) -> float: return float(r[1]))
	var on_c: Array = on_rows.map(func(r: Array) -> float: return float(r[2]))
	var off_c: Array = off_rows.map(func(r: Array) -> float: return float(r[2]))
	print("BENCH ==== %d seeds, %d %s / %d off blocks ====" % [n, on_rows.size(), label, off_rows.size()])
	print("BENCH %3d seeds  %-3s frame:   median of blocks %6.3f / off %6.3f ms (Δ %+.3f)  median of neighbour Δ %+.3f ms  [%s]" % [
		n, label, _median(on_f), _median(off_f), _median(on_f) - _median(off_f), _median(d_frame), _fmt(d_frame)])
	print("BENCH %3d seeds  %-3s process: median of blocks %6.3f / off %6.3f ms (Δ %+.3f)  median of neighbour Δ %+.3f ms  [%s]" % [
		n, label, _median(on_p), _median(off_p), _median(on_p) - _median(off_p), _median(d_proc), _fmt(d_proc)])
	print("BENCH %3d seeds  %-3s draw calls %5.1f / off %5.1f" % [n, label, _median(on_c), _median(off_c)])


func _fmt(v: Array) -> String:
	var parts: PackedStringArray = []
	for x in v:
		parts.append("%+.2f" % float(x))
	return " ".join(parts)


## CPU samo nagiba: ArenaSeedLean.tick sa 200 istih, prst kruži (izbor 8 + 8 crteža).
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
	var sec := float(_lean.get_script().get_script_constant_map()["REFRESH_SEC"])
	for i in n:
		t += 1.0 / 60.0
		held.call("set_center", b.get_center() + Vector2(cos(t * 1.7), sin(t * 2.3)) * b.size * 0.38)
		var t0 := Time.get_ticks_usec()
		_lean.call("tick", 1.0 / 60.0, chips)
		var dt := Time.get_ticks_usec() - t0
		all.append(dt)
		if float(_lean.get("_refresh_left")) > sec - 0.001:
			refresh.append(dt)
	all.sort()
	refresh.sort()
	var avg := 0.0
	for v in all:
		avg += v
	avg /= all.size()
	print("BENCH CPU ArenaSeedLean.tick, 200 same seeds, %d frames: median %d us, p90 %d us, mean %.1f us per frame; refresh frames (%d) median %d us, p90 %d us" % [
		n, all[all.size() / 2], all[int(all.size() * 0.9)], avg, refresh.size(),
		refresh[refresh.size() / 2] if not refresh.is_empty() else -1,
		refresh[int(refresh.size() * 0.9)] if not refresh.is_empty() else -1])
	held.call("_end_drag")
	_lean.call("reset")
	_arena.set_process(true)
	await _frames(10)
