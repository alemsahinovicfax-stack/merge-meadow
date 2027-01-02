extends SceneTree

## Build 24 · § 8.5 (D2) — cijena Pipovog života na Home polju (A/B, cilj ≤ +0,3 ms po frejmu).
## Pravi hub, otvoreno polje Country Bloom (sva mjesta izrasla), FPS bez ograničenja i bez vsynca:
##   off      SeasonField.pip_life_enabled = false (ponašanje prije builda 24)
##   on       život kako je u igri (idle varijante, kihanje, sezonske na 14–28 s); polje je „već
##            otvoreno" — prva sezonska stiže 5 s od početka mjerenja, ne tek poslije 14–28 s
##   stress   sezonska za sezonskom (cooldown i razmak se brišu na svakoj tački odluke)
## Svako stanje 3 × MM_SEC (default 20 s → 60 s ukupno), naizmjenično, jer laptop nije miran.
## MM_MODE=find (build 24 · § 12.5): Pip stoji licem prema igraču bez sjemena / sa sjemenom u šapama.
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 540x960 -s res://scripts/dev/field_pip_life_bench.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PipFieldLife := preload("res://scripts/ui/pip_field_life.gd")

var SEC := float(OS.get_environment("MM_SEC")) if OS.get_environment("MM_SEC") != "" else 20.0
var MODE := OS.get_environment("MM_MODE")
var _backup := ""
var _gs: Node
var _field: Control
var _results := {}


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", "country_bloom")
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	grown.clear()
	var def = _gs.call("get_season_def", "country_bloom")
	for t in def.seed_type_ids:
		grown[str(t)] = 1
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	var host: Node = current_scene.get_node("RootVBox/SwipePager").call("get_pages_host")
	var stage: Node = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	await _wait(2.0)
	_field = stage.get_node("%SeasonField")
	# Svi klipovi jednom (prva pretvorba JSON → Animation nije cijena frejma u igri).
	var pip: Control = _field.get("meadow_pip")
	for e in PipFieldLife.idle_options() + PipFieldLife.season_options("country_bloom"):
		pip.call("play_life", str(e["anim"]), -80.0)
		await _frames(2)
	print("BENCH renderer %s  GPU %s  window %s" % [RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size())])
	for round in 3:
		if MODE == "find":
			await _measure_find("stand (no seed)", false)
			await _measure_find("hold (seed in paws)", true)
			continue
		await _measure("off", false, false, round)
		await _measure("on", true, false, round)
		await _measure("stress (seasonal back-to-back)", true, true, round)
	print("BENCH ---- averages over 3 rounds (%.0f s each state) ----" % (SEC * 3.0))
	var base := 0.0
	for label in _results:
		var r: Array = _results[label]
		var avg := 0.0
		var worst := 0.0
		var p95 := 0.0
		var clips := 0
		for e in r:
			avg += float(e[0])
			worst = maxf(worst, float(e[1]))
			p95 += float(e[2])
			clips += int(e[3])
		avg /= r.size()
		if label == "off" or label.begins_with("stand"):
			base = avg
		print("BENCH %-32s avg %6.3f ms (%+.3f)  p95 %6.2f ms  worst %6.2f ms  life clips %d" % [
			label, avg, avg - base, p95 / r.size(), worst, clips])
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


## § 12.5: Pip stoji (FSM bez tajmera) bez / sa sjemenom; isti kadar, razlika je samo sjeme i šape.
func _measure_find(label: String, hold: bool) -> void:
	_field.set("pip_life_enabled", false)
	_field.call("_stop_wander")
	_field.set("_pip_state", 0)
	_field.call("_set_pip_pose", "idle")
	if hold:
		var types: Array = SeedCatalog.types_for_season("country_bloom")
		_field.set("_find", {"type_id": str(types[types.size() - 1]), "count": 3, "rarity": 3})
		_field.set("_find_left", 9999.0)
		if not bool(_field.call("_find_try")):
			push_error("bench: hold did not start")
	await _frames(10)
	await _sample(label)
	if hold:
		_field.call("_end_find", false)
	_field.set("pip_life_enabled", true)


func _sample(label: String) -> void:
	var times: Array[int] = []
	var last := Time.get_ticks_usec()
	var start := last
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
	var total := 0
	for t in times:
		total += t
	var sorted := times.duplicate()
	sorted.sort()
	var avg := total / 1000.0 / times.size()
	var p95: float = float(sorted[int(sorted.size() * 0.95)]) / 1000.0
	var worst: float = float(sorted[sorted.size() - 1]) / 1000.0
	print("BENCH %-32s avg %6.3f ms  p95 %6.2f ms  worst %6.2f ms  frames %d" % [label, avg, p95, worst, times.size()])
	if not _results.has(label):
		_results[label] = []
	(_results[label] as Array).append([avg, worst, p95, 0])


func _measure(label: String, life_on: bool, stress: bool, round: int) -> void:
	# Isti seed za sva tri stanja u krugu (isti put lutanja), drugi u svakom krugu.
	seed(4242 + round)
	_field.set("pip_life_enabled", life_on)
	var life: PipFieldLife = _field.call("pip_life")
	life.reset()
	life.rng.seed = 4242 + round
	_field.call("_restart_wander")
	life.season_due = life.clock + 5.0
	await _frames(10)
	var plays0 := int(_field.call("pip_life_plays"))
	var times: Array[int] = []
	var last := Time.get_ticks_usec()
	var start := last
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		if stress:
			life.ready_at.clear()
			life.last[PipFieldLife.KIND_SEASON] = ""
			life.season_due = life.clock
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
	var clips := int(_field.call("pip_life_plays")) - plays0
	var total := 0
	for t in times:
		total += t
	var sorted := times.duplicate()
	sorted.sort()
	var avg := total / 1000.0 / times.size()
	var p95: float = float(sorted[int(sorted.size() * 0.95)]) / 1000.0
	var worst: float = float(sorted[sorted.size() - 1]) / 1000.0
	print("BENCH %-32s avg %6.3f ms  p95 %6.2f ms  worst %6.2f ms  frames %d  life clips %d" % [
		label, avg, p95, worst, times.size(), clips])
	if not _results.has(label):
		_results[label] = []
	(_results[label] as Array).append([avg, worst, p95, clips])
	_field.set("pip_life_enabled", true)
