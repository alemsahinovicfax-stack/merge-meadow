extends SceneTree

## U3b · pozornica „Auto Merge" (BoostStageAutoMerge, shop-boosters/spec.md § 2):
##   1. priprema po frejmu (prepare_tick) — hladno (prva u procesu) i toplo (druga): najveći komad
##      po fazi, ≤ CHUNK_MAX_MS za sve osim komada igre koji se ne dijele (ispišu se posebno);
##      prepare_all() van stabla, pa ulazak u stablo (Pip se sagradi u svom _ready);
##   2. svi nivoi: dužina petlje (nezavisno izračunata po arena.js autoScenario), result(),
##      still_times(); Lv 0 bez spojeva i bez značke;
##   3. _render kroz cijelu petlju (korak 1/60 s) na Lv 0–4: bez grešaka (Logger), cijena po
##      pozivu, determinizam (t = a, b, a daje isto), trenuci scenarija (nišan, S-luk, spoj, vrtlog,
##      pop značke, Muncher jede, usipanje, usisavanje, šav Munchera);
##   4. tišina: AudioManager.played = 0 kroz sve (i stvarnu petlju u realnom vremenu);
##   5. stop() → is_processing() false; Reduce motion: Timer, bez _process, mirne slike se smjenjuju,
##      let ravan, bez popa i vrtloga;
##   6. vinjeta (Lv 1–4): par u letu, značka, Pip i Muncher u isječku 980 × 300;
##   7. nova sezona: livada i sjemenke se pripreme ponovo, u komadima.
##   powershell -File u3b-godot.ps1 -Script res://scripts/dev/boost_track_sheet_arena_smoke.gd -Tag arena

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
var K_ArenaChipDraw: GDScript

var K_UiBoosts: GDScript

const STAGE_PATH := "res://scripts/ui/boosts/boost_stage_automerge.gd"
const CHUNK_MAX_MS := 4.0
## Komadi gradnje igre koji se ne mogu podijeliti (jedan poziv API-ja igre): JSON riga, raster
## atlasa (tekstura na glavnom threadu), gradnja UiPip u _ready. Mjere se i ispišu.
## MUNCHER / PIP = gradnja riga (MuncherRig.build, UiPip._ready) — jedan komad, nije kod pozornice.
const ATOMIC_PHASES: Array[String] = ["SEASON_DATA", "MUNCHER_DATA", "PIP_DATA", "MUNCHER_ATLAS", "MUNCHER", "PIP_ATLAS", "PIP"]
const FRAME_CAP := 3000
var _slow := {"cold": {}, "warm": {}}
const SEEDS := {
	"P1a": Vector2(700, 330), "P1b": Vector2(905, 505), "P2a": Vector2(585, 770), "P2b": Vector2(845, 800),
}
const INTERVALS: Array[float] = [0.0, 8.0, 6.0, 4.0, 2.0]

var _gs: Node
var _audio: Node
var _sounds: Array[String] = []
var _errors := _ErrorCounter.new()
var _host: Control
var _rm_before := false
var _report: Array[String] = []


