extends SceneTree

## Build 21 P8 (10e) — mjerenje berbe na Home polju: koliko košta tap i koliko kasni prelaz u siv izdanak
## kad igrač brzo tapka cijelo polje. Pravi hub, prava sezona (Country Bloom), sva mjesta izrasla.
##   Za 2 / 5 / 8 tapova u sekundi: tap (µs, prosjek / max), frejm za vrijeme i 1,5 s poslije (max, p95),
##   „siv poslije" = ms od tapa do trenutka kad cvijet na ekranu postane siv izdanak, novi komadi
##   rasipanja (čvorovi preko bazena), i jedan krug razložen po koracima (field_pick, play_pick,
##   show_harvest_from, _pip_visit, _stages_sig).
## Headless = samo CPU (nema GPU ni kompajliranja shadera). Rezultat → docs/06-production/build-21/P08-10e-berba.md.
## Pokretanje: godot --headless --path game -s res://scripts/dev/field_harvest_tap_bench.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const RATES: Array[float] = [2.0, 5.0, 8.0]

var _backup := ""
var _gs: Node
var _field: Control
var _hub: Node
var _frame_us: Array[int] = []
var _grey_ms: Array[int] = []
var _watch: Array = []  # [flower, tap_usec]
var _last_us: int = 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if _last_us > 0:
		_frame_us.append(now - _last_us)
	_last_us = now
	for i in range(_watch.size() - 1, -1, -1):
		var w: Array = _watch[i]
		var fl := w[0] as SeasonFieldFlower
		if not is_instance_valid(fl):
			_watch.remove_at(i)
			continue
		if fl.is_shown_grey():
			_grey_ms.append(int((now - int(w[1])) / 1000))
			_watch.remove_at(i)
	return false


func _flowers() -> Array:
	var out: Array = []
	for c in _field.get_children():
		if c is SeasonFieldFlower and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _regrow(harvest: Variant) -> int:
	harvest.note_run()
	harvest.note_run()
	_field.call("refresh_growth")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await _wait(0.2)
		var all_ready := true
		for f in _flowers():
			if not (f as SeasonFieldFlower).is_ready_to_pick():
				all_ready = false
		if all_ready:
			break
	await _wait(0.6)
	return _flowers().size()


static func _pct(a: Array[int], p: float) -> int:
	if a.is_empty():
		return 0
	var s := a.duplicate()
	s.sort()
	return int(s[clampi(int(ceil(p * s.size())) - 1, 0, s.size() - 1)])


func _round(rate: float, harvest: Variant) -> String:
	var n := await _regrow(harvest)
	var burst: Node = _hub.call("get_harvest_burst")
	var kids0 := burst.get_child_count() if burst != null else 0
	_frame_us.clear()
	_grey_ms.clear()
	_watch.clear()
	_last_us = 0
	var taps: Array[int] = []
	for f in _flowers():
		var fl := f as SeasonFieldFlower
		if not fl.is_ready_to_pick():
			continue
		var at := fl.get_global_rect().get_center()
		var t0 := Time.get_ticks_usec()
		_field.call("tap_at", at)
		taps.append(Time.get_ticks_usec() - t0)
		_watch.append([fl, t0])
		await _wait(1.0 / rate)
	await _wait(1.5)
	var kids1 := burst.get_child_count() if burst != null else 0
	var tap_avg := 0
	for t in taps:
		tap_avg += t
	tap_avg = tap_avg / maxi(1, taps.size())
	return "| %d/s | %d/%d | %d | %d | %.1f | %.1f | %d | %d | %d |" % [
		int(rate), taps.size(), n, tap_avg, (taps.max() if not taps.is_empty() else 0),
		float(_frame_us.max() if not _frame_us.is_empty() else 0) / 1000.0, float(_pct(_frame_us, 0.95)) / 1000.0,
		_pct(_grey_ms, 0.5), (_grey_ms.max() if not _grey_ms.is_empty() else -1), kids1 - kids0]


## Isti koraci kao SeasonField._tap_flower, svaki izmjeren posebno (5 tapova u sekundi).
func _breakdown(harvest: Variant) -> String:
	await _regrow(harvest)
	var sums := {"field_pick": 0, "play_pick": 0, "show_harvest_from": 0, "_pip_visit": 0, "_stages_sig": 0}
	var k := 0
	var season := str(_field.get("_open_season_id"))
	for f in _flowers():
		var fl := f as SeasonFieldFlower
		if not fl.is_ready_to_pick():
			continue
		var spot := int(fl.get_meta("spot_index", -1))
		var t := Time.get_ticks_usec()
		var got: Dictionary = _gs.call("field_pick", season, spot, fl.type_id)
		sums["field_pick"] += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		fl.play_pick()
		sums["play_pick"] += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		_field.call("_stages_sig", season)
		sums["_stages_sig"] += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		_hub.call("show_harvest_from", fl.get_global_rect().get_center(), int(got.get("coins", 0)),
			str(got.get("seed_type", "")), int(got.get("seeds", 0)))
		sums["show_harvest_from"] += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		_field.call("_pip_visit", fl)
		sums["_pip_visit"] += Time.get_ticks_usec() - t
		k += 1
		await _wait(0.2)
	await _wait(1.5)
	var parts: Array[String] = []
	for key in sums:
		parts.append("%s %d µs" % [key, int(sums[key]) / maxi(1, k)])
	return "po tapu (prosjek %d tapova): %s" % [k, " · ".join(parts)]


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", "country_bloom")
	var harvest = _gs.get("field_harvest")
	harvest.reset()
	harvest.seed_roll = func() -> float: return 0.0
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	grown.clear()
	var def: SeasonDef = _gs.call("get_season_def", "country_bloom")
	for t in def.seed_type_ids:
		grown[str(t)] = 1
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = current_scene
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var stage: Node = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.5)
	_field = stage.get_node("%SeasonField")
	print("field_harvest_tap_bench: | tempo | tapova | tap µs prosj. | tap µs max | frejm max ms | frejm p95 ms | siv poslije ms (med.) | siv max ms | novih komada |")
	print("field_harvest_tap_bench: |---|---|---|---|---|---|---|---|---|")
	for rate in RATES:
		print("field_harvest_tap_bench: " + await _round(rate, harvest))
	print("field_harvest_tap_bench: " + await _breakdown(harvest))
	CampSmokeUtil.restore_save(self, _backup)
	print("field_harvest_tap_bench done")
	quit(0)
