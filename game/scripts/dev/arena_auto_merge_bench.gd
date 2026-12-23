extends SceneTree

## Build 22 · Auto Merge — cijena animacije (boost-auto-merge.md § 6). A/B na istom polju od 30 sjemenki:
##   off        boost isključen (polje miruje, Nibbs spava, korpa se klati)
##   L4         nivo 4: spoj svake 2 s (stvarna igra)
##   L4 stress  let za letom bez pauze (najgori slučaj: let + pop + vrtlog + značka svaki frejm)
##   L4 stress RM  isto s Reduce motion (ravna linija, bez rasta i vrtloga)
## Svako stanje se mjeri 3 puta naizmjenično (off, L4, stress, …) jer laptop nije miran.
## Nibbs spava u svim mjerenjima: ★3 ga inače zaledi pa probudi, i lov (isti s boostom i bez)
## bi se upisao kao cijena boosta.
## Polje se poslije svakog mjerenja vrati na 30 sjemenki (bez sipanja — sipanje nije dio mjerenja).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana:
##   godot --path game --rendering-driver opengl3 --position -12000,-12000 --resolution 360x640 \
##         -s res://scripts/dev/arena_auto_merge_bench.gd
## MM_SEC = sekundi po mjerenju (default 6 — na nivou 4 to su ~3 spoja u „stvarnoj igri“).

var SEC := float(OS.get_environment("MM_SEC")) if OS.get_environment("MM_SEC") != "" else 6.0
const TYPES := ["clover", "daisy", "buttercup", "tulip"]

