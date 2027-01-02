extends SceneTree

## Build 21 P8 (10e): brzo tapkanje cijelog Home polja — berba odmah i glatko.
##   · ~13 tapova za ~1,5 s: svaki ubrani cvijet je na ekranu siv izdanak kratko poslije tapa (naklon
##     0,22 s; ranije tek poslije latica, 0,8 s) i nijedan ne ostane šaren;
##   · latice idu preko sivog izdanka u svom sloju, u boji (sloj bez materijala, cvijet sa sivim);
##   · coini i sjeme: zbir tačan, svi komadi rasipanja stignu, bazen ne raste preko MAX_LIVE;
##   · Reduce motion: siv izdanak u istom frejmu, bez latica.
## Pokretanje: godot --headless --path game -s res://scripts/dev/field_harvest_fast_tap_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const DEBUG_GD := "res://scripts/autoload/game_state_debug.gd"
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## Naklon 0,22 s: medijan ≤ GREY_MEDIAN_MS; pojedinačno ≤ GREY_LIMIT_MS (rezerva za zastoj frejma pod
## opterećenjem paralelnih testova). Ranije je svaki bio ≥ 800 ms (siv tek poslije latica).
## Build 23 (d): granice važe za kašnjenje BEZ dva frejma čekanja — frejma u kojem je tap pao i
## frejma u kojem je cvijet posivio (oba zavise od brzine računara, ne od igre). Ako igra zamijeni
## crtež na kraju naklona, to je uvijek < 0,22 s, ma koliko frejm trajao; na 60 FPS je −33 ms.
## Pod opterećenjem (frejm 80–200 ms, katalog #95) test više ne pada, a stari bug (siv poslije
## latica, ≥ 800 ms) i spor naklon i dalje padaju. Pojedinačna granica (GREY_LIMIT_MS) ne broji ni
## jedan najduži frejm između tapa i sivog (zastoj: drugi programi, Gradle); medijan ga broji.
const GREY_MEDIAN_MS := 320
const GREY_LIMIT_MS := 650

var _backup := ""
var _failed := false
var _gs: Node
var _field: Control
var _hub: Node
## [flower, tap_msec, trajanje frejma tapa u ms (−1 do prvog _process), najduži frejm između u ms]
var _watch: Array = []
var _grey_ms: Array[int] = []
## Kašnjenje bez frejma tapa i frejma u kojem je cvijet posivio (medijan GREY_MEDIAN_MS).
var _grey_floor_ms: Array[int] = []
## Isto, bez i najdužeg frejma između (pojedinačno GREY_LIMIT_MS).
var _grey_stall_free_ms: Array[int] = []
var _stalls: Array[int] = []
var _puff_over_grey := 0
var _had_flags := false
var _flags_backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_harvest_fast_tap_smoke: %s" % msg)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _process(delta: float) -> bool:
	var now := Time.get_ticks_msec()
	var frame_ms := int(delta * 1000.0)
	for i in range(_watch.size() - 1, -1, -1):
		var w: Array = _watch[i]
		var fl := w[0] as SeasonFieldFlower
		if not is_instance_valid(fl):
			_watch.remove_at(i)
			continue
		# Prvi _process poslije tapa: `delta` je trajanje frejma u kojem je tap pao.
		var tap_frame := int(w[2])
		var first := tap_frame < 0
		if first:
			tap_frame = frame_ms
			w[2] = frame_ms
		elif not fl.is_shown_grey():
			w[3] = maxi(int(w[3]), frame_ms)
		if fl.is_shown_grey():
			# Posivio je negdje u prošlom frejmu; `delta` je trajanje tog frejma (ako je to isti
			# frejm kao tap, oduzima se jednom).
			var lag := now - int(w[1])
			var floor_ms := maxi(0, lag - tap_frame - (0 if first else frame_ms))
			_grey_ms.append(lag)
			_grey_floor_ms.append(floor_ms)
			_grey_stall_free_ms.append(maxi(0, floor_ms - int(w[3])))
			if int(w[3]) > 150:
				_stalls.append(int(w[3]))
			if fl.is_puff_showing():
				_puff_over_grey += 1
				var layer := fl.get_puff_layer()
				if layer.material != null or fl.material == null:
					_fail("petals must stay in colour over the grey sprout (layer %s, flower %s)" % [
						str(layer.material), str(fl.material)])
			_watch.remove_at(i)
	return false


