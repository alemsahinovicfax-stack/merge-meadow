extends SceneTree

## Build 24 · C4 — vibracija para, PRAVI InputEventScreenTouch / ScreenDrag kroz viewport.
## Tajmer Arene se vrti ručno (`_process(DT)`); broj vibracija čita se iz Arene (get_pair_buzz).
##   1  prst vuče djetelinu u magnetni krug druge djeteline → jedna vibracija (12 ms)
##   2  izađe i vrati se do iste → ništa novo; do treće djeteline → +1
##   3  tratinčica (drugi tip) u blizini ne vibrira
##   4  novo hvatanje → isti partner opet smije jednom
##   5  Settings → Vibration isključen → ništa
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_pair_buzz_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DT := 1.0 / 60.0

var _backup := ""
var _failed := false
var _gs: Node
var _arena: Node
var _next_id := 9900
var _season := ""
var _vibration_was := true


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_pair_buzz_smoke: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _pt(frac: Vector2) -> Vector2:
	var b: Rect2 = _arena.call("_playfield_bounds")
	return b.position + b.size * frac


func _screen_of(chip: Control) -> Vector2:
	return chip.get_global_rect().get_center()


func _screen_pt(frac: Vector2) -> Vector2:
	var pf: Control = _arena.get("playfield")
	return pf.get_global_transform_with_canvas() * _pt(frac)


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


## Prst ide od `from` do `to`; Arena se vrti svaki korak (magnet i vibracija rade u `_process`).
func _drag(from: Vector2, to: Vector2, steps: int = 14) -> void:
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


func _buzzes() -> int:
	var buzz: Object = _arena.call("get_pair_buzz")
	return int(buzz.get("buzz_count")) if buzz != null else -1


func _clear() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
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


func _restore_and_quit() -> void:
	_gs.set("vibration_enabled", _vibration_was)
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("arena_pair_buzz_smoke FAILED")
		quit(1)
		return
	print("arena_pair_buzz_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	_vibration_was = bool(_gs.get("vibration_enabled"))
	_season = str(_gs.get("active_season_id"))
	(_gs.get("tutorial") as Object).set("merged", true)
	(_gs.call("_upgrade_row", _season) as Dictionary)["automerge"] = 0
	_gs.set("seed_bag", {})
	change_scene_to_file(ARENA)
	await _frames(14)
	_arena = current_scene
	if _arena == null or not _arena.has_method("get_pair_buzz"):
		_fail("Arena without the pair buzz")
		_restore_and_quit()
		return
	_arena.set_process(false)
	var pest: Node = _arena.get("_pest")
	if pest != null:
		pest.set_process(false)
	_gs.set("vibration_enabled", true)
	await _case_drag_through_pairs()
	await _case_vibration_off()
	await _clear()
	_restore_and_quit()


## Tri djeteline u redu (daleko jedna od druge), tratinčica blizu puta.
func _case_drag_through_pairs() -> void:
	await _clear()
	var c := _spawn([
		["clover", 1, Vector2(0.15, 0.3)], ["clover", 1, Vector2(0.55, 0.3)],
		["clover", 1, Vector2(0.85, 0.65)], ["daisy", 1, Vector2(0.15, 0.65)],
	])
	# Sjemenke u vreći: tipovi imaju put do T3, pa puštanje ne vrati polje u vreću (_resolve_t3_starved_types).
	_gs.set("seed_bag", {"clover": 8, "daisy": 8})
	var a: Control = c[0]
	var start := _buzzes()
	var p0 := _screen_of(a)
	_touch(p0, true)
	_check(bool(a.call("is_dragging")), "1: the finger holds the clover")
	# 3: tratinčica (drugi tip) — prst stane pored nje, bez vibracije.
	var near_daisy := _screen_pt(Vector2(0.15, 0.52))
	await _drag(p0, near_daisy)
	_check(_buzzes() == start, "3: a different seed type nearby does not buzz (%d)" % (_buzzes() - start))
	# 1: u krug druge djeteline.
	var near_b := _screen_pt(Vector2(0.4, 0.3))
	await _drag(near_daisy, near_b)
	_check(_buzzes() == start + 1, "1: entering the pair's magnet circle buzzes once (%d)" % (_buzzes() - start))
	# 2: van kruga pa nazad do iste djeteline — ništa novo.
	var away := _screen_pt(Vector2(0.15, 0.3))
	await _drag(near_b, away)
	await _drag(away, near_b)
	_check(_buzzes() == start + 1, "2: the same partner again in one drag does not buzz (%d)" % (_buzzes() - start))
	# 2: do treće djeteline — +1.
	var near_c := _screen_pt(Vector2(0.72, 0.62))
	await _drag(near_b, near_c, 18)
	_check(_buzzes() == start + 2, "2: another partner buzzes once more (%d)" % (_buzzes() - start))
	# Pusti daleko od svih (bez spoja).
	var free_spot := _screen_pt(Vector2(0.5, 0.5))
	await _drag(near_c, free_spot, 10)
	var before_release := _field_dump()
	_touch(free_spot, false)
	await _frames(2)
	_check(_count_type("clover") == 3, "no merge happened on the test path — before release %s, after %s" % [before_release, _field_dump()])
	# 4: novo hvatanje → isti partner opet smije jednom.
	var b: Control = c[1]
	var p1 := _screen_of(a)
	_touch(p1, true)
	var near_b2 := b.get_global_rect().get_center() + Vector2(-160, 0)
	await _drag(p1, near_b2, 14)
	_check(_buzzes() == start + 3, "4: a new grab may buzz for the same partner again (%d)" % (_buzzes() - start))
	await _drag(near_b2, free_spot, 10)
	_touch(free_spot, false)
	await _frames(2)


func _case_vibration_off() -> void:
	await _clear()
	_gs.set("vibration_enabled", false)
	var c := _spawn([["clover", 1, Vector2(0.2, 0.4)], ["clover", 1, Vector2(0.7, 0.4)]])
	var a: Control = c[0]
	var start := _buzzes()
	var p0 := _screen_of(a)
	_touch(p0, true)
	await _drag(p0, _screen_pt(Vector2(0.56, 0.4)))
	_check(_buzzes() == start, "5: Vibration off → no buzz (%d)" % (_buzzes() - start))
	var free_spot := _screen_pt(Vector2(0.2, 0.7))
	await _drag(_screen_pt(Vector2(0.56, 0.4)), free_spot)
	_touch(free_spot, false)
	await _frames(2)
	_gs.set("vibration_enabled", true)


func _field_dump() -> String:
	var parts: Array = []
	for raw in _arena.get("_chips"):
		var chip := raw as Control
		if is_instance_valid(chip):
			parts.append("%s%d@%s%s" % [str(chip.get("type_id")), int(chip.get("tier")), str(Vector2i(chip.call("get_center"))), " drag" if bool(chip.call("is_dragging")) else ""])
	var b: Rect2 = _arena.call("_playfield_bounds")
	return "[%s] bounds %s" % [", ".join(parts), str(Rect2i(b))]


func _count_type(type_id: String) -> int:
	var n := 0
	for raw in _arena.get("_chips"):
		var chip := raw as Control
		if is_instance_valid(chip) and str(chip.get("type_id")) == type_id:
			n += 1
	return n
