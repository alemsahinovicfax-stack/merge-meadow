extends SceneTree

## Build 24 · kozmetika paket 3 (slot Trail) — ukras pored staze u PRAVOM runu:
##   1. level run s opremljenim ukrasom: pojavi se u roku od 8 s skrola, uz desni rub
##      (okvir u x 918–1072 baze), stopa na tlu, bez Area2D / kolizije;
##   2. sloj: TrailDecor je poslije Background i prije World (ispod prepreka, pickupa, grma, Pipa);
##   3. pauza: ukras stoji (pozicija i sat pokreta), poslije nastavka ide dalje;
##   4. najviše jedan ukras na ekranu kroz cijeli run;
##   5. Endless: isto (ukras se pojavi, desno);
##   6. ništa opremljeno: TrailDecor ne crta ništa;
##   7. Trail v2 (sljedeci-build/trail-ukrasi-v2.md): 3 opšta + 2 sezonska uključena, run u Country
##      Bloom: vide se opšti i Scarecrow (nikad Iceberg iz Frost Orcharda), prva vreća je permutacija,
##      isti ukras nikad dvaput zaredom, razmak i „jedan na ekranu" isti kao prije.
## Pokretanje: godot --headless --path game -s res://scripts/dev/run_trail_decor_smoke.gd
## Save se vraća na kraju (CampSmokeUtil); pokreći s APPDATA na kopiji (memorija agenta).
## Bez statičkog tipa RunTrailDecor: -s skripta se kompajlira prije autoloada, a ukras čita GameState.

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const ITEM := "trail_windmill"
const APPEAR_SEC := 8.0
## CENTER_X (bez statičkog tipa, vidi gore).
const CENTER_X := 995.0

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_trail_decor_smoke: " + msg)