var _backup := ""
var _gs: Node
var _arena: Node
var _auto: Node
var _season := ""
var _next_id := 20000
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
	_season = str(_gs.get("active_season_id"))
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("tutorial_complete", true)
	_gs.set("seed_bag", {})
	var svp := SubViewport.new()
	svp.size = Vector2i(1080, 1700)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(svp)
	_arena = load("res://scenes/camp/merge_arena.tscn").instantiate()
	svp.add_child(_arena)
	await _frames(20)
	_auto = _arena.call("get_auto_merge")
	_pest = _arena.get_node("RootVBox/Playfield/MuncherPest")
	print("BENCH renderer %s  GPU %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	for round in 3:
		await _measure("off", 0, false, false)
		await _measure("L4 (every 2 s)", 4, false, false)
		await _measure("L4 stress (back-to-back)", 4, true, false)
		await _measure("L4 stress, Reduce motion", 4, true, true)
	await _draw_call_parts()
	await _cpu_breakdown(false)
	await _cpu_breakdown(true)
	print("BENCH ---- averages over 3 rounds ----")
	for label in _results:
		var r: Array = _results[label]
		var avg := 0.0
		var worst := 0.0
		var calls := 0.0
		var merges := 0
		for e in r:
			avg += float(e[0])
			worst = maxf(worst, float(e[1]))
			calls += float(e[2])
			merges += int(e[3])
		print("BENCH %-28s avg %6.3f ms  worst %6.2f ms  draw calls %5.0f  merges %d" % [
			label, avg / r.size(), worst, calls / r.size(), merges])
	_set_level(0)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _set_level(level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", _season)
	row["automerge"] = level


## Polje = tačno 30 sjemenki (po 2 od svake vrste dok ne bude 30), bez sipanja iz korpe.
func _fill_field() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_start_session_if_needed")
	var entries: Array = []
	for i in 30:
		_next_id += 1
		entries.append({"chip_id": _next_id, "type_id": TYPES[(i / 2) % TYPES.size()], "tier": 1})
	var chips: Array = _arena.call("_spawn_poured_chips", entries)
	for chip in chips:
		chip.call("_ensure_art")
	(_arena.get_node("RootVBox/Playfield/MuncherPest") as Node).call("reset_to_nest")
	await _frames(10)


func _measure(label: String, level: int, stress: bool, calm: bool) -> void:
	_gs.set("reduce_motion", calm)
	_set_level(level)
	await _fill_field()
	_auto.call("reset_round")
	var merges_before := int(_auto.get("merges_this_round"))
	var total := 0
	var worst := 0
	var calls := 0.0
	var last := Time.get_ticks_usec()
	var start := last
	var n := 0
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		n += 1
		if stress and not bool(_auto.call("is_flying")):
			_auto.set("_t", float(_auto.call("interval")))
			_auto.set("_recheck", 0.0)
		# Polje ne smije ostati bez parova u stresu: dopuni kad padne ispod 16.
		if stress and (_arena.get("_chips") as Array).size() < 16 and not bool(_auto.call("is_flying")):
			var entries: Array = []
			for k in 8:
				_next_id += 1
				entries.append({"chip_id": _next_id, "type_id": TYPES[k / 2], "tier": 1})
			for chip in _arena.call("_spawn_poured_chips", entries):
				chip.call("_ensure_art")
		_keep_pest_asleep()
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := now - last
		last = now
		total += dt
		worst = maxi(worst, dt)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var merges := int(_auto.get("merges_this_round")) - merges_before
	var avg := total / 1000.0 / n
	print("BENCH %-28s avg %6.3f ms  worst %6.2f ms  draw calls %5.0f  merges %d  frames %d" % [
		label, avg, worst / 1000.0, calls / n, merges, n])
	if not _results.has(label):
		_results[label] = []
	(_results[label] as Array).append([avg, worst / 1000.0, calls / n, merges])
	_gs.set("reduce_motion", false)


## CPU raščlamba (ručni `_process(1/60)`, bez čekanja GPU-a): koliko košta frejm Arene bez boosta,
## frejm u kojem par leti i frejm slijetanja (spoj + pravila polja). 40 letova po mjerenju.
func _cpu_breakdown(calm: bool) -> void:
	_gs.set("reduce_motion", calm)
	_set_level(4)
	await _fill_field()
	_auto.call("reset_round")
	_arena.set_process(false)
	var idle := 0
	var idle_n := 0
	var fly := 0
	var fly_n := 0
	var land := 0
	var land_n := 0
	var dt := 1.0 / 60.0
	# Bez boosta: isto polje, tajmer ugašen.
	_set_level(0)
	for _i in 240:
		_keep_pest_asleep()
		var t0 := Time.get_ticks_usec()
		_arena.call("_process", dt)
		idle += Time.get_ticks_usec() - t0
		idle_n += 1
	_set_level(4)
	var flights := 0
	var guard := 0
	while flights < 40 and guard < 20000:
		guard += 1
		if (_arena.get("_chips") as Array).size() < 16 and not bool(_auto.call("is_flying")):
			var entries: Array = []
			for k in 8:
				_next_id += 1
				entries.append({"chip_id": _next_id, "type_id": TYPES[k / 2], "tier": 1})
			_arena.call("_spawn_poured_chips", entries)
		if not bool(_auto.call("is_flying")):
			_auto.set("_t", float(_auto.call("interval")))
			_auto.set("_recheck", 0.0)
		_keep_pest_asleep()
		var was_flying := bool(_auto.call("is_flying"))
		var merges0 := int(_auto.get("merges_this_round"))
		var t1 := Time.get_ticks_usec()
		_arena.call("_process", dt)
		var us := Time.get_ticks_usec() - t1
		if int(_auto.get("merges_this_round")) > merges0:
			land += us
			land_n += 1
			flights += 1
		elif was_flying:
			fly += us
			fly_n += 1
		if guard % 30 == 0:
			await process_frame
	_arena.set_process(true)
	_gs.set("reduce_motion", false)
	print("BENCH CPU%s  frame without boost %5.0f us · flight frame %5.0f us · landing frame %6.0f us  (%d flights, %d flight frames)" % [
		" RM" if calm else "   ",
		float(idle) / maxi(1, idle_n), float(fly) / maxi(1, fly_n), float(land) / maxi(1, land_n), land_n, fly_n])


## ★3 zaledi Nibbsa, a kad se odledi lovi — u benchu ga vraćamo u rupu (van mjerenja).
func _keep_pest_asleep() -> void:
	if _pest != null and bool(_pest.call("is_active")):
		_pest.call("reset_to_nest")


## Koliko draw poziva nosi značka (nivo 4, tajmer teče, bez leta): sakrij je i oduzmi.
func _draw_call_parts() -> void:
	_set_level(4)
	await _fill_field()
	_auto.call("reset_round")
	var badge: CanvasItem = _arena.call("get_auto_merge_badge")
	var with_badge := await _calls()
	_set_level(0)
	await _frames(3)
	var without := await _calls()
	_set_level(4)
	print("BENCH draw calls: L4 timer running %.0f · boost off (badge hidden) %.0f · badge = %.0f" % [
		with_badge, without, with_badge - without])
	print("BENCH badge visible=%s" % badge.visible)


func _calls() -> float:
	var c := 0.0
	for _i in 20:
		_keep_pest_asleep()
		await process_frame
		c += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	return c / 20.0
