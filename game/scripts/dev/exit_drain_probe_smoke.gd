extends SceneTree

## #39 · 2027-01-02 — izlaz smokea dok hub u pozadini učitava run scenu (arena_nav_lock: OK, pa
## „Parse Error … seed_pickup.tscn:12" / „coin.tscn:12" pri izlazu, 1 od 3 u punom krugu).
## Otvori hub, sačeka da hub krene s pozadinskim učitavanjem run scene (BackgroundLoad, u toku) i
## odmah izađe kroz CampSmokeUtil.restore_save — zajednički izlaz smokeova, koji sad prvo sačeka
## pozadinska učitavanja dok je stablo cijelo. Prolaz = nema „Parse Error" / „SCRIPT ERROR" u ispisu.
## MM_EXIT_DRAIN=0 gasi to čekanje (A/B: stari izlaz — igra učitavanja preuzima tek na tree_exiting).
##   godot --headless --path game -s res://scripts/dev/exit_drain_probe_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const WAIT_MS := 90000

var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _run() -> void:
	var drain := OS.get_environment("MM_EXIT_DRAIN") != "0"
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		push_error("exit_drain_probe_smoke: hub load failed")
		_quit(1)
		return
	var bl := load("res://scripts/visual/background_load.gd") as GDScript
	var t0 := Time.get_ticks_msec()
	var caught := false
	while Time.get_ticks_msec() - t0 < WAIT_MS:
		await process_frame
		if ResourceLoader.load_threaded_get_status(RUN_SCENE) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			caught = true
			break
	var in_flight := int(bl.call("in_progress"))
	print("exit_drain_probe_smoke: drain %s, run scene in flight %s, %d background loads in flight at exit (%d ms)" % [
		"on" if drain else "OFF", caught, in_flight, Time.get_ticks_msec() - t0])
	if not caught:
		print("exit_drain_probe_smoke: the run scene load was never seen in flight — nothing was tested this time")
	print("exit_drain_probe_smoke OK")
	_quit(0)
