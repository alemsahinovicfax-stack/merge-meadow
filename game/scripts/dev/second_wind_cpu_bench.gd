extends SceneTree

## Dev (#411 adaptivna težina): CPU cijena frejma runa na L20 bez pomoći i na svakoj stepenici Second
## winda (0 / 2 / 3 / 5 / 7 padova zaredom → stepenica 0…4). Stepenica mijenja samo config na startu
## (manje redova prepreka, bez parova od stepenice 3); kod po frejmu je isti. Varijante idu naizmjenično
## REPS puta (laptop šeta), ispisuje se minimum i medijan prosjeka, medijan p95 vremena procesa po
## frejmu, prosjek živih prepreka i referentni posao (1000 × sin, µs) — koliko je laptop brz taj čas.
## Headless (Engine.max_fps 60, pravo vrijeme igre; udar u prepreku ne prekida run):
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/second_wind_cpu_bench.gd
## MM_SECONDS (zadano 10) = sekundi mjerenja po varijanti. Save: CampSmokeUtil backup / restore.

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const SID := "country_bloom"
const LEVEL := 20
const FAILS := [0, 2, 3, 5, 7]
const REPS := 5
const STATE_RUNNING := 0
var SECONDS := float(OS.get_environment("MM_SECONDS")) if OS.get_environment("MM_SECONDS") != "" else 10.0

var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	Engine.max_fps = 60
	var gs := get_root().get_node("GameState")
	var lib := get_root().get_node("RunLevelLibrary")
	lib.call("reload_assist")
	gs.set("tutorial_complete", true)
	gs.call("set_active_season", SID)
	gs.set("run_is_endless", false)
	var lp: Object = gs.get("level_path_domain")
	lp.call("set_level", SID, LEVEL)
	var avg: Dictionary = {}
	var p95: Dictionary = {}
	var rows: Dictionary = {}
	var alive: Dictionary = {}
	var refs: Array = []
	var meta: Dictionary = {}
	for f in FAILS:
		avg[f] = []
		p95[f] = []
		rows[f] = []
		alive[f] = []
	for rep in REPS:
		for f in FAILS:
			lp.call("clear_fail_streak", SID)
			for _i in f:
				lp.call("note_fail", SID, LEVEL)
			gs.set("resume_pending", false)
			change_scene_to_file(RUN_SCENE)
			await _frames(20)
			var run := current_scene
			if run == null or not run.has_method("obstacle_scale"):
				print("BENCH second_wind: run scene did not load")
				_finish(1)
				return
			var player := run.get_node_or_null("Player")
			var hit := Callable(run, "_on_player_hit_obstacle")
			if player != null and player.is_connected("hit_obstacle", hit):
				player.disconnect("hit_obstacle", hit)
			for _i in 600:
				if int(run.get("_state")) == STATE_RUNNING:
					break
				await process_frame
			await _frames(30)
			meta[f] = [int(gs.call("second_wind_step_of_run")), float(run.call("obstacle_scale")), float(run.get("_pair_chance"))]
			refs.append(_ref_us())
			var rows0 := int(run.get("_rows_spawned"))
			var samples: Array[float] = []
			var obstacles := 0
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < int(SECONDS * 1000.0):
				await process_frame
				samples.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0)
				obstacles += get_nodes_in_group("obstacle").size()
			samples.sort()
			var sum := 0.0
			for s in samples:
				sum += s
			(avg[f] as Array).append(sum / maxf(1.0, float(samples.size())))
			(p95[f] as Array).append(samples[int(samples.size() * 0.95)] if not samples.is_empty() else 0.0)
			(rows[f] as Array).append(int(run.get("_rows_spawned")) - rows0)
			(alive[f] as Array).append(float(obstacles) / maxf(1.0, float(samples.size())))
	print("BENCH second_wind L%d (%d reps x %.0f s; ref 1000 x sin: min %.0f / median %.0f us): fails | step | obstacle scale | pairs | process avg us min / median | p95 us median | obstacles alive | obstacle rows" % [LEVEL, REPS, SECONDS, _min(refs), _median(refs)])
	for f in FAILS:
		var m: Array = meta.get(f, [0, 0.0, 0.0])
		print("BENCH second_wind %d | %d | %.3f | %.3f | %.0f / %.0f | %.0f | %.1f | %s" % [f, int(m[0]), float(m[1]), float(m[2]), _min(avg[f]), _median(avg[f]), _median(p95[f]), _median(alive[f]), str(rows[f])])
	_finish(0)


## Referentni posao: koliko laptop sporo radi baš sada (isti posao svaki put).
func _ref_us() -> float:
	var a := Time.get_ticks_usec()
	var x := 0.0
	for i in 1000:
		x += sin(float(i) * 0.001)
	if x < -1.0e9:
		print(x)
	return float(Time.get_ticks_usec() - a)


func _min(xs: Array) -> float:
	var best := INF
	for x in xs:
		best = minf(best, float(x))
	return best if best < INF else 0.0


func _median(xs: Array) -> float:
	var s := xs.duplicate()
	s.sort()
	return float(s[s.size() / 2]) if not s.is_empty() else 0.0


func _finish(code: int) -> void:
	get_root().get_node("RunLevelLibrary").call("reload_assist")
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)
