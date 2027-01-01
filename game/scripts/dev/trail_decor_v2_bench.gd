extends SceneTree

## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md § 7): CPU A/B u pravom runu, headless.
## Run (Country Bloom, level 6), 3 slučaja u istom procesu, svaki 2 kruga (redom A B C A B C):
##   A — bez ukrasa · B — jedan ukras (Windmill, kao build 24) · C — svi ukrasi uključeni (4 opšta +
##   8 sezonskih; u Country Bloom se vide 4 opšta + Scarecrow).
## Ukras se drži na ekranu skoro stalno (čim izađe, sljedeći ulazi) — najgori slučaj. Mjeri vrijeme
## obrade frejma (Performance.TIME_PROCESS — _process + odgođeni _draw; razmak frejmova je zaključan
## na max_fps igre, pa on ne mjeri rad), najgori frejm i koliko traje setup() ukrasa (učitavanje
## tekstura na startu runa). Cilj: C − B medijan obrade ≤ +0,3 ms (pravilo projekta).
## Pokretanje: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/trail_decor_v2_bench.gd
## MM_SECONDS = sekundi po mjerenju (default 8). Save se vraća na kraju; pokreći s APPDATA na kopiji.

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const ONE := ["trail_windmill"]

var SECONDS := float(OS.get_environment("MM_SECONDS")) if OS.get_environment("MM_SECONDS") != "" else 8.0
var _backup := ""
var _gs: Node
var _results := {}


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _enable(ids: Array) -> void:
	var cos: Object = _gs.get("cosmetics")
	var owned := {}
	for iid in CosmeticCatalog.all_ids():
		owned[iid] = true
	cos.set("owned", owned)
	cos.call("unequip", "trail")
	for iid in ids:
		cos.call("set_trail_enabled", str(iid), true)


func _all_trail() -> Array:
	var out: Array = []
	for it in CosmeticCatalog.items_in_slot(CosmeticCatalog.SLOT_TRAIL):
		out.append(str(it["id"]))
	return out


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	_gs = get_root().get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var cases := [["A none", []], ["B one", ONE], ["C all", _all_trail()]]
	for _round in 3:
		for cs in cases:
			_enable(cs[1])
			var run := await _run_scene()
			await _measure(str(cs[0]), run)
	print("BENCH summary (median of the rounds' process-time medians):")
	var med := {}
	for label in _results:
		var arr: Array = _results[label]
		arr.sort()
		med[label] = float(arr[arr.size() / 2])
		print("BENCH   %-8s %s ms" % [label, "%.3f" % med[label]])
	if med.has("C all") and med.has("B one"):
		print("BENCH   C - B = %+.3f ms (goal <= +0.300)" % (float(med["C all"]) - float(med["B one"])))
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _run_scene() -> Node:
	_gs.set("active_season_id", "country_bloom")
	_gs.set("run_level", 6)
	_gs.call("begin_campaign_run")
	var t0 := Time.get_ticks_usec()
	change_scene_to_file(RUN_SCENE)
	# Učitavanje runa: najduži frejm u prvih 40 (u njemu je i setup() ukrasa) — kontekst za setup ms.
	var load_worst := 0
	var last := t0
	for _i in 40:
		await process_frame
		var now := Time.get_ticks_usec()
		load_worst = maxi(load_worst, now - last)
		last = now
	print("BENCH load: run scene worst frame %.1f ms (40 frames %.0f ms)" % [load_worst / 1000.0, (last - t0) / 1000.0])
	var run := current_scene
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	await create_timer(1.0).timeout
	return run


func _measure(label: String, run: Node) -> void:
	var decor: Node = run.get_node_or_null("TrailDecor")
	# setup(): učitavanje tekstura svih ukrasa runa (radi se jednom, na startu runa).
	var ids: Array = _gs.call("get_enabled_trail_ids")
	var t0 := Time.get_ticks_usec()
	decor.call("setup", ids, 5, "country_bloom")
	var setup_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var dts: Array[int] = []
	var procs: Array[float] = []
	var on := 0
	var start := Time.get_ticks_usec()
	var last := start
	while Time.get_ticks_usec() - start < int(SECONDS * 1000000.0):
		if bool(decor.call("has_decor")) and not bool(decor.call("is_active")):
			decor.set("_until_next", 0.0)
		await process_frame
		var now := Time.get_ticks_usec()
		dts.append(now - last)
		last = now
		procs.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		if bool(decor.call("is_on_screen")):
			on += 1
	var n := dts.size()
	var total := 0
	var worst := 0
	for dt in dts:
		total += dt
		worst = maxi(worst, dt)
	dts.sort()
	var median := dts[n / 2] / 1000.0
	var psum := 0.0
	for v in procs:
		psum += v
	procs.sort()
	var pmed := procs[procs.size() / 2]
	var p95 := procs[int(procs.size() * 0.95)]
	if not _results.has(label):
		_results[label] = []
	(_results[label] as Array).append(pmed)
	print("BENCH %-8s process median %6.3f ms  avg %6.3f  p95 %6.3f | frame median %6.3f ms  worst %7.2f ms  decor on %3d %%  frames %6d  decors %2d  run decors %d  setup %.2f ms  spawns %d" % [
		label, pmed, psum / procs.size(), p95, median, worst / 1000.0, 100 * on / maxi(1, n), n, ids.size(),
		(decor.call("run_ids") as Array).size(), setup_ms, int(decor.get("spawn_count"))
	])
