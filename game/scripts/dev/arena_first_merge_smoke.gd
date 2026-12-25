extends SceneTree

## Build 21 (10h T2 / T7 / T10) — prva runda u Areni s PRAVIM Muncherom (Nibbs). Stari guide_smoke ga
## je gasio (`_pest = null`), pa bug „Muncher jede za vrijeme lekcije Merge" nije bio uhvaćen.
##   1. prije prvog spoja: vrata 8 (dvije gomile po 4) — sipanje radi s 8 sjemenki;
##   2. Nibbs spava u rupi ≥ 5 s poslije sipanja i ništa ne pojede, nema oblačića o njemu;
##   3. prvi spoj ga probudi; oblačić „Nibbs is awake — …" (ime Nibbs, ne Muncher), pa lov;
##   4. poslije prvog spoja vrata 50; igrač koji je već spajao: sipanje ga budi odmah (kao prije);
##   5. vodič (lekcije): poslije spoja prvo „Grow" (arena_tiers), tek onda „Nibbs!" (arena_muncher).
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_first_merge_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DEBUG_GD := "res://scripts/autoload/game_state_debug.gd"
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _failed := false
var _gs: Node
var _had_flags := false
var _flags_backup := ""
## Guide / GuideHub preko load(): ime klase bi vuklo PopupButton → SceneRouter prije autoloada.
var _guide: GDScript
var _hub: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_first_merge_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _finish() -> void:
	_guide.set("force_enabled", -1)
	paused = false
	var dbg = load(DEBUG_GD)
	if _had_flags:
		var f := FileAccess.open(dbg.DEV_FLAGS_PATH, FileAccess.WRITE)
		f.store_string(_flags_backup)
		f.close()
	elif FileAccess.file_exists(dbg.DEV_FLAGS_PATH):
		DirAccess.remove_absolute(dbg.DEV_FLAGS_PATH)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("arena_first_merge_smoke FAILED")
		quit(1)
		return
	print("arena_first_merge_smoke OK")
	quit(0)


