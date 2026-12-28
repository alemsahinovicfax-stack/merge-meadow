extends SceneTree

## Audit b24 krug 3 — posao koji niko ne vidi (headless):
##  #152 StageHint (prsten oko Play): skriven iz scene → ne vrti _process; vidljiv (bez Reduce
##       motion) → vrti; ponovo skriven → staje.
##  #153 Settings preko huba: dok ulazi (slide), ispod sve radi; kad je potpuno otvoren, braća ispod
##       stoje (process DISABLED) — probni čvor u RootVBoxu ne broji frejmove, njegov tween ne napreduje;
##       close() odmah vrati stanje (prije izlaznog slidea), pa nastave sa ISTE faze (tween nije
##       preskočio vrijeme pod ekranom). Reduce motion ulaz (fade) isto.
## Slike (piksel po piksel isto dok je Settings gore): hidden_work_probe.gd (treba renderer).
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _failed: bool = false
var _backup := ""
var _gs: Node
var _rm_before := false


class _Ticker:
	extends Node
	var ticks := 0
	var tw_value := 0.0

	func _process(_delta: float) -> void:
		ticks += 1

	func set_tw(v: float) -> void:
		tw_value = v


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("settings_cover_smoke: " + msg)


func _settle(frames: int = 6) -> void:
	for _i in frames:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


## Čeka uslov (pravo vrijeme, ne broj frejmova — pod punim CPU-om frejm traje i 100+ ms, #115).
func _until(cond: Callable, max_sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not bool(cond.call()):
		if Time.get_ticks_msec() - t0 > int(max_sec * 1000.0):
			return false
		await process_frame
	return true


func _run() -> void:
	_gs = get_root().get_node_or_null("GameState")
	_rm_before = bool(_gs.get("reduce_motion"))
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	var err := change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	if err != OK:
		_fail("hub load failed")
		await _finish()
		return
	await _settle(14)
	var hub := get_nodes_in_group("meta_hub")[0] as Control
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _settle(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home := host.get_node("Page_%d" % MetaHubPages.MAIN) as Control
	await _stage_hint(home)
	# Prvo Reduce motion pa pun ulaz: u igri se RM mijenja samo dok je Settings otvoren, pa RM ulaz
	# (fade na mjestu) nikad ne dolazi poslije punog izlaza (slide ostavi ekran na y 1920).
	await _settings_cover(hub, true)
	await _settings_cover(hub, false)
	await _finish()


func _stage_hint(home: Control) -> void:
	var hint := home.get_node_or_null("%StageHint") as Control
	if hint == null:
		_fail("StageHint missing on Home")
		return
	hint.visible = false
	await _settle(2)
	if hint.is_processing():
		_fail("#152: hidden StageHint still runs _process")
	hint.visible = true
	await _settle(2)
	if not hint.is_processing():
		_fail("#152: visible StageHint (Reduce motion off) does not animate")
	hint.visible = false
	await _settle(2)
	if hint.is_processing():
		_fail("#152: StageHint keeps running after it is hidden again")


func _settings_cover(hub: Control, rm: bool) -> void:
	var tag := "RM" if rm else "full"
	_gs.set("reduce_motion", rm)
	var below := hub.get_node("RootVBox") as Control
	var ticker := _Ticker.new()
	ticker.name = "CoverTicker"
	below.add_child(ticker)
	var tw := ticker.create_tween().set_loops()
	tw.tween_method(ticker.set_tw, 0.0, 1.0, 10.0)
	await _settle(4)
	var mode_before := below.process_mode
	hub.call("_on_settings_pressed")
	await _settle(1)
	var settings := hub.get("_settings") as Control
	if settings == null or not settings.has_method("covered_count"):
		_fail("%s: settings screen missing covered_count" % tag)
		ticker.queue_free()
		return
	# Dok ekran još ulazi (slide / fade), hub se vidi i mora raditi. Sa sporim frejmovima RM fade
	# (0,12 s) zna završiti već u prvom frejmu — tada nema šta provjeriti.
	var entering := settings.position.y != 0.0 or settings.modulate.a < 1.0
	if entering and (int(settings.call("covered_count")) != 0 or not ticker.can_process()):
		_fail("%s: hub paused while Settings is still sliding in" % tag)
	var covered_ok: bool = await _until(func() -> bool: return int(settings.call("covered_count")) >= 1, 4.0)
	if not covered_ok:
		_fail("%s: fully open Settings does not pause the hub below" % tag)
	if ticker.can_process():
		_fail("%s: RootVBox below fully open Settings still processes" % tag)
	var t0 := ticker.ticks
	var e0 := tw.get_total_elapsed_time()
	# Pola sekunde pod ekranom (SceneTree timer ne stoji): ništa ispod ne smije napredovati.
	await _wait(0.5)
	if ticker.ticks != t0:
		_fail("%s: _process below Settings ran %d frames" % [tag, ticker.ticks - t0])
	if absf(tw.get_total_elapsed_time() - e0) > 0.0001:
		_fail("%s: tween below Settings advanced %.3f s" % [tag, tw.get_total_elapsed_time() - e0])
	settings.call("close")
	# Faza poslije close(): coroutine se budi na signalu process_frame, PRIJE koraka tweenova tog
	# frejma — poslije 3 buđenja tween je dobio delte frejmova 1 i 2, plus (zavisno od redoslijeda u
	# frejmu u kojem je close() pozvan) delta tog frejma d0; delta frejma 3 još nije.
	var d0 := get_root().get_process_delta_time()
	var ds: Array[float] = []
	if int(settings.call("covered_count")) != 0 or below.process_mode != mode_before or not ticker.can_process():
		_fail("%s: close() did not restore the hub before the slide-out" % tag)
	for _i in 3:
		await process_frame
		ds.append(get_root().get_process_delta_time())
	if ticker.ticks <= t0:
		_fail("%s: _process below did not resume after close" % tag)
	# Ista faza: tween nastavlja od e0 — skok su samo delte poslije close(), bez 0,5 s pod ekranom.
	var jump := tw.get_total_elapsed_time() - e0
	var lo := ds[0] + ds[1]
	if jump < lo - 0.005 or jump > lo + d0 + 0.005:
		_fail("%s: tween did not resume from the same phase (jump %.3f s, expected %.3f–%.3f s)" % [tag, jump, lo, lo + d0])
	var closed_ok: bool = await _until(func() -> bool: return not settings.visible, 4.0)
	if not closed_ok:
		_fail("%s: Settings did not close" % tag)
	tw.kill()
	ticker.queue_free()
	await _settle(2)
	print("settings_cover_smoke %s: covered while open, same phase after close (jump %.3f s)" % [tag, jump])


func _finish() -> void:
	_gs.set("reduce_motion", _rm_before)
	await _settle(2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("settings_cover_smoke FAILED")
		quit(1)
		return
	print("settings_cover_smoke OK")
	quit(0)