func _finish() -> void:
	Engine.time_scale = 1.0
	CampSmokeUtil.restore_save(self, _backup)
	if not _failed:
		print("run_trail_decor_smoke OK")
	quit(1 if _failed else 0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Trail v2: `ids` = uključeni ukrasi (prazno = ništa); ostali Trail ukrasi se ugase.
func _equip(item_id: String) -> void:
	_enable([] if item_id.is_empty() else [item_id])


func _enable(ids: Array) -> void:
	var cos: Object = _gs.get("cosmetics")
	var owned: Dictionary = cos.get("owned")
	cos.call("unequip", "trail")
	for iid in ids:
		owned[str(iid)] = true
		cos.call("set_trail_enabled", str(iid), true)


## Run bez kraja od sudara (smoke gleda ukras, ne igru).
func _start_run(endless: bool) -> Node:
	if endless:
		_gs.call("begin_endless_run")
	change_scene_to_file(RUN_SCENE)
	await _frames(30)
	var run := current_scene
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	return run


## Pusti run dok se ukras ne pojavi (ili istekne APPEAR_SEC vremena runa); vraća vrijeme runa.
func _until_decor(run: Node, decor) -> float:
	Engine.time_scale = 3.0
	var t0 := float(run.get("elapsed"))
	while int(decor.get("spawn_count")) == 0 and float(run.get("elapsed")) - t0 < APPEAR_SEC + 1.0:
		await process_frame
	Engine.time_scale = 1.0
	return float(run.get("elapsed")) - t0


func _check_frame(decor, label: String) -> void:
	var r: Rect2 = decor.call("decor_rect_base")
	if r.position.x < 918.0 or r.end.x > 1072.0:
		_fail("%s: frame x %.0f–%.0f must stay in 918–1072" % [label, r.position.x, r.end.x])
	if r.position.x < UiRun.lane_rect(2).end.x:
		_fail("%s: decor overlaps lane 2" % label)
	var sx: float = decor.get_viewport_rect().size.x / 1080.0
	if absf(decor.global_position.x - CENTER_X * sx) > 0.5:
		_fail("%s: decor x %.1f, expected %.1f" % [label, decor.global_position.x, CENTER_X * sx])
	for c in decor.find_children("*", "", true, false):
		if c is CollisionObject2D or c is CollisionShape2D:
			_fail("%s: decor must have no collision (%s)" % [label, c.name])


func _check_layer(run: Node, decor) -> void:
	var bg := run.get_node("Background") as CanvasItem
	var world := run.get_node("World") as Node2D
	if not (bg.get_index() < decor.get_index() and decor.get_index() < world.get_index()):
		_fail("TrailDecor must sit between Background and World (got %d / %d / %d)" % [
			bg.get_index(), decor.get_index(), world.get_index()])
	if decor.z_index > world.z_index or decor.z_index < bg.z_index:
		_fail("TrailDecor z %d must be between Background z %d and World z %d" % [decor.z_index, bg.z_index, world.z_index])
	for c in world.get_children():
		if c is CanvasItem and (c as CanvasItem).z_index < decor.z_index:
			_fail("world node %s (z %d) would draw under the decor" % [c.name, (c as CanvasItem).z_index])
	var player := run.get_node("Player") as CanvasItem
	if player.get_index() < decor.get_index():
		_fail("Pip must draw above the decor")


func _check_pause(run: Node, decor) -> void:
	# Ukras mora biti na ekranu da se vidi da stoji: pusti do sljedeće pojave ako je izašao.
	if not decor.call("is_on_screen"):
		var seen := int(decor.get("spawn_count"))
		Engine.time_scale = 3.0
		while int(decor.get("spawn_count")) == seen and float(run.get("elapsed")) < 80.0:
			await process_frame
		Engine.time_scale = 1.0
	await _frames(20)
	run.call("_on_pause_pressed")
	await _frames(3)
	var y0: float = decor.position.y
	var t0: float = decor.call("anim_time")
	await _frames(40)
	if absf(decor.position.y - y0) > 0.01 or absf(decor.call("anim_time") - t0) > 0.0001:
		_fail("pause must stop the decor (y %.1f → %.1f, clock %.3f → %.3f)" % [y0, decor.position.y, t0, decor.call("anim_time")])
	run.call("_on_keep_running")
	run.call("_resume_now")
	await _frames(20)
	if decor.position.y <= y0 + 0.01 and decor.call("is_active"):
		_fail("decor should move again after the pause")
	if decor.call("anim_time") <= t0:
		_fail("windmill blades should turn again after the pause")


func _check_one_on_screen(run: Node, decor) -> void:
	# Jedan čvor nosi najviše jedan ukras; ovdje se gleda da se sljedeći ne pojavi dok je prethodni vidljiv.
	Engine.time_scale = 4.0
	var t_end := float(run.get("elapsed")) + 24.0
	var seen := int(decor.get("spawn_count"))
	var was_on: bool = decor.call("is_on_screen")
	while float(run.get("elapsed")) < t_end and is_instance_valid(run) and int(run.get("_state")) == 0:
		await process_frame
		if int(decor.get("spawn_count")) != seen:
			if was_on and decor.call("decor_rect_base").position.y > -decor.call("decor_rect_base").size.y:
				_fail("a new decor appeared while the last one was on screen")
			seen = int(decor.get("spawn_count"))
		was_on = decor.call("is_on_screen")
	Engine.time_scale = 1.0
	if int(decor.get("spawn_count")) < 3:
		_fail("expected at least 3 decors in ~30 s of run, got %d" % int(decor.get("spawn_count")))


func _run() -> void:
	await _frames(2)
	_gs = get_root().get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("active_season_id", "country_bloom")

	# 1–4. Level run s vjetrenjačom.
	_equip(ITEM)
	var run := await _start_run(false)
	var decor: Node2D = run.get_node("TrailDecor")
	if decor == null or not decor.call("has_decor"):
		_fail("run should set up the equipped Trail decor")
		_finish()
		return
	_check_layer(run, decor)
	var sec := await _until_decor(run, decor)
	if int(decor.get("spawn_count")) == 0:
		_fail("decor should appear within %.0f s of run (none after %.1f s)" % [APPEAR_SEC, sec])
	else:
		print("trail: first decor after %.1f s of level run" % sec)
		await _frames(30)
		_check_frame(decor, "level")
		await _check_pause(run, decor)
		await _check_one_on_screen(run, decor)

	# 5. Endless.
	var lp = _gs.get("level_path_domain")
	lp.set_level("country_bloom", 16)
	run = await _start_run(true)
	decor = run.get_node("TrailDecor")
	sec = await _until_decor(run, decor)
	if int(decor.get("spawn_count")) == 0:
		_fail("Endless: decor should appear within %.0f s (none after %.1f s)" % [APPEAR_SEC, sec])
	else:
		print("trail: first decor after %.1f s of Endless" % sec)
		await _frames(30)
		_check_frame(decor, "endless")
	_gs.set("run_is_endless", false)

	# 6. Ništa opremljeno.
	_equip("")
	run = await _start_run(false)
	decor = run.get_node("TrailDecor")
	await _until_decor(run, decor)
	if decor.call("has_decor") or int(decor.get("spawn_count")) != 0 or decor.visible:
		_fail("no Trail look equipped = no decor")

	# 7. Više uključenih + filter sezone.
	await _check_multi()
	_finish()


const MULTI_GENERAL := ["trail_flower_arch", "trail_windmill", "trail_crystal_post"]
const MULTI_HOME := "trail_scarecrow"     # Country Bloom
const MULTI_AWAY := "trail_iceberg"       # Frost Orchard — ne smije se vidjeti u Country Bloom


func _check_multi() -> void:
	_gs.set("active_season_id", "country_bloom")
	_enable(MULTI_GENERAL + [MULTI_HOME, MULTI_AWAY])
	var on: Array = _gs.call("get_enabled_trail_ids")
	if on.size() != 5:
		_fail("multi: 5 decors should be on, got %s" % str(on))
	var run := await _start_run(false)
	var decor: Node2D = run.get_node("TrailDecor")
	var ids: Array = decor.call("run_ids")
	var want := MULTI_GENERAL + [MULTI_HOME]
	if ids.size() != want.size() or ids.has(MULTI_AWAY):
		_fail("multi: run decors %s, expected the general ones + %s (no %s)" % [str(ids), MULTI_HOME, MULTI_AWAY])
	# Pusti dok ne izađe 2 vreće (8 ukrasa) ili istekne 120 s runa; razmak i jedan na ekranu kao prije.
	Engine.time_scale = 4.0
	var seen := 0
	var was_on := false
	while int(decor.get("spawn_count")) < 8 and float(run.get("elapsed")) < 110.0 and is_instance_valid(run) \
			and int(run.get("_state")) == 0:
		await process_frame
		if int(decor.get("spawn_count")) != seen:
			if was_on and decor.call("decor_rect_base").position.y > -decor.call("decor_rect_base").size.y:
				_fail("multi: a new decor appeared while the last one was on screen")
			seen = int(decor.get("spawn_count"))
		was_on = decor.call("is_on_screen")
	Engine.time_scale = 1.0
	var got: Array = decor.get("spawned_ids")
	print("trail multi: %d decors in %.0f s of run: %s" % [got.size(), float(run.get("elapsed")), str(got)])
	if got.size() < 5:
		_fail("multi: expected at least 5 decors, got %d" % got.size())
	for i in got.size():
		if got[i] == MULTI_AWAY or not want.has(got[i]):
			_fail("multi: %s should not show in Country Bloom" % got[i])
		if i > 0 and got[i] == got[i - 1]:
			_fail("multi: %s came twice in a row (%d)" % [got[i], i])
	if got.size() >= want.size():
		var first: Array = got.slice(0, want.size())
		for iid in want:
			if not first.has(iid):
				_fail("multi: the first bag %s should hold every decor once (missing %s)" % [str(first), iid])
	_check_frame(decor, "multi")