func _flowers() -> Array:
	var out: Array = []
	for c in _field.get_children():
		if c is SeasonFieldFlower and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _finish() -> void:
	var dbg = load(DEBUG_GD)
	if _had_flags:
		var f := FileAccess.open(dbg.DEV_FLAGS_PATH, FileAccess.WRITE)
		f.store_string(_flags_backup)
		f.close()
	elif FileAccess.file_exists(dbg.DEV_FLAGS_PATH):
		DirAccess.remove_absolute(dbg.DEV_FLAGS_PATH)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_harvest_fast_tap_smoke FAILED")
		quit(1)
		return
	print("field_harvest_fast_tap_smoke OK")
	quit(0)


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	# Razvojna vreća („Test seeds") dolije korpu — zbir sjemena iz berbe mora biti čist.
	var dbg = load(DEBUG_GD)
	_had_flags = FileAccess.file_exists(dbg.DEV_FLAGS_PATH)
	_flags_backup = FileAccess.get_file_as_string(dbg.DEV_FLAGS_PATH) if _had_flags else ""
	dbg.set_test_bag_enabled(false)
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
	# Build 23 (d): hub i polje po stanju (pod punim CPU-om hub zna trajati 20+ s), ne 2,5 + 1,5 s.
	var home: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if home == null:
		_fail("hub did not load")
		_finish()
		return
	_hub = current_scene
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	_field = stage.get_node("%SeasonField")
	await _wait(1.5)
	await SmokeWait.until(func() -> bool:
		if not bool(_field.call("is_harvest_on")):
			return false
		return _flowers().filter(func(f: Node) -> bool: return (f as SeasonFieldFlower).is_ready_to_pick()).size() >= 10, 8.0)
	_field.call("_stop_wander")

	# 1 · brzo tapkanje cijelog polja.
	var coins0 := int(_gs.get("wallet_coins"))
	var seeds0 := int(_gs.call("sum_seed_bag_only"))
	var want_coins := 0
	var want_seeds := 0
	var tapped: Array = []
	for f in _flowers():
		var fl := f as SeasonFieldFlower
		if not fl.is_ready_to_pick():
			continue
		var spot := int(fl.get_meta("spot_index", -1))
		if bool(_gs.call("field_can_drop_seed", "country_bloom", spot)):
			want_seeds += 1
		want_coins += FieldHarvestDomain.coins_for_rarity(int(_gs.call("get_seed_rarity", fl.type_id)))
		_watch.append([fl, Time.get_ticks_msec(), -1, 0])
		if not bool(_field.call("tap_at", fl.get_global_rect().get_center())):
			_fail("tap missed spot %d" % spot)
		tapped.append(fl)
		await _wait(0.11)
	if tapped.size() < 10:
		_fail("the open field should have 10+ grown blooms, has %d" % tapped.size())
	await SmokeWait.until(func() -> bool:
		for f in tapped:
			if is_instance_valid(f) and not (f as SeasonFieldFlower).is_shown_grey():
				return false
		return _grey_ms.size() >= tapped.size(), SeasonFieldFlower.pick_duration() + 5.0)
	for f in tapped:
		var fl := f as SeasonFieldFlower
		if is_instance_valid(fl) and not fl.is_shown_grey():
			_fail("spot %d still shows a bloom after its pick" % int(fl.get_meta("spot_index", -1)))
	if _grey_ms.size() != tapped.size():
		_fail("only %d of %d picks turned grey" % [_grey_ms.size(), tapped.size()])
	var slow := _grey_stall_free_ms.filter(func(ms: int) -> bool: return ms > GREY_LIMIT_MS)
	if not slow.is_empty():
		_fail("grey sprout too late after the tap: %s ms without the frame waits (limit %d)" % [str(slow), GREY_LIMIT_MS])
	var sorted := _grey_floor_ms.duplicate()
	sorted.sort()
	if not sorted.is_empty() and int(sorted[sorted.size() / 2]) > GREY_MEDIAN_MS:
		_fail("grey sprout median %d ms after the tap without the frame waits (limit %d)" % [int(sorted[sorted.size() / 2]), GREY_MEDIAN_MS])
	if _puff_over_grey == 0:
		_fail("petals should still fly while the sprout is already grey")
	print("field_harvest_fast_tap_smoke: %d picks, grey after %s ms (without the frame waits %s ms)" % [
		tapped.size(), str(_grey_ms), str(_grey_floor_ms)])
	if not _stalls.is_empty():
		print("field_harvest_fast_tap_smoke: frame stalls between tap and grey: %s ms" % str(_stalls))
	# Komadi rasipanja: čeka da svi slete i zbir bude tačan (rok za spor računar).
	var burst: Node = _hub.call("get_harvest_burst")
	await SmokeWait.until(func() -> bool:
		return int(_gs.get("wallet_coins")) - coins0 == want_coins \
			and int(_gs.call("sum_seed_bag_only")) - seeds0 == want_seeds \
			and (burst == null or int(burst.call("active_pieces")) == 0), ScatterBurst.duration(ScatterBurst.MAX_PER_BURST) + 6.0)
	if int(_gs.get("wallet_coins")) - coins0 != want_coins:
		_fail("coins: +%d, want +%d" % [int(_gs.get("wallet_coins")) - coins0, want_coins])
	if int(_gs.call("sum_seed_bag_only")) - seeds0 != want_seeds:
		_fail("seeds: +%d, want +%d" % [int(_gs.call("sum_seed_bag_only")) - seeds0, want_seeds])
	if burst != null and int(burst.call("active_pieces")) != 0:
		_fail("scatter pieces still in the air: %d" % int(burst.call("active_pieces")))
	# Bazen je zagrijan pri otvaranju polja (MAX_LIVE) — brzo tapkanje ne pravi nove komade.
	if burst != null and burst.get_child_count() > ScatterBurst.MAX_LIVE:
		_fail("scatter pool grew past its budget: %d pieces" % burst.get_child_count())

	# 2 · Reduce motion: siv u istom frejmu, bez latica.
	harvest.note_run()
	harvest.note_run()
	_field.call("refresh_growth")
	await _wait(2.0)
	await SmokeWait.until(func() -> bool:
		return _flowers().any(func(f: Node) -> bool: return (f as SeasonFieldFlower).is_ready_to_pick()), 10.0)
	_gs.set("reduce_motion", true)
	var one: SeasonFieldFlower = null
	for f in _flowers():
		if (f as SeasonFieldFlower).is_ready_to_pick():
			one = f
			break
	if one == null:
		_fail("no ready bloom for the Reduce motion check")
	else:
		_field.call("tap_at", one.get_global_rect().get_center())
		if not one.is_shown_grey() or one.is_puff_showing():
			_fail("Reduce motion: grey sprout at once, no petals")
	_gs.set("reduce_motion", false)
	_finish()
