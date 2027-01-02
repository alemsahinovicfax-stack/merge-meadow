extends SceneTree

## Q11 / build 24 C2 — spas od Nibbsa, PRAVI InputEventScreenTouch / ScreenDrag kroz viewport.
## Tajmer Arene se vrti ručno (`_process(DT)`), Nibbs se postavi usta na sjemenku.
##   1  Nibbs jede sjemenku, prst je uhvati usred jela: sjemenka ostane u prstu i na polju, jelo
##      stane; igrač je odvuče do para i pusti → spoj (T2).
##   2  niko je ne dira: pojedena kao i ranije (0,5 s).
##   3  kontroler nikad ne briše sjemenku iz prsta (_pest_eat_chip, zaštita u dubinu).
##   4  Auto Merge 4: dok igrač spašava sjemenku, drugi par leti i sleti; spašena sjemenka nikad
##      nije dio auto spoja (ni nišan ni let).
## Build 24 · C2 (u slučaju 1): spas se čuje (`pip_pop`), Nibbs se duri RESCUE_HUFF_SEC — bez mete,
## ne kreće se, preko lova klip „hmph“ — pa opet lovi.
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_pest_rescue_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DT := 1.0 / 60.0

var _backup := ""
var _failed := false
var _gs: Node
var _arena: Node
var _pest: Node
var _auto: Node
var _next_id := 9800
var _season := ""


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_pest_rescue_smoke: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _step(sec: float, each: Callable = Callable()) -> void:
	var n := int(ceil(sec / DT - 0.001))
	for i in n:
		_arena.call("_process", DT)
		if each.is_valid():
			each.call()
		if i % 6 == 5:
			await process_frame
	await process_frame


func _pt(frac: Vector2) -> Vector2:
	var b: Rect2 = _arena.call("_playfield_bounds")
	return b.position + b.size * frac


func _screen_of(chip: Control) -> Vector2:
	return chip.get_global_rect().get_center()


func _screen_at(local: Vector2) -> Vector2:
	var pf: Control = _arena.get("playfield")
	return pf.get_global_transform_with_canvas() * local


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2, steps: int = 10) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		root.push_input(ev, true)
		prev = p
		_arena.call("_process", DT)
		await process_frame


