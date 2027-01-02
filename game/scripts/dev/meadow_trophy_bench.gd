extends SceneTree

## Build 23 · D3 — cijena vijenca pune livade (build-23/ember-fen-trofej.md § FPS). A/B na istom
## otvorenom polju (Country Bloom, svih 13 mjesta izraslo, berba ubrana):
##   no wreath       bedž skriven (polje kakvo je bilo prije D3)
##   wreath          vijenac + pilula „Claim 300" miruju (čeka claim)
##   wreath claimed  samo vijenac (poslije claima, zauvijek)
##   pop loop        ulaz vijenca ponovo i ponovo (najgori slučaj; u igri jednom po sezoni)
##   pop loop RM     isto s Reduce motion (samo fade)
##   claim loop      animacija claima ponovo i ponovo (u igri jednom po sezoni)
## i, za E1, isto polje bez vijenca na Ember Fenu prema Country Bloomu.
## Svako stanje 3 puta naizmjenično (laptop nije miran). Ispis: prosjek / najgori frejm / draw calls.
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 540x960 -s res://scripts/dev/meadow_trophy_bench.gd
## MM_SEC = sekundi po mjerenju (default 5). MM_FIELDS=a,b,c = samo polja tih sezona (bez vijenca).

var SEC := float(OS.get_environment("MM_SEC")) if OS.get_environment("MM_SEC") != "" else 5.0
const SID := "country_bloom"
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _gs: Node
var _hub: Node
var _menu: Node
var _stage: Node
var _badge: Control
var _results := {}


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _grow_and_pick(sid: String) -> void:
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	var pool: Array = (_gs.call("get_season_def", sid) as Object).get("seed_type_ids")
	for tp in pool:
		grown[str(tp)] = 1
	var spots: Array = UiSeasons.spots(sid)
	for i in spots.size():
		var spec: Array = spots[i]
		_gs.call("field_pick", sid, i, str(pool[clampi(int(spec[3]), 0, pool.size() - 1)]))


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("debug_unlock_all_seasons")
	_gs.call("set_active_season", SID)
	_gs.call("mark_tutorial_complete")
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	(_gs.get("crystal_stash_domain").grown as Dictionary).clear()
	(_gs.get("field_harvest") as Object).call("reset")
	(_gs.get("meadow_trophies") as Object).call("reset")
	_grow_and_pick(SID)
	for def in SeasonCatalog.all_defs():
		if def.id != SID:
			_grow_and_pick(def.id)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = get_nodes_in_group("meta_hub")[0]
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_menu = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _menu.get_node("%SeasonStage")
	_stage.call("open_season_field", SID, false)
	await _wait(4.0)
	_badge = _menu.get("meadow_trophy") as Control
	if _badge == null or not _badge.visible:
		push_error("meadow_trophy_bench: wreath did not appear")
		_finish()
		return
	print("BENCH renderer %s  GPU %s  window %s" % [RenderingServer.get_current_rendering_driver_name(),
			RenderingServer.get_video_adapter_name(), str(root.size)])
	var fields := OS.get_environment("MM_FIELDS")
	if not fields.is_empty():
		_badge.visible = false
		for _round in 3:
			for sid in fields.split(","):
				await _measure_field(sid.strip_edges())
		_summary()
		_finish()
		return
	for _round in 3:
		await _measure("no wreath", "hidden")
		await _measure("wreath", "wreath")
		await _measure("wreath claimed", "claimed")
		await _measure("pop loop", "pop")
		await _measure("pop loop RM", "pop_rm")
		await _measure("claim loop", "claim")
	# E1: isto polje bez vijenca, Ember Fen prema Country Bloomu.
	_badge.visible = false
	for _round in 3:
		await _measure_field(SID)
		await _measure_field("ember_fen")
	_summary()
	_finish()


func _set_mode(mode: String) -> void:
	_gs.set("reduce_motion", mode == "pop_rm")
	_badge.call("setup", SID, mode != "claimed")
	_badge.modulate.a = 1.0
	_badge.scale = Vector2.ONE
	_badge.visible = mode != "hidden"


func _measure(label: String, mode: String) -> void:
	_set_mode(mode)
	await _frames(10)
	var total := 0
	var worst := 0
	var calls := 0.0
	var n := 0
	var last := Time.get_ticks_usec()
	var start := last
	var next_fx := start
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		var now0 := Time.get_ticks_usec()
		if (mode == "pop" or mode == "pop_rm") and now0 >= next_fx:
			_badge.call("setup", SID, true)
			_badge.call("prepare_pop")
			_badge.call("pop_in")
			next_fx = now0 + 700000
		elif mode == "claim" and now0 >= next_fx:
			_badge.call("setup", SID, true)
			_badge.modulate.a = 1.0
			_badge.scale = Vector2.ONE
			_badge.call("play_claimed")
			next_fx = now0 + 500000
		await process_frame
		n += 1
		var now := Time.get_ticks_usec()
		var dt := now - last
		last = now
		total += dt
		worst = maxi(worst, dt)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_record(label, total, worst, calls, n)
	_gs.set("reduce_motion", false)


func _measure_field(sid: String) -> void:
	_stage.call("open_season_field", sid, false)
	await _wait(1.5)
	_badge.visible = false
	var total := 0
	var worst := 0
	var calls := 0.0
	var n := 0
	var last := Time.get_ticks_usec()
	var start := last
	while Time.get_ticks_usec() - start < int(SEC * 1000000.0):
		_badge.visible = false
		await process_frame
		n += 1
		var now := Time.get_ticks_usec()
		var dt := now - last
		last = now
		total += dt
		worst = maxi(worst, dt)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_record("field %s" % sid, total, worst, calls, n)


func _record(label: String, total: int, worst: int, calls: float, n: int) -> void:
	var avg := total / 1000.0 / maxi(1, n)
	print("BENCH %-24s avg %6.3f ms  worst %6.2f ms  draw calls %5.1f  frames %d" % [label, avg, worst / 1000.0, calls / maxi(1, n), n])
	if not _results.has(label):
		_results[label] = []
	(_results[label] as Array).append([avg, worst / 1000.0, calls / maxi(1, n)])


func _summary() -> void:
	print("BENCH --- median of 3 ---")
	var base := 0.0
	for label in _results:
		var rows: Array = _results[label]
		var avgs: Array = rows.map(func(r: Array) -> float: return float(r[0]))
		var worsts: Array = rows.map(func(r: Array) -> float: return float(r[1]))
		var calls: Array = rows.map(func(r: Array) -> float: return float(r[2]))
		avgs.sort()
		worsts.sort()
		calls.sort()
		var med := float(avgs[avgs.size() / 2])
		if label == "no wreath":
			base = med
		var delta := "" if base <= 0.0 or not label.begins_with("wreath") and not label.contains("loop") \
				else "  Δ %+.3f ms vs no wreath" % (med - base)
		print("BENCH %-24s avg %6.3f ms (%5.1f FPS)  worst %6.2f ms  draw calls %5.1f%s" % [
			label, med, 1000.0 / med, float(worsts[worsts.size() / 2]), float(calls[calls.size() / 2]), delta])


func _finish() -> void:
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)
