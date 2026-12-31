extends SceneTree

## U3b · pozornice staze (Magnet, Twin Seeds, Loot Boost — boost_stage_run.gd i podklase):
##  1. priprema u komadima (prepare_tick po frejmu): najteži komad < CHUNK_FAIL_USEC, plus prepare_all;
##  2. brojevi iz simulacije pravila skupljanja = tablica igre za Lv 0–4 (Magnet 4/5/6/7/14, Twin
##     2/4/6/8 parova od 25, Loot 12 → 15/18/21/24 i 4 → 5/6/7/8, ×1 … ×2);
##  3. _render kroz cijelu petlju na svakom nivou bez greške; cijena po frejmu;
##  4. TIHO: 0 zvukova (AudioManager.played) kroz seek po petlji i kroz pravu petlju (_process);
##  5. stop() → ne procesira; Reduce motion: Timer „StillTimer", _process isključen, smjena slika;
##  6. vinjeta (vignette_mode) i promjena sezone (ponovna priprema u komadima).
## Pravilo #108: skripte pozornica se učitavaju u _run (koriste GameState), čvorovi su `Control`.

const PATHS := {
	"magnet": "res://scripts/ui/boosts/boost_stage_magnet.gd",
	"twin": "res://scripts/ui/boosts/boost_stage_twin.gd",
	"loot": "res://scripts/ui/boosts/boost_stage_loot.gd",
}
const LEVELS := 5
const EXPECT_MAGNET: Array[int] = [4, 5, 6, 7, 14]
const EXPECT_PAIRS: Array[int] = [0, 2, 4, 6, 8]
const EXPECT_LOOT_COINS: Array[int] = [12, 15, 18, 21, 24]
const EXPECT_LOOT_SEEDS: Array[int] = [4, 5, 6, 7, 8]
const EXPECT_MULT: Array[float] = [1.0, 1.25, 1.5, 1.75, 2.0]
const EXPECT_STILLS := {
	"magnet": [2.27, 4.47, 6.0, 7.3],
	"loot": [2.0, 4.0, 7.6],
}
## Najteži komad pripreme (zadatak: ≤ ~2,5 ms cilj, pad iznad 4 ms).
const CHUNK_FAIL_USEC := 4000
## Hladna jednokratna učitavanja (JSON, prva tekstura / atlas, prvi izrez sadnice) — nedjeljiva.
## "pip" = gradnja riga u UiPip._ready (nije kod pozornice; arena smoke ga isto vodi kao fazu PIP).
const ATOMIC_JOBS: Array[String] = ["pick_json", "data", "kit", "art", "icons", "plants", "pip_atlas", "pip"]
const SEEK_FPS := 60.0
const PLAY_TIME_SCALE := 4.0
const OTHER_SEASON := "frost_orchard"

var _fails := 0
var _warns: Array[String] = []
var _backup := ""
var _gs: Node
var _audio: Node
var _sounds: Array[String] = []
var _host: Control
var _report: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


## Vrijeme (komad pripreme, _render) na zagušenom laptopu: prvi prolaz traka samo bilježi; ako je
## nešto preko praga, cijeli trak se ponovi na svježoj pozornici. Greška je samo mjera koja je
## spora u OBA prolaza (stvarno težak komad); spora samo jednom = hladno učitavanje ili otet CPU (WARN).
var _timing_soft := true
var _soft: Dictionary = {}


func _timing_fail(key: String, msg: String) -> void:
	if _timing_soft:
		_soft[key] = msg
		print("SLOW (prvi prolaz) ", msg)
	elif _soft.has(key):
		_fail("%s (i u prvom prolazu: %s)" % [msg, str(_soft[key])])
	else:
		_warns.append("drugi prolaz, prvi je bio u redu: " + msg)


