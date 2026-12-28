extends SceneTree

## Audit b24 krug 3 — posao koji niko ne vidi (headless):
##  #152 StageHint (prsten oko Play): skriven iz scene → ne vrti _process; vidljiv (bez Reduce
##       motion) → vrti; ponovo skriven → staje.
##  #153 Settings preko huba: dok ulazi (slide), ispod sve radi; kad je potpuno otvoren, braća ispod
##       stoje (process DISABLED) — probni čvor u RootVBoxu ne broji frejmove, njegov tween ne napreduje;
##       close() odmah vrati stanje (prije izlaznog slidea), pa nastave sa ISTE faze (tween nije
##       preskočio vrijeme pod ekranom). Reduce motion ulaz (fade) isto.
##  #211 Sound preko pauze u runu (krug 5): pozadina staze (ambijent se crta svaki frejm) i meni pauze
##       ispod neprozirnog ekrana stoje; fizika (Player, svijet runa) se ne dira; close() vrati sve, run
##       ostaje na pauzi s otvorenim menijem, a ambijent nastavi sa iste faze.
## Slike (piksel po piksel isto dok je Settings gore): hidden_work_probe.gd (treba renderer).
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const STATE_PAUSED := 2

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
	await _sound_over_run()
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


func _sound_over_run() -> void:
	_gs.set("reduce_motion", false)
	_gs.call("begin_campaign_run")
	if change_scene_to_file(RUN_SCENE) != OK:
		_fail("run: scene did not load")
		return
	var loaded: bool = await _until(func() -> bool:
		return current_scene != null and current_scene.scene_file_path == RUN_SCENE and current_scene.is_node_ready(), 8.0)
	if not loaded:
		_fail("run: scene not ready")
		return
	var run := current_scene
	var player := run.get("player") as Node
	for conn in player.get_signal_connection_list("hit_obstacle"):
		player.disconnect("hit_obstacle", conn["callable"])
	await _wait(1.2)
	var bg := run.get_node("Background") as CanvasItem
	var ticker := _Ticker.new()
	ticker.name = "BgTicker"
	bg.add_child(ticker)
	var tw := ticker.create_tween().set_loops()
	tw.tween_method(ticker.set_tw, 0.0, 1.0, 10.0)
	run.call("_on_pause_pressed")
	await _settle(4)
	if int(run.get("_state")) != STATE_PAUSED:
		_fail("run: pause did not pause (state %d)" % int(run.get("_state")))
	var pause_menu := run.get("pause_overlay") as Node
	var bg_mode := bg.process_mode
	var menu_mode := pause_menu.process_mode
	run.call("open_sound_settings")
	await _settle(1)
	var screen := run.get("_sound_screen") as Control
	if screen == null:
		_fail("run: Sound settings did not open")
		ticker.queue_free()
		return
	var covered_ok: bool = await _until(func() -> bool: return int(screen.call("covered_count")) >= 1, 4.0)
	if not covered_ok:
		_fail("#211: fully open Sound settings does not pause the paused run below")
	if bg.can_process() or ticker.can_process():
		_fail("#211: run background below Sound settings still processes")
	if pause_menu.can_process():
		_fail("#211: pause menu below Sound settings still processes")
	# Fizika se ne dira: DISABLED bi izvadio Area2D iz fizike, povratak bi ponovo okinuo preklapanja.
	if not player.can_process() or player.process_mode != Node.PROCESS_MODE_INHERIT:
		_fail("#211: Player (physics) was paused under Sound settings")
	for n in get_nodes_in_group("pickup"):
		if (n as Node).is_inside_tree() and not (n as Node).can_process():
			_fail("#211: pickup %s (physics) was paused under Sound settings" % (n as Node).name)
			break
	var t0 := ticker.ticks
	var e0 := tw.get_total_elapsed_time()
	await _wait(0.5)
	if ticker.ticks != t0:
		_fail("#211: run background ran %d frames under Sound settings" % (ticker.ticks - t0))
	if absf(tw.get_total_elapsed_time() - e0) > 0.0001:
		_fail("#211: tween on the run background advanced %.3f s under Sound settings" % (tw.get_total_elapsed_time() - e0))
	screen.call("close")
	var d0 := get_root().get_process_delta_time()
	if int(screen.call("covered_count")) != 0 or bg.process_mode != bg_mode or pause_menu.process_mode != menu_mode:
		_fail("#211: close() did not restore the run before the slide-out")
	var ds: Array[float] = []
	for _i in 3:
		await process_frame
		ds.append(get_root().get_process_delta_time())
	var jump := tw.get_total_elapsed_time() - e0
	var lo := ds[0] + ds[1]
	if jump < lo - 0.005 or jump > lo + d0 + 0.005:
		_fail("#211: run background did not resume from the same phase (jump %.3f s, expected %.3f–%.3f s)" % [jump, lo, lo + d0])
	# Run Sound ekran oslobodi kad se zatvori — weakref, ne hvatati oslobođen objekat u lambdi.
	var screen_ref: WeakRef = weakref(screen)
	var closed_ok: bool = await _until(func() -> bool:
		var sc := screen_ref.get_ref() as Control
		return sc == null or not sc.visible, 4.0)
	if not closed_ok:
		_fail("#211: Sound settings did not close")
	if int(run.get("_state")) != STATE_PAUSED or not bool(pause_menu.call("is_open")):
		_fail("#211: after Sound settings the run must stay paused with the menu open (state %d)" % int(run.get("_state")))
	tw.kill()
	ticker.queue_free()
	await _settle(2)
	print("settings_cover_smoke run: Sound over pause covered, physics untouched, same phase after close (jump %.3f s)" % jump)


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
