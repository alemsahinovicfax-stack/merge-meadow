extends SceneTree

## Build 22 · Auto Merge — prst na sjemenci u letu, PRAVI InputEventScreenTouch / ScreenDrag kroz viewport
## (boost-auto-merge.md § 3, pravila 2 i 4). Tajmer Arene se vrti ručno (`_process(DT)`).
##   1  prst na sjemenku u letu: let staje odmah, sjemenka je igračeva i prati prst, par stane gdje je bio;
##      dok prst drži, nijedna sjemenka te grupe ne leti; puštanje daleko ne spaja ništa;
##   2  tap (pritisak + puštanje bez pomaka) na sjemenku u letu: let staje, važi obično puštanje,
##      polje ostaje dosljedno (nema sjemenke u letu, chip data = sjemenke na polju);
##   3  igrač drži sjemenku jedne grupe: par druge grupe se sam spoji, držana sjemenka ostaje u prstu;
##   4  tap na prazno polje usred leta ne mijenja ništa — par sleti i spoji se.
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_auto_merge_touch_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DT := 1.0 / 60.0

var _backup := ""
var _failed := false
var _gs: Node
var _arena: Node
var _auto: Node
var _next_id := 9700
var _season := ""
var AM: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_auto_merge_touch_smoke: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _step(sec: float) -> void:
	var n := int(ceil(sec / DT - 0.001))
	for i in n:
		_arena.call("_process", DT)
		if i % 6 == 5:
			await process_frame
	await process_frame


func _pt(frac: Vector2) -> Vector2:
	var b: Rect2 = _arena.call("_playfield_bounds")
	return b.position + b.size * frac


## Centar sjemenke u koordinatama viewporta (gdje prst dodiruje ekran).
func _screen_of(chip: Control) -> Vector2:
	return chip.get_global_rect().get_center()


## Tačka polja (udio) u koordinatama viewporta.
func _screen_pt(frac: Vector2) -> Vector2:
	var pf: Control = _arena.get("playfield")
	return pf.get_global_transform_with_canvas() * _pt(frac)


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


func _flying() -> bool:
	return bool(_auto.call("is_flying"))


func _merges() -> int:
	return int(_auto.get("merges_this_round"))


func _fire_now() -> bool:
	_auto.set("_t", float(_auto.call("interval")))
	_auto.set("_recheck", 0.0)
	await _step(DT)
	return _flying()


func _field_consistent(tag: String) -> void:
	var chips: Array = _arena.get("_chips")
	var data: Dictionary = _arena.get("_chip_data")
	_check(chips.size() == data.size(), "%s: chip data (%d) matches the field (%d)" % [tag, data.size(), chips.size()])
	for chip in chips:
		_check(not bool(chip.call("is_auto_flying")), "%s: nothing left marked flying" % tag)
		var d: Dictionary = data.get(int(chip.get("chip_id")), {})
		_check(not d.is_empty() and int(d.get("tier", 0)) == int(chip.get("tier")), "%s: chip data tier matches" % tag)