func _load_arena() -> Node:
	change_scene_to_file(ARENA)
	await _frames(12)
	var arena := current_scene
	var pest: Node = arena.get_node("RootVBox/Playfield/MuncherPest")
	# Stanje, ne vrijeme (#115): rig nastaje kad je Muncher atlas gotov (WorkerThreadPool) — na
	# opterećenom laptopu duže od 120 frejmova. Veliki rok, i jasna greška ako ne dođe.
	if not await SmokeWait.until(func() -> bool: return pest.call("get_rig") != null, 60.0):
		_fail("Nibbs rig never appeared (Muncher atlas not ready after 60 s)")
	return arena


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	_guide = load("res://scripts/ui/guide/guide.gd")
	_hub = load("res://scripts/ui/guide/guide_hub.gd")
	var dbg = load(DEBUG_GD)
	_had_flags = FileAccess.file_exists(dbg.DEV_FLAGS_PATH)
	_flags_backup = FileAccess.get_file_as_string(dbg.DEV_FLAGS_PATH) if _had_flags else ""
	# Razvojna vreća („Test seeds") bi dolila 10 po tipu — ovdje treba prava prva runda (8).
	dbg.set_test_bag_enabled(false)
	var tut: Object = _gs.get("tutorial")
	_gs.set("tutorial_complete", true)
	tut.set("merged", false)
	tut.set("arena_pest_shown", false)
	_gs.set("seed_bag", {"clover": 4, "daisy": 4})

	# 1 · Vrata 8 prije prvog spoja.
	if int(_gs.call("arena_gate_min")) != 8 or not bool(_gs.call("arena_gate_open")):
		_fail("first round gate should be 8 and open with 4 + 4 seeds")
	var arena := await _load_arena()
	var pest: Node = arena.get_node("RootVBox/Playfield/MuncherPest")
	arena.call("_on_bag_clicked")
	await _frames(4)
	var chips: Array = arena.get("_chips")
	if chips.size() != 8:
		_fail("pour should put 8 seeds on the field, got %d" % chips.size())

	# 2 · Nibbs spava dok igrač uči spajanje.
	await _wait(5.0)
	chips = arena.get("_chips")
	if bool(pest.call("is_active")) or str(pest.call("get_clip")) != "m_sleep_nest":
		_fail("Nibbs must sleep before the first merge (active %s, clip %s)" % [
			pest.call("is_active"), pest.call("get_clip")])
	if chips.size() != 8:
		_fail("nothing may be eaten before the first merge (%d / 8 left)" % chips.size())
	var cue: Object = arena.get("_cue")
	if str(cue.call("get_text")).contains("Nibbs") or str(cue.call("get_text")).contains("Muncher"):
		_fail("no Nibbs bubble before he wakes")
	if bool(tut.get("arena_pest_shown")):
		_fail("the Nibbs message must wait for his first wake")

	# 3 · Prvi spoj ga probudi.
	var a: Control = null
	var b: Control = null
	for c in chips:
		if str(c.get("type_id")) == "clover":
			if a == null:
				a = c
			elif b == null:
				b = c
	a.call("set_center", b.call("get_center") + Vector2(6, 0))
	arena.call("_on_chip_released", a)
	await _frames(3)
	if not bool(_gs.call("has_first_merge")):
		_fail("dropping a clover on a clover should be the first merge")
	if not bool(pest.call("is_active")):
		_fail("the first merge should wake Nibbs")
	var txt := str(cue.call("get_text"))
	if not txt.contains("Nibbs") or txt.contains("Muncher"):
		_fail("wake bubble should name Nibbs, got '%s'" % txt)
	if not bool(tut.get("arena_pest_shown")):
		_fail("the Nibbs message is shown once — flag should be set")
	# Stanje, ne vrijeme (#115): buđenje (kašnjenje + m_awake 1,4 s) pa lov — čekaj klip lova/jela, ne 2,2 s.
	await SmokeWait.until(func() -> bool:
		var c := str(pest.call("get_clip"))
		return c.begins_with("m_hunt_") or c.begins_with("m_eat_"), 8.0)
	var clip := str(pest.call("get_clip"))
	if not (clip.begins_with("m_hunt_") or clip.begins_with("m_eat_")):
		_fail("after waking Nibbs should hunt, got %s" % clip)

	# 5 · Vodič: „Grow" prije „Nibbs!" (pest je budan, spoj urađen).
	_guide.set("force_enabled", 1)
	tut.call("guide_reset")
	_hub.call("_arena", null, arena)
	var o: Variant = _guide.get("active")
	if o == null or str(o.get("id")) != "arena_tiers":
		_fail("after the first merge the next lesson is Grow (arena_tiers), got %s" % (str(o.get("id")) if o else "none"))
	if bool(_gs.call("guide_should_show", "arena_merge")):
		_fail("arena_merge should count as done once the player merged")
	if o != null:
		o.call("skip")
	await _frames(3)
	_hub.call("_arena", null, arena)
	o = _guide.get("active")
	if o == null or str(o.get("id")) != "arena_muncher":
		_fail("Nibbs lesson should follow Grow, got %s" % (str(o.get("id")) if o else "none"))
	if o != null:
		o.call("skip")
	await _frames(3)
	_guide.set("force_enabled", -1)
	paused = false

	# 4 · Poslije prvog spoja: vrata 50; sipanje budi Nibbsa odmah.
	if int(_gs.call("arena_gate_min")) != 50:
		_fail("after the first merge the gate is 50")
	_gs.set("seed_bag", {"clover": 30, "daisy": 24})
	arena = await _load_arena()
	pest = arena.get_node("RootVBox/Playfield/MuncherPest")
	arena.call("_on_bag_clicked")
	await _frames(3)
	if not bool(pest.call("is_active")):
		_fail("for a player who has merged, pouring wakes Nibbs as before")
	_finish()