func _set_level(level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", _season)
	row["automerge"] = level


func _clear() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
	_pest.call("reset_to_nest")
	_gs.set("seed_bag", {})
	await _frames(2)


func _spawn(entries: Array) -> Array:
	var data: Array = []
	for e in entries:
		_next_id += 1
		data.append({"chip_id": _next_id, "type_id": str(e[0]), "tier": int(e[1])})
	_arena.call("_start_session_if_needed")
	var chips: Array = _arena.call("_spawn_poured_chips", data)
	for i in chips.size():
		var chip: Node = chips[i]
		chip.call("set_center", _pt(entries[i][2]))
		_arena.call("_sync_chip_pos", chip)
	return chips


## Netipiziran parametar: pojedena sjemenka je obrisan objekat (greske-katalog #106).
func _heard(sound_id: String) -> bool:
	var am := root.get_node_or_null("AudioManager")
	return am != null and (am.get("recent") as Array).has(sound_id)


func _clear_heard() -> void:
	var am := root.get_node_or_null("AudioManager")
	if am != null:
		(am.get("recent") as Array).clear()


func _on_field(chip: Variant) -> bool:
	if not is_instance_valid(chip):
		return false
	return not (chip as Control).is_queued_for_deletion() and (_arena.get("_chips") as Array).has(chip)


func _count(type_id: String, tier: int) -> int:
	var n := 0
	for raw in _arena.get("_chips"):
		var chip := raw as Control
		if is_instance_valid(chip) and str(chip.get("type_id")) == type_id and int(chip.get("tier")) == tier:
			n += 1
	return n


func _field_dump() -> String:
	var parts: Array = []
	for raw in _arena.get("_chips"):
		var chip := raw as Control
		if is_instance_valid(chip):
			parts.append("%s%d@%s%s" % [str(chip.get("type_id")), int(chip.get("tier")), str(Vector2i(chip.call("get_center"))), " drag" if bool(chip.call("is_dragging")) else ""])
	return "field [%s], Nibbs %s at %s" % [", ".join(parts), str(_pest.call("get_pose_key")), str(Vector2i(_pest.call("get_center_point")))]


func _auto_dump() -> String:
	return "pause '%s', aims %d, dropped %d (%s), flights %d, merges %d, cancels %d (%s); %s" % [
		str(_auto.call("pause_reason")), int(_auto.get("aims_this_round")), int(_auto.get("aims_dropped_this_round")),
		str(_auto.get("last_drop_reason")), int(_auto.get("flights_this_round")), int(_auto.get("merges_this_round")),
		int(_auto.get("cancels_this_round")), str(_auto.get("last_cancel_reason")), _field_dump()]


## Nibbs lovi s ustima na sjemenci: sljedeći tick Arene počne jelo.
func _put_nibbs_on(chip: Control) -> void:
	_pest.set("_state", 2)  # HUNTING
	_pest.set("_pest_center", chip.call("get_center"))
	_pest.set("_target_chip", null)
	_pest.set("_target_reeval", 0.0)


func _restore_and_quit() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("arena_pest_rescue_smoke FAILED")
		quit(1)
		return
	print("arena_pest_rescue_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	_season = str(_gs.get("active_season_id"))
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("seed_bag", {})
	change_scene_to_file(ARENA)
	await _frames(14)
	_arena = current_scene
	_pest = _arena.get("_pest") if _arena != null else null
	_auto = _arena.call("get_auto_merge") if _arena != null and _arena.has_method("get_auto_merge") else null
	if _pest == null or _auto == null:
		_fail("Arena without Nibbs or Auto Merge")
		_restore_and_quit()
		return
	_arena.set_process(false)
	_auto.call("set_seed", 5)
	await _case_rescue_and_merge()
	await _case_uncaught_eaten()
	await _case_controller_guard()
	await _case_rescue_with_auto_merge()
	await _clear()
	_restore_and_quit()


func _case_rescue_and_merge() -> void:
	await _clear()
	_set_level(0)
	# Još dvije djeteline: novi T2 ima šansu za par, pa ne ide nazad u vreću (_resolve_stranded_t2).
	var c := _spawn([
		["clover", 1, Vector2(0.3, 0.45)], ["clover", 1, Vector2(0.75, 0.25)],
		["clover", 1, Vector2(0.1, 0.15)], ["clover", 1, Vector2(0.9, 0.6)], ["daisy", 1, Vector2(0.8, 0.8)],
	])
	var a: Control = c[0]
	var b: Control = c[1]
	_put_nibbs_on(a)
	await _step(DT)
	if not _check(str(_pest.call("get_pose_key")) == "eat" and bool(a.call("is_being_eaten")), "1: Nibbs eats the clover"):
		return
	await _step(0.2)
	var press := _screen_of(a)
	_touch(press, true)
	_check(bool(a.call("is_dragging")), "1: the finger grabs the seed Nibbs is eating")
	# C2: spas u istom frejmu.
	_clear_heard()
	await _step(DT)
	_check(bool(_pest.call("is_huffing")), "1: Nibbs huffs after the rescue (C2)")
	_check(_heard("pip_pop"), "1: the rescue pops (pip_pop) (C2)")
	var rig: Object = _pest.call("get_rig")
	if rig != null:
		_check(bool(rig.call("is_overlay_playing")), "1: hmph clip over the hunt (C2)")
	var at: Vector2 = _pest.call("get_center_point")
	var huff := float(_pest.get_script().get("RESCUE_HUFF_SEC"))
	var targets := []
	await _step(huff - 0.1, func() -> void:
		if _pest.call("get_target_chip") != null:
			targets.append(1))
	_check(targets.is_empty(), "1: no new target while Nibbs huffs (%.1f s) (C2)" % huff)
	_check((_pest.call("get_center_point") as Vector2).distance_to(at) < 0.5, "1: Nibbs stands still while he huffs (C2)")
	await _step(0.2)
	_check(not bool(_pest.call("is_huffing")) and _pest.call("get_target_chip") != null, "1: after the huff Nibbs hunts again (C2)")
	await _step(0.5)
	_check(_on_field(a), "1: the grabbed seed is still on the field after the bite time (Q11)")
	_check(is_instance_valid(a) and bool(a.call("is_dragging")), "1: and still in the finger")
	_check(is_instance_valid(a) and not bool(a.call("is_being_eaten")), "1: the eaten look is gone")
	_check(str(_pest.call("get_pose_key")) != "eat", "1: Nibbs stopped eating")
	if not _on_field(a):
		_touch(press, false)
		return
	var to := _screen_of(b)
	await _drag(press, to, 12)
	_touch(to, false)
	await _frames(2)
	_check(_count("clover", 2) == 1, "1: the rescued seed merged with its pair (clover T2) — %s" % _field_dump())


func _case_uncaught_eaten() -> void:
	await _clear()
	_set_level(0)
	var c := _spawn([["clover", 1, Vector2(0.3, 0.45)], ["daisy", 1, Vector2(0.8, 0.8)]])
	var a: Control = c[0]
	_put_nibbs_on(a)
	await _step(DT)
	_check(str(_pest.call("get_pose_key")) == "eat", "2: Nibbs eats the clover")
	await _step(0.6)
	_check(not _on_field(a), "2: a seed nobody touches is eaten as before")


func _case_controller_guard() -> void:
	await _clear()
	_set_level(0)
	var c := _spawn([["clover", 1, Vector2(0.3, 0.45)], ["daisy", 1, Vector2(0.8, 0.8)]])
	var a: Control = c[0]
	var press := _screen_of(a)
	_touch(press, true)
	_check(bool(a.call("is_dragging")), "3: the finger holds the clover")
	_arena.call("_pest_eat_chip", a)
	await _frames(2)
	_check(_on_field(a), "3: the Arena never removes a seed that is in the finger")
	_touch(press, false)
	await _frames(2)


func _case_rescue_with_auto_merge() -> void:
	await _clear()
	_set_level(4)
	# Druga djetelina je Nibbsu najbliža (on ne smeta letu tratinčica).
	var c := _spawn([
		["clover", 1, Vector2(0.3, 0.45)], ["clover", 1, Vector2(0.5, 0.35)],
		["daisy", 1, Vector2(0.15, 0.8)], ["daisy", 1, Vector2(0.85, 0.8)],
	])
	var a: Control = c[0]
	_put_nibbs_on(a)
	await _step(DT)
	_check(str(_pest.call("get_pose_key")) == "eat", "4: Nibbs eats the clover")
	await _step(0.15)
	var press := _screen_of(a)
	_touch(press, true)
	_check(bool(a.call("is_dragging")), "4: the finger grabs the seed")
	var bad := []
	var landed := [int(_auto.get("merges_this_round"))]
	var a_ref: WeakRef = weakref(a)
	_auto.set("_t", float(_auto.call("interval")))
	_auto.set("_recheck", 0.0)
	await _step(3.0, func() -> void:
		var held: Variant = a_ref.get_ref()
		if held == null:
			if not bad.has("eaten"):
				bad.append("eaten")
		elif bool(held.call("is_auto_flying")) or bool(held.call("is_auto_aimed")):
			bad.append("auto"))
	_check(bad.is_empty(), "4: the rescued seed in the finger is never eaten nor part of an auto merge (%s)" % ", ".join(bad.slice(0, 3)))
	_check(_on_field(a) and bool(a.call("is_dragging")), "4: rescued seed still in the finger")
	# Djeteline su grupa u ruci, pa je svaki auto spoj tratinčica (novi T2 može otići u vreću).
	_check(int(_auto.get("merges_this_round")) > landed[0], "4: the daisy pair flew and landed — %s" % _auto_dump())
	_touch(press, false)
	await _frames(2)
