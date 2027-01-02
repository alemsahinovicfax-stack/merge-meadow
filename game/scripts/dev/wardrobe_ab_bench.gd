extends SceneTree

## Ormar A/B (redizajn 2027-01, garderoba-plan § 5): isti koraci na starom (c698f77) i novom Ormaru,
## samo kroz javni API koji imaju oba (main_menu._open_wardrobe / _close_wardrobe, select_slot, pick,
## grid_scroll). Mjeri trajanje poziva i frejmova (CPU: headless; GPU: prozor van ekrana):
##   open  — poziv + prva 3 frejma;   idle — 3 s otvoren (prosjek, p95, max);
##   scroll — 60 frejmova, mreža +12 px po frejmu;   slot — promjena kategorije;
##   tap — pick (novi: obuci odmah; stari: samo izbor);   close — poziv + frejmovi zatvaranja.
## Ispis: „WAB <korak> <ms…>" po ponavljanju i „WAB_SUM" na kraju.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/wardrobe_ab_bench.gd
## Bez statičkih tipova za klase koje vide GameState (-s skripta, greske-katalog #250).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const REPS := 4
const PIPS: Array[String] = ["pip_blossom", "pip_sky", "pip_frost", "pip_lantern", "pip_acorn", "pip_honey"]

var _gs: Node
var _home: Node
var _stage: Node
var _w: Node
var _sum: Dictionary = {}
var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frame_ms() -> float:
	var t := Time.get_ticks_usec()
	await process_frame
	return float(Time.get_ticks_usec() - t) / 1000.0


func _frames_ms(n: int) -> Array[float]:
	var out: Array[float] = []
	for _i in n:
		out.append(await _frame_ms())
	return out


func _stats(a: Array[float]) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += v
	return {"avg": total / maxf(1.0, s.size()), "p95": s[int(0.95 * (s.size() - 1))] if not s.is_empty() else 0.0,
		"max": s[-1] if not s.is_empty() else 0.0}


func _add(key: String, v: float) -> void:
	if not _sum.has(key):
		_sum[key] = []
	(_sum[key] as Array).append(v)


func _run() -> void:
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	var cos: Object = _gs.get("cosmetics")
	var owned := {"meadow_sunset": true, "meadow_lavender": true, "journal_gold": true, "trail_windmill": true}
	for id in PIPS:
		owned[id] = true
	cos.set("owned", owned)
	cos.set("equipped", {})
	cos.set("wardrobe_seen", 99)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		print("WAB hub load failed")
		quit(1)
		return
	for _i in 14:
		await process_frame
	var hub := get_nodes_in_group("meta_hub")[0]
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	for _i in 10:
		await process_frame
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _home.get_node("%SeasonStage")
	_stage.call("open_season_field")
	await create_timer(2.0).timeout
	_w = _home.get("wardrobe_sheet")
	print("WAB field idle: %s" % JSON.stringify(_stats(await _frames_ms(120))))
	for rep in REPS:
		await _one(rep)
	var out := {}
	for k in _sum:
		var a: Array[float] = []
		a.assign(_sum[k])
		out[k] = _stats(a)
	print("WAB_SUM " + JSON.stringify(out))
	_stage.call("close_season_field", false)
	await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _one(rep: int) -> void:
	var t := Time.get_ticks_usec()
	_home.call("_open_wardrobe")
	var call_ms := float(Time.get_ticks_usec() - t) / 1000.0
	var first := await _frames_ms(3)
	_add("open_call", call_ms)
	_add("open_f1", first[0])
	_add("open_f2", first[1])
	print("WAB %d open call %.2f · frames %s" % [rep, call_ms, str(first)])
	await create_timer(0.5).timeout
	var idle := await _frames_ms(180)
	var st := _stats(idle)
	_add("idle_avg", st.avg)
	_add("idle_p95", st.p95)
	print("WAB %d idle %s" % [rep, JSON.stringify(st)])
	var grid := _w.call("grid_scroll") as ScrollContainer
	var scroll: Array[float] = []
	for i in 60:
		grid.scroll_vertical += 12
		scroll.append(await _frame_ms())
	st = _stats(scroll)
	_add("scroll_avg", st.avg)
	_add("scroll_p95", st.p95)
	print("WAB %d scroll %s (to %d)" % [rep, JSON.stringify(st), grid.scroll_vertical])
	grid.scroll_vertical = 0
	t = Time.get_ticks_usec()
	_w.call("select_slot", "meadow_bg")
	call_ms = float(Time.get_ticks_usec() - t) / 1000.0
	var f := await _frames_ms(2)
	_add("slot_call", call_ms)
	_add("slot_f1", f[0])
	print("WAB %d slot call %.2f · frames %s" % [rep, call_ms, str(f)])
	_w.call("select_slot", "pip_skin")
	await _frames_ms(4)
	var pick_id: String = PIPS[rep % PIPS.size()]
	t = Time.get_ticks_usec()
	_w.call("pick", "pip_skin", pick_id)
	call_ms = float(Time.get_ticks_usec() - t) / 1000.0
	f = await _frames_ms(3)
	_add("tap_call", call_ms)
	_add("tap_f1", f[0])
	print("WAB %d tap %s call %.2f · frames %s" % [rep, pick_id, call_ms, str(f)])
	await create_timer(0.4).timeout
	t = Time.get_ticks_usec()
	_home.call("_close_wardrobe", true)
	call_ms = float(Time.get_ticks_usec() - t) / 1000.0
	var closing := await _frames_ms(24)
	st = _stats(closing)
	_add("close_call", call_ms)
	_add("close_max", st.max)
	print("WAB %d close call %.2f · frames %s" % [rep, call_ms, JSON.stringify(st)])
	await create_timer(1.2).timeout