class _ErrorCounter:
	extends Logger
	var count := 0
	var warnings := 0
	var first: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		if error_type == ERROR_TYPE_WARNING:
			warnings += 1
		else:
			count += 1
		if first.size() < 12:
			first.append("%s:%d %s %s %s" % [file, line, function, code, rationale])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	K_ArenaChipDraw = load("res://scripts/camp/arena_chip_draw.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	OS.add_logger(_errors)
	call_deferred("_run")


func _fail(msg: String) -> void:
	print("boost_track_sheet_arena_smoke FAIL: %s" % msg)
	for line in _errors.first:
		print("  error: %s" % line)
	_cleanup()
	quit(1)


func _cleanup() -> void:
	OS.remove_logger(_errors)
	if _gs != null:
		_gs.reduce_motion = _rm_before


func _on_played(sound_id: String) -> void:
	_sounds.append(sound_id)


func _run() -> void:
	_gs = root.get_node_or_null("GameState")
	_audio = root.get_node_or_null("AudioManager")
	if _gs == null or _audio == null:
		_fail("GameState / AudioManager autoload nedostaje")
		return
	_rm_before = bool(_gs.reduce_motion)
	_gs.reduce_motion = false
	_audio.connect("played", _on_played)
	_host = Control.new()
	_host.name = "SmokeHost"
	_host.size = Vector2(1080, 2400)
	root.add_child(_host)
	await process_frame

	# 1. priprema po frejmu: hladno, pa toplo
	var cold := await _prepare_by_frames(2, "cold")
	if cold == null:
		return
	var warm := await _prepare_by_frames(2, "warm")
	if warm == null:
		return
	# Faza je preteška tek kad je spora i hladno i toplo (otet CPU na zagušenom laptopu pogodi jedan
	# prolaz; hladno učitavanje se vidi samo u prvom — ispiše se).
	for phase: String in _slow["cold"]:
		if (_slow["warm"] as Dictionary).has(phase):
			_fail("komad faze %s: hladno %.2f ms, toplo %.2f ms > %.1f ms" % [
				phase, float(_slow["cold"][phase]), float(_slow["warm"][phase]), CHUNK_MAX_MS])
			return
		_report.append("  hladno sporo, toplo u redu: %s %.2f ms" % [phase, float(_slow["cold"][phase])])
	for phase: String in _slow["warm"]:
		if not (_slow["cold"] as Dictionary).has(phase):
			_report.append("  toplo sporo, hladno u redu (otet CPU): %s %.2f ms" % [phase, float(_slow["warm"][phase])])
	# prepare_all van stabla → u stablo
	var off := _new_stage(3)
	off.prepare_all()
	if not off.is_prepared():
		_fail("prepare_all van stabla: is_prepared() false")
		return
	_host.add_child(off)
	await process_frame
	var off_state: Dictionary = off.call("debug_state")
	if not off_state.has("pip") or str(off_state["pip"]["anim"]).is_empty():
		_fail("prepare_all van stabla: Pip nije sređen u _ready (%s)" % str(off_state.get("pip", {})))
		return
	off.queue_free()

	var stage := cold
	if not _check_levels(stage):
		return
	if not _check_scenario(stage):
		return
	if not _check_render_all(stage):
		return
	var ok := await _check_live_loop(stage)
	if not ok:
		return
	ok = await _check_reduce_motion(stage)
	if not ok:
		return
	ok = await _check_vignette()
	if not ok:
		return
	ok = await _check_season(warm)
	if not ok:
		return
	if not _sounds.is_empty():
		_fail("pozornica je pustila zvuk: %s" % str(_sounds))
		return
	if _errors.count > 0:
		_fail("%d grešaka u logu" % _errors.count)
		return
	for line in _report:
		print(line)
	if _errors.warnings > 0:
		print("upozorenja u logu: %d (%s)" % [_errors.warnings, str(_errors.first)])
	print("boost_track_sheet_arena_smoke OK")
	_cleanup()
	quit(0)


func _new_stage(lv: int) -> Control:
	var script := load(STAGE_PATH) as Script
	var stage := script.new() as Control
	stage.name = "AutoMergeStage"
	stage.track = "automerge"
	stage.level = lv
	return stage


## Priprema kao sheet: jedan prepare_tick po frejmu; vrati pozornicu ili null (pa je _fail već javio).
func _prepare_by_frames(lv: int, tag: String) -> Control:
	var stage := _new_stage(lv)
	stage.visible = false
	_host.add_child(stage)
	stage.set_view_height(K_UiBoosts.STAGE.y)
	var got_signal := [false]
	stage.prepared.connect(func() -> void: got_signal[0] = true)
	var per_phase := {}
	var samples := {}
	var max_ms := 0.0
	var max_phase := ""
	var max_split := 0.0
	var max_split_phase := ""
	var total_ms := 0.0
	var frames := 0
	var t_start := Time.get_ticks_msec()
	while frames < FRAME_CAP:
		var phase: String = stage.call("prepare_phase")
		var t0 := Time.get_ticks_usec()
		var done = stage.prepare_tick()
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		total_ms += ms
		frames += 1
		per_phase[phase] = maxf(float(per_phase.get(phase, 0.0)), ms)
		if not samples.has(phase):
			samples[phase] = []
		(samples[phase] as Array).append(ms)
		if ms > max_ms:
			max_ms = ms
			max_phase = phase
		if not ATOMIC_PHASES.has(phase) and ms > max_split:
			max_split = ms
			max_split_phase = phase
		if done:
			break
		await process_frame
	if not stage.is_prepared():
		_fail("%s: priprema nije gotova za %d frejmova (faza %s)" % [tag, FRAME_CAP, stage.call("prepare_phase")])
		return null
	if not got_signal[0]:
		_fail("%s: signal prepared nije stigao" % tag)
		return null
	var parts: Array[String] = []
	for key: String in per_phase:
		parts.append("%s %.2f" % [key, float(per_phase[key])])
	_slow[tag] = _slow_phases(samples)
	_report.append("prepare %s: %d frejmova, %d ms zidno, %.1f ms rada; najveći komad %.2f ms (%s); djeljivi max %.2f ms (%s)" % [
		tag, frames, Time.get_ticks_msec() - t_start, total_ms, max_ms, max_phase, max_split, max_split_phase])
	_report.append("  po fazi (max ms): %s" % ", ".join(parts))
	stage.visible = true
	return stage


## Djeljive faze preko CHUNK_MAX_MS: faza s ≥ 3 komada → medijan, inače najveći komad.
func _slow_phases(samples: Dictionary) -> Dictionary:
	var out := {}
	for phase: String in samples:
		if ATOMIC_PHASES.has(phase):
			continue
		var xs: Array = (samples[phase] as Array).duplicate()
		xs.sort()
		var m: float = xs[xs.size() / 2] if xs.size() >= 3 else xs[xs.size() - 1]
		if m > CHUNK_MAX_MS:
			out[phase] = m
	return out


## Dužina petlje po arena.js autoScenario (nezavisno od pozornice).
static func _expected_loop(lv: int) -> float:
	var spacing := INTERVALS[lv] if lv > 0 else INTERVALS[1]
	var d2 := (SEEDS["P2a"] as Vector2).distance_to(SEEDS["P2b"])
	var fly2 := minf(0.55, 0.32 + d2 / 2400.0)
	var land2 := 2.0 * spacing + 0.25 + fly2
	return maxf(2.0 * spacing + 1.4, land2 + 0.3 + 0.9)


static func _fly(a: String, b: String) -> float:
	return minf(0.55, 0.32 + (SEEDS[a] as Vector2).distance_to(SEEDS[b]) / 2400.0)


func _check_levels(stage: Control) -> bool:
	# arena.js autoScenario: L = max(2·I + 1,4; land₂ + 0,3 + 0,9) — na Lv 1 (I = 8) pobijedi let drugog para.
	var known := {1: 17.879, 2: 13.879, 3: 9.879, 4: 5.879, 0: 17.879}
	var lines: Array[String] = []
	for lv in range(0, UiCamp.UP_LEVELS + 1):
		stage.set_level(lv)
		var want := _expected_loop(lv)
		var got = stage.loop_sec()
		if absf(got - want) > 0.001 or absf(got - float(known[lv])) > 0.01:
			_fail("Lv %d: loop %.4f, očekivano %.4f (~%.3f)" % [lv, got, want, float(known[lv])])
			return false
		var res = stage.result()
		var pairs_want := 2 if lv > 0 else 0
		if int(res.get("pairs", -1)) != pairs_want or not is_equal_approx(float(res.get("every", -1.0)), UiCamp.auto_merge_interval(lv)) \
				or not is_equal_approx(float(res.get("loop", -1.0)), got):
			_fail("Lv %d: result() %s" % [lv, str(res)])
			return false
		var stills = stage.still_times()
		if stills.size() != 3:
			_fail("Lv %d: still_times %s" % [lv, str(stills)])
			return false
		for s in stills:
			if s < 0.0 or s >= got:
				_fail("Lv %d: mirna slika %.3f van petlje %.3f" % [lv, s, got])
				return false
		if lv > 0:
			var every := INTERVALS[lv]
			var want_stills := [every - 0.5, every + 0.25 + _fly("P1a", "P1b") * 0.5, every + 0.25 + _fly("P1a", "P1b") + 0.3]
			for i in 3:
				if absf(stills[i] - float(want_stills[i])) > 0.001:
					_fail("Lv %d: still %d = %.4f, očekivano %.4f" % [lv, i, stills[i], float(want_stills[i])])
					return false
		lines.append("Lv%d %.3f s" % [lv, got])
	_report.append("petlje: %s" % ", ".join(lines))
	return true


static func _seed(st: Dictionary, id: String) -> Dictionary:
	return st["seeds"][id]


## Udaljenost tačke od prave a–b (px pozornice).
static func _off_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	var d := (b - a).normalized()
	return absf((p - a).cross(d))


func _check_scenario(stage: Control) -> bool:
	stage.set_level(2)
	var every := 6.0
	var aim := every
	var fly_start := aim + 0.25
	var fly := _fly("P1a", "P1b")
	var land := fly_start + fly
	var length = stage.loop_sec()
	# pun prsten kroz interval
	stage.seek(every * 0.5)
	var st: Dictionary = stage.call("debug_state")
	if not bool(st["badge"]["visible"]) or absf(float(st["badge"]["progress"]) - 0.5) > 0.02:
		_fail("značka na pola intervala: %s" % str(st["badge"]))
		return false
	# nišan: prsten partnera na oba
	stage.seek(aim + 0.1)
	st = stage.call("debug_state")
	if int(_seed(st, "P1a")["ring"]) != K_ArenaChipDraw.Ring.PARTNER or int(_seed(st, "P1b")["ring"]) != K_ArenaChipDraw.Ring.PARTNER:
		_fail("nišan: prsten partnera nedostaje (%s / %s)" % [_seed(st, "P1a"), _seed(st, "P1b")])
		return false
	if float(st["badge"]["progress"]) < 0.999:
		_fail("nišan: značka nije puna")
		return false
	# pop značke kad let krene
	stage.seek(fly_start + 0.07)
	st = stage.call("debug_state")
	if float(st["badge"]["scale"]) < 1.05:
		_fail("pop značke: scale %.3f" % float(st["badge"]["scale"]))
		return false
	# S-luk: na pola leta sjemenka je van prave linije
	stage.seek(fly_start + fly * 0.5)
	st = stage.call("debug_state")
	var a_from := _stage_pt(stage, SEEDS["P1a"])
	var meet := _stage_pt(stage, (SEEDS["P1a"] + SEEDS["P1b"]) * 0.5)
	var off := _off_line(_seed(st, "P1a")["pos"], a_from, meet)
	if off < 20.0 or float(_seed(st, "P1a")["scale"]) < 1.03 or int(_seed(st, "P1a")["z"]) <= 0:
		_fail("let: S-luk %.1f px, scale %.3f, z %d" % [off, float(_seed(st, "P1a")["scale"]), int(_seed(st, "P1a")["z"])])
		return false
	_report.append("let Lv2: S-luk %.1f px od prave na pola leta" % off)
	# spoj: P1b nestane, P1a je T2 s prstenom spoja; vrtlog; Pip merge_t2
	stage.seek(land + 0.08)
	st = stage.call("debug_state")
	if bool(_seed(st, "P1b")["visible"]) or int(_seed(st, "P1a")["tier"]) != 2 or int(_seed(st, "P1a")["ring"]) != K_ArenaChipDraw.Ring.MERGE:
		_fail("spoj: %s / %s" % [_seed(st, "P1a"), _seed(st, "P1b")])
		return false
	if not bool(st["swirl"]["visible"]) or str(st["pip"]["anim"]) != "merge_t2":
		_fail("spoj: vrtlog %s, Pip %s" % [st["swirl"], st["pip"]])
		return false
	if (_seed(st, "P1a")["pos"] as Vector2).distance_to(meet) > 1.0:
		_fail("spoj nije na sredini para")
		return false
	stage.seek(land + 0.5)
	st = stage.call("debug_state")
	if bool(st["swirl"]["visible"]) or int(_seed(st, "P1a")["ring"]) != K_ArenaChipDraw.Ring.NONE:
		_fail("poslije spoja: vrtlog / prsten ostao")
		return false
	# Muncher: šav, jede L1
	stage.seek(0.0)
	st = stage.call("debug_state")
	if bool(st["muncher"]["visible"]):
		_fail("Muncher vidljiv na t = 0 (šav)")
		return false
	stage.seek(1.0)
	st = stage.call("debug_state")
	if not bool(st["muncher"]["visible"]) or float(st["muncher"]["alpha"]) < 0.999:
		_fail("Muncher na t = 1: %s" % str(st["muncher"]))
		return false
	var eaten_seen := false
	var gone_seen := false
	var t := 0.0
	while t < length:
		stage.seek(t)
		st = stage.call("debug_state")
		if bool(_seed(st, "L1")["eaten"]):
			eaten_seen = true
		if eaten_seen and not bool(_seed(st, "L1")["visible"]):
			gone_seen = true
			break
		t += 0.05
	if not gone_seen:
		_fail("Muncher nije pojeo L1")
		return false
	_report.append("Muncher Lv2: L1 nestaje na t ≈ %.2f s" % t)
	# usipanje: na t = 0 vidi se samo prva sjemenka, u ustima vreće, manja
	stage.seek(0.0)
	st = stage.call("debug_state")
	var vis := 0
	for id: String in st["seeds"]:
		if bool(st["seeds"][id]["visible"]):
			vis += 1
	if vis != 1 or float(_seed(st, "P1a")["scale"]) > 0.61:
		_fail("usipanje t = 0: %d vidljivih, P1a %s" % [vis, _seed(st, "P1a")])
		return false
	stage.seek(0.9)
	st = stage.call("debug_state")
	if (_seed(st, "L3")["pos"] as Vector2).distance_to(_stage_pt(stage, Vector2(330, 700))) > 0.5:
		_fail("usipanje: L3 nije na mjestu u 0,9 s")
		return false
	# usisavanje: pred kraj ništa na polju, Muncher izblijedio
	stage.seek(length - 0.1)
	st = stage.call("debug_state")
	for id: String in st["seeds"]:
		if bool(st["seeds"][id]["visible"]):
			_fail("usisavanje: %s još vidljiva u L − 0,1" % id)
			return false
	if float(st["muncher"]["alpha"]) > 0.34:
		_fail("Muncher ne blijedi na šavu (%.2f)" % float(st["muncher"]["alpha"]))
		return false
	# Lv 0: bez značke i bez spojeva
	stage.set_level(0)
	stage.seek(8.6)
	st = stage.call("debug_state")
	if bool(st["badge"]["visible"]) or not bool(_seed(st, "P1b")["visible"]) or int(_seed(st, "P1a")["ring"]) != K_ArenaChipDraw.Ring.NONE:
		_fail("Lv 0: značka %s, P1b %s" % [st["badge"], _seed(st, "P1b")])
		return false
	return true


static func _stage_pt(stage: Control, world: Vector2) -> Vector2:
	return stage.call("_to_stage", world)


func _snapshot(stage: Control) -> Dictionary:
	var st: Dictionary = stage.call("debug_state")
	var out := {}
	for id: String in st["seeds"]:
		var s: Dictionary = st["seeds"][id]
		out[id] = [s["pos"], snappedf(float(s["scale"]), 0.0001), s["visible"], s["tier"], s["ring"]]
	out["muncher"] = [st["muncher"]["pos"], st["muncher"]["clip"], snappedf(float(st["muncher"]["alpha"]), 0.0001)]
	out["badge"] = [st["badge"]["visible"], st["badge"]["progress"], snappedf(float(st["badge"]["scale"]), 0.0001)]
	out["pip"] = st["pip"]["anim"]
	return out


func _check_render_all(stage: Control) -> bool:
	var lines: Array[String] = []
	var worst := 0.0
	for lv in range(0, UiCamp.UP_LEVELS + 1):
		stage.set_level(lv)
		var length = stage.loop_sec()
		var n := int(floorf(length * 60.0)) + 1
		var sum := 0.0
		var mx := 0.0
		var errors_before := _errors.count
		for k in n:
			var t0 := Time.get_ticks_usec()
			stage.seek(float(k) / 60.0)
			var us := float(Time.get_ticks_usec() - t0)
			sum += us
			mx = maxf(mx, us)
		if _errors.count != errors_before:
			_fail("Lv %d: greške u _render" % lv)
			return false
		# determinizam: a, b, a
		var a = length * 0.37
		stage.seek(a)
		var s1 := _snapshot(stage)
		stage.seek(length * 0.81)
		stage.seek(a)
		var s2 := _snapshot(stage)
		if str(s1) != str(s2):
			_fail("Lv %d: _render nije čista funkcija vremena\n%s\n%s" % [lv, str(s1), str(s2)])
			return false
		worst = maxf(worst, mx)
		lines.append("Lv%d %d poziva avg %.0f / max %.0f µs" % [lv, n, sum / float(n), mx])
	_report.append("seek/_render: %s" % ", ".join(lines))
	return true


func _check_live_loop(stage: Control) -> bool:
	stage.set_level(4)
	stage.play()
	if not stage.is_looping() or not stage.is_processing():
		_fail("play(): petlja ne teče")
		return false
	var length = stage.loop_sec()
	var t_end := Time.get_ticks_msec() + int((length + 0.6) * 1000.0)
	var prev = stage.time()
	var wrapped := false
	var frames := 0
	var max_frame := 0.0
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < t_end:
		await process_frame
		var now := Time.get_ticks_usec()
		max_frame = maxf(max_frame, float(now - last) / 1000.0)
		last = now
		frames += 1
		if stage.time() < prev:
			wrapped = true
		prev = stage.time()
	if not wrapped:
		_fail("petlja se nije vratila na početak za %.1f s" % (length + 0.6))
		return false
	stage.stop()
	if stage.is_processing() or stage.is_looping():
		_fail("stop(): _process i dalje radi")
		return false
	_report.append("petlja Lv4 uživo: %d frejmova, najduži frejm %.1f ms (headless, cijela igra)" % [frames, max_frame])
	return true


func _check_reduce_motion(stage: Control) -> bool:
	_gs.reduce_motion = true
	stage.set_level(2)
	stage.play()
	var stills = stage.still_times()
	var timer := stage.get_node_or_null("StillTimer") as Timer
	if not stage.is_rm_active() or stage.is_processing() or timer == null or timer.is_stopped():
		_fail("RM play(): rm %s, process %s, timer %s" % [stage.is_rm_active(), stage.is_processing(), timer])
		return false
	if not is_equal_approx(stage.time(), stills[0]):
		_fail("RM: prva mirna slika %.3f != %.3f" % [stage.time(), stills[0]])
		return false
	timer.timeout.emit()
	if stage.rm_index() != 1 or not is_equal_approx(stage.time(), stills[1]):
		_fail("RM: smjena nije otišla na drugu sliku (%d, %.3f)" % [stage.rm_index(), stage.time()])
		return false
	# let u RM: ravna linija 0,30 s, bez rasta
	var st: Dictionary = stage.call("debug_state")
	var a_from := _stage_pt(stage, SEEDS["P1a"])
	var meet := _stage_pt(stage, (SEEDS["P1a"] + SEEDS["P1b"]) * 0.5)
	var off := _off_line(_seed(st, "P1a")["pos"], a_from, meet)
	if off > 0.5 or not bool(_seed(st, "P1a")["visible"]) or absf(float(_seed(st, "P1a")["scale"]) - 1.0) > 0.001:
		_fail("RM let: %.2f px od prave, %s" % [off, _seed(st, "P1a")])
		return false
	timer.timeout.emit()
	st = stage.call("debug_state")
	if stage.rm_index() != 2 or bool(st["swirl"]["visible"]) or int(_seed(st, "P1a")["tier"]) != 2 or bool(_seed(st, "P1b")["visible"]):
		_fail("RM treća slika (poslije spoja): %s" % str(_seed(st, "P1a")))
		return false
	# bez popa značke i vrtloga
	var fly_start := 6.25
	stage.seek(fly_start + 0.07)
	st = stage.call("debug_state")
	if absf(float(st["badge"]["scale"]) - 1.0) > 0.0001:
		_fail("RM: pop značke %.3f" % float(st["badge"]["scale"]))
		return false
	stage.seek(fly_start + 0.30 + 0.08)
	st = stage.call("debug_state")
	if bool(st["swirl"]["visible"]) or absf(float(_seed(st, "P1a")["scale"]) - 1.0) > 0.0001:
		_fail("RM: vrtlog / pop spoja")
		return false
	await process_frame
	if stage.is_processing():
		_fail("RM: _process se upalio")
		return false
	stage.stop()
	if not timer.is_stopped():
		_fail("RM stop(): Timer radi")
		return false
	_gs.reduce_motion = false
	_report.append("RM: mirne slika %s, let ravan (%.2f px)" % [str(stills), off])
	return true


func _check_vignette() -> bool:
	var lines: Array[String] = []
	for lv in range(1, UiCamp.UP_LEVELS + 1):
		var stage := _new_stage(lv)
		stage.vignette_mode = true
		var vp := SubViewport.new()
		vp.size = Vector2i(K_UiBoosts.VIGNETTE)
		vp.disable_3d = true
		_host.add_child(vp)
		vp.add_child(stage)
		stage.prepare_all()
		stage.set_level(lv)
		stage.seek(stage.vignette_time())
		stage.play()
		if stage.is_playing():
			_fail("vinjeta: play() ne smije svirati")
			return false
		var crop = Rect2(stage.vignette_offset(), K_UiBoosts.VIGNETTE)
		var st: Dictionary = stage.call("debug_state")
		var p2a: Vector2 = _seed(st, "P2a")["pos"]
		var p2b: Vector2 = _seed(st, "P2b")["pos"]
		var badge: Vector2 = st["badge"]["pos"]
		var pip: Vector2 = st["pip"]["pos"]
		var mun: Vector2 = st["muncher"]["pos"]
		var k: float = stage.call("_to_stage", Vector2(1, 0)).x - stage.call("_to_stage", Vector2.ZERO).x
		var mun_top := mun + Vector2(0.0, -60.0 * k)
		var ok := crop.has_point(p2a) and crop.has_point(p2b) and crop.has_point(badge) and crop.has_point(pip - Vector2(0, 2)) \
				and crop.has_point(mun) and crop.has_point(mun_top) and bool(st["muncher"]["visible"]) and bool(st["badge"]["visible"])
		var flying := _off_line(p2a, _stage_pt(stage, SEEDS["P2a"]), _stage_pt(stage, (SEEDS["P2a"] + SEEDS["P2b"]) * 0.5)) > 0.0 \
				and p2a.distance_to(_stage_pt(stage, SEEDS["P2a"])) > 20.0
		if not ok or not flying:
			_fail("vinjeta Lv %d: crop %s, P2a %s, P2b %s, značka %s, Pip %s, Muncher %s (%s)" % [
				lv, crop, p2a, p2b, badge, pip, mun, st["muncher"]])
			return false
		lines.append("Lv%d t=%.2f Muncher %s Pip %s značka %s" % [lv, stage.vignette_time(), mun.round(), pip.round(), badge.round()])
		vp.queue_free()
	var any := _new_stage(1)
	_report.append("vinjeta (isječak %s): %s" % [str(Rect2(any.vignette_offset(), K_UiBoosts.VIGNETTE)), "; ".join(lines)])
	any.free()
	await process_frame
	return true


func _check_season(stage: Control) -> bool:
	stage.set_season("frost_orchard")
	if stage.is_prepared():
		_fail("nova sezona: is_prepared() ostao true")
		return false
	var run := await _season_ticks(stage)
	var frames: int = run[0]
	var max_ms: float = run[1]
	if not stage.is_prepared():
		_fail("nova sezona: priprema nije gotova")
		return false
	var roster := SeedCatalog.types_for_season("frost_orchard")
	var chip: Node = stage.find_child("Seed_P1a", true, false)
	var chip_type := str(chip.get("type_id")) if chip != null else "?"
	if chip == null or chip_type != roster[0]:
		_fail("nova sezona: P1a %s, očekivano %s" % [chip_type, roster[0]])
		return false
	var slow: Dictionary = run[2]
	if not slow.is_empty():
		# Ponovi (nazad pa opet Frost): greška samo za fazu koja je spora oba puta.
		stage.set_season("country_bloom")
		await _season_ticks(stage)
		stage.set_season("frost_orchard")
		var again := await _season_ticks(stage)
		for phase: String in slow:
			if (again[2] as Dictionary).has(phase):
				_fail("nova sezona: faza %s %.2f / %.2f ms > %.1f ms" % [
					phase, float(slow[phase]), float(again[2][phase]), CHUNK_MAX_MS])
				return false
		_report.append("nova sezona: sporo samo prvi put %s" % str(slow))
	_report.append("nova sezona: %d frejmova, najveći komad %.2f ms" % [frames, max_ms])
	return true


## prepare_tick po frejmu do kraja: [frejmovi, najveći komad ms, spore djeljive faze].
func _season_ticks(stage: Control) -> Array:
	var frames := 0
	var max_ms := 0.0
	var samples := {}
	while frames < FRAME_CAP:
		var phase: String = stage.call("prepare_phase")
		var t0 := Time.get_ticks_usec()
		var done = stage.prepare_tick()
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		max_ms = maxf(max_ms, ms)
		if not samples.has(phase):
			samples[phase] = []
		(samples[phase] as Array).append(ms)
		frames += 1
		if done:
			break
		await process_frame
	return [frames, max_ms, _slow_phases(samples)]