func _fail(msg: String) -> void:
	_fails += 1
	push_error("boost_track_sheet_run_smoke: %s" % msg)
	print("FAIL ", msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("reduce_motion", false)
	_audio = root.get_node_or_null("AudioManager")
	if _audio != null and _audio.has_signal("played"):
		_audio.connect("played", func(id: String) -> void: _sounds.append(id))
	else:
		_fail("AudioManager.played missing — silence cannot be checked")
	_host = Control.new()
	_host.name = "RunSmokeHost"
	root.add_child(_host)
	# Pregled se otvara iz Shopa ili s Homea: Pip (UiPip, ~64 ms JSON) i kit sezona (UiSeasons,
	# ~42 ms) su tada već učitani. Hladni ostaju samo poslovi same pozornice (JSON pickupa, atlas).
	load("res://scripts/visual/ui_pip.gd").call("data")
	load("res://scripts/visual/ui_seasons.gd").call("data")
	await _frames(2)
	for track: String in ["magnet", "twin", "loot"]:
		_soft.clear()
		_timing_soft = true
		await _check_track(track)
		if not _soft.is_empty():
			_warns.append("%s: ponovljen zbog vremena u prvom prolazu (%s)" % [track, "; ".join(_soft.values())])
			_timing_soft = false
			await _check_track(track)
	_probe_audio()
	for line in _report:
		print(line)
	for w in _warns:
		print("WARN ", w)
	_gs.set("reduce_motion", false)
	Engine.time_scale = 1.0
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		print("boost_track_sheet_run_smoke FAILED (%d)" % _fails)
		quit(1)
		return
	print("boost_track_sheet_run_smoke OK")
	quit(0)


func _new_stage(track: String, vignette: bool) -> Control:
	var script := load(str(PATHS[track])) as Script
	if script == null:
		_fail("%s: script did not load" % track)
		return null
	var stage := script.new() as Control
	stage.set("track", track)
	stage.set("vignette_mode", vignette)
	stage.name = "Stage_%s%s" % [track, "_vig" if vignette else ""]
	_host.add_child(stage)
	return stage


## prepare_tick po frejmu (kao sheet / kartica); vraća najteži komad (µs).
## Mjera po poslu (posao = prvi u redu prije komada): posao s ≥ 3 komada → medijan (otet CPU na
## zagušenom laptopu pomjeri max, ne medijan); posao s 1–2 komada → max, greška tek ako je spor i u
## drugom prolazu (_timing_fail). Nedjeljiva hladna učitavanja (ATOMIC_JOBS) se samo ispisuju.
func _prepare_chunked(stage: Control, label: String) -> int:
	var worst := 0
	var steps := 0
	var per_job := {}
	var t_end := Time.get_ticks_msec() + 30000
	while true:
		var job := _next_job(stage)
		var t0 := Time.get_ticks_usec()
		var done := bool(stage.call("prepare_tick"))
		var dt := Time.get_ticks_usec() - t0
		worst = maxi(worst, dt)
		if not per_job.has(job):
			per_job[job] = []
		(per_job[job] as Array).append(dt)
		steps += 1
		if done:
			break
		if Time.get_ticks_msec() > t_end:
			_fail("%s: prepare did not finish in 30 s (%d steps)" % [label, steps])
			break
		await process_frame
	var heavy: Array[String] = []
	var atomic: Array[String] = []
	for job: String in per_job:
		var xs: Array = per_job[job]
		xs.sort()
		var m: int = xs[xs.size() / 2] if xs.size() >= 3 else xs[xs.size() - 1]
		if ATOMIC_JOBS.has(job.get_slice(":", 0)):
			if m > CHUNK_FAIL_USEC:
				atomic.append("%s %.1f" % [job, m / 1000.0])
			continue
		if m > CHUNK_FAIL_USEC:
			heavy.append(job)
			_timing_fail("%s|%s" % [label, job], "%s: job '%s' %s %.2f ms > %.1f ms (%d chunks)" % [
				label, job, "median" if xs.size() >= 3 else "chunk", m / 1000.0, CHUNK_FAIL_USEC / 1000.0, xs.size()])
	_report.append("%s: prepare %d chunks, worst %.2f ms (stage job '%s' %.2f ms)%s" % [
		label, steps, worst / 1000.0, str(stage.get("prep_max_job")), int(stage.get("prep_max_usec")) / 1000.0,
		"; cold loads > 4 ms: " + ", ".join(atomic) if not atomic.is_empty() else ""])
	return worst


## Posao koji je sljedeći u redu pozornice staze ("" kad je red prazan).
func _next_job(stage: Control) -> String:
	var jobs: Variant = stage.get("_jobs")
	if jobs is Array and not (jobs as Array).is_empty():
		return str(((jobs as Array)[0] as Array)[0])
	return "queue"


func _check_track(track: String) -> void:
	var stage := _new_stage(track, false)
	if stage == null:
		return
	var sent := [false]
	stage.connect("prepared", func() -> void: sent[0] = true)
	await _prepare_chunked(stage, track)
	if not bool(stage.call("is_prepared")) or not sent[0]:
		_fail("%s: not prepared / no `prepared` signal" % track)
		return
	if not bool(stage.call("rm_chip_bottom")):
		_fail("%s: Reduce motion chip should sit at the bottom (HUD is on top)" % track)
	_check_results(stage, track)
	var sounds0 := _sounds.size()
	_sweep(stage, track)
	if _sounds.size() != sounds0:
		_fail("%s: seek sweep played sounds %s" % [track, str(_sounds.slice(sounds0))])
	await _check_play(stage, track)
	await _check_rm(stage, track)
	await _check_vignette(track)
	await _check_season(stage, track)
	await _check_prepare_all(track)
	stage.queue_free()
	await _frames(1)


func _check_results(stage: Control, track: String) -> void:
	for lv in LEVELS:
		stage.call("set_level", lv)
		var r: Dictionary = stage.call("result")
		match track:
			"magnet":
				if int(r.get("coins", -1)) != EXPECT_MAGNET[lv]:
					_fail("magnet Lv %d: %s coins, want %d" % [lv, str(r.get("coins")), EXPECT_MAGNET[lv]])
			"twin":
				if int(r.get("pairs", -1)) != EXPECT_PAIRS[lv] or int(r.get("seeds", -1)) != 25:
					_fail("twin Lv %d: %s, want %d pairs in 25 seeds" % [lv, str(r), EXPECT_PAIRS[lv]])
				stage.call("seek", float(stage.call("loop_sec")))
				var want := "%d %s in 25 seeds" % [EXPECT_PAIRS[lv], "pair" if EXPECT_PAIRS[lv] == 1 else "pairs"]
				if str(stage.call("tally_text")) != want:
					_fail("twin Lv %d: tally '%s', want '%s'" % [lv, str(stage.call("tally_text")), want])
				var stills: Array = stage.call("still_times")
				var first := [-1, 6, 3, 2, 1][lv] as int
				var want_pair := 1.5 + first * 0.38 + 0.22 if first >= 0 else 3.0
				var want_stills := [1.6, want_pair, 1.5 + 12.0 * 0.38 + 0.15, 1.5 + 24.0 * 0.38 + 0.6]
				if not _same_floats(stills, want_stills):
					_fail("twin Lv %d: stills %s, want %s" % [lv, str(stills), str(want_stills)])
			"loot":
				var ok := int(r.get("coins_from", -1)) == 12 and int(r.get("coins", -1)) == EXPECT_LOOT_COINS[lv] \
					and int(r.get("seeds_from", -1)) == 4 and int(r.get("seeds", -1)) == EXPECT_LOOT_SEEDS[lv] \
					and is_equal_approx(float(r.get("mult", 0.0)), EXPECT_MULT[lv])
				if not ok:
					_fail("loot Lv %d: %s, want 12 → %d, 4 → %d, ×%s" % [lv, str(r), EXPECT_LOOT_COINS[lv], EXPECT_LOOT_SEEDS[lv], str(EXPECT_MULT[lv])])
		if EXPECT_STILLS.has(track) and not _same_floats(stage.call("still_times"), EXPECT_STILLS[track]):
			_fail("%s: stills %s" % [track, str(stage.call("still_times"))])
		# HUD na kraju petlje = skupljeno (prije kraja trke Loot / kraj petlje ostali).
		stage.call("seek", float(stage.call("loop_sec")))
		var hud: Vector2i = stage.call("hud_counts")
		var want_hud := Vector2i(-1, -1)
		match track:
			"magnet":
				want_hud.x = EXPECT_MAGNET[lv]
			"twin":
				want_hud = Vector2i(0, 25 + EXPECT_PAIRS[lv])
			"loot":
				want_hud = Vector2i(12, 4)
		if want_hud.x >= 0 and hud.x != want_hud.x or want_hud.y >= 0 and hud.y != want_hud.y:
			_fail("%s Lv %d: HUD %s at loop end, want %s" % [track, lv, str(hud), str(want_hud)])
	_report.append("%s: results Lv 0-4 OK" % track if _fails == 0 else "%s: results checked" % track)


func _same_floats(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if absf(float(a[i]) - float(b[i])) > 0.001:
			return false
	return true


## seek kroz cijelu petlju na svakom nivou (60 frejmova u sekundi): bez greške, mjeri _render.
## Mjera je p98 po pozivu (max se ispisuje): otet CPU daje rijetke skokove od 10–120 ms.
func _sweep(stage: Control, track: String) -> void:
	var worst := 0
	var sum := 0
	var n := 0
	var calls: Array[int] = []
	for lv in LEVELS:
		stage.call("set_level", lv)
		stage.call("reset_render_stats")
		var loop := float(stage.call("loop_sec"))
		var t := 0.0
		while t <= loop:
			var c0 := Time.get_ticks_usec()
			stage.call("seek", t)
			calls.append(Time.get_ticks_usec() - c0)
			t += 1.0 / SEEK_FPS
		worst = maxi(worst, int(stage.get("render_max_usec")))
		sum += int(stage.get("render_sum_usec"))
		n += int(stage.get("render_count"))
	calls.sort()
	var p98: int = calls[mini(calls.size() - 1, int(float(calls.size()) * 0.98))] if not calls.is_empty() else 0
	_report.append("%s: _render over all levels: avg %.3f ms, p98 seek %.3f ms, max %.3f ms (%d frames)" % [
		track, float(sum) / maxf(1.0, n) / 1000.0, p98 / 1000.0, worst / 1000.0, n])
	if p98 > 8000:
		_timing_fail(track + "|render", "%s: p98 seek %.2f ms" % [track, p98 / 1000.0])


## Prava petlja (_process, Engine.time_scale 4): tiho cijelu petlju; stop() gasi _process.
func _check_play(stage: Control, track: String) -> void:
	stage.call("set_level", 1)
	stage.call("reset_render_stats")
	var sounds0 := _sounds.size()
	Engine.time_scale = PLAY_TIME_SCALE
	stage.call("play")
	if not stage.is_processing() or not bool(stage.call("is_looping")):
		_fail("%s: play() did not start _process" % track)
	var loop := float(stage.call("loop_sec"))
	var wrapped := [false]
	var last := [0.0]
	var t_end := Time.get_ticks_msec() + int((loop / PLAY_TIME_SCALE + 6.0) * 1000.0)
	while Time.get_ticks_msec() < t_end:
		await process_frame
		var now := float(stage.call("time"))
		if now < last[0]:
			wrapped[0] = true
			break
		last[0] = now
	Engine.time_scale = 1.0
	if not wrapped[0]:
		_fail("%s: loop did not wrap (t %.2f of %.2f)" % [track, last[0], loop])
	if _sounds.size() != sounds0:
		_fail("%s: playing a loop made sounds %s" % [track, str(_sounds.slice(sounds0))])
	_report.append("%s: live loop _render avg %.3f ms, max %.3f ms (%d frames), sounds %d" % [
		track, float(int(stage.get("render_sum_usec"))) / maxf(1.0, int(stage.get("render_count"))) / 1000.0,
		int(stage.get("render_max_usec")) / 1000.0, int(stage.get("render_count")), _sounds.size() - sounds0])
	stage.call("stop")
	await _frames(2)
	if stage.is_processing() or bool(stage.call("is_playing")):
		_fail("%s: stop() left the stage processing" % track)


## Reduce motion: Timer „StillTimer" 2,4 s, _process isključen, smjena po still_times().
func _check_rm(stage: Control, track: String) -> void:
	_gs.set("reduce_motion", true)
	stage.call("set_level", 2)
	var sounds0 := _sounds.size()
	stage.call("play")
	var timer := stage.get_node_or_null("StillTimer") as Timer
	var stills: Array = stage.call("still_times")
	if timer == null or timer.is_stopped():
		_fail("%s: RM play() has no running StillTimer" % track)
	if stage.is_processing():
		_fail("%s: RM must not run _process" % track)
	if not bool(stage.call("is_rm_active")):
		_fail("%s: RM not active" % track)
	if absf(float(stage.call("time")) - float(stills[0])) > 0.001:
		_fail("%s: RM first still %.3f, want %.3f" % [track, float(stage.call("time")), float(stills[0])])
	if timer != null:
		Engine.time_scale = PLAY_TIME_SCALE
		var t_end := Time.get_ticks_msec() + 6000
		while int(stage.call("rm_index")) == 0 and Time.get_ticks_msec() < t_end:
			await process_frame
		Engine.time_scale = 1.0
		if int(stage.call("rm_index")) != 1 or absf(float(stage.call("time")) - float(stills[1])) > 0.001:
			_fail("%s: RM timer did not switch to still 1 (index %d, t %.3f)" % [track, int(stage.call("rm_index")), float(stage.call("time"))])
	for i in stills.size() + 1:
		stage.call("_on_rm_step")
	if stage.is_processing():
		_fail("%s: RM step turned _process on" % track)
	if _sounds.size() != sounds0:
		_fail("%s: RM made sounds %s" % [track, str(_sounds.slice(sounds0))])
	stage.call("stop")
	if timer != null and not timer.is_stopped():
		_fail("%s: stop() left the RM timer running" % track)
	_gs.set("reduce_motion", false)


## Vinjeta kartice: priprema u komadima, set_level, seek(vignette_time), isječak 980 × 300.
func _check_vignette(track: String) -> void:
	var stage := _new_stage(track, true)
	if stage == null:
		return
	await _prepare_chunked(stage, track + " vignette")
	stage.call("set_level", 1)
	var vt := float(stage.call("vignette_time"))
	stage.call("seek", vt)
	var off: Vector2 = stage.call("vignette_offset")
	if off.y < 0.0 or off.y > 580.0 or off.x < 0.0:
		_fail("%s: vignette offset %s outside the stage" % [track, str(off)])
	stage.call("play")
	if stage.is_processing():
		_fail("%s: a vignette stage must not loop" % track)
	match track:
		"magnet":
			if absf(vt - 2.26) > 0.001:
				_fail("magnet: card t %.3f, want 2.26" % vt)
		"loot":
			if absf(vt - 8.0) > 0.001:
				_fail("loot: card t %.3f, want 8.0" % vt)
		"twin":
			if vt < 1.5 or vt > 11.0:
				_fail("twin: card t %.3f" % vt)
	_report.append("%s: vignette t %.2f, offset %s" % [track, vt, str(off)])
	stage.queue_free()
	await _frames(1)


## Druga sezona: dijelovi staze i sjemenke se grade iznova u komadima; brojevi ostaju.
func _check_season(stage: Control, track: String) -> void:
	stage.call("set_level", 2)
	var before: Dictionary = stage.call("result")
	stage.call("set_season", OTHER_SEASON)
	if bool(stage.call("is_prepared")):
		_fail("%s: season change did not ask for a rebuild" % track)
	await _prepare_chunked(stage, track + " season")
	var after: Dictionary = stage.call("result")
	var same := true
	for k in before:
		if k == "mult":
			continue
		if int(before[k]) != int(after.get(k, -1)):
			same = false
	if not same:
		_fail("%s: result changed with the season: %s → %s" % [track, str(before), str(after)])
	var loop := float(stage.call("loop_sec"))
	var t := 0.0
	while t <= loop:
		stage.call("seek", t)
		t += 0.25
	stage.call("set_season", "country_bloom")
	await _prepare_chunked(stage, track + " season back")


func _check_prepare_all(track: String) -> void:
	var stage := _new_stage(track, false)
	if stage == null:
		return
	var t0 := Time.get_ticks_usec()
	stage.call("prepare_all")
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if not bool(stage.call("is_prepared")):
		_fail("%s: prepare_all left the stage unprepared" % track)
	_report.append("%s: prepare_all (warm caches) %.1f ms" % [track, ms])
	stage.queue_free()
	await _frames(1)


## Pozitivna kontrola: sonda zvuka radi (inače bi „0 zvukova" bilo prazno).
func _probe_audio() -> void:
	if _audio == null:
		return
	var n0 := _sounds.size()
	_audio.call("play", "coin")
	if _sounds.size() == n0:
		_warns.append("audio probe: AudioManager.play('coin') did not emit `played` here (dummy audio?) — silence check relies on the signal")
	else:
		_report.append("audio probe: `played` is live (%s)" % str(_sounds.slice(n0)))