func _restore_and_quit() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("arena_auto_merge_touch_smoke FAILED")
		quit(1)
		return
	print("arena_auto_merge_touch_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	AM = load("res://scripts/camp/arena_auto_merge.gd")
	_season = str(_gs.get("active_season_id"))
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("seed_bag", {})
	change_scene_to_file(ARENA)
	await _frames(14)
	_arena = current_scene
	_auto = _arena.call("get_auto_merge") if _arena != null and _arena.has_method("get_auto_merge") else null
	if _auto == null:
		_fail("Auto Merge missing in the Arena")
		_restore_and_quit()
		return
	_arena.set_process(false)
	_auto.call("set_seed", 11)
	_set_level(4)
	await _case_grab_and_drag()
	await _case_tap_flying()
	await _case_hold_other_group()
	await _case_tap_empty_field()
	await _clear()
	_restore_and_quit()


func _case_grab_and_drag() -> void:
	await _clear()
	var all := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)],
		["clover", 1, Vector2(0.2, 0.55)], ["clover", 1, Vector2(0.8, 0.55)],
	])
	if not _check(await _fire_now(), "1: flight starts"):
		return
	await _step(0.12)
	var pair: Array = _auto.call("flight_chips")
	var a: Control = pair[0]
	var b: Control = pair[1]
	var b_mid: Vector2 = b.call("get_center")
	var press := _screen_of(a)
	_touch(press, true)
	_check(not _flying() and str(_auto.get("last_cancel_reason")) == "grab", "1: finger on a flying seed cancels the flight")
	_check(bool(a.call("is_dragging")), "1: the seed is the player's")
	_check(not bool(a.call("is_auto_flying")) and not bool(b.call("is_auto_flying")), "1: both stop flying")
	await _step(DT * 3.0)
	_check((b.call("get_center") as Vector2).distance_to(b_mid) < 40.0, "1: partner stays where it was")
	var target := _screen_pt(Vector2(0.5, 0.38))
	await _drag(press, target)
	var follow := (_screen_of(a)).distance_to(target)
	_check(follow < 12.0, "1: seed follows the finger (off by %.1f px)" % follow)
	await _step(3.0)
	for chip in all:
		_check(not bool(chip.call("is_auto_flying")), "4: no clover flies while one is in the finger")
	_check(bool(a.call("is_dragging")) and int(a.get("tier")) == 1, "4: held seed untouched")
	_touch(target, false)
	await _frames(2)
	_check(not bool(a.call("is_dragging")), "1: released")
	_check(_merges() == 0, "1: release far away merges nothing")
	_field_consistent("1")


func _case_tap_flying() -> void:
	await _clear()
	_spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)],
		["clover", 1, Vector2(0.2, 0.55)], ["clover", 1, Vector2(0.8, 0.55)],
	])
	if not _check(await _fire_now(), "2: flight starts"):
		return
	await _step(0.2)
	var pair: Array = _auto.call("flight_chips")
	var a: Control = pair[0]
	var at := _screen_of(a)
	_touch(at, true)
	_touch(at, false)
	await _frames(2)
	_check(not _flying() and str(_auto.get("last_cancel_reason")) == "grab", "2: tap stops the flight")
	_check(not is_instance_valid(a) or not bool(a.call("is_dragging")), "2: tap does not leave a seed in the finger")
	_check(_merges() == 0, "2: the boost did not merge the tapped pair")
	_field_consistent("2")
	# Novi pokušaj stiže za 1 s (ne cijeli interval); let traje najviše 0,55 s.
	await _step(AM.CANCEL_RETRY_SEC + 0.1)
	_check(_flying(), "2: the boost tries again after 1 s")
	await _step(0.6)
	_check(not _flying() and _merges() == 1, "2: the retry lands")
	_field_consistent("2 later")


func _case_hold_other_group() -> void:
	await _clear()
	var c := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["clover", 1, Vector2(0.5, 0.3)],
		["daisy", 1, Vector2(0.2, 0.55)], ["daisy", 1, Vector2(0.8, 0.55)],
	])
	var held: Control = c[0]
	var press := _screen_of(held)
	_touch(press, true)
	_check(bool(held.call("is_dragging")), "3: finger holds a clover")
	await _step(2.2)
	var pair: Array = _auto.call("flight_chips")
	_check(pair.size() == 2 and str(pair[0].get("type_id")) == "daisy", "3: the daisy pair flies while a clover is held")
	await _step(0.6)
	_check(_merges() == 1, "3: daisy pair merged")
	_check(bool(held.call("is_dragging")) and int(held.get("tier")) == 1, "3: held clover never taken")
	_check((_screen_of(held)).distance_to(press) < 12.0, "3: held clover still under the finger")
	_touch(press, false)
	await _frames(2)
	_field_consistent("3")


func _case_tap_empty_field() -> void:
	await _clear()
	_spawn([["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["daisy", 1, Vector2(0.5, 0.6)]])
	if not _check(await _fire_now(), "4: flight starts"):
		return
	await _step(0.1)
	var empty := _screen_pt(Vector2(0.5, 0.42))
	_touch(empty, true)
	_touch(empty, false)
	_check(_flying(), "4: tap on an empty spot keeps the flight")
	await _step(0.6)
	_check(_merges() == 1, "4: pair landed and merged")
	_field_consistent("4")
